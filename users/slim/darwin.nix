{ inputs, pkgs, ... }:

{
  nixpkgs.overlays = import ../../lib/overlays.nix ++ [
    (import ./vim.nix { inherit inputs; })
  ];

  system.primaryUser="slim";

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "none";
    };
    taps = [
      "jganoff/tap"
    ];
    casks  = [
      "ghostty"
      "discord"
      "slack"
      "claude-code"
      "1password-cli"
      "alfred@5"
      "logseq"
      "migsilva89/imark/imark"
      # SuperCollider.app: provides scsynth/sclang for the Overtone music
      # stack. Needs CoreAudio, so it must be installed on the host.
      "supercollider"
    ];
    brews = [
      "bash"
      "pinentry-mac"
      "jganoff/tap/wsp"
      "gh"
      "opencode"
    ];
  };

  # Global hotkeys. ctrl-option-cmd-{1,2} run the Shortcuts.app workflows
  # that switch the monitor layout.
  services.skhd = {
    enable = true;
    skhdConfig = ''
      ctrl + alt + cmd - 1 : /usr/bin/shortcuts run "Monitors to Okta"
      ctrl + alt + cmd - 2 : /usr/bin/shortcuts run "Monitors to Personal"
    '';
  };

  # The user should already exist, but we need to set this up so Nix knows
  # what our home directory is (https://github.com/LnL7/nix-darwin/issues/423).
  users.users.slim = {
    home = "/Users/slim";
    shell = pkgs.bashInteractive;
  };

  # Required for some settings like homebrew to know what user to apply to.
  # system.primaryUser = "slim";
}
