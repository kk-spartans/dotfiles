{
  config,
  lib,
  pkgs,
  gpu,
  ...
}:
let
  validGpus = [
    "amd"
    "amd-si"
    "nvidia"
    "intel"
    "none"
  ];
  hasGpu = gpu != "none";
  isAmd = gpu == "amd" || gpu == "amd-si";
  isAmdSi = gpu == "amd-si";
  isModernAmd = gpu == "amd";
  isNvidia = gpu == "nvidia";
  isIntel = gpu == "intel";
in
{
  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = builtins.elem gpu validGpus;
          message = ''gpu must be one of: "amd", "amd-si", "nvidia", "intel", or "none"'';
        }
      ];
    }

    {
      hardware.graphics = {
        enable = true;
        extraPackages =
          with pkgs;
          lib.optionals isIntel [
            intel-media-driver
            libva-vdpau-driver
            libvdpau-va-gl
          ]
          ++ lib.optionals isModernAmd [
            rocmPackages.clr.icd
          ]
          ++ lib.optionals isIntel [
            intel-compute-runtime
            vpl-gpu-rt
          ];
      };

      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = if isAmd then "radeonsi" else "iHD";
      };

      home-manager.users.kk-spartans.home.packages = with pkgs; [
        mesa-demos
      ];

      services.xserver = {
        xkb = {
          layout = "us";
          variant = "";
        };
      };
    }

    (lib.mkIf isNvidia {
      boot.kernelParams = [
        "nvidia-drm.modeset=1"
        "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
      ];
      nixpkgs.config.cudaSupport = true;
      hardware.graphics.enable32Bit = true;
      services.xserver.videoDrivers = [ "nvidia" ];

      hardware.nvidia = {
        open = false;
        modesetting.enable = true;
        package = config.boot.kernelPackages.nvidiaPackages.production;

        powerManagement = {
          # Required with PreserveVideoMemoryAllocations so systemd can save
          # and restore NVIDIA VRAM around suspend and hibernate.
          enable = true;
          finegrained = true;
        };

        # Hybrid (muxless) BIOS: Intel iGPU drives the internal eDP panel,
        # NVIDIA dGPU drives the external HDMI port. External monitors
        # therefore require Hyprland/Aquamarine to open both DRM devices
        # (see AQ_DRM_DEVICES in hyprland/sddm.nix); PRIME offload still
        # lets apps render on the NVIDIA from the Intel-primary compositor.
        prime = {
          offload.enable = true;
          offload.enableOffloadCmd = true;
          intelBusId = "PCI:0:2:0";
          nvidiaBusId = "PCI:1:0:0";
        };
      };

      # NOTE: do not add "nvidia" to boot.initrd.kernelModules. With
      # NVreg_PreserveVideoMemoryAllocations=1 the driver loaded in the
      # initrd refuses pci_pm_freeze (-EIO) during hibernate resume because
      # nothing runs the /proc/driver/nvidia/suspend handshake there, so
      # resume always aborts ("Failed to load image, recovering") and the
      # machine cold-booted. This is unrelated to Hyprland opening the
      # NVIDIA DRM device in the running system (external HDMI needs it):
      # there, powerManagement above installs the nvidia-{suspend,resume,
      # hibernate} systemd services that perform the handshake. Keep
      # NVIDIA out of the initrd, keep powerManagement.enable = true.

      # Stable, colon-free names for AQ_DRM_DEVICES. cardN numbering is
      # not stable across boots and /dev/dri/by-path/*pci-0000:XX:YY.Z*
      # contains ':' which Aquamarine splits on.
      services.udev.extraRules = ''
        SUBSYSTEM=="drm", KERNEL=="card*", KERNELS=="0000:00:02.0", ATTRS{vendor}=="0x8086", SYMLINK+="dri/igpu"
        SUBSYSTEM=="drm", KERNEL=="card*", KERNELS=="0000:01:00.0", ATTRS{vendor}=="0x10de", SYMLINK+="dri/nvidia-dgpu"
      '';
      environment.systemPackages = with pkgs.cudaPackages; [
        cudatoolkit
        cuda_nvcc
        cuda_cudart
      ];
    })

    (lib.mkIf isAmd {
      services.xserver.videoDrivers = [ "amdgpu" ];
      boot.initrd.kernelModules = [ "amdgpu" ];
      hardware.graphics.enable32Bit = true;
    })

    (lib.mkIf isAmdSi {
      boot.kernelParams = [
        "radeon.si_support=0"
        "amdgpu.si_support=1"
      ];
      services.xserver.videoDrivers = [ "amdgpu" ];
      boot.initrd.kernelModules = [ "amdgpu" ];
      hardware.graphics.enable32Bit = true;
    })

    (lib.mkIf isIntel {
      services.xserver.videoDrivers = [ "modesetting" ];
      hardware.graphics.enable32Bit = true;
    })

    (lib.mkIf (!hasGpu) {
      services.xserver.videoDrivers = [ "modesetting" ];

      boot.blacklistedKernelModules = [
        "nvidia"
        "nvidia_drm"
        "nvidia_modeset"
        "nouveau"
      ];

      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="pci", ATTRS{vendor}=="0x10de", ATTR{remove}="1"
      '';
    })
  ];
}
