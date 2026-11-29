use std::path::PathBuf;

const KEYS: [&str; 8] = [
    "APP_NAME",
    "APP_ID",
    "BINARY_NAME",
    "PACKAGE_NAME",
    "DEEP_LINK_SCHEME",
    "DESCRIPTION",
    "REPO_URL",
    "UPSTREAM_URL",
];

fn main() {
    let manifest = PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    let path = manifest.join("../../branding/branding.env");
    println!("cargo:rerun-if-changed={}", path.display());
    let text = std::fs::read_to_string(&path)
        .unwrap_or_else(|error| panic!("read {}: {error}", path.display()));
    println!("cargo:rustc-env=JM_BRAND_SOURCE={}", path.display());
    let values = jm_branding_parse(&text);
    for key in KEYS {
        let value = values
            .iter()
            .find(|(name, _)| name == key)
            .map(|(_, value)| value.as_str())
            .unwrap_or_else(|| panic!("{key} is missing from {}", path.display()));
        println!("cargo:rustc-env=JM_BRAND_{key}={value}");
    }
}

fn jm_branding_parse(text: &str) -> Vec<(String, String)> {
    text.lines()
        .map(str::trim)
        .filter(|line| !line.is_empty() && !line.starts_with('#'))
        .filter_map(|line| line.split_once('='))
        .map(|(key, value)| (key.trim().to_string(), value.trim().to_string()))
        .collect()
}
