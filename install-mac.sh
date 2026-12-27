#!/usr/bin/env bash
set -euo pipefail

BASE_URL="https://xianyu.kashijie.com/download/desktop"
ARCH="$(uname -m)"
APP_NAME="卡世界闲鱼助手"
APP_BUNDLE="${APP_NAME}.app"

if [ "$ARCH" = "arm64" ]; then
  FILE="Kashijie-Xianyu-Tool-1.0.7-mac-arm64.dmg"
  SHA256="88297e85de2570023eed2d5bfe746e88867ea47b7b5a9864f01dfba6fa46818e"
elif [ "$ARCH" = "x86_64" ]; then
  FILE="Kashijie-Xianyu-Tool-1.0.7-mac-x64.dmg"
  SHA256="fe896103be58b4903d4e37ffc53d3a742803cc2285ef7443592e06f68cf43ed3"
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
