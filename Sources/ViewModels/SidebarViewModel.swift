import Foundation
import SwiftUI
import AppKit

@MainActor
@Observable
class SidebarViewModel {
    var devices: [SidebarItem] = []
    var favorites: [SidebarItem] = []
    var connections: [SidebarItem] = SidebarItem.mockConnections()
    var selectedItem: SidebarItem?
    var expandedSections: Set<SidebarSection> = [.devices, .favorites]

    private let fileManager = FileManager.default

    var allSections: [SidebarSection] { SidebarSection.allCases }

    init() {
        loadVolumes()
    }

    func loadVolumes() {
        var volumes: [SidebarItem] = []

        volumes.append(SidebarItem(
            name: "Macintosh HD",
            iconName: "internaldrive",
            section: .devices,
            path: "/"
        ))

        if let volumeURLs = fileManager.mountedVolumeURLs(
            includingResourceValuesForKeys: [.volumeNameKey, .volumeIsRemovableKey, .volumeIsLocalKey],
            options: [.skipHiddenVolumes]
        ) {
            for url in volumeURLs {
                guard url.path != "/" else { continue }
                do {
                    let resourceValues = try url.resourceValues(forKeys: [.volumeNameKey, .volumeIsRemovableKey, .volumeIsLocalKey])
                    let name = resourceValues.volumeName ?? url.lastPathComponent
                    let isRemovable = resourceValues.volumeIsRemovable ?? false
                    let iconName = isRemovable ? "externaldrive.fill" : "network"

                    volumes.append(SidebarItem(
                        name: name,
                        iconName: iconName,
                        section: .devices,
                        path: url.path
                    ))
                } catch {
                    volumes.append(SidebarItem(
                        name: url.lastPathComponent,
                        iconName: "externaldrive.fill",
                        section: .devices,
                        path: url.path
                    ))
                }
            }
        }

        devices = volumes
    }

    func toggleSection(_ section: SidebarSection) {
        if expandedSections.contains(section) {
            expandedSections.remove(section)
        } else {
            expandedSections.insert(section)
        }
    }

    func isExpanded(_ section: SidebarSection) -> Bool {
        expandedSections.contains(section)
    }

    func items(for section: SidebarSection) -> [SidebarItem] {
        switch section {
        case .devices: return devices
        case .favorites: return favorites
        case .connections: return connections
        }
    }
}
