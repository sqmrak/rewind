#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=build/Rewind.app
rm -rf "$app"
mkdir -p "$app"
cp -R build/stage/Rewind.app/. "$app/"
cp Info.plist "$app/"
cp build/fat/Rewind "$app/Rewind"
chmod 755 "$app/Rewind"
