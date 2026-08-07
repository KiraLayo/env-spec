# 备份并替换 VS Code 用户设置
$source = "D:\EnvSpec\vscode-settings.json"
$dest = "$env:APPDATA\Code\User\settings.json"
$backup = "$dest.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

Copy-Item $dest $backup -Force
Copy-Item $source $dest -Force

Write-Host "✅ 已备份原配置到: $backup"
Write-Host "✅ 已应用新配置，重启 VS Code 后生效"
Write-Host ""
Write-Host "新增的终端设置："
Write-Host "  - 默认 Shell: Git Bash"
Write-Host "  - 字体: JetBrainsMono NFM (13px)"
Write-Host "  - 光标: 竖条 (bar)"
Write-Host "  - 行高: 1.2"
