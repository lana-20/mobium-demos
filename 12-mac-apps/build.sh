#!/bin/sh
# Build what the demo uses, into build/: MobiumDesk, the SwiftUI app of
# Mobium's own macOS check with a box that sorts a message added; the
# recorder; and the hand moved.sh moves the pointer with. Needs macOS 26 and
# its swiftc (Xcode's command-line tools).
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
command -v swiftc >/dev/null || { echo "$0: needs swiftc (xcode-select --install)" >&2; exit 2; }
B="$HERE/build"
APP="$B/MobiumDesk.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swiftc -O -suppress-warnings -parse-as-library -o "$APP/Contents/MacOS/MobiumDesk" "$HERE/app/MobiumDesk.swift"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>dev.mobium.desk</string>
<key>CFBundleName</key><string>MobiumDesk</string>
<key>CFBundleExecutable</key><string>MobiumDesk</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
codesign -s - --force "$APP" 2>/dev/null
swiftc -O -parse-as-library -o "$B/recorder" "$HERE/app/recorder.swift"
swiftc -O -o "$B/hand" "$HERE/app/hand.swift"
echo "built $APP"
