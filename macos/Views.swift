import SwiftUI

struct TranslationView: View {
    @Bindable var state: PanelState
    let settings: () -> Void
    @FocusState private var typing: Bool
    @State private var trusted = AXIsProcessTrusted()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("原文", systemImage: "text.alignleft").font(.headline)
                Spacer()
                Button(action: settings) { Image(systemName: "gearshape") }.help("设置")
                Button("关闭") { NSApp.keyWindow?.performClose(nil) }.keyboardShortcut(.cancelAction)
            }.buttonStyle(.borderless)
            if !trusted {
                HStack {
                    Text("开启辅助功能后可直接读取选中文字。").foregroundStyle(.secondary)
                    Button("去授权", action: Selection.requestAccess)
                }
            }
            ZStack(alignment: .topLeading) {
                TextEditor(text: $state.source)
                    .font(.system(size: 15)).scrollContentBackground(.hidden)
                    .focused($typing).padding(8)
                if state.source.isEmpty {
                    Text("输入或粘贴要翻译的文字").foregroundStyle(.tertiary)
                        .padding(.horizontal, 13).padding(.vertical, 9).allowsHitTesting(false)
                }
            }
            .frame(minHeight: 72, idealHeight: 96, maxHeight: 135)
            .background(.background, in: RoundedRectangle(cornerRadius: 9))
            HStack {
                Label("译文", systemImage: "character.bubble").font(.headline)
                if state.busy { ProgressView().controlSize(.small) }
                Spacer()
                Button("复制译文") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(state.result, forType: .string)
                }.disabled(state.result.isEmpty)
                Button("翻译   ⌘↩", action: state.submit)
                    .buttonStyle(.borderedProminent).keyboardShortcut(.return, modifiers: .command)
                    .disabled(state.source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if !state.error.isEmpty { Text(state.error).foregroundStyle(.red) }
                    Text(state.result).font(.system(size: 16)).lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
            }.frame(minHeight: 90)
        }
        .padding(18).frame(minWidth: 420, minHeight: 330)
        .onAppear { typing = state.source.isEmpty }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            trusted = AXIsProcessTrusted()
        }
    }
}

struct SettingsView: View {
    @State var settings: Settings
    @State var error: String
    let save: (Settings, String) throws -> Void
    @State private var key = ""
    @State private var trusted = AXIsProcessTrusted()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("FF 划词翻译", systemImage: "character.bubble.fill").font(.title2.bold())
            Form {
                Picker("全局快捷键", selection: $settings.shortcut) {
                    ForEach(HotKey.keys.keys.sorted(), id: \.self) { Text("Control + Shift + " + $0) }
                }
                LabeledContent("划词权限") {
                    if trusted {
                        Text("辅助功能已开启").foregroundStyle(.green)
                    } else {
                        Button("开启辅助功能…", action: Selection.requestAccess)
                    }
                }
                Divider()
                Picker("翻译服务", selection: $settings.custom) {
                    Text("DeepSeek").tag(false)
                    Text("自定义接口").tag(true)
                }.pickerStyle(.segmented)
                if settings.custom {
                    TextField("接口地址", text: $settings.endpoint, prompt: Text("https://…/v1/chat/completions"))
                    TextField("模型名称", text: $settings.customModel)
                } else {
                    TextField("模型名称", text: $settings.deepseekModel, prompt: Text("deepseek-v4-flash"))
                }
                SecureField("API Key", text: $key, prompt: Text("首次使用请填写，留空沿用此地址已存的密钥"))
                TextField("目标语言", text: $settings.language)
            }
            .textFieldStyle(.roundedBorder)
            .onChange(of: settings.custom) { key = "" }
            .onChange(of: settings.endpoint) { key = "" }
            Text("按快捷键时，选中文字会发送给所选服务。无法取词时可手动输入。API Key 单独保存在本机钥匙串。")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !error.isEmpty { Text(error).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Spacer()
                Button("取消") { NSApp.keyWindow?.performClose(nil) }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    do { try save(settings, key.trimmingCharacters(in: .whitespacesAndNewlines)) }
                    catch { self.error = error.localizedDescription }
                }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(22).frame(width: 460).fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            trusted = AXIsProcessTrusted()
        }
    }
}
