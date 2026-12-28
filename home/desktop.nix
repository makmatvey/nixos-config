{ pkgs, ... }:
let
  firefoxProfile = "mozilla/firefox/ksmyu54i.default";
in {
  imports = [ ./experience.nix ];
  xdg.configFile = {
    # Existing default profile. Leave places.sqlite and the user's pinned URLs alone.
    "${firefoxProfile}/user.js".text = ''
      user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
      user_pref("font.default.x-western", "sans-serif");
      user_pref("font.default.x-cyrillic", "sans-serif");
      user_pref("font.name.sans-serif.x-western", "Segoe UI");
      user_pref("font.name.sans-serif.x-cyrillic", "Segoe UI");
      user_pref("font.name.serif.x-western", "Times New Roman");
      user_pref("font.name.serif.x-cyrillic", "Times New Roman");
      user_pref("font.name.monospace.x-western", "Consolas");
      user_pref("font.name.monospace.x-cyrillic", "Consolas");
    '';
    "${firefoxProfile}/chrome/userChrome.css".text = ''
      :root {
        font-family: "Segoe UI", sans-serif !important;
        font-weight: 600 !important;
      }
      .tab-label, #urlbar-input, .toolbarbutton-text {
        font-weight: 600 !important;
      }
    '';
    "gtk-4.0/settings.ini".text = ''
      [Settings]
      gtk-font-name=JetBrainsMono Nerd Font 10
    '';
    "fontconfig/conf.d/51-firefox.conf".text = ''
      <fontconfig>
        <match target="pattern">
          <test name="prgname" compare="contains"><string>firefox</string></test>
          <test name="family" qual="first"><string>system-ui</string></test>
          <edit name="family" mode="prepend" binding="strong"><string>Segoe UI</string></edit>
        </match>
        <match target="pattern">
          <test name="prgname" compare="contains"><string>firefox</string></test>
          <test name="family" qual="first"><string>sans-serif</string></test>
          <edit name="family" mode="prepend" binding="strong"><string>Segoe UI</string></edit>
        </match>
        <match target="pattern">
          <test name="prgname" compare="contains"><string>firefox</string></test>
          <test name="family" qual="first"><string>serif</string></test>
          <edit name="family" mode="prepend" binding="strong"><string>Times New Roman</string></edit>
        </match>
        <match target="pattern">
          <test name="prgname" compare="contains"><string>firefox</string></test>
          <test name="family" qual="first"><string>monospace</string></test>
          <edit name="family" mode="prepend" binding="strong"><string>Consolas</string></edit>
        </match>
      </fontconfig>
    '';
    "fontconfig/conf.d/53-system-ui.conf".text = ''
      <fontconfig>
        <alias binding="strong">
          <family>system-ui</family>
          <prefer><family>JetBrainsMono Nerd Font</family></prefer>
        </alias>
      </fontconfig>
    '';
    "${firefoxProfile}/chrome/userContent.css".text = ''
      @-moz-document url-prefix("https://"), url-prefix("http://"),
                     url("about:newtab"), url("about:home") {
        body { -webkit-text-stroke-width: 0.18px; }
      }

      /* Keep manual shortcuts and the native add control, including on a full row. */
      @-moz-document url("about:newtab"), url("about:home") {
        .top-sites-list > .top-site-outer:not(.pinned-cell, .add-button-tile, :has(.title.pinned)) {
          &:not(:has(> .add-button-hidden)), & > .top-site-inner {
            display: none !important;
          }
          &:has(> .add-button-hidden) {
            display: block !important;
            min-height: 110px !important;
          }
          & > .add-button-hidden {
            inset-inline-start: 0 !important;
            padding-block: 0 !important;
            opacity: 1 !important;
          }
        }
        .top-sites-list > .add-button-tile {
          display: block !important;
        }
      }
    '';
    "rofi/power.rasi".source = ./power.rasi;
    "hypr/graphite.png".source = ./graphite.png;
    "hypr/nocturne.png".source = import ./wallpaper.nix { inherit pkgs; };
    "hypr/shortcuts.txt".source = ./shortcuts.txt;
    "hypr/hyprland.lua".source = ./hyprland.lua;
    "waybar/config".source = ./waybar.json;
    "waybar/style.css".source = ./waybar.css;
    "kitty/kitty.conf".source = ./kitty.conf;
    "fuzzel/fuzzel.ini".source = ./fuzzel.ini;
    "hypr/hyprlock.conf".source = ./hyprlock.conf;
  };
  home.file.".local/bin/graphite-power" = {
    source = ./power-menu;
    executable = true;
  };
  home.file.".local/bin/desktop-panel" = {
    source = ./desktop-panel;
    executable = true;
  };
  gtk = {
    enable = true;
    font = { name = "JetBrainsMono Nerd Font"; size = 10; };
    iconTheme = { name = "Papirus-Dark"; package = pkgs.papirus-icon-theme; };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.enable = false;
  };
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    accent-color = "blue";
    font-name = "JetBrainsMono Nerd Font 10";
    monospace-font-name = "JetBrainsMono Nerd Font 11";
  };
  home.sessionPath = [ "$HOME/.local/bin" ];
  home.packages = with pkgs; [ hyprlock corefonts vista-fonts ];
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      sansSerif = [ "JetBrainsMono Nerd Font" ];
      serif = [ "JetBrainsMono Nerd Font" ];
      monospace = [ "JetBrainsMono Nerd Font" ];
    };
  };
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
    };
  };
}
