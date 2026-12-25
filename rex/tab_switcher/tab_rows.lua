-- Prints one line per tab of every session on the server it runs on, for the
-- tab_list switcher:
--   rex [-S ADDR] do tab_rows.lua host=LABEL server=ADDR current_session=ID current_window=ID current_block=ID
-- Each line is server, session_id, window_id, block_id and the text to show,
-- tab-separated. server is the address to reach the tab's server with, empty for
-- the pane's own; host is the label shown, empty for the client's own server.
-- A tab shows as its focused pane, except the current tab: the switcher has its
-- focus, so it shows as current_block, the pane the switcher was opened from.
--
--   rex [-S ADDR] do tab_rows.lua list=hosts
-- prints that server's hosts instead, one label and address per line.

local TERMINAL = "com.superlogical.terminal"
local args = rex.args or {}
local host = args.host or ""

-- file://host/Users/me/src -> ~/src
local function short_dir(url)
	if not url or url == "" then
		return nil
	end
	local path = url:gsub("^file://[^/]*", "")
	return (path:gsub("^/Users/[^/]+", "~"):gsub("^/home/[^/]+", "~"))
end

local function clean(s)
	return (tostring(s or ""):gsub("%c", " "))
end

-- What the app shows for a tab: the title of its focused terminal.
local function tab_title(session_id, block_id)
	local call = { session_id = session_id, block_id = block_id }
	local t = rex.block.call(TERMINAL, "title", call)
	local p = rex.block.call(TERMINAL, "pwd", call)
	local dir = p and short_dir(p.pwd)
	local title = t and t.title ~= "" and t.title or dir or "shell"
	return title, dir
end

-- A session this connection isn't attached to has to be attached before its
-- view can be read.
local function view_of(session_id)
	local view = rex.call("session.view", { session_id = session_id })
	if view then
		return view
	end
	local attached = rex.call("session.attach", { session_id = session_id })
	return attached and (attached.view or rex.call("session.view", { session_id = session_id }))
end

-- The app stores some endpoints without a scheme; -S takes a bare name for a
-- label, so give them the https:// the app connects with.
local function address(endpoint)
	endpoint = tostring(endpoint or ""):gsub("/+$", "")
	if endpoint ~= "" and not endpoint:find("://", 1, true) then
		endpoint = "https://" .. endpoint
	end
	return endpoint
end

if args.list == "hosts" then
	local hosts = rex.call("hosts.list")
	for _, h in ipairs(hosts and hosts.hosts or {}) do
		local endpoint = h.endpoints and h.endpoints[1] or h.endpoint
		if h.label and endpoint then
			print(clean(h.label) .. "\t" .. address(endpoint))
		end
	end
else
	local list = rex.call("session.list")
	for _, s in ipairs(list and list.sessions or {}) do
		local view = view_of(s.session_id)
		for i, w in ipairs(view and view.windows or {}) do
			local here = s.session_id == args.current_session and w.window_id == args.current_window
			local block = here and args.current_block and args.current_block ~= "" and args.current_block
				or w.focused_block_id
			local title, dir = tab_title(s.session_id, block)
			local text = string.format(
				"%s %s%s \27[1m%d\27[0m  %s  \27[2m%s\27[0m",
				here and "\27[33m●\27[0m" or " ",
				host ~= "" and ("\27[36m" .. clean(host) .. "\27[0m › ") or "",
				clean(s.label),
				i,
				clean(title),
				clean(dir)
			)
			print(table.concat({ args.server or "", s.session_id, w.window_id, block or "", text }, "\t"))
		end
	end
end
