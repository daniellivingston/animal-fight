#!/bin/sh
# Downloads the WebRTC GDExtension that online play needs on desktop, Android and
# iOS (the Web build uses the browser's own WebRTC) into addons/webrtc_native.
# It's about 90 MB for all platforms, so it isn't committed.
set -eu

VERSION=1.2.2-stable
SHA256=98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5
URL="https://github.com/godotengine/webrtc-native/releases/download/$VERSION/godot-extension-webrtc_native.zip"

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fL --retry 3 -o "$tmp/webrtc.zip" "$URL"
if command -v sha256sum >/dev/null; then
	actual=$(sha256sum "$tmp/webrtc.zip" | cut -d ' ' -f 1)
else
	actual=$(shasum -a 256 "$tmp/webrtc.zip" | cut -d ' ' -f 1)
fi
if [ "$actual" != "$SHA256" ]; then
	echo "Checksum mismatch: expected $SHA256, got $actual" >&2
	exit 1
fi
unzip -q -o "$tmp/webrtc.zip" -d "$root"
echo "Installed webrtc-native $VERSION in addons/webrtc_native. Restart the editor to load it."
