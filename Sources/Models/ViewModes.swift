import Foundation
import SwiftUI

enum ViewMode: String, CaseIterable, Identifiable {
    case list = "List"
    case column = "Column"
    case icon = "Icon"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .list: return "list.bullet"
        case .column: return "sidebar.left"
        case .icon: return "square.grid.2x2"
        }
    }
}
