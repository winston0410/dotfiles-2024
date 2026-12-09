{ inputs, lib, config, pkgs, ... }: {
  home.packages = [ pkgs.codex pkgs.codex-acp ];
  # home.file = {
  #   ".codex/config.toml" = { source = ./config.toml; };
  # };
}
