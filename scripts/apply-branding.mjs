// Applies branding/branding.env to the desktop packaging config.
// Usage: node scripts/apply-branding.mjs [--check]
//   --check exits non-zero when tauri.conf.json is out of date (for CI).
import { readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { branding } from "./jm-branding.mjs";

const repoRoot = path.resolve(
	path.dirname(fileURLToPath(import.meta.url)),
	"..",
);
const configPath = path.join(
	repoRoot,
	"apps",
	"desktop-gpui",
	"tauri.conf.json",
);

export function brandTauriConfig(config, brand = branding) {
	const next = structuredClone(config);
	next.productName = brand.APP_NAME;
	next.mainBinaryName = brand.BINARY_NAME;
	next.identifier = brand.APP_ID;
	next.plugins ??= {};
	// Test builds sign updater artifacts with a throwaway key; the app's
	// updater is switched off (src/jm_fork.rs), so this endpoint is never read.
	next.plugins.updater = {
		...next.plugins.updater,
		endpoints: [`${brand.REPO_URL}/releases/latest/download/latest.json`],
	};
	next.plugins["deep-link"] = {
		desktop: { schemes: [brand.DEEP_LINK_SCHEME] },
	};
	next.bundle.longDescription = brand.DESCRIPTION;
	next.bundle.shortDescription = brand.APP_NAME;
	next.bundle.homepage = brand.REPO_URL;
	next.bundle.publisher = brand.APP_NAME;
	for (const association of next.bundle.fileAssociations ?? []) {
		if (association.ext?.includes("cap"))
			association.name = `${brand.APP_NAME} Project`;
	}
	next.bundle.linux ??= {};
	next.bundle.linux.deb ??= {};
	// The private library folder stays /usr/lib/cap (upstream's RUNPATH), so the
	// fork cannot share a system with the official `cap` package.
	next.bundle.linux.deb.conflicts = ["cap"];
	return next;
}

const check = process.argv.includes("--check");
const current = readFileSync(configPath, "utf8");
const parsed = JSON.parse(current);
const brandedConfig = brandTauriConfig(parsed);
const branded = `${JSON.stringify(brandedConfig, null, "\t")}\n`;
// Compared as data, so a formatter reflowing the file doesn't count as drift.
if (JSON.stringify(parsed) === JSON.stringify(brandedConfig)) {
	console.log("tauri.conf.json already matches branding/branding.env");
} else if (check) {
	console.error(
		"tauri.conf.json is out of date; run node scripts/apply-branding.mjs",
	);
	process.exit(1);
} else {
	writeFileSync(configPath, branded);
	console.log(
		`Applied ${branding.APP_NAME} branding to ${path.relative(repoRoot, configPath)}`,
	);
}
