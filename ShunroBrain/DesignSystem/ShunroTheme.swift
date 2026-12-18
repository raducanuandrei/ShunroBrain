import SwiftUI

enum ShunroColor {
    static let washi = Color(hex: 0xF7F5F0)
    static let surface = Color(hex: 0xFFFFFF)
    static let surfaceSubtle = Color(hex: 0xF2EFE8)
    static let hairline = Color(hex: 0xE6E1D6)

    static let sumi = Color(hex: 0x18181B)
    static let muted = Color(hex: 0x6B6860)
    static let subtleText = Color(hex: 0x8E8A80)

    static let vermilion = Color(hex: 0xE24A33)
    static let vermilionTint = Color(hex: 0xFDECE8)
    static let sage = Color(hex: 0x3B7A57)
    static let sageTint = Color(hex: 0xE6F4EC)
    static let indigo = Color(hex: 0x3D5A80)
    static let indigoTint = Color(hex: 0xE9EEF5)
    static let ochre = Color(hex: 0xD99116)
    static let ochreTint = Color(hex: 0xFDF4E3)
}

enum ShunroRadius {
    static let sm: CGFloat = 10
    static let md: CGFloat = 16
    static let lg: CGFloat = 22
    static let pill: CGFloat = 999
}

enum ShunroSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
