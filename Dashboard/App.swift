import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate, WKScriptMessageHandler,
    WKNavigationDelegate, UNUserNotificationCenterDelegate
{
    var window: NSWindow!
    var web: WKWebView!
    var menuItem: NSStatusItem!
    var desktopMode = false
    var reloadTimer: Timer?
    var notificationRevision = 0
    var lastDashboardChanges: [String: Date] = [:]
    let root: URL = {
        let sibling = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Dashboard")
        if FileManager.default.fileExists(atPath: sibling.appendingPathComponent("index.html").path) {
            return sibling
        }
        if let source = Bundle.main.object(forInfoDictionaryKey: "DashboardSourceDirectory") as? String {
            return URL(fileURLWithPath: source, isDirectory: true)
        }
        return sibling
    }()
    let miniModel = MiniStudyModel()
    let studyCalendar = StudyCalendarSync()
    var miniPanels: [NSPanel] = []
    var pinMini = false
    var progressURL: URL { root.appendingPathComponent("progress.json") }
    let notifications = UNUserNotificationCenter.current()
    var progress: [String: String] = [:]
    let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        f.timeZone = TimeZone(identifier: "Europe/Paris")
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let data = try? Data(contentsOf: progressURL),
            let saved = try? JSONDecoder().decode([String: String].self, from: data)
        {
            progress = saved
        }
        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "progress")
        config.userContentController.add(self, name: "routine")
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let size = NSSize(width: min(1080, screen.width - 50), height: min(760, screen.height - 55))
        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "FocusLens"
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = false
        window.isMovableByWindowBackground = true
        window.delegate = self
        window.contentView = makeDashboardContent()
        window.minSize = NSSize(width: 600, height: 480)
        window.center()
        window.setFrameAutosaveName("ExamPrepMainWindowV3")
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.makeKeyAndOrderFront(nil)
        let mainMenu = NSMenu()
        let mainItem = NSMenuItem(title: "FocusLens", action: nil, keyEquivalent: "")
        let appMenu = NSMenu(title: "FocusLens")
        for (title, action, key) in [
            ("Open Dashboard", #selector(showDashboard), ""),
            ("Hide Dashboard", #selector(hideDashboard), "w"),
            ("Toggle Desktop Mode", #selector(toggleDesktop), ""),
            ("Show Mini Widgets", #selector(showMiniWidgets), ""),
            ("Hide Mini Widgets", #selector(hideMiniWidgets), ""),
            ("Toggle Pin Mini Widgets", #selector(togglePinMini), ""),
            ("Reload Schedule", #selector(reload), "r"), ("Adding Widgets…", #selector(widgetHelp), ""),
            ("Enable Notifications", #selector(enableNotifications), ""),
            ("Sync Apple Calendar", #selector(enableAppleCalendar), ""),
            ("Quit FocusLens", #selector(quit), "q"),
        ] {
            let item = appMenu.addItem(withTitle: title, action: action, keyEquivalent: key)
            item.target = self
        }
        mainItem.submenu = appMenu
        mainMenu.addItem(mainItem)
        NSApp.mainMenu = mainMenu
        NSApp.activate(ignoringOtherApps: true)
        // Use the packaged artwork directly so a stale LaunchServices icon cannot persist in the Dock.
        if let iconFile = Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String,
            let url = Bundle.main.resourceURL?.appendingPathComponent(iconFile),
            let icon = NSImage(contentsOf: url)
        {
            NSApp.applicationIconImage = icon
        }
        menuItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        menuItem.button?.title = "◉ Focus"
        let menu = NSMenu()
        menu.addItem(withTitle: "Open dashboard", action: #selector(showDashboard), keyEquivalent: "")
        menu.addItem(withTitle: "Hide dashboard", action: #selector(hideDashboard), keyEquivalent: "")
        menu.addItem(withTitle: "Toggle desktop mode", action: #selector(toggleDesktop), keyEquivalent: "")
        menu.addItem(withTitle: "Show Mini Widgets", action: #selector(showMiniWidgets), keyEquivalent: "")
        menu.addItem(withTitle: "Hide Mini Widgets", action: #selector(hideMiniWidgets), keyEquivalent: "")
        menu.addItem(
            withTitle: "Toggle Pin Mini Widgets", action: #selector(togglePinMini), keyEquivalent: "")
        menu.addItem(withTitle: "Reload schedule", action: #selector(reload), keyEquivalent: "r")
        menu.addItem(
            withTitle: "Enable / refresh notifications", action: #selector(enableNotifications),
            keyEquivalent: "")
        menu.addItem(
            withTitle: "Sync Apple Calendar", action: #selector(enableAppleCalendar), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit FocusLens", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        menuItem.menu = menu
        reload()
        WidgetCenter.shared.reloadAllTimelines()
        notifications.delegate = self
        let finish = UNNotificationAction(identifier: "done", title: "Finished", options: [])
        let missed = UNNotificationAction(identifier: "missed", title: "Not finished", options: [])
        notifications.setNotificationCategories([
            UNNotificationCategory(
                identifier: "finish", actions: [finish, missed], intentIdentifiers: [], options: [])
        ])
        if !CommandLine.arguments.contains("--preview") { enableNotifications() }
        reloadTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.dashboardChanges() != self.lastDashboardChanges { self.reload() }
            self.miniModel.load(root: self.root)
            self.scheduleNotifications()
        }
        if CommandLine.arguments.contains("--preview") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.snapshot() }
        }
    }
}
