import Foundation

struct FileItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let path: String
    let isDirectory: Bool
    let size: Int64
    let modifiedDate: Date
    let iconName: String

    var formattedSize: String {
        if isDirectory { return "--" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }

    var formattedDate: String {
        modifiedDate.formatted(date: .abbreviated, time: .shortened)
    }
}

extension FileItem {
    static func mockFiles() -> [FileItem] {
        let now = Date()
        return [
            FileItem(name: "Documents", path: "/Users/Documents", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-86400), iconName: "folder"),
            FileItem(name: "Downloads", path: "/Users/Downloads", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-172800), iconName: "arrow.down.circle"),
            FileItem(name: "Pictures", path: "/Users/Pictures", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-259200), iconName: "photo"),
            FileItem(name: "readme.txt", path: "/Users/readme.txt", isDirectory: false, size: 2048, modifiedDate: now.addingTimeInterval(-3600), iconName: "doc.text"),
            FileItem(name: "notes.md", path: "/Users/notes.md", isDirectory: false, size: 512, modifiedDate: now.addingTimeInterval(-7200), iconName: "doc.richtext"),
            FileItem(name: "backup.zip", path: "/Users/backup.zip", isDirectory: false, size: 52_428_800, modifiedDate: now.addingTimeInterval(-86400), iconName: "doc.zipper"),
        ]
    }

    static func mockFolderContents() -> [FileItem] {
        let now = Date()
        return [
            FileItem(name: "Projects", path: "/Users/Documents/Projects", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-86400 * 3), iconName: "folder"),
            FileItem(name: "Reports", path: "/Users/Documents/Reports", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-86400 * 5), iconName: "folder"),
            FileItem(name: "Budget 2026.xlsx", path: "/Users/Documents/Budget 2026.xlsx", isDirectory: false, size: 45_000, modifiedDate: now.addingTimeInterval(-86400), iconName: "tablecells"),
            FileItem(name: "Meeting Notes.txt", path: "/Users/Documents/Meeting Notes.txt", isDirectory: false, size: 12_288, modifiedDate: now.addingTimeInterval(-7200), iconName: "doc.text"),
            FileItem(name: "Presentation.key", path: "/Users/Documents/Presentation.key", isDirectory: false, size: 8_388_608, modifiedDate: now.addingTimeInterval(-172800), iconName: "keyboard"),
            FileItem(name: "Archive", path: "/Users/Documents/Archive", isDirectory: true, size: 0, modifiedDate: now.addingTimeInterval(-86400 * 10), iconName: "folder"),
        ]
    }
}
