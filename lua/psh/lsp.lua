-- PowerShellEditorServices (PSES) via Neovim's native LSP client (0.11+ API).
-- PSES is the same engine the VS Code PowerShell extension uses: completion,
-- hover, signature help, go-to-definition, rename, formatting, and
-- PSScriptAnalyzer diagnostics -- all hosted inside pwsh itself.

local bundle = vim.fn.expand("~/.local/share/powershell-editor-services")
local session_dir = vim.fn.stdpath("cache") .. "/powershell_es"
vim.fn.mkdir(session_dir, "p")

local start_script = bundle .. "/PowerShellEditorServices/Start-EditorServices.ps1"

-- Built as a single -Command string: nvim spawns pwsh directly (no shell), so
-- pwsh itself parses these quotes. '&' is the call operator for a quoted path.
local invocation = table.concat({
  "& '" .. start_script .. "'",
  "-BundledModulesPath '" .. bundle .. "'",
  "-LogPath '" .. session_dir .. "/pses.log'",
  "-SessionDetailsPath '" .. session_dir .. "/session.json'",
  "-FeatureFlags @()",
  "-AdditionalModules @()",
  "-HostName nvim",
  "-HostProfileId 0",
  "-HostVersion 1.0.0",
  "-LogLevel Normal",
  "-Stdio",
}, " ")

-- Client capabilities: start from nvim's defaults and let nvim-cmp extend them
-- (snippet support, resolve support, etc.) when it is present.
local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_cmp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp then
  capabilities = vim.tbl_deep_extend("force", capabilities, cmp_lsp.default_capabilities())
end

vim.lsp.config("powershell_es", {
  capabilities = capabilities,
  cmd = { "pwsh", "-NoLogo", "-NoProfile", "-Command", invocation },
  filetypes = { "ps1" },
  root_markers = {
    "PSScriptAnalyzerSettings.psd1",
    "*.psd1",
    "*.psm1",
    "build.ps1",
    ".git",
  },
  settings = {
    powershell = {
      codeFormatting = {
        -- OTBS: One True Brace Style, the de-facto PowerShell community style.
        preset = "OTBS",
        autoCorrectAliases = true,
        avoidSemicolonsAsLineTerminators = true,
        trimWhitespaceAroundPipe = true,
        useCorrectCasing = true,
        whitespaceBetweenParameters = false,
        addWhitespaceAroundPipe = true,
      },
      scriptAnalysis = {
        enable = true,
        settingsPath = "PSScriptAnalyzerSettings.psd1",
      },
      developer = { editorServicesLogLevel = "Normal" },
    },
  },
})

vim.lsp.enable("powershell_es")

-- Diagnostics presentation
vim.diagnostic.config({
  virtual_text = { spacing = 2, prefix = "●", source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "E",
      [vim.diagnostic.severity.WARN] = "W",
      [vim.diagnostic.severity.INFO] = "I",
      [vim.diagnostic.severity.HINT] = "H",
    },
  },
  underline = true,
  update_in_insert = false,
  severity_sort = true,
  float = { border = "rounded", source = "if_many" },
})

-- LSP keymaps, bound only once a server actually attaches to the buffer.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("psh_lsp_attach", { clear = true }),
  callback = function(args)
    local buf = args.buf
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "LSP: " .. desc })
    end

    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "gr", vim.lsp.buf.references, "References")
    map("n", "gi", vim.lsp.buf.implementation, "Implementation")
    map("n", "K", vim.lsp.buf.hover, "Hover docs")
    map("n", "<C-s>", vim.lsp.buf.signature_help, "Signature help")
    map("i", "<C-s>", vim.lsp.buf.signature_help, "Signature help")
    map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>ds", vim.lsp.buf.document_symbol, "Document symbols")
    map("n", "<leader>f", function()
      vim.lsp.buf.format({ async = true })
    end, "Format buffer")

    -- Highlight other references to the symbol under the cursor.
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/documentHighlight") then
      local hl_group = vim.api.nvim_create_augroup("psh_lsp_highlight_" .. buf, { clear = true })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        group = hl_group,
        buffer = buf,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        group = hl_group,
        buffer = buf,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

-- :LspInfo equivalent without nvim-lspconfig
vim.api.nvim_create_user_command("LspStatus", function()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if vim.tbl_isempty(clients) then
    vim.notify("No LSP client attached to this buffer", vim.log.levels.WARN)
    return
  end
  for _, c in ipairs(clients) do
    vim.notify(("%s (id %d) root=%s"):format(c.name, c.id, c.config.root_dir or "nil"))
  end
end, { desc = "Show LSP clients attached to current buffer" })
