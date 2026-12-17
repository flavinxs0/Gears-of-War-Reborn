#!/usr/bin/env bash
# Linux/ARM64 adaptation of tools/build-apk.sh. Requires build-android-linux.sh first.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/android-sdk}}"
BT="$SDK/build-tools/36.0.0"
NDK="$SDK/ndk/27.2.12479018"
JAR="$SDK/platforms/android-34/android.jar"
GAME="${XPORT_GAME:-gears_of_war}"
BUILD="$ROOT/build/arm64-$GAME"
OUT="${XPORT_APK_BUILD_DIR:-$ROOT/build/apk-$GAME}"
NAME="${XPORT_APK_NAME:-xport-$GAME}"
MANIFEST="$ROOT/android/AndroidManifest.xml"
LABEL="$(sed -n 's/^set(XPORT_APP_LABEL "\(.*\)")/\1/p' "$ROOT/games/$GAME/game.cmake")"
LABEL="${LABEL:-$GAME}"
VERSION="$(sed -n 's/.*android:versionName="\([^"]*\)".*/\1/p' "$MANIFEST")"
APK_OUTPUT="${XPORT_APK_OUTPUT_FILE:-$ROOT/build/$NAME-$VERSION.apk}"
TURNIP="$ROOT/third_party/turnip/v26.0.0-R8/vulkan.ad07xx.so"
HOOKS="$BUILD/third_party/libadrenotools/src/hook"
STRIP="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip"

for f in "$BT/aapt2" "$BT/d8" "$BT/zipalign" "$BT/apksigner" "$JAR" "$STRIP" "$BUILD/libgame.so"; do
  [[ -e "$f" ]] || { echo "Missing APK build input/tool: $f" >&2; exit 2; }
done
[[ -n "$VERSION" ]] || { echo "Could not read android:versionName from $MANIFEST" >&2; exit 2; }
[[ ! -e "$OUT" ]] || { echo "Staging already exists; preserved: $OUT" >&2; exit 3; }
[[ ! -e "$APK_OUTPUT" ]] || { echo "APK already exists; preserved: $APK_OUTPUT" >&2; exit 3; }
mkdir -p "$OUT/classes" "$OUT/dex" "$OUT/lib/arm64-v8a" "$(dirname "$APK_OUTPUT")"
sed "s|android:label=\"[^\"]*\"|android:label=\"$LABEL\"|" "$MANIFEST" > "$OUT/AndroidManifest.xml"
if [[ "${XPORT_DEBUGGABLE:-0}" != 1 && "${VALIDATION:-0}" != 1 && "${GFXR:-0}" != 1 ]]; then
  sed -i 's|android:debuggable="true"|android:debuggable="false"|; s|^ *<activity$|        <profileable android:shell="true" />\n        <activity|' "$OUT/AndroidManifest.xml"
  grep -q '<profileable android:shell="true" />' "$OUT/AndroidManifest.xml" || { echo "manifest: failed to add profileable" >&2; exit 1; }
fi

(cd "$ROOT/android/src" && javac -source 8 -target 8 -bootclasspath "$JAR" -nowarn -Xlint:-options \
  -d "$OUT/classes" $(find . -name '*.java'))
(cd "$OUT/classes" && "$BT/d8" --release --min-api 29 --lib "$JAR" --output "$OUT/dex" $(find . -name '*.class'))
ICON_RES="$ROOT/games/$GAME/LAUNCHER/res"
[[ -d "$ICON_RES" ]] || ICON_RES="$ROOT/LAUNCHER/res"
"$BT/aapt2" compile --dir "$ICON_RES" -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" --manifest "$OUT/AndroidManifest.xml" -I "$JAR" "$OUT/res.zip" \
  --min-sdk-version 29 --target-sdk-version 34 --rename-manifest-package "com.xport.$GAME"
"$STRIP" --strip-debug -o "$OUT/lib/arm64-v8a/libgame.so" "$BUILD/libgame.so"
LAYERS=()
[[ -f "$TURNIP" ]] && LAYERS+=("$TURNIP")
for hook in hook_impl main_hook file_redirect_hook gsl_alloc_hook; do
  [[ -f "$HOOKS/lib$hook.so" ]] && LAYERS+=("$HOOKS/lib$hook.so")
done
DXC="$ROOT/build/dxc/libdxcompiler.so"
[[ -f "$DXC" ]] && LAYERS+=("$DXC") || echo "Aviso: DXC Android não compilado; o APK ainda funciona com shaders da cache."
LAUNCHER="$ROOT/LAUNCHER"
UI_FONT="$ROOT/third_party/xenia-gpu/third_party/imgui/misc/fonts/Roboto-Medium.ttf"
GAME_BG="$ROOT/games/$GAME/LAUNCHER/FONDO.png"
[[ -f "$GAME_BG" ]] || GAME_BG=""
python3 - "$ROOT" "$OUT" "$LAUNCHER" "$UI_FONT" "$GAME_BG" "${LAYERS[@]}" <<'PY'
import sys, zipfile, os, re
root, out, launcher, ui_font, game_bg = sys.argv[1:6]
layers = sys.argv[6:]
def path_pattern(path):
    parts = [re.escape(p.encode()) for p in re.split(r"[\\/]+", path) if p]
    return re.compile(rb"[\\/]+".join(parts), re.IGNORECASE)
folders = [p for p in (root, os.path.dirname(root.rstrip("/\\"))) if len(re.split(r"[\\/]+", p.strip("/\\"))) > 1]
patterns = [path_pattern(p) for p in folders]
def relative(match):
    n = len(match.group(0))
    return b"./" * (n // 2) + b"/" * (n % 2)
def library(path):
    data = open(path, "rb").read()
    for pattern in patterns:
        data = pattern.sub(relative, data)
    return data
with zipfile.ZipFile(os.path.join(out, "base.apk"), "a", zipfile.ZIP_DEFLATED) as apk:
    apk.write(os.path.join(out, "dex", "classes.dex"), "classes.dex")
    for path in [os.path.join(out, "lib", "arm64-v8a", "libgame.so"), *layers]:
        apk.writestr("lib/arm64-v8a/" + os.path.basename(path), library(path))
    mali = game_bg or os.path.join(launcher, "FONDO DE MALI.png")
    adreno = game_bg or os.path.join(launcher, "FONDO DE ADRENO.png")
    apk.write(mali, "assets/launcher/bg_mali.png", zipfile.ZIP_STORED)
    apk.write(adreno, "assets/launcher/bg_adreno.png", zipfile.ZIP_STORED)
    apk.write(ui_font, "assets/launcher/Roboto-Medium.ttf")
PY

mkdir -p "$HOME/.android"
if [[ ! -s "$HOME/.android/debug.keystore" ]]; then
  keytool -genkeypair -keystore "$HOME/.android/debug.keystore" -storepass android -keypass android \
    -alias androiddebugkey -dname 'CN=Android Debug,O=Android,C=US' -validity 10000 -keyalg RSA -keysize 2048 >/dev/null 2>&1
fi
"$BT/zipalign" -f -p 4 "$OUT/base.apk" "$OUT/aligned.apk"
"$BT/apksigner" sign --ks "$HOME/.android/debug.keystore" --ks-pass pass:android --key-pass pass:android \
  --out "$OUT/$NAME.apk" "$OUT/aligned.apk"
"$BT/apksigner" verify --verbose "$OUT/$NAME.apk"
cp "$OUT/$NAME.apk" "$APK_OUTPUT"
ls -lh "$OUT/$NAME.apk" "$APK_OUTPUT"
