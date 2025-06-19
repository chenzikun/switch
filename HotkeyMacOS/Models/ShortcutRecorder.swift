import Foundation
import SwiftUI
import Carbon

// MARK: - 快捷键录制器
class ShortcutRecorder: ObservableObject {
    @Published var isRecording = false
    @Published var recordedShortcut = ""
    @Published var displayShortcut = ""
    
    private var eventMonitor: Any?
    private var pressedModifiers: NSEvent.ModifierFlags = []
    private var pressedKey: String = ""
    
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
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent) {
        switch event.type {
        case .flagsChanged:
            handleModifierChange(event)
        case .keyDown:
            handleKeyDown(event)
        default:
            break
        }
    }
    
    private func handleModifierChange(_ event: NSEvent) {
        let newModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        
        if newModifiers != pressedModifiers {
            pressedModifiers = newModifiers
            updateDisplay()
        }
    }
    
    private func handleKeyDown(_ event: NSEvent) {
        let keyCode = event.keyCode
        let keyString = keyCodeToString(keyCode)
        
        if !keyString.isEmpty && !pressedModifiers.isEmpty {
            pressedKey = keyString
            recordedShortcut = createShortcutString()
            displayShortcut = recordedShortcut
            
            // 延迟停止录制，让用户看到结果
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.stopRecording()
            }
        }
    }
    
    private func updateDisplay() {
        var components: [String] = []
        
        if pressedModifiers.contains(.command) {
            components.append("⌘")
        }
        if pressedModifiers.contains(.option) {
            components.append("⌥")
        }
        if pressedModifiers.contains(.control) {
            components.append("⌃")
        }
        if pressedModifiers.contains(.shift) {
            components.append("⇧")
        }
        
        displayShortcut = components.joined() + (pressedKey.isEmpty ? "" : pressedKey)
    }
    
    private func createShortcutString() -> String {
        var components: [String] = []
        
        if pressedModifiers.contains(.command) {
            components.append("⌘")
        }
        if pressedModifiers.contains(.option) {
            components.append("⌥")
        }
        if pressedModifiers.contains(.control) {
            components.append("⌃")
        }
        if pressedModifiers.contains(.shift) {
            components.append("⇧")
        }
        
        components.append(pressedKey)
        return components.joined()
    }
    
    private func keyCodeToString(_ keyCode: UInt16) -> String {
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
        
        return keyMapping[keyCode] ?? "?"
    }
    
    deinit {
        stopRecording()
    }
} 