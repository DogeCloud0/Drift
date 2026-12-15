#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=../Drift.app
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
cache=$(mktemp -d)
trap 'rm -rf "$cache"' EXIT
swiftc -O -target arm64-apple-macosx14.0 -module-cache-path "$cache" -parse-as-library Drift.swift -o "$app/Contents/MacOS/Drift"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
