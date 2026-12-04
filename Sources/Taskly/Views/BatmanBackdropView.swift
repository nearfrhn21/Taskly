import SwiftUI

// MARK: - Iconic Bat Emblem Vector Silhouette
public struct BatEmblemShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Start at top center between the cowl ears
        p.move(to: CGPoint(x: x(0.50), y: y(0.24)))

        // Right ear
        p.addLine(to: CGPoint(x: x(0.535), y: y(0.08)))
        p.addLine(to: CGPoint(x: x(0.565), y: y(0.28)))

        // Right upper inner curve to wingtip
        p.addCurve(
            to: CGPoint(x: x(0.75), y: y(0.26)),
            control1: CGPoint(x: x(0.62), y: y(0.32)),
            control2: CGPoint(x: x(0.69), y: y(0.20))
        )
        p.addCurve(
            to: CGPoint(x: x(1.00), y: y(0.18)),
            control1: CGPoint(x: x(0.84), y: y(0.32)),
            control2: CGPoint(x: x(0.94), y: y(0.25))
        )

        // Right outer wing sweep down & scalloped lower edge
        p.addCurve(
            to: CGPoint(x: x(0.78), y: y(0.68)),
            control1: CGPoint(x: x(0.97), y: y(0.42)),
            control2: CGPoint(x: x(0.89), y: y(0.56))
        )
        p.addQuadCurve(
            to: CGPoint(x: x(0.61), y: y(0.74)),
            control: CGPoint(x: x(0.71), y: y(0.60))
        )
        p.addQuadCurve(
            to: CGPoint(x: x(0.50), y: y(0.96)),
            control: CGPoint(x: x(0.55), y: y(0.72))
        )

        // Left scalloped lower edge mirrored
        p.addQuadCurve(
            to: CGPoint(x: x(0.39), y: y(0.74)),
            control: CGPoint(x: x(0.45), y: y(0.72))
        )
        p.addQuadCurve(
            to: CGPoint(x: x(0.22), y: y(0.68)),
            control: CGPoint(x: x(0.29), y: y(0.60))
        )
        p.addCurve(
            to: CGPoint(x: x(0.00), y: y(0.18)),
            control1: CGPoint(x: x(0.11), y: y(0.56)),
            control2: CGPoint(x: x(0.03), y: y(0.42))
        )

        // Left upper wing back to left ear
        p.addCurve(
            to: CGPoint(x: x(0.25), y: y(0.26)),
            control1: CGPoint(x: x(0.06), y: y(0.25)),
            control2: CGPoint(x: x(0.16), y: y(0.32))
        )
        p.addCurve(
            to: CGPoint(x: x(0.435), y: y(0.28)),
            control1: CGPoint(x: x(0.31), y: y(0.20)),
            control2: CGPoint(x: x(0.38), y: y(0.32))
        )

        // Left ear back to top center
        p.addLine(to: CGPoint(x: x(0.465), y: y(0.08)))
        p.addLine(to: CGPoint(x: x(0.50), y: y(0.24)))
        p.closeSubpath()

        return p
    }
}

// MARK: - Subtle Art-Deco Gotham Skyline Silhouette
public struct GothamSkylineShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()
        p.move(to: CGPoint(x: x(0.0), y: y(1.0)))

        let points: [(CGFloat, CGFloat)] = [
            (0.00, 0.72), (0.04, 0.72), (0.04, 0.45), (0.06, 0.45), (0.06, 0.34), (0.085, 0.34), (0.085, 0.45), (0.10, 0.45),
            (0.10, 0.66), (0.14, 0.66), (0.14, 0.52), (0.19, 0.52), (0.19, 0.74),
            (0.24, 0.74), (0.24, 0.38), (0.265, 0.20), (0.29, 0.38), (0.29, 0.68),
            (0.35, 0.68), (0.35, 0.56), (0.41, 0.56), (0.41, 0.78),
            (0.47, 0.78), (0.47, 0.62), (0.53, 0.62), (0.53, 0.76),
            (0.59, 0.76), (0.59, 0.48), (0.63, 0.48), (0.63, 0.30), (0.65, 0.14), (0.67, 0.30), (0.67, 0.48), (0.70, 0.48), (0.70, 0.70),
            (0.76, 0.70), (0.76, 0.42), (0.81, 0.42), (0.81, 0.64),
            (0.86, 0.64), (0.86, 0.36), (0.885, 0.24), (0.91, 0.36), (0.91, 0.58),
            (0.95, 0.58), (0.95, 0.70), (1.00, 0.70), (1.00, 1.00)
        ]

        for pt in points {
            p.addLine(to: CGPoint(x: x(pt.0), y: y(pt.1)))
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Subtle Dark Knight Cowl & Cape Bust Silhouette (for Settings Modal Corner)
public struct BatmanCowlSilhouetteShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Left cape shoulder rising to neck
        p.move(to: CGPoint(x: x(0.02), y: y(1.00)))
        p.addCurve(
            to: CGPoint(x: x(0.30), y: y(0.68)),
            control1: CGPoint(x: x(0.08), y: y(0.80)),
            control2: CGPoint(x: x(0.19), y: y(0.72))
        )
        // Left jawline & cheek up to left ear
        p.addLine(to: CGPoint(x: x(0.33), y: y(0.46)))
        p.addLine(to: CGPoint(x: x(0.32), y: y(0.04)))
        p.addLine(to: CGPoint(x: x(0.42), y: y(0.24)))

        // Crown of cowl
        p.addQuadCurve(
            to: CGPoint(x: x(0.58), y: y(0.24)),
            control: CGPoint(x: x(0.50), y: y(0.20))
        )

        // Right ear
        p.addLine(to: CGPoint(x: x(0.68), y: y(0.04)))
        p.addLine(to: CGPoint(x: x(0.67), y: y(0.46)))

        // Right jawline & cape shoulder down to bottom-right
        p.addLine(to: CGPoint(x: x(0.70), y: y(0.68)))
        p.addCurve(
            to: CGPoint(x: x(0.98), y: y(1.00)),
            control1: CGPoint(x: x(0.81), y: y(0.72)),
            control2: CGPoint(x: x(0.92), y: y(0.80))
        )
        p.closeSubpath()
        return p
    }
}

// MARK: - Main Notch Panel Batman Backdrop
/// Layered atmospheric Gotham backdrop: obsidian gradient, subtle Bat-Signal volumetric beam,
/// faint Bat-emblem watermark, and low-profile Art-Deco skyline silhouette along the bottom edge.
public struct BatmanPanelBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            // Deep Gotham midnight gradient
            LinearGradient(
                colors: [
                    Color(red: 7.0 / 255.0, green: 8.0 / 255.0, blue: 12.0 / 255.0),
                    Color(red: 12.0 / 255.0, green: 14.0 / 255.0, blue: 21.0 / 255.0),
                    Color(red: 8.0 / 255.0, green: 9.0 / 255.0, blue: 13.0 / 255.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Diagonal Bat-Signal searchlight glow cutting across the sky
            LinearGradient(
                colors: [
                    NotchTheme.batYellow.opacity(0.0),
                    NotchTheme.batYellow.opacity(0.055),
                    NotchTheme.batYellow.opacity(0.0)
                ],
                startPoint: .bottomLeading,
                endPoint: .topTrailing
            )
            .rotationEffect(.degrees(-12))

            // Soft circular Bat-Signal moon/spotlight halo behind emblem
            RadialGradient(
                colors: [
                    NotchTheme.batYellow.opacity(0.085),
                    NotchTheme.batYellow.opacity(0.025),
                    Color.clear
                ],
                center: UnitPoint(x: 0.50, y: 0.56),
                startRadius: 6,
                endRadius: 110
            )

            // Subtle centered Bat-emblem watermark
            BatEmblemShape()
                .fill(NotchTheme.batYellow.opacity(0.055))
                .frame(width: 146, height: 64)
                .offset(y: 12)

            // Subtle Art-Deco Gotham skyline along the bottom curve
            VStack {
                Spacer(minLength: 0)
                GothamSkylineShape()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 22.0 / 255.0, green: 26.0 / 255.0, blue: 38.0 / 255.0).opacity(0.55),
                                Color(red: 10.0 / 255.0, green: 12.0 / 255.0, blue: 18.0 / 255.0).opacity(0.85)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 36)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Settings Modal Batman Backdrop (with subtle Dark Knight cowl silhouette & Bat-Signal glow)
public struct BatmanSettingsBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(
                colors: [
                    Color(red: 8.0 / 255.0, green: 9.0 / 255.0, blue: 14.0 / 255.0),
                    Color(red: 13.0 / 255.0, green: 15.0 / 255.0, blue: 22.0 / 255.0),
                    Color(red: 7.0 / 255.0, green: 8.0 / 255.0, blue: 12.0 / 255.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Top Bat-Signal halo
            RadialGradient(
                colors: [
                    NotchTheme.batYellow.opacity(0.07),
                    Color.clear
                ],
                center: UnitPoint(x: 0.85, y: 0.12),
                startRadius: 4,
                endRadius: 160
            )

            // Subtle Gotham skyline along bottom
            GothamSkylineShape()
                .fill(Color(red: 24.0 / 255.0, green: 28.0 / 255.0, blue: 40.0 / 255.0).opacity(0.38))
                .frame(height: 44)

            // Subtle Dark Knight cowl silhouette in lower-right shadows with glowing white eyes
            ZStack {
                BatmanCowlSilhouetteShape()
                    .fill(Color.white.opacity(0.045))
                    .overlay(
                        BatmanCowlSilhouetteShape()
                            .stroke(NotchTheme.batYellow.opacity(0.08), lineWidth: 0.8)
                    )

                // Iconic narrow white cowl eye slits
                HStack(spacing: 14) {
                    Capsule()
                        .fill(NotchTheme.batYellow.opacity(0.28))
                        .frame(width: 11, height: 2.5)
                        .rotationEffect(.degrees(12))
                    Capsule()
                        .fill(NotchTheme.batYellow.opacity(0.28))
                        .frame(width: 11, height: 2.5)
                        .rotationEffect(.degrees(-12))
                }
                .offset(y: -14)
            }
            .frame(width: 124, height: 132)
            .offset(x: 10, y: 8)
        }
        .allowsHitTesting(false)
    }
}
