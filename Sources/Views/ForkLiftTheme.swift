import SwiftUI

/// ForkLift brand theme — centralizes all colors, typography, and spacing.
enum ForkLiftTheme {
    // MARK: - Brand Colors
    static let brandBlue = Color(red: 0.10, green: 0.45, blue: 0.90)
    static let brandBlueDark = Color(red: 0.05, green: 0.30, blue: 0.75)
    static let leftPaneColor = Color(red: 0.10, green: 0.45, blue: 0.90)
    static let rightPaneColor = Color(red: 0.15, green: 0.65, blue: 0.45)

    // MARK: - Section Colors (Sidebar)
    static let devicesColor = Color.blue
    static let favoritesColor = Color.orange
    static let connectionsColor = Color.green

    // MARK: - File Type Colors
    static let folderColor = Color(red: 0.55, green: 0.40, blue: 0.90)
    static let imageColor = Color(red: 0.25, green: 0.55, blue: 0.25)
    static let videoColor = Color(red: 0.80, green: 0.25, blue: 0.25)
    static let audioColor = Color(red: 0.75, green: 0.40, blue: 0.15)
    static let archiveColor = Color(red: 0.55, green: 0.45, blue: 0.20)
    static let codeColor = Color(red: 0.20, green: 0.50, blue: 0.75)
    static let docColor = Color.secondary

    // MARK: - Selection & Hover
    static let selectionColor = Color.accentColor.opacity(0.18)
    static let hoverColor = Color.secondary.opacity(0.08)

    // MARK: - Background Surfaces
    static let sidebarBackground = Color(NSColor.controlBackgroundColor)
    static let paneBackground = Color(NSColor.windowBackgroundColor)
    static let toolbarBackground = Color(NSColor.windowBackgroundColor)
    static let statusBarBackground = Color(NSColor.controlBackgroundColor)

    // MARK: - Dividers
    static let dividerColor = Color.secondary.opacity(0.25)

    // MARK: - Text
    static let primaryText = Color.primary
    static let secondaryText = Color.secondary
    static let tertiaryText = Color.secondary.opacity(0.7)

    // MARK: - Typography
    static let paneLabelFont = Font.system(size: 11, weight: .semibold)
    static let sectionHeaderFont = Font.system(size: 10, weight: .semibold)
    static let sidebarItemFont = Font.system(size: 12)
    static let fileNameFont = Font.system(size: 13)
    static let fileDetailFont = Font.system(size: 11)
    static let statusBarFont = Font.system(size: 11)
    static let toolbarFont = Font.system(size: 12, weight: .medium)

    // MARK: - Spacing
    static let rowVerticalPadding: CGFloat = 4
    static let rowHorizontalPadding: CGFloat = 8
}

/// ViewModifier for hover effect on rows
struct ForkLiftRowHover: ViewModifier {
    @State private var isHovered = false
    let activeColor: Color

    func body(content: Content) -> some View {
        content
            .background(isHovered ? activeColor : Color.clear)
            .onHover { hovering in isHovered = hovering }
    }
}

extension View {
    func forkLiftRowHover(activeColor: Color = ForkLiftTheme.hoverColor) -> some View {
        modifier(ForkLiftRowHover(activeColor: activeColor))
    }
}

/// Returns a color for a file based on its extension
func colorForExtension(_ ext: String) -> Color {
    switch ext.lowercased() {
    case "pdf": return .red
    case "zip", "tar", "gz", "rar", "7z", "xz": return ForkLiftTheme.archiveColor
    case "txt", "md", "rtf", "doc", "docx": return ForkLiftTheme.docColor
    case "jpg", "jpeg", "png", "gif", "webp", "tiff", "bmp", "heic", "svg": return ForkLiftTheme.imageColor
    case "mp3", "wav", "m4a", "flac", "aac", "ogg", "wma": return ForkLiftTheme.audioColor
    case "mp4", "mov", "avi", "mkv", "wmv", "m4v", "flv": return ForkLiftTheme.videoColor
    case "swift", "py", "js", "ts", "rb", "go", "rs", "java", "c", "cpp", "h", "hpp", "cs", "php": return ForkLiftTheme.codeColor
    case "json", "xml", "yaml", "yml", "toml": return ForkLiftTheme.codeColor
    case "html", "css", "scss", "sass": return Color.orange
    case "sh", "bash", "zsh": return Color.green
    case "exe", "dmg", "pkg", "app": return Color.purple
    default: return ForkLiftTheme.docColor
    }
}
