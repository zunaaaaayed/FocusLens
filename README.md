# FocusLens

<img src="Dashboard/Assets/FocusLens.png" width="128" alt="FocusLens app icon">

A macOS study planner with a dashboard, reminders, native WidgetKit widgets and Liquid Glass controls. FocusLens keeps running when its window is closed; reopen it from the Focus menu bar item or the Dock.

## Run with Xcode

1. On a fresh checkout, run `python3 Dashboard/setup_demo.py` to generate a sample schedule (existing schedules are never overwritten).
2. Open `FocusLens.xcodeproj`, select the **FocusLens** scheme, then Run. Both targets use **Sign to Run Locally**, with no Apple development team required.
3. Right-click the desktop, choose Edit Widgets, and search for FocusLens. Select Exam Countdown or Study Session. macOS controls the actual tinted/clear widget appearance; on macOS 26+ the app uses native SwiftUI glass controls, and older versions use material fallbacks.
4. Allow notifications if desired. The app's menu contains Hide Dashboard and Quit FocusLens; only the latter stops the app. The dashboard content uses WebKit and translucent CSS surfaces.

## Code organization

- `App.swift`, `FocusLensLauncher.swift`: app entry point and lifecycle.
- `DashboardWindow.swift`, `GlassDesign.swift`: window and native controls.
- `DashboardBridge.swift`: WebKit, reload, and local progress persistence.
- `StudyModels.swift`, `Notifications.swift`: data and reminders.
- `MiniWidgets.swift`: movable mini windows.
- `WidgetTimeline.swift`, `WidgetViews.swift`, `Widgets.swift`: native widget timeline, appearance, and configuration.
- `index.html`, `dashboard.css`, `dashboard.js`: dashboard layout, style, and interactions.

## Formatting

Run `./Dashboard/format.sh` to format Swift sources with Apple's bundled `swift-format`. `.swift-format` uses four-space indentation and a 110-character line width. The Xcode target includes a Swift style check build phase; findings appear as build diagnostics.

## Data and privacy

The sample plan is generated locally. Your real schedule files and progress are ignored by Git. Native widgets use the schedule bundled at build time (not live progress); rebuild and run after changing the schedule. The current schedule format includes dates, subjects, session times, recap points, and exam flags. The example uses the dashboard's Paris timezone.
