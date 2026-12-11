return function(env)
local C = env.C
local _cs = env._cs
local _nvClear = env._nvClear
local _nvL = env._nvL
local _nvN = env._nvN
local _nv_env = env._nv_env
local _request = env._request
local _safeHttpGet = env._safeHttpGet
local _safeLoadstring = env._safeLoadstring
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local hiddenMap = env.hiddenMap
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local players = env.players
local reg = env.reg
local runService = env.runService
local screen = env.screen
local teleportService = env.teleportService
local tween = env.tween
	do
	local function collectPlayers(a)
		local seen, out = {}, {}
		for i = 2, #a do
			for _, p in findPlayers(a[i]) do
				if not seen[p] then
					seen[p] = true
					out[#out + 1] = p
				end
			end
		end
		return out
	end

	reg("hide",        "Make player invisible",     "<p>", {"invis"}, function(a)
		local targets = collectPlayers(a)
		if #targets == 0 then _nvL.notify("Hide", "Player not found"); return end
		local names = {}
		for _, p in targets do
			if p ~= _nvL.lp and not hiddenMap[p.UserId] then
				local entry = { savedVols = {}, parts = {} }
				hiddenMap[p.UserId] = entry
				pcall(function() game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, true) end)
				local function applyOne(v)
					if v:IsA("BasePart") then
						entry.parts[v] = true
						v.LocalTransparencyModifier = 1
					elseif v:IsA("Sound") then
						if entry.savedVols[v] == nil then entry.savedVols[v] = v.Volume end
						v.Volume = 0
					elseif v:IsA("BillboardGui") or v:IsA("SurfaceGui") then
						v.Enabled = false
					end
				end
				local function rebuild()
					table.clear(entry.parts)
					local char = p.Character
					if not char then return end
					pcall(function()
						for _, v in char:GetDescendants() do applyOne(v) end
						local hum = char:FindFirstChildOfClass("Humanoid")
						if hum then
							hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
							hum.NameDisplayDistance = 0
							hum.HealthDisplayDistance = 0
						end
					end)
					if entry.addConn then entry.addConn:Disconnect() end
					if char then
						entry.addConn = char.DescendantAdded:Connect(function(v) pcall(applyOne, v) end)
					end
				end
				rebuild()
				entry.hbConn = runService.Heartbeat:Connect(function()
					if not hiddenMap[p.UserId] then return end
					for part in entry.parts do
						if part.Parent == nil then
							entry.parts[part] = nil
						elseif part.LocalTransparencyModifier ~= 1 then
							part.LocalTransparencyModifier = 1
						end
					end
				end)
				entry.charConn = p.CharacterAdded:Connect(function()
					entry.savedVols = {}
					pcall(function() game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, true) end)
					task.defer(rebuild)
				end)
				entry.leaveConn = players.PlayerRemoving:Connect(function(leaving)
					if leaving ~= p then return end
					local e = hiddenMap[p.UserId]
					if e then
						pcall(function() e.hbConn:Disconnect() end)
						pcall(function() e.charConn:Disconnect() end)
						pcall(function() e.leaveConn:Disconnect() end)
						pcall(function() if e.addConn then e.addConn:Disconnect() end end)
					end
					hiddenMap[p.UserId] = nil
				end)
				names[#names + 1] = p.Name
			end
		end
		if #names == 0 then _nvL.notify("Hide", "Player not found"); return end
		_nvL.notify("Hide", #names == 1 and ("Hidden " .. names[1]) or ("Hidden " .. #names .. " players"))
	end)
	reg("unhide",      "Restore player visibility", "<p>", {"uninvis"}, function(a)
		local targets = collectPlayers(a)
		if #targets == 0 then _nvL.notify("Hide", "Player not found"); return end
		local names = {}
		for _, p in targets do
			local entry = hiddenMap[p.UserId]
			if entry then
				pcall(function() entry.hbConn:Disconnect() end)
				pcall(function() entry.charConn:Disconnect() end)
				pcall(function() entry.leaveConn:Disconnect() end)
				pcall(function() if entry.addConn then entry.addConn:Disconnect() end end)
				hiddenMap[p.UserId] = nil
				pcall(function() game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, false) end)
				if p.Character then
					pcall(function()
						for _, v in p.Character:GetDescendants() do
							if v:IsA("BasePart") then
								v.LocalTransparencyModifier = 0
							elseif v:IsA("Sound") then
								if entry.savedVols[v] ~= nil then v.Volume = entry.savedVols[v] end
							elseif v:IsA("BillboardGui") or v:IsA("SurfaceGui") then
								v.Enabled = true
							end
						end
						local hum = p.Character:FindFirstChildOfClass("Humanoid")
						if hum then
							hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
							hum.NameDisplayDistance = 100
							hum.HealthDisplayDistance = 100
						end
					end)
				end
				names[#names + 1] = p.Name
			end
		end
		if #names == 0 then _nvL.notify("Hide", "Player not found"); return end
		_nvL.notify("Hide", #names == 1 and ("Unhidden " .. names[1]) or ("Unhidden " .. #names .. " players"))
	end)

	local function mutePlayers(targets, paused)
		local names = {}
		for _, p in targets do
			if p ~= _nvL.lp then
				local ok = pcall(function()
					game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, paused)
				end)
				if ok then names[#names + 1] = p.Name end
			end
		end
		return names
	end

	reg("mute", "Mute player voice chat", "<p>", {"mutevc", "mvc"}, function(a)
		local targets = collectPlayers(a)
		if #targets == 0 then _nvL.notify("Mute", "Player not found"); return end
		local names = mutePlayers(targets, true)
		if #names == 0 then _nvL.notify("Mute", "Player not found"); return end
		_nvL.notify("Mute", #names == 1 and ("Muted " .. names[1]) or ("Muted " .. #names .. " players"))
	end)
	reg("unmute", "Unmute player voice chat", "<p>", {"unmutevc", "umvc"}, function(a)
		local targets = collectPlayers(a)
		if #targets == 0 then _nvL.notify("Mute", "Player not found"); return end
		local names = mutePlayers(targets, false)
		if #names == 0 then _nvL.notify("Mute", "Player not found"); return end
		_nvL.notify("Mute", #names == 1 and ("Unmuted " .. names[1]) or ("Unmuted " .. #names .. " players"))
	end)

	reg("copyuser",    "Copy player username",      "<p>", {"cu"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		pcall(function()
			local cb = setclipboard or toclipboard
			if cb then cb(targets[1].Name) end
		end)
	end)

	reg("fcgoto",      "Move freecam to player",    "<p>", {"fctp"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local root = getRootPart(targets[1].Character)
		if root then _nvL.StartFreecam(root.CFrame) end
	end)

	reg("rejoin",      "Rejoin this server",        "", {"rj"},   function()
		pcall(function()
			if #players:GetPlayers() <= 1 then
				_nvL.lp:Kick("\nRejoining...") ; task.wait() ; teleportService:Teleport(game.PlaceId, _nvL.lp)
			else
				teleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, _nvL.lp)
			end
		end)
	end)
	reg("serverhop",   "Hop to a random server",    "", {"shop", "sh"},   function()
		if type(_G._shHop) == "function" then
			_G._shHop("random")
			return
		end
		task.spawn(function()
			pcall(function()
				local url = "https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true"
				local req = _request or request or http_request or (syn and syn.request)
				local resp
				if req then
					local res = req({Url = url, Method = "GET"})
					if type(res) == "table" then resp = res.Body end
				else
					resp = game:HttpGet(url)
				end
				local body = game:GetService("HttpService"):JSONDecode(resp)
				local servers = {}
				if body and body.data then
					for _, v in body.data do
						if type(v)=="table" and tonumber(v.playing) and tonumber(v.maxPlayers) and v.playing < v.maxPlayers and v.id ~= game.JobId then
							servers[#servers+1] = v.id
						end
					end
				end
				if #servers > 0 then teleportService:TeleportToPlaceInstance(game.PlaceId, servers[math.random(#servers)], _nvL.lp) end
			end)
		end)
	end)
	reg("platform",    "Spawn platform under you",  "", {"plat2"},   function()
		local char = _nvL.lp.Character ; if not char then return end
		local root = getRootPart(char) ; if not root then return end
		local tile = createInstance("Part", {
			Parent = workspace,
			Size = Vector3.new(20,1,20),
			Position = root.Position - Vector3.new(0,3,0),
			Anchored = true,
			Transparency = 0.9,
			CanCollide = true,
			Material = Enum.Material.SmoothPlastic,
			Color = C.ACCENT,
			Name = "NVPlatform",
		}) ; game:GetService("Debris"):AddItem(tile, 30)
	end)
	reg("reset",       "Kill your character",       "", {"rs"},   function()
		pcall(function() _nvL.lp.Character:FindFirstChildOfClass("Humanoid"):TakeDamage(math.huge) end)
	end)
	reg("console",     "Open dev console",          "",   function()
		pcall(function() game:GetService("StarterGui"):SetCore("DevConsoleVisible", true) end)
	end)
	reg("dex",         "Load Dex Explorer",         "",   function()
		task.spawn(function() pcall(function() _safeLoadstring(_safeHttpGet(game, "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua"))() end) end)
	end)
	reg("remotespy",   "Load RemoteSpy",            "", {"rspy"},   function()
		task.spawn(function() pcall(function() _safeLoadstring(_safeHttpGet(game, "https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpyBeta.lua"))() end) end)
	end)
	reg("iy",          "Load Infinite Yield",       "",   function()
		task.spawn(function() pcall(function() _safeLoadstring(_safeHttpGet(game, "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))() end) end)
	end)
	do
		local function runAdonisBypass()
			task.spawn(function()
				local ok, err = pcall(function()
					local getgcFn = getgc or (debug and debug.getgc)
					local hookFn = hookfunction
					local getRenvFn = getrenv
					local envDebug = nil
					pcall(function()
						envDebug = getRenvFn and getRenvFn().debug
					end)
					local debugInfo = (envDebug and envDebug.info) or (debug and debug.info)
					local newcclosureFn = newcclosure or function(f) return f end
					local typeOf = typeof or type

					if not (getgcFn and hookFn and getRenvFn and debugInfo) then
						_nvL.notify("Adonis Bypasser", "Required exploit functions not available. Skipping Adonis bypass.", 3)
						return
					end

					local okGc, gc = pcall(getgcFn, true)
					if not okGc or type(gc) ~= "table" then
						_nvL.notify("Adonis Bypasser", "Could not scan getgc. Bypass skipped.", 3)
						return
					end

					local isDebug = false
					local hooks = {}
					local detectedMeth, killMeth
					local adonisFound = false

					for _, value in gc do
						if typeOf(value) == "table" then
							local hasDetected = typeOf(rawget(value, "Detected")) == "function"
							local hasKill = typeOf(rawget(value, "Kill")) == "function"
							local hasVars = rawget(value, "Variables") ~= nil
							local hasProcess = rawget(value, "Process") ~= nil
							if hasDetected or (hasKill and hasVars and hasProcess) then
								adonisFound = true
								break
							end
						end
					end

					if not adonisFound then
						_nvL.notify("Adonis Bypasser", "Adonis not found. Bypass skipped.", 3)
						return
					end

					for _, value in gc do
						if typeOf(value) == "table" then
							local detected = rawget(value, "Detected")
							local kill = rawget(value, "Kill")

							if typeOf(detected) == "function" and not detectedMeth then
								detectedMeth = detected
								local _hook
								_hook = hookFn(detectedMeth, function(methodName, methodFunc)
									if methodName ~= "_" and isDebug then
										_nvL.notify("Adonis Bypasser", "Adonis Detected\nMethod: " .. tostring(methodName) .. "\nInfo: " .. tostring(methodFunc), 3)
									end
									return true
								end)
								table.insert(hooks, detectedMeth)
								_nvL.notify("Adonis Bypasser", "Hooked Adonis 'Detected' method.", 3)
							end

							if rawget(value, "Variables") and rawget(value, "Process") and typeOf(kill) == "function" and not killMeth then
								killMeth = kill
								local _hook
								_hook = hookFn(killMeth, function(killFunc)
									if isDebug then
										_nvL.notify("Adonis Bypasser", "Adonis tried to kill function: " .. tostring(killFunc), 3)
									end
								end)
								table.insert(hooks, killMeth)
								_nvL.notify("Adonis Bypasser", "Hooked Adonis 'Kill' method.", 3)
							end
						end
					end

					if detectedMeth and debugInfo then
						local genv = _nv_env()
						if not genv._orig_debug_info then
							genv._orig_debug_info = (debug and debug.info) or debugInfo
						end
						local hook
						hook = hookFn(debugInfo, newcclosureFn(function(...)
							local functionName = ...
							if functionName == detectedMeth then
								return coroutine.yield(coroutine.running())
							end
							return hook(...)
						end))
					end
				end)
				if not ok then
					_nvL.notify("Adonis Bypasser", "Failed: " .. tostring(err), 4)
				end
			end)
		end
		reg("adonisbypass", "Bypass Adonis admin detection", "", {"adonis", "ab"}, function() runAdonisBypass() end)
	end
	do
		local vis = {
			mode = "off",
			hitboxes = false,
			tracers = false,
			entries = {},
			conns = {},
		}

		local function visRoot(char)
			return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
		end

		local function visHead(char)
			return char and (char:FindFirstChild("Head") or visRoot(char))
		end

		local function visColor(p)
			local base = typeof(_G._nv_themeColor) == "Color3" and _G._nv_themeColor or C.ACCENT
			if _G._nvEspColor then return _G._nvEspColor(p, base) end
			return base
		end

		local function visDestroyGui(entry, key)
			if entry[key] then pcall(function() entry[key]:Destroy() end) ; entry[key] = nil end
		end

		local function visDestroyEntry(p)
			local entry = vis.entries[p]
			if not entry then return end
			visDestroyGui(entry, "hl")
			visDestroyGui(entry, "bb")
			visDestroyGui(entry, "box")
			visDestroyGui(entry, "line")
			vis.entries[p] = nil
		end

		local VIS_FONT = "rbxasset://fonts/families/Montserrat.json"
		local function visMakeLabel(entry, p, adornee)
			if entry.bb then entry.bb.Adornee = adornee ; return end
			local bb = createInstance("BillboardGui", {
				Name = "NV_ESP_Label_" .. tostring(p.UserId),
				AlwaysOnTop = true,
				LightInfluence = 0,
				Size = UDim2.fromOffset(280, 50),
				StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0),
				Adornee = adornee,
				Parent = _nvL.coreGui,
			})
			local pill = createInstance("Frame", {
				Parent = bb,
				Name = "Pill",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -2),
				Size = UDim2.fromOffset(130, 44),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.12,
				BorderSizePixel = 0,
			})
			createInstance("UICorner", { Parent = pill, CornerRadius = UDim.new(1, 0) })
			createInstance("UIGradient", { Parent = pill, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(8, 8, 9), Color3.fromRGB(26, 26, 28)) })
			local rim = createInstance("UIStroke", { Parent = pill, Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.86 })
			local scale = createInstance("UIScale", { Parent = pill })
			local avatar = createInstance("ImageLabel", {
				Parent = pill,
				Name = "Avatar",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 5, 0.5, 0),
				Size = UDim2.fromOffset(30, 30),
				BackgroundColor3 = Color3.fromRGB(40, 40, 44),
				BorderSizePixel = 0,
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(p.UserId) .. "&w=48&h=48",
			})
			createInstance("UICorner", { Parent = avatar, CornerRadius = UDim.new(1, 0) })
			local ring = createInstance("UIStroke", { Parent = avatar, Color = visColor(p), Thickness = 1.25 })
			local name = createInstance("TextLabel", {
				Parent = pill,
				Name = "Name",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(43, 5),
				Size = UDim2.new(1, -55, 0, 16),
				FontFace = Font.new(VIS_FONT, Enum.FontWeight.Bold),
				TextSize = 13,
				TextColor3 = Color3.fromRGB(242, 242, 244),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local sub = createInstance("TextLabel", {
				Parent = pill,
				Name = "Sub",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(43, 20),
				Size = UDim2.new(1, -55, 0, 13),
				FontFace = Font.new(VIS_FONT, Enum.FontWeight.Medium),
				TextSize = 11,
				TextColor3 = Color3.fromRGB(154, 154, 162),
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			entry.bb = bb
			entry.pill = pill
			entry.rim = rim
			entry.scale = scale
			entry.avatar = avatar
			entry.ring = ring
			local track = createInstance("Frame", {
				Parent = pill,
				Name = "Health",
				Position = UDim2.fromOffset(43, 35),
				Size = UDim2.new(1, -57, 0, 2),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.86,
				BorderSizePixel = 0,
			})
			createInstance("UICorner", { Parent = track, CornerRadius = UDim.new(1, 0) })
			local fill = createInstance("Frame", {
				Parent = track,
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(78, 229, 154),
				BorderSizePixel = 0,
			})
			createInstance("UICorner", { Parent = fill, CornerRadius = UDim.new(1, 0) })
			entry.name = name
			entry.sub = sub
			entry.track = track
			entry.fill = fill
		end

		local function visNameWidth(entry, text)
			entry.widths = entry.widths or {}
			local w = entry.widths[text]
			if w then return w end
			entry.widths[text] = 0
			task.spawn(function()
				local params = Instance.new("GetTextBoundsParams")
				params.Text = text
				params.Font = Font.new(VIS_FONT, Enum.FontWeight.Bold)
				params.Size = 13
				params.Width = 1000
				local ok, v = pcall(function() return game:GetService("TextService"):GetTextBoundsAsync(params) end)
				entry.widths[text] = ok and v.X or 120
			end)
			return 0
		end

		local function visPaintLabel(entry, p, char, dist, col)
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hp = 1
			if hum and hum.MaxHealth > 0 then hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1) end
			entry.name.Text = p.DisplayName
			entry.sub.Text = dist > 0 and (dist .. " studs") or "nearby"
			local w = math.max(visNameWidth(entry, p.DisplayName), 62)
			entry.pill.Size = UDim2.fromOffset(math.min(270, math.ceil(w * 1.15) + 57), 44)
			entry.ring.Color = col
			entry.fill.Size = UDim2.fromScale(hp, 1)
			entry.fill.BackgroundColor3 = hp > 0.6 and Color3.fromRGB(78, 229, 154) or hp > 0.3 and Color3.fromRGB(255, 170, 64) or Color3.fromRGB(255, 92, 92)
			entry.scale.Scale = math.clamp(1 - (dist - 40) / 400, 0.62, 1)
			local fade = math.clamp((dist - 80) / 500, 0, 0.45)
			entry.pill.BackgroundTransparency = 0.12 + fade
			entry.rim.Transparency = 0.86 + fade * 0.3
			entry.name.TextTransparency = fade
			entry.sub.TextTransparency = fade
			entry.avatar.ImageTransparency = fade
			entry.avatar.BackgroundTransparency = fade
			entry.ring.Transparency = fade
			entry.track.BackgroundTransparency = 0.86 + fade * 0.2
			entry.fill.BackgroundTransparency = fade
		end

		local function visEnsure(p)
			if p == _nvL.lp then return end
			if _G._nvEspTeamHidden and _G._nvEspTeamHidden(p) then
				visDestroyEntry(p)
				return
			end
			local char = p.Character
			local root = visRoot(char)
			local head = visHead(char)
			if not (char and root and head) then visDestroyEntry(p) ; return end

			local entry = vis.entries[p]
			if not entry then
				entry = {}
				vis.entries[p] = entry
			end

			local col = visColor(p)
			if vis.mode ~= "off" then
				if not entry.hl then
					local hl = createInstance("Highlight", {
						Name = "NV_ESP_Highlight_" .. tostring(p.UserId),
						DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
						Parent = _nvL.coreGui,
					})
					entry.hl = hl
				end
				entry.hl.Adornee = char
				entry.hl.FillColor = col
				entry.hl.OutlineColor = col
				if vis.mode == "chams" then
					entry.hl.FillColor = col
					entry.hl.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.55)
					entry.hl.FillTransparency = 0.68
					entry.hl.OutlineTransparency = 0
				else
					entry.hl.FillTransparency = 0.92
					entry.hl.OutlineTransparency = 0.3
				end
			else
				visDestroyGui(entry, "hl")
			end

			if vis.mode == "esp" then
				visMakeLabel(entry, p, head)
				entry.bb.Adornee = head
				local myRoot = visRoot(_nvL.lp.Character)
				local dist = myRoot and math.floor((myRoot.Position - root.Position).Magnitude + 0.5) or 0
				pcall(visPaintLabel, entry, p, char, dist, col)
			else
				visDestroyGui(entry, "bb")
			end

			if vis.hitboxes then
				if not entry.box then
					local box = createInstance("BoxHandleAdornment", {
						Name = "NV_Hitbox_" .. tostring(p.UserId),
						AlwaysOnTop = true,
						ZIndex = 10,
						Transparency = 0.52,
						Parent = _nvL.coreGui,
					})
					entry.box = box
				end
				entry.box.Adornee = root
				entry.box.Color3 = col
				entry.box.Size = Vector3.new(4.5, 6.5, 3.2)
				entry.box.CFrame = CFrame.new(0, 0, 0)
			else
				visDestroyGui(entry, "box")
			end
		end

		local visRefresh = function()
			local alive = {}
			for _, p in players:GetPlayers() do
				if p ~= _nvL.lp then
					alive[p] = true
					visEnsure(p)
				end
			end
			for p in vis.entries do
				if not alive[p] then visDestroyEntry(p) end
			end
		end

		local visStopIfIdle
		local function visStart()
			if vis.conns.heartbeat then return end
			vis.conns.added = players.PlayerAdded:Connect(function(p)
				task.defer(function() visEnsure(p) end)
			end)
			vis.conns.removing = players.PlayerRemoving:Connect(visDestroyEntry)
			local acc = 0
			vis.conns.heartbeat = runService.Heartbeat:Connect(function(dt)
				acc = _nvN(acc) + _nvN(dt)
				if acc < 0.18 then return end
				acc = 0
				visRefresh()
			end)
			visRefresh()
		end

		local function visTracerLayer()
			if vis.layer and vis.layer.Parent then return vis.layer end
			local host = screen and screen.Parent
			if not host then return nil end
			vis.layer = createInstance("ScreenGui", {
				Name = "NV_Tracers",
				IgnoreGuiInset = true,
				ResetOnSpawn = false,
				DisplayOrder = 1,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				Parent = host,
			})
			return vis.layer
		end

		local function visDrawTracers()
			local cam = workspace.CurrentCamera
			local layer = visTracerLayer()
			if not (cam and layer) then return end
			local vp = cam.ViewportSize
			local origin = Vector2.new(vp.X / 2, vp.Y - 6)
			for p, entry in vis.entries do
				local char = p.Character
				local root = visRoot(char)
				local line = entry.line
				if not line or not line.Parent then
					line = createInstance("Frame", {
						Name = "Tracer",
						AnchorPoint = Vector2.new(0.5, 0.5),
						BorderSizePixel = 0,
						BackgroundTransparency = 0.3,
						Parent = layer,
					})
					entry.line = line
				end
				local show = false
				if root then
					local s2, onScreen = cam:WorldToViewportPoint(root.Position)
					if onScreen and s2.Z > 0 then
						local target = Vector2.new(s2.X, s2.Y)
						local d = target - origin
						local len = d.Magnitude
						if len > 2 then
							show = true
							local mid = origin + d / 2
							line.Position = UDim2.fromOffset(mid.X, mid.Y)
							line.Size = UDim2.fromOffset(len, 1.5)
							line.Rotation = math.deg(math.atan2(d.Y, d.X))
							line.BackgroundColor3 = visColor(p)
						end
					end
				end
				line.Visible = show
			end
		end

		local function visSetTracers(on)
			vis.tracers = on and true or false
			if vis.tracers then
				visStart()
				visRefresh()
				if not vis.conns.tracers then
					vis.conns.tracers = runService.RenderStepped:Connect(function() pcall(visDrawTracers) end)
				end
			else
				if vis.conns.tracers then vis.conns.tracers:Disconnect() vis.conns.tracers = nil end
				for _, entry in vis.entries do visDestroyGui(entry, "line") end
				visStopIfIdle()
			end
		end

		function visStopIfIdle()
			if vis.mode ~= "off" or vis.hitboxes or vis.tracers then return end
			for _, c in vis.conns do pcall(function() c:Disconnect() end) end
			vis.conns = {}
			for p in vis.entries do visDestroyEntry(p) end
		end

		local function visSetMode(mode)
			vis.mode = mode
			if mode ~= "off" then
				visStart()
				visRefresh()
			else
				for _, entry in vis.entries do
					visDestroyGui(entry, "hl")
					visDestroyGui(entry, "bb")
				end
				visStopIfIdle()
			end
		end

		local function visSetHitboxes(on)
			vis.hitboxes = on
			if on then
				visStart()
				visRefresh()
			else
				for _, entry in vis.entries do visDestroyGui(entry, "box") end
				visStopIfIdle()
			end
		end

		_G._visSetMode = visSetMode
		_G._visSetHitboxes = visSetHitboxes
		_G._visSetTracers = visSetTracers
		_G._visGetTracers = function() return vis.tracers end
		_G._visGetMode = function() return vis.mode end
		_G._visRefresh = visRefresh

		reg("esp",   "Open ESP panel", "", {"wallhack", "wh"}, function()
			_G._nvEnsurePanel("_espPanel", _G._initEspPanel or _initEspPanel)
			if _G._espPanel then _G._espPanel.Visible = not _G._espPanel.Visible end
		end)
		reg("unesp", "Disable ESP", "", {"unwh", "noesp"}, function()
			if _G._nvEspSetEnable then pcall(_G._nvEspSetEnable, false, true) end
		end)
		reg("aimbot", "Open Aimbot panel", "", {"aim"}, function()
			_G._nvEnsurePanel("_aimbotPanel", _G._initAimbotPanel or _initAimbotPanel)
			if _G._aimbotPanel then _G._aimbotPanel.Visible = not _G._aimbotPanel.Visible end
		end)
		reg("unaimbot", "Disable aimbot", "", {"unaim", "noaim"}, function()
			if _G._nvAimbotSetEnable then pcall(_G._nvAimbotSetEnable, false, true) end
		end)
	end
	reg("jerk",        "Equip jerk tool",           "",   function()
		local char = _nvL.lp.Character
		local backpack = _nvL.lp:FindFirstChildWhichIsA("Backpack")
		local humanoid = char and char:FindFirstChildWhichIsA("Humanoid")
		if not humanoid or not backpack then return end
		local tool = createInstance("Tool", { Name = "Jerk Off", RequiresHandle = false, Parent = backpack })
		local jorkin = false ; local track = nil
		local function stopJ() jorkin = false ; if track then track:Stop() ; track = nil end end
		tool.Equipped:Connect(function() jorkin = true end)
		tool.Unequipped:Connect(stopJ) ; humanoid.Died:Connect(stopJ)
		task.spawn(function()
			while task.wait(0.05) do
				if not jorkin then continue end
				local isR15 = char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").RigType == Enum.HumanoidRigType.R15
				if not track then
					local anim = createInstance("Animation", { AnimationId = not isR15 and "rbxassetid://72042024" or "rbxassetid://698251653" })
					track = humanoid:LoadAnimation(anim)
				end
				track:Play() ; track:AdjustSpeed(isR15 and 0.7 or 0.65) ; track.TimePosition = 0.6
				task.wait(0.1)
				while track and track.TimePosition < (not isR15 and 0.65 or 0.7) do task.wait(0.1) end
				if track then track:Stop() ; track = nil end
			end
		end)
	end)
	local _cmdWearItems = {}
	do
		local wornAccessories = {}

		local function disableCollision(part)
			pcall(function() part.CanCollide = false ; part.Massless = true end)
		end

		local function findAttachment(rootPart, name)
			for _, d in rootPart:GetDescendants() do
				if d:IsA("Attachment") and d.Name == name then return d end
			end
		return end

		local function weldHandle(parentPart, handle, c0, c1)
			for _, w in handle:GetChildren() do
				if w:IsA("Weld") or w:IsA("Motor6D") then w:Destroy() end
			end
			local weld = createInstance("Weld", {
				Part0 = parentPart,
				Part1 = handle,
				C0 = c0 or CFrame.new(),
				C1 = c1 or CFrame.new(),
				Parent = parentPart,
			})
			return weld
		end

		local function attachAccessory(itemId)
			local char = _nvL.lp.Character
			if not char then return nil end
			local head = char:FindFirstChild("Head")
			if not head then return nil end

			local ok, objs = pcall(function()
				return game:GetObjects("rbxassetid://" .. tostring(itemId))
			end)
			if not ok or not objs or not objs[1] then return nil end

			local accessory = objs[1]
			if not accessory:IsA("Accessory") and not accessory:IsA("Hat") then
				accessory = objs[1]:FindFirstChildOfClass("Accessory")
					or objs[1]:FindFirstChildOfClass("Hat")
				if not accessory then return nil end
			end

			local handle = accessory:FindFirstChild("Handle")
			if not handle then return nil end

			disableCollision(handle)
			for _, p in accessory:GetDescendants() do
				if p:IsA("BasePart") then disableCollision(p) end
			end

			local weld
			local att = handle:FindFirstChildOfClass("Attachment")
			if att then
				local parentAtt = findAttachment(head, att.Name)
				if parentAtt then
					weld = weldHandle(head, handle, parentAtt.CFrame, att.CFrame)
				else
					weld = weldHandle(head, handle, CFrame.new(), att.CFrame)
				end
			else
				local ap = accessory:FindFirstChild("AttachmentPoint")
				weld = weldHandle(head, handle,
					CFrame.new(0, 0.5, 0),
					ap and ap.CFrame or CFrame.new())
			end

			accessory.Parent = char

			task.defer(function()
				if handle and handle.Parent then disableCollision(handle) end
			end)

			return accessory, weld
		end

		reg("wear", "Wear a hat/accessory by asset ID", "<s>", function(a)
			if not a[2] or not tonumber(a[2]) then
				_nvL.notify("Wear", "Usage: wear <asset id>")
				return
			end
			local id = tonumber(a[2])
			_nvL.notify("Wear", "Loading " .. id .. "...")
			task.spawn(function()
				local acc, weld = attachAccessory(id)
				if not acc then
					_nvL.notify("Wear", "Failed ,  check the asset ID")
					return
				end
				wornAccessories[#wornAccessories + 1] = { accessory = acc, weld = weld }
				_nvL.notify("Wear", "Wearing " .. id)
			end)
		end)

		reg("unwear", "Remove all worn accessories", "", function()
			if #wornAccessories == 0 then _nvL.notify("Wear", "Nothing to remove"); return end
			local count = #wornAccessories
			for _, entry in wornAccessories do
				pcall(function() if entry.weld      then entry.weld:Destroy()      end end)
				pcall(function() if entry.accessory then entry.accessory:Destroy() end end)
			end
			wornAccessories = {}
			_nvL.notify("Wear", "Removed " .. count .. " item" .. (count ~= 1 and "s" or ""))
		end)

		reg("clearwearing", "Remove all worn accessories", "", function()
			if #wornAccessories == 0 then _nvL.notify("Wear", "Nothing to remove"); return end
			local count = #wornAccessories
			for _, entry in wornAccessories do
				pcall(function() if entry.weld      then entry.weld:Destroy()      end end)
				pcall(function() if entry.accessory then entry.accessory:Destroy() end end)
			end
			wornAccessories = {}
			_nvL.notify("Wear", "Removed " .. count .. " item" .. (count ~= 1 and "s" or ""))
		end)
	end

	reg("clip",           "Disable noclip",              "",    function()
		_G._nvMove.setNoclip("user", false)
		local prof = _G._nv_profileRuntime
		if prof and prof.drop then prof:drop("noclip") end
	end)

	reg("unfollow",      "Stop following player",       "",    function() _nvL.walktoActive = false end)

	reg("join",           "Join server by Job ID",       "<s>", function(a)
		local jobId = a[2] ; if not jobId or #jobId < 8 then return end
		pcall(function() teleportService:TeleportToPlaceInstance(game.PlaceId, jobId, _nvL.lp) end)
	end)

	reg("discord",        "Copy Discord invite",         "",    function()
		pcall(function()
			local cb = setclipboard or toclipboard
			if cb then cb("discord.gg/prismsoftworks") end
		end)
		_nvL.notify("Discord", "Copied discord.gg/prismsoftworks")
	end)

	reg("xnotify",        "Persistent notification (click X to dismiss)", "<t>", {"xn"}, function(a)
		local title = a[2]
		local body = table.concat(a, " ", 3)
		if not title or title == "" then
			_nvL.xnotify("Notice", "No message given")
			return
		end
		if body == "" then
			_nvL.xnotify("Notice", title)
		else
			_nvL.xnotify(title, body)
		end
	end)

	reg("generate",       "Generate an item",            "<n>", function(a)
		local name = table.concat(a, " ", 2)
		if name == "" then _nvL.notify("Generate", "no item name given"); return end
		pcall(function()
			game:GetService("ReplicatedStorage"):WaitForChild("event_generation"):FireServer(name, Vector3.new(2000,2000,2000))
		end)
		_nvL.notify("Generate", name)
	end)

	reg("jobid", "Copy a join link for your current server", "", function()
		local link = "roblox://placeId=" .. tostring(game.PlaceId) .. "&gameInstanceId=" .. tostring(game.JobId)
		pcall(setclipboard, link)
		_nvL.notify("Job ID", "Join link copied! Paste it in chat to share.")
	end)

	reg("muteallvc",      "Mute all voice chat",         "", {"mavc"},    function()
		for _, p in players:GetPlayers() do
			if p ~= _nvL.lp then pcall(function() game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, true) end) end
		end
	end)
	reg("unmuteallvc",    "Unmute all voice chat",       "", {"umavc"},    function()
		for _, p in players:GetPlayers() do
			pcall(function() game:GetService("VoiceChatInternal"):SubscribePause(p.UserId, false) end)
		end
	end)

	local function getBestListenPart(char)
		if not char then return nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.RootPart then return hum.RootPart end
		if char.PrimaryPart then return char.PrimaryPart end
		for _, name in {"HumanoidRootPart","UpperTorso","Torso","Head"} do
			local p = char:FindFirstChild(name)
			if p and p:IsA("BasePart") then return p end
		end
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") then return d end
		end
		return nil
	end

	reg("listen", "Listen to player's voice chat", "<p>", function(a)
		if _G._nvListenConn then
			pcall(function() _G._nvListenConn:Disconnect() end)
			_G._nvListenConn = nil
		end
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local plr = targets[1]
		local ss = game:GetService("SoundService")
		_G._nvListenConn = game:GetService("RunService").Heartbeat:Connect(function()
			pcall(function()
				local char = plr.Character
				local part = getBestListenPart(char)
				if part then
					ss:SetListener(Enum.ListenerType.ObjectPosition, part)
				end
			end)
		end)
		_nvL.notify("Listen", "Listening to " .. plr.DisplayName)
	end)
	reg("unlisten", "Reset voice chat listener", "", function()
		if _G._nvListenConn then
			pcall(function() _G._nvListenConn:Disconnect() end)
			_G._nvListenConn = nil
		end
		pcall(function() game:GetService("SoundService"):SetListener(Enum.ListenerType.Camera) end)
		_nvL.notify("Listen", "Stopped listening")
	end)

	local _nvVcBoost = _G._nvVcBoost or {}
	_G._nvVcBoost = _nvVcBoost
	local _nvVcSel = _G._nvVcSel or {}
	_G._nvVcSel = _nvVcSel
	_G._nvVcGain = tonumber(_G._nvVcGain) or 3
	_G._nvVcEnabled = _G._nvVcEnabled == true

	local function nvVcRef(obj)
		if obj == nil then return nil end
		if typeof(cloneref) == "function" then
			local ok, v = pcall(cloneref, obj)
			if ok and v ~= nil then return v end
		end
		return obj
	end

	local function nvVcFindInput(plr)
		if not plr then return nil end
		local function scan(root)
			if not root then return nil end
			local inp = nil
			pcall(function() inp = root:FindFirstChildWhichIsA("AudioDeviceInput", true) end)
			if inp then return nvVcRef(inp) end
			return nil
		end
		local found = scan(plr)
		if found then return found end
		local char = nil
		pcall(function() char = plr.Character end)
		found = scan(char)
		if found then return found end
		return nil
	end

	local function nvVcUseAudioApi()
		local result = nil
		pcall(function()
			local vcs = nvVcRef(game:GetService("VoiceChatService"))
			if not vcs then return end
			local use = vcs.UseAudioApi
			local roll = Enum.AudioApiRollout
			if use == roll.Disabled then
				result = false
			elseif use == roll.Enabled then
				result = true
			end
		end)
		return result
	end

	local function nvVcAnyInput()
		local found = false
		pcall(function()
			for _, p in players:GetPlayers() do
				if nvVcFindInput(p) then
					found = true
					return
				end
			end
		end)
		return found
	end

	local function nvVcPlaybackValue()
		local gain = math.clamp(tonumber(_G._nvVcGain) or 3, 0.1, 3)
		return math.clamp(gain * 10, 1, 30)
	end

	local function nvVcWritePlayback(plr, vol)
		if not plr then return false end
		return pcall(function()
			plr.VoiceChatVolume = vol
		end)
	end

	local function nvVcPlaybackWorks()
		local ok = false
		pcall(function()
			local p = _nvL.lp
			if not p then
				local list = players:GetPlayers()
				p = list[1]
			end
			if not p then return end
			local cur = p.VoiceChatVolume
			p.VoiceChatVolume = cur
			ok = true
		end)
		return ok
	end

	local _nvVcToldNoApi = false
	local function nvVcWarnIfUnsupported()
		local api = nvVcUseAudioApi()
		if api == true or nvVcAnyInput() then return false end
		if nvVcPlaybackWorks() then return false end
		if api == false then
			if not _nvVcToldNoApi then
				_nvVcToldNoApi = true
				_nvL.notify("VCBooster", "This game uses internal voice chat. Volume boost needs the Audio API.")
			end
			return true
		end
		if not _nvVcToldNoApi then
			_nvVcToldNoApi = true
			_nvL.notify("VCBooster", "No Audio API voice devices found. This game may use internal voice chat, which cannot be boosted.")
		end
		return true
	end

	local function nvVcClear(uid)
		local e = _nvVcBoost[uid]
		if not e then return end
		pcall(function()
			if e.input and e.origVol ~= nil then
				e.input.Volume = e.origVol
			end
		end)
		pcall(function()
			if e.plr and e.origPlayback ~= nil then
				e.plr.VoiceChatVolume = e.origPlayback
			end
		end)
		pcall(function()
			if e.folder then e.folder:Destroy() end
		end)
		pcall(function()
			if e.leaveConn then e.leaveConn:Disconnect() end
		end)
		_nvVcBoost[uid] = nil
	end

	local function nvVcApplyGain()
		local gain = tonumber(_G._nvVcGain) or 3
		gain = math.clamp(gain, 0.1, 3)
		local playVol = math.clamp(gain * 10, 1, 30)
		for _, e in _nvVcBoost do
			pcall(function()
				if e.fader then e.fader.Volume = gain end
				if e.input then e.input.Volume = gain end
				if e.mode == "playback" and e.plr then
					e.plr.VoiceChatVolume = playVol
				end
			end)
		end
	end

	local _nvVcPlayConn = nil
	local function nvVcSyncPlayLoop()
		local need = false
		pcall(function()
			for _, e in _nvVcBoost do
				if e.mode == "playback" then
					need = true
					return
				end
			end
		end)
		if need then
			if not _nvVcPlayConn then
				_nvVcPlayConn = runService.Heartbeat:Connect(function()
					local playVol = nvVcPlaybackValue()
					for _, e in _nvVcBoost do
						if e.mode == "playback" and e.plr then
							pcall(function()
								e.plr.VoiceChatVolume = playVol
							end)
						end
					end
				end)
			end
		elseif _nvVcPlayConn then
			pcall(function() _nvVcPlayConn:Disconnect() end)
			_nvVcPlayConn = nil
		end
	end

	local function nvVcBoostPlayer(plr)
		if not plr or plr == _nvL.lp then return false, "self" end
		nvVcClear(plr.UserId)
		pcall(function()
			game:GetService("VoiceChatInternal"):SubscribePause(plr.UserId, false)
		end)
		local input = nvVcFindInput(plr)
		local leaveConn = nil
		pcall(function()
			leaveConn = players.PlayerRemoving:Connect(function(leaving)
				if leaving == plr then
					nvVcClear(plr.UserId)
					_nvVcSel[plr.UserId] = nil
					if _G._nvVcBoosterRefresh then pcall(_G._nvVcBoosterRefresh) end
					nvVcSyncPlayLoop()
				end
			end)
		end)
		if not input then
			local origPlayback = nil
			pcall(function() origPlayback = plr.VoiceChatVolume end)
			if not nvVcWritePlayback(plr, nvVcPlaybackValue()) then
				pcall(function()
					if leaveConn then leaveConn:Disconnect() end
				end)
				return false, "noapi"
			end
			_nvVcBoost[plr.UserId] = {
				plr = plr,
				mode = "playback",
				origPlayback = origPlayback,
				leaveConn = leaveConn,
			}
			nvVcSyncPlayLoop()
			return true
		end
		local gain = math.clamp(tonumber(_G._nvVcGain) or 3, 0.1, 3)
		local origVol = 1
		pcall(function() origVol = input.Volume end)
		pcall(function() input.Volume = gain end)
		pcall(function() input.Muted = false end)
		local parent = nil
		pcall(function() parent = _nvL.lp:FindFirstChildOfClass("PlayerGui") end)
		if not parent then parent = workspace end
		local folder = createInstance("Folder", { Name = "NVVCBoost_" .. tostring(plr.UserId), Parent = parent })
		local fader = createInstance("AudioFader", { Name = "Fader", Volume = gain, Parent = folder })
		local output = createInstance("AudioDeviceOutput", { Name = "Out" })
		pcall(function() output.Player = _nvL.lp end)
		output.Parent = folder
		local w1 = createInstance("Wire", {
			SourceInstance = input,
			SourceName = "Output",
			TargetInstance = fader,
			TargetName = "Input",
			Parent = folder,
		})
		local w2 = createInstance("Wire", {
			SourceInstance = fader,
			SourceName = "Output",
			TargetInstance = output,
			TargetName = "Input",
			Parent = folder,
		})
		_nvVcBoost[plr.UserId] = {
			input = input,
			origVol = origVol,
			folder = folder,
			fader = fader,
			leaveConn = leaveConn,
		}
		nvVcSyncPlayLoop()
		return true
	end

	local function nvVcSetEnabled(on, fireUi)
		_G._nvVcEnabled = on and true or false
		if _G._nvVcEnabled then
			nvVcWarnIfUnsupported()
			local noApi = 0
			for uid in _nvVcSel do
				local plr = nil
				pcall(function() plr = players:GetPlayerByUserId(uid) end)
				if plr then
					local ok, reason = nvVcBoostPlayer(plr)
					if not ok and reason == "noapi" then noApi = noApi + 1 end
				end
			end
			if noApi > 0 and not _nvVcToldNoApi then
				_nvVcToldNoApi = true
				_nvL.notify("VCBooster", "This game uses internal voice chat. Volume boost needs the Audio API.")
			end
		else
			for uid in _nvVcBoost do
				nvVcClear(uid)
			end
			nvVcSyncPlayLoop()
		end
		if fireUi and _G._nvVcSetEnableUi then
			pcall(_G._nvVcSetEnableUi, _G._nvVcEnabled)
		end
	end

	local _nvVcUiConns = {}
	local function nvVcUnloadUi()
		pcall(function()
			for i = 1, #_nvVcUiConns do
				local c = _nvVcUiConns[i]
				if c then pcall(function() c:Disconnect() end) end
				_nvVcUiConns[i] = nil
			end
		end)
		_G._nvVcSetEnableUi = nil
		_G._nvVcBoosterRefresh = nil
		_G._nvVcBoosterRebuild = nil
		local pnl = _G._vcBoosterPanel
		_G._vcBoosterPanel = nil
		if pnl then
			pcall(function() pnl:Destroy() end)
		end
	end

	pcall(function()
		local oldPnl = _G._vcBoosterPanel
		_G._vcBoosterPanel = nil
		_G._nvVcBoosterRebuild = nil
		if oldPnl then
			oldPnl:Destroy()
		end
	end)

	_initVcBoosterPanel = function()
		if _G._vcBoosterPanel and _G._vcBoosterPanel.Parent and type(_G._nvVcBoosterRebuild) == "function" then
			return
		end
		_G._vcBoosterPanel = nil
		pcall(function()
			local pnl = makeFloatingPanel(280, 410, 0.5, 0.42)
			pnl.Name = "VcBoosterPanel"
			pnl.BackgroundTransparency = 0
			_G._vcBoosterPanel = pnl

			local bar = makePanelTitleBar(pnl, "VCBOOSTER", function()
				pcall(nvVcUnloadUi)
			end)
			pcall(function()
				if _cs and _cs.makePanelDraggable then
					_cs.makePanelDraggable(pnl, bar)
				end
			end)

			local pk = _G._nv_popC
			local vcBody = pk.body(pnl)
			local enableCard = pk.group(vcBody, 0, 101)
			local enRow = pk.row(enableCard, 0, 48, "Enable", "Louder voices for who you pick", "speaker")
			local setSwitch = pk.switch(enRow, _G._nvVcEnabled)
			local enHit = enRow
			_G._nvVcSetEnableUi = function(on)
				pcall(setSwitch, on and true or false, true)
			end
			enHit.MouseButton1Click:Connect(function()
				nvVcSetEnabled(not _G._nvVcEnabled, false)
				pcall(setSwitch, _G._nvVcEnabled, true)
				_nvL.notify("VCBooster", _G._nvVcEnabled and "Enabled" or "Disabled")
			end)

			pk.line(enableCard, 48)
			pk.slider(enableCard, 53, "Volume", math.clamp(math.round((_G._nvVcGain or 3) * 10), 1, 30), 1, 30, function(v)
				_G._nvVcGain = v * 0.1
				nvVcApplyGain()
			end, function(v) return string.format("%.1fx", v * 0.1) end)

			local searchBox = pk.field(vcBody, UDim2.fromOffset(0, 111), UDim2.new(1, 0, 0, 36), "Search players", "", "search")
			searchBox.ClearTextOnFocus = false

			local scrollBox = pk.group(vcBody, 157, 0)
			scrollBox.Size = UDim2.new(1, 0, 1, -157)
			scrollBox.ClipsDescendants = true

			local scroll = createInstance("ScrollingFrame", {
				Parent = scrollBox,
				Position = UDim2.new(0, 0, 0, 0),
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				ScrollBarThickness = 0,
				ScrollBarImageColor3 = C.ACCENT,
				ScrollBarImageTransparency = 0.6,
				BorderSizePixel = 0,
				CanvasSize = UDim2.new(0, 0, 0, 0),
			})
			pcall(function() scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
			scroll.ZIndex = 21

			local listLayout = createInstance("UIListLayout", { Parent = scroll, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) })

			local uiPadding = createInstance("UIPadding", {
				Parent = scroll,
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			})

			local items = {}
			local emptyLbl = pk.label(scrollBox, "Loading players", Enum.Font.GothamMedium, 12, pk.SUBTLE, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -24, 0, 36), Enum.TextXAlignment.Center)
			emptyLbl.AnchorPoint = Vector2.new(0.5, 0.5)
			emptyLbl.Visible = true

			local function paintBox(box, on, animate)
				if not box then return end
				pcall(function()
					local st = box:FindFirstChildOfClass("UIStroke")
					local mark = box:FindFirstChild("Mark")
					local ti = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					local function set(obj, prop, value)
						if not obj then return end
						if animate and obj.Parent then tween(obj, ti, {[prop] = value}) else obj[prop] = value end
					end
					set(box, "BackgroundTransparency", on and 0 or 1)
					set(st, "Transparency", on and 1 or 0.7)
					set(mark, "ImageTransparency", on and 0 or 1)
				end)
			end
			local function setTarget(plr, on)
				if not plr then return end
				local sel = _G._nvVcSel
				if type(sel) ~= "table" then
					sel = {}
					_G._nvVcSel = sel
				end
				local uid = 0
				pcall(function() uid = plr.UserId end)
				if uid == 0 then return end
				if on then
					sel[uid] = true
					if _G._nvVcEnabled then
						pcall(nvVcBoostPlayer, plr)
					end
				else
					sel[uid] = nil
					pcall(nvVcClear, uid)
				end
			end

			local function makePlayerRow(plr)
				local row = createInstance("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 46),
					Visible = true,
					ZIndex = 21,
				})
				createInstance("UICorner", { Parent = row, CornerRadius = UDim.new(0, 12) })

				local face = createInstance("ImageLabel", {
					Parent = row,
					BackgroundColor3 = Color3.fromRGB(40, 40, 44),
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0.5, -15),
					Size = UDim2.new(0, 30, 0, 30),
					ZIndex = 22,
				})
				createInstance("UICorner", { Parent = face, CornerRadius = UDim.new(1, 0) })
				pcall(function() _G._nv_setThumb(face, plr.UserId, "AvatarHeadShot", 48) end)

				local box = createInstance("Frame", {
					Parent = row,
					Name = "Check",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.new(0, 22, 0, 22),
					BackgroundColor3 = pk.PILL,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ZIndex = 22,
				})
				createInstance("UICorner", { Parent = box, CornerRadius = UDim.new(1, 0) })
				local bst = createInstance("UIStroke", {
					Parent = box,
					Color = Color3.new(1, 1, 1),
					Thickness = 1.5,
					Transparency = 0.7,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				})
				local mark = pk.icon(box, "check", 14, 4, 4, pk.INK)
				mark.Name = "Mark"
				mark.ImageTransparency = 1

				local nameLbl = createInstance("TextLabel", {
					Parent = row,
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 50, 0, 6),
					Size = UDim2.new(1, -92, 0, 16),
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextColor3 = C.TEXT,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Active = false,
				})
				local dispName, userName = "Player", ""
				pcall(function()
					dispName = plr.DisplayName or plr.Name or "Player"
					userName = plr.Name or ""
				end)
				nameLbl.Text = dispName
				nameLbl.ZIndex = 22
				pk.label(row, userName ~= "" and ("@" .. userName) or "", Enum.Font.GothamMedium, 11, pk.SUBTLE, UDim2.new(0, 50, 0, 24), UDim2.new(1, -92, 0, 14))

				local hit = createInstance("TextButton", {
					Parent = row,
					Text = "",
					AutoButtonColor = false,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, 0),
					ZIndex = 23,
				})
				hit.MouseEnter:Connect(function()
					tween(row, TweenInfo.new(0.15), {BackgroundTransparency = 0.95})
				end)
				hit.MouseLeave:Connect(function()
					tween(row, TweenInfo.new(0.2), {BackgroundTransparency = 1})
				end)
				local function selected()
					local sel = _G._nvVcSel
					local uid = 0
					pcall(function() uid = plr.UserId end)
					return type(sel) == "table" and sel[uid] == true
				end
				local function refresh()
					pcall(paintBox, box, selected(), false)
					pcall(function()
						local dName = plr.DisplayName or plr.Name or dispName
						if dName and dName ~= "" then nameLbl.Text = dName end
					end)
				end
				hit.MouseButton1Click:Connect(function()
					local on = not selected()
					setTarget(plr, on)
					pcall(paintBox, box, on, true)
				end)
				pcall(refresh)
				local pUid = 0
				pcall(function() pUid = plr.UserId end)
				return { plr = plr, uid = pUid, name = dispName, user = userName, row = row, refresh = refresh }
			end

			local function refreshSearch()
				local q = string.lower(searchBox.Text or "")
				local shown = 0
				for _, it in items do
					local n = string.lower(it.name or "")
					local u = string.lower(it.user or "")
					local show = (q == "") or string.find(n, q, 1, true) or string.find(u, q, 1, true)
					if it.row then
						it.row.Visible = show and true or false
						if show then
							shown = shown + 1
						end
					end
				end
				if emptyLbl then
					if #items == 0 then
						emptyLbl.Text = "No other players in this server"
						emptyLbl.Visible = true
					elseif shown == 0 then
						emptyLbl.Text = "No matching players"
						emptyLbl.Visible = true
					else
						emptyLbl.Visible = false
					end
				end
			end

			local function collectServerPlayers()
				local plrs = nil
				pcall(function() plrs = players end)
				if not plrs then pcall(function() plrs = game:GetService("Players") end) end
				if not plrs then return {} end
				local myPlr = nil
				pcall(function() myPlr = _nvL.lp end)
				if not myPlr then pcall(function() myPlr = plrs.LocalPlayer end) end
				local myId = 0
				pcall(function() if myPlr then myId = myPlr.UserId or 0 end end)
				local seen, out = {}, {}
				local function add(p)
					if not p then return end
					local uid = nil
					pcall(function() uid = p.UserId end)
					if not uid or uid == 0 or seen[uid] then return end
					if myId ~= 0 and uid == myId then return end
					local isSelf = false
					pcall(function() if myPlr and p == myPlr then isSelf = true end end)
					if isSelf then return end
					seen[uid] = true
					out[#out + 1] = p
				end
				pcall(function()
					for _, p in plrs:GetPlayers() do
						pcall(add, p)
					end
				end)
				if #out == 0 then
					pcall(function()
						for _, p in plrs:GetChildren() do
							pcall(function()
								if p:IsA("Player") then add(p) end
							end)
						end
					end)
				end
				if #out == 0 then
					pcall(function()
						local freshPlrs = game:GetService("Players")
						for _, p in freshPlrs:GetPlayers() do
							pcall(add, p)
						end
					end)
				end
				return out
			end

			local function rebuildPlayers()
				pcall(function()
					for _, it in items do
						pcall(function()
							if it.row then it.row:Destroy() end
						end)
					end
				end)
				items = {}
				local list = {}
				pcall(function() list = collectServerPlayers() or {} end)
				for _, p in list do
					pcall(function()
						local rec = makePlayerRow(p)
						if type(rec) == "table" and rec.row then
							rec.row.Visible = true
							rec.row.Parent = scroll
							items[#items + 1] = rec
						end
					end)
				end
				pcall(function()
					table.sort(items, function(a, b)
						return string.lower(a.name or "") < string.lower(b.name or "")
					end)
					for i, it in items do
						if it.row then
							it.row.LayoutOrder = i
						end
					end
				end)
				pcall(refreshSearch)
			end

			_G._nvVcBoosterRefresh = function()
				pcall(function()
					for _, it in items do
						if it.refresh then it.refresh() end
					end
				end)
			end
			_G._nvVcBoosterRebuild = rebuildPlayers

			searchBox:GetPropertyChangedSignal("Text"):Connect(function()
				pcall(refreshSearch)
			end)
			pcall(function()
				local plrs = players or game:GetService("Players")
				_nvVcUiConns[#_nvVcUiConns + 1] = plrs.PlayerAdded:Connect(function()
					task.defer(function() pcall(rebuildPlayers) end)
				end)
				_nvVcUiConns[#_nvVcUiConns + 1] = plrs.PlayerRemoving:Connect(function()
					task.defer(function() pcall(rebuildPlayers) end)
				end)
				_nvVcUiConns[#_nvVcUiConns + 1] = pnl:GetPropertyChangedSignal("Visible"):Connect(function()
					if pnl.Visible then task.defer(function() pcall(rebuildPlayers) end) end
				end)
				_nvVcUiConns[#_nvVcUiConns + 1] = pnl.AncestryChanged:Connect(function(_, parent)
					if not parent then pcall(nvVcUnloadUi) end
				end)
			end)
			pcall(rebuildPlayers)
			task.defer(function() pcall(rebuildPlayers) end)
			task.delay(1, function() pcall(rebuildPlayers) end)
			task.delay(3, function() pcall(rebuildPlayers) end)
			pcall(function() _nvL.applyThemeTo(pnl) end)
		end)

		if not _G._vcBoosterPanel then
			pcall(function() _nvL.notify("VCBooster", "Panel failed") end)
		end
	end
	_G._initVcBoosterPanel = _initVcBoosterPanel

	reg("vcbooster", "Open voice chat booster", "<p>", {"vcboost", "boostvc"}, function(a)
		pcall(function()
			local rest = table.concat(a or {}, " ", 2)
			rest = rest:match("^%s*(.-)%s*$") or ""
			local pnl = _G._vcBoosterPanel
			if rest == "" and pnl and pnl.Parent and pnl.Visible then
				nvVcUnloadUi()
				return
			end
			if not (pnl and pnl.Parent) or type(_G._nvVcBoosterRebuild) ~= "function" then
				pcall(nvVcUnloadUi)
				local fn = _G._initVcBoosterPanel or _initVcBoosterPanel
				if type(fn) == "function" then fn() end
			end
			local targets = collectPlayers(a)
			if #targets > 0 then
				for _, p in targets do
					if p ~= _nvL.lp then _nvVcSel[p.UserId] = true end
				end
				nvVcSetEnabled(true, true)
				if _G._nvVcBoosterRefresh then pcall(_G._nvVcBoosterRefresh) end
			end
			if _G._vcBoosterPanel then
				_G._vcBoosterPanel.Visible = true
			end
			if _G._nvVcBoosterRebuild then pcall(_G._nvVcBoosterRebuild) end
			pcall(nvVcWarnIfUnsupported)
		end)
	end)
	reg("unvcbooster", "Stop boosting voice chat volume", "<p>", {"unvcboost", "unboostvc"}, function(a)
		pcall(function()
			local rest = table.concat(a or {}, " ", 2)
			rest = rest:match("^%s*(.-)%s*$") or ""
			if rest == "" then
				_nvClear(_nvVcSel)
				nvVcSetEnabled(false, true)
			else
				local targets = collectPlayers(a)
				for _, p in targets do
					_nvVcSel[p.UserId] = nil
					nvVcClear(p.UserId)
				end
			end
			if _G._nvVcBoosterRefresh then pcall(_G._nvVcBoosterRefresh) end
			_nvL.notify("VCBooster", "Stopped boosting")
		end)
	end)
	end
end
