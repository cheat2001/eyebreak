import SwiftUI

enum ColorThemeType: String, Codable, CaseIterable, Identifiable {
    case defaultTheme = "Default"
    case randomColor = "Random Color"
    case custom = "Custom"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .defaultTheme: return "Classic vibrant style with rich colors"
        case .randomColor:  return "Surprise! A fresh color every time"
        case .custom:       return "Create your own personalized theme"
        }
    }

    var icon: String {
        switch self {
        case .defaultTheme: return "paintpalette.fill"
        case .randomColor:  return "shuffle"
        case .custom:       return "slider.horizontal.3"
        }
    }
}

struct ColorTheme: Codable, Equatable {
    var themeType: ColorThemeType
    var backgroundColorHex: String
    var backgroundOpacity: Double
    var textColorHex: String
    var textOpacity: Double
    var secondaryTextColorHex: String
    var secondaryTextOpacity: Double
    var accentColorHex: String
    var accentOpacity: Double
    var glassBlurRadius: Double
    var glassHighlightOpacity: Double

    var backgroundColor: Color { Color(hex: backgroundColorHex) ?? .blue }
    var textColor: Color { Color(hex: textColorHex) ?? .white }
    var secondaryTextColor: Color { Color(hex: secondaryTextColorHex) ?? .white }
    var accentColor: Color { Color(hex: accentColorHex) ?? .cyan }

    static let defaultTheme = ColorTheme(
        themeType: .defaultTheme,
        backgroundColorHex: "#5B7FCF",
        backgroundOpacity: 0.75,
        textColorHex: "#FFFFFF",
        textOpacity: 0.95,
        secondaryTextColorHex: "#FFFFFF",
        secondaryTextOpacity: 0.75,
        accentColorHex: "#5DADE2",
        accentOpacity: 0.8,
        glassBlurRadius: 0.5,
        glassHighlightOpacity: 0.25
    )

    static func randomColorTheme() -> ColorTheme {
        let palette = RandomColorPalette.generate()
        return ColorTheme(
            themeType: .randomColor,
            backgroundColorHex: palette.primary,
            backgroundOpacity: 0.75,
            textColorHex: "#FFFFFF",
            textOpacity: 0.95,
            secondaryTextColorHex: "#FFFFFF",
            secondaryTextOpacity: 0.75,
            accentColorHex: palette.accent,
            accentOpacity: 0.85,
            glassBlurRadius: 1.5,
            glassHighlightOpacity: 0.3
        )
    }

    static let customTheme = ColorTheme(
        themeType: .custom,
        backgroundColorHex: "#8E44AD",
        backgroundOpacity: 0.7,
        textColorHex: "#FFFFFF",
        textOpacity: 0.95,
        secondaryTextColorHex: "#FFFFFF",
        secondaryTextOpacity: 0.75,
        accentColorHex: "#F39C12",
        accentOpacity: 0.8,
        glassBlurRadius: 2.0,
        glassHighlightOpacity: 0.3
    )

    static func theme(for type: ColorThemeType, customTheme: ColorTheme? = nil) -> ColorTheme {
        switch type {
        case .defaultTheme: return defaultTheme
        case .randomColor:  return randomColorTheme()
        case .custom:       return customTheme ?? ColorTheme.customTheme
        }
    }
}

struct RandomColorPalette {
    let primary: String
    let accent: String

    private static let beautifulPalettes: [(primary: String, accent: String)] = [
        ("#FF6B6B", "#4ECDC4"),
        ("#6C5CE7", "#FD79A8"),
        ("#00B894", "#FDCB6E"),
        ("#0984E3", "#00CEC9"),
        ("#E17055", "#74B9FF"),
        ("#FD7272", "#FFA502"),
        ("#FF7979", "#FDCB6E"),
        ("#FF6348", "#FF9FF3"),
        ("#FF6B9D", "#FFC312"),
        ("#5F27CD", "#00D2D3"),
        ("#341F97", "#54A0FF"),
        ("#2C3E50", "#3498DB"),
        ("#1B9CFC", "#55E6C1"),
        ("#6C5CE7", "#A29BFE"),
        ("#00B894", "#55EFC4"),
        ("#0984E3", "#74B9FF"),
        ("#FF7675", "#FD79A8"),
        ("#27AE60", "#F39C12"),
        ("#16A085", "#E67E22"),
        ("#2ECC71", "#F1C40F"),
        ("#1ABC9C", "#E74C3C"),
    ]

    static func generate() -> RandomColorPalette {
        let palette = beautifulPalettes.randomElement() ?? beautifulPalettes[0]
        return RandomColorPalette(primary: palette.primary, accent: palette.accent)
    }
}

extension Color {
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }

    func toHex() -> String? {
        guard let components = UIColor(self).cgColor.components, components.count >= 3 else {
            return nil
        }
        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])
        return String(format: "#%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255))
    }
}

extension ColorTheme {
    func backgroundGradient() -> LinearGradient {
        switch themeType {
        case .defaultTheme, .custom:
            return LinearGradient(
                colors: [
                    backgroundColor.opacity(backgroundOpacity),
                    backgroundColor.opacity(backgroundOpacity * 0.85),
                    backgroundColor.opacity(backgroundOpacity * 0.9)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .randomColor:
            return LinearGradient(
                colors: [
                    backgroundColor.opacity(backgroundOpacity),
                    backgroundColor.opacity(backgroundOpacity * 0.8),
                    accentColor.opacity(accentOpacity * 0.3)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    func textGradient() -> LinearGradient {
        LinearGradient(
            colors: [textColor.opacity(textOpacity), textColor.opacity(textOpacity * 0.95)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    func borderGradient() -> LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.35), Color.white.opacity(0.1), Color.white.opacity(0.2)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }
}

struct BuiltInTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let theme: ColorTheme

    private init(id: String, name: String, background: String, accent: String) {
        self.id = id
        self.name = name
        self.theme = ColorTheme(
            themeType: .custom,
            backgroundColorHex: background, backgroundOpacity: 0.78,
            textColorHex: "#FFFFFF", textOpacity: 0.96,
            secondaryTextColorHex: "#FFFFFF", secondaryTextOpacity: 0.76,
            accentColorHex: accent, accentOpacity: 0.9,
            glassBlurRadius: 1.0, glassHighlightOpacity: 0.25
        )
    }

    static let all: [BuiltInTheme] = [
        BuiltInTheme(id: "ocean", name: "Ocean", background: "#1F6FB2", accent: "#6FCBF2"),
        BuiltInTheme(id: "forest", name: "Forest", background: "#1E7A4C", accent: "#7FDCA4"),
        BuiltInTheme(id: "sunset", name: "Sunset", background: "#C2543A", accent: "#F7B267"),
        BuiltInTheme(id: "lavender", name: "Lavender", background: "#6A4BB5", accent: "#C3B1F7"),
        BuiltInTheme(id: "rose", name: "Rose", background: "#B33A6B", accent: "#F7B2CB"),
        BuiltInTheme(id: "sand", name: "Sand", background: "#8A6A45", accent: "#EDD09C"),
        BuiltInTheme(id: "midnight", name: "Midnight", background: "#1B2440", accent: "#8AA6FF"),
        BuiltInTheme(id: "graphite", name: "Graphite", background: "#2B2F36", accent: "#B4BECC"),
    ]

    static func named(_ id: String) -> BuiltInTheme? {
        all.first { $0.id == id }
    }
}

enum ThemeSurface: String, CaseIterable, Identifiable {
    case breakOverlay
    case ambient
    case water

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakOverlay: return "Break Screen"
        case .ambient:      return "Ambient Reminders"
        case .water:        return "Water Reminders"
        }
    }
}

enum ThemeChoice: Hashable {
    case standard
    case random
    case builtIn(String)
    case custom
}
