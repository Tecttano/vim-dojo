-- The NvChad-style look, without NvChad: a start screen, indent guides and
-- file tabs, added to this config rather than replacing it.
return {
  -- snacks: only the dashboard and indent guides are enabled.
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = function()
      -- The Learn entry names the one skill you're on.
      local function learn_desc()
        local ok, dojo = pcall(require, "dojo")
        if not ok then return "Learn" end
        local i, skills = dojo.current()
        return skills[i] and ("Learn: " .. skills[i].key) or "Learn: all skills done"
      end
      return {
        indent = { enabled = true, animate = { enabled = false } },
        -- Messages pop up in the corner instead of "Press ENTER to continue".
        notifier = { enabled = true, timeout = 4000 },
        dashboard = {
          enabled = true,
          preset = {
            header = table.concat({
              "██████╗  ██████╗      ██╗ ██████╗ ",
              "██╔══██╗██╔═══██╗     ██║██╔═══██╗",
              "██║  ██║██║   ██║     ██║██║   ██║",
              "██║  ██║██║   ██║██   ██║██║   ██║",
              "██████╔╝╚██████╔╝╚█████╔╝╚██████╔╝",
              "╚═════╝  ╚═════╝  ╚════╝  ╚═════╝ ",
            }, "\n"),
            keys = {
              { icon = "\u{f030c} ", key = "l", desc = learn_desc(), action = ":Learn" },
              { icon = "\u{f04c5} ", key = "p", desc = "Practice: random drill", action = ":Dojo random" },
            { icon = "\u{f11b} ", key = "g", desc = "Games (vim-be-good)", action = ":VimBeGood" },
            { icon = "\u{f0f6} ", key = "h", desc = "Habit report", action = ":Hardtime report" },
            { icon = "\u{f11c} ", key = "t", desc = "Typing test", action = ":Typr" },
            { icon = "\u{f02d} ", key = "u", desc = "Tutor", action = ":Tutor" },
            { icon = "\u{f002} ", key = "f", desc = "Find file", action = ":Telescope find_files" },
              { icon = "\u{f1da} ", key = "r", desc = "Recent files", action = ":Telescope oldfiles" },
              { icon = "\u{f15b} ", key = "n", desc = "New file", action = ":ene | startinsert" },
              { icon = "\u{f013} ", key = "c", desc = "Config", action = ":e $MYVIMRC" },
              { icon = "\u{f011} ", key = "q", desc = "Quit", action = ":qa" },
            },
          },
          sections = {
            { section = "header" },
            { section = "keys", gap = 1, padding = 1 },
          },
        },
      }
    end,
  },

  -- File tabs along the top. <S-h> / <S-l> already switch buffers.
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        diagnostics = "nvim_lsp",
        always_show_bufferline = false, -- hide when only one file is open
        separator_style = "thin",
      },
    },
  },
}
