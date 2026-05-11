#!/bin/zsh
# 打包脚本：构建 Switch.app 并打包为 DMG
# 代码目录：Switch/Switch/（直接编辑这里）

set -e

ROOT="/Users/zicorn/codeup/hotkey-macos"
VERSION=$(grep -m1 "CFBundleShortVersionString" "$ROOT/Switch/Switch/Info.plist" -A1 | tail -1 | sed 's/.*<string>\(.*\)<\/string>.*/\1/')
DMG_NAME="快捷键管理器-v${VERSION}"

echo "=== 构建 Switch v${VERSION} ==="
cd "$ROOT/Switch"
xcodebuild \
    -project Switch.xcodeproj \
    -scheme Switch \
    -configuration Release \
    -derivedDataPath build \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_ENTITLEMENTS="" \
    DEVELOPMENT_TEAM="" \
    build | grep -E "error:|BUILD SUCCEEDED|BUILD FAILED" | grep -v "^$"

echo "=== 打包 app ==="
mkdir -p "$ROOT/dist"
APP_SRC=$(find "$ROOT/Switch/build" -name "Switch.app" -type d | head -1)
APP_DEST="$ROOT/dist/Switch.app"

rm -rf "$APP_DEST"
cp -r "$APP_SRC" "$APP_DEST"

# 注入图标
cp "$ROOT/Switch/Switch/AppIcon.icns" "$APP_DEST/Contents/Resources/AppIcon.icns"
cp "$ROOT/assets/switch.png" "$APP_DEST/Contents/Resources/switch.png"

codesign --force --sign - "$APP_DEST"

echo "=== 打包 DMG ==="
DMG_FILE="$ROOT/dist/${DMG_NAME}.dmg"
TEMP_DIR="$ROOT/dist/dmg_temp"

rm -rf "$DMG_FILE" "$TEMP_DIR"
mkdir -p "$TEMP_DIR"
cp -r "$APP_DEST" "$TEMP_DIR/"
ln -sf /Applications "$TEMP_DIR/Applications"

hdiutil create -volname "$DMG_NAME" \
    -srcfolder "$TEMP_DIR" \
    -ov -format UDZO \
    "$DMG_FILE"

rm -rf "$TEMP_DIR"

echo ""
echo "✅ 版本: ${VERSION}"
echo "✅ DMG:  $(du -h "$DMG_FILE" | cut -f1)  ->  $DMG_FILE"
