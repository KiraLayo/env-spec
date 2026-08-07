<#
.SYNOPSIS
新电脑环境搭建脚本 —— 安装工具 + 设置环境变量 + 应用 EnvSpec 配置。

.DESCRIPTION
步骤(每步幂等,已完成的自动跳过):
  1. 安装 git 与 scoop(含 main bucket 镜像)
  2. 按 scoop\apps.txt 安装全部应用
  3. 设置 NVM_HOME / NVM_SYMLINK 用户环境变量
  4. 安装并激活 node(nvm)
  5. 应用全部配置:sync-env.ps1 -Apply -SetUvEnv
  6. 安装 VS Code 扩展(需先安装 VS Code)
  7. 安装 npm 全局包
  8. 验证关键命令

.PARAMETER NodeVersion
要安装的 node 版本,默认 24.19.0(与当前机器一致)。

.PARAMETER SkipConfirm
跳过每一步的 y/N 确认(全自动)。

.EXAMPLE
.\scripts\setup-new-machine.ps1
.\scripts\setup-new-machine.ps1 -NodeVersion 22.14.0 -SkipConfirm
#>
param(
  [string]$NodeVersion = '24.19.0',
  [switch]$SkipConfirm
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

function Test-Cmd([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Confirm-Step([string]$msg) {
  if ($SkipConfirm) { Write-Host "  [执行] $msg" -ForegroundColor Cyan; return $true }
  Write-Host "  $msg [Y/n] " -NoNewline
  $r = Read-Host
  return ($r -ne 'n' -and $r -ne 'N')
}

function Get-ScoopRoot {
  $s = [Environment]::GetEnvironmentVariable('SCOOP', 'User')
  if (-not $s) { $s = [Environment]::GetEnvironmentVariable('SCOOP', 'Machine') }
  if (-not $s) { $s = Join-Path $env:USERPROFILE 'scoop' }
  $s
}

Write-Host '==================================================' -ForegroundColor Cyan
Write-Host '  EnvSpec 新电脑环境搭建' -ForegroundColor Cyan
Write-Host '==================================================' -ForegroundColor Cyan

# ── 1. git + scoop ──────────────────────────────────────────────────────────
if (-not (Test-Cmd git)) {
  Write-Host ''; Write-Host '[1/8] 安装 git' -ForegroundColor Yellow
  if (-not (Test-Cmd scoop)) {
    Write-Host '先安装 scoop(需要 PowerShell 5.1+ 与网络)' -ForegroundColor DarkYellow
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
    Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
  }
  scoop install git
} else { Write-Host '[1/8] git 已安装,跳过' -ForegroundColor Green }

# ── 2. scoop bucket + 应用清单 ──────────────────────────────────────────────
if (-not (Test-Cmd scoop)) {
  Write-Host ''; Write-Host '[2/8] 安装 scoop' -ForegroundColor Yellow
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
  Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
}
$buckets = scoop bucket list 2>$null | Out-String
if ($buckets -notmatch 'main') {
  Write-Host '[2/8] 添加 main bucket(镜像)' -ForegroundColor Yellow
  scoop bucket add main 'https://gh-proxy.org/https://github.com/duzyn/scoop-cn.git'
} else { Write-Host '[2/8] main bucket 已存在,跳过' -ForegroundColor Green }
# 换源:scoop 本体仓库走 gh-proxy(与当前机器一致,见 scoop\scoop-config.md)
$curRepo = scoop config scoop_repo 2>$null
if ($curRepo -ne 'https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git') {
  scoop config scoop_repo 'https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git'
  Write-Host '  已设置 scoop_repo(gh-proxy 换源)' -ForegroundColor Yellow
} else { Write-Host '  scoop_repo 已是 gh-proxy 换源,跳过' -ForegroundColor Green }

# ── 3. 按清单安装应用 ──────────────────────────────────────────────────────
$appsFile = Join-Path $repo 'scoop\apps.txt'
$installed = @(scoop list 2>$null | Select-Object -ExpandProperty Name)
$toInstall = @()
if (Test-Path $appsFile) {
  $toInstall = @(Get-Content $appsFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notin $installed })
}
Write-Host ''
Write-Host '[3/8] 安装应用' -ForegroundColor Yellow
if ($toInstall.Count -eq 0) {
  Write-Host '  已全部安装,跳过' -ForegroundColor Green
} else {
  Write-Host "  待安装: $($toInstall -join ', ')"
  if (Confirm-Step '开始安装这些应用?') {
    foreach ($app in $toInstall) { scoop install $app }
  }
}

# ── 4. NVM 环境变量 + node ─────────────────────────────────────────────────
$scoopRoot = Get-ScoopRoot
$nvmHome    = Join-Path $scoopRoot 'apps\nvm\current'
$nvmSymlink = Join-Path $scoopRoot 'persist\nvm\nodejs\nodejs'

Write-Host ''
Write-Host '[4/8] nvm 环境变量与 node' -ForegroundColor Yellow
# 刷新 PATH(新机器/新会话的环境变量尚未生效)
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
if (Test-Cmd nvm) {
  [Environment]::SetEnvironmentVariable('NVM_HOME', $nvmHome, 'User')
  [Environment]::SetEnvironmentVariable('NVM_SYMLINK', $nvmSymlink, 'User')
  Write-Host "  NVM_HOME    = $nvmHome"
  Write-Host "  NVM_SYMLINK = $nvmSymlink"
  # 当前进程生效后安装 node
  $env:NVM_HOME = $nvmHome
  $env:NVM_SYMLINK = $nvmSymlink
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
  $have = nvm list 2>$null | Out-String
  if ($have -notmatch [regex]::Escape($NodeVersion)) {
    if (Confirm-Step "安装并激活 node $NodeVersion?") {
      nvm install $NodeVersion
      nvm use $NodeVersion
    }
  } else { Write-Host "  node $NodeVersion 已安装,跳过" -ForegroundColor Green }
} else { Write-Host '  nvm 未安装(请检查 apps.txt 是否包含 nvm,或手动 scoop install nvm)' -ForegroundColor DarkYellow }

# ── 5. 应用 EnvSpec 配置 ───────────────────────────────────────────────────
Write-Host ''
Write-Host '[5/8] 应用 EnvSpec 配置' -ForegroundColor Yellow
if (Confirm-Step '应用全部配置文件 + uv 环境变量?') {
  & (Join-Path $PSScriptRoot 'sync-env.ps1') -Apply -SetUvEnv
}

# ── 6. VS Code 扩展 ────────────────────────────────────────────────────────
Write-Host ''
Write-Host '[6/8] VS Code 扩展' -ForegroundColor Yellow
if (Test-Cmd code) {
  $extFile = Join-Path $repo 'vscode\extensions.txt'
  if (Test-Path $extFile) {
    $exts = @(Get-Content $extFile | Where-Object { $_.Trim() })
    if (Confirm-Step "安装 $($exts.Count) 个 VS Code 扩展?") {
      foreach ($ext in $exts) { code --install-extension $ext }
    }
  }
} else {
  Write-Host '  未检测到 code 命令,请先安装 VS Code:' -ForegroundColor DarkYellow
  Write-Host '    winget install Microsoft.VisualStudioCode' -ForegroundColor DarkYellow
}

# ── 7. npm 全局包 ──────────────────────────────────────────────────────────
Write-Host ''
Write-Host '[7/8] npm 全局包' -ForegroundColor Yellow
if (Test-Cmd npm) {
  $gpFile = Join-Path $repo 'npm\global-packages.txt'
  if (Test-Path $gpFile) {
    $pkgs = @(Get-Content $gpFile | ForEach-Object {
        if ($_ -match '^\s*[+`|\\-]+\s*([@A-Za-z0-9][^\s@]*)(?:@[\d.]+)?') { $Matches[1] }
      } | Where-Object { $_ -and $_ -ne 'npm' })
    if ($pkgs.Count -gt 0) {
      if (Confirm-Step "安装 npm 全局包:$($pkgs -join ', ')?") {
        foreach ($p in $pkgs) { npm install -g $p }
      }
    }
  }
} else { Write-Host '  npm 未就绪(需先完成第 4 步 node 安装)' -ForegroundColor DarkYellow }

# ── 8. 验证 ────────────────────────────────────────────────────────────────
Write-Host ''
Write-Host '[8/8] 验证' -ForegroundColor Yellow
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
foreach ($cmd in 'git','scoop','nvm','node','npm','uv','python','oh-my-posh') {
  $ok = Test-Cmd $cmd
  '{0,-12} {1}' -f $cmd, $(if ($ok) { 'OK' } else { '缺失' })
}

Write-Host ''
Write-Host '搭建完成。请【重开终端】使新环境变量生效,然后运行:' -ForegroundColor Green
Write-Host '  D:\EnvSpec\scripts\sync-env.ps1 -Detect   # 确认路径解析正确' -ForegroundColor Cyan
Write-Host '  D:\EnvSpec\scripts\install-context-menu.ps1  # 注册 WT 右键菜单(管理员)' -ForegroundColor Cyan
