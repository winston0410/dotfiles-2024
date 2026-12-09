{ inputs, lib, config, pkgs, unstable, ... }:
let username = "hsum";
in {
  imports = [
    ./modules/claude/mod.nix
    ./modules/codex/mod.nix
  ];

  home = {
    username = lib.mkForce username;
    homeDirectory = lib.mkForce "/Users/${username}";
    packages = with pkgs; [
      docker_29
      (azure-cli.withExtensions [ pkgs.azure-cli.extensions.azure-devops ])
      dotnetCorePackages.sdk_9_0
      (lib.lowPrio lean4)
    ];
  };

  programs.zsh.profileExtra = ''
    source ~/.orbstack/shell/init.zsh 2>/dev/null || :
  '';

  programs.git.settings = {
    user = {
      email = lib.mkForce "hsum@trintech.com";
      name = lib.mkForce "Hugo Sum";
    };
  };
}
