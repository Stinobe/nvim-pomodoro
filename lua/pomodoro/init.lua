local M = {}

function M.setup(opts)
  vim.g.pomodoro_setup_done = true
  local config = require("pomodoro.config")
  config.setup(opts)

  -- Set up highlight groups
  local hl = require("pomodoro.highlights")
  hl.setup()
  hl.setup_autocmd()

  -- Wire up the HUD
  require("pomodoro.hud").setup_autocmds()

  -- Register keymaps
  local keymaps = config.options.keymaps
  if keymaps ~= false then
    local map = function(lhs, rhs, desc)
      if lhs and lhs ~= "" then
        vim.keymap.set("n", lhs, rhs, { desc = desc, silent = true })
      end
    end
    map(keymaps.start, M.open_start, "Pomodoro: start session")
    map(keymaps.config, M.open_config, "Pomodoro: configure preset")
    map(keymaps.stop, M.stop, "Pomodoro: stop")
    map(keymaps.skip, M.skip, "Pomodoro: skip to next phase")
  end
end

-- Timer API
function M.start(preset_name)
  require("pomodoro.timer").start(preset_name)
end

function M.stop()
  require("pomodoro.timer").stop()
end

function M.pause()
  require("pomodoro.timer").pause()
end

function M.resume()
  require("pomodoro.timer").resume()
end

function M.skip()
  require("pomodoro.timer").skip()
end

function M.get_status()
  return require("pomodoro.timer").get_status()
end

function M.get_state()
  return require("pomodoro.timer").get_state()
end

-- UI API
function M.open_start()
  require("pomodoro.ui").open_start()
end

function M.open_config()
  require("pomodoro.ui").open_config()
end

return M
