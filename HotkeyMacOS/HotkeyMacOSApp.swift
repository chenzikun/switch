import SwiftUI
import AppKit

@main
struct HotkeyMacOSApp: App {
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
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏Dock图标
        NSApp.setActivationPolicy(.accessory)
        
        setupStatusBarItem()
        setupPopover()
    }
    
    func setupStatusBarItem() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem?.button {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: NSLocalizedString("app_name", comment: ""))
            button.action = #selector(togglePopover)
            button.target = self
            
            // 添加右键菜单
            let menu = NSMenu()
            menu.addItem(NSMenuItem(title: NSLocalizedString("open_hotkey_manager", comment: ""), action: #selector(openPopover), keyEquivalent: ""))
            menu.addItem(NSMenuItem.separator())
            menu.addItem(NSMenuItem(title: NSLocalizedString("quit", comment: ""), action: #selector(quitApp), keyEquivalent: ""))
            
            // 设置菜单项的target
            for item in menu.items {
                item.target = self
            }
            
            button.menu = menu
        }
    }
    
    func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 400, height: 600)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: ContentView())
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
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
} 