-- Guard against double-loading
if vim.g.loaded_pomodoro then
  return
end
vim.g.loaded_pomodoro = true

-- Auto-setup with defaults if the user never calls setup()
-- (allows zero-config usage while still letting setup() override everything)
-- Auto-setup with defaults so keymaps work without an explicit setup() call.
-- If the user calls setup() in their config, it runs before VimEnter and sets
-- vim.g.pomodoro_setup_done, so this no-op fires instead.
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    if not vim.g.pomodoro_setup_done then
      require("pomodoro").setup()
    end
  end,
})
