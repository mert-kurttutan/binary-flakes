{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, nodejs_24, bash, git, ripgrep, zstd }:
let
  # Source release; built once in CI, consumed as a prebuilt tar.zst.
  version = "0.18.4-source.1";
  sources = {
    x86_64-linux = {
      hash = "sha256-CrJQjDn9bYIjnRs/cWniXvKr1FatOxlpp5BbsCFCmj0=";
    };
    aarch64-linux = {
      hash = "sha256-HkChCGaBBnZ95D/J97ZA2Gelf2yKuyuQjSjSWvceyoY=";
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
    resources=$out/lib/zcode/agent
    test -f "$resources/zcode.cjs"
    test -f "$resources/node_modules/@zcode/tui/dist/index.js"
    test -f "$resources/provider/zcode-builtin.json"
    makeWrapper ${nodejs_24}/bin/node $out/bin/zcode \
      --add-flags "$resources/zcode.cjs" \
      --set ZCODE_BUILTIN_PROVIDER_CONFIG_FILE "$resources/provider/zcode-builtin.json" \
      --set ZCODE_RG_BINARY ${ripgrep}/bin/rg \
      --prefix PATH : ${lib.makeBinPath [ nodejs_24 bash git ripgrep ]}
    runHook postInstall
  '';
  meta = with lib; {
    description = "Z.ai terminal coding agent built from pinned ZCode sources";
    homepage = "https://github.com/zai-org/ZCode";
    license = licenses.asl20;
    platforms = builtins.attrNames sources;
    mainProgram = "zcode";
  };
}
