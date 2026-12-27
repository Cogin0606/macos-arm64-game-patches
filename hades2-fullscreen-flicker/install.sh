#!/bin/bash
# Hades II macOS fullscreen flicker fix (arm64, virtual GPU / direct-display issue).
#
# Applies a DYLD_INSERT_LIBRARIES tweak (libNoDirectDisplay.dylib) to a WRITABLE
# copy of Hades II.app (tested: 1.143476, arm64, GOG/repack macOS build).
#
# Usage: ./install.sh ["/Applications/Hades II.app"]
#
# The DMG copy under /Volumes is read-only: copy the app to /Applications first.

set -euo pipefail

APP="${1:-}"
if [ -z "$APP" ]; then
  for cand in \
    "/Applications/Hades II.app" \
    "$HOME/Applications/Hades II.app" \
    "$HOME/Documents/Hades II.app"; do
    if [ -d "$cand" ]; then APP="$cand"; break; fi
  done
fi

if [ -z "$APP" ] || [ ! -d "$APP" ]; then
  echo "Usage: $0 \"/Applications/Hades II.app\"" >&2
  exit 1
fi

case "$APP" in
  /Volumes/*)
    echo "ERROR: $APP is on a read-only volume (DMG). Copy it first, e.g.:" >&2
    echo "  cp -R \"$APP\" \"/Applications/Hades II.app\"" >&2
    exit 1
    ;;
esac

MACOS="$APP/Contents/MacOS"
if [ ! -f "$MACOS/Hades II" ]; then
  echo "Not a Hades II app bundle: $APP" >&2
  exit 1
fi

if [ -f "$MACOS/Hades II.bin" ] && [ -f "$MACOS/libNoDirectDisplay.dylib" ]; then
  echo "Already patched (Hades II.bin + libNoDirectDisplay.dylib present). Nothing to do."
  exit 0
fi

if head -c 2 "$MACOS/Hades II" 2>/dev/null | grep -q '#!'; then
  echo "ERROR: 'Hades II' is already a launcher script but expected files are missing." >&2
  echo "Restore a fresh copy of the app and re-run." >&2
  exit 1
fi

if [ ! -w "$MACOS" ]; then
  echo "ERROR: $MACOS is not writable. Copy the app to a writable location first." >&2
  exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "$REPO/libs/libNoDirectDisplay.dylib" ]; then
  echo "ERROR: missing $REPO/libs/libNoDirectDisplay.dylib" >&2
  exit 1
fi

echo "Backing up original executable as 'Hades II.bin'..."
mv "$MACOS/Hades II" "$MACOS/Hades II.bin"

echo "Re-signing Hades II.bin ad-hoc (drop hardened runtime so DYLD_INSERT_LIBRARIES works)..."
codesign --force --sign - "$MACOS/Hades II.bin"

echo "Installing libNoDirectDisplay.dylib..."
cp -f "$REPO/libs/libNoDirectDisplay.dylib" "$MACOS/libNoDirectDisplay.dylib"
codesign --force --sign - "$MACOS/libNoDirectDisplay.dylib" 2>/dev/null || true

echo "Writing launcher script..."
cat > "$MACOS/Hades II" <<'EOF'
#!/bin/bash
DIR="$(cd "$(dirname "$0")" && pwd)"
export DYLD_INSERT_LIBRARIES="$DIR/libNoDirectDisplay.dylib"
exec "$DIR/Hades II.bin" "$@"
EOF
chmod +x "$MACOS/Hades II"

xattr -cr "$APP" 2>/dev/null || true

echo "Verification:"
echo "  Hades II.bin       : $(lipo -archs "$MACOS/Hades II.bin" 2>/dev/null || echo '?')"
echo "  libNoDirectDisplay : $(lipo -archs "$MACOS/libNoDirectDisplay.dylib" 2>/dev/null || echo '?')"
codesign -dv "$MACOS/Hades II.bin" 2>&1 | grep -E 'Format=|Signature=|flags=' | head -3 | sed 's/^/  /'
ls -l "$MACOS/Hades II" "$MACOS/Hades II.bin" "$MACOS/libNoDirectDisplay.dylib" 2>/dev/null | awk '{printf "  %8s %s\n", $5, $NF}'

echo
echo "Done. Launch with:  open \"$APP\"   (use open/Finder; running the raw binary in a terminal may hit an arm64e arch mismatch)"
echo "To roll back: reinstall the app from your original copy, or rename Hades II.bin back to Hades II and delete the launcher/dylib."
