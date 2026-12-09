{ inputs, lib, config, pkgs, ... }: {
  home.packages = with pkgs; [
    pkgs.opencode
  ];
  xdg.configFile = {
    "opencode/opencode.jsonc" = { source = ./opencode.jsonc; };
    "opencode/AGENTS.md" = { source = ./AGENTS.md; };
  };
}
