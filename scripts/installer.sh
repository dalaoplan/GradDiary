#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Sources/Info.plist)
[[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]
base="GradDiary-$version-macOS-arm64"
(cd build && shasum -a 256 -c "$base.zip.sha256")
tmp=$(mktemp -d build/installer.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
app="研究生生存日记.app"
ditto -x -k "build/$base.zip" "$tmp/root"
codesign --verify --strict "$tmp/root/$app"
cmp Sources/Info.plist "$tmp/root/$app/Contents/Info.plist"
pkgbuild --analyze --root "$tmp/root" "$tmp/components.plist"
/usr/libexec/PlistBuddy -c 'Add :0:BundleIsRelocatable bool false' -c 'Set :0:BundleOverwriteAction upgrade' "$tmp/components.plist"
id=local.gradguide.desktop.installer
pkgbuild --root "$tmp/root" --component-plist "$tmp/components.plist" --identifier "$id" --version "$version" --install-location /Applications "$tmp/app.pkg"
cat > "$tmp/distribution.xml" <<XML
<installer-gui-script minSpecVersion="2">
<title>研究生生存日记 $version</title>
<options customize="never" hostArchitectures="arm64" require-scripts="false"/>
<domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
<volume-check><allowed-os-versions><os-version min="13.0"/></allowed-os-versions></volume-check>
<choices-outline><line choice="app"/></choices-outline>
<choice id="app" visible="false" title="研究生生存日记"><pkg-ref id="$id"/></choice>
<pkg-ref id="$id" version="$version" onConclusion="none">app.pkg</pkg-ref>
</installer-gui-script>
XML
productbuild --distribution "$tmp/distribution.xml" --package-path "$tmp" "$tmp/$base.pkg"
pkgutil --expand-full "$tmp/$base.pkg" "$tmp/check"
payload="$tmp/check/app.pkg/Payload/$app"
codesign --verify --strict "$payload"
test -x "$payload/Contents/MacOS/GradGuide"
diff -qr "$tmp/root/$app" "$payload"
mv "$tmp/$base.pkg" build/
(cd build && shasum -a 256 "$base.pkg" > "$base.pkg.sha256")
