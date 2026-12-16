#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
stage=build/stage/Rewind.app
rm -rf "$stage"
mkdir -p "$stage"
cp app/icons/RewindIcon*.png app/icons/icon-settings.png app/icons/sqmrak.jpg app/icons/rewind-fall.png "$stage/"
cp app/icons/player-*.png app/icons/menu-*.png app/icons/ic-*.png app/icons/Default*.png "$stage/"
cp app/fonts/Roboto-*.ttf app/fonts/NotoSans*.ttf app/fonts/Unifont*.otf "$stage/"
cp app/fonts/LICENSE-Roboto.txt app/fonts/LICENSE-Fallback.txt art/LICENSE-MaterialSymbols.txt "$stage/"
cp third_party/libwebp/COPYING "$stage/LICENSE-libwebp.txt"
if [[ -n "${REWIND_EMOJI_PACK:-}" ]]; then
    [[ -f "$REWIND_EMOJI_PACK" ]] || { printf 'missing emoji pack: %s\n' "$REWIND_EMOJI_PACK" >&2; exit 1; }
    cp "$REWIND_EMOJI_PACK" "$stage/emoji.pack"
fi
