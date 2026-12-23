import SwiftUI
import WidgetKit

struct ExamCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ExamCountdown", provider: StudyProvider()) { CountdownView(entry: $0) }
            .configurationDisplayName("Exam Countdown").description(
                "Time until your next scheduled exam. Timings are provisional."
            ).supportedFamilies([.systemSmall, .systemMedium]).containerBackgroundRemovable(true)
    }
}
struct StudySessionWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StudySession", provider: StudyProvider()) { NextView(entry: $0) }
            .configurationDisplayName("Study Session").description(
                "Current or next study block from your exam plan."
            ).supportedFamilies([.systemSmall, .systemMedium]).containerBackgroundRemovable(true)
    }
}
@main struct ExamPrepWidgets: WidgetBundle {
    var body: some Widget {
        ExamCountdownWidget()
        StudySessionWidget()
    }
}
