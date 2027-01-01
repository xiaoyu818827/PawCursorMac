import Foundation

// 程序化步态与各种姿态（移植自原版 Movement.cs + Gestures.cs）
enum Moves {
    static func C(_ cycles: Double) -> Double { cos(Ease.tau * cycles) }
    static func S(_ cycles: Double) -> Double { sin(Ease.tau * cycles) }
    static func fade(_ t: Double, _ a: Double, _ b: Double) -> Double { Ease.ramp(t, a, b) }
    static func bump(_ t: Double, _ c: Double, _ h: Double) -> Double { Ease.pulse(t, c, h) }
    static func lift(_ t: Double) -> Double { sin(Double.pi * Ease.limit(t)) }
    static func hold(_ t: Double, _ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { Ease.window(t, a, b, c, d) }
    static func L(_ a: Double, _ b: Double, _ w: Double) -> Double { Ease.mix(a, b, w) }

    static func idle(_ time: Double) -> Posture {
        let t = Ease.fraction(time * 0.25), wave = S(t), breath = 0.5 - 0.5 * C(t * 2)
        var p = Posture.stand()
        p.hips.x = 0.85 * wave; p.chest.x = 0.85 * wave
        p.hips.y += 0.65 * breath; p.chest.y += 1.15 * breath
        p.scale = 1 + 0.016 * breath
        let glance = hold(t, 0.38, 0.58, 0.64, 0.84)
        p.head = V(1.1 * wave, 53.75 - 0.82 * C(2 * t - 0.09), 23.2 + 0.35 * breath)
        p.look = V(0.13 * glance, 0.025 * S(t * 2 - 0.15), 0.095 * glance)
        p.open = 1 - hold(t, 0.265, 0.293, 0.311, 0.35)
        p.earL = 0.20 * bump(t, 0.596, 0.052) - 0.08 * bump(t, 0.648, 0.043) + 0.04 * breath
        p.spreadL = 1.7 * p.earL
        p.earR = 0.18 * bump(t, 0.66, 0.05) + 0.04 * breath
        p.spreadR = 1.45 * p.earR
        p.tail(0.90, 0.28 * wave, 0.96 - 0.16 * C(t * 2 + 0.07), 0.58 * S(t - 0.14))
        p.ripple = 0.08; p.wave = Ease.tau * t
        p.tiltTip = 0.22 * S(t - 0.22)
        return p
    }

    static func sit(_ time: Double, _ busy: Bool) -> Posture {
        let t = Ease.fraction(time / (busy ? 3.2 : 4)), w = S(t), breath = 0.5 - 0.5 * C(2 * t)
        var p = Posture.stand()
        p.hips = V(0, 14, -6); p.chest = V(0, 33.1 + breath * 1.05, 3.5)
        p.scale = 1 + 0.014 * breath
        p.head = V(0.6 * w, 63.2 - 0.75 * C(2 * t - 0.09), 12.2)
        let listen = hold(t, 0.08, 0.205, 0.28, 0.43)
        p.look = V(busy ? 0.42 : 0.36 + 0.055 * w + 0.105 * listen,
                   -0.04 + 0.023 * breath - 0.075 * listen,
                   busy ? 0.17 * w : 0.075 + 0.042 * w + 0.14 * listen)
        p.head.x += 1.65 * listen
        p.gazeX = 0.17 * bump(t, 0.15, 0.11) - 0.23 * bump(t, 0.34, 0.10)
        p.earL += 0.17 * bump(t, 0.10, 0.052)
        p.earR -= 0.08 * bump(t, 0.175, 0.075)
        p.spreadL = 0.17 * bump(t, 0.116, 0.075)
        p.smile = 0.23 * listen
        p.fl = V(7.5, 0, 18); p.fr = V(-7.5, 0, 18)
        p.bl = V(16, 0, 8); p.br = V(-16, 0, 8)
        p.tail(0.03, 2.35 + 0.09 * w, 0.25 * bump(t, 0.55, 0.135), -2.1 + 0.34 * S(t - 0.10))
        p.tiltTip = 0.28 * S(t - 0.25)
        p.open = 1 - hold(t, 0.366, 0.393, 0.412, 0.46)
        if busy { p.ears(0.11 * w, 0.12 * w); p.spinner = 1 }
        return p
    }

    static func sleep(_ time: Double) -> Posture {
        var p = Posture.stand()
        let t = Ease.fraction(time / 3.6), breath = 0.5 - 0.5 * C(t)
        p.hips = V(6, 12 + 1.25 * breath, -15); p.chest = V(-2, 12 + 1.55 * breath, 5)
        p.head = V(4, 23.45 - 0.38 * C(t - 0.10), 24.5); p.look = V(0.91, 0.17 + 0.03 * breath, 0.244)
        p.fl = V(13, 0, 9); p.fr = V(-4, 0, 12)
        p.bl = V(17, 0, 1); p.br = V(-9, 0, -10)
        p.curlFL = 0.68; p.curlFR = 0.68; p.curlBL = 0.6; p.curlBR = 0.6
        p.scale = 1 + 0.038 * breath
        p.tail(-0.174, 1.47, 0, 2.44 + 0.12 * breath)
        let dream = 0.24 * bump(t, 0.72, 0.042) - 0.09 * bump(t, 0.77, 0.035)
        p.tiltTip = 0.34 * bump(t, 0.78, 0.08) - 0.21 * bump(t, 0.91, 0.08)
        p.fl.y += 1.65 * bump(t, 0.685, 0.048)
        p.fl.z += 2.2 * bump(t, 0.681, 0.06)
        p.ears(0.14, 0.07); p.earL += dream; p.spreadL = 0.1 + dream * 0.8
        p.open = 0; p.snooze = 1
        return p
    }

    static func settle(_ t0: Double) -> Posture {
        let t = t0
        var p = Posture.mix(idle(0), sit(0, false), fade(t, 0.005, 0.26), fade(t, 0.055, 0.302))
        if t < 0.28 {
            p.look.z += 0.03 * lift(t / 0.28)
            p.look.y += 0.095 * fade(t, 0.02, 0.25)
            p.bl.y = 6.8 * lift(t / 0.255)
            p.br.y = 6.8 * lift(t / 0.255)
            return p
        }
        let lower = fade(t, 0.373, 0.567), tuck = fade(t, 0.59, 0.79), chin = fade(t, 0.764, 0.92)
        var crouch = sit(0, false)
        crouch.hips = V(0, 11, -11.55); crouch.chest = V(0, 12, 6)
        crouch.head = V(0, 32, 16); crouch.look = V(0.14, 0.10, 0.15)
        crouch.fl = V(8, 0, 24); crouch.fr = V(-8, 0, 24)
        crouch.bl = V(14, 0, -5); crouch.br = V(-14, 0, -5)
        let bed = sleep(0)
        p = Posture.mix(p, crouch, lower)
        p.hips.z = L(-6, -15, fade(t, 0.35, 0.8))
        p.fl.y = 2.4 * bump(t, 0.43, 0.05)
        p.fr.y = 2.4 * bump(t, 0.506, 0.055)
        p.head.y = 62.5 - 1.1 * fade(t, 0.28, 0.365) - 29.4 * fade(t, 0.36, 0.61)
        p.head.z = 12 + 4 * fade(t, 0.38, 0.6)
        p.look.y = 0.05 + 0.05 * lower
        p.earL = 0.14 * lower; p.earR = 0.14 * lower
        p = Posture.mix(p, bed, tuck)
        p.hips.y += 1 * bump(t, 0.78, 0.115)
        p.chest.y += 1 * bump(t, 0.78, 0.115)
        p.hips.x = 6 * fade(t, 0.61, 0.81)
        p.head.x = 5 * tuck - chin
        p.head.y = L(62.5 - 1.1 * fade(t, 0.28, 0.365) - 29.4 * fade(t, 0.36, 0.61) - 7 * fade(t, 0.58, 0.8), bed.head.y, chin)
        p.head.y += 1.85 * bump(t, 0.79, 0.105) + 0.87 * bump(t, 0.892, 0.051)
        p.head.z = L(12 + 4 * fade(t, 0.38, 0.6) + 5 * fade(t, 0.58, 0.815), bed.head.z, chin)
        p.look = V(0.47 - 0.33 * fade(t, 0.38, 0.594) + 0.77 * fade(t, 0.605, 0.913),
                   0.05 + 0.05 * lower - 0.07 * tuck + 0.14 * chin,
                   0.15 - 0.06 * tuck + 0.15 * chin)
        p.fl = V.mix(V(7.5, p.fl.y, 18 + lower * 6), V(13, 0, 19), tuck)
        p.fl.z -= 10 * fade(t, 0.77, 0.905)
        p.fr = V.mix(V(-7.5, p.fr.y, 18 + lower * 6), bed.fr, fade(t, 0.59, 0.81))
        p.tail(-0.174 * fade(t, 0.63, 0.82), 2.35 - 0.88 * fade(t, 0.415, 0.82), 0, -2.1 + 4.54 * fade(t, 0.40, 0.946))
        p.open = Ease.limit(1 - 0.3 * bump(t, 0.365, 0.045) - 0.26 * fade(t, 0.43, 0.6) - 0.72 * fade(t, 0.58, 0.815))
        p.snooze = 0; p.scale = 1 - 0.055 * bump(t, 0.892, 0.05)
        return p
    }

    static func stride(_ run: Bool, _ phase: Double, _ distance: Double) -> Posture {
        locomotion(run ? 1 : 0, phase, distance)
    }

    static func locomotion(_ gallop: Double, _ phase: Double, _ distance: Double) -> Posture {
        let g = Ease.smooth(Ease.limit(gallop))
        let t = Ease.fraction(phase)
        var w = Posture.stand()
        if g < 0.999 {
            let back = S(t - 0.06), lead = -C(t - 0.06)
            w.hips = V(1.9 * back, 27.4 + 1.55 * C(t * 2 + 0.38), -16.5)
            w.chest = V(1.65 * lead, 29.1 + 1.5 * C(t * 2 - 0.12), 14)
            w.head = V(-1.1 * C(t - 0.12), 52.1 + 1.35 * C(t * 2 - 0.28), 24.6 + 0.9 * C(t * 2 - 0.3))
            w.scale = 1 + 0.018 * C(t * 2 - 0.15)
            w.hipTilt = 0.13 * back; w.chestTilt = 0.105 * lead
            w.look = V(0, 0.052 + 0.048 * C(t * 2 - 0.22), 0.048 * C(t - 0.08))
            w.tail(0.86 + 0.09 * C(t * 2 + 0.2), 0.24 * S(t - 0.20), 1.06 + 0.18 * C(t * 2 - 0.05), -0.56 * S(t + 0.07))
            w.ripple = 0.14; w.wave = -Ease.tau * t
            w.tiltTip = 0.24 * S(t - 0.15)
            let earBob = 0.055 * C(t * 2 - 0.38)
            w.earL += earBob; w.earR += earBob
        }
        var r = Posture.stand()
        if g > 0.001 {
            let arch = C(t - 0.36), bob = 2.3 * C(2 * t + 0.26)
            r.hips = V(0, 28 + 4.8 * C(t + 0.14) + bob, -16 - 5.2 * arch)
            r.chest = V(0, 29 + 4.3 * C(t - 0.3) + bob, 14 + 5.6 * arch)
            r.head = V(0, 49.2 + 2.9 * arch + bob * 0.85, 27.2 + 5.4 * arch)
            r.scale = 1 + 0.048 * C(t - 0.30)
            r.look.y = 0.122 + 0.125 * C(t + 0.04)
            r.tail(0.30 + 0.17 * C(t - 0.18), 0.115 * S(t), 0.18 + 0.37 * C(t - 0.42), 0.28 * S(t - 0.16))
            r.ripple = 0.16; r.wave = -Ease.tau * t
            r.tiltTip = 0.32 * S(t - 0.25)
            let earLag = 0.15 + 0.14 * C(t - 0.08)
            r.earL = earLag; r.earR = earLag + 0.03 * S(t)
            r.spreadL = 0.11 + 0.08 * S(t - 0.06); r.spreadR = 0.11 + 0.08 * S(t - 0.06)
        }
        var p = g <= 0.001 ? w : g >= 0.999 ? r : Posture.mix(w, r, g)
        for i in 0..<4 {
            let (stepV, curl) = stepBlend(g, t, i, distance)
            p.put(i, stepV)
            p.putCurl(i, curl)
        }
        return p
    }
    static let trot: [Double] = [0.25, 0.75, 0, 0.5]
    static let gallopOffsets: [Double] = [0.51, 0.43, 0, 0.07]

    static func step(_ run: Bool, _ t: Double, _ leg: Int, _ distance: Double) -> (V, Double) {
        stepBlend(run ? 1 : 0, t, leg, distance)
    }
    static func stepBlend(_ g: Double, _ t: Double, _ leg: Int, _ distance: Double) -> (V, Double) {
        let front = leg < 2
        let offset = L(trot[leg], gallopOffsets[leg], g)
        let phase = Ease.fraction(t - offset)
        let duty = L(0.62, 0.27, g), swing = Ease.limit((phase - duty) / (1 - duty))
        let center = front ? L(17, 22, g) : L(-17, -16, g)
        let z = center + distance * (duty * 0.5 - phase + Ease.smooth(swing))
        let walkW = 8.6 - 1.4 * lift(swing)
        let runW = front ? 7.5 : 9.0
        let width = L(walkW, runW, g)
        let height = front ? L(10.5, 13, g) : L(9, 12, g)
        let amount = lift(swing)
        let y = height * amount * (1.39 - 0.8 * swing)
        let curl = L(0.8, 0.9, g) * Ease.limit(amount * amount * (1.96 - 2.13 * swing) + 0.39 * amount * (1 - swing))
        return (V((leg % 2 == 0 ? 1 : -1) * width, y, z), curl)
    }

    static func counterStep(_ foot: V, _ angle: Double) -> V {
        V(foot.x * cos(angle) - foot.z * sin(angle), foot.y, foot.z * cos(angle) + foot.x * sin(angle))
    }

    static func swat(_ p: inout Posture, _ paw: Int, _ t: Double, _ facing: Double, _ moving: Double) {
        let pair = paw == 3
        let sign: Double = paw == 2 ? -1 : 1
        let hand = sign == 1 ? 0 : 1
        let turn = sign * facing
        let rear = 1 - fade(turn, -0.68, 0.68) * fade(turn, 2.22, 1.53)
        let coil = pair ? hold(t, 0, 0.084, 0.086, 0.27) : 0.37 * bump(t, 0.056, 0.056)
        let up = pair ? fade(t, 0.07, 0.238) : fade(t, 0.012, 0.212)
        let release = pair ? 0.282 : 0.25
        var down = Ease.limit((t - release) / (0.4 - release))
        down *= down
        let high = up * (1 - down), press = down * (1 - fade(t, pair ? 0.58 : 0.565, 0.765))
        let wind = pair ? -0.78 * sin(facing) * hold(t, 0.04, 0.24, 0.29, 0.4) : sign * 0.45 * rear * high
        let mass = 1 - 0.55 * moving
        let push = hold(t, 0.4, 0.536, 0.54, 0.619)
        let shift = pair ? 0 : sign * (-4 * high + 2 * press)
        let arch = high * (pair ? 13.5 : 6.5) - 4.5 * coil
        p.yaw += wind * (1 - 0.6 * moving)
        p.hips += V(0, (pair ? -7 * Ease.limit(coil + high) : -7 * high - 1.5 * press),
                    (pair ? 3.1 : L(1.5, 3.5, rear)) * high + (pair ? 5.5 : 4.5) * press) * mass
        p.chest += V(shift, arch - press * (pair ? 10 : 6.5) - push * (pair ? 0.86 : 0.7),
                     high * (pair ? -14 : -12 + 5 * rear) + (pair ? -0.5 * coil : 0) + 4 * press) * (1 - 0.3 * moving)
        let headUp = (pair ? 12 : 4) * high - 6 * coil + 2.6 * bump(t, 0.716, 0.143)
        let load = fade(t, 0.275, 0.446) * (1 - fade(t, pair ? 0.56 : 0.54, 0.87))
        p.head += V(pair ? 0 : -9 * sign * high, headUp - load * (pair ? 16 : 12) - push * (pair ? 1.45 : 1),
                    (pair ? -14 : -11 + 2.5 * rear) * high + (pair ? 3 : 2) * load) * (1 - 0.15 * moving)
        p.look += V(pair ? 0 : sign * ((0.07 - 0.04 * rear) * high + 0.105 * press),
                    pair ? 0.107 * coil - 0.07 * high + 0.28 * load : 0.033 * high + 0.245 * load,
                    pair ? 0 : sign * (-(0.24 + 0.04 * rear) * high + 0.09 * press))
        if !pair {
            p.chestTilt += sign * 0.174 * (high + 0.67 * press)
            p.chest += V(0, 2.4, -2.9) * press
        }
        let ear = pair ? 0.18 * high + 0.14 * coil + 0.54 * load - 0.09 * bump(t, 0.66, 0.08)
            : 0.16 * high + 0.46 * load - 0.08 * bump(t, 0.64, 0.08)
        p.earL += ear; p.earR += ear
        p.spreadL += 0.17 * load; p.spreadR += 0.17 * load
        let squash = bump(t, 0.45, 0.095) * (pair ? 0.085 : 0.055)
        let rebound = bump(t, 0.63, 0.12) * (pair ? 0.034 : 0.022)
        p.scale *= 1 + (pair ? 0.062 : 0.035) * high - squash + rebound
        p.spark = max(p.spark, Ease.limit((high + press) * 0.95))
        p.blush = max(p.blush, 0.48 * Ease.limit(high + press))
        p.open *= 1 - 0.21 * coil - 0.34 * bump(t, 0.452, 0.068)
        p.gazeY += 0.34 * high - 0.48 * press
        p.look.y += 0.066 * high
        p.tiltTip += sign * 0.32 * bump(t, 0.66, 0.24)
        let tailAction = hold(t, 0.29, 0.46, 0.59, 0.83)
        p.tailRise += pair ? -0.42 * hold(t, 0.13, 0.31, 0.34, 0.45) + 0.44 * tailAction : 0.22 * tailAction
        p.tailSide += pair ? 0 : sign * (-0.19 * high + 0.10 * press)
        p.hook += pair ? 0.42 * high : sign * (-0.18 * high + 0.28 * press)
        let pull = Ease.limit((t - (pair ? 0.57 : 0.55)) / (pair ? 0.43 : 0.45))
        let recoil = 7.4 * pow(lift(pull), 1.45)
        let recovery = 1 - pow(1 - pull, 2.3)
        let flare = t < 0.4 ? 0 : pow(Ease.limit(1 - (t - 0.4) / 0.34), 1.25)
        for i in 0..<4 {
            let side: Double = i % 2 == 0 ? 1 : -1
            if i < 2 && (i == hand || pair) {
                let start = p.foot(i)
                let raise = pair ? V(34 * side, 56, 12) : V((24 + 11 * rear) * side, 49 + 5 * rear, 27 - 14 * rear)
                let contact = V(side * (pair ? 7.5 : 5), 0, 40)
                let tucked = V(23 * side, 30, 32)
                let takeoff = V.quad(start, tucked, raise, up) + V(side * 3.6, 2.8, 5.6) * coil
                let goal = V.mix(contact, start, recovery) + V.Y * recoil
                let sweep = V((pair ? 28 : 22) * side, 34, 45)
                p.put(i, V.quad(takeoff, sweep, goal, down))
                let wrist = hold(t, pair ? 0.09 : 0.055, 0.21, release, 0.38)
                if i == 0 { p.wristL = wrist } else { p.wristR = wrist }
                let curl = 0.52 * coil + 0.48 * bump(t, 0.10, 0.095) + 0.08 * recoil
                if i == 0 { p.curlFL = curl; p.slapL = flare } else { p.curlFR = curl; p.slapR = flare }
            } else {
                let foot = p.foot(i)
                var planted = counterStep(foot, wind)
                if i < 2 { planted.z -= press }
                p.put(i, V.mix(planted, foot, moving))
            }
        }
    }

    static func roll(_ phase: Double) -> Posture {
        var p = Posture.stand()
        p.pitch = Ease.tau * phase
        p.pivot = 25.5
        p.offset.y = 2.2 * Ease.smooth(0.5 + 0.5 * C(phase - 0.36))
        p.hips = V(0, 27, -14); p.chest = V(0, 30.5, 0)
        p.head = V(0, 29.5, 18.5); p.look.y = 0.62
        p.fl = V(11, 5, 5.5); p.fr = V(-11, 5, 5.5)
        p.bl = V(10, 6, -11.5); p.br = V(-10, 6, -11.5)
        p.curlFL = 1; p.curlFR = 1; p.curlBL = 1; p.curlBR = 1
        p.tail(0.84, 0, 0.83, 0); p.tuck = 1
        p.ears(1.17, 0)
        p.open = 1 - hold(Ease.fraction(phase), 0.035, 0.15, 0.61, 0.83)
        p.happy = 0.86 * (1 - p.open)
        return p
    }

    static func call(_ p: inout Posture, _ age: Double, _ volume: Double) {
        let t = Ease.limit(age / 1.1)
        let voice = hold(t, 0.018, 0.178, 0.71, 0.98)
        let lf = voice * (0.78 + 0.22 * volume) - 0.12 * bump(t, 0.035, 0.051)
        p.hips.y -= 1.5 * lf
        p.chest += V(0, 3, 1.5) * lf
        p.head += V(0, 6, 3) * lf
        p.look.y -= 0.335 * lf
        p.look.z += 0.033 * S(t * 2.7 - 0.34) * voice
        p.earL += 0.35 * voice; p.earR += 0.35 * voice
        p.spreadL += 0.28 * voice; p.spreadR += 0.28 * voice
        p.tailRise = L(p.tailRise, 1.15, voice)
        p.bend = L(p.bend, 0.44, voice)
        p.happy = hold(t, 0.048, 0.144, 0.79, 0.96)
        p.mouth = hold(t, 0.065, 0.165, 0.79, 0.94) * (0.97 + 0.06 * S(t * 7))
        p.call = hold(t, 0.09, 0.174, 0.79, 0.94)
        p.phase = t
    }

    static func carry(_ p: inout Posture, _ time: Double, _ weight: Double) {
        let q0 = p
        let t = time / 2.2, sway = S(t), bob = sway * sway
        let bat = S(time * 2.6), batL = max(0, bat), batR = max(0, -bat)
        var q = Posture()
        q.hips = V(2.1 * sway, 32.5 + 0.8 * bob, -20.75 + 0.9 * C(t))
        q.chest = V(-0.8 * bat, 18.0 + 1.1 * bob, 11.6 - 0.75 * bob)
        q.head = V(-0.9 * bat, 40.8 + 1.3 * bob, 19.8 - 0.75 * bob)
        q.hipTilt = 0.12 * sway
        q.chestTilt = 0.11 * bat
        q.look = V(0.07 * sway, 0.085 + 0.04 * bob, 0.09 * sway)
        q.fl = V(6.6, 12.5 + 3.6 * batL, 40 + 2.2 * batL)
        q.fr = V(-6.6, 12.5 + 3.6 * batR, 40 + 2.2 * batR)
        q.bl.z -= 5; q.br.z -= 5
        q.tail(1.32 + 0.08 * bob, 0.28 * sway, 0.62, -0.14 + 0.28 * C(t))
        q.ripple = 0.22; q.wave = Ease.tau * t * 1.5
        q.tiltTip = 0.45 * S(t * 1.5 - 0.2)
        q.ears(0.20 + 0.06 * bob, 0.16)
        q.open = 1 - bump(Ease.fraction(t), 0.5, 0.04)
        q.curlFL = 0.42 + 0.28 * batL; q.curlFR = 0.42 + 0.28 * batR
        q.spark = 0.88; q.blush = 0.56; q.smile = 0.75
        q.stretch = 1
        var m = Posture.mix(q0, q, 0.9 * weight)
        m.fl = V.mix(m.fl, q.fl, weight)
        m.fr = V.mix(m.fr, q.fr, weight)
        p = m
    }

    static func wake(_ t: Double) -> Posture {
        var p = sleep(0)
        let peek = fade(t, 0.01, 0.128), rise = fade(t, 0.18, 0.338)
        let bow = fade(t, 0.34, 0.5), up = fade(t, 0.604, 0.752)
        let yawn = hold(t, 0.37, 0.44, 0.51, 0.59)
        p.snooze = 1 - fade(t, 0, 0.05)
        p.head.y += 6.8 * peek; p.look = V.mix(p.look, V(0.45, 0, 0.07), peek)
        p = Posture.mix(p, Posture.stand(), rise)
        p.open = Ease.limit(0.52 * peek - 0.45 * bump(t, 0.175, 0.042) + 0.14 * rise - 0.66 * bow + 0.46 * up
                            + 0.54 * fade(t, 0.865, 0.935) - 0.43 * bump(t, 0.85, 0.057))
        p.hips.y = L(12, 22, fade(t, 0.209, 0.367)) + 11.5 * bow - 4.8 * up
        p.hips.z = L(-15, -14, rise) - 5.0 * bow + 2.2 * up
        p.chest = V.mix(V(-2, 12, 5), V(0, 19, 7), rise) + V(0, -7.2, 0) * bow
        p.head = V.mix(V(4, p.head.y, 24.5), V(0, 39.5, 18), rise) + V(0, -14.0, 3.2) * bow
        p.look.y += 0.06 * rise - 0.31 * bow
        p.scale = 1 + 0.04 * bow * (1 - up)
        p.mouth = 0.62 * yawn
        p.happy = 0.55 * yawn
        p.blush = 0.48 * yawn
        p.tailRise = -0.17 + 1.90 * fade(t, 0.237, 0.524)
        p.tailSide = 1.47 * (1 - fade(t, 0.218, 0.449))
        p.bend = 0.98 * fade(t, 0.21, 0.419) - 0.25 * fade(t, 0.5, 0.65)
        p.hook = 2.44 - 2.88 * fade(t, 0.225, 0.421)
        p.tiltTip = 0.42 * yawn * S(t * 14)
        p.fl.z = 9 + 9 * rise + 22 * fade(t, 0.32, 0.502)
        p.fr.z = 12 + 6 * rise + 22 * fade(t, 0.32, 0.502)
        p.fl.y = 4 * bump(t, 0.30, 0.07) + 5 * bump(t, 0.669, 0.067)
        p.fr.y = 3 * bump(t, 0.325, 0.07) + 4 * bump(t, 0.695, 0.063)
        p.bl.z = L(p.bl.z, -18, rise); p.br.z = L(p.br.z, -18, rise)
        let open = p.open, mouth = p.mouth, happy = p.happy, blush = p.blush
        p = Posture.mix(p, idle(0), up)
        p.open = open; p.mouth = mouth; p.happy = happy; p.blush = blush
        let shake = hold(t, 0.747, 0.785, 0.875, 0.923) * S(t * 16.5 + 0.24)
        p.look.x += shake * 0.21; p.look.z += shake * 0.25
        p.earL += shake * 0.32; p.earR -= shake * 0.32
        p.spreadL += abs(shake) * 0.22; p.spreadR += abs(shake) * 0.22
        p.head.y += bump(t, 0.766, 0.132) * 2.2
        return p
    }

    static func roundedTurn(_ time: Double, _ start: Double, _ end: Double, _ ease: Double) -> Double {
        let t = Ease.bound(time - start, 0, end - start), d = end - start
        let w = t < ease ? t * t / (2 * ease) : t > d - ease ? d - ease - (d - t) * (d - t) / (2 * ease) : t - 0.5 * ease
        return w / (d - ease)
    }

    static func prance(_ p: inout Posture, _ angle: Double, _ total: Double, _ steps: Int, _ height: Double) {
        let phase = Double(steps) * Ease.limit(angle / total)
        if phase <= 0 || phase >= Double(steps) { return }
        let stride = total / Double(steps)
        let d = p.chest - p.hips
        let facing = V(d.x, 0, max(10, d.z)).unit(V.Z)
        for i in 0..<4 {
            let first: Double = (i == 0 || i == 3) ? 0 : 1
            let slot = first + 2 * floor((phase - first) / 2)
            let u = Ease.limit(phase - slot)
            let bias: Double = first == 0 ? 0.19 : -0.19
            let from = slot < 2 ? 0 : (slot - 0.5 + bias) * stride
            let to = slot < 0 ? 0 : slot >= Double(steps - 2) ? total : (slot + 1.5 + bias) * stride
            let mark = L(from, to, fade(u, 0.04, 0.96))
            let home = p.foot(i) + V.Z * 1.8
            var foot = counterStep(home, angle - mark) - facing * 1.8
            let lf = lift(u)
            foot.y = height * lf * lf * (i < 2 ? 1 : 0.82)
            if i < 2 { foot.z += 4.2 * lf * lf }
            p.put(i, foot)
        }
    }

    static func purr(_ t: Double) -> Posture {
        var p = Posture.stand()
        let wind = bump(t, 0.076, 0.081), up = hold(t, 0.087, 0.179, 0.795, 0.948)
        p.yaw = Ease.tau * roundedTurn(t, 0.083, 0.897, 0.14)
        let cycle = 6 * p.yaw / Ease.tau
        p.hips.y += up * (2.3 + 0.8 * S(cycle + 0.03)) - 2.5 * wind
        p.chest.y += up * (3.5 + 0.9 * S(cycle - 0.063)) - 3 * wind
        p.hips.x = -1.3 * up * C(cycle); p.chest.x = -p.hips.x
        p.hipTilt = 0.07 * up * C(cycle); p.chestTilt = -p.hipTilt
        p.head += V(0, up * (5 + S(cycle + 0.06)) - 4.5 * wind, -up)
        p.look = V(0.244 * up, -0.12 * up + 0.12 * wind, 0.12 * up * S(t - 0.052))
        prance(&p, p.yaw, 12, 12, 11)
        p.tail(0.873 + 0.698 * hold(t, 0.055, 0.17, 0.85, 0.979), 0, L(0.83, 0.1, up), -0.4 - 0.18 * up + 0.15 * up * C(cycle * 2))
        p.happy = hold(t, 0.08, 0.16, 0.9, 0.98)
        p.hearts = hold(t, 0.17, 0.25, 0.88, 0.955)
        p.phase = t * 2
        return p
    }

    static func spinAngle(_ t: Double) -> Double {
        2 * Ease.tau * roundedTurn(t, 0.044, 0.407, 0.104) - 0.611 * hold(t, 0.4, 0.617, 0.82, 0.934)
    }

    static func stumble(_ t: Double) -> Posture {
        var p = Posture.stand()
        let crouch = fade(t, 0, 0.05), rise = fade(t, 0.05, 0.13), f = fade(t, 0.345, 0.415)
        let spin = rise * (1 - f)
        let angle = spinAngle(t)
        p.yaw = angle
        p.chestTilt = -0.106 * spin * S(t * 9.5 - 0.068)
        p.hips.y -= 7 * crouch - 3 * rise + 2 * f
        p.chest.y -= 4.2 * crouch - 3.2 * rise + 2 * f
        p.head.y -= 9 * crouch - 6 * rise + 4 * f
        p.look = V(-0.24 * (crouch - rise), -0.03 * spin, 0.12 * spin * C(t * 12))
        p.tail(0.873 - 0.35 * spin, 0.24 * (crouch - rise) - 0.44 * spin, 0.83 - 0.66 * spin,
               -0.39 + 0.8 * (crouch - rise) - 1.27 * spin)
        if t < 0.407 { prance(&p, 2 * Ease.tau * roundedTurn(t, 0.044, 0.407, 0.104), 2 * Ease.tau, 16, 8.5) }
        p.dizzy = fade(t, 0.135, 0.178)
        p.phase = t * 5.25
        if t < 0.375 { return p }
        let wobble = hold(t, 0.375, 0.414, 0.50, 0.57)
        p.roll += wobble * (-0.16 + 0.43 * fade(t, 0.431, 0.516))
        p.hips.x = wobble * (2.7 - 6.7 * fade(t, 0.433, 0.511)); p.chest.x = p.hips.x
        p.head.x = 1.32 * p.hips.x
        p.head.y += wobble * fade(t, 0.439, 0.51)
        let stumble = wobble * fade(t, 0.418, 0.51)
        p.fl += V(8.5, 11.5, 12.5) * stumble
        p.bl += V(4, 8, -3) * stumble
        let brace = fade(t, 0.401, 0.48)
        p.fr += V(-8, 4.5 * bump(t, 0.437, 0.036), 12) * brace
        p.tailSide += 0.49 * wobble * C(t * 6 + 0.33)
        p.hook += 1.4 * wobble * C(t * 5 + 0.82)
        if t <= 0.51 { return p }
        var side = Posture.stand()
        side.hips = V(0, 1, -10.5); side.chest = V(0, 1, 18)
        side.head = V(0, 14, 33); side.look = V(0.16, 0.44, 0.12)
        side.offset.y = 7; side.roll = Double.pi / 2
        side.fl = V(21, -12, 28); side.fr = V(-20, -18, 33)
        side.bl = V(17, -13, -16); side.br = V(-17, -13, -13)
        let fall = Ease.limit((t - 0.51) / 0.06)
        p = Posture.mix(p, side, fall * fall)
        p.head.y += 4 * bump(t, 0.55, 0.02)
        p.hips.x += 5.5 * bump(t, 0.555, 0.019)
        p.chest.x += 5.5 * bump(t, 0.555, 0.019)
        p.fl.x += 4 * bump(t, 0.555, 0.019)
        p.fr.z += 5 * bump(t, 0.555, 0.019)
        if t > 0.57 {
            var flop = Posture.stand()
            let toes = S(t * 15), kick = C(t * 13.2)
            flop.offset.y = 9 + 4 * bump(t, 0.607, 0.037)
            flop.roll = 2.618 + 0.27 * bump(t, 0.61, 0.021)
            flop.hips = V(-10.39, 19, -7.5); flop.chest = V(-10.39, 19, 20)
            flop.head = V(-12.39, 28, 36); flop.look = V(-0.44, 1.08, 0.09)
            flop.fl = V(13.6, -19, 22 + 2.7 * toes); flop.fr = V(-34.4, -15, 22 - 3 * kick)
            flop.bl = V(15.6, -14, -13 - 3 * toes); flop.br = V(-28.4, -17.5 + kick, -13 + 2 * toes)
            flop.tail(0.44, 0, 0.35 * S(t * 10 - 0.16), -0.96)
            p = Posture.mix(side, flop, fade(t, 0.57, 0.61))
            if t > 0.82 {
                var crouched = Posture.stand()
                crouched.hips = V(4, 14, -16.5); crouched.chest = V(3.5, 19, 12)
                crouched.head = V(4, 38, 21); crouched.offset.y = 3.45; crouched.roll = 0.71
                crouched.look = V(0.05, 0.24, 0.12)
                crouched.fl = V(14, -5, 28); crouched.fr = V(-17, 5, 32)
                crouched.bl = V(15, -5, -17); crouched.br = V(-12, 4, -17)
                let knee = fade(t, 0.82, 0.88)
                p = Posture.mix(flop, crouched, knee)
                p.hips.y -= 3.2 * bump(t, 0.86, 0.023); p.chest.y -= 3.2 * bump(t, 0.86, 0.023)
                p = Posture.mix(p, idle(0), fade(t, 0.88, 0.96))
                p.roll = t < 0.88 ? p.roll : 0.71 * (1 - fade(t, 0.875, 0.931))
                p.look.z += 0.13 * bump(t, 0.92, 0.045)
            }
        }
        p.yaw = angle; p.dizzy = 1 - fade(t, 0.852, 0.887)
        p.stars = hold(t, 0.536, 0.58, 0.865, 0.896)
        p.phase = t * 5.25
        return p
    }

    static func wash(_ t: Double) -> Posture {
        var p = sit(t * 2.45, false)
        let active = hold(t, 0.035, 0.165, 0.86, 0.975)
        let u = Ease.fraction(Ease.limit((t - 0.145) / 0.71) * 2)
        let lick = hold(u, 0, 0.105, 0.16, 0.30)
        let side = hold(u, 0.15, 0.47, 0.55, 0.955)
        let high = hold(u, 0.235, 0.505, 0.555, 0.83)
        let reach = bump(u, 0.32, 0.166)
        let brush = bump(u, 0.545, 0.135)
        p.chest.y += 1.3 * active
        p.head += V(0.65 + 1.4 * high, -3.8 - 2.8 * lick - 1.35 * high, 1.4 + 0.8 * lick) * active
        p.look = V.mix(p.look, V(0.24 - 0.15 * side, 0.24 + 0.13 * lick - 0.11 * high, -0.11 - 0.21 * high), active)
        let az = 0.155 + 0.98 * side, el = -0.46 + 0.925 * high + 0.035 * lick
        let n = V(sin(az) * cos(el), sin(el), cos(az) * cos(el))
        let r = Posture.skullRadii
        let surface = V(r.x * n.x, r.y * n.y, r.z * n.z) * 1.075
        let normal = V(n.x / r.x, n.y / r.y, n.z / r.z).unit(V.Z)
        let face = Axes(x: V.X, y: V.Y, z: V.Z).turn(p.look.x, p.look.y, p.look.z)
        let aim = face.transform(surface + normal * (5.65 + 5.4 * reach - 0.26 * lick))
        let horizontal = p.scale.squareRoot()
        let wrist = p.headCenter + V(aim.x * horizontal, aim.y / p.scale - Posture.ankleHeight, aim.z * horizontal)
        p.fl = V.mix(p.fl, wrist, active) + V(3, 0, 6) * (4 * active * (1 - active))
        p.groom = active
        p.curlFL = (0.45 + 0.12 * lick - 0.11 * high) * active
        p.earL += (0.73 * brush - 0.13 * bump(u, 0.716, 0.112)) * active
        p.spreadL += 0.25 * brush * active
        p.mouth = 0.46 * lick * active
        p.happy = (0.84 * high + 0.34 * lick) * active
        p.open = 1 - (0.97 * high + 0.64 * lick) * active
        p.blush = 0.62 * active
        p.smile = 0.78 * active
        p.tiltTip = 0.48 * S(t * 2)
        return p
    }

    static func knead(_ t: Double) -> Posture {
        var p = Posture.stand()
        let active = hold(t, 0.012, 0.18, 0.82, 0.99)
        let step = 4 * Ease.limit((t - 0.035) / 0.93)
        let wave = S(step)
        let left = pow(max(0, wave), 1.65), right = pow(max(0, -wave), 1.65)
        let reachL = hold(step, 0.08, 0.42, 3.08, 3.42)
        let reachR = hold(step, 0.58, 0.92, 3.58, 3.92)
        let sway = wave * active, press = (1 - C(step * 2 - 0.18)) * 0.5 * active
        p.hips = V(0.85 * sway, 28.5 + 2.0 * active, -17)
        p.chest = V(-1.65 * sway, 29.5 - 4.75 * active - 1.3 * press, 13)
        p.head = V(-1.35 * sway, 53 - 5.2 * active - 1.6 * press, 22.8 - 3.1 * active)
        p.chestTilt = 0.13 * sway
        p.hipTilt = -0.055 * sway
        p.look = V(0.27 * active, 0.16 * active + 0.04 * press, 0.11 * sway)
        p.fl = V(10 + 1.15 * reachL + left, (6.4 + 2.2 * reachL) * left, 17 + 11.6 * reachL + 3.2 * left)
        p.fr = V(-10 - 1.15 * reachR - right, (6.4 + 2.2 * reachR) * right, 17 + 11.6 * reachR + 3.2 * right)
        p.curlFL = 0.50 * left; p.curlFR = 0.50 * right
        p.tail(0.94 + 0.25 * active, 0.15 * sway, 0.74, 0.36 * S(step * 0.5))
        p.ripple = 0.13; p.wave = Ease.tau * t * 1.5
        p.ears(0.14 * active, 0.13 * active)
        p.happy = 0.86 * active
        p.open = 1 - 0.86 * active
        p.blush = 0.76 * active
        p.smile = 0.90 * active
        p.tiltTip = 0.46 * C(step * 0.5)
        p.hearts = 0.50 * hold(t, 0.18, 0.30, 0.75, 0.90)
        p.phase = t * 2
        return p
    }

    static func pounce(_ t: Double, _ height: Double) -> Posture {
        var p = Posture.stand()
        let coil = hold(t, 0, 0.13, 0.20, 0.30)
        let push = bump(t, 0.29, 0.085)
        let u = Ease.limit((t - 0.26) / 0.52)
        let airArc = 4 * u * (1 - u)
        let loft = pow(max(0, airArc), 0.92)
        let air = hold(t, 0.24, 0.34, 0.72, 0.82)
        let ascend = Ease.ramp(u, 0.62, 0) * air
        let dive = Ease.ramp(u, 0.52, 1) * air
        let frontTouch = bump(t, 0.79, 0.075)
        let land = bump(t, 0.84, 0.085)
        let rebound = bump(t, 0.94, 0.055)
        let wiggle = coil * S(t * 13)
        p.offset.y = height * loft
        p.pitch = -0.19 * push * (1 - ascend) - 0.21 * ascend + 0.16 * dive + 0.055 * frontTouch
        p.pivot = 18
        p.hips = V(1.6 * wiggle,
                   28 + 4.6 * coil - 1.5 * push - 2.0 * loft - 4.2 * land,
                   -16.5 - 3.0 * coil - 2.5 * push - 5.2 * loft - 1.2 * land)
        p.chest = V(-0.6 * wiggle,
                    29.5 - 10.5 * coil + 2.8 * push + 0.8 * loft - 5.7 * frontTouch - 4.8 * land,
                    14 - 1.6 * coil + 2.8 * push + 5.2 * loft + 1.8 * frontTouch)
        p.head = V(-0.6 * wiggle,
                   53 - 16.2 * coil + 1.5 * push - 5.5 * loft - 7.5 * frontTouch - 6.5 * land,
                   23 + 2.2 * coil + 4.5 * push + 8.2 * loft + 2.0 * frontTouch)
        p.hipTilt = 0.13 * wiggle
        p.look = V(0, 0.16 * coil - 0.16 * push - 0.12 * ascend + 0.22 * dive + 0.14 * land, 0.06 * wiggle)
        let fLift = 8 * push * (1 - ascend) + 10 * ascend - 2.5 * dive
        let fReach = 10.4 * coil + 10 * push + 19 * loft + 7.0 * frontTouch + 3.5 * land
        p.fl = V(10 + 1.7 * coil - 1.5 * loft, max(0, fLift), 17 + fReach)
        p.fr = V(-p.fl.x, p.fl.y, p.fl.z)
        p.curlFL = 0.12 * coil + 0.28 * push + 0.25 * ascend + 0.12 * dive
        p.curlFR = p.curlFL
        let bAir = hold(t, 0.30, 0.40, 0.75, 0.85)
        let bBack = -2.2 * coil - 8.5 * push - 19 * ascend - 13 * loft + 17 * dive
        let bLift = max(0, 4.5 * bAir * (1 - 0.65 * dive))
        p.bl = V(10.2 - 0.6 * loft, bLift, -17 + bBack)
        p.br = V(-10.2 + 0.6 * loft, bLift, -17 + bBack)
        p.curlBL = 0.24 * bAir; p.curlBR = 0.24 * bAir
        let tailPitch = L(0.92 - 0.66 * coil, 0.24 + 0.22 * dive, air)
        let tailSide = 0.28 * wiggle * (1 - air)
        let tailCurl = L(0.80 - 0.44 * coil, 0.20 + 0.26 * loft, air)
        let tailHook = L(0.46 * S(t * 6), 0.16 * S(u * 1.5), air)
        p.tail(tailPitch, tailSide, tailCurl, tailHook)
        p.ripple = 0.24 * air
        p.wave = -Ease.tau * u
        p.tiltTip = 0.58 * coil * S(t * 11) * (1 - air)
        p.ears(0.38 * coil + 0.24 * push + 0.22 * ascend + 0.10 * dive + 0.22 * land, 0.26 * coil + 0.16 * air + 0.12 * land)
        p.scale = 1 - 0.08 * coil + 0.04 * push + 0.10 * loft - 0.085 * land + 0.03 * rebound
        p.spark = Ease.limit(coil * 0.85 + air * 0.95 + land * 0.45)
        p.blush = 0.42 * coil + 0.46 * air + 0.30 * land
        p.smile = 0.62
        if t >= 0.76 && t < 0.88 {
            let puff = pow(Ease.limit(1 - (t - 0.76) / 0.12), 1.4) * 0.50
            p.slapL = puff; p.slapR = puff
        }
        return p
    }

    static func earScratch(_ t: Double) -> Posture {
        var p = sit(t * 2.4, false)
        let lean = hold(t, 0.04, 0.16, 0.66, 0.78)
        let scratch = hold(t, 0.16, 0.24, 0.62, 0.70)
        let thump = sin((t - 0.18) * Ease.tau * 7.5)
        let kick = max(0, thump) * scratch
        let shake = hold(t, 0.79, 0.83, 0.91, 0.96) * S((t - 0.79) * 18)
        p.hips += V(-1.8 * lean, 1.5 * lean, 1.5 * lean)
        p.chest += V(-2.2 * lean + 0.6 * kick, -4.2 * lean - 0.8 * kick, 2.2 * lean)
        p.head += V(8.5 * lean + 0.9 * kick, -12.5 * lean - 1.2 * kick, 3.2 * lean)
        p.hipTilt = -0.22 * lean
        p.chestTilt = -0.18 * lean + 0.06 * kick
        p.look = V(-0.32 * lean + 0.28 * shake, 0.34 * lean + 0.06 * kick, 0.48 * lean + 0.06 * kick + 0.36 * shake)
        p.fl = V(6.5, 0, 17.5)
        p.fr = V(-10.5, 0, 16.5)
        let restBL = p.bl
        let scratchBL = V(17.5 + 1.8 * kick, 25.5 + 8.5 * kick, 5.5 + 4.8 * kick)
        p.bl = V.mix(restBL, scratchBL, lean)
        p.curlBL = (0.32 + 0.52 * kick) * lean
        p.earL += (0.88 * lean + 0.18 * kick + shake * 0.38)
        p.earR += (0.14 * lean - shake * 0.38)
        p.spreadL += 0.28 * lean + abs(shake) * 0.34
        p.spreadR += abs(shake) * 0.34
        p.tail(0.78 - 0.12 * lean, -0.45 * lean, 0.75, 0.48 * S(t * 8))
        p.tiltTip = 0.55 * lean * S(t * 12)
        p.happy = 0.82 * lean
        p.open = 1 - 0.85 * lean
        p.blush = 0.62 * lean
        p.smile = 0.78
        return p
    }

    static func peekBug(_ t: Double) -> Posture {
        var p = sit(t * 2.6, false)
        let track = hold(t, 0.03, 0.12, 0.78, 0.90)
        let rear = hold(t, 0.30, 0.40, 0.66, 0.78)
        let bat1 = bump(t, 0.45, 0.075)
        let bat2 = bump(t, 0.59, 0.075)
        let sweep = S((t - 0.05) * 1.25)
        p.hips.y += 1.2 * rear
        p.chest += V(1.6 * sweep * track, 6.8 * rear, -1.8 * rear)
        p.head += V(2.4 * sweep * track, 7.2 * rear + 1.5 * track, -2.2 * rear)
        p.chestTilt = 0.14 * sweep * track
        p.look = V(0.38 * sweep * track, -0.38 * track - 0.14 * rear, 0.20 * sweep * track)
        p.gazeX = 0.55 * sweep * track
        p.gazeY = -0.78 * track
        let idleL = p.fl, idleR = p.fr
        let upL = V(12 + 3 * bat1, 34 + 15 * bat1, 22 + 6 * bat1)
        let upR = V(-12 - 3 * bat2, 34 + 15 * bat2, 22 + 6 * bat2)
        p.fl = V.mix(idleL, upL, Ease.limit(rear * 0.75 + bat1))
        p.fr = V.mix(idleR, upR, Ease.limit(rear * 0.75 + bat2))
        p.curlFL = (0.28 + 0.55 * bat1) * Ease.limit(rear + bat1)
        p.curlFR = (0.28 + 0.55 * bat2) * Ease.limit(rear + bat2)
        let blinkEnd = bump(t, 0.85, 0.032) + bump(t, 0.93, 0.032)
        p.open = Ease.limit(1 - 0.92 * blinkEnd)
        p.ears(0.26 * track + 0.12 * rear, 0.24 * track)
        p.tail(0.75 + 0.25 * track, 0.35 * sweep * track, 0.72, 0.45 * S(t * 7))
        p.tiltTip = 0.58 * track * S(t * 10)
        p.spark = Ease.limit(0.95 * track)
        p.blush = 0.52 * track + 0.35 * rear
        p.smile = 0.72
        p.pupil = 0.95 * track
        return p
    }

    static func pet(_ time: Double, _ lean: Double, _ sitting: Bool) -> Posture {
        var p = sitting ? sit(time * 0.85, false) : idle(time * 0.85)
        let sway = S(time * 0.55)
        let purrV = S(time * 4.2)
        let tilt = Ease.bound(lean, -1, 1)
        if sitting {
            p.chest += V(1.6 * tilt, 2.0 + 0.55 * purrV, 1.5)
            p.head += V(3.8 * tilt + 1.0 * sway, 2.6 + 0.45 * purrV, 2.2)
            p.chestTilt = 0.14 * tilt
            p.look = V(-0.18 * tilt, -0.24 + 0.04 * purrV, 0.28 * tilt + 0.08 * sway)
            p.tail(0.42, 2.15 + 0.16 * sway, 0.48, -1.65 + 0.38 * S(time * 0.9))
        } else {
            p.hips += V(-1.0 * tilt, 1.8 + 0.45 * purrV, 1.2)
            p.chest += V(1.8 * tilt, 3.2 + 0.65 * purrV, 0.6)
            p.head += V(3.6 * tilt + 1.0 * sway, 3.0 + 0.50 * purrV, 1.6)
            p.chestTilt = 0.15 * tilt
            p.hipTilt = -0.08 * tilt
            p.look = V(-0.20 * tilt, -0.26 + 0.04 * purrV, 0.30 * tilt + 0.08 * sway)
            p.tail(1.24, 0.22 * sway, 0.58, 0.44 * S(time * 1.1))
        }
        p.ears(0.24 + 0.04 * purrV, 0.28)
        p.tiltTip = 0.46 * S(time * 1.3)
        p.scale = 1 + 0.024 * purrV
        p.happy = 0.94
        p.open = 0.08
        p.blush = 0.86
        p.smile = 0.96
        p.hearts = 0.84
        p.phase = time * 1.15
        return p
    }

    static func startle(_ t: Double) -> Posture {
        var p = Posture.stand()
        let pop = hold(t, 0, 0.12, 0.30, 0.52)
        let hop = lift(Ease.limit((t - 0.05) / 0.34))
        let land = bump(t, 0.44, 0.09)
        p.offset.y = 17 * hop
        p.hips = V(0, 28 + 6.8 * pop - 3.5 * land, -16.5 + 4.6 * pop)
        p.chest = V(0, 29.5 + 4.8 * pop - 4.8 * land, 14 - 3.8 * pop)
        p.head = V(0, 53 - 3.5 * pop - 5.2 * land, 23 + 2.8 * pop)
        p.look = V(0, 0.14 * pop, 0.06 * S(t * 9) * pop)
        p.fl = V(11.5, 6 * hop, 16.5 + 3 * pop)
        p.fr = V(-11.5, 6 * hop, 16.5 + 3 * pop)
        p.bl = V(12.2, 5 * hop, -15.5 - 2 * pop)
        p.br = V(-12.2, 5 * hop, -15.5 - 2 * pop)
        p.curlFL = 0.35 * hop; p.curlFR = 0.35 * hop; p.curlBL = 0.35 * hop; p.curlBR = 0.35 * hop
        p.ears(0.55 * pop + 0.18 * land, 0.52 * pop + 0.14 * land)
        p.tail(1.48 * pop + 0.87 * (1 - pop), 0, 1.25 * pop + 0.83 * (1 - pop), -0.25 * pop)
        p.scale = 1 + 0.06 * hop - 0.08 * land
        p.open = 1.08
        p.pupil = Ease.limit(pop * 1.1)
        p.spark = Ease.limit(pop)
        p.blush = 0.25 * pop
        return p
    }
}
