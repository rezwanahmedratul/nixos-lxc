{
  config,
  pkgs,
  lib,
  self ? null,
  vars ? import ../../variables.nix,
  hostName ? vars.hostName or "nixos-lxc",
  username ? vars.username or "ratul",
  ...
}:

let
  targetUser = if (vars.jenkins or false) then "jenkins" else username;
  targetDir = "/home/${targetUser}/nixos-lxc";
in
{
  # Hostname & Networking
  networking.hostName = hostName;

  # Time Zone & Locale
  time.timeZone = "Asia/Dhaka";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Passwordless sudo for wheel group inside container
  security.sudo.wheelNeedsPassword = false;

  # OpenSSH server configuration
  services.openssh = {
    enable = true;
    startWhenNeeded = false; # Run as dedicated daemon on boot
    settings = {
      PermitRootLogin = "prohibit-password";
      PasswordAuthentication = true;
      # Allow standard MACs required by Jenkins Java SSH agent (Trilead SSH)
      Macs = [
        "hmac-sha2-512-etm@openssh.com"
        "hmac-sha2-256-etm@openssh.com"
        "umac-128-etm@openssh.com"
        "hmac-sha2-512"
        "hmac-sha2-256"
        "hmac-sha1"
      ];
      # Allow standard key exchange algorithms for compatibility
      KexAlgorithms = [
        "curve25519-sha256"
        "curve25519-sha256@libssh.org"
        "ecdh-sha2-nistp256"
        "ecdh-sha2-nistp384"
        "ecdh-sha2-nistp521"
        "diffie-hellman-group-exchange-sha256"
        "diffie-hellman-group14-sha256"
      ];
    };
    extraConfig = ''
      HostKeyAlgorithms +ssh-rsa,rsa-sha2-256,rsa-sha2-512,ssh-ed25519
    '';
    openFirewall = true;
  };

  # System-wide Git configuration
  programs.git = {
    enable = true;
    config = {
      safe.directory = [
        "/etc/nixos"
      ];
    };
  };

  # Nix Package Manager & Flakes configuration
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  # Seed this flake configuration into the user's home directory on first boot
  # (only if missing, so subsequent edits inside the container are preserved).
  systemd.services.seed-nixos-config = lib.mkIf (self != null) {
    description = "Seed NixOS LXC flake configuration into ${targetDir}";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    unitConfig = {
      ConditionPathExists = "!${targetDir}";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      mkdir -p /home/${targetUser}
      cp -r --no-preserve=mode,ownership ${self} ${targetDir}
      chmod -R u+w ${targetDir}
      chown -R ${targetUser}:users ${targetDir}
    '';
  };

  nixpkgs.config.allowUnfree = true;

  system.stateVersion = "26.11";
}