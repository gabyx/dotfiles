{
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  inherit (lib) mkLuaInline;
  inherit (import ./lsp-resolve-cmd.lib.nix { inherit lib pkgs; }) resolveCmdLua;
in
{
  vim.lsp.servers.nushell = {
    enable = true;

    cmd = lib.mkForce (
      resolveCmdLua "nu" (lib.getExe pkgsUnstable.nushell) [
        "--no-config-file"
        "--lsp"
      ]
    );

    root_dir =
      mkLuaInline
        # Lua
        ''
          function(bufnr, on_dir)
            on_dir(vim.fs.root(bufnr, { '.git' }) or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
          end
        '';

    filetypes = [
      "nu"
    ];
  };
}
