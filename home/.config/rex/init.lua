rex.bind("ctrl+;>ctrl+;", "pane.send_key", { key = "ctrl+;" })
rex.bind("ctrl+;>s", "client.settings")
rex.bind("ctrl+;>shift+r", "client.config.reload")
rex.bind("ctrl+;>w", "session.switch")
rex.bind("ctrl+;>shift+n", "session.new")
rex.bind("ctrl+;>shift+w", "session.rename")
rex.bind("ctrl+;>shift+d", "session.close")
rex.bind("ctrl+;>c", "client.tab.new")
rex.bind("ctrl+;>shift+t", "client.tab.rename")
rex.bind("ctrl+;>p", "client.tab.previous")
rex.bind("ctrl+;>n", "client.tab.next")
for i = 1, 9 do
  rex.bind("ctrl+;>" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+;>shift+x", "client.tab.close")
rex.bind("ctrl+;>shift+p", "pane.rename")
rex.bind("ctrl+;>h", "pane.focus.left")
rex.bind("ctrl+;>j", "pane.focus.down")
rex.bind("ctrl+;>k", "pane.focus.up")
rex.bind("ctrl+;>l", "pane.focus.right")
rex.bind("ctrl+;>tab", "pane.focus_next")
rex.bind("ctrl+;>shift+tab", "pane.focus_previous")
rex.bind("ctrl+;>v", "pane.split", { direction = "right" })
rex.bind("ctrl+;>-", "pane.split", { direction = "down" })
rex.bind("ctrl+;>x", "pane.close")
rex.bind("ctrl+;>z", "pane.zoom")
rex.bind("ctrl+;>b", "client.sidebar.toggle")

-- prefix r: resize mode (h/j/k/l or arrows; esc or enter to leave)
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+;>r", "client.mode.enter", { name = "resize" })
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
end
rex.bind("resize/enter", "client.mode.exit")

local terminal = "com.superlogical.terminal"
local vim_names = { vi = true, vim = true, nvim = true, view = true, vimdiff = true, nvimdiff = true }

local function foreground(block_id)
  local proc = rex.block.call(terminal, "process", { block_id = block_id })
  return proc and proc.foreground
end

local function foreground_is_vim(ctx)
  local fg = foreground(ctx.block_id)
  if not fg then
    return false
  end
  for _, s in ipairs({ fg.name or "", (fg.argv0 or ""):match("[^/]*$") or "" }) do
    if vim_names[s:lower()] then
      return true
    end
  end
  return false
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function(ctx)
    if foreground_is_vim(ctx) then
      return false
    end
    local before = rex.session.view({})
    local after = rex.session.focus_direction({ direction = direction })
    return before ~= nil and after ~= nil and after.revision ~= before.revision
  end)
end
