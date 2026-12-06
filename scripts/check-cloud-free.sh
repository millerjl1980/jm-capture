#!/usr/bin/env bash
# Phase 2 acceptance check: the desktop app must not reach Cap's cloud.
# Lists every cap.so / CrabNebula reference in apps/desktop-gpui/src outside
# test code, minus the known ones below, which only code switched off by
# src/jm_fork.rs can read. Run after every upstream sync; a new hit means
# upstream added a cloud path that needs a jm_fork gate.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root/apps/desktop-gpui"

# file:pattern pairs that are known and gated.
allowed=(
	'src/store.rs:pub const DEFAULT_SERVER_URL: &str = "https://cap.so";'
	'src/auth.rs:pub const PRICING_URL: &str = "https://cap.so/pricing?ref=desktop";'
	'src/settings_pages.rs:const LICENSE_API_BASE: &str = "https://l.cap.so/api";'
	'src/settings_pages.rs:.on_click(|_, _, cx| cx.open_url("https://cap.so/docs/s3-config")),'
	'src/updates.rs:url: format!("https://cdn.crabnebula.app/asset/{value}"),'
	'src/installer.rs:const UPDATE_ENDPOINT: &str = "https://cdn.crabnebula.app/update/cap/cap";'
)

is_test_line() {
	local file="$1" line="$2"
	[[ "$file" == *tests.rs || "$file" == *_tests.rs || "$file" == */tests/* ]] && return 0
	local test_mod
	test_mod="$(grep -n '^#\[cfg(test)\]' "$file" | head -1 | cut -d: -f1 || true)"
	[[ -n "$test_mod" && "$line" -gt "$test_mod" ]]
}

failures=0
while IFS=: read -r file line text; do
	is_test_line "$file" "$line" && continue
	[[ "$text" =~ ^[[:space:]]*// ]] && continue
	trimmed="$(sed -e 's/^[[:space:]]*//' <<<"$text")"
	known=0
	for entry in "${allowed[@]}"; do
		[[ "$entry" == "$file:$trimmed" ]] && known=1 && break
	done
	if [[ "$known" == 0 ]]; then
		echo "NEW cloud reference: $file:$line: $trimmed"
		failures=$((failures + 1))
	fi
done < <(grep -rnE 'cap\.so|crabnebula' src --include=*.rs || true)

if [[ "$failures" -gt 0 ]]; then
	echo "$failures unreviewed cloud reference(s). Gate them in src/jm_fork.rs or add them to the allow list with a reason."
	exit 1
fi
echo "OK: no unreviewed cap.so / CrabNebula references in the desktop app."
