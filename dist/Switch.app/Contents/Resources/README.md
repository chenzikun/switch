# Nexus 认证模块

## 概述

Nexus 认证模块提供了完整的用户认证和授权功能，支持 OAuth 2.0 认证流程和基于令牌的身份验证。该模块是 Nexus Panel SDK 的核心组件，提供了安全、高效的用户身份验证服务。

## 架构

该模块采用分层架构设计：

```
┌─────────────────────────────────────────┐
│               NexusSDK                  │  <- 公开 API 层
└───────────────────┬─────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│             AuthManager                 │  <- 核心模块
└───────────────────┬─────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│               基础设施层                 │
├─────────────┬─────────────┬─────────────┤
│ NetworkManager│ StorageManager│ Logger    │
└─────────────┴─────────────┴─────────────┘
```

## 主要组件

- **NexusSDK**: 提供统一的公开 API 入口
- **AuthManager**: 认证管理器，处理核心认证逻辑
- **StorageManager**: 安全存储令牌和用户信息
- **NetworkManager**: 处理与服务端的通信
- **Logger**: 日志系统，记录操作日志
- **ConfigManager**: 配置管理器，管理 SDK 配置

## 使用方法

### 初始化 SDK

```swift
import NexusSDK

// 创建配置
let config = try SDKConfig(
    apiBaseUrl: "https://api.nexuspanel.com",
    authRedirectUri: "myapp://auth/callback",
    productId: "your-product-id"
)

// 初始化 SDK
try NexusSDK.shared.initialize(productId: "your-product-id", config: config)
```

### 登录

#### OAuth 重定向流程登录

```swift
// 启动登录流程
let result = NexusSDK.shared.login()

if result.success {
    print("登录成功: \(result.user?.name ?? "")")
} else {
    print("登录失败: \(result.error?.localizedDescription ?? "")")
}
```

#### 用户名密码登录

```swift
NexusSDK.shared.loginWithCredentials(username: "user@example.com", password: "password") { result in
    if result.success {
        print("登录成功: \(result.user?.name ?? "")")
    } else {
        print("登录失败: \(result.error?.localizedDescription ?? "")")
    }
}
```

### 处理认证重定向

在 AppDelegate 中处理回调 URL：

```swift
func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
    // 处理认证重定向
    if url.scheme == "myapp" {
        let result = NexusSDK.shared.handleAuthRedirect(url: url)
        return true
    }
    return false
}
```

### 登出

```swift
NexusSDK.shared.logout { success in
    if success {
        print("登出成功")
    } else {
        print("登出失败")
    }
}
```

### 检查认证状态

```swift
if NexusSDK.shared.isAuthenticated {
    print("用户已登录")
    if let user = NexusSDK.shared.currentUser {
        print("当前用户: \(user.name), 邮箱: \(user.email)")
    }
} else {
    print("用户未登录")
}
```

### 检查功能权限

```swift
if NexusSDK.shared.hasFeature("premium_export") {
    // 允许高级导出功能
} else {
    // 提示用户升级订阅
}
```

### 监听认证状态变化

```swift
// 添加监听
NexusSDK.shared.addAuthStateChangeListener(self, selector: #selector(authStateChanged(_:)))

// 处理状态变化
@objc func authStateChanged(_ notification: Notification) {
    guard let event = notification.userInfo?["event"] as? String else { return }
    
    switch event {
    case "loggedIn":
        print("用户登录")
    case "loggedOut":
        print("用户登出")
    case "tokenRefreshed":
        print("令牌已刷新")
    case "error":
        print("发生错误")
    default:
        break
    }
}

// 移除监听
NexusSDK.shared.removeAuthStateChangeListener(self)
```

## 安全性考虑

- 所有令牌使用 Keychain 安全存储
- 支持令牌自动刷新
- 所有网络通信使用 HTTPS
- 敏感日志信息会被屏蔽

## 错误处理

SDK 提供了详细的错误类型和描述，便于调试和处理错误情况：

```swift
do {
    // 尝试执行需要认证的操作
} catch let error as AuthError {
    switch error {
    case .notInitialized:
        print("SDK 未初始化")
    case .invalidCredentials:
        print("无效的凭据")
    case .tokenExpired:
        print("令牌已过期")
    default:
        print("发生错误: \(error.localizedDescription)")
    }
}
``` 