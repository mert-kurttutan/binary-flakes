{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, zstd, bash, git, ripgrep, fd, libxcb }:
let
  version = "1.12.0";
  sources = {
    x86_64-linux = {
      hash = "sha256-yL+4nlT/DRKsdn2mWMr4rVMq563x3LfWbzkBNRzes0c=";
    };
    aarch64-linux = {
      hash = "sha256-P+Kzyolqpacb1PVeGyJz5yQgUFY2Amwe3WlOzt7sbp8=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
in stdenv.mkDerivation {
  pname = "pi-agent";
  inherit version;
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/pi-agent-v${version}/pi-agent-linux-${stdenv.hostPlatform.parsed.cpu.name}.tar.zst";
    hash = source.hash;
  };
  dontUnpack = true;
  # The Bun executable embeds its runtime; stripping can damage it.
  dontStrip = true;
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  buildInputs = [ stdenv.cc.cc.lib libxcb ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/pi-agent $out/bin
    tar --zstd -xf $src -C $out/lib/pi-agent --strip-components=2
    test -x $out/lib/pi-agent/pi
    test -f $out/lib/pi-agent/package.json
    test -f $out/lib/pi-agent/theme/dark.json
    install -Dm644 ${./LICENSE} $out/share/licenses/pi-agent/LICENSE
    makeWrapper $out/lib/pi-agent/pi $out/bin/pi \
      --set PI_PACKAGE_DIR $out/lib/pi-agent \
      --set PI_SKIP_VERSION_CHECK 1 \
      --prefix PATH : ${lib.makeBinPath [ bash git ripgrep fd ]}
    runHook postInstall
  '';
  meta = with lib; {
    description = "Pi terminal coding agent (standalone binary)";
    homepage = "https://github.com/earendil-works/pi";
    license = licenses.mit;
    platforms = builtins.attrNames sources;
    mainProgram = "pi";
  };
}
