-- Editor options. PowerShell house style: 4-space soft tabs, LF, UTF-8 BOM-less.

local o = vim.opt

o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.colorcolumn = "120"          -- PSScriptAnalyzer's practical line-length comfort zone
o.scrolloff = 6
o.sidescrolloff = 8
o.wrap = false

-- Indentation (PowerShell convention: 4 spaces, no tabs)
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.smartindent = true

-- Search
o.ignorecase = true
o.smartcase = true
o.hlsearch = true
o.incsearch = true
o.inccommand = "split"

-- Files / undo (undodir on ext4 for speed)
o.swapfile = false
o.backup = false
o.undofile = true
o.undodir = vim.fn.stdpath("state") .. "/undo"
o.fileformats = "unix,dos"
o.encoding = "utf-8"

-- UI
o.termguicolors = true
o.splitright = true
o.splitbelow = true
o.showmode = false
o.laststatus = 3               -- single global statusline
o.updatetime = 250
o.timeoutlen = 400
o.completeopt = "menu,menuone,noselect"
o.pumheight = 12
o.winborder = "rounded"        -- nvim 0.11+: default border for floats/LSP hover

-- Whitespace made visible (trailing spaces are a real PS nuisance)
o.list = true
o.listchars = { tab = "» ", trail = "·", nbsp = "␣", extends = "›", precedes = "‹" }

-- Clipboard: share with Windows via WSL. win32yank is not installed, so use
-- clip.exe / powershell.exe Get-Clipboard, which need no extra packages.
vim.g.clipboard = {
  name = "wsl-clip",
  copy = {
    ["+"] = "clip.exe",
    ["*"] = "clip.exe",
  },
  paste = {
    ["+"] = 'powershell.exe -NoProfile -NoLogo -Command "Get-Clipboard" | sed -e "s/\\r$//"',
    ["*"] = 'powershell.exe -NoProfile -NoLogo -Command "Get-Clipboard" | sed -e "s/\\r$//"',
  },
  cache_enabled = 0,
}

-- PowerShell file types. nvim maps .ps1/.psm1/.psd1 -> ps1 already; be explicit
-- so manifests and format files are never left as 'conf'.
vim.filetype.add({
  extension = {
    ps1 = "ps1",
    psm1 = "ps1",
    psd1 = "ps1",
    ps1xml = "xml",
    psrc = "ps1",
    pssc = "ps1",
    cdxml = "xml",
  },
})

-- Trim trailing whitespace on save for PowerShell files.
vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("psh_trim_ws", { clear = true }),
  pattern = { "*.ps1", "*.psm1", "*.psd1" },
  callback = function()
    local save = vim.fn.winsaveview()
    vim.cmd([[silent! %s/\s\+$//e]])
    vim.fn.winrestview(save)
  end,
})

-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("psh_yank", { clear = true }),
  callback = function() vim.hl.on_yank({ timeout = 150 }) end,
})
