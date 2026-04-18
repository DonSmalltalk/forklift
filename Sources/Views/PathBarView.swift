import SwiftUI

struct PathBarView: View {
    let path: String
    let pathComponents: [String]
    let onNavigate: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                Image(systemName: "house.fill")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .onTapGesture { onNavigate("/") }

                ForEach(Array(pathComponents.enumerated()), id: \.offset) { index, component in
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(.secondary)

                    Text(component)
                        .font(.system(size: 12, weight: index == pathComponents.count - 1 ? .semibold : .regular))
                        .foregroundColor(index == pathComponents.count - 1 ? .primary : .accentColor)
                        .onTapGesture {
                            let targetPath = "/" + pathComponents[0...index].joined(separator: "/")
                            onNavigate(targetPath)
                        }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .frame(height: 28)
        .background(Color(NSColor.controlBackgroundColor))
    }
}
