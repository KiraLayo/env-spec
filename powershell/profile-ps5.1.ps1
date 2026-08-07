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
    # PSReadLine 2.3+ 仅支持 PowerShell 7.2+;Windows PowerShell 5.1 回退到 2.2.x,
    # 无兼容版本时跳过 PSReadLine 增强(避免 TypeInitializationException)
    if ($PSVersionTable.PSVersion.Major -lt 7 -and $psrlModule.Version -ge [System.Version]'2.3.0') {
        $psrlModule = Get-Module -ListAvailable PSReadLine |
            Where-Object { $_.Version -lt [System.Version]'2.3.0' } |
            Sort-Object Version -Descending | Select-Object -First 1
    }
    if ($null -ne $psrlModule) {
        Import-Module PSReadLine -RequiredVersion $psrlModule.Version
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
    # PSReadlineHistoryPrediction 依赖 PSReadLine 2.2+ 且需兼容版本;PS5.1 无兼容版时跳过该预测
    if ($PSVersionTable.PSVersion.Major -ge 7) {
        Set-PsFzfOption -PSReadlineHistoryPrediction -TabExpansion
    } else {
        Set-PsFzfOption -TabExpansion
    }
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
