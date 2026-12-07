{
  config,
  lib,
  pkgs,
  inputs,
  gpu,
  ...
}:
{
  environment.pathsToLink = [ "/sbin" ];

  programs.nix-ld = {
    enable = true;
    libraries =
      with pkgs;
      [
        stdenv.cc.cc.lib
        zlib
        (lib.getLib openssl)
        (lib.getLib systemd)
        libselinux
        glibc
        nss
        nspr
        expat
        glib
        cups
        libdrm
        libxkbcommon
        libxcomposite
        libxdamage
        libxrandr
        libxfixes
        libxext
        libxrender
        libxcb
        libX11
        mesa
        pango
        cairo
        freetype
        fontconfig
        harfbuzz
        at-spi2-atk
        atk
        pulseaudio
        alsa-lib
        pcre2 # pcre (PCRE1) was removed from nixpkgs as EOL; pcre2 is its successor
        elfutils
        libffi
        dbus
        libpng
        libgbm
      ]
      ++ lib.optionals (gpu == "nvidia") [
        (lib.getLib config.hardware.nvidia.package)
      ];
  };

  environment.systemPackages =
    with pkgs;
    lib.optionals pkgs.stdenv.hostPlatform.isx86 [
      steam-run
    ]
    ++ [
      gnumake
      pkg-config
      autoconf
      automake
      libtool
    ];
}
