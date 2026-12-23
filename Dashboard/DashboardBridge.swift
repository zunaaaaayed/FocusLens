import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

extension App {
    func dashboardChanges() -> [String: Date] {
        let names = ["index.html", "schedule.js", "dashboard.css", "dashboard.js", "planner.js"]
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
        syncAppleCalendar()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        syncProgress()
        syncRoutine()
    }
    func syncRoutine() {
        if let data = try? JSONEncoder().encode(readRoutine(root: root)),
            let json = String(data: data, encoding: .utf8)
        {
            web.evaluateJavaScript("window.setRoutine?.(\(json))", completionHandler: nil)
        }
    }
    func saveRoutine(_ data: Data) {
        do {
            let routine = try JSONDecoder().decode(RoutineState.self, from: data)
            guard let base = readBaseSchedule(root: root), validRoutine(routine, base: base) else {
                throw CocoaError(.fileWriteInvalidFileName)
            }
            try JSONEncoder().encode(routine).write(
                to: root.appendingPathComponent("routine.json"), options: .atomic)
            miniModel.load(root: root)
            scheduleNotifications()
            syncAppleCalendar()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            NSLog("Routine save failed: %@", error.localizedDescription)
            syncRoutine()
            web.evaluateJavaScript("window.routineSaveFailed?.()", completionHandler: nil)
        }
    }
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
        guard let s = message.body as? String, let data = s.data(using: .utf8) else { return }
        if message.name == "routine" {
            saveRoutine(data)
            return
        }
        guard message.name == "progress",
            let parsed = try? JSONDecoder().decode([String: String].self, from: data)
        else { return }
        progress = parsed
        save()
        miniModel.load(root: root)
        scheduleNotifications()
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
