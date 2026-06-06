local M = {}

local bufnr = nil
local winnr = nil
local saved_statusline = nil
local sl_active = false

-- Filetypes that should never show the statusline injection
local SL_EXCLUDED_FT = { ["neo-tree"] = true, ["NvimTree"] = true }

-- ── Floating HUD ───────────────────────────────────────────────────────────

local function win_opts()
  local config = require("pomodoro.config")
  local pos = (config.options.hud or {}).position or "bottom-right"
  local width = 22
  local height = 1
  local row, col, anchor

  if pos == "top-right" then
    row, col, anchor = 1, vim.o.columns - width - 2, "NW"
  elseif pos == "top-left" then
    row, col, anchor = 1, 1, "NW"
  elseif pos == "bottom-left" then
    row, col, anchor = vim.o.lines - 4, 1, "NW"
  else
    row, col, anchor = vim.o.lines - 4, vim.o.columns - width - 2, "NW"
  end

  return {
    relative = "editor",
    row = row,
    col = col,
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    focusable = false,
    zindex = 10,
    anchor = anchor,
  }
end

local function is_valid()
  return winnr and vim.api.nvim_win_is_valid(winnr)
end

local float_update

local function float_show()
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
    bufnr = vim.api.nvim_create_buf(false, true)
    vim.bo[bufnr].bufhidden = "wipe"
  end

  if not is_valid() then
    winnr = vim.api.nvim_open_win(bufnr, false, win_opts())
    vim.wo[winnr].winblend = 10
    vim.wo[winnr].winhighlight = "Normal:Normal,FloatBorder:FloatBorder"
  end

  float_update()
end

float_update = function()
  if not is_valid() then return end
  local timer = require("pomodoro.timer")
  local hl = require("pomodoro.highlights")
  local st = timer.get_state()
  local status = timer.get_status_plain()
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { status })
  -- Apply phase colour to the window's Normal highlight
  local group = hl.groups[st.phase] or "Normal"
  vim.wo[winnr].winhighlight = string.format("Normal:%s,FloatBorder:%s", group, group)
  vim.api.nvim_win_set_config(winnr, win_opts())
end

local function float_hide()
  if is_valid() then
    vim.api.nvim_win_close(winnr, true)
  end
  winnr = nil
end

-- ── Statusline fallback ────────────────────────────────────────────────────

local SL_EXPR = " %{%v:lua.require('pomodoro').get_status()%}"

local function is_excluded_win(win)
  local buf = vim.api.nvim_win_get_buf(win)
  local ft = vim.bo[buf].filetype
  return SL_EXCLUDED_FT[ft] == true
end

-- Apply or clear the window-local statusline override for a single window.
local function sl_apply_win(win)
  if not vim.api.nvim_win_is_valid(win) then return end
  if is_excluded_win(win) then
    -- Force this window back to its own bare statusline (no pomodoro expr)
    vim.wo[win].statusline = saved_statusline or ""
  end
  -- Non-excluded windows pick up vim.o.statusline automatically; no per-win
  -- override needed unless it was previously set by us (handled in sl_hide).
end

local function sl_show()
  if sl_active then return end
  sl_active = true
  saved_statusline = vim.o.statusline

  if not vim.o.statusline:find("pomodoro", 1, true) then
    vim.o.statusline = vim.o.statusline .. SL_EXPR
  end

  -- Immediately suppress the expr in any currently open excluded windows
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    sl_apply_win(win)
  end

  vim.cmd("redrawstatus")
end

local function sl_update()
  vim.cmd("redrawstatus")
end

local function sl_hide()
  if not sl_active then return end
  sl_active = false

  vim.o.statusline = saved_statusline or ""
  saved_statusline = nil

  -- Clear any window-local overrides we applied
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      vim.wo[win].statusline = ""  -- "" means "inherit global"
    end
  end

  vim.cmd("redrawstatus")
end

-- ── Public API ─────────────────────────────────────────────────────────────

local function hud_enabled()
  local config = require("pomodoro.config")
  local hud = config.options.hud or {}
  return hud.enabled ~= false
end

function M.show()
  if hud_enabled() then float_show() else sl_show() end
end

function M.update()
  if hud_enabled() then float_update() else sl_update() end
end

function M.hide()
  if hud_enabled() then float_hide() else sl_hide() end
end

function M.setup_autocmds()
  local group = vim.api.nvim_create_augroup("PomodoroHud", { clear = true })

  vim.api.nvim_create_autocmd("User", {
    pattern = "PomodoroStarted",
    group = group,
    callback = M.show,
  })

  vim.api.nvim_create_autocmd("User", {
    pattern = "PomodoroTick",
    group = group,
    callback = M.update,
  })

  vim.api.nvim_create_autocmd("User", {
    pattern = { "PomodoroPhaseChanged", "PomodoroPaused", "PomodoroResumed" },
    group = group,
    callback = M.update,
  })

  vim.api.nvim_create_autocmd("User", {
    pattern = "PomodoroStopped",
    group = group,
    callback = M.hide,
  })

  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      if is_valid() then float_update() end
    end,
  })

  -- When a new window enters focus, suppress the statusline expr for excluded fts
  vim.api.nvim_create_autocmd({ "WinEnter", "BufWinEnter" }, {
    group = group,
    callback = function()
      if sl_active then
        sl_apply_win(vim.api.nvim_get_current_win())
      end
    end,
  })
end

return M
