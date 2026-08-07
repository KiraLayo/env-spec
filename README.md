# EnvSpec — 开发运维环境配置

个人 Windows 开发环境配置仓库(dotfiles),集中管理、备份和复刻终端与开发运维工具配置。
组件:scoop、git-bash、PowerShell 5.1/7、oh-my-posh、Windows Terminal、VS Code、nvm(node)、uv(python)、npm、git。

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
├── git-bash\                  # git-bash 配置 → C:\Users\HiWin10\.bashrc / .bash_profile
├── git\                       # .gitconfig(全局 git 配置:身份、credential、safe.directory)
├── windows-terminal\          # settings.json → D:\Scoop\apps\windows-terminal\current\settings\settings.json
├── vscode\                    # settings.json + extensions.txt(扩展清单)
├── npm\                       # .npmrc(镜像源)+ global-packages.txt(全局包清单)
├── nvm\                       # settings.txt(root/arch/proxy)→ D:\Scoop\persist\nvm\settings.txt
├── uv\                        # uv.toml(固化 UV_* 环境变量)→ %APPDATA%\uv\uv.toml
├── scoop\                     # apps.txt / buckets.txt(应用与 bucket 清单)
├── env\                       # env-vars.md(开发相关环境变量清单)
├── README.md / README-gitbash-terminal.md / config-compare.md
└── reasonix.toml              # Reasonix agent 本地配置
```

## 配置同步脚本(sync-env.ps1)

覆盖 **10 个配置文件**的双向同步。**路径全自动检测**(用户名、盘符、scoop 根、Documents 重定向、PS7/PS5.1 profile 位置),换机器/换用户无需改脚本:

```powershell
# 拉取(默认):实际生效配置 → EnvSpec,保持仓库 = 当前真相(改完配置后跑)
D:\EnvSpec\scripts\sync-env.ps1

# 拉取并自动 git 提交(无变更则跳过)
D:\EnvSpec\scripts\sync-env.ps1 -Commit

# 应用:EnvSpec → 实际位置(新机器/恢复时用)
D:\EnvSpec\scripts\sync-env.ps1 -Apply

# 应用 + 写回 uv 环境变量(UV_CACHE_DIR 等)
D:\EnvSpec\scripts\sync-env.ps1 -Apply -SetUvEnv

# 查看映射 / 自动检测结果(确认路径是否正确解析)
D:\EnvSpec\scripts\sync-env.ps1 -List
D:\EnvSpec\scripts\sync-env.ps1 -Detect
```

> 检测规则:`SCOOP` 环境变量(默认 `%USERPROFILE%\scoop`)、`$env:USERPROFILE`、`$env:APPDATA`、
> 用 `pwsh`/`powershell -NoProfile` 探测各 shell 的真实 profile 路径(自动跟随 Documents 重定向)、
> Windows Terminal 优先 scoop 路径、否则探测商店版路径。
> 清单类文件(extensions.txt / apps.txt / global-packages.txt)为只读参考,不在同步映射内。

## 组件要点

| 组件 | 说明 |
|---|---|
| **scoop** | 本体走 gh-proxy 换源、main bucket 走 scoop-cn 镜像(见 `scoop\scoop-config.md`);应用清单见 `scoop\apps.txt` |
| **git-bash** | oh-my-posh(atomic)+ fzf + 别名 + scoop 函数 |
| **PowerShell 7 / 5.1** | 同一份 profile 内容(Oh My Posh + PSReadLine + fzf) |
| **oh-my-posh** | **使用内置主题 `atomic`,无需同步任何配置文件**;如要自定义,把主题存到 `~/.config/oh-my-posh/` 再引用 |
| **nvm(node)** | node v24.19.0;`NVM_HOME`/`NVM_SYMLINK` 见 `env\env-vars.md` |
| **uv(python)** | python 3.14.7;配置固化为 `uv\uv.toml` |
| **npm** | 全局包清单见 `npm\global-packages.txt`(当前仅 corepack、@firecrawl/anydoc) |
| **git** | 全局身份/credential 见 `git\.gitconfig` |
| **SSH** | `~/.ssh/config` 含内网服务器信息,**不入库**,迁移时手动拷贝 |

## 迁移到新电脑

**快速方式(推荐):一条命令自动搭建**

```powershell
# 前提:已安装 git(或先执行 winget install Git.Git)并已把 EnvSpec 放到 D:\EnvSpec
# 默认:交互式多选 —— 每类列出编号清单,可多选/全装/列举,由你掌控
#   输入编号如 1,3,5-7 = 多选安装 | a = 全部安装 | l = 只列举命令 | 回车 = 跳过
D:\EnvSpec\scripts\setup-new-machine.ps1

# 只列举清单与安装命令,不交互不安装
D:\EnvSpec\scripts\setup-new-machine.ps1 -ListOnly

# 全自动:不交互,安装所有未安装项
D:\EnvSpec\scripts\setup-new-machine.ps1 -All -SkipConfirm
```

脚本分工:**自动完成基础设施与配置**(安装 git/scoop、添加 main bucket 镜像与 scoop_repo 换源、设置
`NVM_HOME`/`NVM_SYMLINK`、应用全部配置与 uv 环境变量、验证);
**应用/工具由你交互选择安装**(scoop 应用、node 版本、VS Code 扩展、npm 全局包,均标注已装/未装)。
每步幂等、可跳过。

**手动方式(逐步执行)**

**第 1 步:准备基础工具**
```powershell
# 安装 git(或直接拷贝 EnvSpec 目录)
winget install Git.Git
# 安装 scoop
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
# 配置镜像 bucket(与当前机器一致)
scoop bucket add main https://gh-proxy.org/https://github.com/duzyn/scoop-cn.git
```

**第 2 步:安装工具(按 `scoop\apps.txt` 清单)**
```powershell
scoop install 7zip git fzf oh-my-posh windows-terminal uv nvm scoop-search JetBrainsMono-NF-Mono
# 其余按需:scoop install claude-code codex pandoc ...
```

**第 3 步:放置 EnvSpec 并应用配置**
```powershell
# 1) 拷贝 EnvSpec 到 D:\EnvSpec
# 2) 修改 scripts\sync-env.ps1 顶部的 $live 表(用户名/盘符可能不同)
# 3) 应用全部配置
D:\EnvSpec\scripts\sync-env.ps1 -Apply
# 4) 写回 uv 环境变量(若沿用 scoop persist 布局)
D:\EnvSpec\scripts\sync-env.ps1 -Apply -SetUvEnv
```

**第 4 步:环境变量与 node**
```powershell
# 按 env\env-vars.md 设置用户环境变量(NVM_HOME / NVM_SYMLINK 必需)
[Environment]::SetEnvironmentVariable('NVM_HOME','D:\Scoop\apps\nvm\current','User')
[Environment]::SetEnvironmentVariable('NVM_SYMLINK','D:\Scoop\persist\nvm\nodejs\nodejs','User')
# 安装 node 并激活(版本见 nvm list 记录,当前 24.19.0)
nvm install 24.19.0
nvm use 24.19.0
```

**第 5 步:VS Code 扩展与 npm 全局包**
```powershell
# 按 vscode\extensions.txt 逐个安装
Get-Content D:\EnvSpec\vscode\extensions.txt | ForEach-Object { code --install-extension $_ }
# 按 npm\global-packages.txt 安装全局包
npm i -g corepack
```

**第 6 步:收尾**
```powershell
# 注册 WT 右键菜单(管理员)
D:\EnvSpec\scripts\install-context-menu.ps1
# 重开终端,验证 nvm / node / uv / python / oh-my-posh 提示符
```

> SSH 密钥与 `~/.ssh/config` 需手动拷贝(敏感,不入库)。
> 新机器上的应用清单类文件(scp 后)可重新生成:`scoop list > scoop\apps.txt`、`code --list-extensions > vscode\extensions.txt`。

## 维护约定

- **同步方向:以实际生效配置为准**。在 UI/终端里改配置后,运行 `sync-env.ps1` 拉取回仓库并 `git commit`。
- 配置变更走 git 历史,可随时回滚。
- `.reasonix/`、`*.backup-*` 与敏感文件(`.ssh/`)已被 `.gitignore` 排除,不入库。
