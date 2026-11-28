//! The fork's identity, generated from `branding/branding.env`.

pub const APP_NAME: &str = env!("JM_BRAND_APP_NAME");
pub const APP_ID: &str = env!("JM_BRAND_APP_ID");
pub const BINARY_NAME: &str = env!("JM_BRAND_BINARY_NAME");
pub const PACKAGE_NAME: &str = env!("JM_BRAND_PACKAGE_NAME");
pub const DEEP_LINK_SCHEME: &str = env!("JM_BRAND_DEEP_LINK_SCHEME");
pub const DESCRIPTION: &str = env!("JM_BRAND_DESCRIPTION");
pub const REPO_URL: &str = env!("JM_BRAND_REPO_URL");
pub const UPSTREAM_URL: &str = env!("JM_BRAND_UPSTREAM_URL");

/// For a dependent crate's build script: exposes every value as a
/// `JM_BRAND_*` compile-time env var, so `concat!(env!(...))` can build
/// `&'static str` titles from the brand.
pub fn emit_cargo_env() {
    println!("cargo:rerun-if-changed={}", env!("JM_BRAND_SOURCE"));
    for (key, value) in [
        ("APP_NAME", APP_NAME),
        ("APP_ID", APP_ID),
        ("BINARY_NAME", BINARY_NAME),
        ("PACKAGE_NAME", PACKAGE_NAME),
        ("DEEP_LINK_SCHEME", DEEP_LINK_SCHEME),
    ] {
        println!("cargo:rustc-env=JM_BRAND_{key}={value}");
    }
}

/// Upstream's app-data identifier. Kept only so the fork can tell an official
/// Cap install apart from its own; the fork never reads or writes there.
pub const UPSTREAM_APP_ID: &str = "so.cap.desktop";

/// Replaces the product name "Cap" in user-facing text, leaving words like
/// "Caps", "Capture" and "caption" alone.
pub fn rebrand(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut out = String::with_capacity(text.len());
    let mut index = 0;
    while let Some(offset) = text[index..].find("Cap") {
        let start = index + offset;
        let end = start + 3;
        let before = start.checked_sub(1).map(|i| bytes[i]);
        let after = bytes.get(end).copied();
        let word_start = before.is_none_or(|b| !b.is_ascii_alphanumeric() && b != b'_');
        let word_end = after.is_none_or(|b| !b.is_ascii_alphanumeric() && b != b'_');
        out.push_str(&text[index..start]);
        if word_start && word_end {
            out.push_str(APP_NAME);
        } else {
            out.push_str("Cap");
        }
        index = end;
    }
    out.push_str(&text[index..]);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rebrand_replaces_only_the_product_name() {
        assert_eq!(rebrand("Quit Cap"), format!("Quit {APP_NAME}"));
        assert_eq!(
            rebrand("Cap v{version}"),
            format!("{APP_NAME} v{{version}}")
        );
        assert_eq!(rebrand("Cap's windows"), format!("{APP_NAME}'s windows"));
        assert_eq!(rebrand("Your Caps"), "Your Caps");
        assert_eq!(rebrand("Capture"), "Capture");
        assert_eq!(rebrand("CapSoftware"), "CapSoftware");
        assert_eq!(rebrand("no brand"), "no brand");
    }
}
