#!/usr/bin/env nu

use lib/common.nu [require-command]
use lib/packages.nu [package-config tar-sources binary-sources deb-sources kimi-sources]

const CODEX_PLATFORM = "x86_64-unknown-linux-musl"

def download [url: string, destination: string] {
  ^curl --fail --location --retry 3 --show-error --silent $url --output $destination
}

def repack-tar [source: string, destination: string, work: string] {
  mkdir $work
  ^tar -xzf $source -C $work
  ^tar -cf - -C $work --sort=name --owner=0 --group=0 --numeric-owner --mtime="UTC 1970-01-01" . | ^zstd -19 --threads=0 --force -o $destination
  ^tar --zstd -tf $destination | ignore
}

def repack-deb [source: string, destination: string, work: string] {
  let archive = $"($work)/deb-archive"
  let payload = $"($work)/payload"
  mkdir $archive
  mkdir $payload
  cd $archive
  ^ar x $source
  let data = (glob $"($archive)/data.tar.*" | first)
  ^tar -xf $data -C $payload
  ^tar -cf - -C $payload --sort=name --owner=0 --group=0 --numeric-owner --mtime="UTC 1970-01-01" . | ^zstd -19 --threads=0 --force -o $destination
  ^tar --zstd -tf $destination | ignore
}

def main [
  package: string
  --version: string
  --output-dir: string = ".release-assets"
] {
  for command in [curl ar tar zstd nix mktemp] { require-command $command }
  if $version == "" { error make "Pass --version" }
  package-config $package | ignore
  let output = ($output_dir | path expand)
  mkdir $output
  let work = (mktemp --directory | str trim)
  mut hashes = {}
  try {
    match $package {
      "zcode" => {
        let pin = open scripts/zcode/source.json
        if $version != $pin.version { error make "ZCode version must match scripts/zcode/source.json" }
        for command in [node corepack git bash] { require-command $command }
        ^bash scripts/build-zcode.sh $output
        for arch in [x86_64 aarch64] {
          let asset = $"zcode-linux-($arch).tar.zst"
          $hashes = ($hashes | upsert $asset (^nix hash file $"($output)/($asset)" | str trim))
        }
      }
      "kimi-code" => {
        for item in (kimi-sources $version) {
          let destination = $"($output)/($item.asset)"
          download $item.url $destination
          let actual = (^nix hash file --type sha256 --base16 $destination | str trim)
          if $actual != $item.sha256 { error make $"Kimi checksum mismatch: ($item.asset)" }
          ^zstd --test $destination | ignore
          $hashes = ($hashes | upsert $item.asset (^nix hash file $destination | str trim))
        }
      }
      "codex" => {
        let base = $"https://github.com/openai/codex/releases/download/rust-v($version)"
        let asset = $"codex-package-($CODEX_PLATFORM).tar.zst"
        download $"($base)/($asset)" $"($output)/($asset)"
        ^zstd --test $"($output)/($asset)" | ignore
        $hashes = ($hashes | upsert $asset (^nix hash file $"($output)/($asset)" | str trim))
      }
      "proton-pass-cli" => {
        for item in (binary-sources $package $version) {
          let raw = $"($work)/($item.source)"
          download $item.url $raw
          ^zstd -19 --quiet --force $raw -o $"($output)/($item.asset)"
          ^zstd --test $"($output)/($item.asset)" | ignore
          $hashes = ($hashes | upsert $item.asset (^nix hash file $"($output)/($item.asset)" | str trim))
        }
      }
      "proton-pass" | "chatgpt" => {
        for item in (deb-sources $package $version) {
          let raw = $"($work)/($item.source)"
          download $item.url $raw
          if ($item | get -o sha256) != null {
            if (^nix hash file --type sha256 --base16 $raw | str trim) != $item.sha256 { error make "Upstream SHA-256 mismatch" }
          }
          repack-deb $raw $"($output)/($item.asset)" $"($work)/($item.arch)"
          $hashes = ($hashes | upsert $item.asset (^nix hash file $"($output)/($item.asset)" | str trim))
        }
      }
      _ => {
        for item in (tar-sources $package $version) {
          let raw = $"($work)/($item.source)"
          download $item.url $raw
          if ($item | get -o sha256) != null {
            let actual = (^nix hash file --type sha256 --base16 $raw | str trim)
            if $actual != $item.sha256 {
              error make $"Upstream SHA-256 checksum mismatch for ($item.source)"
            }
          }
          if ($item | get -o sha512) != null {
            let actual = (^nix hash file --type sha512 --base16 $raw | str trim)
            if $actual != $item.sha512 {
              error make $"Upstream SHA-512 checksum mismatch for ($item.source)"
            }
          }
          repack-tar $raw $"($output)/($item.asset)" $"($work)/($item.arch)"
          $hashes = ($hashes | upsert $item.asset (^nix hash file $"($output)/($item.asset)" | str trim))
        }
      }
    }
    {package: $package, version: $version, hashes: $hashes} | to json | save --force $"($output)/manifest.json"
  } finally { rm --recursive --force $work }
}
