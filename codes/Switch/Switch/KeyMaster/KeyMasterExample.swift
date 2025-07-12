//
//  KeyMasterExample.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit
import UserNotifications

/// KeyMaster框架使用示例
class KeyMasterExample {
    
    /// 演示KeyMaster框架的基本用法
    static func demonstrateBasicUsage() {
        // 1. 检查辅助功能权限
        if !KeyMasterUtils.hasAccessibilityPermission() {
            print("需要辅助功能权限才能使用全局热键")
            KeyMasterUtils.requestAccessibilityPermission()
            return
        }
        
        // 请求通知权限
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if granted {
                print("通知权限已授予")
            } else if let error = error {
                print("通知权限请求失败: \(error)")
            }
        }
        
        // 2. 注册热键
        
        // 方法1：使用键码和修饰符
        let commandShiftA = KeyCombo(
            keyCode: 0, // 'A'键
            modifierFlags: [.command, .shift]
        )
        
        let id1 = KeyMaster.shared.registerSafely(
            keyCombo: commandShiftA,
            identifier: nil as String?,
            handler: {
                print("按下了Command+Shift+A")
                NSSound.beep()
            }
        )
        print("已注册热键: \(commandShiftA.stringRepresentation()), ID: \(id1 ?? "未注册")")
        
        // 方法2：使用字符和修饰符
        if let optionControlP = KeyCombo(character: "P", modifierFlags: [.option, .control]) {
            let id2 = KeyMaster.shared.registerSafely(
                keyCombo: optionControlP,
                identifier: nil as String?,
                handler: {
                    print("按下了Option+Control+P")
                    
                    // 显示通知
                    showNotification(title: "热键触发", body: "您按下了Option+Control+P")
                }
            )
            print("已注册热键: \(optionControlP.stringRepresentation()), ID: \(id2 ?? "未注册")")
        }
        
        // 方法3：使用字符串表示
        if let commandF = KeyCombo(string: "⌘F") {
            let id3 = KeyMaster.shared.registerSafely(
                keyCombo: commandF,
                identifier: "com.example.find",
                handler: {
                    print("按下了Command+F")
                    
                    // 打开查找对话框
                    // ...
                }
            )
            print("已注册热键: \(commandF.stringRepresentation()), ID: \(id3 ?? "未注册")")
        }
        
        // 使用自定义标识符注册热键
        if let commandF = KeyCombo(character: "F", modifierFlags: [.command]) {
            let customId = "MyCustomHotkeyID"
            let id3 = KeyMaster.shared.registerSafely(
                keyCombo: commandF,
                identifier: customId,
                handler: {
                    print("按下了Command+F")
                }
            )
            print("已注册热键: \(commandF.stringRepresentation()), ID: \(id3 ?? "未注册")")
        }
        
        // 注册多个热键
        let keyComboStrings = ["⌘1", "⌘2", "⌘3", "⌘4"]
        
        for (_, comboString) in keyComboStrings.enumerated() {
            if let keyCombo = KeyCombo(string: comboString) {
                let id = KeyMaster.shared.registerSafely(
                    keyCombo: keyCombo,
                    identifier: nil as String?,
                    handler: {
                        print("按下了\(comboString)")
                    }
                )
                print("已注册热键: \(comboString), ID: \(id ?? "未注册")")
            } else {
                print("无法解析热键组合: \(comboString)")
            }
        }
        
        // 3. 检查热键是否已注册
        if let commandF = KeyCombo(string: "⌘F") {
            let isRegistered = KeyMaster.shared.isRegistered(keyCombo: commandF)
            print("Command+F 是否已注册: \(isRegistered)")
            
            if isRegistered {
                if let id = KeyMaster.shared.identifier(for: commandF) {
                    print("Command+F 的注册ID: \(id)")
                }
            }
        }
        
        // 4. 注销热键
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            print("注销Command+F热键")
            KeyMaster.shared.unregister(with: "com.example.find")
        }
        
        // 5. 注销所有热键
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) {
            print("注销所有热键")
            KeyMaster.shared.unregisterAll()
        }
    }
    
    /// 演示在应用程序中集成KeyMaster
    static func integrateWithApp() {
        // 在应用程序启动时检查权限
        if !KeyMasterUtils.hasAccessibilityPermission() {
            // 显示权限请求对话框
            let alert = NSAlert()
            alert.messageText = "需要辅助功能权限"
            alert.informativeText = "此应用程序需要辅助功能权限才能监听全局热键。请在系统偏好设置中授予权限。"
            alert.addButton(withTitle: "打开系统偏好设置")
            alert.addButton(withTitle: "稍后")
            
            if alert.runModal() == .alertFirstButtonReturn {
                KeyMasterUtils.openAccessibilityPreferences()
            }
        }
        
        // 从用户设置加载热键
        loadHotKeysFromUserSettings()
    }
    
    /// 从用户设置加载热键
    private static func loadHotKeysFromUserSettings() {
        // 这里应该从UserDefaults或其他存储中加载热键设置
        // 示例:
        let userDefaults = UserDefaults.standard
        if let savedHotkeys = userDefaults.dictionary(forKey: "AppHotkeys") as? [String: String] {
            for (action, hotkeyString) in savedHotkeys {
                if let keyCombo = KeyCombo(string: hotkeyString) {
                    let _ = KeyMaster.shared.registerSafely(
                        keyCombo: keyCombo,
                        identifier: action,
                        handler: {
                            // 执行相应的操作
                            print("触发操作: \(action)")
                        }
                    )
                }
            }
        }
    }
    
    /// 显示系统通知
    private static func showNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound.default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("通知发送失败: \(error)")
            }
        }
    }
} 