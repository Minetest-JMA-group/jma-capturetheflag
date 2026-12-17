ctf_chat = {}
local callbacks = {}
local prefix_callbacks = {}
local chat_message_handlers = {}
local colorize = core.colorize

core.override_chatcommand("msg", {
	privs = { shout = true },
	func = function(name, param)
		local sendto, message = param:match("^(%S+)%s(.+)$")
		if not sendto then
			return false, "Invalid usage, see /help msg."
		end
		if not core.get_player_by_name(sendto) then
			return false, "The player " .. sendto .. " is not online."
		end

		-- Message color
		local msg_color = core.settings:get("ctf_chat.message_color") or "#E043FF"
		local sender_msg_color = "#FFFFFF"

		local sender_team = ctf_teams.get(name)
		local recipient_team = ctf_teams.get(sendto)

		local sender_tcolor = sender_team and ctf_teams.team[sender_team].color
			or "#FFFFFF"
		local recipient_tcolor = recipient_team and ctf_teams.team[recipient_team].color
			or "#FFFFFF"

		-- Colorize the recipient‑side message and send it to the recipient
		local recipient_str = colorize(msg_color, "PM from ")
		recipient_str = recipient_str .. colorize(sender_tcolor, name)
		recipient_str = recipient_str .. colorize(msg_color, ": " .. message)
		core.chat_send_player(sendto, recipient_str)

		-- Make the sender‑side message
		local sender_str = colorize(sender_msg_color, "Message sent to ")
		sender_str = sender_str .. colorize(recipient_tcolor, sendto)
		sender_str = sender_str .. colorize(sender_msg_color, ": " .. message)

		core.log(
			"action",
			string.format("[CHAT] PM from %s to %s: %s", name, sendto, message)
		)

		-- Send the sender-side message
		return true, sender_str
	end,
})

core.override_chatcommand("me", {
	privs = { shout = true },
	func = function(name, param)
		core.log("action", string.format("[CHAT] ME from %s: %s", name, param))

		local pteam = ctf_teams.get(name)
		if pteam then
			local tcolor = ctf_teams.team[pteam].color
			name = colorize(tcolor, "* " .. name)
		else
			name = "* " .. name
		end

		core.chat_send_all(name .. " " .. param)
	end,
})

core.register_chatcommand("t", {
	params = "msg",
	description = "Send a message on the team channel",
	privs = { interact = true, shout = true },
	func = function(name, param)
		if param == "" then
			return false, "-!- Empty team message, see /help t"
		end

		local tname = ctf_teams.get(name)
		if tname then
			core.log(
				"action",
				string.format(
					"[CHAT] team message from %s (team %s): %s",
					name,
					tname,
					param
				)
			)

			local tcolor = ctf_teams.team[tname].color
			for username in pairs(ctf_teams.online_players[tname].players) do
				if not block_msgs or not block_msgs.is_chat_blocked(name, username) then
					core.chat_send_player(
						username,
						colorize(tcolor, "[TEAM] <" .. name .. "> ** " .. param .. " **")
					)
				end
			end
		else
			core.chat_send_player(
				name,
				"You're not in a team, so you have no team to talk to."
			)
		end
	end,
})

function ctf_chat.register_on_chat_message_format(func)
	table.insert(callbacks, func)
end

-- Register a prefix with a priority (lower number = higher priority)
function ctf_chat.register_prefix(priority, func)
	table.insert(prefix_callbacks, { priority = priority, func = func })
	table.sort(prefix_callbacks, function(a, b)
		return a.priority < b.priority
	end)
end

---Returns the list of non-empty prefixes for a player, ordered by priority.
---@param name string
---@param pteam_color string|nil
---@return string[]
function ctf_chat.get_prefixes(name, pteam_color)
	local prefixes = {}

	for _, cb in ipairs(prefix_callbacks) do
		local prefix = cb.func(name, pteam_color)
		if prefix and prefix ~= "" then
			table.insert(prefixes, prefix)
		end
	end

	return prefixes
end

local function format_prefixes(name, pteam_color)
	return table.concat(ctf_chat.get_prefixes(name, pteam_color), " ")
end

---Register a handler that may consume a chat message.
---Lower priority numbers run first. Returning true consumes the message.
---@param priority integer
---@param func fun(name: string, message: string): boolean|nil
function ctf_chat.register_on_chat_message(priority, func)
	table.insert(chat_message_handlers, { priority = priority, func = func })
	table.sort(chat_message_handlers, function(a, b)
		return a.priority < b.priority
	end)
end

core.register_on_chat_message(function(name, message)
	for _, handler in ipairs(chat_message_handlers) do
		if handler.func(name, message) then
			return true
		end
	end
end)

-- Main chat message formatting function
---@diagnostic disable-next-line: duplicate-set-field
function core.format_chat_message(name, message)
	if filter_caps then
		message = filter_caps.parse(name, message)
	end

	local pteam_color = "white"
	local pteam = ctf_teams.get(name)
	if pteam then
		pteam_color = ctf_teams.team[pteam].color
	end

	local colorized_name = core.colorize(pteam_color, name)
	local prefixes = format_prefixes(name, pteam_color)
	local formatted_msg =
		joinStrings(prefixes, "<" .. colorized_name .. ">:", " ", message)

	if not formatted_msg or #formatted_msg == 0 then
		core.log(
			"error",
			"[ctf_chat]: Chat message formatting failed! Player: "
				.. name
				.. " Raw msg: "
				.. message
		)
		return string.format("<%s>: %s", name or "unknown", message or "")
	end

	local components = {
		name = name,
		message = message,
		prefixes = prefixes,
	}

	RunCallbacks(callbacks, formatted_msg, components)

	return formatted_msg
end
