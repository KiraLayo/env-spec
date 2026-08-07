# Windows Terminal 配置更新脚本
Write-Host "===== Windows Terminal 美化配置 =====" -ForegroundColor Cyan

# 1. 替换 settings.json
$srcSettings = "D:\EnvSpec\settings.json"
$destSettings = "D:\Scoop\apps\windows-terminal\current\settings\settings.json"
$backup = "$destSettings.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item $destSettings $backup -Force
Write-Host "✅ settings.json 已备份到: $backup" -ForegroundColor Green
Copy-Item $srcSettings $destSettings -Force
Write-Host "✅ settings.json 已更新（毛玻璃 + Tokyo Night + 标签颜色 + 分屏快捷键）" -ForegroundColor Green

Write-Host ""
Write-Host "重启 Windows Terminal 即可看到完整效果！" -ForegroundColor Cyan