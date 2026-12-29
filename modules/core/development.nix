{ pkgs, ... }:

{
  # Development CLI tools and utilities
  environment.systemPackages = with pkgs; [
    git
    gh
    curl
    jq
    ripgrep
    fd
    file
    openssh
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
  ];

  # Automatically load per-project nix devShells via .envrc
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
