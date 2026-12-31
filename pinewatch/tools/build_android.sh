#!/usr/bin/env bash
# Use the Godot release template for both signing types.
set -euo pipefail
cd "$(dirname "$0")/.."
kind=${1:---trial}
godot_bin=${GODOT_BIN:-godot}
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
if [[ -n "$sdk" ]]; then
    tools_dir=${ANDROID_BUILD_TOOLS:-$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)}
    export PATH="$tools_dir:$sdk/platform-tools:$PATH"
fi
for exe in "$godot_bin" java keytool apksigner zipalign aapt python3; do
    command -v "$exe" >/dev/null || { echo "Missing $exe" >&2; exit 1; }
done
case "$kind" in
    --trial)
        # A strictly local, disposable key. Never use the test key for distribution.
        trial_dir=${PINEWATCH_TRIAL_DIRECTORY:-"${XDG_DATA_HOME:-$HOME/.local/share}/pinewatch-test"}
        umask 077
        mkdir -p "$trial_dir"
        trial_key="$trial_dir/debug.keystore"
        if [[ ! -s "$trial_key" ]]; then
            keytool -genkeypair -keystore "$trial_key" -alias androiddebugkey \
                -keyalg RSA -keysize 2048 -validity 10000 -storepass android \
                -keypass android -dname "CN=Pinewatch Testing, OU=Local Development" -noprompt
        fi
        export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$trial_key"
        export GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey
        export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
        ;;
    --release)
        : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?Set a private signing key path outside the project}"
        : "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?Set the alias}"
        : "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?Set the signing password}"
        if [[ "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" == androiddebugkey ]]; then
            echo "Use --trial for debug certificates" >&2
            exit 1
        fi
        ;;
    *)
        echo "Usage: $0 --trial | --release" >&2
        exit 2
esac
mkdir -p build
touch build/.gdignore
apk="build/Pinewatch-0.10.0-${kind#--}.apk"
# A first import makes the art and font files available to the generators.
# Refresh Godot's file index after baking so dynamic resources ship as well.
"$godot_bin" --headless --import
"$godot_bin" --headless -s tools/bake.gd
"$godot_bin" --headless --import
"$godot_bin" --headless -s tests/baked.gd
"$godot_bin" --headless --export-release Android "$apk"
python3 tools/verify_apk.py "$apk"
