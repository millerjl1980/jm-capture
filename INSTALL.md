# Installing JM Capture

JM Capture is a modified fork of [Cap](https://github.com/CapSoftware/Cap) (AGPLv3), built from source in this repo's GitHub Actions. Releases are on the [Releases page](https://github.com/millerjl1980/jm-capture/releases).

| File | For |
|---|---|
| `JM-Capture_<version>_amd64.deb` | Pop!_OS / Ubuntu 22.04 and newer (recommended on Linux) |
| `JM-Capture_<version>_amd64.AppImage` | Other Linux distributions; runs without installing |
| `JM-Capture_<version>_x64-setup.exe` | Windows 10/11 installer (unsigned) |
| `SHA256SUMS` | Checksums for all of the above |

The app has no account, no cloud and no auto-updater. To update, install the newer release over the old one.

## Pop!_OS / Ubuntu (.deb)

### Install

```bash
cd ~/Downloads
sha256sum --ignore-missing -c SHA256SUMS
sudo apt install ./JM-Capture_*_amd64.deb
```

`apt` pulls in the libraries it needs. The package adds **JM Capture** to the app menu (`/usr/share/applications/jm-capture.desktop`) with its icon, and the `jm-capture` command.

It can't be installed next to the official `cap` package (they share the `cap-cli` and `cap-muxer` helpers), so `apt` offers to remove `cap` if it's installed.

Optional: `sudo apt install gstreamer1.0-libav` so GNOME Videos can play the exported MP4s (VLC and `ffplay` play them without it).

### Update

Download the newer `.deb` and run the same `sudo apt install ./JM-Capture_*_amd64.deb`. Settings and recordings are kept.

**Coming from a test build?** Test builds made before the first release carried upstream's version number (0.6.x), which is higher than the fork's 0.1.0. Remove the test build first: `sudo apt remove jm-capture`, then install the release. Your recordings stay.

### Uninstall

```bash
sudo apt remove jm-capture
```

That removes the program and its menu entry. Your recordings and settings stay in your home folder. To remove them too:

```bash
rm -rf ~/.local/share/dev.justinmiller.capture ~/.cache/dev.justinmiller.capture
```

Exported videos in `~/Videos/JM Capture/` are never removed automatically.

## Other Linux (AppImage)

```bash
chmod +x JM-Capture_*_amd64.AppImage
./JM-Capture_*_amd64.AppImage
```

To update, replace the file with the newer one. To uninstall, delete the file (and the data folders listed above if you want). The AppImage doesn't add a menu entry by itself.

## Windows 10/11

### Install

1. Download `JM-Capture_<version>_x64-setup.exe`. Optional: check it in PowerShell with `Get-FileHash .\JM-Capture_*_x64-setup.exe` and compare with `SHA256SUMS`.
2. Run it. The installer is **not code-signed**, so Windows SmartScreen shows **"Windows protected your PC"**. Click **More info**, then **Run anyway**. (Your browser may also ask you to keep the download.)
3. Follow the installer. It installs for your user only (no admin prompt) into `%LOCALAPPDATA%\JM Capture` and adds **JM Capture** to the Start menu.

### Update

Download the newer installer and run it. It replaces the old version and keeps your settings and recordings. Close JM Capture first; the installer asks if it's still running.

### Uninstall

**Settings → Apps → Installed apps → JM Capture → Uninstall** (or Control Panel → Programs). The uninstaller removes the program and Start menu shortcut. Tick **Delete the application data** to also remove settings and recordings in `%APPDATA%\dev.justinmiller.capture` and `%LOCALAPPDATA%\dev.justinmiller.capture`. Exported videos in `Videos\JM Capture` are never removed automatically.

## Where things are

| | Linux | Windows |
|---|---|---|
| Recordings (`.cap` projects) | `~/.local/share/dev.justinmiller.capture/recordings` | `%APPDATA%\dev.justinmiller.capture\recordings` |
| Exported MP4s | `~/Videos/JM Capture/` | `Videos\JM Capture\` |

## Making a release (maintainer)

1. Bump `branding/VERSION` (plain `MAJOR.MINOR.PATCH`) on a branch, merge it into `jm/main`.
2. Tag the merge and push the tag. The tag must be `v` + the version, or the build stops:

   ```bash
   git checkout jm/main && git pull
   git tag v0.1.0 && git push origin v0.1.0
   ```

3. The **Release** workflow builds the Linux and Windows installers (about 45–60 minutes with a warm cache) and creates a **draft** release with them and `SHA256SUMS`.
4. Test the draft's files, then press **Publish release** on GitHub.

The committed `Cargo.toml` files keep upstream's version so upstream syncs stay clean; CI stamps `branding/VERSION` into them at build time (`scripts/stamp-fork-version.mjs`).
