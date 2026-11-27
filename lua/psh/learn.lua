-- Glue between the dojo and the rest of this config.
local dojo = require("dojo")

local M = {}

-- hardtime nags about repeated j/k, so it stays off until counts (5j) are learned.
function M.hardtime_wanted()
  return dojo.is_learned("09-count-j")
end

function M.apply()
  local ht = package.loaded["hardtime"]
  if not ht then return end
  local want = M.hardtime_wanted()
  if want and not ht.is_plugin_enabled then ht.enable() end
  if not want and ht.is_plugin_enabled then ht.disable() end
end

dojo.setup({ on_change = M.apply })

vim.keymap.set("n", "<leader>PP", "<cmd>Learn<CR>", { desc = "Learn: the skill you're on" })
vim.keymap.set("n", "<leader>Pd", "<cmd>Dojo<CR>", { desc = "Learn: drill it" })
vim.keymap.set("n", "<leader>Pr", "<cmd>Dojo random<CR>", { desc = "Practice: random drill" })

return M
