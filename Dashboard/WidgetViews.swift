import SwiftUI
import WidgetKit

private let accent = Color(red: 0.23, green: 0.38, blue: 0.88)
private func subjectColor(_ s: String) -> Color {
    switch s {
    case "MI": return Color(red: 0.05, green: 0.52, blue: 0.50)
    case "XAI": return .purple
    case "AT": return .green
    case "TRDP": return .orange
    default: return accent
    }
}
struct CountdownView: View {
    let entry: StudyEntry
    @Environment(\.widgetRenderingMode) var renderingMode
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image(systemName: "graduationcap.fill").font(.system(size: 15, weight: .semibold))
                Text("NEXT EXAM").font(.system(size: 10, weight: .bold, design: .monospaced))
                Spacer()
            }.foregroundStyle(renderingMode == .fullColor ? accent : .primary).widgetAccentable()
            Spacer(minLength: 0)
            if let exam = entry.exam {
                Text(exam.start, style: .relative).font(.system(size: 24, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.65).lineLimit(2)
                Text(exam.block.title).font(.system(size: 12, weight: .semibold)).lineLimit(2)
                Text(exam.start, format: .dateTime.day().month(.abbreviated).hour().minute()).font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("You're done!").font(.title2.bold())
                Text("Enjoy the break.").font(.caption)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).foregroundStyle(.primary)
            .containerBackground(for: .widget) {
                if renderingMode == .fullColor { Color(nsColor: .windowBackgroundColor) } else { Color.clear }
            }
    }
}
struct NextView: View {
    let entry: StudyEntry
    @Environment(\.widgetRenderingMode) var renderingMode
    @Environment(\.widgetFamily) var family
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Image(systemName: "books.vertical.fill")
                Text(entry.current == nil ? "UP NEXT" : "NOW STUDYING").font(
                    .system(size: 10, weight: .bold, design: .monospaced))
                Spacer()
                Text(entry.date, format: .dateTime.day().month(.abbreviated)).font(.caption2)
            }.foregroundStyle(.secondary)
            if let b = entry.current ?? entry.upcoming {
                HStack(spacing: 6) {
                    Circle().fill(renderingMode == .fullColor ? subjectColor(b.block.subject) : .primary)
                        .frame(width: 8, height: 8)
                    Text(b.block.subject).font(.caption.bold()).foregroundStyle(
                        renderingMode == .fullColor ? subjectColor(b.block.subject) : .primary)
                }.widgetAccentable()
                Text(b.block.title).font(
                    .system(size: family == .systemSmall ? 16 : 19, weight: .bold, design: .rounded)
                ).lineLimit(2).minimumScaleFactor(0.75)
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                    Text(b.start, style: .time)
                    Text("–")
                    Text(b.end, style: .time)
                }.font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                if family != .systemSmall {
                    Divider()
                    Text("\(entry.today.count) scheduled today").font(.caption2).foregroundStyle(.secondary)
                }
            } else {
                Spacer()
                Text("All done.").font(.title2.bold())
                Spacer()
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).foregroundStyle(.primary)
            .containerBackground(for: .widget) {
                if renderingMode == .fullColor { Color(nsColor: .windowBackgroundColor) } else { Color.clear }
            }
    }
}
