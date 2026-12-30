#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
derived="${DERIVED_DATA_PATH:-$PWD/build/DerivedData}"
xcodebuild -project NotesBar.xcodeproj -scheme NotesBar -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$derived" build "$@"
app="$derived/Build/Products/Release/NotesBar.app/Contents"
plutil -extract NSAppleEventsUsageDescription raw "$app/Info.plist" | grep -q 'Apple Notes'
for asset in NotesAutomation mermaid katex auto-render katex-style Mermaid-LICENSE KaTeX-LICENSE; do
  test -s "$app/Resources/$asset.txt" || { echo "Missing $asset" >&2; exit 1; }
done
archs="$(lipo -archs "$app/MacOS/NotesBar")"
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]]
