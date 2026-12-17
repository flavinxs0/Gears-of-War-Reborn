#!/usr/bin/env bash
# Linux/ARM64 adaptation of tools/build-android.sh for the GearsRecomp Android target.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/android-sdk}}"
NDK="$SDK/ndk/27.2.12479018"
CM="$SDK/cmake/3.31.6/bin/cmake"
NINJA="$SDK/cmake/3.31.6/bin/ninja"
GAME="${XPORT_GAME:-gears_of_war}"
BUILD="$ROOT/build/arm64-$GAME"

for f in "$CM" "$NINJA" "$NDK/build/cmake/android.toolchain.cmake"; do
  [[ -e "$f" ]] || { echo "Missing Android build component: $f" >&2; exit 2; }
done

python3 "$ROOT/tools/gen_stubs.py"
"$CM" -S "$ROOT" -B "$BUILD" -G Ninja \
  -DCMAKE_MAKE_PROGRAM="$NINJA" \
  -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
  -DCMAKE_ANDROID_NDK="$NDK" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 -DANDROID_STL=c++_static \
  -DCMAKE_BUILD_TYPE=Release -DXPORT_SNAPDRAGON=OFF -DXPORT_GAME="$GAME"
"$CM" --build "$BUILD" --target xportapp -j "${JOBS:-4}"
file "$BUILD/libgame.so"
ls -lh "$BUILD/libgame.so"
