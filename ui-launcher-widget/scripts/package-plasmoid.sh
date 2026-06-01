#!/usr/bin/env sh
set -eu

APPLET_ID="com.github.ashish.wallpaperhotspotlauncher"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PACKAGE_DIR="$REPO_ROOT/package"
DIST_DIR="$REPO_ROOT/dist"
ARCHIVE_PATH="$DIST_DIR/$APPLET_ID.plasmoid"

if command -v zip >/dev/null 2>&1; then
    ARCHIVE_COMMAND="zip"
elif command -v cmake >/dev/null 2>&1; then
    ARCHIVE_COMMAND="cmake"
elif command -v bsdtar >/dev/null 2>&1; then
    ARCHIVE_COMMAND="bsdtar"
elif command -v python3 >/dev/null 2>&1; then
    ARCHIVE_COMMAND="python3"
else
    echo "No supported ZIP tool found. Install zip, cmake, bsdtar, or python3." >&2
    exit 1
fi

mkdir -p "$DIST_DIR"
rm -f "$ARCHIVE_PATH"

cd "$PACKAGE_DIR"
if [ "$ARCHIVE_COMMAND" = "zip" ]; then
    zip -qr "$ARCHIVE_PATH" .
elif [ "$ARCHIVE_COMMAND" = "cmake" ]; then
    cmake -E tar cf "$ARCHIVE_PATH" --format=zip .
elif [ "$ARCHIVE_COMMAND" = "bsdtar" ]; then
    bsdtar --format zip -cf "$ARCHIVE_PATH" .
else
    python3 - "$ARCHIVE_PATH" <<'PY'
import os
import sys
import zipfile

archive_path = sys.argv[1]
with zipfile.ZipFile(archive_path, "w", zipfile.ZIP_DEFLATED) as archive:
    for root, _, files in os.walk("."):
        for file_name in files:
            file_path = os.path.join(root, file_name)
            archive.write(file_path, os.path.relpath(file_path, "."))
PY
fi

echo "$ARCHIVE_PATH"