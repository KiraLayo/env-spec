# Windows Terminal 配置更新脚本
# 用法:右键 "以管理员身份运行" PowerShell 后执行本脚本
# 作用:把 D:\EnvSpec\windows-terminal\settings.json 应用到 scoop 版 Windows Terminal

$src = "D:\EnvSpec\windows-terminal\settings.json"
$dest = "D:\Scoop\apps\windows-terminal\current\settings\settings.json"

# 备份原配置(时间戳)
$backup = "$dest.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item $dest $backup -Force
Write-Host "✅ settings.json 已备份到: $backup" -ForegroundColor Green

# 覆盖新配置
Copy-Item $src $dest -Force
Write-Host "✅ settings.json 已更新(Catppuccin Mocha + 毛玻璃 + Git Bash 默认 + 分屏快捷键)" -ForegroundColor Green

Write-Host ""
Write-Host "重启 Windows Terminal 即可看到完整效果!" -ForegroundColor Cyan
