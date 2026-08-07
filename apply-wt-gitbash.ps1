# Windows Terminal 添加 Git Bash 配置文件
# 使用方法：在 PowerShell 中右键 "以管理员身份运行"，然后执行此脚本

$source = "D:\EnvSpec\settings.json"
$dest = "D:\Scoop\apps\windows-terminal\current\settings\settings.json"

# 备份原配置
$backup = "$dest.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item $dest $backup -Force
Write-Host "✅ 已备份原配置到: $backup"

# 覆盖新配置
Copy-Item $source $dest -Force
Write-Host "✅ 已将新配置写入: $dest"
Write-Host ""
Write-Host "请关闭并重新打开 Windows Terminal，即可看到 Git Bash 选项。"
