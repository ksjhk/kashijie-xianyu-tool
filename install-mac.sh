#!/usr/bin/env bash
set -euo pipefail

BASE_URL="https://xianyu.kashijie.com/download/desktop"
ARCH="$(uname -m)"
APP_NAME="卡世界闲鱼助手"
APP_BUNDLE="${APP_NAME}.app"

if [ "$ARCH" = "arm64" ]; then
  FILE="Kashijie-Xianyu-Tool-1.0.6-mac-arm64.dmg"
  SHA256="011e9d865269d1822d9150db1d495ac00e0e0dbdd01974d82b81d4efed7ed129"
elif [ "$ARCH" = "x86_64" ]; then
  FILE="Kashijie-Xianyu-Tool-1.0.6-mac-x64.dmg"
  SHA256="e6f0424971e84a7db90c1d645b5e6796a06b453b2e3921c4f33aa1b8244517fe"
else
  echo "暂不支持当前 CPU 架构：$ARCH" >&2
  exit 1
fi

APP_DIR="${INSTALL_DIR:-/Applications}"
if [ ! -w "$APP_DIR" ] && [ "$APP_DIR" = "/Applications" ]; then
  APP_DIR="$HOME/Applications"
fi
mkdir -p "$APP_DIR"

TMP_DIR="$(mktemp -d)"
MOUNT_DIR="$TMP_DIR/mount"
mkdir -p "$MOUNT_DIR"
cleanup() {
  hdiutil detach "$MOUNT_DIR" -quiet >/dev/null 2>&1 || true
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "正在下载 $FILE ..."
curl -fL --retry 3 --connect-timeout 20 -o "$TMP_DIR/$FILE" "$BASE_URL/$FILE"
printf '%s  %s\n' "$SHA256" "$TMP_DIR/$FILE" | shasum -a 256 -c -

echo "正在挂载 DMG ..."
hdiutil attach "$TMP_DIR/$FILE" -nobrowse -readonly -mountpoint "$MOUNT_DIR" -quiet

SOURCE_APP="$MOUNT_DIR/$APP_BUNDLE"
TARGET_APP="$APP_DIR/$APP_BUNDLE"
if [ ! -d "$SOURCE_APP" ]; then
  echo "DMG 内未找到 $APP_BUNDLE" >&2
  exit 1
fi

rm -rf "$TARGET_APP"
ditto "$SOURCE_APP" "$TARGET_APP"
chmod 755 "$TARGET_APP"

echo "正在清理下载隔离属性 ..."
xattr -cr "$TARGET_APP"
open "$TARGET_APP"
echo "安装完成：$TARGET_APP"
