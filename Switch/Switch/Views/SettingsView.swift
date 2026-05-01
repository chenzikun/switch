import SwiftUI

struct SettingsView: View {
    let onBack: () -> Void
    @State private var selectedTab: SettingsTab = .defaultConfig
    @StateObject private var userSettings = UserSettings.shared
    @Environment(\.colorScheme) private var colorScheme

    enum SettingsTab: String, CaseIterable {
        case defaultConfig = "default_config"
        case manualConfig = "manual_config"
        case license = "license"

        var localizedString: String {
            NSLocalizedString(self.rawValue, comment: "")
        }

        var icon: String {
            switch self {
            case .manualConfig: return "plus.app"
            case .defaultConfig: return "gearshape"
            case .license: return "key.fill"
            }
        }
    }

    @ViewBuilder
    private func tabSelectionBackground(isSelected: Bool) -> some View {
        if isSelected {
            if #available(macOS 12.0, *) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(.regularMaterial)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LiquidGlassPalette.materialChromaWash(for: colorScheme))
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(LiquidGlassPalette.rimStrokePrimary(for: colorScheme), lineWidth: 0.75)
                }
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        colorScheme == .light
                            ? LiquidGlassPalette.tabSelectedSolidFill(for: colorScheme)
                            : Color(NSColor.selectedContentBackgroundColor).opacity(0.65)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(
                                colorScheme == .light
                                    ? LiquidGlassPalette.tabSelectedLegacyStroke(for: colorScheme)
                                    : Color(NSColor.separatorColor),
                                lineWidth: 0.5
                            )
                    )
            }
        } else {
            Color.clear
        }
    }

    var body: some View {
        ZStack {
            LiquidGlassWindowBackdrop()
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // 标签页选择器（液态玻璃槽 + 选中项玻璃高亮）
                HStack(spacing: 4) {
                    ForEach(SettingsTab.allCases, id: \.self) { tab in
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                selectedTab = tab
                            }
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 14))
                                Text(tab.localizedString)
                                    .font(.system(size: 14, weight: selectedTab == tab ? .semibold : .regular))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 4)
                            .background(tabSelectionBackground(isSelected: selectedTab == tab))
                            .foregroundColor(selectedTab == tab ? Color.primary : Color.secondary)
                            .cornerRadius(10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .liquidGlassTabRail()
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 10)

                Divider()
                    .padding(.horizontal, 16)

                // 内容区域
                Group {
                    switch selectedTab {
                    case .manualConfig:
                        ManualConfigView()
                    case .defaultConfig:
                        DefaultConfigView()
                    case .license:
                        LicenseView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .environmentObject(userSettings)
            }
        }
    }
}

struct DefaultConfigView: View {
    @EnvironmentObject var userSettings: UserSettings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // 基本设置
                VStack(alignment: .leading, spacing: 16) {
                    Text(NSLocalizedString("basic_settings", comment: ""))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)

                    VStack(spacing: 12) {
                        ToggleRow(
                            title: NSLocalizedString("launch_at_login", comment: ""),
                            icon: "arrow.up.forward.app",
                            isOn: $userSettings.launchAtLogin
                        )

                        ToggleRow(
                            title: NSLocalizedString("show_in_menu_bar", comment: ""),
                            icon: "menubar.rectangle",
                            isOn: $userSettings.showInMenuBar
                        )
                    }
                    .padding(16)
                    .liquidGlassCard(cornerRadius: 12, shadowRadius: 18, shadowY: 8)
                }

                // Dock快捷按钮面板（键盘样式布局）
                VStack(alignment: .leading, spacing: 16) {
                    Text(NSLocalizedString("dock_shortcut_panel", comment: ""))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)

                    Text(NSLocalizedString("modifier_key_instruction", comment: ""))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.bottom, 4)

                    // 键盘样式布局的修饰键选择器
                    KeyboardStyleModifierSelector()
                        .environmentObject(userSettings)
                }
                
                Spacer(minLength: 20)
            }
            .padding(20)
        }
    }
}

struct ToggleRow: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 16))
                .frame(width: 24, height: 24)
                .foregroundColor(.secondary)

            Text(title)
                .font(.system(size: 14))

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
    }
}

// MARK: - 键盘样式修饰键选择器
struct KeyboardStyleModifierSelector: View {
    @EnvironmentObject var userSettings: UserSettings

    var body: some View {
        VStack(spacing: 12) {
            // 第一行：Shift
            HStack(spacing: 12) {
                ModifierKeyButton(
                    key: .shift,
                    isSelected: userSettings.selectedModifierKey == .shift
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        // 如果已选中，点击则取消选择
                        if userSettings.selectedModifierKey == .shift {
                            userSettings.selectedModifierKey = .none
                        } else {
                            userSettings.selectedModifierKey = .shift
                        }
                    }
                }

                Spacer()
            }

            // 第二行：Control、Option 和 Command
            HStack(spacing: 12) {
                ModifierKeyButton(
                    key: .control,
                    isSelected: userSettings.selectedModifierKey == .control
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        // 如果已选中，点击则取消选择
                        if userSettings.selectedModifierKey == .control {
                            userSettings.selectedModifierKey = .none
                        } else {
                            userSettings.selectedModifierKey = .control
                        }
                    }
                }

                ModifierKeyButton(
                    key: .option,
                    isSelected: userSettings.selectedModifierKey == .option
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        // 如果已选中，点击则取消选择
                        if userSettings.selectedModifierKey == .option {
                            userSettings.selectedModifierKey = .none
                        } else {
                            userSettings.selectedModifierKey = .option
                        }
                    }
                }

                ModifierKeyButton(
                    key: .command,
                    isSelected: userSettings.selectedModifierKey == .command
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        // 如果已选中，点击则取消选择
                        if userSettings.selectedModifierKey == .command {
                            userSettings.selectedModifierKey = .none
                        } else {
                            userSettings.selectedModifierKey = .command
                        }
                    }
                }

                Spacer()
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 12, shadowRadius: 18, shadowY: 8)
    }
}

// MARK: - 键盘样式按键按钮
struct ModifierKeyButton: View {
    let key: ModifierKey
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(keySymbol)
                    .font(.system(size: 24, weight: isSelected ? .semibold : .medium))

                Text(NSLocalizedString(key.localizedKey, comment: ""))
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
            }
            .frame(width: 80, height: 60)
            .background(modifierKeyBackground)
            .foregroundColor(.primary)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.primary.opacity(0.22) : Color(NSColor.separatorColor),
                        lineWidth: isSelected ? 1.25 : 0.75
                    )
            )
            .shadow(
                color: Color.black.opacity(isSelected ? (colorScheme == .dark ? 0.35 : 0.08) : 0),
                radius: isSelected ? 6 : 0,
                x: 0,
                y: isSelected ? 2 : 0
            )
        }
        .buttonStyle(PlainButtonStyle())
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }

    @ViewBuilder
    private var modifierKeyBackground: some View {
        if isSelected {
            if #available(macOS 12.0, *) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(.thinMaterial)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LiquidGlassPalette.modifierKeySelectedWash(for: colorScheme))
                }
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(NSColor.selectedContentBackgroundColor))
            }
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(LiquidGlassPalette.modifierKeyIdleFill(for: colorScheme))
        }
    }

    private var keySymbol: String {
        switch key {
        case .command: return "⌘"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        case .none: return "⊗"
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
                    VStack(spacing: 20) {
                        Image(systemName: "apps.iphone")
                            .font(.system(size: 60))
                            .foregroundColor(LiquidGlassPalette.accent.opacity(0.45))

                        Text(NSLocalizedString("no_applications", comment: ""))
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Button(action: { showingFilePicker = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 16))
                                Text(NSLocalizedString("add_application", comment: ""))
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(LiquidGlassPalette.primaryButtonGradient)
                            .foregroundColor(.white)
                            .cornerRadius(20)
                            .shadow(color: LiquidGlassPalette.accent.opacity(0.22), radius: 4, x: 0, y: 2)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, 60)
                } else {
                    VStack(spacing: 0) {
                        ForEach(userSettings.applications.indices, id: \.self) { index in
                            HotkeyAppRow(
                                app: $userSettings.applications[index],
                                onRemove: {
                                    withAnimation {
                                        userSettings.applications.remove(atOffsets: IndexSet(integer: index))
                                    }
                                }
                            )

                            if index < userSettings.applications.count - 1 {
                                Divider()
                                    .padding(.horizontal, 12)
                            }
                        }
                    }
                    .liquidGlassCard(cornerRadius: 12, shadowRadius: 18, shadowY: 8)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
            }

            // 添加按钮
            if !userSettings.applications.isEmpty {
                HStack {
                    Spacer()
                    Button(action: { showingFilePicker = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 16))
                            Text(NSLocalizedString("add_application", comment: ""))
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(LiquidGlassPalette.primaryButtonGradient)
                        .foregroundColor(.white)
                        .cornerRadius(20)
                        .shadow(color: LiquidGlassPalette.accent.opacity(0.22), radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }

            Spacer()
        }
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

        // 获取图标但不单独存储，因为HotkeyApp会自动获取
        _ = NSWorkspace.shared.icon(forFile: url.path)

        let app = HotkeyApp(
            name: url.deletingPathExtension().lastPathComponent,
            path: url.path,
            shortcut: nil
        )

        withAnimation {
            userSettings.applications.append(app)
        }
    }
}

struct HotkeyAppRow: View {
    @Binding var app: HotkeyApp
    let onRemove: () -> Void
    @State private var isEditingShortcut = false
    @State private var isHovering = false

    // Create the binding as a computed property
    private var shortcutBinding: Binding<String> {
        Binding<String>(
            get: { app.shortcut ?? "" },
            set: { newValue in
                app.shortcut = newValue.isEmpty ? nil : newValue
            }
        )
    }

    var body: some View {
        HStack(spacing: 14) {
            // 应用图标
            Image(nsImage: app.icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 36, height: 36)
                .cornerRadius(6)
                .shadow(color: Color.black.opacity(0.1), radius: 1, x: 0, y: 1)

            // 应用名称
            Text(app.name)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
                .frame(width: 120, alignment: .leading)

            // 快捷键 - 点击即可编辑
            Button(action: { isEditingShortcut = true }) {
                Text(app.shortcut ?? NSLocalizedString("click_to_set", comment: ""))
                    .font(.system(size: 14))
                    .foregroundColor(app.shortcut != nil ? .primary : .secondary)
                    .frame(minWidth: 80, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                app.shortcut != nil
                                    ? LiquidGlassPalette.accentSoftFill(opacity: 0.11)
                                    : Color(NSColor.controlColor).opacity(0.5)
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(
                                app.shortcut != nil
                                    ? LiquidGlassPalette.accentSoftStroke(opacity: 0.30)
                                    : Color.gray.opacity(0.3),
                                lineWidth: 1
                            )
                    )
            }
            .buttonStyle(PlainButtonStyle())
            .sheet(isPresented: $isEditingShortcut) {
                ShortcutRecorderView(shortcut: shortcutBinding, onDismiss: { isEditingShortcut = false })
                    .frame(minWidth: 300, minHeight: 200)
            }

            Spacer()

            // 删除按钮
            Button(action: onRemove) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 28, height: 28)
                    .background(
                        Circle()
                            .fill(Color.red.opacity(isHovering ? 1.0 : 0.8))
                    )
                    .shadow(color: Color.red.opacity(isHovering ? 0.4 : 0.2), radius: isHovering ? 3 : 1, x: 0, y: 1)
            }
            .buttonStyle(PlainButtonStyle())
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.2)) {
                    isHovering = hovering
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.clear)
        .contentShape(Rectangle()) // 使整行可点击
        .onTapGesture {
            // 点击整行也可以编辑快捷键
            isEditingShortcut = true
        }
    }
}

struct ShortcutRecorderView: View {
    @Binding var shortcut: String
    @State private var presentationMode: Bool = false
    @StateObject private var recorder = ShortcutRecorder()
    @State private var conflictMessage: String? = nil
    @Environment(\.colorScheme) private var colorScheme

    // 为了兼容 macOS 11，增加一个用于关闭当前视图的处理函数
    var onDismiss: (() -> Void)?

    var body: some View {
        ZStack {
            LiquidGlassWindowBackdrop()
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 20) {
                Text(NSLocalizedString("shortcut_recorder_title", comment: ""))
                    .font(.system(size: 18, weight: .semibold))

                Text(NSLocalizedString("shortcut_instruction", comment: ""))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)

                // 简化的快捷键显示区域
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LiquidGlassPalette.solidCardFill(for: colorScheme))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    conflictMessage != nil
                                        ? Color.red.opacity(0.5)
                                        : LiquidGlassPalette.accentSoftStroke(opacity: 0.28),
                                    lineWidth: 1
                                )
                        )

                    Text(recorder.displayShortcut)
                        .font(.system(size: 24, weight: .medium, design: .monospaced))
                        .foregroundColor(recorder.recordedShortcut.isEmpty ? .secondary : (conflictMessage != nil ? .red : .primary))
                }
                .frame(height: 60)
                .padding(.horizontal, 20)

                // 冲突警告消息
                if let conflict = conflictMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)

                        Text(conflict)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, -8)
                }

                // 录制状态指示器
                if recorder.isRecording {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(LiquidGlassPalette.accent)
                            .frame(width: 8, height: 8)
                            .modifier(OpacityWithAnimation(
                                opacity: 0.8,
                                animation: Animation.easeInOut(duration: 0.6)
                                    .repeatForever(autoreverses: true),
                                value: recorder.isRecording
                            ))

                        Text(NSLocalizedString("waiting_for_keys", comment: ""))
                            .font(.caption)
                            .foregroundColor(LiquidGlassPalette.accent)
                    }
                }

                HStack {
                    Button(action: {
                        recorder.stopRecording()
                        onDismiss?()
                    }) {
                        Text(NSLocalizedString("cancel", comment: ""))
                            .font(.system(size: 14, weight: .medium))
                            .frame(width: 100, height: 36)
                            .background(Color(NSColor.controlColor))
                            .foregroundColor(.primary)
                            .cornerRadius(18)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                    }
                    .buttonStyle(PlainButtonStyle())

                    Spacer()

                    Button(action: {
                        shortcut = recorder.recordedShortcut
                        recorder.stopRecording()
                        onDismiss?()
                    }) {
                        Text(NSLocalizedString("confirm", comment: ""))
                            .font(.system(size: 14, weight: .medium))
                            .frame(width: 100, height: 36)
                            .background(LiquidGlassPalette.primaryButtonGradient)
                            .foregroundColor(.white)
                            .cornerRadius(18)
                            .shadow(color: LiquidGlassPalette.accent.opacity(0.22), radius: 3, x: 0, y: 2)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(recorder.recordedShortcut.isEmpty || conflictMessage != nil)
                    .opacity((recorder.recordedShortcut.isEmpty || conflictMessage != nil) ? 0.5 : 1.0)
                }
                .padding(.top, 10)
            }
            .padding(24)
            .frame(width: 300)
            .liquidGlassCard(cornerRadius: 16, shadowRadius: 14, shadowY: 6)
            .onAppear {
                // 自动开始录制
                recorder.startRecording()
            }
            .onDisappear {
                recorder.stopRecording()
            }
            .onChange(of: recorder.recordedShortcut) { newValue in
                if !newValue.isEmpty {
                    checkForConflicts(newValue)
                } else {
                    conflictMessage = nil
                }
            }
        }
    }

    func checkForConflicts(_ shortcutString: String) {
        guard let keyCombo = KeyCombo(string: shortcutString) else {
            conflictMessage = nil
            return
        }

        // 检查系统热键冲突
        if let systemConflict = KeyMasterUtils.checkSystemHotkeyConflict(keyCombo) {
            conflictMessage = "与系统热键冲突: \(systemConflict)"
            return
        }

        // 检查应用内热键冲突
        if let appConflict = KeyMaster.shared.checkHotkeyConflict(keyCombo: keyCombo) {
            conflictMessage = appConflict
            return
        }

        conflictMessage = nil
    }
}

// MARK: - ModifierKey 扩展
extension ModifierKey {
    var localizedKey: String {
        switch self {
        case .none: return "no_modifier_key"
        case .shift: return "shift_key"
        case .control: return "control_key"
        case .option: return "option_key"
        case .command: return "command_key"
        }
    }
}

// MARK: - 自定义修饰符
struct OpacityWithAnimation: ViewModifier {
    let opacity: Double
    let animation: Animation
    let value: Bool

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .animation(animation, value: value)
    }
}

// MARK: - 预览
struct ShortcutRecorderView_Previews: PreviewProvider {
    static var previews: some View {
        ShortcutRecorderView(shortcut: .constant("⌘A"), onDismiss: {})
            .frame(width: 300, height: 300)
    }
}

#Preview {
    return SettingsView(onBack: {})
}

// MARK: - License View
struct LicenseView: View {
    @State private var isAuthenticated = NexusSDK.shared.isAuthenticated
    @State private var currentUser: UserProfile? = NexusSDK.shared.currentUser
    @State private var subscriptionDetails: AuthorizationResult? = NexusSDK.shared.getSubscriptionDetails()
    @State private var isLoggingIn = false
    @State private var username = ""
    @State private var password = ""
    @State private var errorMessage = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // 标题
                Text(NSLocalizedString("license_settings", comment: ""))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
                
                if isAuthenticated {
                    // 已登录状态
                    authenticatedView
                } else {
                    // 未登录状态
                    notAuthenticatedView
                }
                
                Spacer(minLength: 20)
            }
            .padding(20)
        }
        .onAppear {
            // 添加事件监听
            NotificationCenter.default.addObserver(
                forName: Notification.Name("NexusSDKAuthStateChanged"),
                object: nil,
                queue: .main
            ) { notification in
                if let event = notification.userInfo?["event"] as? String {
                    switch event {
                    case "loggedIn":
                        refreshAuthState()
                    case "loggedOut":
                        refreshAuthState()
                    default:
                        break
                    }
                }
            }
        }
        .onDisappear {
            // 移除事件监听
            NotificationCenter.default.removeObserver(
                self,
                name: Notification.Name("NexusSDKAuthStateChanged"),
                object: nil
            )
        }
    }
    
    // 已认证视图
    private var authenticatedView: some View {
        VStack(alignment: .leading, spacing: 20) {
            // 用户信息
            VStack(alignment: .leading, spacing: 16) {
                Text(NSLocalizedString("user_info", comment: ""))
                    .font(.system(size: 16, weight: .medium))
                
                if let user = currentUser {
                    userInfoCard(user)
                }
            }
            
            // 订阅信息
            VStack(alignment: .leading, spacing: 16) {
                Text(NSLocalizedString("subscription_info", comment: ""))
                    .font(.system(size: 16, weight: .medium))
                
                if let details = subscriptionDetails {
                    subscriptionInfoCard(details)
                } else {
                    Text(NSLocalizedString("no_subscription_info", comment: ""))
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                }
            }
            
            // 操作按钮
            HStack(spacing: 16) {
                Button(action: {
                    // 打开订阅网页
                    if let url = URL(string: "https://nexus.example.com/subscription") {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    Text(NSLocalizedString("manage_subscription", comment: ""))
                        .font(.system(size: 14, weight: .medium))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(LiquidGlassPalette.primaryButtonGradient)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                
                Button(action: {
                    // 登出
                    NexusSDK.shared.logout { success in
                        if success {
                            refreshAuthState()
                        }
                    }
                }) {
                    Text(NSLocalizedString("logout", comment: ""))
                        .font(.system(size: 14, weight: .medium))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(Color.red.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
            }
        }
        .padding(16)
        .liquidGlassCard(cornerRadius: 12, shadowRadius: 18, shadowY: 8)
    }
    
    // 未认证视图
    private var notAuthenticatedView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(NSLocalizedString("login_to_access", comment: ""))
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            
            // 登录表单
            VStack(alignment: .leading, spacing: 12) {
                // 错误信息
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                        .padding(.bottom, 4)
                }
                
                // 用户名
                VStack(alignment: .leading, spacing: 6) {
                    Text(NSLocalizedString("email", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    
                    TextField("", text: $username)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(maxWidth: 300)
                }
                
                // 密码
                VStack(alignment: .leading, spacing: 6) {
                    Text(NSLocalizedString("password", comment: ""))
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    
                    SecureField("", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(maxWidth: 300)
                }
                
                // 登录按钮
                HStack(spacing: 16) {
                    Button(action: performLogin) {
                        if isLoggingIn {
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 16, height: 16)
                        } else {
                            Text(NSLocalizedString("login", comment: ""))
                        }
                    }
                    .disabled(isLoggingIn || username.isEmpty || password.isEmpty)
                    .frame(width: 80, height: 30)
                    .background(LiquidGlassPalette.primaryButtonGradient)
                    .foregroundColor(.white)
                    .cornerRadius(6)
                    
                    Button(action: performWebLogin) {
                        Text(NSLocalizedString("login_with_browser", comment: ""))
                    }
                    .disabled(isLoggingIn)
                    .frame(height: 30)
                    .padding(.horizontal, 10)
                    .foregroundColor(LiquidGlassPalette.accent)
                }
                
                // 注册提示
                HStack(spacing: 6) {
                    Text(NSLocalizedString("no_account", comment: ""))
                        .font(.system(size: 13))
                    
                    Button(action: {
                        // 打开注册网页
                        if let url = URL(string: "https://nexus.example.com/register") {
                            NSWorkspace.shared.open(url)
                        }
                    }) {
                        Text(NSLocalizedString("register", comment: ""))
                            .font(.system(size: 13))
                            .foregroundColor(LiquidGlassPalette.accent)
                            .underline()
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.top, 8)
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 12, shadowRadius: 16, shadowY: 6)
        }
    }
    
    // 用户信息卡片
    private func userInfoCard(_ user: UserProfile) -> some View {
        HStack(spacing: 16) {
            // 用户头像
            ZStack {
                Circle()
                    .fill(LiquidGlassPalette.accentSoftFill(opacity: 0.18))
                    .frame(width: 50, height: 50)
                
                Text(String(user.name.prefix(1).uppercased()))
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(LiquidGlassPalette.accent)
            }
            
            // 用户详情
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.system(size: 15, weight: .medium))
                
                Text(user.email)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(12)
        .liquidGlassCard(cornerRadius: 8, shadowRadius: 8, shadowY: 3)
    }
    
    // 订阅信息卡片
    private func subscriptionInfoCard(_ details: AuthorizationResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // 订阅状态
            HStack {
                Circle()
                    .fill(statusColor(details.subscriptionStatus))
                    .frame(width: 10, height: 10)
                
                Text(subscriptionStatusText(details.subscriptionStatus))
                    .font(.system(size: 14, weight: .medium))
            }
            
            // 订阅计划
            if let plan = details.plan {
                HStack {
                    Text(NSLocalizedString("plan", comment: "") + ":")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    
                    Text(plan)
                        .font(.system(size: 13, weight: .medium))
                }
            }
            
            // 到期时间
            if let expiresAt = details.expiresAt {
                HStack {
                    Text(NSLocalizedString("expires_at", comment: "") + ":")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    
                    Text(formatDate(expiresAt))
                        .font(.system(size: 13, weight: .medium))
                }
            }
            
            // 功能列表
            if !details.features.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("features", comment: "") + ":")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    
                    ForEach(details.features, id: \.self) { feature in
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.green)
                            
                            Text(feature)
                                .font(.system(size: 13))
                        }
                    }
                }
            }
        }
        .padding(12)
        .liquidGlassCard(cornerRadius: 8, shadowRadius: 8, shadowY: 3)
    }
    
    // 执行登录
    private func performLogin() {
        guard !username.isEmpty && !password.isEmpty else { return }
        
        isLoggingIn = true
        errorMessage = ""
        
        NexusSDK.shared.loginWithCredentials(username: username, password: password) { result in
            DispatchQueue.main.async {
                isLoggingIn = false
                
                if result.success {
                    refreshAuthState()
                } else if let error = result.error {
                    errorMessage = error.localizedDescription
                } else {
                    errorMessage = NSLocalizedString("unknown_error", comment: "")
                }
            }
        }
    }
    
    // 执行网页登录
    private func performWebLogin() {
        isLoggingIn = true
        errorMessage = ""
        
        let result = NexusSDK.shared.login()
        
        DispatchQueue.main.async {
            isLoggingIn = false
            
            if !result.success, let error = result.error {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    // 刷新认证状态
    private func refreshAuthState() {
        isAuthenticated = NexusSDK.shared.isAuthenticated
        currentUser = NexusSDK.shared.currentUser
        subscriptionDetails = NexusSDK.shared.getSubscriptionDetails()
    }
    
    // 格式化日期
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
    
    // 订阅状态颜色
    private func statusColor(_ status: SubscriptionStatus) -> Color {
        switch status {
        case .active, .trialing:
            return .green
        case .expired:
            return .red
        case .canceled:
            return .orange
        case .none:
            return .gray
        }
    }
    
    // 订阅状态文本
    private func subscriptionStatusText(_ status: SubscriptionStatus) -> String {
        switch status {
        case .active:
            return NSLocalizedString("subscription_active", comment: "")
        case .trialing:
            return NSLocalizedString("subscription_trial", comment: "")
        case .expired:
            return NSLocalizedString("subscription_expired", comment: "")
        case .canceled:
            return NSLocalizedString("subscription_canceled", comment: "")
        case .none:
            return NSLocalizedString("subscription_none", comment: "")
        }
    }
}
