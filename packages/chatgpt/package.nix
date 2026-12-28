{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, zstd
, alsa-lib, atk, cairo, cups, dbus, expat, gdk-pixbuf, glib, gtk3
, libdrm, libxkbcommon, libX11, libXcomposite, libXdamage, libXext
, libXfixes, libXrandr, mesa, nss, pango, at-spi2-atk, libnotify, libsecret, openssl, systemd, libusb1, tpm2-tss, libglvnd, vulkan-loader, qt5, qt6 }:
let
  version = "26.1218.102019";
  sources = {
    x86_64-linux = {
      hash = "sha256-kkvCmPl5Ocw9A/MAE+/+IIltGtcYhsDKlTiDgEy2TDw=";
    };
    aarch64-linux = {
      hash = "sha256-E6rlWNINaoLe58TF9/z6yZ5AMgeDfhyeimQJJYnCc2M=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/chatgpt-v${version}/chatgpt-linux-${stdenv.hostPlatform.parsed.cpu.name}.tar.zst";
    hash = source.hash;
  };
in stdenv.mkDerivation {
  pname = "chatgpt";
  inherit version src;
  dontUnpack = true;
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  buildInputs = [ alsa-lib atk cairo cups dbus expat gdk-pixbuf glib gtk3 libdrm libxkbcommon libX11 libXcomposite libXdamage libXext libXfixes libXrandr mesa nss pango at-spi2-atk libnotify libsecret openssl systemd libusb1 tpm2-tss vulkan-loader "${lib.getLib qt5.qtbase}" "${lib.getLib qt6.qtbase}" ];
  buildPhase = ''
    mkdir -p build
    tar --zstd -xf $src -C build
  '';
  installPhase = ''
    mkdir -p $out/opt/chatgpt $out/bin $out/share
    cp -r build/* $out/opt/chatgpt/
    binary=$(find $out/opt/chatgpt -type f \( -name ChatGPT \) -perm -u+x | head -n 1)
    test -n "$binary"
    makeWrapper "$binary" $out/bin/chatgpt \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libglvnd vulkan-loader libsecret ]}
    if [ -d $out/opt/chatgpt/usr/share ]; then
      cp -r $out/opt/chatgpt/usr/share/. $out/share/
    fi
  '';
  meta = with lib; {
    description = "ChatGPT desktop application (prebuilt binary)";
    homepage = "https://chatgpt.com";
    license = licenses.unfree;
    platforms = builtins.attrNames sources;
    mainProgram = "chatgpt";
  };
}
