# Update instructions

For `antigravity-cli`, use the same repack-and-update workflow:

```sh
nu scripts/repack-release.nu antigravity-cli --version 1.6.3
nu scripts/update.nu --package antigravity-cli --version 1.6.3
```

The repacker downloads Google's official binaries and verifies their published
SHA-512 checksums before creating the `.tar.zst` release assets. Both architecture
manifests must report the selected version.

For `zed` and `proton-pass-cli`, use the same repack-and-update commands as the
README example, replacing the package name and version:

```sh
nu scripts/repack-release.nu zed --version 1.19.2
nu scripts/update.nu --package zed --version 1.19.2

nu scripts/repack-release.nu proton-pass-cli --version 2.3.3
nu scripts/update.nu --package proton-pass-cli --version 2.3.3
```

The repack command writes `.release-assets/manifest.json` with hashes of the
produced files. It does not publish a release. The manifest must exist before
running `update.nu`.

## README package table

The package table in `README.md` is generated from the versions in the package
Nix files. Run this command manually when needed:

```sh
nu scripts/generate-readme.nu
```

`scripts/update.nu` runs the generator automatically after updating a package.

For `chatgpt` and `antigravity-desktop`, use the same repack-and-update workflow.
Both architectures must match the requested version in current upstream metadata.
ChatGPT uses OpenAI's Debian index and verifies the published SHA-256 checksum;
Antigravity Desktop uses the standalone App archives linked by Google's download
page. The desktop package is separate from Antigravity CLI and Antigravity IDE.

`zcode` tracks the official desktop distribution version while exposing only its
bundled CLI. Repack the official `.deb` files for both architectures and preserve
the full CLI resources, provider configuration, and copyright notices together.
Use `zcode --version`, `zcode --help`, and `zcode doctor --json` for smoke checks;
these do not authenticate or make a model request.
