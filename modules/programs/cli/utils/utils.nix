{
  config,
  lib,
  pkgs,
  inputs,
  minimal,
  ...
}:
{
  imports = [
    # ./lazy.nix
    ./tokscale.nix
    ./fast-cli.nix
    ./gogcli.nix
  ]
  ++ lib.optionals (!minimal) [
    ./ocrmypdf.nix
    ./totp-cli.nix
  ];


  home.packages =
    with pkgs;
    [
      psmisc
      ripgrep
      immich-go
      sqlite
      bc
      cage
      fkill
      discrawl
      (writeShellScriptBin "python3" ''
        exec ${uv}/bin/uvx python "$@"
      '')
    ]
    ++ lib.optionals (!minimal) [
      terminal-browser
      pwgen
      kitty
    ];
}
