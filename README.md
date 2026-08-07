# EnvSpec — 开发运维环境配置

个人 Windows 开发环境配置仓库(dotfiles),用于集中管理、备份和复刻终端与编辑器配置。

## 组件概览

| 组件 | 配置文件(本仓库) | 实际生效位置 |
|---|---|---|
| **PowerShell 7** | `Microsoft.PowerShell_profile.ps1` | `D:\Users\HiWin10\Documents\PowerShell\Microsoft.PowerShell_profile.ps1` |
| **PowerShell 5.1** | 同一份内容(手动同步) | `C:\Users\HiWin10\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` |
| **git-bash** | —(位于用户主目录) | `C:\Users\HiWin10\.bashrc`、`.bash_profile` |
| **oh-my-posh** | 内置主题 `atomic`(`--config atomic`) | scoop 安装:`D:\Scoop\apps\oh-my-posh\current\themes` |
| **Windows Terminal** | `settings.json` | `D:\Scoop\apps\windows-terminal\current\settings\settings.json` |
| **VS Code** | `vscode-settings.json` | `%APPDATA%\Code\User\settings.json` |

> PowerShell 5.1 与 7 使用相同内容的 profile;修改本仓库的 `Microsoft.PowerShell_profile.ps1` 后,需同时复制到上表两个位置。

## 文件清单

| 文件 | 说明 |
|---|---|
| `Microsoft.PowerShell_profile.ps1` | PowerShell profile:Oh My Posh(atomic)+ PSReadLine + fzf/PSFzf + 别名 + scoop-search |
| `settings.json` | Windows Terminal 配置:Git Bash 默认、Catppuccin Mocha、JetBrainsMono NFM、毛玻璃、quakeMode、分屏快捷键 |
| `vscode-settings.json` | VS Code 配置:终端默认 Git Bash、JetBrainsMono NFM、Prettier、Claude Code 插件 |
| `apply-wt-config.ps1` | 应用/覆盖 Windows Terminal 配置(自动备份) |
| `apply-vscode-settings.ps1` | 应用/覆盖 VS Code 配置(自动备份) |
| `install-context-menu.ps1` | 注册 Windows Terminal 右键菜单 |
| `README-gitbash-terminal.md` | Windows Terminal 添加 Git Bash 的指南(脚本/手动两种方式) |
| `config-compare.md` | 与参考配置的对比分析文档 |
| `reasonix.toml` | Reasonix agent 的本地配置 |

## 使用方式

```powershell
# 应用 Windows Terminal 配置(管理员 PowerShell)
D:\EnvSpec\apply-wt-config.ps1

# 应用 VS Code 配置
D:\EnvSpec\apply-vscode-settings.ps1

# 注册右键菜单(管理员)
D:\EnvSpec\install-context-menu.ps1
```

## 维护约定

- **同步方向:以实际生效配置为准**。在 UI/终端里改过配置后,把实际文件复制回本仓库提交,保持"源 = 当前真相"。
- 配置变更走 git 历史,可随时回滚。
- `.reasonix/` 与 `*.backup-*` 已被 `.gitignore` 排除,不入库。
