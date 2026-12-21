return {
  {
    "smart-splits-nvim/smart-splits.nvim",
    version = "^3.0.0",
    dependencies = {
      { "rawnly/smart-splits-backend-rex", main = "smart-splits-backend-rex", opts = {} },
    },
    opts = {
      move = { at_edge = "stop" },
      mux = { backend = { "smart-splits-backend-rex" } },
    },
    keys = {
      { "<C-h>", function() require("smart-splits").move_cursor_left() end, desc = "Navigate left (vim/rex)" },
      { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Navigate down (vim/rex)" },
      { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Navigate up (vim/rex)" },
      { "<C-l>", function() require("smart-splits").move_cursor_right() end, desc = "Navigate right (vim/rex)" },
    },
  },
}
