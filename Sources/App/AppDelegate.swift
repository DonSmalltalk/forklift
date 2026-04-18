import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()

        let contentView = MainContentView()

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1400, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 1200, height: 700)
        window.center()
        window.title = "ForkLift"
        window.contentView = NSHostingView(rootView: contentView)
        window.makeKeyAndOrderFront(nil)
        window.isReleasedWhenClosed = false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    // MARK: - Menu Setup

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // Application Menu (ForkLift)
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenuItem.submenu = appMenu
        appMenu.addItem(withTitle: "About ForkLift", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Preferences...", action: nil, keyEquivalent: ",")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide ForkLift", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthersItem = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthersItem)
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit ForkLift", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        // File Menu
        let fileMenuItem = NSMenuItem()
        mainMenu.addItem(fileMenuItem)
        let fileMenu = NSMenu(title: "File")
        fileMenuItem.submenu = fileMenu
        fileMenu.addItem(withTitle: "New Folder", action: #selector(newFolderAction(_:)), keyEquivalent: "n")
        let newFileItem = NSMenuItem(title: "New File", action: #selector(newFileAction(_:)), keyEquivalent: "N")
        newFileItem.keyEquivalentModifierMask = [.command, .shift]
        fileMenu.addItem(newFileItem)
        fileMenu.addItem(NSMenuItem.separator())
        fileMenu.addItem(withTitle: "Open", action: #selector(openAction(_:)), keyEquivalent: "o")
        let openWithItem = NSMenuItem(title: "Open With...", action: #selector(openWithAction(_:)), keyEquivalent: "o")
        openWithItem.keyEquivalentModifierMask = [.command, .shift]
        fileMenu.addItem(openWithItem)
        fileMenu.addItem(NSMenuItem.separator())
        fileMenu.addItem(withTitle: "Close Tab", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        // Edit Menu
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "Edit")
        editMenuItem.submenu = editMenu
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redoItem)
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Delete", action: #selector(deleteAction(_:)), keyEquivalent: "\u{08}")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        // View Menu
        let viewMenuItem = NSMenuItem()
        mainMenu.addItem(viewMenuItem)
        let viewMenu = NSMenu(title: "View")
        viewMenuItem.submenu = viewMenu
        viewMenu.addItem(withTitle: "as List", action: #selector(viewAsListAction(_:)), keyEquivalent: "1")
        viewMenu.addItem(withTitle: "as Columns", action: #selector(viewAsColumnsAction(_:)), keyEquivalent: "2")
        viewMenu.addItem(withTitle: "as Icons", action: #selector(viewAsIconsAction(_:)), keyEquivalent: "3")
        viewMenu.addItem(NSMenuItem.separator())
        let previewItem = NSMenuItem(title: "Show Preview Pane", action: #selector(togglePreviewPane(_:)), keyEquivalent: "p")
        previewItem.keyEquivalentModifierMask = [.command, .shift]
        viewMenu.addItem(previewItem)
        viewMenu.addItem(NSMenuItem.separator())
        let sidebarItem = NSMenuItem(title: "Show Sidebar", action: #selector(toggleSidebar(_:)), keyEquivalent: "s")
        sidebarItem.keyEquivalentModifierMask = [.command, .shift]
        viewMenu.addItem(sidebarItem)
        viewMenu.addItem(NSMenuItem.separator())
        let fullScreenItem = NSMenuItem(title: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullScreenItem.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(fullScreenItem)

        // Commands Menu
        let commandsMenuItem = NSMenuItem()
        mainMenu.addItem(commandsMenuItem)
        let commandsMenu = NSMenu(title: "Commands")
        commandsMenuItem.submenu = commandsMenu
        commandsMenu.addItem(withTitle: "Copy to Opposite Pane", action: #selector(copyToOppositeAction(_:)), keyEquivalent: "j")
        let moveItem = NSMenuItem(title: "Move to Opposite Pane", action: #selector(moveToOppositeAction(_:)), keyEquivalent: "j")
        moveItem.keyEquivalentModifierMask = [.command, .option]
        commandsMenu.addItem(moveItem)
        commandsMenu.addItem(NSMenuItem.separator())
        commandsMenu.addItem(withTitle: "Duplicate", action: #selector(duplicateAction(_:)), keyEquivalent: "d")
        commandsMenu.addItem(NSMenuItem.separator())
        commandsMenu.addItem(withTitle: "Rename...", action: #selector(renameAction(_:)), keyEquivalent: "")
        commandsMenu.addItem(withTitle: "Delete", action: #selector(deleteAction(_:)), keyEquivalent: "\u{08}")
        commandsMenu.addItem(NSMenuItem.separator())
        commandsMenu.addItem(withTitle: "Connect to Server...", action: #selector(connectToServerAction(_:)), keyEquivalent: "k")
        commandsMenu.addItem(withTitle: "Disconnect", action: #selector(disconnectAction(_:)), keyEquivalent: "")

        // Window Menu
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenuItem.submenu = windowMenu
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(NSMenuItem.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")

        // Help Menu
        let helpMenuItem = NSMenuItem()
        mainMenu.addItem(helpMenuItem)
        let helpMenu = NSMenu(title: "Help")
        helpMenuItem.submenu = helpMenu
        helpMenu.addItem(withTitle: "ForkLift Help", action: #selector(NSApplication.showHelp(_:)), keyEquivalent: "?")

        NSApplication.shared.mainMenu = mainMenu
        NSApplication.shared.windowsMenu = windowMenu
        NSApplication.shared.helpMenu = helpMenu
    }

    // MARK: - Menu Actions

    @objc func newFolderAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .newFolderRequested, object: nil)
    }

    @objc func newFileAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .newFileRequested, object: nil)
    }

    @objc func openAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .openRequested, object: nil)
    }

    @objc func openWithAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .openWithRequested, object: nil)
    }

    @objc func deleteAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .deleteRequested, object: nil)
    }

    @objc func viewAsListAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .viewModeChanged, object: ViewMode.list)
    }

    @objc func viewAsColumnsAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .viewModeChanged, object: ViewMode.column)
    }

    @objc func viewAsIconsAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .viewModeChanged, object: ViewMode.icon)
    }

    @objc func togglePreviewPane(_ sender: Any?) {
        NotificationCenter.default.post(name: .togglePreviewPane, object: nil)
    }

    @objc func toggleSidebar(_ sender: Any?) {
        NotificationCenter.default.post(name: .toggleSidebar, object: nil)
    }

    @objc func copyToOppositeAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .copyToOpposite, object: nil)
    }

    @objc func moveToOppositeAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .moveToOpposite, object: nil)
    }

    @objc func duplicateAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .duplicateRequested, object: nil)
    }

    @objc func renameAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .renameRequested, object: nil)
    }

    @objc func connectToServerAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .connectToServerRequested, object: nil)
    }

    @objc func disconnectAction(_ sender: Any?) {
        NotificationCenter.default.post(name: .disconnectRequested, object: nil)
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let newFolderRequested = Notification.Name("newFolderRequested")
    static let newFileRequested = Notification.Name("newFileRequested")
    static let openRequested = Notification.Name("openRequested")
    static let openWithRequested = Notification.Name("openWithRequested")
    static let deleteRequested = Notification.Name("deleteRequested")
    static let viewModeChanged = Notification.Name("viewModeChanged")
    static let togglePreviewPane = Notification.Name("togglePreviewPane")
    static let toggleSidebar = Notification.Name("toggleSidebar")
    static let copyToOpposite = Notification.Name("copyToOpposite")
    static let moveToOpposite = Notification.Name("moveToOpposite")
    static let duplicateRequested = Notification.Name("duplicateRequested")
    static let renameRequested = Notification.Name("renameRequested")
    static let connectToServerRequested = Notification.Name("connectToServerRequested")
    static let disconnectRequested = Notification.Name("disconnectRequested")
}
