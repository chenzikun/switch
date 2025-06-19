import SwiftUI

struct SettingsView: View {
    let onBack: () -> Void
    @State private var selectedTab: SettingsTab = .defaultConfig
    @StateObject private var userSettings = UserSettings.shared
    
    enum SettingsTab: String, CaseIterable {
        case defaultConfig = "default_config"
        case manualConfig = "manual_config"
        
        var localizedString: String {
            NSLocalizedString(self.rawValue, comment: "")
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 标签页选择器
            HStack {
                ForEach(SettingsTab.allCases, id: \.self) { tab in
                    Button(tab.localizedString) {
                        selectedTab = tab
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(selectedTab == tab ? Color.blue : Color.clear)
                    .foregroundColor(selectedTab == tab ? .white : .primary)
                    .cornerRadius(8)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            
            Divider()
                .padding(.top, 12)
            
            // 内容区域
            Group {
                switch selectedTab {
                case .defaultConfig:
                    DefaultConfigView()
                case .manualConfig:
                    ManualConfigView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environmentObject(userSettings)
            
            Divider()
            
            // 返回按钮
            HStack {
                Spacer()
                Button(NSLocalizedString("back_to_main", comment: "")) {
                    onBack()
                }
                .buttonStyle(.borderedProminent)
                Spacer()
            }
            .padding()
        }
    }
}

struct DefaultConfigView: View {
    @EnvironmentObject var userSettings: UserSettings
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // 基本设置
                VStack(alignment: .leading, spacing: 16) {
                    Text(NSLocalizedString("basic_settings", comment: ""))
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    HStack {
                        Toggle(NSLocalizedString("launch_at_login", comment: ""), isOn: $userSettings.launchAtLogin)
                        Spacer()
                    }
                    
                    HStack {
                        Toggle(NSLocalizedString("show_in_menu_bar", comment: ""), isOn: $userSettings.showInMenuBar)
                        Spacer()
                    }
                }
                
                // Dock快捷按钮面板（键盘样式布局）
                VStack(alignment: .leading, spacing: 16) {
                    Text(NSLocalizedString("dock_shortcut_panel", comment: ""))
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(NSLocalizedString("modifier_key_instruction", comment: ""))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    // 键盘样式布局的修饰键选择器
                    KeyboardStyleModifierSelector()
                        .environmentObject(userSettings)
                }
                
                Spacer()
            }
            .padding()
        }
    }
}

// MARK: - 键盘样式修饰键选择器
struct KeyboardStyleModifierSelector: View {
    @EnvironmentObject var userSettings: UserSettings
    
    var body: some View {
        VStack(spacing: 12) {
            // 第一行：Command 和 Option
            HStack(spacing: 12) {
                ModifierKeyButton(
                    key: .command,
                    isSelected: userSettings.selectedModifierKey == .command
                ) {
                    userSettings.selectedModifierKey = .command
                }
                
                ModifierKeyButton(
                    key: .option,
                    isSelected: userSettings.selectedModifierKey == .option
                ) {
                    userSettings.selectedModifierKey = .option
                }
                
                Spacer()
            }
            
            // 第二行：Control 和 Shift
            HStack(spacing: 12) {
                ModifierKeyButton(
                    key: .control,
                    isSelected: userSettings.selectedModifierKey == .control
                ) {
                    userSettings.selectedModifierKey = .control
                }
                
                ModifierKeyButton(
                    key: .shift,
                    isSelected: userSettings.selectedModifierKey == .shift
                ) {
                    userSettings.selectedModifierKey = .shift
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

// MARK: - 键盘样式按键按钮
struct ModifierKeyButton: View {
    let key: ModifierKey
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(keySymbol)
                    .font(.title2)
                    .fontWeight(.medium)
                
                Text(NSLocalizedString(key.localizedKey, comment: ""))
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(width: 80, height: 60)
            .background(isSelected ? Color.blue : Color(NSColor.controlColor))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
    
    private var keySymbol: String {
        switch key {
        case .command: return "⌘"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        }
    }
}

struct ManualConfigView: View {
    @EnvironmentObject var userSettings: UserSettings
    @State private var showingFilePicker = false
    
    var body: some View {
        VStack {
            // 应用程序列表
            ScrollView {
                if userSettings.applications.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "apps.iphone")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        
                        Text(NSLocalizedString("no_applications", comment: ""))
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    LazyVStack(spacing: 1) {
                        ForEach(userSettings.applications.indices, id: \.self) { index in
                            HotkeyAppRow(
                                app: $userSettings.applications[index],
                                onRemove: {
                                    userSettings.applications.remove(at: index)
                                }
                            )
                            .background(Color(NSColor.controlBackgroundColor))
                            
                            if index < userSettings.applications.count - 1 {
                                Divider()
                            }
                        }
                    }
                }
            }
            .background(Color(NSColor.textBackgroundColor))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
            
            // 添加按钮
            HStack {
                Spacer()
                Button(action: {
                    showingFilePicker = true
                }) {
                    HStack {
                        Image(systemName: "plus")
                        Text(NSLocalizedString("add_application", comment: ""))
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.top, 16)
            
            Spacer()
        }
        .padding()
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.application],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    addApplication(from: url)
                }
            case .failure(let error):
                print(NSLocalizedString("file_selection_failed", comment: "") + ": \(error)")
            }
        }
    }
    
    private func addApplication(from url: URL) {
        // 请求访问权限
        guard url.startAccessingSecurityScopedResource() else {
            print(NSLocalizedString("cannot_access_file", comment: "") + ": \(url)")
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        let app = HotkeyApp(
            name: url.deletingPathExtension().lastPathComponent,
            path: url.path,
            icon: icon,
            shortcut: nil
        )
        userSettings.applications.append(app)
    }
}

struct HotkeyAppRow: View {
    @Binding var app: HotkeyApp
    let onRemove: () -> Void
    @State private var isEditingShortcut = false
    
    var body: some View {
        HStack(spacing: 12) {
            // 应用图标
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 32, height: 32)
            
            // 应用名称
            Text(app.name)
                .font(.system(size: 14))
                .lineLimit(1)
                .frame(width: 120, alignment: .leading)
            
            // 快捷键
            Button(app.shortcut ?? NSLocalizedString("click_to_set", comment: "")) {
                isEditingShortcut = true
            }
            .buttonStyle(PlainButtonStyle())
            .foregroundColor(app.shortcut != nil ? .primary : .secondary)
            .frame(width: 120, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(NSColor.controlColor))
            .cornerRadius(6)
            .sheet(isPresented: $isEditingShortcut) {
                ShortcutRecorderView(shortcut: Binding(
                    get: { app.shortcut ?? "" },
                    set: { newValue in
                        app.shortcut = newValue.isEmpty ? nil : newValue
                    }
                ))
            }
            
            Spacer()
            
            // 删除按钮 - 增大尺寸
            Button(action: onRemove) {
                Image(systemName: "trash")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.red)
            }
            .buttonStyle(PlainButtonStyle())
            .frame(width: 32, height: 32)
            .background(Color.red.opacity(0.1))
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

struct ShortcutRecorderView: View {
    @Binding var shortcut: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recorder = ShortcutRecorder()
    
    var body: some View {
        VStack(spacing: 20) {
            Text(NSLocalizedString("shortcut_recorder_title", comment: ""))
                .font(.headline)
            
            Text(NSLocalizedString("shortcut_instruction", comment: ""))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            // 快捷键显示区域
            Text(recorder.displayShortcut)
                .font(.title)
                .fontWeight(.medium)
                .foregroundColor(recorder.recordedShortcut.isEmpty ? .secondary : .primary)
                .padding()
                .frame(height: 80)
                .frame(maxWidth: .infinity)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(recorder.isRecording ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
                )
            
            // 录制状态指示器
            if recorder.isRecording {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("录制中...")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            HStack {
                Button(NSLocalizedString("cancel", comment: "")) {
                    recorder.stopRecording()
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                if !recorder.isRecording && recorder.recordedShortcut.isEmpty {
                    Button("开始录制") {
                        recorder.startRecording()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button(NSLocalizedString("confirm", comment: "")) {
                        shortcut = recorder.recordedShortcut
                        recorder.stopRecording()
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(recorder.recordedShortcut.isEmpty)
                }
            }
        }
        .padding()
        .frame(width: 350, height: 250)
        .onDisappear {
            recorder.stopRecording()
        }
    }
}

// MARK: - ModifierKey 扩展
extension ModifierKey {
    var localizedKey: String {
        switch self {
        case .shift: return "shift_key"
        case .control: return "control_key"
        case .option: return "option_key"
        case .command: return "command_key"
        }
    }
}

#Preview {
    SettingsView(onBack: {})
} 