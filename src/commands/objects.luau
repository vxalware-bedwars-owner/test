return function(env)
local _nvL = env._nvL
local _request = env._request
local cmdReg = env.cmdReg
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local listPanel = env.listPanel
local players = env.players
local reg = env.reg
local runService = env.runService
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
	local function me()
		local char = _nvL.lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return char, hum, char and getRootPart(char)
	end
	local function place(cf)
		local _, _, root = me()
		if not root then return false end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = cf
		return true
	end
	local function copy(title, value)
		local cb = setclipboard or toclipboard
		if not cb then _nvL.notify(title, "Clipboard not supported on this executor") return false end
		pcall(cb, tostring(value))
		_nvL.notify(title, "Copied")
	end
	local function other(q, title)
		for _, p in findPlayers(q) do
			if p ~= _nvL.lp then return p end
		end
		_nvL.notify(title, "Player not found")
		return nil
	end
	local function inCharacter(inst)
		local model = inst:FindFirstAncestorOfClass("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then return true end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local function words(a, from)
		local q = table.concat(a, " ", from or 2):lower()
		return q ~= "" and q or nil
	end
	local function matching(q, limit)
		local exact, loose = {}, {}
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and not inCharacter(d) then
				local n = d.Name:lower()
				if n == q then exact[#exact + 1] = d elseif n:find(q, 1, true) then loose[#loose + 1] = d end
			end
			if #exact >= (limit or 300) then break end
		end
		local list = #exact > 0 and exact or loose
		while #list > (limit or 300) do table.remove(list) end
		return list
	end
	local function above(part)
		return CFrame.new(part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0))
	end

	local cursor = {}
	add("movement", "gotopartnext", "Teleport to the next part with a name, one each time you run it", "<name>", {"nextpart"}, function(a)
		local q = words(a)
		if not q then _nvL.notify("Next part", "Give a part name") return false end
		local list = matching(q)
		if #list == 0 then _nvL.notify("Next part", "Nothing called " .. q) return false end
		cursor[q] = (cursor[q] or 0) % #list + 1
		place(above(list[cursor[q]]))
		_nvL.notify("Next part", cursor[q] .. " of " .. #list)
	end)
	local sizes = {}
	add("misc", "partsize", "Scale parts with a name, 1 puts them back, only you see it", "<name> <scale>", {"scalepart"}, function(a)
		local scale = tonumber(a[#a])
		local q = scale and words({table.unpack(a, 1, #a - 1)}) or nil
		if not (q and scale) then _nvL.notify("Part size", "Use partsize <name> <scale>") return false end
		scale = math.clamp(scale, 0.05, 50)
		local list = matching(q)
		for _, p in list do
			if not sizes[p] then sizes[p] = p.Size end
			p.Size = sizes[p] * scale
			if scale == 1 then sizes[p] = nil end
		end
		_nvL.notify("Part size", #list .. " parts at x" .. scale)
	end)
	local function owned(part)
		if typeof(isnetworkowner) == "function" then
			local ok, yes = pcall(isnetworkowner, part)
			return ok and yes
		end
		return not part.Anchored
	end
	add("misc", "bringmodel", "Bring a model you control to you", "<name>", {"bringmdl"}, function(a)
		local q = words(a)
		local _, _, root = me()
		if not (q and root) then _nvL.notify("Bring model", "Give a model name") return false end
		local found
		for _, d in workspace:GetDescendants() do
			if d:IsA("Model") and not inCharacter(d) and d.Name:lower():find(q, 1, true) then found = d break end
		end
		if not found then _nvL.notify("Bring model", "Nothing called " .. q) return false end
		local base = found.PrimaryPart or found:FindFirstChildWhichIsA("BasePart", true)
		if not (base and owned(base)) then _nvL.notify("Bring model", "The server controls " .. found.Name) return false end
		found:PivotTo(root.CFrame * CFrame.new(0, 0, -8))
		_nvL.notify("Bring model", found.Name)
	end)
	toggle("movement", "gotofolder", {"tourfolder"}, "Visit every part in a folder or model, one after another", "<name> <secs>", "Folder tour", function(a)
		local secs = tonumber(a[#a]) and #a > 2 and math.clamp(tonumber(a[#a]), 0.1, 10) or 0.6
		local q = words(tonumber(a[#a]) and #a > 2 and {table.unpack(a, 1, #a - 1)} or a)
		if not q then _nvL.notify("Folder tour", "Give a folder or model name") return nil end
		local box
		for _, d in workspace:GetDescendants() do
			if (d:IsA("Folder") or d:IsA("Model")) and not inCharacter(d) and d.Name:lower() == q then box = d break end
		end
		if not box then _nvL.notify("Folder tour", "Nothing called " .. q) return nil end
		local list = {}
		for _, d in box:GetDescendants() do
			if d:IsA("BasePart") then list[#list + 1] = d end
			if #list >= 200 then break end
		end
		if #list == 0 then _nvL.notify("Folder tour", box.Name .. " has no parts") return nil end
		local on = true
		task.spawn(function()
			for i, p in list do
				if not on then break end
				if p.Parent then place(above(p)) _nvL.notify("Folder tour", i .. " of " .. #list, 1) end
				task.wait(secs)
			end
			if on and live.gotofolder then live.gotofolder = nil end
		end)
		return function() on = false end
	end)
	add("misc", "viewpartfind", "Point your camera at the nearest part with a name in it", "<name>", {"viewfind"}, function(a)
		local q = words(a)
		local _, _, root = me()
		if not (q and root) then _nvL.notify("View part", "Give a part name") return false end
		local best, bestD
		for _, p in matching(q) do
			local d = (p.Position - root.Position).Magnitude
			if not bestD or d < bestD then best, bestD = p, d end
		end
		if not best then _nvL.notify("View part", "Nothing called " .. q) return false end
		workspace.CurrentCamera.CameraSubject = best
		_nvL.notify("View part", best.Name .. ", unviewpart to go back")
	end)
	toggle("misc", "spinpart", {"rotatepart"}, "Spin parts with a name, only you see it", "<name>", "Spin part", function(a)
		local q = words(a)
		if not q then _nvL.notify("Spin part", "Give a part name") return nil end
		local list = matching(q, 100)
		if #list == 0 then _nvL.notify("Spin part", "Nothing called " .. q) return nil end
		local start, anchored = {}, {}
		for _, p in list do start[p] = p.CFrame anchored[p] = p.Anchored p.Anchored = true end
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			for p, cf in start do
				if p.Parent then p.CFrame = cf * CFrame.Angles(0, t * 2, 0) end
			end
		end)
		return function()
			conn:Disconnect()
			for p, cf in start do
				if p.Parent then p.CFrame = cf p.Anchored = anchored[p] end
			end
		end
	end)
	local saved = {Material = {}, Color = {}, ghost = {}}
	local function restyle(title, prop, a, parse)
		local value = a[#a]
		local q = words({table.unpack(a, 1, #a - 1)})
		if not (q and value) then _nvL.notify(title, "Use " .. a[1] .. " <name> <" .. prop:lower() .. ">") return false end
		local list = matching(q)
		if #list == 0 then _nvL.notify(title, "Nothing called " .. q) return false end
		local store = saved[prop]
		if value:lower() == "reset" then
			for _, p in list do
				if store[p] ~= nil then p[prop] = store[p] store[p] = nil end
			end
			_nvL.notify(title, "Reset " .. #list)
			return
		end
		local v = parse(value)
		if v == nil then _nvL.notify(title, "Unknown " .. prop:lower() .. " " .. value) return false end
		for _, p in list do
			if store[p] == nil then store[p] = p[prop] end
			p[prop] = v
		end
		_nvL.notify(title, #list .. " parts changed")
	end
	add("misc", "materialswap", "Change the material of parts with a name, reset puts it back", "<name> <material>", {}, function(a)
		return restyle("Material", "Material", a, function(s)
			for _, m in Enum.Material:GetEnumItems() do
				if m.Name:lower() == s:lower() then return m end
			end
			return nil
		end)
	end)
	add("misc", "colorpart", "Recolour parts with a name, reset puts it back", "<name> <colour>", {"paintpart"}, function(a)
		return restyle("Colour", "Color", a, function(s) return _G._nv_colour and _G._nv_colour(s) end)
	end)
	toggle("misc", "ghostpart", {"walkthrough"}, "Make parts with a name see-through and walk-through, only for you", "<name>", "Ghost part", function(a)
		local q = words(a)
		if not q then _nvL.notify("Ghost part", "Give a part name") return nil end
		local list = matching(q)
		if #list == 0 then _nvL.notify("Ghost part", "Nothing called " .. q) return nil end
		local was = {}
		for _, p in list do
			was[p] = {p.Transparency, p.CanCollide}
			p.Transparency = math.max(p.Transparency, 0.7)
			p.CanCollide = false
		end
		return function()
			for p, v in was do
				if p.Parent then p.Transparency, p.CanCollide = v[1], v[2] end
			end
		end
	end)
	add("misc", "countparts", "Count the parts with a name", "<name>", {"partcount"}, function(a)
		local q = words(a)
		if not q then _nvL.notify("Count", "Give a part name") return false end
		_nvL.notify("Count", #matching(q, 100000) .. " parts called " .. q)
	end)

	local OUTFITS = "Novoline/outfits.json"
	local function readOutfits()
		local ok, data = pcall(function() return isfile(OUTFITS) and http:JSONDecode(readfile(OUTFITS)) end)
		return ok and type(data) == "table" and data or {}
	end
	local function writeOutfits(data)
		pcall(function()
			if not isfolder("Novoline") then makefolder("Novoline") end
			writefile(OUTFITS, http:JSONEncode(data))
		end)
	end
	local function idsOf(desc)
		local ids = {}
		for _, acc in desc:GetAccessories(true) do
			if acc.AssetId and acc.AssetId > 0 then ids[#ids + 1] = acc.AssetId end
		end
		return ids
	end
	local function storeOutfit(name, ids)
		local data = readOutfits()
		data[name] = ids
		writeOutfits(data)
		_nvL.notify("Outfit", name .. " saved, " .. #ids .. " items")
	end
	add("character", "saveoutfit", "Save the accessories you are wearing as an outfit", "<name>", {}, function(a)
		local name = words(a)
		local _, hum = me()
		if not (name and hum) then _nvL.notify("Outfit", "Give the outfit a name") return false end
		local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
		if not ok then _nvL.notify("Outfit", "Could not read your outfit") return false end
		storeOutfit(name, idsOf(desc))
	end)
	add("character", "copyoutfit", "Save another player's accessories as an outfit", "<p>", {}, function(a)
		local p = other(a[2], "Outfit")
		if not p then return false end
		task.spawn(function()
			local ok, desc = pcall(function() return players:GetHumanoidDescriptionFromUserId(p.UserId) end)
			if not ok then _nvL.notify("Outfit", "Could not read " .. p.DisplayName .. "'s outfit") return end
			storeOutfit(p.Name:lower(), idsOf(desc))
		end)
	end)
	local function wearCmd()
		for _, c in cmdReg do
			if c.name == "wear" then return c end
		end
		return nil
	end
	local function wearAll(name)
		local ids = readOutfits()[name]
		local wear = wearCmd()
		if not ids then _nvL.notify("Outfit", "No outfit called " .. name) return false end
		if not wear then _nvL.notify("Outfit", "Wear is not loaded") return false end
		task.spawn(function()
			local real = _nvL.notify
			_nvL.notify = function() end
			for _, id in ids do pcall(wear.exec, {"wear", tostring(id)}) end
			_nvL.notify = real
			_nvL.notify("Outfit", "Wearing " .. name .. ", only you see it")
		end)
	end
	add("character", "loadoutfit", "Wear an outfit you saved, only you see it", "<name>", {"wearoutfit"}, function(a)
		local name = words(a)
		if not name then _nvL.notify("Outfit", "Give the outfit name") return false end
		return wearAll(name)
	end)
	local outfitPanel
	local function showOutfits()
		outfitPanel = outfitPanel or listPanel("Outfits", {w = 300, maxH = 400, style = "inline"})
		local rows = {}
		local data = readOutfits()
		local names = {}
		for n in data do names[#names + 1] = n end
		table.sort(names)
		for _, n in names do
			rows[#rows + 1] = {
				title = n,
				sub = #data[n] .. " items",
				buttons = {
					{label = "Wear", icon = "hanger", run = function() wearAll(n) end},
					{label = "Delete", icon = "delete", run = function()
						local d = readOutfits()
						d[n] = nil
						writeOutfits(d)
						showOutfits()
					end},
				},
			}
		end
		outfitPanel.show(rows, "Save one with saveoutfit <name>")
	end
	add("character", "outfits", "Open your saved outfits", "", {"myoutfits"}, showOutfits)

	toggle("misc", "toolspin", {"spintool"}, "Spin the tool in your hand", "<speed>", "Tool spin", function(a)
		local speed = math.clamp(tonumber(a[2]) or 8, 1, 60)
		local grips = {}
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			local char = _nvL.lp.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if not tool then return end
			if not grips[tool] then grips[tool] = tool.Grip end
			tool.Grip = grips[tool] * CFrame.Angles(0, t * speed, 0)
		end)
		return function()
			conn:Disconnect()
			for tool, g in grips do
				if tool.Parent then tool.Grip = g end
			end
		end
	end)
	toggle("misc", "autoequip", {"keeptool"}, "Keep a tool in your hand, equip it again if it drops", "<name>", "Auto equip", function(a)
		local q = words(a)
		if not q then _nvL.notify("Auto equip", "Give a tool name") return nil end
		local acc = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.4 then return end
			acc = 0
			local char, hum = me()
			local pack = _nvL.lp:FindFirstChildOfClass("Backpack")
			if not (char and hum and pack) or hum.Health <= 0 then return end
			local held = char:FindFirstChildOfClass("Tool")
			if held and held.Name:lower():find(q, 1, true) then return end
			for _, t in pack:GetChildren() do
				if t:IsA("Tool") and t.Name:lower():find(q, 1, true) then hum:EquipTool(t) break end
			end
		end)
		return function() conn:Disconnect() end
	end)
	add("misc", "toollist", "List the tools you have", "", {"mytools"}, function()
		local names = {}
		local char = _nvL.lp.Character
		local held = char and char:FindFirstChildOfClass("Tool")
		if held then names[#names + 1] = held.Name .. " (held)" end
		local pack = _nvL.lp:FindFirstChildOfClass("Backpack")
		for _, t in pack and pack:GetChildren() or {} do
			if t:IsA("Tool") then names[#names + 1] = t.Name end
		end
		_nvL.notify("Tools", #names == 0 and "You have no tools" or table.concat(names, ", "), 6)
	end)

	add("misc", "copyavatarlink", "Copy a link to a player's profile", "<p>", {"profilelink"}, function(a)
		local p = findPlayers(a[2] or "me")[1]
		if not p then _nvL.notify("Profile", "Player not found") return false end
		return copy("Profile", "https://www.roblox.com/users/" .. p.UserId .. "/profile")
	end)
	local function fetch(url)
		local req = _request or request or http_request
		if not req then return nil end
		local ok, res = pcall(req, {Url = url, Method = "GET"})
		return ok and type(res) == "table" and res.Body or nil
	end
	add("misc", "lookup", "Look up any Roblox user by username", "<username>", {"finduser"}, function(a)
		local name = a[2]
		if not name then _nvL.notify("Lookup", "Give a username") return false end
		task.spawn(function()
			local ok, id = pcall(function() return players:GetUserIdFromNameAsync(name) end)
			if not ok or not id then _nvL.notify("Lookup", "No user called " .. name) return end
			local real = name
			pcall(function() real = players:GetNameFromUserIdAsync(id) end)
			local joined = ""
			local body = fetch("https://users.roblox.com/v1/users/" .. id)
			local okJ, info = pcall(function() return http:JSONDecode(body) end)
			if okJ and type(info) == "table" and type(info.created) == "string" then joined = ", joined " .. info.created:sub(1, 10) end
			pcall(function() (setclipboard or toclipboard)(tostring(id)) end)
			_nvL.notify("@" .. real, "Id " .. id .. joined .. ", id copied", 8)
		end)
	end)
	add("misc", "playercount", "Show how many people are in the server", "", {}, function()
		_nvL.notify("Players", #players:GetPlayers() .. " of " .. players.MaxPlayers)
	end)
	add("misc", "findplayer", "Say where a player is from you", "<p>", {"whereis"}, function(a)
		local p = other(a[2], "Find")
		local _, _, root = me()
		local troot = p and p.Character and getRootPart(p.Character)
		if not (p and root) then return false end
		if not troot then _nvL.notify("Find", p.DisplayName .. " has no character") return false end
		local gap = troot.Position - root.Position
		local cam = workspace.CurrentCamera.CFrame
		local flat = Vector3.new(gap.X, 0, gap.Z)
		local look = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z)
		local way = "right here"
		if flat.Magnitude > 3 and look.Magnitude > 0 then
			local d = flat.Unit:Dot(look.Unit)
			local side = flat.Unit:Dot(Vector3.new(cam.RightVector.X, 0, cam.RightVector.Z).Unit)
			way = d > 0.7 and "ahead" or d < -0.7 and "behind you" or side > 0 and "to your right" or "to your left"
		end
		local height = math.abs(gap.Y) > 8 and (gap.Y > 0 and ", above you" or ", below you") or ""
		_nvL.notify(p.DisplayName, math.floor(gap.Magnitude) .. " studs " .. way .. height, 6)
	end)
	add("misc", "whois", "Show who a player is", "<p>", {"playerinfo"}, function(a)
		local p = findPlayers(a[2] or "me")[1]
		if not p then _nvL.notify("Who is", "Player not found") return false end
		local bits = {"@" .. p.Name, "id " .. p.UserId, p.AccountAge .. " days old"}
		if p.Team then bits[#bits + 1] = "team " .. p.Team.Name end
		if p.MembershipType == Enum.MembershipType.Premium then bits[#bits + 1] = "Premium" end
		_nvL.notify(p.DisplayName, table.concat(bits, ", "), 8)
	end)
	add("misc", "premiumcheck", "List who has Roblox Premium", "", {"premiums"}, function()
		local list = {}
		for _, p in players:GetPlayers() do
			if p.MembershipType == Enum.MembershipType.Premium then list[#list + 1] = p.DisplayName end
		end
		_nvL.notify("Premium", #list == 0 and "Nobody here has Premium" or (#list .. ": " .. table.concat(list, ", ")), 8)
	end)
	local teamPanel
	add("misc", "teamlist", "Open the teams and who is on them", "", {"teams"}, function()
		local teams = game:GetService("Teams"):GetTeams()
		if #teams == 0 then _nvL.notify("Teams", "This game has no teams") return false end
		teamPanel = teamPanel or listPanel("Teams", {w = 340, maxH = 480})
		local rows = {}
		for _, t in teams do
			local ids = {}
			for _, p in t:GetPlayers() do ids[#ids + 1] = p.UserId end
			rows[#rows + 1] = {
				title = t.Name,
				badge = #ids == 1 and "1 player" or (#ids .. " players"),
				sub = #ids == 0 and "Nobody on this team" or nil,
				flag = t.TeamColor.Color,
				faces = ids,
			}
		end
		teamPanel.show(rows)
	end)
	local function byDistance(far)
		local _, _, root = me()
		if not root then return false end
		local best, bestD
		for _, p in players:GetPlayers() do
			local r = p ~= _nvL.lp and p.Character and getRootPart(p.Character)
			if r then
				local d = (r.Position - root.Position).Magnitude
				if not bestD or (far and d > bestD) or (not far and d < bestD) then best, bestD = p, d end
			end
		end
		if not best then _nvL.notify(far and "Farthest" or "Nearest", "Nobody to go to") return false end
		place(getRootPart(best.Character).CFrame * CFrame.new(0, 0, 3))
		_nvL.notify(far and "Farthest" or "Nearest", best.DisplayName .. ", " .. math.floor(bestD) .. " studs")
	end
	add("movement", "nearest", "Teleport to the closest player", "", {"closest"}, function() return byDistance(false) end)
	add("movement", "farthest", "Teleport to the farthest player", "", {"furthest"}, function() return byDistance(true) end)
end
