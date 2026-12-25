-- Alternate between the last two places, like GNU screen's "other" window, on top
-- of Rex's Navigate Back/Forward history. Registers the action last_place;
-- init.lua binds the key.
--
-- Navigate Back alone walks further back on every press. To alternate, a press
-- right after our own Back goes Forward, and a press right after our own Forward
-- goes Back. The config file gets no focus events, so "right after" means the
-- focused pane is still the one that move was expected to land on. Anywhere else,
-- the user moved since, and Back returns to where they came from.
--
-- Known gap: where the very first Back lands is not known until the next press.
-- Moving by hand in between makes that press a Forward, which does nothing. The
-- press after it works again. Moves made by other actions, such as tab_list,
-- call reset() so the next press goes Back.

local state = {
	went_back = false, -- the last move this action made was Back
	from = nil, -- the pane the last press was made in
	expect = nil, -- the pane the last move should land on, nil while unknown
}

local function last_place(ctx)
	local here = ctx.block_id
	if state.went_back and (state.expect == nil or state.expect == here) then
		rex.client.queue("client.navigate.forward")
		state.went_back, state.expect, state.from = false, state.from, here
	elseif not state.went_back and state.expect ~= nil and state.expect == here then
		rex.client.queue("client.navigate.back")
		state.went_back, state.expect, state.from = true, state.from, here
	else
		rex.client.queue("client.navigate.back")
		state.went_back, state.expect, state.from = true, nil, here
	end
end

rex.action({ name = "last_place", title = "Last Place", run = last_place })

return {
	reset = function()
		state.went_back, state.expect, state.from = false, nil, nil
	end,
}
