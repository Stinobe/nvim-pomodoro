local M = {}

M.defaults = {
  presets = {
    { name = "Classic", work = 25, short_break = 5, long_break = 15, rounds = 4 },
    { name = "Short", work = 15, short_break = 3, long_break = 10, rounds = 4 },
  },
  active_preset = "Classic",
  icon = "󰔛",  -- nf-md-timer (requires Nerd Font)
  -- What to show: "full" | "compact" | "time" | "icon"
  --   full    →  󰔛 Work 24:59
  --   compact →  󰔛 24:59
  --   time    →  24:59
  --   icon    →  󰔛
  format = "full",
  notify = true,
  colors = {
    work        = { fg = nil, bg = nil },
    short_break = { fg = nil, bg = nil },
    long_break  = { fg = nil, bg = nil },
  },
  hud = {
    enabled = false,
    position = "bottom-right", -- "top-right" | "top-left" | "bottom-right" | "bottom-left"
  },
  keymaps = {
    start = "<leader>ps",
    config = "<leader>pc",
    stop = "<leader>px",
    skip = "<leader>pn",
  },
}

M.options = {}

function M.setup(opts)
  opts = opts or {}

  M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts)

  -- Merge user presets additively (don't overwrite defaults unless same name)
  if opts.presets then
    local merged = vim.deepcopy(M.defaults.presets)
    for _, user_preset in ipairs(opts.presets) do
      local found = false
      for i, p in ipairs(merged) do
        if p.name == user_preset.name then
          merged[i] = vim.tbl_extend("force", p, user_preset)
          found = true
          break
        end
      end
      if not found then
        table.insert(merged, user_preset)
      end
    end
    M.options.presets = merged
  end
end

function M.get_preset(name)
  name = name or M.options.active_preset
  for _, p in ipairs(M.options.presets) do
    if p.name == name then
      return p
    end
  end
  return M.options.presets[1]
end

return M
