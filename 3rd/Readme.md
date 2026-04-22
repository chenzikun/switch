# HotKey - macOS全局快捷键管理工具

HotKey是一个现代化的macOS全局快捷键管理工具，允许用户为常用应用程序设置全局快捷键，实现快速启动和切换。本项目使用Swift和SwiftUI开发，采用现代化的UI设计和交互方式。

## 1. 项目概述

HotKey提供了简单直观的界面，让用户可以：
- 设置全局修饰键（Command、Option、Control、Shift）
- 添加应用程序并为其分配快捷键
- 通过快捷键快速启动或切换到应用程序
- 自定义应用程序启动选项

项目使用了全新开发的KeyMaster框架替代了过时的DDHotKey库，完全使用Swift和现代Cocoa API实现，不再依赖过时的Carbon API。

## 2. 功能模块详解

### 2.1 热键管理（KeyMaster框架）

KeyMaster是一个现代化的热键管理框架，提供以下功能：
- 注册和管理全局热键
- 提供类型安全的API
- 支持多种热键注册方式
- 处理辅助功能权限

核心组件：
- `KeyMaster.swift`: 框架主入口，提供热键注册和管理API
- `KeyCombo.swift`: 热键组合模型类
- `KeyCodeMap.swift`: 键码和字符映射工具
- `HotKeyRegistration.swift`: 已注册热键的表示
- `KeyMasterUtils.swift`: 权限检查和错误处理

### 2.2 应用程序管理

- 添加应用程序：用户可以从文件系统选择应用程序
- 应用程序图标自动获取：自动读取并显示应用程序图标
- 应用程序列表管理：添加、删除和编辑应用程序

### 2.3 快捷键录制

改进的ShortcutRecorder实现提供：
- 实时快捷键录制和显示
- 自动开始录制，无需额外点击
- 简洁的UI设计
- 支持所有常用键和修饰符组合

### 2.4 设置管理

- 启动时自动启动选项
- 在菜单栏显示选项
- 默认修饰键选择
- 设置的自动保存和加载

### 2.5 多语言支持

支持多种语言：
- 英语 (en)
- 简体中文 (zh-Hans)

## 3. UI设计与交互

### 3.1 主界面

应用程序采用简洁的单一界面设计，直接显示设置界面作为主界面，宽度固定为600px，高度固定为500px。界面分为两个标签页：

菜单栏图标右键菜单提供以下选项：
- 设置：打开主界面
- 关于：显示应用程序信息
- 退出：退出应用程序

主界面包含两个标签页：

#### 手动配置（默认显示）
- 应用程序列表
- 添加应用程序按钮
- 应用程序行（图标、名称、快捷键、删除按钮）

#### 默认配置- 基本设置（启动时自动启动、在菜单栏显示）
- 修饰键选择器（键盘样式布局）

### 3.2 快捷键录制界面

- 标题和说明
- 当前录制的快捷键显示
- 录制状态指示器
- 确认和取消按钮

## 4. 技术实现

### 4.1 架构

项目采用MVVM架构：
- Model: 数据模型和业务逻辑
- View: SwiftUI视图
- ViewModel: 连接Model和View的中间层

### 4.2 关键技术

- **KeyMaster框架**：使用NSEvent监听器实现全局热键管理
- **SwiftUI**：构建现代化的用户界面
- **AppKit集成**：结合SwiftUI和AppKit实现高级功能
- **UserDefaults**：保存和加载用户设置
- **多语言支持**：使用标准本地化机制

### 4.3 文件结构

```
Switch/
├── SwitchApp.swift       # 应用程序入口
├── Views/                # 视图文件
│   ├── SettingsView.swift
│   └── AboutView.swift
├── Models/               # 数据模型和业务逻辑
│   ├── HotKeyManager.swift
│   ├── UserSettings.swift
│   └── ShortcutRecorder.swift
├── KeyMaster/            # 热键管理框架
│   ├── KeyMaster.swift
│   ├── KeyCombo.swift
│   ├── KeyCodeMap.swift
│   ├── HotKeyRegistration.swift
│   └── KeyMasterUtils.swift
└── Resources/            # 资源文件
    ├── en.lproj/         # 英文本地化
    └── zh-Hans.lproj/    # 简体中文本地化
```

## 5. 安装与使用

### 5.1 安装

1. 从Release页面下载最新版本
2. 将应用程序拖到Applications文件夹
3. 首次启动时授予辅助功能权限

### 5.2 使用指南

1. **设置全局修饰键**：
   - 切换到"默认配置"标签页
   - 选择一个修饰键（Command、Option、Control或Shift）

2. **添加应用程序**：
   - 在"手动配置"标签页（默认显示）
   - 点击"添加应用程序"按钮
   - 从文件选择器中选择应用程序

3. **设置快捷键**：
   - 点击应用程序行中的快捷键区域
   - 按下想要设置的键组合
   - 点击确认

4. **使用快捷键**：
   - 按下设置的快捷键组合即可启动或切换到相应应用程序

## 6. 开发者指南

### 6.1 环境要求

- macOS 11.0+
- Xcode 13.0+
- Swift 5.5+

### 6.2 构建项目

1. 克隆仓库：`git clone https://github.com/yourusername/hotkey-macos.git`
2. 打开项目：`open Switch.xcodeproj`
3. 构建项目：Command+B

### 6.3 扩展指南

#### 添加新语言支持
1. 在Resources目录下创建新的语言.lproj文件夹
2. 复制Localizable.strings文件并翻译所有字符串

#### 添加新功能
1. 在相应的Model或View文件中实现功能
2. 更新UserSettings类以保存新的设置
3. 在UI中添加相应的控件

## 7. 功能状态检查

| 功能 | 状态 | 备注 |
|------|------|------|
| KeyMaster框架 | ✅ 已完成 | 使用Swift和Cocoa API重写了DDHotKey功能 |
| ShortcutRecorder实现 | ✅ 已完成 | 实现了改进的快捷键录制功能，支持自动开始录制 |
| 热键冲突检测 | ✅ 已完成 | 实现了系统热键和应用内热键冲突检测功能 |
| 多语言支持 | ✅ 已完成 | 支持英语和简体中文，可扩展其他语言 |
| 应用程序图标自动获取 | ✅ 已完成 | 自动读取并显示应用程序图标 |
| 启动自动选项 | ⚠️ 部分实现 | UI已实现，但需要完善实际功能逻辑 |

## 8. 待办事项

- [x] 实现热键冲突检测功能
- [ ] 完善启动时自动启动功能
- [ ] 添加更多语言支持
- [ ] 实现快捷键搜索功能
- [ ] 添加快捷键分类管理

## 8.工作目录

cursor工作目录：/Users/zicorn/codeup/hotkey-macos/codes

Xcode实际运行的目录：/Users/zicorn/codeup/hotkey-macos/Switch

请不要修改本项目根目录之外的任何代码

## 9. 运行环境

```shell
bash build.sh
bash build-app.sh 
bash create-dmg.sh 
```

## 10. 更新日志

### 2023-06-25 更新
1. 去掉了主页面，将设置页面作为主页面
2. 设置页面宽度固定为600px，高度固定为500px
3. 将手动添加页面调整为默认显示的第一个标签页
4. 菜单栏图标右键菜单增加了"设置"、"关于"和"退出"选项


