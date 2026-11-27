-- nvim-treesitter 'main' branch (the rewrite; requires nvim 0.12+, which this
-- box has). Note: the main branch does NOT enable highlighting, folds or
-- indent for you -- each is opted into below.
--
-- The PowerShell parser is tier 2 (airbus-cert/tree-sitter-powershell).
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup({ install_dir = vim.fn.stdpath("data") .. "/site" })

      local parsers = {
        "powershell",   -- the point of this setup
        "lua", "vim", "vimdoc", "query",
        "bash", "json", "yaml", "toml", "xml",
        "markdown", "markdown_inline",
        "c", "c_sharp",  -- PowerShell interop: Add-Type, P/Invoke, .NET sources
        "diff", "git_rebase", "gitcommit", "regex",
      }
      ts.install(parsers)

      -- Enable treesitter highlighting + folds per filetype.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("psh_treesitter", { clear = true }),
        callback = function(args)
          local ft = args.match
          local lang = vim.treesitter.language.get_lang(ft)
          if not lang then return end
          -- Only start if the parser is actually installed/available.
          if not vim.treesitter.language.add(lang) then return end

          pcall(vim.treesitter.start, args.buf, lang)
          vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.wo[0][0].foldmethod = "expr"
          vim.wo[0][0].foldlevel = 99
        end,
      })
    end,
  },
}
