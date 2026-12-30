#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
swiftc NotesBar/Models/{NoteFile,NotesReply,NoteSave}.swift Tests/main.swift -o "$tmp/check"
# Redefine run to use only fixtures. Never send events to the user's Notes library.
cat NotesBar/NotesAutomation.txt Tests/automation.js > "$tmp/fixtures.js"
osascript -l JavaScript "$tmp/fixtures.js" | "$tmp/check"
