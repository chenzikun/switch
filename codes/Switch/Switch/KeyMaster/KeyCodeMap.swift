//
//  KeyCodeMap.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit

/// 提供键码和字符之间的映射
public enum KeyCodeMap {
    
    // MARK: - 键码到字符的映射
    
    /// 标准键码到字符的映射表
    private static let keyCodeToCharacterMap: [UInt16: String] = [
        // 字母键
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
        23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 37: "L",
        38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/",
        45: "N", 46: "M", 47: ".",
        
        // 数字键盘
        65: ".", 67: "*", 69: "+", 71: "Clear", 75: "/", 76: "Return",
        78: "-", 81: "=", 82: "0", 83: "1", 84: "2", 85: "3", 86: "4",
        87: "5", 88: "6", 89: "7", 91: "8", 92: "9",
        
        // 功能键和特殊键
        36: "Return", 48: "Tab", 49: "Space", 51: "Delete", 53: "Escape",
        55: "Command", 56: "Shift", 57: "Caps Lock", 58: "Option", 59: "Control",
        60: "Right Shift", 61: "Right Option", 62: "Right Control", 63: "Function",
        
        // 方向键
        123: "←", 124: "→", 125: "↓", 126: "↑",
        
        // F键
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        105: "F13", 107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18",
        80: "F19", 90: "F20",
        
        // 其他特殊键
        114: "Help", 115: "Home", 116: "Page Up", 117: "Delete Forward", 119: "End",
        121: "Page Down"
    ]
    
    /// 字符到键码的映射表（由keyCodeToCharacterMap反转生成）
    private static let characterToKeyCodeMap: [String: UInt16] = {
        var map: [String: UInt16] = [:]
        for (keyCode, character) in keyCodeToCharacterMap {
            map[character.uppercased()] = keyCode
        }
        return map
    }()
    
    // MARK: - 公共方法
    
    /// 获取指定键码对应的字符
    /// - Parameter keyCode: 键码
    /// - Returns: 对应的字符，如果没有映射则返回nil
    public static func character(for keyCode: UInt16) -> String? {
        return keyCodeToCharacterMap[keyCode]
    }
    
    /// 获取指定字符对应的键码
    /// - Parameter character: 字符（不区分大小写）
    /// - Returns: 对应的键码，如果没有映射则返回nil
    public static func keyCode(for character: String) -> UInt16? {
        return characterToKeyCodeMap[character.uppercased()]
    }
    
    /// 获取指定键码的可读名称
    /// - Parameter keyCode: 键码
    /// - Returns: 可读名称，如果没有映射则返回"Unknown"
    public static func readableName(for keyCode: UInt16) -> String {
        return keyCodeToCharacterMap[keyCode] ?? "Unknown"
    }
    
    /// 获取指定修饰符标志的可读字符串表示
    /// - Parameter modifierFlags: 修饰符标志
    /// - Returns: 可读字符串，例如"⌘⇧"
    public static func readableModifiers(_ modifierFlags: NSEvent.ModifierFlags) -> String {
        var result = ""
        
        // 按照macOS标准顺序添加修饰符符号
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
        
        return result
    }
    
    /// 获取键码和修饰符的完整可读表示
    /// - Parameters:
    ///   - keyCode: 键码
    ///   - modifierFlags: 修饰符标志
    /// - Returns: 可读字符串，例如"⌘⇧A"
    public static func readableString(keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags) -> String {
        let modifiersString = readableModifiers(modifierFlags)
        let keyString = character(for: keyCode) ?? "Unknown"
        return modifiersString + keyString
    }
    
    // 添加键码到字符的映射方法
    static func keyEquivalent(for keyCode: UInt16) -> String? {
        let keyMapping: [UInt16: String] = [
            // 数字键
            29: "0", 18: "1", 19: "2", 20: "3", 21: "4", 23: "5",
            22: "6", 26: "7", 28: "8", 25: "9",
            
            // 字母键
            0: "A", 11: "B", 8: "C", 2: "D", 14: "E", 3: "F",
            5: "G", 4: "H", 34: "I", 38: "J", 40: "K", 37: "L",
            46: "M", 45: "N", 31: "O", 35: "P", 12: "Q", 15: "R",
            1: "S", 17: "T", 32: "U", 9: "V", 13: "W", 7: "X",
            16: "Y", 6: "Z",
            
            // 功能键
            49: "Space", 36: "Return", 53: "Escape", 51: "Delete",
            48: "Tab", 126: "↑", 125: "↓", 123: "←", 124: "→",
            
            // F键
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5",
            97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10",
            103: "F11", 111: "F12"
        ]
        
        return keyMapping[keyCode]
    }
} 