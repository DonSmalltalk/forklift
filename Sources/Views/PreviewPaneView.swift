import SwiftUI

struct PreviewPaneView: View {
    var viewModel: PreviewPaneViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Tab picker
            HStack(spacing: 0) {
                ForEach(PreviewTab.allCases) { tab in
                    Button(action: { viewModel.selectedTab = tab }) {
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: viewModel.selectedTab == tab ? .semibold : .regular))
                            .foregroundColor(viewModel.selectedTab == tab ? .primary : .secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .background(viewModel.selectedTab == tab ? Color(NSColor.controlBackgroundColor) : Color.clear)
                }
                Spacer()
            }
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            // Tab content
            Group {
                switch viewModel.selectedTab {
                case .info:
                    infoView
                case .activities:
                    activitiesView
                case .log:
                    logView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 280)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private var infoView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 20)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(viewModel.selectedItemInfo.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                    HStack {
                        Text(key)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(width: 70, alignment: .leading)
                        Text(value)
                            .font(.system(size: 11))
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 12)

            Spacer()
        }
        .padding(.top, 8)
    }

    private var activitiesView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(viewModel.activities) { activity in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: activity.type.iconName)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .frame(width: 14)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(activity.message)
                                .font(.system(size: 11))
                                .lineLimit(2)
                            Text(activity.formattedTime)
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .padding(12)
        }
    }

    private var logView: some View {
        ScrollView {
            Text(viewModel.logOutput)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
    }
}
