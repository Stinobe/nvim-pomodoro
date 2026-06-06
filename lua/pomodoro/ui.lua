local M = {}

local function require_nui(mod)
  local ok, m = pcall(require, mod)
  if not ok then
    vim.notify("nvim-pomodoro requires nui.nvim. Install MunifTanjim/nui.nvim", vim.log.levels.ERROR)
    return nil
  end
  return m
end

-- ── Start popup ────────────────────────────────────────────────────────────

function M.open_start()
  local Menu = require_nui("nui.menu")
  if not Menu then return end

  local config = require("pomodoro.config")
  local timer = require("pomodoro.timer")
  local presets = config.options.presets

  local items = {}
  for _, p in ipairs(presets) do
    table.insert(items, Menu.item(
      string.format("%-14s  %dm work / %dm break / %dm long / %d rounds",
        p.name, p.work, p.short_break, p.long_break, p.rounds),
      { preset = p }
    ))
  end

  local menu = Menu({
    position = "50%",
    size = { width = 60, height = #items + 2 },
    border = {
      style = "rounded",
      text = { top = " Start Pomodoro ", top_align = "center" },
    },
    win_options = { winhighlight = "Normal:Normal,FloatBorder:FloatBorder" },
  }, {
    lines = items,
    max_width = 60,
    keymap = {
      focus_next = { "j", "<Down>" },
      focus_prev = { "k", "<Up>" },
      close = { "q", "<Esc>" },
      submit = { "<CR>" },
    },
    on_submit = function(item)
      timer.start(item.preset.name)
      require("pomodoro.notify").send(string.format("Started '%s' preset", item.preset.name))
    end,
  })

  menu:mount()
end

-- ── Config popup: sequential Input fields ─────────────────────────────────

local FIELDS = {
  { key = "name",        label = "Preset name",       numeric = false },
  { key = "work",        label = "Work (minutes)",     numeric = true  },
  { key = "short_break", label = "Short break (min)",  numeric = true  },
  { key = "long_break",  label = "Long break (min)",   numeric = true  },
  { key = "rounds",      label = "Rounds per session", numeric = true  },
}

-- Show a chain of Input prompts. Calls on_done(result_table) when all fields
-- are filled, or on_done(nil) if the user cancels at any point.
local function prompt_fields(preset, on_done)
  local Input = require_nui("nui.input")
  if not Input then return end

  local result = vim.deepcopy(preset)
  local idx = 0

  local function next_field()
    idx = idx + 1
    if idx > #FIELDS then
      on_done(result)
      return
    end

    local field = FIELDS[idx]
    local default = tostring(result[field.key] or "")

    local input = Input({
      position = "50%",
      size = { width = 40 },
      border = {
        style = "rounded",
        text = {
          top = string.format(" %s (%d/%d) ", field.label, idx, #FIELDS),
          top_align = "center",
          bottom = " <CR> confirm  <Esc> cancel ",
          bottom_align = "center",
        },
      },
      win_options = { winhighlight = "Normal:Normal,FloatBorder:FloatBorder" },
    }, {
      prompt = "> ",
      default_value = default,
      on_submit = function(value)
        value = vim.trim(value)
        if value == "" then value = default end

        if field.numeric then
          local n = tonumber(value)
          if not n or n < 1 then
            require("pomodoro.notify").send(
              string.format("'%s' must be a positive number.", field.label),
              vim.log.levels.WARN
            )
            idx = idx - 1  -- retry this field
          else
            result[field.key] = math.floor(n)
          end
        else
          result[field.key] = value
        end

        -- Schedule next field after the current input has fully closed
        vim.schedule(next_field)
      end,
      on_close = function()
        -- User pressed Esc — abort the whole form
        on_done(nil)
      end,
    })

    input:mount()
    -- Start in insert mode so the user can type immediately
    vim.cmd("startinsert")
  end

  next_field()
end

-- ── Config menu ────────────────────────────────────────────────────────────

function M.open_config()
  local Menu = require_nui("nui.menu")
  if not Menu then return end

  local config = require("pomodoro.config")
  local presets = config.options.presets

  local items = {}
  for _, p in ipairs(presets) do
    table.insert(items, Menu.item(p.name, { preset = p }))
  end
  table.insert(items, Menu.item("+ New preset", { preset = nil }))

  local menu = Menu({
    position = "50%",
    size = { width = 36, height = #items + 2 },
    border = {
      style = "rounded",
      text = { top = " Configure Pomodoro ", top_align = "center" },
    },
    win_options = { winhighlight = "Normal:Normal,FloatBorder:FloatBorder" },
  }, {
    lines = items,
    keymap = {
      focus_next = { "j", "<Down>" },
      focus_prev = { "k", "<Up>" },
      close = { "q", "<Esc>" },
      submit = { "<CR>" },
    },
    on_submit = function(item)
      local base = item.preset or {
        name = "Custom",
        work = 25,
        short_break = 5,
        long_break = 15,
        rounds = 4,
      }

      prompt_fields(base, function(new_preset)
        if not new_preset then return end

        -- Upsert
        local found = false
        for i, p in ipairs(config.options.presets) do
          if p.name == new_preset.name then
            config.options.presets[i] = new_preset
            found = true
            break
          end
        end
        if not found then
          table.insert(config.options.presets, new_preset)
        end

        config.options.active_preset = new_preset.name
        require("pomodoro.notify").send(string.format("Preset '%s' saved and set as active.", new_preset.name))
      end)
    end,
  })

  menu:mount()
end

return M
