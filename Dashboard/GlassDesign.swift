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
    @ViewBuilder private var controls: some View {
        HStack(spacing: 10) {
            Label("FocusLens", systemImage: "camera.aperture").font(.system(size: 15, weight: .semibold))
            Spacer()
            Button(action: showWidgets) { Label("Mini widgets", systemImage: "square.grid.2x2") }
            Button(action: reload) { Label("Reload", systemImage: "arrow.clockwise") }
            Button(action: hide) { Label("Hide", systemImage: "rectangle.compress.vertical") }.help(
                "Hide the dashboard; reminders continue running")
        }.controlSize(.regular).padding(.horizontal, 18)
    }
    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: 8) { controls.buttonStyle(.glass) }
        } else {
            controls.buttonStyle(.bordered)
        }
    }
}
extension App {
    func makeDashboardContent() -> NSView {
        let material = NSVisualEffectView()
        material.material = .underWindowBackground
        material.blendingMode = .behindWindow
        material.state = .active
        let controls = NSHostingView(
            rootView: GlassDashboardControls(
                showWidgets: { [weak self] in self?.showMiniWidgets() },
                reload: { [weak self] in self?.reload() }, hide: { [weak self] in self?.hideDashboard() }))
        controls.translatesAutoresizingMaskIntoConstraints = false
        web.translatesAutoresizingMaskIntoConstraints = false
        material.addSubview(controls)
        material.addSubview(web)
        NSLayoutConstraint.activate([
            controls.topAnchor.constraint(equalTo: material.topAnchor, constant: 8),
            controls.leadingAnchor.constraint(equalTo: material.leadingAnchor),
            controls.trailingAnchor.constraint(equalTo: material.trailingAnchor),
            controls.heightAnchor.constraint(equalToConstant: 38),
            web.topAnchor.constraint(equalTo: controls.bottomAnchor, constant: 8),
            web.leadingAnchor.constraint(equalTo: material.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: material.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: material.bottomAnchor),
        ])
        return material
    }
}
