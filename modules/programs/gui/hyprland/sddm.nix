{
  lib,
  config,
  pkgs,
  gpu,
  ...
}:

# i never saw the sddm default theme
# i didn't even know how sddm worked
# i just knew it launched on boot and started my compositor instead of me doing it thru the tty

# but one day, i broke the theme
# and i saw a screen that looked extremely familiar:
# almost all enterprises (gas stations, supermarkets, whatever) running linux use sddm.

# a peice of legacy software was making its way into my computer
# i had to nuke it.

{
  imports = [
    ./autologin.nix # i feel its better importing it here since they're mutually exclusive
  ];

  programs.hyprland.withUWSM = true;
  services.displayManager.sddm.wayland.enable = false; # you dont need one, do you? save some battery

  services.displayManager.sddm = {
    enable = false; # same here
    package = pkgs.kdePackages.sddm;

    extraPackages = [
      pkgs.kdePackages.qtdeclarative
      pkgs.kdePackages.qtsvg
      pkgs.kdePackages.qt5compat
      pkgs.kdePackages.breeze
    ];

    settings = {
      Theme = {
        CursorTheme = "breeze_cursors";
        CursorSize = "32";
      };

      General = {
        CursorTheme = "breeze_cursors";
        CursorSize = "32";
      };
    };
  };

  home-manager.users.kk-spartans = {
    xdg.configFile."uwsm/env".text = ''
      export XCURSOR_THEME=macOS
      export HYPRCURSOR_THEME=macOS
      export XCURSOR_SIZE=32
      export HYPRCURSOR_SIZE=32
      export XDG_SESSION_TYPE=wayland
      export QT_QPA_PLATFORMTHEME=gtk3
      export QT_STYLE_OVERRIDE=adwaita-dark
      export QT_FONT_DPI=96
      export GSETTINGS_SCHEMA_DIR=${pkgs.gsettings-desktop-schemas}/share/glib-2.0/schemas
    ''
    + lib.optionalString (gpu == "nvidia") ''
      # Both GPUs, NVIDIA primary. The external HDMI port is wired to the
      # NVIDIA dGPU (HDMI-A-2), so pinning only the Intel card left it black:
      # Aquamarine never opened the NVIDIA DRM device. Intel-primary also
      # fails: multigpu allocations are linear Intel buffers that NVIDIA
      # scanout rejects (atomic commit EINVAL every frame, connector stays
      # disabled, monitor shows no signal). NVIDIA-primary makes scanout
      # native and eDP-1 copies over PRIME. Colon-free udev symlinks (see
      # platforms/gpu.nix) instead of cardN/by-path, whose numbers move and
      # whose names contain ':' separators.
      export AQ_DRM_DEVICES=/dev/dri/nvidia-dgpu:/dev/dri/igpu
      export LIBVA_DRIVER_NAME=nvidia
      export __GLX_VENDOR_LIBRARY_NAME=nvidia
    '';
  };
}
