import SwiftUI
import WidgetKit

struct StudyBlock: Decodable, Identifiable {
    let id: String
    let subject: String
    let title: String
    let start: String
    let end: String
    let noCheck: Bool
}
struct StudyDay: Decodable {
    let date: String
    let blocks: [StudyBlock]
}
struct Scheduled: Identifiable {
    let block: StudyBlock
    let start: Date
    let end: Date
    var id: String { block.id }
}
struct StudyEntry: TimelineEntry {
    let date: Date
    let current: Scheduled?
    let upcoming: Scheduled?
    let today: [Scheduled]
    let exam: Scheduled?
}
struct StudyProvider: TimelineProvider {
    static func plan() -> [Scheduled] {
        guard let url = Bundle.main.url(forResource: "schedule", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let days = try? JSONDecoder().decode([StudyDay].self, from: data)
        else { return [] }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Europe/Paris")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return days.flatMap { day in
            day.blocks.compactMap { b in
                guard let start = f.date(from: day.date + " " + b.start),
                    let end = f.date(from: day.date + " " + b.end)
                else { return nil }
                return Scheduled(block: b, start: start, end: end)
            }
        }.sorted { $0.start < $1.start }
    }
    static func entry(_ now: Date, _ plan: [Scheduled]) -> StudyEntry {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return .init(
            date: now, current: plan.first { $0.start <= now && now < $0.end },
            upcoming: plan.first { $0.start > now },
            today: plan.filter { c.isDate($0.start, inSameDayAs: now) },
            exam: plan.first { $0.block.noCheck && $0.end > now })
    }
    func placeholder(in context: Context) -> StudyEntry { Self.entry(Date(), Self.plan()) }
    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) {
        completion(Self.entry(Date(), Self.plan()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        let now = Date()
        let plan = Self.plan()
        let limit = now.addingTimeInterval(24 * 3600)
        var dates = [now]
        dates += plan.flatMap { [$0.start, $0.end] }.filter { $0 > now && $0 < limit }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Paris")!
        if let next = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)), next < limit {
            dates.append(next)
        }
        completion(
            Timeline(entries: Array(Set(dates)).sorted().map { Self.entry($0, plan) }, policy: .after(limit)))
    }
}
