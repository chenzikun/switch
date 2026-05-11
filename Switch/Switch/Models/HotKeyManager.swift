//
//  HotKeyManager.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit
// 移除 KeyMaster 导入，因为我们直接使用源文件
// import KeyMaster

// MARK: - 全局快捷键管理器
class HotKeyManager: ObservableObject {
    static let shared = HotKeyManager()
    
    private var registeredHotKeys: [String: String] = [:]  // [应用ID: 热键ID]
    private let userSettings = UserSettings.shared
    
    private init() {
        // 初始化时加载已保存的快捷键
        loadHotKeys()
        
        // 监听设置变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(settingsChanged),
            name: NSNotification.Name("UserSettingsChanged"),
            object: nil
        )
        
        // 检查辅助功能权限
        checkAccessibilityPermission()
    }
    
    // 检查辅助功能权限
    private func checkAccessibilityPermission() {
        if !KeyMasterUtils.hasAccessibilityPermission() {
            // 记录权限状态，稍后可能需要提示用户
            print("警告: 需要辅助功能权限才能使用全局热键功能")
        }
    }
    
    // 请求辅助功能权限
    func requestAccessibilityPermission() {
        if !KeyMasterUtils.hasAccessibilityPermission() {
            let alert = NSAlert()
            alert.messageText = "需要辅助功能权限"
            alert.informativeText = "Switch需要辅助功能权限才能监听全局热键。请在系统偏好设置中授予权限。"
            alert.addButton(withTitle: "打开系统偏好设置")
            alert.addButton(withTitle: "稍后")
            
            if alert.runModal() == .alertFirstButtonReturn {
                KeyMasterUtils.openAccessibilityPreferences()
            }
        }
    }
    
    // 加载并注册所有快捷键
    func loadHotKeys() {
        // 先注销所有现有快捷键
        unregisterAllHotKeys()
        
        // 注册所有应用程序的快捷键
        for app in userSettings.applications {
            if let shortcut = app.shortcut, !shortcut.isEmpty {
                registerHotKey(for: app)
            }
        }
    }
    
    // 注册单个应用程序的快捷键
    func registerHotKey(for app: HotkeyApp) {
        guard let shortcutString = app.shortcut, !shortcutString.isEmpty else { return }
        
        // 先注销可能存在的相同快捷键
        unregisterHotKey(for: app)
        
        // 从字符串创建KeyCombo
        guard let keyCombo = KeyCombo(string: shortcutString) else {
            print("无效的快捷键字符串: \(shortcutString)")
            return
        }
        
        // 注册新的快捷键
        let hotkeyID = KeyMaster.shared.registerSafely(
            keyCombo: keyCombo,
            identifier: "app.\(app.id.uuidString)",
            handler: { [weak self] in
                self?.launchApplication(at: app.path)
            }
        )
        
        // 保存注册ID
        if let hotkeyID = hotkeyID {
            registeredHotKeys[app.id.uuidString] = hotkeyID
            print("已注册快捷键: \(shortcutString) 用于应用: \(app.name)")
        }
    }
    
    // 注销单个应用程序的快捷键
    func unregisterHotKey(for app: HotkeyApp) {
        if let hotkeyID = registeredHotKeys[app.id.uuidString] {
            KeyMaster.shared.unregister(with: hotkeyID)
            registeredHotKeys.removeValue(forKey: app.id.uuidString)
            print("已注销快捷键用于应用: \(app.name)")
        }
    }
    
    // 注销所有快捷键
    func unregisterAllHotKeys() {
        KeyMaster.shared.unregisterAll()
        registeredHotKeys.removeAll()
        print("已注销所有快捷键")
    }
    
    // 启动应用程序
    private func launchApplication(at path: String) {
        // 检查全局开关，如果禁用则不执行操作
        if !AppDelegate.isHotKeyEnabled {
            print("热键功能已禁用，忽略快捷键操作")
            return
        }
        
        let workspace = NSWorkspace.shared
        let url = URL(fileURLWithPath: path)
        
        // 已在运行：直接激活并将所有窗口前置
        if let runningApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleURL == url }) {
            if #available(macOS 14.0, *) {
                runningApp.activate()
            } else {
                runningApp.activate(options: .activateIgnoringOtherApps)
            }
            raiseAllWindows(of: runningApp)
        } else {
            workspace.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { app, error in
                if let error = error {
                    print("无法启动应用程序: \(path), 错误: \(error)")
                } else if let app = app {
                    print("已启动应用程序: \(app.localizedName ?? path)")
                }
            }
        }
    }
    
    /// 使用 Accessibility API 将指定应用的所有窗口前置
    private func raiseAllWindows(of app: NSRunningApplication) {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var windowsRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowsRef) == .success,
              let windows = windowsRef as? [AXUIElement] else { return }
        for window in windows {
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        }
    }
    
    // 响应设置变化
    @objc private func settingsChanged() {
        loadHotKeys()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        unregisterAllHotKeys()
    }
}

// MARK: - DDHotKeyCenter 接口
// 这是一个简化的接口，实际应用中需要导入DDHotKey框架
@objc class DDHotKeyCenter: NSObject {
    @objc static func shared() -> DDHotKeyCenter? {
        // 实际应用中，这里应该返回真正的DDHotKeyCenter实例
        // 在此示例中，我们返回一个模拟实现
        return DDHotKeyCenter()
    }
    
    @objc func registerHotKey(withKeyCode keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags, task: @escaping (NSEvent?) -> Void) -> Any? {
        // 模拟实现，实际应用中应该调用真正的DDHotKey API
        print("注册热键: 键码=\(keyCode), 修饰符=\(modifierFlags)")
        return NSObject() // 返回一个假的热键对象
    }
    
    @objc func unregisterHotKey(_ hotKey: Any) {
        // 模拟实现，实际应用中应该调用真正的DDHotKey API
        print("注销热键")
    }
} 