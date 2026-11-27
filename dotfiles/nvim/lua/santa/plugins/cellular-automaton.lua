return {
  "Eandrju/cellular-automaton.nvim",
  cmd="CellularAutomaton",
  dependencies={"nvim-treesitter/nvim-treesitter"},
  keys={
    {"<leader>ar","<cmd>CellularAutomaton make_it_rain<CR>",desc="Animate text as rain"},
    {"<leader>al","<cmd>CellularAutomaton game_of_life<CR>",desc="Animate text as Game of Life"},
  },
}
