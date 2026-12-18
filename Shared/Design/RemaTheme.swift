import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b, a) = (200, 125, 50, 255)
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

public enum RemaBrand {
    public static let accent = Color(hex: "#B85D3B")       // Warm terracotta/clay (YouVersion-inspired editorial warmth)
    public static let accentSoft = Color(hex: "#E6A97B")
    public static let deepInk = Color(hex: "#1F1D1A")
    public static let warmPaper = Color(hex: "#FBF8F3")
    public static let cardLight = Color(hex: "#FFFFFF")
    public static let cardDark = Color(hex: "#1E1D1B")

    public static var platformGroupedBackground: Color {
        #if canImport(UIKit)
        return Color(uiColor: .systemGroupedBackground)
        #else
        return Color(nsColor: .windowBackgroundColor)
        #endif
    }

    public static var platformSecondaryBackground: Color {
        #if canImport(UIKit)
        return Color(uiColor: .secondarySystemGroupedBackground)
        #else
        return Color(nsColor: .controlBackgroundColor)
        #endif
    }

    public static var platformTertiaryBackground: Color {
        #if canImport(UIKit)
        return Color(uiColor: .tertiarySystemFill)
        #else
        return Color(nsColor: .underPageBackgroundColor)
        #endif
    }
}

public enum HighlightColor: String, CaseIterable, Identifiable, Codable, Sendable {
    case amber = "amber"
    case sage = "sage"
    case sky = "sky"
    case rose = "rose"
    case lavender = "lavender"
    case gold = "gold"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .amber: return "Ámbar"
        case .sage: return "Olivo"
        case .sky: return "Cielo"
        case .rose: return "Rosa"
        case .lavender: return "Lavanda"
        case .gold: return "Dorado"
        }
    }

    public var swatchColor: Color {
        switch self {
        case .amber: return Color(hex: "#F5C26B")
        case .sage: return Color(hex: "#8BC99B")
        case .sky: return Color(hex: "#7CC0EE")
        case .rose: return Color(hex: "#F29CB1")
        case .lavender: return Color(hex: "#B9A0EA")
        case .gold: return Color(hex: "#F6E06E")
        }
    }

    public func readerFill(isDark: Bool) -> Color {
        swatchColor.opacity(isDark ? 0.30 : 0.36)
    }

    public static func from(_ name: String) -> HighlightColor {
        HighlightColor(rawValue: name) ?? .amber
    }
}

public enum ReaderThemeMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case light = "light"
    case parchment = "parchment"
    case sepia = "sepia"
    case dark = "dark"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .light: return "Blanco"
        case .parchment: return "Pergamino"
        case .sepia: return "Sepia"
        case .dark: return "Noche"
        }
    }

    public var backgroundColor: Color {
        switch self {
        case .light: return Color(hex: "#FFFFFF")
        case .parchment: return Color(hex: "#FAF6EE")
        case .sepia: return Color(hex: "#F2E7D3")
        case .dark: return Color(hex: "#141413")
        }
    }

    public var textColor: Color {
        switch self {
        case .light: return Color(hex: "#1C1B19")
        case .parchment: return Color(hex: "#26211B")
        case .sepia: return Color(hex: "#32271D")
        case .dark: return Color(hex: "#EDEAE4")
        }
    }

    public var secondaryTextColor: Color {
        switch self {
        case .light: return Color(hex: "#6B6863")
        case .parchment: return Color(hex: "#7A7064")
        case .sepia: return Color(hex: "#7D6A56")
        case .dark: return Color(hex: "#9B968E")
        }
    }

    public var barBackgroundColor: Color {
        switch self {
        case .light: return Color(hex: "#F7F6F3")
        case .parchment: return Color(hex: "#F2ECE0")
        case .sepia: return Color(hex: "#E8DBC3")
        case .dark: return Color(hex: "#1E1D1B")
        }
    }

    public var isDark: Bool { self == .dark }
}

public enum ReaderFontChoice: String, CaseIterable, Identifiable, Codable, Sendable {
    case serif = "serif"
    case sans = "sans"
    case rounded = "rounded"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .serif: return "Editorial"
        case .sans: return "Moderna"
        case .rounded: return "Suave"
        }
    }

    public var fontDesign: Font.Design {
        switch self {
        case .serif: return .serif
        case .sans: return .default
        case .rounded: return .rounded
        }
    }
}

public struct WidgetThemePalette {
    public let gradientColors: [Color]
    public let primaryText: Color
    public let secondaryText: Color
    public let badgeBackground: Color
    public let accent: Color
    public let isDark: Bool

    public static func palette(for theme: WidgetVisualTheme) -> WidgetThemePalette {
        switch theme {
        case .parchment:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#FCF8F0"), Color(hex: "#F1E6D2")],
                primaryText: Color(hex: "#251F19"),
                secondaryText: Color(hex: "#756555"),
                badgeBackground: Color(hex: "#E6D7BE").opacity(0.75),
                accent: Color(hex: "#B85D3B"),
                isDark: false
            )
        case .midnight:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#181C26"), Color(hex: "#0F1219")],
                primaryText: Color(hex: "#F5F2EB"),
                secondaryText: Color(hex: "#A8B0C0"),
                badgeBackground: Color.white.opacity(0.12),
                accent: Color(hex: "#E8A86D"),
                isDark: true
            )
        case .olive:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#26382E"), Color(hex: "#19261F")],
                primaryText: Color(hex: "#F5F7F2"),
                secondaryText: Color(hex: "#B3C7BA"),
                badgeBackground: Color.white.opacity(0.12),
                accent: Color(hex: "#9CD4AE"),
                isDark: true
            )
        case .terracotta:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#9E4B32"), Color(hex: "#6B2E1E")],
                primaryText: Color(hex: "#FFF9F4"),
                secondaryText: Color(hex: "#F2CBB8"),
                badgeBackground: Color.white.opacity(0.15),
                accent: Color(hex: "#FFD79A"),
                isDark: true
            )
        case .minimal:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#FFFFFF"), Color(hex: "#F5F5F7")],
                primaryText: Color(hex: "#161618"),
                secondaryText: Color(hex: "#6E6E73"),
                badgeBackground: Color.black.opacity(0.06),
                accent: Color(hex: "#161618"),
                isDark: false
            )
        case .ocean:
            return WidgetThemePalette(
                gradientColors: [Color(hex: "#1C3B57"), Color(hex: "#112438")],
                primaryText: Color(hex: "#F2F7FC"),
                secondaryText: Color(hex: "#A5C4DE"),
                badgeBackground: Color.white.opacity(0.12),
                accent: Color(hex: "#78C2F0"),
                isDark: true
            )
        }
    }
}

public extension WidgetTypographyStyle {
    var fontDesign: Font.Design {
        switch self {
        case .serif: return .serif
        case .modern: return .default
        case .rounded: return .rounded
        }
    }
}

public enum PlatformHelpers {
    public static func copyToClipboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }

    public static func lightHaptic() {
        #if canImport(UIKit) && !os(visionOS)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif
    }

    public static func successHaptic() {
        #if canImport(UIKit) && !os(visionOS)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        #endif
    }
}
