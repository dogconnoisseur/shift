#!/usr/bin/env bash
# Build Control Shift for release. Run from anywhere:
#
#   tools/build.sh          build everything
#   tools/build.sh love     only the .love file
#   tools/build.sh web      .love + browser build (for itch.io)
#   tools/build.sh windows  .love + Windows build
#
# Output goes to dist/:
#   control-shift.love          runs with LÖVE installed (any OS)
#   control-shift-web.zip       upload to itch.io as "played in the browser"
#   control-shift-windows.zip   unzip and run ControlShift.exe
#
# Needs: zip, curl, unzip, and node/npx (for the web build).
set -euo pipefail

NAME="control-shift"
TITLE="Control Shift"
LOVE_VERSION="11.5"
LOVEJS_VERSION="11.4.1"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
CACHE="$DIST/.cache"
TARGET="${1:-all}"

mkdir -p "$DIST" "$CACHE"
cd "$ROOT"

check_levels() {
	# refuse to ship a level that can't be beaten
	if command -v luajit >/dev/null; then
		echo "==> checking every level is solvable"
		luajit tools/solve.lua >/dev/null || { echo "a level is unsolvable, run: luajit tools/solve.lua"; exit 1; }
	fi
}

build_love() {
	echo "==> building $NAME.love"
	[ -d shift-assets ] || { echo "shift-assets/ is missing, the game would have no art"; exit 1; }
	rm -f "$DIST/$NAME.love"
	# everything the game needs at runtime, nothing else
	zip -9 -q -r "$DIST/$NAME.love" main.lua conf.lua src lib shift-assets LICENSE ASSETS-LICENSE \
		-x "shift-assets/.git/*" "*.DS_Store" "*.aseprite" "*.ase"
	echo "    $(du -h "$DIST/$NAME.love" | cut -f1)  dist/$NAME.love"
}

build_web() {
	echo "==> building web version (love.js $LOVEJS_VERSION)"
	local out="$DIST/web"
	rm -rf "$out" "$DIST/$NAME-web.zip"
	# -c: compatibility mode, works on itch.io without special server headers
	npx --yes "love.js@$LOVEJS_VERSION" -c -t "$TITLE" -m 67108864 "$DIST/$NAME.love" "$out"

	# Strip love.js's demo page down to just the game, so it fills the
	# itch.io frame: no heading/footer; the loading screen uses the game's
	# colours and says "Control Shift ... Made with LÖVE".
	cat >"$out/theme/love.css" <<'CSS'
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #241d40; }
h1, footer { display: none; }
/* The game canvas fills the frame exactly. love.js sizes the game window from
   this CSS size, so it must be whole pixels (100vw/100vh are), and the game
   letterboxes itself (src/screen.lua): 1:1 in an 800x600 frame, scaled up in
   fullscreen. highdpi in conf.lua makes it render at the real screen
   resolution on 125%/150% displays. */
#canvas {
	position: absolute; inset: 0;
	width: 100vw !important; height: 100vh !important;
	display: block; visibility: hidden; border: 0 none; padding: 0;
}
#loadingCanvas {
	position: absolute; inset: 0; display: block;
	width: 100vw !important; height: 100vh !important; object-fit: contain;
}
CSS
	sed -i \
		-e 's/rgb(142, 195, 227)/rgb(68, 56, 122)/' \
		-e 's/rgb( 11, 86, 117 )/rgb(255, 236, 240)/' \
		-e 's/"Powered By Emscripten\."/"Control Shift"/' \
		-e 's/"Powered By LÖVE\."/"Made with LÖVE"/' \
		"$out/index.html"
	rm -f "$out/theme/bg.png"

	# itch.io wants index.html at the top level of the zip
	(cd "$out" && zip -9 -q -r "$DIST/$NAME-web.zip" .)
	echo "    $(du -h "$DIST/$NAME-web.zip" | cut -f1)  dist/$NAME-web.zip"
}

build_windows() {
	echo "==> building Windows version (LÖVE $LOVE_VERSION)"
	local zipname="love-$LOVE_VERSION-win64.zip"
	if [ ! -f "$CACHE/$zipname" ]; then
		echo "    downloading $zipname"
		curl -fsSL -o "$CACHE/$zipname" "https://github.com/love2d/love/releases/download/$LOVE_VERSION/$zipname"
	fi
	local work="$CACHE/win"
	rm -rf "$work" "$DIST/$NAME-windows.zip"
	mkdir -p "$work"
	unzip -q "$CACHE/$zipname" -d "$work"
	local lovedir
	lovedir="$(find "$work" -maxdepth 1 -mindepth 1 -type d | head -n1)"

	local pkg="$work/ControlShift"
	mkdir -p "$pkg"
	# a fused exe is just love.exe with the .love appended
	cat "$lovedir/love.exe" "$DIST/$NAME.love" >"$pkg/ControlShift.exe"
	cp "$lovedir"/*.dll "$pkg/"
	cp "$lovedir/license.txt" "$pkg/love-license.txt"
	cp LICENSE ASSETS-LICENSE "$pkg/"
	(cd "$work" && zip -9 -q -r "$DIST/$NAME-windows.zip" ControlShift)
	echo "    $(du -h "$DIST/$NAME-windows.zip" | cut -f1)  dist/$NAME-windows.zip"
}

check_levels
build_love
case "$TARGET" in
	love) ;;
	web) build_web ;;
	windows) build_windows ;;
	all) build_web; build_windows ;;
	*) echo "unknown target: $TARGET (use love, web, windows or all)"; exit 1 ;;
esac
echo "==> done, files are in dist/"
