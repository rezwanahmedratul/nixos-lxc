{
  config,
  pkgs,
  lib,
  vars ? import ../../variables.nix,
  ...
}:

let
  enabledModes =
    (lib.optional (vars.jenkins or false) "jenkins")
    ++ (lib.optional (vars.docker or false) "docker")
    ++ (lib.optional (vars.development or false) "development");
in
{
  # Validation: mode selection and T3 Code compatibility
  assertions = [
    {
      assertion = builtins.length enabledModes <= 1;
      message = "Conflict in variables.nix: only one of 'jenkins', 'docker', or 'development' can be true! Enabled: ${builtins.concatStringsSep ", " enabledModes}.";
    }
    {
      assertion = !(vars.t3 or false) || !(vars.jenkins or false);
      message = "Conflict in variables.nix: 't3 = true' cannot be used when 'jenkins = true' because the primary user is omitted in Jenkins mode.";
    }
    {
      assertion = !(vars.pangolin or false) || (
        (vars.pangolinId or (vars.pangolinSite.id or "")) != "" &&
        (vars.pangolinSecret or (vars.pangolinSite.secret or "")) != ""
      );
      message = "When 'pangolin = true' in variables.nix, you must provide 'id' and 'secret' under 'pangolinSite' (or 'pangolinId' and 'pangolinSecret').";
    }
  ];

  imports = [
    ./system.nix
    ./user.nix
    ./packages.nix
    ./nixcli.nix
    ./lxc.nix
  ]
  ++ lib.optional (vars.jenkins or false) ./jenkins.nix
  ++ lib.optional ((vars.docker or false) || (vars.development or false)) ./docker.nix
  ++ lib.optional (vars.development or false) ./development.nix
  ++ lib.optional ((vars.t3 or false) && !(vars.jenkins or false)) ./t3code.nix
  ++ lib.optional (vars.pangolin or false) ./pangolin.nix;
}
