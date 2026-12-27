{ pkgs }:
let
  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  conflux = pkgs.stdenvNoCC.mkDerivation {
    pname = "conflux-icon-theme";
    version = "unstable-2026-12-25";
    src = pkgs.fetchurl {
      name = "source.tar.gz";
      url = "https://codeload.github.com/MoshiurRahmanAdib/Conflux-Icon-Theme/tar.gz/e6f7134bfb8690c00e872aa707f228c8f93709df";
      hash = "sha256-v1vQMM72wQGWA0290NAnYJVql4wfLZEXedPLCIxGNYk=";
    };
    dontBuild = true;
    installPhase = ''
      target="$out/share/icons/Conflux"
      mkdir -p "$target" "$out/share/doc/conflux"
      cp -a index.theme apps{,@2x} devices{,@2x} emblems{,@2x} mimes{,@2x} places{,@2x} preferences{,@2x} status{,@2x} "$target/"
      find "$target" -type l -name optimize.sh -delete
      cp LICENSE CREDITS.md "$out/share/doc/conflux/"
      substituteInPlace "$target/index.theme" \
        --replace-fail 'Inherits=Adwaita,breeze,hicolor' 'Inherits=Papirus-Dark,Adwaita,hicolor'
    '';
  };
in
pkgs.stdenvNoCC.mkDerivation {
  name = "graphite-dock";
  dontUnpack = true;
  preFixup = ''
    gappsWrapperArgs+=(--prefix XDG_DATA_DIRS : "${conflux}/share:${pkgs.papirus-icon-theme}/share")
  '';
  nativeBuildInputs = [ pkgs.wrapGAppsHook3 pkgs.gobject-introspection ];
  buildInputs = [ pkgs.gtk3 pkgs.gtk-layer-shell pkgs.librsvg ];
  installPhase = ''
    mkdir -p "$out/bin"
    echo '#!${python}/bin/python3' > "$out/bin/graphite-dock"
    sed "s#@gio@#${pkgs.glib.bin}/bin/gio#g" ${./dock.py} >> "$out/bin/graphite-dock"
    chmod +x "$out/bin/graphite-dock"
  '';
}
