# ============================================================================
# PowerShell Profile — Oh My Posh + PSReadLine 增强
# ============================================================================

# Oh My Posh 初始化（atomic 主题）
oh-my-posh init pwsh --config atomic | Invoke-Expression

# ============================================================================
# PSReadLine 增强
# ============================================================================
$psrlModule = Get-Module -ListAvailable PSReadLine | Sort-Object Version -Descending | Select-Object -First 1
if ($null -ne $psrlModule) {
    Import-Module PSReadLine
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab -Function Complete

    # PredictionSource: HistoryAndPlugin 需要 PowerShell 7.2+
    if ($psrlModule.Version -ge [System.Version]'2.1.0') {
        if ($PSVersionTable.PSVersion -ge [System.Version]'7.2') {
            Set-PSReadLineOption -PredictionSource HistoryAndPlugin
        } else {
            Set-PSReadLineOption -PredictionSource History
        }
    }

    # InlineView / AcceptSuggestion 需要 PSReadLine 2.2+
    if ($psrlModule.Version -ge [System.Version]'2.2.0') {
        Set-PSReadLineOption -PredictionViewStyle InlineView
        Set-PSReadLineKeyHandler -Key RightArrow -Function AcceptSuggestion
    }
}

# ============================================================================
# fzf 模糊搜索集成
# ============================================================================
$userModules = "$env:USERPROFILE\Documents\WindowsPowerShell\Modules"
if ($env:PSModulePath -notlike "*$userModules*") {
    $env:PSModulePath = "$userModules;$env:PSModulePath"
}
if (Get-Module -ListAvailable PSFzf) {
    Import-Module PSFzf
    Set-PsFzfOption -PSReadlineHistoryPrediction -TabExpansion
    Enable-PsFzfAliases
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
# Scoop search
# ============================================================================
. ([ScriptBlock]::Create((& scoop-search --hook | Out-String)))
