# JM Capture test builds

How to install a sandbox test build on Pop!_OS and what to check for each phase. Report results back in the Claude Code session (pass/fail per line, plus anything odd).

## Before you start

Note your session type, it changes how capture works:

```bash
echo "$XDG_CURRENT_DESKTOP / $XDG_SESSION_TYPE"
cat /etc/os-release | grep PRETTY_NAME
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
