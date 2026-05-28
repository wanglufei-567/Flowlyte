#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:-0.1.0}"
DIST_DIR="${ROOT_DIR}/dist"
DMG_ROOT="${DIST_DIR}/dmg-root"
FINAL_DMG="${DIST_DIR}/Flowlyte-${VERSION}.dmg"

"${ROOT_DIR}/tools/scripts/build_release.sh"

rm -rf "${DMG_ROOT}" "${FINAL_DMG}"
mkdir -p "${DMG_ROOT}"
cp -R "${DIST_DIR}/Flowlyte.app" "${DMG_ROOT}/Flowlyte.app"
ln -s /Applications "${DMG_ROOT}/Applications"

hdiutil create \
  -volname "Flowlyte ${VERSION}" \
  -srcfolder "${DMG_ROOT}" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "${FINAL_DMG}"

rm -rf "${DMG_ROOT}"

echo "Created ${FINAL_DMG}"
