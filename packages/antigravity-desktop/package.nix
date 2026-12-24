{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, makeDesktopItem, zstd
, alsa-lib, atk, cairo, cups, dbus, expat, gdk-pixbuf, glib, gtk3
, libdrm, libxkbcommon, libX11, libXcomposite, libXdamage, libXext
, libXfixes, libXrandr, mesa, nss, pango, at-spi2-atk, libnotify, libsecret, openssl, systemd, libusb1, tpm2-tss, libglvnd, vulkan-loader }:
let
  version = "2.43.1";
  sources = {
    x86_64-linux = {
      hash = "sha256-YP/Qq90HRaHJtFkjFb0i01d3UP3cw3WsQzjBX+USs4s=";
    };
    aarch64-linux = {
      hash = "sha256-MuYVvrYl19UsgJRl9Pw7/DNEYB8pivbVG1e47ckVf8g=";
    };
  };
  source = sources.${stdenv.hostPlatform.system};
  src = fetchurl {
    url = "https://github.com/mert-kurttutan/binary-flakes/releases/download/antigravity-desktop-v${version}/antigravity-desktop-linux-${stdenv.hostPlatform.parsed.cpu.name}.tar.zst";
    hash = source.hash;
  };
in stdenv.mkDerivation {
  pname = "antigravity-desktop";
  inherit version src;
  dontUnpack = true;
  nativeBuildInputs = [ autoPatchelfHook makeWrapper zstd ];
  buildInputs = [ alsa-lib atk cairo cups dbus expat gdk-pixbuf glib gtk3 libdrm libxkbcommon libX11 libXcomposite libXdamage libXext libXfixes libXrandr mesa nss pango at-spi2-atk libnotify libsecret openssl systemd libusb1 tpm2-tss vulkan-loader ];
  buildPhase = ''
    mkdir -p build
    tar --zstd -xf $src -C build
  '';
  installPhase = ''
    mkdir -p $out/opt/antigravity-desktop $out/bin $out/share
    cp -r build/* $out/opt/antigravity-desktop/
    binary=$(find $out/opt/antigravity-desktop -type f \( -name antigravity-app \) -perm -u+x | head -n 1)
    test -n "$binary"
    makeWrapper "$binary" $out/bin/antigravity-desktop \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libglvnd vulkan-loader libsecret ]}
    if [ -d $out/opt/antigravity-desktop/usr/share ]; then
      cp -r $out/opt/antigravity-desktop/usr/share/. $out/share/
    fi
    mkdir -p $out/share/applications
    cp ${makeDesktopItem {
      name = "antigravity-desktop";
      desktopName = "Antigravity";
      exec = "antigravity-desktop %U";
      terminal = false;
      categories = [ "Development" ];
    }}/share/applications/* $out/share/applications/
  '';
  meta = with lib; {
    description = "Google Antigravity desktop application (prebuilt binary)";
    homepage = "https://antigravity.google";
    license = licenses.unfree;
    platforms = builtins.attrNames sources;
    mainProgram = "antigravity-desktop";
  };
}
