-- PowerShell development workflow: run scripts, drive a live pwsh REPL,
-- run Pester tests, and lint with PSScriptAnalyzer -- all from the buffer.
-- Everything here is bound under <localleader> (,) to stay out of the way
-- of the general <leader> (space) maps.

local M = {}

local ROOT_MARKERS = { "PSScriptAnalyzerSettings.psd1", "build.ps1", ".git" }

local function project_root()
  return vim.fs.root(0, ROOT_MARKERS) or vim.fn.getcwd()
end

-- Run a pwsh command in a scratch terminal split. Non-interactive: for
-- one-shot runs whose output you want to read, then close with q.
local function term_run(cmd, title)
  local root = project_root()
  vim.cmd("botright 16split")
  vim.cmd("enew")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].bufhidden = "wipe"

  vim.fn.jobstart({ "pwsh", "-NoLogo", "-NoProfile", "-Command", cmd }, {
    term = true,
    cwd = root,
    on_exit = function(_, code)
      if vim.api.nvim_buf_is_valid(buf) then
        vim.bo[buf].modified = false
        local note = code == 0 and "  [ok]" or ("  [exit %d]"):format(code)
        pcall(vim.api.nvim_buf_set_name, buf, "psh://" .. title .. note)
      end
    end,
  })

  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, desc = "Close output" })
  vim.cmd("startinsert")
end
M.term_run = term_run

local function current_file()
  local f = vim.api.nvim_buf_get_name(0)
  if f == "" then
    vim.notify("Buffer has no file on disk", vim.log.levels.WARN)
    return nil
  end
  if vim.bo.modified then
    vim.cmd("silent write")
  end
  return f
end

--- Run the current script.
function M.run_file()
  local f = current_file()
  if f then term_run(("& '%s'"):format(f), "run " .. vim.fs.basename(f)) end
end

--- Run the current script, prompting for arguments.
function M.run_file_args()
  local f = current_file()
  if not f then return end
  vim.ui.input({ prompt = "Args for " .. vim.fs.basename(f) .. ": " }, function(args)
    if args == nil then return end
    term_run(("& '%s' %s"):format(f, args), "run " .. vim.fs.basename(f))
  end)
end

--- PSScriptAnalyzer on the current file.
function M.analyze_file()
  local f = current_file()
  if not f then return end
  local settings = project_root() .. "/PSScriptAnalyzerSettings.psd1"
  local cmd = vim.uv.fs_stat(settings)
      and ("Invoke-ScriptAnalyzer -Path '%s' -Settings '%s' | Format-Table -AutoSize"):format(f, settings)
      or ("Invoke-ScriptAnalyzer -Path '%s' | Format-Table -AutoSize"):format(f)
  term_run(cmd, "analyze " .. vim.fs.basename(f))
end

--- PSScriptAnalyzer across the project.
function M.analyze_project()
  local root = project_root()
  local settings = root .. "/PSScriptAnalyzerSettings.psd1"
  local cmd = vim.uv.fs_stat(settings)
      and ("Invoke-ScriptAnalyzer -Path '%s' -Recurse -Settings '%s' | Format-Table -AutoSize"):format(root, settings)
      or ("Invoke-ScriptAnalyzer -Path '%s' -Recurse | Format-Table -AutoSize"):format(root)
  term_run(cmd, "analyze project")
end

--- Pester: run the current file if it is a test file, else its sibling test file.
function M.test_file()
  local f = current_file()
  if not f then return end
  local target = f
  if not f:match("%.Tests%.ps1$") then
    local guess = f:gsub("%.ps1$", ".Tests.ps1")
    if vim.uv.fs_stat(guess) then
      target = guess
    else
      -- look for <name>.Tests.ps1 anywhere under the project
      local base = vim.fs.basename(f):gsub("%.ps1$", "")
      local found = vim.fs.find(base .. ".Tests.ps1", { path = project_root(), type = "file", limit = 1 })
      if found[1] then
        target = found[1]
      else
        vim.notify("No test file found for " .. vim.fs.basename(f) .. "; running whole suite", vim.log.levels.INFO)
        return M.test_project()
      end
    end
  end
  term_run(("Invoke-Pester -Path '%s' -Output Detailed"):format(target), "pester " .. vim.fs.basename(target))
end

--- Pester: run the whole suite.
function M.test_project()
  term_run(("Invoke-Pester -Path '%s' -Output Detailed"):format(project_root()), "pester suite")
end

-- ---------------------------------------------------------------------------
-- Live REPL: a persistent pwsh you can send lines and selections to.
-- ---------------------------------------------------------------------------

local repl = { job = nil, buf = nil, win = nil }

local function repl_alive()
  return repl.job ~= nil and repl.buf ~= nil and vim.api.nvim_buf_is_valid(repl.buf)
end

local function repl_visible()
  return repl.win ~= nil and vim.api.nvim_win_is_valid(repl.win)
end

--- Open (or reveal) the pwsh REPL split.
function M.repl_open()
  if repl_alive() then
    if not repl_visible() then
      local cur = vim.api.nvim_get_current_win()
      vim.cmd("botright 18split")
      vim.api.nvim_win_set_buf(0, repl.buf)
      repl.win = vim.api.nvim_get_current_win()
      vim.api.nvim_set_current_win(cur)
    end
    return
  end

  local cur = vim.api.nvim_get_current_win()
  vim.cmd("botright 18split")
  vim.cmd("enew")
  repl.buf = vim.api.nvim_get_current_buf()
  repl.win = vim.api.nvim_get_current_win()

  repl.job = vim.fn.jobstart({ "pwsh", "-NoLogo", "-NoExit", "-Command", "Set-Location '" .. project_root() .. "'" }, {
    term = true,
    cwd = project_root(),
    on_exit = function()
      repl.job, repl.buf, repl.win = nil, nil, nil
    end,
  })

  vim.bo[repl.buf].buflisted = false
  pcall(vim.api.nvim_buf_set_name, repl.buf, "psh://repl")
  vim.api.nvim_set_current_win(cur)
end

--- Toggle the REPL split's visibility (the pwsh process keeps running).
function M.repl_toggle()
  if repl_alive() and repl_visible() then
    vim.api.nvim_win_close(repl.win, false)
    repl.win = nil
  else
    M.repl_open()
  end
end

--- Send text to the REPL, starting it if needed.
function M.repl_send(text)
  M.repl_open()
  if not repl.job then
    vim.notify("Could not start pwsh REPL", vim.log.levels.ERROR)
    return
  end
  if not text:match("\n$") then
    text = text .. "\n"
  end
  vim.fn.chansend(repl.job, text)
  if repl_visible() then
    pcall(vim.api.nvim_win_set_cursor, repl.win, { vim.api.nvim_buf_line_count(repl.buf), 0 })
  end
end

--- Send the current line.
function M.repl_send_line()
  M.repl_send(vim.api.nvim_get_current_line())
end

--- Send the visual selection (line-wise).
function M.repl_send_selection()
  local s = vim.fn.getpos("'<")[2]
  local e = vim.fn.getpos("'>")[2]
  local lines = vim.api.nvim_buf_get_lines(0, s - 1, e, false)
  M.repl_send(table.concat(lines, "\n"))
end

--- Dot-source the current file into the REPL (so its functions are available).
function M.repl_source_file()
  local f = current_file()
  if f then M.repl_send((". '%s'"):format(f)) end
end

-- ---------------------------------------------------------------------------
-- Help lookup
-- ---------------------------------------------------------------------------

--- Get-Help for the cmdlet under the cursor, in a float-like split.
function M.help_under_cursor()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  term_run(("Get-Help -Name '%s' -Full | Out-String -Width 100"):format(word), "help " .. word)
end

--- Get-Command for the word under the cursor (where does it come from?).
function M.where_is()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  term_run(
    ("Get-Command -Name '%s' -ErrorAction SilentlyContinue | Format-List Name,CommandType,Version,Source,Definition")
      :format(word),
    "command " .. word
  )
end

-- ---------------------------------------------------------------------------
-- Commands + keymaps
-- ---------------------------------------------------------------------------

local cmds = {
  PshRun = M.run_file,
  PshRunArgs = M.run_file_args,
  PshAnalyze = M.analyze_file,
  PshAnalyzeProject = M.analyze_project,
  PshTest = M.test_file,
  PshTestProject = M.test_project,
  PshRepl = M.repl_toggle,
  PshReplSource = M.repl_source_file,
  PshHelp = M.help_under_cursor,
  PshWhereIs = M.where_is,
}
for name, fn in pairs(cmds) do
  vim.api.nvim_create_user_command(name, fn, { desc = "psh: " .. name })
end

-- Buffer-local maps for PowerShell files only.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("psh_ft_maps", { clear = true }),
  pattern = "ps1",
  callback = function(args)
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, desc = "psh: " .. desc })
    end

    map("n", "<localleader>r", M.run_file, "Run file")
    map("n", "<localleader>R", M.run_file_args, "Run file with args")
    map("n", "<localleader>a", M.analyze_file, "PSScriptAnalyzer (file)")
    map("n", "<localleader>A", M.analyze_project, "PSScriptAnalyzer (project)")
    map("n", "<localleader>t", M.test_file, "Pester (this file)")
    map("n", "<localleader>T", M.test_project, "Pester (suite)")
    map("n", "<localleader>p", M.repl_toggle, "Toggle pwsh REPL")
    map("n", "<localleader>s", M.repl_send_line, "Send line to REPL")
    map("v", "<localleader>s", M.repl_send_selection, "Send selection to REPL")
    map("n", "<localleader>.", M.repl_source_file, "Dot-source file into REPL")
    map("n", "<localleader>h", M.help_under_cursor, "Get-Help under cursor")
    map("n", "<localleader>w", M.where_is, "Get-Command under cursor")

    -- PowerShell comment string, so gcc/gc work correctly.
    vim.bo[args.buf].commentstring = "# %s"
  end,
})

return M
