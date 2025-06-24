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
    
    init() {
        // 初始化时自动开始录制
        startRecording()
    }
    
    func startRecording() {
        isRecording = true
        recordedShortcut = ""
        displayShortcut = NSLocalizedString("waiting_for_keys", comment: "")
        
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handleKeyEvent(event)
            return nil // 阻止事件继续传播
        }
    }
    
    func stopRecording() {
        isRecording = false
        
        // 移除事件监听器
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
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