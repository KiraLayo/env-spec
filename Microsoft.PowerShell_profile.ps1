# ============================================================================
# PowerShell Profile — Oh My Posh + PSReadLine 增强
# ============================================================================

# Oh My Posh 初始化（atomic 主题）
oh-my-posh init pwsh --config atomic | Invoke-Expression

# ============================================================================
# PSReadLine 增强
# ============================================================================
$psrlModule = Get-Module -ListAvailable PSReadLine | Select-Object -First 1
if ($null -ne $psrlModule) {
    Import-Module PSReadLine
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab -Function Complete

    if ($psrlModule.Version -ge [System.Version]'2.1.0') {
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin
    }

    if ($psrlModule.Version -ge [System.Version]'2.2.0') {
        Set-PSReadLineOption -PredictionViewStyle InlineView
        Set-PSReadLineKeyHandler -Key RightArrow -Function AcceptSuggestion
    }
}

# ============================================================================
# 别名
# ============================================================================
Set-Alias -Name ll -Value Get-ChildItem
Set-Alias -Name gst -Value 'git status'
Set-Alias -Name gco -Value 'git checkout'
Set-Alias -Name gaa -Value 'git add -A'
Set-Alias -Name gcomm -Value 'git commit -m'

# ============================================================================
# Chocolatey 补全
# ============================================================================
$ChocolateyProfile = "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1"
if (Test-Path $ChocolateyProfile) {
    Import-Module "$ChocolateyProfile"
}