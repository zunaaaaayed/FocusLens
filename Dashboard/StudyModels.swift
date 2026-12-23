import Foundation

struct Block: Decodable {
    let id: String
    var start: String
    var end: String
    let subject: String
    let title: String
    let points: [String]
    let noCheck: Bool
}
struct Day: Decodable {
    let date: String
    var blocks: [Block]
}
struct RoutineSlot: Codable {
    let date: String
    let start: String
    let end: String
}
struct BacklogItem: Codable {
    let minutes: Int
    let reason: String
}
struct RoutineState: Codable {
    var overrides: [String: RoutineSlot] = [:]
    var backlog: [String: BacklogItem] = [:]
}

/// The original timetable stays immutable. Daily edits are persisted in a separate file.
func readBaseSchedule(root: URL) -> [Day]? {
    guard let data = try? Data(contentsOf: root.appendingPathComponent("schedule.js")),
        let js = String(data: data, encoding: .utf8), let range = js.range(of: "="),
        let json = js[range.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: "; \n\r\t"))
            .data(using: .utf8)
    else { return nil }
    return try? JSONDecoder().decode([Day].self, from: json)
}
func readRoutine(root: URL) -> RoutineState {
    guard let data = try? Data(contentsOf: root.appendingPathComponent("routine.json")),
        let state = try? JSONDecoder().decode(RoutineState.self, from: data)
    else { return RoutineState() }
    return state
}
func effectiveStudySchedule(base: [Day], routine: RoutineState) -> [Day] {
    var groups: [String: [Block]] = Dictionary(uniqueKeysWithValues: base.map { ($0.date, []) })
    for day in base {
        for original in day.blocks {
            var block = original
            if !block.noCheck && routine.backlog[block.id] != nil { continue }
            var date = day.date
            if !block.noCheck, let slot = routine.overrides[block.id] {
                date = slot.date
                block.start = slot.start
                block.end = slot.end
            }
            groups[date, default: []].append(block)
        }
    }
    return groups.keys.sorted().map { date in
        Day(date: date, blocks: (groups[date] ?? []).sorted { $0.start < $1.start })
    }
}
func readEffectiveSchedule(root: URL) -> [Day]? {
    guard let base = readBaseSchedule(root: root) else { return nil }
    return effectiveStudySchedule(base: base, routine: readRoutine(root: root))
}
func validRoutine(_ routine: RoutineState, base: [Day]) -> Bool {
    let flexible = Set(base.flatMap(\.blocks).filter { !$0.noCheck }.map(\.id))
    guard Set(routine.overrides.keys).isSubset(of: flexible),
        Set(routine.backlog.keys).isSubset(of: flexible),
        routine.backlog.values.allSatisfy({ (5...720).contains($0.minutes) })
    else { return false }
    let date = DateFormatter()
    date.locale = Locale(identifier: "en_US_POSIX")
    date.calendar = Calendar(identifier: .gregorian)
    date.timeZone = TimeZone(identifier: "Europe/Paris")
    date.dateFormat = "yyyy-MM-dd"
    date.isLenient = false
    for slot in routine.overrides.values {
        guard let day = date.date(from: slot.date), date.string(from: day) == slot.date,
            let start = studyMinutes(slot.start), let end = studyMinutes(slot.end), start < end
        else { return false }
    }
    for day in effectiveStudySchedule(base: base, routine: routine) {
        var previousEnd = -1
        for block in day.blocks {
            guard let start = studyMinutes(block.start), let end = studyMinutes(block.end),
                start >= previousEnd, end > start
            else { return false }
            previousEnd = end
        }
    }
    return true
}

/// Times from 24:00 to 25:00 belong to the preceding study day.
func studyMinutes(_ value: String) -> Int? {
    let items = value.split(separator: ":")
    guard value.count == 5, items.count == 2, items.allSatisfy({ $0.count == 2 }), let hour = Int(items[0]),
        let minute = Int(items[1]), (0...25).contains(hour), (0...59).contains(minute),
        60 * hour + minute <= 1500
    else { return nil }
    return 60 * hour + minute
}

func studyDate(day: String, clock: String, formatter: DateFormatter) -> Date? {
    guard let minutes = studyMinutes(clock), let midnight = formatter.date(from: day + " 00:00") else {
        return nil
    }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = formatter.timeZone
    guard let date = calendar.date(byAdding: .day, value: minutes / 1440, to: midnight) else { return nil }
    return calendar.date(bySettingHour: minutes % 1440 / 60, minute: minutes % 60, second: 0, of: date)
}
