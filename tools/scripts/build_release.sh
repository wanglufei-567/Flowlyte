#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DERIVED_DATA="${ROOT_DIR}/.build/XcodeDerivedData"
ARCHIVE_DIR="${ROOT_DIR}/dist"
APP_SOURCE="${DERIVED_DATA}/Build/Products/Release/Flowlyte.app"
APP_DEST="${ARCHIVE_DIR}/Flowlyte.app"

cd "${ROOT_DIR}"

for audio_file in \
  rain.wav ocean.wav stream.wav forest.wav thunderstorm.wav fireplace.wav \
  wind.wav fan.wav cafe.wav
do
  if [[ ! -f "Sources/Flowlyte/Resources/Audio/${audio_file}" ]]; then
    echo "Missing audio resource: Sources/Flowlyte/Resources/Audio/${audio_file}" >&2
    exit 1
  fi
done

for icon_file in \
  icon-16.png icon-32.png icon-64.png icon-128.png icon-256.png \
  icon-512.png icon-1024.png Contents.json
do
  if [[ ! -f "Sources/Flowlyte/Resources/Assets.xcassets/AppIcon.appiconset/${icon_file}" ]]; then
    echo "Missing app icon resource: Sources/Flowlyte/Resources/Assets.xcassets/AppIcon.appiconset/${icon_file}" >&2
    exit 1
  fi
done

for background_file in \
  rain.png ocean.png stream.png forest.png thunderstorm.png fireplace.png \
  wind.png fan.png cafe.png
do
  if [[ ! -f "Sources/Flowlyte/Resources/Backgrounds/${background_file}" ]]; then
    echo "Missing background resource: Sources/Flowlyte/Resources/Backgrounds/${background_file}" >&2
    exit 1
  fi
done

xcodebuild \
  -project Flowlyte.xcodeproj \
  -scheme Flowlyte \
  -configuration Release \
  -derivedDataPath "${DERIVED_DATA}" \
  CODE_SIGNING_ALLOWED=NO \
  build

rm -rf "${APP_DEST}"
mkdir -p "${ARCHIVE_DIR}"
cp -R "${APP_SOURCE}" "${APP_DEST}"
codesign --force --deep --sign - "${APP_DEST}"

echo "Created ${APP_DEST}"
