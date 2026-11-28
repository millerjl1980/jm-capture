#!/usr/bin/env bash
# JM Capture: system packages to build and run the desktop app on Ubuntu-based
# distros (Ubuntu 22.04/24.04, Pop!_OS 22.04/24.04). Mirrors upstream's CI list
# in .github/actions/install-desktop-deps/action.yml. On 22.04, building also
# needs scripts/stage-pipewire-headers.sh (its PipeWire headers are too old).
#
# Do NOT add ffmpeg or libav*/libsw* -dev packages: the build links FFmpeg 7
# from the native-deps bundle that `bun run cap-setup` downloads, and the
# system FFmpeg 6 headers make the linker pick the wrong sonames.
set -euo pipefail

build_packages=(
	build-essential pkg-config curl wget file unzip zstd patchelf
	clang libclang-dev cmake
	libssl-dev libdbus-1-dev libudev-dev libxdo-dev
	libpipewire-0.3-dev libspa-0.2-dev
	libasound2-dev libasound2-plugins pulseaudio-utils
	libx11-dev libx11-xcb-dev libxrandr-dev libxfixes-dev libxext-dev
	libxcb1-dev libxcb-randr0-dev libxcb-shm0-dev libxcb-xfixes0-dev
	libwayland-dev libxkbcommon-dev libxkbcommon-x11-dev
	libfontconfig1-dev libfreetype-dev libvulkan-dev libva-dev libgl-dev
	libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev
	rpm cpio libarchive-tools dpkg-dev
)

runtime_packages=(
	pipewire wireplumber
	xdg-desktop-portal xdg-utils
	libvulkan1 mesa-vulkan-drivers
)

if [[ "${1:-}" == "--runtime-only" ]]; then
	packages=("${runtime_packages[@]}")
else
	packages=("${build_packages[@]}" "${runtime_packages[@]}")
fi

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${packages[@]}"

echo
echo "Desktop session: ${XDG_CURRENT_DESKTOP:-unknown} / ${XDG_SESSION_TYPE:-unknown}"
