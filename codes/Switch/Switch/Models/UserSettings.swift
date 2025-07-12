import Foundation
import AppKit
import Combine

// MARK: - 用户设置数据模型
final class UserSettings: ObservableObject {
    static let shared = UserSettings()
    
    @Published var launchAtLogin: Bool = false {
        didSet { 
            save()
            notifySettingsChanged()
        }
    }
    
    @Published var showInMenuBar: Bool = true {
        didSet { 
            save()
            notifySettingsChanged()
        }
    }
    
    @Published var selectedModifierKey: ModifierKey = .command {
        didSet { 
            save()
            notifySettingsChanged()
        }
    }
    
    @Published var applications: [HotkeyApp] = [] {
        didSet { 
            save()
            notifySettingsChanged()
        }
    }
    
    private let userDefaults = UserDefaults.standard
    private let settingsKey = "UserSettings"
    
    private init() {
        loadSettings()
    }
    
    private func save() {
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(SettingsData(
                applications: applications,
                launchAtLogin: launchAtLogin,
                showInMenuBar: showInMenuBar,
                selectedModifierKey: selectedModifierKey
            ))
            userDefaults.set(data, forKey: settingsKey)
        } catch {
            print("保存设置失败: \(error)")
        }
    }
    
    // 添加公共保存方法，供外部调用
    func saveSettings() {
        save()
    }
    
    private func loadSettings() {
        if let data = userDefaults.data(forKey: settingsKey) {
            do {
                let settings = try JSONDecoder().decode(SettingsData.self, from: data)
                self.applications = settings.applications
                self.launchAtLogin = settings.launchAtLogin
                self.showInMenuBar = settings.showInMenuBar
                self.selectedModifierKey = settings.selectedModifierKey
            } catch {
                print("加载设置失败: \(error)")
            }
        }
    }
    
    // 发送设置变化通知
    private func notifySettingsChanged() {
        NotificationCenter.default.post(name: NSNotification.Name("UserSettingsChanged"), object: nil)
    }
}

// MARK: - 修饰键枚举
enum ModifierKey: String, Codable, CaseIterable {
    case none, shift, control, option, command
}

// MARK: - 快捷键应用数据模型
struct HotkeyApp: Identifiable, Codable {
    var id = UUID()
    var name: String
    var path: String
    var shortcut: String?
    
    // 图标不能直接编码，需要单独处理
    var icon: NSImage {
        return NSWorkspace.shared.icon(forFile: path)
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, path, shortcut
    }
}

// MARK: - 用于编码解码的数据结构
struct SettingsData: Codable {
    let applications: [HotkeyApp]
    let launchAtLogin: Bool
    let showInMenuBar: Bool
    let selectedModifierKey: ModifierKey
}

// 移除错误的UserSettings Codable扩展，因为@Published属性不能自动符合Codable
// extension UserSettings: Codable {
//     enum CodingKeys: String, CodingKey {
//         case applications, launchAtLogin, showInMenuBar, selectedModifierKey
//     }
// } 