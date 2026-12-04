import Foundation
import UIKit

// MARK: - Keychain

enum Keychain {
    private static let service = "com.stiker.cheryremote.session"

    static func save(_ data: Data, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var attrs = query
        attrs[kSecValueData as String] = data
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attrs as CFDictionary, nil)
    }

    static func load(account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess else { return nil }
        return item as? Data
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - 模型

struct Session: Codable, Equatable {
    var accessToken: String
    var refreshToken: String?
    var tokenType: String?
    var expiresAt: Date

    var isExpired: Bool { Date() >= expiresAt.addingTimeInterval(-60) }
}

struct UserProfile: Equatable {
    var userId: String?
    var nickname: String?
    var avatar: String?
    var phone: String?
}

// MARK: - 认证服务

@MainActor
final class AuthService: ObservableObject {
    @Published var session: Session?
    @Published var profile: UserProfile?
    @Published var isBusy = false
    @Published var errorText: String?
    @Published var lastDebug = ""

    private let account = "chery.session.v1"
    private let api = APIClient.shared

    var isLoggedIn: Bool { session != nil }

    init() {
        restore()
    }

    // MARK: 持久化

    private func restore() {
        guard let data = Keychain.load(account: account),
              let s = try? JSONDecoder().decode(Session.self, from: data) else { return }
        session = s
        api.accessToken = s.accessToken
    }

    private func persist(_ s: Session) {
        session = s
        api.accessToken = s.accessToken
        if let data = try? JSONEncoder().encode(s) {
            Keychain.save(data, account: account)
        }
    }

    func logout() {
        session = nil
        profile = nil
        api.accessToken = nil
        Keychain.delete(account: account)
    }

    // MARK: 密码登录

    func login(phone: String, password: String) async throws {
        isBusy = true
        errorText = nil
        defer { isBusy = false }

        guard let encPhone = RSACrypto.encryptBase64(phone) else {
            throw APIError.transport("手机号加密失败")
        }
        guard let encPwd = RSACrypto.encryptBase64(password) else {
            throw APIError.transport("密码加密失败")
        }

        // 官方实现把 OAuth 参数拼在 query 上
        let query: [String: String] = [
            "client_id": Endpoints.clientId,
            "client_secret": Endpoints.clientSecret,
            "grant_type": "password",
            "username": encPhone,
            "password": encPwd
        ]

        let raw = try await api.get(Endpoints.oauthToken, base: Endpoints.uaa, query: query)
        lastDebug = String(describing: raw).prefix(400).description
        try applyToken(raw)
        await loadProfile()
    }

    // MARK: 短信验证码

    func sendSMSCode(phone: String) async throws {
        isBusy = true
        errorText = nil
        defer { isBusy = false }
        guard let encPhone = RSACrypto.encryptBase64(phone) else {
            throw APIError.transport("手机号加密失败")
        }
        _ = try await api.postForm(
            Endpoints.sendSmsCode,
            base: Endpoints.uaa,
            form: ["mobile": encPhone, "phone": encPhone, "type": "login"]
        )
    }

    func loginByCode(phone: String, code: String) async throws {
        isBusy = true
        errorText = nil
        defer { isBusy = false }

        guard let encPhone = RSACrypto.encryptBase64(phone) else {
            throw APIError.transport("手机号加密失败")
        }
        let raw = try await api.postForm(
            Endpoints.mobileCodeLogin,
            base: Endpoints.uaa,
            form: [
                "mobile": encPhone,
                "phone": encPhone,
                "code": code,
                "smsCode": code,
                "client_id": Endpoints.clientId,
                "client_secret": Endpoints.clientSecret
            ]
        )
        lastDebug = String(describing: raw).prefix(400).description
        try applyToken(raw)
        await loadProfile()
    }

    // MARK: 刷新

    func refreshIfNeeded() async {
        guard let s = session, s.isExpired, let rt = s.refreshToken else { return }
        do {
            let raw = try await api.postForm(
                Endpoints.refreshToken,
                base: Endpoints.uaa,
                form: [
                    "grant_type": "refresh_token",
                    "refresh_token": rt,
                    "client_id": Endpoints.clientId,
                    "client_secret": Endpoints.clientSecret
                ]
            )
            try applyToken(raw, fallbackRefresh: rt)
        } catch {
            logout()
        }
    }

    // MARK: 用户信息

    func loadProfile() async {
        guard session != nil else { return }
        do {
            let raw = try await api.get(Endpoints.userInfo)
            let obj = normalize(raw)
            profile = UserProfile(
                userId: obj.string("userId") ?? obj.string("id") ?? obj.string("accountId"),
                nickname: obj.string("nickName") ?? obj.string("nickname") ?? obj.string("userName"),
                avatar: obj.string("avatar") ?? obj.string("headImg") ?? obj.string("avatarUrl"),
                phone: obj.string("mobile") ?? obj.string("phone")
            )
        } catch {
            lastDebug += " | profile: \(error.localizedDescription)"
        }
    }

    // MARK: 内部

    private func normalize(_ raw: Any) -> [String: Any] {
        guard let dict = raw as? [String: Any] else { return [:] }
        if let data = dict["data"] as? [String: Any] { return data }
        return dict
    }

    private func applyToken(_ raw: Any, fallbackRefresh: String? = nil) throws {
        // 兼容两种结构：顶层直接返回 OAuth 字段，或包一层 data
        var dict: [String: Any] = (raw as? [String: Any]) ?? [:]
        if let data = dict["data"] as? [String: Any] { dict = data }
        if let nested = dict["token"] as? [String: Any] { dict = nested }

        guard let access = dict["access_token"] as? String
                ?? dict["accessToken"] as? String
                ?? dict["token"] as? String else {
            throw APIError.decoding("响应中找不到 access_token")
        }
        let refresh = dict["refresh_token"] as? String
            ?? dict["refreshToken"] as? String
            ?? fallbackRefresh
        let type = dict["token_type"] as? String ?? dict["tokenType"] as? String
        let expires = (dict["expires_in"] as? Int)
            ?? (dict["expiresIn"] as? Int)
            ?? Int(dict["expires_in"] as? String ?? "")
            ?? 3600

        persist(Session(
            accessToken: access,
            refreshToken: refresh,
            tokenType: type,
            expiresAt: Date().addingTimeInterval(TimeInterval(expires))
        ))
    }
}
