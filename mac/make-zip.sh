#!/bin/bash
# Builds the Mac download: make-zip.sh OUTPUT.zip
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
TMP="$(mktemp -d)"; DIR="$TMP/Indian Legal Dictation for Mac"
mkdir "$DIR"
cp mac/*.command mac/lib.sh mac/transcription legal-fixes.txt legal-words.txt LICENSE "$DIR/"
chmod +x "$DIR"/*.command "$DIR/transcription"
rm -f "$OUT"
(cd "$TMP" && zip -qrX "$OUT" .)
