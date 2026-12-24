# Shared by the setup scripts in this folder. Not meant to be run on its own.
# shellcheck disable=SC2034
# shellcheck shell=bash
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA="$HOME/Library/Application Support/com.pais.handy"
STORE="$DATA/settings_store.json"
HF=https://huggingface.co

MAIN_ID=Qwen3-ASR-1.7B
MAIN_FILE=Qwen3-ASR-1.7B-Q8_0.gguf
MAIN_URL="$HF/handy-computer/Qwen3-ASR-1.7B-gguf/resolve/92282af1610a2db19d66f2bef1e260f5deca782d/$MAIN_FILE"
MAIN_SHA=9a0d81792dfea2d5f278b8a63deb3ea6e02139ce42c2301f32ea19c4f77526b7

BN_ID=bengali-whisper-medium-handy
BN_FILE=$BN_ID.gguf
BN_URL="$HF/omnixima/bengaliai-whisper-medium-gguf/resolve/a14de0c3232eafdbea1180b49aff0de7e63c1d0c/bengali-whisper-medium-Q8_0.gguf"
BN_SHA=7b84d080495a6f8821ec284867844b5292afd12eee4e4113a9dc63e877e35918
BN_SHA_PATCHED=1412906e29f23bd490dbeefe0e3e2030ceb02f9260b132a1f426b1cf5c49253a

sha() { shasum -a 256 "$1" | cut -d' ' -f1; }

stamp() { date +%Y%m%d-%H%M%S; }

# fetch URL SHA DEST: download, check, and only then put the file in place.
fetch() {
  curl -fL --retry 3 --progress-bar -o "$3.partial" "$1"
  [ "$(sha "$3.partial")" = "$2" ] || { rm -f "$3.partial"; echo "The download is corrupt. Run this again."; exit 1; }
  mv "$3.partial" "$3"
}

get_main_model() {
  mkdir -p "$DATA/models"
  if [ -f "$DATA/models/$MAIN_FILE" ] || ls "$HOME"/.cache/huggingface/hub/models--handy-computer--Qwen3-ASR-1.7B-gguf/snapshots/*/"$MAIN_FILE" >/dev/null 2>&1; then return; fi
  echo "   Downloading the speech model (2.2 GB, one time)..."
  fetch "$MAIN_URL" "$MAIN_SHA" "$DATA/models/$MAIN_FILE"
}

get_bengali_model() {
  mkdir -p "$DATA/models"
  local f="$DATA/models/$BN_FILE"
  if [ -f "$f" ]; then return; fi
  echo "   Downloading the Bengali model (830 MB, one time)..."
  fetch "$BN_URL" "$BN_SHA" "$f.original"
  # Handy asks every Whisper model for timestamps. This one was trained without
  # them, and drops the first word when asked. Changing one byte of its header
  # (the "no timestamps" token number, 50363 to 50362) avoids that.
  printf '\xba' | dd of="$f.original" bs=1 seek=3002 conv=notrunc 2>/dev/null
  [ "$(sha "$f.original")" = "$BN_SHA_PATCHED" ] || { rm -f "$f.original"; echo "Could not prepare the Bengali model."; exit 1; }
  mv "$f.original" "$f"
}

quit_handy() { osascript -e 'quit app "Handy"' 2>/dev/null || true; sleep 1; }

# settings MODEL LANGUAGE add|remove: choose the model and language, and add or
# remove this project's legal words. Every other setting is kept. "-" leaves
# the model and language alone.
settings() {
  if [ -f "$STORE" ]; then cp "$STORE" "$STORE.backup-$(stamp)"; fi
  osascript -l JavaScript - "$STORE" "$HERE/../legal-words.txt" "$1" "$2" "$3" <<'JS'
function run([store, list, model, language, words]) {
  ObjC.import('Foundation');
  const read = p => {
    const s = $.NSString.stringWithContentsOfFileEncodingError(p, $.NSUTF8StringEncoding, null);
    return s.isNil() ? null : ObjC.unwrap(s);
  };
  const ours = read(list).split('\n').map(w => w.trim()).filter(Boolean);
  const raw = read(store);
  const j = raw ? JSON.parse(raw) : {};  // unreadable settings: stop, do not overwrite
  const s = j.settings = j.settings || {};
  const theirs = (s.custom_words || []).filter(w => !ours.includes(w));
  s.custom_words = words === 'add' ? [...theirs, ...ours] : theirs;
  if (model !== '-') {
    s.selected_model = model;
    s.selected_language = language;
    s.append_trailing_space = true;
  }
  if (!raw) s.autostart_enabled = true;  // new installs only: respect an existing choice
  $(JSON.stringify(j, null, 2)).writeToFileAtomicallyEncodingError(store, true, $.NSUTF8StringEncoding, null);
}
JS
}
