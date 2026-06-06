local M = {}

local GROUPS = {
  work        = "PomodoroWork",
  short_break = "PomodoroShortBreak",
  long_break  = "PomodoroLongBreak",
}

-- Built-in groups to link to when the user provides no custom colors.
-- These exist in every theme and carry sensible semantic color meaning.
local DEFAULTS = {
  work        = "WarningMsg",   -- yellow/orange  → focus / urgency
  short_break = "DiagnosticOk", -- green          → short rest
  long_break  = "DiagnosticInfo", -- blue/cyan    → longer rest
}

M.groups = GROUPS

-- Resolve the foreground color of a highlight group, following links.
local function resolve_fg(hl_name)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = hl_name, link = false })
  if ok and hl and hl.fg then
    return string.format("#%06x", hl.fg)
  end
end

function M.setup()
  local config = require("pomodoro.config")
  local colors = config.options.colors or {}

  for phase, group in pairs(GROUPS) do
    local c = colors[phase] or {}
    if c.fg or c.bg then
      -- User supplied explicit colors
      vim.api.nvim_set_hl(0, group, { fg = c.fg, bg = c.bg })
    else
      -- Borrow only the fg from the theme group; leave bg transparent
      -- so the statusline/float background always shows through.
      local fg = resolve_fg(DEFAULTS[phase])
      vim.api.nvim_set_hl(0, group, { fg = fg })
    end
  end
end

-- Re-apply after colorscheme changes
function M.setup_autocmd()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("PomodoroHighlights", { clear = true }),
    callback = M.setup,
  })
end

return M
