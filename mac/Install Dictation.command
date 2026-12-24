#!/bin/bash
# One-step setup: Handy dictation (free, open source, works offline)
# + speech model + legal word list + voice commands.
# Speech is transcribed on this Mac.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
MINVER=0.10.3   # the first tested version that runs the fast speech model

echo "1/5 Installing Handy..."
HAVE=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' /Applications/Handy.app/Contents/Info.plist 2>/dev/null || echo 0)
if [ "$(printf '%s\n' "$MINVER" "$HAVE" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)" != "$MINVER" ]; then
  VER=$(curl -fsSI https://github.com/cjpais/Handy/releases/latest | awk -F/ 'tolower($1) ~ /^location/ {print $NF}' | tr -d '\r' | sed 's/^v//')
  ARCH=$([ "$(uname -m)" = arm64 ] && echo aarch64 || echo x64)
  DMG="$(mktemp -d)/Handy.dmg"
  curl -fL --progress-bar -o "$DMG" "https://github.com/cjpais/Handy/releases/download/v${VER}/Handy_${VER}_${ARCH}.dmg"
  MNT=$(hdiutil attach -nobrowse "$DMG" | awk -F'\t' '/\/Volumes\//{print $NF}' | tail -1)
  if [ -d /Applications/Handy.app ]; then
    echo "   Replacing Handy $HAVE with $VER. The old one goes to the Trash; your settings stay."
    quit_handy
    mv /Applications/Handy.app "$HOME/.Trash/Handy $HAVE $(stamp).app"
  fi
  cp -R "$MNT/Handy.app" /Applications/
  hdiutil detach "$MNT" -quiet || true
  rm -f "$DMG"
fi

echo "2/5 Getting the speech model..."
get_fast_model

echo "3/5 Setting up English..."
quit_handy
settings "$FAST_ID" en remove

echo "4/5 Adding legal words and voice commands..."
mkdir -p "$DATA/hooks"
for f in transcription legal-fixes.txt; do
  SRC="$(ours "$f")"
  DST="$DATA/hooks/$f"
  if [ -f "$DST" ] && ! cmp -s "$SRC" "$DST"; then cp "$DST" "$DST.backup-$(stamp)"; fi
  cp "$SRC" "$DST"
done
chmod +x "$DATA/hooks/transcription"

echo "5/5 Starting Handy..."
open "/Applications/Handy.app"
echo
echo "Done. Press Option+Space, speak, then press it again: the text types where your cursor is."
echo "Handy now asks for two permissions: allow Microphone and Accessibility."
echo "If words come out wrong, raise the microphone level in System Settings > Sound > Input."
echo "For Hindi, Bengali or Arabic, open \"Choose Language.command\"."
read -r -p "Press Enter to close" || true
