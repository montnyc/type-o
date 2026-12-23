#!/bin/zsh
# Builds "Type O.app" next to this script. Run it as often as you like: ./make_app.sh
# It works in a temporary folder and replaces the old app only when the new one has passed every check.
emulate -L zsh
set -eu
set -o pipefail

NAME="Type O"
BUNDLE_ID="com.typeo.app"
VERSION="0.1.0"

stop() { print -u2 -- "make_app: $1"; exit 1 }
say() { print -- "make_app: $1" }

ROOT="${0:A:h}"
APP="$ROOT/$NAME.app"
cd "$ROOT"
export PATH="$PATH:$HOME/.blood/bin"

[[ "$(uname -s)" == Darwin ]] || stop "this script needs a Mac."
[[ -f package.blood ]] || stop "package.blood is not beside this script. Keep them together."
command -v blood >/dev/null || stop "blood was not found. Install Blood 0.0.20 from https://blood-lang.org, then try again."
for tool in sips iconutil codesign plutil vtool perl; do
    command -v $tool >/dev/null || stop "$tool was not found. Run: xcode-select --install"
done
if [[ -e "$APP" ]]; then
    was="$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist" 2>/dev/null || true)"
    [[ "$was" == "$BUNDLE_ID" ]] || stop "\"$NAME.app\" here is something else. Move it away first."
fi

TMP="$(mktemp -d "${${TMPDIR:-/tmp}%/}/typeo-app.XXXXXX")" || stop "no temporary folder could be made."
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

NEW="$TMP/$NAME.app"
BIN="$NEW/Contents/MacOS/typeo"
mkdir -p "$NEW/Contents/MacOS" "$NEW/Contents/Resources" "$TMP/icon.iconset" "$TMP/home/notes"

# Plays a script in a hidden window with throwaway notes, from an unrelated folder. 30 seconds at most.
hidden() {
    ( cd / && env -u TYPEO_SHOW -u TYPEO_SIZE TYPEO_DIR="$TMP/home" TYPEO_SCRIPT="$1" \
        perl -e 'alarm 30; exec { $ARGV[0] } @ARGV or die "it did not start: $!\n"' "$BIN" )
}

say "building"
blood build typeo.main --release -o "$BIN" || stop "the build failed. The reason is above."
[[ -x "$BIN" ]] || stop "the build made no program."

outside="$(otool -L "$BIN" | tail -n +2 | awk '{print $1}' | grep -vE '^(/System/Library/|/usr/lib/)' || true)"
[[ -z "$outside" ]] || stop "the program needs files that other Macs do not have: $outside"
MIN_OS="$(vtool -show-build "$BIN" | awk '$1 == "minos" { print $2; exit }')"
[[ "$MIN_OS" == <->.<->* ]] || stop "the oldest macOS the program runs on could not be read."

say "drawing the icon"
print -r -- "icon $TMP/icon.png
quit" > "$TMP/icon.txt"
hidden "$TMP/icon.txt" || stop "the app failed while drawing its icon."
[[ -s "$TMP/icon.png" ]] || stop "the app drew no icon."
[[ "$(sips -g pixelWidth "$TMP/icon.png" | awk '/pixelWidth/ { print $2 }')" == 1024 ]] || stop "the icon is not 1024 pixels wide."
for points in 16 32 128 256 512; do
    for scale in 1 2; do
        side=$(( points * scale ))
        file="$TMP/icon.iconset/icon_${points}x${points}"
        [[ $scale == 2 ]] && file+="@2x"
        sips -z $side $side "$TMP/icon.png" --out "$file.png" >/dev/null || stop "the $side-pixel icon could not be made."
    done
done
iconutil -c icns "$TMP/icon.iconset" -o "$NEW/Contents/Resources/TypeO.icns" || stop "the icon file could not be made."

cat > "$NEW/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleName</key><string>$NAME</string>
    <key>CFBundleDisplayName</key><string>$NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>typeo</string>
    <key>CFBundleIconFile</key><string>TypeO</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>$MIN_OS</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
    <key>NSRequiresAquaSystemAppearance</key><false/>
    <key>NSDocumentsFolderUsageDescription</key><string>$NAME keeps your notes as plain files in Documents.</string>
</dict>
</plist>
PLIST
plutil -lint "$NEW/Contents/Info.plist" >/dev/null || stop "Info.plist is not valid."

say "signing for this Mac"
xattr -cr "$NEW"
codesign --force --sign - --identifier "$BUNDLE_ID" "$NEW" 2>"$TMP/sign.txt" || { cat "$TMP/sign.txt" >&2; stop "signing failed." }
codesign --verify --deep --strict "$NEW" || stop "the signature is not valid."

say "starting it once, hidden"
print -r -- "frames
quit" > "$TMP/check.txt"
hidden "$TMP/check.txt" 2>"$TMP/check.log" || { cat "$TMP/check.log" >&2; stop "the finished app does not start." }
grep -q "frames in" "$TMP/check.log" || stop "the finished app started but drew nothing."

if [[ -e "$APP" ]]; then mv "$APP" "$TMP/old.app" || stop "the old app could not be moved."; fi
if ! mv "$NEW" "$APP"; then
    [[ -e "$TMP/old.app" ]] && mv "$TMP/old.app" "$APP"
    stop "the new app could not be put in place. The old one is back."
fi
say "done: $NAME.app ($(du -sh "$APP" | awk '{print $1}'), macOS $MIN_OS or later)"
