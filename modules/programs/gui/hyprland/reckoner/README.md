# Reckoner, ported to Nix

[Reckoner](https://reckonershell.pages.dev) — a Hyprland + Quickshell desktop
shell (bar, launcher, notifications, clipboard, calendar, wifi, audio, media,
emoji, wallpapers, system monitor, focus timer, power menu) — vendored into
this repo and wired up with home-manager instead of upstream's Arch
`install.sh`/`sync.sh`.

- Upstream: <https://github.com/Narla7/my-dotfiles> @ `d69ead8087033ae4bd30f2f8a3e0473172996909` (MIT, see `LICENSE` here)
- Site: <https://reckonershell.pages.dev>
- This port: **only the Quickshell shell**. Upstream's `hyprland.lua`
  (looks, binds, workspaces), kitty gruvbox theme, btop/starship/fastfetch,
  `install.sh`/`making.sh` and the Arch ISO are intentionally not ported —
  this repo's hypr config, kitty config, etc. stay authoritative. Only
  `quickshell/` (plus `hypr/flowstate.sh`, which the QML shells out to) came
  over, and only `wallpapers/rockman.png` of upstream's 25 MB wallpaper pile,
  since that's the fallback `Wallpaper.qml` actually references.

## How it installs

`reckoner.nix` (imported from `hyprland.nix`) does the equivalent of
upstream's `install.sh`:

- `xdg.configFile."quickshell/reckoner"` — the QML, as a *named* quickshell
  config (`recursive = true`, so real dirs + per-file symlinks; images you
  drop in `wallpapers/` survive rebuilds, and runtime state goes to
  `~/.local/state/narla-shell` / `flowstate` as upstream intends).
  `hypr/flowstate.sh` lands at `~/.config/hypr/flowstate.sh`, the absolute
  path `Bar.qml`/`FlowstatePanel.qml` exec.
- `systemd.user.services.reckoner` — `qs -c reckoner`, wanted by
  `graphical-session.target` (same pattern as waybar/awww here).
- `systemd.user.services.cliphist` — upstream's `wl-paste --watch cliphist
  store` unit, with store paths.
- Packages: `quickshell cliphist wl-clipboard libnotify networkmanager
  wireplumber bash coreutils findutils sound-theme-freedesktop`
  (`playerctl`/`brightnessctl`/`hyprshot` were already installed elsewhere;
  JetBrains Mono is already in `fonts.nix`).

Importing it **replaces** four existing pieces (commented out in
`hyprland.nix`, uncomment to revert):

| Replaced | By | Why |
| --- | --- | --- |
| `waybar/waybar.nix` | reckoner `Bar.qml` | two bars |
| `swaync/swaync.nix` | reckoner's `NotificationServer` | two notification daemons fight over the session bus; upstream's installer warns about exactly this |
| `vicinae.nix` | reckoner launcher/clipboard/emoji panels | `SUPER+SPACE` etc. |
| `wallpaper/wallpaper.nix` (awww + spotify-art) | reckoner `Wallpaper.qml` | two background layers |

## Keybinds

Upstream keys, except where this repo already had a load-bearing bind —
those keep their key and the reckoner panel moves to `SUPER+ALT+…`
(`SUPER+E` nautilus, `SUPER+C` ie-r, `SUPER+A` spotify workspace,
`SUPER+L` hyprlock, `SUPER+SHIFT+W` close window all stay put).
`SUPER+SHIFT+SPACE` (float) and `SUPER+period` (move col) also stay, so
upstream's `togglebar`/`dismissAll` binds are dropped (still available via
`qs ipc call bar togglebar` / `qs ipc call notifications dismissAll`).
Screenshots stay on `hyprshot-live` (`Print`…).

| Key | Panel |
| --- | --- |
| `SUPER+SPACE` | app launcher (was vicinae) |
| `SUPER+RETURN` | kitty (`SUPER+Q` still works too) |
| `SUPER+ESCAPE` | system menu |
| `SUPER+M` / `SUPER+SHIFT+M` | calendar / media |
| `SUPER+N` | notifications |
| `SUPER+W` | wifi |
| `SUPER+R` | system monitor |
| `SUPER+ALT+E` / `+C` / `+A` / `+W` / `+L` | emoji / clipboard / audio / wallpaper / focus timer |
| `Caps_Lock` (non-consuming) | instant bar caps indicator |

## Nix divergences from upstream

Small, marked with `Nix divergence` comments in the patched files:

1. `quickshell/TypingFeedback.qml` — upstream plays the keystroke blip with
   QtMultimedia's `SoundEffect`, but nixpkgs' quickshell is built without
   `qt6.qtmultimedia`, so the import dies. Replaced with detached
   `pw-play` (already needed for flowstate bells). The unused
   `import QtMultimedia` in `Launcher.qml` is dropped for the same reason.
2. `quickshell/EmojiPicker.qml` — upstream reads the hardcoded
   `/usr/share/noctalia/assets/emoji.json`. Vendored here as
   `assets/emoji.json` (from noctalia-shell @
   `6025fe656ae5252df03e668aa072f4f1b9a13b5c`; pulling in all of
   noctalia-shell just for emoji data seemed excessive) and resolved
   relative to the config dir, with `$RECKONER_EMOJI_JSON` as override.
3. `quickshell/WallpaperSwitcher.qml` — upstream deploys the config to
   `~/.config/quickshell/` root and lists `…/quickshell/wallpapers`; the
   named `reckoner` config lives one level deeper, so `wallDir` points at
   `…/quickshell/reckoner/wallpapers`.
4. `flowstate.sh` — bell sounds were hardcoded under
   `/usr/share/sounds/freedesktop/stereo`; now `$FREEDESKTOP_SOUND_DIR`
   (set by the systemd unit from `pkgs.sound-theme-freedesktop`), falling
   back to the upstream path.
5. Autostart/binds are expressed in `reckoner.nix` (systemd user service +
   `hl.bind`s) rather than upstream's `hl.on("hyprland.start", …)` +
   `systemctl --user enable --now cliphist.service` in `hyprland.lua`.

## Updating the vendored copy

Copy `quickshell/*.qml`, `arch.svg`, `assets/type.wav`,
`wallpapers/rockman.png` and `hypr/flowstate.sh` from a fresh upstream
checkout, then re-apply the five divergences above (grep for
`Nix divergence`) and bump the upstream commit in `reckoner.nix`.
