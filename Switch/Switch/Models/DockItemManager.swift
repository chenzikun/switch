//
//  DockItemManager.swift
//  Switch
//
//  Created by zicorn on 2025/7/5.
//

import Foundation
import AppKit

// MARK: - Dock项目管理器
class DockItemManager {
    static let shared = DockItemManager()
    
    // 注册的Dock热键
    private var registeredDockHotKeys: [String: String] = [:]
    private let userSettings = UserSettings.shared
    
    // 缓存的Dock应用程序列表，避免频繁读取
    private var cachedDockItems: [String] = []
    private let defaultApps = [
        "/System/Applications/Finder.app",
        "/Applications/Safari.app",
        "/System/Applications/Mail.app",
        "/System/Applications/Messages.app",
        "/System/Applications/Maps.app",
        "/System/Applications/Photos.app",
        "/System/Applications/Music.app",
        "/System/Applications/Calendar.app",
        "/System/Applications/Notes.app"
    ]
    
    private init() {
        // 监听设置变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(settingsChanged),
            name: NSNotification.Name("UserSettingsChanged"),
            object: nil
        )
        
        // 初始化时设置Dock快捷键
        setupDockHotKeys()
        
        // 初始加载Dock项目列表
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.preloadDockItems()
        }
    }
    
    // 预加载Dock项目列表
    private func preloadDockItems() {
        cachedDockItems = getDockItems()
    }
    
    // 设置Dock快捷键
    func setupDockHotKeys() {
        // 先取消所有现有的Dock快捷键
        unregisterAllDockHotKeys()
        
        // 获取选中的修饰键
        let modifierKey = userSettings.selectedModifierKey
        
        // 如果选择了none，则不注册任何快捷键
        guard modifierKey != .none else {
            print("没有选择修饰键，不注册Dock快捷键")
            return
        }
        
        // 确定使用的修饰符标志
        let modifier: NSEvent.ModifierFlags
        
        switch modifierKey {
        case .command:
            modifier = .command
        case .option:
            modifier = .option
        case .control:
            modifier = .control
        case .shift:
            modifier = .shift
        case .none:
            // 这里理论上不会执行到，但为了代码完整性添加
            return
        }
        
        // 为数字键1-9注册热键
        for i in 1...9 {
            // 获取对应的键码
            let keyCode: UInt16
            switch i {
            case 1: keyCode = 18
            case 2: keyCode = 19
            case 3: keyCode = 20
            case 4: keyCode = 21
            case 5: keyCode = 23
            case 6: keyCode = 22
            case 7: keyCode = 26
            case 8: keyCode = 28
            case 9: keyCode = 25
            default: keyCode = 18 // 默认为1
            }
            
            // 创建KeyCombo
            let keyCombo = KeyCombo(keyCode: keyCode, modifierFlags: modifier)
            
            // 注册热键，标识符包含数字信息
            let hotkeyID = KeyMaster.shared.registerSafely(
                keyCombo: keyCombo,
                identifier: "dock.\(i)",
                handler: { [weak self] in
                    self?.activateDockItem(at: i - 1) // 索引从0开始
                }
            )
            
            // 保存注册ID
            if let hotkeyID = hotkeyID {
                registeredDockHotKeys["dock.\(i)"] = hotkeyID
                print("已注册Dock快捷键: \(modifier.rawValue) + \(i)")
            }
        }
    }
    
    // 激活Dock中的应用程序
    private func activateDockItem(at index: Int) {
        // 使用缓存的Dock项目，如果为空则重新获取
        var dockItems = cachedDockItems
        if dockItems.isEmpty {
            dockItems = getDockItems()
            
            // 如果仍为空，使用默认应用程序列表
            if dockItems.isEmpty {
                dockItems = defaultApps
                print("使用默认应用程序列表")
            }
        }
        
        // 确保索引有效
        guard index >= 0 && index < dockItems.count else {
            print("Dock项目索引无效: \(index)")
            return
        }
        
        // 获取应用程序路径
        let path = dockItems[index]
        
        // 启动或激活应用程序
        activateApplication(at: path)
    }
    
    // 获取Dock中的应用程序列表
    private func getDockItems() -> [String] {
        var dockItems: [String] = []
        
        // 尝试方法1: 使用NSWorkspace获取Dock中的固定应用
        dockItems = getRunningDockApps()
        
        // 尝试方法2: 使用defaults导出com.apple.dock
        if dockItems.isEmpty {
            dockItems = getDockItemsFromDefaults()
        }
        
        // 尝试方法3: 使用AppleScript (需要权限)
        if dockItems.isEmpty {
            dockItems = getDockItemsWithAppleScript()
        }
        
        // 如果所有方法都失败，更新权限状态
        if dockItems.isEmpty {
            DispatchQueue.main.async {
                self.checkAndRequestAutomationPermission()
            }
        }
        
        // 缓存结果，避免频繁请求
        if !dockItems.isEmpty {
            self.cachedDockItems = dockItems
        }
        
        return dockItems
    }
    
    // 获取正在运行的dock应用程序
    private func getRunningDockApps() -> [String] {
        var paths: [String] = []
        
        // 获取正在运行的应用程序
        let runningApps = NSWorkspace.shared.runningApplications.filter { 
            $0.activationPolicy == .regular && $0.bundleURL != nil
        }
        
        // 提取应用程序路径
        for app in runningApps {
            if let bundleURL = app.bundleURL {
                paths.append(bundleURL.path)
            }
        }
        
        return paths
    }
    
    // 从defaults中获取Dock项目
    private func getDockItemsFromDefaults() -> [String] {
        var dockItems: [String] = []
        
        // 使用更可靠的方法获取Dock应用程序
        if let dockPlist = getDockPlist() {
            // 提取persistent-apps列表
            if let persistentApps = dockPlist["persistent-apps"] as? [[String: Any]] {
                for appDict in persistentApps {
                    if let tileData = appDict["tile-data"] as? [String: Any],
                       let fileData = tileData["file-data"] as? [String: Any],
                       let urlString = fileData["_CFURLString"] as? String {
                        
                        // 移除可能存在的file://前缀
                        var path = urlString
                        if path.hasPrefix("file://") {
                            path = String(path.dropFirst(7))
                        }
                        
                        // 解码URL编码的路径
                        if let decodedPath = path.removingPercentEncoding {
                            dockItems.append(decodedPath)
                        } else {
                            dockItems.append(path)
                        }
                    }
                }
            }
        }
        
        return dockItems
    }
    
    // 从plist文件获取Dock配置
    private func getDockPlist() -> [String: Any]? {
        let task = Process()
        let pipe = Pipe()
        
        task.launchPath = "/usr/bin/defaults"
        task.arguments = ["export", "com.apple.dock", "-"]
        task.standardOutput = pipe
        
        do {
            try task.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            
            if let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
                return plist
            }
        } catch {
            print("无法获取Dock plist: \(error)")
        }
        
        return nil
    }
    
    // 检查并请求自动化权限
    private func checkAndRequestAutomationPermission() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            // 显示权限请求对话框
            let alert = NSAlert()
            alert.messageText = "需要辅助功能权限"
            alert.informativeText = "Switch需要辅助功能权限才能访问Dock栏应用。请在系统偏好设置中授予权限。"
            alert.addButton(withTitle: "打开系统偏好设置")
            alert.addButton(withTitle: "稍后")
            
            if alert.runModal() == .alertFirstButtonReturn {
                let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    // 激活应用程序
    private func activateApplication(at path: String) {
        // 检查全局开关，如果禁用则不执行操作
        if !AppDelegate.isHotKeyEnabled {
            print("热键功能已禁用，忽略快捷键操作")
            return
        }
        
        // 检查路径是否有效
        guard FileManager.default.fileExists(atPath: path) else {
            print("应用程序路径不存在: \(path)")
            return
        }
        
        let workspace = NSWorkspace.shared
        let url = URL(fileURLWithPath: path)
        
        // 检查应用程序是否已在运行
        if let runningApp = NSWorkspace.shared.runningApplications.first(where: { $0.bundleURL == url }) {
            // 应用程序已在运行，激活它
            // macOS 14.0+中使用不带选项的activate()，因为ignoringOtherApps已弃用
            if #available(macOS 14.0, *) {
                runningApp.activate()
            } else {
                runningApp.activate(options: .activateIgnoringOtherApps)
            }
            // 激活后将该应用的所有窗口前置，避免多窗口时只有一个被提前
            raiseAllWindows(of: runningApp)
        } else {
            // 应用程序未运行，启动它
            workspace.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { app, error in
                if let error = error {
                    print("无法启动应用程序: \(path), 错误: \(error)")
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
    
    // 注销所有Dock热键
    func unregisterAllDockHotKeys() {
        for hotkeyID in registeredDockHotKeys.values {
            KeyMaster.shared.unregister(with: hotkeyID)
        }
        registeredDockHotKeys.removeAll()
    }
    
    // 响应设置变化
    @objc private func settingsChanged() {
        setupDockHotKeys()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        unregisterAllDockHotKeys()
    }
}

// MARK: - Apple Script助手
extension DockItemManager {
    // 使用AppleScript获取Dock应用程序
    func getDockItemsWithAppleScript() -> [String] {
        var result: [String] = []
        
        // 使用简化的AppleScript，避免复杂处理
        let script = """
        tell application "System Events"
            tell process "Dock"
                set dockApps to {}
                repeat with dockItem in (UI elements)
                    if exists (value of attribute "AXApplication" of dockItem) then
                        set appPath to value of attribute "AXApplication" of dockItem
                        if appPath is not missing value then
                            set end of dockApps to appPath
                        end if
                    end if
                end repeat
                return dockApps
            end tell
        end tell
        """
        
        let appleScript = NSAppleScript(source: script)
        var error: NSDictionary?
        
        if let scriptResult = appleScript?.executeAndReturnError(&error) {
            // 解析AppleScript结果
            let count = scriptResult.numberOfItems
            if count > 0 {
                for i in 1...count {
                    if let path = scriptResult.atIndex(i)?.stringValue {
                        result.append(path)
                    }
                }
            }
        } else if let error = error {
            print("AppleScript错误: \(error)")
        }
        
        return result
    }
} 