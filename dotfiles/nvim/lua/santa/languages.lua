-- Add a parser for syntax highlighting; add a server for LSP features.
-- Install server executables separately and make sure they are in PATH
return {
  parsers={
    "c",
    "cpp",
    "dart",
    "go",
    "gomod",
    "gowork",
    "lua",
    "vim",
    "vimdoc",
    "python",
    "query",
    "markdown",
    "markdown_inline",
  },
  -- Dart's server is managed separately by plugins/flutter.lua.
  servers={
    pyright={},
    clangd={},
    gopls={},
    lua_ls={
      settings={
        Lua={
          -- Match the system Lua; project .luarc files can override this.
          runtime={version="Lua 5.5"},
          workspace={checkThirdParty=false},
        },
      },
    },
  },
}
