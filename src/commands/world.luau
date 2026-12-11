return function(env)
local C = env.C
local _nvL = env._nvL
local cmdReg = env.cmdReg
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local mouse = env.mouse
local players = env.players
local reg = env.reg
local runService = env.runService
local screen = env.screen
local userInputService = env.userInputService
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
	local function myRoot()
		local char = _nvL.lp.Character
		return char and getRootPart(char)
	end
	local function place(cf)
		local root = myRoot()
		if not root then return false end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = cf
		return true
	end
	local function words(a)
		local q = table.concat(a, " ", 2):lower()
		return q ~= "" and q ~= "all" and q or nil
	end
	local function hits(inst, q)
		if not q then return true end
		if inst.Name:lower():find(q, 1, true) then return true end
		local parent = inst.Parent
		return parent ~= nil and parent ~= workspace and parent.Name:lower():find(q, 1, true) ~= nil
	end
	local function inCharacter(inst)
		local model = inst:FindFirstAncestorOfClass("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then return true end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local function partOf(inst)
		local p = inst.Parent
		if p and p:IsA("Attachment") then p = p.Parent end
		if p and p:IsA("Model") then p = p.PrimaryPart or p:FindFirstChildWhichIsA("BasePart") end
		return p and p:IsA("BasePart") and p or nil
	end
	local function gather(class, q)
		local out = {}
		for _, d in workspace:GetDescendants() do
			if d:IsA(class) and hits(d, q) then
				local part = partOf(d)
				if part then out[#out + 1] = {obj = d, part = part} end
			end
		end
		return out
	end
	local function nearest(list)
		local root = myRoot()
		if not root then return nil end
		local best, bestD = nil, math.huge
		for _, e in list do
			local d = (e.part.Position - root.Position).Magnitude
			if d < bestD then best, bestD = e, d end
		end
		return best
	end
	local function above(part)
		return CFrame.new(part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0))
	end
	local function need(fn, title)
		if typeof(fn) ~= "function" then _nvL.notify(title, "Your executor does not support this") return false end
		return true
	end

	local function touch(part, root)
		firetouchinterest(root, part, 0)
		firetouchinterest(root, part, 1)
	end
	add("exploit", "firetouchinterests", "Touch every touch part, or ones matching a name", "<name>", {"touchall", "fti"}, function(a)
		if not need(firetouchinterest, "Touch") then return false end
		local root = myRoot()
		if not root then return false end
		local list = gather("TouchTransmitter", words(a))
		if #list == 0 then _nvL.notify("Touch", "Nothing to touch") return false end
		task.spawn(function()
			for i, e in list do
				if e.part.Parent and root.Parent then pcall(touch, e.part, root) end
				if i % 40 == 0 then task.wait() end
			end
		end)
		_nvL.notify("Touch", "Touched " .. #list)
	end)
	local function goNear(title, class, a)
		local hit = nearest(gather(class, words(a)))
		if not hit then _nvL.notify(title, "None found") return false end
		place(above(hit.part))
		_nvL.notify(title, hit.part.Name)
	end
	add("exploit", "touchgoto", "Teleport to the nearest touch part", "<name>", {"gototouch"}, function(a)
		return goNear("Touch goto", "TouchTransmitter", a)
	end)
	add("exploit", "promptgoto", "Teleport to the nearest proximity prompt", "<name>", {"gotoprompt"}, function(a)
		return goNear("Prompt goto", "ProximityPrompt", a)
	end)
	add("exploit", "clickgoto", "Teleport to the nearest click detector", "<name>", {"gotoclick"}, function(a)
		return goNear("Click goto", "ClickDetector", a)
	end)

	local function autoFire(title, class, fire, a)
		if not need(fire, title) then return nil end
		local q = words(a)
		if not q and table.concat(a, " ", 2):lower() ~= "all" then
			_nvL.notify(title, "Give a name, or all")
			return nil
		end
		local list, acc, rescan = gather(class, q), 0, 0
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			rescan += dt
			if acc < 0.4 then return end
			acc = 0
			if rescan > 3 then rescan = 0 list = gather(class, q) end
			local root = myRoot()
			if not root then return end
			for _, e in list do
				if e.obj.Parent then pcall(fire, e, root) end
			end
		end)
		return function() conn:Disconnect() end
	end
	toggle("exploit", "autoprompt", {"autoproxi"}, "Keep firing proximity prompts matching a name", "<name|all>", "Auto prompt", function(a)
		return autoFire("Auto prompt", "ProximityPrompt", fireproximityprompt and function(e) fireproximityprompt(e.obj) end, a)
	end)
	toggle("exploit", "autofireclick", {"autocd"}, "Keep firing click detectors matching a name", "<name|all>", "Auto click detector", function(a)
		return autoFire("Auto click detector", "ClickDetector", fireclickdetector and function(e) fireclickdetector(e.obj) end, a)
	end)
	toggle("exploit", "autotouch", {"autoti"}, "Keep touching touch parts matching a name", "<name|all>", "Auto touch", function(a)
		return autoFire("Auto touch", "TouchTransmitter", firetouchinterest and function(e, root) touch(e.part, root) end, a)
	end)
	add("exploit", "noclickdetectorlimits", "Click any click detector from any distance", "", {"nocdlimits"}, function()
		local n = 0
		for _, d in workspace:GetDescendants() do
			if d:IsA("ClickDetector") then d.MaxActivationDistance = math.huge n += 1 end
		end
		_nvL.notify("Click detectors", n .. " unlocked")
	end)

	local function sweep(test)
		local n = 0
		for _, d in workspace:GetDescendants() do
			if d.Parent and test(d) and not inCharacter(d) then
				pcall(function() d:Destroy() end)
				n += 1
			end
		end
		return n
	end
	add("misc", "deletepart", "Delete parts with a name, on your screen", "<name>", {"delpart"}, function(a)
		local q = words(a)
		if not q then _nvL.notify("Delete", "Give a part name") return false end
		local n = sweep(function(d) return (d:IsA("BasePart") or d:IsA("Model")) and d.Name:lower() == q end)
		if n == 0 then n = sweep(function(d) return d:IsA("BasePart") and d.Name:lower():find(q, 1, true) ~= nil end) end
		_nvL.notify("Delete", n .. " removed")
	end)
	add("misc", "deleteclass", "Delete everything of one class, on your screen", "<class>", {"delclass"}, function(a)
		local class = a[2]
		if not class then _nvL.notify("Delete", "Give a class like Part or Decal") return false end
		local n = sweep(function(d) return d:IsA(class) end)
		_nvL.notify("Delete", n .. " " .. class .. " removed")
	end)
	toggle("misc", "autodelete", {"autodel"}, "Keep deleting parts with a name as they appear", "<name>", "Auto delete", function(a)
		local q = words(a)
		if not q then _nvL.notify("Auto delete", "Give a part name") return nil end
		local function test(d) return (d:IsA("BasePart") or d:IsA("Model")) and d.Name:lower() == q end
		sweep(test)
		local conn = workspace.DescendantAdded:Connect(function(d)
			task.defer(function()
				if d.Parent and test(d) and not inCharacter(d) then pcall(function() d:Destroy() end) end
			end)
		end)
		return function() conn:Disconnect() end
	end)
	local function invisible(d)
		return d:IsA("BasePart") and d.Transparency >= 1 and d.Name ~= "HumanoidRootPart" and not inCharacter(d)
	end
	add("misc", "deleteinvis", "Delete invisible walls and parts", "", {"delinvis"}, function()
		local n = sweep(function(d) return invisible(d) and d.CanCollide end)
		_nvL.notify("Invisible parts", n .. " removed")
	end)
	toggle("misc", "showinvis", {"invisparts"}, "Show invisible parts", "", "Invisible parts", function()
		local saved = {}
		for _, d in workspace:GetDescendants() do
			if invisible(d) then saved[d] = d.Transparency d.Transparency = 0.55 end
		end
		return function()
			for part, was in saved do
				if part.Parent then part.Transparency = was end
			end
		end
	end)
	local function goFind(title, a, class)
		local q = words(a)
		if not q then _nvL.notify(title, "Give a name") return false end
		local exact, loose
		for _, d in workspace:GetDescendants() do
			if d:IsA(class) and not inCharacter(d) then
				local n = d.Name:lower()
				if n == q then exact = d break end
				if not loose and n:find(q, 1, true) then loose = d end
			end
		end
		local found = exact or loose
		if not found then _nvL.notify(title, "Nothing called " .. q) return false end
		local cf = found:IsA("Model") and found:GetPivot() or found.CFrame
		place(CFrame.new(cf.Position + Vector3.new(0, 4, 0)))
		_nvL.notify(title, found.Name)
	end
	add("movement", "gotopart", "Teleport to a part by name", "<name>", {"topart"}, function(a)
		return goFind("Go to part", a, "BasePart")
	end)
	add("movement", "gotomodel", "Teleport to a model by name", "<name>", {"tomodel"}, function(a)
		return goFind("Go to model", a, "Model")
	end)

	local function owned(part)
		if typeof(isnetworkowner) == "function" then
			local ok, yes = pcall(isnetworkowner, part)
			return ok and yes
		end
		return true
	end
	local function loose(q)
		local out = {}
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and not d.Anchored and d.AssemblyRootPart == d and not d:IsGrounded()
				and (not q or d.Name:lower():find(q, 1, true)) and not inCharacter(d) and owned(d) then
				out[#out + 1] = d
			end
		end
		return out
	end
	local function noneYours(title)
		_nvL.notify(title, "No loose parts you control here")
		return false
	end
	add("misc", "bringparts", "Bring loose parts you control to you", "<name>", {"bringpart"}, function(a)
		local root = myRoot()
		if not root then return false end
		local list = loose(words(a))
		if #list == 0 then return noneYours("Bring parts") end
		for _, part in list do
			part.AssemblyLinearVelocity = Vector3.zero
			part.CFrame = root.CFrame * CFrame.new(math.random(-4, 4), 2, -6)
		end
		_nvL.notify("Bring parts", #list .. " brought")
	end)
	toggle("misc", "freezeparts", {"freezeloose"}, "Freeze loose parts you control in place", "", "Freeze parts", function()
		local list = loose()
		if #list == 0 then noneYours("Freeze parts") return nil end
		for _, part in list do part.Anchored = true end
		return function()
			for _, part in list do
				if part.Parent then part.Anchored = false end
			end
		end
	end)
	add("troll", "tpparts", "Throw loose parts you control at a player", "<p>", {"partsto"}, function(a)
		local target
		for _, p in findPlayers(a[2]) do
			if p ~= _nvL.lp then target = p break end
		end
		if not target then _nvL.notify("Parts", "Player not found") return false end
		local list = loose()
		if #list == 0 then return noneYours("Parts") end
		task.spawn(function()
			local began = os.clock()
			while os.clock() - began < 1.5 do
				local troot = target.Character and getRootPart(target.Character)
				if not troot then break end
				for _, part in list do
					if part.Parent then
						part.AssemblyLinearVelocity = Vector3.zero
						part.CFrame = troot.CFrame
					end
				end
				runService.Heartbeat:Wait()
			end
		end)
		_nvL.notify("Parts", #list .. " sent at " .. target.DisplayName)
	end)
	toggle("troll", "blackhole", {"bh"}, "Pull loose parts you control into a spinning ring above you", "", "Black hole", function()
		local list = loose()
		if #list == 0 then noneYours("Black hole") return nil end
		local rescan = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			rescan += dt
			if rescan > 2 then rescan = 0 list = loose() end
			local root = myRoot()
			if not root then return end
			local center = root.Position + Vector3.new(0, 10, 0)
			for _, part in list do
				if part.Parent then
					local off = part.Position - center
					local flat = Vector3.new(off.X, 0, off.Z)
					local spin = flat.Magnitude > 0.1 and Vector3.yAxis:Cross(flat).Unit * 45 or Vector3.xAxis * 45
					part.AssemblyLinearVelocity = -off * 4 + spin
				end
			end
		end)
		return function() conn:Disconnect() end
	end)
	add("misc", "removeterrain", "Clear the terrain on your screen", "", {"noterrain"}, function()
		workspace.Terrain:Clear()
		_nvL.notify("Terrain", "Cleared")
	end)
	add("misc", "removeads", "Remove in-game ad boards", "", {"noads"}, function()
		local n = 0
		for _, d in workspace:GetDescendants() do
			if d:IsA("AdGui") or d:IsA("AdPortal") then pcall(function() d:Destroy() end) n += 1 end
		end
		_nvL.notify("Ads", n .. " removed")
	end)

	local FONT = "rbxasset://fonts/families/Montserrat.json"
	local function tint()
		return typeof(_G._nv_themeColor) == "Color3" and _G._nv_themeColor or C.ACCENT
	end
	local function chip(parent, size)
		local f = createInstance("Frame", {
			Parent = parent,
			Name = "Pill",
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
		})
		createInstance("UICorner", { Parent = f, CornerRadius = UDim.new(1, 0) })
		createInstance("UIGradient", { Parent = f, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(8, 8, 9), Color3.fromRGB(26, 26, 28)) })
		createInstance("UIStroke", { Parent = f, Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.86 })
		createInstance("UIPadding", { Parent = f, PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 11) })
		createInstance("UIListLayout", {
			Parent = f,
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 7),
		})
		return f
	end
	local function text(parent, order, size, weight, color)
		return createInstance("TextLabel", {
			Parent = parent,
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size + 2),
			BackgroundTransparency = 1,
			FontFace = Font.new(FONT, weight),
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end

	local MAX_GLOW = 12
	local function tagger(match)
		local set, conns, count = {}, {}, 0
		local function drop(key)
			local e = set[key]
			if not e then return end
			set[key] = nil
			count -= 1
			pcall(function() e.bb:Destroy() end)
			if e.hl then pcall(function() e.hl:Destroy() end) end
		end
		local function track(d)
			if set[d] or count >= 300 then return end
			local spot, label = match(d)
			if not spot then return end
			local bb = createInstance("BillboardGui", {
				Name = "NV_Tag",
				AlwaysOnTop = true,
				LightInfluence = 0,
				Size = UDim2.fromOffset(240, 28),
				StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0),
				Adornee = spot,
				Parent = _nvL.coreGui,
			})
			local pill = chip(bb, 24)
			pill.AnchorPoint = Vector2.new(0.5, 0.5)
			pill.Position = UDim2.fromScale(0.5, 0.5)
			local dot = createInstance("Frame", { Parent = pill, LayoutOrder = 1, Size = UDim2.fromOffset(8, 8), BackgroundColor3 = tint(), BorderSizePixel = 0 })
			createInstance("UICorner", { Parent = dot, CornerRadius = UDim.new(1, 0) })
			local name = text(pill, 2, 12, Enum.FontWeight.Bold, Color3.fromRGB(242, 242, 244))
			name.Text = label
			local far = text(pill, 3, 11, Enum.FontWeight.Medium, Color3.fromRGB(154, 154, 162))
			count += 1
			set[d] = {bb = bb, spot = spot, dot = dot, far = far, scale = createInstance("UIScale", { Parent = pill })}
		end
		for _, d in workspace:GetDescendants() do pcall(track, d) end
		conns[1] = workspace.DescendantAdded:Connect(function(d) task.defer(function() pcall(track, d) end) end)
		conns[2] = workspace.DescendantRemoving:Connect(drop)
		local acc = 0
		conns[3] = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.3 then return end
			acc = 0
			local cam = workspace.CurrentCamera
			local from = cam and cam.CFrame.Position or Vector3.zero
			local col = tint()
			local order = {}
			for key, e in set do
				local spot, _, whole = match(key)
				if not e.spot.Parent then
					drop(key)
				elseif not spot then
					e.bb.Enabled = false
					if e.hl then e.hl.Enabled = false end
				else
					if spot ~= e.spot then e.spot = spot e.bb.Adornee = spot end
					local dist = math.floor((spot.Position - from).Magnitude + 0.5)
					e.bb.Enabled = true
					e.far.Text = dist .. " studs"
					e.dot.BackgroundColor3 = col
					e.scale.Scale = math.clamp(1 - (dist - 40) / 500, 0.6, 1)
					e.dist = dist
					e.whole = whole or spot
					order[#order + 1] = e
				end
			end
			table.sort(order, function(x, y) return x.dist < y.dist end)
			for i, e in order do
				if i <= MAX_GLOW then
					if not e.hl then
						e.hl = createInstance("Highlight", { Name = "NV_TagGlow", DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = _nvL.coreGui })
					end
					e.hl.Adornee = e.whole
					e.hl.FillColor = col
					e.hl.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.55)
					e.hl.FillTransparency = 0.7
					e.hl.OutlineTransparency = 0
					e.hl.Enabled = true
				elseif e.hl then
					e.hl:Destroy()
					e.hl = nil
				end
			end
		end)
		return function()
			for _, c in conns do c:Disconnect() end
			for key in set do drop(key) end
		end
	end

	local function npcOf(hum)
		local model = hum.Parent
		if not (model and model:IsA("Model")) or players:GetPlayerFromCharacter(model) or hum.Health <= 0 then return nil end
		local spot = hum.RootPart or model:FindFirstChild("Head") or model:FindFirstChildWhichIsA("BasePart")
		return spot, model
	end
	toggle("exploit", "npcesp", {"espnpc"}, "Show every NPC through walls", "", "NPC ESP", function()
		return tagger(function(d)
			if not d:IsA("Humanoid") then return nil end
			local spot, model = npcOf(d)
			if not spot then return nil end
			return spot, model.Name, model
		end)
	end)
	toggle("exploit", "itemesp", {"espitem", "toolesp"}, "Show dropped tools through walls", "", "Item ESP", function()
		return tagger(function(d)
			if not d:IsA("Tool") or not d:IsDescendantOf(workspace) or inCharacter(d) then return nil end
			local spot = d:FindFirstChild("Handle") or d:FindFirstChildWhichIsA("BasePart", true)
			if not (spot and spot:IsA("BasePart")) then return nil end
			return spot, d.Name, d
		end)
	end)
	toggle("exploit", "partesp", {"esppart"}, "Show parts with a name through walls", "<name>", "Part ESP", function(a)
		local q = words(a)
		if not q then _nvL.notify("Part ESP", "Give a part name") return nil end
		return tagger(function(d)
			if not (d:IsA("BasePart") and d.Name:lower():find(q, 1, true)) or inCharacter(d) then return nil end
			return d, d.Name
		end)
	end)

	add("exploit", "chams", "Turn on chams from the ESP panel", "", {}, function()
		if not _G._visSetMode then _nvL.notify("Chams", "ESP is still loading") return false end
		_G._visSetMode("chams")
		if _G._nvEspPanelSync then pcall(_G._nvEspPanelSync, "chams") end
		_nvL.notify("Chams", "Enabled")
	end)
	add("exploit", "unchams", "Turn off chams", "", {}, function()
		if _G._visGetMode and _G._visGetMode() == "chams" then _G._visSetMode("off") end
		if _G._nvEspPanelSync then pcall(_G._nvEspPanelSync, "off") end
		_nvL.notify("Chams", "Disabled")
	end)
	local function boxes(on)
		if not _G._visSetHitboxes then _nvL.notify("Hitboxes", "ESP is still loading") return false end
		_G._visSetHitboxes(on)
		pcall(function() settings():GetService("RenderSettings").ShowBoundingBoxes = on end)
		_nvL.notify("Hitboxes", on and "Enabled" or "Disabled")
	end
	add("exploit", "showhitboxes", "Turn on hitboxes from the ESP panel", "", {"hitboxes"}, function() return boxes(true) end)
	add("exploit", "unshowhitboxes", "Turn off hitboxes", "", {"unhitboxes"}, function() return boxes(false) end)

	toggle("misc", "hovername", {"hovertag"}, "Show who a player is when your mouse is on them", "", "Hover name", function()
		local host = screen and screen.Parent
		if not host then return nil end
		local layer = createInstance("ScreenGui", {
			Name = "NV_Hover",
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 5,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = host,
		})
		local pill = chip(layer, 34)
		pill.Visible = false
		local face = createInstance("ImageLabel", { Parent = pill, LayoutOrder = 1, Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(40, 40, 44), BorderSizePixel = 0 })
		createInstance("UICorner", { Parent = face, CornerRadius = UDim.new(1, 0) })
		local ring = createInstance("UIStroke", { Parent = face, Color = tint(), Thickness = 1.25 })
		local name = text(pill, 2, 13, Enum.FontWeight.Bold, Color3.fromRGB(242, 242, 244))
		local user = text(pill, 3, 11, Enum.FontWeight.Medium, Color3.fromRGB(154, 154, 162))
		local shown
		local conn = runService.RenderStepped:Connect(function()
			local hit = mouse.Target
			local model = hit and hit:FindFirstAncestorOfClass("Model")
			local p = model and players:GetPlayerFromCharacter(model)
			if not p and model then
				local outer = model:FindFirstAncestorOfClass("Model")
				p = outer and players:GetPlayerFromCharacter(outer)
			end
			if not p or p == _nvL.lp then pill.Visible = false shown = nil return end
			if shown ~= p then
				shown = p
				name.Text = p.DisplayName
				user.Text = "@" .. p.Name
				face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48"
				ring.Color = tint()
			end
			local at = userInputService:GetMouseLocation()
			pill.Position = UDim2.fromOffset(at.X + 16, at.Y + 10)
			pill.Visible = true
		end)
		return function()
			conn:Disconnect()
			layer:Destroy()
		end
	end)

	local function npcs()
		local out = {}
		for _, d in workspace:GetDescendants() do
			if d:IsA("Humanoid") then
				local spot, model = npcOf(d)
				local root = spot and (d.RootPart or spot)
				if root then out[#out + 1] = {hum = d, model = model, root = root, mine = owned(root)} end
			end
		end
		return out
	end
	local function onNpcs(title, fn)
		local all = npcs()
		if #all == 0 then _nvL.notify(title, "No NPCs here") return false end
		local n = 0
		for _, e in all do
			if e.mine then
				pcall(fn, e)
				n += 1
			end
		end
		if n == 0 then _nvL.notify(title, "The server controls all " .. #all .. " NPCs here") return false end
		_nvL.notify(title, n .. " of " .. #all .. " NPCs")
	end
	add("troll", "bringnpcs", "Bring NPCs you control to you", "", {"bringnpc"}, function()
		local root = myRoot()
		if not root then return false end
		return onNpcs("Bring NPCs", function(e)
			e.root.AssemblyLinearVelocity = Vector3.zero
			e.root.CFrame = root.CFrame * CFrame.new(math.random(-5, 5), 0, -6)
		end)
	end)
	add("troll", "killnpcs", "Kill NPCs you control", "", {"killnpc"}, function()
		local deep = workspace.FallenPartsDestroyHeight - 100
		return onNpcs("Kill NPCs", function(e)
			e.hum.Health = 0
			e.hum:ChangeState(Enum.HumanoidStateType.Dead)
			e.root.CFrame = CFrame.new(e.root.Position.X, deep, e.root.Position.Z)
		end)
	end)
	add("troll", "flingnpcs", "Fling NPCs you control", "", {"flingnpc"}, function()
		return onNpcs("Fling NPCs", function(e)
			e.root.AssemblyLinearVelocity = Vector3.new(math.random(-1, 1) * 400, 900, math.random(-1, 1) * 400)
			e.root.AssemblyAngularVelocity = Vector3.new(0, 500, 0)
		end)
	end)
	add("troll", "sitnpcs", "Make NPCs you control sit", "", {"sitnpc"}, function()
		return onNpcs("Sit NPCs", function(e) e.hum.Sit = true end)
	end)
	toggle("troll", "npcfollow", {"followme"}, "Make NPCs you control walk after you", "", "NPC follow", function()
		local all = npcs()
		local any = false
		for _, e in all do if e.mine then any = true break end end
		if not any then _nvL.notify("NPC follow", #all == 0 and "No NPCs here" or "The server controls every NPC here") return nil end
		local acc, rescan = 0, 0
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			rescan += dt
			if acc < 0.4 then return end
			acc = 0
			if rescan > 4 then rescan = 0 all = npcs() end
			local root = myRoot()
			if not root then return end
			for _, e in all do
				if e.mine and e.hum.Parent then e.hum:MoveTo(root.Position) end
			end
		end)
		return function() conn:Disconnect() end
	end)
end
