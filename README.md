# EnvSpec — 开发运维环境配置

个人 Windows 开发环境配置仓库(dotfiles),集中管理、备份和复刻终端与开发运维工具配置。
组件:scoop、git-bash、PowerShell 5.1/7、oh-my-posh、Windows Terminal、VS Code、nvm(node)、uv(python)、npm。

## 目录结构

```
EnvSpec\
├── scripts\                   # 应用与同步脚本
│   ├── sync-env.ps1           # ★ 配置双向同步(见下)
│   ├── apply-wt-config.ps1        # 应用 Windows Terminal 配置
│   ├── apply-vscode-settings.ps1  # 应用 VS Code 配置
│   └── install-context-menu.ps1   # 注册 WT 右键菜单
├── powershell\                # PowerShell profile
│   ├── profile.ps1                # PS7(实际位置:D:\Users\HiWin10\Documents\PowerShell\)
│   └── profile-ps5.1.ps1          # PS5.1(实际位置:C:\Users\HiWin10\Documents\WindowsPowerShell\)
├── git-bash\                  # git-bash 配置
│   ├── .bashrc                    # → C:\Users\HiWin10\.bashrc
│   └── .bash_profile              # → C:\Users\HiWin10\.bash_profile
├── windows-terminal\          # settings.json → D:\Scoop\apps\windows-terminal\current\settings\settings.json
├── vscode\                    # settings.json → %APPDATA%\Code\User\settings.json
├── npm\                       # .npmrc(镜像源等)→ C:\Users\HiWin10\.npmrc
├── nvm\                       # settings.txt(root/arch/proxy)→ D:\Scoop\persist\nvm\settings.txt
├── uv\                        # uv.toml(固化 UV_* 环境变量)→ %APPDATA%\uv\uv.toml
├── README.md / README-gitbash-terminal.md / config-compare.md
└── reasonix.toml              # Reasonix agent 本地配置
```

## 配置同步脚本(sync-env.ps1)

覆盖全部 9 个配置文件,支持双向同步:

```powershell
# 拉取(默认):实际生效配置 → EnvSpec,保持仓库 = 当前真相(改完配置后跑)
D:\EnvSpec\scripts\sync-env.ps1

# 应用:EnvSpec → 实际位置(新机器/恢复时用)
D:\EnvSpec\scripts\sync-env.ps1 -Apply

# 应用 + 写回 uv 环境变量(UV_CACHE_DIR 等)
D:\EnvSpec\scripts\sync-env.ps1 -Apply -SetUvEnv

# 查看全部映射
D:\EnvSpec\scripts\sync-env.ps1 -List
```

> 脚本内含 `$live` 映射表,换机器时只需更新该表。

## 组件要点

| 组件 | 说明 |
|---|---|
| **scoop** | 0.5.3,main bucket,`D:\Scoop` |
| **git-bash** | oh-my-posh(atomic)+ fzf + 别名 + scoop 函数 |
| **PowerShell 7 / 5.1** | 同一份 profile 内容(Oh My Posh + PSReadLine + fzf),两个 shell 各占一目录文件 |
| **oh-my-posh** | 29.x,内置主题 `atomic`(`--config atomic`),无需配置文件 |
| **nvm(node)** | nvm-windows 管理 node v24.19.0,`NVM_HOME`/`NVM_SYMLINK` 指向 scoop persist 目录 |
| **uv(python)** | 管理 python 3.14.7,配置通过 UV_* 环境变量(已固化为 `uv\uv.toml`) |
| **npm** | 用户级 `.npmrc` 配置镜像源 |

## 维护约定

- **同步方向:以实际生效配置为准**。在 UI/终端里改配置后,运行 `sync-env.ps1` 拉取回仓库并 `git commit`。
- 配置变更走 git 历史,可随时回滚。
- `.reasonix/` 与 `*.backup-*` 已被 `.gitignore` 排除,不入库。
