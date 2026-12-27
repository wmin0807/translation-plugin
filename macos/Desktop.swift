import AppKit
import Carbon.HIToolbox
import SwiftUI

enum Selection {
    // Read before activating our panel. Never synthesize Copy or fall back to stale clipboard contents.
    static func current() -> String {
        guard AXIsProcessTrusted() else { return "" }
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.4)
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let focused, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return "" }
        let element = focused as! AXUIElement
        AXUIElementSetMessagingTimeout(element, 0.4)
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &role)
        guard role as? String != kAXSecureTextFieldSubrole else { return "" }
        var text: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &text)
        return (text as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}

@MainActor
final class HotKey {
    static let keys = ["F": kVK_ANSI_F, "T": kVK_ANSI_T, "G": kVK_ANSI_G, "Y": kVK_ANSI_Y]
    private var ref: EventHotKeyRef?
    private var current: String?
    private var installed = false

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async {
                (NSApp.delegate as? Desktop)?.translateSelection()
            }
            return noErr
        }, 1, &spec, nil, nil) == noErr
    }

    func register(_ letter: String) throws {
        if current == letter { return }
        guard installed, let code = Self.keys[letter] else { throw TranslationError("无法启用系统快捷键。") }
        var next: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x46465452, id: UInt32(code))
        guard RegisterEventHotKey(UInt32(code), UInt32(controlKey | shiftKey), id,
                                  GetApplicationEventTarget(), 0, &next) == noErr else {
            throw TranslationError("⌃⇧\(letter) 注册失败，请换一个快捷键。")
        }
        if let ref { UnregisterEventHotKey(ref) }
        ref = next
        current = letter
    }
}

@MainActor @Observable
final class PanelState {
    let translator: Translator
    var settings = Settings.load()
    var source = ""
    private var selection = ""
    var result = ""
    var error = ""
    var busy = false
    private var task: Task<Void, Never>?

    init(translator: Translator) { self.translator = translator }

    func reset(_ text: String = "") {
        task?.cancel()
        source = text
        selection = text
        result = ""
        error = ""
        busy = false
    }

    func submit() {
        let text = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        task?.cancel()
        result = ""
        error = ""
        busy = true
        task = Task {
            defer { if !Task.isCancelled { busy = false } }
            do {
                try Task.checkCancellation()
                let key = try Keychain.read(translator.endpoint(settings))
                let request = try translator.request(settings, key: key, text: text, manual: text != selection)
                try await translator.translate(request) { result = $0 }
            } catch {
                if !Task.isCancelled { self.error = error.localizedDescription }
            }
        }
    }
}

@main @MainActor
final class Desktop: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var status: NSStatusItem!
    private var panel: NSPanel!
    private var preferences: NSWindow!
    private var state: PanelState!
    private let hotKey = HotKey()
    private let translateItem = NSMenuItem(title: "输入翻译", action: #selector(manual), keyEquivalent: "")

    static func main() {
        let app = NSApplication.shared
        let delegate = Desktop()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            guard let script = Bundle.main.url(forResource: "core", withExtension: "js")
            else { throw TranslationError("缺少 core.js，请重新构建。") }
            state = PanelState(translator: try Translator(script: script))
        } catch {
            NSAlert(error: error).runModal()
            NSApp.terminate(nil)
            return
        }
        installMenu()
        panel = NSPanel(contentRect: .zero, styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.title = "FF 划词翻译"
        panel.isReleasedWhenClosed = false
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.delegate = self
        preferences = NSPanel(contentRect: .zero, styleMask: [.titled, .closable, .nonactivatingPanel],
                               backing: .buffered, defer: false)
        preferences.isReleasedWhenClosed = false
        preferences.level = .floating
        preferences.title = "FF 划词翻译设置"
        preferences.delegate = self

        do {
            try hotKey.register(state.settings.shortcut)
            if UserDefaults.standard.data(forKey: "settings") == nil { showSettings() }
        } catch {
            openSettings(error.localizedDescription)
        }
    }

    private func installMenu() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "FF 译"
        let menu = NSMenu()
        translateItem.target = self
        menu.addItem(translateItem)
        menu.addItem(withTitle: "设置…", action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 FF 划词翻译", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        status.menu = menu
        updateShortcutLabel()

        // Menu bar apps still need an Edit menu for standard shortcuts inside text fields.
        let main = NSMenu()
        main.addItem(withTitle: "FF", action: nil, keyEquivalent: "").submenu = NSMenu()
        let edit = NSMenu(title: "编辑")
        main.addItem(withTitle: "编辑", action: nil, keyEquivalent: "").submenu = edit
        for (name, action, key) in [("剪切", #selector(NSText.cut(_:)), "x"), ("复制", #selector(NSText.copy(_:)), "c"),
                                    ("粘贴", #selector(NSText.paste(_:)), "v"), ("全选", #selector(NSText.selectAll(_:)), "a")] {
            edit.addItem(withTitle: name, action: action, keyEquivalent: key)
        }
        NSApp.mainMenu = main
    }

    private func updateShortcutLabel() {
        status.button?.toolTip = "划词翻译  ⌃⇧" + state.settings.shortcut
    }

    @objc private func showSettings() { openSettings("") }

    private func openSettings(_ message: String) {
        if !preferences.isVisible {
            let view = NSHostingView(rootView: SettingsView(settings: state.settings, error: message) {
                [unowned self] settings, key in
                let url = try state.translator.endpoint(settings)
                if key.isEmpty { _ = try Keychain.read(url) }
                try hotKey.register(settings.shortcut)
                do {
                    if !key.isEmpty { try Keychain.save(key, for: url) }
                    try settings.save()
                } catch {
                    try? hotKey.register(state.settings.shortcut)
                    throw error
                }
                state.settings = settings
                updateShortcutLabel()
                preferences.close()
            })
            preferences.contentView = view
            preferences.setContentSize(view.fittingSize)
            preferences.center()
        }
        preferences.makeKeyAndOrderFront(nil)
    }

    @objc private func manual() { present("") }

    func translateSelection() {
        if preferences.isVisible { showSettings(); return }
        if panel.isKeyWindow { return }
        present(Selection.current())
    }

    private func present(_ text: String) {
        if preferences.isVisible { showSettings(); return }
        state.reset(text)
        panel.contentView = NSHostingView(rootView: TranslationView(state: state, settings: showSettings))
        panel.setContentSize(NSSize(width: 490, height: 380))
        let pointer = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) {
            let area = screen.visibleFrame
            panel.setFrameTopLeftPoint(NSPoint(
                x: max(area.minX, min(pointer.x + 14, area.maxX - panel.frame.width)),
                y: min(area.maxY, max(pointer.y - 14, area.minY + panel.frame.height))))
        }
        panel.makeKeyAndOrderFront(nil)
        if !text.isEmpty { state.submit() }
    }

    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSWindow === panel { state.reset() }
        if notification.object as? NSWindow === preferences { preferences.contentView = nil }
    }
}
