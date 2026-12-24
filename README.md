# binary-flakes

Nix packages for prebuilt Linux binaries with automated release updates.

## Packages

<!-- BEGIN PACKAGE TABLE -->
| Package | Version | Supported systems |
| --- | --- | --- |
| `zcode` | `4.2.1` | `x86_64-linux`, `aarch64-linux` |
| `antigravity-desktop` | `2.43.1` | `x86_64-linux`, `aarch64-linux` |
| `chatgpt` | `26.1218.51550` | `x86_64-linux`, `aarch64-linux` |
| `antigravity-cli` | `1.6.4` | `x86_64-linux`, `aarch64-linux` |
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

`zcode` exposes the terminal agent bundled in Z.ai's official Linux Debian
packages. The package version follows the desktop distribution (`4.2.1`);
the bundled CLI reports its own version (`0.18.4`). Repacking keeps the entire
`resources/glm` directory, provider configuration, and Debian copyright notices.
The desktop application is not installed. A Nix-managed Node.js 24 runs the CLI.

```sh
nix run .#zcode -- --version
nix run .#zcode -- login zai
nix run .#zcode
```

Cloud login requires your own Z.ai account or configured provider credentials.
Optional browser and desktop automation features need their own supporting
applications and are not verified by the CLI smoke tests.

Updates use the existing workflow:

```sh
nu scripts/check-updates.nu --package zcode
nu scripts/repack-release.nu zcode --version 4.2.1
nu scripts/update.nu --package zcode --version 4.2.1
```

Sources come from the versioned CDN links on the official
[installation page](https://zcode.z.ai/en/docs/install), rather than GitHub's
older desktop releases.
