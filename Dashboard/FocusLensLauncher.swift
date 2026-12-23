import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

@main struct FocusLensLauncher {
    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
        withExtendedLifetime(delegate) {}
    }
}
