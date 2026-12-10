{ inputs, lib, config, pkgs,  ... }: {
  # home.shell.enableShellIntegration = true;

  programs.zsh = {
    enable = true;
    package = pkgs.zsh;
    dotDir = "${config.xdg.configHome}/zsh";
    history = { path = "${config.xdg.stateHome}/zsh/history"; };
    autosuggestion = {
      enable = true;
      strategy = [ "history" "completion" ];
    };
    enableCompletion = true;
    syntaxHighlighting = { enable = true; };
    initContent = 
    # sh
    ''
      # Set module path, so zsh can load *.so from /nix/store correctly
      module_path="${pkgs.zsh}/lib/${pkgs.zsh.pname}/${pkgs.zsh.version}"
    '' + (builtins.readFile ./init.sh);
  };

  home.sessionVariables = {
    ZPLUG_HOME = config.programs.zsh.zplug.zplugHome;
    HISTFILE = config.programs.zsh.history.path;
    ZDOTDIR = config.programs.zsh.dotDir;
  };

  programs.direnv.enable = true;
  programs.direnv.enableZshIntegration = true;
  programs.direnv.enableNushellIntegration = true;
  programs.direnv.nix-direnv.enable = true;

  programs.zoxide = {
    enable = config.programs.zsh.enable;
    enableBashIntegration = true;
    enableFishIntegration = true;
    enableZshIntegration = true;
  };

  programs.fzf.enable = config.programs.zsh.enable;
  programs.fzf.enableZshIntegration = true;
  programs.fzf.defaultOptions = [
    # seems to be not needed at the moment
    # "--preview 'bat --style=numbers --color=always {}'"
    "--highlight-line"
    "--info=inline-right"
    "--ansi"
    "--layout=reverse"
    "--border=none"
    # Using nvim's completion keybindings
    "--bind ctrl-y:accept,ctrl-e:abort"
    # REF https://github.com/folke/tokyonight.nvim/blob/main/extras/fzf/tokyonight_storm.sh
    "--color=bg+:#2e3c64"
    "--color=bg:#1f2335"
    "--color=border:#29a4bd"
    "--color=fg:#c0caf5"
    "--color=gutter:#1f2335"
    "--color=header:#ff9e64"
    "--color=hl+:#2ac3de"
    "--color=hl:#2ac3de"
    "--color=info:#545c7e"
    "--color=marker:#ff007c"
    "--color=pointer:#ff007c"
    "--color=prompt:#2ac3de"
    "--color=query:#c0caf5:regular"
    "--color=scrollbar:#29a4bd"
    "--color=separator:#ff9e64"
    "--color=spinner:#ff007c"
  ];
  programs.starship.enable = true;
  programs.starship.enableBashIntegration = true;
  programs.starship.enableFishIntegration = true;
  programs.starship.enableZshIntegration = true;
  programs.starship.package = pkgs.starship;
  programs.starship.settings =
    builtins.fromTOML (builtins.readFile ./starship.toml);

  home.packages = [
    # For starship git_status module
    pkgs.gitoxide
    (pkgs.writeShellScriptBin "wifi" ''
      router=root@192.168.1.1

      usage() {
        printf '%s\n' 'Usage: wifi <name> {up|down}' '       wifi list' >&2
        exit 2
      }

      if [ "$#" -eq 1 ] && [ "$1" = list ]; then
        exec ssh "$router" "uci show wireless | sed -n 's/^wireless\.\([^=]*\)=wifi-iface$/\1/p'"
      fi

      [ "$#" -eq 2 ] || usage

      case "$1" in
        ""|*[!a-zA-Z0-9_]*)
          printf '%s\n' 'Wi-Fi section names must contain only letters, digits, and underscores.' >&2
          exit 2
          ;;
      esac

      case "$2" in
        up) disabled=0 ;;
        down) disabled=1 ;;
        *) usage ;;
      esac

      exec ssh "$router" \
        "uci set wireless.$1.disabled=$disabled && uci commit wireless && wifi reload radio0"
    '')
  ];

  programs.oh-my-posh.enable = false;
  programs.oh-my-posh.package = pkgs.oh-my-posh;
  programs.oh-my-posh.enableZshIntegration = true;
  programs.oh-my-posh.enableBashIntegration = true;
  programs.oh-my-posh.enableFishIntegration = true;
  programs.oh-my-posh.enableNushellIntegration = true;
  programs.oh-my-posh.settings =
    builtins.fromJSON (builtins.readFile ./oh-my-posh-theme.json);

  programs.carapace.enable = config.programs.nushell.enable;
  programs.carapace.enableNushellIntegration = true;
  programs.carapace.package = pkgs.carapace;

  programs.nushell.enable = true;
  programs.nushell.loadSessionVariables = false;
  programs.nushell.package = pkgs.nushell;
  programs.nushell.configFile.source = ./config.nu;

  # Wait for the Nushell Integration for television. Manually add the integration line by ourselves now
  # programs.television.enable = true;
  # programs.television.package = pkgs.television;
  # programs.television.settings =
  #   builtins.fromTOML (builtins.readFile ./starship.toml);
  xdg.configFile = {
    "favourite/commands.sh" = { source = ./favourite/commands.sh; };
  };

  # for term=wezterm
  home.shellAliases = {
    ssh = "TERM=xterm-256color ssh";
  };
}
