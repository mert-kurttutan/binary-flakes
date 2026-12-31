# binary-flakes

Nix packages for prebuilt Linux binaries with automated release updates.

## Packages

<!-- BEGIN PACKAGE TABLE -->
| Package | Version | Supported systems |
| --- | --- | --- |
| `pi-agent` | `1.12.0` | `x86_64-linux`, `aarch64-linux` |
| `kimi-code` | `2.12.0` | `x86_64-linux`, `aarch64-linux` |
| `zcode` | `0.18.4-source.1` | `x86_64-linux`, `aarch64-linux` |
| `antigravity-desktop` | `2.43.1` | `x86_64-linux`, `aarch64-linux` |
| `chatgpt` | `26.1218.102019` | `x86_64-linux`, `aarch64-linux` |
| `antigravity-cli` | `1.6.7` | `x86_64-linux`, `aarch64-linux` |
| `codex` | `0.180.0` | `x86_64-linux` |
| `obsidian` | `1.16.2` | `x86_64-linux`, `aarch64-linux` |
| `zed` | `1.33.0` | `x86_64-linux`, `aarch64-linux` |
| `proton-pass-cli` | `2.8.2` | `x86_64-linux`, `aarch64-linux` |
| `proton-pass` | `1.46.0` | `x86_64-linux` |
<!-- END PACKAGE TABLE -->

Packages are built from upstream binary uploads.

`antigravity-cli` repacks Google's official binaries into `.tar.zst` GitHub
release assets, verifying the upstream SHA-512 checksums published by the
[official installer](https://antigravity.google/cli/install.sh) before repacking.
It provides the `agy` command on Linux x86_64 and ARM64 and has an unfree license.
Automatic binary updates are disabled so Nix manages the installed version.

## Usage

Build one or more packages with Nix:

```sh
nix build .#codex
nix build .#obsidian .#zed
nix run .#antigravity-cli -- --version
```

## Automated updates

The scheduled workflow checks upstream releases, updates pinned sources and
hashes, verifies builds, and opens update pull requests. Compressed assets are
published to `PACKAGE-vVERSION` GitHub releases.

## Pi coding agent

`pi-agent` provides the `pi` command on Linux x86_64 and ARM64. It repacks the
official [Pi standalone releases](https://github.com/earendil-works/pi/releases)
as `.tar.zst`, verifying both upstream archives against the versioned
`SHA256SUMS` file before compression. The complete runtime payload, including
themes, native modules, documentation, and export assets, stays with the binary.
Version notifications are disabled; Nix controls the installed version.

```sh
nix run .#pi-agent -- --version
nix run .#pi-agent
nu scripts/check-updates.nu --package pi-agent
nu scripts/repack-release.nu pi-agent --version 1.11.0
nu scripts/update.nu --package pi-agent --version 1.11.0
```

Configure your provider credentials in Pi before making model requests. The
offline PTY smoke test renders the interface without credentials or inference.

## Local updates

Check for a new version without downloading binaries:

```sh
nu scripts/check-updates.nu --package codex
nu scripts/check-updates.nu --package zed
```

For a package update, first repack its assets, then update the package
definition:

```sh
nu scripts/repack-release.nu obsidian --version 1.13.7
nu scripts/update.nu --package obsidian --version 1.13.7
```

Antigravity CLI uses the same workflow, with Google's release manifests supplying
the official download URLs and checksums:

```sh
nu scripts/check-updates.nu --package antigravity-cli
nu scripts/repack-release.nu antigravity-cli --version 1.6.3
nu scripts/update.nu --package antigravity-cli --version 1.6.3
```

Both architecture manifests must match the requested version when repacking;
historical versions cannot be downloaded through the latest-release manifests.
The package pins the SHA-256 hashes of the resulting `.tar.zst` assets.

## Desktop apps

`chatgpt` and `antigravity-desktop` package the official Linux desktop apps for
x86_64 and ARM64. ChatGPT's Debian payload is verified against the SHA-256 in
OpenAI's package index. Antigravity uses Google's standalone App archive.
Both are repacked as `.tar.zst` assets in this repository's package releases.

```sh
nix run .#chatgpt
nix run .#antigravity-desktop
nu scripts/check-updates.nu --package chatgpt
nu scripts/check-updates.nu --package antigravity-desktop
```

Use `repack-release.nu PACKAGE --version VERSION` followed by
`update.nu --package PACKAGE --version VERSION` as above. Both architectures
must match the requested version in the current upstream metadata; historical
versions are not resolved by these desktop update scripts.

## Z.ai CLI

`zcode` is built from pinned Z.ai source and distributed as prebuilt `.tar.zst`
assets for Linux x86_64 and ARM64. Nix downloads and unpacks those assets and
supplies Node.js 24; it does not compile ZCode on the user's machine.
The old desktop-derived `4.2.1` package omitted `@zcode/tui` and cannot run the
interactive terminal UI. Source releases use a separate version such as
`0.18.4-source.1` to avoid replacing existing assets.

```sh
nix run .#zcode -- login zai
nix run .#zcode
```

Cloud login requires your own Z.ai account or configured provider credentials.
Optional browser, office, and desktop automation need additional applications;
those integrations are not covered by the terminal startup check.

The source commit, CLI version, Node.js and pnpm versions are recorded in
`scripts/zcode/source.json`. Source updates are manual: advance the pin and
release version together. CI installs dependencies with the upstream frozen
lockfile, runs its CLI/TUI build, and collects upstream's TUI runtime assets,
provider configuration, plugins, and license notices. The package version
includes our source-release suffix; `zcode --version` reports the upstream CLI
version.

```sh
nu scripts/repack-release.nu zcode --version 0.18.4-source.1
nu scripts/update.nu --package zcode --version 0.18.4-source.1
```

Building release assets requires Node.js 24.14.0, Corepack/pnpm 10.33.2, Git,
GNU tar, zstd, and Nix. `scripts/build-zcode.sh OUTPUT SOURCE_CHECKOUT` can reuse
a checkout and its installed dependencies at the pinned revision. A real PTY startup check
(`scripts/tests/zcode-tui.py`) must pass before publishing and on both CI runners.

## Kimi Code CLI

`kimi-code` provides the `kimi` command from Moonshot's official standalone Linux
binaries. No Node.js or Python runtime is required. Upstream `.zst` files are
verified against the versioned release manifest and mirrored byte-for-byte to
this repository's `kimi-code-vVERSION` releases for x86_64 and ARM64.

```sh
nix run .#kimi-code -- --version
nix run .#kimi-code
```

Use `/login` in the terminal interface to sign in to Kimi Code or configure a
Moonshot API key. Cloud inference requires your own account/credits. Automatic
updates are disabled so Nix controls the installed executable.

The updater reads the official CLI version endpoint, avoiding desktop and canary
releases in the shared upstream repository:

```sh
nu scripts/check-updates.nu --package kimi-code
nu scripts/repack-release.nu kimi-code --version 2.11.0
nu scripts/update.nu --package kimi-code --version 2.11.0
```

`scripts/tests/kimi-tui.py` checks interactive startup in an isolated PTY without
using your saved credentials. Authentication and model requests are not part of
that smoke check.
