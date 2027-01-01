#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="PawCursorMac"
BUILD_DIR="build"
APP="$BUILD_DIR/$APP_NAME.app"

# 本机 CLT 的 usr/include/swift 下同时存在旧版 module.modulemap 与新版
# bridging.modulemap，会让 clang importer 报 SwiftBridging 重复定义。
# 这里在 build 目录拼一个干净的 resource-dir 绕过，不改系统文件。
CLT="$(xcode-select -p)/usr"
if [ ! -f "$CLT/include/swift/bridging.modulemap" ] || [ ! -f "$CLT/include/swift/module.modulemap" ]; then
    RES_DIR=""
else
    RES_DIR="$PWD/$BUILD_DIR/swift-res"
    rm -rf "$RES_DIR"
    mkdir -p "$RES_DIR/lib/clang" "$RES_DIR/include/swift"
    for f in "$CLT"/lib/swift/*; do
        ln -s "$f" "$RES_DIR/lib/$(basename "$f")"
    done
    for f in "$CLT"/include/*; do
        b="$(basename "$f")"
        [ "$b" = "swift" ] && continue
        ln -s "$f" "$RES_DIR/include/$b"
    done
    for f in "$CLT"/include/swift/*; do
        b="$(basename "$f")"
        [ "$b" = "module.modulemap" ] && continue
        ln -s "$f" "$RES_DIR/include/swift/$b"
    done
    CLANG_VER="$(ls "$CLT/lib/clang" | grep -E '^[0-9]+$' | sort -n | tail -1)"
    ln -sfn "$CLT/lib/clang/$CLANG_VER/include" "$RES_DIR/lib/clang/include"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/sounds" "$APP/Contents/Resources/sprites"

echo "Compiling..."
EXTRA_ARGS=()
if [ -n "$RES_DIR" ]; then
    EXTRA_ARGS+=(-resource-dir "$RES_DIR/lib")
fi

swiftc -O -swift-version 5 \
    -target arm64-apple-macosx13.0 \
    "${EXTRA_ARGS[@]}" \
    Sources/*.swift \
    Sources/Core/*.swift \
    -o "$APP/Contents/MacOS/$APP_NAME"

cp Resources/sounds/*.wav "$APP/Contents/Resources/sounds/"
cp Resources/sprites/*.png "$APP/Contents/Resources/sprites/"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>PawCursor</string>
    <key>CFBundleDisplayName</key><string>PawCursor</string>
    <key>CFBundleIdentifier</key><string>local.pawcursor.mac</string>
    <key>CFBundleVersion</key><string>1.0.0</string>
    <key>CFBundleShortVersionString</key><string>1.0.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleExecutable</key><string>PawCursorMac</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built: $APP"
