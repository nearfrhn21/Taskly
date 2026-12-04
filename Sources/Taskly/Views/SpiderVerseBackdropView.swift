import SwiftUI

// ============================================================================
// MARK: - SPIDER-VERSE (Miles Morales Comic Halftone × Chromatic Split)
// ============================================================================

/// Angular street-art Spider-Verse emblem silhouette
public struct SpiderEmblemShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Head diamond
        p.move(to: CGPoint(x: x(0.50), y: y(0.24)))
        p.addLine(to: CGPoint(x: x(0.57), y: y(0.34)))
        p.addLine(to: CGPoint(x: x(0.50), y: y(0.42)))
        p.addLine(to: CGPoint(x: x(0.43), y: y(0.34)))
        p.closeSubpath()

        // Sharp angular abdomen
        p.move(to: CGPoint(x: x(0.50), y: y(0.43)))
        p.addLine(to: CGPoint(x: x(0.60), y: y(0.58)))
        p.addLine(to: CGPoint(x: x(0.50), y: y(0.84)))
        p.addLine(to: CGPoint(x: x(0.40), y: y(0.58)))
        p.closeSubpath()

        // Helper for symmetrical angular legs (stroke-like thin tapered polygons)
        func addLeg(_ pts: [(CGFloat, CGFloat)]) {
            guard let first = pts.first else { return }
            p.move(to: CGPoint(x: x(first.0), y: y(first.1)))
            for pt in pts.dropFirst() {
                p.addLine(to: CGPoint(x: x(pt.0), y: y(pt.1)))
            }
            p.closeSubpath()
        }

        // Right 4 legs + Left 4 mirrored legs
        let rightLegs: [[(CGFloat, CGFloat)]] = [
            // Upper front leg
            [(0.55, 0.36), (0.72, 0.22), (0.80, 0.04), (0.84, 0.06), (0.75, 0.26), (0.57, 0.40)],
            // Upper mid leg
            [(0.56, 0.43), (0.82, 0.30), (0.98, 0.42), (0.95, 0.46), (0.81, 0.36), (0.57, 0.47)],
            // Lower mid leg
            [(0.57, 0.50), (0.84, 0.52), (0.96, 0.76), (0.91, 0.78), (0.80, 0.57), (0.57, 0.54)],
            // Lower back leg
            [(0.56, 0.57), (0.74, 0.72), (0.78, 0.96), (0.73, 0.96), (0.69, 0.75), (0.54, 0.61)]
        ]

        for leg in rightLegs {
            addLeg(leg)
            addLeg(leg.map { (1.0 - $0.0, $0.1) })
        }

        return p
    }
}

/// Geometric corner spider-web (anchored at top-left or bottom-right)
public struct CornerWebShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let origin = CGPoint(x: rect.maxX, y: rect.maxY)
        let maxR = hypot(w, h)

        var p = Path()
        let spokeAngles: [CGFloat] = [180, 198, 216, 234, 252, 270].map { $0 * .pi / 180 }

        // Radial spokes
        for angle in spokeAngles {
            p.move(to: origin)
            p.addLine(to: CGPoint(x: origin.x + cos(angle) * maxR, y: origin.y + sin(angle) * maxR))
        }

        // Curved web rings
        let ringRadii: [CGFloat] = [0.22, 0.42, 0.64, 0.86]
        for ratio in ringRadii {
            let r = min(w, h) * ratio
            for idx in 0..<(spokeAngles.count - 1) {
                let a1 = spokeAngles[idx]
                let a2 = spokeAngles[idx + 1]
                let mid = (a1 + a2) * 0.5
                let p1 = CGPoint(x: origin.x + cos(a1) * r, y: origin.y + sin(a1) * r)
                let p2 = CGPoint(x: origin.x + cos(a2) * r, y: origin.y + sin(a2) * r)
                let ctrl = CGPoint(x: origin.x + cos(mid) * (r * 0.88), y: origin.y + sin(mid) * (r * 0.88))
                p.move(to: p1)
                p.addQuadCurve(to: p2, control: ctrl)
            }
        }

        return p
    }
}

/// Expressive Spider-Verse mask lenses silhouette (for Settings modal corner)
public struct SpiderLensesShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Left dynamic comic lens
        p.move(to: CGPoint(x: x(0.06), y: y(0.28)))
        p.addQuadCurve(to: CGPoint(x: x(0.45), y: y(0.62)), control: CGPoint(x: x(0.28), y: y(0.32)))
        p.addQuadCurve(to: CGPoint(x: x(0.14), y: y(0.76)), control: CGPoint(x: x(0.30), y: y(0.84)))
        p.addQuadCurve(to: CGPoint(x: x(0.06), y: y(0.28)), control: CGPoint(x: x(0.03), y: y(0.56)))
        p.closeSubpath()

        // Right dynamic comic lens (mirrored)
        p.move(to: CGPoint(x: x(0.94), y: y(0.28)))
        p.addQuadCurve(to: CGPoint(x: x(0.55), y: y(0.62)), control: CGPoint(x: x(0.72), y: y(0.32)))
        p.addQuadCurve(to: CGPoint(x: x(0.86), y: y(0.76)), control: CGPoint(x: x(0.70), y: y(0.84)))
        p.addQuadCurve(to: CGPoint(x: x(0.94), y: y(0.28)), control: CGPoint(x: x(0.97), y: y(0.56)))
        p.closeSubpath()

        return p
    }
}

/// Subtle Ben-Day comic halftone dot grid
public struct HalftoneCornerDots: View {
    public let color: Color

    public init(color: Color) {
        self.color = color
    }

    public var body: some View {
        Canvas { context, size in
            let step: CGFloat = 10
            let cols = Int(size.width / step) + 1
            let rows = Int(size.height / step) + 1
            for r in 0..<rows {
                for c in 0..<cols {
                    let px = CGFloat(c) * step + (r % 2 == 0 ? 0 : step * 0.5)
                    let py = CGFloat(r) * step
                    let nx = px / max(1, size.width)
                    let ny = py / max(1, size.height)
                    // Fade diagonally from bottom-left outward
                    let intensity = max(0, 1.0 - hypot(nx, 1.0 - ny) * 1.15)
                    if intensity > 0.08 {
                        let radius = 1.6 * intensity
                        let dotRect = CGRect(x: px - radius, y: py - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: dotRect), with: .color(color.opacity(0.24 * intensity)))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Across the Spider-Verse backdrop for Main Notch Card
public struct SpiderVersePanelBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            // Comic-ink midnight base
            LinearGradient(
                colors: [
                    Color(red: 9.0 / 255.0, green: 9.0 / 255.0, blue: 14.0 / 255.0),
                    Color(red: 18.0 / 255.0, green: 11.0 / 255.0, blue: 22.0 / 255.0),
                    Color(red: 10.0 / 255.0, green: 10.0 / 255.0, blue: 15.0 / 255.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Chromatic split glow (Cyan left + Miles Crimson right)
            RadialGradient(
                colors: [NotchTheme.spiderCyan.opacity(0.10), Color.clear],
                center: UnitPoint(x: 0.14, y: 0.85),
                startRadius: 4,
                endRadius: 130
            )

            RadialGradient(
                colors: [NotchTheme.spiderRed.opacity(0.13), Color.clear],
                center: UnitPoint(x: 0.86, y: 0.82),
                startRadius: 4,
                endRadius: 140
            )

            // Ben-Day comic halftone dots in bottom-left (cyan) & bottom-right (red)
            HStack {
                HalftoneCornerDots(color: NotchTheme.spiderCyan)
                    .frame(width: 150, height: 95)
                Spacer()
                HalftoneCornerDots(color: NotchTheme.spiderRed)
                    .frame(width: 150, height: 95)
                    .scaleEffect(x: -1, y: 1)
            }
            .frame(maxHeight: .infinity, alignment: .bottom)

            // Subtle corner spider-web threads (bottom-right)
            CornerWebShape()
                .stroke(Color.white.opacity(0.065), lineWidth: 0.7)
                .frame(width: 120, height: 110)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

            // Chromatic-aberration offset Spider emblem watermark
            ZStack {
                SpiderEmblemShape()
                    .fill(NotchTheme.spiderCyan.opacity(0.07))
                    .offset(x: -2.5, y: 0)
                SpiderEmblemShape()
                    .fill(NotchTheme.spiderRed.opacity(0.09))
                    .offset(x: 2.5, y: 0)
                SpiderEmblemShape()
                    .fill(Color.white.opacity(0.03))
            }
            .frame(width: 84, height: 92)
            .offset(y: 12)
        }
        .allowsHitTesting(false)
    }
}

/// Across the Spider-Verse backdrop for Settings Modal
public struct SpiderVerseSettingsBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(
                colors: [
                    Color(red: 10.0 / 255.0, green: 10.0 / 255.0, blue: 16.0 / 255.0),
                    Color(red: 20.0 / 255.0, green: 11.0 / 255.0, blue: 24.0 / 255.0),
                    Color(red: 10.0 / 255.0, green: 10.0 / 255.0, blue: 15.0 / 255.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [NotchTheme.spiderCyan.opacity(0.09), Color.clear],
                center: UnitPoint(x: 0.12, y: 0.16),
                startRadius: 4,
                endRadius: 170
            )

            RadialGradient(
                colors: [NotchTheme.spiderRed.opacity(0.13), Color.clear],
                center: UnitPoint(x: 0.88, y: 0.88),
                startRadius: 6,
                endRadius: 185
            )

            // Halftone print texture in bottom-left
            HalftoneCornerDots(color: NotchTheme.spiderCyan)
                .frame(width: 170, height: 120)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

            // Corner spider web in bottom-right
            CornerWebShape()
                .stroke(Color.white.opacity(0.075), lineWidth: 0.75)
                .frame(width: 155, height: 150)

            // Subtle Spider-Verse mask lenses with chromatic red/cyan rim offset
            ZStack {
                SpiderLensesShape()
                    .stroke(NotchTheme.spiderCyan.opacity(0.18), lineWidth: 1.5)
                    .offset(x: -2, y: 0)
                SpiderLensesShape()
                    .stroke(NotchTheme.spiderRed.opacity(0.24), lineWidth: 1.5)
                    .offset(x: 2, y: 0)
                SpiderLensesShape()
                    .fill(Color.white.opacity(0.08))
            }
            .frame(width: 106, height: 54)
            .padding(.trailing, 14)
            .padding(.bottom, 52)
        }
        .allowsHitTesting(false)
    }
}
