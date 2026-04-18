import SwiftUI

struct SidebarView: View {
    var viewModel: SidebarViewModel
    let onNavigate: (String) -> Void
    let onConnect: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(viewModel.allSections) { section in
                sectionView(section)
            }
            Spacer()
        }
        .frame(minWidth: 200, maxWidth: 280)
        .background(ForkLiftTheme.sidebarBackground)
    }

    @ViewBuilder
    private func sectionView(_ section: SidebarSection) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { viewModel.toggleSection(section) }) {
                HStack(spacing: 6) {
                    Image(systemName: sectionIcon(section))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(sectionColor(section))
                        .frame(width: 16)

                    Text(section.rawValue.uppercased())
                        .font(ForkLiftTheme.sectionHeaderFont)
                        .foregroundColor(ForkLiftTheme.secondaryText)

                    Spacer()

                    Image(systemName: viewModel.isExpanded(section) ? "chevron.down" : "chevron.right")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(ForkLiftTheme.tertiaryText)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
            }
            .buttonStyle(.plain)

            if viewModel.isExpanded(section) {
                ForEach(viewModel.items(for: section)) { item in
                    SidebarItemRow(item: item, level: 0, onNavigate: onNavigate, onConnect: onConnect)
                }
            }

            Divider()
                .padding(.horizontal, 8)
        }
    }

    private func sectionIcon(_ section: SidebarSection) -> String {
        switch section {
        case .devices: return "internaldrive.fill"
        case .favorites: return "star.fill"
        case .connections: return "server.rack"
        }
    }

    private func sectionColor(_ section: SidebarSection) -> Color {
        switch section {
        case .devices: return ForkLiftTheme.devicesColor
        case .favorites: return ForkLiftTheme.favoritesColor
        case .connections: return ForkLiftTheme.connectionsColor
        }
    }
}

struct SidebarItemRow: View {
    let item: SidebarItem
    let level: Int
    let onNavigate: (String) -> Void
    let onConnect: () -> Void
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Color.clear.frame(width: CGFloat(level * 16) + 10)

                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(ForkLiftTheme.tertiaryText)
                    .opacity(item.children != nil ? 1 : 0)
                    .frame(width: 10)

                Image(systemName: item.iconName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(sectionAccentColor)
                    .frame(width: 16)

                Text(item.name)
                    .font(ForkLiftTheme.sidebarItemFont)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundColor(isHovered ? ForkLiftTheme.primaryText : ForkLiftTheme.secondaryText)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
            .background(isHovered ? ForkLiftTheme.hoverColor : Color.clear)
            .onTapGesture {
                if let path = item.path {
                    if item.section == .connections {
                        onConnect()
                    } else {
                        onNavigate(path)
                    }
                }
            }
            .onHover { hovering in isHovered = hovering }

            if let children = item.children {
                ForEach(children) { child in
                    SidebarItemRow(item: child, level: level + 1, onNavigate: onNavigate, onConnect: onConnect)
                }
            }
        }
    }

    private var sectionAccentColor: Color {
        switch item.section {
        case .devices: return ForkLiftTheme.devicesColor
        case .favorites: return ForkLiftTheme.favoritesColor
        case .connections: return ForkLiftTheme.connectionsColor
        }
    }
}
