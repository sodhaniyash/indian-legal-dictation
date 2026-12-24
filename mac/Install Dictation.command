#!/bin/bash
# One-step setup: Handy dictation (free, open source, works offline)
# + speech model + legal word list + voice commands.
# Speech is transcribed on this Mac.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
MINVER=0.10.1

echo "1/5 Installing Handy..."
if [ ! -d /Applications/Handy.app ]; then
  VER=$(curl -fsSI https://github.com/cjpais/Handy/releases/latest | awk -F/ 'tolower($1) ~ /^location/ {print $NF}' | tr -d '\r' | sed 's/^v//')
  ARCH=$([ "$(uname -m)" = arm64 ] && echo aarch64 || echo x64)
  DMG="$(mktemp -d)/Handy.dmg"
  curl -fL --progress-bar -o "$DMG" "https://github.com/cjpais/Handy/releases/download/v${VER}/Handy_${VER}_${ARCH}.dmg"
  MNT=$(hdiutil attach -nobrowse "$DMG" | awk -F'\t' '/\/Volumes\//{print $NF}' | tail -1)
  cp -R "$MNT/Handy.app" /Applications/
  hdiutil detach "$MNT" -quiet || true
  rm -f "$DMG"
fi
# The voice commands need MINVER or newer. Never replace an app silently.
HAVE=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' /Applications/Handy.app/Contents/Info.plist 2>/dev/null || echo 0)
if [ "$(printf '%s\n' "$MINVER" "$HAVE" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)" != "$MINVER" ]; then
  echo "   Your Handy is version $HAVE. Update it from inside Handy, or the voice commands and speech model will not work."
fi

echo "2/5 Getting the speech model..."
get_main_model

echo "3/5 Adding legal words and settings..."
quit_handy
settings "$MAIN_ID" en add

echo "4/5 Adding voice commands (new paragraph, scratch that, correct X to Y)..."
mkdir -p "$DATA/hooks"
for f in transcription legal-fixes.txt; do
  SRC="$HERE/$f"; [ -f "$SRC" ] || SRC="$HERE/../$f"
  DST="$DATA/hooks/$f"
  if [ -f "$DST" ] && ! cmp -s "$SRC" "$DST"; then cp "$DST" "$DST.backup-$(stamp)"; fi
  cp "$SRC" "$DST"
done
chmod +x "$DATA/hooks/transcription"

echo "5/5 Starting Handy..."
open "/Applications/Handy.app"
echo
echo "Done. Hold Option+Space, speak, let go: the text types where your cursor is."
echo "When the Mac asks, allow Microphone and Accessibility for Handy."
echo "For Hindi, Bengali or Arabic, open \"Choose Language.command\"."
read -r -p "Press Enter to close" || true
