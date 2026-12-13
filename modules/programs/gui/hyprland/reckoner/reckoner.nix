{
  pkgs,
  ...
}:
{
  # Reckoner (https://reckonershell.pages.dev, upstream
  # github.com/Narla7/my-dotfiles @ d69ead8087033ae4bd30f2f8a3e0473172996909)
  # ported to NixOS/home-manager. Only the Quickshell shell is ported —
  # upstream's hyprland.lua looks/binds/workspaces, kitty gruvbox theme,
  # btop/starship/fastfetch configs and the Arch ISO installer are not;
  # this repo's own hypr/looks/binds and kitty config stay in charge.
  # See README.md in this directory for the Nix divergence list.
  #
  # Importing this replaces waybar (reckoner Bar), swaync (reckoner's own
  # NotificationServer — two notification daemons fight over the session
  # bus), vicinae's launcher/clipboard/emoji binds, and the awww dynamic
  # wallpaper (reckoner has its own background layer). hyprland.nix
  # comments those imports out; uncomment them and drop this import to
  # go back.

  home.packages = with pkgs; [
    quickshell
    cliphist
    wl-clipboard
    libnotify
    networkmanager # nmcli, driven by WifiPanel.qml
    wireplumber # wpctl + pw-play, driven by Bar/AudioPanel/flowstate.sh
    bash # QML Process commands spawn bash/sh by name all over
    coreutils # cat
    findutils # find, used by WallpaperSwitcher.qml
    sound-theme-freedesktop # flowstate bells (see FREEDESKTOP_SOUND_DIR)
    # playerctl/brightnessctl come from gui.nix, hyprshot from hyprshot.nix,
    # JetBrains Mono from fonts.nix (nerd-fonts.jetbrains-mono).
  ];

  # Named quickshell config: ~/.config/quickshell/reckoner/, started with
  # `qs -c reckoner`. recursive = real directories + per-file symlinks, so
  # user images dropped in wallpapers/ and QML state files in ~/.config/hypr/
  # survive rebuilds (state proper lives in ~/.local/state, untouched).
  xdg.configFile = {
    "quickshell/reckoner" = {
      recursive = true;
      source = ./quickshell;
    };

    # Bar.qml/FlowstatePanel.qml exec this by absolute path.
    "hypr/flowstate.sh" = {
      source = ./flowstate.sh;
      executable = true;
    };
  };

  systemd.user.services = {
    reckoner = {
      Unit = {
        Description = "Reckoner Quickshell shell";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.quickshell}/bin/qs -c reckoner";
        Restart = "on-failure";
        RestartSec = 5;
        Environment = [
          "FREEDESKTOP_SOUND_DIR=${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo"
        ];
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };

    # Upstream's clipboard-history daemon (systemd/user/cliphist.service),
    # with store paths instead of /usr/bin.
    cliphist = {
      Unit = {
        Description = "Clipboard history daemon (cliphist store via wl-paste --watch)";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store";
        Restart = "always";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };

  # Binds follow upstream, except where this repo already had a
  # load-bearing bind on the same key — those keep their key and the
  # reckoner panel moves to SUPER+ALT+<key>:
  #   SUPER+E      nautilus        (binds.nix)      emoji      -> SUPER+ALT+E
  #   SUPER+C      ie-r            (ie-r.nix)       clipboard  -> SUPER+ALT+C
  #   SUPER+A      spotify ws      (spotify.nix)    audio      -> SUPER+ALT+A
  #   SUPER+L      hyprlock        (hyprlock.nix)   flowstate  -> SUPER+ALT+L
  #   SUPER+SHIFT+W close window   (binds.nix)      wallpaper  -> SUPER+ALT+W
  # SUPER+SPACE was vicinae's launcher (vicinae.nix no longer imported).
  # Upstream's SUPER+SHIFT+SPACE togglebar and SUPER+period dismissAll
  # binds are dropped: float-toggle and move+col live on those keys.
  # Print screenshots stay on hyprshot-live (hyprshot.nix).
  wayland.windowManager.hyprland.extraConfig = ''
    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("qs ipc call bar launcher"))
    hl.bind("SUPER + RETURN", hl.dsp.exec_cmd("uwsm app -- kitty"))
    hl.bind("SUPER + ESCAPE", hl.dsp.exec_cmd("qs ipc call bar system"))
    hl.bind("SUPER + ALT + E", hl.dsp.exec_cmd("qs ipc call bar emoji"))
    hl.bind("SUPER + ALT + C", hl.dsp.exec_cmd("qs ipc call bar clipboard"))
    hl.bind("SUPER + M", hl.dsp.exec_cmd("qs ipc call bar calendar"))
    hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("qs ipc call bar mpris"))
    hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call bar notifications"))
    hl.bind("SUPER + W", hl.dsp.exec_cmd("qs ipc call bar wifi"))
    hl.bind("SUPER + ALT + A", hl.dsp.exec_cmd("qs ipc call bar audio"))
    hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd("qs ipc call bar wallpaper"))
    hl.bind("SUPER + ALT + L", hl.dsp.exec_cmd("qs ipc call bar flowstate"))
    hl.bind("SUPER + R", hl.dsp.exec_cmd("qs ipc call bar sysmon"))

    hl.bind("Caps_Lock", function() hl.exec_cmd("qs ipc call bar caps") end, { non_consuming = true })
  '';
}
