#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# A temporary bundle keeps the smoke test away from the user's notes and preferences.
app="$tmp/Preview.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp NotesBar/PreviewAssets/*.txt "$app/Resources/"
swiftc -parse-as-library NotesBar/JSAssets.swift Tests/PreviewSmoke.swift -o "$app/MacOS/Preview"
"$app/MacOS/Preview"
