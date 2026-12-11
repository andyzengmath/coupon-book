#!/usr/bin/env bash
# Builds a release binary and packages it as "dist/Coupon Book.app".
# Only the Command Line Tools are required (no Xcode).
#
# Usage: scripts/build-app.sh [--universal] [--zip] [--install]
#   --universal  build for Apple silicon and Intel (arm64 + x86_64)
#   --zip        also write dist/Coupon-Book-<version>-macOS.zip, the file attached to GitHub releases
#   --install    also copy the app to ~/Applications
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Coupon Book"
EXECUTABLE="CouponBook"
BUNDLE_ID="com.andyzeng.couponbook"
VERSION="1.0.0"
BUILD_NUMBER="1"

UNIVERSAL=false
ZIP=false
INSTALL=false
for arg in "$@"; do
    case "$arg" in
        --universal) UNIVERSAL=true ;;
        --zip) ZIP=true ;;
        --install) INSTALL=true ;;
        *) echo "usage: $0 [--universal] [--zip] [--install]" >&2; exit 64 ;;
    esac
done

ARCH_FLAGS=()
if $UNIVERSAL; then
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
fi

# The bundle is assembled and signed outside the project folder: iCloud Drive (File Provider)
# tags .app folders with Finder info, which codesign rejects as "detritus".
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
STAGE="$WORK/$APP_NAME.app"
CONTENTS="$STAGE/Contents"

echo "==> Building release binary"
# The ${ARCH_FLAGS[@]+...} form keeps bash 3.2 (macOS /bin/bash) happy with an empty array under `set -u`.
swift build -c release --product "$EXECUTABLE" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN_DIR="$(swift build -c release --show-bin-path ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"})"

echo "==> Assembling $APP_NAME.app"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$BIN_DIR/$EXECUTABLE" "$CONTENTS/MacOS/$EXECUTABLE"
echo "    architectures: $(lipo -archs "$CONTENTS/MacOS/$EXECUTABLE")"
# The catalog is looked up in Bundle.main first, so the SwiftPM resource bundle is not needed
# (copying it into the app root would also break code signing).
cp "Sources/CouponBookCore/Resources/catalog.json" "$CONTENTS/Resources/catalog.json"

echo "==> Rendering icon"
swift scripts/make-icon.swift "$WORK/AppIcon.iconset" >/dev/null
iconutil -c icns "$WORK/AppIcon.iconset" -o "$CONTENTS/Resources/AppIcon.icns"

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh-Hans</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundleExecutable</key>
    <string>$EXECUTABLE</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD_NUMBER</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.finance</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>© 2026 AndyZ · MIT 许可 · 福利数据参考北美信用卡指南</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint "$CONTENTS/Info.plist" >/dev/null

echo "==> Signing (ad-hoc)"
codesign --force --deep --sign - "$STAGE"
codesign --verify --strict "$STAGE"

copy_app() {
    rm -rf "$1"
    mkdir -p "$(dirname "$1")"
    ditto "$STAGE" "$1"
    codesign --verify "$1"
}

copy_app "dist/$APP_NAME.app"
echo "==> Built dist/$APP_NAME.app"

if $ZIP; then
    ZIP_PATH="dist/Coupon-Book-$VERSION-macOS.zip"
    rm -f "$ZIP_PATH"
    # Zipped from the staging copy, which never sat in iCloud Drive, so the signature inside stays valid.
    ditto -c -k --keepParent "$STAGE" "$ZIP_PATH"
    echo "==> Wrote $ZIP_PATH"
fi

if $INSTALL; then
    copy_app "$HOME/Applications/$APP_NAME.app"
    echo "==> Installed ~/Applications/$APP_NAME.app"
fi
