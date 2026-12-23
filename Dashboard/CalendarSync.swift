import AppKit
import EventKit

/// One-way sync: FocusLens owns only events marked with its private URL in its dedicated calendar.
final class StudyCalendarSync {
    private let store = EKEventStore()
    private let defaults = UserDefaults.standard
    private let calendarKey = "FocusLens.iCloudCalendarID"
    private let identifiersKey = "FocusLens.CalendarEventIdentifiers"
    private let enabledKey = "FocusLens.CalendarSyncEnabled"
    var enabled: Bool { defaults.bool(forKey: enabledKey) }

    func authorize(completion: @escaping (Bool, Error?) -> Void) {
        store.requestFullAccessToEvents { granted, error in
            DispatchQueue.main.async { completion(granted, error) }
        }
    }

    private func targetCalendar() throws -> EKCalendar {
        if let identifier = defaults.string(forKey: calendarKey),
            let calendar = store.calendar(withIdentifier: identifier), calendar.allowsContentModifications
        {
            return calendar
        }
        guard
            let source = store.sources.first(where: {
                $0.sourceType == .calDAV && $0.title.localizedCaseInsensitiveContains("iCloud")
            })
        else {
            throw NSError(
                domain: "FocusLens", code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "No iCloud Calendar account is available in Apple Calendar."
                ])
        }
        if let existing = source.calendars(for: .event).first(where: {
            $0.title == "FocusLens" && $0.allowsContentModifications
        }) {
            defaults.set(existing.calendarIdentifier, forKey: calendarKey)
            return existing
        }
        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = "FocusLens"
        calendar.source = source
        calendar.cgColor = NSColor.systemTeal.cgColor
        try store.saveCalendar(calendar, commit: true)
        defaults.set(calendar.calendarIdentifier, forKey: calendarKey)
        return calendar
    }

    private func blockID(_ event: EKEvent) -> String? {
        guard let url = event.url, url.scheme == "focuslens", url.host == "session" else { return nil }
        return url.lastPathComponent
    }

    @discardableResult func sync(root: URL, formatter: DateFormatter) throws -> Int {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess,
            let base = readBaseSchedule(root: root), let days = readEffectiveSchedule(root: root)
        else {
            throw NSError(
                domain: "FocusLens", code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey: "Full calendar access and the study schedule are required."
                ])
        }
        let calendar = try targetCalendar()
        var existing: [String: EKEvent] = [:]
        let identifiers = defaults.dictionary(forKey: identifiersKey) as? [String: String] ?? [:]
        for (id, identifier) in identifiers {
            if let event = store.event(withIdentifier: identifier),
                event.calendar.calendarIdentifier == calendar.calendarIdentifier, blockID(event) == id
            {
                existing[id] = event
            }
        }
        let dates = (base + days).compactMap { formatter.date(from: $0.date + " 00:00") }
        if let earliest = dates.min(), let latest = dates.max() {
            let predicate = store.predicateForEvents(
                withStart: earliest, end: latest.addingTimeInterval(2 * 86400), calendars: [calendar])
            for event in store.events(matching: predicate) {
                if let id = blockID(event), existing[id] == nil { existing[id] = event }
            }
        }

        var desired = Set<String>()
        var retained: [String: EKEvent] = [:]
        for day in days {
            for block in day.blocks {
                guard let start = studyDate(day: day.date, clock: block.start, formatter: formatter),
                    let end = studyDate(day: day.date, clock: block.end, formatter: formatter)
                else { continue }
                desired.insert(block.id)
                let old = existing[block.id]
                let event = old ?? EKEvent(eventStore: store)
                let title = block.subject + " · " + block.title
                let notes = block.points.joined(separator: "\n")
                let marker = URL(string: "focuslens://session/" + block.id)
                if old == nil || event.startDate != start || event.endDate != end || event.title != title
                    || event.notes != notes || event.url != marker
                {
                    event.calendar = calendar
                    event.title = title
                    event.startDate = start
                    event.endDate = end
                    event.timeZone = TimeZone(identifier: "Europe/Paris")
                    event.notes = notes
                    event.url = marker
                    event.alarms = [EKAlarm(relativeOffset: -600)]
                    try store.save(event, span: .thisEvent, commit: false)
                }
                retained[block.id] = event
            }
        }
        for (id, event) in existing where !desired.contains(id) {
            try store.remove(event, span: .thisEvent, commit: false)
        }
        try store.commit()
        defaults.set(retained.compactMapValues(\.eventIdentifier), forKey: identifiersKey)
        defaults.set(true, forKey: enabledKey)
        return desired.count
    }
}

extension App {
    @objc func enableAppleCalendar() {
        studyCalendar.authorize { [weak self] granted, error in
            guard let self else { return }
            if granted {
                self.syncAppleCalendar(showResult: true)
            } else {
                self.calendarMessage(
                    "Apple Calendar not connected",
                    error?.localizedDescription
                        ?? "Allow Full Calendar Access in System Settings → Privacy & Security → Calendars, then try again."
                )
            }
        }
    }

    func syncAppleCalendar(showResult: Bool = false) {
        guard showResult || studyCalendar.enabled, !CommandLine.arguments.contains("--preview") else {
            return
        }
        do {
            let count = try studyCalendar.sync(root: root, formatter: formatter)
            if showResult {
                calendarMessage(
                    "Apple Calendar is synced",
                    "\(count) sessions in your iCloud FocusLens calendar. Extensions and backlog changes will update it automatically."
                )
            }
        } catch {
            NSLog("Apple Calendar sync: %@", error.localizedDescription)
            if showResult { calendarMessage("Apple Calendar sync failed", error.localizedDescription) }
        }
    }

    private func calendarMessage(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
