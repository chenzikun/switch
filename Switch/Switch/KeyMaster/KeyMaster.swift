//
//  KeyMaster.swift
//  Switch
//
//  Created by zicorn on 2025/6/19.
//

import Foundation
import AppKit

/// KeyMaster: 现代化的macOS全局快捷键管理框架
///
/// 提供简洁、类型安全的API来注册和管理全局键盘快捷键，
/// 使用现代Cocoa API替代过时的Carbon API。
public final class KeyMaster {
    
    // MARK: - 单例
    
    /// 共享实例
    public static let shared = KeyMaster()
    
    // MARK: - 属性
    
    /// 当前注册的所有热键
    private var registeredHotKeys: [String: HotKeyRegistration] = [:]
    
    /// 全局事件监视器
    private var globalEventMonitor: Any?
    
    /// 本地事件监视器
    private var localEventMonitor: Any?
    
    /// 指示是否已经启动监听
    private var isMonitoring = false
    
    // MARK: - 初始化
    
    private init() {
        // 私有初始化，强制使用单例
    }
    
    deinit {
        stopMonitoring()
    }
    
    // MARK: - 公共API
    
    /// 注册一个全局热键
    /// - Parameters:
    ///   - keyCombo: 热键组合
    ///   - identifier: 热键的唯一标识符，如果为nil则自动生成
    ///   - handler: 热键触发时执行的闭包
    /// - Returns: 注册的热键标识符，可用于后续取消注册
    /// - Throws: 如果热键冲突或无效，则抛出KeyMasterError
    @discardableResult
    public func register(
        keyCombo: KeyCombo,
        identifier: String? = nil,
        handler: @escaping () -> Void
    ) throws -> String {
        let id = identifier ?? UUID().uuidString
        
        // 检查热键是否与系统热键冲突
        if let conflictDescription = KeyMasterUtils.checkSystemHotkeyConflict(keyCombo) {
            throw KeyMasterError.hotkeyConflict(description: conflictDescription)
        }
        
        // 检查热键是否与应用内其他热键冲突
        if let conflictId = KeyMasterUtils.checkAppHotkeyConflict(
            keyCombo,
            registeredHotKeys: registeredHotKeys,
            excludeIdentifier: id
        ) {
            let conflictApp = registeredHotKeys[conflictId]?.description() ?? conflictId
            throw KeyMasterError.hotkeyConflict(description: "与已注册的热键冲突: \(conflictApp)")
        }
        
        // 如果已存在相同ID的热键，先取消注册
        if registeredHotKeys[id] != nil {
            unregister(with: id)
        }
        
        // 创建新的热键注册
        let registration = HotKeyRegistration(
            keyCombo: keyCombo,
            identifier: id,
            handler: handler
        )
        
        // 添加到注册表
        registeredHotKeys[id] = registration
        
        // 确保监听已启动
        startMonitoringIfNeeded()
        
        return id
    }
    
    /// 注册一个全局热键（不抛出错误的版本）
    /// - Parameters:
    ///   - keyCombo: 热键组合
    ///   - identifier: 热键的唯一标识符，如果为nil则自动生成
    ///   - handler: 热键触发时执行的闭包
    /// - Returns: 注册的热键标识符，如果注册失败则返回nil
    @discardableResult
    public func registerSafely(
        keyCombo: KeyCombo,
        identifier: String? = nil,
        handler: @escaping () -> Void
    ) -> String? {
        let id = identifier ?? UUID().uuidString
        
        // 检查热键是否与系统热键冲突
        if let conflictDescription = KeyMasterUtils.checkSystemHotkeyConflict(keyCombo) {
            print("注册热键失败: 与系统热键冲突: \(conflictDescription)")
            return nil
        }
        
        // 检查热键是否与应用内其他热键冲突
        if let conflictId = KeyMasterUtils.checkAppHotkeyConflict(
            keyCombo,
            registeredHotKeys: registeredHotKeys,
            excludeIdentifier: id
        ) {
            let conflictApp = registeredHotKeys[conflictId]?.description() ?? conflictId
            print("注册热键失败: 与已注册的热键冲突: \(conflictApp)")
            return nil
        }
        
        // 如果已存在相同ID的热键，先取消注册
        if registeredHotKeys[id] != nil {
            unregister(with: id)
        }
        
        // 创建新的热键注册
        let registration = HotKeyRegistration(
            keyCombo: keyCombo,
            identifier: id,
            handler: handler
        )
        
        // 添加到注册表
        registeredHotKeys[id] = registration
        
        // 确保监听已启动
        startMonitoringIfNeeded()
        
        return id
    }
    
    /// 注销指定标识符的热键
    /// - Parameter identifier: 热键标识符
    /// - Returns: 是否成功注销
    @discardableResult
    public func unregister(with identifier: String) -> Bool {
        guard registeredHotKeys[identifier] != nil else {
            return false
        }
        
        registeredHotKeys.removeValue(forKey: identifier)
        
        // 如果没有注册的热键了，停止监听
        if registeredHotKeys.isEmpty {
            stopMonitoring()
        }
        
        return true
    }
    
    /// 注销所有热键
    public func unregisterAll() {
        registeredHotKeys.removeAll()
        stopMonitoring()
    }
    
    /// 检查是否已注册指定的热键组合
    /// - Parameter keyCombo: 要检查的热键组合
    /// - Returns: 是否已注册
    public func isRegistered(keyCombo: KeyCombo) -> Bool {
        return registeredHotKeys.values.contains { $0.keyCombo == keyCombo }
    }
    
    /// 获取指定热键组合的标识符
    /// - Parameter keyCombo: 热键组合
    /// - Returns: 标识符，如果未注册则返回nil
    public func identifier(for keyCombo: KeyCombo) -> String? {
        return registeredHotKeys.first { $0.value.keyCombo == keyCombo }?.key
    }
    
    /// 检查热键是否与系统或已注册的热键冲突
    /// - Parameters:
    ///   - keyCombo: 要检查的热键组合
    ///   - excludeIdentifier: 要排除的热键标识符（用于编辑现有热键时）
    /// - Returns: 冲突描述，如果没有冲突则返回nil
    public func checkHotkeyConflict(keyCombo: KeyCombo, excludeIdentifier: String? = nil) -> String? {
        // 检查系统热键冲突
        if let conflictDescription = KeyMasterUtils.checkSystemHotkeyConflict(keyCombo) {
            return "与系统热键冲突: \(conflictDescription)"
        }
        
        // 检查应用内热键冲突
        if let conflictId = KeyMasterUtils.checkAppHotkeyConflict(
            keyCombo,
            registeredHotKeys: registeredHotKeys,
            excludeIdentifier: excludeIdentifier
        ) {
            let conflictApp = registeredHotKeys[conflictId]?.description() ?? conflictId
            return "与已注册的热键冲突: \(conflictApp)"
        }
        
        return nil
    }
    
    // MARK: - 事件监听
    
    /// 启动热键监听（如果尚未启动）
    private func startMonitoringIfNeeded() {
        guard !isMonitoring else { return }
        
        // 设置全局事件监听器（监听所有应用程序的按键事件）
        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.keyDown, .flagsChanged]
        ) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        
        // 设置本地事件监听器（监听当前应用程序的按键事件）
        localEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .flagsChanged]
        ) { [weak self] event in
            self?.handleKeyEvent(event)
            return event
        }
        
        isMonitoring = true
    }
    
    /// 停止热键监听
    private func stopMonitoring() {
        guard isMonitoring else { return }
        
        if let globalMonitor = globalEventMonitor {
            NSEvent.removeMonitor(globalMonitor)
            globalEventMonitor = nil
        }
        
        if let localMonitor = localEventMonitor {
            NSEvent.removeMonitor(localMonitor)
            localEventMonitor = nil
        }
        
        isMonitoring = false
    }
    
    /// 处理键盘事件
    /// - Parameter event: 键盘事件
    private func handleKeyEvent(_ event: NSEvent) {
        // 只处理keyDown事件，忽略flagsChanged事件
        // 这样可以确保只有当用户按下非修饰键时才触发热键
        guard event.type == .keyDown else { return }
        
        // 创建当前按键组合
        let currentKeyCombo = KeyCombo(
            keyCode: event.keyCode,
            modifierFlags: event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        )
        
        // 查找匹配的热键并触发其处理程序
        for registration in registeredHotKeys.values {
            if registration.keyCombo == currentKeyCombo {
                registration.handler()
                break
            }
        }
    }
} 