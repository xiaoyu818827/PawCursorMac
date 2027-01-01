import Foundation

// 与桌面无关的输入（移植自原版 Kitten.cs）。x/y 为相对虚拟桌面的像素。
struct FrameInput {
    var time = 0.0, dt = 0.0, x = 0.0, y = 0.0, width = 0.0, height = 0.0, unit = 0.0
    var press = 0, scroll = 0, volume = 0, toy = 0
    var grab = false, busy = false, reset = false, fastRest = false, toyReaction = false
    var demo = ""
}

enum CursorToy {
    static let defaultToy = 0, laser = 1, fish = 2, yarn = 3, feather = 4, mouse = 5
}

final class Kitten {
    let path = Pursuit()
    let feet = Footwork()
    let shakes = ShakeDetector()

    func rnd() -> Double { Double.random(in: 0..<1) }

    var pose = Posture()
    var state = "idle"
    var hit = 0
    var voice = false, ball = false
    var x = 0.0, y = 0.0

    var body = Posture(), previous = Posture()
    var restAnchor = V(), centerOfPlay = V(), jumpFrom = V(), jumpTo = V(), jumpSlideVel = V()
    var rest = 0.0, age = 0.0, blend = 0.0, stride = 0.0, fast = 0.0, slow = 0.0, look = 0.0, blink = 0.0, pause = 0.0, lookX = 0.0, lookY = 0.0
    var busyAge = 0.0, hold = 0.0, heldTime = 0.0, releaseTime = 0.0, quietWheel = 0.0, rollSpeed = 0.0, rollPhase = 0.0, scrollEnergy = 0.0, step = 0.0
    var swatTime = 0.0, tapDelay = 0.0, calling = -1.0, queued = 0.0, volume = 0.0, stillTime = 0.0
    var earSpring = 0.0, earVel = 0.0, prevSpeed = 0.0, peakCursorSpeed = 0.0, gaitMix = 0.0
    var jumpDuration = 0.58, jumpHeight = 44.0, jumpYaw = 0.0, pounceCooldown = 0.0
    var runApproachTime = 0.0, idleQuirkCooldown = 0.0, idleQuirkAt = 0.0
    var petCharge = 0.0, petPhase = 0.0, petLean = 0.0, startleCooldown = 0.0, sleepPeek = 0.0, energy = 0.85, pupilSmooth = 0.0
    var blinkTimer = 0.0, nextBlink = 2.6, blinkDur = 0.18, earTwitchTimer = 0.0, earTwitchNext = 3.8
    var paw = 0, pending = 0, wheelSign = 0, blinkKind = 0, earTwitchSide = 1, activeToy = 0
    var lastPaw = 0, afterNext = 0
    var tempo = 1.0
    var lastStrike = Posture(), strokeFrom = Posture()
    var action = "idle", manual = "", nextDemo = ""
    var nextDemoPaw = 0
    var demoAt = 0.0
    var duration = 0.0
    var initialized = false, standing = false, fastWake = false, pouncePreview = false, jumpLaunched = false, quickRest = false, petWasSitting = false
    var approachActive = false, approachWillPounce = false, idleQuirkTried = false, idleQuirkPlaying = false, restRight = false

    func reset(_ point: V, _ pixels: V, _ time: Double) {
        path.reset(point)
        restRight = false
        restAnchor = point
        shakes.clear(pixels, time)
        feet.reset()
        action = "idle"; state = "idle"
        manual = ""; nextDemo = ""
        nextDemoPaw = 0; demoAt = 0
        rest = 0; age = 0; stride = 0; fast = 0; slow = 0; look = 0; blink = 0; pause = 0; lookX = 0; lookY = 0
        busyAge = 0; hold = 0; heldTime = 0; releaseTime = 0; quietWheel = 0; rollSpeed = 0; rollPhase = 0; scrollEnergy = 0; step = 0
        swatTime = 0; tapDelay = 0; queued = 0; volume = 0; duration = 0; stillTime = 0; calling = -1
        earSpring = 0; earVel = 0; prevSpeed = 0; peakCursorSpeed = 0; gaitMix = 0
        jumpFrom = point; jumpTo = point; jumpSlideVel = V(); jumpDuration = 0.58; jumpHeight = 44; jumpYaw = path.yaw; pounceCooldown = 0
        runApproachTime = 0; idleQuirkCooldown = 6; idleQuirkAt = 0
        petCharge = 0; petPhase = 0; petLean = 0; startleCooldown = 0; sleepPeek = 0; pupilSmooth = 0; energy = 0.85
        blinkTimer = 0; nextBlink = 2.6; blinkDur = 0.18; blinkKind = 0
        earTwitchTimer = 0; earTwitchNext = 3.8; earTwitchSide = 1
        paw = 0; pending = 0; lastPaw = 0; afterNext = 0
        tempo = 1
        blend = 1
        standing = false; fastWake = false; pouncePreview = false; jumpLaunched = false; petWasSitting = false
        approachActive = false; approachWillPounce = false; idleQuirkTried = false; idleQuirkPlaying = false
        ball = false; voice = false
        previous = Moves.idle(0); pose = previous; body = previous
        initialized = true
    }

    static func orientedRest(_ name: String) -> Bool {
        name == "sit" || name == "loading" || name == "lieDown" || name == "sleep" ||
            name == "wash" || name == "knead" || name == "earScratch" || name == "peekBug" ||
            name == "wake" || name == "pet"
    }

    func change(_ next: String, _ seconds: Double, _ replay: Bool = false) {
        if action == next && !replay { return }
        if Kitten.orientedRest(next) && !Kitten.orientedRest(action) { restRight = path.yaw > 0.06 }
        let gaitShift = (action == "walk" && next == "run") || (action == "run" && next == "walk")
        if gaitShift {
            action = next
            return
        }
        previous = body
        action = next; age = 0
        blend = max(seconds, 0.25 * abs(previous.groom))
        if next == "walk" || next == "run" {
            stride = feet.alignStride(next == "run", body)
            gaitMix = next == "run" ? 1 : 0
        }
        if next == "roll" { rollPhase = 0; rollSpeed = 0; quietWheel = 0; scrollEnergy = 0 }
        if next == "wake" || next == "roll" || next == "purr360" || next == "spinFall" || next == "pounce" || next == "earScratch" || next == "peekBug" || next == "startle" {
            feet.reset()
        }
    }

    static func pawKey(_ name: String) -> Int {
        name == "pawLeft" ? 1 : name == "pawRight" ? 2 : name == "pawBoth" ? 3 : 0
    }

    func startPounce(_ targetPoint: V, _ preview: Bool) {
        pouncePreview = preview
        jumpLaunched = false
        jumpFrom = path.center
        let cv = path.chaseVelocity
        let cvLen = cv.length
        jumpSlideVel = preview || cvLen < 1 ? V() : cv * (min(240, cvLen * 0.45) / cvLen)
        if preview {
            jumpYaw = path.yaw
            jumpTo = path.center
            jumpDuration = 0.66
            jumpHeight = 44
        } else {
            let delta = targetPoint - path.center
            jumpYaw = atan2(delta.x, delta.z)
            var goal = targetPoint - Pursuit.forward(jumpYaw) * Pursuit.radius
            let spanVec = goal - jumpFrom
            let vis = Pursuit.visible(spanVec)
            if vis > 380 { goal = jumpFrom + spanVec * (380 / vis) }
            jumpTo = goal
            let span = Pursuit.visible(jumpTo - jumpFrom)
            jumpDuration = Ease.bound(0.54 + span * 0.00028, 0.56, 0.66)
            jumpHeight = Ease.bound(38 + span * 0.036, 38, 52)
        }
        path.pivoting = false
        change("pounce", preview ? 0.15 : 0.08)
        age = 0
    }

    func prepareDemo(_ f: inout FrameInput) {
        if !f.demo.isEmpty {
            nextDemo = ""; nextDemoPaw = 0
            idleQuirkPlaying = false; petCharge = 0
            if Kitten.pawKey(f.demo) == 0 {
                paw = 0; pending = 0; hit = 0; lastPaw = 0; afterNext = 0
                calling = -1; queued = 0
            }
            if action == "roll" || action == "wake" || action == "pounce" || action == "purr360" ||
                action == "spinFall" || action == "startle" || action == "pet" || action == "knead" || body.groom != 0 ||
                ((action == "sleep" || action == "lieDown") && f.demo != "wake") {
                nextDemo = f.demo; f.demo = ""
                manual = ""; path.pivoting = false; pause = 0; rest = 0; standing = false
                pouncePreview = false; jumpLaunched = false
                change("idle", 0.19, true)
                demoAt = f.time + blend
            }
        } else if f.press != 0 || f.scroll != 0 || f.grab || f.volume != 0 {
            nextDemo = ""; nextDemoPaw = 0
        } else if !nextDemo.isEmpty && f.time >= demoAt {
            f.demo = nextDemo; nextDemo = ""
        }
        if f.demo == "swats3" { nextDemoPaw = 1; demoAt = f.time }
        if nextDemoPaw != 0 && f.time >= demoAt {
            f.demo = nextDemoPaw == 1 ? "pawLeft" : nextDemoPaw == 2 ? "pawRight" : "pawBoth"
            nextDemoPaw = nextDemoPaw == 3 ? 0 : nextDemoPaw + 1
            demoAt = f.time + 0.46
        }
    }

    func demo(_ f: inout FrameInput, _ point: V) {
        let name = f.demo
        if name.isEmpty { return }
        manual = ""
        let hand = Kitten.pawKey(name)
        if hand != 0 { f.press = hand; return }
        if name == "meow" { f.volume = 1; return }
        if name == "roll" { f.scroll = 120; return }
        if name == "pounce" {
            manual = "pounce"
            duration = 0.66
            startPounce(point, true)
            return
        }
        if name == "purr360" || name == "spinFall" {
            centerOfPlay = point
            change(name, 0.19, true)
            age = 0
            path.pivoting = false
            return
        }
        manual = name
        duration = name == "wake" ? 2.8 : name == "wash" ? 2.45 : name == "knead" ? 2.65 :
            name == "earScratch" ? 2.35 : name == "peekBug" ? 2.75 : name == "startle" ? 0.58 :
            name == "lieDown" ? 2.1 : name == "sleep" ? 4.3 : name == "stretch" ? 2.4 : 3
        fastWake = false
        change(name == "stretch" ? "idle" : name, name == "sit" ? 0.34 : name == "wake" ? 0.32 : 0.18, true)
        age = 0
    }

    func trackGait(_ dt: Double) {
        let run = action == "run", walking = action == "walk"
        let speed = path.curb
        let targetMix = Ease.ramp(speed, 130, 265)
        gaitMix = Ease.mix(gaitMix, targetMix, Ease.follow(targetMix > gaitMix ? 10 : 9, dt))
        slow = speed < 9 ? slow + dt : 0
        if gaitMix > 0.40 { change("run", 0) }
        else if (run && gaitMix < 0.22) || (!run && !walking && speed > 18) || path.pivoting { change("walk", 0.16) }
        else if !run && (!walking || slow > 0.06) { change("idle", 0.20) }
    }

    func gait(_ dt: Double, _ run: Bool) -> Posture {
        let isDemo = manual == "walk" || manual == "run"
        let g = isDemo ? (run ? 1 : 0) : gaitMix
        let length = Ease.mix(40, 100, g)
        let target = length * Ease.mix(2.4, 2.9, g)
        let stretch = isDemo ? 1 : Ease.bound(path.speed / target, 1, Ease.mix(1.22, 1.32, g) + 0.42 * pow(sin(path.yaw), 4))
        let v = path.travel.dot(Pursuit.forward(path.yaw))
        let rate = isDemo ? target / length : v / (length * stretch)
        let minRate = Ease.mix(-3.5, 1.6, Ease.ramp(g, 0.35, 0.85))
        let maxRate = Ease.mix(3.6, 4.6, g)
        let r = Ease.bound(rate, minRate, maxRate)
        stride = Ease.fraction(stride + dt * r)
        return Moves.locomotion(g, stride, length * stretch)
    }

    func tap(_ button: Int, _ dt: Double) {
        hit = 0
        tapDelay += dt
        if button != 0 {
            if paw == 0 {
                paw = button; swatTime = 0; tempo = 1
            } else if tapDelay < 0.039 && swatTime < 0.20 && paw != button && (button | paw) == 3 {
                paw = 3
            } else {
                if pending == 0 { pending = button } else { afterNext = button }
                tempo = Ease.bound(0.34 / max(0.08, tapDelay), 1.45, 3.6)
            }
            tapDelay = 0
        }
        if paw == 0 { return }
        if pending != 0 && swatTime >= 0.54 {
            lastPaw = paw; strokeFrom = lastStrike
            paw = pending; pending = afterNext; afterNext = 0; swatTime = 0
        }
        let old = swatTime
        let rate = pending != 0 ? tempo : swatTime < 0.4 ? min(tempo, 2.45) : 1
        swatTime += dt / (paw == 3 ? 0.52 : 0.42) * (swatTime >= 0.4 ? 1.25 : 1) * rate
        if old < 0.4 && swatTime >= 0.4 { hit = paw }
        if swatTime >= 1 && pending == 0 && hit == 0 {
            paw = 0; lastPaw = 0; swatTime = 0
        }
    }

    func strike(_ p: inout Posture, _ point: V, _ weight: Double) {
        let prior = p
        let t = hit != 0 ? 0.4 : swatTime
        Moves.swat(&p, paw, t, path.yaw, weight)
        if lastPaw != 0 {
            let quick = Ease.ramp(tempo, 1.45, 3.3) * Ease.ramp(t, 0.96, 0.52)
            if quick > 0 {
                p.head = V.mix(p.head, prior.head - V.Y * 7, 0.62 * quick)
                p.chest = V.mix(p.chest, prior.chest - V.Y * 4, 0.58 * quick)
                p.hips = V.mix(p.hips, prior.hips - V.Y * 3, 0.54 * quick)
                p.look.z = Ease.mix(p.look.z, prior.look.z, 0.5 * quick)
                p.scale = Ease.mix(p.scale, prior.scale, quick * 0.7)
                p.fl.y *= 1 - 0.24 * quick
                p.fr.y *= 1 - 0.24 * quick
            }
        }
        let forward = Pursuit.forward(path.yaw)
        let side = Pursuit.right(path.yaw)
        let scale = p.scale.squareRoot()
        let contact = forward * 41.8 + side * (paw == 3 ? 0 : paw == 1 ? 5 : -5)
        let delta = point - path.center - contact / scale
        let gap = delta.length
        if gap > 8 {
            let amount = min(gap - 8, 32) * Ease.window(t, 0.075, 0.40, 0.51, 0.96)
            p.offset += delta * (amount / gap)
            let reach = Ease.ramp(amount, 0, 26)
            p.chest.z += reach * 4
            p.head.z += reach * 3.4
            p.hips.y -= reach * 2
            p.tailRise += reach * 0.14
        }
        var offset = (point - path.center - p.offset) * scale - contact
        offset *= min(1, 10 / max(0.1, offset.length)) * Ease.window(t, 0.22, 0.40, 0.55, 0.83)
        let correction = V(offset.dot(side), 0, offset.dot(forward))
        if paw != 2 { p.fl += correction }
        if paw != 1 { p.fr += correction }
        if lastPaw != 0 && t < 0.23 {
            p = Posture.mix(strokeFrom, p, Ease.ramp(t, 0, 0.23))
        }
        lastStrike = p
    }

    func aim(_ p: inout Posture, _ dt: Double, _ weight: Double) {
        let aimV = path.cursor + path.velocity * 0.12 - path.center
        let yaw = Ease.delta(atan2(aimV.x, aimV.z) - path.yaw)
        let ray = path.cursor - path.center
        let watch = (action == "sit" || action == "idle") && !path.pivoting ?
            Ease.ramp(Pursuit.visible(ray), 88, 52) * Ease.ramp(path.speed, 85, 12) : 0
        let front = Ease.bound(-path.yaw, -1.12, 1.12)
        let nearTurn = Ease.bound(front * 0.74 + ray.x * 0.016 - p.look.x, -0.85, 0.85)
        let above = Ease.ramp(ray.z * Axes.below, 4, -42)
        let gaze = Ease.mix(Ease.bound(yaw, -0.78, 0.78), nearTurn, watch * above)
        let nod = watch * Ease.bound((ray.z * Axes.below - 10) * 0.0055, -0.34, 0.16)
        let attention = Ease.follow(12, dt)
        look = Ease.mix(look, gaze, attention)
        let targetX = Ease.mix((gaze - look) * 2.1 + 0.35 * look, ray.x * 0.023, watch)
        lookX = Ease.mix(lookX, Ease.bound(targetX, -1, 1), Ease.follow(26, dt))
        let targetY = Ease.mix((aimV.length - 42) * 0.013, -0.46 + 1.3 * above, watch)
        lookY = Ease.mix(lookY, Ease.bound(targetY, -0.8, 0.85), Ease.follow(23, dt))
        p.look.x = Ease.bound(p.look.x + look * weight, -1.05, 1.05)
        p.look.y += nod * weight
        p.gazeX += lookX * weight; p.gazeY += lookY * weight
    }

    func overlayVoice(_ key: Int, _ dt: Double) {
        voice = false
        if key != 0 { queued = Double(key) }
        if queued != 0 && action != "spinFall" && action != "purr360" && action != "roll" && action != "wake" {
            volume = queued == -2 ? 0.2 : queued < 0 ? 0.57 : 1
            calling = 0; voice = true; queued = 0
            if cos(path.yaw) < 0.15 && path.screenSpeed < 30 {
                path.pivot(path.yaw >= 0 ? 0.78 : -0.78, 330 / Pursuit.radius)
            }
        }
        if calling >= 0 {
            calling += dt
            if calling > 1.1 { calling = -1 }
        }
    }

    static func plane(_ raw: V, _ unit: Double) -> V {
        V(raw.x / unit, 0, raw.z / (unit * Axes.below))
    }

    func direct(_ f: inout FrameInput, _ pixels: V, _ point: V, _ dt: Double) {
        let unit = f.unit > 0 ? f.unit : 1
        let curCatX = path.center.x * unit
        let curCatY = path.center.z * unit * Axes.below
        let hoverX = (pixels.x - curCatX) / unit
        let hoverY = (pixels.z - (curCatY - 24 * unit)) / unit
        let hoverDist = (hoverX * hoverX + hoverY * hoverY).squareRoot()
        let view = Axes.camera.turn(pose.yaw, pose.pitch, pose.roll)
        let furPt = view.transform(V.mix(pose.chest, pose.head, 0.85)) + Axes.camera.transform(pose.offset)
        let dx = hoverX - furPt.x, dy = hoverY - 24 - furPt.y
        let headGap = dx * dx / (26 * 26) + dy * dy / (25 * 25)
        let backGap = hoverX * hoverX / (35 * 35) + (hoverY + 7) * (hoverY + 7) / (19 * 19)
        let touch = min(headGap, backGap)
        let inPetZone = touch <= 1, inPetExit = touch <= 1.92
        let visibleGap = Pursuit.visible(point - path.center)
        let restMove = Pursuit.visible(point - restAnchor)
        let eventNow = f.grab || f.press != 0 || f.scroll != 0 || f.volume != 0
        let restingSleep = action == "sleep" || action == "lieDown"
        let atRest = action == "idle" || action == "sit" || restingSleep || action == "pet"
        let inDeadzone = !f.fastRest && !eventNow && !idleQuirkPlaying && atRest && (
            (inPetZone && path.screenSpeed < 560) ||
            (hoverY < 26 && hoverY > -49 && abs(hoverX) < 40 && path.screenSpeed < 420) ||
            (visibleGap < path.restRadius + 16 && restMove < 15 && path.screenSpeed < 180))
        let sitWatch = !f.fastRest && (action == "sit" || action == "loading") && !eventNow && !idleQuirkPlaying && visibleGap < 96
        let moved = f.fastRest ? restMove > 2.5 : (restingSleep ? (!inPetZone && restMove > 34) : (!sitWatch && !inDeadzone && restMove > 2.5))
        if !f.fastRest && restingSleep && !eventNow && restMove > 2.5 && restMove <= 34 && path.screenSpeed > 12 {
            sleepPeek = 1
        }
        sleepPeek = max(0, sleepPeek - dt * 1.15)
        startleCooldown = max(0, startleCooldown - dt)
        if moved || eventNow {
            restAnchor = point
            if action != "roll" { path.pivoting = false }
            if action != "pounce" && action != "startle" { manual = "" }
            if idleQuirkPlaying {
                idleQuirkPlaying = false
                change("idle", 0.15)
            }
            if restingSleep && f.scroll == 0 {
                fastWake = true
                shakes.clear(pixels, f.time)
                change("wake", 0.3)
            }
        }
        pounceCooldown = max(0, pounceCooldown - dt)
        idleQuirkCooldown = max(0, idleQuirkCooldown - dt)
        peakCursorSpeed = max(path.screenSpeed, peakCursorSpeed * exp(-dt * 4.5))
        busyAge = f.busy ? busyAge + dt : 0
        demo(&f, point)
        if manual != "" && age >= duration {
            if manual == "sleep" { fastWake = false; change("wake", 0.15) }
            manual = ""
            if idleQuirkPlaying {
                idleQuirkPlaying = false
                change("sit", 0.24)
            }
        }
        var pouncing = action == "pounce"
        var startling = action == "startle"
        var playing = action == "spinFall" || action == "purr360"
        let canPet = !f.fastRest && (atRest || idleQuirkPlaying) && !eventNow && paw == 0 &&
            calling < 0 && shakes.count < 2 && (manual == "" || idleQuirkPlaying)
        let stroking = canPet && (action == "pet" ? inPetExit : inPetZone) && path.screenSpeed >= 12 && path.screenSpeed <= (action == "pet" ? 560 : 480)
        if stroking {
            petCharge = min(1.5, petCharge + dt * 3.4)
            let sideLocal = (point - path.center).dot(Pursuit.right(path.yaw)) / 22.0
            petLean = Ease.mix(petLean, Ease.bound(sideLocal, -1, 1), Ease.follow(8, dt))
        } else {
            let decay = (action == "pet" && canPet && inPetExit) ? 0.75 : 2.8
            petCharge = max(0, petCharge - dt * decay)
        }
        if action != "pet" && petCharge >= 0.65 && canPet {
            petWasSitting = action == "sit" || action == "lieDown" || action == "sleep"
            idleQuirkPlaying = false
            manual = ""
            petPhase = 0
            path.pivoting = false
            change("pet", 0.20)
        }
        if action == "pet" {
            petPhase += dt
            if petCharge <= 0.10 || !canPet { change(petWasSitting ? "sit" : "idle", 0.26) }
        }
        let petting = action == "pet"
        if !f.fastRest && !playing && !pouncing && !petting && !startling && startleCooldown <= 0 && !eventNow &&
            (action == "idle" || action == "sit" || action == "lieDown" || (action == "walk" && age < 0.20)) &&
            hoverDist < 32 && path.screenSpeed > 1850 && manual == "" && shakes.count < 2 {
            startleCooldown = 12.0
            petCharge = 0
            path.pivoting = false
            change("startle", 0.05)
            age = 0
            startling = true
        }
        if startling && age >= 0.58 {
            change("idle", 0.18)
            startling = false
        }
        if playing || pouncing || petting || stroking || startling || f.scroll != 0 || f.grab || manual != "" {
            shakes.clear(pixels, f.time, 0.16)
        }
        let shake = shakes.push(pixels, f.time)
        if shake > 0 && !playing && !pouncing && !petting && !startling {
            change(shake == 2 ? "spinFall" : "purr360", 0.14)
            centerOfPlay = Kitten.plane(shakes.middle, f.unit)
            path.pivoting = false
            playing = true
        }
        if (action == "spinFall" && age >= 3.6) || (action == "purr360" &&
            (age >= 2.6 || Pursuit.visible(point - centerOfPlay) > 175 || f.press != 0 || f.grab)) {
            change("idle", 0.18)
            playing = false
            releaseTime = 0.25
        }
        if pouncing {
            let u = Ease.limit(age / max(0.1, jumpDuration))
            if !pouncePreview {
                if u < 0.26 {
                    let slideDecay = 1 - u / 0.26
                    path.center += jumpSlideVel * (slideDecay * dt)
                    let delta = point - path.center
                    if delta.squared > 4 { jumpYaw = atan2(delta.x, delta.z) }
                } else if u <= 0.78 {
                    if !jumpLaunched {
                        jumpLaunched = true
                        jumpFrom = path.center
                        let delta = point - jumpFrom
                        if delta.squared > 4 { jumpYaw = atan2(delta.x, delta.z) }
                        var goal = point - Pursuit.forward(jumpYaw) * Pursuit.radius
                        let spanVec = goal - jumpFrom
                        let vis = Pursuit.visible(spanVec)
                        if vis > 380 { goal = jumpFrom + spanVec * (380 / vis) }
                        jumpTo = goal
                    } else if u < 0.52 {
                        let delta = point - jumpFrom
                        let liveYaw = delta.squared > 4 ? atan2(delta.x, delta.z) : jumpYaw
                        var liveGoal = point - Pursuit.forward(liveYaw) * Pursuit.radius
                        let spanVec = liveGoal - jumpFrom
                        let vis = Pursuit.visible(spanVec)
                        if vis > 380 { liveGoal = jumpFrom + spanVec * (380 / vis) }
                        jumpTo = V.mix(jumpTo, liveGoal, Ease.follow(2.2, dt))
                        let dir = jumpTo - jumpFrom
                        if dir.squared > 4 { jumpYaw = atan2(dir.x, dir.z) }
                    }
                    let s = Ease.limit((u - 0.26) / 0.52)
                    let flight = 1 - pow(1 - s, 1.32)
                    path.center = V.mix(jumpFrom, jumpTo, flight)
                } else {
                    let remVec = point - Pursuit.forward(jumpYaw) * Pursuit.radius - path.center
                    let remVis = Pursuit.visible(remVec)
                    if remVis > 8 {
                        let decay = 1 - Ease.limit((u - 0.78) / 0.22)
                        let carry = min(remVis / max(0.02, dt), 190 * decay)
                        path.center += remVec * (carry * dt / max(0.001, remVec.length))
                    }
                }
                path.yaw += Ease.delta(jumpYaw - path.yaw) * Ease.follow(20, dt)
            }
            if age >= jumpDuration {
                var keepRunning = false
                if !pouncePreview {
                    let rem = Pursuit.visible(point - path.center)
                    keepRunning = rem > 80
                    let exitVel = Pursuit.forward(jumpYaw) * (keepRunning ? min(680, rem * 2.2) : 35)
                    path.landAt(path.center, jumpYaw, exitVel)
                }
                pouncePreview = false
                jumpLaunched = false
                let preyToy = activeToy == CursorToy.laser || activeToy == CursorToy.mouse
                pounceCooldown = (preyToy ? 2.4 : 3.5) + rnd() * (preyToy ? 1.5 : 2.0)
                peakCursorSpeed = 0
                approachActive = false
                runApproachTime = 0
                manual = ""
                if keepRunning {
                    gaitMix = 0.85
                    change("run", 0.10)
                } else {
                    gaitMix = 0
                    change("idle", 0.12)
                }
                pouncing = false
            }
        }
        if f.scroll != 0 && !playing && !pouncing && !petting && !startling {
            let wasRolling = action == "roll"
            if !wasRolling { change("roll", 0.144) }
            quietWheel = 0
            scrollEnergy = min(1, scrollEnergy + abs(Double(f.scroll)) / 360.0)
            let nextSign = f.scroll > 0 ? 1 : -1
            if !wasRolling || nextSign != wheelSign {
                wheelSign = nextSign
                if path.screenSpeed < 35 { path.pivot(-Double(wheelSign) * 1.135, 260 / Pursuit.radius) }
            }
        }
        if action == "roll" {
            quietWheel += dt
            scrollEnergy = max(0, scrollEnergy - dt * 2.4)
            let settleWait = f.fastRest ? 0.16 : 0.26
            let speed = quietWheel > settleWait ? 3.20 : 1.22 + scrollEnergy * 1.45
            rollSpeed = Ease.mix(rollSpeed, speed, Ease.follow(13, dt))
            let next = rollPhase + rollSpeed * dt
            if quietWheel > settleWait && floor(next + 0.1) > floor(rollPhase + 0.1) {
                change("idle", 0.30); pause = 0.30
            }
            rollPhase = next
        }
        overlayVoice(f.volume, dt)
        let willHold = (f.grab || manual == "stretch") && !playing && !pouncing && !petting && !startling
        if playing || pouncing || petting || startling || willHold || action == "roll" {
            paw = 0; pending = 0; hit = 0; lastPaw = 0; afterNext = 0
            if playing { calling = -1 }
        } else {
            tap(f.press, dt)
        }
        heldTime = willHold ? heldTime + dt : 0
        hold = Ease.bound(hold + (willHold ? dt / 0.24 : -dt / 0.2), 0, 1)
        ball = willHold
        let lowRest = action == "sit" || action == "loading" || action == "idle"
        if !f.fastRest && manual == "" && visibleGap >= 96 && !willHold && lowRest && body.hips.y < 23 {
            pause = 0
            path.pivoting = false
            change("rise", 0.18)
        }
        let rising = action == "rise" && age < 0.18
        let waking = action == "wake" && fastWake && age < 0.29 && !eventNow
        let watching = sitWatch || inDeadzone || (!f.fastRest && petCharge > 0.08 && visibleGap < 96) ||
            (restingSleep && !moved && !eventNow)
        if moved || eventNow || (manual != "" && !idleQuirkPlaying) || calling >= 0 || playing || pouncing || petting || startling ||
            action == "roll" || action == "wake" || rising || ball || !f.demo.isEmpty {
            if moved || eventNow || playing || pouncing || petting || startling || action == "roll" || action == "wake" || ball {
                rest = 0; standing = false; idleQuirkTried = false; idleQuirkAt = 0
            } else if !idleQuirkPlaying {
                rest = 0; standing = false
            }
        } else if !idleQuirkPlaying && paw == 0 && !(inDeadzone && path.screenSpeed > 15) && path.settled(watching) {
            rest += dt
        }
        if action == "run" { energy = max(0.25, energy - dt * 0.055) }
        else if pouncing { energy = max(0.25, energy - dt * 0.22) }
        else if action == "sleep" || action == "lieDown" || action == "sit" || petting { energy = min(1, energy + dt * 0.085) }
        else { energy = min(1, energy + dt * 0.02) }
        if rest > 0.5 && !standing && path.settled(watching) && !inPetZone && !sitWatch {
            standing = true
            let goal = path.restDirection(0, f.width / f.unit, 0, f.height / f.unit / Axes.below)
            if abs(Ease.delta(path.yaw - goal)) > 0.18 { path.pivot(goal, 95 / Pursuit.radius) }
        }
        if action == "spinFall" {
            let target = -Double.pi / 4
            if age > 0.37 && age < 1.48 {
                path.yaw += Ease.delta(target - path.yaw) * min(1, dt / max(dt, 1.44 - age))
            }
        }
        if !f.fastRest && !playing && !pouncing && !petting && !startling && !willHold && action != "roll" && action != "sleep" && action != "wake" &&
            manual == "" && shakes.count < 2 {
            let preyToy = activeToy == CursorToy.laser || activeToy == CursorToy.mouse
            let playToy = activeToy == CursorToy.yarn || activeToy == CursorToy.feather
            let pounceGap: Double = preyToy ? 375 : playToy ? 410 : 440
            if visibleGap > 145 && !approachActive && action != "run" {
                path.restRadius = 35 + rnd() * 19
            }
            if visibleGap > pounceGap && !approachActive && pounceCooldown <= 0 {
                approachActive = true
                runApproachTime = 0
                let boost: Double = preyToy ? 0.20 : playToy ? 0.10 : 0
                approachWillPounce = rnd() < min(0.88, 0.35 + 0.30 * energy + boost)
            }
            if approachActive {
                if visibleGap < 165 {
                    approachActive = false
                    runApproachTime = 0
                } else {
                    if action == "run" || path.curb > 180 { runApproachTime += dt }
                    if approachWillPounce && pounceCooldown <= 0 && runApproachTime >= 0.22 &&
                        visibleGap >= 205 && visibleGap <= 405 {
                        approachActive = false
                        runApproachTime = 0
                        startPounce(point, false)
                        pouncing = true
                    }
                }
            }
        } else {
            approachActive = false
            runApproachTime = 0
        }
        if f.fastRest { path.restRadius = Pursuit.radius }
        var pursuer = point
        if willHold { pursuer += V(0, 0, 7.5 / Axes.below) }
        let brake = shakes.count >= 2 || action == "purr360"
        if action == "purr360" { pursuer = centerOfPlay }
        else if brake { pursuer = Kitten.plane(shakes.middle, f.unit) }
        releaseTime = max(0, releaseTime - dt)
        let holdStill = action == "spinFall" || pouncing || petting || startling || rising || waking ||
            (!path.pivoting && watching && !eventNow && paw == 0 && calling < 0)
        path.follow(pursuer, brake ? V() : path.velocity, dt, holdStill, brake, releaseTime > 0)
        if playing || pouncing || petting || startling || rising || action == "roll" || (manual != "" && manual != "stretch") { return }
        if action == "wake" && age < (fastWake ? 0.29 : 2.8) && manual == "" && !eventNow { return }
        quickRest = f.fastRest
        let sitAt = quickRest ? 1.0 : 1.55
        let lieAt = quickRest ? 2.2 : 9.0
        let sleepAt = quickRest ? 3.71 : 12.5
        if !quickRest && action == "sit" && !idleQuirkTried && !path.pivoting && idleQuirkCooldown <= 0 &&
            paw == 0 && calling < 0 && busyAge <= 0 && !willHold {
            if idleQuirkAt <= 0 { idleQuirkAt = 4.2 + rnd() * 2.6 }
            if rest >= idleQuirkAt {
                idleQuirkTried = true
                if rnd() < 0.65 {
                    idleQuirkCooldown = 20 + rnd() * 10
                    let roll = rnd()
                    let washCut = energy < 0.50 ? 0.36 : 0.24
                    if roll < washCut {
                        manual = "wash"; duration = 2.45; idleQuirkPlaying = true
                        change("wash", 0.20); age = 0
                        return
                    } else if roll < 0.44 {
                        manual = "knead"; duration = 2.65; idleQuirkPlaying = true
                        change("knead", 0.20); age = 0
                        return
                    } else if roll < 0.64 {
                        tap(Int(rnd() * 2) == 0 ? 1 : 2, dt)
                    } else if roll < 0.82 {
                        manual = "earScratch"; duration = 2.35; idleQuirkPlaying = true
                        change("earScratch", 0.18); age = 0
                        return
                    } else {
                        manual = "peekBug"; duration = 2.75; idleQuirkPlaying = true
                        change("peekBug", 0.18); age = 0
                        return
                    }
                }
            }
        }
        let settled = path.settled(watching)
        if action == "sit" && calling >= 0 && watching && settled && !path.pivoting {
            rest = sitAt; standing = true; return
        }
        if busyAge > 0.22 && path.screenSpeed < 25 && settled && rest >= 0.10 {
            change("loading", 0.31)
        } else if rest > lieAt && settled {
            if action == "lieDown" && age >= 1.51 && rest >= sleepAt { change("sleep", 0.22) }
            else if action != "sleep" { change("lieDown", 0.18) }
        } else if rest >= sitAt && settled {
            change("sit", 0.34)
        } else if pause > 0 {
            pause -= dt
        } else {
            trackGait(dt)
        }
    }

    func basePose(_ dt: Double) -> Posture {
        switch action {
        case "walk": return gait(dt, false)
        case "run": return gait(dt, true)
        case "sit": return Moves.sit(age, false)
        case "loading":
            if manual == "loading" || rest >= 1.14 { return Moves.sit(age, true) }
            var lp = Moves.idle(age)
            lp.spinner = 1
            return Posture.mix(lp, Moves.sit(age, true), Ease.ramp(rest, 0.80, 1.14))
        case "lieDown":
            let u = Ease.limit((manual == "lieDown" ? 0 : 0.2775) + age / 2.1)
            var p = Moves.settle(u)
            if u >= 1 {
                let breath = sin(age * 2.2)
                p.chest.y += 0.45 * breath
                p.head.y += 0.25 * breath
            }
            if manual != "lieDown" {
                let sleepAt = quickRest ? 3.71 : 12.5
                p.snooze = quickRest ? Ease.ramp(u, 0.91, 0.99) : Ease.ramp(rest, sleepAt - 1.0, sleepAt - 0.1)
            }
            return p
        case "sleep":
            if manual != "sleep" { return Moves.sleep(age) }
            if age >= 0.91 { return Moves.sleep(age - 0.91) }
            var nap = Moves.settle(0.28 + 0.72 * Ease.limit(age / 0.88))
            nap.snooze = Ease.ramp(age, 0.74, 0.91)
            return nap
        case "wake":
            return Moves.wake(Ease.limit(fastWake ? age / 0.88 : age / 2.8))
        case "roll": return Moves.roll(rollPhase)
        case "purr360": return Moves.purr(Ease.limit(age / 2.6))
        case "spinFall": return Moves.stumble(Ease.limit(age / 3.6))
        case "wash": return Moves.wash(Ease.limit(age / 2.45))
        case "knead": return Moves.knead(Ease.limit(age / 2.65))
        case "pounce": return Moves.pounce(Ease.limit(age / max(0.1, jumpDuration)), jumpHeight)
        case "earScratch": return Moves.earScratch(Ease.limit(age / 2.35))
        case "peekBug": return Moves.peekBug(Ease.limit(age / 2.75))
        case "pet": return Moves.pet(petPhase, restRight ? -petLean : petLean, petWasSitting)
        case "startle": return Moves.startle(Ease.limit(age / 0.58))
        default: return Moves.idle(age)
        }
    }

    func enliven(_ p: inout Posture, _ dt: Double) {
        let busy = action == "spinFall" || action == "roll" || action == "sleep" || action == "wake"
        let accel = (path.speed - prevSpeed) / max(0.008, dt)
        prevSpeed = path.speed
        var impulse = Ease.bound(accel * 0.00045, -0.28, 0.28) + (hit != 0 ? 0.26 : 0)
        let steps = max(1, Int(ceil(dt / 0.012)))
        let h = dt / Double(steps)
        for _ in 0..<steps {
            earVel += ((-earSpring) * 260 - earVel * 16 + impulse * 42) * h
            earSpring = Ease.bound(earSpring + earVel * h, -0.35, 0.35)
            impulse = 0
        }
        if quickRest {
            blink += dt
            if blink > 4.4 { blink -= 4.4 }
            if !busy && p.open > 0.6 && p.happy < 0.3 && p.dizzy < 0.1 {
                let dip = Ease.window(blink, 3.82, 3.90, 3.95, 4.06)
                p.open = min(p.open, 1 - 0.95 * dip)
            }
        } else {
            blinkTimer += dt
            if blinkTimer >= nextBlink + blinkDur {
                blinkTimer = 0
                nextBlink = 2.1 + rnd() * 4.3
                let r = rnd()
                if (action == "idle" || action == "sit") && r < 0.14 {
                    blinkKind = 2; blinkDur = 0.72
                } else if r < 0.28 {
                    blinkKind = 1; blinkDur = 0.36
                } else {
                    blinkKind = 0; blinkDur = 0.18
                }
            }
            if !busy && action != "pet" && action != "startle" && p.open > 0.6 && p.happy < 0.3 && p.dizzy < 0.1 && blinkTimer >= nextBlink {
                let bu = Ease.limit((blinkTimer - nextBlink) / max(0.08, blinkDur))
                let dip = blinkKind == 1 ? max(Ease.pulse(bu, 0.24, 0.20), Ease.pulse(bu, 0.76, 0.20))
                    : blinkKind == 2 ? Ease.window(bu, 0, 0.35, 0.62, 1)
                    : Ease.pulse(bu, 0.45, 0.45)
                p.open = min(p.open, 1 - 0.95 * dip)
                if blinkKind == 2 { p.happy = max(p.happy, 0.38 * dip) }
            }
        }
        earTwitchTimer += dt
        var twitchL = 0.0, twitchR = 0.0
        if earTwitchTimer >= earTwitchNext + 0.26 {
            earTwitchTimer = 0
            earTwitchNext = quickRest ? 4.5 : (3.2 + rnd() * 5.5)
            earTwitchSide = quickRest ? 1 : (Int(rnd() * 2) == 0 ? 1 : -1)
        }
        if earTwitchTimer >= earTwitchNext {
            let tu = Ease.limit((earTwitchTimer - earTwitchNext) / 0.26)
            let flick = Ease.pulse(tu, 0.42, 0.42)
            if earTwitchSide > 0 { twitchL = flick } else { twitchR = flick }
        }
        let preyToy = activeToy == CursorToy.laser || activeToy == CursorToy.mouse
        let fishToy = activeToy == CursorToy.fish
        let playToy = activeToy == CursorToy.yarn || activeToy == CursorToy.feather
        let pace = Ease.ramp(path.screenSpeed, 15, 240)
        let excited = Ease.limit(pace * 0.45 + (paw != 0 ? 0.85 : 0) + (calling >= 0 ? 0.7 : 0) + (hold > 0 ? 0.75 : 0) +
            (action == "purr360" ? 0.95 : 0) + (action == "knead" ? 0.78 : 0) + (action == "wash" ? 0.62 : 0) +
            (action == "pounce" ? 1 : 0) + (action == "peekBug" ? 0.95 : 0) + (action == "startle" ? 1 : 0) +
            (preyToy ? 0.26 : playToy ? 0.16 : fishToy ? 0.22 : 0))
        var wantPupil = (action == "pounce" || action == "startle" || action == "peekBug" || paw != 0) ? 0.95
            : (action == "run" || hold > 0) ? 0.65
            : (action == "sit" && rest > 3.5 || action == "lieDown") ? (preyToy ? 0 : -0.35)
            : (pace * 0.55 - 0.12 + (preyToy ? 0.36 : playToy ? 0.22 : fishToy ? 0.18 : 0))
        wantPupil = Ease.bound(wantPupil, -0.45, 1.0)
        pupilSmooth = Ease.mix(pupilSmooth, wantPupil, Ease.follow(wantPupil > pupilSmooth ? 11 : 4.2, dt))
        if p.pupil == 0 { p.pupil = pupilSmooth } else { p.pupil = max(p.pupil, pupilSmooth) }

        if !busy && action != "pet" {
            let sway = sin(step * 2.1)
            let turnEar = Ease.bound(path.turnRate * 0.022, -0.12, 0.12)
            let toyEar = preyToy ? 0.07 : playToy ? 0.04 : 0
            p.earL += 0.04 * sin(step * 3.4) + 0.14 * twitchL + earSpring + turnEar
            p.earR += 0.04 * sin(step * 3.4 + 0.9) + 0.14 * twitchR + earSpring - turnEar
            p.spreadL += 0.09 * twitchL + 0.05 * excited + abs(earSpring) * 0.45 + toyEar
            p.spreadR += 0.09 * twitchR + 0.05 * excited + abs(earSpring) * 0.45 + toyEar
            if action == "idle" || action == "sit" {
                let tilt = Ease.bound(look * 0.28, -0.20, 0.20) + 0.05 * sway
                p.look.z += tilt
            }
            p.tiltTip += 0.26 * sin(step * 3.1) + 0.35 * excited * sin(step * 5.8) + (fishToy ? 0.22 * sin(step * 4.6) : 0)
            p.spark = Ease.limit(p.spark + excited * 0.85 + 0.25 * Ease.ramp(path.speed, 12, 180) + (fishToy ? 0.24 : 0))
            p.smile = Ease.limit(p.smile + 0.45 + 0.45 * excited + (action == "sit" ? 0.28 : 0) + (fishToy ? 0.22 : 0))
            p.blush = Ease.limit(p.blush + 0.20 + 0.62 * excited + (p.happy > 0.4 ? 0.35 : 0) + (fishToy ? 0.18 : 0))
        } else if action == "sleep" {
            p.blush = max(p.blush, 0.34)
            p.smile = max(p.smile, 0.38)
            if sleepPeek > 0.02 {
                let pk = sin(Double.pi * sleepPeek)
                p.open = max(p.open, 0.28 * pk)
                p.earL += 0.22 * pk
                p.spreadL += 0.18 * pk
            }
        }
    }

    func step(_ f0: FrameInput) {
        var f = f0
        var dt = Ease.bound(f.dt, 0.001, 0.06)
        let unit = f.unit > 0 ? f.unit : 1
        let pixels = V(f.x, 0, f.y)
        let point = Kitten.plane(pixels, unit)
        if !initialized || f.reset {
            reset(point, pixels, f.time)
            dt = 0.016
        }
        step += dt
        activeToy = (!f.fastRest && f.toyReaction) ? f.toy : CursorToy.defaultToy
        path.observe(point, f.time)
        prepareDemo(&f)
        direct(&f, pixels, point, dt)
        age += dt
        if path.screenSpeed < 12 { stillTime += dt } else { stillTime = 0 }

        let target0 = basePose(dt)
        let target = (restRight && Kitten.orientedRest(action)) ? target0.mirror() : target0
        let t = blend > 0 ? Ease.smooth(age / blend) : 1
        let tailBlend = action == "roll" ? Ease.ramp(age, 0.045, 0.219)
            : pause > 0 && action == "idle" ? Ease.ramp(age, 0.008, 0.30) : t
        body = t < 1 || tailBlend < 1 ? Posture.mix(previous, target, t, tailBlend) : target
        if t < 1 && previous.groom != 0 {
            let arm = previous.groom > 0 ? 0 : 1
            let arc = 4 * t * (1 - t) * abs(previous.groom) * (1 - abs(target.groom))
            body.put(arm, body.foot(arm) + V(arm == 0 ? 7 : -7, 0, 10) * arc)
        }
        if action == "idle" && pause > 0 {
            let spring = Ease.pulse(age, 0.198, 0.098)
            body.head.y -= spring * 3
            body.chest.y -= spring * 1.8
            body.earL += 0.23 * spring; body.earR += 0.18 * spring
            body.head.y += 1.45 * Ease.pulse(age, 0.267, 0.064)
        }
        if action == "wake" && fastWake {
            let u = Ease.limit(age / 0.29)
            let hop = sin(Double.pi * u)
            body = Posture.mix(previous, Moves.idle(0), Ease.ramp(u, 0.04, 0.96), Ease.ramp(u, 0.15, 1))
            body.snooze = 0
            body.open = Ease.mix(previous.open, 1, Ease.ramp(u, 0, 0.31))
            body.offset.y += 9 * hop
            body.head.y += 5 * Ease.pulse(u, 0.26, 0.26)
            body.fl.y += 5.5 * hop; body.fr.y += 4 * hop
            body.earL += 0.24 * hop; body.earR += 0.18 * hop
            body.spark = hop
        }
        if action == "sit" && t < 1 {
            let weight = Ease.pulse(t, 0.70, 0.30)
            body.hips.y -= 1.6 * weight
            body.chest.y -= 1.15 * weight
            body.head.y -= 1.35 * Ease.pulse(t, 0.81, 0.19)
        }

        var p = body
        if action == "wake" { p.snooze *= Ease.ramp(age, 0.10, 0) }
        if paw != 0 && previous.snooze > 0.3 && age < 0.25 {
            p.open = max(p.open, Ease.ramp(age, 0, 0.076))
            p.snooze *= Ease.ramp(age, 0.06, 0)
        }
        let clipped = action == "roll" || action == "purr360" || action == "spinFall" || action == "pounce" ||
            action == "sleep" || action == "lieDown" || action == "wake" || action == "wash" || action == "knead" ||
            action == "earScratch" || action == "peekBug" || action == "pet" || action == "startle"
        let swayWeight = clipped ? 0 : (action == "sit" || action == "loading") ? 0.18 : 1
        path.sway(&p, dt, swayWeight)

        var aimWeight = (clipped || action == "loading") ? 0 : action == "sit" ? 0.85 : 1
        if paw != 0 { aimWeight = max(aimWeight, 1) }
        aim(&p, dt, aimWeight)

        if paw != 0 {
            strike(&p, point, Ease.ramp(path.speed, 25, 160))
        }
        if calling >= 0 { Moves.call(&p, calling, volume) }
        if hold > 0 { Moves.carry(&p, heldTime, Ease.smooth(hold)) }

        enliven(&p, dt)

        let stationary = action == "idle" || action == "sit" || action == "loading" || action == "pet"
        let lifted = !nextDemo.isEmpty || action == "knead" || action == "roll" || action == "purr360" || action == "spinFall" || action == "pounce" ||
            action == "sleep" || action == "lieDown" || action == "wake" || action == "wash" ||
            action == "earScratch" || action == "peekBug" || action == "startle"
        feet.plant(&p, path, dt, paw, stationary, lifted, hold)
        if paw == 1 || paw == 2 {
            let support = 2 - paw
            var foot = p.foot(support)
            foot.y *= 1 - 0.58 * Ease.window(swatTime, 0.16, 0.36, 0.53, 0.74) * (1 - Ease.ramp(path.speed, 35, 120))
            p.put(support, foot)
        }

        p.yaw += path.yaw
        pose = p

        if action == "spinFall" || action == "purr360" || action == "roll" || action == "pounce" || action == "pet" || action == "startle" { state = action }
        else if ball { state = "stretch" }
        else if paw != 0 { state = paw == 1 ? "pawLeft" : paw == 2 ? "pawRight" : "pawBoth" }
        else if calling >= 0 { state = "meow" }
        else { state = action }

        x = path.center.x * unit
        y = path.center.z * unit * Axes.below
    }
}
