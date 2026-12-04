import SwiftUI

// ============================================================================
// MARK: - BARBIE (Dreamhouse Blush Pink × Hot Magenta #E0218A)
// ============================================================================

/// Iconic 4-point glam diamond sparkle star
public struct BarbieSparkleShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width * 0.5
        let ry = rect.height * 0.5

        var p = Path()
        p.move(to: CGPoint(x: cx, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: cy), control: CGPoint(x: cx + rx * 0.16, y: cy - ry * 0.16))
        p.addQuadCurve(to: CGPoint(x: cx, y: rect.maxY), control: CGPoint(x: cx + rx * 0.16, y: cy + ry * 0.16))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: cy), control: CGPoint(x: cx - rx * 0.16, y: cy + ry * 0.16))
        p.addQuadCurve(to: CGPoint(x: cx, y: rect.minY), control: CGPoint(x: cx - rx * 0.16, y: cy - ry * 0.16))
        p.closeSubpath()
        return p
    }
}

/// Chic Barbie ribbon bow emblem (for Theme picker, Settings header, & Onboarding)
public struct BarbieBowEmblemShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Left ribbon loop
        p.move(to: CGPoint(x: x(0.45), y: y(0.44)))
        p.addCurve(
            to: CGPoint(x: x(0.06), y: y(0.20)),
            control1: CGPoint(x: x(0.30), y: y(0.14)),
            control2: CGPoint(x: x(0.12), y: y(0.06))
        )
        p.addCurve(
            to: CGPoint(x: x(0.45), y: y(0.56)),
            control1: CGPoint(x: x(0.00), y: y(0.42)),
            control2: CGPoint(x: x(0.18), y: y(0.68))
        )
        p.closeSubpath()

        // Right ribbon loop
        p.move(to: CGPoint(x: x(0.55), y: y(0.44)))
        p.addCurve(
            to: CGPoint(x: x(0.94), y: y(0.20)),
            control1: CGPoint(x: x(0.70), y: y(0.14)),
            control2: CGPoint(x: x(0.88), y: y(0.06))
        )
        p.addCurve(
            to: CGPoint(x: x(0.55), y: y(0.56)),
            control1: CGPoint(x: x(1.00), y: y(0.42)),
            control2: CGPoint(x: x(0.82), y: y(0.68))
        )
        p.closeSubpath()

        // Center knot
        p.addEllipse(in: CGRect(x: x(0.41), y: y(0.36), width: w * 0.18, height: h * 0.28))

        // Left ribbon tail
        p.move(to: CGPoint(x: x(0.44), y: y(0.58)))
        p.addLine(to: CGPoint(x: x(0.22), y: y(0.94)))
        p.addLine(to: CGPoint(x: x(0.34), y: y(0.88)))
        p.addLine(to: CGPoint(x: x(0.48), y: y(0.62)))
        p.closeSubpath()

        // Right ribbon tail
        p.move(to: CGPoint(x: x(0.56), y: y(0.58)))
        p.addLine(to: CGPoint(x: x(0.78), y: y(0.94)))
        p.addLine(to: CGPoint(x: x(0.66), y: y(0.88)))
        p.addLine(to: CGPoint(x: x(0.52), y: y(0.62)))
        p.closeSubpath()

        return p
    }
}

/// Classic iconic Barbie ponytail side-profile silhouette (subtle watermark & Settings art)
public struct BarbieSilhouetteShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = { (u: CGFloat) -> CGFloat in rect.minX + u * w }
        let y = { (v: CGFloat) -> CGFloat in rect.minY + v * h }

        var p = Path()

        // Elegant collarbone / shoulder base rising into neck
        p.move(to: CGPoint(x: x(0.30), y: y(1.00)))
        p.addCurve(
            to: CGPoint(x: x(0.42), y: y(0.74)),
            control1: CGPoint(x: x(0.36), y: y(0.90)),
            control2: CGPoint(x: x(0.40), y: y(0.82))
        )
        // Chin, lips, petite nose, brow facing left
        p.addQuadCurve(to: CGPoint(x: x(0.30), y: y(0.66)), control: CGPoint(x: x(0.34), y: y(0.72)))
        p.addLine(to: CGPoint(x: x(0.32), y: y(0.61)))
        p.addLine(to: CGPoint(x: x(0.28), y: y(0.57)))
        p.addLine(to: CGPoint(x: x(0.33), y: y(0.53)))
        p.addLine(to: CGPoint(x: x(0.25), y: y(0.48))) // nose tip
        p.addLine(to: CGPoint(x: x(0.33), y: y(0.41))) // brow
        // Swept vintage bangs & high crown
        p.addCurve(
            to: CGPoint(x: x(0.54), y: y(0.14)),
            control1: CGPoint(x: x(0.30), y: y(0.26)),
            control2: CGPoint(x: x(0.40), y: y(0.12))
        )
        // Hair tie dip into iconic swooping high ponytail
        p.addQuadCurve(to: CGPoint(x: x(0.64), y: y(0.24)), control: CGPoint(x: x(0.62), y: y(0.16)))
        p.addCurve(
            to: CGPoint(x: x(0.94), y: y(0.44)),
            control1: CGPoint(x: x(0.76), y: y(0.12)),
            control2: CGPoint(x: x(0.96), y: y(0.24))
        )
        // Ponytail curled tip swinging back
        p.addCurve(
            to: CGPoint(x: x(0.72), y: y(0.74)),
            control1: CGPoint(x: x(0.92), y: y(0.62)),
            control2: CGPoint(x: x(0.86), y: y(0.78))
        )
        p.addCurve(
            to: CGPoint(x: x(0.76), y: y(0.48)),
            control1: CGPoint(x: x(0.78), y: y(0.66)),
            control2: CGPoint(x: x(0.80), y: y(0.56))
        )
        // Nape of neck down to back shoulder
        p.addCurve(
            to: CGPoint(x: x(0.62), y: y(0.74)),
            control1: CGPoint(x: x(0.70), y: y(0.58)),
            control2: CGPoint(x: x(0.62), y: y(0.64))
        )
        p.addCurve(
            to: CGPoint(x: x(0.74), y: y(1.00)),
            control1: CGPoint(x: x(0.64), y: y(0.84)),
            control2: CGPoint(x: x(0.69), y: y(0.92))
        )
        p.closeSubpath()
        return p
    }
}

/// Dreamhouse Pink backdrop for Main Notch Card
public struct BarbiePanelBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            // Soft cotton-candy blush gradient
            LinearGradient(
                colors: [
                    Color(red: 1.00, green: 0.96, blue: 0.98),
                    Color(red: 1.00, green: 0.91, blue: 0.96),
                    Color(red: 1.00, green: 0.94, blue: 0.97)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Soft Dreamhouse hot-pink corner glows
            RadialGradient(
                colors: [NotchTheme.barbieLightPink.opacity(0.22), Color.clear],
                center: UnitPoint(x: 0.12, y: 0.25),
                startRadius: 4,
                endRadius: 140
            )

            RadialGradient(
                colors: [NotchTheme.barbiePink.opacity(0.14), Color.clear],
                center: UnitPoint(x: 0.88, y: 0.82),
                startRadius: 4,
                endRadius: 145
            )

            // Delicate scattered glam diamond sparkles
            BarbieSparkleShape()
                .fill(NotchTheme.barbiePink.opacity(0.18))
                .frame(width: 14, height: 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 46)
                .padding(.leading, 28)

            BarbieSparkleShape()
                .fill(NotchTheme.barbieLightPink.opacity(0.28))
                .frame(width: 9, height: 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 64)
                .padding(.leading, 46)

            BarbieSparkleShape()
                .fill(NotchTheme.barbiePink.opacity(0.16))
                .frame(width: 12, height: 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.bottom, 26)
                .padding(.trailing, 34)

            // Subtle classic Barbie ponytail profile watermark in lower-right
            BarbieSilhouetteShape()
                .fill(NotchTheme.barbiePink.opacity(0.075))
                .frame(width: 92, height: 98)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 18)
                .offset(y: 8)
        }
        .allowsHitTesting(false)
    }
}

/// Dreamhouse Pink backdrop for Settings Modal
public struct BarbieSettingsBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(
                colors: [
                    Color(red: 1.00, green: 0.96, blue: 0.98),
                    Color(red: 1.00, green: 0.90, blue: 0.95),
                    Color(red: 1.00, green: 0.95, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [NotchTheme.barbieLightPink.opacity(0.22), Color.clear],
                center: UnitPoint(x: 0.14, y: 0.14),
                startRadius: 6,
                endRadius: 180
            )

            RadialGradient(
                colors: [NotchTheme.barbiePink.opacity(0.14), Color.clear],
                center: UnitPoint(x: 0.88, y: 0.86),
                startRadius: 8,
                endRadius: 190
            )

            // Glam sparkles
            BarbieSparkleShape()
                .fill(NotchTheme.barbiePink.opacity(0.20))
                .frame(width: 16, height: 16)
                .padding(.trailing, 112)
                .padding(.bottom, 134)

            BarbieSparkleShape()
                .fill(NotchTheme.barbieLightPink.opacity(0.32))
                .frame(width: 10, height: 10)
                .padding(.trailing, 96)
                .padding(.bottom, 152)

            // Subtle classic Barbie ponytail silhouette in lower-right
            BarbieSilhouetteShape()
                .fill(NotchTheme.barbiePink.opacity(0.085))
                .overlay(
                    BarbieSilhouetteShape()
                        .stroke(NotchTheme.barbiePink.opacity(0.12), lineWidth: 0.8)
                )
                .frame(width: 122, height: 130)
                .padding(.trailing, 8)
                .padding(.bottom, 42)
        }
        .allowsHitTesting(false)
    }
}
