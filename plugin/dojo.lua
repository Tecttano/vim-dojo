if vim.g.loaded_dojo then return end
vim.g.loaded_dojo = true

vim.api.nvim_create_user_command("Learn", function()
  require("dojo.card").open()
end, { desc = "Show the skill you're on" })

vim.api.nvim_create_user_command("Dojo", function(opts)
  require("dojo").command(opts.args)
end, {
  nargs = "?",
  complete = function() return { "reset", "list", "random" } end,
  desc = "Drill the current skill",
})

vim.api.nvim_create_autocmd("BufWritePost", {
  pattern = vim.fn.stdpath("state") .. "/dojo/*.txt",
  callback = function(ev) require("dojo").check(ev.buf) end,
})
