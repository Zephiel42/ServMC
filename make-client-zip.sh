#!/usr/bin/env bash
# Build the client modpack zip (CurseForge format) from the same files the
# server uses, so players always get matching mods + configs.
# Output: dist/RPG-Craft-client.zip  -> import it in CurseForge or Prism Launcher.
set -euo pipefail
cd "$(dirname "$0")"

command -v zip >/dev/null || { echo "zip is not installed (sudo apt install zip)" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cp pack/manifest.json "$tmp/"
[[ -f pack/modlist.html ]] && cp pack/modlist.html "$tmp/"
mkdir -p "$tmp/overrides"
cp -r config "$tmp/overrides/config"

mkdir -p dist
rm -f dist/RPG-Craft-client.zip
(cd "$tmp" && zip -qr - .) > dist/RPG-Craft-client.zip

echo "Built dist/RPG-Craft-client.zip ($(du -h dist/RPG-Craft-client.zip | cut -f1))"
