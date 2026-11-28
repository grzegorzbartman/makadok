#!/bin/bash
# Install or reinstall makadok.
#   curl -fsSL https://raw.githubusercontent.com/grzegorzbartman/makadok/main/install.sh | bash
# Run from a checkout, it installs that checkout as it is (makadok-update uses this).
set -euo pipefail

REPO_URL="${MAKADOK_REPO:-https://github.com/grzegorzbartman/makadok.git}"
SRC="$HOME/.local/share/makadok"
APP="$HOME/Applications/Makadok.app"
LABEL="io.github.grzegorzbartman.makadok"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
BIN="$HOME/.local/bin"

latest_tag() { git -C "$1" tag -l 'v*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1; }

if [ "$(sw_vers -productVersion | cut -d. -f1)" -lt 27 ] || [ "$(uname -m)" != arm64 ]; then
    echo "makadok needs macOS 27 or later on Apple Silicon." >&2
    exit 1
fi
if ! command -v swiftc >/dev/null; then
    echo "swiftc not found. Install the Command Line Tools first: xcode-select --install" >&2
    exit 1
fi

# Piped through curl there is no script file (BASH_SOURCE is empty) and no checkout yet: clone, switch to the
# latest release, run the checkout's copy. Never fall back to the current directory, even if it is a checkout.
here=""
if [ -n "${BASH_SOURCE[0]:-}" ]; then here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; fi
if [ -z "$here" ] || [ ! -f "$here/src/Bar.swift" ]; then
    if [ ! -d "$SRC/.git" ]; then
        git clone -q "$REPO_URL" "$SRC"
    fi
    tag=$(latest_tag "$SRC")
    if [ -n "$tag" ]; then git -C "$SRC" checkout -q "$tag"; fi
    exec "$SRC/install.sh"
fi
cd "$here"

[ "${MAKADOK_ADHOC:-0}" = 1 ] || scripts/signing-cert.sh
./build.sh

# Replace the running copy. It keeps the Dock settings on SIGTERM, so the new copy starts without a Dock restart.
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x Makadok 2>/dev/null || true
mkdir -p "$(dirname "$APP")"
# macOS ties the permission to the code signature. When it changes (first install, first build with the
# local certificate, any ad-hoc build) the old switch in Settings stays "on" but no longer applies.
# Reset Makadok's own entry so macOS asks cleanly for this build.
old_req=$(codesign -dr - "$APP" 2>/dev/null | grep designated || true)
new_req=$(codesign -dr - build/Makadok.app 2>/dev/null | grep designated || true)
if [ "$old_req" != "$new_req" ]; then
    tccutil reset Accessibility "$LABEL" >/dev/null 2>&1 || true
fi
rm -rf "$APP"
cp -R build/Makadok.app "$APP"

# Start at login; restart after a crash, but not after "Quit Makadok".
mkdir -p "$(dirname "$PLIST")"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$LABEL</string>
    <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/Makadok</string></array>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
    <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
EOF
launchctl bootstrap "gui/$(id -u)" "$PLIST"

mkdir -p "$BIN"
ln -sf "$here/bin/makadok-update" "$BIN/makadok-update"
ln -sf "$here/uninstall.sh" "$BIN/makadok-uninstall"
ln -sf "$APP/Contents/MacOS/Makadok" "$BIN/makadok"

echo "Installed $APP ($(git describe --tags --always 2>/dev/null || echo dev))."
echo "Grant it Privacy & Security > Device Control and Data Access (Accessibility) when asked."
case ":$PATH:" in *":$BIN:"*) ;; *) echo "Add $BIN to PATH to use makadok, makadok-update, and makadok-uninstall." ;; esac
