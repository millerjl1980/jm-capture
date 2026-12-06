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

/// Where exports go: `~/Videos/<APP_NAME>/` (the XDG videos folder when set).
pub fn exports_dir() -> std::path::PathBuf {
    dirs::video_dir()
        .or_else(|| dirs::home_dir().map(|home| home.join("Videos")))
        .unwrap_or_else(|| std::path::PathBuf::from("."))
        .join(jm_branding::APP_NAME)
}

/// Lowercase ASCII words joined by `-`, at most `max` bytes: safe in a file
/// name, a URL and every player's file dialog.
pub fn slug(text: &str, max: usize) -> String {
    let mut slug = String::new();
    for ch in text.chars() {
        if ch.is_ascii_alphanumeric() {
            slug.push(ch.to_ascii_lowercase());
        } else if !slug.is_empty() && !slug.ends_with('-') {
            slug.push('-');
        }
    }
    slug.truncate(max);
    let slug = slug.trim_matches('-').to_string();
    if slug.is_empty() {
        "recording".into()
    } else {
        slug
    }
}

/// `<exports_dir>/<YYYYMMDD-HHMMSS>-<slug>.<ext>`, with `-2`, `-3`, ... when
/// a file of that name already exists.
pub fn export_path(
    pretty_name: &str,
    extension: &str,
    at: chrono::DateTime<chrono::Local>,
) -> std::path::PathBuf {
    let dir = exports_dir();
    let stem = format!("{}-{}", at.format("%Y%m%d-%H%M%S"), slug(pretty_name, 60));
    let mut path = dir.join(format!("{stem}.{extension}"));
    let mut n = 2;
    while path.exists() {
        path = dir.join(format!("{stem}-{n}.{extension}"));
        n += 1;
    }
    path
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn slugs_are_url_and_player_safe() {
        assert_eq!(
            slug(
                "(23) God of War - Relaxing #relax #study - YouTube - Brave (Window) 2026-11-28 01.23 PM",
                60
            ),
            "23-god-of-war-relaxing-relax-study-youtube-brave-window-2026"
        );
        assert_eq!(slug("Terminal (Window)", 60), "terminal-window");
        assert_eq!(slug("🎬 ###", 60), "recording");
        assert_eq!(slug("a-b", 1), "a");
    }

    #[test]
    fn export_names_start_with_the_timestamp() {
        use chrono::TimeZone;
        let at = chrono::Local
            .with_ymd_and_hms(2026, 11, 28, 13, 23, 0)
            .unwrap();
        let path = export_path("Display 1 (Display)", "mp4", at);
        assert_eq!(
            path.file_name().unwrap().to_str().unwrap(),
            "20261128-132300-display-1-display.mp4"
        );
        assert!(path.starts_with(exports_dir()));
    }
}
