#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh --test --universal
out=build/universal
stage=$(mktemp -d "$out/package.XXXXXXXX")
ditto --noextattr --norsrc "$out/FFTranslator.app" "$stage/FFTranslator.app"
ln -s /Applications "$stage/Applications"
cp ../LICENSE "$stage/"
codesign --verify --strict --all-architectures "$stage/FFTranslator.app"
dmg="$out/FFTranslator-macOS-universal.dmg"
hdiutil create -ov -format UDZO -fs HFS+ -volname "FF Translator" -srcfolder "$stage" "$dmg"
hdiutil verify "$dmg"
shasum -a 256 "$dmg"
