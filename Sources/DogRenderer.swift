import AppKit
import CoreGraphics
import CoreText

// 狗狗精灵渲染：复用猫的 Kitten 状态机（位置/朝向/动作/时间），用设定图切出的 10 种犬精灵绘制
final class DogRenderer {
    struct LegInfo {
        let splitRow: Int
        let frontMin: Int, frontMax: Int
        let hindMin: Int, hindMax: Int
    }
    private static var cache: [String: CGImage?] = [:]
    private static var legCache: [Int: LegInfo?] = [:]
    private static var spriteDir: String = {
        if let res = Bundle.main.resourcePath {
            let p = res + "/sprites"
            if FileManager.default.fileExists(atPath: p) { return p }
        }
        let exe = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        let candidates = [exe.appendingPathComponent("../Resources/sprites").standardized.path,
                          FileManager.default.currentDirectoryPath + "/Resources/sprites"]
        return candidates.first { FileManager.default.fileExists(atPath: $0) } ?? candidates[0]
    }()

    static func sprite(_ breed: Int, _ view: Int) -> CGImage? {
        let key = view == 10 ? String(format: "dog_%02d_lie", breed) : String(format: "dog_%02d_%d", breed, view)
        if let c = cache[key] { return c }
        let img = NSImage(contentsOfFile: spriteDir + "/" + key + ".png")?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        cache[key] = img
        return img
    }

    static func legInfo(breed: Int, img: CGImage) -> LegInfo? {
        if let c = legCache[breed] { return c }
        let W = img.width, H = img.height
        var px = [UInt8](repeating: 0, count: W * H * 4)
        var computed: LegInfo?
        if let c = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                             space: CGColorSpaceCreateDeviceRGB(),
                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            c.draw(img, in: CGRect(x: 0, y: 0, width: W, height: H))
            func runs(at y: Int) -> [(Int, Int)] {
                var out: [(Int, Int)] = []; var s = -1
                for x in 0...W {
                    let on = x < W && px[(y * W + x) * 4 + 3] > 40
                    if on && s < 0 { s = x }
                    if !on && s >= 0 { out.append((s, x - 1)); s = -1 }
                }
                return out
            }
            var split = Int(Double(H) * 0.62)
            var found = false
            for y in Int(Double(H) * 0.45)..<H {
                let r = runs(at: y)
                if r.count < 2 { continue }
                for i in 0..<(r.count - 1) {
                    let gap = r[i + 1].0 - r[i].1 - 1
                    let mid = (r[i].1 + r[i + 1].0) / 2
                    if gap >= 8 && mid > Int(Double(W) * 0.18) && mid < Int(Double(W) * 0.62) {
                        split = max(0, y - 3); found = true; break
                    }
                }
                if found { break }
            }
            let legH = H - split
            let bandTop = min(H - 1, split + max(4, legH * 2 / 5))
            let bandBot = min(H - 1, split + max(8, legH * 4 / 5))
            var covered = [Bool](repeating: false, count: W)
            for y in bandTop...bandBot { for x in 0..<W where px[(y * W + x) * 4 + 3] > 40 { covered[x] = true } }
            var gapBest = (start: 0, len: 0), runStart = -1, seen = false
            for x in 0...W {
                let empty = x < W ? !covered[x] : true
                if empty && runStart < 0 { runStart = x }
                if !empty {
                    if runStart >= 0 {
                        if seen && x - runStart > gapBest.len { gapBest = (runStart, x - runStart) }
                        runStart = -1
                    }
                    seen = true
                }
            }
            let divider = gapBest.len >= 3 ? gapBest.start + gapBest.len / 2 : Int(Double(W) * 0.45)
            var fMin = W, fMax = 0, hMin = W, hMax = 0
            for x in 0..<W where covered[x] {
                if x < divider { fMin = min(fMin, x); fMax = max(fMax, x) }
                else { hMin = min(hMin, x); hMax = max(hMax, x) }
            }
            if fMax >= fMin && hMax >= hMin {
                computed = LegInfo(splitRow: split, frontMin: fMin, frontMax: fMax, hindMin: hMin, hindMax: hMax)
            }
        }
        legCache[breed] = computed
        return computed
    }

    // 文字在 y 向下的上下文中正着画
    private static func drawText(_ ctx: CGContext, _ s: String, at point: CGPoint, size: CGFloat, color: NSColor, bold: Bool = true) {
        let font = NSFont.systemFont(ofSize: size, weight: bold ? .heavy : .semibold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, [])
        ctx.saveGState()
        ctx.translateBy(x: point.x - CGFloat(bounds.width) / 2, y: point.y + CGFloat(bounds.height) / 2)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textMatrix = .identity
        ctx.textPosition = .zero
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func heart(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: NSColor) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: c.x, y: c.y + s * 0.9))
        p.addCurve(to: CGPoint(x: c.x, y: c.y - s * 0.25), control1: CGPoint(x: c.x - s * 1.2, y: c.y + s * 0.1), control2: CGPoint(x: c.x - s * 1.15, y: c.y - s * 0.85))
        p.addCurve(to: CGPoint(x: c.x, y: c.y + s * 0.9), control1: CGPoint(x: c.x + s * 1.15, y: c.y - s * 0.85), control2: CGPoint(x: c.x + s * 1.2, y: c.y + s * 0.1))
        p.closeSubpath()
        ctx.addPath(p); ctx.setFillColor(color.cgColor); ctx.fillPath()
    }

    static func draw(ctx: CGContext, side: CGFloat, unit: CGFloat, drawX: CGFloat, drawY: CGFloat,
                     pose: Posture, action: String, state: String, time: Double, breed: Int) {
        // 依据朝向选视图：0 正面坐、1 侧面（朝左）、2 背面、3 45°侧前（朝左）
        let yaw = atan2(sin(pose.yaw), cos(pose.yaw))
        let ay = abs(yaw)
        var view = 3, flip = false
        if ay < 0.55 { view = 3; flip = yaw > 0 }
        else if ay < 1.95 { view = 1; flip = yaw > 0 }
        else { view = 2; flip = false }

        var h = 88 * unit
        var anchorX: CGFloat = 0
        var baseY: CGFloat = 0
        var rot: CGFloat = 0
        var sx: CGFloat = 1
        var sy: CGFloat = 1
        var pivotY: CGFloat = 0
        var walking = false
        var swing: CGFloat = 0
        var lift: CGFloat = 0
        let breath = CGFloat(sin(time * 2.1))
        let ph = CGFloat(time) * (action == "run" ? 16 : 10)

        let sitLike = action == "sit" || action == "loading" || action == "pet" || action == "wash" || action == "knead" || action == "earScratch" || action == "peekBug" || action == "loading"
        switch action {
        case "idle":
            sy = 1 + 0.012 * breath
        case "walk":
            view = 1; flip = yaw > 0
            walking = true; swing = 0.22; lift = 3.0 * unit
            baseY = -abs(sin(ph)) * 1.5 * unit
            rot = 0.012 * breath
        case "run":
            view = 1; flip = yaw > 0
            walking = true; swing = 0.38; lift = 5.0 * unit
            baseY = -abs(sin(ph)) * 3.0 * unit
            rot = -0.03 + 0.02 * breath
        case "sit", "loading", "pet":
            view = 0; flip = false
            h = 96 * unit
            sy = 1 + 0.012 * breath
            if action == "pet" {
                rot = CGFloat(sin(time * 5)) * 0.05
                anchorX = CGFloat(sin(time * 5)) * 1.5 * unit
            }
        case "wash":
            view = 0; flip = false; h = 96 * unit
            rot = CGFloat(sin(time * 3)) * 0.02
            sy = 1 + 0.015 * CGFloat(sin(time * 6))
        case "knead":
            view = 0; flip = false; h = 96 * unit
            anchorX = CGFloat(sin(time * 6)) * 2.2 * unit
            sy = 1 + 0.02 * CGFloat(sin(time * 8))
        case "earScratch":
            view = 0; flip = false; h = 96 * unit
            rot = -0.06 + 0.03 * CGFloat(sin(time * 12))
        case "peekBug":
            view = 0; flip = false; h = 96 * unit
            rot = 0.02 * CGFloat(sin(time * 1.25))
            baseY = -1.5 * unit * CGFloat(Ease.window(Ease.fraction(time / 2.75), 0.3, 0.4, 0.66, 0.78))
        case "lieDown", "sleep":
            view = 10; flip = false; anchorX = -4 * unit
            sy = 1 + (action == "sleep" ? 0.014 : 0.008) * breath
            rot = action == "sleep" ? -0.008 : 0.006 * breath
        case "wake":
            view = 10; flip = false; anchorX = -4 * unit
            sy = 1.05
        case "roll":
            view = 1; flip = yaw > 0
            rot = CGFloat(pose.pitch)
            pivotY = h * 0.42
        case "purr360":
            view = 1; flip = yaw > 0
            sy = 1 + 0.02 * breath
        case "spinFall":
            view = 1; flip = yaw > 0
            rot = CGFloat(pose.roll)
            pivotY = h * 0.35
        case "pounce":
            view = 1; flip = yaw > 0
            baseY = -CGFloat(pose.offset.y) * unit
            rot = CGFloat(pose.pitch)
            pivotY = h * 0.25
            sx = 1.06; sy = 0.95
        case "startle":
            view = 3; flip = yaw > 0
            let k = CGFloat(min(1, max(0, pose.spark)))
            baseY = -CGFloat(pose.offset.y) * unit
            rot = CGFloat(sin(time * 45)) * 0.05 * k
            sy = 1 + 0.06 * k; sx = 1 - 0.04 * k
        default:
            if state == "pawLeft" || state == "pawRight" || state == "pawBoth" {
                let k = CGFloat(min(1, max(0, pose.spark)))
                rot = 0.13 * k
                anchorX = 6 * k * unit
                baseY = -3 * k * unit
            }
        }
        _ = sitLike

        let shadowW = 72 * unit, shadowH = 13 * unit
        ctx.setFillColor(NSColor(white: 0, alpha: 0.15).cgColor)
        ctx.fillEllipse(in: CGRect(x: drawX - shadowW / 2, y: drawY - shadowH * 0.45, width: shadowW, height: shadowH))

        guard let img = sprite(breed, view) else { return }
        let w = h * CGFloat(img.width) / CGFloat(img.height)

        ctx.saveGState()
        ctx.translateBy(x: drawX + anchorX, y: drawY + baseY)
        ctx.scaleBy(x: 1, y: -1) // 局部 y 向上：地面在 0，向上为正
        if pivotY > 0 {
            ctx.translateBy(x: 0, y: pivotY)
            ctx.rotate(by: rot)
            ctx.translateBy(x: 0, y: -pivotY)
        } else if rot != 0 {
            ctx.rotate(by: rot)
        }
        ctx.scaleBy(x: sx * (flip ? -1 : 1), y: sy)
        ctx.interpolationQuality = .high
        let rect = CGRect(x: -w / 2, y: 0, width: w, height: h)

        if walking, let info = legInfo(breed: breed, img: img) {
            let H = CGFloat(img.height)
            let k = h / H
            let x0 = -w / 2
            let s = sin(ph), c = cos(ph)
            let overlap = 6
            let cropTop = max(0, info.splitRow - overlap)
            let legRows = img.height - cropTop
            func drawLeg(_ minX: Int, _ maxX: Int, _ angle: CGFloat, _ dy: CGFloat) {
                let pw = maxX - minX + 1
                guard let crop = img.cropping(to: CGRect(x: minX, y: cropTop, width: pw, height: legRows)) else { return }
                let pivot = CGPoint(x: x0 + (CGFloat(minX) + CGFloat(pw) / 2) * k, y: (H - CGFloat(info.splitRow)) * k)
                ctx.saveGState()
                ctx.translateBy(x: pivot.x, y: pivot.y)
                ctx.rotate(by: angle)
                ctx.translateBy(x: -pivot.x, y: -pivot.y)
                ctx.translateBy(x: 0, y: dy)
                ctx.draw(crop, in: CGRect(x: x0 + CGFloat(minX) * k, y: 0,
                                          width: CGFloat(pw) * k, height: CGFloat(legRows) * k))
                ctx.restoreGState()
            }
            drawLeg(info.hindMin, info.hindMax, swing * s * 0.9, lift * max(0, -c))
            drawLeg(info.frontMin, info.frontMax, -swing * s, lift * max(0, c))
            if let bodyCrop = img.cropping(to: CGRect(x: 0, y: 0, width: img.width, height: info.splitRow)) {
                ctx.draw(bodyCrop, in: CGRect(x: x0, y: (H - CGFloat(info.splitRow)) * k, width: w, height: CGFloat(info.splitRow) * k))
            }
        } else {
            ctx.draw(img, in: rect)
        }
        ctx.restoreGState()

        // 毛线球（拖动时）
        if pose.stretch > 0.06 {
            let bx = drawX + 30 * unit, by = drawY - 34 * unit
            let r = 10.5 * unit
            ctx.setFillColor(NSColor(srgbRed: 0.91, green: 0.41, blue: 0.35, alpha: 1).cgColor)
            ctx.fillEllipse(in: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(NSColor(srgbRed: 0.72, green: 0.25, blue: 0.18, alpha: 0.85).cgColor)
            ctx.setLineWidth(1.6 * unit)
            for i in 0..<3 {
                let a = CGFloat(i) * .pi / 3 + 0.4
                ctx.move(to: CGPoint(x: bx - cos(a) * r * 0.9, y: by - sin(a) * r * 0.9))
                ctx.addQuadCurve(to: CGPoint(x: bx + cos(a) * r * 0.9, y: by + sin(a) * r * 0.9),
                                 control: CGPoint(x: bx - sin(a) * r * 1.05, y: by + cos(a) * r * 1.05))
                ctx.strokePath()
            }
            ctx.setFillColor(NSColor(white: 1, alpha: 0.35).cgColor)
            ctx.fillEllipse(in: CGRect(x: bx - r * 0.55, y: by - r * 0.6, width: r * 0.5, height: r * 0.36))
        }

        // 特效：Zzz、汪气泡、爱心、星星、转圈眩晕
        let topY = drawY + baseY - h
        if pose.snooze > 0.02 {
            for k in 0..<3 {
                let u = Ease.fraction(time * 0.32 + Double(k) / 3.0)
                let fade = Ease.window(u, 0, 0.18, 0.75, 1) * pose.snooze
                if fade <= 0.02 { continue }
                let x = drawX + w * 0.28 + CGFloat(u * 15)
                let y = topY + h * 0.12 - CGFloat(u * 34)
                let sz = (9 + u * 9) * unit * 0.55
                drawText(ctx, "Z", at: CGPoint(x: x + CGFloat(sin(u * 6.28) * 1.8), y: y), size: sz,
                         color: NSColor(srgbRed: 0.52, green: 0.58, blue: 0.75, alpha: CGFloat(fade * 0.8)))
            }
        }
        if pose.call > 0.02, action == "meow" || state == "meow" {
            let a = CGFloat(min(1, pose.call))
            let bx = drawX + 6 * unit
            let by = topY - 14 * unit
            let text = "汪!"
            let sz = 13 * unit
            let rw = 30 * unit, rh = 22 * unit
            let rect = CGRect(x: bx - rw / 2, y: by - rh, width: rw, height: rh)
            let path = CGPath(roundedRect: rect, cornerWidth: rh / 2, cornerHeight: rh / 2, transform: nil)
            ctx.addPath(path); ctx.setFillColor(NSColor(srgbRed: 1, green: 0.99, blue: 0.98, alpha: a).cgColor); ctx.fillPath()
            ctx.addPath(path); ctx.setStrokeColor(NSColor(srgbRed: 0.13, green: 0.11, blue: 0.13, alpha: a).cgColor)
            ctx.setLineWidth(2.0 * unit); ctx.strokePath()
            drawText(ctx, text, at: CGPoint(x: bx, y: by - rh / 2), size: sz,
                     color: NSColor(srgbRed: 0.13, green: 0.11, blue: 0.13, alpha: a))
        }
        if pose.hearts > 0.02 {
            let a = CGFloat(min(1, pose.hearts))
            for k in 0..<3 {
                let u = Ease.fraction(pose.phase * 0.55 + Double(k) * 0.333)
                let fade = Ease.window(u, 0, 0.16, 0.74, 1) * pose.hearts
                if fade <= 0.02 { continue }
                let side: CGFloat = k == 0 ? -20 : k == 1 ? 22 : 15
                let hx = drawX + side * unit + CGFloat(sin(u * 6.28 + Double(k)) * 3.5) * unit
                let hy = topY + 14 * unit - CGFloat(u * 24) * unit
                let sz = (3.8 + CGFloat(sin(u * .pi) * 2.0)) * unit
                let gold = k == 1
                heart(ctx, CGPoint(x: hx, y: hy), sz,
                      gold ? NSColor(srgbRed: 0.91, green: 0.75, blue: 0.28, alpha: CGFloat(fade))
                           : NSColor(srgbRed: 1.0, green: 0.56, blue: 0.64, alpha: CGFloat(fade)))
            }
        }
        if pose.stars > 0.02 {
            let a = CGFloat(min(1, pose.stars))
            let cx = drawX, cy = topY + 6 * unit
            for k in 0..<4 {
                let ang = CGFloat(pose.phase * 2.4 + Double(k) * Double.pi * 0.5)
                let sx2 = cx + cos(ang) * 22 * unit
                let sy2 = cy + sin(ang) * 7.5 * unit
                let outer = (4.3 * (0.82 + 0.22 * sin(ang))) * unit
                let p = CGMutablePath()
                for i in 0..<10 {
                    let ang2 = -Double.pi * 0.5 + Double(i) * Double.pi / 5.0
                    let r = i % 2 == 0 ? outer : outer * 0.44
                    let pt = CGPoint(x: sx2 + cos(CGFloat(ang2)) * r, y: sy2 + sin(CGFloat(ang2)) * r)
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
                p.closeSubpath()
                ctx.addPath(p)
                ctx.setFillColor(NSColor(srgbRed: 0.96, green: 0.78, blue: 0.26, alpha: a).cgColor)
                ctx.fillPath()
            }
        }
        if pose.spinner > 0.02 {
            let a = CGFloat(min(1, pose.spinner))
            let cx = drawX, cy = topY + 10 * unit
            let phase = Ease.fraction(time * 1.25)
            for k in 0..<8 {
                let ang = CGFloat(Double(k) * Ease.tau / 8 - Double.pi * 0.5)
                let dist = Ease.fraction(phase - Double(k) / 8.0)
                let wgt = Ease.limit(1 - dist * 1.15)
                let r = (1.15 + 0.75 * wgt) * unit
                let dx = cx + cos(ang) * 4.8 * unit, dy = cy + sin(ang) * 4.8 * unit
                ctx.setFillColor(NSColor(white: 1, alpha: CGFloat(0.25 + 0.5 * wgt) * a).cgColor)
                ctx.fillEllipse(in: CGRect(x: dx - r, y: dy - r, width: r * 2, height: r * 2))
            }
        }
    }
}
