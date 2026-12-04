import SwiftUI

// ============================================================================
// MARK: - TULIP FLOWER (Botanical Cream × Coral Tulip #E0485C × Sage #4B825B)
// ============================================================================

/// Minimalist tulip flower emblem (cupped blossom + slender stem + curved leaf)
public struct TulipEmblemShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Cupped tulip blossom (3 scalloped upper tips curving into rounded base)
        p.move(to: CGPoint(x: x(0.50), y: y(0.58)))
        // Left outer petal
        p.addCurve(
            to: CGPoint(x: x(0.20), y: y(0.14)),
            control1: CGPoint(x: x(0.24), y: y(0.56)),
            control2: CGPoint(x: x(0.16), y: y(0.34))
        )
        p.addQuadCurve(to: CGPoint(x: x(0.38), y: y(0.24)), control: CGPoint(x: x(0.32), y: y(0.15)))
        // Center peak petal
        p.addQuadCurve(to: CGPoint(x: x(0.50), y: y(0.05)), control: CGPoint(x: x(0.44), y: y(0.10)))
        p.addQuadCurve(to: CGPoint(x: x(0.62), y: y(0.24)), control: CGPoint(x: x(0.56), y: y(0.10)))
        // Right outer petal
        p.addQuadCurve(to: CGPoint(x: x(0.80), y: y(0.14)), control: CGPoint(x: x(0.68), y: y(0.15)))
        p.addCurve(
            to: CGPoint(x: x(0.50), y: y(0.58)),
            control1: CGPoint(x: x(0.84), y: y(0.34)),
            control2: CGPoint(x: x(0.76), y: y(0.56))
        )
        p.closeSubpath()

        // Slender vertical stem
        p.addRoundedRect(
            in: CGRect(x: x(0.46), y: y(0.55), width: w * 0.08, height: h * 0.42),
            cornerSize: CGSize(width: w * 0.04, height: w * 0.04)
        )

        // Sweeping right botanical leaf
        p.move(to: CGPoint(x: x(0.50), y: y(0.92)))
        p.addCurve(
            to: CGPoint(x: x(0.84), y: y(0.60)),
            control1: CGPoint(x: x(0.68), y: y(0.88)),
            control2: CGPoint(x: x(0.82), y: y(0.76))
        )
        p.addCurve(
            to: CGPoint(x: x(0.50), y: y(0.84)),
            control1: CGPoint(x: x(0.72), y: y(0.66)),
            control2: CGPoint(x: x(0.58), y: y(0.74))
        )
        p.closeSubpath()

        // Sweeping left botanical leaf
        p.move(to: CGPoint(x: x(0.50), y: y(0.94)))
        p.addCurve(
            to: CGPoint(x: x(0.18), y: y(0.64)),
            control1: CGPoint(x: x(0.33), y: y(0.90)),
            control2: CGPoint(x: x(0.20), y: y(0.78))
        )
        p.addCurve(
            to: CGPoint(x: x(0.50), y: y(0.86)),
            control1: CGPoint(x: x(0.30), y: y(0.70)),
            control2: CGPoint(x: x(0.42), y: y(0.76))
        )
        p.closeSubpath()

        return p
    }
}

/// Cupped tulip flower head only (for multi-colored botanical illustrations)
public struct TulipBloomShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()
        p.move(to: CGPoint(x: x(0.50), y: y(0.98)))
        p.addCurve(
            to: CGPoint(x: x(0.08), y: y(0.20)),
            control1: CGPoint(x: x(0.14), y: y(0.95)),
            control2: CGPoint(x: x(0.02), y: y(0.56))
        )
        p.addQuadCurve(to: CGPoint(x: x(0.35), y: y(0.36)), control: CGPoint(x: x(0.26), y: y(0.20)))
        p.addQuadCurve(to: CGPoint(x: x(0.50), y: y(0.04)), control: CGPoint(x: x(0.42), y: y(0.14)))
        p.addQuadCurve(to: CGPoint(x: x(0.65), y: y(0.36)), control: CGPoint(x: x(0.58), y: y(0.14)))
        p.addQuadCurve(to: CGPoint(x: x(0.92), y: y(0.20)), control: CGPoint(x: x(0.74), y: y(0.20)))
        p.addCurve(
            to: CGPoint(x: x(0.50), y: y(0.98)),
            control1: CGPoint(x: x(0.98), y: y(0.56)),
            control2: CGPoint(x: x(0.86), y: y(0.95))
        )
        p.closeSubpath()
        return p
    }
}

/// Sweeping curved botanical tulip leaf
public struct TulipLeafShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()
        p.move(to: CGPoint(x: x(0.10), y: y(1.00)))
        p.addCurve(
            to: CGPoint(x: x(0.95), y: y(0.06)),
            control1: CGPoint(x: x(0.24), y: y(0.54)),
            control2: CGPoint(x: x(0.58), y: y(0.22))
        )
        p.addCurve(
            to: CGPoint(x: x(0.28), y: y(1.00)),
            control1: CGPoint(x: x(0.84), y: y(0.48)),
            control2: CGPoint(x: x(0.54), y: y(0.78))
        )
        p.closeSubpath()
        return p
    }
}

/// Layered botanical tulip trio (stems, leaves, and coral/blush blossoms)
public struct TulipBouquetArtwork: View {
    public let opacityScale: Double

    public init(opacityScale: Double = 1.0) {
        self.opacityScale = opacityScale
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            // Sweeping sage stems
            Path { p in
                // Center tall stem
                p.move(to: CGPoint(x: 68, y: 138))
                p.addQuadCurve(to: CGPoint(x: 62, y: 40), control: CGPoint(x: 60, y: 92))
                // Left leaning stem
                p.move(to: CGPoint(x: 62, y: 138))
                p.addQuadCurve(to: CGPoint(x: 28, y: 62), control: CGPoint(x: 42, y: 98))
                // Right leaning stem
                p.move(to: CGPoint(x: 74, y: 138))
                p.addQuadCurve(to: CGPoint(x: 102, y: 56), control: CGPoint(x: 90, y: 96))
            }
            .stroke(NotchTheme.tulipSage.opacity(0.22 * opacityScale), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            .frame(width: 132, height: 138)

            // Botanical sage leaves
            TulipLeafShape()
                .fill(NotchTheme.tulipSage.opacity(0.16 * opacityScale))
                .frame(width: 58, height: 74)
                .offset(x: 24, y: 4)

            TulipLeafShape()
                .fill(NotchTheme.tulipSage.opacity(0.14 * opacityScale))
                .frame(width: 54, height: 68)
                .scaleEffect(x: -1, y: 1)
                .offset(x: -24, y: 6)

            // Left blush tulip blossom
            TulipBloomShape()
                .fill(NotchTheme.tulipBlush.opacity(0.22 * opacityScale))
                .frame(width: 28, height: 34)
                .rotationEffect(.degrees(-22))
                .offset(x: -38, y: -62)

            // Right coral tulip blossom
            TulipBloomShape()
                .fill(NotchTheme.tulipCoral.opacity(0.18 * opacityScale))
                .frame(width: 30, height: 36)
                .rotationEffect(.degrees(18))
                .offset(x: 36, y: -68)

            // Center hero coral tulip blossom
            TulipBloomShape()
                .fill(
                    LinearGradient(
                        colors: [
                            NotchTheme.tulipBlush.opacity(0.26 * opacityScale),
                            NotchTheme.tulipCoral.opacity(0.22 * opacityScale)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 36, height: 42)
                .rotationEffect(.degrees(-4))
                .offset(x: -4, y: -90)
        }
        .frame(width: 132, height: 138)
        .allowsHitTesting(false)
    }
}

/// Sunlit Botanical Tulip backdrop for Main Notch Card
public struct TulipPanelBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            // Warm ivory-cream paper gradient
            LinearGradient(
                colors: [
                    Color(red: 0.992, green: 0.980, blue: 0.957),
                    Color(red: 0.984, green: 0.957, blue: 0.945),
                    Color(red: 0.988, green: 0.973, blue: 0.953)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Soft golden morning sunbeam glow (top-left)
            RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.88, blue: 0.58).opacity(0.20),
                    Color.clear
                ],
                center: UnitPoint(x: 0.12, y: 0.18),
                startRadius: 4,
                endRadius: 150
            )

            // Soft coral petal glow (bottom-right)
            RadialGradient(
                colors: [
                    NotchTheme.tulipBlush.opacity(0.16),
                    Color.clear
                ],
                center: UnitPoint(x: 0.88, y: 0.84),
                startRadius: 6,
                endRadius: 145
            )

            // Subtle lone tilted tulip blossom on bottom-left edge
            TulipBloomShape()
                .fill(NotchTheme.tulipCoral.opacity(0.08))
                .frame(width: 26, height: 32)
                .rotationEffect(.degrees(-24))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, 18)
                .padding(.bottom, 10)

            // Graceful tulip bouquet in lower-right corner
            TulipBouquetArtwork(opacityScale: 0.72)
                .scaleEffect(0.86, anchor: .bottomTrailing)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 8)
                .offset(y: 12)
        }
        .allowsHitTesting(false)
    }
}

/// Sunlit Botanical Tulip backdrop for Settings Modal
public struct TulipSettingsBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(
                colors: [
                    Color(red: 0.992, green: 0.980, blue: 0.957),
                    Color(red: 0.984, green: 0.955, blue: 0.942),
                    Color(red: 0.990, green: 0.976, blue: 0.957)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.88, blue: 0.58).opacity(0.20),
                    Color.clear
                ],
                center: UnitPoint(x: 0.14, y: 0.12),
                startRadius: 6,
                endRadius: 180
            )

            RadialGradient(
                colors: [
                    NotchTheme.tulipBlush.opacity(0.16),
                    Color.clear
                ],
                center: UnitPoint(x: 0.88, y: 0.86),
                startRadius: 8,
                endRadius: 190
            )

            TulipBouquetArtwork(opacityScale: 0.88)
                .padding(.trailing, 4)
                .padding(.bottom, 34)
        }
        .allowsHitTesting(false)
    }
}
