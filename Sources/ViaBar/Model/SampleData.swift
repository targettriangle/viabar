#if SAMPLE_DATA
import AppKit
import IOKit.hid

/// Made-up devices for screenshots, so they need no hardware and show nobody's
/// setup. Only in builds made by scripts/screenshots.sh, never in a release.
///
/// VIABAR_SAMPLE   devices | empty | denied | denied-empty (denied: no Input Monitoring)
/// VIABAR_VIEW     keymap | editor | lighting | profiles | settings | actions | pad | padlight | padprofiles | menu
/// VIABAR_DARK     1 for dark mode
/// VIABAR_CAPTURE  PNG to write; the app then quits
/// VIABAR_SIZE     window size, such as 1000x700
/// VIABAR_WIDE     1 to place the window on a wide plain background
@MainActor
enum SampleData {
    nonisolated private static func env(_ key: String) -> String { ProcessInfo.processInfo.environment[key] ?? "" }
    nonisolated static var hasDevices: Bool { env("VIABAR_SAMPLE") == "devices" }
    nonisolated static var inputMonitoringAllowed: Bool? { !env("VIABAR_SAMPLE").hasPrefix("denied") }

    // MARK: Keyboard

    private static func keys(_ rows: [Int: [String]]) -> [UInt16] {
        let table = KeycodeCatalog.v12
        var keymap = [UInt16](repeating: 0, count: 90)
        for (row, names) in rows {
            for (column, name) in names.enumerated() where !name.isEmpty {
                keymap[row * 9 + column] = name == "FN" ? table.encode(.momentary, layer: 1)
                    : name.hasPrefix("RGB") ? table.nameToByte[name]!
                    : name.hasPrefix("0x") ? UInt16(name.dropFirst(2), radix: 16)! : table.nameToByte["KC_" + name]!
            }
        }
        return keymap
    }

    static let layers: [[UInt16]] = {
        let base = keys([
            0: ["MUTE", "ESC", "1", "2", "3", "4", "5", "6"],
            1: ["0x0768", "TAB", "Q", "W", "E", "R", "T"],
            2: ["0x076B", "CAPS", "A", "S", "D", "F", "G"],
            3: ["0x076C", "LSFT", "Z", "X", "C", "V", "B"],
            4: ["MPLY", "LCTL", "LALT", "LGUI", "", "SPC"],
            5: ["", "7", "8", "9", "0", "MINS", "EQL", "GRV", "BSPC"],
            6: ["", "Y", "U", "I", "O", "P", "LBRC", "RBRC", "BSLS"],
            7: ["", "H", "J", "K", "L", "SCLN", "QUOT", "ENT"],
            8: ["B", "N", "M", "COMM", "DOT", "SLSH", "RSFT", "UP", "DEL"],
            9: ["", "SPC", "", "RGUI", "FN", "", "LEFT", "DOWN", "RGHT"],
        ])
        var fn = keys([
            0: ["", "GRV", "F1", "F2", "F3", "F4", "F5", "F6"],
            1: ["", "", "RGB_TOG", "RGB_MOD", "RGB_HUI", "RGB_SAI", "RGB_VAI"],
            5: ["", "F7", "F8", "F9", "F10", "F11", "F12", "", "DEL"],
            6: ["", "MPRV", "MPLY", "MNXT", "", "PSCR"],
            7: ["", "LEFT", "DOWN", "UP", "RGHT"],
            8: ["", "", "", "", "", "", "", "PGUP"],
            9: ["", "", "", "", "", "", "HOME", "PGDN", "END"],
        ])
        for index in fn.indices where fn[index] == 0 { fn[index] = 1 }
        return [base, fn]
    }()

    static let lighting: [String: [UInt8]] = [
        "id_qmk_rgb_matrix_brightness": [190], "id_qmk_rgb_matrix_effect": [5],
        "id_qmk_rgb_matrix_effect_speed": [110], "id_qmk_rgb_matrix_color": [24, 220],
    ]

    // MARK: Pad

    static let padInfo: SDPadInfo? = {
        var reply = [UInt8](repeating: 0, count: 64)
        reply[5] = 1; reply[9] = 104; reply[15] = 6; reply[17] = 1
        return try? SDPadInfo(reply: reply)
    }()

    static let padEntries: [SDPadKeyEntry] = {
        let c = SDPadModifiers.command, s = SDPadModifiers.shift
        let all = SDPadModifiers.control | SDPadModifiers.option | s
        return [
            .keystroke(modifiers: all, usage: 0x68), .keystroke(modifiers: all, usage: 0x6B),
            .keystroke(modifiers: all, usage: 0x6C), .keystroke(modifiers: c, usage: 0x06),
            .keystroke(modifiers: c, usage: 0x19),
            .media(0xB6), .media(0xCD), .media(0xB5), .keystroke(modifiers: c | s, usage: 0x21), .disabled,
        ] + Array(repeating: .disabled, count: 6)
            + [.media(0xE2), .media(0xE9), .media(0xEA), .mouse(.middleClick), .mouse(.scrollDown), .mouse(.scrollUp)]
    }()

    static let padLight: SDPadLight = {
        var light = SDPadLight()
        light.mode = SDPadLight.Mode.perKey.rawValue
        return light
    }()

    static let padColours = [0xFF6B4A, 0xFFB000, 0x35C2B0, 0x4A7DFF, 0x4A7DFF, 0xA66BFF, 0xA66BFF, 0xA66BFF, 0x35C2B0, 0]
        .map { SDPadRGB(r: UInt8($0 >> 16), g: UInt8($0 >> 8 & 0xFF), b: UInt8($0 & 0xFF)) }

    // MARK: Showing and capturing

    static func start(_ hub: DeviceHub, addPad: @escaping (SDPadConnection) -> Void) {
        if hasDevices {
            // The model needs some HID device to hold on to; nothing is ever sent to it.
            let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
            IOHIDManagerSetDeviceMatching(manager, nil)
            if let device = (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>)?.first,
               let spec = SDPadCatalog.spec(vendorID: 0x6D82, productID: 0xDC83) {
                addPad(SDPadConnection(device: device, spec: spec))
            }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            NSApp.appearance = NSAppearance(named: env("VIABAR_DARK") == "1" ? .darkAqua : .aqua)
            select(hub)
            showBackdrop()
            try? await Task.sleep(for: .milliseconds(1300))
            if env("VIABAR_VIEW") == "menu" { openMenu() } else { captureWindow() }
        }
    }

    private static func select(_ hub: DeviceHub) {
        let view = env("VIABAR_VIEW")
        if view == "actions" { hub.selectedDeviceID = MainWindow.actionsID }
        if let pad = hub.pads.first, view.hasPrefix("pad") {
            hub.selectedDeviceID = pad.id
            pad.tab = view == "padlight" ? .lighting : view == "padprofiles" ? .profiles : .keys
            pad.selectedSlot = 0
        }
        guard hasDevices, let keyboard = hub.keyboards.first else { return }
        keyboard.activeProfileID = keyboard.keyboardProfiles.first?.id
        keyboard.tab = VIADeviceModel.Tab(rawValue: view.capitalized) ?? .configure
        if view == "editor" {
            keyboard.selectedKey = keyboard.definition?.layout.keys.first { $0.row == 1 && $0.col == 0 }
        }
    }

    private static var mainWindow: NSWindow? { NSApp.windows.first { $0.isVisible && $0.styleMask.contains(.titled) } }

    /// Covers the desktop, which would otherwise shine through the materials.
    private static func showBackdrop() {
        guard let screen = NSScreen.main else { return }
        let backdrop = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        backdrop.backgroundColor = env("VIABAR_DARK") == "1" ? .darkGray : .lightGray
        backdrop.isReleasedWhenClosed = false
        backdrop.orderFront(nil)
        if let window = mainWindow {
            let size = env("VIABAR_SIZE").split(separator: "x").compactMap { Double($0) }
            window.setContentSize(size.count == 2 ? NSSize(width: size[0], height: size[1]) : NSSize(width: 1180, height: 780))
            window.center()
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    private static func captureWindow() {
        guard let window = mainWindow, let image = capture(window.windowNumber) else { exit(1) }
        env("VIABAR_WIDE") == "1" ? writeWide(image) : write(image)
        exit(0)
    }

    private static func openMenu() {
        func button(in view: NSView?) -> NSStatusBarButton? {
            guard let view else { return nil }
            return view as? NSStatusBarButton ?? view.subviews.lazy.compactMap { button(in: $0) }.first
        }
        guard let item = NSApp.windows.lazy.compactMap({ button(in: $0.contentView) }).first else { exit(1) }
        // The menu blocks the main thread in its own run loop mode, so use common-mode timers.
        for (delay, key) in [(0.8, 0x7D), (1.4, 0x7C)] {  // down, right: opens the first submenu
            RunLoop.main.add(Timer(timeInterval: delay, repeats: false) { _ in
                MainActor.assumeIsolated {
                    let character = String(UnicodeScalar(key == 0x7D ? NSDownArrowFunctionKey : NSRightArrowFunctionKey)!)
                    if let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                                                    windowNumber: 0, context: nil, characters: character,
                                                    charactersIgnoringModifiers: character, isARepeat: false,
                                                    keyCode: UInt16(key)) {
                        NSApp.postEvent(event, atStart: false)
                    }
                }
            }, forMode: .common)
        }
        RunLoop.main.add(Timer(timeInterval: 3, repeats: false) { _ in
            MainActor.assumeIsolated { captureMenus() }
        }, forMode: .common)
        item.performClick(nil)
    }

    private static func captureMenus() {
        let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        // Capturing the menu includes the submenu attached to it.
        let menu = list.first {
            $0[kCGWindowOwnerPID as String] as? Int32 == getpid()
                && $0[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.popUpMenuWindow))
        }
        guard let number = menu?[kCGWindowNumber as String] as? Int, let image = capture(number) else { exit(1) }
        write(image)
        exit(0)
    }

    // MARK: Images

    private static func capture(_ window: Int) -> CGImage? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("viabar-\(window).png")
        defer { try? FileManager.default.removeItem(at: url) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-x", "-o", "-l\(window)", url.path]
        try? process.run()
        process.waitUntilExit()
        return NSBitmapImageRep(data: (try? Data(contentsOf: url)) ?? Data())?.cgImage
    }

    private static func makeContext(_ width: CGFloat, _ height: CGFloat) -> CGContext {
        let context = CGContext(data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.interpolationQuality = .high
        return context
    }

    private static func writeWide(_ image: CGImage) {
        let size = CGSize(width: 1600, height: 1000)
        let context = makeContext(size.width, size.height)
        let gradient = CGGradient(colorsSpace: nil, colors: [CGColor(red: 0.16, green: 0.19, blue: 0.33, alpha: 1),
                                                            CGColor(red: 0.98, green: 0.55, blue: 0.36, alpha: 1)] as CFArray,
                                  locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height), end: CGPoint(x: size.width, y: 0), options: [])
        let scale = min(1360 / CGFloat(image.width), 880 / CGFloat(image.height))
        let width = CGFloat(image.width) * scale, height = CGFloat(image.height) * scale
        context.setShadow(offset: CGSize(width: 0, height: -18), blur: 50, color: CGColor(gray: 0, alpha: 0.45))
        context.draw(image, in: CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height))
        write(context.makeImage()!)
    }

    private static func write(_ image: CGImage) {
        let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        try? data?.write(to: URL(fileURLWithPath: env("VIABAR_CAPTURE")))
    }
}
#endif
