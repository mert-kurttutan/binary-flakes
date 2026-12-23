{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, versionCheckHook }:
let
  version = "1.6.3";
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit version;
  src = fetchurl {
    inherit (source) url hash;
  };
  sourceRoot = ".";
  nativeBuildInputs = [ autoPatchelfHook makeWrapper ];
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
