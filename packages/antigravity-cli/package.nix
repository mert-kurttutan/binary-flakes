{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, versionCheckHook, zstd }:
let
  version = "1.6.5";
  sources = {
    x86_64-linux = {
      asset = "antigravity-cli-linux-x86_64.tar.zst";
      hash = "sha256-leidoZ7S9R2O3VNr/0m0Kns2DNktESozHQl4xpIPeP4=";
    };
    aarch64-linux = {
      asset = "antigravity-cli-linux-aarch64.tar.zst";
      hash = "sha256-zuZ3fsZ3XVN2jKP9zkq8GNdYZQmdbNGttddfrkFamBI=";
    };
  };
  source = sources.${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit version;
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/antigravity-cli-v${version}/${source.asset}";
    hash = source.hash;
  };
  sourceRoot = ".";
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/bin/agy
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/agy --set AGY_CLI_DISABLE_AUTO_UPDATE 1
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;
  versionCheckProgram = "${placeholder "out"}/bin/agy";

  meta = with lib; {
    description = "Google Antigravity command-line coding agent";
    homepage = "https://antigravity.google/docs/getting-started/?tab=cli";
    license = licenses.unfree;
    platforms = builtins.attrNames sources;
    mainProgram = "agy";
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
  };
}
