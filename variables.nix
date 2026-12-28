{
  # Mode Selection (Choose at most ONE mode; leave all false for base mode with user ratul)
  jenkins = false; # Jenkins Agent (includes Docker, removes ratul, adds jenkins user)
  docker = false; # Standalone Docker (Docker & Compose with user ratul)
  development = false; # Development (dev CLI packages + Docker & Compose with user ratul)

  # T3 Code Headless Server & CLI (requires jenkins = false)
  t3 = false;
  t3Config = {
    channel = "stable"; # "stable" or "nightly"
    host = "127.0.0.1";
    port = 3773;
    openFirewall = false;
    tailscaleServe = false;
  };

  # System Hostname
  hostName = "nixos-development";

  # Pangolin Site Client (Tunnels this LXC container to your Pangolin gateway)
  pangolin = false;
  pangolinSite = {
    id = "your-site-id";
    secret = "your-site-secret";
    endpoint = "https://your-pangolin-endpoint";
  };

  # Primary User Configuration (Active when jenkins = false)
  username = "ratul";

  # SSH Authorized Keys for user 'ratul' and root
  authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP/UvJKa2m4BCOVWm73D4RS2xh2jv573mPiLIr38tZ74 rezwanahmedratul007@gmail.com"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEqE6+H7/m6tsCtT9YGWr1S7BY5ztS82YcubMMNXLy3P docker-server"  
  ];

  # SSH Authorized Keys for user 'jenkins'
  # Add the public SSH key of your Docker Jenkins Controller here (e.g. from id_rsa.pub or id_ed25519.pub):
  jenkinsAuthorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP/UvJKa2m4BCOVWm73D4RS2xh2jv573mPiLIr38tZ74 rezwanahmedratul007@gmail.com"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEqE6+H7/m6tsCtT9YGWr1S7BY5ztS82YcubMMNXLy3P docker-server"
  ];
}
