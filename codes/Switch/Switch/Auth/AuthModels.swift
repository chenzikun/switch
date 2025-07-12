import Foundation

/// 认证结果
public struct AuthResult {
    public let success: Bool
    public let user: UserProfile?
    public let error: AuthError?
    
    public init(success: Bool, user: UserProfile? = nil, error: AuthError? = nil) {
        self.success = success
        self.user = user
        self.error = error
    }
    
    public static func success(user: UserProfile) -> AuthResult {
        return AuthResult(success: true, user: user, error: nil)
    }
    
    public static func failure(error: AuthError) -> AuthResult {
        return AuthResult(success: false, user: nil, error: error)
    }
}

/// 用户资料
public struct UserProfile: Codable {
    public let id: String
    public let email: String
    public let name: String
    public let avatar: String?
    
    public init(id: String, email: String, name: String, avatar: String? = nil) {
        self.id = id
        self.email = email
        self.name = name
        self.avatar = avatar
    }
}

/// 认证错误
public enum AuthError: Error {
    case notInitialized
    case alreadyInitialized
    case invalidCredentials
    case invalidState
    case invalidGrant
    case invalidToken
    case tokenExpired
    case noToken
    case invalidResponse
    case serverError(String)
    case networkError(Error)
    case decodingError(Error)
    case storageError(Error)
    case userCancelled
    case unknown(String)
    
    public var localizedDescription: String {
        switch self {
        case .notInitialized:
            return "SDK未初始化"
        case .alreadyInitialized:
            return "SDK已初始化"
        case .invalidCredentials:
            return "无效的用户凭据"
        case .invalidState:
            return "无效的状态值"
        case .invalidGrant:
            return "无效的授权码"
        case .invalidToken:
            return "无效的令牌"
        case .tokenExpired:
            return "令牌已过期"
        case .noToken:
            return "未找到令牌"
        case .invalidResponse:
            return "无效的响应数据"
        case .serverError(let message):
            return "服务器错误: \(message)"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .decodingError(let error):
            return "数据解码错误: \(error.localizedDescription)"
        case .storageError(let error):
            return "存储错误: \(error.localizedDescription)"
        case .userCancelled:
            return "用户取消操作"
        case .unknown(let message):
            return "未知错误: \(message)"
        }
    }
}

/// 令牌响应
struct TokenResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let tokenType: String
}

/// 令牌信息
struct TokenInfo: Codable {
    let accessToken: String
    let refreshToken: String
    let expiryDate: Date
    
    init(accessToken: String, refreshToken: String, expiresIn: Int) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiryDate = Date().addingTimeInterval(TimeInterval(expiresIn))
    }
    
    var isExpired: Bool {
        return Date() >= expiryDate
    }
}

/// 认证事件
public enum AuthEvent {
    case loggedIn(UserProfile)
    case loggedOut
    case tokenRefreshed
    case error(AuthError)
}

/// 授权状态
public struct AuthorizationResult {
    public let authorized: Bool
    public let subscriptionStatus: SubscriptionStatus
    public let plan: String?
    public let features: [String]
    public let expiresAt: Date?
    public let error: AuthError?
    
    public init(
        authorized: Bool,
        subscriptionStatus: SubscriptionStatus,
        plan: String? = nil,
        features: [String] = [],
        expiresAt: Date? = nil,
        error: AuthError? = nil
    ) {
        self.authorized = authorized
        self.subscriptionStatus = subscriptionStatus
        self.plan = plan
        self.features = features
        self.expiresAt = expiresAt
        self.error = error
    }
}

/// 订阅状态
public enum SubscriptionStatus: String, Codable {
    case active = "active"
    case trialing = "trialing"
    case expired = "expired"
    case canceled = "canceled"
    case none = "none"
}

/// 授权数据
struct AuthorizationData: Codable {
    let status: String
    let plan: String?
    let features: [String]
    let expiresAt: String?
    
    var subscriptionStatus: SubscriptionStatus {
        return SubscriptionStatus(rawValue: status) ?? .none
    }
    
    var expirationDate: Date? {
        guard let expiresAt = expiresAt else { return nil }
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: expiresAt)
    }
} 