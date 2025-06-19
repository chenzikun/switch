import Foundation
import SwiftUI

// MARK: - 用户设置数据模型
class UserSettings: ObservableObject {
    static let shared = UserSettings()
    
    @Published var launchAtLogin: Bool = false {
        didSet { save() }
    }
    
    @Published var showInMenuBar: Bool = true {
        didSet { save() }
    }
    
    @Published var selectedModifierKey: ModifierKey = .option {
        didSet { save() }
    }
    
    @Published var applications: [HotkeyApp] = [] {
        didSet { save() }
    }
    
    private let userDefaults = UserDefaults.standard
    private let settingsKey = "HotkeyMacOSSettings"
    
    init() {
        load()
    }
    
    private func save() {
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(SettingsData(
                launchAtLogin: launchAtLogin,
                showInMenuBar: showInMenuBar,
                selectedModifierKey: selectedModifierKey,
                applications: applications
            ))
            userDefaults.set(data, forKey: settingsKey)
        } catch {
            print("保存设置失败: \(error)")
        }
    }
    
    private func load() {
        guard let data = userDefaults.data(forKey: settingsKey) else { return }
        
        let decoder = JSONDecoder()
        do {
            let settings = try decoder.decode(SettingsData.self, from: data)
            launchAtLogin = settings.launchAtLogin
            showInMenuBar = settings.showInMenuBar
            selectedModifierKey = settings.selectedModifierKey
            applications = settings.applications
        } catch {
            print("加载设置失败: \(error)")
        }
    }
}

// MARK: - 可编码的设置数据结构
struct SettingsData: Codable {
    let launchAtLogin: Bool
    let showInMenuBar: Bool
    let selectedModifierKey: ModifierKey
    let applications: [HotkeyApp]
}

// MARK: - 修饰键枚举
enum ModifierKey: String, CaseIterable, Codable {
    case shift = "Shift"
    case control = "Control"
    case option = "Option"
    case command = "Command"
    
    var displayName: String {
        return self.rawValue
    }
}

// MARK: - 快捷键应用数据模型
struct HotkeyApp: Identifiable, Codable {
    let id = UUID()
    let name: String
    let path: String
    let iconData: Data?
    var shortcut: String?
    
    init(name: String, path: String, icon: NSImage?, shortcut: String? = nil) {
        self.name = name
        self.path = path
        self.iconData = icon?.tiffRepresentation
        self.shortcut = shortcut
    }
    
    var icon: NSImage {
        if let iconData = iconData,
           let nsImage = NSImage(data: iconData) {
            return nsImage
        }
        return NSWorkspace.shared.icon(forFile: path)
    }
}

// MARK: - 扩展支持Codable
extension HotkeyApp {
    private enum CodingKeys: String, CodingKey {
        case name, path, iconData, shortcut
    }
} 