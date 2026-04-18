import Foundation
import SwiftUI

/// A browser ViewModel backed by an FTP connection.
@MainActor
@Observable
class FTPBrowserViewModel {
    var currentPath: String = "/"
    var items: [FileItem] = []
    var selectedItems: Set<FileItem> = []
    var viewMode: ViewMode = .list
    var sortOrder: FileSystemViewModel.FileSortOrder = .name
    var isLoading: Bool = false
    var errorMessage: String?
    var isConnected: Bool = false
    var filterQuery: String = ""

    let connection: FTPConnection
    private var history: [String] = []
    private var historyIndex: Int = -1
    var lastSelectedIndex: Int?
    private var navigationTask: Task<Void, Never>?

    private var sortedItemsCache: (items: [FileItem], filterQuery: String, sortOrder: FileSystemViewModel.FileSortOrder)?

    var canGoBack: Bool { historyIndex > 0 }
    var canGoForward: Bool { historyIndex < history.count - 1 }

    var pathComponents: [String] {
        let path = currentPath.replacing("//", with: "/")
        if path == "/" { return [] }
        return path.split(separator: "/").map(String.init)
    }

    var totalSelectedSize: Int64 {
        selectedItems.reduce(0) { $0 + $1.size }
    }

    var formattedSelectedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: totalSelectedSize)
    }

    var freeSpace: String { "—" }

    init(connection: FTPConnection) {
        self.connection = connection
    }

    func connect() async {
        isLoading = true
        errorMessage = nil
        print("[FTP] Starting connection to \(connection.server):\(connection.port)...")
        do {
            try await connection.connect()
            isConnected = true
            print("[FTP] Connected successfully!")
            pushHistory("/")
            await loadContents(at: "/")
        } catch {
            print("[FTP] Connection failed: \(error)")
            errorMessage = "Connection failed: \(error.localizedDescription)"
            isConnected = false
        }
        isLoading = false
    }

    func disconnect() async {
        await connection.disconnect()
        isConnected = false
        items = []
        currentPath = "/"
    }

    func navigateTo(_ path: String) {
        let normalized = path.replacing("//", with: "/")
        navigationTask?.cancel()
        currentPath = normalized
        pushHistory(normalized)
        navigationTask = Task { await loadContents(at: normalized) }
    }

    func goBack() {
        guard canGoBack else { return }
        historyIndex -= 1
        currentPath = history[historyIndex]
        navigationTask?.cancel()
        navigationTask = Task { await loadContents(at: currentPath) }
    }

    func goForward() {
        guard canGoForward else { return }
        historyIndex += 1
        currentPath = history[historyIndex]
        navigationTask?.cancel()
        navigationTask = Task { await loadContents(at: currentPath) }
    }

    private func pushHistory(_ path: String) {
        if historyIndex < history.count - 1 {
            history = Array(history.prefix(historyIndex + 1))
        }
        if history.last != path {
            history.append(path)
        }
        historyIndex = history.count - 1
    }

    func loadContents(at path: String) async {
        isLoading = true
        errorMessage = nil
        selectedItems.removeAll()
        print("[FTP] Loading directory: \(path)...")

        do {
            let components = try await connection.listDirectory(at: path)
            print("[FTP] Got \(components.count) items")
            items = components.map { component in
                FileItem(
                    name: component.name,
                    path: path == "/" ? "/\(component.name)" : "\(path)/\(component.name)",
                    isDirectory: component.isDirectory,
                    size: component.size,
                    modifiedDate: Date(),
                    iconName: iconName(for: component)
                )
            }
            // Empty folders are not errors - don't set errorMessage
        } catch {
            print("[FTP] Failed to list directory: \(error)")
            items = []
            errorMessage = "Cannot access folder: \(error.localizedDescription)"
        }
        sortedItemsCache = nil
        isLoading = false
    }

    private func iconName(for component: FTPPathComponent) -> String {
        if component.isDirectory { return "folder" }
        let ext = URL(fileURLWithPath: component.name).pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.richtext"
        case "zip", "tar", "gz", "rar", "7z": return "doc.zipper"
        case "txt", "md", "rtf", "doc", "docx": return "doc.text"
        case "jpg", "jpeg", "png", "gif", "webp", "tiff", "bmp", "heic": return "photo"
        case "mp3", "wav", "m4a", "flac", "aac", "ogg": return "music.note"
        case "mp4", "mov", "avi", "mkv", "wmv", "m4v": return "film"
        case "swift", "py", "js", "ts", "rb", "go", "rs", "java", "c", "cpp", "h": return "chevron.left.forwardslash.chevron.right"
        default: return "doc"
        }
    }

    func navigateUp() {
        let components = currentPath.split(separator: "/")
        if components.count > 1 {
            let parent = "/" + components.dropLast().joined(separator: "/")
            navigateTo(parent.isEmpty ? "/" : parent)
        } else {
            navigateTo("/")
        }
    }

    func openItem(_ item: FileItem) {
        if item.isDirectory {
            navigateTo(item.path)
        }
    }

    func refresh() {
        Task { await loadContents(at: currentPath) }
    }

    func sortedItems() -> [FileItem] {
        if let cache = sortedItemsCache,
           cache.items.count == items.count,
           cache.filterQuery == filterQuery,
           cache.sortOrder == sortOrder {
            return cache.items
        }
        let filtered = filterQuery.isEmpty ? items : items.filter {
            $0.name.localizedCaseInsensitiveContains(filterQuery)
        }
        let sorted: [FileItem]
        switch sortOrder {
        case .name:
            sorted = filtered.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .date:
            sorted = filtered.sorted { $0.modifiedDate > $1.modifiedDate }
        case .size:
            sorted = filtered.sorted { $0.size < $1.size }
        case .kind:
            sorted = filtered.sorted {
                if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
        sortedItemsCache = (sorted, filterQuery, sortOrder)
        return sorted
    }

    func selectAll() { selectedItems = Set(items) }
    func deselectAll() { selectedItems.removeAll() }

    func deleteSelected() async {
        guard !selectedItems.isEmpty else { return }
        let toDelete = selectedItems
        selectedItems.removeAll()
        var failedItems: [String] = []
        for item in toDelete {
            do {
                try await connection.deleteItem(at: item.path, isDirectory: item.isDirectory)
            } catch {
                failedItems.append(item.name)
            }
        }
        if !failedItems.isEmpty {
            errorMessage = "Delete failed for: \(failedItems.joined(separator: ", "))"
        }
        await loadContents(at: currentPath)
    }

    func createFolder(named name: String) async {
        let newPath = currentPath.hasSuffix("/") ? "\(currentPath)\(name)" : "\(currentPath)/\(name)"
        do {
            try await connection.createFolder(at: newPath)
            await loadContents(at: currentPath)
        } catch {
            errorMessage = "Create folder failed: \(error.localizedDescription)"
        }
    }

    func copySelected(to destinationPath: String) async {
        let toCopy = selectedItems
        for item in toCopy {
            let dest = destinationPath.hasSuffix("/") ? "\(destinationPath)\(item.name)" : "\(destinationPath)/\(item.name)"
            do {
                try await connection.copyItem(from: item.path, to: dest, isDirectory: item.isDirectory)
            } catch {
                errorMessage = "Copy failed for \(item.name): \(error.localizedDescription)"
                break
            }
        }
    }

    func moveSelected(to destinationPath: String) async {
        let toMove = selectedItems
        for item in toMove {
            let dest = destinationPath.hasSuffix("/") ? "\(destinationPath)\(item.name)" : "\(destinationPath)/\(item.name)"
            do {
                try await connection.moveItem(from: item.path, to: dest, isDirectory: item.isDirectory)
            } catch {
                errorMessage = "Move failed for \(item.name): \(error.localizedDescription)"
                break
            }
        }
        selectedItems.removeAll()
    }

    func renameItem(_ item: FileItem, to newName: String) async {
        let parentURL = URL(fileURLWithPath: item.path).deletingLastPathComponent()
        let newPath = parentURL.appendingPathComponent(newName).path
        do {
            try await connection.moveItem(from: item.path, to: newPath, isDirectory: item.isDirectory)
            await loadContents(at: currentPath)
        } catch {
            errorMessage = "Rename failed: \(error.localizedDescription)"
        }
    }

    func duplicateItem(_ item: FileItem) async {
        let sourceURL = URL(fileURLWithPath: item.name)
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension
        let copyName = ext.isEmpty ? "\(baseName) copy" : "\(baseName) copy.\(ext)"
        let destURL = URL(fileURLWithPath: currentPath).appendingPathComponent(copyName)
        let dest = destURL.path
        do {
            try await connection.copyItem(from: item.path, to: dest, isDirectory: item.isDirectory)
            await loadContents(at: currentPath)
        } catch {
            errorMessage = "Duplicate failed: \(error.localizedDescription)"
        }
    }
}
