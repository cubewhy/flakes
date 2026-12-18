{
  pkgs,
  lib,
  config,
  ...
}:

{
  imports = [
    ./software/lazygit.nix
  ];

  home.stateVersion = "26.05";

  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";

    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    secrets.smtp_password = { };
  };

  home.packages = with pkgs; [
    hyfetch
    fastfetch

    osu-lazer-bin
    obs-studio
    thunderbird
    ayugram-desktop
    cotp
    krita
    gimp
    wl-clipboard
    haruna
    sccache
    neovim
    wineWow64Packages.stable
    uv

    nerd-fonts.jetbrains-mono

    mutt-wizard
    urlscan
    neomutt
    public-inbox
    procmail
    isync
    msmtp
    pass
    gnupg
    curl
    abook
    notmuch
    lynx
    libnotify
  ];

  programs.aria2 = {
    enable = true;
    systemd.enable = true;
    settings = {
      dir = "/home/cubewhy/Downloads";
      continue = true;
      max-connection-per-server = 16;
      split = 16;
      min-split-size = "1M";
      rpc-listen-all = false;
      rpc-listen-port = 6800;
      rpc-allow-origin-all = true;
    };
  };

  programs.tmux = {
    enable = true;
    prefix = "M-\\\\";
    terminal = "tmux-256color";
    mouse = true;
  };

  xdg.configFile."mutt/wizard".source = "${pkgs.mutt-wizard}/share/mutt-wizard";

  home.activation.fixMuttWizardPaths = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    dir="${config.xdg.configHome}/mutt"
    pattern='/nix/store/[a-z0-9]{32}-mutt-wizard-[^/[:space:]]+/share/mutt-wizard/'

    for rc in "$dir/muttrc" "$dir"/accounts/*.muttrc; do
      [[ -f "$rc" && ! -L "$rc" ]] || continue
      if ${pkgs.gnugrep}/bin/grep -Eq "$pattern" "$rc"; then
        run ${pkgs.gnused}/bin/sed -Ei "s|$pattern|$dir/wizard/|g" "$rc"
      fi
    done
  '';

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
    "$HOME/.npm-global/bin"
  ];

  home.file.".cargo/config.toml".text = ''
    [build]
    rustc-wrapper = "sccache"

    [target.x86_64-unknown-linux-gnu]
    linker = "clang"
    rustflags = ["-C", "link-arg=-fuse-ld=mold"]
  '';

  dconf.settings = {
    "org/virt-manager/virt-manager/connections" = {
      autoconnect = [
        "qemu:///system"
        "lxc:///"
      ];
      uris = [
        "qemu:///system"
        "lxc:///"
      ];
    };
  };

  programs.kitty = {
    enable = true;
    settings = {
      font_family = "family=\"JetBrainsMono Nerd Font\"";

      font_size = 12.0;

      cursor_blink_interval = 0;
      clipboard_control = "write-clipboard write-primary read-clipboard read-primary";
    };
  };

  programs.bash.enable = true;
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    enableZshIntegration = true;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      rebuild = "nh os switch";
      rebuild-boot = "nh os boot";
      upgrade-system = "nh os boot --update";
      ollama = "podman exec -it ollama ollama";
    };

    initContent = ''
      v() {
        zi "$@" && nvim
      }

      if [[ -z "$DISTROBOX_ENTERED" && ! -f /run/.containerenv ]]; then
        dev-run() {
          distrobox enter dev -- bash -ic "$*"
        }

        # nvim() {
        #   distrobox enter dev -- bash -lic 'command nvim "$@"' _ "$@"
        # }
      else
        # currently inside a distrobox env
        dev-run() {
          "$@"
        }
      fi
    '';

    history.size = 10000;
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "zoxide"
        "python"
        "tmux"
      ];
      theme = "robbyrussell";
      extraConfig = ''
        PYTHON_AUTO_VRUN=true
        ZSH_DISABLE_COMPFIX=true
      '';
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  programs.git = {
    enable = true;
    package = pkgs.gitFull;
    ignores = [
      ".direnv/"
      ".DS_Store"
      "node_modules/"
      "*.swp"
    ];
    signing = {
      key = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
      signByDefault = true;
      format = "ssh";
    };
    settings = {
      sendemail = {
        smtpserver = "smtp.gmail.com";
        smtpuser = "qby140326@gmail.com";
        smtpserverport = 465;
        smtpencryption = "ssl";
        smtppasscmd = "cat ${config.sops.secrets.smtp_password.path}";
      };

      user = {
        name = "cubewhy";
        email = "qby140326@gmail.com";
      };
    };
  };
}
