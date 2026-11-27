-- Deliberate-practice stack. Each plugin does one job:
--   hardtime      breaks bad habits and names the better motion, in the moment
--   precognition  shows which motions are available from the cursor
--   vim-be-good   motion drills as games
--   typr          raw typing speed (not vim motions -- different skill)
--
-- All practice commands live under <leader>P. <leader>PP opens the Learn card.
return {
  -- The actual teacher: refuses repeated hjkl/arrows and tells you what to
  -- press instead. Hints are the point -- without them this is just nagging.
  {
    "m4xshen/hardtime.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    event = "VeryLazy",
    opts = {
      -- On/off follows the Learn ladder: off until 5j is learned (see config below).
      max_count = 4,
      disable_mouse = false,    -- the level handles the mouse itself
      hint = true,              -- "use 5j instead of jjjjj"
      notification = true,
      restriction_mode = "hint",
      disabled_filetypes = {
        "qf", "oil", "netrw", "lazy", "mason", "help", "checkhealth",
        "TelescopePrompt", "typr", "lspinfo", "dojo",
      },
    },
    config = function(_, opts)
      -- Off until the Learn ladder reaches counts (5j); see lua/psh/learn.lua.
      -- hardtime defers its own setup by 500ms, so decide before, not after.
      opts.enabled = require("psh.learn").hardtime_wanted()
      require("hardtime").setup(opts)
    end,
    keys = {
      { "<leader>Ph", "<cmd>Hardtime toggle<CR>", desc = "Practice: toggle hardtime" },
      { "<leader>PH", "<cmd>Hardtime report<CR>", desc = "Practice: hardtime report" },
    },
  },

  -- Virtual hints showing where w/b/e/^/$ etc. would take you. Noisy by
  -- design, so it starts off and is toggled while drilling.
  {
    "tris203/precognition.nvim",
    event = "VeryLazy",
    opts = {
      startVisible = false,
      showBlankVirtLine = true,
      highlightColor = { link = "Comment" },
    },
    keys = {
      { "<leader>Pp", "<cmd>Precognition toggle<CR>", desc = "Practice: toggle motion hints" },
    },
  },

  -- Drills: relative-line jumps, hjkl, ciw, dd. Short sessions, not marathons.
  {
    "ThePrimeagen/vim-be-good",
    cmd = "VimBeGood",
    keys = {
      { "<leader>Pg", "<cmd>VimBeGood<CR>", desc = "Practice: vim-be-good drills" },
    },
  },

  -- Typing speed and accuracy. A different skill from vim motions: this is
  -- about the keyboard, not the editor.
  {
    "nvzone/typr",
    dependencies = { "nvzone/volt" },
    cmd = { "Typr", "TyprStats" },
    opts = {},
    keys = {
      { "<leader>Pt", "<cmd>Typr<CR>", desc = "Practice: typing test" },
      { "<leader>PT", "<cmd>TyprStats<CR>", desc = "Practice: typing stats" },
    },
  },
}
