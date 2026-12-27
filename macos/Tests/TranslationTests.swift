import Foundation

private final class MockAPI: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let url = request.url!
        let stream = url.path == "/stream"
        let response = HTTPURLResponse(url: url, statusCode: url.path == "/error" ? 401 : 200,
            httpVersion: nil, headerFields: ["Content-Type": stream ? "text/event-stream" : "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        let payload = stream ? """
        data: {"choices":[{"delta":{"content":"你"}}]}

        data: {"choices":[{"delta":{"content":"好"}}]}

        data: [DONE]

        """ : #"{"choices":[{"message":{"content":[{"text":"你"},{"text":"好"}]}}]}"#
        client?.urlProtocol(self, didLoad: Data(payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@main
struct TranslationTests {
    @MainActor static func main() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockAPI.self]
        let translator = try Translator(script: URL(fileURLWithPath: "../core.js"), configuration: configuration)
        let settings = Settings()
        let url = try translator.endpoint(settings)
        precondition(url.absoluteString == "https://api.deepseek.com/chat/completions")

        func body(_ request: URLRequest) throws -> [String: Any] {
            precondition(request.httpMethod == "POST")
            precondition(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-key")
            return try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
        }
        func prompt(_ body: [String: Any]) -> String {
            (body["messages"] as! [[String: String]])[0]["content"]!
        }
        let selected = try body(translator.request(settings, key: "test-key", text: "apple", manual: false))
        precondition(prompt(selected) == "请将下面这段文字翻译成简体中文，只输出译文。")
        precondition(selected["model"] as? String == "deepseek-v4-flash")
        precondition(selected["stream"] as? Bool == true)
        precondition((selected["thinking"] as? [String: String])?["type"] == "disabled")
        let word = try body(translator.request(settings, key: "test-key", text: "apple", manual: true))
        precondition(prompt(word).contains("国际音标"))

        var custom = Settings(custom: true, endpoint: "https://example.test/chat/completions", customModel: "test")
        let chinese = try body(translator.request(custom, key: "test-key", text: "中文", manual: true))
        precondition(prompt(chinese).contains("翻译成英文") && chinese["thinking"] == nil)
        for invalid in ["", "file:///tmp/file", "http://example.test", "https://user:key@example.test"] {
            custom.endpoint = invalid
            precondition((try? translator.endpoint(custom)) == nil)
        }
        for path in ["stream", "json", "error"] {
            custom.endpoint = "https://example.test/" + path
            let request = try translator.request(custom, key: "test-key", text: "hello", manual: false)
            var results: [String] = []
            do {
                try await translator.translate(request) { results.append($0) }
                precondition(path != "error")
                precondition(results == (path == "stream" ? ["你", "你好"] : ["你好"]))
            } catch {
                precondition(path == "error" && error.localizedDescription.contains("401"))
            }
        }
        print("macOS translation tests passed")
    }
}
