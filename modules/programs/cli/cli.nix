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
    ./nix/nix.nix
    ./shell/fish.nix

    ./benchmarking.nix
    ./docker.nix
    ./tailscale.nix
  ];

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "electron-40.10.5"
  ];
  nixpkgs.overlays = [ inputs.rust-overlay.overlays.default ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    extra-substituters = [
      "https://herdr.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "herdr.cachix.org-1:3nH7IStRsS0ASfdonA0DCRR2ZrSCeWitZ7Kwew0cR4I="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  system.stateVersion = "26.11";

  services.devmon.enable = true;
  services.openssh.enable = true;
  security.rtkit.enable = true;

  services.dbus = {
    enable = true;
    implementation = lib.mkForce "dbus";
  };

  programs.fuse.enable = true;

  home-manager.users.kk-spartans = {
    imports = [
      inputs.catppuccin.homeModules.catppuccin

      ./llms/llms.nix
      ./dev/dev.nix
      ./git/git.nix

      ./files.nix
      ./media.nix
      ./networking.nix
      ./utils/utils.nix
    ];

    home.packages = with pkgs; [
      gnupg
      jq
      bitwarden-cli
      cowsay
    ];

    catppuccin.autoEnable = false;
    programs.home-manager.enable = true;
  };
}
