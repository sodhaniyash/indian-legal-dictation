# One-step setup: Handy dictation (free, open source, works offline)
# + speech model + legal word list. Speech is transcribed on this PC.
. (Join-Path $PSScriptRoot 'lib.ps1')

Write-Host '1/4 Installing Handy...' -ForegroundColor Cyan
if (-not (Find-Handy)) {
    winget install --id cjpais.Handy -e --silent --accept-source-agreements --accept-package-agreements
    if (-not (Find-Handy)) { throw 'Handy did not install. Check the internet connection and run this setup again.' }
}

Write-Host '2/4 Getting the speech model...' -ForegroundColor Cyan
Get-MainModel

Write-Host '3/4 Adding legal words and settings...' -ForegroundColor Cyan
Stop-Handy
Set-Dictation $mainId 'en' $true

Write-Host '4/4 Starting Handy...' -ForegroundColor Cyan
Start-Handy
Write-Host ''
Write-Host 'Done. Hold Ctrl+Space, speak, let go: the text types where your cursor is.' -ForegroundColor Green
Write-Host 'Allow the microphone when Windows asks.'
Write-Host 'For Hindi, Bengali or Arabic, open "Choose Language.bat".'
Read-Host 'Press Enter to close'
