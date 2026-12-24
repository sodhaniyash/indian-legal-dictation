# Shared by the setup scripts in this folder. Not meant to be run on its own.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'Continue'
$data   = Join-Path $env:APPDATA 'com.pais.handy'
$models = Join-Path $data 'models'
$store  = Join-Path $data 'settings_store.json'
$hf     = 'https://huggingface.co'

$mainId   = 'Qwen3-ASR-1.7B'
$mainFile = 'Qwen3-ASR-1.7B-Q8_0.gguf'
$mainUrl  = "$hf/handy-computer/Qwen3-ASR-1.7B-gguf/resolve/92282af1610a2db19d66f2bef1e260f5deca782d/$mainFile"
$mainSha  = '9a0d81792dfea2d5f278b8a63deb3ea6e02139ce42c2301f32ea19c4f77526b7'

$bnId         = 'bengali-whisper-medium-handy'
$bnUrl        = "$hf/omnixima/bengaliai-whisper-medium-gguf/resolve/a14de0c3232eafdbea1180b49aff0de7e63c1d0c/bengali-whisper-medium-Q8_0.gguf"
$bnSha        = '7b84d080495a6f8821ec284867844b5292afd12eee4e4113a9dc63e877e35918'
$bnShaPatched = '1412906e29f23bd490dbeefe0e3e2030ceb02f9260b132a1f426b1cf5c49253a'

function Get-Sha($path) { (Get-FileHash $path -Algorithm SHA256).Hash.ToLower() }

function Find-Handy {
    Get-ChildItem "$env:LOCALAPPDATA\Programs", "$env:LOCALAPPDATA", "$env:ProgramFiles" -Filter 'handy.exe' -Recurse -Depth 2 -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}

# Download, check, and only then put the file in place.
function Get-Checked($url, $sha, $dest) {
    Start-BitsTransfer -Source $url -Destination "$dest.partial"
    if ((Get-Sha "$dest.partial") -ne $sha) { Remove-Item "$dest.partial"; throw 'The download is corrupt. Run this again.' }
    Move-Item "$dest.partial" $dest
}

function Get-MainModel {
    New-Item -ItemType Directory -Force -Path $models | Out-Null
    $cached = Join-Path $env:USERPROFILE ".cache\huggingface\hub\models--handy-computer--Qwen3-ASR-1.7B-gguf\snapshots\*\$mainFile"
    if ((Test-Path (Join-Path $models $mainFile)) -or (Test-Path $cached)) { return }
    Write-Host '   Downloading the speech model (2.2 GB, one time)...'
    Get-Checked $mainUrl $mainSha (Join-Path $models $mainFile)
}

function Get-BengaliModel {
    New-Item -ItemType Directory -Force -Path $models | Out-Null
    $file = Join-Path $models "$bnId.gguf"
    if (Test-Path $file) { return }
    Write-Host '   Downloading the Bengali model (830 MB, one time)...'
    $tmp = "$file.original"
    Get-Checked $bnUrl $bnSha $tmp
    # Handy asks every Whisper model for timestamps. This one was trained
    # without them, and drops the first word when asked. Changing one byte of
    # its header (the "no timestamps" token number, 50363 to 50362) avoids that.
    $s = [IO.File]::Open($tmp, 'Open', 'ReadWrite')
    try { [void]$s.Seek(3002, 'Begin'); $s.WriteByte(0xBA) } finally { $s.Close() }
    if ((Get-Sha $tmp) -ne $bnShaPatched) { Remove-Item $tmp; throw 'Could not prepare the Bengali model.' }
    Move-Item $tmp $file
}

function Stop-Handy { Get-Process handy -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1 }

function Start-Handy {
    $exe = Find-Handy
    if ($exe) { Start-Process $exe } else { Write-Host 'Open Handy from the Start menu.' }
}

# Choose the model and language, and add or remove this project's legal words.
# Every other setting is kept. An empty model leaves model and language alone.
function Set-Dictation($model, $language, [bool]$addWords) {
    $ours = @(Get-Content (Join-Path $PSScriptRoot '..\legal-words.txt') -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $existing = Test-Path $store
    if ($existing) {
        Copy-Item $store "$store.backup-$(Get-Date -Format yyyyMMdd-HHmmss)"
        $json = Get-Content $store -Raw -Encoding UTF8 | ConvertFrom-Json
    } else { $json = [pscustomobject]@{} }
    if (-not $json.settings) { $json | Add-Member settings ([pscustomobject]@{}) -Force }
    $s = $json.settings
    $theirs = @(@($s.custom_words) | Where-Object { $_ -and ($ours -cnotcontains $_) })
    if ($addWords) { $words = @($theirs + $ours) } else { $words = $theirs }
    $s | Add-Member custom_words $words -Force
    if ($model) {
        $s | Add-Member selected_model $model -Force
        $s | Add-Member selected_language $language -Force
        $s | Add-Member append_trailing_space $true -Force
    }
    if (-not $existing) { $s | Add-Member autostart_enabled $true -Force }  # respect an existing choice
    # Windows PowerShell's "-Encoding UTF8" adds a byte-order mark that breaks JSON parsers.
    [IO.File]::WriteAllText($store, ($json | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
}
