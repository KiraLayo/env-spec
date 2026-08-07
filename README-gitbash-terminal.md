# Windows Terminal 添加 Git Bash 配置指南

## 方法一：一键脚本（推荐）

1. **以管理员身份打开 PowerShell**
   - 右键点击开始菜单 → "Windows PowerShell (管理员)" 或 "终端(管理员)"

2. **执行脚本**
   ```powershell
   D:\EnvSpec\scripts\apply-wt-config.ps1
   ```

3. **重启 Windows Terminal**，即可在标签页下拉中看到 "Git Bash"

## 方法二：手动编辑

1. 打开配置文件：
   ```
   D:\Scoop\apps\windows-terminal\current\settings\settings.json
   ```

2. 在 `profiles.list` 数组末尾（最后一个 `}` 之前）添加以下内容（注意末尾逗号）：

   ```json
   ,{
       "commandline": "D:\\Scoop\\apps\\git\\current\\bin\\bash.exe --login -i",
       "guid": "{03990a45-37a0-4fc8-a5f5-0ec12443dd25}",
       "hidden": false,
       "icon": "D:\\Scoop\\apps\\git\\current\\usr\\share\\git\\git.ico",
       "name": "Git Bash",
       "startingDirectory": "%USERPROFILE%"
   }
   ```

3. 保存文件，重启 Windows Terminal。

## 验证

打开 Windows Terminal 后，点击标签页右侧的 `▼` 下拉按钮，应该能看到 **Git Bash** 选项。
