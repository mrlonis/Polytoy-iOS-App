import SwiftUI

/// The mockup's colors.
enum Palette {
    static let background = Color(hex: 0x050909)
    static let panel = Color(hex: 0x0D1616)
    static let ink = Color(hex: 0xEEFAFA)
    static let soft = Color(hex: 0x9DBCBC)
    static let teal = Color(hex: 0x22B8B8)
    static let red = Color(hex: 0xFF2A35)
    static let magenta = Color(hex: 0xF747E6)
    static let chip = Color(hex: 0x1A2A2A)
    static let stageButton = Color(hex: 0x1B2E2E)
    static let onTeal = Color(hex: 0x021313)
    static let onMagenta = Color(hex: 0x21001D)
}

extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
