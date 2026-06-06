local M = {}

function M.send(msg, level)
  local config = require("pomodoro.config")
  if not config.options.notify then
    return
  end
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Pomodoro" })
end

return M
