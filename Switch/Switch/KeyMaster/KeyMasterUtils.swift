//
//  KeyMasterUtils.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit

/// KeyMaster框架的错误类型
public enum KeyMasterError: Error {
    /// 无法注册热键
    case registrationFailed
    /// 无法注销热键
    case unregistrationFailed
    /// 无法获取辅助功能权限
    case accessibilityPermissionDenied
    /// 热键已被其他应用程序注册
    case hotkeyAlreadyTaken
    /// 无效的热键组合
    case invalidKeyCombo
    /// 热键冲突
    case hotkeyConflict(description: String)
}

extension KeyMasterError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .registrationFailed:
            return "无法注册热键"
        case .unregistrationFailed:
            return "无法注销热键"
        case .accessibilityPermissionDenied:
            return "无法获取辅助功能权限"
        case .hotkeyAlreadyTaken:
            return "热键已被其他应用程序注册"
        case .invalidKeyCombo:
            return "无效的热键组合"
        case .hotkeyConflict(let description):
            return "热键冲突: \(description)"
        }
    }
    
    public var failureReason: String? {
        switch self {
        case .registrationFailed:
            return "注册热键时发生错误"
        case .unregistrationFailed:
            return "注销热键时发生错误"
        case .accessibilityPermissionDenied:
            return "应用程序需要辅助功能权限才能监听全局热键"
        case .hotkeyAlreadyTaken:
            return "请求的热键已被其他应用程序注册"
        case .invalidKeyCombo:
            return "提供的热键组合无效"
        case .hotkeyConflict:
            return "该热键与系统或其他应用程序的热键冲突"
        }
    }
    
    public var recoverySuggestion: String? {
        switch self {
        case .registrationFailed:
            return "请尝试使用不同的热键组合"
        case .unregistrationFailed:
            return "请尝试重启应用程序"
        case .accessibilityPermissionDenied:
            return "请前往系统偏好设置 > 安全性与隐私 > 隐私 > 辅助功能，并允许此应用程序"
        case .hotkeyAlreadyTaken:
            return "请尝试使用不同的热键组合"
        case .invalidKeyCombo:
            return "请确保热键组合包含有效的键码和修饰符"
        case .hotkeyConflict:
            return "请尝试使用不同的热键组合"
        }
    }
}

/// KeyMaster框架的工具类
public enum KeyMasterUtils {
    
    /// 常见的系统热键
    private static let systemHotkeys: [(keyCombo: KeyCombo, description: String)] = [
        (KeyCombo(keyCode: 36, modifierFlags: [.command]), "Command+Return: 全屏"),
        (KeyCombo(keyCode: 53, modifierFlags: [.command]), "Command+Escape: 强制退出"),
        (KeyCombo(keyCode: 3, modifierFlags: [.command]), "Command+F: 查找"),
        (KeyCombo(keyCode: 13, modifierFlags: [.command]), "Command+W: 关闭窗口"),
        (KeyCombo(keyCode: 12, modifierFlags: [.command]), "Command+Q: 退出应用程序"),
        (KeyCombo(keyCode: 15, modifierFlags: [.command]), "Command+R: 刷新"),
        (KeyCombo(keyCode: 1, modifierFlags: [.command]), "Command+S: 保存"),
        (KeyCombo(keyCode: 0, modifierFlags: [.command]), "Command+A: 全选"),
        (KeyCombo(keyCode: 9, modifierFlags: [.command]), "Command+V: 粘贴"),
        (KeyCombo(keyCode: 7, modifierFlags: [.command]), "Command+X: 剪切"),
        (KeyCombo(keyCode: 8, modifierFlags: [.command]), "Command+C: 复制"),
        (KeyCombo(keyCode: 6, modifierFlags: [.command]), "Command+Z: 撤销"),
        (KeyCombo(keyCode: 6, modifierFlags: [.command, .shift]), "Command+Shift+Z: 重做"),
        (KeyCombo(keyCode: 37, modifierFlags: [.command]), "Command+L: 地址栏/定位"),
        (KeyCombo(keyCode: 17, modifierFlags: [.command]), "Command+T: 新标签页"),
        (KeyCombo(keyCode: 16, modifierFlags: [.command]), "Command+Y: 历史记录"),
        (KeyCombo(keyCode: 5, modifierFlags: [.command]), "Command+G: 查找下一个"),
        (KeyCombo(keyCode: 5, modifierFlags: [.command, .shift]), "Command+Shift+G: 查找上一个"),
        (KeyCombo(keyCode: 14, modifierFlags: [.command]), "Command+E: 使用选择内容搜索"),
        (KeyCombo(keyCode: 2, modifierFlags: [.command]), "Command+D: 添加书签"),
        (KeyCombo(keyCode: 18, modifierFlags: [.command]), "Command+1: 第一个标签页"),
        (KeyCombo(keyCode: 19, modifierFlags: [.command]), "Command+2: 第二个标签页"),
        (KeyCombo(keyCode: 20, modifierFlags: [.command]), "Command+3: 第三个标签页"),
        (KeyCombo(keyCode: 21, modifierFlags: [.command]), "Command+4: 第四个标签页"),
        (KeyCombo(keyCode: 23, modifierFlags: [.command]), "Command+5: 第五个标签页"),
        (KeyCombo(keyCode: 22, modifierFlags: [.command]), "Command+6: 第六个标签页"),
        (KeyCombo(keyCode: 26, modifierFlags: [.command]), "Command+7: 第七个标签页"),
        (KeyCombo(keyCode: 28, modifierFlags: [.command]), "Command+8: 第八个标签页"),
        (KeyCombo(keyCode: 25, modifierFlags: [.command]), "Command+9: 最后一个标签页"),
        (KeyCombo(keyCode: 45, modifierFlags: [.command]), "Command+N: 新窗口"),
        (KeyCombo(keyCode: 31, modifierFlags: [.command]), "Command+O: 打开"),
        (KeyCombo(keyCode: 35, modifierFlags: [.command]), "Command+P: 打印"),
        (KeyCombo(keyCode: 126, modifierFlags: [.command]), "Command+↑: 滚动到顶部"),
        (KeyCombo(keyCode: 125, modifierFlags: [.command]), "Command+↓: 滚动到底部"),
        (KeyCombo(keyCode: 123, modifierFlags: [.command]), "Command+←: 后退"),
        (KeyCombo(keyCode: 124, modifierFlags: [.command]), "Command+→: 前进"),
        (KeyCombo(keyCode: 49, modifierFlags: [.command]), "Command+Space: Spotlight搜索"),
        (KeyCombo(keyCode: 49, modifierFlags: [.command, .shift]), "Command+Shift+Space: 切换输入法"),
        (KeyCombo(keyCode: 96, modifierFlags: []), "F5: 刷新"),
        (KeyCombo(keyCode: 122, modifierFlags: []), "F1: 帮助"),
        (KeyCombo(keyCode: 120, modifierFlags: []), "F2: 重命名"),
        (KeyCombo(keyCode: 99, modifierFlags: []), "F3: 搜索"),
        (KeyCombo(keyCode: 118, modifierFlags: []), "F4: 特殊功能"),
        (KeyCombo(keyCode: 96, modifierFlags: []), "F5: 特殊功能"),
        (KeyCombo(keyCode: 97, modifierFlags: []), "F6: 特殊功能"),
        (KeyCombo(keyCode: 98, modifierFlags: []), "F7: 特殊功能"),
        (KeyCombo(keyCode: 100, modifierFlags: []), "F8: 特殊功能"),
        (KeyCombo(keyCode: 101, modifierFlags: []), "F9: 特殊功能"),
        (KeyCombo(keyCode: 109, modifierFlags: []), "F10: 特殊功能"),
        (KeyCombo(keyCode: 103, modifierFlags: []), "F11: 显示桌面"),
        (KeyCombo(keyCode: 111, modifierFlags: []), "F12: 显示仪表盘")
    ]
    
    /// 检查应用程序是否具有辅助功能权限
    /// - Returns: 是否具有权限
    public static func hasAccessibilityPermission() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as NSString: true]
        return AXIsProcessTrustedWithOptions(options)
    }
    
    /// 请求辅助功能权限
    /// - Returns: 是否成功获取权限
    @discardableResult
    public static func requestAccessibilityPermission() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as NSString: true]
        return AXIsProcessTrustedWithOptions(options)
    }
    
    /// 打开系统偏好设置的辅助功能页面
    public static func openAccessibilityPreferences() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
    
    /// 检查热键是否可用（未被系统或其他应用程序注册）
    /// - Parameter keyCombo: 要检查的热键组合
    /// - Returns: 热键是否可用
    public static func isHotkeyAvailable(_ keyCombo: KeyCombo) -> Bool {
        // 检查是否与系统热键冲突
        if let _ = checkSystemHotkeyConflict(keyCombo) {
            return false
        }
        
        // 实际应用中，这里应该检查其他应用程序注册的热键
        // 但由于macOS的安全限制，这需要使用私有API或其他技术
        
        return true
    }
    
    /// 检查热键是否与系统热键冲突
    /// - Parameter keyCombo: 要检查的热键组合
    /// - Returns: 如果冲突，返回冲突描述；否则返回nil
    public static func checkSystemHotkeyConflict(_ keyCombo: KeyCombo) -> String? {
        for (systemKeyCombo, description) in systemHotkeys {
            if keyCombo == systemKeyCombo {
                return description
            }
        }
        return nil
    }
    
    /// 检查热键是否与应用内其他热键冲突
    /// - Parameters:
    ///   - keyCombo: 要检查的热键组合
    ///   - registeredHotKeys: 已注册的热键
    ///   - excludeIdentifier: 要排除的热键标识符（用于编辑现有热键时）
    /// - Returns: 如果冲突，返回冲突的热键标识符；否则返回nil
    public static func checkAppHotkeyConflict(
        _ keyCombo: KeyCombo,
        registeredHotKeys: [String: HotKeyRegistration],
        excludeIdentifier: String? = nil
    ) -> String? {
        for (identifier, registration) in registeredHotKeys {
            if let excludeId = excludeIdentifier, identifier == excludeId {
                continue
            }
            
            if registration.keyCombo == keyCombo {
                return identifier
            }
        }
        return nil
    }
    
    /// 获取当前系统中所有已注册的全局热键
    /// - Returns: 热键组合数组
    public static func getAllSystemHotkeys() -> [KeyCombo] {
        return systemHotkeys.map { $0.keyCombo }
    }
    
    /// 将NSEvent转换为KeyCombo
    /// - Parameter event: 键盘事件
    /// - Returns: 对应的KeyCombo，如果不是键盘事件则返回nil
    public static func keyComboFromEvent(_ event: NSEvent) -> KeyCombo? {
        guard event.type == .keyDown else { return nil }
        
        return KeyCombo(
            keyCode: event.keyCode,
            modifierFlags: event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        )
    }
} 