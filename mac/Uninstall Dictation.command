#!/bin/bash
# Removes the legal word list and voice commands. Handy, its settings, its
# history and the speech models stay. Files removed here go to the Trash.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
quit_handy
for f in transcription legal-fixes.txt last_dictation.txt; do
  if [ -f "$DATA/hooks/$f" ]; then mv "$DATA/hooks/$f" "$HOME/.Trash/$f.$(stamp)"; fi
done
if [ -f "$STORE" ]; then settings - - remove; fi
echo "Done. Handy itself is still installed; drag it to the Trash to remove it."
read -r -p "Press Enter to close" || true
