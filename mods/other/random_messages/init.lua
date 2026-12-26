--[[
RandomMessages mod by arsdragonfly.
arsdragonfly@gmail.com
6/19/2013
--]]

local MAP_SUBMISSION_URL = "https://discord.gg/JxQuyTHEjQ"
local DISCORD_SERVER = "https://discord.gg/JxQuyTHEjQ"
local REPO_URL = "https://codeberg.org/Luanti-JMA-group/jma-capturetheflag"

local S = core.get_translator(core.get_current_modname())

random_messages = {}

if
	core.settings:get("random_messages_disabled") == "true"
	or ctf_core.settings.server_mode == "mapedit"
then
	return
end

local messages = {
	S("Treasure chests get refilled every 25 minutes."),
	S("If in a map vote none of the 3 maps are good, you can do 'Reshuffle'."),
	S(
		"Medics and scouts fit well together, while the medic uses the healing pistol and stays out of sight"
	),
	S(
		"The healing pistol comes in very handy in Nade Fight to help teammates without dangering yourself."
	),
	S(
		"Digging an enemy heal block gives more score, the more the block is used for healing."
	),
	S(
		"Medics receive score from teammates for their captures, kills and heals(if another medic)."
	),
	S("You think a class is unfair? Do /feedback and leave us a note."),
	S(
		"Note that the staff are busy with 'life' so we might not read your notes via /feedback in a timely manner"
	),
	S("You can give feedback to server admin and game developers using /feedback"),
	S(
		"Heal the flag thief on your team, and when they capture, you will also get a reward."
	),
	S("You get more score for killing a flag thief than if they didn't have the flag"),
	S(
		"Want someone dead on enemy team for real? Try putting a bounty of 16 score on them: /bo targetName 16"
	),
	S(
		"A group of medics and knights are closing in? Target the medic(s) with shooter's grenade!"
	),
	S("You get more attempt score the closer you get to your own flag"),
	S(
		"If someone walks into your spike and dies, you get a kill. But a bug in kill log, shows the incorrect weapon. Sometimes hands or torches. Funny?"
	),
	S(
		"To talk only with your team, start your messages with /t. For example, /t Hello team!"
	),
	S("Use apples to quickly restore your health."),
	S("Moving or fighting can prevent an inactivity kick."),
	S(
		"Earn more score by killing more than you die, healing teammates with bandages, or capturing the flag."
	),
	S("You gain more score the better the opponent you defeat."),
	S("Find weapons in chests or mine and use furnaces to craft stronger swords."),
	S("Use team doors (steel) to prevent the enemy from entering your base."),
	S("Sprint by pressing the sprint key (E) when you have stamina."),
	S("Want to submit your own map? Visit @1 to get involved.", MAP_SUBMISSION_URL),
	"Using limited resources to build structures that don't strengthen your base's defenses is discouraged.",
	"Help your team claim victory by storing extra weapons in the team chest, and never taking more than you need.",
	"Use /r to check your rank and other statistics.",
	"Use /r <playername> to check the rankings of another player.",
	S(
		"Use /player_info <playername> (or /pi) to check another player's rank, league, and skin."
	),
	"Use bandages on teammates to heal them by 3-4 HP if their health is below 15 HP.",
	"Use /m to add a team marker at a pointed location, visible only to teammates.",
	"Use /summary (or /s) to check scores of the current match and the previous match.",
	"Strengthen your team by capturing enemy flags.",
	"Hitting your enemy does more damage than not hitting them.",
	"Use /top50 command to see the leaderboard.",
	"Use /top50 <mode:technical modename> to see the leaderboard in another mode."
		.. " For example: /top50 mode:nade_fight.",
	"To check someone's rank in another mode, use /r <mode:technical modename> <playername>."
		.. " For example: /r mode:nade_fight randomplayer.",
	"To check someone's team, use /team player <player_name>.",
	"To check all team members, use /team.",
	"You can capture multiple enemy flags at once!",
	S("Consider joining our Discord server at @1", DISCORD_SERVER),
	"You can press sneak while jumping to jump up two blocks.",
	S("Use /donate <playername> <score> to reward a teammate for their work."),
	S(
		"Match ended and you didn't had the time to donate to your teammate ? Use /donate <player> <score> during build time to donate score from the previous match."
	),
	"A medic and knight working together can wreak havoc on the enemy team(s).",
	S(
		"You receive score for returning dropped items in the battlefield back to team chest."
	),
	S("Defend against scouts and shooters with damage blocks"),
	S(
		"If your teammate is low, you will see exclamation mark(s) '!' next to their nametag."
	),
	S("In classes mode, you can check class of a teammate by their nametag."),
	S("Join us on Discord: @1", DISCORD_SERVER),
	"Use /news to see the server news",
	"Stuck? Use /killme to return to base",
	"Strengthen your defense: build walls, set obstacles, and traps to secure your base.",
	"Try modern HUD instead of hearts/arrows (in the in-game settings)",
	S(
		"It is recommended that you avoid sharing personal information such as your address, phone number, or other confidential data to ensure your safety and privacy."
	),
	-- connection, fps, luanti issues
	"To ensure smooth gameplay, we recommend updating to the latest version of Luanti",
	"If you are on older hardware or a mobile device, adjust to lower graphics for smoother gameplay, improving FPS.",
	"Having a stable internet connection is crucial as it minimizes lag, ensuring smoother multiplayer interactions",
	"If you can't open chests, exit then rejoin the game (this issue only affects Multicraft clients).",
	"Is your VPS service being blocked? Contact our server staff so we can whitelist you",
	"Check your connection latency to the server with /ping",
	--translator usage tips
	S(
		"Overcoming a language barrier? Use a translator in the chat by adding %<language code> after your message, e.g, %en or %ен"
	),
	S(
		"Set your preferred language for in-game translator using /lang <lang code> . For example, use /lang en"
	),
	S("Use /b to translate the last message to your preferred language"),
	--other
	S(
		"Want to send a nice welcoming message with the 10 score gift? Use /wb <mode:technical modename> <playername>"
	),
	S("The chaos mode is active on weekends only."),
	"You can claim the crown as a reward for joining our Discord server",
	"Use /e to send emojis into the air",
	"Having problems exiting the game? Use /kickme to get disconnected from the server",
	"Want to check match status? Type /match to see current mode, map details, and teams info",
	"Want to enter Elysium? Heal 50 HP and capture 1 flag to unlock access for 24 hours! Check progress with /eprogress",
	"Is the voting pop-up window annoying? You can disable it in the settings tab of your inventory.",
	S("Want to keep up with the latest updates? Check the game repository on Codeberg: @1", REPO_URL),
	S("On your account's birthday (same day and month you registered) you'll receive a special Penguin Hat!"),

	--Security & rules related messages
	"Use /rules to read the server rules",
	"You can report players who don't behave to the server staff by using /report <name> <action>.",
	"Sharing accounts with your friends? Bad idea, both of you will be connected in the ban system. This can result in you also being banned because your are linked to them.",
	"You can find our Terms Of Service and the privacy policy on our Codeberg page: https://codeberg.org/Luanti-JMA-group/information/",
	"Please avoid or refrain from introducing any other potentially offensive or inappropriate topics.",
	"Excessive spawn-killing is a direct violation of the rules - appropriate punishments will be given.",
	"Using unofficial client builds or modified clients which gives unfair game advantage is strictly forbidden and will result in a ban.",
	"Swearing, trolling, and being rude will not be tolerated, and strict action will be taken.",
	"Trapping teammates on purpose is strictly against the rules, doing so will result in a ban.",
	"Use /block <username> to stop seeing messages sent by a user in the public or private chats.",
	S(
		"To report misbehaving players to moderators, please use /report <name> <action> or send the report on Discord: @1",
		DISCORD_SERVER
	),
	"If you need urgent help (for example, suicidal thoughts or self-harm), use /emergency. Abusing this command is subject to punishment.",
	S(
		"You can enable individual experiment logs in Settings and possibly do /feedback about your opinion"
	),
	S(
		"Not any spawnkilling is prohibited. For instance killing a few of them before or after stealing the flag is okay in general"
	),
}

local MESSAGE_INTERVAL = tonumber(core.settings:get("random_messages_interval")) or 120

function random_messages.get_random_message()
	return messages[math.random(1, #messages)]
end

local function send_random_message()
	core.after(MESSAGE_INTERVAL, function()
		if #core.get_connected_players() > 0 then
			core.chat_send_all(
				core.colorize("#808080", random_messages.get_random_message()),
				"random_messages"
			)
		end
		send_random_message()
	end)
end

send_random_message()
