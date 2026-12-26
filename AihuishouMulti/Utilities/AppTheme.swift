import SwiftUI

enum AppTheme {
    static let canvas = Color(hex: 0xF6F3EC)
    static let ink = Color(hex: 0x18211C)
    static let inkSoft = Color(hex: 0x65716B)
    static let line = Color(hex: 0xE7E2D8)
    static let card = Color.white
    static let accent = Color(hex: 0xFF7A2F)
    static let accentDeep = Color(hex: 0xE95418)
    static let mint = Color(hex: 0xE4F3EB)
    static let warm = Color(hex: 0xFFF0DD)
    static let danger = Color(hex: 0xD54C39)
    static let softFill = Color(hex: 0xF1EEE7)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

extension ProfileTint {
    var colors: [Color] {
        switch self {
        case .sunrise:
            return [Color(hex: 0xFFC657), Color(hex: 0xFF8A2F)]
        case .coral:
            return [Color(hex: 0xFF9B82), Color(hex: 0xF0624C)]
        case .berry:
            return [Color(hex: 0xE77CA7), Color(hex: 0xC84D85)]
        case .iris:
            return [Color(hex: 0xA799F5), Color(hex: 0x7363DC)]
        case .sky:
            return [Color(hex: 0x79C5F2), Color(hex: 0x378FD8)]
        case .mint:
            return [Color(hex: 0x78DBB6), Color(hex: 0x2BAE87)]
        case .forest:
            return [Color(hex: 0x5E9F7C), Color(hex: 0x28664B)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            AppTheme.canvas
            RadialGradient(
                colors: [
                    Color(hex: 0xFFD18B).opacity(0.42),
                    Color(hex: 0xFFD18B).opacity(0)
                ],
                center: UnitPoint(x: 1.05, y: -0.05),
                startRadius: 10,
                endRadius: 500
            )
            RadialGradient(
                colors: [
                    Color(hex: 0xBDE6CF).opacity(0.30),
                    Color(hex: 0xBDE6CF).opacity(0)
                ],
                center: UnitPoint(x: -0.1, y: 1.05),
                startRadius: 20,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

struct SpaceAvatar: View {
    let tint: ProfileTint
    var size: CGFloat = 52

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .fill(tint.gradient)
            Image(systemName: "person.fill")
                .font(.system(size: size * 0.37, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .stroke(.white.opacity(0.36), lineWidth: 1)
        )
        .shadow(color: (tint.colors.first ?? .clear).opacity(0.30), radius: 9, x: 0, y: 5)
    }
}

struct PrimaryButtonLabel: View {
    let title: String
    let systemImage: String?

    init(_ title: String, systemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .bold))
            }
            Text(title)
                .font(.system(size: 16, weight: .bold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(AppTheme.ink)
        )
    }
}
