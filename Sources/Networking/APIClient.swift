import Foundation
import UIKit

enum APIError: LocalizedError {
    case transport(String)
    case http(Int, String?)
    case business(Int, String)
    case decoding(String)
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .transport(let m):   return "网络不可用：\(m)"
        case .http(let c, let b): return "服务端 \(c)\(b.map { " · \($0)" } ?? "")"
        case .business(let c, let m): return "\(m)（\(c)）"
        case .decoding(let m):    return "数据解析失败：\(m)"
        case .unauthorized:       return "登录已过期，请重新登录"
        }
    }
}

/// 通用 HTTP 客户端。返回解析后的 JSON（Any），由上层映射为模型。
final class APIClient {
    static let shared = APIClient()

    var accessToken: String?
    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 18
        cfg.timeoutIntervalForResource = 30
        cfg.httpAdditionalHeaders = [
            "Accept": "application/json, text/plain, */*",
            "User-Agent": "CheryRemote/1.0 (iPhone; iOS \(UIDevice.current.systemVersion))"
        ]
        session = URLSession(configuration: cfg)
    }

    func get(_ path: String, base: String = Endpoints.bff, query: [String: String]? = nil, token: String? = nil) async throws -> Any {
        try await send("GET", path: path, base: base, query: query, token: token)
    }

    func postForm(_ path: String, base: String = Endpoints.bff, form: [String: String], token: String? = nil, extraHeaders: [String: String] = [:]) async throws -> Any {
        try await send("POST", path: path, base: base, form: form, token: token, extraHeaders: extraHeaders)
    }

    func postJSON(_ path: String, base: String = Endpoints.bff, json: [String: Any], token: String? = nil) async throws -> Any {
        try await send("POST", path: path, base: base, json: json, token: token)
    }

    // MARK: - 核心

    private func send(
        _ method: String,
        path: String,
        base: String,
        query: [String: String]? = nil,
        form: [String: String]? = nil,
        json: [String: Any]? = nil,
        token: String? = nil,
        extraHeaders: [String: String] = [:]
    ) async throws -> Any {
        let normalizedPath = path.hasPrefix("/") ? path : "/" + path
        guard var comps = URLComponents(string: base + normalizedPath) else {
            throw APIError.transport("非法 URL")
        }
        if let query = query, !query.isEmpty {
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = comps.url else { throw APIError.transport("非法 URL") }

        var req = URLRequest(url: url)
        req.httpMethod = method
        for (k, v) in extraHeaders { req.setValue(v, forHTTPHeaderField: k) }

        if let tk = token ?? accessToken, !tk.isEmpty {
            req.setValue("Bearer \(tk)", forHTTPHeaderField: "Authorization")
        }

        if let form = form {
            req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            req.httpBody = form
                .map { "\(escape($0.key))=\(escape($0.value))" }
                .joined(separator: "&")
                .data(using: .utf8)
        } else if let json = json {
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: json)
        }

        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await session.data(for: req)
        } catch {
            throw APIError.transport(error.localizedDescription)
        }

        guard let http = resp as? HTTPURLResponse else {
            throw APIError.transport("无响应")
        }

        let text = String(data: data, encoding: .utf8)
        let parsed: Any? = {
            guard let d = data as Data?, !d.isEmpty else { return nil }
            return try? JSONSerialization.jsonObject(with: d)
        }()

        if http.statusCode == 401 {
            throw APIError.unauthorized
        }
        if !(200...299).contains(http.statusCode) {
            throw APIError.http(http.statusCode, businessMessage(in: parsed) ?? text?.prefix(160).description)
        }

        guard let obj = parsed else {
            throw APIError.decoding("响应不是 JSON")
        }

        // 统一业务码校验：常见 {code|status|result: 0/200}
        if let dict = obj as? [String: Any] {
            let codeKeys = ["code", "status", "result", "retCode", "errorCode"]
            for key in codeKeys {
                if let raw = dict[key] {
                    let n = intValue(raw)
                    if let n = n, n != 0, n != 200, n != 20000 {
                        let msg = businessMessage(in: obj) ?? "请求失败"
                        throw APIError.business(n, msg)
                    }
                    break
                }
            }
        }
        return obj
    }

    private func intValue(_ raw: Any) -> Int? {
        if let n = raw as? Int { return n }
        if let s = raw as? String { return Int(s) }
        if let b = raw as? Bool { return b ? 0 : 1 }
        return nil
    }

    private func businessMessage(in obj: Any?) -> String? {
        guard let dict = obj as? [String: Any] else { return nil }
        for key in ["message", "msg", "error_description", "errorMessage", "errMsg", "detail"] {
            if let s = dict[key] as? String, !s.isEmpty { return s }
        }
        return nil
    }

    private func escape(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }
}

/// 从任意 JSON 里安全取嵌套值，避免到处都是 as? 链
extension Dictionary where Key == String, Value == Any {
    func dig(_ keys: String...) -> Any? {
        var cur: Any = self
        for k in keys {
            guard let d = cur as? [String: Any], let next = d[k] else { return nil }
            cur = next
        }
        return cur
    }

    func string(_ keys: String...) -> String? {
        var cur: Any? = self
        for k in keys {
            guard let d = cur as? [String: Any] else { return nil }
            cur = d[k]
        }
        if let s = cur as? String { return s }
        if let n = cur as? NSNumber { return n.stringValue }
        return nil
    }

    func int(_ keys: String...) -> Int? {
        var cur: Any? = self
        for k in keys {
            guard let d = cur as? [String: Any] else { return nil }
            cur = d[k]
        }
        if let i = cur as? Int { return i }
        if let s = cur as? String { return Int(s) }
        if let d = cur as? Double { return Int(d) }
        return nil
    }
}
