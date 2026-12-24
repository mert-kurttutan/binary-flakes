use github.nu [latest-manifest-version latest-tag]
use common.nu [require-command]

export def package-config [package: string] {
  let config = {
    zcode: {file: "packages/zcode/package.nix", repository: "", prefix: ""}
    chatgpt: {file: "packages/chatgpt/package.nix", repository: "", prefix: ""}
    antigravity-desktop: {file: "packages/antigravity-desktop/package.nix", repository: "", prefix: ""}
    antigravity-cli: {file: "packages/antigravity-cli/package.nix", repository: "", prefix: ""}
    codex: {file: "packages/codex/package.nix", repository: "openai/codex", prefix: "rust-v"}
    obsidian: {file: "packages/obsidian/package.nix", repository: "obsidianmd/obsidian-releases", prefix: "v"}
    zed: {file: "packages/zed/package.nix", repository: "zed-industries/zed", prefix: "v"}
    proton-pass-cli: {file: "packages/proton-pass-cli/package.nix", repository: "protonpass/pass-cli", prefix: "v"}
    proton-pass: {file: "packages/proton-pass/package.nix", repository: "", prefix: ""}
  }
  if $package not-in ($config | columns) { error make $"Unknown package: ($package)" }
  $config | get $package
}

export def target-version [package: string, override: string = ""] {
  if $override != "" { return $override }
  let config = package-config $package
  match $package {
    "zcode" => { (zcode-release).version }
    "chatgpt" => { (chatgpt-release amd64).version }
    "antigravity-desktop" => { (desktop-antigravity-release x64).version }
    "antigravity-cli" => { (antigravity-manifest linux_amd64).version }
    "obsidian" => {
      latest-manifest-version "https://raw.githubusercontent.com/obsidianmd/obsidian-releases/master/desktop-releases.json" latestVersion
    }
    "proton-pass" => {
      require-command curl
      let response = (^curl --fail --location --ipv4 --http1.1 --retry 3 --retry-all-errors --show-error --silent --user-agent "Mozilla/5.0" "https://proton.me/download/PassDesktop/linux/x64/version.json" | complete)
      if $response.exit_code != 0 { error make ($response.stderr | str trim) }
      let manifest = ($response.stdout | from json)
      $manifest.Releases | where CategoryName == "Stable" | first | get Version
    }
    _ => {
      latest-tag $config.repository $config.prefix
    }
  }
}

# This is the same release service used by https://antigravity.google/cli/install.sh.
export def antigravity-manifest [platform: string] {
  require-command curl
  let response = (^curl --fail --location --retry 3 --show-error --silent $"https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/($platform).json" | complete)
  if $response.exit_code != 0 { error make ($response.stderr | str trim) }
  let manifest = ($response.stdout | from json)
  if not ($manifest.version =~ '^\d+\.\d+\.\d+$') or not ($manifest.sha512 =~ '^[0-9a-f]{128}$') {
    error make "Invalid Antigravity release version or SHA-512 checksum"
  }
  if not ($manifest.url | str starts-with "https://storage.googleapis.com/antigravity-public/antigravity-cli/") {
    error make "Antigravity release URL is not on Google's official storage bucket"
  }
  $manifest
}

export def tar-sources [package: string, version: string] {
  let _input = $in
  match $package {
    "antigravity-cli" => {
      [
        {arch: "x86_64", upstream: "linux_amd64"}
        {arch: "aarch64", upstream: "linux_arm64"}
      ] | each {|platform|
        let release = antigravity-manifest $platform.upstream
        if $release.version != $version {
          error make $"Antigravity ($platform.arch) manifest version ($release.version) does not match requested version ($version)"
        }
        {
          arch: $platform.arch
          source: $"antigravity-cli-linux-($platform.arch).tar.gz"
          asset: $"antigravity-cli-linux-($platform.arch).tar.zst"
          url: $release.url
          sha512: $release.sha512
        }
      }
    }
    "antigravity-desktop" => {
      [{arch: "x86_64", upstream: "x64"} {arch: "aarch64", upstream: "arm"}] | each {|platform|
        let release = desktop-antigravity-release $platform.upstream
        if $release.version != $version { error make "Requested Antigravity desktop version is no longer on the download page" }
        {arch: $platform.arch, source: $"antigravity-($platform.arch).tar.gz", asset: $"antigravity-desktop-linux-($platform.arch).tar.zst", url: $release.url}
      }
    }
    "zed" => {
      mut sources = []
      for arch in [x86_64 aarch64] {
        let entry = {
          arch: $arch
          source: $"zed-linux-($arch).tar.gz"
          asset: $"zed-linux-($arch).tar.zst"
          url: $"https://github.com/zed-industries/zed/releases/download/v($version)/zed-linux-($arch).tar.gz"
        }
        $sources = ($sources ++ [$entry])
      }
      $sources
    }
    "obsidian" => {
      mut sources = []
      for arch in [x86_64 aarch64] {
        let source = if $arch == "x86_64" { $"obsidian-($version).tar.gz" } else { $"obsidian-($version)-arm64.tar.gz" }
        let entry = {
          arch: $arch
          source: $source
          asset: $"obsidian-linux-($arch).tar.zst"
          url: $"https://github.com/obsidianmd/obsidian-releases/releases/download/v($version)/($source)"
        }
        $sources = ($sources ++ [$entry])
      }
      $sources
    }
    _ => {
      error make $"No tarball sources configured for ($package)"
    }
  }
}

export def binary-sources [package: string, version: string] {
  let _input = $in
  match $package {
    "proton-pass-cli" => {
      mut sources = []
      for arch in [x86_64 aarch64] {
        let entry = {
          arch: $arch
          source: $"pass-cli-linux-($arch)"
          asset: $"pass-cli-linux-($arch).zst"
          url: $"https://proton.me/download/pass-cli/($version)/pass-cli-linux-($arch)"
        }
        $sources = ($sources ++ [$entry])
      }
      $sources
    }
    _ => {
      error make $"No binary sources configured for ($package)"
    }
  }
}

export def deb-sources [package: string, version: string] {
  let _input = $in
  match $package {
    "zcode" => {
      [{arch: "x86_64", upstream: "x64"} {arch: "aarch64", upstream: "arm64"}] | each {|platform|
        {arch: $platform.arch, source: $"zcode-($platform.arch).deb", asset: $"zcode-linux-($platform.arch).tar.zst", url: $"https://cdn-zcode.z.ai/zcode/electron/releases/($version)/linux-($platform.upstream)/ZCode-($version)-linux-($platform.upstream).deb"}
      }
    }
    "chatgpt" => {
      [{arch: "x86_64", upstream: "amd64"} {arch: "aarch64", upstream: "arm64"}] | each {|platform|
        let release = chatgpt-release $platform.upstream
        if $release.version != $version { error make "Requested ChatGPT version does not match the repository" }
        {arch: $platform.arch, source: $"chatgpt-($platform.arch).deb", asset: $"chatgpt-linux-($platform.arch).tar.zst", url: $release.url, sha256: $release.sha256}
      }
    }
    "proton-pass" => {
      mut sources = []
      let entry = {
        arch: "x86_64"
        source: $"proton-pass_($version)_amd64.deb"
        asset: "proton-pass-linux-x86_64.tar.zst"
        url: $"https://proton.me/download/pass/linux/x64/proton-pass_($version)_amd64.deb"
      }
      $sources = ($sources ++ [$entry])
      $sources
    }
    _ => {
      error make $"No deb sources configured for ($package)"
    }
  }
}

# Resolve immutable URLs from the official repositories rather than latest aliases.
export def chatgpt-release [arch: string] {
  let base = "https://persistent.oaistatic.com/codex-app-prod/linux/deb"
  let text = http get --raw $"($base)/dists/stable/main/binary-($arch)/Packages"
  let entry = ($text | split row "\n\n" | where {|entry| $entry | str starts-with "Package: chatgpt\n" } | first)
  let version = ($entry | parse --regex '(?m)^Version: (?<value>[^\r\n]+)' | first | get value)
  let file = ($entry | parse --regex '(?m)^Filename: (?<value>[^\r\n]+)' | first | get value)
  let hash = ($entry | parse --regex '(?m)^SHA256: (?<value>[0-9a-f]{64})' | first | get value)
  if not ($file | str starts-with "pool/main/c/chatgpt/") or ($file | str contains "..") { error make "Unexpected ChatGPT package path" }
  {version: $version, url: $"($base)/($file)", sha256: $hash}
}

export def desktop-antigravity-release [arch: string] {
  let page = http get --raw "https://antigravity.google/download"
  let pattern = ('https://storage\.googleapis\.com/antigravity-public/antigravity-hub/(?<version>[0-9]+\.[0-9]+\.[0-9]+)-[0-9]+/linux-' + $arch + '/Antigravity\.tar\.gz')
  let release = ($page | parse --regex $pattern | first)
  let url = ($page | parse --regex ('(?<url>' + $pattern + ')') | first | get url)
  {version: $release.version, url: $url}
}

# The bundle version tracks the official desktop distribution, not the nested CLI.
export def zcode-release [] {
  let page = http get --raw "https://zcode.z.ai/en/docs/install"
  let pattern = 'https://cdn-zcode\.z\.ai/zcode/electron/releases/(?<version>[0-9]+\.[0-9]+\.[0-9]+)/linux-x64/ZCode-[0-9.]+-linux-x64\.deb'
  $page | parse --regex $pattern | first
}
