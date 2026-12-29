{
  config,
  pkgs,
  lib,
  inputs,
  vars ? import ../../variables.nix,
  username ? vars.username or "ratul",
  ...
}:

let
  t3Cfg = vars.t3Config or { };
  channel = t3Cfg.channel or "stable";
  host = t3Cfg.host or "127.0.0.1";
  port = t3Cfg.port or 3773;
  openFirewall = t3Cfg.openFirewall or false;
  tailscaleServe = t3Cfg.tailscaleServe or false;
  isDevelopment = vars.development or false;
  packageName = if channel == "nightly" then "t3-nightly" else "t3";
  t3Package = inputs.t3-flake.packages.${pkgs.stdenv.hostPlatform.system}.${packageName};
in
{
  imports = [
    inputs.t3-flake.nixosModules.t3code
  ];

  # Expose the standalone `t3` CLI system-wide for interactive commands (status, pair, up)
  environment.systemPackages = [
    t3Package
  ];

  # Allow user-level systemd services (e.g. `t3 up`) to persist after logout and start at boot
  users.users.${username}.linger = true;

  # Allow prebuilt Linux binaries downloaded by `t3 up` (pinned runtime / T3 Connect relay) to run on NixOS
  programs.nix-ld.enable = true;

  # Declarative headless T3 Code server running as the primary user
  services.t3code = {
    enable = true;
    inherit channel host port openFirewall tailscaleServe;
    package = t3Package;

    createUser = false;
    user = username;
    group = "users";
    dataDir = "/home/${username}";

    # Keep HOME as the user's normal home so SSH keys, gitconfig, and provider CLI logins work,
    # while storing T3 Code state, logs, and worktrees inside ~/.t3.
    environment = {
      T3CODE_HOME = "/home/${username}/.t3";
    };

    # Ensure coding agent subprocesses have required CLI tools on PATH
    extraPackages =
      (with pkgs; [
        git
        curl
        openssh
      ])
      ++ lib.optionals isDevelopment (
        with pkgs;
        [
          gh
          jq
          ripgrep
          fd
          file
          fzf
          lsof
          iproute2
          dnsutils
          wget
          nodejs
          unzip
          tree
          yq-go
          psmisc
          openssl
          gnupatch
          gnumake
          direnv
        ]
      );
  };
}
