import Foundation
import SwiftUI
import AppKit

// MARK: - 快捷键录制器
class ShortcutRecorder: ObservableObject {
    @Published var isRecording = false
    @Published var recordedShortcut = ""
    @Published var displayShortcut = ""
    
    private var eventMonitor: Any?
    private var pressedModifiers: NSEvent.ModifierFlags = []
    private var pressedKey: String = ""
    
    /// 仅移除本地监听器；KeyMaster 的暂停/恢复由 `beginShortcutCaptureSession` / `endShortcutCaptureSession` 成对管理
    private func removeEventMonitorIfNeeded() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    /// 在视图出现时调用；会先清理旧 monitor，避免 init + onAppear 双重注册导致监听器泄漏
    func startRecording() {
        removeEventMonitorIfNeeded()
        
        isRecording = true
        recordedShortcut = ""
        displayShortcut = NSLocalizedString("waiting_for_keys", comment: "")
        
        KeyMaster.shared.beginShortcutCaptureSession()

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handleKeyEvent(event)
            return nil
        }
    }
    
    func stopRecording() {
        isRecording = false
        removeEventMonitorIfNeeded()
        KeyMaster.shared.endShortcutCaptureSession()
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        // 忽略单独的修饰键事件
        if event.type == .flagsChanged {
            return
        }
        
        // 确保有修饰键
        guard event.modifierFlags.contains(.command) ||
              event.modifierFlags.contains(.option) ||
              event.modifierFlags.contains(.control) ||
              event.modifierFlags.contains(.shift) else {
            return
        }
        
        // 构建快捷键字符串
        var components: [String] = []
        
        if event.modifierFlags.contains(.control) {
            components.append("⌃")
        }
        if event.modifierFlags.contains(.option) {
            components.append("⌥")
        }
        if event.modifierFlags.contains(.shift) {
            components.append("⇧")
        }
        if event.modifierFlags.contains(.command) {
            components.append("⌘")
        }
        
        // 添加按键字符
        if let keyEquivalent = KeyCodeMap.keyEquivalent(for: event.keyCode) {
            components.append(keyEquivalent.uppercased())
        }
        
        // 更新记录的快捷键
        recordedShortcut = components.joined()
        displayShortcut = recordedShortcut.isEmpty ? "按下快捷键..." : recordedShortcut
    }
} 