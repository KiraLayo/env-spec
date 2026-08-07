<#
.SYNOPSIS
EnvSpec 配置同步脚本 —— 在「实际生效位置」与「EnvSpec 仓库」之间同步开发运维工具配置。

.DESCRIPTION
支持的配置文件:
  - PowerShell 7 / 5.1 profile
  - git-bash (.bashrc / .bash_profile)
  - Windows Terminal settings.json
  - VS Code settings.json
  - npm (.npmrc)
  - nvm (settings.txt)
  - uv (uv.toml)

.PARAMETER Apply
应用方向(push):把 EnvSpec 中的配置复制到实际生效位置。
不带此参数时为拉取方向(pull):把实际生效配置复制回 EnvSpec,保持仓库 = 当前真相。

.PARAMETER List
仅列出全部映射关系,不执行任何复制。

.PARAMETER SetUvEnv
仅在 -Apply 时有效:顺带把 uv 的 UV_* 环境变量写入用户环境变量
(uv.toml 复制到位后,环境变量可省略;两者二选一即可)。

.EXAMPLE
.\scripts\sync-env.ps1              # 拉取:实际配置 → EnvSpec(日常备份)
.\scripts\sync-env.ps1 -Apply       # 应用:EnvSpec → 实际位置(新机器/恢复)
.\scripts\sync-env.ps1 -Apply -SetUvEnv   # 应用 + 写回 uv 环境变量
.\scripts\sync-env.ps1 -List        # 查看映射
#>
param(
  [switch]$Apply,
  [switch]$List,
  [switch]$SetUvEnv
)

$ErrorActionPreference = 'Stop'

# 仓库根目录(scripts 的上一级)
$repo = Split-Path -Parent $PSScriptRoot

# 实际生效位置(换机器后更新这里)
# 注意:PS7 profile 在自定义用户目录 D:\Users\...,不是 $env:USERPROFILE
$live = @{
  'powershell\profile.ps1'         = 'D:\Users\HiWin10\Documents\PowerShell\Microsoft.PowerShell_profile.ps1'
  'powershell\profile-ps5.1.ps1'   = "$env:USERPROFILE\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1"
  'git-bash\.bashrc'               = "$env:USERPROFILE\.bashrc"
  'git-bash\.bash_profile'         = "$env:USERPROFILE\.bash_profile"
  'git\.gitconfig'                 = "$env:USERPROFILE\.gitconfig"
  'windows-terminal\settings.json' = 'D:\Scoop\apps\windows-terminal\current\settings\settings.json'
  'vscode\settings.json'           = "$env:APPDATA\Code\User\settings.json"
  'npm\.npmrc'                     = "$env:USERPROFILE\.npmrc"
  'nvm\settings.txt'               = 'D:\Scoop\persist\nvm\settings.txt'
  'uv\uv.toml'                     = "$env:APPDATA\uv\uv.toml"  # 当前机器无此文件(用环境变量),pull 时自动跳过
}

# uv 环境变量(仅 -Apply -SetUvEnv 时写入)
$uvEnv = @{
  'UV_CACHE_DIR'          = 'D:\Scoop\persist\uv\cache'
  'UV_PYTHON_BIN_DIR'     = 'D:\Scoop\persist\uv\python\shims'
  'UV_PYTHON_INSTALL_DIR' = 'D:\Scoop\persist\uv\python\versions'
  'UV_TOOL_BIN_DIR'       = 'D:\Scoop\persist\uv\tools\shims'
  'UV_TOOL_DIR'           = 'D:\Scoop\persist\uv\tools\versions'
}

# 映射表
$map = $live.GetEnumerator() |
  ForEach-Object { [PSCustomObject]@{ Rel = $_.Key; Repo = Join-Path $repo $_.Key; Live = $_.Value } } |
  Sort-Object Rel

if ($List) {
  $map | ForEach-Object { '{0,-32}  {1}' -f $_.Rel, $_.Live }
  exit 0
}

# 执行同步
$done = 0
$skipped = 0
foreach ($item in $map) {
  if ($Apply) {
    # push:Repo -> Live
    if (-not (Test-Path $item.Repo)) { Write-Warning "仓库缺少 $($item.Rel),跳过"; $skipped++; continue }
    $dstDir = Split-Path -Parent $item.Live
    if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
    Copy-Item $item.Repo $item.Live -Force
    Write-Host "  [应用] $($item.Rel) -> $($item.Live)" -ForegroundColor Green
  } else {
    # pull:Live -> Repo
    if (-not (Test-Path $item.Live)) { Write-Warning "实际位置不存在 $($item.Live),跳过(pull 保留仓库现状)"; $skipped++; continue }
    $srcDir = Split-Path -Parent $item.Repo
    if (-not (Test-Path $srcDir)) { New-Item -ItemType Directory -Path $srcDir -Force | Out-Null }
    Copy-Item $item.Live $item.Repo -Force
    Write-Host "  [拉取] $($item.Live) -> $($item.Rel)" -ForegroundColor Cyan
  }
  $done++
}

if ($Apply -and $SetUvEnv) {
  Write-Host ''
  foreach ($k in $uvEnv.Keys) {
    [Environment]::SetEnvironmentVariable($k, $uvEnv[$k], 'User')
    Write-Host "  [环境变量] $k = $($uvEnv[$k])" -ForegroundColor Yellow
  }
}

Write-Host ''
$direction = if ($Apply) { 'EnvSpec -> 实际位置' } else { '实际位置 -> EnvSpec' }
Write-Host "完成:$done 项同步,$skipped 项跳过。方向:$direction"
if (-not $Apply) { Write-Host '提示:拉取后请 git commit 保存变更。' }
