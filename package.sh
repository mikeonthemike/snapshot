#!/bin/zsh
# Packages Snapshot for sharing: a universal (Apple Silicon + Intel) Snapshot.app,
# delivered as a drag-to-Applications DMG and a zip in ./dist.
# Usage: ./package.sh [version]    (default 1.0)
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${1:-1.0}"
ARCHS="arm64 x86_64" SKIP_INSTALL=1 VERSION="$VERSION" ./build.sh

DIST=dist
rm -rf "$DIST"
mkdir -p "$DIST"

# Zip (ditto keeps the code signature and symlinks intact)
ditto -c -k --keepParent build/Snapshot.app "$DIST/Snapshot-$VERSION.zip"

# DMG with an Applications shortcut
STAGE=$(mktemp -d)
ditto build/Snapshot.app "$STAGE/Snapshot.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "Snapshot" -srcfolder "$STAGE" -ov -format UDZO "$DIST/Snapshot-$VERSION.dmg"
rm -rf "$STAGE"

lipo -archs build/Snapshot.app/Contents/MacOS/Snapshot
codesign --verify --strict build/Snapshot.app && echo "Signature OK"
ls -lh "$DIST"
