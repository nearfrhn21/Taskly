import SwiftUI
import AppKit

public struct ThemePalette {
    public let panelBackground: Color
    public let usesMaterial: Bool
    public let isLiquidGlass: Bool
    public let pillBackground: Color
    public let activePillHighlight: Color
    public let surfaceHighlight: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textTertiary: Color
    public let placeholderColor: Color
    public let divider: Color
    public let borderColor: Color
    public let nsTextColor: NSColor
    public let nsPlaceholderColor: NSColor
    public let nsScrollerColor: NSColor
    public let isLight: Bool

    public static func palette(for theme: AppTheme) -> ThemePalette {
        switch theme {
        case .dark:
            // Default solid dark screen
            return ThemePalette(
                panelBackground: Color.black,
                usesMaterial: false,
                isLiquidGlass: false,
                pillBackground: Color.black,
                activePillHighlight: Color.white.opacity(0.16),
                surfaceHighlight: Color.white.opacity(0.12),
                textPrimary: Color.white,
                textSecondary: Color.white.opacity(0.55),
                textTertiary: Color.white.opacity(0.35),
                placeholderColor: Color.white.opacity(0.40),
                divider: Color.white.opacity(0.12),
                borderColor: Color.white.opacity(0.06),
                nsTextColor: .white,
                nsPlaceholderColor: NSColor(white: 1.0, alpha: 0.40),
                nsScrollerColor: NSColor(white: 1.0, alpha: 0.38),
                isLight: false
            )
        case .light:
            // Solid light screen with whisper-subtle border
            return ThemePalette(
                panelBackground: Color(red: 0.96, green: 0.96, blue: 0.97),
                usesMaterial: false,
                isLiquidGlass: false,
                pillBackground: Color(red: 0.95, green: 0.95, blue: 0.96),
                activePillHighlight: Color.black.opacity(0.10),
                surfaceHighlight: Color.black.opacity(0.08),
                textPrimary: Color(red: 0.10, green: 0.10, blue: 0.12),
                textSecondary: Color.black.opacity(0.55),
                textTertiary: Color.black.opacity(0.38),
                placeholderColor: Color.black.opacity(0.38),
                divider: Color.black.opacity(0.05),
                borderColor: Color.black.opacity(0.022),
                nsTextColor: NSColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1.0),
                nsPlaceholderColor: NSColor(white: 0.0, alpha: 0.38),
                nsScrollerColor: NSColor(white: 0.0, alpha: 0.30),
                isLight: true
            )
        case .liquidGlass:
            // Frosted Liquid Glass with full GPU behind-window blur and subtle translucent glow
            return ThemePalette(
                panelBackground: Color(red: 0.07, green: 0.08, blue: 0.10).opacity(0.44),
                usesMaterial: true,
                isLiquidGlass: true,
                pillBackground: Color(red: 0.07, green: 0.08, blue: 0.10).opacity(0.48),
                activePillHighlight: Color.white.opacity(0.22),
                surfaceHighlight: Color.white.opacity(0.16),
                textPrimary: Color.white,
                textSecondary: Color.white.opacity(0.75),
                textTertiary: Color.white.opacity(0.52),
                placeholderColor: Color.white.opacity(0.52),
                divider: Color.white.opacity(0.12),
                borderColor: Color.white.opacity(0.15),
                nsTextColor: .white,
                nsPlaceholderColor: NSColor(white: 1.0, alpha: 0.52),
                nsScrollerColor: NSColor(white: 1.0, alpha: 0.45),
                isLight: false
            )
        }
    }
}

/// Native AppKit behind-window frosted blur (full alphaValue = 1.0 for rich Gaussian blur without raw bleed-through)
public struct LiquidGlassBackdrop: NSViewRepresentable {
    public init() {}

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.alphaValue = 1.0
        view.appearance = NSAppearance(named: .vibrantDark)
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.state = .active
        nsView.alphaValue = 1.0
    }
}

public struct NotchTheme {
    public static let orange = Color(red: 1.0, green: 0.54, blue: 0.17) // #FF8A2B
    public static let weekendRed = Color(red: 0.95, green: 0.35, blue: 0.35)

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

    public static var liquidGlassSheen: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.12),
                Color.white.opacity(0.04),
                Color.clear,
                Color.white.opacity(0.05)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static var liquidGlassBorder: Color {
        Color.white.opacity(0.15)
    }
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

    public init(radius: CGFloat = 22) {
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
