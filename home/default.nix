{ pkgs, lib, ... }:
let
  enabled = id: !(builtins.elem id (builtins.fromJSON (builtins.readFile ./removed.json)));
in
{
  imports = [ ./desktop.nix ./editor.nix ];
  home = {
    username = "makmatvey";
    homeDirectory = "/home/makmatvey";
    stateVersion = "26.11";
    packages = with pkgs; [
      gh nodejs_24 pnpm zsh starship
      wl-clipboard grim slurp swaybg flameshot
    ] ++ lib.optional (enabled "firefox") firefox
      ++ lib.optional (enabled "code") vscode
      ++ lib.optional (enabled "obsidian") obsidian
      ++ lib.optional (enabled "discord") discord
      ++ lib.optional (enabled "org.telegram.desktop") telegram-desktop
      ++ lib.optional (enabled "graphite-codex") codex;
  };
  programs.home-manager.enable = true;
  programs.bash = {
    enable = true;
    initExtra = ''
      if [[ $- == *i* && -z "''${ZSH_VERSION-}" && -z "''${SSH_CONNECTION-}" ]] && [[ -t 0 ]]; then
        exec zsh -l
      fi
    '';
  };
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
  };
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      format = "$username$directory$git_branch$git_status$character";
      username = {
        show_always = true;
        format = "[$user]($style) ";
        style_user = "bold #8ab4f8";
      };
      directory.style = "#a9c7eb";
      character.success_symbol = "[>](bold #80ced5)";
      character.error_symbol = "[>](bold #ef8794)";
    };
  };
}
