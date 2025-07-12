import Foundation
import AuthenticationServices
import AppKit

/// 认证管理器委托协议
public protocol AuthManagerDelegate: AnyObject {
    /// 认证状态变更
    func authManager(_ manager: AuthManager, didChangeAuthState event: AuthEvent)
    
    /// 处理认证重定向
    func authManager(_ manager: AuthManager, handleRedirectURL url: URL) -> Bool
}

/// 认证管理器协议
public protocol AuthManagerProtocol {
    var delegate: AuthManagerDelegate? { get set }
    var isAuthenticated: Bool { get }
    var currentUser: UserProfile? { get }
    
    func initialize(productId: String, config: SDKConfig) throws
    func login() -> AuthResult
    func loginWithCredentials(username: String, password: String, completion: @escaping (AuthResult) -> Void)
    func logout(completion: @escaping (Bool) -> Void)
    func handleAuthRedirect(url: URL) -> AuthResult
    func refreshTokenIfNeeded(completion: @escaping (Bool) -> Void)
    func getAccessToken(completion: @escaping (Result<String, AuthError>) -> Void)
}

/// 认证管理器
public class AuthManager: NSObject, AuthManagerProtocol {
    /// 共享实例
    public static let shared = AuthManager()
    
    /// 委托
    public weak var delegate: AuthManagerDelegate?
    
    /// 相关服务
    private let configManager = ConfigManager.shared
    private let storageManager = StorageManager.shared
    private let networkManager = NetworkManager.shared
    private let logger = Logger.shared
    
    /// 状态变量
    private var authSession: ASWebAuthenticationSession?
    private var isInitialized = false
    private var _currentUser: UserProfile?
    private var tokenRefreshInProgress = false
    
    /// 初始化（私有构造函数）
    private override init() {
        super.init()
    }
    
    /// 当前认证状态
    public var isAuthenticated: Bool {
        if _currentUser != nil { return true }
        
        do {
            let tokenInfo: TokenInfo = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.accessToken)
            return !tokenInfo.isExpired
        } catch {
            return false
        }
    }
    
    /// 当前登录用户
    public var currentUser: UserProfile? {
        if let user = _currentUser { return user }
        
        do {
            _currentUser = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.userProfile)
            return _currentUser
        } catch {
            return nil
        }
    }
    
    // MARK: - 公共方法
    
    /// 初始化SDK
    public func initialize(productId: String, config: SDKConfig) throws {
        guard !isInitialized else {
            throw AuthError.alreadyInitialized
        }
        
        // 配置SDK
        configManager.configure(with: config)
        
        // 设置初始化状态
        isInitialized = true
        
        // 尝试加载当前用户
        _ = currentUser
        
        logger.info("AuthManager 初始化完成: 产品ID=\(productId)")
    }
    
    /// 通过OAuth重定向流程登录
    public func login() -> AuthResult {
        guard isInitialized else {
            return AuthResult.failure(error: .notInitialized)
        }
        
        guard let apiBaseUrl = configManager.config?.apiBaseUrl,
              let redirectURI = configManager.getRedirectURI(),
              let productId = configManager.getProductId() else {
            return AuthResult.failure(error: .notInitialized)
        }
        
        // 生成随机状态值
        let state = UUID().uuidString
        
        // 构建授权URL
        var urlComponents = URLComponents(string: "\(apiBaseUrl)/\(SDKConstants.AuthEndpoints.authorize)")
        urlComponents?.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: productId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "scope", value: "profile")
        ]
        
        guard let authURL = urlComponents?.url else {
            return AuthResult.failure(error: .unknown("无法创建授权URL"))
        }
        
        // 创建并开始认证会话
        let semaphore = DispatchSemaphore(value: 0)
        var authResult: AuthResult = AuthResult.failure(error: .unknown("身份验证会话未完成"))
        
        authSession = ASWebAuthenticationSession(url: authURL, callbackURLScheme: redirectURI.components(separatedBy: "://").first) { callbackURL, error in
            defer { semaphore.signal() }
            
            if let error = error {
                self.logger.error("认证会话错误: \(error.localizedDescription)")
                
                // 用户取消
                if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                    authResult = AuthResult.failure(error: .userCancelled)
                } else {
                    authResult = AuthResult.failure(error: .networkError(error))
                }
                return
            }
            
            guard let callbackURL = callbackURL else {
                authResult = AuthResult.failure(error: .unknown("无回调URL"))
                return
            }
            
            // 处理重定向URL
            authResult = self.handleAuthRedirect(url: callbackURL)
            
            // 如果委托存在，则通知
            if let delegate = self.delegate {
                _ = delegate.authManager(self, handleRedirectURL: callbackURL)
            }
        }
        
        // 设置显示上下文
        authSession?.presentationContextProvider = self
        
        // 启动认证会话
        authSession?.start()
        
        // 等待认证会话完成
        _ = semaphore.wait(timeout: .distantFuture)
        
        return authResult
    }
    
    /// 使用用户名密码登录（内嵌式）
    public func loginWithCredentials(username: String, password: String, completion: @escaping (AuthResult) -> Void) {
        guard isInitialized else {
            completion(AuthResult.failure(error: .notInitialized))
            return
        }
        
        guard let url = configManager.getAPIURL(path: SDKConstants.AuthEndpoints.token),
              let productId = configManager.getProductId() else {
            completion(AuthResult.failure(error: .notInitialized))
            return
        }
        
        // 构建请求参数
        let parameters: [String: String] = [
            "grant_type": "password",
            "username": username,
            "password": password,
            "client_id": productId
        ]
        
        // 创建请求体
        guard let body = try? JSONEncoder().encode(parameters) else {
            completion(AuthResult.failure(error: .unknown("无法编码请求参数")))
            return
        }
        
        // 发送请求
        networkManager.post(url: url, body: body) { [weak self] response in
            guard let self = self else { return }
            
            if let error = response.error {
                let authError = AuthError.networkError(error)
                completion(AuthResult.failure(error: authError))
                return
            }
            
            guard let data = response.data else {
                completion(AuthResult.failure(error: .invalidResponse))
                return
            }
            
            // 解析令牌响应
            do {
                let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
                
                // 保存令牌
                try self.saveTokens(
                    accessToken: tokenResponse.accessToken,
                    refreshToken: tokenResponse.refreshToken,
                    expiresIn: tokenResponse.expiresIn
                )
                
                // 获取用户信息
                self.fetchUserProfile { result in
                    switch result {
                    case .success(let user):
                        // 保存用户资料
                        self._currentUser = user
                        do {
                            try self.storageManager.saveCodable(user, forKey: SDKConstants.StorageKeys.userProfile)
                        } catch {
                            self.logger.error("保存用户资料失败: \(error.localizedDescription)")
                        }
                        
                        // 通知委托
                        self.delegate?.authManager(self, didChangeAuthState: .loggedIn(user))
                        
                        completion(AuthResult.success(user: user))
                    case .failure(let error):
                        completion(AuthResult.failure(error: error))
                    }
                }
            } catch {
                self.logger.error("解析令牌响应失败: \(error.localizedDescription)")
                completion(AuthResult.failure(error: .decodingError(error)))
            }
        }
    }
    
    /// 登出
    public func logout(completion: @escaping (Bool) -> Void) {
        guard isInitialized else {
            completion(false)
            return
        }
        
        // 尝试在服务端注销
        if let accessToken = try? getStoredAccessToken(), let url = configManager.getAPIURL(path: SDKConstants.AuthEndpoints.logout) {
            let headers = [
                AuthConstants.authorizationHeader: "\(AuthConstants.bearerPrefix)\(accessToken)"
            ]
            
            networkManager.post(url: url, headers: headers, body: nil) { _ in
                // 即使服务端请求失败，我们也会清除本地令牌
                self.clearAuthData()
                self.delegate?.authManager(self, didChangeAuthState: .loggedOut)
                completion(true)
            }
        } else {
            // 如果没有令牌或无法构建URL，只清除本地数据
            clearAuthData()
            delegate?.authManager(self, didChangeAuthState: .loggedOut)
            completion(true)
        }
    }
    
    /// 处理认证重定向
    public func handleAuthRedirect(url: URL) -> AuthResult {
        guard isInitialized else {
            return AuthResult.failure(error: .notInitialized)
        }
        
        logger.debug("处理认证重定向: \(url)")
        
        // 解析URL组件
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return AuthResult.failure(error: .invalidResponse)
        }
        
        // 检查错误参数
        if let errorParam = components.queryItems?.first(where: { $0.name == "error" })?.value {
            let errorDescription = components.queryItems?.first(where: { $0.name == "error_description" })?.value ?? "未知错误"
            logger.error("认证错误: \(errorParam) - \(errorDescription)")
            return AuthResult.failure(error: .serverError(errorDescription))
        }
        
        // 获取授权码
        guard let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            return AuthResult.failure(error: .invalidResponse)
        }
        
        // 使用授权码交换令牌
        let semaphore = DispatchSemaphore(value: 0)
        var exchangeResult: AuthResult = AuthResult.failure(error: .unknown("令牌交换未完成"))
        
        exchangeAuthCode(code) { result in
            exchangeResult = result
            semaphore.signal()
        }
        
        _ = semaphore.wait(timeout: .distantFuture)
        return exchangeResult
    }
    
    /// 如果需要则刷新令牌
    public func refreshTokenIfNeeded(completion: @escaping (Bool) -> Void) {
        guard isInitialized else {
            completion(false)
            return
        }
        
        // 检查是否已有刷新操作在进行中
        if tokenRefreshInProgress {
            logger.debug("令牌刷新操作已在进行中")
            completion(false)
            return
        }
        
        do {
            // 获取存储的令牌信息
            let tokenInfo: TokenInfo = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.accessToken)
            
            // 检查令牌是否过期或即将过期（5分钟内）
            let expiryBuffer = 5 * 60.0 // 5分钟
            let isExpiringSoon = Date().addingTimeInterval(expiryBuffer) >= tokenInfo.expiryDate
            
            if isExpiringSoon {
                // 刷新令牌
                refreshToken(tokenInfo.refreshToken) { success in
                    completion(success)
                }
            } else {
                // 令牌有效
                completion(true)
            }
        } catch {
            logger.error("获取令牌信息失败: \(error.localizedDescription)")
            completion(false)
        }
    }
    
    /// 获取访问令牌
    public func getAccessToken(completion: @escaping (Result<String, AuthError>) -> Void) {
        guard isInitialized else {
            completion(.failure(.notInitialized))
            return
        }
        
        do {
            let tokenInfo: TokenInfo = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.accessToken)
            
            // 检查令牌是否过期
            if tokenInfo.isExpired {
                // 令牌已过期，尝试刷新
                refreshToken(tokenInfo.refreshToken) { [weak self] success in
                    guard let self = self else { return }
                    
                    if success {
                        do {
                            // 获取刷新后的令牌
                            let newToken = try self.getStoredAccessToken()
                            completion(.success(newToken))
                        } catch {
                            completion(.failure(.storageError(error)))
                        }
                    } else {
                        completion(.failure(.tokenExpired))
                    }
                }
            } else {
                // 令牌有效
                completion(.success(tokenInfo.accessToken))
            }
        } catch {
            completion(.failure(.noToken))
        }
    }
    
    // MARK: - 私有辅助方法
    
    /// 使用授权码交换令牌
    private func exchangeAuthCode(_ code: String, completion: @escaping (AuthResult) -> Void) {
        guard let url = configManager.getAPIURL(path: SDKConstants.AuthEndpoints.token),
              let productId = configManager.getProductId(),
              let redirectURI = configManager.getRedirectURI() else {
            completion(AuthResult.failure(error: .notInitialized))
            return
        }
        
        // 构建请求参数
        let parameters: [String: String] = [
            "grant_type": "authorization_code",
            "code": code,
            "client_id": productId,
            "redirect_uri": redirectURI
        ]
        
        // 创建请求体
        guard let body = try? JSONEncoder().encode(parameters) else {
            completion(AuthResult.failure(error: .unknown("无法编码请求参数")))
            return
        }
        
        // 发送令牌请求
        networkManager.post(url: url, body: body) { [weak self] response in
            guard let self = self else { return }
            
            if let error = response.error {
                let authError = AuthError.networkError(error)
                completion(AuthResult.failure(error: authError))
                return
            }
            
            guard (200...299).contains(response.statusCode) else {
                if response.statusCode == 400 {
                    completion(AuthResult.failure(error: .invalidGrant))
                } else {
                    let errorMessage = response.data.flatMap { String(data: $0, encoding: .utf8) } ?? "服务器错误"
                    completion(AuthResult.failure(error: .serverError(errorMessage)))
                }
                return
            }
            
            guard let data = response.data else {
                completion(AuthResult.failure(error: .invalidResponse))
                return
            }
            
            // 解析令牌响应
            do {
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                let tokenResponse = try decoder.decode(TokenResponse.self, from: data)
                
                // 保存令牌
                try self.saveTokens(
                    accessToken: tokenResponse.accessToken,
                    refreshToken: tokenResponse.refreshToken,
                    expiresIn: tokenResponse.expiresIn
                )
                
                // 获取用户信息
                self.fetchUserProfile { result in
                    switch result {
                    case .success(let user):
                        // 保存用户资料
                        self._currentUser = user
                        do {
                            try self.storageManager.saveCodable(user, forKey: SDKConstants.StorageKeys.userProfile)
                        } catch {
                            self.logger.error("保存用户资料失败: \(error.localizedDescription)")
                        }
                        
                        // 通知委托
                        self.delegate?.authManager(self, didChangeAuthState: .loggedIn(user))
                        
                        completion(AuthResult.success(user: user))
                    case .failure(let error):
                        completion(AuthResult.failure(error: error))
                    }
                }
            } catch {
                self.logger.error("解析令牌响应失败: \(error.localizedDescription)")
                completion(AuthResult.failure(error: .decodingError(error)))
            }
        }
    }
    
    /// 刷新令牌
    private func refreshToken(_ refreshToken: String, completion: @escaping (Bool) -> Void) {
        guard !tokenRefreshInProgress else {
            logger.debug("令牌刷新操作已在进行中")
            completion(false)
            return
        }
        
        tokenRefreshInProgress = true
        
        guard let url = configManager.getAPIURL(path: SDKConstants.AuthEndpoints.token),
              let productId = configManager.getProductId() else {
            tokenRefreshInProgress = false
            completion(false)
            return
        }
        
        // 构建请求参数
        let parameters: [String: String] = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": productId
        ]
        
        // 创建请求体
        guard let body = try? JSONEncoder().encode(parameters) else {
            tokenRefreshInProgress = false
            completion(false)
            return
        }
        
        // 发送令牌刷新请求
        networkManager.post(url: url, body: body) { [weak self] response in
            guard let self = self else { return }
            defer { self.tokenRefreshInProgress = false }
            
            if let error = response.error {
                self.logger.error("令牌刷新错误: \(error.localizedDescription)")
                completion(false)
                return
            }
            
            guard (200...299).contains(response.statusCode) else {
                if response.statusCode == 400 {
                    self.logger.error("刷新令牌无效，需要重新登录")
                    self.clearAuthData()
                    self.delegate?.authManager(self, didChangeAuthState: .error(.tokenExpired))
                } else {
                    let errorMessage = response.data.flatMap { String(data: $0, encoding: .utf8) } ?? "服务器错误"
                    self.logger.error("令牌刷新失败: \(errorMessage)")
                }
                completion(false)
                return
            }
            
            guard let data = response.data else {
                self.logger.error("令牌刷新响应无数据")
                completion(false)
                return
            }
            
            // 解析令牌响应
            do {
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                let tokenResponse = try decoder.decode(TokenResponse.self, from: data)
                
                // 保存新令牌
                try self.saveTokens(
                    accessToken: tokenResponse.accessToken,
                    refreshToken: tokenResponse.refreshToken,
                    expiresIn: tokenResponse.expiresIn
                )
                
                // 通知委托令牌已刷新
                self.delegate?.authManager(self, didChangeAuthState: .tokenRefreshed)
                
                self.logger.info("令牌刷新成功")
                completion(true)
            } catch {
                self.logger.error("解析令牌刷新响应失败: \(error.localizedDescription)")
                completion(false)
            }
        }
    }
    
    /// 获取用户资料
    private func fetchUserProfile(completion: @escaping (Result<UserProfile, AuthError>) -> Void) {
        guard let url = configManager.getAPIURL(path: SDKConstants.AuthEndpoints.userInfo) else {
            completion(.failure(.notInitialized))
            return
        }
        
        // 获取访问令牌
        do {
            let accessToken = try getStoredAccessToken()
            let headers = [AuthConstants.authorizationHeader: "\(AuthConstants.bearerPrefix)\(accessToken)"]
            
            // 请求用户资料
            networkManager.get(url: url, headers: headers) { [weak self] response in
                guard let self = self else { return }
                
                if let error = response.error {
                    self.logger.error("获取用户资料错误: \(error.localizedDescription)")
                    completion(.failure(.networkError(error)))
                    return
                }
                
                guard (200...299).contains(response.statusCode) else {
                    if response.statusCode == 401 {
                        self.logger.error("获取用户资料失败: 令牌无效")
                        completion(.failure(.invalidToken))
                    } else {
                        let errorMessage = response.data.flatMap { String(data: $0, encoding: .utf8) } ?? "服务器错误"
                        self.logger.error("获取用户资料失败: \(errorMessage)")
                        completion(.failure(.serverError(errorMessage)))
                    }
                    return
                }
                
                guard let data = response.data else {
                    self.logger.error("获取用户资料响应无数据")
                    completion(.failure(.invalidResponse))
                    return
                }
                
                // 解析用户资料
                do {
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    let user = try decoder.decode(UserProfile.self, from: data)
                    self.logger.info("获取用户资料成功: \(user.name)")
                    completion(.success(user))
                } catch {
                    self.logger.error("解析用户资料失败: \(error.localizedDescription)")
                    completion(.failure(.decodingError(error)))
                }
            }
        } catch {
            logger.error("获取访问令牌失败: \(error.localizedDescription)")
            completion(.failure(.noToken))
        }
    }
    
    /// 保存令牌
    private func saveTokens(accessToken: String, refreshToken: String, expiresIn: Int) throws {
        // 创建令牌信息
        let tokenInfo = TokenInfo(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresIn: expiresIn
        )
        
        // 保存令牌信息
        try storageManager.saveCodable(tokenInfo, forKey: SDKConstants.StorageKeys.accessToken)
        logger.debug("令牌已保存，有效期至: \(tokenInfo.expiryDate)")
    }
    
    /// 获取存储的访问令牌
    private func getStoredAccessToken() throws -> String {
        let tokenInfo: TokenInfo = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.accessToken)
        return tokenInfo.accessToken
    }
    
    /// 清除认证数据
    private func clearAuthData() {
        do {
            try storageManager.removeItem(forKey: SDKConstants.StorageKeys.accessToken)
            try storageManager.removeItem(forKey: SDKConstants.StorageKeys.userProfile)
            _currentUser = nil
            logger.info("认证数据已清除")
        } catch {
            logger.error("清除认证数据失败: \(error.localizedDescription)")
        }
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding
extension AuthManager: ASWebAuthenticationPresentationContextProviding {
    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return NSApplication.shared.mainWindow ?? ASPresentationAnchor()
    }
}

// MARK: - 公共API扩展
extension AuthManager {
    /// 检查是否拥有特定功能的权限
    public func hasFeature(_ featureName: String) -> Bool {
        guard isInitialized, isAuthenticated else {
            return false
        }
        
        do {
            let authData: AuthorizationData = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.licenseData)
            return authData.subscriptionStatus == .active && authData.features.contains(featureName)
        } catch {
            logger.error("检查功能权限失败: \(error.localizedDescription)")
            return false
        }
    }
    
    /// 获取订阅详情
    public func getSubscriptionDetails() -> AuthorizationResult? {
        guard isInitialized, isAuthenticated else {
            return nil
        }
        
        do {
            let authData: AuthorizationData = try storageManager.getCodable(forKey: SDKConstants.StorageKeys.licenseData)
            
            return AuthorizationResult(
                authorized: authData.subscriptionStatus == .active,
                subscriptionStatus: authData.subscriptionStatus,
                plan: authData.plan,
                features: authData.features,
                expiresAt: authData.expirationDate
            )
        } catch {
            logger.error("获取订阅详情失败: \(error.localizedDescription)")
            return nil
        }
    }
} 