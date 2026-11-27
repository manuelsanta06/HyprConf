return {
  "tamton-aquib/duck.nvim",
  config=function()
    local duck=require("duck")
    local hatch=duck.hatch

    -- Duck inherits 'winborder'; remove it only from newly spawned ducks.
    duck.hatch=function(...)
      hatch(...)
      local spawned=duck.ducks_list[#duck.ducks_list]
      vim.api.nvim_win_set_config(spawned.name,{border="none"})
    end

    vim.keymap.set("n","<leader>dd",function() duck.hatch() end,{desc="Spawn a duck"})
    vim.keymap.set("n","<leader>dk",function() duck.cook() end,{desc="Remove the last duck"})
    vim.keymap.set("n","<leader>da",function() duck.cook_all() end,{desc="Remove all ducks"})
  end,
}
