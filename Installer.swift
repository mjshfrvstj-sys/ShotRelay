import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.activate(ignoringOtherApps: true)
func alert(_ title: String, _ message: String, confirm: Bool = false) -> Bool {
    let box = NSAlert()
    box.messageText = title
    box.informativeText = message
    box.addButton(withTitle: confirm ? "Install" : "OK")
    if confirm { box.addButton(withTitle: "Cancel") }
    return box.runModal() == .alertFirstButtonReturn
}
if alert("Install ShotRelay?", "Copy new Desktop screenshots to the clipboard automatically. ShotRelay will run at login for this account. Your screenshot settings stay unchanged.", confirm: true) {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/bin/bash")
    task.arguments = [Bundle.main.resourceURL!.appendingPathComponent("install.sh").path]
    let output = Pipe()
    task.standardError = output
    task.standardOutput = output
    do {
        try task.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        if task.terminationStatus == 0 {
            _ = alert("ShotRelay installed", "Choose Desktop in ⇧⌘5 → Options. Allow Desktop access if prompted. Once a screenshot saves, press ⌘V to paste.")
        } else {
            _ = alert("Installation stopped", String(decoding: data, as: UTF8.self))
        }
    } catch {
        _ = alert("Installation stopped", error.localizedDescription)
    }
}
