# KeyMaster：录制快捷键与全局热键同时可靠

**日期**：2026-05-01

## 现象

1. 在系统或其它应用的**文本输入框**获得焦点时，已注册的**全局快捷键经常失效**（或录完快捷键后更容易出现）。
2. 为修复「录制快捷键时误触发已注册热键」曾引入 **`pauseForRecording` / `resume` 嵌套** 与 **`CGEvent.tapEnable(tap, false)`**，在 SwiftUI `onAppear` 重复触发、sheet 异常关闭等情况下，**Tap 被关掉后未再打开**，表现为全局热键「整段失效」。

## 原因（设计层面）

1. **录制与全局监听混在同一套「关 Tap」语义里**  
   录制时真正需要的是：**不要匹配、不要消费已注册热键**（让按键交给 `ShortcutRecorder` 的本地 monitor）。这**不等于**关闭 CGEventTap。  
   调用 `CGEvent.tapEnable(false)` 会与系统在用户大量键盘输入时触发的 **`tapDisabledByTimeout` / `tapDisabledByUserInput`** 叠加，Tap 长期处于禁用态，全局热键全部收不到。

2. **未在 `eventsOfInterest` 中订阅 `tapDisabled*`**  
   若不在回调里对这两类事件执行 `CGEvent.tapEnable(tap, true)`，按 Apple 约定，Tap 被系统停用后**不会自动恢复**，表现为「突然全部快捷键失灵」。

3. **`pause`/`resume` 计数与 UI 生命周期不同步**  
   嵌套深度与 `onAppear`/`onDisappear` 不对齐时，`resume` 永远到不了 0，逻辑上一直认为在「暂停」中（旧实现还会认为 Tap 应保持关闭）。

## 修复（思路与文件）

**原则：录制只控制「是否参与匹配」，永远不通过录制逻辑关闭 Tap；系统停用 Tap 时在回调里显式恢复。**

| 改动 | 说明 |
|------|------|
| `recordingSuspensionDepth` + `suppressHotkeyMatching` | 录制中仅跳过 `handleCGEvent` / 本地 monitor 内的热键匹配与消费，**不** `tapEnable(false)`。 |
| `beginShortcutCaptureSession` / `endShortcutCaptureSession` | 开始录制前深度清零再 `+1`；结束录制时深度**强制归零**，避免 UI 重复进入导致泄漏。 |
| `eventsOfInterest` | 增加 `tapDisabledByTimeout`、`tapDisabledByUserInput`。 |
| `handleCGEvent` | 对 `tapDisabled*` 分支调用 `CGEvent.tapEnable(tap, true)`。 |

涉及文件：

- `Switch/Switch/KeyMaster/KeyMaster.swift`
- `Switch/Switch/Models/ShortcutRecorder.swift`（继续只调用 `beginShortcutCaptureSession` / `endShortcutCaptureSession`，语义与上表一致）

## 验证建议

1. 反复打开/关闭「录制快捷键」sheet（含快速连点），再在任意应用输入框中测试 Dock/应用热键。
2. 长时间在浏览器或备忘录中打字后，再试全局热键（覆盖 `tapDisabledByUserInput` 场景）。
