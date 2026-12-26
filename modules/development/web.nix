{ pkgs }:
pkgs.mkShell {
  packages = with pkgs; [ nodejs_24 pnpm typescript typescript-language-server ];
}
