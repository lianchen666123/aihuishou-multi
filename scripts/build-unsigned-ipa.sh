#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PROJECT="AihuishouMulti.xcodeproj"
SCHEME="AihuishouMulti"
BUILD_DIR="${BUILD_DIR:-$ROOT/build/ios-device}"
DIST_DIR="${DIST_DIR:-$ROOT/dist}"
APP_PATH="$BUILD_DIR/Build/Products/Release-iphoneos/$SCHEME.app"
IPA_PATH="$DIST_DIR/AihuishouMulti-unsigned.ipa"

echo "==> 静态检查项目配置"
python3 tools/validate_project.py

echo "==> 编译 Release（真机 arm64，暂不签名）"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

if [[ ! -d "$APP_PATH" ]]; then
  echo "找不到编译产物：$APP_PATH" >&2
  exit 1
fi

STAGING="$DIST_DIR/ipa-staging"
rm -rf "$STAGING"
mkdir -p "$STAGING/Payload" "$DIST_DIR"
cp -R "$APP_PATH" "$STAGING/Payload/"

# The archive is intentionally unsigned. Sideload tools or Xcode will replace
# the signature with the user's own development certificate when installing.
/usr/bin/codesign --remove-signature "$STAGING/Payload/$SCHEME.app" 2>/dev/null || true
rm -rf "$STAGING/Payload/$SCHEME.app/_CodeSignature"
rm -f "$STAGING/Payload/$SCHEME.app/embedded.mobileprovision"
rm -f "$IPA_PATH"

(
  cd "$STAGING"
  /usr/bin/zip -qry "$IPA_PATH" Payload
)

echo "==> 已生成未签名 IPA：$IPA_PATH"
echo "    这个文件不能直接安装，请用 Xcode 或 sideload 工具以你自己的 Apple ID 重签。"
ls -lh "$IPA_PATH"
