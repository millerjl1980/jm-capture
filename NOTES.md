# JM Capture build notes

Running log of decisions, deviations from `CAP_FORK_BUILD.md`, and steps Justin has to do by hand.

## Branches and remotes

- `jm/main`: default branch, all fork work. Phase work lands through PRs into it.
- `main`: untouched mirror of `CapSoftware/Cap` `main`, for syncing only.
- `upstream` remote: `https://github.com/CapSoftware/Cap.git`. Its push URL is set to `DISABLED` in the sandbox clone so nothing can be pushed there by accident. Do the same on any other clone:
  `git remote set-url --push upstream DISABLED`

## Phase 1: how the stock build actually works

Checked against the repo at upstream `efe94b1d3` (2026-11-27).

| Spec said | Repo says |
|---|---|
| Node 24+, Bun pinned, rustup pinned toolchain | Node 24, Bun `1.4.4` (`packageManager`), Rust `1.88.0` for the root workspace (`rust-toolchain.toml`). `apps/desktop-gpui` has its own `rust-toolchain.toml` = `stable` (gpui deps need 1.89+); upstream CI uses 1.95.0. |
| `bun install` → `env-setup` → `cap-setup` → `dev:desktop` | Same. For desktop only, `env-setup` writes just `NODE_ENV`, `RUST_BACKTRACE`, `VITE_SERVER_URL` (default `https://cap.so`, to be removed in Phase 2). |
| First build ~10 min, patched gpui at `../zed-cap` | `scripts/prepare-gpui-dependency.sh` clones `wingleeio/zed` at a pinned revision and applies 11 patches from `apps/desktop-gpui/patches/`. README says ~11 min and **6.4 GB** of `target/` on the first build. |
| Windows needs LLVM, clang, vcpkg | LLVM/clang yes. vcpkg is listed in `CONTRIBUTING.md` but nothing in the repo uses it; FFmpeg is downloaded by `scripts/setup.js`. `windows-setup.ps1` installs vcpkg only with `-WithVcpkg`. |
| `packaging/linux/` | Exists. `scripts/build-linux-packages.mjs` builds DEB, RPM and AppImage via the Tauri bundler (packager only; the app itself has no Tauri runtime). Needs `TAURI_SIGNING_PRIVATE_KEY` for updater signatures, or `--unsigned` for local test artifacts. |

Linux build, start to finish (Ubuntu 24.04 host; on 22.04 also stage newer PipeWire headers with `scripts/stage-pipewire-headers.sh`, see the workflow):

```bash
./scripts/linux-deps.sh                      # apt packages (from upstream CI's list)
curl -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain 1.88.0
bun install
printf 'NODE_ENV=development\nRUST_BACKTRACE=1\nRUST_TARGET_TRIPLE=x86_64-unknown-linux-gnu\n' > .env
bun run cap-setup                            # FFmpeg 7 native-deps + ONNX Runtime
bun run dev:desktop                          # prepares ../zed-cap, then cargo run in apps/desktop-gpui
```

Do not install `ffmpeg` or `libav*-dev` from apt: the build must link the FFmpeg 7 that `cap-setup` stages, not Ubuntu's FFmpeg 6.

### Sandbox-specific gotchas

- The sandbox egress proxy needed `static.rust-lang.org`, `sh.rustup.rs`, `index.crates.io`, `static.crates.io`.
- Node's `fetch` ignores `HTTPS_PROXY`, so `cap-setup` fails with `EAI_AGAIN github.com` behind a proxy. Run it with `NODE_USE_ENV_PROXY=1`.
- The sandbox is headless: it can compile, but capture has to be tested on the Pop!_OS desktop.

## Deviations from the spec

- **Upstream GitHub workflows removed on `jm/main`** (37 files, plus `FUNDING.yml` and the SignPath config). They need Cap's secrets and infrastructure and would fail on every push. `main` keeps them. `.github/actions/` is kept for reuse by the fork's own release workflow (Phase 3).
- **Phase 5 extension** will adapt upstream's `apps/chrome-extension` in place rather than creating a new `extension/` folder (Justin's call: free recorder/offscreen code, at the cost of more sync conflicts).
- **n8n:** Justin will build the YouTube unlisted uploader workflow himself (and may later merge all YouTube uploads into one router workflow). This repo defines the webhook contract and ships templates only.
- **Developer/Family channel** already exists: https://www.youtube.com/@justinmillerdev.
- **Commit trailers:** upstream `AGENTS.md` forbids `Co-authored-by` trailers; Justin approved keeping them in this fork.

## Pop!_OS desktop

**Pop!_OS 22.04 (Ubuntu jammy base, glibc 2.35), GNOME, X11** (`pop:GNOME / x11`, checked 2026-11-28).

- Packages must be built on Ubuntu 22.04. The first sandbox `.deb` was built on 24.04 and failed on launch with `GLIBC_2.39 not found`. Upstream's deb finalizer (`verifyDebGlibc`) catches exactly this; don't skip it.
- Builds therefore come from `.github/workflows/linux-test-build.yml` on `ubuntu-22.04`, which compiles against Ubuntu 24.04's PipeWire headers (`scripts/stage-pipewire-headers.sh`) and links 22.04's libpipewire, as upstream does.
- X11 session: capture goes through X11 directly, so there is no portal picker. Wayland portal capture stays untested until Justin uses a Wayland session.

### Phase 1 results (stock build from CI run 46097817085, 2026-11-28)

Passed: app launch, full display, window (Brave, Terminal), region, webcam, mic, recordings list and editor, MP4 export. `cap-cli record start --screen 0` also records. Recordings land in `~/.local/share/so.cap.desktop/recordings/`.

Findings for later phases:

- **Display and Area recordings on Linux always use "clean capture"** (`clean_capture_supported` in `app_windows.rs`): every Cap window is hidden and **Ctrl+Shift+F9** is the only start/stop control (press once to start, again to stop). Window recordings keep the normal control bar. There is no setting for this upstream. On keyboards where F9 is a media key, the user has to hold Fn. → Phase 2: make the stop shortcut configurable and say clearly on screen how to stop.
- **Exports go to a Save dialog** (`editor_export.rs`); if the dialog can't open, the MP4 silently goes into `<recording>.cap/output/`. Default names come from the window title, so they can contain `#`, emoji and very long YouTube titles. → Phase 2: one predictable export folder (`~/Videos/JM Capture/`), safe `YYYYMMDD-HHMMSS-<slug>.mp4` names, and show where the file went.
- **GNOME Videos (Totem) on 22.04 can't play the exports** ("The specified movie could not be found") until `gstreamer1.0-libav` is installed; `ffplay` and VLC play them fine. The file is OK.
- **Hardware encoding is unavailable** on Justin's Intel (Skylake-derived, mesa i915): VA-API fails its self-test (`/dev/dri/renderD128: Invalid argument`), so Studio mode uses software `libx264`. Works; higher CPU.
- Mic sample rate switches 48 kHz → 44.1 kHz right after start and inserts ~130 ms of silence once. Not a problem so far.
- `cap-gpui.log.stderr` fills with harmless `mjpeg ... unable to decode APP fields` lines from the webcam.

## Justin's manual steps

Collected as phases go; the final checklist is assembled in Phase 6.

- [x] Enable GitHub Actions on the fork (Settings → Actions → General → Allow all actions; then confirm on the Actions tab).
- [x] Run the Phase 1 test checklist on Pop!_OS and report results.
- [ ] Optional: `sudo apt install gstreamer1.0-libav` so GNOME Videos plays exports.
- [ ] Windows: run `scripts/windows-setup.ps1` once a Windows sandbox exists.
