<#
.SYNOPSIS
新电脑环境搭建脚本 —— 自动完成基础与配置,应用/工具由你交互式多选安装。

.DESCRIPTION
自动执行(基础设施与配置类):
  1. 安装 git 与 scoop(含 main bucket 镜像、scoop_repo 换源)
  2. 设置 NVM_HOME / NVM_SYMLINK 用户环境变量
  3. 应用 EnvSpec 全部配置:sync-env.ps1 -Apply -SetUvEnv
  4. 验证关键命令

交互式多选安装(默认模式):
  - scoop 应用清单(scoop\apps.txt)
  - node 版本(nvm)
  - VS Code 扩展(vscode\extensions.txt)
  - npm 全局包(npm\global-packages.txt)
  每类列出编号清单(标注已装/未装),输入编号选择,如:1,3,5-7(a=全部,回车=跳过)

.PARAMETER NodeVersion
建议安装的 node 版本(默认 24.19.0)。

.PARAMETER ListOnly
只列举清单与安装命令,不交互、不安装。

.PARAMETER All
不交互,直接安装所有未安装项(可与 -SkipConfirm 搭配全自动)。

.PARAMETER SkipConfirm
跳过「应用配置」等 y/N 确认(与 -All 搭配实现全自动)。

.EXAMPLE
.\scripts\setup-new-machine.ps1                      # 交互式多选
.\scripts\setup-new-machine.ps1 -ListOnly            # 只列举
.\scripts\setup-new-machine.ps1 -All -SkipConfirm    # 全自动:装全部
#>
param(
  [string]$NodeVersion = '24.19.0',
  [switch]$ListOnly,
  [switch]$All,
  [switch]$SkipConfirm
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

function Test-Cmd([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Confirm-Step([string]$msg) {
  if ($SkipConfirm) { return $true }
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

# 交互式多选:列出全部项(标注已装/未装),返回用户选择的未装项
# 输入:编号多选(1,3,5-7) | a=全部安装 | l=列举安装命令 | 回车=跳过
function Read-Selection([string]$Title, [array]$ItemList, [array]$Installed, [string]$CommandTemplate) {
  Write-Host ''
  Write-Host "  $Title" -ForegroundColor Yellow
  $i = 0
  foreach ($item in $ItemList) {
    $i++
    $mark = if ($item -in $Installed) { '已装' } else { '未装' }
    Write-Host ('{0,3}) {1,-30} {2}' -f $i, $item, $mark)
  }
  $pending = @($ItemList | Where-Object { $_ -notin $Installed })
  if ($pending.Count -eq 0) { Write-Host '  全部已安装,无需选择' -ForegroundColor Green; return @() }
  if ($All) { return $pending }   # -All:直接全选,不交互
  Write-Host "  输入:编号多选(如 1,3,5-7) | a=全部安装 | l=列举命令 | 回车=跳过:" -NoNewline
  $raw = Read-Host
  if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
  if ($raw -match '^[aA](ll)?$') { return $pending }
  if ($raw -match '^[lL](ist)?$') {
    Write-Host '  安装命令:' -ForegroundColor DarkYellow
    foreach ($p in $pending) { Write-Host ("    " + ($CommandTemplate -f $p)) -ForegroundColor DarkYellow }
    return @()
  }
  $sel = New-Object System.Collections.Generic.List[string]
  foreach ($token in ($raw -split ',')) {
    $token = $token.Trim()
    if ($token -match '^(\d+)-(\d+)$') {
      for ($n = [int]$Matches[1]; $n -le [int]$Matches[2]; $n++) {
        if ($n -ge 1 -and $n -le $ItemList.Count) {
          $name = $ItemList[$n - 1]
          if (($name -in $pending) -and ($name -notin $sel)) { $sel.Add($name) }
        }
      }
    } elseif ($token -match '^\d+$') {
      $n = [int]$token
      if ($n -ge 1 -and $n -le $ItemList.Count) {
        $name = $ItemList[$n - 1]
        if (($name -in $pending) -and ($name -notin $sel)) { $sel.Add($name) }
      }
    }
  }
  $sel.ToArray()
}

# 刷新 PATH(新会话环境变量尚未生效)
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')

Write-Host '==================================================' -ForegroundColor Cyan
Write-Host '  EnvSpec 新电脑环境搭建(应用交互式多选安装)' -ForegroundColor Cyan
$mode = if ($ListOnly) { '模式:只列举' } elseif ($All) { '模式:全自动安装' } else { '模式:交互式选择' }
Write-Host "  $mode" -ForegroundColor Cyan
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

# ── 2. scoop 应用(交互式多选 / 列举 / 全装)────────────────────────────────
Write-Host ''; Write-Host '[2/7] scoop 应用' -ForegroundColor Yellow
$appsFile = Join-Path $repo 'scoop\apps.txt'
if (Test-Path $appsFile) {
  $installedApps = @(scoop list 2>$null | Select-Object -ExpandProperty Name)
  $apps = @(Get-Content $appsFile | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  $selApps = @()
  if ($ListOnly) {
    $i = 0; foreach ($app in $apps) { $i++
      $mark = if ($app -in $installedApps) { '已装' } else { '未装' }
      Write-Host ('{0,3}) {1,-26} {2}' -f $i, $app, $mark)
    }
    $missing = $apps | Where-Object { $_ -notin $installedApps }
    if ($missing) { Write-Host "  安装命令: scoop install $($missing -join ' ')" -ForegroundColor DarkYellow }
  } else {
    $selApps = Read-Selection 'scoop 应用(编号=a全部/l列举)' $apps $installedApps 'scoop install {0}'
    if ($selApps.Count -gt 0) {
      Write-Host "  开始安装:$($selApps -join ', ')" -ForegroundColor Cyan
      foreach ($a in $selApps) { scoop install $a }
    } else { Write-Host '  跳过' -ForegroundColor DarkGray }
  }
} else { Write-Host '  缺少 scoop\apps.txt' -ForegroundColor DarkYellow }

# ── 3. nvm 环境变量 + node(环境变量自动,node 交互)────────────────────────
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
  $have = nvm list 2>$null | Out-String
  Write-Host '  已安装 node 版本:'
  nvm list 2>$null | ForEach-Object { Write-Host "    $_" }
  if ($have -notmatch [regex]::Escape($NodeVersion)) {
    if ($ListOnly) {
      Write-Host "  安装命令: nvm install $NodeVersion && nvm use $NodeVersion" -ForegroundColor DarkYellow
    } elseif ($All -or (Confirm-Step "安装并激活 node $NodeVersion?")) {
      nvm install $NodeVersion
      nvm use $NodeVersion
      Write-Host "  已安装并激活 node $NodeVersion" -ForegroundColor Green
    }
  }
} else { Write-Host '  nvm 未安装(请先在步骤 2 选择 nvm)' -ForegroundColor DarkYellow }

# ── 4. 应用 EnvSpec 配置(自动)─────────────────────────────────────────────
Write-Host ''; Write-Host '[4/7] 应用 EnvSpec 配置' -ForegroundColor Yellow
if (Confirm-Step '应用全部配置文件 + uv 环境变量?') {
  & (Join-Path $PSScriptRoot 'sync-env.ps1') -Apply -SetUvEnv
} else { Write-Host '  跳过' -ForegroundColor DarkGray }

# ── 5. VS Code 扩展(交互式多选 / 列举 / 全装)─────────────────────────────
Write-Host ''; Write-Host '[5/7] VS Code 扩展' -ForegroundColor Yellow
if (Test-Cmd code) {
  $extFile = Join-Path $repo 'vscode\extensions.txt'
  if (Test-Path $extFile) {
    $exts = @(Get-Content $extFile | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $haveExts = @(code --list-extensions 2>$null)
    $selExts = @()
    if ($ListOnly) {
      $i = 0; foreach ($ext in $exts) { $i++
        $mark = if ($ext -in $haveExts) { '已装' } else { '未装' }
        Write-Host ('{0,3}) {1,-44} {2}' -f $i, $ext, $mark)
      }
      $missing = $exts | Where-Object { $_ -notin $haveExts }
      if ($missing) {
        Write-Host '  安装命令:' -ForegroundColor DarkYellow
        foreach ($e in $missing) { Write-Host "    code --install-extension $e" -ForegroundColor DarkYellow }
      }
    } else {
      $selExts = Read-Selection 'VS Code 扩展(编号=a全部/l列举)' $exts $haveExts 'code --install-extension {0}'
      if ($selExts.Count -gt 0) {
        Write-Host "  开始安装扩展..." -ForegroundColor Cyan
        foreach ($e in $selExts) { code --install-extension $e }
      } else { Write-Host '  跳过' -ForegroundColor DarkGray }
    }
  }
} else {
  Write-Host '  未检测到 code 命令,请先安装 VS Code:' -ForegroundColor DarkYellow
  Write-Host '    winget install Microsoft.VisualStudioCode' -ForegroundColor DarkYellow
}

# ── 6. npm 全局包 + uv 工具(交互式多选 / 列举 / 全装)──────────────────────
Write-Host ''; Write-Host '[6/7] npm 全局包 / uv 工具' -ForegroundColor Yellow
if (Test-Cmd npm) {
  $gpFile = Join-Path $repo 'npm\global-packages.txt'
  if (Test-Path $gpFile) {
    $pkgs = @(Get-Content $gpFile | ForEach-Object {
        if ($_ -match '^\s*[+`|\\-]+\s*([@A-Za-z0-9][^\s@]*)(?:@[\d.]+)?') { $Matches[1] }
      } | Where-Object { $_ -and $_ -ne 'npm' })
    if ($pkgs.Count -gt 0) {
      $havePkgs = @(npm ls -g --depth=0 2>$null | ForEach-Object {
          if ($_ -match '^\s*[+`|\\-]+\s*([@A-Za-z0-9][^\s@]*)(?:@[\d.]+)?') { $Matches[1] }
        } | Where-Object { $_ -and $_ -ne 'npm' })
      $selPkgs = @()
      if ($ListOnly) {
        Write-Host '  npm 全局包:' -ForegroundColor DarkYellow
        foreach ($p in $pkgs) { Write-Host "    $p" -ForegroundColor DarkYellow }
        Write-Host "  安装命令: npm install -g $($pkgs -join ' ')" -ForegroundColor DarkYellow
      } else {
        $selPkgs = Read-Selection 'npm 全局包(编号=a全部/l列举)' $pkgs $havePkgs 'npm install -g {0}'
        if ($selPkgs.Count -gt 0) {
          foreach ($p in $selPkgs) { npm install -g $p }
        } else { Write-Host '  跳过' -ForegroundColor DarkGray }
      }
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
    Write-Host '  安装命令: uv tool install <name>' -ForegroundColor DarkYellow
  } else {
    Write-Host '    (无)' -ForegroundColor DarkGray
  }
} else { Write-Host '  uv 未安装(请先在步骤 2 选择 uv)' -ForegroundColor DarkYellow }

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
