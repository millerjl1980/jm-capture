import assert from "node:assert/strict";
import test from "node:test";
import { readForkVersion, stampPackageVersion } from "./stamp-fork-version.mjs";

test("branding/VERSION is a plain MAJOR.MINOR.PATCH version", () => {
	assert.match(readForkVersion(), /^\d+\.\d+\.\d+$/);
});

test("stamps only the [package] version", () => {
	const source = `[package]\nname = "cap"\nversion = "0.6.3"\n\n[dependencies]\nfoo = { version = "1.2.3" }\n`;
	const stamped = stampPackageVersion(source, "0.1.0");
	assert.match(stamped, /^version = "0\.1\.0"$/m);
	assert.match(stamped, /foo = \{ version = "1\.2\.3" \}/);
});

test("fails without a package version", () => {
	assert.throws(() => stampPackageVersion(`[package]\nname = "x"\n`, "0.1.0"));
});
