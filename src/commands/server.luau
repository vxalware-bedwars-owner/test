return function(env)
local _nvL = env._nvL
local _request = env._request
local cmdReg = env.cmdReg
local findPlayers = env.findPlayers
local players = env.players
local reg = env.reg
local runService = env.runService
local teleportService = env.teleportService
	local http = game:GetService("HttpService")
	local live = {}
	local function add(cat, name, desc, args, aliases, fn)
		reg(name, desc, args, aliases, fn)
		cmdReg[#cmdReg].cat = cat
		cmdReg[#cmdReg].exact = true
	end
	local function toggle(cat, name, aliases, desc, args, title, start)
		add(cat, name, desc, args, aliases, function(a)
			if live[name] then live[name]() live[name] = nil end
			local undo = start(a)
			if not undo then return false end
			live[name] = undo
			_nvL.notify(title, "On")
		end)
		add(cat, "un" .. name, "Turn off " .. title:lower(), "", {}, function()
			local undo = live[name]
			live[name] = nil
			if undo then undo() end
			_nvL.notify(title, "Off")
		end)
	end
	local function copy(title, value)
		local cb = setclipboard or toclipboard
		if not cb then _nvL.notify(title, "Clipboard not supported on this executor") return false end
		pcall(cb, tostring(value))
		_nvL.notify(title, "Copied")
	end
	local function logLine(file, line)
		if typeof(writefile) ~= "function" then return end
		pcall(function()
			if not isfolder("Novoline") then makefolder("Novoline") end
			if not isfolder("Novoline/logs") then makefolder("Novoline/logs") end
			local path = "Novoline/logs/" .. file
			if typeof(appendfile) == "function" and isfile(path) then
				appendfile(path, line .. "\n")
			else
				writefile(path, (isfile(path) and readfile(path) or "") .. line .. "\n")
			end
		end)
	end
	local function stamp()
		return os.date("%Y-%m-%d %H:%M:%S")
	end
	local function one(q, title)
		for _, p in findPlayers(q) do return p end
		_nvL.notify(title, "Player not found")
		return nil
	end

	toggle("misc", "autorejoin", {"arj"}, "Rejoin by itself when you get kicked or disconnected", "", "Auto rejoin", function()
		local gs = game:GetService("GuiService")
		local busy = false
		local conn = gs.ErrorMessageChanged:Connect(function(msg)
			if busy or msg == "" then return end
			busy = true
			task.wait(2)
			pcall(function() teleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, _nvL.lp) end)
			task.wait(8)
			pcall(function() teleportService:Teleport(game.PlaceId, _nvL.lp) end)
			task.wait(15)
			busy = false
		end)
		return function() conn:Disconnect() end
	end)

	add("misc", "updates", "See what's new in Novoline", "", {"changelog", "whatsnew"}, function()
		if not _G._nv_updates then return false end
		return _G._nv_updates.open()
	end)
	add("misc", "suggested", "Show the suggested scripts for this game again", "", {"topscripts"}, function()
		if not _G._nv_suggest then return false end
		_G._nv_suggest.registry = nil
		return _G._nv_suggest.show()
	end)
	add("misc", "cancelteleport", "Cancel a teleport that is starting", "", {"canceltp"}, function()
		pcall(function() teleportService:TeleportCancel() end)
		_nvL.notify("Teleport", "Cancelled")
	end)
	local function fetch(url)
		local req = _request or request or http_request
		if req then
			local res = req({Url = url, Method = "GET"})
			return type(res) == "table" and res.Body or nil
		end
		return game:HttpGet(url)
	end
	local function servers(pages)
		local out, cursor = {}, nil
		for _ = 1, pages do
			local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=100&excludeFullGames=true" .. (cursor and ("&cursor=" .. cursor) or "")
			local ok, body = pcall(function() return http:JSONDecode(fetch(url)) end)
			if not (ok and type(body) == "table" and type(body.data) == "table") then break end
			for _, s in body.data do
				if type(s) == "table" and s.id ~= game.JobId and tonumber(s.playing) and tonumber(s.maxPlayers) and s.playing < s.maxPlayers then
					out[#out + 1] = s
				end
			end
			cursor = body.nextPageCursor
			if not cursor then break end
		end
		return out
	end
	add("misc", "pinghop", "Join the server with the lowest ping", "", {"lowping"}, function()
		task.spawn(function()
			local best
			for _, s in servers(3) do
				local ping = tonumber(s.ping)
				if ping and (not best or ping < best.ping) then best = {id = s.id, ping = ping} end
			end
			if not best then _nvL.notify("Ping hop", "No other server found") return end
			_nvL.notify("Ping hop", "Joining a " .. best.ping .. " ms server")
			teleportService:TeleportToPlaceInstance(game.PlaceId, best.id, _nvL.lp)
		end)
	end)
	add("misc", "clearerror", "Clear the kick or error box from your screen", "", {"noerror"}, function()
		pcall(function() game:GetService("GuiService"):ClearError() end)
		_nvL.notify("Error", "Cleared")
	end)
	add("misc", "gameinfo", "Show who made this game and when it was updated", "", {"ginfo"}, function()
		task.spawn(function()
			local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
			if not (ok and info) then _nvL.notify("Game", "Could not load game info") return end
			local by = info.Creator and info.Creator.Name or "unknown"
			local updated = tostring(info.Updated or ""):sub(1, 10)
			_nvL.notify(tostring(info.Name), "By " .. by .. ", updated " .. updated .. ", version " .. game.PlaceVersion, 8)
		end)
	end)
	add("misc", "creatorid", "Copy the user or group id that owns this game", "", {"copycreatorid"}, function()
		return copy("Creator id", game.CreatorId)
	end)

	local function say(msg)
		local tcs = game:GetService("TextChatService")
		if tcs.ChatVersion == Enum.ChatVersion.TextChatService then
			local folder = tcs:FindFirstChild("TextChannels")
			local ch = folder and (folder:FindFirstChild("RBXGeneral") or folder:FindFirstChildWhichIsA("TextChannel"))
			if not ch then return false end
			task.spawn(function() pcall(function() ch:SendAsync(msg) end) end)
			return true
		end
		local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
		local req = events and events:FindFirstChild("SayMessageRequest")
		if not req then return false end
		req:FireServer(msg, "All")
		return true
	end
	add("misc", "chat", "Say something in chat", "<text>", {"say"}, function(a)
		local msg = table.concat(a, " ", 2)
		if msg == "" then _nvL.notify("Chat", "Type a message") return false end
		if not say(msg) then _nvL.notify("Chat", "No chat in this game") return false end
		_nvL.notify("Chat", "Sent")
	end)
	local spamGap = 2
	toggle("misc", "spam", {}, "Keep saying something in chat", "<text>", "Spam", function(a)
		local msg = table.concat(a, " ", 2)
		if msg == "" then _nvL.notify("Spam", "Type a message") return nil end
		local on = true
		task.spawn(function()
			while on do
				if not say(msg) then break end
				task.wait(spamGap)
			end
		end)
		return function() on = false end
	end)
	add("misc", "spamspeed", "Seconds between spam messages", "<secs>", {}, function(a)
		spamGap = math.clamp(tonumber(a[2]) or 2, 0.5, 60)
		_nvL.notify("Spam", "Every " .. spamGap .. "s")
	end)

	local function nameOf(userId)
		local p = userId and players:GetPlayerByUserId(userId)
		return p and (p.DisplayName .. " @" .. p.Name) or tostring(userId)
	end
	toggle("misc", "chatlogs", {"logchat"}, "Save everything said in chat to Novoline/logs/chat.txt", "", "Chat logs", function()
		local tcs = game:GetService("TextChatService")
		local conns = {}
		logLine("chat.txt", "--- " .. stamp() .. " place " .. game.PlaceId .. " server " .. game.JobId)
		if tcs.ChatVersion == Enum.ChatVersion.TextChatService then
			conns[1] = tcs.MessageReceived:Connect(function(m)
				local src = m.TextSource
				logLine("chat.txt", stamp() .. " " .. nameOf(src and src.UserId) .. ": " .. tostring(m.Text))
			end)
		else
			local function hook(p)
				conns[#conns + 1] = p.Chatted:Connect(function(msg)
					logLine("chat.txt", stamp() .. " " .. nameOf(p.UserId) .. ": " .. msg)
				end)
			end
			for _, p in players:GetPlayers() do hook(p) end
			conns[#conns + 1] = players.PlayerAdded:Connect(hook)
		end
		return function()
			for _, c in conns do c:Disconnect() end
		end
	end)
	toggle("misc", "joinlogs", {"logjoins"}, "Tell you when people join or leave", "", "Join logs", function()
		local a = players.PlayerAdded:Connect(function(p)
			_nvL.notify("Joined", p.DisplayName .. " @" .. p.Name, 4)
			logLine("joins.txt", stamp() .. " joined " .. p.Name .. " " .. p.UserId)
		end)
		local b = players.PlayerRemoving:Connect(function(p)
			_nvL.notify("Left", p.DisplayName .. " @" .. p.Name, 4)
			logLine("joins.txt", stamp() .. " left " .. p.Name .. " " .. p.UserId)
		end)
		return function() a:Disconnect() b:Disconnect() end
	end)

	local function soundsOf(p)
		local out = {}
		local char = p.Character
		if not char then return out end
		for _, d in char:GetDescendants() do
			if d:IsA("Sound") and d.SoundId:sub(1, 11) ~= "rbxasset://" then out[#out + 1] = d end
		end
		return out
	end
	local quiet = {}
	toggle("misc", "muteboombox", {"mutebb", "mutesounds"}, "Mute sounds coming from a player on your side", "<p>", "Mute boombox", function(a)
		local q = a[2] or "others"
		local hush = Instance.new("SoundGroup")
		hush.Name = "NvMuted"
		hush.Volume = 0
		hush.Parent = game:GetService("SoundService")
		local acc = 0
		local function apply()
			for _, p in findPlayers(q) do
				if p ~= _nvL.lp then
					for _, s in soundsOf(p) do
						if quiet[s] == nil then quiet[s] = s.SoundGroup or false end
						if s.SoundGroup ~= hush then s.SoundGroup = hush end
					end
				end
			end
		end
		apply()
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.3 then return end
			acc = 0
			apply()
		end)
		return function()
			conn:Disconnect()
			for snd, was in quiet do
				if snd.Parent then snd.SoundGroup = was or nil end
			end
			table.clear(quiet)
			hush:Destroy()
		end
	end)
	add("misc", "stealaudio", "Copy the sound ids a player is playing", "<p>", {"getaudio"}, function(a)
		local p = one(a[2], "Audio")
		if not p then return false end
		local ids, seen = {}, {}
		for _, s in soundsOf(p) do
			local id = s.SoundId:match("^%s*(.-)%s*$")
			if id ~= "" and not seen[id] and (s.IsPlaying or s.TimePosition > 0) then
				seen[id] = true
				ids[#ids + 1] = id
			end
		end
		if #ids == 0 then _nvL.notify("Audio", p.DisplayName .. " is not playing anything") return false end
		logLine("audio.txt", stamp() .. " " .. p.Name .. " " .. table.concat(ids, " "))
		return copy("Audio", table.concat(ids, "\n"))
	end)
	add("character", "copyanimid", "Copy the animation ids a player is playing", "<p>", {"animid"}, function(a)
		local p = one(a[2] or "me", "Animation")
		if not p then return false end
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator then _nvL.notify("Animation", "No animator") return false end
		local ids, seen = {}, {}
		for _, t in animator:GetPlayingAnimationTracks() do
			local id = t.Animation and t.Animation.AnimationId
			if id and id ~= "" and not seen[id] then seen[id] = true ids[#ids + 1] = id end
		end
		if #ids == 0 then _nvL.notify("Animation", "Nothing playing") return false end
		return copy("Animation", table.concat(ids, "\n"))
	end)

	local ALIAS_FILE = "Novoline/aliases.json"
	local custom = {}
	local function findCmd(name)
		for _, c in cmdReg do
			if c.name == name then return c end
		end
		for _, c in cmdReg do
			for _, al in c.aliases or {} do
				if al:lower() == name then return c end
			end
		end
		return nil
	end
	local function taken(alias)
		for _, c in cmdReg do
			if c.name:sub(1, #alias) == alias then return c.name end
			for _, al in c.aliases or {} do
				if al:lower() == alias then return c.name end
			end
		end
		return nil
	end
	local function saveAliases()
		if typeof(writefile) ~= "function" then return end
		pcall(function()
			if not isfolder("Novoline") then makefolder("Novoline") end
			writefile(ALIAS_FILE, http:JSONEncode(custom))
		end)
	end
	local function attach(alias, c)
		c.aliases = c.aliases or {}
		if not table.find(c.aliases, alias) then table.insert(c.aliases, alias) end
	end
	task.defer(function()
		local ok, data = pcall(function() return isfile(ALIAS_FILE) and http:JSONDecode(readfile(ALIAS_FILE)) end)
		if not (ok and type(data) == "table") then return end
		for alias, name in data do
			local c = type(alias) == "string" and type(name) == "string" and findCmd(name)
			if c and not taken(alias) then
				custom[alias] = c.name
				attach(alias, c)
			end
		end
	end)
	add("misc", "addalias", "Give a command another name", "<cmd> <alias>", {"alias"}, function(a)
		local name, alias = (a[2] or ""):lower(), (a[3] or ""):lower()
		if name == "" or alias == "" then _nvL.notify("Alias", "Use addalias <cmd> <alias>") return false end
		local c = findCmd(name)
		if not c then _nvL.notify("Alias", "No command called " .. name) return false end
		local clash = taken(alias)
		if clash then _nvL.notify("Alias", alias .. " already opens " .. clash) return false end
		custom[alias] = c.name
		attach(alias, c)
		saveAliases()
		_nvL.notify("Alias", alias .. " now runs " .. c.name)
	end)
	add("misc", "removealias", "Remove a name you added with addalias", "<alias>", {"unalias"}, function(a)
		local alias = (a[2] or ""):lower()
		local name = custom[alias]
		if not name then _nvL.notify("Alias", "You did not add " .. alias) return false end
		local c = findCmd(name)
		local i = c and c.aliases and table.find(c.aliases, alias)
		if i then table.remove(c.aliases, i) end
		custom[alias] = nil
		saveAliases()
		_nvL.notify("Alias", alias .. " removed")
	end)

	local loops = {}
	local held, keep = 0, nil
	local function hush(raw)
		if held == 0 then keep = _nvL.notify end
		held += 1
		_nvL.notify = function() end
		pcall(_nvL.execCmd, raw)
		held -= 1
		if held == 0 then _nvL.notify = keep end
	end
	local function inner(a, from)
		local raw = table.concat(a, " ", from)
		local first = (raw:match("^%s*(%S+)") or ""):lower()
		if first == "" then return nil end
		if first == "loop" or first == "repeat" or first == "breakloops" then return nil end
		return raw
	end
	add("misc", "loop", "Run a command again every few seconds", "<secs> <cmd>", {}, function(a)
		local secs = tonumber(a[2])
		local raw = inner(a, 3)
		if not (secs and raw) then _nvL.notify("Loop", "Use loop <secs> <cmd>") return false end
		secs = math.clamp(secs, 0.1, 3600)
		local job = {on = true}
		loops[#loops + 1] = job
		task.spawn(function()
			_nvL.execCmd(raw)
			while job.on do
				task.wait(secs)
				if job.on then hush(raw) end
			end
		end)
		_nvL.notify("Loop", raw .. " every " .. secs .. "s")
	end)
	add("misc", "breakloops", "Stop every loop", "", {"stoploops"}, function()
		local n = #loops
		for _, job in loops do job.on = false end
		table.clear(loops)
		_nvL.notify("Loop", n .. " stopped")
	end)
	add("misc", "repeat", "Run a command a number of times", "<n> <cmd>", {"rep"}, function(a)
		local n = tonumber(a[2])
		local raw = inner(a, 3)
		if not (n and raw) then _nvL.notify("Repeat", "Use repeat <n> <cmd>") return false end
		n = math.clamp(math.floor(n), 1, 100)
		task.spawn(function()
			_nvL.execCmd(raw)
			for _ = 2, n do
				task.wait(0.1)
				hush(raw)
			end
		end)
		_nvL.notify("Repeat", raw .. " x" .. n)
	end)
end
