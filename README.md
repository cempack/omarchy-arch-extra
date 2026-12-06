<h1 align="center">Official Arch for Omarchy</h1>

<p align="center">
  Install a package from the live Arch mirror without leaving Omarchy's snapshot for everything else.
</p>

<p align="center">
  <img alt="Omarchy plugin" src="https://img.shields.io/badge/Omarchy-plugin-8D8D8D">
  <img alt="Version 1.0.1" src="https://img.shields.io/badge/version-1.0.1-8D8D8D">
  <img alt="core, extra, multilib" src="https://img.shields.io/badge/repos-core%20%7C%20extra%20%7C%20multilib-8D8D8D">
  <img alt="No sudoers changes" src="https://img.shields.io/badge/sudoers-untouched-8D8D8D">
  <img alt="License MIT" src="https://img.shields.io/badge/license-MIT-8D8D8D">
</p>

<p align="center">
  <img alt="The panel" src="screenshots/panel.png" width="400">
  <img alt="A rejected name" src="screenshots/invalid.png" width="400">
</p>

## Install

```sh
omarchy plugin add https://github.com/cempack/omarchy-arch-extra.git --enable
```

Needs `curl`, `jq`, `sudo` and a terminal, all part of Omarchy.

## Use

Click the package icon, type one or more package names, press Enter. A terminal lists the files it resolved and runs `sudo pacman -U` on them.

Omarchy's snapshot does not know about that newer build. Until it catches up, a `pacman -Syu` may put the older one back.

## What it does and does not do

- Looks each name up on `archlinux.org`, then downloads only from `geo.mirror.pkgbuild.com`.
- Accepts only plain package names and `*.pkg.tar.zst|xz|gz` files.
- Writes no sudoers rule, uses no `pkexec`, pipes nothing into a shell.

## Settings

`repo` (`extra`, `core`, `multilib`) and `arch` (`x86_64`, `aarch64`), on the plugin's bar entry in `~/.config/omarchy/shell.json`.

## Remove

```sh
omarchy plugin remove io.github.cempack.arch-extra
```

MIT. See [LICENSE](LICENSE).
