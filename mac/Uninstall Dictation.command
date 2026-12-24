#!/bin/bash
# Removes the legal word list and voice commands. Handy, its settings, its
# history and the speech model stay. Files removed here are moved to the Trash.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/Library/Application Support/com.pais.handy"
STORE="$DATA/settings_store.json"
osascript -e 'quit app "Handy"' 2>/dev/null || true
sleep 1
for f in transcription legal-fixes.txt last_dictation.txt; do
  if [ -f "$DATA/hooks/$f" ]; then mv "$DATA/hooks/$f" "$HOME/.Trash/$f.$(date +%Y%m%d-%H%M%S)"; fi
done
if [ -f "$STORE" ]; then
  cp "$STORE" "$STORE.backup-$(date +%Y%m%d-%H%M%S)"
  osascript -l JavaScript - "$STORE" "$HERE/../legal-words.txt" <<'JS'
function run(argv) {
  ObjC.import('Foundation');
  const read = p => ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(p, $.NSUTF8StringEncoding, null));
  const j = JSON.parse(read(argv[0]));
  const ours = new Set(read(argv[1]).split('\n').map(w => w.trim()));
  j.settings.custom_words = (j.settings.custom_words || []).filter(w => !ours.has(w));
  $(JSON.stringify(j, null, 2)).writeToFileAtomicallyEncodingError(argv[0], true, $.NSUTF8StringEncoding, null);
}
JS
fi
echo "Done. Handy itself is still installed; drag it to the Trash to remove it."
read -r -p "Press Enter to close" || true
