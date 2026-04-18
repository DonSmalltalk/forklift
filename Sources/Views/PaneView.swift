import SwiftUI

struct PaneView: View {
    var viewModel: FileSystemViewModel
    let paneLabel: String
    var paneColor: Color = ForkLiftTheme.leftPaneColor
    var onConnect: (() -> Void)?
    var onOpen: ((FileItem) -> Void)?
    var onRename: ((FileItem) -> Void)?
    var onDelete: ((FileItem) -> Void)?
    var onCopy: ((FileItem) -> Void)?
    var onMove: ((FileItem) -> Void)?
    var onDuplicate: ((FileItem) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // Pane header with colored indicator
            HStack {
                Circle()
                    .fill(paneColor)
                    .frame(width: 8, height: 8)
                Text(paneLabel)
                    .font(ForkLiftTheme.paneLabelFont)
                    .foregroundColor(ForkLiftTheme.secondaryText)
                Spacer()
                viewModePicker
                if let onConnect = onConnect {
                    Button(action: onConnect) {
                        Image(systemName: "network")
                            .font(.system(size: 11))
                            .foregroundColor(ForkLiftTheme.secondaryText)
                    }
                    .buttonStyle(.plain)
                    .help("Connect to server")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(NSColor.controlBackgroundColor))

            // Path bar
            PathBarView(
                path: viewModel.currentPath,
                pathComponents: viewModel.pathComponents,
                onNavigate: { path in viewModel.navigateTo(path) }
            )

            Divider()

            // File list or error
            if let error = viewModel.errorMessage {
                errorView(error)
            } else if viewModel.isLoading {
                loadingView
            } else if viewModel.items.isEmpty {
                emptyView
            } else {
                fileListView
            }

            Divider()

            // Status bar
            StatusBarView(
                selectedCount: viewModel.selectedItems.count,
                totalCount: viewModel.items.count,
                selectedSize: viewModel.formattedSelectedSize,
                freeSpace: viewModel.freeSpace
            )
        }
        .frame(minWidth: 350)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private var viewModePicker: some View {
        HStack(spacing: 4) {
            ForEach(ViewMode.allCases) { mode in
                Button(action: { viewModel.viewMode = mode }) {
                    Image(systemName: mode.iconName)
                        .font(.system(size: 11))
                        .foregroundColor(viewModel.viewMode == mode ? .accentColor : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressIndicator()
            Text("Loading...")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 32))
                .foregroundColor(.orange)
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack {
            Spacer()
            Image(systemName: "folder")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("Empty Folder")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var fileListView: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(viewModel.sortedItems().enumerated()), id: \.element.id) { index, item in
                    FileRowView(
                        item: item,
                        viewMode: viewModel.viewMode,
                        isSelected: viewModel.selectedItems.contains(item),
                        onOpen: onOpen,
                        onRename: onRename,
                        onDelete: onDelete,
                        onCopy: onCopy,
                        onMove: onMove,
                        onDuplicate: onDuplicate
                    )
                    .onTapGesture {
                        let modifiers = NSEvent.modifierFlags
                        let isCmd = modifiers.contains(.command)
                        let isShift = modifiers.contains(.shift)

                        if isCmd {
                            if viewModel.selectedItems.contains(item) {
                                viewModel.selectedItems.remove(item)
                            } else {
                                viewModel.selectedItems.insert(item)
                            }
                        } else if isShift, let lastIdx = viewModel.lastSelectedIndex {
                            let sortedItems = viewModel.sortedItems()
                            guard !sortedItems.isEmpty else { return }
                            let start = min(lastIdx, index)
                            let end = min(max(lastIdx, index), sortedItems.count - 1)
                            var newSelection = viewModel.selectedItems
                            for i in start...end {
                                newSelection.insert(sortedItems[i])
                            }
                            viewModel.selectedItems = newSelection
                        } else {
                            viewModel.selectedItems = [item]
                            viewModel.lastSelectedIndex = index
                        }
                    }
                    .onTapGesture(count: 2) {
                        viewModel.openItem(item)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ProgressIndicator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSProgressIndicator {
        let indicator = NSProgressIndicator()
        indicator.style = .spinning
        indicator.startAnimation(nil)
        return indicator
    }

    func updateNSView(_ nsView: NSProgressIndicator, context: Context) {}
}
