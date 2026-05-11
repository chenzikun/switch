# 多窗口应用快捷键只前置一个窗口

## 现象

为某应用绑定全局快捷键后，若该应用已打开多个窗口，按下快捷键时往往只有主窗口（或当前前台窗口）被前置，其余窗口仍留在其他应用后面。

## 原因

`NSWorkspace.openApplication` 的默认激活行为不会把该应用**所有**窗口一并提到前面；`NSRunningApplication.activate()` 在不传入 `activateAllWindows` 时同样如此。

## 修复

在热键触发的激活路径上，对 `NSRunningApplication` 使用 `activate(options: .activateAllWindows)`（旧系统额外组合 `activateIgnoringOtherApps`，与现有 Dock 逻辑一致）。

涉及文件：

- `Switch/Switch/Models/HotKeyManager.swift`：`openApplication` 完成回调中显式激活并带上 `activateAllWindows`
- `Switch/Switch/Models/DockItemManager.swift`：已运行分支与冷启动分支统一上述激活选项

## 验证

1. 打开带多窗口的应用（如 Xcode、Safari 多窗口）。
2. 用 Switch 热键切换到该应用。
3. 确认该应用下各窗口相对 z-order 均置于前台侧（不再出现仅一个窗口越过其他应用、其余仍被遮挡的情况）。
