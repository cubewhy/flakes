# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  pkgs,
  config,
  lib,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../locale/fonts.nix
    ../../locale/zh-cn.nix
    ../../software/steam.nix
    ../../software/fcitx5.nix
    ../../software/direnv.nix
    ../../software/nix-ld.nix
    ../../software/sccache.nix
    ../../software/desktop/plasma.nix
    ../../software/plymouth.nix
    ../../software/wireshark.nix
    # ../../software/cachyos.nix
    ../../software/tailscale.nix
    # ../../software/proxy/mihomo
    ../../software/proxy/v2raya.nix
    ../../software/virt/kvm.nix
    ../../software/virt/podman.nix
    ../../software/virt/waydroid.nix
    ../../software/virt/distrobox.nix
    ../../software/drivers/nvidia.nix
    ../../software/drivers/bluetooth.nix
    ../../software/drivers/remap-copilot.nix
    ../../software/drivers/opentabletdriver.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.initrd.kernelModules = [
    "tpm_crb"
    "tpm_tis"
    # "vfio_pci"
    # "vfio"
    # "vfio_iommu_type1"
  ];

  boot.initrd.luks.devices = {
    "luks-f5030deb-c3d5-42f7-812a-68994bfe9663" = {
      allowDiscards = true;
      bypassWorkqueues = true;
      crypttabExtraOpts = [ "tpm2-device=auto" ];
    };

    "luks-c01678b1-2176-41da-9b3e-b39d7fab3608" = {
      device = "/dev/disk/by-uuid/c01678b1-2176-41da-9b3e-b39d7fab3608";
      allowDiscards = true;
      bypassWorkqueues = true;
      crypttabExtraOpts = [ "tpm2-device=auto" ];
    };

    "cryptdata" = {
      device = "/dev/disk/by-uuid/9f9c80d1-5cbb-44a4-8c21-e96eab99dc97";
      allowDiscards = true;
      bypassWorkqueues = true;
      crypttabExtraOpts = [ "tpm2-device=auto" ];
    };
  };

  services.fstrim.enable = true;

  fileSystems."/home".options = lib.mkForce [
    "subvol=home"
    "noatime"
    "compress=zstd"
  ];

  fileSystems."/nix".options = lib.mkForce [
    "subvol=nix"
    "noatime"
    "compress=zstd"
  ];

  fileSystems."/mnt/data" = {
    device = "/dev/mapper/cryptdata";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
      "noatime"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /mnt/data 1777 root root -"
  ];

  networking.hostName = "qby-laptop";

  # Enable networking
  networking.networkmanager.enable = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  services.seatd.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."cubewhy" = {
    isNormalUser = true;
    description = "cubewhy";
    extraGroups = [
      "networkmanager"
      "wheel"
      "i2c"
      "wireshark"
      "dialout"
      "libvirtd"
      "uinput"
    ];
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  networking.networkmanager.wifi.powersave = false;

  boot.extraModprobeConfig = ''
    options snd_hda_intel power_save=0
    options iwlwifi power_save=0
    options iwlmvm power_scheme=1
    blacklist redmi_wmi
    blacklist wacom
    blacklist hid_uclogic
  '';

  boot.kernelParams = [
    "amd_iommu=on"
    "iommu=pt"
    "quiet"
    "gpiolib_acpi.ignore_wake=AMDI0030:00@4"

    # "vfio-pci.ids=10de:2d18,10de:22eb"
  ];

  boot.kernel.sysctl."kernel.sysrq" = 1;
  boot.kernel.sysctl."net.ipv4.tcp_fastopen" = 3;

  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="342d", ATTRS{idProduct}=="e487", MODE="0666", TAG+="uaccess"
    SUBSYSTEM=="usb", ATTRS{idVendor}=="342d", ATTRS{idProduct}=="e487", MODE="0666", TAG+="uaccess"

    SUBSYSTEM=="usb", ATTR{idVendor}=="362d", ATTR{idProduct}=="d20f", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="hidraw", ATTR{idVendor}=="362d", ATTR{idProduct}=="d20f", MODE="0660", TAG+="uaccess"
    ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="362d", ATTRS{idProduct}=="d20f", ATTR{power/wakeup}="disabled"
    SUBSYSTEM=="usb", ATTR{idVendor}=="362d", ATTR{idProduct}=="d107", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="hidraw", ATTR{idVendor}=="362d", ATTR{idProduct}=="d107", MODE="0660", TAG+="uaccess"
    ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="362d", ATTRS{idProduct}=="d107", ATTR{power/wakeup}="disabled"
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="362d", ATTR{idProduct}=="d20f", MODE="0660", TAG+="uaccess", TEST=="power/control", ATTR{power/control}="on"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="362d", ATTRS{idProduct}=="d20f", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="362d", ATTR{idProduct}=="d107", MODE="0660", TAG+="uaccess", TEST=="power/control", ATTR{power/control}="on"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="362d", ATTRS{idProduct}=="d107", MODE="0660", TAG+="uaccess"


    SUBSYSTEM=="usb", ATTR{idVendor}=="3434", ATTR{idProduct}=="d000", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="hidraw", ATTR{idVendor}=="3434", ATTR{idProduct}=="d000", MODE="0660", TAG+="uaccess"

    # ESP32-s3
    ATTRS{idVendor}=="303a", ATTRS{idProduct}=="1001", MODE="0666", TAG+="uaccess"

    # Gaomon M5 V2 / 256c:200e
    KERNEL=="hidraw*", ATTRS{idVendor}=="256c", ATTRS{idProduct}=="200e", MODE="0666"
    SUBSYSTEM=="usb", ATTR{idVendor}=="256c", ATTR{idProduct}=="200e", MODE="0666"
  '';

  nixpkgs.overlays = [
    (import ../../overlays/neovim.nix)
    (import ../../overlays/spectacle.nix)
  ];

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    wget
    git
    librewolf
    sbctl
    p7zip
    unrar
    bind
    ddcutil
    usbutils
    pciutils
    fd
    ripgrep
    unzip
    imagemagick
    sqlite
    gnumake
    nixfmt
    libva-utils
    nil
    btop
    tree
    uv
    gh
    file
    psmisc
    android-tools
    iw

    nodejs_24
    corepack
    tree-sitter
    gcc

    (pkgs.writeShellScriptBin "enterfhs" (builtins.readFile ../../scripts/enterfhs.sh))
  ];

  programs.neovim = {
    enable = true;
  };

  environment.variables = {
    EDITOR = "${config.programs.neovim.finalPackage}/bin/nvim";
  };

  services.flatpak = {
    enable = true;
    packages = [ ];
  };

  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  services.xserver.videoDrivers = [
    "amdgpu"
  ];

  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };

    nvidiaBusId = "PCI:1:0:0";
    amdgpuBusId = "PCI:7:0:0";
  };

  environment.sessionVariables = {
    # KWIN_DRM_DEVICES = "/dev/dri/card2:/dev/dri/card1";
    # KWIN_DISABLE_VULKAN = "1";
    KWIN_ALLOW_VULKAN_MGPU_COPIES = "1";
    NIXOS_OZONE_WL = "1";
  };

  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_rusty";
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  programs.gnupg.agent = {
    pinentryPackage = pkgs.pinentry-qt;
  };

  systemd.user.services.podman-restart = {
    description = "Podman Start All Containers With Restart Policy Set To Always Or Unless-Stopped";
    documentation = [ "man:podman-start(1)" ];
    wantedBy = [ "default.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    unitConfig = {
      StartLimitIntervalSec = 0;
    };

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Environment = [
        ''LOGGING="--log-level=info"''
        "PATH=/run/current-system/sw/bin"
      ];
      ExecStart = "${pkgs.podman}/bin/podman $LOGGING start --all --filter should-start-on-boot=true";
      ExecStop = "${pkgs.podman}/bin/podman $LOGGING stop --service --all";
    };
  };

  programs.appimage = {
    enable = true;
    binfmt = true;
    package = pkgs.appimage-run.override {
      extraPkgs =
        pkgs: with pkgs; [
          webkitgtk_4_1
          libsoup_3
        ];
    };
  };

  programs.nh = {
    enable = true;
    flake = "/home/cubewhy/flakes";
    clean = {
      enable = true;
      extraArgs = "--keep-since 4d --keep 3";
    };
  };

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  networking.firewall = rec {
    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
    allowedUDPPortRanges = allowedTCPPortRanges;
  };

  nix.settings = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://devenv.cachix.org"
      "https://nyx-cache.chaotic.cx/"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
    ];
  };

  nix.settings.trusted-users = [
    "root"
    "@wheel"
  ];

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
