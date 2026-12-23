import AppKit
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

struct Block: Decodable {
    let id: String
    let start: String
    let end: String
    let subject: String
    let title: String
    let points: [String]
    let noCheck: Bool
}
struct Day: Decodable {
    let date: String
    let blocks: [Block]
}
