import Foundation
import CoreGraphics

// 3D 表面光栅化与着色（移植自原版 Surface.cs）
extension Cat {
    func clearSurface() {
        if dirtyX1 >= dirtyX0 && dirtyY1 >= dirtyY0 {
            let x0 = max(0, dirtyX0), x1 = min(w - 1, dirtyX1)
            let y0 = max(0, dirtyY0), y1 = min(h - 1, dirtyY1)
            if x0 <= x1 && y0 <= y1 {
                let span = x1 - x0 + 1
                parts.withUnsafeMutableBufferPointer { bp in
                    for y in y0...y1 { memset(bp.baseAddress! + y * w + x0, 0, span) }
                }
                pixels.withUnsafeMutableBufferPointer { bp in
                    for y in y0...y1 { memset(bp.baseAddress! + y * w + x0, 0, span * MemoryLayout<UInt32>.size) }
                }
            }
        }
        xMin = w; yMin = h; xMax = 0; yMax = 0
    }

    func round(_ center: V, _ size: Double, _ part: Int) {
        let y = center.dot(Axes.camera.up) - p.offset.y
        if y < size - 0.3 && part < Cat.tailPart {
            let fraction = Ease.bound(y / size, 0.24, 1)
            let r = size * pow(fraction, 0.26)
            oval(center, Axes.camera, r, size * fraction, r, part)
        } else {
            ball(center, Float(size), part)
        }
    }

    func oval(_ center: V, _ axes: Axes, _ a: Double, _ b: Double, _ c: Double, _ part: Int) {
        let ia = 1 / a, ib = 1 / b, ic = 1 / c
        let u = axes.side * ia, v = axes.up * ib, q = axes.nose * ic
        let xx = Float(u.x * u.x + v.x * v.x + q.x * q.x)
        let yy = Float(u.y * u.y + v.y * v.y + q.y * q.y)
        let zz = Float(u.z * u.z + v.z * v.z + q.z * q.z)
        let izz = 1 / zz
        let xy = Float(u.x * u.y + v.x * v.y + q.x * q.y)
        let xz = Float(u.x * u.z + v.x * v.z + q.x * q.z)
        let yz = Float(u.y * u.z + v.y * v.z + q.y * q.z)
        span(center, Float(max(a, max(b, c))), part,
             xx - xz * xz * izz, yy - yz * yz * izz, 2 * (xy - xz * yz * izz), -xz * izz, -yz * izz, izz)
    }

    func ball(_ center: V, _ size: Float, _ part: Int) {
        let k = size * size
        span(center, size, part, 1 / k, 1 / k, 0, 0, 0, k)
    }

    func span(_ center: V, _ r: Float, _ part: Int, _ xx: Float, _ yy: Float, _ xy: Float,
              _ zx: Float, _ zy: Float, _ zz: Float) {
        let cx = Float((center.x + Double(X0)) * Double(samples) - 0.5)
        let cy = Float((center.y + Double(Y0)) * Double(samples) - 0.5)
        let x0 = max(radius + 1, Int(cx - r * Float(samples)))
        let x1 = min(w - radius - 2, Int(cx + r * Float(samples)))
        let y0 = max(radius + 1, Int(cy - r * Float(samples)))
        let y1 = min(h - radius - 2, Int(cy + r * Float(samples)))
        if x0 > x1 || y0 > y1 { return }
        if x0 < xMin { xMin = x0 }
        if x1 > xMax { xMax = x1 }
        if y0 < yMin { yMin = y0 }
        if y1 > yMax { yMax = y1 }

        let k = 1 / Float(samples)
        let rZ = zz.squareRoot()
        let cz = Float(center.z)
        let inv2xx = 0.5 / xx
        let fourXX = 4 * xx
        let bPart = UInt8(part)
        let mayFuse = part == Cat.trunk || (part >= Cat.leg && part < Cat.tip)
        let fuseK: Float = 7.2
        let invFuseK: Float = 1 / fuseK
        let isTrunk = part == Cat.trunk

        parts.withUnsafeMutableBufferPointer { pb in
            depth.withUnsafeMutableBufferPointer { pd in
                let pParts = pb.baseAddress!
                let pDepth = pd.baseAddress!
                for y in y0...y1 {
                    let dy = (Float(y) - cy) * k
                    let line = 1 - yy * dy * dy
                    let skew = dy * xy
                    let disc = skew * skew + fourXX * line
                    if disc <= 0 { continue }
                    let half = disc.squareRoot() * inv2xx
                    let mid = -skew * inv2xx
                    var rx0 = Int(ceil(cx + (mid - half) * Float(samples)))
                    var rx1 = Int(floor(cx + (mid + half) * Float(samples)))
                    if rx0 < x0 { rx0 = x0 }
                    if rx1 > x1 { rx1 = x1 }
                    if rx0 > rx1 { continue }
                    let z0 = cz + dy * zy
                    let row = y * w
                    var dx = (Float(rx0) - cx) * k
                    if !mayFuse {
                        var idx = row + rx0
                        for _ in rx0...rx1 {
                            let inside = line - dx * (xx * dx + skew)
                            if inside > 0 {
                                let zBase = z0 + dx * zx
                                let old = pParts[idx]
                                if old == 0 || zBase + rZ > pDepth[idx] {
                                    let z = zBase + (inside * zz).squareRoot()
                                    if old == 0 || z > pDepth[idx] {
                                        pParts[idx] = bPart
                                        pDepth[idx] = z
                                    }
                                }
                            }
                            dx += k
                            idx += 1
                        }
                    } else {
                        var idx = row + rx0
                        for _ in rx0...rx1 {
                            let inside = line - dx * (xx * dx + skew)
                            if inside > 0 {
                                let zBase = z0 + dx * zx
                                let old = pParts[idx]
                                if old != 0 {
                                    let zOld = pDepth[idx]
                                    let fuse = isTrunk ? (old >= Cat.leg && old < Cat.tip) : (old == Cat.trunk)
                                    if zBase + rZ > (fuse ? zOld - fuseK : zOld) {
                                        let z = zBase + (inside * zz).squareRoot()
                                        var handled = false
                                        if fuse {
                                            let diff = z - zOld
                                            let adiff = diff < 0 ? -diff : diff
                                            if adiff < fuseK {
                                                let f = (fuseK - adiff) * invFuseK
                                                pDepth[idx] = (diff > 0 ? z : zOld) + f * f * (fuseK * 0.25)
                                                if diff > 0 { pParts[idx] = bPart }
                                                handled = true
                                            }
                                        }
                                        if !handled && z > zOld {
                                            pParts[idx] = bPart
                                            pDepth[idx] = z
                                        }
                                    }
                                } else {
                                    pParts[idx] = bPart
                                    pDepth[idx] = zBase + (inside * zz).squareRoot()
                                }
                            }
                            dx += k
                            idx += 1
                        }
                    }
                }
            }
        }
    }

    static func stampSoftEllipse(_ dstBase: UnsafeMutablePointer<UInt32>, _ side: Int, _ cx: Float, _ cy: Float,
                                 _ rx: Float, _ ry: Float, _ maxAlpha: Int) {
        if rx < 1 || ry < 1 || maxAlpha <= 0 { return }
        let x0 = max(0, Int(floor(cx - rx)))
        let x1 = min(side - 1, Int(ceil(cx + rx)))
        let y0 = max(0, Int(floor(cy - ry)))
        let y1 = min(side - 1, Int(ceil(cy + ry)))
        if x0 > x1 || y0 > y1 { return }
        let invRx2 = 1 / (rx * rx), invRy2 = 1 / (ry * ry)
        for y in y0...y1 {
            let dy = Float(y) + 0.5 - cy
            let dy2 = dy * dy * invRy2
            if dy2 >= 1 { continue }
            let maxDx = rx * (1 - dy2).squareRoot()
            let rx0 = max(x0, Int(floor(cx - maxDx)))
            let rx1 = min(x1, Int(ceil(cx + maxDx)))
            if rx0 > rx1 { continue }
            var dst = dstBase + y * side + rx0
            for x in rx0...rx1 {
                let dx = Float(x) + 0.5 - cx
                let r2 = dx * dx * invRx2 + dy2
                if r2 >= 1 { continue }
                let fall = 1 - r2
                let sa = Int(Float(maxAlpha) * fall * fall + 0.5)
                if sa <= 0 { continue }
                let sr = (45 * sa + 127) / 255
                let sg = (32 * sa + 127) / 255
                let sb = (31 * sa + 127) / 255
                let bg = dst.pointee
                if bg == 0 {
                    dst.pointee = (UInt32(sa) << 24) | (UInt32(sr) << 16) | (UInt32(sg) << 8) | UInt32(sb)
                } else {
                    let isa = 255 - sa
                    let da = min(255, sa + ((Int((bg >> 24) & 255) * isa + 127) / 255))
                    let dr = min(255, sr + ((Int((bg >> 16) & 255) * isa + 127) / 255))
                    let dg = min(255, sg + ((Int((bg >> 8) & 255) * isa + 127) / 255))
                    let db = min(255, sb + ((Int(bg & 255) * isa + 127) / 255))
                    dst.pointee = (UInt32(da) << 24) | (UInt32(dr) << 16) | (UInt32(dg) << 8) | UInt32(db)
                }
                dst += 1
            }
        }
    }

    func shadowDirect(_ dstBase: UnsafeMutablePointer<UInt32>, _ side: Int, _ drawX: Float, _ drawY: Float, _ unit: Float) {
        let a = hips, b = chest
        let l = a.dot(Axes.camera.up), r = b.dot(Axes.camera.up)
        let x1 = Float(a.x + l * 0.23), y1 = Float(Axes.below * (a.dot(Axes.camera.nose) + l * 0.08))
        let x2 = Float(b.x + r * 0.23), y2 = Float(Axes.below * (b.dot(Axes.camera.nose) + r * 0.08))
        let alt = max(0, min(l, r) - 22)
        let shrink = 1.0 / (1.0 + alt * 0.012)
        let bodyAlpha = max(6, Int((32 * shrink * shrink).rounded()))
        let cx = drawX + (x1 + x2) * 0.5 * unit
        let cy = drawY + (y1 + y2) * 0.5 * unit
        let rx = (abs(x1 - x2) * 0.5 + Float(28 * shrink)) * unit
        let ry = (abs(y1 - y2) * 0.5 + Float(10.8 * shrink)) * unit
        Cat.stampSoftEllipse(dstBase, side, cx, cy, rx, ry, bodyAlpha)
        let hh = head.dot(Axes.camera.up)
        let hx = drawX + Float(head.x + hh * 0.20) * unit
        let hy = drawY + Float(Axes.below * (head.dot(Axes.camera.nose) + hh * 0.08)) * unit
        Cat.stampSoftEllipse(dstBase, side, hx, hy, 24 * unit, 10 * unit, Int(21 * Ease.ramp(hh, 110, 17)))
        for k in 0..<4 {
            let foot = pawCenters[k]
            let heightP = foot.dot(Axes.camera.up)
            if heightP > 25 { continue }
            let contact = Ease.ramp(heightP, 25, 4)
            let footAlpha = Int(46 * contact)
            let fx = drawX + Float(foot.x) * unit
            let fy = drawY + Float(Axes.below * foot.dot(Axes.camera.nose)) * unit
            let radiusF = Float(15 - 3 * contact) * unit
            Cat.stampSoftEllipse(dstBase, side, fx, fy, radiusF, radiusF * 0.44, footAlpha)
        }
        if yarnRadius > 2 {
            let yx = drawX + Float(yarnPos.x) * unit
            let yy = drawY + Float(Axes.below * yarnPos.dot(Axes.camera.nose)) * unit
            let ys = Float(yarnRadius * 1.25) * unit
            Cat.stampSoftEllipse(dstBase, side, yx, yy, ys, ys * 0.38, 20)
        }
    }

    struct Footprint {
        var first: Int
        var a: UInt32, b: UInt32, c: UInt32, d: UInt32
        init(center: Double, width: Double) {
            first = Int(floor(center)) - 1
            let left = center - Double(first) - 0.5 * width
            let k = 256 / width
            let ab = UInt32(Ease.bound((1.5 - left) * k + 0.5, 0, 256))
            let abc = UInt32(Ease.bound((2.5 - left) * k + 0.5, 0, 256))
            a = UInt32(Ease.bound((0.5 - left) * k + 0.5, 0, 256))
            b = ab - a; c = abc - ab; d = 256 - abc
        }
        static let mask: UInt64 = 0x00ff00ff00ff00ff
        static let half: UInt64 = 0x0080008000800080
        static func channels(_ color: UInt32) -> UInt64 {
            (UInt64(color) | (UInt64(color) << 24)) & mask
        }
        func row(_ src: UnsafePointer<UInt32>) -> UInt64 {
            let p = src + first
            var sum = Footprint.channels(p[1]) &* UInt64(b) &+ Footprint.channels(p[2]) &* UInt64(c)
            if a != 0 { sum = sum &+ Footprint.channels(p[0]) &* UInt64(a) }
            if d != 0 { sum = sum &+ Footprint.channels(p[3]) &* UInt64(d) }
            return ((sum &+ Footprint.half) &>> 8) & Footprint.mask
        }
        func sample(_ src: UnsafePointer<UInt32>, _ stride: Int, _ x: Footprint) -> UInt32 {
            var sum = x.row(src + stride) &* UInt64(b)
            sum = sum &+ x.row(src + stride * 2) &* UInt64(c)
            if a != 0 { sum = sum &+ x.row(src) &* UInt64(a) }
            if d != 0 { sum = sum &+ x.row(src + stride * 3) &* UInt64(d) }
            let color = ((sum &+ Footprint.half) &>> 8) & Footprint.mask
            return UInt32(truncatingIfNeeded: color | (color >> 24))
        }
    }

    // 直接写入预乘 ARGB 位图缓冲区（对应原版 DrawDirect）
    func drawDirect(dst: UnsafeMutablePointer<UInt32>, side: Int, ctx: CGContext?, drawX: Float, drawY: Float,
                    unit: Float, coat id: Int, pose: Posture, clock: Double, dogBreed: Int = -1) {
        p = pose
        if dogBreed >= 0 { isDog = true; breed = dogBreed; coat = 0 } else { isDog = false; coat = id }
        beat = clock
        clearSurface()
        solve()
        palette()
        build()

        shadowDirect(dst, side, drawX, drawY, unit)

        if xMin <= xMax && yMin <= yMax {
            soften()
            outline(Int32(bitPattern: border))
            let pad = radius + softD + 2
            dirtyX0 = xMin - pad; dirtyX1 = xMax + pad
            dirtyY0 = yMin - pad; dirtyY1 = yMax + pad

            let k = Float(1 / Double(samples))
            let gap = max(1, Int((0.6 * Double(samples)).rounded()))
            let gapW = gap * w
            let nz = 2 * k
            paintRows(yMin, yMax, gap, gapW, k, nz)

            let sxMin = max(0, xMin - radius - 2)
            let syMin = max(0, yMin - radius - 2)
            let sxMax = min(w - 2, xMax + radius + 2)
            let syMax = min(h - 2, yMax + radius + 2)

            let scaleToScreen = unit / Float(samples)
            let dx0 = max(0, Int(floor(drawX + Float(sxMin - X0 * samples) * scaleToScreen)))
            let dy0 = max(0, Int(floor(drawY + Float(syMin - Y0 * samples) * scaleToScreen)))
            let dx1 = min(side - 1, Int(ceil(drawX + Float(sxMax - X0 * samples) * scaleToScreen)))
            let dy1 = min(side - 1, Int(ceil(drawY + Float(syMax - Y0 * samples) * scaleToScreen)))

            if dx0 <= dx1 && dy0 <= dy1 {
                let invScale = Double(samples) / Double(unit)
                let baseSx = (Double(dx0) + 0.5 - Double(drawX)) * invScale + Double(X0 * samples) - 0.5
                let baseSy = (Double(dy0) + 0.5 - Double(drawY)) * invScale + Double(Y0 * samples) - 0.5
                let widthF = Ease.bound(invScale, 1, 3)
                let count = dx1 - dx0 + 1
                var columns = [Footprint](repeating: Footprint(center: 0, width: 1), count: count)
                for j in 0..<count {
                    columns[j] = Footprint(center: baseSx + Double(j) * invScale, width: widthF)
                }
                pixels.withUnsafeBufferPointer { psrc in
                    let base = psrc.baseAddress!
                    for dy in dy0...dy1 {
                        let rowF = Footprint(center: baseSy + Double(dy - dy0) * invScale, width: widthF)
                        if rowF.first < 0 || rowF.first > h - 4 { continue }
                        let src = base + rowF.first * w
                        var dstP = dst + dy * side + dx0
                        for j in 0..<count {
                            defer { dstP += 1 }
                            if columns[j].first < 0 || columns[j].first > w - 4 { continue }
                            let color = rowF.sample(src, w, columns[j])
                            let sa = Int(color >> 24)
                            if sa == 0 { continue }
                            let sr = Int((color >> 16) & 255), sg = Int((color >> 8) & 255), sb = Int(color & 255)
                            if sa >= 255 {
                                dstP.pointee = 0xff000000 | (UInt32(sr) << 16) | (UInt32(sg) << 8) | UInt32(sb)
                            } else {
                                let bg = dstP.pointee
                                if bg == 0 {
                                    dstP.pointee = (UInt32(sa) << 24) | (UInt32(sr) << 16) | (UInt32(sg) << 8) | UInt32(sb)
                                } else {
                                    let isa = 255 - sa
                                    let da = min(255, sa + ((Int((bg >> 24) & 255) * isa + 127) / 255))
                                    let dr = min(255, sr + ((Int((bg >> 16) & 255) * isa + 127) / 255))
                                    let dg = min(255, sg + ((Int((bg >> 8) & 255) * isa + 127) / 255))
                                    let db = min(255, sb + ((Int(bg & 255) * isa + 127) / 255))
                                    dstP.pointee = (UInt32(da) << 24) | (UInt32(dr) << 16) | (UInt32(dg) << 8) | UInt32(db)
                                }
                            }
                        }
                    }
                }
            }
        }
        let hasAccents = p.slapL > 0.02 || p.slapR > 0.02 || p.spinner > 0.02 || p.snooze > 0.02 ||
            p.hearts > 0.02 || p.stars > 0.02 || p.call > 0.02 || yarnRadius >= 3
        if hasAccents, let g = ctx {
            g.saveGState()
            g.translateBy(x: CGFloat(drawX), y: CGFloat(drawY))
            g.scaleBy(x: CGFloat(unit), y: CGFloat(unit))
            accents(g)
            g.restoreGState()
        }
    }

    func outline(_ color: Int32) {
        let r = radius
        let xmn = xMin, xmx = xMax, ymn = yMin, ymx = yMax
        parts.withUnsafeBufferPointer { bp in
            pixels.withUnsafeMutableBufferPointer { pp in
                let pParts = bp.baseAddress!
                let pPix = pp.baseAddress!
                for y in ymn...ymx {
                    let row = y * w
                    var x = xmn
                    while x <= xmx {
                        if pParts[row + x] == 0 { x += 1; continue }
                        let lo = x
                        while x <= xmx && pParts[row + x] != 0 { x += 1 }
                        for j in -r...r {
                            let d = Int(rim[abs(j)])
                            var dst = pPix + row + j * w + lo - d
                            let end = pPix + row + j * w + x + d
                            while dst < end { dst.pointee = UInt32(bitPattern: color); dst += 1 }
                        }
                    }
                }
            }
        }
    }

    func soften() {
        let d = softD
        let left = xMin - d - 1, right = xMax + d, top = yMin - d - 1, bottom = yMax + d
        let fullArea = (2 * d + 1) * (2 * d + 1)
        let low = Int(0.472 * Double(fullArea))
        let up = w * (d + 1), down = w * d
        parts.withUnsafeMutableBufferPointer { bp in
            depth.withUnsafeMutableBufferPointer { dp in
                integral.withUnsafeMutableBufferPointer { ip in
                    let pParts = bp.baseAddress!
                    let pDepth = dp.baseAddress!
                    let pInt = ip.baseAddress!
                    let topRow = pInt + top * w + left
                    for c in stride(from: right - left + 1, to: 0, by: -1) { topRow[c - 1] = 0 }
                    if top + 1 <= bottom {
                        for y in (top + 1)...bottom {
                            var sum: Int32 = 0
                            let rowOff = y * w
                            let cur = pInt + rowOff + left
                            let prev = cur - w
                            let bRow = pParts + rowOff + left + 1
                            cur[0] = 0
                            if left + 1 <= right {
                                for x in (left + 1)...right {
                                    let idx = x - left
                                    if bRow[idx - 1] != 0 { sum += 1 }
                                    cur[idx] = sum + prev[idx]
                                }
                            }
                        }
                    }
                    for y in yMin...yMax {
                        let row = y * w
                        for x in xMin...xMax {
                            let i = row + x
                            let score = Int(pInt[i + down + d]) - Int(pInt[i + down - d - 1]) - Int(pInt[i - up + d]) + Int(pInt[i - up - d - 1])
                            if score == fullArea && pParts[i] != 0 { continue }
                            if score < low { pParts[i] = 0; continue }
                            if pParts[i] != 0 { continue }
                            for n in 1...d {
                                let j = pParts[i + n] != 0 ? i + n
                                    : pParts[i + w * n] != 0 ? i + w * n
                                    : pParts[i - n] != 0 ? i - n
                                    : i - w * n
                                if pParts[j] == 0 { continue }
                                pParts[i] = pParts[j]
                                pDepth[i] = pDepth[j]
                                break
                            }
                        }
                    }
                }
            }
        }
    }

    static func creaseWeightFast(_ i: UInt8, _ j: UInt8, _ dz: Float) -> Double {
        if j == 0 || i == j || j == Cat.ear || i == Cat.ear || (i >= Cat.tailPart && j >= Cat.tailPart) { return 0 }
        if i >= Cat.leg && i < Cat.tailPart && j >= Cat.leg && j < Cat.tailPart && ((Int(i) - Cat.leg) & 3) == ((Int(j) - Cat.leg) & 3) { return 0 }
        let dzD = Double(dz)
        if i == Cat.yarn || j == Cat.yarn { return Ease.ramp(dzD, 1.8, 4.6) * 0.88 }
        if i >= Cat.leg && i < Cat.tip && j == Cat.trunk { return Ease.ramp(dzD, 11.5, 16.5) * 0.62 }
        if i >= Cat.tip && i < Cat.tailPart && j == Cat.trunk { return Ease.ramp(dzD, 8.5, 13.0) * 0.75 }
        return Ease.ramp(dzD, 4.2, 7.2) * 0.88
    }

    func paintRows(_ yStart: Int, _ yEnd: Int, _ gap: Int, _ gapW: Int, _ k: Float, _ nz: Float) {
        let ww = w
        let xmn = xMin, xmx = xMax
        parts.withUnsafeBufferPointer { bp in
            depth.withUnsafeBufferPointer { dp in
                pixels.withUnsafeMutableBufferPointer { pp in
                    let pParts = bp.baseAddress!
                    let pDepth = dp.baseAddress!
                    let pPix = pp.baseAddress!
                    for row in yStart...yEnd {
                        let qy = Double((Float(row) + 0.5) * k) - Double(Y0)
                        let rowOff = row * ww
                        var qx = (Double(Float(xmn) + 0.5) * Double(k)) - Double(X0)
                        for x in xmn...xmx {
                            let i = rowOff + x
                            let id = pParts[i]
                            if id == 0 { qx += Double(k); continue }
                            let zc = pDepth[i]
                            let zl = (pParts[i - 1] != 0 && abs(pDepth[i - 1] - zc) < 4.5) ? pDepth[i - 1] : zc
                            let zr = (pParts[i + 1] != 0 && abs(pDepth[i + 1] - zc) < 4.5) ? pDepth[i + 1] : zc
                            let zu = (pParts[i - ww] != 0 && abs(pDepth[i - ww] - zc) < 4.5) ? pDepth[i - ww] : zc
                            let zd = (pParts[i + ww] != 0 && abs(pDepth[i + ww] - zc) < 4.5) ? pDepth[i + ww] : zc
                            let dzx = zr - zl, dzy = zd - zu
                            let inv = 1 / (dzx * dzx + dzy * dzy + nz * nz).squareRoot()
                            let shade = Double((0.24 * dzx + 0.62 * dzy + 0.74 * nz) * inv - 0.58)
                            var color = pigment(qx, qy, Double(zc), id, shade)
                            if id != Cat.trunk && id != Cat.ear {
                                let n1 = pParts[i + gap], n2 = pParts[i - gap], n3 = pParts[i + gapW], n4 = pParts[i - gapW]
                                if n1 != id || n2 != id || n3 != id || n4 != id {
                                    var cw = 0.0
                                    if n1 != id { cw = max(cw, Cat.creaseWeightFast(id, n1, zc - pDepth[i + gap])) }
                                    if n2 != id { cw = max(cw, Cat.creaseWeightFast(id, n2, zc - pDepth[i - gap])) }
                                    if n3 != id { cw = max(cw, Cat.creaseWeightFast(id, n3, zc - pDepth[i + gapW])) }
                                    if n4 != id { cw = max(cw, Cat.creaseWeightFast(id, n4, zc - pDepth[i - gapW])) }
                                    if cw > 0.02 { color = Cat.blend(color, seam, cw) }
                                }
                            }
                            pPix[i] = color
                            qx += Double(k)
                        }
                    }
                }
            }
        }
    }
}
