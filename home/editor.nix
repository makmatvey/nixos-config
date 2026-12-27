{ pkgs, ... }:
{
  home.packages = with pkgs; [
    fd ripgrep fzf lazygit tree-sitter gcc gnumake unzip
    typescript-language-server nixd nixfmt
  ];
  xdg.configFile."nvim/init.lua".text = ''
    vim.opt.guifont = "JetBrainsMono Nerd Font Mono:h11"
    vim.g.mapleader = " "
    vim.g.maplocalleader = "\\"
    vim.opt.rtp:prepend("${pkgs.vimPlugins.lazy-nvim}")
    require("lazy").setup({
      spec = {
        { "LazyVim/LazyVim", dir = "${pkgs.vimPlugins.LazyVim}", import = "lazyvim.plugins" },
        { "mason-org/mason.nvim", enabled = false },
        { "mason-org/mason-lspconfig.nvim", enabled = false },
        { "neovim/nvim-lspconfig", opts = {
            servers = { nixd = {}, ts_ls = {} },
        } },
      },
      checker = { enabled = false },
      change_detection = { notify = false },
      install = { colorscheme = { "habamax" } },
    })
  '';
}
