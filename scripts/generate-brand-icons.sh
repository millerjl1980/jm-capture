#!/usr/bin/env bash
# Regenerates every app icon and in-app logo from branding/icons/*.svg.
# Needs: rsvg-convert (librsvg2-bin), convert (imagemagick), png2icns (icnsutils).
# Replace branding/icons/mark.svg (and tray.svg) with a real logo, run this,
# and commit the results.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
mark="$root/branding/icons/mark.svg"
tray="$root/branding/icons/tray.svg"
app="$root/apps/desktop-gpui"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

png() { rsvg-convert -w "$2" -h "$2" "$1" -o "$3"; }

png "$mark" 32 "$app/icons/32x32.png"
png "$mark" 128 "$app/icons/128x128.png"
png "$mark" 256 "$app/icons/128x128@2x.png"
png "$mark" 310 "$app/icons/Square310x310Logo.png"
png "$mark" 512 "$app/icons/icon.png"
png "$mark" 512 "$app/assets/dock-icon.png"

for size in 16 24 32 48 64 128 256; do png "$mark" "$size" "$work/ico-$size.png"; done
convert "$work"/ico-{16,24,32,48,64,128,256}.png "$app/icons/icon.ico"

for size in 16 32 48 128 256 512; do png "$mark" "$size" "$work/icns-$size.png"; done
png2icns "$app/icons/macos/icon.icns" "$work"/icns-{16,32,48,128,256,512}.png >/dev/null

for name in tray-default-icon tray-default-icon-instant tray-default-icon-screenshot tray-default-icon-studio; do
	png "$tray" 424 "$app/assets/tray/$name.png"
done

cp "$mark" "$app/assets/icons/logo-mark.svg"
# The wide logos keep their 103x40 canvas; the mark sits at the left edge.
for name in logo-full logo-full-dark; do
	{
		echo '<svg xmlns="http://www.w3.org/2000/svg" width="103" height="40" viewBox="0 0 103 40" fill="none">'
		sed -e '1d' -e '$d' "$mark"
		echo '</svg>'
	} > "$app/assets/icons/$name.svg"
done

# The onboarding wordmark: the mark centered on a 120x40 canvas.
{
	echo '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="40" viewBox="0 0 120 40" fill="none"><g transform="translate(40 0)">'
	sed -e '1d' -e '$d' "$mark"
	echo '</g></svg>'
} > "$app/assets/icons/wordmark.svg"

png "$mark" 96 "$work/installer-mark.png"
convert -size 164x314 xc:'#0F4C5C' "$work/installer-mark.png" -gravity center -geometry +0-30 -composite \
	BMP3:"$app/packaging/windows/nsis-sidebar.bmp"
png "$mark" 64 "$work/header-mark.png"
convert -size 332x126 xc:'#F4F7F8' "$work/header-mark.png" -gravity east -geometry +24+0 -composite \
	BMP3:"$app/packaging/windows/nsis-header.bmp"

echo "Brand icons regenerated from $mark"
