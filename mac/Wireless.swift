import AppKit

// Choosing which phone to talk to, and pairing for Wireless debugging (Android 11 and later).
let wirelessKey = "wirelessMode"   // off by default: USB only

/// Runs a short adb command, giving up after the timeout because network commands can hang.
func runAdb(_ args: [String], timeout: Double = 8) -> String {
    let p = Process(), output = Pipe(), done = DispatchSemaphore(value: 0)
    p.executableURL = URL(fileURLWithPath: adb)
    p.arguments = args
    p.standardOutput = output
    p.standardError = output
    p.terminationHandler = { _ in done.signal() }
    do { try p.run() } catch { return "" }
    if done.wait(timeout: .now() + timeout) == .timedOut { p.terminate(); return "" }
    return String(decoding: output.fileHandleForReading.availableData, as: UTF8.self)
}

func isWireless(_ serial: String) -> Bool { serial.contains(":") || serial.contains("_adb-tls-connect") }

/// Serials of connected phones (not emulators).
private func connectedPhones() -> [String] {
    runAdb(["devices"]).split(separator: "\n").compactMap { line in
        let parts = line.split(separator: "\t")
        guard parts.count == 2, parts[1] == "device", !parts[0].hasPrefix("emulator-") else { return nil }
        return String(parts[0])
    }
}

/// The adb arguments that select the phone, or nil if there is none yet. Call off the main thread.
func phoneSelector() -> [String]? {
    // -d: USB devices only, never a network device.
    if !enabled(wirelessKey) { return ["-d"] }
    // Starting the server with no pipe attached keeps later commands from waiting on it.
    let server = Process()
    server.executableURL = URL(fileURLWithPath: adb)
    server.arguments = ["start-server"]
    server.standardOutput = FileHandle.nullDevice
    server.standardError = FileHandle.nullDevice
    do { try server.run(); server.waitUntilExit() } catch { return ["-d"] }

    var phones = connectedPhones()
    if phones.isEmpty {
        // Phones announce themselves on the network. Only ones paired with this Mac accept.
        for line in runAdb(["mdns", "services"]).split(separator: "\n") where line.contains("_adb-tls-connect") {
            if let address = line.split(whereSeparator: \.isWhitespace).last {
                _ = runAdb(["connect", String(address)], timeout: 5)
            }
        }
        phones = connectedPhones()
    }
    // A cable wins over Wi-Fi.
    guard let serial = phones.first(where: { !isWireless($0) }) ?? phones.first else { return nil }
    return ["-s", serial]
}

/// Asks for the address and code shown on the phone, then pairs.
func pairPhone() {
    NSApp.activate(ignoringOtherApps: true)
    let address = NSTextField(frame: NSRect(x: 0, y: 32, width: 260, height: 24))
    address.placeholderString = "IP address and port, e.g. 192.168.1.5:37123"
    let code = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
    code.placeholderString = "Six-digit pairing code"
    let fields = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 56))
    fields.addSubview(address)
    fields.addSubview(code)

    let ask = NSAlert()
    ask.messageText = "Pair phone over Wi-Fi"
    ask.informativeText = "On the phone, open Developer options > Wireless debugging > "
        + "Pair device with pairing code. Keep that screen open and copy both values here."
    ask.accessoryView = fields
    ask.addButton(withTitle: "Pair")
    ask.addButton(withTitle: "Cancel")
    ask.window.initialFirstResponder = address
    address.nextKeyView = code
    guard ask.runModal() == .alertFirstButtonReturn else { return }

    let target = address.stringValue.trimmingCharacters(in: .whitespaces)
    let secret = code.stringValue.trimmingCharacters(in: .whitespaces)
    DispatchQueue.global().async {
        let ok = target.contains(":") && secret.count == 6 && secret.allSatisfy(\.isNumber)
            && runAdb(["pair", target, secret], timeout: 20).contains("Successfully paired")
        DispatchQueue.main.async {
            let result = NSAlert()
            result.messageText = ok ? "Phone paired" : "Pairing failed"
            result.informativeText = ok
                ? "ClipBridge will connect in a few seconds."
                : "Check that both are on the same Wi-Fi and that the pairing screen is still open. "
                  + "The code and port change each time."
            NSApp.activate(ignoringOtherApps: true)
            result.runModal()
        }
    }
}
