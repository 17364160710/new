#!/usr/bin/env bash
# 在 macOS 上编译未签名 IPA，产物直接用 TrollStore 安装
set -euo pipefail
cd "$(dirname "$0")"

echo "[1/4] 生成 Xcode 工程"
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "  xcodegen 未安装，执行: brew install xcodegen"
  exit 1
fi
xcodegen generate

echo "[2/4] 编译 (unsigned)"
xcodebuild \
  -project CheryRemote.xcodeproj \
  -scheme CheryRemote \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="build/Build/Products/Release-iphoneos/CheryRemote.app"
[ -d "$APP" ] || { echo "编译产物不存在: $APP"; exit 1; }

echo "[3/4] 打包 Payload"
rm -rf Payload CheryRemote-unsigned.ipa
mkdir -p Payload
cp -R "$APP" Payload/

echo "[4/4] 压缩"
zip -qry CheryRemote-unsigned.ipa Payload
SIZE=$(du -h CheryRemote-unsigned.ipa | cut -f1)
echo "完成: CheryRemote-unsigned.ipa ($SIZE)"
echo "传到 iPhone → 用 TrollStore 打开安装"
