import SwiftUI
import AppKit

public struct ThemePalette {
    public let theme: AppTheme
    public let panelBackground: Color
    public let usesMaterial: Bool
    public let isBatman: Bool
    public let pillBackground: Color
    public let activePillHighlight: Color
    public let surfaceHighlight: Color
    public let accent: Color
    public let accentForeground: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textTertiary: Color
    public let completedTextColor: Color
    public let placeholderColor: Color
    public let iconMuted: Color
    public let cardBorder: Color
    public let divider: Color
    public let borderColor: Color
    public let scrollbarTrack: Color
    public let scrollbarThumb: Color
    public let mathHighlight: Color
    public let nsTextColor: NSColor
    public let nsPlaceholderColor: NSColor
    public let nsScrollerColor: NSColor
    public let nsScrollerTrackColor: NSColor
    public let nsMathHighlightColor: NSColor
    public let isLight: Bool

    public var isSignatureTheme: Bool {
        switch theme {
        case .batman, .jujutsuKaisen, .spiderVerse, .barbie, .tulip: return true
        default: return false
        }
    }

    public static func palette(for theme: AppTheme) -> ThemePalette {
        switch theme {
        case .dark:
            // Default solid dark screen (matches Figma Taskly tokens)
            return ThemePalette(
                theme: .dark,
                panelBackground: Color.black,
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color.black,
                activePillHighlight: Color(red: 42.0 / 255.0, green: 42.0 / 255.0, blue: 42.0 / 255.0), // #2A2A2A
                surfaceHighlight: Color.white.opacity(0.12),
                accent: NotchTheme.orange,
                accentForeground: .white,
                textPrimary: Color.white,
                textSecondary: Color.white.opacity(0.55),
                textTertiary: Color.white.opacity(0.35),
                completedTextColor: Color.white.opacity(0.80),
                placeholderColor: Color.white.opacity(0.40),
                iconMuted: Color(red: 140.0 / 255.0, green: 142.0 / 255.0, blue: 140.0 / 255.0), // #8C8E8C
                cardBorder: Color(red: 86.0 / 255.0, green: 86.0 / 255.0, blue: 86.0 / 255.0), // #565656
                divider: Color(red: 42.0 / 255.0, green: 42.0 / 255.0, blue: 42.0 / 255.0), // #2A2A2A
                borderColor: Color.white.opacity(0.06),
                scrollbarTrack: Color(red: 38.0 / 255.0, green: 38.0 / 255.0, blue: 38.0 / 255.0), // #262626
                scrollbarThumb: Color(red: 109.0 / 255.0, green: 109.0 / 255.0, blue: 109.0 / 255.0), // #6D6D6D
                mathHighlight: Color(red: 44.0 / 255.0, green: 255.0 / 255.0, blue: 118.0 / 255.0), // #2CFF76
                nsTextColor: .white,
                nsPlaceholderColor: NSColor(white: 1.0, alpha: 0.40),
                nsScrollerColor: NSColor(red: 109.0 / 255.0, green: 109.0 / 255.0, blue: 109.0 / 255.0, alpha: 1.0),
                nsScrollerTrackColor: NSColor(red: 38.0 / 255.0, green: 38.0 / 255.0, blue: 38.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 44.0 / 255.0, green: 255.0 / 255.0, blue: 118.0 / 255.0, alpha: 1.0),
                isLight: false
            )
        case .light:
            // Solid light screen with whisper-subtle border
            return ThemePalette(
                theme: .light,
                panelBackground: Color(red: 0.96, green: 0.96, blue: 0.97),
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color(red: 0.95, green: 0.95, blue: 0.96),
                activePillHighlight: Color.black.opacity(0.10),
                surfaceHighlight: Color.black.opacity(0.08),
                accent: NotchTheme.orange,
                accentForeground: .white,
                textPrimary: Color(red: 0.10, green: 0.10, blue: 0.12),
                textSecondary: Color.black.opacity(0.55),
                textTertiary: Color.black.opacity(0.38),
                completedTextColor: Color.black.opacity(0.60),
                placeholderColor: Color.black.opacity(0.38),
                iconMuted: Color.black.opacity(0.45),
                cardBorder: Color.black.opacity(0.18),
                divider: Color.black.opacity(0.08),
                borderColor: Color.black.opacity(0.022),
                scrollbarTrack: Color.black.opacity(0.08),
                scrollbarThumb: Color.black.opacity(0.30),
                mathHighlight: Color(red: 0.0, green: 0.66, blue: 0.27),
                nsTextColor: NSColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1.0),
                nsPlaceholderColor: NSColor(white: 0.0, alpha: 0.38),
                nsScrollerColor: NSColor(white: 0.0, alpha: 0.30),
                nsScrollerTrackColor: NSColor(white: 0.0, alpha: 0.08),
                nsMathHighlightColor: NSColor(red: 0.0, green: 0.66, blue: 0.27, alpha: 1.0),
                isLight: true
            )
        case .batman:
            // Gotham Nocturne × Bat-Signal Gold (#F5C518) with Wayne Tech armored carbon surfaces
            return ThemePalette(
                theme: .batman,
                panelBackground: Color(red: 9.0 / 255.0, green: 10.0 / 255.0, blue: 14.0 / 255.0), // #090A0E
                usesMaterial: false,
                isBatman: true,
                pillBackground: Color(red: 11.0 / 255.0, green: 12.0 / 255.0, blue: 17.0 / 255.0), // #0B0C11
                activePillHighlight: Color(red: 28.0 / 255.0, green: 31.0 / 255.0, blue: 40.0 / 255.0), // #1C1F28
                surfaceHighlight: Color(red: 245.0 / 255.0, green: 197.0 / 255.0, blue: 24.0 / 255.0).opacity(0.12),
                accent: NotchTheme.batYellow,
                accentForeground: Color(red: 10.0 / 255.0, green: 11.0 / 255.0, blue: 15.0 / 255.0), // #0A0B0F
                textPrimary: Color(red: 242.0 / 255.0, green: 244.0 / 255.0, blue: 248.0 / 255.0), // #F2F4F8
                textSecondary: Color(red: 165.0 / 255.0, green: 173.0 / 255.0, blue: 192.0 / 255.0),
                textTertiary: Color(red: 115.0 / 255.0, green: 124.0 / 255.0, blue: 144.0 / 255.0),
                completedTextColor: Color(red: 242.0 / 255.0, green: 244.0 / 255.0, blue: 248.0 / 255.0).opacity(0.72),
                placeholderColor: Color(red: 145.0 / 255.0, green: 154.0 / 255.0, blue: 174.0 / 255.0).opacity(0.52),
                iconMuted: Color(red: 132.0 / 255.0, green: 140.0 / 255.0, blue: 158.0 / 255.0), // #848C9E
                cardBorder: Color(red: 56.0 / 255.0, green: 62.0 / 255.0, blue: 78.0 / 255.0), // #383E4E
                divider: Color(red: 36.0 / 255.0, green: 40.0 / 255.0, blue: 52.0 / 255.0), // #242834
                borderColor: NotchTheme.batYellow.opacity(0.22),
                scrollbarTrack: Color(red: 24.0 / 255.0, green: 27.0 / 255.0, blue: 35.0 / 255.0),
                scrollbarThumb: NotchTheme.batYellow.opacity(0.45),
                mathHighlight: NotchTheme.batYellow,
                nsTextColor: NSColor(red: 242.0 / 255.0, green: 244.0 / 255.0, blue: 248.0 / 255.0, alpha: 1.0),
                nsPlaceholderColor: NSColor(red: 145.0 / 255.0, green: 154.0 / 255.0, blue: 174.0 / 255.0, alpha: 0.52),
                nsScrollerColor: NSColor(red: 245.0 / 255.0, green: 197.0 / 255.0, blue: 24.0 / 255.0, alpha: 0.45),
                nsScrollerTrackColor: NSColor(red: 24.0 / 255.0, green: 27.0 / 255.0, blue: 35.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 245.0 / 255.0, green: 197.0 / 255.0, blue: 24.0 / 255.0, alpha: 1.0),
                isLight: false
            )
        case .jujutsuKaisen:
            // Domain Expansion: Unlimited Void × Hollow Purple (#A855F7) × Six Eyes Cyan (#22D3EE)
            return ThemePalette(
                theme: .jujutsuKaisen,
                panelBackground: Color(red: 7.0 / 255.0, green: 5.0 / 255.0, blue: 15.0 / 255.0), // #07050F
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color(red: 10.0 / 255.0, green: 7.0 / 255.0, blue: 20.0 / 255.0), // #0A0714
                activePillHighlight: Color(red: 29.0 / 255.0, green: 21.0 / 255.0, blue: 51.0 / 255.0), // #1D1533
                surfaceHighlight: NotchTheme.jjkPurple.opacity(0.16),
                accent: NotchTheme.jjkPurple,
                accentForeground: .white,
                textPrimary: Color(red: 245.0 / 255.0, green: 243.0 / 255.0, blue: 255.0 / 255.0), // #F5F3FF
                textSecondary: Color(red: 184.0 / 255.0, green: 174.0 / 255.0, blue: 214.0 / 255.0),
                textTertiary: Color(red: 126.0 / 255.0, green: 115.0 / 255.0, blue: 158.0 / 255.0),
                completedTextColor: Color(red: 245.0 / 255.0, green: 243.0 / 255.0, blue: 255.0 / 255.0).opacity(0.74),
                placeholderColor: Color(red: 164.0 / 255.0, green: 150.0 / 255.0, blue: 204.0 / 255.0).opacity(0.48),
                iconMuted: Color(red: 154.0 / 255.0, green: 142.0 / 255.0, blue: 188.0 / 255.0),
                cardBorder: Color(red: 62.0 / 255.0, green: 47.0 / 255.0, blue: 102.0 / 255.0), // #3E2F66
                divider: Color(red: 38.0 / 255.0, green: 29.0 / 255.0, blue: 62.0 / 255.0), // #261D3E
                borderColor: NotchTheme.jjkPurple.opacity(0.28),
                scrollbarTrack: Color(red: 24.0 / 255.0, green: 18.0 / 255.0, blue: 42.0 / 255.0),
                scrollbarThumb: NotchTheme.jjkPurple.opacity(0.55),
                mathHighlight: NotchTheme.jjkCyan,
                nsTextColor: NSColor(red: 245.0 / 255.0, green: 243.0 / 255.0, blue: 255.0 / 255.0, alpha: 1.0),
                nsPlaceholderColor: NSColor(red: 164.0 / 255.0, green: 150.0 / 255.0, blue: 204.0 / 255.0, alpha: 0.48),
                nsScrollerColor: NSColor(red: 168.0 / 255.0, green: 85.0 / 255.0, blue: 247.0 / 255.0, alpha: 0.55),
                nsScrollerTrackColor: NSColor(red: 24.0 / 255.0, green: 18.0 / 255.0, blue: 42.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 34.0 / 255.0, green: 211.0 / 255.0, blue: 238.0 / 255.0, alpha: 1.0),
                isLight: false
            )
        case .spiderVerse:
            // Across the Spider-Verse: Comic-Ink Black × Miles Crimson (#FF2A4B) × Glitch Cyan (#00E5FF)
            return ThemePalette(
                theme: .spiderVerse,
                panelBackground: Color(red: 10.0 / 255.0, green: 10.0 / 255.0, blue: 15.0 / 255.0), // #0A0A0F
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color(red: 13.0 / 255.0, green: 13.0 / 255.0, blue: 20.0 / 255.0), // #0D0D14
                activePillHighlight: Color(red: 37.0 / 255.0, green: 20.0 / 255.0, blue: 32.0 / 255.0), // #251420
                surfaceHighlight: NotchTheme.spiderRed.opacity(0.16),
                accent: NotchTheme.spiderRed,
                accentForeground: .white,
                textPrimary: Color(red: 248.0 / 255.0, green: 249.0 / 255.0, blue: 252.0 / 255.0), // #F8F9FC
                textSecondary: Color(red: 188.0 / 255.0, green: 182.0 / 255.0, blue: 200.0 / 255.0),
                textTertiary: Color(red: 132.0 / 255.0, green: 124.0 / 255.0, blue: 146.0 / 255.0),
                completedTextColor: Color(red: 248.0 / 255.0, green: 249.0 / 255.0, blue: 252.0 / 255.0).opacity(0.75),
                placeholderColor: Color(red: 170.0 / 255.0, green: 162.0 / 255.0, blue: 184.0 / 255.0).opacity(0.48),
                iconMuted: Color(red: 154.0 / 255.0, green: 148.0 / 255.0, blue: 168.0 / 255.0),
                cardBorder: Color(red: 72.0 / 255.0, green: 52.0 / 255.0, blue: 76.0 / 255.0), // #48344C
                divider: Color(red: 44.0 / 255.0, green: 34.0 / 255.0, blue: 50.0 / 255.0), // #2C2232
                borderColor: NotchTheme.spiderRed.opacity(0.28),
                scrollbarTrack: Color(red: 28.0 / 255.0, green: 22.0 / 255.0, blue: 34.0 / 255.0),
                scrollbarThumb: NotchTheme.spiderRed.opacity(0.55),
                mathHighlight: NotchTheme.spiderCyan,
                nsTextColor: NSColor(red: 248.0 / 255.0, green: 249.0 / 255.0, blue: 252.0 / 255.0, alpha: 1.0),
                nsPlaceholderColor: NSColor(red: 170.0 / 255.0, green: 162.0 / 255.0, blue: 184.0 / 255.0, alpha: 0.48),
                nsScrollerColor: NSColor(red: 255.0 / 255.0, green: 42.0 / 255.0, blue: 75.0 / 255.0, alpha: 0.55),
                nsScrollerTrackColor: NSColor(red: 28.0 / 255.0, green: 22.0 / 255.0, blue: 34.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 0.0, green: 229.0 / 255.0, blue: 1.0, alpha: 1.0),
                isLight: false
            )
        case .barbie:
            // Barbie Dreamhouse: Blush Cream (#FFF2F8) × Hot Barbie Pink (#E0218A) × Berry Velvet Text
            return ThemePalette(
                theme: .barbie,
                panelBackground: Color(red: 1.00, green: 0.95, blue: 0.97), // #FFF2F8
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color(red: 1.00, green: 0.94, blue: 0.97), // #FFF0F7
                activePillHighlight: Color(red: 1.00, green: 0.84, blue: 0.92), // #FFD6EB
                surfaceHighlight: NotchTheme.barbiePink.opacity(0.11),
                accent: NotchTheme.barbiePink,
                accentForeground: .white,
                textPrimary: Color(red: 58.0 / 255.0, green: 14.0 / 255.0, blue: 40.0 / 255.0), // #3A0E28
                textSecondary: Color(red: 122.0 / 255.0, green: 54.0 / 255.0, blue: 91.0 / 255.0), // #7A365B
                textTertiary: Color(red: 168.0 / 255.0, green: 100.0 / 255.0, blue: 137.0 / 255.0), // #A86489
                completedTextColor: Color(red: 122.0 / 255.0, green: 54.0 / 255.0, blue: 91.0 / 255.0).opacity(0.75),
                placeholderColor: Color(red: 181.0 / 255.0, green: 114.0 / 255.0, blue: 150.0 / 255.0), // #B57296
                iconMuted: Color(red: 163.0 / 255.0, green: 83.0 / 255.0, blue: 125.0 / 255.0), // #A3537D
                cardBorder: Color(red: 242.0 / 255.0, green: 167.0 / 255.0, blue: 206.0 / 255.0), // #F2A7CE
                divider: Color(red: 247.0 / 255.0, green: 198.0 / 255.0, blue: 223.0 / 255.0), // #F7C6DF
                borderColor: NotchTheme.barbiePink.opacity(0.24),
                scrollbarTrack: Color(red: 250.0 / 255.0, green: 212.0 / 255.0, blue: 232.0 / 255.0),
                scrollbarThumb: NotchTheme.barbiePink.opacity(0.48),
                mathHighlight: NotchTheme.barbiePink,
                nsTextColor: NSColor(red: 58.0 / 255.0, green: 14.0 / 255.0, blue: 40.0 / 255.0, alpha: 1.0),
                nsPlaceholderColor: NSColor(red: 181.0 / 255.0, green: 114.0 / 255.0, blue: 150.0 / 255.0, alpha: 1.0),
                nsScrollerColor: NSColor(red: 224.0 / 255.0, green: 33.0 / 255.0, blue: 138.0 / 255.0, alpha: 0.48),
                nsScrollerTrackColor: NSColor(red: 250.0 / 255.0, green: 212.0 / 255.0, blue: 232.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 224.0 / 255.0, green: 33.0 / 255.0, blue: 138.0 / 255.0, alpha: 1.0),
                isLight: true
            )
        case .tulip:
            // Botanical Spring Tulip: Sunlit Cream (#FCF9F3) × Coral Tulip (#E0485C) × Sage Stem (#4B825B)
            return ThemePalette(
                theme: .tulip,
                panelBackground: Color(red: 0.988, green: 0.976, blue: 0.953), // #FCF9F3
                usesMaterial: false,
                isBatman: false,
                pillBackground: Color(red: 0.980, green: 0.965, blue: 0.933), // #FAF6EE
                activePillHighlight: Color(red: 0.969, green: 0.890, blue: 0.902), // #F7E3E6
                surfaceHighlight: NotchTheme.tulipCoral.opacity(0.10),
                accent: NotchTheme.tulipCoral,
                accentForeground: .white,
                textPrimary: Color(red: 37.0 / 255.0, green: 35.0 / 255.0, blue: 31.0 / 255.0), // #25231F
                textSecondary: Color(red: 102.0 / 255.0, green: 97.0 / 255.0, blue: 86.0 / 255.0), // #666156
                textTertiary: Color(red: 150.0 / 255.0, green: 142.0 / 255.0, blue: 127.0 / 255.0), // #968E7F
                completedTextColor: Color(red: 102.0 / 255.0, green: 97.0 / 255.0, blue: 86.0 / 255.0).opacity(0.75),
                placeholderColor: Color(red: 163.0 / 255.0, green: 154.0 / 255.0, blue: 138.0 / 255.0), // #A39A8A
                iconMuted: Color(red: 122.0 / 255.0, green: 125.0 / 255.0, blue: 110.0 / 255.0), // #7A7D6E
                cardBorder: Color(red: 227.0 / 255.0, green: 216.0 / 255.0, blue: 202.0 / 255.0), // #E3D8CA
                divider: Color(red: 237.0 / 255.0, green: 229.0 / 255.0, blue: 216.0 / 255.0), // #EDE5D8
                borderColor: NotchTheme.tulipCoral.opacity(0.22),
                scrollbarTrack: Color(red: 239.0 / 255.0, green: 231.0 / 255.0, blue: 219.0 / 255.0),
                scrollbarThumb: NotchTheme.tulipCoral.opacity(0.45),
                mathHighlight: NotchTheme.tulipSage,
                nsTextColor: NSColor(red: 37.0 / 255.0, green: 35.0 / 255.0, blue: 31.0 / 255.0, alpha: 1.0),
                nsPlaceholderColor: NSColor(red: 163.0 / 255.0, green: 154.0 / 255.0, blue: 138.0 / 255.0, alpha: 1.0),
                nsScrollerColor: NSColor(red: 224.0 / 255.0, green: 72.0 / 255.0, blue: 92.0 / 255.0, alpha: 0.45),
                nsScrollerTrackColor: NSColor(red: 239.0 / 255.0, green: 231.0 / 255.0, blue: 219.0 / 255.0, alpha: 1.0),
                nsMathHighlightColor: NSColor(red: 58.0 / 255.0, green: 125.0 / 255.0, blue: 82.0 / 255.0, alpha: 1.0),
                isLight: true
            )
        }
    }
}

public struct NotchTheme {
    public static let orange = Color(red: 1.0, green: 137.0 / 255.0, blue: 44.0 / 255.0) // #FF892C
    public static let batYellow = Color(red: 245.0 / 255.0, green: 197.0 / 255.0, blue: 24.0 / 255.0) // #F5C518
    public static let jjkPurple = Color(red: 168.0 / 255.0, green: 85.0 / 255.0, blue: 247.0 / 255.0) // #A855F7
    public static let jjkCyan = Color(red: 34.0 / 255.0, green: 211.0 / 255.0, blue: 238.0 / 255.0) // #22D3EE
    public static let jjkCrimson = Color(red: 255.0 / 255.0, green: 36.0 / 255.0, blue: 66.0 / 255.0) // #FF2442
    public static let spiderRed = Color(red: 255.0 / 255.0, green: 42.0 / 255.0, blue: 75.0 / 255.0) // #FF2A4B
    public static let spiderCyan = Color(red: 0.0, green: 229.0 / 255.0, blue: 1.0) // #00E5FF
    public static let barbiePink = Color(red: 224.0 / 255.0, green: 33.0 / 255.0, blue: 138.0 / 255.0) // #E0218A
    public static let barbieLightPink = Color(red: 1.0, green: 119.0 / 255.0, blue: 194.0 / 255.0) // #FF77C2
    public static let tulipCoral = Color(red: 224.0 / 255.0, green: 72.0 / 255.0, blue: 92.0 / 255.0) // #E0485C
    public static let tulipBlush = Color(red: 244.0 / 255.0, green: 139.0 / 255.0, blue: 152.0 / 255.0) // #F48B98
    public static let tulipSage = Color(red: 75.0 / 255.0, green: 130.0 / 255.0, blue: 91.0 / 255.0) // #4B825B
    public static let iris = Color(red: 93.0 / 255.0, green: 95.0 / 255.0, blue: 239.0 / 255.0) // #5D5FEF
    public static let weekendRed = Color(red: 1.0, green: 0.0, blue: 68.0 / 255.0) // #FF0044
    public static let secondaryHoverOverlay = Color(red: 135.0 / 255.0, green: 135.0 / 255.0, blue: 135.0 / 255.0).opacity(0.50)
    public static let primaryHoverOverlay = Color.black.opacity(0.20)

    public static var current: ThemePalette {
        ThemePalette.palette(for: AppState.shared.theme)
    }

    public static var textPrimary: Color { current.textPrimary }
    public static var textSecondary: Color { current.textSecondary }
    public static var textTertiary: Color { current.textTertiary }
    public static var divider: Color { current.divider }
    public static var panelBackground: Color { current.panelBackground }
    public static var pillBackground: Color { current.pillBackground }
    public static var activePillHighlight: Color { current.activePillHighlight }
}

public extension Color {
    init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6 || cleaned.count == 3 else { return nil }
        if cleaned.count == 3 {
            cleaned = cleaned.map { "\($0)\($0)" }.joined()
        }
        guard let intVal = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((intVal >> 16) & 0xFF) / 255.0
        let g = Double((intVal >> 8) & 0xFF) / 255.0
        let b = Double(intVal & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

public struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: [Corner] = [.bottomLeft, .bottomRight]

    public enum Corner: Sendable {
        case topLeft, topRight, bottomLeft, bottomRight
    }

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        let tr: CGFloat = corners.contains(.topRight) ? radius : 0
        let tl: CGFloat = corners.contains(.topLeft) ? radius : 0
        let br: CGFloat = corners.contains(.bottomRight) ? radius : 0
        let bl: CGFloat = corners.contains(.bottomLeft) ? radius : 0

        path.move(to: CGPoint(x: rect.minX + tl, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - tr, y: rect.minY))
        if tr > 0 {
            path.addArc(center: CGPoint(x: rect.maxX - tr, y: rect.minY + tr), radius: tr, startAngle: Angle(degrees: -90), endAngle: Angle(degrees: 0), clockwise: false)
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - br))
        if br > 0 {
            path.addArc(center: CGPoint(x: rect.maxX - br, y: rect.maxY - br), radius: br, startAngle: Angle(degrees: 0), endAngle: Angle(degrees: 90), clockwise: false)
        }
        path.addLine(to: CGPoint(x: rect.minX + bl, y: rect.maxY))
        if bl > 0 {
            path.addArc(center: CGPoint(x: rect.minX + bl, y: rect.maxY - bl), radius: bl, startAngle: Angle(degrees: 90), endAngle: Angle(degrees: 180), clockwise: false)
        }
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + tl))
        if tl > 0 {
            path.addArc(center: CGPoint(x: rect.minX + tl, y: rect.minY + tl), radius: tl, startAngle: Angle(degrees: 180), endAngle: Angle(degrees: 270), clockwise: false)
        }
        path.closeSubpath()
        return path
    }
}

/// Open U-shaped border tracing left, bottom-left curve, bottom, bottom-right curve, and right (NO top border)
public struct BottomOpenBorder: Shape {
    public var radius: CGFloat

    public init(radius: CGFloat = 32) {
        self.radius = radius
    }

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = min(radius, min(rect.width / 2, rect.height))

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r))
        path.addArc(
            center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
            radius: r,
            startAngle: Angle(degrees: 180),
            endAngle: Angle(degrees: 90),
            clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
            radius: r,
            startAngle: Angle(degrees: 90),
            endAngle: Angle(degrees: 0),
            clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
