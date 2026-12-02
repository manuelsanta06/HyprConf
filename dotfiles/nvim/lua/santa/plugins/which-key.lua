return {
  "folke/which-key.nvim",
  event="VeryLazy",
  keys={
    {"<leader>?",function()
      require("which-key").show({keys="<leader>",mode="n"})
    end,desc="Show leader shortcuts"},
  },
  opts={
    preset="modern",
    delay=400,
    triggers={{"<leader>",mode="n"}},
    win={wo={winblend=0}},
    spec={
      {"<leader>a",group="Animations"},
      {"<leader>c",group="Code"},
      {"<leader>d",group="Ducks"},
      {"<leader>g",group="Git"},
      {"<leader>m",group="Markdown"},
      {"<leader>r",group="Refactor"},
      {"<leader>t",group="Toggles"},
    },
  },
}
