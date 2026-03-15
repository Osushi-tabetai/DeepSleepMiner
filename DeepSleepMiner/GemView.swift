import SwiftUI

// MARK: - GemView: renders a mineral crystal in SwiftUI

struct GemView: View {
    let mineral: Mineral
    let quality: SleepQuality
    let size: CGFloat

    var body: some View {
        Canvas { ctx, canvasSize in
            let s = canvasSize.width
            let c = mineral.color

            switch quality {
            case .high:
                drawEuhedralCrystal(ctx: ctx, size: s, color: c)
            case .mid:
                drawRawCrystal(ctx: ctx, size: s, color: c)
            case .low:
                drawMassiveCrystal(ctx: ctx, size: s, color: c)
            }
        }
        .frame(width: size, height: size)
    }

    // Perfect geometric crystal
    private func drawEuhedralCrystal(ctx: GraphicsContext, size: CGFloat, color: Color) {
        let cx = size / 2
        let cy = size / 2
        let r  = size * 0.42

        // Six faces of a stylized gem
        let topFace = facePath([
            CGPoint(x: cx, y: cy - r),
            CGPoint(x: cx + r * 0.7, y: cy - r * 0.35),
            CGPoint(x: cx, y: cy)
        ])
        ctx.fill(topFace, with: .color(color.opacity(0.95)))

        let rightFace = facePath([
            CGPoint(x: cx + r * 0.7, y: cy - r * 0.35),
            CGPoint(x: cx + r * 0.7, y: cy + r * 0.35),
            CGPoint(x: cx, y: cy + r),
            CGPoint(x: cx, y: cy)
        ])
        ctx.fill(rightFace, with: .color(color.opacity(0.6)))

        let leftFace = facePath([
            CGPoint(x: cx, y: cy - r),
            CGPoint(x: cx - r * 0.7, y: cy - r * 0.35),
            CGPoint(x: cx, y: cy)
        ])
        ctx.fill(leftFace, with: .color(color.opacity(0.75)))

        let leftBottomFace = facePath([
            CGPoint(x: cx - r * 0.7, y: cy - r * 0.35),
            CGPoint(x: cx - r * 0.7, y: cy + r * 0.35),
            CGPoint(x: cx, y: cy + r),
            CGPoint(x: cx, y: cy)
        ])
        ctx.fill(leftBottomFace, with: .color(color.opacity(0.45)))

        // Outline
        let outline = facePath([
            CGPoint(x: cx, y: cy - r),
            CGPoint(x: cx + r * 0.7, y: cy - r * 0.35),
            CGPoint(x: cx + r * 0.7, y: cy + r * 0.35),
            CGPoint(x: cx, y: cy + r),
            CGPoint(x: cx - r * 0.7, y: cy + r * 0.35),
            CGPoint(x: cx - r * 0.7, y: cy - r * 0.35)
        ])
        ctx.stroke(outline, with: .color(color.opacity(0.8)), lineWidth: 0.8)

        // Highlight
        var highlight = Path()
        highlight.addArc(center: CGPoint(x: cx - r * 0.18, y: cy - r * 0.32),
                         radius: r * 0.08, startAngle: .zero, endAngle: .degrees(360), clockwise: false)
        ctx.fill(highlight, with: .color(Color.white.opacity(0.5)))

        // Center divider lines
        var div = Path()
        div.move(to: CGPoint(x: cx, y: cy - r))
        div.addLine(to: CGPoint(x: cx, y: cy + r))
        ctx.stroke(div, with: .color(Color.white.opacity(0.12)), lineWidth: 0.5)
    }

    // Raw / rough crystal
    private func drawRawCrystal(ctx: GraphicsContext, size: CGFloat, color: Color) {
        let cx = size / 2
        let cy = size / 2

        let points: [CGPoint] = [
            CGPoint(x: cx + 2, y: cy - size * 0.38),
            CGPoint(x: cx + size * 0.38, y: cy - size * 0.1),
            CGPoint(x: cx + size * 0.32, y: cy + size * 0.28),
            CGPoint(x: cx + size * 0.06, y: cy + size * 0.4),
            CGPoint(x: cx - size * 0.36, y: cy + size * 0.25),
            CGPoint(x: cx - size * 0.38, y: cy - size * 0.08),
            CGPoint(x: cx - size * 0.1, y: cy - size * 0.38)
        ]

        let body = facePath(points)
        ctx.fill(body, with: .color(color.opacity(0.55)))
        ctx.stroke(body, with: .color(color.opacity(0.7)), lineWidth: 0.7)

        // Top facet highlight
        let top = facePath([
            points[0], points[1],
            CGPoint(x: cx + size * 0.1, y: cy - size * 0.1),
            CGPoint(x: cx - size * 0.05, y: cy - size * 0.18)
        ])
        ctx.fill(top, with: .color(color.opacity(0.85)))

        // Crack/impurity lines
        var crack1 = Path()
        crack1.move(to: CGPoint(x: cx - size * 0.2, y: cy))
        crack1.addLine(to: CGPoint(x: cx + size * 0.1, y: cy + size * 0.15))
        ctx.stroke(crack1, with: .color(Color(hex: "#5a4a38").opacity(0.4)), lineWidth: 0.8)
    }

    // Massive / chunky block
    private func drawMassiveCrystal(ctx: GraphicsContext, size: CGFloat, color: Color) {
        let inset = size * 0.15
        let rect = CGRect(x: inset, y: inset, width: size - inset*2, height: size - inset*2)
        var block = Path()
        block.addRoundedRect(in: rect, cornerSize: CGSize(width: 3, height: 3))
        ctx.fill(block, with: .color(color.opacity(0.45)))
        ctx.stroke(block, with: .color(color.opacity(0.4)), lineWidth: 0.5)

        // Inner block
        let inner = CGRect(x: inset + 4, y: inset + 4, width: rect.width - 8, height: rect.height - 8)
        var innerPath = Path()
        innerPath.addRoundedRect(in: inner, cornerSize: CGSize(width: 2, height: 2))
        ctx.fill(innerPath, with: .color(color.opacity(0.25)))

        // Crack lines
        for i in 0..<3 {
            let y = inset + rect.height * CGFloat(i + 1) / 4
            var line = Path()
            line.move(to: CGPoint(x: inset + 4, y: y + CGFloat.random(in: -2...2)))
            line.addLine(to: CGPoint(x: size - inset - 4, y: y + CGFloat.random(in: -2...2)))
            ctx.stroke(line, with: .color(Color(hex: "#5a4a38").opacity(0.3)), lineWidth: 0.7)
        }

        // Impurity blob
        var blob = Path()
        blob.addEllipse(in: CGRect(x: size * 0.55, y: size * 0.55, width: size * 0.12, height: size * 0.09))
        ctx.fill(blob, with: .color(Color(hex: "#3a3028").opacity(0.4)))
    }

    private func facePath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for pt in points.dropFirst() { path.addLine(to: pt) }
        path.closeSubpath()
        return path
    }
}

// MARK: - Shared Header

struct DSHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.custom("Georgia", size: 22))
                .foregroundColor(.dsGold)
            Text(subtitle)
                .font(.custom("Courier New", size: 9))
                .kerning(1.5)
                .textCase(.uppercase)
                .foregroundColor(.dsTextMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.dsBorderDim)
                .frame(height: 0.5)
        }
    }
}
