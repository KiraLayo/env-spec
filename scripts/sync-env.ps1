<#
.SYNOPSIS
EnvSpec 配置同步脚本 —— 在「实际生效位置」与「EnvSpec 仓库」之间同步开发运维工具配置。

.DESCRIPTION
支持自动检测:用户名、盘符、scoop 根目录、Documents 重定向、PS7/PS5.1 profile 路径
均自动解析,换机器/换用户无需手动改路径。

.DESCRIPTION
覆盖配置文件:
  - PowerShell 7 / 5.1 profile
  - git-bash (.bashrc / .bash_profile)
  - git (.gitconfig)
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

.PARAMETER Detect
显示自动检测到的全部实际路径及存在状态,不执行任何复制。

.PARAMETER Commit
仅 pull 方向有效:拉取完成后自动 git add -A + commit(无变更则跳过)。

.PARAMETER SetUvEnv
仅在 -Apply 时有效:顺带把 uv 的 UV_* 环境变量写入用户环境变量。

.EXAMPLE
.\scripts\sync-env.ps1                     # 拉取:实际配置 -> EnvSpec
.\scripts\sync-env.ps1 -Commit             # 拉取并自动提交 git
.\scripts\sync-env.ps1 -Apply              # 应用:EnvSpec -> 实际位置
.\scripts\sync-env.ps1 -Apply -SetUvEnv    # 应用 + 写回 uv 环境变量
.\scripts\sync-env.ps1 -List / -Detect     # 查看映射 / 检测结果
#>
param(
  [switch]$Apply,
  [switch]$List,
  [switch]$Detect,
  [switch]$Commit,
  [switch]$SetUvEnv
)

$ErrorActionPreference = 'Stop'

# 仓库根目录(scripts 的上一级)
$repo = Split-Path -Parent $PSScriptRoot

# ── 自动检测 ────────────────────────────────────────────────────────────────
function Get-ScoopRoot {
  $s = [Environment]::GetEnvironmentVariable('SCOOP', 'User')
  if (-not $s) { $s = [Environment]::GetEnvironmentVariable('SCOOP', 'Machine') }
  if (-not $s) { $s = Join-Path $env:USERPROFILE 'scoop' }
  $s
}

# 用 shell 自身探测 profile 路径(自动跟随 Documents 重定向)
function Get-ShellProfile([string]$Exe, [string]$Fallback) {
  try {
    $p = & $Exe -NoProfile -Command '$PROFILE.CurrentUserCurrentHost' 2>$null
    if ($LASTEXITCODE -eq 0 -and $p) {
      $p = ($p | Select-Object -Last 1).Trim()
      if ($p) { return $p }
    }
  } catch { }
  $Fallback
}

$scoopRoot = Get-ScoopRoot
$ps7Profile  = Get-ShellProfile 'pwsh'        (Join-Path $env:USERPROFILE 'Documents\PowerShell\Microsoft.PowerShell_profile.ps1')
$ps51Profile = Get-ShellProfile 'powershell'  (Join-Path $env:USERPROFILE 'Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1')

# Windows Terminal:scoop 版优先,不存在则探测商店版
$wtScoop = Join-Path $scoopRoot 'apps\windows-terminal\current\settings\settings.json'
$wtStore = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$wtSettings = $wtScoop
if (-not (Test-Path $wtScoop) -and (Test-Path $wtStore)) { $wtSettings = $wtStore }

# ── 映射表(全部自动检测,无需手工维护) ─────────────────────────────────────
$live = @{
  'powershell\profile.ps1'         = $ps7Profile
  'powershell\profile-ps5.1.ps1'   = $ps51Profile
  'git-bash\.bashrc'               = Join-Path $env:USERPROFILE '.bashrc'
  'git-bash\.bash_profile'         = Join-Path $env:USERPROFILE '.bash_profile'
  'git\.gitconfig'                 = Join-Path $env:USERPROFILE '.gitconfig'
  'windows-terminal\settings.json' = $wtSettings
  'vscode\settings.json'           = Join-Path $env:APPDATA 'Code\User\settings.json'
  'npm\.npmrc'                     = Join-Path $env:USERPROFILE '.npmrc'
  'nvm\settings.txt'               = Join-Path $scoopRoot 'persist\nvm\settings.txt'
  'uv\uv.toml'                     = Join-Path $env:APPDATA 'uv\uv.toml'
}

# uv 环境变量(仅 -Apply -SetUvEnv 时写入)
$uvEnv = @{
  'UV_CACHE_DIR'          = Join-Path $scoopRoot 'persist\uv\cache'
  'UV_PYTHON_BIN_DIR'     = Join-Path $scoopRoot 'persist\uv\python\shims'
  'UV_PYTHON_INSTALL_DIR' = Join-Path $scoopRoot 'persist\uv\python\versions'
  'UV_TOOL_BIN_DIR'       = Join-Path $scoopRoot 'persist\uv\tools\shims'
  'UV_TOOL_DIR'           = Join-Path $scoopRoot 'persist\uv\tools\versions'
}

$map = $live.GetEnumerator() |
  ForEach-Object { [PSCustomObject]@{ Rel = $_.Key; Repo = Join-Path $repo $_.Key; Live = $_.Value } } |
  Sort-Object Rel

# ── 展示模式 ────────────────────────────────────────────────────────────────
if ($Detect) {
  Write-Host "scoop 根目录  : $scoopRoot"
  Write-Host "用户主目录    : $env:USERPROFILE"
  Write-Host ''
  $map | ForEach-Object {
    $mark = if (Test-Path $_.Live) { '[存在]' } else { '[不存在]' }
    '{0,-32} {1,-18} {2}' -f $_.Rel, $mark, $_.Live
  }
  exit 0
}

if ($List) {
  $map | ForEach-Object { '{0,-32}  {1}' -f $_.Rel, $_.Live }
  exit 0
}

# ── 执行同步 ────────────────────────────────────────────────────────────────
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

# ── 自动提交(pull + -Commit)───────────────────────────────────────────────
if ($Commit -and -not $Apply) {
  $st = & git -C $repo status --short 2>$null
  if ($st) {
    & git -C $repo add -A
    $msg = "sync: update configs ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
    & git -C $repo -c core.autocrlf=false commit -m $msg | Out-Null
    Write-Host "已自动提交:$msg" -ForegroundColor Green
  } else {
    Write-Host '无配置变更,跳过提交。' -ForegroundColor DarkYellow
  }
} elseif (-not $Apply) {
  Write-Host '提示:拉取后请 git commit 保存变更(或使用 -Commit 自动提交)。'
}
