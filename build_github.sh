#!/bin/bash
# 构建并打包 BalanceBook 的 .ipa
# 用法： ./build_github.sh  —— 在 macOS runner 上执行
set -euo pipefail

cd "$(dirname "$0")"

PROJECT="BalanceBook.xcodeproj"
SCHEME="BalanceBook"
CONFIG="Release"
DERIVED="build"
ARCHIVE="$DERIVED/BalanceBook.xcarchive"
EXPORT_DIR="$DERIVED/export"
IPA_NAME="BalanceBook.ipa"

echo "==> 清理旧产物"
rm -rf "$DERIVED"

echo "==> 归档 (xcodebuild archive)"
xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  | xcpretty || xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

echo "==> 导出 .app"
mkdir -p "$EXPORT_DIR"
APP_PATH=$(find "$ARCHIVE/Products/Applications" -name "*.app" | head -n 1)
if [ -z "$APP_PATH" ]; then
  echo "!! 未找到 .app，归档失败"
  exit 1
fi

echo "==> 打包 .ipa（未签名，供 LiveContainer / 后续 zsign 重签）"
mkdir -p "$EXPORT_DIR/Payload"
cp -R "$APP_PATH" "$EXPORT_DIR/Payload/"
(cd "$EXPORT_DIR" && zip -qry "$IPA_NAME" Payload)
mv "$EXPORT_DIR/$IPA_NAME" "./$IPA_NAME"

echo "==> 完成：$(pwd)/$IPA_NAME"
ls -lh "./$IPA_NAME"
echo "IPA_PATH=$(pwd)/$IPA_NAME" >> "$GITHUB_OUTPUT" 2>/dev/null || true