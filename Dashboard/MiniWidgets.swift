import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

extension App {
    @objc func showMiniWidgets() {
        miniModel.load(root: root)
        if miniPanels.isEmpty {
            let frame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
            for kind in [0, 1] {
                let size = NSSize(width: kind == 0 ? 240 : 320, height: kind == 0 ? 165 : 185)
                let rect = NSRect(
                    x: frame.maxX - size.width - 24, y: frame.maxY - size.height - 35 - CGFloat(kind) * 210,
                    width: size.width, height: size.height)
                let panel = NSPanel(
                    contentRect: rect, styleMask: [.titled, .closable, .resizable, .utilityWindow],
                    backing: .buffered, defer: false)
                panel.title = kind == 0 ? "Exam Countdown" : "Study Session"
                panel.isMovableByWindowBackground = true
                panel.hidesOnDeactivate = false
                panel.isReleasedWhenClosed = false
                panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                panel.minSize = size
                panel.setFrameAutosaveName("ExamPrepMiniV3-" + String(kind))
                panel.contentView = NSHostingView(
                    rootView: MiniStudyView(model: miniModel, countdown: kind == 0))
                panel.level = pinMini ? .floating : .normal
                miniPanels.append(panel)
            }
        }
        for panel in miniPanels { panel.orderFront(nil) }
    }
    @objc func hideMiniWidgets() { for panel in miniPanels { panel.orderOut(nil) } }
    @objc func togglePinMini() {
        pinMini.toggle()
        for panel in miniPanels { panel.level = pinMini ? .floating : .normal }
    }
}

final class MiniStudyModel: ObservableObject {
    @Published var entries: [MiniEntry] = []
    struct MiniEntry: Identifiable {
        let id: String
        let title: String
        let subject: String
        let start: Date
        let end: Date
        let exam: Bool
    }
    func load(root: URL) {
        guard let data = try? Data(contentsOf: root.appendingPathComponent("schedule.js")),
            let js = String(data: data, encoding: .utf8), let range = js.range(of: "="),
            let json = js[range.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: "; \n\r\t"))
                .data(using: .utf8), let days = try? JSONDecoder().decode([Day].self, from: json)
        else { return }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Europe/Paris")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        entries = days.flatMap { day in
            day.blocks.compactMap { b in
                guard let start = f.date(from: day.date + " " + b.start),
                    let end = f.date(from: day.date + " " + b.end)
                else { return nil }
                return MiniEntry(
                    id: b.id, title: b.title, subject: b.subject, start: start, end: end, exam: b.noCheck)
            }
        }.sorted { $0.start < $1.start }
    }
}
struct MiniStudyView: View {
    @ObservedObject var model: MiniStudyModel
    let countdown: Bool
    private func duration(_ seconds: TimeInterval) -> String {
        let n = max(0, Int(ceil(seconds / 60)))
        if n >= 1440 { return "\(n/1440)d \(n%1440/60)h \(n%60)m" }
        return n >= 60 ? "\(n/60)h \(n%60)m" : "\(n)m"
    }
    var body: some View {
        TimelineView(.periodic(from: Date(), by: 15)) { context in
            let now = context.date
            let active = model.entries.first { $0.start <= now && now < $0.end }
            let upcoming = model.entries.first { $0.start > now }
            let item = countdown ? model.entries.first { $0.exam && $0.end > now } : active ?? upcoming
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Image(systemName: countdown ? "graduationcap.fill" : "books.vertical.fill")
                    Text(countdown ? "NEXT EXAM" : active == nil ? "UP NEXT" : "NOW STUDYING")
                    Spacer()
                }.font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(
                    Color.accentColor)
                if let item {
                    if countdown {
                        Text(item.start <= now ? "Exam now" : duration(item.start.timeIntervalSince(now)))
                            .font(.system(size: 28, weight: .heavy, design: .rounded)).minimumScaleFactor(
                                0.65
                            ).lineLimit(1)
                        Text(item.title).font(.system(size: 13, weight: .semibold)).lineLimit(2)
                        Text(item.start, format: .dateTime.day().month(.abbreviated).hour().minute()).font(
                            .caption
                        ).foregroundStyle(.secondary)
                    } else {
                        Text(item.subject).font(.caption.bold()).foregroundStyle(Color.accentColor)
                        Text(item.title).font(.system(size: 17, weight: .bold, design: .rounded)).lineLimit(2)
                            .minimumScaleFactor(0.75)
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                            Text(item.start, style: .time)
                            Text("–")
                            Text(item.end, style: .time)
                        }.font(.caption).foregroundStyle(.secondary)
                        if let active {
                            ProgressView(
                                value: min(
                                    1,
                                    max(
                                        0,
                                        now.timeIntervalSince(active.start)
                                            / active.end.timeIntervalSince(active.start))))
                            Text(duration(active.end.timeIntervalSince(now)) + " remaining").font(.caption2)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Starts in " + duration(item.start.timeIntervalSince(now))).font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("All done!").font(.title2.bold())
                }
                Spacer(minLength: 0)
            }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).modifier(
                GlassPanelStyle())
        }
    }
}
