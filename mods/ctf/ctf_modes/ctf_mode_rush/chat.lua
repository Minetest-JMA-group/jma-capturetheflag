local SPECTATOR_CHAT_COLOR = "#8f7bb9"

local function rush_spectator_format_chat_message(name, message)
	local prefixes = table.concat(ctf_chat.get_prefixes(name, "white"), " ")
	return joinStrings(
		core.colorize(SPECTATOR_CHAT_COLOR, "[Spectators]:"),
		prefixes,
		"<" .. name .. ">:",
		" ",
		message
	)
end

ctf_chat.register_on_chat_message(0, function(name, message)
	if not ctf_mode_rush.is_spectator(name) then
		return
	end

	if core.global_exists("filter_caps") then
		message = filter_caps.parse(name, message)
	end

	core.log("action", string.format("[CHAT/Spectator] <%s>: %s", name, message))

	core.chat_send_all(rush_spectator_format_chat_message(name, message))

	return true
end)
