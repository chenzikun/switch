# CGEventTap 被系统禁用后热键穿透到输入框

## 现象

在任意应用的文本输入框有光标焦点时（浏览器地址栏、文本编辑器、Switch 设置页登录框等），
按下已配置的全局热键，热键动作未触发，按键字符（如 `⌥1` 产生的 `¡`）直接出现在输入框中。

## 原因

macOS 内核在检测到"用户正在快速输入"时会主动禁用 CGEventTap，触发
`tapDisabledByUserInput`（或 `tapDisabledByTimeout`）。

**竞态窗口**：从 tap 被禁用，到 tap 回调被调用并重新 enable，中间存在数十毫秒的空档。
如果用户在这个空档内按下热键，该按键事件不经过 tap，直接投递给当前焦点 App，
进入其文本输入框。

v1.1.9 引入的 `raiseAllWindows`（使用 `AXUIElementPerformAction kAXRaise`）会把目标
App 的所有窗口提到前台，包括带文本光标焦点的窗口。这使"切换后立刻触发
`tapDisabledByUserInput`"的概率更高，进而更容易踩到上述竞态窗口。

## 修复

在 `KeyMaster.swift` 中做了两层加固：

| 加固手段 | 覆盖场景 |
|----------|----------|
| `tapDisabledByUserInput` 回调中在立即 enable 后，再通过 `asyncAfter(0.1s)` 延迟 enable 一次 | 防止系统在同一事件处理循环里"刚 enable 又立刻再禁用" |
| 新增 `tapHealthTimer`：每 1 秒调用一次 `CGEvent.tapEnable(tap, true)` | 兜底任何未被回调捕获的禁用状态；`tapEnable(true)` 对已开启的 tap 是幂等操作 |
| `stopMonitoring` 中同步停止并释放 `tapHealthTimer` | 避免热键全部注销后 timer 继续空跑 |

涉及文件：
- `Switch/Switch/KeyMaster/KeyMaster.swift`

## 验证

1. 在浏览器地址栏或备忘录中快速连续输入一段文字，然后立即按 Dock 热键（如 `⌥1`）。
2. 热键应正确切换到目标 App，输入框中不应出现 `¡` 等字符。
3. 反复切换多个 App，每次切换后在目标 App 文本框中输入文字，再按热键切换，
   确认不出现穿透现象。
