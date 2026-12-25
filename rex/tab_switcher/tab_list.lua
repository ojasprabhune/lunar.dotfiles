-- A GNU screen style window list (Ctrl+A "): a floating pane in the current tab
-- runs fzf over every tab of every session, on the client's own server and on
-- every host that server lists, previews the chosen tab's screen, and goes there
-- on Enter. The pane closes when fzf exits. Registers the action tab_list;
-- init.lua binds the keys. tab_rows.lua lists one server's tabs.
--
-- The list is always seen from the client's machine ("home"), even when the
-- current tab is on another host: that host's server runs the action and the
-- pane (a pane runs where its session lives), but the pane asks the server on
-- the client's machine for its tabs and its hosts, so the list is the same from
-- every tab.
--
-- The action only opens the pane and returns: the app doesn't pass keys to the
-- pane while the action that opened it is still running, so the action can't
-- wait for the choice. The pane switches tabs itself with `rex do
-- session.select`, which the app accepts only with Remote Control turned on
-- (Settings, General). A tab is selected through its own server, where the app
-- is found by its label.

local TERMINAL = "com.superlogical.terminal"
local last_place = require("tab_switcher.last_place")

-- Runs in the floating pane as:
--   sh -c PANE tab_list CLIENT SESSION WINDOW HOME HERE FROM OFFLINE
-- HOME is the address of the client's server, empty when it is the pane's own;
-- HERE is the pane's server's own address, to spot it in home's host list.
-- FROM is the pane the list was opened from. OFFLINE lists the host names not
-- to ask, separated by spaces.
-- The pane doesn't start in the config directory (nor does the server), so
-- tab_rows.lua is found in $XDG_CONFIG_HOME/rex (~/.config/rex) on every machine.
-- The current tab's server comes first, so the cursor can start on the current
-- tab, then home's tabs. Every other host is asked in parallel, and their tabs
-- are appended together once all have answered, sorted by host, each host's in
-- its own session and tab order. A server that can't be reached in 3s is left
-- out, and one that Tailscale reports offline isn't asked, so it doesn't hold
-- the others back.
--
-- fzf runs the preview with $SHELL, so SHELL=/bin/sh: zsh wouldn't split
-- ${s:+-S "$s"} and every remote tab's preview would fail.
--
-- Before switching, focus goes back to FROM, so that Navigate Back from the
-- chosen tab (Ctrl+A A, last_place) lands on the pane the list was opened from
-- instead of on this one.
local PANE = [==[
mac_rex="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
export PATH="${REX_BIN_DIR:+$REX_BIN_DIR:}$mac_rex:/opt/homebrew/bin:$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$PATH"
rows="${XDG_CONFIG_HOME:-$HOME/.config}/rex/tab_switcher/tab_rows.lua"
client=$1 cur_session=$2 cur_window=$3 home=$4 here=$5 from=$6 offline=" $7 "
tab=$(printf '\t')
fail() {
  printf 'tab_list: %s\n\nPress Enter to close.' "$*"
  read -r _
  exit 1
}
command -v fzf >/dev/null || fail "fzf not found in $PATH"
command -v rex >/dev/null || fail "rex not found in $PATH"
[ -f "$rows" ] || fail "$rows not found"
header=
hosts=$(rex ${home:+-S "$home"} --timeout 3s do "$rows" list=hosts 2>&1) || {
  header="home server $home: $(printf '%s' "$hosts" | head -n 1)"
  hosts=
}
# This server as home names it; a host home doesn't list shows by its own name.
here_label=
if [ -n "$home" ]; then
  here_label=$(printf '%s\n' "$hosts" | awk -F"$tab" -v a="$here" '$2 == a { print $1; exit }')
  if [ -z "$here_label" ]; then
    here_label=${here#*://}
    here_label=${here_label%%.*}
  fi
fi
here_rows=$(rex do "$rows" host="$here_label" current_session="$cur_session" current_window="$cur_window" current_block="$from" 2>&1) ||
  fail "listing this server's tabs failed: $here_rows"
current=$(printf '%s\n' "$here_rows" | awk -F"$tab" -v s="$cur_session" -v w="$cur_window" \
  '$2 == s && $3 == w { print NR; exit }')
choice=$(
  {
    [ -n "$here_rows" ] && printf '%s\n' "$here_rows"
    [ -n "$home" ] && rex -S "$home" --timeout 3s do "$rows" server="$home" 2>/dev/null
    printf '%s\n' "$hosts" | {
      while IFS="$tab" read -r label addr; do
        [ -n "$addr" ] && [ "$addr" != "$here" ] || continue
        name=${addr#*://}
        name=${name#*@}
        case $offline in (*" ${name%%[:/]*} "*) continue ;; esac
        rex -S "$addr" --timeout 3s do "$rows" host="$label" server="$addr" 2>/dev/null |
          awk -v h="$label" '{ print h "\t" $0 }' &
      done
      wait
    } | sort -s -t "$tab" -k1,1 | cut -f2-
  } | SHELL=/bin/sh fzf --ansi --no-sort --cycle --layout=reverse \
    --delimiter="$tab" --with-nth=5 --prompt='tab › ' ${header:+--header="$header"} \
    --bind="result:pos(${current:-1})+unbind(result)" \
    --preview='s={1}; rex ${s:+-S "$s"} capture -s {2} -b {4} --format=vt --trim 2>/dev/null | tail -n "$FZF_PREVIEW_LINES"' \
    --preview-window=down,55%,border-top
) || exit 0
server=$(printf '%s' "$choice" | cut -f1)
session=$(printf '%s' "$choice" | cut -f2)
window=$(printf '%s' "$choice" | cut -f3)
[ -n "$from" ] && rex focus -s "$cur_session" "$from" >/dev/null 2>&1
err=$(rex ${server:+-S "$server"} ${client:+-C "$client"} do session.select session_id="$session" window_id="$window" 2>&1 >/dev/null) ||
  fail "could not switch: $err"
]==]

-- The tailnet names Tailscale reports offline, separated by spaces, or "" when
-- this machine has no Tailscale CLI: then every host is asked.
local TAILSCALE = { "/Applications/Tailscale.app/Contents/MacOS/Tailscale", "tailscale" }

local function offline_peers()
	for _, cli in ipairs(TAILSCALE) do
		local r = rex.exec({ cli, "status", "--json" }, { timeout = 2, stderr = false })
		if r and r.ok then
			local ok, status = pcall(rex.json.decode, r.stdout)
			if not ok or type(status) ~= "table" then
				return ""
			end
			local names = {}
			for _, peer in pairs(status.Peer or {}) do
				if peer.Online == false and peer.DNSName then
					names[#names + 1] = (peer.DNSName:gsub("%.$", ""))
				end
			end
			return table.concat(names, " ")
		end
	end
	return ""
end

-- The tab the action was started from: the one whose focused pane is ctx's.
local function current_window(ctx)
	local view = rex.call("session.view", { session_id = ctx.session_id })
	if not view then
		return ""
	end
	for _, w in ipairs(view.windows) do
		if w.focused_block_id == ctx.block_id then
			return w.window_id
		end
	end
	return view.active_window_id or ""
end

-- The client that ran the action, as client.list reports it.
local function client_of(ctx)
	local list = rex.call("client.list")
	for _, c in ipairs(list and list.clients or {}) do
		if c.client_id == ctx.client_id then
			return c
		end
	end
end

-- This server's address on the tailnet, empty without Tailscale.
local function tailnet_name()
	local status = rex.call("server.status")
	return status and status.tailscale and status.tailscale.dns_name or ""
end

-- The address of the Rex server on the client's machine, or "" when it's this
-- one. A Mac app that reaches this server over Tailscale runs its own server,
-- which joins the same tailnet as <node>-rex, the name Rex gives it by default.
-- Other clients, such as Rex for iOS, have no server of their own: this one
-- stands in.
local function home_of(client, dns_name)
	local p = client and client.principal or {}
	local info = client and client.info or {}
	if p.transport ~= "tailscale" or info.platform ~= "macos" or not p.node then
		return ""
	end
	local tailnet = dns_name:match("^[^.]+%.(.+)$")
	if not tailnet then
		return ""
	end
	return "https://" .. p.node .. "-rex." .. tailnet
end

local function tab_list(ctx)
	-- Moving by hand: last_place's next press must go Back, not Forward.
	last_place.reset()
	local client = client_of(ctx)
	local dns_name = tailnet_name()
	local home = home_of(client, dns_name)
	local here = home ~= "" and "https://" .. dns_name or ""
	-- The app has a different ID on every server; its label is the same on all.
	local label = client and client.info and client.info.label
	if not label or label == "" then
		label = ctx.client_id or ""
	end
	local _, err = rex.session.new_layer({
		session_id = ctx.session_id,
		bounds = { 0.1, 0.1, 0.8, 0.8 },
		focus = true,
		layout = rex.layout.block({
			flavor = TERMINAL .. ".shell",
			options = {
				shell = "none",
				command = {
					"/bin/sh",
					"-c",
					PANE,
					"tab_list",
					label,
					ctx.session_id or "",
					current_window(ctx),
					home,
					here,
					ctx.block_id or "",
					offline_peers(),
				},
			},
		}),
	})
	if err then
		rex.log("error", "tab_list: " .. tostring(err))
	end
end

rex.action({ name = "tab_list", title = "Go to Tab…", run = tab_list })
