#!/bin/bash
# Stardew Valley macOS arm64 patcher (for the x86_64-only 1.6.15 macOS build).
# Replaces the x64 .NET 6 runtime + native libs with arm64 versions so the game
# can run on arm64 macOS without Rosetta 2.
#
# Usage: ./patch.sh ["/path/to/Stardew Valley.app"]
#
# Tested against: Stardew Valley 1.6.15.24357.8705766150 (GOG macOS build).
# Requires: an unpatched copy of the game (bought & installed by you), curl,
# shasum, tar, unzip, xxd, dd, codesign, lipo (all stock macOS + CLT).

set -euo pipefail

APP="${1:-}"
if [ -z "$APP" ]; then
  for cand in \
    "$HOME/Documents/Stardew Valley.app" \
    "/Applications/Stardew Valley.app" \
    "$HOME/Applications/Stardew Valley.app"; do
    if [ -d "$cand" ]; then APP="$cand"; break; fi
  done
fi

if [ -z "$APP" ] || [ ! -d "$APP" ]; then
  echo "Usage: $0 \"/path/to/Stardew Valley.app\"" >&2
  exit 1
fi

MACOS="$APP/Contents/MacOS"
if [ ! -f "$MACOS/MonoGame.Framework.dll" ] || [ ! -f "$MACOS/Stardew Valley.dll" ]; then
  echo "Not a Stardew Valley app bundle: $APP" >&2
  exit 1
fi

MAIN_ARCH="$(lipo -archs "$MACOS/Stardew Valley" 2>/dev/null || true)"
if echo "$MAIN_ARCH" | grep -q arm64 && [ ! -f "$MACOS/libGalaxy64.dylib" ]; then
  echo "Already patched (Stardew Valley binary: $MAIN_ARCH). Nothing to do."
  exit 0
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

DOTNET_URL="https://builds.dotnet.microsoft.com/dotnet/Runtime/6.0.32/dotnet-runtime-6.0.32-osx-arm64.tar.gz"
DOTNET_SHA="d26954c3377c8d22ae7cd11a14deaa542adbdcbdaa43fa8289298f490ca17369"
APPHOST_URL="https://api.nuget.org/v3-flatcontainer/microsoft.netcore.app.host.osx-arm64/6.0.32/microsoft.netcore.app.host.osx-arm64.6.0.32.nupkg"
APPHOST_SHA="9fa864b388fcf1345e96ad4ee9209e507e469b1a129b90565c6c27a6760989b2"
APPHOST_OFFSET=82874
APPHOST_PLACEHOLDER="c3ab8ff13720e8ad9047dd39466b3c8974e592c2fa383d4a3960714caef0c4f2"

sha256() { shasum -a 256 "$1" | awk '{print $1}'; }

# ---- 1. backup ------------------------------------------------------------
if [ ! -d "$APP.orig" ]; then
  echo "Backing up original app to: $APP.orig"
  cp -R "$APP" "$APP.orig"
fi

# ---- 2. arm64 .NET 6.0.32 runtime -----------------------------------------
echo "Downloading .NET 6.0.32 osx-arm64 runtime..."
curl -fL --retry 3 -o "$WORK/dotnet.tar.gz" "$DOTNET_URL"
if [ "$(sha256 "$WORK/dotnet.tar.gz")" != "$DOTNET_SHA" ]; then
  echo "ERROR: runtime tarball sha256 mismatch" >&2; exit 1
fi
mkdir -p "$WORK/rt"
tar -xzf "$WORK/dotnet.tar.gz" -C "$WORK/rt"
RTPACK="$WORK/rt/shared/Microsoft.NETCore.App/6.0.32"
HOSTFXR="$WORK/rt/host/fxr/6.0.32/libhostfxr.dylib"
if [ ! -f "$RTPACK/libcoreclr.dylib" ] || [ ! -f "$HOSTFXR" ]; then
  echo "ERROR: unexpected runtime tarball layout" >&2; exit 1
fi

echo "Replacing .NET runtime with arm64..."
cp -f "$RTPACK"/* "$MACOS"/
cp -f "$HOSTFXR" "$MACOS/libhostfxr.dylib"

# ---- 3. arm64 apphost ------------------------------------------------------
echo "Preparing arm64 apphost..."
curl -fL --retry 3 -o "$WORK/apphost.nupkg" "$APPHOST_URL"
if [ "$(sha256 "$WORK/apphost.nupkg")" != "$APPHOST_SHA" ]; then
  echo "ERROR: apphost nupkg sha256 mismatch" >&2; exit 1
fi
unzip -q -o "$WORK/apphost.nupkg" -d "$WORK/apphost_x" 2>/dev/null || \
  unzip -q -o "$WORK/apphost.nupkg" -d "$WORK/apphost_x"
TEMPLATE="$WORK/apphost_x/runtimes/osx-arm64/native/apphost"
chmod u+r "$TEMPLATE"
python3 - "$TEMPLATE" "$MACOS/Stardew Valley" "$APPHOST_OFFSET" "$APPHOST_PLACEHOLDER" <<'PY'
import sys
t = open(sys.argv[1], 'rb').read()
k = int(sys.argv[3]); ph = sys.argv[4].encode()
if t[k:k+len(ph)] != ph:
    sys.exit('ERROR: apphost template placeholder not found at expected offset')
name = b'Stardew Valley.dll'
out = t[:k] + name + b'\0' * (64 - len(name)) + t[k+64:]
open(sys.argv[2], 'wb').write(out)
PY
chmod +x "$MACOS/Stardew Valley"

# ---- 4. PE machine header of ReadyToRun DLLs -> ARM64 ----------------------
# x64 R2R images carry Machine=0x8664. Marking them 0xAA64 makes the CLR skip
# the x64 native code and JIT the IL instead (the IL itself is architecture-neutral).
echo "Patching PE machine type of ReadyToRun DLLs..."
patched=0
for f in "$MACOS"/*.dll; do
  m="$(xxd -p -l 2 -s 0x84 "$f")"
  if [ "$m" = "6486" ]; then
    printf '\xaa' | dd of="$f" bs=1 seek=133 conv=notrunc 2>/dev/null
    patched=$((patched + 1))
  fi
done
echo "  patched $patched DLL(s)"

# ---- 5. arm64 native libraries --------------------------------------------
for lib in libSDL2-2.0.0.dylib libSkiaSharp.dylib libopenal.1.dylib; do
  if [ ! -f "$REPO/libs/$lib" ]; then
    echo "ERROR: missing $REPO/libs/$lib" >&2; exit 1
  fi
  cp -f "$REPO/libs/$lib" "$MACOS/$lib"
done
# x86-only GOG Galaxy SDK and FAudio are not needed for single-player.
rm -f "$MACOS/libGalaxy64.dylib" "$MACOS/libGalaxyCSharpGlue.dylib" "$MACOS/libFAudio.0.dylib"

# ---- 6. re-sign ad-hoc -----------------------------------------------------
echo "Ad-hoc code signing..."
xattr -cr "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP"

# ---- 7. verify -------------------------------------------------------------
echo "Verification:"
echo "  Stardew Valley      : $(lipo -archs "$MACOS/Stardew Valley")"
for lib in libcoreclr.dylib libhostfxr.dylib libSDL2-2.0.0.dylib libSkiaSharp.dylib libopenal.1.dylib; do
  printf '  %-20s: %s\n' "$lib" "$(lipo -archs "$MACOS/$lib" 2>/dev/null || echo '?')"
done

echo
echo "Done. Launch with:  open \"$APP\""
echo "Original backup kept at: $APP.orig"
