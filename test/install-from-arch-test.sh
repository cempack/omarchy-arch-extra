#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HELPER="$ROOT/install-from-arch"
FAKE_BIN="$(mktemp -d)"
trap 'rm -rf "$FAKE_BIN"' EXIT

fail() {
  echo "install-from-arch-test: $*" >&2
  exit 1
}

[[ -x $HELPER ]] || fail "helper is missing or not executable"

cat >"$FAKE_BIN/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
url="${*: -1}"
case "$url" in
  https://archlinux.org/packages/extra/x86_64/ollama/json/)
    printf '%s\n' '{"pkgname":"ollama","filename":"ollama-0.32.14-1-x86_64.pkg.tar.zst","repo":"extra","arch":"x86_64"}'
    ;;
  https://archlinux.org/packages/extra/x86_64/badpkg/json/)
    printf '%s\n' '{"pkgname":"badpkg","filename":"../evil.pkg.tar.zst"}'
    ;;
  *)
    echo "unexpected curl url: $url" >&2
    exit 1
    ;;
esac
EOF
chmod +x "$FAKE_BIN/curl"

cat >"$FAKE_BIN/sudo" <<'EOF'
#!/usr/bin/env bash
printf 'SUDO %s\n' "$*"
EOF
chmod +x "$FAKE_BIN/sudo"

cat >"$FAKE_BIN/pacman" <<'EOF'
#!/usr/bin/env bash
printf 'PACMAN %s\n' "$*"
exit 97
EOF
chmod +x "$FAKE_BIN/pacman"

export PATH="$FAKE_BIN:$PATH"

output="$("$HELPER" --repo extra --arch x86_64 ollama)"
printf '%s\n' "$output" | grep -q 'https://geo.mirror.pkgbuild.com/extra/os/x86_64/ollama-0.32.14-1-x86_64.pkg.tar.zst' \
  || fail "did not print the official package URL"
printf '%s\n' "$output" | grep -q 'SUDO pacman -U https://geo.mirror.pkgbuild.com/extra/os/x86_64/ollama-0.32.14-1-x86_64.pkg.tar.zst' \
  || fail "did not invoke sudo pacman -U with the official URL"
printf '%s\n' "$output" | grep -q 'PACMAN' && fail "helper must not call pacman except through sudo"

if "$HELPER" --repo extra --arch x86_64 'ollama;rm' >/tmp/arch-extra-reject.out 2>/tmp/arch-extra-reject.err; then
  fail "accepted a shell-meta package name"
fi
grep -q 'Invalid package name' /tmp/arch-extra-reject.err || fail "rejected names must mention Invalid package name"

if "$HELPER" --repo extra --arch x86_64 badpkg >/tmp/arch-extra-file.out 2>/tmp/arch-extra-file.err; then
  fail "accepted a path-like filename"
fi
grep -q 'Invalid package filename' /tmp/arch-extra-file.err || fail "unsafe filenames must be rejected"

if "$HELPER" --repo extra --arch x86_64 nosuchpkg >/tmp/arch-extra-missing.out 2>/tmp/arch-extra-missing.err; then
  fail "accepted a package the lookup could not find"
fi
grep -q 'No package named nosuchpkg in extra/x86_64' /tmp/arch-extra-missing.err || fail "a failed lookup must name the package"
grep -q 'SUDO' /tmp/arch-extra-missing.out && fail "nothing may be installed after a failed lookup"

# pacman's exit status is the helper's, and a failed install still reaches the end of the script.
printf '%s\n' '#!/usr/bin/env bash' 'exit 7' >"$FAKE_BIN/sudo"
status=0
"$HELPER" --repo extra --arch x86_64 ollama >/dev/null 2>&1 || status=$?
[[ $status -eq 7 ]] || fail "expected pacman's exit status 7, got $status"

rm -f /tmp/arch-extra-reject.out /tmp/arch-extra-reject.err /tmp/arch-extra-file.out /tmp/arch-extra-file.err \
  /tmp/arch-extra-missing.out /tmp/arch-extra-missing.err

echo "install-from-arch-test: ok"
