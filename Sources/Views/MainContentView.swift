import SwiftUI

struct MainContentView: View {
    @State private var leftPaneVM = FileSystemViewModel()
    @State private var rightPaneVM = FileSystemViewModel()
    @State private var sidebarVM = SidebarViewModel()
    @State private var previewVM = PreviewPaneViewModel()

    @State private var showPreviewPane = true
    @State private var showSidebar = true
    @State private var activePane: Pane = .left

    // Per-pane SFTP state
    @State private var leftSFTPVM: SFTPBrowserViewModel?
    @State private var rightSFTPVM: SFTPBrowserViewModel?
    @State private var leftIsSFTP: Bool = false
    @State private var rightIsSFTP: Bool = false

    // Per-pane FTP state
    @State private var leftFTPM: FTPBrowserViewModel?
    @State private var rightFTPM: FTPBrowserViewModel?
    @State private var leftIsFTP: Bool = false
    @State private var rightIsFTP: Bool = false

    // Connect panel
    @State private var showConnectPanel = false
    @State private var connectTargetPane: Pane = .left

    // New folder dialog
    @State private var showNewFolderDialog = false
    @State private var newFolderName = ""

    // Rename dialog
    @State private var showRenameDialog = false
    @State private var renameItem: FileItem?
    @State private var renameNewName = ""

    // Search
    @State private var showSearch = false
    @State private var searchText = ""

    enum Pane { case left, right }

    var body: some View {
        contentView
            .sheet(isPresented: $showConnectPanel) {
                ConnectPanelView(isPresented: $showConnectPanel) { conn, keyPath, passphrase in
                    await handleConnect(conn, keyPath: keyPath, passphrase: passphrase, targetPane: connectTargetPane)
                }
            }
            .overlay(alignment: .top) { searchOverlayView }
    }

    private var contentView: some View {
        dialogsView
    }

    private var dialogsView: some View {
        notificationsView
            .alert("New Folder", isPresented: $showNewFolderDialog) {
                TextField("Folder name", text: $newFolderName)
                Button("Cancel", role: .cancel) { newFolderName = "" }
                Button("Create") {
                    Task {
                        await activeBrowser.createFolderAsync(name: newFolderName)
                        newFolderName = ""
                    }
                }
            } message: {
                Text("Enter a name for the new folder.")
            }
            .alert("Rename", isPresented: $showRenameDialog) {
                TextField("New name", text: $renameNewName)
                Button("Cancel", role: .cancel) {
                    renameItem = nil
                    renameNewName = ""
                }
                Button("Rename") {
                    if let item = renameItem {
                        Task {
                            await activeBrowser.renameItem(item, to: renameNewName)
                            renameItem = nil
                            renameNewName = ""
                        }
                    }
                }
            } message: {
                Text("Enter a new name for '\(renameItem?.name ?? "")'.")
            }
    }

    @ViewBuilder
    private var notificationsView: some View {
        navigationView
            .onReceive(NotificationCenter.default.publisher(for: .newFolderRequested)) { _ in
                showNewFolderDialog = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .deleteRequested)) { _ in
                deleteSelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .renameRequested)) { _ in
                if let item = activeBrowser.selectedItems.first {
                    showRenameDialog = true
                    renameItem = item
                    renameNewName = item.name
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .duplicateRequested)) { _ in
                if let item = activeBrowser.selectedItems.first {
                    Task { await activeBrowser.duplicateItem(item) }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .copyToOpposite)) { _ in
                copySelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .moveToOpposite)) { _ in
                moveSelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .viewModeChanged)) { notification in
                if let mode = notification.object as? ViewMode {
                    setActiveBrowserViewMode(mode)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .togglePreviewPane)) { _ in
                showPreviewPane.toggle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .toggleSidebar)) { _ in
                showSidebar.toggle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .connectToServerRequested)) { _ in
                connectTargetPane = activePane
                showConnectPanel = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .disconnectRequested)) { _ in
                disconnectPane(activePane)
            }
            .onReceive(NotificationCenter.default.publisher(for: .openRequested)) { _ in
                if let item = activeBrowser.selectedItems.first {
                    activeBrowser.navigateTo(item.path)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .openWithRequested)) { _ in
                print("[MainContentView] Open With not yet implemented")
            }
            .onReceive(NotificationCenter.default.publisher(for: .newFileRequested)) { _ in
                print("[MainContentView] New File not yet implemented")
            }
    }

    private var navigationView: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            mainContent
        }
        .toolbar { toolbarContent }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button(action: copySelection) {
                Image(systemName: "doc.on.doc")
            }
            .help("Copy to opposite pane")

            Button(action: moveSelection) {
                Image(systemName: "arrow.right")
            }
            .help("Move to opposite pane")

            Button(action: deleteSelection) {
                Image(systemName: "trash")
            }
            .help("Delete selected")

            Divider()

            Button(action: { showPreviewPane.toggle() }) {
                Image(systemName: "sidebar.right")
                    .foregroundColor(showPreviewPane ? .accentColor : .secondary)
            }
            .help("Toggle Preview Pane")

            Button(action: { showSearch.toggle() }) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(showSearch ? .accentColor : .secondary)
            }
            .help("Search")
        }
    }

    @ViewBuilder
    private var searchOverlayView: some View {
        if showSearch { searchOverlay }
    }

    private var searchOverlay: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("Filter...", text: $searchText)
                .textFieldStyle(.plain)
                .onChange(of: searchText) { _, newValue in
                    setActiveBrowserFilterQuery(newValue)
                }
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                    setActiveBrowserFilterQuery("")
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(Color(NSColor.windowBackgroundColor).opacity(0.95))
        .cornerRadius(8)
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            if showSidebar {
                SidebarView(
                    viewModel: sidebarVM,
                    onNavigate: { path in
                        activeBrowser.navigateTo(path)
                    },
                    onConnect: {
                        connectTargetPane = activePane
                        showConnectPanel = true
                    }
                )
                .frame(width: 240)

                Divider()
            }

            HStack(spacing: 0) {
                paneContainer(.left)

                Divider()

                paneContainer(.right)

                if showPreviewPane {
                    Divider()
                    PreviewPaneView(viewModel: previewVM)
                }
            }
        }
    }

    @ViewBuilder
    private func paneContainer(_ pane: Pane) -> some View {
        let paneColor = pane == .left ? ForkLiftTheme.leftPaneColor : ForkLiftTheme.rightPaneColor

        if pane == .left ? leftIsSFTP : rightIsSFTP {
            if let vm = pane == .left ? leftSFTPVM : rightSFTPVM {
                SFTPPaneView(viewModel: vm, paneLabel: pane == .left ? "Left" : "Right", paneColor: paneColor, onDisconnect: {
                    disconnectPane(pane)
                }, onOpen: { item in
                    vm.openItem(item)
                }, onRename: { item in
                    showRenameDialog = true
                    renameItem = item
                    renameNewName = item.name
                }, onDelete: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.deleteSelected()
                        vm.selectedItems = originalSelection
                    }
                }, onCopy: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.copySelected(to: vm.currentPath)
                        vm.selectedItems = originalSelection
                    }
                }, onMove: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.moveSelected(to: vm.currentPath)
                        vm.selectedItems = originalSelection
                    }
                }, onDuplicate: { item in
                    Task {
                        let sourceURL = URL(fileURLWithPath: item.name)
                        let baseName = sourceURL.deletingPathExtension().lastPathComponent
                        let ext = sourceURL.pathExtension
                        let copyName = ext.isEmpty ? "\(baseName) copy" : "\(baseName) copy.\(ext)"
                        let destPath = vm.currentPath.hasSuffix("/") ? "\(vm.currentPath)\(copyName)" : "\(vm.currentPath)/\(copyName)"
                        await vm.copySelected(to: destPath)
                    }
                })
                .frame(maxWidth: .infinity)
                .background(activePane == pane ? paneColor.opacity(0.04) : Color.clear)
                .onTapGesture { activePane = pane }
            }
        } else if pane == .left ? leftIsFTP : rightIsFTP {
            if let vm = pane == .left ? leftFTPM : rightFTPM {
                FTPPaneView(viewModel: vm, paneLabel: pane == .left ? "Left" : "Right", paneColor: paneColor, onDisconnect: {
                    disconnectPane(pane)
                }, onOpen: { item in
                    vm.openItem(item)
                }, onRename: { item in
                    showRenameDialog = true
                    renameItem = item
                    renameNewName = item.name
                }, onDelete: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.deleteSelected()
                        vm.selectedItems = originalSelection
                    }
                }, onCopy: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.copySelected(to: vm.currentPath)
                        vm.selectedItems = originalSelection
                    }
                }, onMove: { item in
                    Task {
                        let originalSelection = vm.selectedItems
                        vm.selectedItems = [item]
                        await vm.moveSelected(to: vm.currentPath)
                        vm.selectedItems = originalSelection
                    }
                }, onDuplicate: { item in
                    Task {
                        let sourceURL = URL(fileURLWithPath: item.name)
                        let baseName = sourceURL.deletingPathExtension().lastPathComponent
                        let ext = sourceURL.pathExtension
                        let copyName = ext.isEmpty ? "\(baseName) copy" : "\(baseName) copy.\(ext)"
                        let destPath = vm.currentPath.hasSuffix("/") ? "\(vm.currentPath)\(copyName)" : "\(vm.currentPath)/\(copyName)"
                        await vm.copySelected(to: destPath)
                    }
                })
                .frame(maxWidth: .infinity)
                .background(activePane == pane ? paneColor.opacity(0.04) : Color.clear)
                .onTapGesture { activePane = pane }
            }
        } else {
            let localVM = pane == .left ? leftPaneVM : rightPaneVM
            PaneView(viewModel: localVM, paneLabel: pane == .left ? "Left" : "Right", paneColor: paneColor, onConnect: {
                connectTargetPane = pane
                showConnectPanel = true
            }, onOpen: { item in
                localVM.openItem(item)
            }, onRename: { item in
                showRenameDialog = true
                renameItem = item
                renameNewName = item.name
            }, onDelete: { item in
                let originalSelection = localVM.selectedItems
                localVM.selectedItems = [item]
                localVM.deleteSelected()
                localVM.selectedItems = originalSelection
            }, onCopy: { item in
                let originalSelection = localVM.selectedItems
                localVM.selectedItems = [item]
                copySelection()
                localVM.selectedItems = originalSelection
            }, onMove: { item in
                let originalSelection = localVM.selectedItems
                localVM.selectedItems = [item]
                moveSelection()
                localVM.selectedItems = originalSelection
            }, onDuplicate: { item in
                Task {
                    let sourceURL = URL(fileURLWithPath: item.name)
                    let baseName = sourceURL.deletingPathExtension().lastPathComponent
                    let ext = sourceURL.pathExtension
                    let copyName = ext.isEmpty ? "\(baseName) copy" : "\(baseName) copy.\(ext)"
                    let destURL = URL(fileURLWithPath: localVM.currentPath).appendingPathComponent(copyName)
                    do {
                        try FileManager.default.copyItem(atPath: item.path, toPath: destURL.path)
                        await MainActor.run { localVM.refresh() }
                    } catch {
                        print("[MainContentView] Duplicate failed: \(error.localizedDescription)")
                    }
                }
            })
            .frame(maxWidth: .infinity)
            .background(activePane == pane ? paneColor.opacity(0.04) : Color.clear)
            .onTapGesture { activePane = pane }
        }
    }

    private func disconnectPane(_ pane: Pane) {
        if pane == .left {
            if leftIsSFTP { leftSFTPVM = nil; leftIsSFTP = false }
            else if leftIsFTP { leftFTPM = nil; leftIsFTP = false }
        } else {
            if rightIsSFTP { rightSFTPVM = nil; rightIsSFTP = false }
            else if rightIsFTP { rightFTPM = nil; rightIsFTP = false }
        }
    }

    private var activeBrowser: Browser {
        switch activePane {
        case .left:
            if leftIsSFTP, let vm = leftSFTPVM { return .sftp(vm) }
            if leftIsFTP, let vm = leftFTPM { return .ftp(vm) }
            return .local(leftPaneVM)
        case .right:
            if rightIsSFTP, let vm = rightSFTPVM { return .sftp(vm) }
            if rightIsFTP, let vm = rightFTPM { return .ftp(vm) }
            return .local(rightPaneVM)
        }
    }

    private var oppositePanePath: String {
        switch activePane {
        case .left:
            if rightIsSFTP { return rightSFTPVM?.currentPath ?? "/" }
            if rightIsFTP { return rightFTPM?.currentPath ?? "/" }
            return rightPaneVM.currentPath
        case .right:
            if leftIsSFTP { return leftSFTPVM?.currentPath ?? "/" }
            if leftIsFTP { return leftFTPM?.currentPath ?? "/" }
            return leftPaneVM.currentPath
        }
    }

    private func setActiveBrowserFilterQuery(_ query: String) {
        switch activePane {
        case .left:
            if leftIsSFTP { leftSFTPVM?.filterQuery = query }
            else if leftIsFTP { leftFTPM?.filterQuery = query }
            else { leftPaneVM.filterQuery = query }
        case .right:
            if rightIsSFTP { rightSFTPVM?.filterQuery = query }
            else if rightIsFTP { rightFTPM?.filterQuery = query }
            else { rightPaneVM.filterQuery = query }
        }
    }

    private func setActiveBrowserViewMode(_ mode: ViewMode) {
        switch activePane {
        case .left:
            if leftIsSFTP { leftSFTPVM?.viewMode = mode }
            else if leftIsFTP { leftFTPM?.viewMode = mode }
            else { leftPaneVM.viewMode = mode }
        case .right:
            if rightIsSFTP { rightSFTPVM?.viewMode = mode }
            else if rightIsFTP { rightFTPM?.viewMode = mode }
            else { rightPaneVM.viewMode = mode }
        }
    }

    private var toolbar: some View {
        HStack(spacing: 6) {
            toolbarButton(icon: "arrow.left", help: "Back", action: activeBrowser.goBack, disabled: !activeBrowser.canGoBack)
            toolbarButton(icon: "arrow.right", help: "Forward", action: activeBrowser.goForward, disabled: !activeBrowser.canGoForward)
            toolbarButton(icon: "arrow.up", help: "Parent Folder", action: activeBrowser.navigateUp, disabled: false)
            toolbarButton(icon: "arrow.clockwise", help: "Refresh", action: activeBrowser.refresh, disabled: false)
            toolbarButton(icon: "folder.badge.plus", help: "New Folder", action: { showNewFolderDialog = true }, disabled: false)

            Divider().frame(height: 18)

            ForkLiftTextLogo()

            Divider().frame(height: 18)

            Spacer()

            toolbarButton(icon: "gear", help: "Preferences", action: { showPreferences() }, disabled: false)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(ForkLiftTheme.toolbarBackground)
    }

    private func toolbarButton(icon: String, help: String, action: @escaping () -> Void, disabled: Bool) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(disabled ? ForkLiftTheme.tertiaryText : ForkLiftTheme.secondaryText)
                .frame(width: 28, height: 24)
                .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .help(help)
    }

    private func handleConnect(_ conn: ConnectionItem, keyPath: String, passphrase: String, targetPane: Pane) async {
        switch conn.protocol_ {
        case .sftp:
            await connectSFTP(conn, keyPath: keyPath, passphrase: passphrase, to: targetPane)
        case .ftp, .ftpTLS:
            await connectFTP(conn, to: targetPane)
        default:
            break // SMB/AFP not yet implemented
        }
    }

    private func connectSFTP(_ conn: ConnectionItem, keyPath: String, passphrase: String, to pane: Pane) async {
        let sftpConn = SFTPConnection(
            server: conn.server,
            port: conn.port,
            username: conn.username
        )
        let vm = SFTPBrowserViewModel(connection: sftpConn)

        if conn.useKey && !keyPath.isEmpty {
            await vm.connect(keyPath: keyPath, passphrase: passphrase)
        } else {
            await vm.connect(password: conn.password)
        }

        if vm.isConnected {
            switch pane {
            case .left:
                leftSFTPVM = vm; leftIsSFTP = true; leftIsFTP = false
            case .right:
                rightSFTPVM = vm; rightIsSFTP = true; rightIsFTP = false
            }
        }
    }

    private func connectFTP(_ conn: ConnectionItem, to pane: Pane) async {
        let ftpConn = FTPConnection(
            server: conn.server,
            port: conn.port,
            username: conn.username,
            password: conn.password,
            isAnonymous: conn.isAnonymous
        )
        let vm = FTPBrowserViewModel(connection: ftpConn)
        await vm.connect()

        if vm.isConnected {
            switch pane {
            case .left:
                leftFTPM = vm; leftIsFTP = true; leftIsSFTP = false
            case .right:
                rightFTPM = vm; rightIsFTP = true; rightIsSFTP = false
            }
        }
    }

    private func copySelection() {
        let browser = activeBrowser
        let items = browser.selectedItems
        guard !items.isEmpty else { return }
        let sourcePane = activePane
        let destPath = oppositePanePath
        let destPane: Pane = sourcePane == .left ? .right : .left
        Task {
            await browser.copySelected(to: destPath)
            refreshPane(destPane)
        }
    }

    private func moveSelection() {
        let browser = activeBrowser
        let items = browser.selectedItems
        guard !items.isEmpty else { return }
        let sourcePane = activePane
        let destPath = oppositePanePath
        let destPane: Pane = sourcePane == .left ? .right : .left
        Task {
            await browser.moveSelected(to: destPath)
            refreshPane(destPane)
        }
    }

    private func refreshPane(_ pane: Pane) {
        switch pane {
        case .left:
            if leftIsSFTP { leftSFTPVM?.refresh() }
            else if leftIsFTP { leftFTPM?.refresh() }
            else { leftPaneVM.refresh() }
        case .right:
            if rightIsSFTP { rightSFTPVM?.refresh() }
            else if rightIsFTP { rightFTPM?.refresh() }
            else { rightPaneVM.refresh() }
        }
    }

    private func showPreferences() {
        print("[MainContentView] Preferences clicked - not yet implemented")
    }

    private func deleteSelection() {
        let browser = activeBrowser
        let items = browser.selectedItems
        guard !items.isEmpty else { return }
        Task { await browser.deleteSelectedAsync() }
    }
}

// MARK: - Browser enum

@MainActor
enum Browser {
    case local(FileSystemViewModel)
    case sftp(SFTPBrowserViewModel)
    case ftp(FTPBrowserViewModel)

    var selectedItems: Set<FileItem> {
        switch self {
        case .local(let vm): return vm.selectedItems
        case .sftp(let vm): return vm.selectedItems
        case .ftp(let vm): return vm.selectedItems
        }
    }

    var canGoBack: Bool {
        switch self {
        case .local(let vm): return vm.canGoBack
        case .sftp(let vm): return vm.canGoBack
        case .ftp(let vm): return vm.canGoBack
        }
    }

    var canGoForward: Bool {
        switch self {
        case .local(let vm): return vm.canGoForward
        case .sftp(let vm): return vm.canGoForward
        case .ftp(let vm): return vm.canGoForward
        }
    }

    func goBack() {
        switch self {
        case .local(let vm): vm.goBack()
        case .sftp(let vm): vm.goBack()
        case .ftp(let vm): vm.goBack()
        }
    }

    func goForward() {
        switch self {
        case .local(let vm): vm.goForward()
        case .sftp(let vm): vm.goForward()
        case .ftp(let vm): vm.goForward()
        }
    }

    func navigateUp() {
        switch self {
        case .local(let vm): vm.navigateUp()
        case .sftp(let vm): vm.navigateUp()
        case .ftp(let vm): vm.navigateUp()
        }
    }

    func refresh() {
        switch self {
        case .local(let vm): vm.refresh()
        case .sftp(let vm): vm.refresh()
        case .ftp(let vm): vm.refresh()
        }
    }

    func deleteSelectedAsync() async {
        switch self {
        case .local(let vm): vm.deleteSelected()
        case .sftp(let vm): await vm.deleteSelected()
        case .ftp(let vm): await vm.deleteSelected()
        }
    }

    func navigateTo(_ path: String) {
        switch self {
        case .local(let vm): vm.navigateTo(path)
        case .sftp(let vm): vm.navigateTo(path)
        case .ftp(let vm): vm.navigateTo(path)
        }
    }

    func createFolder(name: String) {
        Task { await createFolderAsync(name: name) }
    }

    func createFolderAsync(name: String) async {
        switch self {
        case .local(let vm): vm.createFolder(named: name)
        case .sftp(let vm): await vm.createFolder(named: name)
        case .ftp(let vm): await vm.createFolder(named: name)
        }
    }

    func copySelected(to destinationPath: String) async {
        switch self {
        case .local(let vm): vm.copySelected(to: destinationPath)
        case .sftp(let vm): await vm.copySelected(to: destinationPath)
        case .ftp(let vm): await vm.copySelected(to: destinationPath)
        }
    }

    func moveSelected(to destinationPath: String) async {
        switch self {
        case .local(let vm): vm.moveSelected(to: destinationPath)
        case .sftp(let vm): await vm.moveSelected(to: destinationPath)
        case .ftp(let vm): await vm.moveSelected(to: destinationPath)
        }
    }

    func renameItem(_ item: FileItem, to newName: String) async {
        switch self {
        case .local(let vm): vm.renameItem(item, to: newName)
        case .sftp(let vm): await vm.renameItem(item, to: newName)
        case .ftp(let vm): await vm.renameItem(item, to: newName)
        }
    }

    func duplicateItem(_ item: FileItem) async {
        switch self {
        case .local(let vm):
            let sourceURL = URL(fileURLWithPath: item.name)
            let baseName = sourceURL.deletingPathExtension().lastPathComponent
            let ext = sourceURL.pathExtension
            let copyName = ext.isEmpty ? "\(baseName) copy" : "\(baseName) copy.\(ext)"
            let destURL = URL(fileURLWithPath: vm.currentPath).appendingPathComponent(copyName)
            do {
                try FileManager.default.copyItem(atPath: item.path, toPath: destURL.path)
                vm.refresh()
            } catch {
                print("[Browser] Duplicate failed: \(error.localizedDescription)")
            }
        case .sftp(let vm):
            await vm.duplicateItem(item)
        case .ftp(let vm):
            await vm.duplicateItem(item)
        }
    }
}

// MARK: - SFTP Pane View

struct SFTPPaneView: View {
    var viewModel: SFTPBrowserViewModel
    let paneLabel: String
    var paneColor: Color = ForkLiftTheme.leftPaneColor
    var onDisconnect: () -> Void
    var onOpen: ((FileItem) -> Void)?
    var onRename: ((FileItem) -> Void)?
    var onDelete: ((FileItem) -> Void)?
    var onCopy: ((FileItem) -> Void)?
    var onMove: ((FileItem) -> Void)?
    var onDuplicate: ((FileItem) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            paneHeader

            PathBarView(
                path: viewModel.currentPath,
                pathComponents: viewModel.pathComponents,
                onNavigate: { path in viewModel.navigateTo(path) }
            )

            Divider()

            contentView

            Divider()

            StatusBarView(
                selectedCount: viewModel.selectedItems.count,
                totalCount: viewModel.items.count,
                selectedSize: viewModel.formattedSelectedSize,
                freeSpace: viewModel.freeSpace
            )
        }
        .frame(minWidth: 350)
        .background(ForkLiftTheme.paneBackground)
    }

    private var paneHeader: some View {
        HStack {
            Circle().fill(paneColor).frame(width: 8, height: 8)
            Text(paneLabel).font(ForkLiftTheme.paneLabelFont).foregroundColor(ForkLiftTheme.secondaryText)
            Spacer()
            viewModePicker
            Button(action: onDisconnect) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(ForkLiftTheme.tertiaryText)
            }
            .buttonStyle(.plain)
            .help("Disconnect")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var viewModePicker: some View {
        HStack(spacing: 4) {
            ForEach(ViewMode.allCases) { mode in
                Button(action: { viewModel.viewMode = mode }) {
                    Image(systemName: mode.iconName)
                        .font(.system(size: 11))
                        .foregroundColor(viewModel.viewMode == mode ? paneColor : ForkLiftTheme.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading {
            loadingView
        } else if let error = viewModel.errorMessage {
            errorView(error)
        } else if viewModel.items.isEmpty {
            emptyView
        } else {
            fileListView
        }
    }

    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressIndicator()
            Text("Connecting...")
                .font(.system(size: 12))
                .foregroundColor(ForkLiftTheme.secondaryText)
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
                .foregroundColor(ForkLiftTheme.secondaryText)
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
                .foregroundColor(ForkLiftTheme.secondaryText)
            Text("Empty Folder")
                .font(.system(size: 12))
                .foregroundColor(ForkLiftTheme.secondaryText)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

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

// MARK: - FTP Pane View

struct FTPPaneView: View {
    var viewModel: FTPBrowserViewModel
    let paneLabel: String
    var paneColor: Color = ForkLiftTheme.rightPaneColor
    var onDisconnect: () -> Void
    var onOpen: ((FileItem) -> Void)?
    var onRename: ((FileItem) -> Void)?
    var onDelete: ((FileItem) -> Void)?
    var onCopy: ((FileItem) -> Void)?
    var onMove: ((FileItem) -> Void)?
    var onDuplicate: ((FileItem) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            paneHeader

            PathBarView(
                path: viewModel.currentPath,
                pathComponents: viewModel.pathComponents,
                onNavigate: { path in viewModel.navigateTo(path) }
            )

            Divider()

            contentView

            Divider()

            StatusBarView(
                selectedCount: viewModel.selectedItems.count,
                totalCount: viewModel.items.count,
                selectedSize: viewModel.formattedSelectedSize,
                freeSpace: viewModel.freeSpace
            )
        }
        .frame(minWidth: 350)
        .background(ForkLiftTheme.paneBackground)
    }

    private var paneHeader: some View {
        HStack {
            Circle().fill(paneColor).frame(width: 8, height: 8)
            Text(paneLabel).font(ForkLiftTheme.paneLabelFont).foregroundColor(ForkLiftTheme.secondaryText)
            Spacer()
            viewModePicker
            Button(action: onDisconnect) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(ForkLiftTheme.tertiaryText)
            }
            .buttonStyle(.plain)
            .help("Disconnect")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var viewModePicker: some View {
        HStack(spacing: 4) {
            ForEach(ViewMode.allCases) { mode in
                Button(action: { viewModel.viewMode = mode }) {
                    Image(systemName: mode.iconName)
                        .font(.system(size: 11))
                        .foregroundColor(viewModel.viewMode == mode ? paneColor : ForkLiftTheme.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading {
            loadingView
        } else if let error = viewModel.errorMessage {
            errorView(error)
        } else if viewModel.items.isEmpty {
            emptyView
        } else {
            fileListView
        }
    }

    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressIndicator()
            Text("Connecting to FTP...")
                .font(.system(size: 12))
                .foregroundColor(ForkLiftTheme.secondaryText)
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
                .foregroundColor(ForkLiftTheme.secondaryText)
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
                .foregroundColor(ForkLiftTheme.secondaryText)
            Text("Empty Folder")
                .font(.system(size: 12))
                .foregroundColor(ForkLiftTheme.secondaryText)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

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
