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
- **Instant mode is hidden** (Phase 2). The spec says to keep it, but upstream's Instant mode asks Cap's server to create the video and share link before recording starts and uploads while it records (`upload::prepare_instant_upload`). There is no local-only Instant mode to keep. Studio mode covers local recording, editing and MP4 export; Phase 4's "Send to…" covers sharing. A stored `instant` mode setting falls back to Studio.
- **Updater is off rather than repointed** (Phase 2). The spec prefers pointing it at this fork's GitHub Releases "if it's simple". It isn't yet: upstream's updater expects CrabNebula's response format and a minisign key Phase 3 doesn't have. "Check for Update" says where to download releases. Revisit after Phase 3 has real releases.
- **Sidecars keep upstream names** (`cap-cli`, `cap-muxer` in `/usr/bin`, private libraries in `/usr/lib/cap`). The app and upstream's build scripts look them up by those names in several places. Because the paths collide with the official `cap` package, the fork's `.deb` declares `Conflicts: cap`.
- **Export goes straight to a folder** instead of a Save dialog: `~/Videos/JM Capture/<YYYYMMDD-HHMMSS>-<slug>.mp4`. On Justin's Pop!_OS the dialog never opened and exports silently landed inside the `.cap` bundle.

- **Windows installer is NSIS only, no MSI** (Phase 3). The spec allows either; upstream's Windows packaging, installer hooks and branding images are all NSIS, and NSIS installs per user without an admin prompt.
- **No vcpkg cache** (Phase 3). The spec asks to cache vcpkg, but nothing in the build uses vcpkg (FFmpeg comes from `scripts/setup.js`). Rust (`swatinem/rust-cache`) and Bun packages are cached.
- **Releases are drafts** (Phase 3). The tag build creates a draft release; Justin tests its files and publishes it. Nothing is downloadable by the public until then.
- **The fork has its own version** (`branding/VERSION`, starting at 0.1.0). Committed `Cargo.toml`s keep upstream's version (0.6.3) to keep syncs clean; CI stamps the fork version in at build time. Test builds from before Phase 3 were 0.6.3, so they must be uninstalled before installing 0.1.0.

## Phase 2: rebrand and de-cloud

### Where the brand lives

- `branding/branding.env` is the only place the name, app ID (`dev.justinmiller.capture`), binary/package name (`jm-capture`), deep-link scheme and repo URL are defined.
- `crates/jm-branding` turns it into Rust constants and `JM_BRAND_*` compile-time env vars (via each crate's `build.rs`); the desktop app's `branded!()` macro builds window titles from it. The app recognizes its own windows by title to keep them out of recordings, so titles must come from this one place.
- User-facing text: the locale build (`i18n-build`) replaces the word "Cap" with the brand name in all eight languages at compile time, so `locales/*.toml` stay identical to upstream. Words like "Caps", "Capture" and "caption" are untouched.
- Packaging: `node scripts/apply-branding.mjs` writes the brand into `apps/desktop-gpui/tauri.conf.json` (`--check` in CI). Tauri names the desktop entry after the product name (`JM Capture.desktop`); the deb and AppImage finalizers rename it to `jm-capture.desktop` to match the app's window class.
- Icons: placeholder "JM" monogram in `branding/icons/mark.svg` (and `tray.svg`). `scripts/generate-brand-icons.sh` regenerates the app icons, tray icons, in-app logos and Windows installer images (needs `librsvg2-bin imagemagick icnsutils`).

To rename later: edit `branding/branding.env` (and the SVGs), run `node scripts/apply-branding.mjs` and `./scripts/generate-brand-icons.sh`, rebuild.

### What "no cloud" means in the code

`apps/desktop-gpui/src/jm_fork.rs` has two switches, both `false`:

- `CLOUD` gates: `auth::begin_sign_in`, `auth::api_client`, `auth::authed_request_with` (all uploads, share links, plan checks, cloud meetings and Cap AI go through these), `settings_pages::http_json` (changelog, feedback, license activation, S3 and Google Drive config), `diagnostics::upload_report` (log upload), `meetings::cloud::client`. Each returns an error before building a request.
- `UPDATES` stops the update scheduler before its loop starts; "Check for Update" shows where releases live.
- UI: Instant mode, the sign-in/profile row, and the Integrations, Plan & license, Feedback and Changelog settings pages are hidden. Help-menu links point at this repo.
- Left alone on purpose (user-initiated, not Cap's servers): automation webhooks to URLs you configure, calendar ICS feeds, Google/Microsoft calendar OAuth if you connect one, transcription model downloads from Hugging Face.
- The bundled CLI (`cap-cli`) still has upstream's cloud subcommands (`upload`, `auth`, `caps`, ...). They only run when typed; the desktop app doesn't call them.

`./scripts/check-cloud-free.sh` is the acceptance check: it fails on any cap.so / CrabNebula reference in the desktop app outside tests and a short allow list of constants only gated code reads. CI runs it.

### Phase 1 fixes folded in

- **Stop shortcut for full-screen and area recordings (Linux/X11):** the app now uses your "Stop recording" shortcut from Settings → Shortcuts when one is set, and falls back to Ctrl+Shift+F9. The on-screen hint names the active key and where to change it.
- **Exports:** see the folder deviation above.

## Phase 3: installers and releases

- `.github/workflows/build-desktop.yml` (reusable) builds both OSes:
  - **Linux** on `ubuntu-22.04`: `.deb` + AppImage, as in Phases 1–2.
  - **Windows** on `windows-2022`: `bundle-gpui.mjs --bundles nsis` gives `JM-Capture_<version>_x64-setup.exe`, unsigned (no SignPath). A step lists the installer's contents with 7-Zip and fails if `jm-capture.exe`, the sidecars or the FFmpeg/DXC/ONNX/VC runtime DLLs are missing.
  - Both stamp `branding/VERSION` into the manifests after the cache step (`scripts/stamp-fork-version.mjs`) and sign updater artifacts with a throwaway key; `.sig` files are not published.
- `test-build.yml`: pushes to `jm/phase-*` and `jm/main` (and manual runs). Artifacts `linux-packages` and `windows-installer` stay on the run for 14 days.
- `release.yml`: tag `v*` → build with `--expect-tag` (tag must equal `v` + `branding/VERSION`) → draft GitHub Release with the `.deb`, AppImage, `.exe` and `SHA256SUMS`.
- **Caches:** GitHub only lets a tag build read caches saved on the default branch, so `jm/main` builds exist mainly to keep the release cache warm. `setup-js` now saves the Bun cache from `jm/main` (upstream saved it from `main`). Repo cache quota is 10 GB; the Linux release cache is ~2 GB, Windows likely more; older phase-branch caches get evicted first.
- Windows installer text: upstream's NSIS hook messages said "Cap"; they now use `${PRODUCTNAME}`. The sidecars keep their upstream names (`cap-cli.exe`, `cap-muxer.exe`), like on Linux.
- Install / update / uninstall steps for users: `INSTALL.md`. Release steps: `INSTALL.md` → "Making a release".

## Pop!_OS desktop

**Pop!_OS 22.04 (Ubuntu jammy base, glibc 2.35), GNOME, X11** (`pop:GNOME / x11`, checked 2026-11-28).

- Packages must be built on Ubuntu 22.04. The first sandbox `.deb` was built on 24.04 and failed on launch with `GLIBC_2.39 not found`. Upstream's deb finalizer (`verifyDebGlibc`) catches exactly this; don't skip it.
- Builds therefore come from `.github/workflows/build-desktop.yml` (called by `test-build.yml` and `release.yml`) on `ubuntu-22.04`, which compiles against Ubuntu 24.04's PipeWire headers (`scripts/stage-pipewire-headers.sh`) and links 22.04's libpipewire, as upstream does.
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
- [ ] Windows: run `scripts/windows-setup.ps1` once a Windows sandbox exists (optional now that CI builds the installer).
- [ ] Phase 3: after merging, tag `v0.1.0` on `jm/main`, run the TESTING.md Phase 3 checklist on the draft release's files (Pop!_OS and Windows 11), then publish the release.
