import Foundation
import SwiftUI
import AppKit

@MainActor
@Observable
class FileSystemViewModel {
    var currentPath: String = NSHomeDirectory()
    var items: [FileItem] = []
    var selectedItems: Set<FileItem> = []
    var viewMode: ViewMode = .list
    var sortOrder: FileSortOrder = .name
    var isLoading: Bool = false
    var errorMessage: String?
    var filterQuery: String = ""

    private let fileManager = FileManager.default

    private var history: [String] = []
    private var historyIndex: Int = -1
    var lastSelectedIndex: Int?

    private var sortedItemsCache: (items: [FileItem], filterQuery: String, sortOrder: FileSortOrder)?
    private func computeSortedItems() -> [FileItem] {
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
                if $0.isDirectory != $1.isDirectory {
                    return $0.isDirectory
                }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
        sortedItemsCache = (sorted, filterQuery, sortOrder)
        return sorted
    }

    enum FileSortOrder: String, CaseIterable {
        case name = "Name"
        case date = "Date"
        case size = "Size"
        case kind = "Kind"
    }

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

    var freeSpace: String {
        do {
            let attrs = try fileManager.attributesOfFileSystem(forPath: currentPath)
            if let freeSpace = attrs[.systemFreeSize] as? Int64 {
                let formatter = ByteCountFormatter()
                formatter.countStyle = .file
                return "\(formatter.string(fromByteCount: freeSpace)) free"
            }
        } catch {
            return "— free"
        }
        return "— free"
    }

    init() {
        pushHistory(currentPath)
        loadContents(at: currentPath)
    }

    func navigateTo(_ path: String) {
        let normalized = path.replacing("//", with: "/")
        guard normalized.hasPrefix("/") else { return }
        currentPath = normalized
        pushHistory(normalized)
        loadContents(at: normalized)
    }

    func goBack() {
        guard canGoBack else { return }
        historyIndex -= 1
        currentPath = history[historyIndex]
        loadContents(at: currentPath)
    }

    func goForward() {
        guard canGoForward else { return }
        historyIndex += 1
        currentPath = history[historyIndex]
        loadContents(at: currentPath)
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

    func loadContents(at path: String) {
        isLoading = true
        errorMessage = nil
        selectedItems.removeAll()

        Task {
            do {
                let urls = try fileManager.contentsOfDirectory(
                    at: URL(fileURLWithPath: path),
                    includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey, .typeIdentifierKey],
                    options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
                )

                let loadedItems = await withTaskGroup(of: FileItem?.self) { group in
                    for url in urls {
                        group.addTask {
                            do {
                                let resourceValues = try url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey, .typeIdentifierKey])
                                let isDir = resourceValues.isDirectory ?? false
                                let size = Int64(resourceValues.fileSize ?? 0)
                                let date = resourceValues.contentModificationDate ?? Date()
                                let iconName = self.iconName(for: url, isDirectory: isDir)

                                return FileItem(
                                    name: url.lastPathComponent,
                                    path: url.path,
                                    isDirectory: isDir,
                                    size: size,
                                    modifiedDate: date,
                                    iconName: iconName
                                )
                            } catch {
                                return nil
                            }
                        }
                    }
                    var items: [FileItem] = []
                    for await item in group {
                        if let item = item {
                            items.append(item)
                        }
                    }
                    return items
                }

                items = loadedItems
                sortedItemsCache = nil
                isLoading = false
            } catch {
                items = []
                sortedItemsCache = nil
                errorMessage = "Cannot access folder: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }

    private nonisolated func iconName(for url: URL, isDirectory: Bool) -> String {
        if isDirectory { return "folder" }
        do {
            let resourceValues = try url.resourceValues(forKeys: [.typeIdentifierKey])
            guard let uti = resourceValues.typeIdentifier else { return "doc" }
            if uti.contains("text") { return "doc.text" }
            if uti.contains("pdf") { return "doc.richtext" }
            if uti.contains("zip") || uti.contains("archive") || uti.contains("compressed") { return "doc.zipper" }
            if uti.contains("image") || uti.contains("photo") || uti.contains("picture") { return "photo" }
            if uti.contains("spreadsheet") || uti.contains("numbers") || uti.contains("excel") { return "tablecells" }
            if uti.contains("presentation") || uti.contains("keynote") || uti.contains("powerpoint") { return "keyboard" }
            if uti.contains("audio") || uti.contains("music") || uti.contains("sound") { return "music.note" }
            if uti.contains("video") || uti.contains("movie") || uti.contains("quicktime") { return "film" }
            if uti.contains("sourcecode") || uti.contains("script") { return "chevron.left.forwardslash.chevron.right" }
            if uti.contains("bookmark") { return "bookmark" }
        } catch {
            print("[FileSystemViewModel] iconName failed: \(error.localizedDescription)")
        }
        return "doc"
    }

    func navigateUp() {
        let url = URL(fileURLWithPath: currentPath).deletingLastPathComponent()
        navigateTo(url.path)
    }

    func openItem(_ item: FileItem) {
        if item.isDirectory {
            navigateTo(item.path)
        }
    }

    func refresh() {
        loadContents(at: currentPath)
    }

    func sortedItems() -> [FileItem] {
        computeSortedItems()
    }

    func selectAll() {
        selectedItems = Set(items)
    }

    func deselectAll() {
        selectedItems.removeAll()
    }

    func deleteSelected() {
        for item in selectedItems {
            do {
                try fileManager.removeItem(atPath: item.path)
            } catch {
                errorMessage = "Could not delete \(item.name): \(error.localizedDescription)"
            }
        }
        selectedItems.removeAll()
        refresh()
    }

    func createFolder(named name: String) {
        let newURL = URL(fileURLWithPath: currentPath).appending(path: name)
        do {
            try fileManager.createDirectory(at: newURL, withIntermediateDirectories: false)
            refresh()
        } catch {
            errorMessage = "Could not create folder: \(error.localizedDescription)"
        }
    }

    func copySelected(to destinationPath: String) {
        let toCopy = selectedItems
        let destURL = URL(fileURLWithPath: destinationPath)
        for item in toCopy {
            let dest = destURL.appendingPathComponent(item.name)
            do {
                try fileManager.copyItem(at: URL(fileURLWithPath: item.path), to: dest)
            } catch {
                errorMessage = "Could not copy \(item.name): \(error.localizedDescription)"
                break
            }
        }
        refresh()
    }

    func moveSelected(to destinationPath: String) {
        let toMove = selectedItems
        let destURL = URL(fileURLWithPath: destinationPath)
        for item in toMove {
            let dest = destURL.appendingPathComponent(item.name)
            do {
                try fileManager.moveItem(at: URL(fileURLWithPath: item.path), to: dest)
            } catch {
                errorMessage = "Could not move \(item.name): \(error.localizedDescription)"
                break
            }
        }
        selectedItems.removeAll()
        refresh()
    }

    func renameItem(_ item: FileItem, to newName: String) {
        let parentURL = URL(fileURLWithPath: item.path).deletingLastPathComponent()
        let newURL = parentURL.appendingPathComponent(newName)
        do {
            try fileManager.moveItem(at: URL(fileURLWithPath: item.path), to: newURL)
            refresh()
        } catch {
            errorMessage = "Could not rename \(item.name): \(error.localizedDescription)"
        }
    }
}
