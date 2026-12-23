import SwiftUI

enum DesignTokens {
    enum Colors {
        static let ground = Color(hex: 0xFBF8F5)
        static let groundAlt = Color(hex: 0xF5F6F9)
        static let glowPeach = Color(hex: 0xFEC7AB)
        static let glowSky = Color(hex: 0xB0D9FF)
        static let surface = Color(hex: 0xFFFFFF)
        static let surfaceHover = Color(hex: 0xFAFBFD)
        static let selectedCardBg = Color(hex: 0xF4FAFF)
        static let hairline = Color(hex: 0xE7EAF0)
        static let inkPrimary = Color(hex: 0x0B1B31)
        static let inkBody = Color(hex: 0x33415C)
        static let inkMuted = Color(hex: 0x66738D)
        static let actionPrimary = Color(hex: 0x0F1012)
        static let actionPrimaryText = Color(hex: 0xFFFFFF)
        static let langPillActiveBg = Color(hex: 0xE9F6FF)
        static let langPillActiveText = Color(hex: 0x12315E)

        static let statusOpenText = Color(hex: 0x0B7C74)
        static let statusOpenBg = Color(hex: 0xD7F1EF)
        static let statusOpenDot = Color(hex: 0x1FB3A6)

        static let statusUnknownText = Color(hex: 0x97660B)
        static let statusUnknownBg = Color(hex: 0xF7F0E4)
        static let statusUnknownBorder = Color(hex: 0x97660B).opacity(0.22)
        static let statusUnknownDot = Color(hex: 0xC98A12)

        static let statusClosedText = Color(hex: 0xB42318)
        static let statusClosedBg = Color(hex: 0xFAEEED)
        static let statusClosedBorder = Color(hex: 0xB42318).opacity(0.20)
        static let statusClosedDot = Color(hex: 0xB42318)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let sheet: CGFloat = 24
        static let pill: CGFloat = 999
    }

    static let touchTargetMin: CGFloat = 44

    static func statusColors(for status: PharmacyStatus) -> (text: Color, background: Color, border: Color?, dot: Color) {
        switch status {
        case .open:
            return (Colors.statusOpenText, Colors.statusOpenBg, nil, Colors.statusOpenDot)
        case .unknown:
            return (Colors.statusUnknownText, Colors.statusUnknownBg, Colors.statusUnknownBorder, Colors.statusUnknownDot)
        case .closed:
            return (Colors.statusClosedText, Colors.statusClosedBg, Colors.statusClosedBorder, Colors.statusClosedDot)
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
