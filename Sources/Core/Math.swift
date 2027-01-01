import Foundation

// 模型空间：x 指向猫的左侧，y 向上，z 朝鼻子方向。
// 投影后 z 是深度，越大越靠近观察者。移植自原版 Posture.cs。

struct V {
    var x: Double, y: Double, z: Double
    init(_ x: Double = 0, _ y: Double = 0, _ z: Double = 0) { self.x = x; self.y = y; self.z = z }
    static let X = V(1, 0, 0)
    static let Y = V(0, 1, 0)
    static let Z = V(0, 0, 1)
    static func + (a: V, b: V) -> V { V(a.x + b.x, a.y + b.y, a.z + b.z) }
    static func - (a: V, b: V) -> V { V(a.x - b.x, a.y - b.y, a.z - b.z) }
    static func * (a: V, t: Double) -> V { V(a.x * t, a.y * t, a.z * t) }
    static func * (t: Double, a: V) -> V { V(a.x * t, a.y * t, a.z * t) }
    static func / (a: V, t: Double) -> V { a * (1 / t) }
    static func *= (a: inout V, t: Double) { a = a * t }
    static func /= (a: inout V, t: Double) { a = a / t }
    static func += (a: inout V, b: V) { a = a + b }
    static func -= (a: inout V, b: V) { a = a - b }
    var squared: Double { x * x + y * y + z * z }
    var length: Double { squared.squareRoot() }
    func unit(_ fallback: V) -> V { let d = length; return d < 1e-7 ? fallback : self / d }
    func dot(_ o: V) -> Double { x * o.x + y * o.y + z * o.z }
    func cross(_ b: V) -> V { V(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x) }
    func reject(_ normal: V) -> V { self - normal * dot(normal) }
    static func mix(_ a: V, _ b: V, _ t: Double) -> V { a + (b - a) * t }
    static func quad(_ a: V, _ b: V, _ c: V, _ t: Double) -> V { mix(mix(a, b, t), mix(b, c, t), t) }
}

// 三根轴通过同一个正交相机投影。相机空间 y 向下。
struct Axes {
    var side: V, up: V, nose: V
    static let below: Double = 0.374606593415912
    static let across: Double = 0.927183854566787
    static let camera = Axes(x: V.X, y: V(0, -across, below), z: V(0, below, across))
    init(x: V, y: V, z: V) { side = x; up = y; nose = z }
    func transform(_ p: V) -> V { side * p.x + up * p.y + nose * p.z }
    func project(_ x: Double, _ y: Double, _ z: Double) -> V { side * x + up * y + nose * z }
    func inverse(_ p: V) -> V { V(p.dot(side), p.dot(up), p.dot(nose)) }
    func turn(_ yaw: Double, _ nod: Double, _ tilt: Double) -> Axes {
        let dir = side * sin(yaw) + nose * cos(yaw)
        let crs = side * cos(yaw) - nose * sin(yaw)
        let normal = up * cos(nod) + dir * sin(nod)
        return Axes(x: crs * cos(tilt) + normal * sin(tilt),
                    y: normal * cos(tilt) - crs * sin(tilt),
                    z: dir * cos(nod) - up * sin(nod))
    }
}

enum Ease {
    static let tau = Double.pi * 2
    static func bound(_ x: Double, _ lo: Double, _ hi: Double) -> Double { max(lo, min(x, hi)) }
    static func limit(_ x: Double) -> Double { x < 0 ? 0 : x > 1 ? 1 : x }
    static func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    static func smooth(_ t: Double) -> Double { let t = limit(t); return t * t * (3 - 2 * t) }
    static func ramp(_ t: Double, _ a: Double, _ b: Double) -> Double { smooth((t - a) / (b - a)) }
    static func window(_ t: Double, _ start: Double, _ hi: Double, _ endHi: Double, _ end: Double) -> Double {
        ramp(t, start, hi) * ramp(t, end, endHi)
    }
    static func fraction(_ t: Double) -> Double { t - floor(t) }
    static func delta(_ t: Double) -> Double { t - tau * (t / tau).rounded() }
    static func follow(_ rate: Double, _ dt: Double) -> Double { 1 - exp(-rate * dt) }
    static func osc(_ turns: Double) -> Double { sin(turns * tau) }
    static func pulse(_ t: Double, _ middle: Double, _ radius: Double) -> Double {
        smooth(1 - abs(t - middle) / radius)
    }
}

// 目标姿态（与绘制缩放、桌面窗口无关）。脚踝目标点在支撑/IK 处理前保持模型空间。
struct Posture {
    static let skullRadii = V(20.8, 16, 17.2)
    static let pawRadii = V(5.2, 4.5, 7) * 1.055
    static let ankleHeight: Double = 4.6
    var headCenter: V { V.mix(chest, head, 0.93) }
    var offset = V(), hips = V(), chest = V(), head = V()
    var yaw = 0.0, pitch = 0.0, roll = 0.0, pivot = 0.0, scale = 0.0, hipTilt = 0.0, chestTilt = 0.0
    var look = V()
    var fl = V(), fr = V(), bl = V(), br = V()
    var curlFL = 0.0, curlFR = 0.0, curlBL = 0.0, curlBR = 0.0
    var wristL = 0.0, wristR = 0.0
    var groom = 0.0
    var earL = 0.0, earR = 0.0, spreadL = 0.0, spreadR = 0.0
    var tailRise = 0.0, tailSide = 0.0, bend = 0.0, hook = 0.0, ripple = 0.0, wave = 0.0, ground = 0.0, tuck = 0.0
    var open = 0.0, gazeX = 0.0, gazeY = 0.0, happy = 0.0, dizzy = 0.0, mouth = 0.0
    var snooze = 0.0, hearts = 0.0, stars = 0.0, slapL = 0.0, slapR = 0.0, call = 0.0, spinner = 0.0, phase = 0.0
    var smile = 0.0, blush = 0.0, spark = 0.0, stretch = 0.0, tiltTip = 0.0, pupil = 0.0

    init() {}

    func foot(_ i: Int) -> V { i == 0 ? fl : i == 1 ? fr : i == 2 ? bl : br }
    func curl(_ i: Int) -> Double { i == 0 ? curlFL : i == 1 ? curlFR : i == 2 ? curlBL : curlBR }
    mutating func put(_ i: Int, _ point: V) {
        switch i { case 0: fl = point; case 1: fr = point; case 2: bl = point; default: br = point }
    }
    mutating func putCurl(_ i: Int, _ v: Double) {
        switch i { case 0: curlFL = v; case 1: curlFR = v; case 2: curlBL = v; default: curlBR = v }
    }
    mutating func ears(_ fold: Double, _ splay: Double) { earL = fold; earR = fold; spreadL = splay; spreadR = splay }
    mutating func tail(_ rise: Double, _ angle: Double, _ curl: Double, _ arc: Double) {
        tailRise = rise; tailSide = angle; bend = curl; hook = arc
    }

    static func stand() -> Posture {
        var p = Posture()
        p.hips = V(0, 28, -16.5); p.chest = V(0, 29.5, 14); p.head = V(0, 53, 23)
        p.fl = V(10, 0, 17); p.fr = V(-10, 0, 17); p.bl = V(10, 0, -17); p.br = V(-10, 0, -17)
        p.open = 1; p.scale = 1; p.ground = 1; p.tailRise = 0.873; p.bend = 0.83
        return p
    }

    static func across(_ a: V) -> V { V(-a.x, a.y, a.z) }

    func mirror() -> Posture {
        var p = self
        p.offset = Posture.across(offset); p.hips = Posture.across(hips)
        p.chest = Posture.across(chest); p.head = Posture.across(head)
        p.yaw = -yaw; p.roll = -roll; p.hipTilt = -hipTilt; p.chestTilt = -chestTilt
        p.look = V(-look.x, look.y, -look.z)
        p.fl = Posture.across(fr); p.fr = Posture.across(fl)
        p.bl = Posture.across(br); p.br = Posture.across(bl)
        p.curlFL = curlFR; p.curlFR = curlFL; p.curlBL = curlBR; p.curlBR = curlBL
        p.wristL = wristR; p.wristR = wristL; p.groom = -groom
        p.earL = earR; p.earR = earL; p.spreadL = spreadR; p.spreadR = spreadL
        p.tailSide = -tailSide; p.hook = -hook; p.ripple = -ripple; p.tiltTip = -tiltTip
        p.gazeX = -gazeX; p.slapL = slapR; p.slapR = slapL
        return p
    }

    static func mix(_ a0: Posture, _ b0: Posture, _ t: Double, _ tailArg: Double = -1) -> Posture {
        let tail = tailArg < 0 ? t : tailArg
        if t >= 1 && tail >= 1 { return b0 }
        if t <= 0 && tail <= 0 { return a0 }
        var a = a0
        var b = b0
        b.yaw = a.yaw + Ease.delta(b.yaw - a.yaw)
        b.pitch = a.pitch + Ease.delta(b.pitch - a.pitch)
        b.roll = a.roll + Ease.delta(b.roll - a.roll)
        a.offset = V.mix(a.offset, b.offset, t)
        a.hips = V.mix(a.hips, b.hips, t)
        a.chest = V.mix(a.chest, b.chest, t)
        a.head = V.mix(a.head, b.head, t)
        a.look = V.mix(a.look, b.look, t)
        a.fl = V.mix(a.fl, b.fl, t)
        a.fr = V.mix(a.fr, b.fr, t)
        a.bl = V.mix(a.bl, b.bl, t)
        a.br = V.mix(a.br, b.br, t)
        a.yaw = Ease.mix(a.yaw, b.yaw, t)
        a.pitch = Ease.mix(a.pitch, b.pitch, t)
        a.roll = Ease.mix(a.roll, b.roll, t)
        a.pivot = Ease.mix(a.pivot, b.pivot, t)
        a.scale = Ease.mix(a.scale, b.scale, t)
        a.hipTilt = Ease.mix(a.hipTilt, b.hipTilt, t)
        a.chestTilt = Ease.mix(a.chestTilt, b.chestTilt, t)
        a.curlFL = Ease.mix(a.curlFL, b.curlFL, t)
        a.curlFR = Ease.mix(a.curlFR, b.curlFR, t)
        a.curlBL = Ease.mix(a.curlBL, b.curlBL, t)
        a.curlBR = Ease.mix(a.curlBR, b.curlBR, t)
        a.earL = Ease.mix(a.earL, b.earL, t)
        a.earR = Ease.mix(a.earR, b.earR, t)
        a.spreadL = Ease.mix(a.spreadL, b.spreadL, t)
        a.spreadR = Ease.mix(a.spreadR, b.spreadR, t)
        a.tailRise = Ease.mix(a.tailRise, b.tailRise, tail)
        a.tailSide = Ease.mix(a.tailSide, b.tailSide, tail)
        a.bend = Ease.mix(a.bend, b.bend, tail)
        a.hook = Ease.mix(a.hook, b.hook, tail)
        a.ripple = Ease.mix(a.ripple, b.ripple, tail)
        a.wave = Ease.mix(a.wave, b.wave, tail)
        a.ground = Ease.mix(a.ground, b.ground, tail)
        a.tuck = Ease.mix(a.tuck, b.tuck, tail)
        a.open = Ease.mix(a.open, b.open, t)
        a.gazeX = Ease.mix(a.gazeX, b.gazeX, t)
        a.gazeY = Ease.mix(a.gazeY, b.gazeY, t)
        a.happy = Ease.mix(a.happy, b.happy, t)
        a.dizzy = Ease.mix(a.dizzy, b.dizzy, t)
        a.mouth = Ease.mix(a.mouth, b.mouth, t)
        a.snooze = Ease.mix(a.snooze, b.snooze, t)
        a.hearts = Ease.mix(a.hearts, b.hearts, t)
        a.stars = Ease.mix(a.stars, b.stars, t)
        a.slapL = Ease.mix(a.slapL, b.slapL, t)
        a.slapR = Ease.mix(a.slapR, b.slapR, t)
        a.wristL = Ease.mix(a.wristL, b.wristL, t)
        a.wristR = Ease.mix(a.wristR, b.wristR, t)
        a.groom = Ease.mix(a.groom, b.groom, t)
        a.call = Ease.mix(a.call, b.call, t)
        a.spinner = Ease.mix(a.spinner, b.spinner, t)
        a.phase = Ease.mix(a.phase, b.phase, t)
        a.smile = Ease.mix(a.smile, b.smile, t)
        a.blush = Ease.mix(a.blush, b.blush, t)
        a.spark = Ease.mix(a.spark, b.spark, t)
        a.stretch = Ease.mix(a.stretch, b.stretch, t)
        a.tiltTip = Ease.mix(a.tiltTip, b.tiltTip, t)
        a.pupil = Ease.mix(a.pupil, b.pupil, t)
        return a
    }
}
