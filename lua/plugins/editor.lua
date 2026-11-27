return {
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    },
    keys = {
      { "<leader><space>", "<cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<leader>sf", "<cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<leader>sg", "<cmd>Telescope live_grep<CR>", desc = "Live grep" },
      { "<leader>sb", "<cmd>Telescope buffers<CR>", desc = "Buffers" },
      { "<leader>sh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
      { "<leader>sd", "<cmd>Telescope diagnostics<CR>", desc = "Diagnostics" },
      { "<leader>ss", "<cmd>Telescope lsp_document_symbols<CR>", desc = "Document symbols" },
      { "<leader>sS", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", desc = "Workspace symbols" },
      { "<leader>sr", "<cmd>Telescope resume<CR>", desc = "Resume last picker" },
      -- PowerShell-only file picker: handy in mixed repos
      {
        "<leader>sp",
        function()
          require("telescope.builtin").find_files({
            prompt_title = "PowerShell files",
            find_command = { "fdfind", "-e", "ps1", "-e", "psm1", "-e", "psd1", "--type", "f" },
          })
        end,
        desc = "Find PowerShell files",
      },
    },
    opts = {
      defaults = {
        layout_strategy = "flex",
        layout_config = { prompt_position = "top" },
        sorting_strategy = "ascending",
        path_display = { "truncate" },
        file_ignore_patterns = { "%.git/", "node_modules/" },
      },
      pickers = {
        find_files = { hidden = true },
      },
    },
    config = function(_, opts)
      local telescope = require("telescope")
      telescope.setup(opts)
      pcall(telescope.load_extension, "fzf")
    end,
  },

  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    lazy = false,
    opts = {
      view_options = { show_hidden = true },
      keymaps = { ["q"] = "actions.close" },
    },
    keys = {
      { "-", "<cmd>Oil<CR>", desc = "Open parent directory" },
    },
  },

  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
      -- PowerShell uses @{ } hashtables and @" "@ here-strings; default rules
      -- handle these fine, but don't pair inside quotes.
      disable_in_macro = true,
    },
  },

  {
    "numToStr/Comment.nvim",
    keys = {
      { "gc", mode = { "n", "v" } },
      { "gb", mode = { "n", "v" } },
    },
    opts = {},
  },
}
