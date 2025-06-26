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
    var popover: NSPopover?
    var aboutWindow: NSWindow?
    private var hotKeyManager: HotKeyManager?
    private var dockItemManager: DockItemManager?
    
    // 全局控制快捷键是否生效的开关
    static var isHotKeyEnabled: Bool = false
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏Dock图标
        NSApp.setActivationPolicy(.accessory)
        
        // 初始化热键管理器
        hotKeyManager = HotKeyManager.shared
        
        // 初始化Dock项目管理器
        dockItemManager = DockItemManager.shared
        
        // 检查并请求辅助功能权限
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.hotKeyManager?.requestAccessibilityPermission()
        }
        
        setupStatusBarItem()
        setupPopover()
    }
    
    func setupStatusBarItem() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem?.button {
            // 使用自定义MenuBarIcon作为状态栏图标
            if let menuBarIcon = NSImage(named: "MenuBarIcon") {
                // 设置为模板图像，以便在深色/浅色模式下自动调整颜色
                menuBarIcon.isTemplate = true
                button.image = menuBarIcon
            } else {
                // 如果找不到自定义图标，回退到系统图标
                button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: NSLocalizedString("app_name", comment: ""))
            }
            
            // 设置事件处理
            button.action = #selector(handleStatusItemClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            
            // 准备右键菜单
            let menu = NSMenu()
            
            menu.addItem(NSMenuItem(title: NSLocalizedString("menu_settings", comment: "Settings"), action: #selector(openPopover), keyEquivalent: ""))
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
                
                menu.addItem(NSMenuItem(title: NSLocalizedString("menu_settings", comment: "Settings"), action: #selector(openPopover), keyEquivalent: ""))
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
                // 左键点击，直接打开设置页面
                togglePopover()
            }
        }
    }
    
    func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 600, height: 500)
        popover?.behavior = .transient
        
        // 直接显示SettingsView作为主视图
        let settingsView = SettingsView(onBack: {
            // 不需要返回按钮的操作，因为SettingsView现在是主视图
        })
        let hostingController = NSHostingController(rootView: settingsView)
        popover?.contentViewController = hostingController
    }
    
    @objc func togglePopover() {
        guard let popover = popover,
              let button = statusBarItem?.button else { return }
        
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
    
    @objc func openPopover() {
        guard let popover = popover,
              let button = statusBarItem?.button else { return }
        
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
    
    @objc func showAboutWindow() {
        // 如果关于窗口已经存在，则激活它
        if let window = aboutWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        // 创建关于窗口
        let aboutView = AboutView(onClose: { [weak self] in
            self?.aboutWindow?.close()
            self?.aboutWindow = nil
        })
        
        let hostingController = NSHostingController(rootView: aboutView)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        window.title = "关于 Switch"
        window.center()
        window.contentViewController = hostingController
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        self.aboutWindow = window
    }
    
    @objc func quitApp() {
        // 确保应用程序完全退出
        NSApp.terminate(self)
    }
}
