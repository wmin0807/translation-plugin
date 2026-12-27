#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

native=$(uname -m)
out=build
run_tests=false
for option in "$@"; do
    case "$option" in
        --test) run_tests=true ;;
        --universal) out=build/universal ;;
        *) echo "Usage: $0 [--test] [--universal]" >&2; exit 2 ;;
    esac
done
app="$out/FFTranslator.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
compile() {
    local arch="$1"
    shift
    xcrun swiftc -swift-version 5 -target "$arch-apple-macosx14.0" \
        -module-cache-path "${TMPDIR:-/tmp}/FFTranslator-ModuleCache" \
        -file-prefix-map "$PWD"=. "$@"
}

if $run_tests; then
    compile "$native" Translation.swift Tests/TranslationTests.swift -o build/TranslationTests
    build/TranslationTests
fi

binary="$app/Contents/MacOS/FFTranslator"
sources=(Translation.swift Desktop.swift Views.swift)
if [[ "$out" == build/universal ]]; then
    for arch in arm64 x86_64; do
        compile "$arch" -O "${sources[@]}" -o "$out/$arch"
    done
    xcrun lipo -create "$out/arm64" "$out/x86_64" -output "$binary"
    xcrun lipo "$binary" -verify_arch arm64 x86_64
else
    compile "$native" -O "${sources[@]}" -o "$binary"
fi
cp Info.plist "$app/Contents/"
cp ../core.js ../LICENSE "$app/Contents/Resources/"
mkdir -p build/FF.iconset
for size in 16 32 128; do
    cp "../icons/icon-$size.png" "build/FF.iconset/icon_${size}x${size}.png"
done
icon="build/FF.icns"
if [[ ! -f "$icon" || ../icons/icon-128.png -nt "$icon" || ../icons/icon-32.png -nt "$icon" || ../icons/icon-16.png -nt "$icon" ]]; then
    iconutil -c icns build/FF.iconset -o "$icon"
fi
cp "$icon" "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
echo "$PWD/$app"
