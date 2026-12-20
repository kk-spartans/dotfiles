{
  config,
  lib,
  pkgs,
  inputs,
  modulesPath,
  ...
}:

{
  imports = [
    inputs.spartans.nixosModules.spartans
    ./disko.nix
    ./hardware-configuration.nix
    ../../modules/services/t3-server.nix
  ];

  # The laptop runs t3code but is not the gateway, so the helper serves
  # t3code.kk-spartans.devices.spartans from the local t3 port. The gateway
  # host does not need a helper -- it proxies its own applications.
  spartans = {
    enable = true;
    helper.enable = true;
    caCertificate = ./../../certs/spartans-root.crt;
  };

  services.sunshine = {
    enable = true;
    autoStart = false;
    capSysAdmin = true;
    openFirewall = true;
  };

  # nixpkgs' patch-nupkgs runs patchelf on every ELF in every NuGet package,
  # including foreign-architecture binaries (naps2 pulls in arm64 runtimes)
  # and binaries that patchelf 0.19 aborts on (the protoc in Grpc.Tools).
  # Skip anything that is not for this system and patch the rest with the
  # older, more forgiving patchelf.
  nixpkgs.overlays = [
    (final: prev: {
      dotnetCorePackages = prev.dotnetCorePackages.overrideScope (
        self: super: {
          patchNupkgs = super.patchNupkgs.override {
            patchelf = prev.writeShellScriptBin "patchelf" ''
              real=${prev.patchelfUnstable}/bin/patchelf
              if [ "''${1-}" = "--print-interpreter" ]; then
                for f; do :; done
                machine=$(${prev.coreutils}/bin/od -An -tu2 -j18 -N2 "$f" | ${prev.coreutils}/bin/tr -d '[:space:]')
                if [ "$machine" != "${
                  toString (
                    {
                      x86_64 = 62;
                      i686 = 3;
                      aarch64 = 183;
                    }
                    .${prev.stdenv.hostPlatform.parsed.cpu.name} or 0
                  )
                }" ]; then
                  echo "skipping non-native ELF ($machine): $f" >&2
                  exit 1
                fi
              fi
              if [ "''${1-}" = "--add-rpath" ]; then
                for f; do :; done
                if ! "$real" "$@" 2>/dev/null; then
                  echo "patchelf could not add an rpath to $f, leaving it alone" >&2
                fi
                exit 0
              fi
              exec "$real" "$@"
            '';
          };
        }
      );
    })
    # llama-cpp 1.1.1 (from nixpkgs master via nix-packages) crashes on CPUs
    # without AVX2 (Illegal instruction during npm run build). This build host
    # lacks AVX2, so skip the crashing npm frontend build until nix-packages
    # follows root's nixpkgs which has a working llama-cpp version.
    (final: prev: {
      llama-cpp = prev.llama-cpp.overrideAttrs (old: {
        preConfigure = "";
        postInstall = (old.postInstall or "") + ''
          echo "skipping npm build for llama-cpp (no AVX2 on this host)"
        '';
      });
    })
  ];

  boot.kernelParams = [ "resume=/dev/disk/by-label/swap" ];
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # VFIO passthrough: flip BIOS to Hybrid (Discrete disables Intel 00:02.0), then set true and change flake gpu to "intel"
  my.vfio.enable = false;

  nix.distributedBuilds = true;
  nix.buildMachines = [
    {
      hostName = "mac-pro.devices.spartans";
      system = "x86_64-linux";
      protocol = "ssh-ng";
      sshUser = "kk-spartans";
      maxJobs = 24;
      speedFactor = 2;
      supportedFeatures = [
        "nixos-test"
        "benchmark"
        "big-parallel"
        "kvm"
      ];
    }
  ];

  virtualisation.waydroid = {
    enable = true;
    package = pkgs.waydroid-nftables;
  };

  programs.appimage = {
    enable = true;
    binfmt = true;
  };
  home-manager.users.kk-spartans.home.packages = [ pkgs.kiwix-tools ];
  home-manager.users.kk-spartans.wayland.windowManager.hyprland.settings = {
    monitor = [
      {
        output = "HDMI-A-2";
        mode = "1920x1080@60.00Hz"; # EDID max is 60Hz
        position = "0x0";
        scale = 1;
      }
      {
        output = "eDP-1";
        mode = "1920x1080@60.00Hz";
        position = "0x1080";
        scale = 1;
      }
    ];
    workspace_rule = [
      {
        workspace = "1";
        monitor = "HDMI-A-2";
        default = true;
        persistent = false;
      }
      {
        workspace = "2";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "3";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "4";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "5";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "6";
        monitor = "HDMI-A-2";
        default = true;
        persistent = false;
      }
      {
        workspace = "7";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "8";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "9";
        monitor = "HDMI-A-2";
        persistent = false;
      }
      {
        workspace = "10";
        monitor = "HDMI-A-2";
        persistent = false;
      }
    ];
  };
}
