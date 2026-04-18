import SwiftUI

struct StatusBarView: View {
    let selectedCount: Int
    let totalCount: Int
    let selectedSize: String
    let freeSpace: String

    var body: some View {
        HStack {
            if selectedCount > 0 {
                Text("\(selectedCount) item\(selectedCount == 1 ? "" : "s") selected (\(selectedSize))")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            } else {
                Text("\(totalCount) item\(totalCount == 1 ? "" : "s")")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(freeSpace)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color(NSColor.windowBackgroundColor))
    }
}
