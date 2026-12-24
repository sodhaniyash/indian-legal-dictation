# One-step setup: Handy dictation (free, open source, works offline)
# + Whisper Turbo model + legal word list. Speech is transcribed on this PC.
$ErrorActionPreference = 'Stop'
$here   = Split-Path -Parent $MyInvocation.MyCommand.Path
$data   = Join-Path $env:APPDATA 'com.pais.handy'
$models = Join-Path $data 'models'
$model  = Join-Path $models 'ggml-large-v3-turbo.bin'
$sha    = '1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69'

Write-Host "1/4 Installing Handy..." -ForegroundColor Cyan
function Find-Handy { Get-ChildItem "$env:LOCALAPPDATA\Programs", "$env:LOCALAPPDATA", "$env:ProgramFiles" -Filter 'handy.exe' -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
if (-not (Find-Handy)) {
    winget install --id cjpais.Handy -e --silent --accept-source-agreements --accept-package-agreements
    if (-not (Find-Handy)) { throw "Handy did not install. Check the internet connection and run this setup again." }
}

Write-Host "2/4 Downloading the speech model (1.6 GB, one time)..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $models | Out-Null
$ok = (Test-Path $model) -and ((Get-FileHash $model -Algorithm SHA256).Hash.ToLower() -eq $sha)
if (-not $ok) {
    Start-BitsTransfer -Source 'https://blob.handy.computer/ggml-large-v3-turbo.bin' -Destination $model
    if ((Get-FileHash $model -Algorithm SHA256).Hash.ToLower() -ne $sha) { throw "Model download is corrupt. Run this setup again." }
}

Write-Host "3/4 Adding legal words and settings..." -ForegroundColor Cyan
Get-Process handy -ErrorAction SilentlyContinue | Stop-Process -Force
$store = Join-Path $data 'settings_store.json'
$words = Get-Content (Join-Path $here '..\legal-words.txt') -Encoding UTF8 | Where-Object { $_.Trim() -ne '' } | ForEach-Object { $_.Trim() }
$existing = Test-Path $store
if ($existing) {
    Copy-Item $store "$store.backup-$(Get-Date -Format yyyyMMdd-HHmmss)"
    $json = Get-Content $store -Raw -Encoding UTF8 | ConvertFrom-Json
} else { $json = [pscustomobject]@{ settings = [pscustomobject]@{} } }
if (-not $json.settings) { $json | Add-Member settings ([pscustomobject]@{}) -Force }
$s = $json.settings
$old = @(); if ($s.custom_words) { $old = @($s.custom_words) }
$merged = @($old + $words | Select-Object -Unique)
$s | Add-Member custom_words $merged -Force
$s | Add-Member selected_model 'turbo' -Force
$s | Add-Member append_trailing_space $true -Force
if (-not $existing) { $s | Add-Member autostart_enabled $true -Force }  # respect an existing choice
# Windows PowerShell's "-Encoding UTF8" adds a byte-order mark that breaks JSON parsers.
[IO.File]::WriteAllText($store, ($json | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))

Write-Host "4/4 Starting Handy..." -ForegroundColor Cyan
$exe = Find-Handy
if ($exe) { Start-Process $exe } else { Write-Host "Open Handy from the Start menu." }
Write-Host ""
Write-Host "Done. Hold Ctrl+Space, speak, let go: the text types where your cursor is." -ForegroundColor Green
Write-Host "Allow the microphone when Windows asks."
Read-Host "Press Enter to close"
