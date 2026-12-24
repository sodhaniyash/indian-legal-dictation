# Switches Handy between languages, with the speech model that suits each one.
param([string]$Choice)
. (Join-Path $PSScriptRoot 'lib.ps1')
if (-not $Choice) {
    Write-Host 'Which language will you speak?'
    Write-Host '  1  English'
    Write-Host '  2  Hindi, or Hindi mixed with English'
    Write-Host '  3  Bengali'
    Write-Host '  4  Arabic'
    $Choice = Read-Host 'Type a number and press Enter'
}
switch ($Choice) {
    '1' { Get-MainModel;    Stop-Handy; Set-Dictation $mainId 'en' $true }
    '2' { Get-MainModel;    Stop-Handy; Set-Dictation $mainId 'hi' $false }
    '3' { Get-BengaliModel; Stop-Handy; Set-Dictation $bnId   'bn' $false }
    '4' { Get-MainModel;    Stop-Handy; Set-Dictation $mainId 'ar' $false }
    default { throw 'Please type a number from 1 to 4.' }
}
Start-Handy
Write-Host 'Done. Hold Ctrl+Space and speak.' -ForegroundColor Green
