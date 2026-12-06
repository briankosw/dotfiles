rex.bind("ctrl+a>r", "client.config.reload")

rex.bind("ctrl+a>h", "pane.split", { direction = "right" })
rex.bind("ctrl+a>v", "pane.split", { direction = "down" })
rex.bind("ctrl+h", "pane.focus", { direction = "left", wrap = false })
rex.bind("ctrl+j", "pane.focus", { direction = "down", wrap = false })
rex.bind("ctrl+k", "pane.focus", { direction = "up", wrap = false })
rex.bind("ctrl+l", "pane.focus", { direction = "right", wrap = false })

rex.bind("ctrl+a>z", "pane.zoom")

rex.bind("cmd+shift+f", function()
	local view = assert(rex.session.view({}))
	for _, tab in ipairs(view.windows or {}) do
		if tab.window_id == view.active_window_id then
			for i = #tab.layers, 1, -1 do
				local layer = tab.layers[i]
				if layer.kind == "floating" then
					local restore = layer.state == "minimized"
					assert(rex.session.set_layer_state({
						layer_id = layer.layer_id,
						state = restore and "normal" or "minimized",
						focus = restore,
					}))
					return true
				end
			end

			assert(rex.session.new_layer({
				window_id = tab.window_id,
				bounds = { 0.15, 0.15, 0.70, 0.70 },
				layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell" }),
				focus = true,
			}))
			return true
		end
	end
	return false
end)

rex.action({
	name = "new_agent_session",
	title = "New Agent Session…",
	run = function()
		local agent, reason, detail = rex.ui.pick({
			title = "New Agent Session",
			items = {
				{ id = "codex", title = "Codex" },
				{ id = "claude", title = "Claude" },
				{ id = "agy", title = "Antigravity" },
			},
		})
		if not agent then
			if reason == "cancelled" or reason == "timeout" then
				return
			end
			error(detail or ("Rex could not open the agent picker (" .. reason .. ")."), 0)
		end

		local found = assert(rex.exec({ "/bin/zsh", "-lc", 'whence -p -- "$1"', "rex", agent }))
		if not found.ok then
			error("The " .. agent .. " command is unavailable on the login shell's PATH.", 0)
		end

		local session = assert(rex.call("session.create", {
			initial_windows = {
				{
					window_label = agent == "agy" and "Antigravity" or agent:gsub("^%l", string.upper),
					layout = rex.layout.block({
						flavor = "com.superlogical.terminal.shell",
						options = { shell = "/bin/zsh", command = { agent } },
					}),
				},
			},
		}))
		rex.client.queue("session.select", { session_id = session.session_id })
	end,
})

rex.bind("shift+cmd+n", "new_agent_session")

rex.action({
	name = "open_github_repo",
	title = "Open GitHub Repository",
	run = function()
		local terminal = "com.superlogical.terminal"
		local reported = rex.block.call(terminal, "pwd", {})
		local cwd = reported and reported.pwd
		if cwd and cwd:match("^file://") then
			cwd = cwd:match("^file://[^/]*(/.*)$")
			if cwd then
				cwd = cwd:gsub("%%(%x%x)", function(byte)
					return string.char(tonumber(byte, 16))
				end)
			end
		end
		if not cwd or cwd == "" then
			local process = rex.block.call(terminal, "process", {})
			local foreground = process and process.foreground
			cwd = foreground and foreground.cwd
		end
		if not cwd or cwd == "" then
			error("Rex could not determine the focused terminal's working directory.", 0)
		end

		local remote, err = rex.exec({ "git", "remote", "get-url", "origin" }, { cwd = cwd })
		if not remote then
			error(err, 0)
		end
		if not remote.ok then
			error("The focused directory has no Git origin remote.", 0)
		end

		local origin = remote.stdout:gsub("%s+$", "")
		local repo = origin:match("^https://github%.com/(.+)$")
			or origin:match("^git@github%.com:(.+)$")
			or origin:match("^ssh://git@github%.com/(.+)$")
		repo = repo and repo:gsub("/$", ""):gsub("%.git$", "")
		if not repo or not repo:match("^[%w%-]+/[%w%._%-]+$") then
			error("The origin remote does not point to a GitHub.com repository.", 0)
		end

		rex.client.queue("client.url.open", { url = "https://github.com/" .. repo })
	end,
})

rex.bind("ctrl+a>g", "open_github_repo")
