local dojo = require("dojo")

local M = {}

local WIDTH = 64
local ns = vim.api.nvim_create_namespace("dojo_card")
local win

local function wrap(text, width)
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    if #line + #word + 1 > width then
      table.insert(lines, line)
      line = word
    else
      line = line == "" and word or (line .. " " .. word)
    end
  end
  if line ~= "" then table.insert(lines, line) end
  return lines
end

local function center(text)
  return string.rep(" ", math.max(0, math.floor((WIDTH - vim.fn.strdisplaywidth(text)) / 2))) .. text
end

local function build()
  local i, skills = dojo.current()
  local lines, hls = {}, {}
  local function add(text, hl)
    table.insert(lines, text)
    if hl then table.insert(hls, { #lines - 1, hl }) end
  end

  local done = math.min(i - 1, #skills)
  add("")
  add(center(string.format("Skill %d of %d", math.min(i, #skills), #skills)), "Comment")
  add(center(string.rep("■", done) .. string.rep("□", #skills - done)), "Comment")
  add("")

  if i > #skills then
    add(center("Every skill learned."), "Title")
    add("")
    add("   q   close")
    add("")
    return lines, hls
  end

  local s = skills[i]
  add(center(s.key), "Title")
  add("")
  for _, l in ipairs(wrap(s.what, WIDTH - 6)) do add("   " .. l) end
  add("")
  add("   Drill:", "Comment")
  for _, l in ipairs(wrap(s.task, WIDTH - 6)) do add("   " .. l) end
  add("")
  add("   d   start the drill (it checks itself when you :w)", "Special")
  add("   s   skip, I know it      b   back one skill")
  add("   q   close")
  add("")
  return lines, hls
end

local function render(buf)
  local lines, hls = build()
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, h in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(buf, ns, h[1], 0, { line_hl_group = h[2] })
  end
  if win and vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_set_height(win, #lines)
  end
end

function M.close()
  if win and vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_close(win, true)
  end
  win = nil
end

function M.open()
  M.close()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "dojo"
  local height = #build()

  win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = WIDTH,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - WIDTH) / 2)),
    style = "minimal",
    border = "rounded",
    title = " Learn ",
    title_pos = "center",
  })
  render(buf)

  local function key(lhs, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
  end
  key("q", M.close)
  key("<Esc>", M.close)
  key("d", function()
    local i = dojo.current()
    M.close()
    dojo.open(i)
  end)
  key("s", function()
    local i, skills = dojo.current()
    if skills[i] then
      dojo.mark(skills[i].name, true)
      if dojo.config.on_learned then dojo.config.on_learned(skills[i].name) end
    end
    render(buf)
  end)
  key("b", function()
    local i, skills = dojo.current()
    if skills[i - 1] then dojo.mark(skills[i - 1].name, false) end
    render(buf)
  end)
end

return M
