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
  ];
}
