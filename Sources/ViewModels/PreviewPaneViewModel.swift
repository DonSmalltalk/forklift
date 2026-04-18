import Foundation
import SwiftUI

enum PreviewTab: String, CaseIterable, Identifiable {
    case info = "Info"
    case activities = "Activities"
    case log = "Log"

    var id: String { rawValue }
}

struct ActivityItem: Identifiable {
    let id = UUID()
    let timestamp: Date
    let message: String
    let type: ActivityType

    enum ActivityType {
        case copy
        case move
        case delete
        case connect
        case error

        var iconName: String {
            switch self {
            case .copy: return "doc.on.doc"
            case .move: return "arrow.right"
            case .delete: return "trash"
            case .connect: return "network"
            case .error: return "exclamationmark.triangle"
            }
        }
    }

    var formattedTime: String {
        timestamp.formatted(date: .omitted, time: .standard)
    }
}

@MainActor
@Observable
class PreviewPaneViewModel {
    var selectedTab: PreviewTab = .info
    var activities: [ActivityItem] = [
        ActivityItem(timestamp: Date().addingTimeInterval(-300), message: "Connected to production.example.com", type: .connect),
        ActivityItem(timestamp: Date().addingTimeInterval(-180), message: "Copied 12 files to /backup", type: .copy),
        ActivityItem(timestamp: Date().addingTimeInterval(-60), message: "Downloaded report.pdf (2.4 MB)", type: .copy),
        ActivityItem(timestamp: Date().addingTimeInterval(-30), message: "Deleted old_logs/", type: .delete),
    ]
    var logOutput: String = """
    [2026-04-18 10:32:15] INFO: ForkLift started
    [2026-04-18 10:32:18] INFO: Mounted Macintosh HD
    [2026-04-18 10:32:20] INFO: Connected to production.example.com via SFTP
    [2026-04-18 10:33:01] INFO: Copy operation started: 12 files
    [2026-04-18 10:33:45] INFO: Copy operation completed: 156 MB transferred
    [2026-04-18 10:34:12] WARNING: Connection latency increased to 120ms
    [2026-04-18 10:35:00] INFO: Disconnected from production.example.com
    """

    var selectedItemInfo: [String: String] {
        [
            "Name": "Budget 2026.xlsx",
            "Kind": "Spreadsheet",
            "Size": "45 KB",
            "Created": "Apr 10, 2026",
            "Modified": "Apr 17, 2026",
            "Location": "/Users/Documents/Reports/",
        ]
    }
}
