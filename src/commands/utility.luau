return function(env)
local C = env.C
local _cs = env._cs
local _nvL = env._nvL
local cmdReg = env.cmdReg
local createInstance = env.createInstance
local listPanel = env.listPanel
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local reg = env.reg
local teleportService = env.teleportService
	local calc = require("../core/calc")
	local http = game:GetService("HttpService")
	local tcs = game:GetService("TextChatService")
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
	local function readJson(path, default)
		local ok, data = pcall(function() return isfile(path) and http:JSONDecode(readfile(path)) end)
		return ok and type(data) == "table" and data or default
	end
	local function writeJson(path, data)
		pcall(function()
			if not isfolder("Novoline") then makefolder("Novoline") end
			writefile(path, http:JSONEncode(data))
		end)
	end
	local function copy(title, value)
		local cb = setclipboard or toclipboard
		if not cb then _nvL.notify(title, "Clipboard not supported on this executor") return false end
		pcall(cb, tostring(value))
		_nvL.notify(title, "Copied")
	end
	local function clock(secs, tenths)
		secs = math.max(0, secs)
		local h = math.floor(secs / 3600)
		local m = math.floor(secs / 60) % 60
		local s = secs % 60
		local tail = tenths and string.format("%04.1f", s) or string.format("%02d", math.floor(s))
		if h > 0 then return string.format("%d:%02d:%s", h, m, tail) end
		return string.format("%d:%s", m, tail)
	end
	local function liveCard(key, title, icon)
		local cards = _G._nv_islandCards
		if not cards then return nil end
		local h = cards.open("timer", {live = true, key = key, priority = 70, view = {icon = icon, title = title, sub = ""}})
		if not h.alive then return nil end
		cards.ping()
		return h
	end
	local function newChat()
		return tcs.ChatVersion == Enum.ChatVersion.TextChatService
	end

	local chatWas = {}
	add("misc", "chatcolor", "Recolour the chat window text, reset puts it back", "<colour>", {"chatcolour"}, function(a)
		if not newChat() then _nvL.notify("Chat colour", "This game uses the old chat") return false end
		local cfg = tcs:FindFirstChildOfClass("ChatWindowConfiguration")
		if not cfg then return false end
		if chatWas.text == nil then chatWas.text = cfg.TextColor3 end
		if (a[2] or ""):lower() == "reset" then
			cfg.TextColor3 = chatWas.text
			_nvL.notify("Chat colour", "Reset")
			return
		end
		local c = _G._nv_colour and _G._nv_colour(a[2])
		if not c then _nvL.notify("Chat colour", "Give a colour like pink, #ff8800 or 255,120,0") return false end
		cfg.TextColor3 = c
		_nvL.notify("Chat colour", "Changed")
	end)
	toggle("misc", "bubblechat", {"bubbles"}, "Show chat bubbles over heads", "", "Bubble chat", function()
		if not newChat() then _nvL.notify("Bubble chat", "This game uses the old chat") return nil end
		local cfg = tcs:FindFirstChildOfClass("BubbleChatConfiguration")
		if not cfg then return nil end
		local was = cfg.Enabled
		cfg.Enabled = true
		return function() cfg.Enabled = was end
	end)
	toggle("misc", "hidechat", {"nochatbox"}, "Hide the chat window and chat bar", "", "Hide chat", function()
		if newChat() then
			local win = tcs:FindFirstChildOfClass("ChatWindowConfiguration")
			local bar = tcs:FindFirstChildOfClass("ChatInputBarConfiguration")
			local was = {win and win.Enabled, bar and bar.Enabled}
			if win then win.Enabled = false end
			if bar then bar.Enabled = false end
			return function()
				if win then win.Enabled = was[1] end
				if bar then bar.Enabled = was[2] end
			end
		end
		local sg = game:GetService("StarterGui")
		pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
		return function() pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true) end) end
	end)

	add("misc", "copyjoinscript", "Copy a line that joins this exact server", "", {"joinscript"}, function()
		return copy("Join script", string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s")', game.PlaceId, game.JobId))
	end)
	local LAST = "Novoline/lastserver.json"
	local previous = readJson(LAST, nil)
	if game.JobId ~= "" then writeJson(LAST, {place = game.PlaceId, job = game.JobId}) end
	add("misc", "rejoinlast", "Go back to the server you were in before this one", "", {"lastserver"}, function()
		if not (previous and previous.place and previous.job) or previous.job == game.JobId then
			_nvL.notify("Last server", "No earlier server saved")
			return false
		end
		_nvL.notify("Last server", "Joining")
		local ok = pcall(function() teleportService:TeleportToPlaceInstance(previous.place, previous.job, _nvL.lp) end)
		if not ok then _nvL.notify("Last server", "That server is gone") return false end
	end)
	add("misc", "memusage", "Show how much memory Roblox is using", "", {"memory"}, function()
		local mb = game:GetService("Stats"):GetTotalMemoryUsageMb()
		_nvL.notify("Memory", string.format("%d MB", math.floor(mb)))
	end)
	add("misc", "sessiontime", "Show how long you have been playing", "", {"playtime"}, function()
		_nvL.notify("Session", "Playing for " .. clock(os.clock() - (_nvL.bootAt or 0)))
	end)

	add("misc", "calc", "Work out a sum like 12*(4+3)", "<sum>", {"math"}, function(a)
		local expr = table.concat(a, " ", 2)
		local v = calc(expr)
		if v == nil then _nvL.notify("Calc", "That is not a sum Novoline can work out") return false end
		local shown = v == math.floor(v) and math.abs(v) < 1e15 and string.format("%d", v) or string.format("%.6g", v)
		_nvL.notify(expr, "= " .. shown, 8)
	end)
	toggle("misc", "stopwatch", {}, "Time something on the Island", "", "Stopwatch", function()
		local began = os.clock()
		local card = liveCard("stopwatch", "Stopwatch", "timer")
		local on = true
		task.spawn(function()
			while on do
				if card then card:set({icon = "timer", title = "Stopwatch", sub = clock(os.clock() - began, true)}) end
				task.wait(0.1)
			end
		end)
		return function()
			on = false
			if card then card:close() end
			_nvL.notify("Stopwatch", clock(os.clock() - began, true), 8)
		end
	end)
	local function duration(s)
		s = tostring(s or ""):lower()
		local m, sec = s:match("^(%d+):(%d+)$")
		if m then return tonumber(m) * 60 + tonumber(sec) end
		local n, unit = s:match("^(%d+%.?%d*)([smh]?)$")
		n = tonumber(n)
		if not n then return nil end
		if unit == "s" then return n elseif unit == "h" then return n * 3600 end
		return n * 60
	end
	toggle("misc", "alarm", {"remind"}, "Count down on the Island and tell you when time is up. 5 is minutes, 30s is seconds", "<time> <label>", "Alarm", function(a)
		local secs = duration(a[2])
		if not secs or secs <= 0 then _nvL.notify("Alarm", "Give a time like 5, 30s or 1:30") return nil end
		local label = table.concat(a, " ", 3)
		label = label ~= "" and label or "Alarm"
		local ends = os.clock() + secs
		local card = liveCard("alarm", label, "clock")
		local on = true
		task.spawn(function()
			while on and os.clock() < ends do
				if card then card:set({icon = "clock", title = label, sub = clock(ends - os.clock())}) end
				task.wait(0.25)
			end
			if card then card:close() end
			if on then
				live.alarm = nil
				_nvL.notify(label, "Time is up", {force = true})
			end
		end)
		return function()
			on = false
			if card then card:close() end
		end
	end)
	add("misc", "coinflip", "Flip a coin", "", {"flip"}, function()
		_nvL.notify("Coin", math.random(2) == 1 and "Heads" or "Tails")
	end)
	add("misc", "dice", "Roll a dice", "<sides>", {"roll"}, function(a)
		local sides = math.clamp(math.floor(tonumber(a[2]) or 6), 2, 1000)
		_nvL.notify("Dice", "Rolled " .. math.random(sides) .. " of " .. sides)
	end)
	add("misc", "randomnumber", "Pick a random number between two numbers", "<min> <max>", {"rng"}, function(a)
		local lo, hi = tonumber(a[2]), tonumber(a[3])
		if lo and not hi then lo, hi = 1, lo end
		lo, hi = math.floor(lo or 1), math.floor(hi or 100)
		if lo > hi then lo, hi = hi, lo end
		_nvL.notify("Random", tostring(math.random(lo, hi)) .. ", from " .. lo .. " to " .. hi)
	end)

	local NOTES = "Novoline/notes.txt"
	local notesPanel
	add("misc", "notes", "Open a notepad that saves by itself", "", {"notepad"}, function()
		if notesPanel and notesPanel.Parent then notesPanel.Visible = true return end
		notesPanel = makeFloatingPanel(340, 380, 0.5, 0.45)
		notesPanel.Name = "NotesPanel"
		notesPanel.BackgroundTransparency = 0
		local bar = makePanelTitleBar(notesPanel, "Notes", function() notesPanel.Visible = false end)
		_cs.makePanelDraggable(notesPanel, bar)
		local top = tonumber(notesPanel:GetAttribute("UtilityTitleHeight")) or 34
		local box = createInstance("Frame", {
			Parent = notesPanel,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(16, top + 8),
			Size = UDim2.new(1, -32, 1, -(top + 48)),
			ZIndex = 157,
		})
		createInstance("UICorner", { Parent = box, CornerRadius = UDim.new(0, 14) })
		local saved = ""
		pcall(function() if isfile(NOTES) then saved = readfile(NOTES) end end)
		local input = createInstance("TextBox", {
			Parent = box,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(14, 12),
			Size = UDim2.new(1, -28, 1, -24),
			ClearTextOnFocus = false,
			MultiLine = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = C.TEXT,
			PlaceholderText = "Write anything here",
			PlaceholderColor3 = Color3.fromRGB(150, 150, 156),
			Text = saved,
			ZIndex = 160,
		})
		local status = createInstance("TextLabel", {
			Parent = notesPanel,
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 22, 1, -32),
			Size = UDim2.new(1, -44, 0, 20),
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(150, 150, 156),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "Saved in Novoline/notes.txt",
			ZIndex = 160,
		})
		local stamp = 0
		input:GetPropertyChangedSignal("Text"):Connect(function()
			stamp += 1
			local mine = stamp
			status.Text = "Saving"
			task.delay(0.8, function()
				if mine ~= stamp then return end
				pcall(function()
					if not isfolder("Novoline") then makefolder("Novoline") end
					writefile(NOTES, input.Text)
				end)
				status.Text = "Saved in Novoline/notes.txt"
			end)
		end)
		notesPanel.Visible = true
	end)

	local GAMES = "Novoline/games.json"
	local gamesPanel
	local function showGames()
		gamesPanel = gamesPanel or listPanel("Saved games", {w = 320, maxH = 440})
		local list = readJson(GAMES, {})
		local rows = {}
		for i, g in list do
			rows[#rows + 1] = {
				title = tostring(g.name),
				sub = "Saved " .. tostring(g.saved or ""),
				thumb = "rbxthumb://type=Asset&id=" .. tostring(g.place) .. "&w=150&h=150",
				buttons = {
					{label = "Join", icon = "play", run = function()
						_nvL.notify("Saved games", "Joining " .. tostring(g.name))
						pcall(function() teleportService:Teleport(tonumber(g.place), _nvL.lp) end)
					end},
					{label = "Remove", icon = "delete", run = function()
						local now = readJson(GAMES, {})
						table.remove(now, i)
						writeJson(GAMES, now)
						showGames()
					end},
				},
			}
		end
		gamesPanel.show(rows, "Save a game with favgame")
	end
	add("misc", "favgame", "Save this game to your list", "", {"bookmark"}, function()
		task.spawn(function()
			local name = "Place " .. game.PlaceId
			pcall(function() name = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name end)
			local list = readJson(GAMES, {})
			for _, g in list do
				if g.place == game.PlaceId then _nvL.notify("Saved games", name .. " is already saved") return end
			end
			table.insert(list, 1, {place = game.PlaceId, name = name, saved = os.date("%Y-%m-%d")})
			writeJson(GAMES, list)
			_nvL.notify("Saved games", name .. " saved")
		end)
	end)
	add("misc", "savedgames", "Open your saved games and join one", "", {"mygames"}, showGames)

	local HISTORY = "Novoline/history.json"
	local history = readJson(HISTORY, {})
	local quietNames = {cmdhistory = true, clearhistory = true}
	local function record(raw)
		raw = tostring(raw or ""):match("^%s*(.-)%s*$")
		local first = (raw:match("^(%S+)") or ""):lower()
		if raw == "" or quietNames[first] then return end
		if history[1] and history[1].c == raw then
			history[1].t = os.time()
		else
			table.insert(history, 1, {c = raw, t = os.time()})
			while #history > 50 do table.remove(history) end
		end
		writeJson(HISTORY, history)
	end
	local base = _nvL.execCmd
	if base then
		local wrapped = function(raw, ...)
			pcall(record, raw)
			return base(raw, ...)
		end
		_nvL.execCmd = wrapped
		if _G._nv_execCmd == base then _G._nv_execCmd = wrapped end
	end
	local function ago(t)
		local s = os.time() - (tonumber(t) or os.time())
		if s < 60 then return "just now" end
		if s < 3600 then return math.floor(s / 60) .. " min ago" end
		if s < 86400 then return math.floor(s / 3600) .. " h ago" end
		return math.floor(s / 86400) .. " days ago"
	end
	local historyPanel
	add("misc", "cmdhistory", "Open the commands you ran recently", "", {"history"}, function()
		historyPanel = historyPanel or listPanel("History", {w = 290, maxH = 420, style = "list"})
		local rows = {}
		for _, h in history do
			rows[#rows + 1] = {
				title = h.c,
				mono = true,
				right = ago(h.t),
				buttons = {{label = "Run again", icon = "play", run = function() _nvL.execCmd(h.c) end}},
			}
		end
		historyPanel.show(rows, "Commands you run show up here")
	end)
	add("misc", "clearhistory", "Forget your recent commands", "", {}, function()
		table.clear(history)
		writeJson(HISTORY, history)
		if historyPanel and historyPanel.open() then historyPanel.set({}, "Commands you run show up here") end
		_nvL.notify("History", "Cleared")
	end)
end
