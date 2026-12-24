{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, zstd, bash, git, ripgrep }:
let
  version = "2.11.0";
  sources = {
    x86_64-linux = {
      hash = "sha256-kJNYZ6ZoVzAMqq2CqLwcigVp3YscInpB+XiXdcSg69k=";
    };
    aarch64-linux = {
      hash = "sha256-/Tzgw4YiQetqcPbMRDLY8i3UuaAyVs2bg8xC31Bkixo=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
in stdenv.mkDerivation {
  pname = "kimi-code";
  inherit version;
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/kimi-code-v${version}/kimi-code-linux-${stdenv.hostPlatform.parsed.cpu.name}.zst";
    hash = source.hash;
  };
  dontUnpack = true;
  # The standalone executable embeds its runtime; stripping can damage it.
  dontStrip = true;
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  buildInputs = [ stdenv.cc.cc.lib ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    zstd -d $src -o $out/bin/kimi
    chmod 755 $out/bin/kimi
    install -Dm644 ${./LICENSE} $out/share/licenses/kimi-code/LICENSE
    runHook postInstall
  '';
  postFixup = ''
    wrapProgram $out/bin/kimi --set KIMI_CODE_NO_AUTO_UPDATE 1 --prefix PATH : ${lib.makeBinPath [ bash git ripgrep ]}
  '';
  meta = with lib; {
    description = "Moonshot Kimi Code terminal coding agent (standalone binary)";
    homepage = "https://github.com/MoonshotAI/kimi-code";
    license = licenses.mit;
    platforms = builtins.attrNames sources;
    mainProgram = "kimi";
  };
}
