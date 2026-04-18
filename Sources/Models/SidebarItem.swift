import Foundation

enum SidebarSection: String, CaseIterable, Identifiable {
    case devices = "Devices"
    case favorites = "Favorites"
    case connections = "Connections"

    var id: String { rawValue }
}

struct SidebarItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let iconName: String
    let section: SidebarSection
    let path: String?
    var isExpanded: Bool = false
    var children: [SidebarItem]?
}

extension SidebarItem {
    static func mockDevices() -> [SidebarItem] {
        [
            SidebarItem(name: "Macintosh HD", iconName: "internaldrive", section: .devices, path: "/"),
            SidebarItem(name: "External SSD", iconName: "externaldrive.fill", section: .devices, path: "/Volumes/ExternalSSD"),
            SidebarItem(name: "Network Volumes", iconName: "network", section: .devices, path: nil, isExpanded: false, children: [
                SidebarItem(name: "Server.local", iconName: "server.rack", section: .devices, path: "/Volumes/Server.local"),
            ]),
        ]
    }

    static func mockFavorites() -> [SidebarItem] {
        [
            SidebarItem(name: "Work", iconName: "briefcase", section: .favorites, path: "/Users/Shared/Work", isExpanded: false, children: [
                SidebarItem(name: "Projects", iconName: "folder", section: .favorites, path: "/Users/Shared/Work/Projects"),
                SidebarItem(name: "Clients", iconName: "folder", section: .favorites, path: "/Users/Shared/Work/Clients"),
            ]),
            SidebarItem(name: "Personal", iconName: "person", section: .favorites, path: "/Users/fengzhang", isExpanded: false, children: [
                SidebarItem(name: "Documents", iconName: "folder", section: .favorites, path: "/Users/fengzhang/Documents"),
                SidebarItem(name: "Downloads", iconName: "arrow.down.circle", section: .favorites, path: "/Users/fengzhang/Downloads"),
            ]),
            SidebarItem(name: "Screenshots", iconName: "camera.viewfinder", section: .favorites, path: "/Users/fengzhang/Desktop/Screenshots"),
        ]
    }

    static func mockConnections() -> [SidebarItem] {
        [
            SidebarItem(name: "Production Server", iconName: "server.rack", section: .connections, path: "sftp://prod.example.com"),
            SidebarItem(name: "Staging Server", iconName: "server.rack", section: .connections, path: "sftp://staging.example.com"),
            SidebarItem(name: "Backup NAS", iconName: "externaldrive", section: .connections, path: "ftp://192.168.1.100"),
        ]
    }

    static var allMock: [SidebarItem] {
        mockDevices() + mockFavorites() + mockConnections()
    }
}
