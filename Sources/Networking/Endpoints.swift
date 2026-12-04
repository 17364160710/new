import Foundation
import Security

enum Endpoints {
    // MARK: 网关
    static let uaa = "https://uaa2c.chery.cn"
    static let bff = "https://mobile-consumer-sapp.chery.cn"

    // MARK: 认证
    static let oauthToken       = "/auth/oauth/token"
    static let refreshToken     = "/api/v1/uaa/oauth/refresh-token"
    static let mobileCodeLogin  = "/api/v1/uaa/mobile/mobile-code-login"
    static let sendSmsCode      = "/api/v1/common/mobile/sms"
    static let clientSecretPath = "/api/v1/uaa/mobile/token/secret/app"

    // MARK: 用户与车辆（BFF）
    static let userInfo       = "/web/user/current/userInfo"
    static let vehicleList    = "/web/chery/car-service/v2/car-manage/list"
    static let carInfo        = "/web/chery/car-service/car-manage/getCarInfo"
    static let carDetail      = "/web/chery/car-service/v2/car-manage/detail-simple"
    static let tspVehicleInfo = "/web/chery/car-service/car-manage/getTspVehicleInfo"
    static let tspUserInfo    = "/web/chery/car-service/car-manage/getTSPUserinfoV2"
    static let tspSdkToken    = "/web/chery/car-service/v2/car-appsdk/getTspSdkToken"

    // MARK: OAuth 客户端（从官方 3.8.7 二进制中提取）
    static let clientId     = "cherygf"
    static let clientSecret = "WIuQftxcghmi7Oxs"

    /// 官方登录用 RSA 公钥（2048 位，X.509 SubjectPublicKeyInfo）
    static let rsaPublicKey = """
    MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAk3/5ng90R/A2h+UdUZzgOWLX7lj5gPsEEF4SpSUw5zB/NqZB834XYhjjEEah0I7Oq5wqj0c3D/FF2XBRgSqYEiFJe6xqMPdS6Heto0fm09xyqj1yGF52CwOdRk9QcWV47/fqf9cl7z+tCTEWJqOS2FUI5XC+zktJCsO6/3Ru2oZiF34JfwaSVDbPDjoU1aoefKh/4XvvwGbCWBs+Rm5LjIPATl7CLKFABYLAGjkSPkX6VZCPtu9pgeIJkllO2ZcMNJZoU+Ot0X06Drir6gh/Ba54B7lgLjggG8Dxo5SEXrLHKoAX5XB0x3+4oKtrQ6LjDQwS3YU6qww2pnfhI2htMQIDAQAB
    """
}

/// RSA-2048 PKCS#1 v1.5 加密，用 Security 框架原生实现，无第三方依赖。
enum RSACrypto {
    static func encryptBase64(_ plain: String, publicKeyBase64: String = Endpoints.rsaPublicKey) -> String? {
        guard let cipher = encrypt(plain, publicKeyBase64: publicKeyBase64) else { return nil }
        return cipher.base64EncodedString()
    }

    static func encrypt(_ plain: String, publicKeyBase64: String) -> Data? {
        let trimmed = publicKeyBase64
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard let der = Data(base64Encoded: trimmed) else { return nil }

        let attrs: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass: kSecAttrKeyClassPublic,
            kSecAttrKeySizeInBits: 2048
        ]
        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateWithData(der as CFData, attrs as CFDictionary, &error) else {
            return nil
        }
        guard let plainData = plain.data(using: .utf8) else { return nil }
        guard let encrypted = SecKeyCreateEncryptedData(
            key,
            .rsaEncryptionPKCS1,
            plainData as CFData,
            &error
        ) else {
            return nil
        }
        return encrypted as Data
    }
}
