return {
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = { style = "night", styles = { comments = { italic = true } } },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },

  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = function()
      -- Show the attached LSP (so you can see at a glance that PSES is alive)
      local function lsp_name()
        local clients = vim.lsp.get_clients({ bufnr = 0 })
        if vim.tbl_isempty(clients) then return "" end
        local names = {}
        for _, c in ipairs(clients) do
          table.insert(names, c.name == "powershell_es" and "PSES" or c.name)
        end
        return " " .. table.concat(names, ",")
      end

      return {
        options = {
          theme = "tokyonight",
          globalstatus = true,
          -- Rounded segments; needs a Nerd Font in the terminal
          -- (e.g. JetBrainsMono Nerd Font).
          section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" },
          component_separators = { left = "\u{e0b5}", right = "\u{e0b7}" },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff" },
          lualine_c = { { "filename", path = 1 } },
          lualine_x = { "diagnostics", lsp_name, "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
      }
    end,
  },

  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "Git: " .. desc })
        end
        map("n", "]c", function() gs.nav_hunk("next") end, "Next hunk")
        map("n", "[c", function() gs.nav_hunk("prev") end, "Previous hunk")
        map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")
        map("n", "<leader>gb", gs.blame_line, "Blame line")
        map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
        map("n", "<leader>gs", gs.stage_hunk, "Stage hunk")
        map("n", "<leader>gd", gs.diffthis, "Diff this")
      end,
    },
  },

  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "helix",
      spec = {
        { "<leader>g", group = "git" },
        { "<leader>b", group = "buffer" },
        { "<leader>d", group = "diagnostics" },
        { "<leader>s", group = "search" },
        { "<localleader>", group = "powershell" },
        { "<leader>P", group = "practice" },
      },
    },
    keys = {
      { "<leader>?", function() require("which-key").show({ global = true }) end, desc = "Show all keymaps" },
    },
  },
}
