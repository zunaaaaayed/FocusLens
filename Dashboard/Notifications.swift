import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

extension App {
    @objc func enableNotifications() {
        notifications.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, error in
            if granted {
                self?.scheduleNotifications()
            } else if let error {
                NSLog("Notification authorization: %@", error.localizedDescription)
            }
        }
    }
    func scheduleNotifications() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in self?.scheduleNotifications() }
            return
        }
        guard !CommandLine.arguments.contains("--preview"), let days = readEffectiveSchedule(root: root)
        else { return }
        notificationRevision += 1
        let revision = notificationRevision
        let now = Date()
        let horizon = now.addingTimeInterval(30 * 3600)
        var requests: [UNNotificationRequest] = []
        func add(_ id: String, _ date: Date, _ title: String, _ body: String, _ block: String? = nil) {
            guard date > now, date < horizon else { return }
            let c = UNMutableNotificationContent()
            c.title = title
            c.body = body
            c.sound = .default
            if let block {
                c.categoryIdentifier = "finish"
                c.userInfo = ["block": block]
            }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
            requests.append(
                UNNotificationRequest(
                    identifier: id, content: c,
                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
        for day in days {
            if let morning = formatter.date(from: day.date + " 08:30") {
                add(
                    day.date + "-summary", morning, "Today's study plan",
                    day.blocks.map { $0.subject + " · " + $0.title }.joined(separator: "\n"))
            }
            if let night = formatter.date(from: day.date + " 22:40") {
                add(
                    day.date + "-wrap", night, "Daily wrap-up",
                    "Review unfinished sessions and reschedule them in FocusLens.")
            }
            for b in day.blocks {
                guard b.noCheck || progress[b.id] != "done" else { continue }
                guard let start = studyDate(day: day.date, clock: b.start, formatter: formatter),
                    let end = studyDate(day: day.date, clock: b.end, formatter: formatter)
                else { continue }
                add(
                    b.id + "-before", start.addingTimeInterval(-600), "Starting in 10 minutes",
                    b.subject + " · " + b.title)
                add(b.id + "-start", start, "Study session begins", b.title)
                add(b.id + "-almost", end.addingTimeInterval(-900), "15 minutes left", b.title)
                if !b.noCheck {
                    add(
                        b.id + "-finish", end, "Session recap · " + b.title, b.points.joined(separator: "\n"),
                        b.id)
                }
            }
        }
        notifications.getPendingNotificationRequests { [weak self] pending in
            DispatchQueue.main.async {
                guard let self, self.notificationRevision == revision else { return }
                let desired = Set(requests.map { $0.identifier })
                let existing = Dictionary(uniqueKeysWithValues: pending.map { ($0.identifier, $0) })
                self.notifications.removePendingNotificationRequests(
                    withIdentifiers: Array(Set(existing.keys).subtracting(desired)))
                for req in requests {
                    let old = existing[req.identifier]
                    let newTrigger = req.trigger as? UNCalendarNotificationTrigger
                    let oldTrigger = old?.trigger as? UNCalendarNotificationTrigger
                    if oldTrigger?.dateComponents == newTrigger?.dateComponents,
                        old?.content.title == req.content.title, old?.content.body == req.content.body
                    {
                        continue
                    }
                    self.notifications.add(req) { error in
                        if let error { NSLog("Reminder error: %@", error.localizedDescription) }
                    }
                }
            }
        }
    }
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) { completionHandler([.banner, .sound, .list]) }
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            if let block = response.notification.request.content.userInfo["block"] as? String,
                ["done", "missed"].contains(response.actionIdentifier)
            {
                self.progress[block] = response.actionIdentifier
                self.save()
                self.syncProgress()
                self.miniModel.load(root: self.root)
                self.scheduleNotifications()
            } else {
                self.showDashboard()
            }
            completionHandler()
        }
    }
}
