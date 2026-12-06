# JM Capture test builds

How to install a sandbox test build on Pop!_OS and what to check for each phase. Report results back in the Claude Code session (pass/fail per line, plus anything odd).

## Before you start

Note your session type, it changes how capture works:

```bash
echo "$XDG_CURRENT_DESKTOP / $XDG_SESSION_TYPE"
cat /etc/os-release | grep PRETTY_NAME
```

## Phase 3: release installers

Test the files from the **draft release** (GitHub → Releases → *JM Capture 0.1.0* draft → Assets), not a workflow artifact. Report pass/fail per line.

### Pop!_OS

The Phase 2 test build is version 0.6.3, newer than the release's 0.1.0, so remove it first (recordings stay):

```bash
sudo apt remove jm-capture
cd ~/Downloads
sha256sum --ignore-missing -c SHA256SUMS
sudo apt install ./JM-Capture_0.1.0_amd64.deb
```

1. [ ] `apt` installs without errors; **JM Capture** with the JM icon is in the app menu.
2. [ ] About / Settings shows version **0.1.0**.
3. [ ] Quick smoke test: one region recording with webcam + mic, export, the MP4 lands in `~/Videos/JM Capture/` and plays.
4. [ ] Your Phase 2 recordings are still in the recordings list.
5. [ ] Optional: `chmod +x JM-Capture_0.1.0_amd64.AppImage && ./JM-Capture_0.1.0_amd64.AppImage` launches.
6. [ ] `sudo apt remove jm-capture`: menu entry and `/usr/bin/jm-capture` are gone (`ls /usr/bin/jm-capture /usr/share/applications/jm-capture.desktop` → not found); `~/.local/share/dev.justinmiller.capture` is still there. Reinstall afterwards to keep using it.

### Windows 11

1. [ ] Download `JM-Capture_0.1.0_x64-setup.exe`. SmartScreen warns; **More info → Run anyway** installs without an admin prompt.
2. [ ] **JM Capture** is in the Start menu with the JM icon and launches; no sign-in screen.
3. [ ] Record full screen + webcam + mic (or without webcam if none), export; the MP4 lands in `Videos\JM Capture\` and plays.
4. [ ] Run the installer again: it updates in place (asks to close the app if running).
5. [ ] Settings → Apps → JM Capture → Uninstall, tick **Delete the application data**: the Start menu entry, `%LOCALAPPDATA%\JM Capture` and `%APPDATA%\dev.justinmiller.capture` are gone.

Your PC has no working GPU, so expect software encoding (higher CPU); note if recording or export fails outright.

## Phase 2: JM Capture (rebranded, no cloud)

### Install

The package is now called `jm-capture` and can't sit next to the stock `cap` package, so remove the Phase 1 build first. Your Phase 1 recordings in `~/.local/share/so.cap.desktop` are left alone; JM Capture won't see them.

```bash
sudo apt remove cap
cd ~/Downloads
unzip linux-packages-*.zip -d jm-capture-p2 && cd jm-capture-p2
sha256sum -c SHA256SUMS
sudo apt install ./JM-Capture_*_amd64.deb
```

Launch **JM Capture** from the app menu, or `jm-capture 2>&1 | tee ~/jm-capture-test.log` from a terminal.

### Checklist

1. [ ] App menu shows **JM Capture** with the JM icon; the window title, dock/taskbar entry and dialogs say JM Capture, not Cap.
2. [ ] No sign-in screen, no "Upgrade to Pro", no license page. Settings sidebar has no profile row and no Integrations / Plan & license / Feedback / Changelog pages.
3. [ ] Only **Studio** and **Screenshot** modes are offered (no Instant).
4. [ ] Help → Check for Update (or Settings → Check for updates) says to download releases from GitHub, and nothing downloads.
5. [ ] **Full screen**: the hint names the stop key. Start/stop with Ctrl+Shift+F9 (hold Fn if needed). Then set a different key under Settings → Shortcuts → Stop recording (e.g. Ctrl+Shift+R), and check the hint shows it and it starts/stops the recording.
6. [ ] **Window** and **region** recordings with webcam and mic, as in Phase 1.
7. [ ] Export to MP4: no Save dialog; the file appears in `~/Videos/JM Capture/` named like `20261128-132300-terminal-window.mp4`, and plays.
8. [ ] Recordings are under `~/.local/share/dev.justinmiller.capture/recordings`.
9. [ ] **Offline**: turn off Wi-Fi/ethernet (or run `unshare -rn jm-capture` if you have unprivileged user namespaces), then record, edit and export once. Everything works and no error mentions the network.

### Uninstall

```bash
sudo apt remove jm-capture
rm -rf ~/.local/share/dev.justinmiller.capture ~/.cache/dev.justinmiller.capture   # optional
```

## Phase 1: stock (not rebranded) build

This is upstream Cap built from source, unchanged. It is still named **Cap**, uses the `so.cap.desktop` data folder, and still talks to cap.so (updater, telemetry, sign-in prompts). Phase 2 removes all of that.

- If the app offers an update, **decline it**. Accepting would install official Cap over the test build.
- Skip any sign-in prompt; local recording works without an account.
- If you have official Cap installed, this package replaces it (same `cap` package name).
- Built on Ubuntu 22.04 in GitHub Actions (glibc 2.35), so it runs on Pop!_OS 22.04 and newer.

### Install

Download the `linux-packages-<sha>` artifact from the workflow run (GitHub → Actions → **Linux test build** → the run → **Artifacts**). It's a zip holding the `.deb`, the AppImage and `SHA256SUMS`.

```bash
cd ~/Downloads
unzip linux-packages-*.zip -d jm-capture-test && cd jm-capture-test
sha256sum -c SHA256SUMS
sudo apt install ./Cap_*_amd64.deb      # apt pulls in the runtime dependencies
```

AppImage alternative (no install): `chmod +x Cap_*.AppImage && ./Cap_*.AppImage`.

Launch it from the app menu (search "Cap") or run `Cap` from a terminal to see logs. For more detail: `RUST_LOG=cap_gpui=debug Cap`.

### Checklist

1. [ ] App launches and the main recording window appears.
2. [ ] **Full screen**: pick a display. All Cap windows hide; press and release **Ctrl+Shift+F9** to start, record ~15 s, press it again to stop. If F9 is a media key on your keyboard, hold Fn too. (On Wayland a system screen-share picker appears first.)
3. [ ] **Window**: pick a single window (e.g. Brave). Record ~15 s, stop.
4. [ ] **Region/area**: select part of a browser window. Same Ctrl+Shift+F9 start/stop as full screen.
5. [ ] **Webcam**: turn the camera on; the camera bubble appears and shows in the recording.
6. [ ] **Mic**: pick your microphone; talk during a recording; audio is in the file.
7. [ ] **System audio** (optional): play a YouTube clip during a recording; is it captured?
8. [ ] Recordings show up in the app's recordings list and open in the editor.
9. [ ] Export one recording to MP4 and play it in another player (VLC/`ffplay`; GNOME Videos needs `sudo apt install gstreamer1.0-libav`). If no Save dialog appears, the file is in `<recording>.cap/output/`.
10. [ ] Files are under `~/.local/share/so.cap.desktop/recordings`.

If something fails, the log is the most useful thing to send: run `Cap 2>&1 | tee ~/cap-test.log` and reproduce.

### Uninstall

```bash
sudo apt remove cap && sudo apt autoremove
rm -rf ~/.local/share/so.cap.desktop ~/.cache/so.cap.desktop   # optional: test recordings and settings
```
