#!/usr/bin/env bash
# build.sh — build the app (libg80app, spec 20 of g80-platform).
#   ./build.sh          target: build/<id>/{app.json,bin/<id>,data/icon.png}  (i686 for the car; xlink + symcheck)
#   ./build.sh host     host:   build/host/<id>/<id>  (ASan/UBSan; runs headless for test.sh)
#   ./build.sh all      both
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
G80_PLATFORM="${G80_PLATFORM:-$D/../g80-platform}"
G80_SAFETY="${G80_SAFETY:-$D/../g80-safety}"
# shellcheck source=../g80-platform/tools/toolchain.sh
source "$G80_PLATFORM/tools/toolchain.sh"
SDK="$G80_PLATFORM/sdk/c"
APP="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$D/app.json")"
SRCS=(hello)          # .c files of the app (without .c); tools/new_app.py renames hello -> <id>
what="${1:-target}"

build_target() {
    local out="$D/build/$APP" objs=() s
    [ -f "$G80_PLATFORM/build/sdk/libg80app.a" ] || "$G80_PLATFORM/build.sh"
    [ -f "$G80_SAFETY/build/target/libg80safety.a" ] || "$G80_SAFETY/build.sh" target
    mkdir -p "$out/obj" "$out/bin" "$out/data"
    for s in "${SRCS[@]}"; do
        xcc -c "$D/$s.c" -I"$D" $("$SDK/flags.sh" target-cflags) $("$G80_SAFETY/flags.sh" target-cflags) -o "$out/obj/$s.o"
        objs+=("$out/obj/$s.o")
    done
    # shellcheck disable=SC2046
    xlink "$out/bin/$APP.tmp" "${objs[@]}" "$("$G80_SAFETY/flags.sh" target-lib)" "$("$SDK/flags.sh" target-lib)" -- $("$SDK/flags.sh" target-xlibs)
    mv -f "$out/bin/$APP.tmp" "$out/bin/$APP"
    rm -rf "$out/obj"
    cp "$D/app.json" "$out/app.json"
    cp "$D/data/icon.png" "$out/data/icon.png"
    echo "NEEDED: $(elf_needed "$out/bin/$APP" | tr '\n' ' ')"
    echo "target: $out/bin/$APP ($(wc -c < "$out/bin/$APP") bytes)"
}

build_host() {
    local out="$D/build/host/$APP" srcs=() s
    [ -f "$G80_PLATFORM/build/host/sdk/libg80app.a" ] || "$G80_PLATFORM/build.sh"
    [ -f "$G80_SAFETY/build/host/libg80safety.a" ] || "$G80_SAFETY/build.sh" host
    mkdir -p "$out"
    for s in "${SRCS[@]}"; do srcs+=("$D/$s.c"); done
    # shellcheck disable=SC2046
    hcc -I"$D" -o "$out/$APP" "${srcs[@]}" "$("$G80_SAFETY/flags.sh" host-lib)" \
        $("$G80_SAFETY/flags.sh" host-cflags) $("$SDK/flags.sh" host-cflags) $("$SDK/flags.sh" host-libs)
    echo "host: $out/$APP"
}

case "$what" in
    target) build_target ;;
    host) build_host ;;
    all) build_host; build_target ;;
    *) echo "usage: build.sh [target|host|all]" >&2; exit 2 ;;
esac
