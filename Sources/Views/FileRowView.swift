import SwiftUI

struct FileRowView: View {
    let item: FileItem
    let viewMode: ViewMode
    let isSelected: Bool
    var onOpen: ((FileItem) -> Void)?
    var onRename: ((FileItem) -> Void)?
    var onDelete: ((FileItem) -> Void)?
    var onCopy: ((FileItem) -> Void)?
    var onMove: ((FileItem) -> Void)?
    var onDuplicate: ((FileItem) -> Void)?

    var body: some View {
        Group {
            switch viewMode {
            case .list:
                listRow
            case .column:
                columnRow
            case .icon:
                iconRow
            }
        }
        .background(backgroundColor)
        .cornerRadius(4)
        .contextMenu {
            Button("Open") {
                onOpen?(item)
            }
            Button("Rename") {
                onRename?(item)
            }
            Divider()
            Button("Copy") {
                onCopy?(item)
            }
            Button("Move") {
                onMove?(item)
            }
            Button("Duplicate") {
                onDuplicate?(item)
            }
            Divider()
            Button("Delete", role: .destructive) {
                onDelete?(item)
            }
        }
    }

    private var backgroundColor: Color {
        if isSelected { return ForkLiftTheme.selectionColor }
        return Color.clear
    }

    private var itemColor: Color {
        if item.isDirectory { return ForkLiftTheme.folderColor }
        let ext = URL(fileURLWithPath: item.name).pathExtension.lowercased()
        return colorForExtension(ext)
    }

    // MARK: - List Row
    private var listRow: some View {
        HStack(spacing: 6) {
            Image(systemName: item.iconName)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(itemColor)
                .frame(width: 20, height: 20)

            Text(item.name)
                .font(ForkLiftTheme.fileNameFont)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundColor(item.isDirectory ? .primary : ForkLiftTheme.primaryText)

            Spacer(minLength: 4)

            if !item.isDirectory {
                Text(item.formattedSize)
                    .font(ForkLiftTheme.fileDetailFont)
                    .foregroundColor(ForkLiftTheme.tertiaryText)
                    .frame(width: 65, alignment: .trailing)
            } else {
                Color.clear.frame(width: 65)
            }

            Text(item.formattedDate)
                .font(ForkLiftTheme.fileDetailFont)
                .foregroundColor(ForkLiftTheme.secondaryText)
                .frame(width: 130, alignment: .trailing)
        }
        .padding(.vertical, ForkLiftTheme.rowVerticalPadding)
        .padding(.horizontal, ForkLiftTheme.rowHorizontalPadding)
        .forkLiftRowHover()
    }

    // MARK: - Column Row
    private var columnRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(item.isDirectory ? ForkLiftTheme.folderColor.opacity(0.12) : itemColor.opacity(0.08))
                    .frame(width: 52, height: 52)

                Image(systemName: item.iconName)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(itemColor)
            }

            Text(item.name)
                .font(.system(size: 10, weight: item.isDirectory ? .medium : .regular))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(width: 80, alignment: .leading)
                .foregroundColor(.primary)
        }
        .padding(6)
        .forkLiftRowHover(activeColor: ForkLiftTheme.hoverColor)
    }

    // MARK: - Icon Row
    private var iconRow: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(item.isDirectory ? ForkLiftTheme.folderColor.opacity(0.10) : itemColor.opacity(0.07))
                    .frame(width: 64, height: 64)

                Image(systemName: item.iconName)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundColor(itemColor)
            }

            Text(item.name)
                .font(.system(size: 10, weight: item.isDirectory ? .medium : .regular))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 80)
                .foregroundColor(.primary)
        }
        .padding(8)
        .forkLiftRowHover(activeColor: ForkLiftTheme.hoverColor)
    }
}
