#!/bin/bash
# Remove makadok and give the Dock its own settings back.
set -euo pipefail

APP="$HOME/Applications/Makadok.app"
LABEL="io.github.grzegorzbartman.makadok"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x Makadok 2>/dev/null || true
# The app keeps its Dock settings when it is stopped, so put the saved ones back explicitly.
if [ -x "$APP/Contents/MacOS/Makadok" ]; then "$APP/Contents/MacOS/Makadok" restore; fi

rm -rf "$APP" "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -f "$HOME/.local/bin/makadok" "$HOME/.local/bin/makadok-update" "$HOME/.local/bin/makadok-uninstall"
rm -rf "$HOME/.local/share/makadok"
echo "makadok removed."
echo "Your pinned apps stay in ~/.config/makadok/pinned. Optional: remove Makadok from Privacy & Security >"
echo "Device Control and Data Access, and delete the \"makadok local signing\" certificate in Keychain Access."
