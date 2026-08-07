<#
.SYNOPSIS
新电脑环境搭建脚本 —— 自动完成基础与配置,应用/工具只列举不安装(由你自行选择)。

.DESCRIPTION
自动执行(基础设施与配置类):
  1. 安装 git 与 scoop(含 main bucket 镜像、scoop_repo 换源)
  2. 设置 NVM_HOME / NVM_SYMLINK 用户环境变量
  3. 应用 EnvSpec 全部配置:sync-env.ps1 -Apply -SetUvEnv
  4. 验证关键命令

只列举、不安装(给你清单和命令,自己决定装哪些):
  - scoop 应用清单(scoop\apps.txt,标注已装/未装)
  - node 版本(nvm)
  - VS Code 扩展(vscode\extensions.txt)
  - npm 全局包(npm\global-packages.txt)
  - uv 全局工具(uv tool list)

.PARAMETER NodeVersion
建议安装的 node 版本(仅展示在提示中,不自动安装),默认 24.19.0。

.PARAMETER SkipConfirm
跳过每一步的 y/N 确认(全自动展示)。

.EXAMPLE
.\scripts\setup-new-machine.ps1
.\scripts\setup-new-machine.ps1 -SkipConfirm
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

# 刷新 PATH(新会话环境变量尚未生效)
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')

Write-Host '==================================================' -ForegroundColor Cyan
Write-Host '  EnvSpec 新电脑环境搭建(应用只列举,不自动安装)' -ForegroundColor Cyan
Write-Host '==================================================' -ForegroundColor Cyan

# ── 1. git + scoop(基础,自动)──────────────────────────────────────────────
Write-Host ''; Write-Host '[1/7] 基础:git 与 scoop' -ForegroundColor Yellow
if (-not (Test-Cmd git)) {
  if (-not (Test-Cmd scoop)) {
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
    Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
  }
  scoop install git
} else { Write-Host '  git 已安装' -ForegroundColor Green }
if (-not (Test-Cmd scoop)) {
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
  Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
}

# bucket + 换源(见 scoop\scoop-config.md)
$buckets = scoop bucket list 2>$null | Out-String
if ($buckets -notmatch 'main') {
  scoop bucket add main 'https://gh-proxy.org/https://github.com/duzyn/scoop-cn.git'
  Write-Host '  已添加 main bucket(scoop-cn 镜像)' -ForegroundColor Green
} else { Write-Host '  main bucket 已存在' -ForegroundColor Green }
$curRepo = scoop config scoop_repo 2>$null
if ($curRepo -ne 'https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git') {
  scoop config scoop_repo 'https://gh-proxy.org/https://github.com/ScoopInstaller/Scoop.git'
  Write-Host '  已设置 scoop_repo(gh-proxy 换源)' -ForegroundColor Green
} else { Write-Host '  scoop_repo 已是 gh-proxy 换源' -ForegroundColor Green }

# ── 2. scoop 应用清单(只列举)──────────────────────────────────────────────
Write-Host ''; Write-Host '[2/7] scoop 应用清单(自行选择安装)' -ForegroundColor Yellow
$appsFile = Join-Path $repo 'scoop\apps.txt'
if (Test-Path $appsFile) {
  $installed = @(scoop list 2>$null | Select-Object -ExpandProperty Name)
  $apps = @(Get-Content $appsFile | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  foreach ($app in $apps) {
    $mark = if ($app -in $installed) { '已装' } else { '未装' }
    '{0,-26} {1}' -f $app, $mark
  }
  $missing = $apps | Where-Object { $_ -notin $installed }
  if ($missing.Count -gt 0) {
    Write-Host ''
    Write-Host '  未安装的应用,按需执行:' -ForegroundColor DarkYellow
    Write-Host "    scoop install $($missing -join ' ')" -ForegroundColor DarkYellow
  }
} else { Write-Host '  缺少 scoop\apps.txt' -ForegroundColor DarkYellow }

# ── 3. nvm 环境变量 + node(环境变量自动,node 只列举)──────────────────────
$scoopRoot = Get-ScoopRoot
$nvmHome    = Join-Path $scoopRoot 'apps\nvm\current'
$nvmSymlink = Join-Path $scoopRoot 'persist\nvm\nodejs\nodejs'

Write-Host ''; Write-Host '[3/7] nvm 与 node' -ForegroundColor Yellow
[Environment]::SetEnvironmentVariable('NVM_HOME', $nvmHome, 'User')
[Environment]::SetEnvironmentVariable('NVM_SYMLINK', $nvmSymlink, 'User')
Write-Host "  NVM_HOME    = $nvmHome(已写入用户环境变量)"
Write-Host "  NVM_SYMLINK = $nvmSymlink(已写入用户环境变量)"
$env:NVM_HOME = $nvmHome
$env:NVM_SYMLINK = $nvmSymlink
if (Test-Cmd nvm) {
  Write-Host '  已安装 node 版本:'
  nvm list 2>&1 | ForEach-Object { Write-Host "    $_" }
  $have = nvm list 2>$null | Out-String
  if ($have -notmatch [regex]::Escape($NodeVersion)) {
    Write-Host ''
    Write-Host "  未安装 node $NodeVersion,按需执行:" -ForegroundColor DarkYellow
    Write-Host "    nvm install $NodeVersion && nvm use $NodeVersion" -ForegroundColor DarkYellow
  }
} else { Write-Host '  nvm 未安装(请先 scoop install nvm)' -ForegroundColor DarkYellow }

# ── 4. 应用 EnvSpec 配置(自动)─────────────────────────────────────────────
Write-Host ''; Write-Host '[4/7] 应用 EnvSpec 配置' -ForegroundColor Yellow
if (Confirm-Step '应用全部配置文件 + uv 环境变量?') {
  & (Join-Path $PSScriptRoot 'sync-env.ps1') -Apply -SetUvEnv
}

# ── 5. VS Code 扩展(只列举)────────────────────────────────────────────────
Write-Host ''; Write-Host '[5/7] VS Code 扩展(自行选择安装)' -ForegroundColor Yellow
if (Test-Cmd code) {
  $extFile = Join-Path $repo 'vscode\extensions.txt'
  if (Test-Path $extFile) {
    $exts = @(Get-Content $extFile | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $haveExts = @(code --list-extensions 2>$null)
    foreach ($ext in $exts) {
      $mark = if ($ext -in $haveExts) { '已装' } else { '未装' }
      '{0,-44} {1}' -f $ext, $mark
    }
    $missingExts = $exts | Where-Object { $_ -notin $haveExts }
    if ($missingExts.Count -gt 0) {
      Write-Host ''
      Write-Host '  未安装的扩展,按需执行:' -ForegroundColor DarkYellow
      foreach ($e in $missingExts) { Write-Host "    code --install-extension $e" -ForegroundColor DarkYellow }
    }
  }
} else {
  Write-Host '  未检测到 code 命令,请先安装 VS Code:' -ForegroundColor DarkYellow
  Write-Host '    winget install Microsoft.VisualStudioCode' -ForegroundColor DarkYellow
}

# ── 6. npm 全局包 + uv 工具(只列举)────────────────────────────────────────
Write-Host ''; Write-Host '[6/7] npm 全局包 / uv 工具(自行选择安装)' -ForegroundColor Yellow
if (Test-Cmd npm) {
  $gpFile = Join-Path $repo 'npm\global-packages.txt'
  if (Test-Path $gpFile) {
    $pkgs = @(Get-Content $gpFile | ForEach-Object {
        if ($_ -match '^\s*[+`|\\-]+\s*([@A-Za-z0-9][^\s@]*)(?:@[\d.]+)?') { $Matches[1] }
      } | Where-Object { $_ -and $_ -ne 'npm' })
    if ($pkgs.Count -gt 0) {
      Write-Host '  npm 全局包清单:'
      $pkgs | ForEach-Object { Write-Host "    $_" }
      Write-Host '  按需执行:' -ForegroundColor DarkYellow
      Write-Host "    npm install -g $($pkgs -join ' ')" -ForegroundColor DarkYellow
    }
  }
} else { Write-Host '  npm 未就绪(node 安装后可用)' -ForegroundColor DarkYellow }

if (Test-Cmd uv) {
  Write-Host ''
  Write-Host '  uv 全局工具(按 shim 目录检测):'
  # 不调用 `uv tool list`(无工具时它写 stderr,在 PS5.1 + ErrorActionPreference=Stop 下会抛 NativeCommandError)
  $uvToolBin = [Environment]::GetEnvironmentVariable('UV_TOOL_BIN_DIR','User')
  if (-not $uvToolBin) { $uvToolBin = [Environment]::GetEnvironmentVariable('UV_TOOL_BIN_DIR','Machine') }
  if (-not $uvToolBin) { $uvToolBin = Join-Path (Get-ScoopRoot) 'persist\uv\tools\shims' }
  $uvTools = @(Get-ChildItem $uvToolBin -Filter '*.exe' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty BaseName)
  if ($uvTools.Count -gt 0) {
    $uvTools | ForEach-Object { Write-Host "    $_" }
    Write-Host '  安装工具按需执行:' -ForegroundColor DarkYellow
    Write-Host '    uv tool install <name>' -ForegroundColor DarkYellow
  } else {
    Write-Host '    (无)' -ForegroundColor DarkGray
  }
} else { Write-Host '  uv 未安装(请先 scoop install uv)' -ForegroundColor DarkYellow }

# ── 7. 验证 ────────────────────────────────────────────────────────────────
Write-Host ''; Write-Host '[7/7] 验证' -ForegroundColor Yellow
foreach ($cmd in 'git','scoop','nvm','node','npm','uv','python','oh-my-posh') {
  $ok = Test-Cmd $cmd
  '{0,-12} {1}' -f $cmd, $(if ($ok) { 'OK' } else { '缺失' })
}

Write-Host ''
Write-Host '完成。请【重开终端】使环境变量生效。' -ForegroundColor Green
Write-Host '建议后续执行:' -ForegroundColor Cyan
Write-Host '  D:\EnvSpec\scripts\sync-env.ps1 -Detect   # 确认路径解析正确' -ForegroundColor Cyan
Write-Host '  D:\EnvSpec\scripts\install-context-menu.ps1  # 注册 WT 右键菜单(管理员)' -ForegroundColor Cyan
