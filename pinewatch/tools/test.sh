#!/usr/bin/env bash
# Usage: tools/test.sh [--full] [--visual]
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
full=false
visual=false
for arg in "$@"; do
    case "$arg" in
        --full) full=true ;;
        --visual) visual=true ;;
        *) echo "Usage: $0 [--full] [--visual]" >&2; exit 2 ;;
    esac
done
mkdir -p build/checks
touch build/.gdignore
# Godot can return zero even after a runtime script error. Keep logs and
# check both the exit status and the diagnostic stream.
run_check() {
    local log=build/checks/"$1".log
    shift
    if ! "$godot_bin" "$@" >"$log" 2>&1 || grep -Eq '(SCRIPT ERROR:|ERROR:|^FAIL[ :])' "$log"; then
        cat "$log" >&2
        exit 1
    fi
    tail -n 1 "$log"
}
run_check import --headless --import
run_check main --headless --check-only -s main.gd
for suite in routes rules save chains; do
    run_check "$suite" --headless -s "tests/$suite.gd"
done
if "$full" || "$visual"; then
    run_check bake --headless -s tools/bake.gd
    run_check models --headless -s tests/baked.gd
fi
if "$full"; then
    run_check campaign --headless -s tests/campaign.gd -- full
    run_check drills --headless -s tests/drills.gd
    run_check reel --headless -s tests/reel.gd -- --audit
fi
if "$visual"; then
    render_options=(--audio-driver Dummy --disable-vsync)
    run_check pixels "${render_options[@]}" --resolution 960x540 -s tests/baked.gd -- render
    mkdir -p build/checks/bosses build/checks/guide
    run_check guide "${render_options[@]}" --resolution 1104x621 -s tests/guide.gd -- "$PWD/build/checks/guide" --baked
    run_check bosses "${render_options[@]}" --resolution 1280x720 -s tests/bosses.gd -- "$PWD/build/checks/bosses" --baked
    for size in 1280x720 1600x720 1024x768; do
        dir="$PWD/build/checks/$size"
        mkdir -p "$dir"
        extra=()
        if [[ $size == 1600x720 ]]; then extra=(safe); fi
        run_check "$size" "${render_options[@]}" --resolution "$size" -s tests/touch.gd -- "$dir" --baked "${extra[@]}"
    done
fi
