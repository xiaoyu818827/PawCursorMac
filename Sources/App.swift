import AppKit
import QuartzCore
import CoreAudio

// MARK: - 窗口与视图

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(size: CGSize) {
        super.init(contentRect: CGRect(origin: .zero, size: size),
                   styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        isMovable = false
        isReleasedWhenClosed = false
    }
}

final class CatView: NSView {
    var image: CGImage?
    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        if let img = image { ctx.draw(img, in: bounds) }
    }
}

// MARK: - 离屏画布：把 3D 猫渲染进预乘 ARGB 位图

final class CatCanvas {
    var side: Int
    var unit: Double
    let buffer: UnsafeMutablePointer<UInt32>
    let ctx: CGContext
    var cat: Cat

    init(side: Int, unit: Double) {
        self.side = side
        self.unit = unit
        buffer = UnsafeMutablePointer<UInt32>.allocate(capacity: side * side)
        buffer.initialize(repeating: 0, count: side * side)
        ctx = CGContext(data: buffer, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        cat = Cat(density: unit > 1.85 ? 3 : 2)
    }

    deinit {
        buffer.deinitialize(count: side * side)
        buffer.deallocate()
    }

    func render(pose: Posture, coat: Int, kittenX: Double, kittenY: Double, time: Double) -> CGImage? {
        let s = side
        memset(buffer, 0, s * s * MemoryLayout<UInt32>.size)
        let ox = (kittenX - Double(s) * 0.5).rounded()
        let oy = (kittenY - Double(s) * 0.7).rounded()
        let drawX = Float(kittenX - ox), drawY = Float(kittenY - oy)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(s))
        ctx.scaleBy(x: 1, y: -1)
        cat.drawDirect(dst: buffer, side: s, ctx: ctx, drawX: drawX, drawY: drawY, unit: Float(unit),
                       coat: coat, pose: pose, clock: time)
        ctx.restoreGState()
        return ctx.makeImage()
    }

    func renderDog(pose: Posture, action: String, state: String, breed: Int, kittenX: Double, kittenY: Double, time: Double, stride: Double, age: Double = 1.0) -> CGImage? {
        let s = side
        memset(buffer, 0, s * s * MemoryLayout<UInt32>.size)
        let ox = (kittenX - Double(s) * 0.5).rounded()
        let oy = (kittenY - Double(s) * 0.7).rounded()
        let drawX = CGFloat(kittenX - ox), drawY = CGFloat(kittenY - oy)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(s))
        ctx.scaleBy(x: 1, y: -1)
        DogRenderer.draw(ctx: ctx, side: CGFloat(s), unit: CGFloat(unit), drawX: drawX, drawY: drawY,
                         pose: pose, action: action, state: state, time: time, breed: breed, stride: stride, age: age)
        ctx.restoreGState()
        return ctx.makeImage()
    }
}

// MARK: - 系统音量轮询（检测音量键 -> 喵叫）

private let kFourCCVolume: AudioObjectPropertySelector = 0x766d6f76 // 'vmov'

func currentOutputVolume() -> Float? {
    var deviceID = AudioDeviceID(0)
    var size = UInt32(MemoryLayout<AudioDeviceID>.size)
    var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                           mScope: kAudioObjectPropertyScopeGlobal,
                                           mElement: kAudioObjectPropertyElementMain)
    let st1 = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &deviceID)
    if st1 != noErr || deviceID == 0 { return nil }
    var vol: Float32 = 0
    var vsize = UInt32(MemoryLayout<Float32>.size)
    var vaddr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar,
                                           mScope: kAudioDevicePropertyScopeOutput,
                                           mElement: 0)
    if AudioObjectGetPropertyData(deviceID, &vaddr, 0, nil, &vsize, &vol) == noErr { return vol }
    var vsize2 = UInt32(MemoryLayout<Float32>.size)
    var vaddr2 = AudioObjectPropertyAddress(mSelector: kFourCCVolume,
                                            mScope: kAudioDevicePropertyScopeOutput,
                                            mElement: kAudioObjectPropertyElementMain)
    if AudioObjectGetPropertyData(deviceID, &vaddr2, 0, nil, &vsize2, &vol) != noErr { return nil }
    return vol
}

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: OverlayWindow!
    var view: CatView!
    let kitten = Kitten()
    let effects = Effects()
    var canvas: CatCanvas?
    var timer: Timer?
    var volumeTimer: Timer?
    var statusItem: NSStatusItem!

    let sizeScales: [Double] = [0.7, 1.16, 1.54]
    let sizeNames = ["小", "中", "大"]
    let coatNames = ["黑猫", "橘猫", "白猫 · 灰心", "三花", "美短 · 银虎斑", "狸花", "暹罗猫", "奶牛猫", "布偶猫", "英短蓝猫", "金渐层", "银渐层"]
    let dogNames = ["金毛犬", "拉布拉多", "哈士奇", "柴犬", "柯基犬", "西高地白梗", "边境牧羊犬", "澳大利亚牧羊犬", "德国牧羊犬", "萨摩耶"]

    var petKind = 0  // 0 猫, 1 狗
    var dogBreed = 0
    var coatIndex = 1
    var sizeIndex = 1
    var soundOn = true
    var hideFromCapture = true
    var yarnEnabled = true
    var paused = false
    var dpi: Double = Double(NSScreen.main?.backingScaleFactor ?? 1)
    var unit: Double = 1.16
    var side: Int = 251

    var launchTime: CFTimeInterval = CACurrentMediaTime()
    var lastTick: CFTimeInterval = 0
    var priorButtons = 0
    var dragging = false
    var downAnchor = (x: 0.0, y: 0.0)
    var wheelPending = 0
    var pendingVolume = 0
    var pendingReset = true
    var pendingDemo = ""
    var lastVolume: Float?
    var volumeSupported = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        let d = UserDefaults.standard
        if d.object(forKey: "coat") != nil { coatIndex = max(0, min(11, d.integer(forKey: "coat"))) }
        if d.object(forKey: "petKind") != nil { petKind = d.integer(forKey: "petKind") == 1 ? 1 : 0 }
        if d.object(forKey: "dogBreed") != nil { dogBreed = max(0, min(9, d.integer(forKey: "dogBreed"))) }
        if d.object(forKey: "size") != nil { sizeIndex = max(0, min(2, d.integer(forKey: "size"))) }
        if d.object(forKey: "sound") != nil { soundOn = d.bool(forKey: "sound") }
        if d.object(forKey: "hideFromCapture") != nil { hideFromCapture = d.bool(forKey: "hideFromCapture") }
        if d.object(forKey: "yarn") != nil { yarnEnabled = d.bool(forKey: "yarn") }
        effects.soundOn = soundOn

        launchTime = CACurrentMediaTime()
        lastTick = 0
        createSurface()
        createWindow()
        setupMenuBar()
        setupMonitors()
        setupVolumePolling()

        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc func screensChanged() {
        dpi = Double(NSScreen.main?.backingScaleFactor ?? 1)
        createSurface()
        pendingReset = true
    }

    // 桌面坐标（左上角原点，点）
    func virtualFrame() -> CGRect {
        var r = CGRect.null
        for s in NSScreen.screens { r = r.union(s.frame) }
        return r.isNull ? CGRect(x: 0, y: 0, width: 1440, height: 900) : r
    }

    func pointerPx() -> (x: Double, y: Double) {
        let p = NSEvent.mouseLocation
        let vf = virtualFrame()
        return ((Double(p.x) - Double(vf.minX)) * dpi, (Double(vf.maxY) - Double(p.y)) * dpi)
    }

    func createSurface() {
        unit = sizeScales[sizeIndex] * dpi
        let n = min(960, Int(ceil(216 * unit)))
        if n == side && canvas != nil { return }
        side = n
        canvas = CatCanvas(side: side, unit: unit)
    }

    func createWindow() {
        let pt = CGFloat(side) / CGFloat(dpi)
        window = OverlayWindow(size: CGSize(width: pt, height: pt))
        view = CatView(frame: CGRect(x: 0, y: 0, width: pt, height: pt))
        window.contentView = view
        window.orderFrontRegardless()
        if hideFromCapture { window.sharingType = .none }
    }

    func applyCaptureSetting() {
        if hideFromCapture {
            window.sharingType = .none
        } else {
            let old = window
            createWindow()
            old?.close()
        }
    }

    // MARK: 主循环

    func tick() {
        let elapsed = CACurrentMediaTime() - launchTime
        let dt = max(0.001, min(0.06, elapsed - lastTick))
        lastTick = elapsed
        guard !paused else { return }

        let vf = virtualFrame()
        let areaW = Double(vf.width) * dpi
        let areaH = Double(vf.height) * dpi
        let ptr = pointerPx()

        var f = FrameInput()
        f.time = elapsed
        f.dt = dt
        f.x = ptr.x
        f.y = ptr.y
        f.width = areaW
        f.height = areaH
        f.unit = unit

        // 鼠标按键边沿（左=1 右=2 其他=3，与原版一致）
        let pressed = NSEvent.pressedMouseButtons
        var buttons = 0
        if pressed & 1 != 0 { buttons |= 1 }
        if pressed & 2 != 0 { buttons |= 2 }
        if pressed & 4 != 0 { buttons |= 4 }
        let edge = buttons & ~priorButtons
        priorButtons = buttons
        if edge & 1 != 0 { downAnchor = ptr }
        if buttons & 1 == 0 { dragging = false }
        else if abs(ptr.x - downAnchor.x) + abs(ptr.y - downAnchor.y) > 9 * dpi { dragging = true }
        if edge != 0 { f.press = edge >= 3 ? 3 : edge }

        f.scroll = wheelPending
        wheelPending = 0
        f.volume = pendingVolume
        pendingVolume = 0
        f.grab = dragging && yarnEnabled
        f.busy = false
        f.reset = pendingReset
        pendingReset = false
        f.demo = pendingDemo
        pendingDemo = ""
        f.toy = 0
        f.toyReaction = false

        kitten.step(f)

        guard let cv = canvas else { return }
        let img: CGImage?
        if petKind == 1 {
            img = cv.renderDog(pose: kitten.pose, action: kitten.action, state: kitten.state, breed: dogBreed,
                               kittenX: kitten.x, kittenY: kitten.y, time: elapsed, stride: kitten.stride, age: kitten.age)
        } else {
            img = cv.render(pose: kitten.pose, coat: coatIndex, kittenX: kitten.x, kittenY: kitten.y, time: elapsed)
        }
        if let img = img {
            view.image = img
            view.needsDisplay = true
        }
        positionWindow(vf)
        let orangeVoice = petKind == 1 ? dogBreed == 0 : coatIndex == 1
        effects.step(state: kitten.state, now: elapsed, orange: orangeVoice, hit: kitten.hit, voice: kitten.voice)
    }

    func positionWindow(_ vf: CGRect) {
        let ox = (kitten.x - Double(side) * 0.5).rounded()
        let oy = (kitten.y - Double(side) * 0.7).rounded()
        let pt = CGFloat(side) / CGFloat(dpi)
        let wx = vf.minX + CGFloat(ox) / CGFloat(dpi)
        let wy = vf.maxY - CGFloat(oy + Double(side)) / CGFloat(dpi)
        window.setFrame(CGRect(x: wx, y: wy, width: pt, height: pt), display: false)
    }

    // MARK: 全局鼠标监听（滚轮）

    func setupMonitors() {
        NSEvent.addGlobalMonitorForEvents(matching: [.scrollWheel]) { [weak self] e in
            guard let self = self else { return }
            let d = e.scrollingDeltaY
            if abs(d) > 0.01 {
                self.wheelPending += d > 0 ? 120 : -120
                self.wheelPending = max(-720, min(720, self.wheelPending))
            }
        }
    }

    func setupVolumePolling() {
        lastVolume = currentOutputVolume()
        if lastVolume == nil { volumeSupported = false }
        let t = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in
            guard let self = self, self.volumeSupported else { return }
            if let v = currentOutputVolume() {
                if let last = self.lastVolume {
                    if v - last > 0.005 { self.pendingVolume = 1 }
                    else if last - v > 0.005 { self.pendingVolume = -1 }
                }
                self.lastVolume = v
            }
        }
        RunLoop.main.add(t, forMode: .common)
        volumeTimer = t
    }

    // MARK: 菜单栏

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🐾"
        rebuildMenu()
    }

    func rebuildMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let petItem = NSMenuItem(title: "宠物", action: nil, keyEquivalent: "")
        let petMenu = NSMenu()
        petMenu.autoenablesItems = false
        for (i, n) in ["猫", "狗"].enumerated() {
            let it = NSMenuItem(title: n, action: #selector(pickKind(_:)), keyEquivalent: "")
            it.target = self
            it.tag = i
            it.state = i == petKind ? .on : .off
            petMenu.addItem(it)
        }
        petItem.submenu = petMenu
        menu.addItem(petItem)

        let coatItem = NSMenuItem(title: petKind == 1 ? "品种" : "花色", action: nil, keyEquivalent: "")
        let coatMenu = NSMenu()
        coatMenu.autoenablesItems = false
        let names = petKind == 1 ? dogNames : coatNames
        for (i, c) in names.enumerated() {
            let it = NSMenuItem(title: c, action: #selector(pickCoat(_:)), keyEquivalent: "")
            it.target = self
            it.tag = i
            let current = petKind == 1 ? dogBreed : coatIndex
            it.state = i == current ? .on : .off
            coatMenu.addItem(it)
        }
        coatItem.submenu = coatMenu
        menu.addItem(coatItem)

        let sizeItem = NSMenuItem(title: "大小", action: nil, keyEquivalent: "")
        let sizeMenu = NSMenu()
        sizeMenu.autoenablesItems = false
        for (i, n) in sizeNames.enumerated() {
            let it = NSMenuItem(title: n, action: #selector(pickSize(_:)), keyEquivalent: "")
            it.target = self
            it.tag = i
            it.state = i == sizeIndex ? .on : .off
            sizeMenu.addItem(it)
        }
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)

        menu.addItem(.separator())

        let snd = NSMenuItem(title: "音效", action: #selector(toggleSound), keyEquivalent: "")
        snd.target = self
        snd.state = soundOn ? .on : .off
        menu.addItem(snd)

        let yarn = NSMenuItem(title: "拖动时抱毛线球", action: #selector(toggleYarn), keyEquivalent: "")
        yarn.target = self
        yarn.state = yarnEnabled ? .on : .off
        menu.addItem(yarn)

        let hide = NSMenuItem(title: "截图 / 录屏时隐藏", action: #selector(toggleHide), keyEquivalent: "")
        hide.target = self
        hide.state = hideFromCapture ? .on : .off
        menu.addItem(hide)

        let pause = NSMenuItem(title: "暂停", action: #selector(togglePause), keyEquivalent: "")
        pause.target = self
        pause.state = paused ? .on : .off
        menu.addItem(pause)

        let resetItem = NSMenuItem(title: "重置（回到鼠标旁）", action: #selector(doReset), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let previewItem = NSMenuItem(title: "动作预览", action: nil, keyEquivalent: "")
        let previewMenu = NSMenu()
        previewMenu.autoenablesItems = false
        let previews: [(String, String)] = [
            ("坐下", "sit"), ("趴下", "lieDown"), ("睡觉打盹", "sleep"),
            ("伸懒腰醒来", "wake"), ("洗脸", "wash"), ("踩奶", "knead"),
            ("左爪拍击", "pawLeft"), ("右爪拍击", "pawRight"), ("双爪拍击", "pawBoth"),
            ("三连拍", "swats3"), ("喵一声", "meow"), ("团身翻滚", "roll"),
            ("开心转圈", "purr360"), ("转晕跌倒", "spinFall"), ("飞扑跳跃", "pounce"),
            ("挠耳朵", "earScratch"), ("扑蝴蝶", "peekBug"), ("受惊小跳", "startle")
        ]
        for (title, key) in previews {
            let it = NSMenuItem(title: title, action: #selector(runPreview(_:)), keyEquivalent: "")
            it.target = self
            it.representedObject = key
            previewMenu.addItem(it)
        }
        previewItem.submenu = previewMenu
        menu.addItem(previewItem)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出 PawCursor", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    @objc func pickKind(_ sender: NSMenuItem) {
        petKind = sender.tag == 1 ? 1 : 0
        UserDefaults.standard.set(petKind, forKey: "petKind")
        rebuildMenu()
    }

    @objc func pickCoat(_ sender: NSMenuItem) {
        if petKind == 1 {
            dogBreed = sender.tag
            UserDefaults.standard.set(dogBreed, forKey: "dogBreed")
        } else {
            coatIndex = sender.tag
            UserDefaults.standard.set(coatIndex, forKey: "coat")
        }
        rebuildMenu()
    }

    @objc func pickSize(_ sender: NSMenuItem) {
        sizeIndex = sender.tag
        createSurface()
        let pt = CGFloat(side) / CGFloat(dpi)
        window.setContentSize(NSSize(width: pt, height: pt))
        view.frame = CGRect(x: 0, y: 0, width: pt, height: pt)
        UserDefaults.standard.set(sizeIndex, forKey: "size")
        rebuildMenu()
    }

    @objc func toggleSound() {
        soundOn.toggle()
        effects.soundOn = soundOn
        if !soundOn { effects.stopAll() }
        UserDefaults.standard.set(soundOn, forKey: "sound")
        rebuildMenu()
    }

    @objc func toggleYarn() {
        yarnEnabled.toggle()
        UserDefaults.standard.set(yarnEnabled, forKey: "yarn")
        rebuildMenu()
    }

    @objc func toggleHide() {
        hideFromCapture.toggle()
        UserDefaults.standard.set(hideFromCapture, forKey: "hideFromCapture")
        applyCaptureSetting()
        rebuildMenu()
    }

    @objc func togglePause() {
        paused.toggle()
        if paused { effects.stopAll() }
        rebuildMenu()
    }

    @objc func doReset() {
        pendingReset = true
    }

    @objc func runPreview(_ sender: NSMenuItem) {
        if let key = sender.representedObject as? String {
            pendingDemo = key
        }
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }
}

// MARK: - 自检（--selftest，无窗口）

func runSelfTest() -> Bool {
    var ok = true
    let kitten = Kitten()
    let effects = Effects()
    effects.silent = true
    let unit = 1.16
    let side = min(960, Int(ceil(216 * unit)))
    let canvas = CatCanvas(side: side, unit: unit)

    var coat = 0
    var count = 0
    var seen = Set<String>()
    var maxPixels = 0
    let frames = 512 + 24 * 12
    let mustSee = ["idle", "walk", "run", "pawLeft", "pawRight", "pawBoth", "stretch", "loading", "roll", "meow",
                   "purr360", "spinFall", "sit", "lieDown", "sleep", "wake"]

    for _ in 0..<frames {
        var f = FrameInput()
        f.time = 1 + Double(count) * 0.04
        f.dt = 0.04
        var tx = count <= 14 ? 200 + count * 8 : count < 30 ? 312 + Int(((Double(count) - 14) * 21.125).rounded()) : 650
        if count >= 262 && count < 292 {
            tx = 570 + Int((70 * sin(Double(count - 262) * 1.05)).rounded())
        }
        f.x = Double(tx)
        f.y = 410
        f.width = 1440
        f.height = 900
        f.unit = unit
        f.fastRest = true
        f.press = count == 65 ? 1 : count == 84 ? 2 : count == 105 ? 3 : 0
        f.scroll = count == 126 ? 120 : 0
        if count == 157 { coat = 1 }
        if count == 330 { f.demo = "spinFall" }
        if count == 37 || count == 345 || count == 467 { f.volume = 1 }
        f.grab = count >= 437 && count < 463
        f.busy = count >= 482 && count < 502
        if count >= 512 {
            let index = count - 512
            coat = (index / 24) % 12
            f.reset = index % 24 == 0
            if index % 24 == 2 { f.demo = "sit" }
        }
        kitten.step(f)
        effects.step(state: kitten.state, now: f.time, orange: coat == 1, hit: kitten.hit, voice: kitten.voice)
        seen.insert(kitten.state)
        if !kitten.x.isFinite || !kitten.y.isFinite || !kitten.pose.head.x.isFinite {
            print("FAIL: NaN at frame \(count)")
            ok = false
            break
        }
        if count % 8 == 0 {
            if let img = canvas.render(pose: kitten.pose, coat: coat, kittenX: kitten.x, kittenY: kitten.y, time: f.time),
               let data = img.dataProvider?.data, let ptr = CFDataGetBytePtr(data) {
                let len = CFDataGetLength(data)
                var px = 0
                var i = 3
                while i < len { if ptr[i] != 0 { px += 1 }; i += 4 }
                maxPixels = max(maxPixels, px)
            }
        }
        count += 1
    }

    for a in mustSee where !seen.contains(a) {
        print("FAIL: missing state \(a) (seen: \(seen.sorted().joined(separator: ",")))")
        ok = false
    }
    if !seen.contains("stretch") {
        print("FAIL: no yarn state")
        ok = false
    }
    if maxPixels < 1500 {
        print("FAIL: render too few pixels \(maxPixels)")
        ok = false
    }
    if ok {
        print("PASS: states \(mustSee.joined(separator: ","))")
        print("PASS: render max opaque pixels \(maxPixels)")
        print("PASS: sounds \(effects.tested.sorted().joined(separator: ","))")
    }
    return ok
}

// MARK: - 离线渲染预览（--render-preview <dir>）

func renderPreview(to dir: String) {
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let unit = 1.16
    let side = min(960, Int(ceil(216 * unit)))
    let canvas = CatCanvas(side: side, unit: unit)
    let cases: [(String, String, Int, Int)] = [
        ("idle", "", 1, 60),
        ("sit", "sit", 1, 60),
        ("sleep", "sleep", 1, 150),
        ("wash", "wash", 1, 40),
        ("knead", "knead", 1, 50),
        ("pawLeft", "pawLeft", 1, 8),
        ("pawBoth", "pawBoth", 1, 10),
        ("swats3", "swats3", 1, 22),
        ("meow", "meow", 1, 16),
        ("roll", "roll", 4, 22),
        ("purr360", "purr360", 3, 34),
        ("spinFall", "spinFall", 3, 42),
        ("pounce", "pounce", 7, 22),
        ("wake", "wake", 1, 26),
        ("earScratch", "earScratch", 1, 30),
        ("peekBug", "peekBug", 1, 30),
        ("startle", "startle", 1, 12),
        ("black", "", 0, 60),
        ("blue", "sit", 9, 60),
        ("golden", "knead", 10, 40),
    ]
    for (name, demo, coat, frames) in cases {
        let kitten = Kitten()
        var f = FrameInput()
        f.time = 1
        f.dt = 0.02
        f.x = 300
        f.y = 300
        f.width = 1440
        f.height = 900
        f.unit = unit
        f.reset = true
        kitten.step(f)
        var t = 1.02
        for i in 0..<frames {
            f.reset = false
            f.time = t
            t += 0.02
            f.x = 300
            f.y = 300
            f.demo = (i == 2 && !demo.isEmpty) ? demo : ""
            kitten.step(f)
        }
        if let img = canvas.render(pose: kitten.pose, coat: coat, kittenX: kitten.x, kittenY: kitten.y, time: t) {
            let rep = NSBitmapImageRep(cgImage: img)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: dir + "/\(name).png"))
            }
        }
    }
}

// MARK: - 花色总览（--render-coats <png>）

func renderCoats(to path: String) {
    let unit = 1.16
    let side = min(960, Int(ceil(216 * unit)))
    let cell = side
    let cols = 4, rows = 3
    let W = cell * cols, H = cell * rows
    let canvas = CatCanvas(side: side, unit: unit)
    guard let out = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    out.setFillColor(NSColor.white.cgColor)
    out.fill(CGRect(x: 0, y: 0, width: W, height: H))
    for i in 0..<12 {
        var pose = Moves.idle(0)
        pose.yaw = -0.785
        if let img = canvas.render(pose: pose, coat: i, kittenX: 100, kittenY: 70, time: 0.6) {
            let col = i % cols, row = i / cols
            out.draw(img, in: CGRect(x: col * cell, y: H - (row + 1) * cell, width: cell, height: cell))
        }
    }
    if let img = out.makeImage() {
        let rep = NSBitmapImageRep(cgImage: img)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }
}


// MARK: - 狗狗总览（--render-dogs <png>）

func renderDogs(to path: String) {
    let unit = 1.16
    let side = min(960, Int(ceil(216 * unit)))
    let cell = side
    let cols = 5, rows = 2
    let W = cell * cols, H = cell * rows
    let canvas = CatCanvas(side: side, unit: unit)
    guard let out = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    out.setFillColor(NSColor.white.cgColor)
    out.fill(CGRect(x: 0, y: 0, width: W, height: H))
    for i in 0..<10 {
        var pose = Moves.idle(0)
        pose.yaw = -0.785
        if let img = canvas.renderDog(pose: pose, action: "idle", state: "idle", breed: i, kittenX: 100, kittenY: 70, time: 0.6, stride: 0, age: 1.0) {
            let col = i % cols, row = i / cols
            out.draw(img, in: CGRect(x: col * cell, y: H - (row + 1) * cell, width: cell, height: cell))
        }
    }
    if let img = out.makeImage() {
        let rep = NSBitmapImageRep(cgImage: img)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }
}
