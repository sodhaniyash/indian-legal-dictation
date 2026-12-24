#!/bin/bash
# One-step setup: Handy dictation (free, open source, works offline)
# + Whisper Turbo model + legal word list + voice commands.
# Speech is transcribed on this Mac.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/Library/Application Support/com.pais.handy"
MODEL="$DATA/models/ggml-large-v3-turbo.bin"
SHA=1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69

echo "1/5 Installing Handy..."
if [ ! -d /Applications/Handy.app ]; then
  VER=$(curl -fsSI https://github.com/cjpais/Handy/releases/latest | awk -F/ 'tolower($1) ~ /^location/ {print $NF}' | tr -d '\r' | sed 's/^v//')
  ARCH=$([ "$(uname -m)" = arm64 ] && echo aarch64 || echo x64)
  DMG="/tmp/Handy_${VER}_${ARCH}.dmg"
  curl -fL --progress-bar -o "$DMG" "https://github.com/cjpais/Handy/releases/download/v${VER}/Handy_${VER}_${ARCH}.dmg"
  MNT=$(hdiutil attach -nobrowse "$DMG" | awk -F'\t' '/\/Volumes\//{print $NF}' | tail -1)
  cp -R "$MNT/Handy.app" /Applications/
  hdiutil detach "$MNT" -quiet || true
  rm -f "$DMG"
fi
# The voice commands need Handy 0.10.0 or newer. Never replace an app silently.
HAVE=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' /Applications/Handy.app/Contents/Info.plist 2>/dev/null || echo 0)
if [ "$(printf '%s\n' 0.10.0 "$HAVE" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)" != 0.10.0 ]; then
  echo "   Your Handy is version $HAVE. Update it to 0.10.0 or newer from inside Handy, or voice commands will not work."
fi

echo "2/5 Downloading the speech model (1.6 GB, one time)..."
mkdir -p "$DATA/models"
if [ ! -f "$MODEL" ] || [ "$(shasum -a 256 "$MODEL" | cut -d' ' -f1)" != "$SHA" ]; then
  curl -fL --progress-bar -o "$MODEL" https://blob.handy.computer/ggml-large-v3-turbo.bin
  [ "$(shasum -a 256 "$MODEL" | cut -d' ' -f1)" = "$SHA" ] || { echo "Model download is corrupt. Run this setup again."; exit 1; }
fi

echo "3/5 Adding legal words and settings..."
osascript -e 'quit app "Handy"' 2>/dev/null || true
sleep 1
STORE="$DATA/settings_store.json"
[ -f "$STORE" ] && cp "$STORE" "$STORE.backup-$(date +%Y%m%d-%H%M%S)"
osascript -l JavaScript - "$STORE" "$HERE/../legal-words.txt" <<'JS'
function run(argv) {
  ObjC.import('Foundation');
  const read = p => { const s = $.NSString.stringWithContentsOfFileEncodingError(p, $.NSUTF8StringEncoding, null); return s.isNil() ? null : ObjC.unwrap(s); };
  const store = argv[0], words = (read(argv[1]) || '').split('\n').map(w => w.trim()).filter(Boolean);
  let j = {}; const raw = read(store); if (raw) { j = JSON.parse(raw); }  // unreadable settings: stop, do not overwrite
  j.settings = j.settings || {};
  const s = j.settings;
  s.custom_words = Array.from(new Set([...(s.custom_words || []), ...words]));
  s.selected_model = 'turbo';
  s.append_trailing_space = true;
  if (!raw) s.autostart_enabled = true;  // new installs only: respect an existing choice
  $(JSON.stringify(j, null, 2)).writeToFileAtomicallyEncodingError(store, true, $.NSUTF8StringEncoding, null);
}
JS

echo "4/5 Adding voice commands (new paragraph, scratch that, correct X to Y)..."
mkdir -p "$DATA/hooks"
install_file() { # keep a copy of anything we are about to change
  if [ -f "$2" ] && ! cmp -s "$1" "$2"; then cp "$2" "$2.backup-$(date +%Y%m%d-%H%M%S)"; fi
  cp "$1" "$2"
}
install_file "$HERE/transcription" "$DATA/hooks/transcription"
install_file "$HERE/../legal-fixes.txt" "$DATA/hooks/legal-fixes.txt"
chmod +x "$DATA/hooks/transcription"

echo "5/5 Starting Handy..."
open -a Handy
echo
echo "Done. Hold Option+Space, speak, let go: the text types where your cursor is."
echo "When the Mac asks, allow Microphone and Accessibility for Handy."
read -r -p "Press Enter to close" || true
