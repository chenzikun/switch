//
//  Switch.swift
//  HotKey
//
//  Created by zicorn on 2025/6/19.
//

import SwiftUI
import AppKit
// 移除 KeyMaster 导入，因为我们直接使用源文件
// import KeyMaster

@main
struct SwitchApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarItem: NSStatusItem?
    var settingsWindow: NSWindow?
    var aboutWindow: NSWindow?
    private var hotKeyManager: HotKeyManager?
    private var dockItemManager: DockItemManager?
    
    // 全局控制快捷键是否生效的开关
    static var isHotKeyEnabled: Bool = true
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 初始化热键管理器
        hotKeyManager = HotKeyManager.shared
        
        // 初始化Dock项目管理器
        dockItemManager = DockItemManager.shared
        
        // 检查辅助功能权限，仅打印日志，不弹窗
        if !AXIsProcessTrusted() {
            print("提示：需要辅助功能权限才能使用全局快捷键")
        }
        
        setupStatusBarItem()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUserSettingsChanged),
            name: NSNotification.Name("UserSettingsChanged"),
            object: nil
        )
        syncMenuBarVisibilityWithSettings()
    }

    /// 与「在菜单栏显示」一致：关闭时隐藏状态栏并切到常规应用（显示 Dock），否则无法进入界面
    private func syncMenuBarVisibilityWithSettings() {
        let show = UserSettings.shared.showInMenuBar
        statusBarItem?.isVisible = show
        if show {
            NSApp.setActivationPolicy(.accessory)
        } else {
            NSApp.setActivationPolicy(.regular)
        }
    }

    @objc private func handleUserSettingsChanged() {
        syncMenuBarVisibilityWithSettings()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    func setupStatusBarItem() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem?.button {
            // 使用自定义MenuBarIcon作为状态栏图标
            if let iconPath = Bundle.main.path(forResource: "switch", ofType: "png"),
               let menuBarIcon = NSImage(contentsOfFile: iconPath) {
                menuBarIcon.isTemplate = false
                menuBarIcon.size = NSSize(width: 18, height: 18)
                button.image = menuBarIcon
            } else if let menuBarIcon = NSImage(named: "MenuBarIcon") {
                menuBarIcon.isTemplate = false
                button.image = menuBarIcon
            } else {
                button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: NSLocalizedString("app_name", comment: ""))
            }
            
            // 设置事件处理
            button.action = #selector(handleStatusItemClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            
            // 准备右键菜单
            let menu = NSMenu()
            
            menu.addItem(NSMenuItem(title: NSLocalizedString("menu_settings", comment: "Settings"), action: #selector(showSettingsWindow), keyEquivalent: ""))
            menu.addItem(NSMenuItem(title: NSLocalizedString("menu_about", comment: "About"), action: #selector(showAboutWindow), keyEquivalent: ""))
            menu.addItem(NSMenuItem.separator())
            menu.addItem(NSMenuItem(title: NSLocalizedString("menu_quit", comment: "Quit"), action: #selector(quitApp), keyEquivalent: "q"))
            
            // 设置菜单项的target
            for item in menu.items {
                item.target = self
            }
            
            // 保存菜单供右键点击时使用
            statusBarItem?.menu = nil // 先清除菜单，防止系统默认行为
            statusBarItem?.button?.menu = nil
        }
    }
    
    @objc func handleStatusItemClick(_ sender: NSStatusBarButton) {
        // 获取当前事件
        if let event = NSApp.currentEvent {
            if event.type == .rightMouseUp {
                // 右键点击，显示菜单
                let menu = NSMenu()
                
                menu.addItem(NSMenuItem(title: NSLocalizedString("menu_settings", comment: "Settings"), action: #selector(showSettingsWindow), keyEquivalent: ""))
                menu.addItem(NSMenuItem(title: NSLocalizedString("menu_about", comment: "About"), action: #selector(showAboutWindow), keyEquivalent: ""))
                menu.addItem(NSMenuItem.separator())
                menu.addItem(NSMenuItem(title: NSLocalizedString("menu_quit", comment: "Quit"), action: #selector(quitApp), keyEquivalent: "q"))
                
                // 设置菜单项的target
                for item in menu.items {
                    item.target = self
                }
                
                // 显示菜单
                statusBarItem?.menu = menu
                statusBarItem?.button?.performClick(nil)
                statusBarItem?.menu = nil // 点击后清除，以防影响下次左键点击
            } else {
                // 左键点击，打开设置窗口
                showSettingsWindow()
            }
        }
    }
    
    /// 把应用的所有非最小化窗口一起提到最前，keyWindow 最后设置。
    /// 解决「多窗口同时打开时只有一个被提前」的问题。
    private func bringAllWindowsToFront(keyWindow: NSWindow) {
        NSApp.activate(ignoringOtherApps: true)
        // 先把所有非 key 的窗口提到前面，最后再让目标窗口成为 key
        for window in NSApp.windows where window !== keyWindow && !window.isMiniaturized && window.isVisible {
            window.orderFront(nil)
        }
        keyWindow.makeKeyAndOrderFront(nil)
    }

    @objc func showSettingsWindow() {
        if let window = settingsWindow {
            bringAllWindowsToFront(keyWindow: window)
            return
        }
        
        let settingsView = SettingsView(onBack: {})
        let hostingController = NSHostingController(rootView: settingsView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 750),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 480, height: 600)
        window.maxSize = NSSize(width: 560, height: 1200)
        window.contentViewController = hostingController
        window.title = "Switch 设置"
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        self.settingsWindow = window
        bringAllWindowsToFront(keyWindow: window)
    }
    
    @objc func showAboutWindow() {
        if let window = aboutWindow {
            bringAllWindowsToFront(keyWindow: window)
            return
        }
        
        let aboutView = AboutView(onClose: { [weak self] in
            self?.aboutWindow?.close()
            self?.aboutWindow = nil
        })
        let hostingController = NSHostingController(rootView: aboutView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 580),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = NSLocalizedString("about_window_title", comment: "")
        window.center()
        window.contentViewController = hostingController
        window.isReleasedWhenClosed = false
        window.delegate = self
        self.aboutWindow = window
        bringAllWindowsToFront(keyWindow: window)
    }
    
    @objc func quitApp() {
        // 确保应用程序完全退出
        NSApp.terminate(self)
    }
}

// 添加NSWindowDelegate扩展
extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow {
            if window == settingsWindow {
                settingsWindow = nil
            } else if window == aboutWindow {
                aboutWindow = nil
            }
        }
    }
}
