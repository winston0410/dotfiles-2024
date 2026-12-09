{ inputs, lib, config, pkgs, ... }: {
  home.packages = with pkgs; [
    delve # golang debugger
    netcoredbg # csharp
    vscode-js-debug
  ];
}
