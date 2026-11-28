// Reads branding/branding.env, the fork's single source for its name and identity.
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const repoRoot = path.resolve(
	path.dirname(fileURLToPath(import.meta.url)),
	"..",
);

export function readBranding(
	file = path.join(repoRoot, "branding", "branding.env"),
) {
	const values = {};
	for (const raw of readFileSync(file, "utf8").split("\n")) {
		const line = raw.trim();
		if (!line || line.startsWith("#")) continue;
		const index = line.indexOf("=");
		if (index === -1) continue;
		values[line.slice(0, index).trim()] = line.slice(index + 1).trim();
	}
	for (const key of [
		"APP_NAME",
		"APP_ID",
		"BINARY_NAME",
		"PACKAGE_NAME",
		"DEEP_LINK_SCHEME",
		"DESCRIPTION",
		"REPO_URL",
	]) {
		if (!values[key]) throw new Error(`${key} is missing from ${file}`);
	}
	return values;
}

export const branding = readBranding();
