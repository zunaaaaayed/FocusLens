import AppKit
import SwiftUI
import WebKit

/// Native Liquid Glass controls on macOS 26+; a material fallback on earlier systems.
struct GlassPanelStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
        } else {
            content.background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}
struct GlassDashboardControls: View {
    let showWidgets: () -> Void
    let reload: () -> Void
    let hide: () -> Void

    private func icon(_ name: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).frame(width: 26, height: 23)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(name).help(name)
    }

    private var controls: some View {
        HStack(spacing: 4) {
            icon("Show mini widgets", "square.grid.2x2", action: showWidgets)
            icon("Reload schedule", "arrow.clockwise", action: reload)
            icon("Hide dashboard — reminders keep running", "rectangle.compress.vertical", action: hide)
        }.padding(.horizontal, 4)
    }

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                controls.glassEffect(.regular.interactive(), in: Capsule())
            } else {
                controls.background(.regularMaterial, in: Capsule())
            }
        }.padding(.trailing, 8)
    }
}

extension App {
    func makeDashboardContent() -> NSView {
        let accessory = NSTitlebarAccessoryViewController()
        accessory.layoutAttribute = .right
        let controls = NSHostingView(
            rootView: GlassDashboardControls(
                showWidgets: { [weak self] in self?.showMiniWidgets() },
                reload: { [weak self] in self?.reload() }, hide: { [weak self] in self?.hideDashboard() }))
        controls.frame = NSRect(x: 0, y: 0, width: 110, height: 28)
        accessory.view = controls
        window.addTitlebarAccessoryViewController(accessory)
        return web
    }
}
