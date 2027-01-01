import AppKit

if CommandLine.arguments.contains("--selftest") {
    exit(runSelfTest() ? 0 : 1)
}
if let idx = CommandLine.arguments.firstIndex(of: "--render-coats"),
   idx + 1 < CommandLine.arguments.count {
    renderCoats(to: CommandLine.arguments[idx + 1])
    exit(0)
}
if let idx = CommandLine.arguments.firstIndex(of: "--render-dogs"),
   idx + 1 < CommandLine.arguments.count {
    renderDogs(to: CommandLine.arguments[idx + 1])
    exit(0)
}
if let idx = CommandLine.arguments.firstIndex(of: "--render-preview"),
   idx + 1 < CommandLine.arguments.count {
    renderPreview(to: CommandLine.arguments[idx + 1])
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
