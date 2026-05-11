# 多窗口只有一个被前置

## 现象

目标应用已打开多个窗口时，按快捷键切换到该应用，只有一个窗口被带到前台，其余窗口仍然停留在后面。

## 原因

`DockItemManager.activateApplication` 和 `HotKeyManager.launchApplication` 激活已运行的应用时，只调用了 `NSRunningApplication.activate()`。  
该 API 仅激活应用进程（使其成为前台应用），但不会主动将该应用的所有窗口提到最上层——窗口的 z-order 由系统按上次聚焦顺序决定，多余的窗口会继续被其他应用窗口遮挡。

## 修复

在两个管理器中各新增私有方法 `raiseAllWindows(of:)`，使用 Accessibility API 遍历目标应用的所有窗口并逐一执行 `AXRaise`：

```swift
private func raiseAllWindows(of app: NSRunningApplication) {
    let axApp = AXUIElementCreateApplication(app.processIdentifier)
    var windowsRef: CFTypeRef?
    guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowsRef) == .success,
          let windows = windowsRef as? [AXUIElement] else { return }
    for window in windows {
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
    }
}
```

在 `activate()` 调用之后立即调用 `raiseAllWindows(of:)` 。

同时将 `HotKeyManager.launchApplication` 改为先判断应用是否已运行，已运行时走 `activate + raiseAllWindows` 逻辑，未运行时才走 `openApplication` 启动流程。

涉及文件：
- `Switch/Switch/Models/DockItemManager.swift`
- `Switch/Switch/Models/HotKeyManager.swift`

## 验证

打开目标应用的两个或以上窗口，切换到其他应用后按快捷键，所有窗口均应出现在最前层。
