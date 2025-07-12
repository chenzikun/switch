import Foundation

/// Nexus SDK 主类
public class NexusSDK {
    /// SDK 版本
    public static let version = "1.0.0"
    
    /// 单例实例
    public static let shared = NexusSDK()
    
    /// 相关服务
    private let authManager = AuthManager.shared
    private let configManager = ConfigManager.shared
    private let logger = Logger.shared
    
    /// 初始化状态
    private var isInitialized = false
    
    /// 私有构造函数
    private init() {}
    
    // MARK: - 公共方法
    
    /// 初始化SDK
    public func initialize(productId: String, config: SDKConfig) throws {
        guard !isInitialized else {
            throw AuthError.alreadyInitialized
        }
        
        // 配置并初始化认证管理器
        try authManager.initialize(productId: productId, config: config)
        
        // 设置初始化状态
        isInitialized = true
        
        logger.info("Nexus SDK 初始化完成: 版本=\(NexusSDK.version)")
    }
    
    /// 配置SDK
    public func configure(config: SDKConfig) {
        configManager.configure(with: config)
    }
    
    /// 检查是否已初始化
    private func checkInitialized() throws {
        guard isInitialized else {
            throw AuthError.notInitialized
        }
    }
}

// MARK: - 认证相关 API
extension NexusSDK {
    /// 获取当前认证状态
    public var isAuthenticated: Bool {
        return authManager.isAuthenticated
    }
    
    /// 获取当前登录用户
    public var currentUser: UserProfile? {
        return authManager.currentUser
    }
    
    /// 通过OAuth重定向流程登录
    public func login() -> AuthResult {
        do {
            try checkInitialized()
            return authManager.login()
        } catch {
            if let authError = error as? AuthError {
                return AuthResult.failure(error: authError)
            } else {
                return AuthResult.failure(error: .unknown(error.localizedDescription))
            }
        }
    }
    
    /// 使用用户名密码登录（内嵌式）
    public func loginWithCredentials(username: String, password: String, completion: @escaping (AuthResult) -> Void) {
        do {
            try checkInitialized()
            authManager.loginWithCredentials(username: username, password: password, completion: completion)
        } catch {
            if let authError = error as? AuthError {
                completion(AuthResult.failure(error: authError))
            } else {
                completion(AuthResult.failure(error: .unknown(error.localizedDescription)))
            }
        }
    }
    
    /// 登出
    public func logout(completion: @escaping (Bool) -> Void) {
        do {
            try checkInitialized()
            authManager.logout(completion: completion)
        } catch {
            completion(false)
        }
    }
    
    /// 处理认证重定向
    public func handleAuthRedirect(url: URL) -> AuthResult {
        do {
            try checkInitialized()
            return authManager.handleAuthRedirect(url: url)
        } catch {
            if let authError = error as? AuthError {
                return AuthResult.failure(error: authError)
            } else {
                return AuthResult.failure(error: .unknown(error.localizedDescription))
            }
        }
    }
}

// MARK: - 授权相关 API
extension NexusSDK {
    /// 检查是否拥有特定功能的权限
    public func hasFeature(_ featureName: String) -> Bool {
        do {
            try checkInitialized()
            return authManager.hasFeature(featureName)
        } catch {
            return false
        }
    }
    
    /// 获取订阅详情
    public func getSubscriptionDetails() -> AuthorizationResult? {
        do {
            try checkInitialized()
            return authManager.getSubscriptionDetails()
        } catch {
            return nil
        }
    }
}

// MARK: - 事件处理
extension NexusSDK: AuthManagerDelegate {
    /// 认证状态变更
    public func authManager(_ manager: AuthManager, didChangeAuthState event: AuthEvent) {
        switch event {
        case .loggedIn(let user):
            NotificationCenter.default.post(
                name: Notification.Name("NexusSDKAuthStateChanged"),
                object: self,
                userInfo: ["event": "loggedIn", "user": user]
            )
            
        case .loggedOut:
            NotificationCenter.default.post(
                name: Notification.Name("NexusSDKAuthStateChanged"),
                object: self,
                userInfo: ["event": "loggedOut"]
            )
            
        case .tokenRefreshed:
            NotificationCenter.default.post(
                name: Notification.Name("NexusSDKAuthStateChanged"),
                object: self,
                userInfo: ["event": "tokenRefreshed"]
            )
            
        case .error(let error):
            NotificationCenter.default.post(
                name: Notification.Name("NexusSDKAuthStateChanged"),
                object: self,
                userInfo: ["event": "error", "error": error]
            )
        }
    }
    
    /// 处理认证重定向
    public func authManager(_ manager: AuthManager, handleRedirectURL url: URL) -> Bool {
        // 默认实现，应用可以覆盖此方法自定义处理
        return true
    }
    
    /// 添加事件监听
    public func addAuthStateChangeListener(_ observer: Any, selector: Selector) {
        NotificationCenter.default.addObserver(
            observer,
            selector: selector,
            name: Notification.Name("NexusSDKAuthStateChanged"),
            object: nil
        )
    }
    
    /// 移除事件监听
    public func removeAuthStateChangeListener(_ observer: Any) {
        NotificationCenter.default.removeObserver(
            observer,
            name: Notification.Name("NexusSDKAuthStateChanged"),
            object: nil
        )
    }
} 