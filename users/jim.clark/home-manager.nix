{ isWSL, inputs, ... }:

{ config, lib, pkgs, ... }:

let
  sources = import ../../nix/sources.nix;
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
  gdk = pkgs.google-cloud-sdk.withExtraComponents( with pkgs.google-cloud-sdk.components; [
    gke-gcloud-auth-plugin
  ]);

  # For our MANPAGER env var
  # https://github.com/sharkdp/bat/issues/1145
  manpager = (pkgs.writeShellScriptBin "manpager" (if isDarwin then ''
    sh -c 'col -bx | bat -l man -p'
    '' else ''
    cat "$1" | col -bx | bat --language man --style plain
  ''));
in {
  # Home-manager 22.11 requires this be set. We never set it so we have
  # to use the old state version.
  home.stateVersion = "18.09";

  # Disabled for now since we mismatch our versions. See flake.nix for details.
  home.enableNixpkgsReleaseCheck = false;

  xdg.enable = true;

  #---------------------------------------------------------------------
  # Packages
  #---------------------------------------------------------------------

  # Packages I always want installed. Most packages I install using
  # per-project flakes sourced with direnv and nix-shell, so this is
  # not a huge list.
  home.packages = [
    gdk
    pkgs.curl
    pkgs.fd
    pkgs.htop
    pkgs.watch
    pkgs.clojure-lsp pkgs.temurin-bin pkgs.leiningen pkgs.babashka
    pkgs.figlet pkgs.toilet
    pkgs.grype pkgs.hadolint
    pkgs.graphviz
    pkgs.screen
    pkgs.socat
    pkgs.gnupg
    pkgs.secretspec

    pkgs.zoxide
    pkgs.tldr
    pkgs.scc
    pkgs.eza
    pkgs.lazydocker
    pkgs.podman
    pkgs.podman-compose
    pkgs.procs
    pkgs.fzf
    pkgs.bat
    pkgs.jq
    pkgs.ripgrep
    pkgs.tree
    pkgs.pstree

    # golang
    pkgs.gopls
    pkgs.go
    pkgs.go-task
    pkgs.delve
    pkgs.golangci-lint
    pkgs.gotools
    pkgs.gofumpt
    pkgs.mise
    pkgs.lefthook
    #pkgs.yaml-language-server

    # rust
    pkgs.rustup
    pkgs.rustc
    pkgs.just

    # Node is required for Copilot.vim
    pkgs.nodejs
    pkgs.yarn

    # Babashka Jet
    pkgs.jet

    # GitHub
    pkgs.gh

    # Charmbracelet
    pkgs.glow
    pkgs.gum
    pkgs.vhs

    # Python dev
    #pkgs.nodePackages.pyright
    
    # atuin
    pkgs.atuin

    # use the ghostty input
    # inputs.ghostty.packages.${pkgs.system}.default
    pkgs.secretspec

    pkgs.chezmoi

    pkgs.cmux

    pkgs.oras

    pkgs.crane

    pkgs.python3

    pkgs.signal-cli

    # Ops
    pkgs.awscli2
    pkgs.kubectl

    pkgs.betterdisplay

  ] ++ (lib.optionals isDarwin [
    # This is automatically setup on Linux
    pkgs.cachix
    pkgs.pngpaste
  ]) ++ (lib.optionals (isLinux && !isWSL) [
    pkgs.chromium
    pkgs.firefox
    pkgs.rofi
    pkgs.zathura
    pkgs.xfce.xfce4-terminal
  ]);

  #---------------------------------------------------------------------
  # Env vars and dotfiles
  #---------------------------------------------------------------------

  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    EDITOR = "nvim";
    PAGER = "less -FirSwX";
    MANPAGER = "${manpager}/bin/manpager";
  };

  home.file.".gdbinit".source = ./gdbinit;
  home.file.".inputrc".source = ./inputrc;

  xdg.configFile."i3/config".text = builtins.readFile ./i3;
  xdg.configFile."rofi/config.rasi".text = builtins.readFile ./rofi;
  xdg.configFile."devtty/config".text = builtins.readFile ./devtty;

  # Rectangle.app. This has to be imported manually using the app.
  xdg.configFile."rectangle/RectangleConfig.json".text = builtins.readFile ./RectangleConfig.json;

  # tree-sitter parsers
  xdg.configFile."nvim/parser/proto.so".source = "${pkgs.tree-sitter-proto}/parser";
  xdg.configFile."nvim/queries/proto/folds.scm".source =
    "${sources.tree-sitter-proto}/queries/folds.scm";
  xdg.configFile."nvim/queries/proto/highlights.scm".source =
    "${sources.tree-sitter-proto}/queries/highlights.scm";
  xdg.configFile."nvim/queries/proto/textobjects.scm".source =
    ./textobjects.scm;

  #---------------------------------------------------------------------
  # Programs
  #---------------------------------------------------------------------

  programs.gpg.enable = !isDarwin;

  programs.bash = {
    enable = true;
    shellOptions = [];
    historyControl = [ "ignoredups" "ignorespace" ];
    initExtra = builtins.readFile ./bashrc;
    profileExtra = builtins.readFile ./bash_profile;
  };

  # Leave ~/.bash_profile unmanaged so non-nix tools can edit it.
  # It should source ~/.profile and ~/.bashrc (both still managed by home-manager).
  home.file.".bash_profile".enable = lib.mkForce false;

  programs.starship.enable = true;
  programs.starship.settings = {
    add_newline = true;
    format = "$username$git_branch$git_status$directory$jobs$cmd_duration$character";
    shlvl = {
      disabled = true;
      symbol = "ﰬ";
      style = "bright-red bold";
    };
    shell = {
      disabled = false;
      format = "$indicator";
      fish_indicator = "";
      bash_indicator = "[BASH](bright-white) ";
      zsh_indicator = "[ZSH](bright-white) ";
    };
    username = {
      style_user = "bright-white bold";
      style_root = "bright-red bold";
    };
  };


  programs.direnv= {
    enable = true;
    nix-direnv = {
      enable = true;
      package = pkgs.nix-direnv;
    };
  };

  programs.git = {
    enable = true;
    signing = {
      format = "ssh";
      key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGRl2pAhz7tZnmZ1oZggixhBLF47RvKss7WEXYRsZrp9";
      signByDefault = true;
    } // lib.optionalAttrs isDarwin {
      signer = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
    };
    settings = {
      alias = {
        prettylog = "log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(r) %C(bold blue)<%an>%Creset' --abbrev-commit --date=relative";
        root = "rev-parse --show-toplevel";
      };
      user = {
        email = "slimslenderslacks@gmail.com";
        name = "Jim Clark";
      };
      branch.autosetuprebase = "always";
      color.ui = true;
      core.askPass = ""; # needs to be empty to use terminal for ask pass
      credential.helper = "store"; # want to make this more secure
      github.user = "slimslenderslacks";
      push.default = "tracking";
      init.defaultBranch = "main";
    };
  };

  # Leave ~/.config/git/config unmanaged so it can be edited outside of nix.
  # programs.git stays enabled so the git package is still installed.
  xdg.configFile."git/config".enable = lib.mkForce false;

  programs.tmux = {
    enable = true;
    terminal = "xterm-256color";
    secureSocket = false;

    extraConfig = ''
      set -ga terminal-overrides ",*256col*:Tc"

      # Forward modified keys (e.g. Shift-Enter) through to programs like
      # claude-code instead of collapsing them into a bare Enter.
      set -s extended-keys on
      set -as terminal-features ",*:extkeys"

      set -g detach-on-destroy off
      set -g mouse on

      set -g @dracula-show-battery false
      set -g @dracula-show-network false
      set -g @dracula-show-weather false

      set -s user-keys[0] "\e[5;30012~"
      unbind C-b
      set -g prefix User0

      bind -n C-k send-keys "clear"\; send-keys "Enter"

      run-shell ${sources.tmux-pain-control}/pain_control.tmux
      run-shell ${sources.tmux-dracula}/dracula.tmux
    '';
  };

  programs.alacritty = {
    enable = true;

    settings = {
      env.TERM = "xterm-256color";

      key_bindings = [
        { key = "K"; mods = "Command"; chars = "ClearHistory"; }
        { key = "V"; mods = "Command"; action = "Paste"; }
        { key = "C"; mods = "Command"; action = "Copy"; }
        { key = "Key0"; mods = "Command"; action = "ResetFontSize"; }
        { key = "Equals"; mods = "Command"; action = "IncreaseFontSize"; }
        { key = "Subtract"; mods = "Command"; action = "DecreaseFontSize"; }
      ];
    };
  };

  programs.kitty = {
    enable = true;
    extraConfig = builtins.readFile ./kitty;
  };

  programs.i3status = {
    enable = isLinux;

    general = {
      colors = true;
      color_good = "#8C9440";
      color_bad = "#A54242";
      color_degraded = "#DE935F";
    };

    modules = {
      ipv6.enable = false;
      "wireless _first_".enable = false;
      "battery all".enable = false;
    };
  };

  programs.neovim = {
    enable = true;
#    package = inputs.neovim-nightly-overlay.packages.${pkgs.system}.default.overrideAttrs (old: {
#      doCheck = false;
#    });

    withRuby = false;

    withPython3 = true;

    initLua = ''
      vim.cmd([[source $HOME/.config/nvim/my-init.vim]])
      vim.opt.wrap = true
    '';

    plugins = with pkgs; [
      customVim.vim-marked
      customVim.vim-cue
      customVim.vim-fish
      customVim.vim-fugitive
      customVim.vim-glsl
      #customVim.vim-misc
      customVim.vim-pgsql
      customVim.vim-tla
      customVim.pigeon
      #customVim.AfterColors

      customVim.vim-devicons
      # customVim.vim-nord
      customVim.nvim-comment
      # customVim.nvim-lspconfig
      # customVim.nvim-plenary # required for telescope
      # customVim.nvim-telescope
      customVim.nvim-gen
      customVim.vim-goyo
      customVim.vim-paredit

      customVim.nvim-web-devicons
      customVim.nvim-gitsigns
      customVim.nvim-dressing
      customVim.nvim-conform
      customVim.nvim-nui

      vimPlugins.vim-gitgutter
      vimPlugins.vim-slime
      vimPlugins.nerdtree
      vimPlugins.nerdcommenter

      # vimPlugins.vim-markdown
      vimPlugins.vim-nix
      vimPlugins.typescript-vim
    ];
  };

  services.gpg-agent = {
    enable = isLinux;

    # cache the keys forever so we don't get asked for a password
    defaultCacheTtl = 31536000;
    maxCacheTtl = 31536000;
  };

  xresources.extraConfig = builtins.readFile ./Xresources;

  # Make cursor not tiny on HiDPI screens
  home.pointerCursor = lib.mkIf isLinux {
    name = "Vanilla-DMZ";
    package = pkgs.vanilla-dmz;
    size = 128;
    x11.enable = true;
  };
}
