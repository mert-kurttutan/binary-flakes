# binary-flakes

Nix packages for prebuilt Linux binaries with automated release updates.

## Packages

<!-- BEGIN PACKAGE TABLE -->
| Package | Version | Supported systems |
| --- | --- | --- |
| `antigravity-cli` | `1.6.3` | `x86_64-linux`, `aarch64-linux` |
| `codex` | `0.162.0` | `x86_64-linux` |
| `obsidian` | `1.14.4` | `x86_64-linux`, `aarch64-linux` |
| `zed` | `1.23.2` | `x86_64-linux`, `aarch64-linux` |
| `proton-pass-cli` | `2.4.2` | `x86_64-linux`, `aarch64-linux` |
| `proton-pass` | `1.42.0` | `x86_64-linux` |
<!-- END PACKAGE TABLE -->

Packages are built from upstream binary uploads.

`antigravity-cli` downloads Google's official binaries directly, using the URLs
and SHA-512 checksums published by the [official installer](https://antigravity.google/cli/install.sh).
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
hashes, verifies builds, and opens update pull requests. Packages other than
Antigravity CLI publish compressed assets to `PACKAGE-vVERSION` GitHub releases.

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

Antigravity CLI uses Google's release manifests without repacking or publishing
assets. Update to the current official release with:

```sh
nu scripts/check-updates.nu --package antigravity-cli
nu scripts/update.nu --package antigravity-cli
```

Both architecture manifests must match the requested version; historical versions
cannot be selected through the latest-release manifests. Commit the updated
`package.nix` and `sources.json` together.
