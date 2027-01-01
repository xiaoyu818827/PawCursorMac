import Foundation
import CoreGraphics
import AppKit

// 特效与表情符号绘制（移植自原版 Accents.cs，GDI+ → CoreGraphics，假定上下文 y 向下）
extension Cat {
    private func color(_ a: Double, _ r: Int, _ g: Int, _ b: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: CGFloat(max(0, min(255, a))) / 255)
    }
    private func fillEllipse(_ g: CGContext, _ c: NSColor, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        g.setFillColor(c.cgColor)
        g.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
    }
    private func strokeEllipse(_ g: CGContext, _ c: NSColor, _ width: CGFloat, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        g.setStrokeColor(c.cgColor)
        g.setLineWidth(width)
        g.strokeEllipse(in: CGRect(x: x, y: y, width: w, height: h))
    }
    private func polyline(_ g: CGContext, _ c: NSColor, _ width: CGFloat, _ pts: [CGPoint]) {
        guard pts.count > 1 else { return }
        g.setStrokeColor(c.cgColor)
        g.setLineWidth(width)
        g.setLineCap(.round)
        g.setLineJoin(.round)
        g.move(to: pts[0])
        for i in 1..<pts.count { g.addLine(to: pts[i]) }
        g.strokePath()
    }
    private func fadeColor(_ c: NSColor, _ alpha: Double) -> NSColor {
        let a = Ease.limit(alpha) * Double(c.alphaComponent)
        return c.withAlphaComponent(CGFloat(max(0, min(255, a))))
    }

    func drawSlap(_ g: CGContext, _ foot: V, _ power: Double, _ both: Bool) {
        if power <= 0.02 { return }
        let gx = CGFloat(foot.x + body.nose.x * 4.5)
        let gy = CGFloat(Axes.below * (foot.dot(Axes.camera.nose) + 4.5))
        let spread = 1 - power
        let baseAngle = atan2(body.nose.y * 0.45 + 0.2, body.nose.x)
        let alpha = 235 * Ease.limit(power * 1.25)
        let ink = coat == Cat.siamese ? color(alpha, 78, 52, 55) : color(alpha, 32, 26, 30)
        let count = both ? 6 : 5
        let span = both ? 2.65 : 2.35
        for k in 0..<count {
            let u = Double(k) / Double(count - 1) - 0.5
            let ang = baseAngle + u * span
            let r0 = (both ? 10.5 : 7.5) + spread * 5.5 + (k % 2 == 0 ? 1.1 : 0)
            let r1 = r0 + (both ? 5.6 : 4.8) + 1.8 * power
            let x0 = gx + CGFloat(cos(ang) * r0)
            let y0 = gy + CGFloat(sin(ang) * r0 * 0.52)
            let x1 = gx + CGFloat(cos(ang) * r1)
            let y1 = gy + CGFloat(sin(ang) * r1 * 0.52)
            polyline(g, ink, 2.05, [CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1)])
        }
        if power > 0.35 {
            let a = Ease.ramp(power, 0.35, 0.85)
            let sx = gx + CGFloat(cos(baseAngle - 1.2) * (14 + spread * 6))
            let sy = gy + CGFloat(sin(baseAngle - 1.2) * (7.5 + spread * 3))
            fillEllipse(g, color(165 * a, 255, 214, 112), sx - 2.1, sy - 2.1, 4.2, 4.2)
        }
    }

    func drawMeow(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let pop = 0.74 + 0.26 * Ease.smooth(alpha) + 0.095 * Ease.pulse(p.phase, 0.204, 0.079)
        let bx = CGFloat(Ease.bound(head.x + body.nose.x * 17, -60, 60))
        let by = CGFloat(Ease.bound(head.y - 62, -124, -52)) + CGFloat(sin(p.phase * Double.pi * 2) * 1.5)
        let a = 250 * Ease.limit(alpha)
        let strokeA = 240 * Ease.limit(alpha)
        g.saveGState()
        g.translateBy(x: bx, y: by)
        g.rotate(by: CGFloat((-3.2 + sin(p.phase * 8) * 2.75)) * .pi / 180)
        g.scaleBy(x: CGFloat(pop), y: CGFloat(pop))
        let fillC = color(a, 255, 253, 250)
        let edgeC = color(strokeA, 34, 28, 34)
        let tx = CGFloat(Ease.bound((head.x - Double(bx)) * 0.55, -18, 18))
        fillEllipse(g, fillC, tx * 0.60 - 3.5, 15.5, 7.0, 5.6)
        strokeEllipse(g, edgeC, 2.15, tx * 0.60 - 3.5, 15.5, 7.0, 5.6)
        fillEllipse(g, fillC, tx * 0.88 - 2.2, 23.2, 4.4, 3.8)
        strokeEllipse(g, edgeC, 2.15, tx * 0.88 - 2.2, 23.2, 4.4, 3.8)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: -36, y: 0))
        path.addCurve(to: CGPoint(x: 0, y: -14), control1: CGPoint(x: -35, y: -12), control2: CGPoint(x: -19, y: -14))
        path.addCurve(to: CGPoint(x: 36, y: 1), control1: CGPoint(x: 23, y: -14), control2: CGPoint(x: 36, y: -10))
        path.addCurve(to: CGPoint(x: 0, y: 13), control1: CGPoint(x: 36, y: 11), control2: CGPoint(x: 22, y: 14))
        path.addCurve(to: CGPoint(x: -36, y: 0), control1: CGPoint(x: -25, y: 13), control2: CGPoint(x: -37, y: 10))
        path.closeSubpath()
        g.setFillColor(fillC.cgColor)
        g.addPath(path); g.fillPath()
        g.setStrokeColor(edgeC.cgColor)
        g.setLineWidth(2.15)
        g.addPath(path); g.strokePath()
        let w2: CGFloat = 2.55
        polyline(g, edgeC, w2, [CGPoint(x: -28, y: 5), CGPoint(x: -26, y: -5), CGPoint(x: -22, y: 2), CGPoint(x: -18, y: -5), CGPoint(x: -17, y: 5)])
        polyline(g, edgeC, w2, [CGPoint(x: -7, y: -6), CGPoint(x: -13, y: -6), CGPoint(x: -14, y: 4), CGPoint(x: -7, y: 4)])
        polyline(g, edgeC, w2, [CGPoint(x: -13, y: -1), CGPoint(x: -9, y: -1)])
        strokeEllipse(g, edgeC, w2, -4.2, -6.4, 9.2, 11.3)
        polyline(g, edgeC, w2, [CGPoint(x: 8, y: -5), CGPoint(x: 10, y: 5), CGPoint(x: 15, y: -2), CGPoint(x: 17, y: 5), CGPoint(x: 22, y: -5)])
        polyline(g, edgeC, w2, [CGPoint(x: 27.5, y: -5.5), CGPoint(x: 26, y: 1)])
        polyline(g, edgeC, w2, [CGPoint(x: 25.2, y: 5), CGPoint(x: 25.7, y: 5)])
        g.restoreGState()
    }

    func drawWoof(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let pop = 0.74 + 0.26 * Ease.smooth(alpha) + 0.095 * Ease.pulse(p.phase, 0.204, 0.079)
        let bx = CGFloat(Ease.bound(head.x + body.nose.x * 17, -60, 60))
        let by = CGFloat(Ease.bound(head.y - 62, -124, -52)) + CGFloat(sin(p.phase * Double.pi * 2) * 1.5)
        let a = 250 * Ease.limit(alpha)
        let strokeA = 240 * Ease.limit(alpha)
        g.saveGState()
        g.translateBy(x: bx, y: by)
        g.rotate(by: CGFloat((-3.2 + sin(p.phase * 8) * 2.75)) * .pi / 180)
        g.scaleBy(x: CGFloat(pop), y: CGFloat(pop))
        let fillC = color(a, 255, 253, 250)
        let edgeC = color(strokeA, 34, 28, 34)
        let tx = CGFloat(Ease.bound((head.x - Double(bx)) * 0.55, -18, 18))
        fillEllipse(g, fillC, tx * 0.60 - 3.5, 15.5, 7.0, 5.6)
        strokeEllipse(g, edgeC, 2.15, tx * 0.60 - 3.5, 15.5, 7.0, 5.6)
        fillEllipse(g, fillC, tx * 0.88 - 2.2, 23.2, 4.4, 3.8)
        strokeEllipse(g, edgeC, 2.15, tx * 0.88 - 2.2, 23.2, 4.4, 3.8)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -36, y: 0))
        path.addCurve(to: CGPoint(x: 0, y: -14), control1: CGPoint(x: -35, y: -12), control2: CGPoint(x: -19, y: -14))
        path.addCurve(to: CGPoint(x: 36, y: 1), control1: CGPoint(x: 23, y: -14), control2: CGPoint(x: 36, y: -10))
        path.addCurve(to: CGPoint(x: 0, y: 13), control1: CGPoint(x: 36, y: 11), control2: CGPoint(x: 22, y: 14))
        path.addCurve(to: CGPoint(x: -36, y: 0), control1: CGPoint(x: -25, y: 13), control2: CGPoint(x: -37, y: 10))
        path.closeSubpath()
        g.setFillColor(fillC.cgColor)
        g.addPath(path); g.fillPath()
        g.setStrokeColor(edgeC.cgColor)
        g.setLineWidth(2.15)
        g.addPath(path); g.strokePath()
        let w2: CGFloat = 2.55
        polyline(g, edgeC, w2, [CGPoint(x: -31, y: -6), CGPoint(x: -27, y: 5), CGPoint(x: -23, y: -3), CGPoint(x: -19, y: 5), CGPoint(x: -15, y: -6)])
        strokeEllipse(g, edgeC, w2, -12.6, -6.4, 9.2, 11.3)
        strokeEllipse(g, edgeC, w2, -1.4, -6.4, 9.2, 11.3)
        polyline(g, edgeC, w2, [CGPoint(x: 10.5, y: -6), CGPoint(x: 10.5, y: 5)])
        polyline(g, edgeC, w2, [CGPoint(x: 10.5, y: -6), CGPoint(x: 19, y: -6)])
        polyline(g, edgeC, w2, [CGPoint(x: 10.5, y: -1), CGPoint(x: 16.5, y: -1)])
        g.restoreGState()
    }

    func drawSnooze(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let ox = CGFloat(head.x + 20)
        let oy = CGFloat(head.y - 22)
        for k in 0..<3 {
            let u = Ease.fraction(beat * 0.32 + Double(k) / 3.0)
            let fade = Ease.window(u, 0, 0.18, 0.75, 1) * alpha
            if fade <= 0.02 { continue }
            let x = ox + CGFloat(u * 15 + sin(u * Double.pi * 2) * 1.8)
            let y = oy - CGFloat(u * 36)
            let sz: CGFloat = 5.6 + CGFloat(u * 5.5)
            let a = 195 * fade
            let slope = sz * CGFloat(0.15 * sin(9 * u))
            polyline(g, color(a, 56, 51, 63), sz * 0.19, [
                CGPoint(x: x, y: y), CGPoint(x: x + sz * 0.83, y: y + slope),
                CGPoint(x: x - sz * 0.06, y: y + sz), CGPoint(x: x + sz * 0.83, y: y + sz + slope)
            ])
        }
    }

    func drawHeartShape(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ fillC: NSColor, _ strokeC: NSColor) {
        g.saveGState()
        g.translateBy(x: x, y: y)
        let s = size
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: s * 0.9))
        path.addCurve(to: CGPoint(x: 0, y: -s * 0.25), control1: CGPoint(x: -s * 1.2, y: s * 0.1), control2: CGPoint(x: -s * 1.15, y: -s * 0.85))
        path.addCurve(to: CGPoint(x: 0, y: s * 0.9), control1: CGPoint(x: s * 1.15, y: -s * 0.85), control2: CGPoint(x: s * 1.2, y: s * 0.1))
        path.closeSubpath()
        g.setFillColor(fillC.cgColor)
        g.addPath(path); g.fillPath()
        if strokeC.alphaComponent > 0 {
            g.setStrokeColor(strokeC.cgColor)
            g.setLineWidth(1.1)
            g.addPath(path); g.strokePath()
        }
        g.restoreGState()
    }

    func drawHearts(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let cx = CGFloat(head.x), cy = CGFloat(head.y - 22)
        let gold = color(245, 232, 191, 72)
        let pink = color(245, 255, 142, 162)
        for k in 0..<3 {
            let u = Ease.fraction(p.phase * 0.55 + Double(k) * 0.333)
            let fade = Ease.window(u, 0, 0.16, 0.74, 1) * alpha
            if fade <= 0.02 { continue }
            let side: CGFloat = k == 0 ? -19 : k == 1 ? 21 : 14
            let hx = cx + side + CGFloat(sin(u * Double.pi * 2 + Double(k)) * 3.5)
            let hy = cy - CGFloat(u * 24) + (k == 2 ? 6 : 0)
            let sz: CGFloat = 3.8 + CGFloat(sin(u * Double.pi) * 2.0)
            let base = k != 1 ? pink : gold
            drawHeartShape(g, hx, hy, sz, fadeColor(base, fade), color(90 * fade, 255, 255, 255))
        }
        if alpha > 0.5 {
            let vib = Ease.ramp(alpha, 0.5, 0.85)
            let a = 125 * vib
            let mx = CGFloat((hips.x + chest.x) * 0.5)
            let my = CGFloat((hips.y + chest.y) * 0.5 - 2)
            for s in [-1.0, 1.0] {
                for ring in 0..<2 {
                    let r: CGFloat = 25 + CGFloat(ring) * 4.5
                    let start = s < 0 ? 152.0 : -28.0
                    var pts: [CGPoint] = []
                    for t in 0...20 {
                        let ang = (start + 56.0 * Double(t) / 20.0) * .pi / 180
                        pts.append(CGPoint(x: mx + CGFloat(cos(ang)) * r, y: my + CGFloat(sin(ang)) * r * 0.82))
                    }
                    polyline(g, color(a, 130, 126, 134), 1.45, pts)
                }
            }
        }
    }

    func drawStarShape(_ g: CGContext, _ x: CGFloat, _ y: CGFloat, _ outer: CGFloat, _ fillC: NSColor, _ edgeC: NSColor) {
        let inner = outer * 0.44
        let path = CGMutablePath()
        for i in 0..<10 {
            let ang = -Double.pi * 0.5 + Double(i) * Double.pi / 5.0
            let r = i % 2 == 0 ? outer : inner
            let pt = CGPoint(x: x + CGFloat(cos(ang)) * r, y: y + CGFloat(sin(ang)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        g.setFillColor(fillC.cgColor)
        g.addPath(path); g.fillPath()
        if edgeC.alphaComponent > 0 {
            g.setStrokeColor(edgeC.cgColor)
            g.setLineWidth(0.9)
            g.addPath(path); g.strokePath()
        }
    }

    func drawStars(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let cx = CGFloat(head.x * 0.65 + chest.x * 0.35)
        let topY = CGFloat(min(min(head.y, chest.y), min(paws[0].y, paws[1].y)))
        let cy = min(CGFloat(min(head.y, chest.y) - 22), topY - 12)
        for k in 0..<4 {
            let ang = p.phase * 2.4 + Double(k) * Double.pi * 0.5
            let sx = cx + CGFloat(cos(ang) * 22)
            let sy = cy + CGFloat(sin(ang) * 7.5)
            let depth = 0.82 + 0.22 * sin(ang)
            let a = 240 * alpha * (0.72 + 0.28 * sin(ang))
            let fillC = color(a, 244, 200, 66)
            let rim = color(a * 0.55, 168, 120, 24)
            drawStarShape(g, sx, sy, CGFloat(4.3 * depth), fillC, rim)
        }
    }

    func drawSpinner(_ g: CGContext, _ alpha: Double) {
        if alpha <= 0.02 { return }
        let spot = face.nose.z > 0.15 ? head + face.project(0, 6.8, 17.2) * headSize : head + Axes.camera.up * 26
        let cx = CGFloat(spot.x), cy = CGFloat(spot.y)
        let phase = Ease.fraction(beat * 1.25)
        let dots = 8
        for k in 0..<dots {
            let ang = Double(k) * Ease.tau / Double(dots) - Double.pi * 0.5
            let dist = Ease.fraction(phase - Double(k) / Double(dots))
            let weight = Ease.limit(1 - dist * 1.15)
            let r: CGFloat = 1.15 + 0.75 * CGFloat(weight)
            let dx = cx + CGFloat(cos(ang) * 4.8)
            let dy = cy + CGFloat(sin(ang) * 4.8)
            let bgA = (40 + 105 * weight) * alpha
            let fgA = (65 + 190 * weight) * alpha
            fillEllipse(g, color(bgA, 48, 42, 48), dx - r - 0.55, dy - r - 0.55, 2 * (r + 0.55), 2 * (r + 0.55))
            fillEllipse(g, color(fgA, 255, 255, 255), dx - r, dy - r, 2 * r, 2 * r)
        }
    }

    func drawYarnThread(_ g: CGContext) {
        if yarnRadius < 3 { return }
        if yarnPos.z < max(head.z, chest.z) - 12 { return }
        let x = CGFloat(yarnPos.x), y = CGFloat(yarnPos.y + yarnRadius * 0.68)
        let dir: CGFloat = body.nose.x >= 0 ? 1 : -1
        let wag = CGFloat(sin(beat * 3.6)) * 2.4
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x + dir * 4, y: y))
        path.addCurve(to: CGPoint(x: x + dir * 23, y: y + 4 + wag * 0.5),
                      control1: CGPoint(x: x + dir * 11, y: y + 6 + wag),
                      control2: CGPoint(x: x + dir * 15, y: y - 2 - wag))
        g.setStrokeColor(color(205, 190, 45, 89).cgColor)
        g.setLineWidth(1.65)
        g.setLineCap(.round)
        g.addPath(path); g.strokePath()
    }

    func accents(_ g: CGContext) {
        drawYarnThread(g)
        if p.slapL > 0.02 && p.slapR > 0.02 {
            drawSlap(g, (paws[0] + paws[1]) * 0.5, max(p.slapL, p.slapR), true)
        } else {
            if p.slapL > 0.02 { drawSlap(g, paws[0], p.slapL, false) }
            if p.slapR > 0.02 { drawSlap(g, paws[1], p.slapR, false) }
        }
        if p.spinner > 0.02 { drawSpinner(g, p.spinner) }
        if p.snooze > 0.02 { drawSnooze(g, p.snooze) }
        if p.hearts > 0.02 { drawHearts(g, p.hearts) }
        if p.stars > 0.02 { drawStars(g, p.stars) }
        if p.call > 0.02 {
            if isDog { drawWoof(g, p.call) } else { drawMeow(g, p.call) }
        }
    }
}
