# Notice

**JM Capture is a modified version of [Cap](https://github.com/CapSoftware/Cap)**, the open source screen recorder by Cap Software, Inc.

- Upstream: https://github.com/CapSoftware/Cap
- This fork: https://github.com/millerjl1980/jm-capture
- Copyright © 2023-present Cap Software, Inc., and the JM Capture contributors.

## License

Like upstream, this repository is licensed under the **GNU Affero General Public License v3.0** ([`LICENSE`](LICENSE)), except for the `cap-camera*` and `scap-*` crates, which are MIT-licensed ([`licenses/LICENSE-MIT`](licenses/LICENSE-MIT)). All upstream copyright and license notices are kept intact.

The complete corresponding source for every JM Capture build is this repository at the commit the build was made from.

## What this fork changes

Summarized here; the details and reasons are in [`NOTES.md`](NOTES.md).

- **Name and identity.** The app is called "JM Capture" (`branding/branding.env`), uses the app ID `dev.justinmiller.capture`, and stores its data apart from any official Cap install. "Cap" and Cap's logo are trademarks of Cap Software, Inc.; this fork doesn't use the logo and doesn't claim to be Cap.
- **No Cap cloud.** Sign-in, Cap Cloud uploads and share links, the auto-updater, commercial license checks, feedback, changelog and log uploads are switched off (`apps/desktop-gpui/src/jm_fork.rs`). Instant mode depends on Cap Cloud, so it is hidden.
- **Additions.** Export destinations for a self-hosted server (`server/`), and packaging and CI for this fork.
