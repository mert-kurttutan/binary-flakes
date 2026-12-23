# Update instructions

For `antigravity-cli`, run `nu scripts/update.nu --package antigravity-cli`.
It pins Google's official binary URLs and SHA-512 checksums in
`packages/antigravity-cli/sources.json`; no repack or release asset manifest is
needed. Both architecture manifests must report the selected version.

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
