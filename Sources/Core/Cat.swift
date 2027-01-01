import Foundation

// 3D 关节模型与求解（移植自原版 Cat.cs）
final class Cat {
    static let trunk = 1, skull = 2, ear = 3, leg = 4, tip = 8, yarn = 14, tailPart = 16
    static let segments = 26

    var paws = [V](repeating: V(), count: 4)
    var knees = [V](repeating: V(), count: 4)
    var tail = [V](repeating: V(), count: 27)
    var mounts = [V](repeating: V(), count: 4)
    var pawCenters = [V](repeating: V(), count: 4)
    var pawAxes = [Axes](repeating: Axes(x: V(), y: V(), z: V()), count: 4)
    var center = V(), hips = V(), chest = V(), head = V(), spine = V()
    var forward = V(), across = V(), back = V(), yarnPos = V()
    var length = 0.0, stand = 0.0, squish = 0.0, wide = 0.0, headSize = 0.0, beat = 0.0, yarnRadius = 0.0
    var body = Axes(x: V(), y: V(), z: V())
    var face = Axes(x: V(), y: V(), z: V())
    var p = Posture()
    var coat = 0
    var isDog = false
    var breed = 0
    var grip: V { (paws[0] + paws[1]) * 0.5 }

    // Fur.cs 字段
    var fur: UInt32 = 0, stripe: UInt32 = 0, seam: UInt32 = 0, iris: UInt32 = 0, lid: UInt32 = 0
    var border: UInt32 = 0, pupil: UInt32 = 0, muzzle: UInt32 = 0, peach: UInt32 = 0, apricot: UInt32 = 0
    var noseColor: UInt32 = 0, mouthColor: UInt32 = 0
    var shadeLo: UInt32 = 0, shadeHi: UInt32 = 0
    var leftEye = V(), rightEye = V(), brow = V(), bodyFwd = V(), bodyAcr = V()
    var eyeSize = 0.0, invLen = 0.0, invHead = 0.0, velvetHiK = 0.0, velvetLoK = 0.0
    var eyeOpen = 0.0, eyeRSq = 0.0, invEyeR = 0.0, pupilRSq = 0.0, uNarrowSq = 0.0, glintSq = 0.0, glint2Sq = 0.0
    var irisX = 0.0, irisY = 0.0
    var yarnCa = 0.0, yarnSa = 0.0, invYarnR = 0.0
    var tailBase = [UInt32](repeating: 0, count: 27)
    var legSole = [Double](repeating: 0, count: 4)

    // Surface.cs 字段
    let width = 210, height = 198, X0 = 105, Y0 = 139
    var w = 0, h = 0, samples = 0, radius = 0, softD = 0
    var depth: [Float] = []
    var parts: [UInt8] = []
    var pixels: [UInt32] = []
    var integral: [Int32] = []
    var rim: [Int32] = []
    var xMin = 0, xMax = 0, yMin = 0, yMax = 0
    var dirtyX0 = 0, dirtyX1 = -1, dirtyY0 = 0, dirtyY1 = -1

    init(density: Int) {
        samples = density
        w = width * samples
        h = height * samples
        depth = [Float](repeating: 0, count: w * h)
        parts = [UInt8](repeating: 0, count: w * h)
        pixels = [UInt32](repeating: 0, count: w * h)
        integral = [Int32](repeating: 0, count: w * h)
        radius = Int((3.15 * Double(samples)).rounded())
        softD = Int((2.05 * Double(samples)).rounded())
        rim = [Int32](repeating: 0, count: radius + 1)
        for i in 0...radius {
            rim[i] = Int32((Double(radius * radius - i * i)).squareRoot().rounded())
        }
        dirtyX0 = 0; dirtyX1 = -1; dirtyY0 = 0; dirtyY1 = -1
    }

    func place(_ q: V) -> V {
        center + body.project(q.x * wide, (q.y - p.pivot) * squish, q.z * wide)
    }

    func solve() {
        squish = Ease.bound(p.scale, 0.68, 1.32)
        wide = 1 / squish.squareRoot()
        body = Axes.camera.turn(p.yaw, p.pitch, p.roll)
        center = Axes.camera.transform(p.offset + V.Y * p.pivot)
        hips = place(p.hips); chest = place(p.chest)
        let rolled = Ease.ramp(abs(p.roll), 0.45, 1.45)
        let floorMin = 8 + 5.4 * rolled
        let lift = max(0, floorMin + p.offset.y - min(hips.dot(Axes.camera.up), chest.dot(Axes.camera.up)))
        center += Axes.camera.up * lift; hips += Axes.camera.up * lift; chest += Axes.camera.up * lift
        let d = p.chest - p.hips
        length = max(1, d.length)
        forward = d.unit(V.Z)
        stand = Ease.ramp(forward.y, 0.08, 0.84)
        let flat = V(d.x, 0, max(d.z, 10 + 5 * stand)).unit(V.Z)
        across = V.Y.cross(flat)
        back = forward.cross(across).unit(V.Y)
        let arch = Ease.mix(Ease.bound(1.2 + 0.13 * (29 - length), -0.8, 3.2), -2.6, rolled)
        spine = V.mix(p.hips, p.chest, 0.5) + back * arch
        face = body.turn(p.look.x, p.look.y, p.look.z)
        headSize = 1.066 + 0.012 * p.spark
        head = place(p.headCenter)
        let y = head.dot(Axes.camera.up) - p.offset.y
        let radii = Posture.skullRadii
        let right = face.side.dot(Axes.camera.up) * radii.x, nose = face.nose.dot(Axes.camera.up) * radii.z
        let browR = face.up.dot(Axes.camera.up) * radii.y
        let bottom = (right * right + nose * nose + browR * browR).squareRoot() * headSize
        if y < bottom {
            let rise = Axes.camera.up * (bottom - y)
            head += rise
            let carry = rise * p.tuck
            center += carry; hips += carry; chest += carry
        }
        for i in 0..<4 { solveLeg(i, flat) }
        solveTail(flat)
    }

    func solveLeg(_ i: Int, _ flat: V) {
        let front = i < 2
        let sign: Double = (i % 2 == 0 ? 1 : -1), twist = front ? p.chestTilt : p.hipTilt
        let wdt = sign * (front ? 8.6 : 9.2 + 2 * stand)
        let drop = front ? 5 + stand : 5 - 4 * stand
        let joint = (front ? p.chest : p.hips) + flat * (front ? 1 + 9.5 * stand : 2.5 * stand)
            + across * (wdt * cos(twist) + drop * sin(twist))
            + V.Y * (wdt * sin(twist) - drop * cos(twist))
        var target = p.foot(i) + V.Y * Posture.ankleHeight
        let tilted = p.pitch != 0 || p.roll != 0 || p.tuck > 0
        if tilted {
            let low = Posture.ankleHeight - place(target).dot(Axes.camera.up)
            if low > 0 {
                let rise = body.inverse(Axes.camera.up) * low
                target += V(rise.x / wide, rise.y / squish, rise.z / wide)
            }
        }
        let ray = target - joint
        let axis = ray.unit(V.Y * (-1))
        let reach = ray.length
        let bone = front ? 10.5 : 11.5
        let horizontal = axis.dot(across)
        let bend = (flat * (front ? -1 : 1) + across * (sign * 0.29) + V.Y * ((front ? -1 : 1) * 0.75 * horizontal * horizontal))
            .reject(axis).unit(across * sign)
        let ext = Ease.bound(reach / (bone * 1.97), 1, 1.8)
        let radiusL = bone * ext
        let flex = max(0.01, radiusL * radiusL - 0.25 * reach * reach).squareRoot()
        mounts[i] = place(joint)
        var elbow = (joint + target) * 0.5 + bend * flex
        let wrist = i == 0 ? p.wristL : i == 1 ? p.wristR : 0
        if wrist > 0 {
            let hinge = V.mix(joint, target, 0.54) + across * (sign * 5) - V.Y * 5 + flat * 2
            elbow = V.mix(elbow, hinge, wrist)
        }
        if front && sign * p.groom > 0 {
            let up = Ease.ramp(target.y, 43, 57)
            let outside = V.mix(joint, target, 0.52) + across * (sign * (5 + 4.0 * up))
                + flat * (5.8 + 3.9 * up) - V.Y * 9.7
            elbow = V.mix(elbow, outside, sign * p.groom)
        }
        if p.tuck > 0 {
            let folded = V.mix(joint, target, 0.48) + across * (sign * (front ? 6 : 4.8)) + flat * (front ? -3 : 0.8)
            elbow = V.mix(elbow, folded, p.tuck)
        }
        knees[i] = place(elbow)
        paws[i] = place(target)
        solvePaw(i)
        if tilted {
            let up = pawAxes[i].inverse(Axes.camera.up), r = Posture.pawRadii
            let sole = V(up.x * r.x, up.y * r.y, up.z * r.z).length
            let lift = sole - 0.35 - pawCenters[i].dot(Axes.camera.up)
            if lift > 0 {
                paws[i] += Axes.camera.up * lift
                pawCenters[i] += Axes.camera.up * lift
            }
        }
    }

    func solveTail(_ flat: V) {
        let heading = p.tailSide, rise = p.tailRise + (isDog ? Cat.dogTailBoost(breed) : 0)
        let course = across * sin(heading) - flat * cos(heading)
        var right = across * cos(heading) + flat * sin(heading)
        var aim = course * cos(rise) + V.Y * sin(rise)
        var up = V.Y * cos(rise) - course * sin(rise)
        let root = p.hips - flat * (3 + 7 * stand) - forward * (9 + stand) + back * (3 * (1 - stand))
        var point = place(root)
        let floor = 4.55 + p.offset.y
        let altitude = point.dot(Axes.camera.up)
        let floorWeight = p.ground * (1 - p.tuck)
        point += Axes.camera.up * (floorWeight * max(0, floor - altitude))
        tail[0] = point
        let step = 52.0 * (isDog ? Cat.dogTailLength(breed) : 1.0) / Double(Cat.segments)
        var flatMotion = body.transform(aim).reject(Axes.camera.up).unit(body.nose * (-1))
        for j in 1...Cat.segments {
            let u = (Double(j) - 0.5) / Double(Cat.segments)
            let upRate = p.bend / Double(Cat.segments)
            let turn = (p.hook + 3.5 * p.ripple * cos(p.wave - u * 3.6) + p.tiltTip * u * u * 3) / Double(Cat.segments)
            var next = aim + up * upRate + right * turn
            next = next.unit(aim)
            var move = body.transform(V.mix(aim, next, 1.55).unit(aim))
            let v = move.dot(Axes.camera.up)
            let heightP = point.dot(Axes.camera.up)
            let minY = p.offset.y + 4.55 - 2.75 * pow(u, 0.9)
            if p.ground > 0 && heightP + v * step < minY {
                let dy = Ease.bound((minY - heightP) / step, -1, 1)
                var plane = move.reject(Axes.camera.up).unit(flatMotion)
                if plane.dot(flatMotion) < 0 { plane = flatMotion }
                move = V.mix(move, plane * max(0, 1 - dy * dy).squareRoot() + Axes.camera.up * dy, p.ground)
                next = body.inverse(move).unit(aim)
            }
            flatMotion = move.reject(Axes.camera.up).unit(flatMotion)
            point += move * step
            tail[j] = point
            if p.tuck > 0 {
                let arc = Double(j) / Double(Cat.segments)
                let a = -2.01, end = a - 2.09 * arc
                let folded = tail[0] + body.transform(flat * (sin(end) - sin(a)) + V.Y * (cos(end) - cos(a))) * (52 / 2.09)
                var trail = tail[0] - body.transform(flat) * (arc * 49)
                let floorGap = minY - trail.dot(Axes.camera.up)
                trail += Axes.camera.up * (floorGap * Ease.ramp(arc, 0, 0.84))
                let uFold = Ease.limit(p.tuck + 0.14 * arc * sin(p.tuck * Double.pi))
                let outwards = V.mix(point, trail, Ease.ramp(uFold, 0, 0.57))
                var q = V.mix(outwards, folded, Ease.ramp(uFold, 0.39, 1))
                q += Axes.camera.up * max(0, minY - q.dot(Axes.camera.up))
                tail[j] = q
            }
            right = right.reject(next).unit(right)
            up = right.cross(next).unit(up)
            aim = next
        }
    }

    func spineBuild() {
        let wdt = Ease.bound(pow(29 / length, 0.25), 0.93, 1.13)
        let rolled = Ease.ramp(abs(p.roll), 0.45, 1.45)
        let ha = (14.75 + 4.2 * stand) * wdt, waist = (14.55 + 4.55 * stand + 2.0 * rolled) * wdt
        let shoulder = (14.65 + 1.75 * stand) * wdt
        let ctrl = place(spine * 2 - (p.hips + p.chest) * 0.5)
        for i in 0...14 {
            let t = Double(i) / 14.0
            let r = Ease.mix(Ease.mix(ha, waist, t), Ease.mix(waist, shoulder, t), t)
            round(V.quad(hips, ctrl, chest, t), r, Cat.trunk)
        }
        let neck = V.mix(chest, head, 0.42) + body.transform(forward) * 3
        for i in 1..<9 {
            let t = Double(i) / 9.0
            round(V.quad(chest, neck, head, t), Ease.mix(shoulder, 11 + 1.6 * stand, t.squareRoot()), Cat.trunk)
        }
    }

    func drawLeg(_ i: Int) {
        let front = i < 2
        let anchor = front ? chest : hips
        let a = V.mix(mounts[i], anchor, 0.28), b = paws[i]
        let hinge = V.mix(a, b, 0.5) + (knees[i] - V.mix(a, b, 0.5)) * 1.62
        let thigh = front ? 11.5 + 0.7 * stand : 12.8 + 1.5 * stand
        let elbow = front ? 7.55 : 8.55 + 1.0 * stand
        let steps = max(10, Int((b - a).length * 0.55))
        for j in 0...steps {
            let t = Double(j) / Double(steps)
            let r = Ease.mix(Ease.mix(thigh, elbow, t), Ease.mix(elbow, 5.1, t), t)
            round(V.quad(a, hinge, b, t), r, t <= 0.16 ? Cat.trunk : Cat.leg + i)
        }
        let rTip = Posture.pawRadii
        oval(pawCenters[i], pawAxes[i], rTip.x, rTip.y, rTip.z, Cat.tip + i)
    }

    func solvePaw(_ i: Int) {
        let front = i < 2
        let b = paws[i]
        let path = (b - knees[i]).unit(body.nose)
        let ahead = body.transform(across.cross(V.Y))
        var dir = V.mix(ahead, (path + ahead * (front ? 0.92 : 0)).unit(ahead), Ease.ramp(p.foot(i).y, 4, 16) * 0.85)
        dir = V.mix(dir, body.up * (-1) - body.nose * 0.25, p.curl(i) * 0.82).unit(ahead)
        var x = dir.cross(body.up).unit(body.side)
        let wrist = i == 0 ? p.wristL : i == 1 ? p.wristR : 0
        if wrist > 0 {
            let raised = body.project(i == 0 ? 0.32 : -0.32, 1, 0.08).unit(body.up)
            dir = V.mix(dir, raised, wrist).unit(raised)
            x = V.mix(x, body.side, wrist).reject(dir).unit(body.side)
        }
        let y = x.cross(dir).unit(body.up)
        let pawCenter = b + dir * (1.8 + 1.7 * wrist) - body.up * 0.2 + body.nose * (2.1 * wrist)
        let pawFrame = Axes(x: x, y: y, z: dir)
        pawCenters[i] = pawCenter
        pawAxes[i] = pawFrame
        legSole[i] = -pawFrame.up.z
    }

    func earsBuild(_ sign: Double) {
        if isDog {
            if Cat.dogIsFloppy(breed) { floppyEars(sign) } else { pointyEars(sign, dog: true) }
            return
        }
        pointyEars(sign, dog: false)
    }

    // 垂耳（金毛/拉布拉多/边牧/澳牧）：从头顶两侧挂到头轮廓外的长耳片
    func floppyEars(_ sign: Double) {
        let fold = sign == 1 ? p.earL : p.earR
        let outw = sign == 1 ? p.spreadL : p.spreadR
        let size = headSize * 0.965
        let droop = 1 - 0.35 * min(0.6, max(0, fold))
        for n in 0...22 {
            let u = Double(n) / 22.0
            let bulge = sin(u * Double.pi)
            let x = sign * (18.6 + 4.6 * u + 2.2 * bulge + 1.0 * outw)
            let y = 11.5 - 21.5 * u * droop + 1.0 * outw * u
            let z = -2.0 - 3.0 * bulge
            let origin = head + face.project(x * size, y * size, z * size)
            let wa = (4.4 + 1.5 * bulge) * size
            let wb = (3.0 + 1.0 * bulge) * size
            let wc = (1.9 + 0.7 * bulge) * size
            oval(origin, face.turn(0, -0.30 * u, -sign * 0.28), wa, wb, wc, Cat.ear)
        }
    }

    func pointyEars(_ sign: Double, dog: Bool) {
        let fold = sign == 1 ? p.earL : p.earR
        let outwards = sign == 1 ? p.spreadL : p.spreadR
        let size = headSize * (dog ? 1.02 : 0.965)
        for n in 0...20 {
            let u = Double(n) / 20.0
            let grow: Double = dog ? 1.18 : 1.0
            let heightE = (19.65 - 27.8 * u) * grow, hinge = max(heightE, 0)
            let fan = 1 - pow(1 - u, 1.72)
            let radiusE = size * (1.16 + 8.6 * pow(fan, 0.86)) * (dog ? 1.12 : 1.0)
            let x = 12.25 - fan * 1.1 + hinge * sin(outwards)
            let y = 12.8 + heightE + hinge * (cos(outwards) * cos(fold) - 1)
            let z = -1.5 - hinge * sin(fold)
            let origin = head + face.project(x * sign, y, z) * size
            oval(origin, face.turn(0, -fold, -outwards * sign), radiusE, 1.4 + fan * 2.2, 1.45 + 8.55 * fan, Cat.ear)
        }
    }

    func build() {
        let bush = isDog ? Cat.dogTailBush(breed) : 1.0
        for i in 0...Cat.segments {
            round(tail[i], (4.55 - 2.72 * pow(Double(i) / Double(Cat.segments), 0.9)) * bush, Cat.tailPart + i)
        }
        spineBuild()
        for l in 0..<4 { drawLeg(l) }
        let sit = Ease.ramp(p.hips.y, 18, 14) * Ease.ramp(abs(p.roll), 0.6, 0.15)
        if sit > 0 {
            for i in 0..<4 {
                let press = sit * Ease.ramp(p.foot(i).y, 14, 1)
                if press < 0.04 { continue }
                for j in (i + 1)..<4 {
                    if p.foot(j).y > 4 { continue }
                    for k in 1...5 {
                        round(V.mix(paws[i], paws[j], Double(k) / 6.0) - V.Z * 9, 6.9 * press, Cat.trunk)
                    }
                }
                if i < 2 && stand > 0.05 {
                    for k in 1...6 {
                        round(V.mix(paws[i], chest, Double(k) / 7.0) - V.Z * 8, press * stand * (7 + 0.79 * Double(k)), Cat.trunk)
                    }
                }
            }
        }
        let skullR = Posture.skullRadii * headSize
        oval(head, face, skullR.x, skullR.y, skullR.z, Cat.skull)
        if isDog {
            // 狗的吻部：向前突出的口鼻椭球（同样用 Skull 着色，鼻子/嘴会自动落在吻端）
            let s = headSize * 0.965
            let snoutC = head + face.project(0, -4.4, 12.8) * s
            oval(snoutC, face, 10.4 * s, 8.4 * s, 13.0 * s, Cat.skull)
        }
        earsBuild(-1); earsBuild(1)
        yarnRadius = 0
        if p.stretch > 0.06 {
            yarnRadius = 10.2 * Ease.ramp(p.stretch, 0.06, 0.42)
            yarnPos = place(V(0, yarnRadius + 0.2, 43.2))
            let floorLift = yarnRadius - yarnPos.dot(Axes.camera.up) + p.offset.y
            if floorLift > 0 { yarnPos += Axes.camera.up * floorLift }
            ball(yarnPos, Float(yarnRadius), Cat.yarn)
        }
    }

    static func dogTailLength(_ b: Int) -> Double { b == 4 ? 0.50 : b == 3 ? 0.78 : b == 2 ? 0.92 : 1.0 }
    static func dogTailBush(_ b: Int) -> Double { (b == 0 || b == 9) ? 1.32 : (b == 1 || b == 6 || b == 7) ? 1.15 : 1.0 }
    static func dogTailBoost(_ b: Int) -> Double { (b == 2 || b == 3 || b == 4 || b == 5 || b == 9) ? 0.42 : (b == 8 ? -0.05 : 0.12) }
}
