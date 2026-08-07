# Windows Terminal 配置对比分析

## 1️⃣ 默认 Profile
| 项目 | 参考配置 | 当前配置 |
|------|---------|---------|
| 默认 shell | PowerShell Core (`pwsh`) | Git Bash |
| Profile 列表 | PowerShell Core + Ubuntu (WSL) | Windows PowerShell + CMD + Git Bash |

> 参考配置面向 PowerShell Core + WSL 用户；你的配置面向本地开发（Git Bash 主力 + PowerShell 备用）

## 2️⃣ 选中即复制
| 参考 | 当前 |
|------|------|
| `copyOnSelect: true` | `copyOnSelect: false` |

> 参考配置开启后，鼠标选中文本自动复制到剪贴板，平时很方便，但有敏感内容时容易误复制

## 3️⃣ 字体
| 参考 | 当前 |
|------|------|
| `JetBrains Mono` (非 Nerd Font) size 13 | `JetBrainsMono NFM` (Nerd Font) size 11 |

> 你的字体支持 Nerd Font 图标（Oh My Posh 必须），参考配置的字体不包含图标集

## 4️⃣ 透明度方案
| 参考 | 当前 |
|------|------|
| `opacity: 95` + `useAcrylic: false` | `useAcrylic: true` + `acrylicOpacity: 0.75` |

> - 参考：**纯透明度**（直接透出桌面，GPU 开销小）
> - 你的：**毛玻璃**（Acrylic，高斯模糊效果，视觉更柔和，但 GPU 开销稍大）

## 5️⃣ 值得借鉴的设置

### 隐藏滚动条
```json
"scrollbarState": "hidden"
```
—— 终端更干净、更沉浸，用鼠标滚轮/键盘翻页即可

### 内边距
```json
"padding": "10"
```
—— 文字和窗口边缘留出 10px 间距，不贴边

### 反走样模式
```json
"antialiasingMode": "grayscale"
```
—— 字体渲染更锐利（Windows Terminal 默认是 grayscale）

### 按键绑定差异（参考亮点）
| 快捷键 | 功能 | 当前有吗？ |
|--------|------|-----------|
| `Win+`` | 全局呼出/隐藏终端（Quake 模式） | ❌ |
| `Alt+H/J/K/L` | Vim 风格方向切换焦点 | ❌ |
| `Alt+Shift+Z` | 全屏当前窗格 | ❌（你用 Enter） |
| `Ctrl+Shift+F` | 搜索 | ❌ |
| `Alt+Shift++` | 垂直分屏 | 你用 `\` |

## 推荐采纳项

以下是你当前配置中缺失、但值得添加的设置：

```json
// profiles.defaults 中追加
"padding": "10",
"scrollbarState": "hidden",
"antialiasingMode": "grayscale"

// actions 中追加
{ "command": "find", "keys": "ctrl+shift+f" },
{ "command": "quakeMode", "keys": "win+`" }
```

要不要我帮你把这些设置合并进去？
