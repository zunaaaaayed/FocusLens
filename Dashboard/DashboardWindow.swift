import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

extension App {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if sender === window {
            window.orderOut(nil)
            return false
        }
        return true
    }
    @objc func hideDashboard() { window.orderOut(nil) }
    @objc func showDashboard() {
        desktopMode = false
        window.level = .normal
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc func toggleDesktop() {
        desktopMode.toggle()
        if desktopMode {
            window.level = .normal
            window.orderBack(nil)
        } else {
            showDashboard()
        }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showDashboard()
        reload()
        return true
    }
    @objc func widgetHelp() {
        let alert = NSAlert()
        alert.messageText = "Add FocusLens widgets"
        alert.informativeText =
            "Right-click an empty area of your desktop → Edit Widgets → search FocusLens. Choose Exam Countdown or Study Session. If absent, quit and reopen Exam Prep, then check again. If the gallery is unavailable, choose Show Mini Widgets in the FocusLens menu. These movable cards update locally and work without WidgetKit."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    @objc func quit() { NSApp.terminate(nil) }
}
