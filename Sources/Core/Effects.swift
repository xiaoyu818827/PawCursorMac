import AppKit

// 音效调度（移植自原版 Effects.cs）
final class Effects {
    static let names = ["meow", "chirp", "pat", "tap", "both", "rub", "drop", "roll", "fall", "purr", "sleep"]
    var soundOn = true
    var volume: Int = 35
    var silent = false
    var tested = Set<String>()
    var previous = ""
    var playing = ""
    var lastPat = -1.0, lastVoice = -1.0, lastSleep = -10.0, sleepStart = 0.0
    var current: NSSound?
    var active: [NSSound] = []
    var dir: String

    init() {
        if let res = Bundle.main.resourcePath, FileManager.default.fileExists(atPath: res + "/sounds") {
            dir = res + "/sounds"
        } else {
            let exe = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
            let candidates = [exe.appendingPathComponent("../Resources/sounds").standardized.path,
                              exe.appendingPathComponent("Resources/sounds").path,
                              FileManager.default.currentDirectoryPath + "/Resources/sounds"]
            dir = candidates.first { FileManager.default.fileExists(atPath: $0) } ?? candidates[0]
        }
    }

    private func play(_ name: String) {
        if volume == 0 || !soundOn { return }
        if silent { tested.insert(name); return }
        playing = name
        guard let snd = NSSound(contentsOfFile: dir + "/" + name + ".wav", byReference: true) else { return }
        snd.volume = Float(volume) / 100
        snd.play()
        current = snd
        active.append(snd)
        if active.count > 8 { active.removeFirst(active.count - 8) }
    }

    func stop() {
        let toStop = playing
        playing = ""
        previous = ""
        if silent || toStop.isEmpty { return }
        current?.stop()
    }

    func stopAll() {
        current?.stop()
        for s in active { s.stop() }
        active.removeAll()
        playing = ""
        previous = ""
    }

    func step(state: String, now: Double, orange: Bool, hit: Int, voice voiceIn: Bool) {
        var voice = voiceIn
        if state != previous {
            if playing == "sleep" || playing == "purr" || playing == "roll" { stop() }
            if previous == "stretch" && state != "spinFall" { play("drop") }
            switch state {
            case "stretch": play("rub")
            case "spinFall": play("fall")
            case "roll": play("roll")
            case "purr360", "pet": play("purr")
            case "sleep":
                sleepStart = now
                lastSleep = now - 4
            case "meow": voice = true
            default: break
            }
            previous = state
        }
        if state == "sleep" && now - lastSleep > 3.5 && now - sleepStart < 14 {
            lastSleep = now
            play("sleep")
        }
        if hit > 0 && now - lastPat > 0.105 {
            lastPat = now
            play(hit == 3 ? "both" : hit == 2 ? "tap" : "pat")
        }
        if voice && now - lastVoice > 0.52 {
            lastVoice = now
            play(orange ? "chirp" : "meow")
        }
    }
}
