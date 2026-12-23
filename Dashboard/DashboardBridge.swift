import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

extension App {
    func dashboardChanges() -> [String: Date] {
        let names = ["index.html", "schedule.js", "dashboard.css", "dashboard.js"]
        return Dictionary(
            uniqueKeysWithValues: names.compactMap { name in
                guard
                    let date = try? root.appendingPathComponent(name).resourceValues(forKeys: [
                        .contentModificationDateKey
                    ]).contentModificationDate
                else { return nil }
                return (name, date)
            })
    }

    @objc func reload() {
        let path = root.appendingPathComponent("index.html")
        lastDashboardChanges = dashboardChanges()
        web.loadFileURL(path, allowingReadAccessTo: root)
        miniModel.load(root: root)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { syncProgress() }
    func syncProgress() {
        if let data = try? JSONEncoder().encode(progress), let s = String(data: data, encoding: .utf8) {
            web.evaluateJavaScript("window.setProgress?.(\(s))", completionHandler: nil)
        }
    }
    func save() {
        do {
            let data = try JSONEncoder().encode(progress)
            try data.write(to: progressURL, options: .atomic)
        } catch { NSLog("Save progress failed: %@", error.localizedDescription) }
    }
    func userContentController(
        _ userContentController: WKUserContentController, didReceive message: WKScriptMessage
    ) {
        guard let s = message.body as? String, let data = s.data(using: .utf8),
            let parsed = try? JSONDecoder().decode([String: String].self, from: data)
        else { return }
        progress = parsed
        save()
    }
    func snapshot() {
        web.evaluateJavaScript("window.location.href") { _, _ in
            self.web.takeSnapshot(with: nil) { image, error in
                if let tiff = image?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
                    let png = rep.representation(using: .png, properties: [:])
                {
                    try? png.write(to: self.root.appendingPathComponent("preview.png"))
                }
                NSApp.terminate(nil)
            }
        }
    }
}
