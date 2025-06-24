//
//  KeyCombo.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit

/// 表示键盘快捷键组合（键码+修饰符）
public struct KeyCombo: Hashable, Codable {
    
    // MARK: - 属性
    
    /// 键码
    public let keyCode: UInt16
    
    /// 修饰符标志
    public let modifierFlags: NSEvent.ModifierFlags
    
    // MARK: - 初始化
    
    /// 使用键码和修饰符标志创建热键组合
    /// - Parameters:
    ///   - keyCode: 键码
    ///   - modifierFlags: 修饰符标志
    public init(keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        // 只保留设备无关的修饰符标志
        self.modifierFlags = modifierFlags.intersection(.deviceIndependentFlagsMask)
    }
    
    /// 使用字符和修饰符标志创建热键组合
    /// - Parameters:
    ///   - character: 字符
    ///   - modifierFlags: 修饰符标志
    public init?(character: String, modifierFlags: NSEvent.ModifierFlags) {
        guard let keyCode = KeyCodeMap.keyCode(for: character) else {
            return nil
        }
        
        self.init(keyCode: keyCode, modifierFlags: modifierFlags)
    }
    
    /// 从字符串表示创建热键组合（例如："⌘⇧A"）
    /// - Parameter string: 热键的字符串表示
    public init?(string: String) {
        // 解析修饰符
        var modifierFlags: NSEvent.ModifierFlags = []
        var characterPart = string
        
        // 检查并移除修饰符符号
        if string.contains("⌘") {
            modifierFlags.insert(.command)
            characterPart = characterPart.replacingOccurrences(of: "⌘", with: "")
        }
        if string.contains("⌥") {
            modifierFlags.insert(.option)
            characterPart = characterPart.replacingOccurrences(of: "⌥", with: "")
        }
        if string.contains("⌃") {
            modifierFlags.insert(.control)
            characterPart = characterPart.replacingOccurrences(of: "⌃", with: "")
        }
        if string.contains("⇧") {
            modifierFlags.insert(.shift)
            characterPart = characterPart.replacingOccurrences(of: "⇧", with: "")
        }
        
        // 提取字符部分
        characterPart = characterPart.trimmingCharacters(in: .whitespaces)
        
        // 如果没有剩余字符，则无效
        if characterPart.isEmpty {
            return nil
        }
        
        // 获取键码
        guard let keyCode = KeyCodeMap.keyCode(for: characterPart) else {
            return nil
        }
        
        self.init(keyCode: keyCode, modifierFlags: modifierFlags)
    }
    
    // MARK: - 方法
    
    /// 获取热键组合的可读字符串表示
    /// - Returns: 可读字符串，如"⌘⇧A"
    public func stringRepresentation() -> String {
        var result = ""
        
        // 添加修饰符符号（按照macOS标准顺序）
        if modifierFlags.contains(.control) {
            result += "⌃"
        }
        if modifierFlags.contains(.option) {
            result += "⌥"
        }
        if modifierFlags.contains(.shift) {
            result += "⇧"
        }
        if modifierFlags.contains(.command) {
            result += "⌘"
        }
        
        // 添加键的字符表示
        if let character = KeyCodeMap.character(for: keyCode) {
            result += character
        }
        
        return result
    }
    
    // MARK: - Hashable
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(keyCode)
        hasher.combine(modifierFlags.rawValue)
    }
    
    // MARK: - Equatable
    
    public static func == (lhs: KeyCombo, rhs: KeyCombo) -> Bool {
        return lhs.keyCode == rhs.keyCode && 
               lhs.modifierFlags.intersection(.deviceIndependentFlagsMask) == 
               rhs.modifierFlags.intersection(.deviceIndependentFlagsMask)
    }
    
    // MARK: - Codable
    
    private enum CodingKeys: String, CodingKey {
        case keyCode
        case modifierFlags
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        keyCode = try container.decode(UInt16.self, forKey: .keyCode)
        let rawValue = try container.decode(UInt.self, forKey: .modifierFlags)
        modifierFlags = NSEvent.ModifierFlags(rawValue: rawValue)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(keyCode, forKey: .keyCode)
        try container.encode(modifierFlags.rawValue, forKey: .modifierFlags)
    }
} 