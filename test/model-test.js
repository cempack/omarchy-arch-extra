#!/usr/bin/env node
"use strict"

const assert = require("assert")
const fs = require("fs")
const path = require("path")

const Model = new Function(
  fs.readFileSync(path.join(__dirname, "..", "Model.js"), "utf8") +
    "\nreturn {\n" +
    "  parsePackageNames: parsePackageNames,\n" +
    "  isValidPackageName: isValidPackageName,\n" +
    "  isValidRepo: isValidRepo,\n" +
    "  isValidArch: isValidArch,\n" +
    "  isValidFilename: isValidFilename,\n" +
    "  metadataUrl: metadataUrl,\n" +
    "  packageFileUrl: packageFileUrl,\n" +
    "  parseMetadata: parseMetadata,\n" +
    "  installCommand: installCommand,\n" +
    "  localPathFromUrl: localPathFromUrl,\n" +
    "  normalizeRepo: normalizeRepo,\n" +
    "  normalizeArch: normalizeArch,\n" +
    "  normalizeMirror: normalizeMirror\n" +
    "}\n"
)()

function assertError(result, needle) {
  assert.strictEqual(result.ok, false, "expected a rejected query")
  assert.ok(String(result.error).includes(needle), "error '" + result.error + "' should include '" + needle + "'")
  assert.deepStrictEqual(result.names, [])
}

const parsed = Model.parsePackageNames("  ollama, ollama-cuda\nlib32-mesa ")
assert.strictEqual(parsed.ok, true)
assert.deepStrictEqual(parsed.names, ["ollama", "ollama-cuda", "lib32-mesa"])

const deduped = Model.parsePackageNames("ollama ollama")
assert.strictEqual(deduped.ok, true)
assert.deepStrictEqual(deduped.names, ["ollama"])

assertError(Model.parsePackageNames(""), "Enter a package name")
assertError(Model.parsePackageNames("   "), "Enter a package name")
assertError(Model.parsePackageNames("ollama;rm"), "Invalid package name")
assertError(Model.parsePackageNames("../extra"), "Invalid package name")
assertError(Model.parsePackageNames("core/ollama"), "Invalid package name")
assertError(Model.parsePackageNames("-noconfirm"), "Invalid package name")
assertError(Model.parsePackageNames("ollama$(id)"), "Invalid package name")

assert.strictEqual(Model.isValidPackageName("ollama"), true)
assert.strictEqual(Model.isValidPackageName("lib32-mesa"), true)
assert.strictEqual(Model.isValidPackageName("g++"), true)
assert.strictEqual(Model.isValidPackageName(""), false)
assert.strictEqual(Model.isValidRepo("extra"), true)
assert.strictEqual(Model.isValidRepo("core"), true)
assert.strictEqual(Model.isValidRepo("multilib"), true)
assert.strictEqual(Model.isValidRepo("community"), false)
assert.strictEqual(Model.isValidArch("x86_64"), true)
assert.strictEqual(Model.isValidArch("aarch64"), true)
assert.strictEqual(Model.isValidArch("x86"), false)

assert.strictEqual(
  Model.metadataUrl("extra", "x86_64", "ollama"),
  "https://archlinux.org/packages/extra/x86_64/ollama/json/"
)
assert.strictEqual(Model.metadataUrl("evil", "x86_64", "ollama"), "")
assert.strictEqual(Model.metadataUrl("extra", "x86_64", "ollama;rm"), "")

assert.strictEqual(
  Model.packageFileUrl("https://geo.mirror.pkgbuild.com/", "extra", "x86_64", "ollama-0.32.14-1-x86_64.pkg.tar.zst"),
  "https://geo.mirror.pkgbuild.com/extra/os/x86_64/ollama-0.32.14-1-x86_64.pkg.tar.zst"
)
assert.strictEqual(Model.packageFileUrl("https://geo.mirror.pkgbuild.com", "extra", "x86_64", "../evil.pkg.tar.zst"), "")
assert.strictEqual(Model.packageFileUrl("https://geo.mirror.pkgbuild.com", "extra", "x86_64", "a/b.pkg.tar.zst"), "")
assert.strictEqual(Model.packageFileUrl("https://example.invalid", "extra", "x86_64", "ollama-1-1-x86_64.pkg.tar.zst"), "")

const metadata = Model.parseMetadata(JSON.stringify({
  pkgname: "ollama",
  pkgver: "0.32.14",
  pkgrel: "1",
  repo: "extra",
  arch: "x86_64",
  filename: "ollama-0.32.14-1-x86_64.pkg.tar.zst"
}))
assert.strictEqual(metadata.ok, true)
assert.strictEqual(metadata.pkgname, "ollama")
assert.strictEqual(metadata.filename, "ollama-0.32.14-1-x86_64.pkg.tar.zst")

assert.strictEqual(Model.parseMetadata("{").ok, false)
assert.strictEqual(Model.parseMetadata(JSON.stringify({ filename: "../x.pkg.tar.zst" })).ok, false)
assert.strictEqual(Model.parseMetadata(JSON.stringify({ filename: "ok.pkg.tar.zst", pkgname: "ollama;rm" })).ok, false)

const command = Model.installCommand("/plugins/install-from-arch", "extra", "x86_64", ["ollama", "ollama-cuda"])
assert.deepStrictEqual(command, [
  "uwsm-app",
  "--",
  "xdg-terminal-exec",
  "--app-id=org.omarchy.terminal",
  "--title=Official Arch",
  "-e",
  "/plugins/install-from-arch",
  "--repo",
  "extra",
  "--arch",
  "x86_64",
  "ollama",
  "ollama-cuda"
])
assert.deepStrictEqual(Model.installCommand("/plugins/install-from-arch", "extra", "x86_64", ["ollama;rm"]), [])
assert.deepStrictEqual(Model.installCommand("", "extra", "x86_64", ["ollama"]), [])
assert.deepStrictEqual(Model.installCommand("/tmp/install-from-arch", "extra", "x86_64", ["ollama"]), [])

assert.strictEqual(Model.localPathFromUrl("file:///home/elliot/.config/omarchy/plugins/io.github.cempack.arch-extra/install-from-arch"), "/home/elliot/.config/omarchy/plugins/io.github.cempack.arch-extra/install-from-arch")
assert.strictEqual(Model.localPathFromUrl("file:///home/elliot/My%20Plugins/install-from-arch"), "/home/elliot/My Plugins/install-from-arch")
assert.strictEqual(Model.localPathFromUrl("/abs/install-from-arch"), "/abs/install-from-arch")

assert.strictEqual(Model.normalizeRepo("EXTRA"), "extra")
assert.strictEqual(Model.normalizeRepo("nope"), "extra")
assert.strictEqual(Model.normalizeArch(""), "x86_64")
assert.strictEqual(Model.normalizeMirror("https://geo.mirror.pkgbuild.com/"), "https://geo.mirror.pkgbuild.com")
assert.strictEqual(Model.normalizeMirror("https://evil.example"), "https://geo.mirror.pkgbuild.com")

console.log("model-test: ok")
