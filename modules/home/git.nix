{ pkgs, ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Rezwan Ahmed Ratul";
        email = "rezwanahmedratul007@gmail.com";
      };
      init.defaultBranch = "main";
      pull.rebase = false;
      color.ui = "auto";
      safe.directory = [
        "/etc/nixos"
      ];
      "credential \"https://github.com\"".helper = [
        ""
        "!gh auth git-credential"
      ];
      "credential \"https://gist.github.com\"".helper = [
        ""
        "!gh auth git-credential"
      ];
    };
  };
}

