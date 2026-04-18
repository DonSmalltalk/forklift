import Foundation
import SwiftUI
import Citadel

/// A FileSystemViewModel backed by an SFTP connection instead of local FileManager.
@MainActor
@Observable
class SFTPBrowserViewModel {
    var currentPath: String = "/"
    var items: [FileItem] = []
    var selectedItems: Set<FileItem> = []
    var viewMode: ViewMode = .list
    var sortOrder: FileSystemViewModel.FileSortOrder = .name
    var isLoading: Bool = false
    var errorMessage: String?
    var isConnected: Bool = false
    var filterQuery: String = ""

    let connection: SFTPConnection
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

    init(connection: SFTPConnection) {
        self.connection = connection
    }

    func connect(password: String) async {
        isLoading = true
        errorMessage = nil
        do {
            try await connection.connect(password: password)
            isConnected = true
            pushHistory("/")
            await loadContents(at: "/")
        } catch {
            errorMessage = "Connection failed: \(error.localizedDescription)"
            isConnected = false
        }
        isLoading = false
    }

    func connect(keyPath: String, passphrase: String) async {
        isLoading = true
        errorMessage = nil
        do {
            try await connection.connect(keyPath: keyPath, passphrase: passphrase)
            isConnected = true
            pushHistory("/")
            await loadContents(at: "/")
        } catch {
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

        do {
            let components = try await connection.listDirectory(at: path)
            items = components.map { $0.toFileItem(parentPath: path) }
        } catch {
            items = []
            errorMessage = "Cannot access folder: \(error.localizedDescription)"
        }
        sortedItemsCache = nil
        isLoading = false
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
