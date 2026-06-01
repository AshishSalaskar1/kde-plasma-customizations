#!/usr/bin/env sh
set -eu

APPLET_ID="com.github.ashish.wallpaperhotspotlauncher"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PACKAGE_DIR="$REPO_ROOT/package"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "kpackagetool6 was not found in PATH." >&2
    exit 1
fi

if kpackagetool6 --type Plasma/Applet --list | grep -Fq "$APPLET_ID"; then
    kpackagetool6 --type Plasma/Applet --upgrade "$PACKAGE_DIR"
else
    kpackagetool6 --type Plasma/Applet --install "$PACKAGE_DIR"
fi