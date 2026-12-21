rex.bind("ctrl+;>ctrl+;", "pane.send_key", { key = "ctrl+;" })
rex.bind("ctrl+;>s", "client.settings")
rex.bind("ctrl+;>shift+r", "client.config.reload")
rex.bind("ctrl+;>w", "session.switch")
rex.bind("ctrl+;>shift+n", "session.new")
rex.bind("ctrl+;>shift+w", "session.rename")
rex.bind("ctrl+;>shift+d", "session.close")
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

local shell = "com.superlogical.terminal.shell"

local function pane_cwd(block_id)
  local fg = foreground(block_id)
  return fg and fg.cwd
end

local function open_shell_tab(label, cwd, input)
  local _, err = rex.session.new_window({
    window_label = label,
    layout = rex.layout.block({ flavor = shell, options = { cwd = cwd, initial_input = input .. "\r" } }),
  })
  if err ~= nil then
    error(err, 0)
  end
end

local function in_bare_repository(cwd)
  local result = rex.exec({ "git", "-C", cwd, "rev-parse", "--path-format=absolute", "--git-common-dir" })
  return result ~= nil and result.ok and result.stdout:match("/%.bare%s*$") ~= nil
end

local function ask_branch(ctx, title, command)
  local cwd = pane_cwd(ctx.block_id) or os.getenv("HOME")
  local branch = rex.ui.input({ title = title, placeholder = "fix/login-redirect", confirm = title })
  if branch == nil then
    return
  end
  branch = branch:match("^%s*(.-)%s*$")
  if branch == "" then
    return
  end
  if not branch:match("^[%w._/-]+$") then
    error("worktree: invalid branch name: " .. branch, 0)
  end
  open_shell_tab((branch:gsub("/", "-")), cwd, command .. " " .. branch)
end

rex.action({
  name = "worktree_new",
  title = "Git: New Worktree…",
  description = "Create a worktree for a branch in this pane's repository and open it in a new tab, or open a plain new tab outside a .bare repository",
  keywords = "git worktree branch wt tab",
  run = function(ctx)
    local cwd = pane_cwd(ctx.block_id) or os.getenv("HOME")
    if not in_bare_repository(cwd) then
      rex.client.queue("client.tab.new")
      return
    end
    ask_branch(ctx, "New worktree", "wt")
  end,
})

rex.action({
  name = "worktree_review",
  title = "Git: Review Branch in Worktree…",
  description = "Check out origin/<branch> detached in a new worktree and open it in a new tab",
  keywords = "git worktree review pr wtd",
  run = function(ctx)
    ask_branch(ctx, "Review branch", "wtd")
  end,
})

rex.action({
  name = "worktree_remove",
  title = "Git: Remove Worktree…",
  description = "Close the panes inside a worktree, then remove it with wtr",
  keywords = "git worktree remove delete wtr",
  run = function(ctx)
    local cwd = pane_cwd(ctx.block_id) or os.getenv("HOME")
    local list = rex.exec({ "git", "-C", cwd, "worktree", "list", "--porcelain" })
    if not list or not list.ok then
      error("worktree: not inside a git repository: " .. cwd, 0)
    end

    local items, root = {}, nil
    for entry in (list.stdout .. "\n"):gmatch("(.-)\n\n") do
      local path = entry:match("^worktree ([^\n]+)")
      if path and entry:match("\nbare") then
        root = path:match("^(.*)/%.bare$")
      elseif path then
        items[#items + 1] = {
          id = path,
          title = path:match("[^/]+$"),
          subtitle = entry:match("\nbranch refs/heads/([^\n]+)") or "detached",
          icon = "branch",
        }
      end
    end
    if root == nil then
      error("worktree: " .. cwd .. " is not in a .bare repository", 0)
    end

    local target = rex.ui.pick({ title = "Remove worktree", placeholder = "Filter worktrees", items = items })
    if target == nil then
      return
    end

    local head = rex.exec({ "git", "-C", root, "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD" })
    local default = head and head.ok and root .. "/" .. head.stdout:gsub("^origin/", ""):gsub("%s+$", "")
    if not default or default == target then
      error("worktree: refusing to remove the default branch's worktree", 0)
    end

    local status = rex.exec({ "git", "-C", target, "status", "--porcelain" })
    if not status or not status.ok or status.stdout ~= "" then
      error("worktree: " .. target .. " has uncommitted changes; commit or stash them first", 0)
    end

    local blocks = rex.session.list_blocks({})
    for _, block in ipairs(blocks and blocks.blocks or {}) do
      local dir = block.creator_name == terminal and pane_cwd(block.block_id)
      if dir and (dir == target or dir:sub(1, #target + 1) == target .. "/") then
        local _, err = rex.call("block.close", { session_id = ctx.session_id, block_id = block.block_id })
        if err ~= nil then
          error("worktree: could not close a pane in " .. target .. ": " .. err, 0)
        end
      end
    end

    local name = target:match("[^/]+$")
    open_shell_tab("wtr " .. name, default, "wtr " .. name)
  end,
})

rex.bind("ctrl+;>c", "worktree_new")
