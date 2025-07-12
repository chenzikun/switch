//
//  HotKeyRegistration.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation

/// 表示已注册的热键
public class HotKeyRegistration {
    
    // MARK: - 属性
    
    /// 热键组合
    public let keyCombo: KeyCombo
    
    /// 热键标识符
    public let identifier: String
    
    /// 热键触发时执行的处理程序
    public let handler: () -> Void
    
    /// 注册时间
    public let registrationTime: Date
    
    // MARK: - 初始化
    
    /// 创建热键注册
    /// - Parameters:
    ///   - keyCombo: 热键组合
    ///   - identifier: 热键标识符
    ///   - handler: 热键触发时执行的处理程序
    public init(keyCombo: KeyCombo, identifier: String, handler: @escaping () -> Void) {
        self.keyCombo = keyCombo
        self.identifier = identifier
        self.handler = handler
        self.registrationTime = Date()
    }
    
    // MARK: - 方法
    
    /// 获取热键的可读字符串表示
    /// - Returns: 可读字符串，例如"⌘⇧A (id: com.app.copy)"
    public func description() -> String {
        return "\(keyCombo.stringRepresentation()) (id: \(identifier))"
    }
} 