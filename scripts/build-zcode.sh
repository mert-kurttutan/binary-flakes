#!/usr/bin/env bash
set -euo pipefail
repo_root=$(cd "$(dirname "$0")/.." && pwd)
output=$(realpath -m "${1:-.release-assets}")
mkdir -p "$output"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pin="$repo_root/scripts/zcode/source.json"
node -e 'const p=JSON.parse(require("fs").readFileSync(process.argv[1])); if(process.versions.node !== p.nodeVersion) throw new Error(`Build requires Node ${p.nodeVersion}; found ${process.versions.node}`);' "$pin"
revision=$(node -p 'JSON.parse(require("fs").readFileSync(process.argv[1])).revision' "$pin")
source_dir=${2:-"$work/source"}
if [ "$#" -lt 2 ]; then
  git init -q "$source_dir"
  git -C "$source_dir" remote add origin https://github.com/zai-org/ZCode.git
  git -C "$source_dir" fetch --depth=1 origin "$revision"
  git -C "$source_dir" checkout --detach FETCH_HEAD
fi
[ "$(git -C "$source_dir" rev-parse HEAD)" = "$revision" ]
cd "$source_dir"
mkdir -p "$work/bin"
corepack enable --install-directory "$work/bin"
export PATH="$work/bin:$PATH"
export PNPM_CONFIG_VERIFY_DEPS_BEFORE_RUN=false
node -e 'const fs = require("fs"); const pin = JSON.parse(fs.readFileSync(process.argv[1])); const cli = JSON.parse(fs.readFileSync("apps/zcode-cli/package.json")); if (cli.version !== pin.cliVersion) throw new Error("Pinned CLI version does not match source");' "$pin"
if [ "$#" -lt 2 ] || [ ! -d node_modules ]; then
  corepack pnpm install --frozen-lockfile --ignore-scripts
else
  echo "Reusing dependencies from the supplied source checkout"
fi
corepack pnpm run build:sea:prepare
for arch in x64 arm64; do
  if [ "$arch" = x64 ]; then nix_arch=x86_64; else nix_arch=aarch64; fi
  payload="$work/$arch"
  node "$repo_root/scripts/zcode/stage-runtime.mjs" "$source_dir" "$payload" "$arch"
  chmod -R a+rX "$payload"
  tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime='UTC 1970-01-01' -cf - -C "$payload" . |
    zstd -19 --threads=1 --force -o "$output/zcode-linux-$nix_arch.tar.zst"
done
