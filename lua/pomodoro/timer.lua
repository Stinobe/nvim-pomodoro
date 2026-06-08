local M = {}

-- phases: idle, work, short_break, long_break
local state = {
  phase = "idle",
  remaining = 0,
  round = 0,
  total_rounds = 4,
  preset = nil,
  handle = nil,
  paused = false,
}

local function fmt_time(seconds)
  local m = math.floor(seconds / 60)
  local s = seconds % 60
  return string.format("%02d:%02d", m, s)
end

local function next_phase()
  local notify = require("pomodoro.notify")
  local config = require("pomodoro.config")
  local preset = state.preset

  if state.phase == "work" then
    state.round = state.round + 1
    if state.round >= state.total_rounds then
      state.phase = "long_break"
      state.remaining = preset.long_break * 60
      notify.send("Work done! Time for a long break 🎉")
    else
      state.phase = "short_break"
      state.remaining = preset.short_break * 60
      notify.send(string.format("Round %d done! Short break time.", state.round))
    end
  elseif state.phase == "short_break" then
    state.phase = "work"
    state.remaining = preset.work * 60
    notify.send("Break over, back to work!")
  elseif state.phase == "long_break" then
    state.round = 0
    state.phase = "work"
    state.remaining = preset.work * 60
    notify.send(string.format("Long break over, starting a new cycle! %s", config.options.icon or "󰔛"))
  end

  -- Emit autocmd so UIs can react
  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroPhaseChanged" })
end

local function tick()
  if state.paused then
    return
  end
  state.remaining = state.remaining - 1
  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroTick" })
  if state.remaining <= 0 then
    next_phase()
  end
end

function M.start(preset_name)
  local config = require("pomodoro.config")
  local preset = config.get_preset(preset_name)

  if state.phase ~= "idle" then
    M.stop()
  end

  state.preset = preset
  state.phase = "work"
  state.remaining = preset.work * 60
  state.round = 0
  state.total_rounds = preset.rounds
  state.paused = false

  local uv = vim.uv or vim.loop
  state.handle = uv.new_timer()
  state.handle:start(1000, 1000, vim.schedule_wrap(tick))

  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroStarted" })
end

function M.stop()
  if state.handle then
    state.handle:stop()
    state.handle:close()
    state.handle = nil
  end
  state.phase = "idle"
  state.remaining = 0
  state.round = 0
  state.paused = false
  state.preset = nil
  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroStopped" })
end

function M.pause()
  if state.phase == "idle" then
    return
  end
  state.paused = true
  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroPaused" })
end

function M.resume()
  if state.phase == "idle" then
    return
  end
  state.paused = false
  vim.api.nvim_exec_autocmds("User", { pattern = "PomodoroResumed" })
end

function M.skip()
  if state.phase == "idle" then
    return
  end
  state.remaining = 0
  next_phase()
end

local PHASE_LABELS = {
  work = "Work",
  short_break = "Break",
  long_break = "Long Break",
}

-- Build the inner text according to config.format (no highlight escapes).
local function build_text(config)
  local fmt    = config.options.format or "full"
  local icon   = config.options.icon or "󰔛"
  local label  = PHASE_LABELS[state.phase] or state.phase
  local time   = fmt_time(state.remaining)
  local paused = state.paused and " ⏸" or ""

  local inner
  if fmt == "icon" then
    inner = icon .. paused
  elseif fmt == "time" then
    inner = time .. paused
  elseif fmt == "compact" then
    inner = icon .. " " .. time .. paused
  else -- "full"
    inner = icon .. " " .. label .. " " .. time .. paused
  end

  return " " .. inner .. " "
end

-- Statusline variant — wraps text in %#HlGroup#…%* for inline colouring.
function M.get_status()
  local config = require("pomodoro.config")
  if state.phase == "idle" then return "" end

  local text  = build_text(config)
  local group = require("pomodoro.highlights").groups[state.phase]
  return string.format("%%#%s#%s%%*", group, text)
end

-- Plain text variant for the HUD (no statusline escape sequences).
function M.get_status_plain()
  local config = require("pomodoro.config")
  if state.phase == "idle" then return "" end
  return build_text(config)
end

function M.get_state()
  return {
    phase = state.phase,
    remaining = state.remaining,
    round = state.round,
    total_rounds = state.total_rounds,
    paused = state.paused,
    preset = state.preset,
  }
end

return M
