import Foundation

/// 配置管理器错误
public enum ConfigError: Error {
    case invalidConfiguration
    case missingRequiredParameter(String)
}

/// SDK配置
public struct SDKConfig {
    public let apiBaseUrl: String
    public let authRedirectUri: String
    public let productId: String
    public let storageStrategy: StorageStrategy
    public let logLevel: LogLevel
    
    public init(
        apiBaseUrl: String,
        authRedirectUri: String,
        productId: String,
        storageStrategy: StorageStrategy = .secureEnclave,
        logLevel: LogLevel = .info
    ) throws {
        guard !apiBaseUrl.isEmpty else {
            throw ConfigError.missingRequiredParameter("apiBaseUrl")
        }
        
        guard !authRedirectUri.isEmpty else {
            throw ConfigError.missingRequiredParameter("authRedirectUri")
        }
        
        guard !productId.isEmpty else {
            throw ConfigError.missingRequiredParameter("productId")
        }
        
        self.apiBaseUrl = apiBaseUrl
        self.authRedirectUri = authRedirectUri
        self.productId = productId
        self.storageStrategy = storageStrategy
        self.logLevel = logLevel
    }
}

/// 配置管理器协议
public protocol ConfigManagerProtocol {
    var config: SDKConfig? { get }
    
    func configure(with config: SDKConfig)
    func getAPIURL(path: String) -> URL?
    func getRedirectURI() -> String?
    func getProductId() -> String?
    func isConfigured() -> Bool
    func reset()
}

/// 配置管理器实现
public class ConfigManager: ConfigManagerProtocol {
    public static let shared = ConfigManager()
    
    private let logger = Logger.shared
    private(set) public var config: SDKConfig?
    
    private init() {}
    
    /// 配置SDK
    public func configure(with config: SDKConfig) {
        self.config = config
        logger.setLogLevel(config.logLevel)
        logger.info("SDK配置已完成: API=\(config.apiBaseUrl), Product=\(config.productId)")
    }
    
    /// 获取API URL
    public func getAPIURL(path: String) -> URL? {
        guard let config = config else { return nil }
        
        var urlString = config.apiBaseUrl
        if !urlString.hasSuffix("/") && !path.hasPrefix("/") {
            urlString += "/"
        }
        urlString += path
        
        return URL(string: urlString)
    }
    
    /// 获取重定向URI
    public func getRedirectURI() -> String? {
        return config?.authRedirectUri
    }
    
    /// 获取产品ID
    public func getProductId() -> String? {
        return config?.productId
    }
    
    /// 检查是否已配置
    public func isConfigured() -> Bool {
        return config != nil
    }
    
    /// 重置配置
    public func reset() {
        config = nil
        logger.info("SDK配置已重置")
    }
}

// MARK: - 常量

/// SDK常量
public struct SDKConstants {
    /// 验证服务端点
    public struct AuthEndpoints {
        public static let authorize = "oauth/authorize"
        public static let token = "oauth/token"
        public static let userInfo = "api/v1/user"
        public static let logout = "oauth/logout"
    }
    
    /// 授权服务端点
    public struct LicenseEndpoints {
        public static let verify = "api/v1/license/verify"
        public static let status = "api/v1/license/status"
    }
    
    /// 存储键
    public struct StorageKeys {
        public static let accessToken = "auth.access_token"
        public static let refreshToken = "auth.refresh_token"
        public static let accessTokenExpiry = "auth.access_token_expiry"
        public static let userProfile = "auth.user_profile"
        public static let licenseData = "auth.license_data"
    }
}

/// 认证相关常量
public struct AuthConstants {
    public static let authorizationHeader = "Authorization"
    public static let bearerPrefix = "Bearer "
} 