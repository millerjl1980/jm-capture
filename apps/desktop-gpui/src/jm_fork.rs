//! JM Capture fork switches.
//!
//! Upstream's cloud code stays in the tree so syncs with CapSoftware/Cap stay
//! small; these constants gate every path that would reach Cap's servers
//! (cap.so, l.cap.so, CrabNebula). Local recording, the editor and export never
//! depend on them.

/// Cap Cloud: sign-in, uploads and share links, cloud meetings and AI,
/// feedback, changelog, log upload, commercial license checks.
pub const CLOUD: bool = false;

/// Upstream's auto-updater (CrabNebula). Fork releases come from GitHub.
pub const UPDATES: bool = false;

pub fn cloud_disabled() -> String {
    format!(
        "{} runs without Cap's cloud services; this feature is turned off.",
        jm_branding::APP_NAME
    )
}

pub fn updates_disabled() -> String {
    format!(
        "{} doesn't update itself. Download new versions from {}/releases.",
        jm_branding::APP_NAME,
        jm_branding::REPO_URL
    )
}
