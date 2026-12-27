import Foundation
import JavaScriptCore
import Security

struct TranslationError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct Settings: Codable {
    var custom = false
    var endpoint = ""
    var customModel = ""
    var deepseekModel = ""
    var language = "简体中文"
    var shortcut = "F"

    static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: "settings"),
              let settings = try? JSONDecoder().decode(Self.self, from: data) else { return Settings() }
        return settings
    }

    func save() throws {
        UserDefaults.standard.set(try JSONEncoder().encode(self), forKey: "settings")
    }
}

// Keep credentials out of preferences and the JavaScript context.
// A changed endpoint must never inherit the previous endpoint's key.
enum Keychain {
    static func query(_ url: URL) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.wmin0807.FFTranslator",
         kSecAttrAccount as String: url.absoluteString]
    }

    static func read(_ url: URL) throws -> String {
        var request = query(url)
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound { throw TranslationError("请在设置中填写此接口的 API Key。") }
        guard status == errSecSuccess, let data = item as? Data, let key = String(data: data, encoding: .utf8)
        else { throw TranslationError("无法读取钥匙串（\(status)）。") }
        return key
    }

    static func save(_ key: String, for url: URL) throws {
        let request = query(url)
        let values = [kSecValueData as String: Data(key.utf8)]
        var status = SecItemUpdate(request as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(request.merging(values) { _, new in new } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw TranslationError("无法保存到钥匙串（\(status)）。") }
    }
}

@MainActor
final class Translator {
    private let core: JSValue

    private let session: URLSession

    init(script: URL, configuration: URLSessionConfiguration = .ephemeral) throws {
        guard let context = JSContext() else { throw TranslationError("无法启动 JavaScriptCore。") }
        context.evaluateScript(try String(contentsOf: script, encoding: .utf8))
        guard let exports = context.objectForKeyedSubscript("FFTranslatorCore"), exports.isObject,
              context.exception == nil else { throw TranslationError("无法加载 core.js。") }
        core = exports
        session = URLSession(configuration: configuration, delegate: NoRedirect(), delegateQueue: nil)
    }

    func config(_ settings: Settings) throws -> [String: String] {
        let options = [
            "provider": settings.custom ? "custom" : "deepseek",
            "deepseekModel": settings.deepseekModel,
            "customApiUrl": settings.endpoint,
            "customModel": settings.customModel,
            "targetLanguage": settings.language
        ]
        guard let config = core.invokeMethod("getProviderConfig", withArguments: [options])?.toDictionary() as? [String: String]
        else { throw TranslationError("无法解析配置。") }
        return config
    }

    func endpoint(_ settings: Settings) throws -> URL {
        let config = try config(settings)
        guard let url = URL(string: config["apiUrl"] ?? ""), let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil,
              url.scheme == "https" || (url.scheme == "http" && ["localhost", "127.0.0.1", "[::1]"].contains(host))
        else { throw TranslationError("请填写完整的 HTTPS 接口地址，只有本机可用 HTTP。") }
        guard let model = config["model"], !model.isEmpty else { throw TranslationError("请填写模型名称。") }
        return url
    }

    func request(_ settings: Settings, key: String, text: String, manual: Bool) throws -> URLRequest {
        var request = URLRequest(url: try endpoint(settings), timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let args: [Any] = [try config(settings), text, true, manual]
        guard let body = core.invokeMethod("createRequestBody", withArguments: args)?.toDictionary()
        else { throw TranslationError("无法创建翻译请求。") }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    func completion(_ data: Data) throws -> String {
        let payload = try JSONSerialization.jsonObject(with: data)
        return core.invokeMethod("getCompletionText", withArguments: [payload])?.toString() ?? ""
    }

    static func delta(_ line: String) -> String? {
        guard line.hasPrefix("data:"),
              let json = try? JSONSerialization.jsonObject(with: Data(line.dropFirst(5).utf8)) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let delta = choices.first?["delta"] as? [String: Any] else { return nil }
        return delta["content"] as? String
    }

    func translate(_ request: URLRequest, update: (String) -> Void) async throws {
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw TranslationError("无法识别接口响应。") }
        guard (200..<300).contains(http.statusCode) else {
            let hint = http.statusCode == 401 ? "请检查 API Key。" : "请检查接口地址、模型和账户状态。"
            throw TranslationError("请求失败（\(http.statusCode)）。\(hint)")
        }
        var result = ""
        if http.mimeType == "text/event-stream" {
            for try await line in bytes.lines {
                try Task.checkCancellation()
                if line.hasPrefix("data:"), line.dropFirst(5).trimmingCharacters(in: .whitespaces) == "[DONE]" { break }
                if let part = Self.delta(line) {
                    result += part
                    update(result)
                }
            }
        } else {
            var data = Data()
            for try await byte in bytes { data.append(byte) }
            try Task.checkCancellation()
            result = try completion(data)
            update(result)
        }
        if result.isEmpty { throw TranslationError("模型返回了空内容，请重试。") }
    }
}

// Avoid forwarding the user's selection or credentials to a different URL.
private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
