# macOS 快捷键管理器

一个优雅、现代的 macOS 快捷键管理工具，帮助您轻松管理和配置应用程序的全局快捷键。

## 🌟 主要特性

### 📱 现代化界面设计
- **菜单栏常驻**: 在系统菜单栏显示，点击即可访问
- **弹出式窗口**: 优雅的弹出窗口设计，不占用桌面空间
- **SwiftUI 构建**: 采用苹果最新的 SwiftUI 框架，界面流畅自然
- **深色模式支持**: 完美适配 macOS 的深色和浅色模式

### ⚙️ 功能特性
- **智能配置管理**: 支持默认配置和手动添加两种配置方式
- **可视化按键面板**: 模拟键盘布局的直观按键选择界面
- **应用程序集成**: 自动扫描和选择系统应用程序
- **快捷键录制**: 实时录制和设置快捷键组合
- **登录启动**: 支持开机自动启动功能

## 🎯 界面设计

### 主界面 (Main Interface)
- **顶部菜单栏**: 关于 | 设置
- **欢迎界面**: 应用图标、名称和简要说明

### 关于页面 (About Page)
- 🎨 **应用程序图标**: 键盘图标设计
- 📝 **应用程序名称**: 快捷键管理器
- 🏷️ **版本号**: 当前版本信息
- 👨‍💻 **开发者信息**: 详细的应用说明
- ©️ **版权声明**: 版权和许可信息

### 设置页面 (Settings Page)
#### 默认配置 (Default Configuration)
- **基本设置**
  - ✅ 登录启动 - 控制应用程序开机自启动
  - ✅ 在菜单栏显示 - 控制状态栏图标显示

- **Dock快捷按钮面板**
  - 📐 **布局设计**: 匹配键盘左下角布局
  - 🔘 **可用按键**: Shift, Control, Option, Command (高亮显示)
  - 🚫 **禁用按键**: Z, X, Fn (灰色显示)
  - 🖱️ **交互逻辑**: 
    - 激活按键显示为蓝色高亮
    - 点击按键切换激活/禁用状态
    - 实时视觉反馈

#### 手动配置 (Manual Configuration)
- **应用程序列表** (4列布局)
  - 🖼️ 第1列: 应用图标
  - 📝 第2列: 应用名称  
  - ⌨️ 第3列: 快捷键组合
  - ❌ 第4列: 删除按钮

- **交互功能**
  - ➕ **添加按钮**: 打开文件选择器，默认定位到 `/Applications`
  - ⚙️ **快捷键设置**: 点击任意行设置或修改快捷键
  - 🗑️ **删除功能**: 移除不需要的应用配置

## 🛠 技术规格

### 开发环境
- **开发语言**: Swift 5.0
- **UI框架**: SwiftUI
- **最低系统要求**: macOS 13.0+
- **开发工具**: Xcode 15.0+

### 核心依赖
- **DDHotKey**: 全局快捷键监听和管理
- **ShortcutRecorder**: 快捷键录制和显示
- **AppKit**: 系统级功能集成
- **Foundation**: 核心功能支持

### 系统权限
- **辅助功能**: 监听全局快捷键所需
- **文件访问**: 读取应用程序信息
- **自动启动**: 登录启动功能

## 🚀 安装和使用

### 系统要求
- macOS 13.0 或更高版本
- 50MB 可用磁盘空间
- 管理员权限（首次设置权限时）

### 安装步骤
1. **下载应用**: 从 GitHub Releases 下载最新版本
2. **权限设置**: 首次运行时授予辅助功能权限
3. **开始使用**: 点击菜单栏图标开始配置

### 使用指南

#### 基本设置
1. 点击菜单栏的键盘图标
2. 选择 "设置" 进入配置界面
3. 在 "默认配置" 中调整基本选项

#### 添加应用快捷键
1. 切换到 "手动添加" 标签页
2. 点击 "+" 按钮选择应用程序
3. 点击快捷键列设置按键组合
4. 按下想要的快捷键组合并确认

#### 修改快捷键
1. 在应用列表中点击要修改的快捷键
2. 在弹出的录制窗口中按下新的快捷键
3. 点击确定保存更改

## 🔧 开发和构建

### 构建项目
```bash
# 克隆仓库
git clone https://github.com/username/hotkey-macos.git
cd hotkey-macos

# 使用构建脚本
chmod +x build.sh
./build.sh

# 或使用 Xcode
open HotkeyMacOS.xcodeproj
```

### 开发环境配置
1. 安装 Xcode 15.0 或更高版本
2. 安装 Xcode 命令行工具: `xcode-select --install`
3. 配置开发者证书（用于代码签名）

### 项目结构
```
HotkeyMacOS/
├── HotkeyMacOS/
│   ├── HotkeyMacOSApp.swift          # 应用程序入口
│   ├── Views/
│   │   ├── ContentView.swift         # 主视图
│   │   ├── AboutView.swift          # 关于页面
│   │   └── SettingsView.swift       # 设置页面
│   ├── Assets.xcassets/             # 资源文件
│   ├── Info.plist                   # 应用配置
│   └── HotkeyMacOS.entitlements    # 权限配置
├── build.sh                         # 构建脚本
├── updateLog.md                     # 更新日志
└── README.md                        # 项目说明
```

## 🧪 测试

### 自动化测试
运行构建脚本会自动执行以下测试：
- 代码语法检查
- 项目构建验证
- 应用程序包完整性检查
- 基本功能验证

### 手动测试清单
- [ ] 菜单栏图标显示正常
- [ ] 弹出窗口交互流畅
- [ ] 页面切换功能正常
- [ ] 设置选项响应正确
- [ ] 应用程序选择功能正常
- [ ] 快捷键录制功能正常
- [ ] 权限申请流程正常

## 🐛 故障排除

### 常见问题

**Q: 应用启动后菜单栏没有图标**
A: 检查系统偏好设置 > 安全性与隐私 > 辅助功能，确保应用已被授权

**Q: 无法录制快捷键**
A: 确保应用有辅助功能权限，重启应用后再试

**Q: 添加应用程序时选择器无响应**
A: 检查文件访问权限，确保应用有权限访问 Applications 文件夹

**Q: 快捷键不生效**
A: 当前版本的快捷键监听功能还在开发中，请关注后续更新

### 获取帮助
- 📧 邮件支持: [your-email@domain.com]
- 🐛 Bug 报告: [GitHub Issues](https://github.com/username/hotkey-macos/issues)
- 💬 讨论社区: [GitHub Discussions](https://github.com/username/hotkey-macos/discussions)

## 🤝 贡献

我们欢迎所有形式的贡献！

### 贡献方式
- 🐛 报告 Bug
- 💡 提出新功能建议
- 📝 改进文档
- 💻 提交代码

### 开发贡献流程
1. Fork 项目仓库
2. 创建特性分支: `git checkout -b feature/AmazingFeature`
3. 提交更改: `git commit -m 'Add some AmazingFeature'`
4. 推送分支: `git push origin feature/AmazingFeature`
5. 创建 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情

## 🙏 致谢

- 感谢 [DDHotKey](https://github.com/davedelong/DDHotKey) 提供快捷键监听功能
- 感谢 [ShortcutRecorder](https://github.com/Kentzo/ShortcutRecorder) 提供快捷键录制组件
- 感谢 Apple 提供优秀的 SwiftUI 框架

## 📊 项目状态

![GitHub release (latest by date)](https://img.shields.io/github/v/release/username/hotkey-macos)
![GitHub](https://img.shields.io/github/license/username/hotkey-macos)
![macOS](https://img.shields.io/badge/macOS-13.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5.0-orange)

---

**快捷键管理器** - 让 macOS 快捷键管理变得简单而优雅 ✨