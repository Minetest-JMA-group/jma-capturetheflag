local function elysium_format_chat_message(name, message)
	-- The first prefix (highest priority) is the staff rank.
	local prefix = ctf_chat.get_prefixes(name, "white")[1] or ""

	local tag = "Elysium"
	local ctx = ctf_jma_elysium.players[name]
	if ctx and ctx.box then
		tag = "Elysium-box" .. ctx.box
	end

	return joinStrings(
		core.colorize("#5a6d93", "[" .. tag .. "]:"),
		prefix,
		"<" .. name .. ">:",
		" ",
		message
	)
end

ctf_chat.register_on_chat_message(1, function(name, message)
	local el_players = ctf_jma_elysium.players
	if not el_players[name] then
		return
	end

	if core.global_exists("filter_caps") then
		message = filter_caps.parse(name, message)
	end

	core.log("action", string.format("[Elysium Chat]: <%s>: %s", name, message))
	local formatted_msg = elysium_format_chat_message(name, message)

	for target in pairs(el_players) do
		core.chat_send_player(target, formatted_msg)
	end
	return true
end)

core.register_chatcommand("g", {
	params = "msg",
	description = "Send a message to the global chat",
	privs = { interact = true, shout = true },
	func = function(name, message)
		if not ctf_jma_elysium.players[name] then
			return false,
				"Message not sent. This command is only available to Elysium players."
		end

		if message:trim() == "" then
			return false, "You cannot send an empty message"
		end


		if core.global_exists("filter_caps") then
			message = filter_caps.parse(name, message)
		end

		core.chat_send_all(elysium_format_chat_message(name, message))

		core.log("action", string.format("[Global Chat]: <%s>: %s", name, message))
		return true, "Message sent to the global chat."
	end,
})
