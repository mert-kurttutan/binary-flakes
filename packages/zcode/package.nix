{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, nodejs_24, zstd }:
let
  # Official distribution version; the embedded CLI reports its own version.
  version = "4.2.1";
  sources = {
    x86_64-linux = {
      hash = "sha256-isVQeV26dCtErFVzR3k1HxzcTbEAg9UObUADIGnT6mg=";
    };
    aarch64-linux = {
      hash = "sha256-sFl/5glcQYXh1ojKNXgKNdfaDQR42jUss9bQ3JKYbmA=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
in stdenv.mkDerivation {
  pname = "zcode";
  inherit version;
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/zcode-v${version}/zcode-linux-${stdenv.hostPlatform.parsed.cpu.name}.tar.zst";
    hash = source.hash;
  };
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  buildInputs = [ stdenv.cc.cc.lib ];
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/zcode $out/bin
    tar --zstd -xf $src -C $out/lib/zcode
    resources=$out/lib/zcode/opt/ZCode/resources
    test -f "$resources/glm/zcode.cjs"
    test -f "$resources/config/provider/zcode-builtin.json"
    makeWrapper ${nodejs_24}/bin/node $out/bin/zcode \
      --add-flags "$resources/glm/zcode.cjs" \
      --set ZCODE_BUILTIN_PROVIDER_CONFIG_FILE "$resources/config/provider/zcode-builtin.json" \
      --prefix PATH : ${lib.makeBinPath [ nodejs_24 ]}
    runHook postInstall
  '';
  meta = with lib; {
    description = "Z.ai terminal coding agent from the official ZCode distribution";
    homepage = "https://github.com/zai-org/ZCode";
    license = licenses.asl20;
    platforms = builtins.attrNames sources;
    mainProgram = "zcode";
  };
}
