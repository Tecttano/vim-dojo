local M = {}

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h:h:h")
local drills = root .. "/drills"
local work = vim.fn.stdpath("state") .. "/dojo"
local progress_file = work .. "/progress.json"

M.config = {
  on_change = nil, -- function() called whenever progress changes
}

function M.setup(opts)
  M.config = vim.tbl_extend("force", M.config, opts or {})
end

local function read_json(path)
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end)
  return ok and type(data) == "table" and data or nil
end

function M.skills()
  local list = {}
  for _, path in ipairs(vim.fn.glob(drills .. "/*.txt", false, true)) do
    local name = vim.fn.fnamemodify(path, ":t:r")
    local meta = read_json(drills .. "/" .. name .. ".json") or { key = name, what = "", task = "" }
    meta.name = name
    table.insert(list, meta)
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

function M.progress()
  return read_json(progress_file) or {}
end

function M.mark(name, learned)
  local p = M.progress()
  p[name] = learned or nil
  vim.fn.mkdir(work, "p")
  vim.fn.writefile({ vim.json.encode(p) }, progress_file)
  if M.config.on_change then vim.schedule(M.config.on_change) end
end

function M.is_learned(name)
  return M.progress()[name] ~= nil
end

function M.current()
  local skills, p = M.skills(), M.progress()
  for i, s in ipairs(skills) do
    if not p[s.name] then return i, skills end
  end
  return #skills + 1, skills
end

local function find(name)
  for i, s in ipairs(M.skills()) do
    if s.name == name then return s, i end
  end
end

function M.open(index, fresh)
  local s = M.skills()[index]
  if not s then return end
  vim.fn.mkdir(work, "p")
  local file = work .. "/" .. s.name .. ".txt"
  if fresh or vim.fn.filereadable(file) == 0 then
    local b = vim.fn.bufnr(file)
    if b ~= -1 then vim.api.nvim_buf_delete(b, { force = true }) end
    vim.fn.writefile(vim.fn.readfile(drills .. "/" .. s.name .. ".txt"), file)
  end

  local prev = vim.api.nvim_get_current_buf()
  vim.cmd.edit(vim.fn.fnameescape(file))
  if vim.api.nvim_buf_is_valid(prev)
    and prev ~= vim.api.nvim_get_current_buf()
    and vim.api.nvim_buf_get_name(prev):find(work, 1, true) == 1
    and not vim.bo[prev].modified then
    pcall(vim.api.nvim_buf_delete, prev, {})
  end

  local bar = string.format(" %s  ·  %s  ·  :w checks", s.key, s.task):gsub("%%", "%%%%")
  vim.wo.winbar = "%#Title#" .. bar
end

local function strip(lines)
  local out = {}
  for i, l in ipairs(lines) do out[i] = l:gsub("%s+$", "") end
  while #out > 0 and out[#out] == "" do table.remove(out) end
  return out
end

function M.check(buf)
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t:r")
  local target = drills .. "/" .. name .. ".target"
  if vim.fn.filereadable(target) == 0 then return end

  local got = strip(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
  local want = strip(vim.fn.readfile(target))

  local line
  for i = 1, math.max(#got, #want) do
    if got[i] ~= want[i] then line = i break end
  end

  if not line then
    local key = find(name).key
    if M.is_learned(name) then
      vim.notify("Solved " .. key .. ". :Dojo random for another.")
      return
    end
    M.mark(name, true)
    vim.notify("Learned " .. key .. "!")
    vim.defer_fn(function() require("dojo.card").open() end, 600)
    return
  end

  local msg
  if not want[line] then
    msg = string.format("Not yet: extra lines from line %d down.", line)
  elseif not got[line] then
    msg = string.format("Not yet: lines missing from line %d down.", line)
  else
    msg = string.format('Not yet, line %d:\n  yours:  "%s"\n  wanted: "%s"', line, got[line], want[line])
  end
  vim.notify(msg .. "\n:Dojo reset starts over", vim.log.levels.WARN)
end

function M.command(arg)
  if arg == "" then
    local i, skills = M.current()
    if i > #skills then
      vim.notify("Every skill learned. :Dojo list to redo one.")
    else
      M.open(i)
    end
  elseif arg == "reset" then
    local _, i = find(vim.fn.expand("%:t:r"))
    if i then M.open(i, true) end
  elseif arg == "random" then
    local learned, p = {}, M.progress()
    for i, s in ipairs(M.skills()) do
      if p[s.name] then table.insert(learned, i) end
    end
    if #learned == 0 then
      vim.notify("Nothing learned yet. :Learn starts the ladder.")
    else
      math.randomseed(vim.uv.hrtime())
      M.open(learned[math.random(#learned)], true)
    end
  elseif arg == "list" then
    local lines, p = {}, M.progress()
    for i, s in ipairs(M.skills()) do
      table.insert(lines, string.format("%s %2d  %s", p[s.name] and "[x]" or "[ ]", i, s.key))
    end
    vim.notify(table.concat(lines, "\n"))
  elseif tonumber(arg) then
    M.open(tonumber(arg), true)
  else
    vim.notify("Dojo: unknown argument '" .. arg .. "'", vim.log.levels.WARN)
  end
end

M.work = work

return M
