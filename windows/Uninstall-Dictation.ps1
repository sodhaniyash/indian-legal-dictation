# Removes the legal word list. Handy, its settings and the speech models stay.
. (Join-Path $PSScriptRoot 'lib.ps1')
Stop-Handy
if (Test-Path $store) { Set-Dictation '' '' $false }
Write-Host 'Done. To remove Handy itself, use Windows Settings, Apps.'
Read-Host 'Press Enter to close'
