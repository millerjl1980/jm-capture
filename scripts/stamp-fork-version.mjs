// Stamps the fork's own version (branding/VERSION) into the desktop app and
// CLI manifests before a CI build. The committed Cargo.toml files keep
// upstream's version so syncs with upstream don't conflict.
//
//   node scripts/stamp-fork-version.mjs [--expect-tag vX.Y.Z]
//
// With --expect-tag, fails unless the tag is "v" + branding/VERSION, so a
// release can't ship with a version that doesn't match its tag.
import { spawnSync } from "node:child_process";
import * as fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const repoRoot = path.resolve(
	path.dirname(fileURLToPath(import.meta.url)),
	"..",
);

export function readForkVersion(
	file = path.join(repoRoot, "branding", "VERSION"),
) {
	const version = fs.readFileSync(file, "utf8").trim();
	// NSIS and the .deb both need a plain MAJOR.MINOR.PATCH version.
	if (!/^\d+\.\d+\.\d+$/.test(version)) {
		throw new Error(`${file} must hold a MAJOR.MINOR.PATCH version, got "${version}"`);
	}
	return version;
}

export function stampPackageVersion(source, version) {
	const start = source.indexOf("[package]");
	if (start === -1) throw new Error("[package] section not found");
	const next = source.indexOf("\n[", start + 1);
	const end = next === -1 ? source.length : next;
	const section = source.slice(start, end);
	const stamped = section.replace(
		/^version\s*=\s*"[^"]*"$/m,
		`version = "${version}"`,
	);
	if (!/^version\s*=/m.test(section)) {
		throw new Error("package.version not found");
	}
	return source.slice(0, start) + stamped + source.slice(end);
}

function main(args) {
	const version = readForkVersion();
	const tagIndex = args.indexOf("--expect-tag");
	if (tagIndex !== -1) {
		const tag = args[tagIndex + 1] ?? "";
		if (tag !== `v${version}`) {
			throw new Error(
				`Tag "${tag}" does not match branding/VERSION (${version}). Bump branding/VERSION, commit, then tag v<version>.`,
			);
		}
	}
	const manifest = path.join(repoRoot, "apps", "desktop-gpui", "Cargo.toml");
	fs.writeFileSync(
		manifest,
		stampPackageVersion(fs.readFileSync(manifest, "utf8"), version),
	);
	console.log(`Stamped ${path.relative(repoRoot, manifest)} with ${version}`);
	const sync = spawnSync(
		process.execPath,
		[path.join(repoRoot, "scripts", "sync-desktop-versions.mjs")],
		{ stdio: "inherit" },
	);
	if (sync.status !== 0) throw new Error("sync-desktop-versions.mjs failed");
	if (process.env.GITHUB_OUTPUT) {
		fs.appendFileSync(process.env.GITHUB_OUTPUT, `version=${version}\n`);
	}
}

if (
	process.argv[1] &&
	path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)
) {
	try {
		main(process.argv.slice(2));
	} catch (error) {
		console.error(error?.message ?? error);
		process.exitCode = 1;
	}
}
