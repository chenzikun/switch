# Nexus Panel SDK 技术实现方案

## 一、总体设计

### 1.1 设计目标

Nexus Panel SDK 旨在为各个软件产品提供简单、安全、统一的方式与 Nexus Panel 平台进行交互，实现用户认证、订阅验证和授权功能。设计遵循以下原则：

- **平台无关性**：核心逻辑与平台无关，通过抽象层适配不同平台
- **简单易用**：提供简洁的 API，降低集成难度
- **安全可靠**：安全存储敏感信息，防止令牌泄露和滥用
- **轻量高效**：最小化依赖，优化性能和资源占用
- **可扩展性**：架构支持未来功能扩展

### 1.2 整体架构

SDK 采用分层架构设计：

```
┌─────────────────────────────────────────┐
│              应用层 (App)               │
└───────────────────┬─────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│            Nexus SDK 公开 API           │
└───────────────────┬─────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│               核心模块                   │
├─────────────┬─────────────┬─────────────┤
│   认证管理   │   授权管理   │  配置管理   │
└─────────────┴─────────────┴─────────────┘
                    ↓
┌─────────────────────────────────────────┐
│               基础设施层                 │
├─────────────┬─────────────┬─────────────┤
│   网络请求   │   存储管理   │   日志系统   │
└─────────────┴─────────────┴─────────────┘
                    ↓
┌─────────────────────────────────────────┐
│             平台适配层 (PAL)             │
└─────────────────────────────────────────┘
```

## 二、核心组件

### 2.1 认证管理器 (AuthManager)

负责处理用户认证流程，管理访问令牌和刷新令牌。

**主要功能**：
- 用户登录（重定向或内嵌方式）
- 处理认证回调
- 令牌管理（获取、刷新、验证）
- 登出处理

### 2.2 授权管理器 (LicenseManager)

负责验证用户对软件的访问权限，管理授权状态。

**主要功能**：
- 获取授权状态
- 验证功能权限
- 处理授权变更
- 本地授权缓存管理

### 2.3 配置管理器 (ConfigManager)

负责管理 SDK 配置和产品标识。

**主要功能**：
- 保存产品标识
- 设置服务端点
- 配置网络参数
- 设置安全策略

### 2.4 存储管理器 (StorageManager)

负责安全存储敏感数据。

**主要功能**：
- 安全存储令牌
- 存储授权信息
- 加密数据管理
- 实现平台特定的安全存储机制

### 2.5 网络管理器 (NetworkManager)

负责处理与服务端的通信。

**主要功能**：
- HTTP/HTTPS 请求
- 请求重试机制
- 响应处理
- 错误处理

### 2.6 日志系统 (Logger)

负责日志记录和调试信息输出。

**主要功能**：
- 不同级别日志记录
- 敏感信息屏蔽
- 自定义日志接收器
- 可配置的日志级别

### 2.7 平台抽象层 (PAL)

提供平台特定功能的抽象接口。

**主要接口**：
- 安全存储接口
- UI 交互接口
- 系统信息接口
- 设备标识接口

## 三、核心流程

### 3.1 初始化流程

```
1. 应用创建 NexusSDK 实例
2. 设置产品 ID 和配置信息
3. 初始化各个管理器
4. 检查已存储的认证状态
5. 返回准备就绪的 SDK 实例
```

### 3.2 认证流程

#### 3.2.1 重定向式认证流程

```
1. 调用 login() 方法
2. SDK 生成状态值和认证 URL
3. 打开系统浏览器访问认证 URL
4. 用户在浏览器中完成登录
5. 认证服务重定向回应用（带授权码）
6. 应用将 URL 传递给 SDK
7. SDK 使用授权码换取访问令牌和刷新令牌
8. 安全存储令牌
9. 返回认证结果
```

#### 3.2.2 内嵌式认证流程 (可选)

```
1. 调用 loginEmbedded() 方法
2. SDK 提供登录表单 UI 元素
3. 用户在内嵌表单中输入凭据
4. SDK 将凭据发送至认证服务
5. 接收访问令牌和刷新令牌
6. 安全存储令牌
7. 返回认证结果
```

### 3.3 授权验证流程

```
1. 应用调用 checkAuthorization() 方法
2. SDK 检查本地缓存的授权状态
   a. 如果缓存有效，返回缓存结果
   b. 如果缓存无效或过期，继续下一步
3. SDK 使用访问令牌调用授权服务 API
4. 解析授权响应（包含订阅状态、功能权限等）
5. 缓存授权结果
6. 返回授权状态给应用
```

### 3.4 令牌刷新流程

```
1. 当访问令牌过期时触发
2. SDK 使用刷新令牌请求新的访问令牌
3. 如果成功，更新存储的访问令牌
4. 如果失败（刷新令牌也过期），触发认证失效事件
```

## 四、API 设计

### 4.1 公开 API

```typescript
// 初始化与配置
initialize(productId: string, config: SDKConfig): Promise<void>
configure(config: SDKConfig): void

// 认证相关
login(): Promise<AuthResult>
loginWithCredentials(username: string, password: string): Promise<AuthResult>
logout(): Promise<void>
handleAuthRedirect(url: string): Promise<AuthResult>
isAuthenticated(): boolean
getUser(): UserProfile | null

// 授权相关
checkAuthorization(): Promise<AuthorizationResult>
hasFeature(featureName: string): boolean
getSubscriptionDetails(): SubscriptionDetails | null

// 事件监听
on(eventName: string, listener: Function): void
off(eventName: string, listener: Function): void
```

### 4.2 数据模型

```typescript
// 配置模型
interface SDKConfig {
  apiBaseUrl: string;
  authRedirectUri: string;
  storageStrategy: 'secure' | 'memory' | 'localStorage';
  logLevel: 'debug' | 'info' | 'warn' | 'error';
}

// 认证结果
interface AuthResult {
  success: boolean;
  user?: UserProfile;
  error?: string;
}

// 用户资料
interface UserProfile {
  id: string;
  email: string;
  name: string;
  avatar?: string;
}

// 授权结果
interface AuthorizationResult {
  authorized: boolean;
  subscriptionStatus: 'active' | 'trialing' | 'expired' | 'canceled' | 'none';
  plan?: string;
  features: string[];
  expiresAt?: number;
  error?: string;
}

// 订阅详情
interface SubscriptionDetails {
  id: string;
  status: string;
  plan: string;
  startDate: string;
  endDate: string;
  autoRenew: boolean;
}
```

## 五、存储与安全

### 5.1 令牌存储策略

SDK 提供三种存储策略：

1. **安全存储（首选）**：
   - 使用平台特定的安全存储机制（如 Keychain、KeyStore）
   - 支持数据加密
   - 适用于移动和桌面应用

2. **内存存储**：
   - 仅在运行时内存中存储令牌
   - 应用关闭后令牌丢失
   - 适用于单次会话场景

3. **持久化存储**：
   - 使用加密方式存储在本地文件系统
   - 提供自定义加密钩子
   - 适用于需要长期保存会话的场景

### 5.2 安全措施

- **传输安全**：所有网络通信使用 HTTPS
- **令牌加密**：存储前对令牌进行加密
- **令牌刷新**：定期刷新访问令牌
- **防篡改**：使用签名验证授权数据完整性
- **设备绑定**（可选）：将令牌与设备指纹绑定
- **最小权限**：仅请求和存储必要的权限和信息

## 六、跨平台实现策略

### 6.1 核心模块实现

核心模块使用跨平台语言/框架实现，如：

- **TypeScript/JavaScript**：适用于 Web、Electron、React Native
- **Kotlin Multiplatform**：适用于 Android、iOS、JVM
- **C/C++**：适用于需要更底层控制的场景

### 6.2 平台适配层

为每个目标平台实现平台适配层：

1. **Web**：
   - 存储：localStorage/sessionStorage + 加密
   - 认证：OAuth 重定向流程
   - UI：Web 组件

2. **桌面应用**：
   - 存储：系统密钥库（Keychain, KeyStore, SecretService）
   - 认证：系统浏览器 + 自定义协议处理
   - UI：原生对话框或内嵌视图

3. **移动应用**：
   - 存储：系统安全存储（Keychain, KeyStore）
   - 认证：WebView 或 ASWebAuthenticationSession/CustomTabs
   - UI：原生组件

4. **命令行/服务**：
   - 存储：加密配置文件
   - 认证：设备码流程
   - UI：终端输出

## 七、错误处理与状态管理

### 7.1 错误类型

- **网络错误**：连接问题、超时、服务器错误
- **认证错误**：凭据无效、令牌过期、权限不足
- **配置错误**：SDK 配置不正确
- **状态错误**：操作顺序不正确（如未认证就检查授权）
- **平台错误**：平台特定功能失败

### 7.2 错误处理策略

- **详细错误对象**：包含错误码、消息、上下文
- **统一错误处理器**：集中处理错误逻辑
- **重试机制**：对特定错误自动重试（如网络波动）
- **优雅降级**：授权检查失败时的备选策略
- **日志记录**：详细记录错误信息便于调试

### 7.3 状态管理

- **观察者模式**：订阅状态变化通知
- **状态机**：清晰定义 SDK 各种状态及转换
- **缓存策略**：减少不必要的网络请求
- **同步锁**：处理并发操作

## 八、实现路线图

### 8.1 第一阶段：基础框架

- 设计核心接口和数据模型
- 实现基本网络层
- 简单存储机制
- Web 平台支持

### 8.2 第二阶段：认证功能

- 完整 OAuth 流程
- 令牌管理
- 用户资料获取
- 错误处理完善

### 8.3 第三阶段：授权功能

- 订阅状态验证
- 功能权限检查
- 授权缓存机制
- 授权状态变更通知

### 8.4 第四阶段：平台扩展

- 桌面平台支持（Windows/macOS/Linux）
- 移动平台支持（iOS/Android）
- 平台特定安全存储
- 平台特定 UI 组件

### 8.5 第五阶段：高级功能

- 离线授权支持
- 遥测和分析
- 高级安全特性
- 完整文档和示例

## 九、示例用法

### 9.1 基础用法

```typescript
// 初始化
const nexus = new NexusSDK();
await nexus.initialize('product-123', {
  apiBaseUrl: 'https://api.nexuspanel.com',
  authRedirectUri: 'myapp://auth/callback'
});

// 登录
const authResult = await nexus.login();
if (authResult.success) {
  console.log('登录成功:', authResult.user);
} else {
  console.error('登录失败:', authResult.error);
}

// 检查授权
const authz = await nexus.checkAuthorization();
if (authz.authorized) {
  console.log('已授权, 订阅状态:', authz.subscriptionStatus);
  console.log('可用功能:', authz.features);
} else {
  console.log('未授权:', authz.error);
}

// 检查特定功能权限
if (nexus.hasFeature('premium_export')) {
  app.enablePremiumExport();
}

// 监听状态变化
nexus.on('authorizationChanged', (newAuthz) => {
  updateAppFeatures(newAuthz);
});
```

### 9.2 内嵌认证示例

```typescript
// 使用用户名密码登录（适用于内嵌式登录）
const result = await nexus.loginWithCredentials('user@example.com', 'password');
```

### 9.3 处理重定向

```typescript
// 在应用的 URL 处理器中
function handleDeepLink(url: string) {
  if (url.startsWith('myapp://auth/callback')) {
    nexus.handleAuthRedirect(url)
      .then(result => {
        if (result.success) {
          showWelcomeScreen();
        }
      });
  }
}
```

## 十、扩展与集成点

### 10.1 可扩展点

- **认证提供者**：支持多种认证方式
- **存储提供者**：自定义存储实现
- **网络层**：自定义请求拦截器和响应处理器
- **UI 组件**：替换默认登录 UI
- **日志记录器**：自定义日志处理

### 10.2 与其他系统集成

- **分析系统**：跟踪关键指标（登录成功率、授权使用情况）
- **崩溃报告**：记录 SDK 相关异常
- **应用配置**：根据订阅状态动态配置应用功能

## 十一、附录

### 11.1 安全最佳实践

- 不在客户端存储明文敏感信息
- 实现证书固定（Certificate Pinning）
- 使用额外加密层保护存储数据
- 实现防重放攻击机制
- 定期轮换密钥和令牌

### 11.2 性能考虑

- 减少网络请求频率
- 优化令牌刷新时机
- 异步处理认证和授权操作
- 最小化主线程阻塞
