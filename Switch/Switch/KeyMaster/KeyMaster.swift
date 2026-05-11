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
    
    /// CGEventTap（可拦截并消费事件，防止穿透到其他应用）
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    
    /// 本地事件监视器（当前应用内按键）
    private var localEventMonitor: Any?
    
    /// 指示是否已经启动监听
    private var isMonitoring = false

    /// 定时健康检查：每 1 秒重新 enable tap，确保 tapDisabledByUserInput 后不会长时间失效。
    /// 即使 tap 已经处于开启状态，tapEnable(true) 也是幂等的，不会产生副作用。
    private var tapHealthTimer: Timer?
    
    /// 录制快捷键时仅「跳过已注册热键的匹配与消费」，不关闭 CGEventTap。
    /// 关闭 Tap 会与系统 `tapDisabledByUserInput` 等机制叠加，易导致输入框焦点下全局热键永久失效。
    private var recordingSuspensionDepth = 0
    private let recordingLock = NSLock()

    private var suppressHotkeyMatching: Bool {
        recordingLock.lock()
        let on = recordingSuspensionDepth > 0
        recordingLock.unlock()
        return on
    }
    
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
    
    /// 录制时增加一层「不匹配热键」计数（可嵌套；不操作 CGEventTap）。
    public func pauseForRecording() {
        recordingLock.lock()
        recordingSuspensionDepth += 1
        recordingLock.unlock()
    }

    /// 录制结束减少一层计数。
    public func resumeAfterRecording() {
        recordingLock.lock()
        recordingSuspensionDepth = max(0, recordingSuspensionDepth - 1)
        recordingLock.unlock()
    }

    /// 开始新一轮快捷键录制 UI：清零异常遗留的嵌套，再挂一层暂停（仍不关 Tap）。
    public func beginShortcutCaptureSession() {
        recordingLock.lock()
        recordingSuspensionDepth = 0
        recordingLock.unlock()
        pauseForRecording()
    }

    /// 结束录制 UI：强制退出所有「录制暂停」层，避免 onAppear 重复等导致计数泄漏。
    public func endShortcutCaptureSession() {
        recordingLock.lock()
        recordingSuspensionDepth = 0
        recordingLock.unlock()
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
        
        // keyDown：匹配热键；tapDisabled*：系统停用 Tap 时必须在此回调里重新 enable，否则热键会「突然全部失效」
        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.tapDisabledByTimeout.rawValue)
            | (1 << CGEventType.tapDisabledByUserInput.rawValue)
        let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, refcon -> Unmanaged<CGEvent>? in
                guard let refcon = refcon else { return Unmanaged.passRetained(event) }
                let km = Unmanaged<KeyMaster>.fromOpaque(refcon).takeUnretainedValue()
                return km.handleCGEvent(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        
        if let tap = tap {
            eventTap = tap
            runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            // 定时健康检查：每 1 秒主动 enable 一次，兜底 tapDisabledByUserInput 竞态窗口。
            // tapEnable(true) 对已开启的 tap 是幂等操作，不会重复触发任何事件。
            tapHealthTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                if let tap = self?.eventTap {
                    CGEvent.tapEnable(tap: tap, enable: true)
                }
            }
        } else {
            // 没有辅助功能权限时 CGEventTap 创建失败，回退到观察者模式
            print("KeyMaster: CGEventTap 创建失败，请授予辅助功能权限")
        }

        // 本地监听：与 CGEventTap 并存，本应用内按键也可匹配；录制时仅跳过匹配（不关 Tap），按键交给 ShortcutRecorder。
        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            if self.suppressHotkeyMatching {
                return event
            }
            let combo = KeyCombo(
                keyCode: event.keyCode,
                modifierFlags: event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            )
            for registration in self.registeredHotKeys.values {
                if registration.keyCombo == combo {
                    registration.handler()
                    return nil
                }
            }
            return event
        }
        
        isMonitoring = true
    }
    
    /// 停止热键监听
    private func stopMonitoring() {
        guard isMonitoring else { return }
        
        tapHealthTimer?.invalidate()
        tapHealthTimer = nil

        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
            eventTap = nil
            runLoopSource = nil
        }
        
        if let localMonitor = localEventMonitor {
            NSEvent.removeMonitor(localMonitor)
            localEventMonitor = nil
        }
        
        recordingLock.lock()
        recordingSuspensionDepth = 0
        recordingLock.unlock()

        isMonitoring = false
    }
    
    /// 处理 CGEvent，匹配热键时返回 nil 消费事件，否则透传
    private func handleCGEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
                // 系统有时在 enable 后立刻再次禁用 tap（例如焦点切到带输入框的窗口），
                // 延迟 100ms 再 enable 一次，覆盖该竞态窗口。
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                    if let tap = self?.eventTap {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    }
                }
            }
            return nil
        }

        if suppressHotkeyMatching {
            return Unmanaged.passRetained(event)
        }
        guard type == .keyDown else { return Unmanaged.passRetained(event) }
        
        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let cgFlags = event.flags
        
        var modifiers: NSEvent.ModifierFlags = []
        if cgFlags.contains(.maskCommand) { modifiers.insert(.command) }
        if cgFlags.contains(.maskAlternate) { modifiers.insert(.option) }
        if cgFlags.contains(.maskControl) { modifiers.insert(.control) }
        if cgFlags.contains(.maskShift) { modifiers.insert(.shift) }
        
        let combo = KeyCombo(keyCode: keyCode, modifierFlags: modifiers)
        
        for registration in registeredHotKeys.values {
            if registration.keyCombo == combo {
                DispatchQueue.main.async {
                    registration.handler()
                }
                return nil  // 消费事件，不穿透到其他应用
            }
        }
        
        return Unmanaged.passRetained(event)
    }
} 