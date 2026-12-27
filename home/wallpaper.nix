{ pkgs }:
# Render at native panel resolution, including for Plymouth's simple PNG renderer.
pkgs.runCommand "nocturne-1080p.png" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
  magick ${./nocturne.png} -colorspace RGB -filter Lanczos -resize '1920x1080^' \
    -gravity center -extent 1920x1080 -colorspace sRGB -strip "PNG24:$out"
''
