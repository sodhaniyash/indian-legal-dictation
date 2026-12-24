#!/bin/bash
# Switches Handy between languages, with the speech model that suits each one.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
CHOICE=${1:-}
if [ -z "$CHOICE" ]; then
  echo "Which language will you speak?"
  echo "  1  English"
  echo "  2  Hindi, or Hindi mixed with English"
  echo "  3  Bengali"
  echo "  4  Arabic"
  echo "  5  English, more accurate (slow on most Macs)"
  read -r -p "Type a number and press Enter: " CHOICE
fi
case "$CHOICE" in
  1) get_fast_model;    quit_handy; settings "$FAST_ID" en remove ;;
  2) get_main_model;    quit_handy; settings "$MAIN_ID" hi remove ;;
  3) get_bengali_model; quit_handy; settings "$BN_ID" bn remove ;;
  4) get_fast_model;    quit_handy; settings "$FAST_ID" ar remove ;;
  5) get_main_model;    quit_handy; settings "$MAIN_ID" en add ;;
  *) echo "Please type a number from 1 to 5."; exit 1 ;;
esac
open "/Applications/Handy.app"
echo "Done. Press Option+Space, speak, then press it again."
