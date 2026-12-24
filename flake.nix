{
  description = "Nix packages for prebuilt binary releases, maintained with Nushell";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      overlay = final: prev: {
        pi-agent = final.callPackage ./packages/pi-agent/package.nix { };
        antigravity-cli = final.callPackage ./packages/antigravity-cli/package.nix { };
        chatgpt = final.callPackage ./packages/chatgpt/package.nix { };
        antigravity-desktop = final.callPackage ./packages/antigravity-desktop/package.nix { };
        zcode = final.callPackage ./packages/zcode/package.nix { };
        kimi-code = final.callPackage ./packages/kimi-code/package.nix { };
        obsidian = final.callPackage ./packages/obsidian/package.nix { };
        zed = final.callPackage ./packages/zed/package.nix { };
        proton-pass-cli = final.callPackage ./packages/proton-pass-cli/package.nix { };
        proton-pass = final.callPackage ./packages/proton-pass/package.nix { };
      } // prev.lib.optionalAttrs (prev.stdenv.hostPlatform.system == "x86_64-linux") {
        codex = final.callPackage ./packages/codex/package.nix { };
      };
    in
    flake-utils.lib.eachSystem supportedSystems (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ overlay ];
        };
      in {
        packages = {
          pi-agent = pkgs.pi-agent;
          antigravity-cli = pkgs.antigravity-cli;
          default = if system == "x86_64-linux" then pkgs.codex else pkgs.obsidian;
          chatgpt = pkgs.chatgpt;
          antigravity-desktop = pkgs.antigravity-desktop;
          zcode = pkgs.zcode;
          kimi-code = pkgs.kimi-code;
          obsidian = pkgs.obsidian;
          zed = pkgs.zed;
          proton-pass-cli = pkgs.proton-pass-cli;
        } // pkgs.lib.optionalAttrs (system == "x86_64-linux") {
          codex = pkgs.codex;
          proton-pass = pkgs.proton-pass;
        };

        apps = {
          pi-agent = { type = "app"; program = "${pkgs.pi-agent}/bin/pi"; };
          antigravity-cli = { type = "app"; program = "${pkgs.antigravity-cli}/bin/agy"; };
          default = if system == "x86_64-linux" then
            { type = "app"; program = "${pkgs.codex}/bin/codex"; }
          else
            { type = "app"; program = "${pkgs.obsidian}/bin/obsidian"; };
          chatgpt = { type = "app"; program = "${pkgs.chatgpt}/bin/chatgpt"; };
          antigravity-desktop = { type = "app"; program = "${pkgs.antigravity-desktop}/bin/antigravity-desktop"; };
          zcode = { type = "app"; program = "${pkgs.zcode}/bin/zcode"; };
          kimi-code = { type = "app"; program = "${pkgs.kimi-code}/bin/kimi"; };
          obsidian = { type = "app"; program = "${pkgs.obsidian}/bin/obsidian"; };
          zed = { type = "app"; program = "${pkgs.zed}/bin/zed"; };
          proton-pass-cli = { type = "app"; program = "${pkgs.proton-pass-cli}/bin/pass-cli"; };
        } // pkgs.lib.optionalAttrs (system == "x86_64-linux") {
          codex = { type = "app"; program = "${pkgs.codex}/bin/codex"; };
          proton-pass = { type = "app"; program = "${pkgs.proton-pass}/bin/proton-pass"; };
        };

        devShells.default = pkgs.mkShell {
          packages = with pkgs; [ nixpkgs-fmt nix-prefetch-git jq nushell zstd ];
        };
      }) // { overlays.default = overlay; };
}
