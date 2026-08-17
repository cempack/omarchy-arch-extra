// Pure package-name and official-Arch URL helpers for the bar panel.
// Qt-free so Node can unit-test the same functions the QML imports.

var PACKAGE_NAME = /^[a-z0-9@._+][a-z0-9@._+-]*$/
var REPO = /^(core|extra|multilib)$/
var ARCH = /^(x86_64|aarch64)$/
var FILENAME = /^[A-Za-z0-9@._+][A-Za-z0-9@._+-]*\.pkg\.tar\.(zst|xz|gz)$/
var OFFICIAL_MIRROR = "https://geo.mirror.pkgbuild.com"

function isValidPackageName(value) {
  return PACKAGE_NAME.test(String(value || ""))
}

function isValidRepo(value) {
  return REPO.test(String(value || ""))
}

function isValidArch(value) {
  return ARCH.test(String(value || ""))
}

function isValidFilename(value) {
  var name = String(value || "")
  if (name.indexOf("/") !== -1 || name.indexOf("..") !== -1) return false
  return FILENAME.test(name)
}

function normalizeRepo(value) {
  var repo = String(value || "").trim().toLowerCase()
  return isValidRepo(repo) ? repo : "extra"
}

function normalizeArch(value) {
  var arch = String(value || "").trim()
  return isValidArch(arch) ? arch : "x86_64"
}

function normalizeMirror(value) {
  var mirror = String(value || "").trim().replace(/\/+$/, "")
  return mirror === OFFICIAL_MIRROR ? OFFICIAL_MIRROR : OFFICIAL_MIRROR
}

function parsePackageNames(text) {
  var parts = String(text || "").trim().split(/[\s,]+/)
  var names = []
  for (var i = 0; i < parts.length; i++) {
    var name = parts[i]
    if (!name) continue
    if (!isValidPackageName(name)) {
      return { ok: false, error: "Invalid package name: " + name, names: [] }
    }
    if (names.indexOf(name) === -1) names.push(name)
  }
  if (names.length === 0) return { ok: false, error: "Enter a package name", names: [] }
  return { ok: true, error: "", names: names }
}

function metadataUrl(repo, arch, name) {
  if (!isValidRepo(repo) || !isValidArch(arch) || !isValidPackageName(name)) return ""
  return "https://archlinux.org/packages/" + repo + "/" + arch + "/" + name + "/json/"
}

function packageFileUrl(mirror, repo, arch, filename) {
  var base = String(mirror || "").trim().replace(/\/+$/, "")
  if (base !== OFFICIAL_MIRROR) return ""
  if (!isValidRepo(repo) || !isValidArch(arch) || !isValidFilename(filename)) return ""
  return OFFICIAL_MIRROR + "/" + repo + "/os/" + arch + "/" + filename
}

function parseMetadata(raw) {
  var data
  try {
    data = JSON.parse(String(raw || ""))
  } catch (e) {
    return { ok: false, error: "Package metadata was not JSON" }
  }
  if (!data || typeof data !== "object") return { ok: false, error: "Package metadata was not JSON" }
  var pkgname = String(data.pkgname || "")
  var filename = String(data.filename || "")
  var repo = String(data.repo || "")
  var arch = String(data.arch || "")
  if (!isValidPackageName(pkgname) || !isValidFilename(filename)) {
    return { ok: false, error: "Package metadata was not trusted" }
  }
  if (repo && !isValidRepo(repo)) return { ok: false, error: "Package metadata was not trusted" }
  if (arch && !isValidArch(arch)) return { ok: false, error: "Package metadata was not trusted" }
  return {
    ok: true,
    pkgname: pkgname,
    filename: filename,
    repo: repo,
    arch: arch,
    pkgver: String(data.pkgver || ""),
    pkgrel: String(data.pkgrel || "")
  }
}

function isSafeHelperPath(value) {
  var helper = String(value || "")
  if (helper.charAt(0) !== "/") return false
  if (helper.indexOf("..") !== -1) return false
  if (!/\/install-from-arch$/.test(helper)) return false
  return helper.indexOf("/plugins/") !== -1 || helper.indexOf("/omarchy-arch-extra/") !== -1
}

function installCommand(scriptPath, repo, arch, names) {
  var helper = String(scriptPath || "")
  var normalizedRepo = normalizeRepo(repo)
  var normalizedArch = normalizeArch(arch)
  var parsed = { ok: Array.isArray(names), names: Array.isArray(names) ? names : [] }
  if (!parsed.ok) return []
  for (var i = 0; i < parsed.names.length; i++) {
    if (!isValidPackageName(parsed.names[i])) return []
  }
  if (parsed.names.length === 0) return []
  if (!isSafeHelperPath(helper)) return []
  return [
    "uwsm-app",
    "--",
    "xdg-terminal-exec",
    "--app-id=org.omarchy.terminal",
    "--title=Official Arch",
    "-e",
    helper,
    "--repo",
    normalizedRepo,
    "--arch",
    normalizedArch
  ].concat(parsed.names)
}

function localPathFromUrl(url) {
  var value = String(url || "")
  if (value.indexOf("file://") === 0) value = value.slice(7)
  try {
    return decodeURIComponent(value)
  } catch (e) {
    return value
  }
}
