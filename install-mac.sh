#!/bin/bash
# Install Aurora on macOS without the browser download flag.
set -euo pipefail

DOWNLOAD_BASE_URL="${AURORA_DOWNLOAD_URL:-https://github.com/lcorcione55-prog/aurora/releases/download/v0.3.11}"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This installer is for macOS only." >&2
  exit 1
fi

if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = "1" ]; then
  CHIP="Apple Silicon"
  ZIP_NAME="Aurora-0.3.11-arm64-mac.zip"
  ZIP_SHA256="913301b2656c1b1afb2484c6dfaffff268887b339177432f8e40da5d741c3246"
elif [ "$(uname -m)" = "x86_64" ]; then
  CHIP="Intel"
  ZIP_NAME="Aurora-0.3.11-mac.zip"
  ZIP_SHA256="123b6a84a7143433d69bf813ea01537b4994764524917bb2a7114a3e3cb3872a"
else
  echo "Unsupported Mac type: $(uname -m)" >&2
  exit 1
fi

if pgrep -x Aurora >/dev/null 2>&1; then
  echo "Quit Aurora first, then run this command again." >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/aurora-install.XXXXXX")"
cleanup() { rm -rf "$WORK_DIR"; }
trap cleanup EXIT

ZIP_PATH="$WORK_DIR/$ZIP_NAME"
echo "Downloading Aurora for $CHIP..."
curl --fail --location --show-error --retry 2 --progress-bar \
  "$DOWNLOAD_BASE_URL/$ZIP_NAME" --output "$ZIP_PATH"

ACTUAL_SHA256="$(shasum -a 256 "$ZIP_PATH" | awk '{print $1}')"
if [ "$ACTUAL_SHA256" != "$ZIP_SHA256" ]; then
  echo "The download did not match the expected SHA-256 hash. Aurora was not installed." >&2
  exit 1
fi

mkdir -p "$WORK_DIR/unpacked"
ditto -x -k "$ZIP_PATH" "$WORK_DIR/unpacked"
SOURCE_APP="$WORK_DIR/unpacked/Aurora.app"
if [ ! -d "$SOURCE_APP" ]; then
  echo "Aurora.app was not found in the downloaded zip." >&2
  exit 1
fi

if [ -w /Applications ]; then
  TARGET_DIR="/Applications"
else
  TARGET_DIR="$HOME/Applications"
  mkdir -p "$TARGET_DIR"
fi
TARGET_APP="$TARGET_DIR/Aurora.app"

# Remove the macOS download flag so Gatekeeper does not block the app.
xattr -dr com.apple.quarantine "$SOURCE_APP" 2>/dev/null || true

rm -rf "$TARGET_APP"
ditto "$SOURCE_APP" "$TARGET_APP"
xattr -dr com.apple.quarantine "$TARGET_APP" 2>/dev/null || true

echo "Installed Aurora to $TARGET_APP."
open "$TARGET_APP"
