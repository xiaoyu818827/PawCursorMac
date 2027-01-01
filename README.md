# PawCursorMac

把 [miniongk/PawCursor](https://github.com/miniongk/PawCursor)（Windows 桌宠）的核心引擎逐文件移植成 Swift + AppKit 的 macOS 原生版本，M1 可直接跑。

## 运行

```bash
./build.sh                       # 编译打包到 build/PawCursorMac.app
open build/PawCursorMac.app      # 启动，菜单栏会出现 🐾
./build/PawCursorMac.app/Contents/MacOS/PawCursorMac --selftest   # 无窗口自检
```

## 实现

`Sources/Core/` 是原版 C# 源码的逐函数移植：

- `Math.swift` — V / Axes / Ease / Posture（原版 Posture.cs）
- `Moves.swift` — 待机、坐、睡、落座、步态混合、拍击、翻滚、喵叫、抱球、醒来、转圈、跌倒、洗脸、踩奶、飞扑、挠耳、扑蝶、摸头、受惊（Movement.cs + Gestures.cs）
- `Footwork.swift` — 落脚点与迈步、晃鼠标检测（Footwork.cs）
- `Pursuit.swift` — 追鼠标的地面运动学与身体摆动（Pursuit.cs）
- `Kitten.swift` — 状态机：跟随/停留/摸头/拍击/翻滚/飞扑/转圈/睡觉/好奇小动作（Kitten.cs）
- `Cat.swift` + `Surface.swift` — 3D 关节投影、IK、椭球光栅化、深度融合、轮廓与软边、阴影（Cat.cs + Surface.cs）
- `Fur.swift` — 12 种花色的毛色、花纹、眼睛/肉垫/耳朵着色（Fur.cs）
- `Accents.swift` — 拍击冲击线、MEOW 气泡、Zzz、爱心、星星、转圈眩晕（Accents.cs）
- `Effects.swift` — 音效调度（Effects.cs）

`Sources/DogRenderer.swift` 是狗狗的精灵渲染（`Resources/sprites/dog_*.png`，动作由 Kitten 的 pose/action/state/stride 驱动）。

`Sources/App.swift` 是 macOS 外壳（对应原版 Desktop.cs）：透明置顶穿透窗口、全局鼠标/滚轮监听、音量键轮询、菜单栏、离屏位图渲染。

## 交互（和 Windows 原版一致）

- 鼠标慢速/中速移动：慢走、小跑；拉远：加速助跑 + 概率飞扑
- 在猫头/背上慢慢来回蹭：眯眼呼噜、飘爱心
- 左键/右键/中键：左爪/右爪/双爪拍击（连点会排队三连拍）
- 按住左键拖动：抱粉色毛线球轻拍
- 滚轮：团身前滚翻
- 音量键：喵叫（橘猫 chirp）并弹 `MEOW!`
- 左右快速晃鼠标：开心转圈；狂晃：转晕跌倒
- 鼠标极高速冲向安静的小猫：受惊小跳
- 停下：站立 → 端坐（偶尔洗脸/踩奶/挠耳/扑空气/轻拍）→ 趴下 → 睡着（Zzz）；睡着后轻碰耳朵微动偷瞄，明显移动则伸懒腰醒来
- 猫 / 狗两种宠物：猫 12 种花色用 3D 程序化引擎；狗 10 种犬种（金毛犬、拉布拉多、哈士奇、柴犬、柯基犬、西高地白梗、边境牧羊犬、澳大利亚牧羊犬、德国牧羊犬、萨摩耶）完全用设定图原画精灵（正面坐/侧面/背面/45°侧前四视图 + 趴卧图），但行为与动作由同一套猫的 Kitten 状态机/姿态数据驱动：朝向决定视图、步态相位驱动前后腿摆动、拍击/转身/飞扑/翻滚/趴睡/摸头/转晕等与猫一致
- 小/中/大三档、音效开关、拖动毛线球开关、截图/录屏隐藏、暂停、重置、动作预览

## 和原版的差异

- 原版的 PawCursor Studio 独立控制台改成了菜单栏菜单
- 原版的鼠标指针替换（激光红点、小鱼干、毛线球、逗猫羽毛、小老鼠）没做
- 音效音量固定 35（原版默认值），没做音量滑杆
- 声音资源直接复用（`Resources/sounds/*.wav`，MIT）

## 构建说明

本机 CLT 的 `usr/include/swift` 下同时存在旧版 `module.modulemap` 和 `bridging.modulemap`，会让 `swiftc` 报 `SwiftBridging` 重复定义。`build.sh` 在 `build/swift-res` 拼了一个干净的 resource-dir 绕过，不改系统文件。

## 致谢与许可

核心引擎、花色、音效均移植/复用自 [miniongk/PawCursor](https://github.com/miniongk/PawCursor)（MIT License，Copyright (c) 2026 miniongk），本项目同样以 MIT 许可发布。
