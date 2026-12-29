#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
name="研究生生存日记"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Sources/Info.plist)
[[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]
mkdir -p build
tmp=$(mktemp -d build/pack.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
bundle="$tmp/$name.app"
mkdir -p "$bundle/Contents/"{Resources,MacOS}
cp Sources/Info.plist "$bundle/Contents/"
cp LICENSE Sources/{App.icns,index.html} "$bundle/Contents/Resources/"
xcrun swiftc -swift-version 5 -O -target arm64-apple-macosx13.0 -framework Cocoa -framework WebKit Sources/main.swift -o "$bundle/Contents/MacOS/GradGuide"
plutil -lint "$bundle/Contents/Info.plist"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
archive="GradDiary-$version-macOS-arm64.zip"
# Store Unicode names and executable permissions without Finder metadata.
python3 - "$bundle" "$tmp/$archive" <<'PACK'
import sys, zipfile
from pathlib import Path
app = Path(sys.argv[1])
with zipfile.ZipFile(sys.argv[2], 'w', zipfile.ZIP_DEFLATED) as z:
    for path in sorted(app.rglob('*')):
        if path.is_file():
            z.write(path, path.relative_to(app.parent))
PACK
unzip -tq "$tmp/$archive"
ditto -x -k "$tmp/$archive" "$tmp/verify"
codesign --verify --strict "$tmp/verify/$name.app"
mv "$tmp/$archive" build/
ditto "$bundle" "build/$name.app"
(cd build && shasum -a 256 "$archive" > "$archive.sha256")
echo "build/$archive"
