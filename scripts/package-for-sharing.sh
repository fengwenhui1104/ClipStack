#!/usr/bin/env bash
# 打包 ClipStack 给同事/朋友使用（无需 Apple Developer 账号）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' ClipStack/Info.plist)"
DIST="$ROOT/dist"
APP_NAME="ClipStack.app"
ZIP_NAME="ClipStack-${VERSION}-macOS.zip"

echo "==> 编译 Release 版 (v${VERSION})"
xcodebuild build \
  -project ClipStack.xcodeproj \
  -scheme ClipStack \
  -configuration Release \
  -destination 'platform=macOS' \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_ALLOWED=YES \
  | tail -5

BUILT_APP="$(find ~/Library/Developer/Xcode/DerivedData/ClipStack-*/Build/Products/Release -name "$APP_NAME" -maxdepth 1 | head -1)"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "错误: 找不到编译产物 $APP_NAME"
  exit 1
fi

echo "==> 打包到 dist/"
rm -rf "$DIST"
mkdir -p "$DIST"
cp -R "$BUILT_APP" "$DIST/"
cp docs/INSTALL-for-friends.md "$DIST/安装说明.md"

cd "$DIST"
rm -f "$ZIP_NAME"
ditto -c -k --sequesterRsrc --keepParent "$APP_NAME" "$ZIP_NAME"

echo ""
echo "✓ 打包完成"
echo "  目录: $DIST"
echo "  压缩包: $DIST/$ZIP_NAME"
echo ""
echo "发给同事:"
echo "  1. 发送 $ZIP_NAME"
echo "  2. 让对方阅读 安装说明.md"
echo ""
