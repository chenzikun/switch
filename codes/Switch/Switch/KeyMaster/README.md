# KeyMaster

KeyMaster是一个现代化的macOS全局快捷键管理框架，使用Swift和最新的Cocoa API实现，替代了过时的Carbon API。

## 集成到HotKey项目

KeyMaster框架已成功集成到HotKey项目中，替代了原有的DDHotKey实现。主要更改包括：

1. 将KeyMaster框架文件添加到项目中
2. 更新HotKeyManager类，使用KeyMaster API替代DDHotKey
3. 添加辅助功能权限检查和请求
4. 更新AppDelegate，确保正确初始化KeyMaster
5. 更新项目的README.md，标记完成使用Swift+Cocoa重写DDHotKey的任务

## 特性

- 💻 **现代API** - 完全使用Swift和现代Cocoa API实现
- 🔑 **简单易用** - 简洁、类型安全的API，易于集成
- 🛠️ **功能强大** - 支持多种注册方式和灵活的配置选项
- 🧩 **完全类型安全** - 利用Swift的类型系统提供安全的API
- 📦 **零依赖** - 不依赖任何第三方库
- 🔍 **详细文档** - 完整的API文档和使用示例

## 安装

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/yourusername/KeyMaster.git", from: "1.0.0")
]
```

### 手动集成

将KeyMaster文件夹中的所有Swift文件添加到您的项目中。

## 使用方法

### 基本用法

```swift
import KeyMaster

// 注册热键
let keyCombo = KeyCombo(keyCode: 0, modifierFlags: [.command, .shift]) // Command+Shift+A
let hotkeyID = KeyMaster.shared.register(keyCombo: keyCombo) {
    print("热键被触发！")
    // 执行您的操作
}

// 注销热键
KeyMaster.shared.unregister(with: hotkeyID)
```

### 使用字符创建热键

```swift
// 使用字符和修饰符
if let keyCombo = KeyCombo(character: "F", modifierFlags: [.command]) {
    KeyMaster.shared.register(keyCombo: keyCombo) {
        print("Command+F被触发！")
    }
}

// 使用字符串表示
if let keyCombo = KeyCombo(string: "⌘⇧A") {
    KeyMaster.shared.register(keyCombo: keyCombo) {
        print("Command+Shift+A被触发！")
    }
}
```

### 权限处理

```swift
// 检查辅助功能权限
if !KeyMasterUtils.hasAccessibilityPermission() {
    // 请求权限
    KeyMasterUtils.requestAccessibilityPermission()
    
    // 或者打开系统偏好设置
    KeyMasterUtils.openAccessibilityPreferences()
}
```

### 高级用法

```swift
// 使用自定义标识符
let id = KeyMaster.shared.register(
    keyCombo: keyCombo,
    identifier: "com.myapp.copy"
) {
    // 处理程序
}

// 检查热键是否已注册
let isRegistered = KeyMaster.shared.isRegistered(keyCombo: keyCombo)

// 获取热键的标识符
if let identifier = KeyMaster.shared.identifier(for: keyCombo) {
    print("热键的标识符: \(identifier)")
}

// 注销所有热键
KeyMaster.shared.unregisterAll()
```

## 注意事项

1. **辅助功能权限** - 应用程序需要辅助功能权限才能监听全局热键
2. **冲突处理** - 如果热键已被系统或其他应用程序注册，可能无法正常工作
3. **沙盒限制** - 在沙盒应用中使用全局热键可能受到限制

## 与旧版DDHotKey的比较

KeyMaster是DDHotKey的现代化重写版本，主要改进包括：

- 使用现代Cocoa API替代过时的Carbon API
- 完全用Swift实现，提供类型安全的API
- 更好的错误处理和权限管理
- 更简洁、更易用的API设计
- 更好的文档和示例

## 许可证

MIT 