import SwiftUI

/// ForkLift Logo Design
/// A dual-pane inspired logo representing the core concept of lifting and moving files
/// between two locations (dual-pane file management).
struct ForkLiftLogo: View {
    var size: CGFloat = 128

    var body: some View {
        ZStack {
            // Left pane (source)
            leftPane
                .offset(x: -size * 0.18)

            // Right pane (destination)
            rightPane
                .offset(x: size * 0.18)

            // Forklift mast/lift element
            forkliftMast
        }
        .frame(width: size, height: size)
    }

    private var leftPane: some View {
        RoundedRectangle(cornerRadius: size * 0.06)
            .fill(
                LinearGradient(
                    colors: [Color(hex: "1E88E5"), Color(hex: "1565C0")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size * 0.32, height: size * 0.6)
            .overlay(
                // Folder tab indication
                VStack(spacing: size * 0.04) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: size * 0.02)
                            .fill(Color.white.opacity(0.3))
                            .frame(width: size * 0.2, height: size * 0.05)
                    }
                }
                .offset(y: size * 0.06)
            )
    }

    private var rightPane: some View {
        RoundedRectangle(cornerRadius: size * 0.06)
            .fill(
                LinearGradient(
                    colors: [Color(hex: "42A5F5"), Color(hex: "2196F3")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: size * 0.32, height: size * 0.6)
            .overlay(
                // Folder tab indication
                VStack(spacing: size * 0.04) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: size * 0.02)
                            .fill(Color.white.opacity(0.3))
                            .frame(width: size * 0.2, height: size * 0.05)
                    }
                }
                .offset(y: size * 0.06)
            )
    }

    private var forkliftMast: some View {
        ZStack {
            // Vertical mast (lift arm)
            RoundedRectangle(cornerRadius: size * 0.02)
                .fill(Color(hex: "37474F"))
                .frame(width: size * 0.08, height: size * 0.5)

            // Horizontal fork/lift bar
            HStack(spacing: size * 0.12) {
                // Left fork prong
                RoundedRectangle(cornerRadius: size * 0.015)
                    .fill(Color(hex: "455A64"))
                    .frame(width: size * 0.06, height: size * 0.15)
                    .offset(y: size * 0.1)

                // Right fork prong
                RoundedRectangle(cornerRadius: size * 0.015)
                    .fill(Color(hex: "455A64"))
                    .frame(width: size * 0.06, height: size * 0.15)
                    .offset(y: size * 0.1)
            }

            // Top connector
            RoundedRectangle(cornerRadius: size * 0.015)
                .fill(Color(hex: "546E7A"))
                .frame(width: size * 0.32, height: size * 0.06)
                .offset(y: -size * 0.2)
        }
        .offset(y: -size * 0.05)
    }
}

/// Minimalist text-based logo for toolbar use
struct ForkLiftTextLogo: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(hex: "1E88E5"))
            Text("ForkLift")
                .font(.system(size: 13, weight: .semibold, design: .default))
                .foregroundColor(Color(hex: "37474F"))
        }
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 40) {
        ForkLiftLogo(size: 128)
            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)

        ForkLiftLogo(size: 64)
            .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)

        ForkLiftLogo(size: 32)
            .shadow(color: .black.opacity(0.1), radius: 3, x: 0, y: 2)

        ForkLiftTextLogo()
    }
    .padding(40)
    .background(Color.white)
}
