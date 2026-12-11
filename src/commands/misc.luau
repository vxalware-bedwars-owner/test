return function(env)
local C = env.C
local _cs = env._cs
local _nvL = env._nvL
local _nv_profileStore = env._nv_profileStore
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local font = env.font
local getRootPart = env.getRootPart
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local players = env.players
local reg = env.reg
local runService = env.runService
local saveAutoExec = env.saveAutoExec
local saveSettings = env.saveSettings
local tween = env.tween
local tweenService = env.tweenService
	reg("disablebinds", "Disable keybind execution", "<permanent|session-wise>", function(a)
		local mode = tostring(a[2] or ""):lower()
		if mode ~= "permanent" and mode ~= "session-wise" then
			_nvL.notify("Binds", "Usage: disablebinds <permanent|session-wise>")
			return
		end
		_G._nv_bindsEnabled = false
		if mode == "permanent" then
			saveSettings()
			_nvL.notify("Binds", "Disabled permanently")
		else
			_nvL.notify("Binds", "Disabled for this session")
		end
	end)
	reg("enablebinds", "Enable keybind execution", "", function()
		_G._nv_bindsEnabled = true
		saveSettings()
		_nvL.notify("Binds", "Enabled")
	end)
	reg("flyspeed",    "Set fly speed (default 1)",      "<s>", {"fs", "flysp"},     function(a)
		local v = tonumber(a[2])
		if v then _nvL.setFlySpeed(v) ; _nvL.notify("FlySpeed", "Set to " .. v) end
	end)
	reg("wheelctrl",   "Drive the seat you are sitting on", "<speed>", {"ride", "seatdrive"}, function(a)
		local ride = _G._nvRide or {}
		_G._nvRide = ride
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if ride.stop and seat and ride.seat == seat then
			ride.speed = tonumber(a[2]) or ride.speed
			_nvL.notify("Ride", "Speed " .. tostring(ride.speed), 3)
			return
		end
		if ride.stop then ride.stop(true) end
		if not seat then _nvL.notify("Ride", "Sit on something first", 4); return end
		local root = seat.AssemblyRootPart
		if not root or root.Anchored then _nvL.notify("Ride", "That seat is fixed in place", 4); return end
		ride.seat = seat
		ride.speed = tonumber(a[2]) or 40
		local function inside(part)
			return part:IsA("BasePart") and part.AssemblyRootPart == root
		end
		local scope = seat:FindFirstAncestorOfClass("Model") or seat.Parent
		while scope.Parent and scope.Parent ~= workspace and #scope.Parent:GetDescendants() < 3000 do
			scope = scope.Parent
		end
		local freed = {}
		for _, c in scope:GetDescendants() do
			if c:IsA("Constraint") and c.Enabled then
				local p0 = c.Attachment0 and c.Attachment0.Parent
				local p1 = c.Attachment1 and c.Attachment1.Parent
				if p0 and p1 and inside(p0) ~= inside(p1) then
					freed[c] = true
					c.Enabled = false
				end
			end
		end
		local vel = createInstance("BodyVelocity", {
			MaxForce = Vector3.new(1, 1, 1) * 1e9,
			P = 1e5,
			Velocity = Vector3.zero,
			Parent = root,
		})
		local gyro = createInstance("BodyGyro", {
			MaxTorque = Vector3.new(1, 1, 1) * 1e9,
			P = 3e4,
			CFrame = root.CFrame,
			Parent = root,
		})
		local input = game:GetService("UserInputService")
		local K = Enum.KeyCode
		function ride.stop(silent)
			ride.stop = nil
			ride.seat = nil
			if ride.conn then ride.conn:Disconnect(); ride.conn = nil end
			pcall(function() vel:Destroy() end)
			pcall(function() gyro:Destroy() end)
			for c in freed do
				if c.Parent then c.Enabled = true end
			end
			if not silent then _nvL.notify("Ride", "Stopped", 3) end
		end
		ride.conn = runService.Heartbeat:Connect(function()
			if hum.SeatPart ~= seat or not root.Parent then ride.stop(); return end
			local cf = workspace.CurrentCamera.CFrame
			local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local side = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			if fwd.Magnitude > 0 then fwd = fwd.Unit end
			if side.Magnitude > 0 then side = side.Unit end
			local move = Vector3.zero
			if not input:GetFocusedTextBox() then
				if input:IsKeyDown(K.W) then move = move + fwd end
				if input:IsKeyDown(K.S) then move = move - fwd end
				if input:IsKeyDown(K.D) then move = move + side end
				if input:IsKeyDown(K.A) then move = move - side end
				if input:IsKeyDown(K.E) then move = move + Vector3.yAxis end
				if input:IsKeyDown(K.Q) then move = move - Vector3.yAxis end
			end
			if move.Magnitude == 0 and hum.MoveDirection.Magnitude > 0 then move = hum.MoveDirection end
			vel.Velocity = move.Magnitude > 0 and move.Unit * ride.speed or Vector3.zero
		end)
		_nvL.notify("Ride", "WASD to move, E up, Q down. ;unwheelctrl to stop", 5)
	end)
	reg("unwheelctrl", "Stop driving the seat",     "", {"unride"}, function()
		if _G._nvRide and _G._nvRide.stop then
			_G._nvRide.stop()
		else
			_nvL.notify("Ride", "You are not driving anything", 3)
		end
	end)
	reg("togglenoclip", "Toggle noclip on/off",    "", {"tnc"},           function()
		local prof = _G._nv_profileRuntime
		if _G._nvMove.noclipHold.user then
			_G._nvMove.setNoclip("user", false)
			if prof and prof.drop then prof:drop("noclip") end
			_nvL.notify("Noclip", "Noclip OFF")
		else
			_G._nvMove.setNoclip("user", true)
			if prof and prof.drop then prof:set("noclip", prof.activeArgs.noclip or "") end
			_nvL.notify("Noclip", "Noclip ON")
		end
	end)
	do
	local function nvChatEditRef(obj)
		if obj == nil then return nil end
		local cr = cloneref
		pcall(function()
			local g = getgenv and getgenv()
			if type(g) == "table" and typeof(g.cloneref) == "function" then
				cr = g.cloneref
			end
		end)
		if typeof(cr) == "function" then
			local ok, v = pcall(cr, obj)
			if ok and v ~= nil then return v end
		end
		return obj
	end

	local function nvChatEditNotify(msg)
		pcall(function()
			_nvL.notify("ChatEdit", msg)
		end)
	end

	local function nvChatEditChannel()
		local tcs = nil
		pcall(function()
			tcs = nvChatEditRef(game:GetService("TextChatService"))
		end)
		if not tcs then return nil, nil end
		local folder = nil
		pcall(function()
			folder = tcs:FindFirstChild("TextChannels")
			if not folder then
				folder = tcs:WaitForChild("TextChannels", 2)
			end
		end)
		if not folder then return nil, tcs end
		local ch = nil
		pcall(function()
			ch = folder:FindFirstChild("RBXGeneral")
			if not ch then
				for _, c in folder:GetChildren() do
					local isCh = false
					pcall(function()
						isCh = c:IsA("TextChannel")
					end)
					if isCh then ch = c ; break end
				end
			end
		end)
		if ch then ch = nvChatEditRef(ch) end
		return ch, tcs
	end

	local function nvChatEditSource(channel)
		if not channel then return nil end
		local src = nil
		pcall(function()
			src = channel:FindFirstChild(_nvL.lp.Name)
		end)
		if src then return nvChatEditRef(src) end
		pcall(function()
			src = channel:WaitForChild(_nvL.lp.Name, 2)
		end)
		if src then return nvChatEditRef(src) end
		pcall(function()
			for _, c in channel:GetChildren() do
				local isSrc = false
				pcall(function()
					isSrc = c:IsA("TextSource")
				end)
				if isSrc then
					local uid = nil
					pcall(function()
						uid = c.UserId
					end)
					if uid == _nvL.lp.UserId then src = c ; return end
				end
			end
		end)
		if src then return nvChatEditRef(src) end
		return nil
	end

	local function nvChatEditGet(tcs, name)
		if not tcs or type(name) ~= "string" then return nil end
		local sig = nil
		pcall(function()
			sig = tcs[name]
		end)
		if sig == nil then
			local gh = gethiddenproperty
			pcall(function()
				local g = getgenv and getgenv()
				if type(g) == "table" and typeof(g.gethiddenproperty) == "function" then
					gh = g.gethiddenproperty
				end
			end)
			if typeof(gh) == "function" then
				pcall(function()
					sig = gh(tcs, name)
				end)
			end
		end
		if sig == nil then
			local gh2 = gethiddenprop
			pcall(function()
				local g = getgenv and getgenv()
				if type(g) == "table" and typeof(g.gethiddenprop) == "function" then
					gh2 = g.gethiddenprop
				end
			end)
			if typeof(gh2) == "function" then
				pcall(function()
					sig = gh2(tcs, name)
				end)
			end
		end
		return sig
	end

	local function nvChatEditFire(tcs, text, messageId, source, channel)
		local rs = replicatesignal
		pcall(function()
			local g = getgenv and getgenv()
			if type(g) == "table" and typeof(g.replicatesignal) == "function" then
				rs = g.replicatesignal
			end
		end)
		if typeof(rs) ~= "function" then return false end
		local fired = false
		local tagB = "b"
		local tries = {
			{"ClientToServerMessageReplicateSignalV2", function(sig)
				rs(sig, text, tagB, messageId, source, channel)
			end},
			{"ClientToServerMessageReplicateSignalV3", function(sig)
				rs(sig, text, tagB, messageId, source, channel, false, false)
			end},
			{"ClientToServerMessageReplicateSignalV3", function(sig)
				rs(sig, text, tagB, messageId, source, channel, true, false)
			end},
			{"ClientToServerMessageReplicateSignalV4", function(sig)
				rs(sig, text, tagB, messageId, source, channel, false, false, "", "")
			end},
			{"ClientToServerMessageReplicateSignalV4", function(sig)
				rs(sig, text, tagB, messageId, source, channel, true, false, "", "")
			end},
			{"ClientToServerMessageReplicateSignal", function(sig)
				rs(sig, text, "", tagB, messageId, source, channel)
			end},
		}
		for _, item in tries do
			local sig = nil
			pcall(function()
				sig = nvChatEditGet(tcs, item[1])
			end)
			if sig ~= nil then
				local ok = pcall(item[2], sig)
				if ok then fired = true end
			end
		end
		return fired
	end

	_G._nvChatEditHook = nil

	local function nvChatEditHook(cover)
		local ok, result = pcall(function()
			local rs = replicatesignal
			pcall(function()
				local g = getgenv and getgenv()
				if type(g) == "table" and typeof(g.replicatesignal) == "function" then
					rs = g.replicatesignal
				end
			end)
			if typeof(rs) ~= "function" then
				nvChatEditNotify("function not supported")
				return nil
			end
			cover = tostring(cover or "")
			if cover == "" then cover = "." end
			local channel, tcs = nvChatEditChannel()
			if not channel then
				nvChatEditNotify("RBXGeneral not found")
				return nil
			end
			local source = nvChatEditSource(channel)
			if not source then
				nvChatEditNotify("No TextSource")
				return nil
			end
			local captured = nil
			local conn = nil
			pcall(function()
				conn = tcs.MessageReceived:Connect(function(m)
					pcall(function()
						local src = m.TextSource
						local uid = src and src.UserId
						if uid == _nvL.lp.UserId then
							captured = m
						end
					end)
				end)
			end)
			local okMsg, msg = pcall(function()
				return channel:SendAsync(cover)
			end)
			if not okMsg or not msg then
				if conn then pcall(function()
					conn:Disconnect()
				end) end
				nvChatEditNotify("Failed to send cover message")
				return nil
			end
			local sendingStatus = nil
			pcall(function()
				sendingStatus = Enum.TextChatMessageStatus.Sending
			end)
			local t0 = os.clock()
			while os.clock() - t0 < 4 do
				local capId, msgId, msgStatus
				pcall(function()
					if captured then capId = captured.MessageId end
				end)
				pcall(function()
					msgId = msg.MessageId
					msgStatus = msg.Status
				end)
				if type(capId) == "string" and capId ~= "" then break end
				if type(msgId) == "string" and msgId ~= "" and msgStatus ~= sendingStatus then
					if not captured then captured = msg end
				end
				task.wait()
			end
			if conn then pcall(function()
				conn:Disconnect()
			end) end
			local id = nil
			pcall(function()
				id = (captured and captured.MessageId) or msg.MessageId
			end)
			if type(id) ~= "string" or id == "" then
				nvChatEditNotify("No MessageId from cover")
				return nil
			end
			pcall(function()
				if captured and captured.TextSource then
					source = nvChatEditRef(captured.TextSource)
				end
			end)
			local hook = {
				id = id,
				source = source,
				channel = channel,
				tcs = tcs,
				cover = cover,
			}
			_G._nvChatEditHook = hook
			task.wait(0.6)
			return hook
		end)
		if not ok then
			nvChatEditNotify("Hook failed")
			return nil
		end
		return result
	end

	local function nvChatEditApply(payload)
		local ok, result = pcall(function()
			payload = tostring(payload or "")
			if payload == "" then
				nvChatEditNotify("Enter text to inject")
				return false
			end
			local hook = _G._nvChatEditHook
			if not hook or not hook.id then
				nvChatEditNotify("Hook a cover first")
				return false
			end
			local okFire = nvChatEditFire(hook.tcs, payload, hook.id, hook.source, hook.channel)
			if not okFire then
				nvChatEditNotify("function failed")
				return false
			end
			nvChatEditNotify("Applied")
			return true
		end)
		if not ok then
			nvChatEditNotify("Apply failed")
			return false
		end
		return result and true or false
	end

	local function nvChatEditSend(cover, payload)
		local ok, result = pcall(function()
			cover = tostring(cover or "")
			payload = tostring(payload or "")
			local hook = _G._nvChatEditHook
			if not hook or hook.cover ~= cover then
				hook = nvChatEditHook(cover)
				if not hook then return false end
			end
			return nvChatEditApply(payload)
		end)
		if not ok then return false end
		return result and true or false
	end

	_initChatEditPanel = function()
		if _G._chatEditPanel then return end
		local ok = pcall(function()
			local pnl = makeFloatingPanel(260, 190, 0.5, 0.45)
			pnl.Name = "ChatEditPanel"
			pnl.BackgroundTransparency = 0
			_G._chatEditPanel = pnl
			pcall(function()
				local glow = pnl:FindFirstChild("BlueCornerGlow")
				if glow and glow:IsA("GuiObject") then
					glow.ZIndex = 151
					glow.BackgroundTransparency = 0.62
					local g = glow:FindFirstChildOfClass("UIGradient")
					if g then
						g.Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0.18),
							NumberSequenceKeypoint.new(0.22, 0.55),
							NumberSequenceKeypoint.new(0.52, 0.88),
							NumberSequenceKeypoint.new(0.78, 1),
							NumberSequenceKeypoint.new(1, 1),
						})
					end
				end
			end)

			local bar = makePanelTitleBar(pnl, "CHATEDIT", function()
				pcall(function() pnl.Visible = false end)
			end)
			pcall(function()
				if _cs and _cs.makePanelDraggable then
					_cs.makePanelDraggable(pnl, bar)
				end
			end)

			local pk = _G._nv_popC
			local ceBody, BW = pk.body(pnl)
			local coverBox = pk.field(ceBody, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 36), "Cover message", ".", "eyeoff")
			coverBox.ClearTextOnFocus = false
			local textBox = pk.field(ceBody, UDim2.fromOffset(0, 46), UDim2.new(1, 0, 0, 36), "Edited text", "", "brush")
			textBox.ClearTextOnFocus = false

			local half = math.floor((BW - 10) / 2)
			local hookBtn, hookLbl = pk.button(ceBody, 0, 96, half, 36, "Hook", "link")
			local applyBtn, applyLbl = pk.pill(ceBody, half + 10, 96, BW - half - 10, 36, "Apply")
			local hooked = false
			hookBtn.MouseButton1Click:Connect(function()
				task.spawn(function()
					pcall(function() hookLbl.Text = hooked and "Rehooking" or "Hooking" end)
					local cover = "."
					pcall(function() cover = coverBox.Text end)
					local hook = nil
					pcall(function()
						hook = nvChatEditHook(cover)
					end)
					hooked = hook ~= nil
					pcall(function() hookLbl.Text = hooked and "Rehook" or "Hook" end)
				end)
			end)
			applyBtn.MouseButton1Click:Connect(function()
				task.spawn(function()
					pcall(function() applyLbl.Text = "Applying" end)
					local payload = ""
					pcall(function() payload = textBox.Text end)
					pcall(function()
						nvChatEditApply(payload)
					end)
					pcall(function() applyLbl.Text = "Apply" end)
				end)
			end)

			pcall(function() _nvL.applyThemeTo(pnl) end)
		end)
		if not ok then
			pcall(function()
				if _G._chatEditPanel then _G._chatEditPanel:Destroy() end
			end)
			_G._chatEditPanel = nil
		end
	end
	_G._initChatEditPanel = _initChatEditPanel

	reg("chatedit", "Open FE chat editor", "<cover> <text>", {"chateditor", "fechat", "fcedit"}, function(a)
		pcall(function()
			if _G._nvEnsurePanel then
				_G._nvEnsurePanel("_chatEditPanel", _G._initChatEditPanel or _initChatEditPanel)
			end
			local rest = table.concat(a or {}, " ", 2)
			rest = rest:match("^%s*(.-)%s*$") or ""
			if rest == "" then
				pcall(function()
					local pnl = _G._chatEditPanel
					if not pnl then return end
					local opening = not pnl.Visible
					pnl.Visible = opening
					if opening then
						nvChatEditNotify("You must have a good executor to use this.")
					end
				end)
				return
			end
			local cover, payload = rest:match("^(.-)%s*|%s*(.+)$")
			if not payload then
				cover = "yo"
				payload = rest
			end
			task.spawn(function()
				pcall(nvChatEditSend, cover, payload)
			end)
		end)
	end)
	end
	reg("uninvisible", "Disable invisibility", "", {"uinv", "uninv"}, function()
		if _G._nvInvisSetEnable then
			pcall(_G._nvInvisSetEnable, false, true)
		end
	end)
	reg("unfakelag", "Disable fakelag", "", {"ulag", "nolag"}, function()
		if _G._nvFakelagSetEnable then pcall(_G._nvFakelagSetEnable, false, true) end
	end)
	reg("player", "Open the music player panel", "", {"miniplayer", "mp"}, function()
		if _G._nv_openPlayer then _G._nv_openPlayer() end
	end)
	reg("freecam",     "Enter free camera",         "", {"fc"},   function() _nvL.StartFreecam() end)
	reg("unfreecam",   "Exit free camera",           "", {"ufc", "nofc"},   function() _nvL.StopFreecam() end)
	reg("goto",        "Teleport to player",        "<p>", {"tp", "to"}, function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then return end
		local p = targets[1]
		local myRoot = getRootPart(_nvL.lp.Character) ; local tRoot = getRootPart(p.Character)
		if myRoot and tRoot then
			pcall(function()
				local h = _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
				if h and h.SeatPart then h.Sit = false ; task.wait(0.1) end
			end)
			myRoot.CFrame = tRoot.CFrame + Vector3.new(3, 1, 0)
		end
	end)
	reg("friend",      "Send friend request",       "<p>", {"fr2"}, function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then _nvL.notify("Friend", "Player not found"); return end
		local names = {}
		for _, p in targets do
			if p ~= _nvL.lp then
				local ok = pcall(function() _nvL.lp:RequestFriendship(p) end)
				if ok then names[#names + 1] = p.Name end
			end
		end
		if #names == 0 then _nvL.notify("Friend", "Player not found"); return end
		_nvL.notify("Friend", #names == 1 and ("Sent request to " .. names[1]) or ("Sent requests to " .. #names .. " players"))
	end)
	reg("unfriend",    "Revoke friendship",         "<p>", {"ufr2"}, function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then _nvL.notify("Friend", "Player not found"); return end
		local names = {}
		for _, p in targets do
			if p ~= _nvL.lp then
				local ok = pcall(function() _nvL.lp:RevokeFriendship(p) end)
				if ok then names[#names + 1] = p.Name end
			end
		end
		if #names == 0 then _nvL.notify("Friend", "Player not found"); return end
		_nvL.notify("Friend", #names == 1 and ("Unfriended " .. names[1]) or ("Unfriended " .. #names .. " players"))
	end)
	reg("inspect",     "Inspect player avatar",     "<p>", function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local target = targets[1]
		pcall(function()
			local guiService = game:GetService("GuiService")
			guiService:CloseInspectMenu()
			local worn = target == _nvL.lp and tonumber(_G._nv_charUserId)
			if worn then
				guiService:InspectPlayerFromUserId(worn)
			else
				guiService:InspectPlayerFromUserId(target.UserId)
			end
		end)
	end)
	reg("freecamspeed",   "Set freecam nav speed",       "<n>", {"fcs"}, function(a)
		local v = tonumber(a[2]) ; if not v then return end
		pcall(function()
			if _G._nvFreecamInput then _G._nvFreecamInput.SetSpeed(v) end
		end)
	end)
	reg("fcspeed",        "Set freecam nav speed",       "<n>", function(a)
		local v = tonumber(a[2]) ; if not v then return end
		pcall(function()
			if _G._nvFreecamInput then _G._nvFreecamInput.SetSpeed(v) end
		end)
	end)
	do
	local bpState = {
		enabled = false,
		folder = nil,
		grid = {},
		loopGen = 0,
		kind = "default",
		material = Enum.Material.SmoothPlastic,
		textureId = "",
		studs = 8,
	}

	local function ibpClearFace(part)
		if not part then return end
		for _, ch in part:GetChildren() do
			if ch:IsA("Texture") or ch:IsA("Decal") then
				pcall(function() ch:Destroy() end)
			end
		end
		pcall(function()
			if part.TextureID ~= nil then part.TextureID = "" end
		end)
	end

	local function ibpApplyToPart(part)
		if not part then return end
		ibpClearFace(part)
		if bpState.kind == "material" and bpState.material then
			pcall(function() part.Material = bpState.material end)
			pcall(function() part.Color = Color3.fromRGB(255, 255, 255) end)
			pcall(function() part.Transparency = 0 end)
		elseif bpState.kind == "texture" and type(bpState.textureId) == "string" and bpState.textureId ~= "" then
			pcall(function() part.Material = Enum.Material.SmoothPlastic end)
			pcall(function() part.Color = Color3.fromRGB(255, 255, 255) end)
			pcall(function() part.Transparency = 0 end)
			local studs = tonumber(bpState.studs) or 8
			local function addTex(face)
				pcall(function()
					local tex = createInstance("Texture", {
						Name = "NVIbpTexture",
						Texture = bpState.textureId,
						Face = face,
						StudsPerTileU = studs,
						StudsPerTileV = studs,
						Parent = part,
					})
				end)
			end
			addTex(Enum.NormalId.Top)
			addTex(Enum.NormalId.Bottom)
		else
			pcall(function() part.Material = Enum.Material.SmoothPlastic end)
			pcall(function() part.Color = Color3.fromRGB(40, 40, 50) end)
			pcall(function() part.Transparency = 0.5 end)
		end
	end

	local function ibpApplyAll()
		for _, tile in bpState.grid do
			if tile and tile.Parent then ibpApplyToPart(tile) end
		end
	end

	local function ibpFloorY(root)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		local skip = {}
		if bpState.folder then skip[#skip + 1] = bpState.folder end
		for _, p in players:GetPlayers() do
			if p.Character then skip[#skip + 1] = p.Character end
		end
		local api = _G._reanimAPI
		local real = api and api.get_real_character and api.get_real_character()
		if typeof(real) == "Instance" then skip[#skip + 1] = real end
		local origin, first = root.Position, nil
		for _ = 1, 6 do
			params.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(origin, Vector3.new(0, -2000, 0), params)
			if not hit then break end
			first = first or hit.Position.Y
			local part = hit.Instance
			if part:IsA("Terrain") or (part.Size.X >= 40 and part.Size.Z >= 40) then return hit.Position.Y end
			skip[#skip + 1] = part
			origin = hit.Position
		end
		if first then return first end
		local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		local hip = hum and hum.HipHeight > 0 and hum.HipHeight or 2
		return root.Position.Y - root.Size.Y / 2 - hip
	end

	local function ibpSpawnTiles()
		local char = _nvL.lp.Character
		local root = char and (char:FindFirstChild("HumanoidRootPart") or (getRootPart and getRootPart(char)))
		if not (bpState.folder and bpState.folder.Parent and root) then return end
		if not bpState.top then
			local ok, y = pcall(ibpFloorY, root)
			bpState.top = (ok and type(y) == "number") and y - 0.05 or -1
		end
		local pos = root.Position
		local sz = 2000
		for x = -1, 1 do
			for z = -1, 1 do
				local gx = math.floor(pos.X / sz) * sz + x * sz
				local gz = math.floor(pos.Z / sz) * sz + z * sz
				local key = gx .. "," .. gz
				if not bpState.grid[key] then
					local tile = createInstance("Part", {
						Name = "NVBaseplate",
						Size = Vector3.new(sz, 4, sz),
						Anchored = true,
						CanCollide = true,
						Position = Vector3.new(gx, bpState.top - 2, gz),
						Parent = bpState.folder,
					})
					bpState.grid[key] = tile
					ibpApplyToPart(tile)
				end
			end
		end
	end

	local function ibpStop()
		bpState.loopGen = bpState.loopGen + 1
		bpState.enabled = false
		if bpState.folder then
			pcall(function() bpState.folder:Destroy() end)
		end
		bpState.folder = nil
		bpState.grid = {}
		bpState.top = nil
	end

	local function ibpStart()
		if not bpState.folder or not bpState.folder.Parent then
			local folder = createInstance("Folder", { Name = "NVBaseplates", Parent = workspace })
			bpState.folder = folder
			bpState.grid = {}
		end
		bpState.enabled = true
		ibpSpawnTiles()
		bpState.loopGen = bpState.loopGen + 1
		local my = bpState.loopGen
		task.spawn(function()
			while my == bpState.loopGen and bpState.folder and bpState.folder.Parent do
				ibpSpawnTiles()
				task.wait(2)
			end
		end)
	end

	local function ibpLoadUrlAsset(url)
		url = tostring(url or "")
		local folder = "Novoline/ibp"
		local n = 0
		for i = 1, #url do
			n = (n * 33 + string.byte(url, i)) % 2147483647
		end
		local pathOnly = url:gsub("%?.*$", ""):gsub("#.*$", "")
		local ext = string.lower(pathOnly:match("%.([%a%d]+)$") or "png")
		if not ({ png = true, jpg = true, jpeg = true, webp = true, gif = true, bmp = true })[ext] then
			ext = "png"
		end
		local file = folder .. "/ibp_" .. tostring(n) .. "." .. ext
		pcall(function()
			if type(isfolder) == "function" and type(makefolder) == "function" then
				if not isfolder("Novoline") then makefolder("Novoline") end
				if not isfolder(folder) then makefolder(folder) end
			end
		end)
		local getAssetFn = (type(getcustomasset) == "function" and getcustomasset)
			or (type(getsynasset) == "function" and getsynasset)
		if type(isfile) == "function" and type(getAssetFn) == "function" then
			local okExists, exists = pcall(isfile, file)
			if okExists and exists then
				local ok, out = pcall(getAssetFn, file)
				if ok and type(out) == "string" and out ~= "" then
					return out
				end
			end
		end
		if type(getAssetFn) == "function" then
			local ok, out = pcall(getAssetFn, url)
			if ok and type(out) == "string" and out ~= "" then
				return out
			end
		end
		local body
		if type(_nvL._nvHttpGet) == "function" then
			body = _nvL._nvHttpGet(url, { minLen = 64, retries = 2, retryDelay = 0.5 })
		end
		if type(body) ~= "string" or #body < 64 then
			local okGet, data = pcall(function()
				return game:HttpGet(url, true)
			end)
			if not (okGet and type(data) == "string" and #data > 64) then
				okGet, data = pcall(function()
					return game:HttpGet(url)
				end)
			end
			if okGet then body = data end
		end
		if type(body) == "string" and #body > 64 and type(writefile) == "function" then
			pcall(function() writefile(file, body) end)
			if type(getAssetFn) == "function" then
				local okAsset, out = pcall(getAssetFn, file)
				if okAsset and type(out) == "string" and out ~= "" then
					return out
				end
			end
		end
		return nil
	end

	local function ibpGithubRaw(url)
		local user, repo, rest = string.match(url, "^https://github%.com/([^/]+)/([^/]+)/blob/(.+)$")
		if user and repo and rest then
			return "https://raw.githubusercontent.com/" .. user .. "/" .. repo .. "/" .. rest
		end
		return url
	end

	local function ibpLooksLikeImageUrl(s)
		s = string.lower(tostring(s or ""))
		if s:find("^https?://") then
			if s:find("%.png") or s:find("%.jpe?g") or s:find("%.webp") or s:find("%.gif") or s:find("%.bmp") then
				return true
			end
			if s:find("raw.githubusercontent") or s:find("jsdelivr") or s:find("imgur") or s:find("discordapp") or s:find("discord.com") then
				return true
			end
		end
		return false
	end

	local function ibpResolveInput(raw)
		local s = tostring(raw or ""):match("^%s*(.-)%s*$") or ""
		if s == "" then return nil, "empty" end
		if s:find("^rbxasset") or s:find("^rbxthumb") then
			return s, "asset"
		end
		local blob = ibpGithubRaw(s)
		if blob ~= s then s = blob end
		if ibpLooksLikeImageUrl(s) then
			local asset = ibpLoadUrlAsset(s)
			if asset then return asset, "file" end
			return nil, "download"
		end
		if s:find("roblox%.com") or s:find("roblox%.cn") then
			local id = s:match("(%d+)")
			if id then return "rbxassetid://" .. id, "asset" end
		end
		local id = s:match("rbxassetid://(%d+)") or s:match("^(%d+)$")
		if id then return "rbxassetid://" .. id, "asset" end
		if s:find("^https?://") then
			local asset = ibpLoadUrlAsset(s)
			if asset then return asset, "file" end
			return nil, "download"
		end
		return nil, "invalid"
	end

	local function ibpEnsureRunning()
		if bpState.enabled then return end
		ibpStart()
		if _G._nvIbpSetEnable then pcall(_G._nvIbpSetEnable, true, false) end
		if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("infbaseplate", true) end
	end

	_initIbpPanel = function()
		if _G._ibpPanel then return end
		local pnl = makeFloatingPanel(280, 215, 0.5, 0.45)
		pnl.Name = "IbpPanel"
		pnl.BackgroundTransparency = 0
		pnl.ClipsDescendants = false
		_G._ibpPanel = pnl

		local bar = makePanelTitleBar(pnl, "INFBASEPLATE", function() pnl.Visible = false end)
		if _cs and _cs.makePanelDraggable then
			_cs.makePanelDraggable(pnl, bar)
		end

		local pk = _G._nv_popC
		local ibpBody = pk.body(pnl)
		local enableGroup = pk.group(ibpBody, 0, 48)
		local card = pk.group(ibpBody, 58, 99)

		local function makeIbpToggle(parent, yOff, label, default, callback)
			return pk.toggleRow(parent, yOff, label, "An endless floor under the map", "leaf", default, callback)
		end

		local function makeIbpField(parent, yOff, label, placeholder)
			local wrap = createInstance("Frame", {
				Parent = parent,
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 0, 0, yOff),
				Size = UDim2.new(1, 0, 0, 48),
				ZIndex = 21,
			})
			local tb = pk.field(wrap, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 0, 36), label .. " " .. placeholder, "", "link")
			tb.ClearTextOnFocus = false
			return wrap, tb
		end
		local textureItems = {
			{ id = "default", name = "Default" },
			{ id = "studs", name = "Studs", texture = "rbxasset://textures/studs.png", studs = 8 },
			{ id = "inlet", name = "Inlet", texture = "rbxasset://textures/inlet.png", studs = 8 },
			{ id = "universal", name = "Universal", texture = "rbxasset://textures/universal.png", studs = 8 },
			{ id = "glue", name = "Glue", texture = "rbxasset://textures/glue.png", studs = 8 },
			{ id = "weld", name = "Weld", texture = "rbxasset://textures/weld.png", studs = 8 },
			{ id = "grid", name = "Grid", texture = "rbxasset://textures/grid.png", studs = 8 },
			{ id = "grass", name = "Grass", material = Enum.Material.Grass },
			{ id = "leafygrass", name = "Leafy Grass", material = Enum.Material.LeafyGrass },
			{ id = "ground", name = "Ground", material = Enum.Material.Ground },
			{ id = "mud", name = "Mud", material = Enum.Material.Mud },
			{ id = "sand", name = "Sand", material = Enum.Material.Sand },
			{ id = "sandstone", name = "Sandstone", material = Enum.Material.Sandstone },
			{ id = "brick", name = "Brick", material = Enum.Material.Brick },
			{ id = "granite", name = "Granite", material = Enum.Material.Granite },
			{ id = "marble", name = "Marble", material = Enum.Material.Marble },
			{ id = "slate", name = "Slate", material = Enum.Material.Slate },
			{ id = "cobblestone", name = "Cobblestone", material = Enum.Material.Cobblestone },
			{ id = "rock", name = "Rock", material = Enum.Material.Rock },
			{ id = "concrete", name = "Concrete", material = Enum.Material.Concrete },
			{ id = "wood", name = "Wood", material = Enum.Material.Wood },
			{ id = "woodplanks", name = "Wood Planks", material = Enum.Material.WoodPlanks },
			{ id = "fabric", name = "Fabric", material = Enum.Material.Fabric },
			{ id = "ice", name = "Ice", material = Enum.Material.Ice },
			{ id = "glacier", name = "Glacier", material = Enum.Material.Glacier },
			{ id = "snow", name = "Snow", material = Enum.Material.Snow },
			{ id = "metal", name = "Metal", material = Enum.Material.Metal },
			{ id = "diamondplate", name = "Diamond Plate", material = Enum.Material.DiamondPlate },
			{ id = "corroded", name = "Corroded Metal", material = Enum.Material.CorrodedMetal },
			{ id = "foil", name = "Foil", material = Enum.Material.Foil },
			{ id = "pebble", name = "Pebble", material = Enum.Material.Pebble },
			{ id = "asphalt", name = "Asphalt", material = Enum.Material.Asphalt },
			{ id = "basalt", name = "Basalt", material = Enum.Material.Basalt },
			{ id = "lava", name = "Cracked Lava", material = Enum.Material.CrackedLava },
			{ id = "limestone", name = "Limestone", material = Enum.Material.Limestone },
			{ id = "pavement", name = "Pavement", material = Enum.Material.Pavement },
			{ id = "salt", name = "Salt", material = Enum.Material.Salt },
			{ id = "plastic", name = "Plastic", material = Enum.Material.Plastic },
			{ id = "smooth", name = "Smooth Plastic", material = Enum.Material.SmoothPlastic },
		}

		local customWrap, customBox
		local dropApi
		local sep
		local _FIELD_H = 56
		local _ENABLE_H = 38
		local _SEP_H = 10

		local function sizeFromDrop(h)
			local dropH = tonumber(h) or 38
			local cardH = 4 + dropH + 9 + 36 + 12
			local TI = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			tween(card, TI, { Size = UDim2.new(1, 0, 0, cardH) })
			if sep then
				tween(sep, TI, { Position = UDim2.new(0, 14, 0, 4 + dropH + 4) })
			end
			if customWrap then
				tween(customWrap, TI, { Position = UDim2.new(0, 0, 0, 4 + dropH + 9) })
			end
			tween(pnl, TI, { Size = UDim2.new(0, 280, 0, 40 + 48 + 10 + cardH + 18) })
		end
		_G._nvIbpSetEnable = makeIbpToggle(enableGroup, 0, "Enable", bpState.enabled, function(on)
			if on then
				ibpStart()
				_nvL.notify("InfBaseplate", "Enabled")
			else
				ibpStop()
				_nvL.notify("InfBaseplate", "Removed")
			end
			if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("infbaseplate", on) end
		end)

		local dropWrap, api = _G._nvMakeSelectDropdown(card, 4, 160, {
			name = "IbpTextures",
			label = "Texture",
			selected = "default",
			fallbackName = "Custom",
			items = textureItems,
			onHeight = sizeFromDrop,
			onSelect = function(_, item)
				if not item then return end
				if item.id == "default" then
					bpState.kind = "default"
					bpState.textureId = ""
					bpState.material = Enum.Material.SmoothPlastic
					ibpEnsureRunning()
					ibpApplyAll()
					_nvL.notify("InfBaseplate", "Default")
					return
				end
				if item.material then
					bpState.kind = "material"
					bpState.material = item.material
					bpState.textureId = ""
					ibpEnsureRunning()
					ibpApplyAll()
					_nvL.notify("InfBaseplate", item.name)
					return
				end
				if item.texture then
					bpState.kind = "texture"
					bpState.textureId = item.texture
					bpState.studs = item.studs or 8
					ibpEnsureRunning()
					ibpApplyAll()
					_nvL.notify("InfBaseplate", item.name)
				end
			end,
		})
		dropApi = api
		pcall(function()
			for _, d in dropWrap:GetDescendants() do
				if d:IsA("TextLabel") and d.Name ~= "NvGlyph" then
					if d.Name == "NameLbl" then
						d.Font = Enum.Font.GothamMedium ; d.Position = UDim2.new(0, 14, 0.5, 0)
					elseif d.TextXAlignment == Enum.TextXAlignment.Right then
						d.Font = Enum.Font.GothamMedium ; d.TextColor3 = pk.SUBTLE
					else
						d.Font = Enum.Font.GothamBold ; d.Position = UDim2.new(0, 14, 0.5, 0)
					end
				elseif d:IsA("ImageLabel") then
					_G._nv_lazyFluent(d, "chevrondown")
					d.Size = UDim2.new(0, 14, 0, 14)
					d.AnchorPoint = Vector2.new(1, 0.5)
					d.Position = UDim2.new(1, 0, 0.5, 0)
				end
			end
		end)

		sep = pk.line(card, 4 + 38 + 4)
		customWrap, customBox = makeIbpField(card, 4 + 38 + 9, "Custom", "URL or rbxassetid")
		customBox.FocusLost:Connect(function(enter)
			local raw = customBox.Text
			if type(raw) ~= "string" then return end
			raw = raw:match("^%s*(.-)%s*$") or ""
			if raw == "" then return end
			task.spawn(function()
				local texId, how = ibpResolveInput(raw)
				if not texId then
					_nvL.notify("InfBaseplate", how == "download" and "Could not load image" or "Invalid texture")
					return
				end
				bpState.kind = "texture"
				bpState.textureId = texId
				bpState.studs = (how == "file") and 32 or 8
				ibpEnsureRunning()
				ibpApplyAll()
				if dropApi and dropApi.setFallbackName then
					dropApi.setFallbackName("Custom")
					dropApi.setSelected(nil, false)
				end
				_nvL.notify("InfBaseplate", "Custom texture applied")
			end)
		end)

		pcall(function() _nvL.applyThemeTo(pnl) end)
	end
	_G._initIbpPanel = _initIbpPanel
	_G._nvPanelEnable = _G._nvPanelEnable or {}
	_G._nvPanelEnable.infbaseplate = {
		ensure = function()
			_G._nvEnsurePanel("_ibpPanel", _G._initIbpPanel or _initIbpPanel)
			if _G._ibpPanel then _G._ibpPanel.Visible = true end
		end,
		setOn = function(on, fire)
			if _G._nvIbpSetEnable then _G._nvIbpSetEnable(on, fire ~= false) end
		end,
	}
	if _G._nvBindPanelEnable then
		_G._nvBindPanelEnable("infbaseplate", "_ibpPanel", "_initIbpPanel", "_nvIbpSetEnable")
	end

	reg("infbaseplate",   "Open infinite baseplate panel", "", {"ibp"}, function()
		_G._nvEnsurePanel("_ibpPanel", _G._initIbpPanel or _initIbpPanel)
		if _G._ibpPanel then
			_G._ibpPanel.Visible = not _G._ibpPanel.Visible
		end
	end)
	reg("removebaseplate","Remove all baseplates",       "", {"rbp", "uninfbaseplate", "unibp"}, function()
		ibpStop()
		if _G._nvIbpSetEnable then
			pcall(_G._nvIbpSetEnable, false, false)
		end
		if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("infbaseplate", false) end
		_nvL.notify("InfBaseplate", "Removed")
	end)
	end
	reg("ugc",            "Open UGC emote menu",         "",    function()
		_G._nvEnsurePanel("_ugcPanel", _G._initUGCPanel or _initUGCPanel)
		if _G._ugcPanel then _G._ugcPanel.Visible = not _G._ugcPanel.Visible end
	end)
	reg("automate",       "Open automate rule builder",    "", {"autoif"}, function()
		_G._nvEnsurePanel("_automatePanel", _G._initAutomatePanel or _initAutomatePanel)
		if _G._automatePanel then _G._automatePanel.Visible = not _G._automatePanel.Visible end
	end)
	reg("animbundle",     "Open Animation Bundles menu", "", {"ab", "anims"}, function()
		_G._nvEnsurePanel("_animBundlePanel", _G._initAnimBundlePanel or _initAnimBundlePanel)
		if _G._animBundlePanel then _G._animBundlePanel.Visible = not _G._animBundlePanel.Visible end
	end)
	reg("antiafk",  "Prevent AFK kick",           "", {"aafk"}, function()
		if _cs.antiAfkConn then return end
		local GETCONS = getconnections or get_signal_cons
		if GETCONS then
			_cs.antiAfkStored = {}
			local ok, conns = pcall(GETCONS, _nvL.lp.Idled)
			if ok and type(conns) == "table" then
				for _, c in conns do
					if c then
						local wasEnabled = true
						pcall(function() wasEnabled = c.Enabled end)
						if c.Disable then
							pcall(function() c:Disable() end)
							_cs.antiAfkStored[#_cs.antiAfkStored+1] = {conn=c, enabled=wasEnabled}
						elseif c.Disconnect then
							pcall(function() c:Disconnect() end)
						end
					end
				end
			end
			_cs.antiAfkConn = runService.Heartbeat:Connect(function() end)
		else
			local VIM = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager")
			local KEY = Enum.KeyCode.F15
			local rng = Random.new()
			_cs.antiAfkConn = _nvL.lp.Idled:Connect(function()
				if VIM then
					pcall(function()
						VIM:SendKeyEvent(true,  KEY, false, game)
						task.wait(rng:NextNumber(0.04, 0.08))
						VIM:SendKeyEvent(false, KEY, false, game)
					end)
				end
			end)
		end
		_nvL.notify("Anti-AFK", "AFK kick prevention enabled")
	end)
	reg("unantiafk","Disable anti-AFK",           "", {"uaafk"}, function()
		if _cs.antiAfkConn then _cs.antiAfkConn:Disconnect() ; _cs.antiAfkConn = nil end
		for _, s in _cs.antiAfkStored do
			if s.enabled then pcall(function() s.conn:Enable() end) end
		end
		_cs.antiAfkStored = {}
		_nvL.notify("Anti-AFK", "Disabled")
	end)
	do
	local lighting = game:GetService("Lighting")

	_cs.shaderCfg = _cs.shaderCfg or {
		brightness = 2.14,
		clockTime = 6.7,
		exposure = 0.24,
		fogEnd = 1000,
		density = 0.25,
		haze = 1.5,
		glare = 0.3,
		offset = 0,
		bloom = 0.6,
		sat = 0.12,
		contrast = 0.08,
		blur = 3,
	}
	_cs.shaderAtmoCreated = false
	_cs.shaderAtmoBaseline = nil

	local _shaderLitKeys = {
		"Brightness", "ClockTime", "ShadowSoftness", "ExposureCompensation",
		"FogColor", "FogEnd", "FogStart",
		"Ambient", "OutdoorAmbient", "ColorShift_Bottom", "ColorShift_Top",
	}
	local _shaderFxMeta = {
		{class="BloomEffect",           name="_NVBloom"},
		{class="ColorCorrectionEffect", name="_NVColor"},
		{class="SunRaysEffect",         name="_NVSunRays"},
		{class="BlurEffect",            name="_NVBlur"},
	}

	local function _shaderLightingProps()
		local s = _cs.shaderCfg
		return {
			Brightness = s.brightness,
			ClockTime = s.clockTime,
			ShadowSoftness = 0,
			ExposureCompensation = s.exposure,
			FogColor = Color3.fromRGB(94, 76, 106),
			FogEnd = s.fogEnd,
			FogStart = 0,
			Ambient = Color3.fromRGB(59, 33, 27),
			OutdoorAmbient = Color3.fromRGB(34, 0, 49),
			ColorShift_Bottom = Color3.fromRGB(11, 0, 20),
			ColorShift_Top = Color3.fromRGB(240, 127, 14),
		}
	end

	local function _shaderFxList()
		local s = _cs.shaderCfg
		return {
			{class="BloomEffect", name="_NVBloom", props={Intensity=s.bloom, Threshold=0.8, Size=56}},
			{class="ColorCorrectionEffect", name="_NVColor", props={
				Saturation=s.sat, Brightness=-0.04, Contrast=s.contrast,
				TintColor=Color3.fromRGB(255, 224, 210),
			}},
			{class="SunRaysEffect", name="_NVSunRays", props={Intensity=0.06, Spread=0.5}},
			{class="BlurEffect", name="_NVBlur", props={Size=s.blur}},
		}
	end

	local function _shaderEnsureAtmosphere()
		local atmo = lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then return atmo end
		atmo = createInstance("Atmosphere", { Name = "_NVAtmosphere", Parent = lighting })
		_cs.shaderAtmoCreated = true
		return atmo
	end

	local function _shaderApply()
		local lit = _shaderLightingProps()
		for prop, val in lit do pcall(function() lighting[prop] = val end) end
		local s = _cs.shaderCfg
		local atmo = _shaderEnsureAtmosphere()
		if atmo then
			pcall(function()
				atmo.Density = s.density
				atmo.Haze = s.haze
				atmo.Glare = s.glare
				atmo.Offset = s.offset
				atmo.Color = Color3.fromRGB(94, 76, 106)
				atmo.Decay = Color3.fromRGB(11, 0, 20)
			end)
		end
		for _, d in _shaderFxList() do
			local inst = lighting:FindFirstChild(d.name)
			if not inst or not inst:IsA(d.class) then
				if inst then pcall(function() inst:Destroy() end) end
				inst = createInstance(d.class) ; inst.Name = d.name ; inst.Parent = lighting
			end
			for p, v in d.props do pcall(function() inst[p] = v end) end
		end
	end

	local function _shaderRemove()
		for _, d in _shaderFxMeta do
			local inst = lighting:FindFirstChild(d.name)
			if inst then pcall(function() inst:Destroy() end) end
		end
		local base = _cs.shaderAtmoBaseline
		local atmo = lighting:FindFirstChildOfClass("Atmosphere")
		if base and base.existed and atmo then
			pcall(function()
				atmo.Density = base.Density
				atmo.Haze = base.Haze
				atmo.Glare = base.Glare
				atmo.Offset = base.Offset
				atmo.Color = base.Color
				atmo.Decay = base.Decay
			end)
		elseif _cs.shaderAtmoCreated then
			local ours = lighting:FindFirstChild("_NVAtmosphere")
			if ours then pcall(function() ours:Destroy() end) end
		end
		_cs.shaderAtmoCreated = false
		_cs.shaderAtmoBaseline = nil
	end

	local function _shaderEnable()
		if not _cs.shaderEnabled then
			_cs.shaderBaseline = {}
			for _, prop in _shaderLitKeys do
				pcall(function() _cs.shaderBaseline[prop] = lighting[prop] end)
			end
			local atmo = lighting:FindFirstChildOfClass("Atmosphere")
			if atmo then
				_cs.shaderAtmoBaseline = {
					existed = true,
					Density = atmo.Density,
					Haze = atmo.Haze,
					Glare = atmo.Glare,
					Offset = atmo.Offset,
					Color = atmo.Color,
					Decay = atmo.Decay,
				}
			else
				_cs.shaderAtmoBaseline = { existed = false }
			end
		end
		_cs.shaderEnabled = true
		_shaderApply()
	end

	local function _shaderDisable()
		_cs.shaderEnabled = false
		for prop, val in _cs.shaderBaseline do
			pcall(function() lighting[prop] = val end)
		end
		_cs.shaderBaseline = {}
		_shaderRemove()
	end

	local function _initShadersPanel()
		if _G._shadersPanel then return end

		local SLIDER_H = 56
		local SLIDER_GAP = 4
		local sliders = {
			{label="Time",     key="clockTime", min=0,   max=240, scale=0.1,  fmt="%.1f"},
			{label="Bright",   key="brightness",min=0,   max=80,  scale=0.1,  fmt="%.1f"},
			{label="Exposure", key="exposure",  min=-30, max=30,  scale=0.1,  fmt="%.1f"},
			{label="Fog",      key="fogEnd",    min=1,   max=80,  scale=100,  fmt="%.0f"},
			{label="Density",  key="density",   min=0,   max=100, scale=0.01, fmt="%.2f"},
			{label="Haze",     key="haze",      min=0,   max=100, scale=0.1,  fmt="%.1f"},
			{label="Glare",    key="glare",     min=0,   max=100, scale=0.1,  fmt="%.1f"},
			{label="Offset",   key="offset",    min=0,   max=100, scale=0.01, fmt="%.2f"},
			{label="Bloom",    key="bloom",     min=0,   max=30,  scale=0.1,  fmt="%.1f"},
			{label="Sat",      key="sat",       min=-50, max=50,  scale=0.01, fmt="%.2f"},
			{label="Contrast", key="contrast",  min=-50, max=50,  scale=0.01, fmt="%.2f"},
			{label="Blur",     key="blur",      min=0,   max=24,  scale=1,    fmt="%.0f"},
		}
		local _sliderStackH = #sliders * (SLIDER_H + SLIDER_GAP) + 8

		local pnl = makeFloatingPanel(280, 420, 0.5, 0.45)
		pnl.Name = "ShadersPanel"
		pnl.BackgroundTransparency = 0
		pnl.ClipsDescendants = true
		_G._shadersPanel = pnl

		local bar = makePanelTitleBar(pnl, "SHADERS", function() pnl.Visible = false end)
		if _cs and _cs.makePanelDraggable then
			_cs.makePanelDraggable(pnl, bar)
		end

		local pk = _G._nv_popC
		local shBody = pk.body(pnl)
		local enableCard = pk.group(shBody, 0, 48)
		local row = pk.row(enableCard, 0, 48, "Enable", "Custom lighting and post effects", "sparkle")
		local setSwitch = pk.switch(row, _cs.shaderEnabled)
		local btn = row
		local function setEnable(on, fire)
			local v = on and true or false
			pcall(setSwitch, v, true)
			if not fire then return end
			if v then
				_shaderEnable()
				_nvL.notify("Shaders", "Enabled")
			else
				_shaderDisable()
				_nvL.notify("Shaders", "Disabled")
			end
			if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("shaders", v) end
		end
		_G._nvShadersSetEnable = function(on, fire)
			setEnable(on, fire ~= false)
		end
		btn.MouseButton1Click:Connect(function()
			setEnable(not _cs.shaderEnabled, true)
		end)

		local scroll = createInstance("ScrollingFrame", {
			Parent = shBody,
			Name = "ShadersScroll",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 58),
			Size = UDim2.new(1, 0, 1, -58),
			CanvasSize = UDim2.new(0, 0, 0, #sliders * 52),
		})
		pcall(function() scroll.AutomaticCanvasSize = Enum.AutomaticSize.None end)
		scroll.ScrollBarThickness = 0
		scroll.ScrollBarImageColor3 = C.ACCENT
		scroll.ScrollBarImageTransparency = 0.35
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ZIndex = 21
		scroll.ClipsDescendants = true
		local sliderGroup = pk.group(scroll, 0, #sliders * 52)
		local function liveApply()
			if _cs.shaderEnabled then _shaderApply() end
		end

		local function addAtmoSlider(y, spec)
			local cfg = _cs.shaderCfg
			local scale = spec.scale or 1
			local def = math.clamp(math.round((cfg[spec.key] or 0) / scale), spec.min, spec.max)
			if y > 0 then pk.line(sliderGroup, y) end
			return pk.slider(sliderGroup, y + 4, spec.label, def, spec.min, spec.max, function(v)
				local actual = v * scale
				cfg[spec.key] = actual
				liveApply()
			end, function(v)
				local actual = v * scale
				return spec.fmt and string.format(spec.fmt, actual) or tostring(actual)
			end)
		end

		local y = 0
		for _, spec in sliders do
			addAtmoSlider(y, spec)
			y = y + 52
		end

		pcall(function() _nvL.applyThemeTo(pnl) end)
	end
	_G._initShadersPanel = _initShadersPanel
	_G._nvPanelEnable = _G._nvPanelEnable or {}
	_G._nvPanelEnable.shaders = {
		ensure = function()
			_G._nvEnsurePanel("_shadersPanel", _G._initShadersPanel or _initShadersPanel)
			if _G._shadersPanel then _G._shadersPanel.Visible = true end
		end,
		setOn = function(on, fire)
			if _G._nvShadersSetEnable then _G._nvShadersSetEnable(on, fire ~= false) end
		end,
	}

	reg("shaders",   "Open shaders panel",  "", {"sh2"}, function()
		_G._nvEnsurePanel("_shadersPanel", _G._initShadersPanel or _initShadersPanel)
		if _G._shadersPanel then
			_G._shadersPanel.Visible = not _G._shadersPanel.Visible
		end
	end)
	reg("unshaders", "Disable shaders", "", {"ush"}, function()
		_shaderDisable()
		if _G._nvShadersSetEnable then pcall(_G._nvShadersSetEnable, false, false) end
		_nvL.notify("Shaders", "Disabled")
	end)
	end
	reg("untouchfling", "Disable touchfling", "", {"utf", "noflingtouch"}, function()
		if _G._nvTouchFlingSetEnable then pcall(_G._nvTouchFlingSetEnable, false, true) end
	end)
	reg("unrewind", "Disable rewind", "", {"urw"}, function()
		if _G._nvRewindSetEnable then pcall(_G._nvRewindSetEnable, false, true) end
	end)
	reg("shmost",  "Serverhop to server with MOST players",   "", function()
		if type(_G._shHop) == "function" then
			_G._shHop("most")
		else
			_nvL.notify("Serverhop", "Panel not ready yet ,  try again in a moment")
		end
	end)
	reg("shlowest", "Serverhop to server with FEWEST players", "", function()
		if type(_G._shHop) == "function" then
			_G._shHop("lowest")
		else
			_nvL.notify("Serverhop", "Panel not ready yet ,  try again in a moment")
		end
	end)
	do
		local fg = {running = false}

		function fg.panel()
			if fg.pnl and fg.pnl.Parent then return fg.pnl end
			local Pk = _cs.nvPop
			local W, H = 320, 380
			local pnl = makeFloatingPanel(W, H, 0.5, 0.45)
			pnl.Name = "FriendGroupsPanel"
			local bar = makePanelTitleBar(pnl, "FRIEND GROUPS", function() pnl.Visible = false end)
			if _cs and _cs.makePanelDraggable then _cs.makePanelDraggable(pnl, bar) end
			local head = Pk.group(pnl, 18, 50, W - 36, 52)
			Pk.tile(head, "people", 11, 11, Pk.TINT.gray)
			fg.title = Pk.text(head, "Looking for friends", Enum.Font.GothamBold, 13, C.TEXT, 52, 9, W - 36 - 64, 16)
			fg.status = Pk.text(head, "Starting", Enum.Font.GothamMedium, 11, Pk.SUBTLE, 52, 27, W - 36 - 64, 14)
			local list = createInstance("ScrollingFrame", {
				Parent = pnl,
				Name = "Groups",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 152,
				Position = UDim2.fromOffset(18, 112),
				Size = UDim2.new(1, -36, 1, -126),
				ScrollBarThickness = 0,
				CanvasSize = UDim2.new(),
			})
			pcall(function() list.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
			local layout = createInstance("UIListLayout", { Parent = list, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
			fg.pnl, fg.list, fg.W = pnl, list, W
			pcall(function() _nvL.applyThemeTo(pnl) end)
			return pnl
		end

		function fg.clear()
			for _, c in fg.list:GetChildren() do
				if c:IsA("GuiObject") then c:Destroy() end
			end
		end

		function fg.card(n, group)
			local Pk = _cs.nvPop
			local w = fg.W - 36
			local ROW = 38
			local card = Pk.group(fg.list, 0, 0, w, 50 + #group * ROW + 6)
			card.LayoutOrder = n
			Pk.text(card, "Group " .. n, Enum.Font.GothamBold, 13, C.TEXT, 16, 12, w - 120, 16)
			Pk.text(card, #group .. " friends together", Enum.Font.GothamMedium, 11, Pk.SUBTLE, 16, 29, w - 32, 14)
			Pk.line(card, 16, 49, w - 32)
			for i, p in group do
				local y = 50 + (i - 1) * ROW + 3
				local face = createInstance("ImageLabel", {
					Parent = card,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ZIndex = 156,
					Position = UDim2.fromOffset(16, y + 4),
					Size = UDim2.fromOffset(28, 28),
					Image = "",
				})
				Pk.round(face)
				local ring = createInstance("UIStroke", {
					Parent = face,
					Color = Color3.new(1, 1, 1),
					Transparency = 0.86,
					Thickness = 1,
				})
				pcall(function() _G._nv_setThumb(face, p.UserId, "AvatarHeadShot", 48) end)
				Pk.text(card, p.DisplayName, Enum.Font.GothamBold, 12, C.TEXT, 54, y + 4, w - 70, 15)
				Pk.text(card, "@" .. p.Name, Enum.Font.GothamMedium, 11, Pk.SUBTLE, 54, y + 19, w - 70, 14)
			end
			return card
		end

		function fg.empty(text)
			local Pk = _cs.nvPop
			local holder = Pk.group(fg.list, 0, 0, fg.W - 36, 96)
			local i = Pk.icon(holder, "people", 24, (fg.W - 36) / 2 - 12, 20, Pk.SUBTLE)
			i.ZIndex = 157
			Pk.text(holder, text, Enum.Font.GothamMedium, 12, Pk.SUBTLE, 0, 56, fg.W - 36, 16, Enum.TextXAlignment.Center)
		end

		reg("findfriendgroups", "Find groups of friends in the server", "", function()
			local pnl = fg.panel()
			pnl.Visible = true
			if fg.running then return end
			fg.running = true
			fg.clear()
			fg.title.Text = "Looking for friends"
			task.spawn(function()
				local serverPlayers = players:GetPlayers()
				local graph, seen, groups = {}, {}, {}
				for _, p in serverPlayers do graph[p] = {} end
				local total = #serverPlayers * (#serverPlayers - 1) / 2
				local done = 0
				fg.status.Text = "Checking " .. total .. " pairs"
				for i = 1, #serverPlayers do
					for j = i + 1, #serverPlayers do
						local p1, p2 = serverPlayers[i], serverPlayers[j]
						local ok, isFriends = false, false
						local resolved = false
						task.spawn(function()
							ok, isFriends = pcall(function()
								return p1:IsFriendsWithAsync(p2.UserId)
							end)
							resolved = true
						end)
						local t0 = tick()
						repeat task.wait(0.05) until resolved or (tick() - t0 >= 3)
						if ok and isFriends then
							table.insert(graph[p1], p2)
							table.insert(graph[p2], p1)
						end
						done = done + 1
						if fg.status.Parent then fg.status.Text = "Checked " .. done .. " of " .. total .. " pairs" end
						task.wait()
					end
				end

				local function walk(player, group)
					seen[player] = true
					table.insert(group, player)
					for _, other in graph[player] do
						if not seen[other] then walk(other, group) end
					end
				end
				for _, p in serverPlayers do
					if not seen[p] then
						local group = {}
						walk(p, group)
						if #group >= 2 then table.insert(groups, group) end
					end
				end

				fg.running = false
				if not (fg.pnl and fg.pnl.Parent) then return end
				fg.clear()
				if #groups == 0 then
					fg.title.Text = "No friend groups"
					fg.status.Text = "Nobody here is friends with each other"
					fg.empty("No friend groups in this server")
				else
					table.sort(groups, function(a, b) return #a > #b end)
					fg.title.Text = #groups == 1 and "1 friend group" or (#groups .. " friend groups")
					fg.status.Text = "Checked " .. #serverPlayers .. " players"
					for n, group in groups do fg.card(n, group) end
				end
				if _G._nv_reveal then pcall(_G._nv_reveal, fg.list, 0, 8) end
			end)
		end)
	end
	reg("gravity",    "Set workspace gravity",        "<n>", {"grav"}, function(a)
		local v = tonumber(a[2])
		if v then workspace.Gravity = v ; _nvL.notify("Gravity", "Set to " .. v) end
	end)
	reg("nogravity",  "Remove gravity (float)",       "", {"ng"},    function()
		workspace.Gravity = 0 ; _nvL.notify("Gravity", "Removed")
	end)
	reg("resetgravity","Restore default gravity",     "", {"rg"},    function()
		workspace.Gravity = 196.2 ; _nvL.notify("Gravity", "Restored")
	end)
	reg("ping",       "Show your current ping",       "",    function()
		_nvL.notify("Ping", _nvL.getClientPingMs() .. " ms")
	end)
	reg("fps",        "Show current framerate",       "",    function()
		local fps = math.round(1 / runService.RenderStepped:Wait())
		_nvL.notify("FPS", tostring(fps) .. " fps")
	end)
	reg("age",        "Show a player's account age",  "<p>", function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then return end
		for _, p in targets do
			local accountAge = p.AccountAge
			local t = os.date("*t", os.time())
			t.day = t.day - accountAge
			local created = os.date("%d/%m/%y", os.time(t))
			_nvL.notify("Age", p.Name .. ": " .. accountAge .. " days (" .. created .. ")")
		end
	end)
	reg("volume",     "Set master volume (0-10)",     "<n>", function(a)
		local v = tonumber(a[2])
		if not v or v < 0 or v > 10 then _nvL.notify("Volume", "Enter a number 0 to 10") ; return end
		local us = UserSettings()
		us:GetService("UserGameSettings").MasterVolume = v / 10
		_nvL.notify("Volume", "Set to " .. v)
	end)
	do
	local _unlockcamSaved = {}
	local _unlockcamConns = {}
	local function applyUnlockCam()
		_nvL.lp.CameraMode = Enum.CameraMode.Classic
		_nvL.lp.CameraMinZoomDistance = 0.5
		_nvL.lp.CameraMaxZoomDistance = math.huge
	end
	local function startUnlockCam()
		if _unlockcamConns[1] then _nvL.notify("UnlockCam", "Already active"); return end
		_unlockcamSaved.mode = _nvL.lp.CameraMode
		_unlockcamSaved.max = _nvL.lp.CameraMaxZoomDistance
		_unlockcamSaved.min = _nvL.lp.CameraMinZoomDistance
		applyUnlockCam()
		_unlockcamConns[1] = _nvL.lp:GetPropertyChangedSignal("CameraMode"):Connect(function()
			if _nvL.lp.CameraMode == Enum.CameraMode.LockFirstPerson then
				_nvL.lp.CameraMode = Enum.CameraMode.Classic
			end
		end)
		_unlockcamConns[2] = _nvL.lp:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(function()
			if _nvL.lp.CameraMaxZoomDistance ~= math.huge then
				_nvL.lp.CameraMaxZoomDistance = math.huge
			end
		end)
		_unlockcamConns[3] = _nvL.lp:GetPropertyChangedSignal("CameraMinZoomDistance"):Connect(function()
			if _nvL.lp.CameraMinZoomDistance ~= 0.5 then
				_nvL.lp.CameraMinZoomDistance = 0.5
			end
		end)
		_unlockcamConns[4] = _nvL.lp.CharacterAdded:Connect(function()
			task.wait(0.1)
			if _unlockcamConns[1] then applyUnlockCam() end
		end)
		_nvL.notify("UnlockCam", "Enabled")
	end
	local function stopUnlockCam()
		for i, c in _unlockcamConns do
			c:Disconnect()
			_unlockcamConns[i] = nil
		end
		if _unlockcamSaved.mode then _nvL.lp.CameraMode = _unlockcamSaved.mode end
		if _unlockcamSaved.max then _nvL.lp.CameraMaxZoomDistance = _unlockcamSaved.max end
		if _unlockcamSaved.min then _nvL.lp.CameraMinZoomDistance = _unlockcamSaved.min end
		_unlockcamSaved = {}
		_nvL.notify("UnlockCam", "Disabled")
	end
	reg("unlockcam", "Bypass forced first person and zoom limits", "", {"unlockcamera"}, function()
		startUnlockCam()
	end)
	reg("ununlockcam", "Stop unlock camera", "", {"uuc"}, function()
		stopUnlockCam()
	end)
	end
	local _plasticSaved = {}
	reg("plastic",    "Set all parts to Plastic (FPS boost)", "", {"plas"}, function()
		_plasticSaved = {}
		local count = 0
		for _, v in workspace:GetDescendants() do
			if v:IsA("Part") and v.Material ~= Enum.Material.Plastic then
				_plasticSaved[v] = v.Material
				v.Material = Enum.Material.Plastic
				count = count + 1
			end
		end
		_nvL.notify("Plastic", count .. " parts changed")
	end)
	reg("unplastic",  "Restore original materials", "", {"uplas"}, function()
		local count = 0
		for part, mat in _plasticSaved do
			pcall(function() part.Material = mat end)
			count = count + 1
		end
		_plasticSaved = {}
		_nvL.notify("Plastic", "Restored " .. count .. " parts")
	end)
	local _untexSaved = {}
	reg("untexturebp", "Remove all textures/decals from workspace parts", "", function()
		_untexSaved = {}
		local removed = 0
		for _, v in workspace:GetDescendants() do
			if v:IsA("Texture") or v:IsA("Decal") then
				local saved = { inst = v, parent = v.Parent, name = v.Name }
				pcall(function() saved.face = v.Face end)
				_untexSaved[#_untexSaved + 1] = saved
				v.Parent = nil
				removed = removed + 1
			elseif v:IsA("BasePart") and v.TextureID ~= nil and v.TextureID ~= "" then
				_untexSaved[#_untexSaved + 1] = { inst = v, prop = "TextureID", val = v.TextureID }
				pcall(function() v.TextureID = "" end)
				removed = removed + 1
			elseif v:IsA("SpecialMesh") and v.TextureId ~= "" then
				_untexSaved[#_untexSaved + 1] = { inst = v, prop = "TextureId", val = v.TextureId }
				pcall(function() v.TextureId = "" end)
				removed = removed + 1
			end
		end
		_nvL.notify("UntextureBP", removed .. " textures removed")
	end)
	reg("texturebp", "Restore textures removed by untexturebp", "", function()
		local restored = 0
		for _, s in _untexSaved do
			pcall(function()
				if s.parent then
					s.inst.Parent = s.parent
				elseif s.prop then
					s.inst[s.prop] = s.val
				end
				restored = restored + 1
			end)
		end
		_untexSaved = {}
		_nvL.notify("UntextureBP", "Restored " .. restored .. " textures")
	end)
	local _fbSaved = {}
	reg("fullbright", "Maximize all light ranges",    "",        function()
		_fbSaved = {}
		local lighting = game:GetService("Lighting")
		lighting.GlobalShadows = false
		for _, v in game:GetDescendants() do
			if v:IsA("PointLight") or v:IsA("SurfaceLight") or v:IsA("SpotLight") then
				_fbSaved[v] = {range = v.Range, enabled = v.Enabled}
				v.Enabled = true ; v.Range = 999
			end
		end
		_nvL.notify("Fullbright", "On")
	end)
	reg("nofullbright","Restore original lighting",   "",        function()
		game:GetService("Lighting").GlobalShadows = true
		for light, data in _fbSaved do
			pcall(function() light.Range = data.range ; light.Enabled = data.enabled end)
		end
		_fbSaved = {}
		_nvL.notify("Fullbright", "Off")
	end)
	local _nlParents = {}
	reg("nolights",   "Remove all in-world lights",   "",        function()
		_nlParents = {}
		for _, v in game:GetDescendants() do
			if v:IsA("PointLight") or v:IsA("SurfaceLight") or v:IsA("SpotLight") then
				_nlParents[v] = v.Parent
				v.Parent = nil
			end
		end
		_nvL.notify("Lights", "All lights removed")
	end)
	reg("lights",     "Restore removed lights",       "",        function()
		for light, parent in _nlParents do
			pcall(function() light.Parent = parent end)
		end
		_nlParents = {}
		_nvL.notify("Lights", "Restored")
	end)
	reg("whisper",    "Whisper to a player in chat",  "<p> <s>", {"wh2"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local msg = table.concat(a, " ", 3)
		if msg == "" then _nvL.notify("Whisper", "No message provided") ; return end
		local ok, remote = pcall(function()
			return game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest
		end)
		if ok and remote then
			for _, p in targets do
				remote:FireServer("/w " .. p.Name .. " " .. msg, "All")
			end
			_nvL.notify("Whisper", "Sent to " .. targets[1].Name)
		else
			_nvL.notify("Whisper", "Chat remote not found in this game")
		end
	end)
	reg("viewpart",    "Focus camera on a named part/model", "<s>", function(a)
		local name = table.concat(a, " ", 2):lower()
		if name == "" then _nvL.notify("ViewPart", "Provide a part name") ; return end
		local cam = workspace.CurrentCamera
		for _, obj in workspace:GetDescendants() do
			if obj.Name:lower() == name then
				if obj:IsA("BasePart") then
					cam.CameraSubject = obj ; _nvL.notify("ViewPart", "Viewing " .. obj.Name) ; return
				elseif obj:IsA("Model") or obj:IsA("Folder") then
					local part = obj:FindFirstChildWhichIsA("BasePart", true)
					if part then cam.CameraSubject = part ; _nvL.notify("ViewPart", "Viewing " .. obj.Name) ; return end
				end
			end
		end
		_nvL.notify("ViewPart", "No part found: " .. name)
	end)
	reg("unviewpart",  "Reset camera to your character",     "",       function()
		local cam = workspace.CurrentCamera
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
		_nvL.notify("ViewPart", "Reset")
	end)
	reg("droptools",   "Drop all tools from your backpack",  "", {"dt"},       function()
		local bp = _nvL.lp:FindFirstChildOfClass("Backpack")
		local char = _nvL.lp.Character
		local count = 0
		if char then
			for _, v in char:GetChildren() do
				if v:IsA("Tool") then v.Parent = bp ; count = count + 1 end
			end
		end
		if bp then
			for _, v in bp:GetChildren() do
				if v:IsA("Tool") then
					pcall(function() v.Parent = workspace end) ; count = count + 1
				end
			end
		end
		_nvL.notify("DropTools", "Dropped " .. count .. " tool(s)")
	end)
	reg("equiptools",  "Equip every tool from backpack",     "", {"et"},       function()
		local bp = _nvL.lp:FindFirstChildOfClass("Backpack")
		local char = _nvL.lp.Character
		if not bp or not char then return end
		local count = 0
		for _, v in bp:GetChildren() do
			if v:IsA("Tool") then v.Parent = char ; count = count + 1 end
		end
		_nvL.notify("EquipTools", "Equipped " .. count)
	end)
	reg("unequiptools","Unequip all held tools",              "", {"uet"},       function()
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:UnequipTools() end
		_nvL.notify("EquipTools", "Unequipped")
	end)
	reg("grabtools",   "Grab dropped tools from workspace",  "", {"gt"},       function()
		local bp = _nvL.lp:FindFirstChildOfClass("Backpack")
		if not bp then return end
		local count = 0
		for _, v in workspace:GetChildren() do
			if v:IsA("Tool") then v.Parent = bp ; count = count + 1 end
		end
		_nvL.notify("GrabTools", "Grabbed " .. count)
	end)
	local _autoGrabConn = nil
	reg("autograbtools","Auto-grab tools dropped into workspace", "",   function()
		if _autoGrabConn then _nvL.notify("AutoGrab", "Already active") ; return end
		local bp = _nvL.lp:FindFirstChildOfClass("Backpack")
		_autoGrabConn = workspace.ChildAdded:Connect(function(v)
			if v:IsA("Tool") and bp then v.Parent = bp end
		end)
		_nvL.notify("AutoGrab", "Enabled")
	end)
	reg("unautograbtools","Stop auto-grabbing tools",          "",      function()
		if _autoGrabConn then _autoGrabConn:Disconnect() ; _autoGrabConn = nil end
		_nvL.notify("AutoGrab", "Disabled")
	end)
	reg("btools", "Give client building tools. Does not replicate.", "", {"bt"}, function()
		local bp = _nvL.lp:FindFirstChildWhichIsA("Backpack")
		if not bp then _nvL.notify("Btools", "No backpack"); return end
		local given = 0
		local kinds = {
			{3, "Clone"},
			{4, "Hammer"},
		}
		for _, kind in kinds do
			local ok = pcall(function()
				local tool = createInstance("HopperBin", { BinType = kind[1], Name = kind[2], Parent = bp })
			end)
			if ok then given = given + 1 end
		end
		if given > 0 then
			_nvL.notify("Btools", "Gave Clone and Hammer")
		else
			_nvL.notify("Btools", "Failed to create btools")
		end
	end)
	do
	local _noeffectSaved = {}
	reg("noeffect",    "Disable all post-processing effects", "", {"nfx"},       function()
		local lighting = game:GetService("Lighting")
		for _, v in lighting:GetDescendants() do
			if v:IsA("PostEffect") then
				_noeffectSaved[v] = v.Enabled ; v.Enabled = false
			elseif v:IsA("Atmosphere") then
				_noeffectSaved[v] = {v.Density, v.Haze, v.Glare}
				v.Density = 0 ; v.Haze = 0 ; v.Glare = 0
			end
		end
		local cam = workspace.CurrentCamera
		if cam then
			for _, v in cam:GetDescendants() do
				if v:IsA("PostEffect") then _noeffectSaved[v] = v.Enabled ; v.Enabled = false end
			end
		end
		_nvL.notify("NoEffect", "Effects disabled")
	end)
	local _loopNoEffectConn = nil
	reg("loopnoeffect","Keep post-processing effects disabled","",      function()
		if _loopNoEffectConn then _nvL.notify("LoopNoEffect", "Already active") ; return end
		_loopNoEffectConn = runService.RenderStepped:Connect(function()
			local lighting = game:GetService("Lighting")
			for _, v in lighting:GetDescendants() do
				if v:IsA("PostEffect") and v.Enabled then v.Enabled = false end
				if v:IsA("Atmosphere") then v.Density = 0 ; v.Haze = 0 ; v.Glare = 0 end
			end
		end)
		_nvL.notify("LoopNoEffect", "Enabled")
	end)
	reg("unloopnoeffect","Stop loop disabling effects",        "",      function()
		if _loopNoEffectConn then _loopNoEffectConn:Disconnect() ; _loopNoEffectConn = nil end
		for inst, saved in _noeffectSaved do
			pcall(function()
				if type(saved) == "table" then
					inst.Density = saved[1] ; inst.Haze = saved[2] ; inst.Glare = saved[3]
				else
					inst.Enabled = saved
				end
			end)
		end
		_noeffectSaved = {}
		_nvL.notify("LoopNoEffect", "Disabled")
	end)
	end
	do
	local _fogSaved = {}
	reg("nofog",       "Remove all fog from the game",        "", {"nf"},       function()
		local lighting = game:GetService("Lighting")
		_fogSaved = {FogEnd = lighting.FogEnd, FogStart = lighting.FogStart}
		lighting.FogEnd = 786543 ; lighting.FogStart = 0
		_nvL.notify("NoFog", "Fog removed")
	end)
	local _loopNofogConn = nil
	reg("loopnofog",   "Keep fog removed",                    "",       function()
		if _loopNofogConn then _nvL.notify("LoopNoFog", "Already active") ; return end
		local lighting = game:GetService("Lighting")
		_loopNofogConn = runService.RenderStepped:Connect(function()
			if lighting.FogEnd ~= 786543 then lighting.FogEnd = 786543 end
			if lighting.FogStart ~= 0 then lighting.FogStart = 0 end
		end)
		_nvL.notify("LoopNoFog", "Enabled")
	end)
	reg("unloopnofog", "Restore fog",                         "",       function()
		if _loopNofogConn then _loopNofogConn:Disconnect() ; _loopNofogConn = nil end
		local lighting = game:GetService("Lighting")
		if _fogSaved.FogEnd then lighting.FogEnd = _fogSaved.FogEnd end
		if _fogSaved.FogStart then lighting.FogStart = _fogSaved.FogStart end
		_fogSaved = {}
		_nvL.notify("LoopNoFog", "Disabled")
	end)
	end
	reg("gamma",       "Set lighting exposure/gamma",         "<n>",    function(a)
		local v = tonumber(a[2]) or 0
		game:GetService("Lighting").ExposureCompensation = v
		_nvL.notify("Gamma", "Set to " .. v)
	end)
	do
	local _loopGammaConn = nil ; local _loopGammaVal = 0
	reg("loopgamma",   "Lock lighting exposure value",        "<n>",    function(a)
		_loopGammaVal = tonumber(a[2]) or 0
		if _loopGammaConn then _loopGammaConn:Disconnect() end
		local lighting = game:GetService("Lighting")
		lighting.ExposureCompensation = _loopGammaVal
		_loopGammaConn = lighting:GetPropertyChangedSignal("ExposureCompensation"):Connect(function()
			if lighting.ExposureCompensation ~= _loopGammaVal then
				lighting.ExposureCompensation = _loopGammaVal
			end
		end)
		_nvL.notify("LoopGamma", "Locked at " .. _loopGammaVal)
	end)
	reg("unloopgamma", "Unlock looped gamma",                 "",       function()
		if _loopGammaConn then _loopGammaConn:Disconnect() ; _loopGammaConn = nil end
		_nvL.notify("LoopGamma", "Unlocked")
	end)
	end
	reg("brightness",  "Set lighting brightness",             "<n>",    function(a)
		local v = tonumber(a[2])
		if not v then _nvL.notify("Brightness", "Enter a number") ; return end
		game:GetService("Lighting").Brightness = v
		_nvL.notify("Brightness", "Set to " .. v)
	end)
	do
	local _loopBrightnessConn = nil ; local _loopBrightnessVal = 1
	reg("loopbrightness","Lock lighting brightness",          "<n>",    function(a)
		_loopBrightnessVal = tonumber(a[2]) or 1
		if _loopBrightnessConn then _loopBrightnessConn:Disconnect() end
		local lighting = game:GetService("Lighting")
		lighting.Brightness = _loopBrightnessVal
		_loopBrightnessConn = lighting:GetPropertyChangedSignal("Brightness"):Connect(function()
			if lighting.Brightness ~= _loopBrightnessVal then
				lighting.Brightness = _loopBrightnessVal
			end
		end)
		_nvL.notify("LoopBrightness", "Locked at " .. _loopBrightnessVal)
	end)
	reg("unloopbrightness","Unlock looped brightness",        "",       function()
		if _loopBrightnessConn then _loopBrightnessConn:Disconnect() ; _loopBrightnessConn = nil end
		_nvL.notify("LoopBrightness", "Unlocked")
	end)
	end
	reg("globalshadows",  "Enable global shadows",            "", {"gs"},       function()
		game:GetService("Lighting").GlobalShadows = true
		_nvL.notify("Shadows", "Enabled")
	end)
	reg("unglobalshadows","Disable global shadows",           "", {"ugs"},       function()
		game:GetService("Lighting").GlobalShadows = false
		_nvL.notify("Shadows", "Disabled")
	end)
	do
	local SKY_FACES = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
	local _sky = { url = nil, skies = {}, atmos = {}, conns = {} }

	local function skyImageFromUrl(url)
		local ok, body = pcall(function() return game:HttpGet(url) end)
		if not ok or type(body) ~= "string" then return nil, "Could not download that image" end
		local ext
		if body:sub(1, 8) == "\137PNG\r\n\26\n" then ext = "png"
		elseif body:sub(1, 3) == "\255\216\255" then ext = "jpg"
		else return nil, "That link isn't a PNG or JPG image" end
		if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
			return nil, "Your executor can't load images from links"
		end
		local h = 0
		for i = 1, #url do h = (h * 31 + url:byte(i)) % 4294967296 end
		local path = "Novoline/skybox/" .. string.format("%08x", h) .. "." .. ext
		local asset
		pcall(function()
			if isfolder and not isfolder("Novoline") and makefolder then makefolder("Novoline") end
			if isfolder and not isfolder("Novoline/skybox") and makefolder then makefolder("Novoline/skybox") end
			writefile(path, body)
			asset = getcustomasset(path)
		end)
		if type(asset) ~= "string" or asset == "" then return nil, "Could not load that image" end
		return asset
	end

	local function skyImageFromInput(input)
		input = tostring(input):match("^%s*(.-)%s*$")
		if input:match("^https?://") then return skyImageFromUrl(input) end
		if input:match("^rbxasset") or input:match("^rbxthumb://") then return input end
		local id = input:match("%d+")
		if not id then return nil, "Enter an image ID or an image link" end
		local okObj, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		local obj = okObj and type(objs) == "table" and objs[1]
		if obj and (obj:IsA("Decal") or obj:IsA("Texture")) and obj.Texture ~= "" then
			return obj.Texture
		end
		return "rbxassetid://" .. id
	end

	local function skyRemember(sky, created)
		if _sky.skies[sky] then return end
		local saved = { _created = created }
		for _, f in SKY_FACES do saved[f] = sky[f] end
		_sky.skies[sky] = saved
	end

	local function skyPaint(sky)
		skyRemember(sky, false)
		for _, f in SKY_FACES do
			if sky[f] ~= _sky.url then sky[f] = _sky.url end
		end
		_sky.conns[#_sky.conns + 1] = sky.Changed:Connect(function(prop)
			if _sky.url and table.find(SKY_FACES, prop) and sky[prop] ~= _sky.url then
				sky[prop] = _sky.url
			end
		end)
	end

	reg("skybox",      "Replace the skybox with an image ID or link",  "<id|url>",  function(a)
		local input = a[2] and table.concat(a, " ", 2)
		if not input then _nvL.notify("Skybox", "Usage: skybox <image id or link>") ; return end
		if input:match("^https?://") then _nvL.notify("Skybox", "Downloading image", 2) end
		local url, err = skyImageFromInput(input)
		if not url then _nvL.notify("Skybox", err) ; return false end

		for _, c in _sky.conns do c:Disconnect() end
		_sky.conns = {}
		_sky.url = url

		local lighting = game:GetService("Lighting")
		local found = false
		for _, ch in lighting:GetChildren() do
			if ch:IsA("Sky") then found = true ; skyPaint(ch) end
		end
		if not found then
			local sky = createInstance("Sky", { Parent = lighting })
			skyRemember(sky, true)
			skyPaint(sky)
		end
		for _, ch in lighting:GetChildren() do
			if ch:IsA("Atmosphere") and not _sky.atmos[ch] then
				_sky.atmos[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
				ch.Density, ch.Haze, ch.Glare = 0, 0, 0
			end
		end
		_sky.conns[#_sky.conns + 1] = lighting.ChildAdded:Connect(function(ch)
			if not _sky.url then return end
			if ch:IsA("Sky") then
				task.defer(skyPaint, ch)
			elseif ch:IsA("Atmosphere") and not _sky.atmos[ch] then
				_sky.atmos[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
				ch.Density, ch.Haze, ch.Glare = 0, 0, 0
			end
		end)
		_nvL.notify("Skybox", "Applied")
	end)
	reg("unskybox",    "Restore the original skybox",          "",       function()
		if not _sky.url then _nvL.notify("Skybox", "No skybox active") ; return end
		_sky.url = nil
		for _, c in _sky.conns do c:Disconnect() end
		_sky.conns = {}
		for sky, saved in _sky.skies do
			if sky.Parent then
				if saved._created then
					sky:Destroy()
				else
					for _, f in SKY_FACES do sky[f] = saved[f] end
				end
			end
		end
		for atm, saved in _sky.atmos do
			if atm.Parent then
				atm.Density, atm.Haze, atm.Glare = saved.Density, saved.Haze, saved.Glare
			end
		end
		_sky.skies, _sky.atmos = {}, {}
		_nvL.notify("Skybox", "Restored")
	end)
	end
	reg("copyname",    "Copy a player's username to clipboard","<p>", {"cn"},   function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		setclipboard(targets[1].Name)
		_nvL.notify("CopyName", "Copied: " .. targets[1].Name)
	end)
	reg("copyid",      "Copy a player's UserID to clipboard", "<p>", {"cid"},   function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		setclipboard(tostring(targets[1].UserId))
		_nvL.notify("CopyID", "Copied: " .. targets[1].UserId)
	end)
	reg("switchteam",  "Switch your team (client-side)",     "<s>", {"team"}, function(a)
		local name = table.concat(a, " ", 2):lower()
		local teams = game:GetService("Teams")
		local found
		for _, t in teams:GetTeams() do
			if t.Name:lower():find(name) then found = t ; break end
		end
		if not found then _nvL.notify("SwitchTeam", "Team not found") ; return end
		local root = _nvL.lp.Character and _nvL.lp.Character:FindFirstChild("HumanoidRootPart")
		if root then
			for _, v in workspace:GetDescendants() do
				if v:IsA("SpawnLocation") and v.BrickColor == found.TeamColor then
					pcall(firetouchinterest, v, root, 0)
					pcall(firetouchinterest, v, root, 1)
					break
				end
			end
		end
		task.wait(0.1)
		_nvL.notify("SwitchTeam", _nvL.lp.Team == found and "Joined " .. found.Name or "Could not join " .. found.Name)
	end)
	reg("nosales",     "Disable purchase prompt popups",      "", {"ns"},       function()
		pcall(function()
			game:GetService("CoreGui").PurchasePrompt.Enabled = false
		end)
		_nvL.notify("NoSales", "Purchase prompts disabled")
	end)
	local _inviscamSaved = {}
	reg("inviscam",    "See through walls (InvisiCam mode)",  "", {"ic"},       function()
		_inviscamSaved.zoom = _nvL.lp.CameraMaxZoomDistance
		_inviscamSaved.mode = _nvL.lp.DevCameraOcclusionMode
		_nvL.lp.CameraMaxZoomDistance = 600
		_nvL.lp.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
		_nvL.notify("InvisCam", "Enabled")
	end)
	reg("uninviscam",  "Restore camera from InvisiCam",       "", {"uic"},       function()
		if _inviscamSaved.zoom then _nvL.lp.CameraMaxZoomDistance = _inviscamSaved.zoom end
		if _inviscamSaved.mode then _nvL.lp.DevCameraOcclusionMode = _inviscamSaved.mode end
		_inviscamSaved = {}
		_nvL.notify("InvisCam", "Disabled")
	end)
	reg("maxzoom",     "Set max camera zoom distance",        "<n>", {"mz"},    function(a)
		local v = tonumber(a[2]) or 128
		_nvL.lp.CameraMaxZoomDistance = v
		_nvL.notify("MaxZoom", "Set to " .. v)
	end)
	reg("time",       "Set lighting time",            "<s>", {"t"}, function(a)
		local times = { day=14, night=0, dawn=6, noon=14, sunset=18 }
		local v = tonumber(a[2]) or times[(a[2] or ""):lower()]
		if not v then _nvL.notify("Time", "Use: day, night, dawn, or a number 0-24") ; return end
		game:GetService("Lighting").ClockTime = v
		_nvL.notify("Time", "Set to " .. tostring(a[2]))
	end)
	reg("day",        "Set time to day",              "",    function()
		game:GetService("Lighting").ClockTime = 14 ; _nvL.notify("Time", "Day")
	end)
	reg("night",      "Set time to night",            "",    function()
		game:GetService("Lighting").ClockTime = 0 ; _nvL.notify("Time", "Night")
	end)
	reg("serverinfo", "Show server info",             "", {"sinfo", "info"},    function()
		local plrs = game:GetService("Players")
		local info = ("JobID: %s | Players: %d/%d | PlaceID: %d"):format(
			tostring(game.JobId):sub(1,8) .. "...",
			#plrs:GetPlayers(),
			plrs.MaxPlayers,
			game.PlaceId
		)
		_nvL.notify("Server Info", info)
	end)
	reg("position",   "Show your current position",  "", {"pos"},    function()
		local root = _nvL.lp.Character and _nvL.lp.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local p = root.Position
		local str = ("%.1f, %.1f, %.1f"):format(p.X, p.Y, p.Z)
		_nvL.notify("Position", str)
		setclipboard(str)
	end)
	reg("copycoords", "Copy current xyz and cframe", "", {"copycoord", "coords", "copycframe"}, function()
		local root = _nvL.lp.Character and _nvL.lp.Character:FindFirstChild("HumanoidRootPart")
		if not root then _nvL.notify("Coords", "No character found") ; return end
		local p = root.Position
		local xyz = ("%.3f, %.3f, %.3f"):format(p.X, p.Y, p.Z)
		local cb = setclipboard or toclipboard
		if cb then
			pcall(cb, xyz)
			_nvL.notify("Coords", "Copied: " .. xyz)
		else
			_nvL.notify("Coords", "Clipboard not supported on this executor")
		end
	end)
	local _selfLight = nil
	reg("light",      "Attach a light to yourself",  "<n>", {"li"}, function(a)
		local char = _nvL.lp.Character ; if not char then return end
		local root = char:FindFirstChild("HumanoidRootPart") ; if not root then return end
		if _selfLight then _selfLight:Destroy() end
		local pl = createInstance("PointLight", {
			Parent = root,
			Range = 30,
			Brightness = tonumber(a[2]) or 5,
			Shadows = true,
		})
		_selfLight = pl
		_nvL.notify("Light", "Enabled")
	end)
	reg("unlight",    "Remove your attached light",  "", {"uli"},    function()
		if _selfLight then _selfLight:Destroy() ; _selfLight = nil end
		_nvL.notify("Light", "Disabled")
	end)
	reg("r", "repeat last command", "", function()
		local last = _G._nv_lastGameCmd
		if last and last ~= "" then
			_nvL.execCmd(last, false)
		end
	end)
	reg("clearprofiles", "Delete every saved Novoline profile", "", {"cpf"}, function()
		_nv_profileStore.data = { version = 1, order = {}, profiles = {} }
		_nv_profileStore:save()
		_nvL.notify("Profiles", "All profiles cleared")
	end)
	reg("autoexecute", "Toggle a command on/off the auto-run list", "<s>", {"ae"}, function(parts)
		local sub = parts[2]

		if not sub then
			if #_nvL._nv_autoexec == 0 then
				_nvL.notify("Autoexecute", "Nothing queued")
			else
				_nvL.notify("Autoexecute", table.concat(_nvL._nv_autoexec, ", "))
			end
			return
		end

		if sub:lower() == "remove" and parts[3] then
			local target = table.concat(parts, " ", 3)
			for i, v in _nvL._nv_autoexec do
				if v:lower() == target:lower() then
					table.remove(_nvL._nv_autoexec, i)
					saveAutoExec()
					_nvL.notify("Autoexecute", "Removed: " .. target)
					return
				end
			end
			_nvL.notify("Autoexecute", "Not found: " .. target)
			return
		end

		local cmd = table.concat(parts, " ", 2)
		for i, v in _nvL._nv_autoexec do
			if v:lower() == cmd:lower() then
				table.remove(_nvL._nv_autoexec, i)
				saveAutoExec()
				_nvL.notify("Autoexecute", "Removed: " .. cmd)
				return
			end
		end
		_nvL._nv_autoexec[#_nvL._nv_autoexec+1] = cmd
		saveAutoExec()
		_nvL.notify("Autoexecute", "Added: " .. cmd)
	end)
	do
		reg("firework", "Launch into the air spinning like a firework then explode and reset", "", function()
			local char = _nvL.lp.Character
			if not char then return end
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then return end

			hum.PlatformStand = true

			local spinPart = createInstance("Part", {
				Anchored = false,
				CanCollide = false,
				Transparency = 1,
				Size = Vector3.new(1, 1, 1),
				CFrame = root.CFrame,
				Parent = workspace,
			})
			local bav = createInstance("BodyAngularVelocity", { MaxTorque = Vector3.new(0, math.huge, 0), AngularVelocity = Vector3.new(0, 160, 0), Parent = spinPart })
			local weld = createInstance("WeldConstraint", { Part0 = spinPart, Part1 = root, Parent = spinPart })

			local bv = createInstance("BodyVelocity", { MaxForce = Vector3.new(0, 1e5, 0), Velocity = Vector3.new(0, 80, 0), Parent = root })

			task.delay(0.3, function()
				if bv and bv.Parent then bv:Destroy() end
			end)

			local peakConn
			local exploded = false
			peakConn = runService.Heartbeat:Connect(function()
				if exploded then peakConn:Disconnect(); return end
				if not root or not root.Parent then peakConn:Disconnect(); return end
				if root.AssemblyLinearVelocity.Y <= 0 then
					exploded = true
					peakConn:Disconnect()

					local origin = root.Position

					for _, part in char:GetDescendants() do
						if part:IsA("BasePart") and not part.Anchored then
							pcall(function()
								local dir = (part.Position - origin)
								if dir.Magnitude < 0.1 then
									dir = Vector3.new(math.random()-0.5, math.random()*0.5+0.3, math.random()-0.5)
								end
								dir = dir.Unit
								part.AssemblyLinearVelocity = dir * math.random(100, 160)
								part.AssemblyAngularVelocity = Vector3.new(math.random(-60,60), math.random(-60,60), math.random(-60,60))
							end)
						end
					end

					task.delay(0.1, function()
						if spinPart and spinPart.Parent then spinPart:Destroy() end
					end)

					task.delay(0.6, function()
						local h = char and char:FindFirstChildOfClass("Humanoid")
						if h then h.Health = 0 end
					end)
				end
			end)
		end)

	end
	reg("unraknet", "Disable RakNet desync", "", {"urk", "nord"}, function()
		if _G._nvRaknetSetEnable then pcall(_G._nvRaknetSetEnable, false, true) end
	end)
	do
		local _cfConn = nil
		reg("clickfling", "Click a player to fling them (SkidFling)", "", {"cf"}, function()
			if _cfConn then _nvL.notify("ClickFling", "Already active"); return end
			local mouse = _nvL.lp:GetMouse()
			_cfConn = mouse.Button1Down:Connect(function()
				local target = mouse.Target
				if target and target.Parent then
					local TargetPlayer = game:GetService("Players"):GetPlayerFromCharacter(target.Parent)
					if TargetPlayer and TargetPlayer ~= _nvL.lp then
						local Character = _nvL.lp.Character
						local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
						local RootPart = Humanoid and Humanoid.RootPart
						local TCharacter = TargetPlayer.Character
						local THumanoid = TCharacter and TCharacter:FindFirstChildOfClass("Humanoid")
						local TRootPart = THumanoid and THumanoid.RootPart
						local THead = TCharacter and TCharacter:FindFirstChild("Head")

						if Character and Humanoid and RootPart and TRootPart then
							_nvL.notify("ClickFling", "SkidFlinging " .. TargetPlayer.Name)
							task.spawn(function()
								local flingPart = createInstance("Part", {
									Anchored = false,
									CanCollide = false,
									Transparency = 1,
									Size = Vector3.new(1, 1, 1),
									CFrame = RootPart.CFrame,
									Parent = workspace,
								})

								local flingWeld = createInstance("WeldConstraint", { Part0 = flingPart, Part1 = RootPart, Parent = flingPart })

								local function cleanupFlingPart()
									if flingPart then flingPart:Destroy(); flingPart = nil end
								end

								local cFlingOldPos = RootPart.CFrame
								if THead then workspace.CurrentCamera.CameraSubject = THead
								elseif TRootPart then workspace.CurrentCamera.CameraSubject = THumanoid end

								local BV = createInstance("BodyVelocity", { Parent = flingPart, Velocity = Vector3.new(0, 9e4, 0), MaxForce = Vector3.new(1/0, 1/0, 1/0) })

								local bAV = createInstance("BodyAngularVelocity", { Parent = flingPart, AngularVelocity = Vector3.new(0, 9e4, 0), MaxTorque = Vector3.new(1/0, 1/0, 1/0) })

								local function FPos(BasePart, Pos, Ang)
									local targetCFrame = CFrame.new(BasePart.Position) * Pos * Ang
									flingPart.CFrame = targetCFrame
									Character:SetPrimaryPartCFrame(targetCFrame)
									flingPart.Velocity = Vector3.new(0, 9e4, 0)
									flingPart.RotVelocity = Vector3.new(0, 9e4, 0)
								end

								local function SFBasePart(BasePart)
									local TimeToWait = 2
									local Time = tick()
									local Angle = 0
									repeat
										if RootPart and THumanoid then
											Angle = Angle + 100
											FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle),0,0))
											task.wait()
											FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle),0,0))
											task.wait()
											FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle),0,0))
											task.wait()
											FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle),0,0))
											task.wait()
										else
											break
										end
									until BasePart.Parent ~= TargetPlayer.Character or TargetPlayer.Parent ~= game:GetService("Players") or THumanoid.Sit or Humanoid.Health <= 0 or tick() > Time + TimeToWait
								end

								local OrgDestroyHeight = workspace.FallenPartsDestroyHeight
								workspace.FallenPartsDestroyHeight = 0/0
								Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

								if TRootPart then SFBasePart(TRootPart)
								elseif THead then SFBasePart(THead) end

								cleanupFlingPart()
								Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
								workspace.CurrentCamera.CameraSubject = Humanoid

								repeat
									RootPart.CFrame = cFlingOldPos * CFrame.new(0, .5, 0)
									Character:SetPrimaryPartCFrame(cFlingOldPos * CFrame.new(0, .5, 0))
									Humanoid:ChangeState("GettingUp")
									for _,x in Character:GetChildren() do
										if x:IsA("BasePart") then x.Velocity = Vector3.new(); x.RotVelocity = Vector3.new() end
									end
									task.wait()
								until (RootPart.Position - cFlingOldPos.p).Magnitude < 25

								workspace.FallenPartsDestroyHeight = OrgDestroyHeight
							end)
						end
					end
				end
			end)
			_nvL.notify("ClickFling", "Enabled ,  Click a player to fling")
		end)
		reg("unclickfling", "Disable clickfling", "", {"ucf"}, function()
			if _cfConn then pcall(function() _cfConn:Disconnect() end); _cfConn = nil end
			_nvL.notify("ClickFling", "Disabled")
		end)
	end
	reg("chatmute", "Mute a player in your chat", "<p>", {"cm"}, function(a)
		local targets = findPlayers(a[2] or "")
		if #targets == 0 then _nvL.notify("ChatMute", "Player not found"); return end
		local req = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
		req = req and req:FindFirstChild("MutePlayerRequest")
		if not req then _nvL.notify("ChatMute", "Legacy chat not found"); return end
		for _, plr in targets do
			if req then pcall(function() req:InvokeServer(plr.Name) end) end
			_nvL.notify("ChatMute", "Muted " .. plr.Name)
		end
	end)
	reg("unchatmute", "Unmute a player in your chat", "<p>", {"ucm"}, function(a)
		local targets = findPlayers(a[2] or "")
		if #targets == 0 then _nvL.notify("ChatMute", "Player not found"); return end
		local req = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
		req = req and req:FindFirstChild("UnMutePlayerRequest")
		if not req then _nvL.notify("ChatMute", "Legacy chat not found"); return end
		for _, plr in targets do
			if req then pcall(function() req:InvokeServer(plr.Name) end) end
			_nvL.notify("ChatMute", "Unmuted " .. plr.Name)
		end
	end)
	do
		local _hoverGui = nil
		local _hoverConn = nil
		reg("hoverinventory", "Show a player's inventory on hover", "", {"hi"}, function()
			if _hoverConn then _nvL.notify("HoverInv", "Already active"); return end
			local mouse = _nvL.lp:GetMouse()
			_hoverGui = createInstance("ScreenGui")
			_G._nv_stealthParent(_hoverGui)
			local label = createInstance("TextLabel", {
				Parent = _hoverGui,
				Size = UDim2.new(0, 200, 0, 40),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(26, 28, 38),
				TextColor3 = Color3.new(1, 1, 1),
				TextSize = 13,
				Font = font,
				Visible = false,
			})

			local corner = createInstance("UICorner", { Parent = label, CornerRadius = UDim.new(0, 10) })

			_hoverConn = runService.RenderStepped:Connect(function()
				local target = mouse.Target
				local found = false
				if target and target.Parent then
					local player = game:GetService("Players"):GetPlayerFromCharacter(target.Parent)
					if player and player ~= _nvL.lp and player:FindFirstChild("Backpack") then
						found = true
						label.Visible = true
						label.Position = UDim2.new(0, mouse.X + 15, 0, mouse.Y + 15)
						local items = {}
						for _, v in player.Backpack:GetChildren() do
							if v:IsA("Tool") then items[#items+1] = v.Name end
						end
						if player.Character then
							local eq = player.Character:FindFirstChildOfClass("Tool")
							if eq then items[#items+1] = eq.Name .. " (Equipped)" end
						end
						if #items == 0 then
							label.Text = " " .. player.Name .. "'s Inventory:\n [Empty]"
							label.Size = UDim2.new(0, 200, 0, 35)
						else
							local text = " " .. player.Name .. "'s Inventory:\n - " .. table.concat(items, "\n - ")
							label.Text = text
							label.Size = UDim2.new(0, 220, 0, 25 + (#items * 15))
						end
					end
				end
				if not found then label.Visible = false end
			end)
			_nvL.notify("HoverInv", "Enabled")
		end)
		reg("unhoverinventory", "Disable hoverinventory", "", {"uhi"}, function()
			if _hoverConn then pcall(function() _hoverConn:Disconnect() end); _hoverConn = nil end
			if _hoverGui then pcall(function() _hoverGui:Destroy() end); _hoverGui = nil end
			_nvL.notify("HoverInv", "Disabled")
		end)
	end
	local extra = {speed = 60, guis = {}, boxes = setmetatable({}, {__mode = "k"})}
	local function body()
		local char = _nvL.lp.Character
		return char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	end
	local function settle(char, spot)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		if not root then return end
		local held, started = 0, os.clock()
		while root.Parent and held < 0.5 and os.clock() - started < 4 do
			if (root.Position - spot.Position).Magnitude > 5 then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = spot
				held = 0
			else
				held += runService.Heartbeat:Wait()
			end
		end
	end
	local function copy(title, value)
		local cb = setclipboard or toclipboard
		if not cb then _nvL.notify(title, "Clipboard not supported on this executor") return end
		pcall(cb, tostring(value))
		_nvL.notify(title, "Copied: " .. tostring(value))
	end
	reg("antivoid", "Put you back on the ground when you fall into the void", "", {"av"}, function()
		if extra.void then _nvL.notify("AntiVoid", "Already on") return end
		local safe
		extra.void = runService.Heartbeat:Connect(function()
			local root, hum = body()
			if not (root and hum) then return end
			if hum.FloorMaterial ~= Enum.Material.Air then
				safe = root.CFrame
			elseif safe and root.Position.Y < workspace.FallenPartsDestroyHeight + 30 then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = safe + Vector3.new(0, 4, 0)
			end
		end)
		_nvL.notify("AntiVoid", "On")
	end)
	reg("unantivoid", "Stop antivoid", "", {"uav"}, function()
		if extra.void then extra.void:Disconnect() extra.void = nil end
		_nvL.notify("AntiVoid", "Off")
	end)
	reg("hitbox", "Enlarge player hitboxes on your screen", "<p> <n>", {"hb"}, function(a)
		local query, size = a[2], tonumber(a[3])
		if tonumber(query) and not size then query, size = "others", tonumber(query) end
		size = math.clamp(size or 10, 2, 50)
		local count = 0
		for _, p in findPlayers(query or "others") do
			local root = p ~= _nvL.lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				if not extra.boxes[root] then extra.boxes[root] = {root.Size, root.Transparency, root.CanCollide} end
				root.Size = Vector3.new(size, size, size)
				root.Transparency = 0.7
				root.CanCollide = false
				count += 1
			end
		end
		_nvL.notify("Hitbox", count > 0 and ("Size " .. size .. " on " .. count .. (count == 1 and " player" or " players")) or "No players found")
	end)
	reg("unhitbox", "Restore player hitboxes", "", {"unhb"}, function()
		for root, was in extra.boxes do
			if root.Parent then root.Size, root.Transparency, root.CanCollide = was[1], was[2], was[3] end
			extra.boxes[root] = nil
		end
		_nvL.notify("Hitbox", "Restored")
	end)
	reg("tweengoto", "Glide to a player", "<p>", {"tweento", "tgoto"}, function(a)
		local target = findPlayers(a[2] or "")[1]
		local goal = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		local root = body()
		if not (goal and root) then _nvL.notify("TweenGoto", "Player not found") return end
		if extra.glide then extra.glide:Cancel() end
		local seconds = math.max((goal.Position - root.Position).Magnitude / extra.speed, 0.1)
		extra.glide = tweenService:Create(root, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {CFrame = goal.CFrame})
		extra.glide:Play()
		_nvL.notify("TweenGoto", "Gliding to " .. target.DisplayName)
	end)
	reg("tweenspeed", "Set tweengoto speed in studs per second", "<n>", function(a)
		extra.speed = math.clamp(tonumber(a[2]) or 60, 5, 500)
		_nvL.notify("TweenGoto", "Speed " .. extra.speed)
	end)
	reg("hideguis", "Hide the game's own interface", "", {"hidegui"}, function()
		local gui = _nvL.lp:FindFirstChildOfClass("PlayerGui")
		local count = 0
		for _, g in gui and gui:GetChildren() or {} do
			if g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				extra.guis[#extra.guis + 1] = g
				count += 1
			end
		end
		_nvL.notify("Guis", "Hid " .. count)
	end)
	reg("showguis", "Show the game's interface again", "", {"showgui"}, function()
		for _, g in extra.guis do
			if g.Parent then g.Enabled = true end
		end
		extra.guis = {}
		_nvL.notify("Guis", "Shown")
	end)
	reg("norender", "Turn 3D rendering off to save FPS", "", function()
		runService:Set3dRenderingEnabled(false)
		_nvL.notify("Render", "3D rendering off")
	end)
	reg("render", "Turn 3D rendering back on", "", function()
		runService:Set3dRenderingEnabled(true)
		_nvL.notify("Render", "3D rendering on")
	end)
	reg("firstperson", "Lock the camera to first person", "", {"firstp", "fp"}, function()
		_nvL.lp.CameraMode = Enum.CameraMode.LockFirstPerson
		_nvL.notify("Camera", "First person")
	end)
	reg("thirdperson", "Unlock the camera from first person", "", {"thirdp"}, function()
		_nvL.lp.CameraMode = Enum.CameraMode.Classic
		_nvL.notify("Camera", "Third person")
	end)
	reg("anchor", "Freeze yourself in place", "", function()
		local root = body()
		if not root then _nvL.notify("Anchor", "No character found") return end
		root.Anchored = true
		_nvL.notify("Anchor", "Anchored")
	end)
	reg("unanchor", "Unfreeze yourself", "", function()
		local root = body()
		if not root then _nvL.notify("Anchor", "No character found") return end
		root.Anchored = false
		_nvL.notify("Anchor", "Released")
	end)
	reg("trip", "Fall over", "", function()
		local root, hum = body()
		if not (root and hum) then _nvL.notify("Trip", "No character found") return end
		hum:ChangeState(Enum.HumanoidStateType.FallingDown)
		root.AssemblyLinearVelocity = root.CFrame.LookVector * 30
	end)
	reg("maxslope", "Set the steepest slope you can walk up", "<n>", {"slope"}, function(a)
		local _, hum = body()
		if not hum then _nvL.notify("Slope", "No character found") return end
		hum.MaxSlopeAngle = math.clamp(tonumber(a[2]) or 89, 0, 89)
		_nvL.notify("Slope", "Max slope " .. hum.MaxSlopeAngle)
	end)
	reg("autoclick", "Click on a timer at your mouse position", "<n>", {"ac"}, function(a)
		local vim = game:GetService("VirtualInputManager")
		local input = game:GetService("UserInputService")
		local every = math.clamp(tonumber(a[2]) or 0.1, 0.05, 10)
		extra.click = (extra.click or 0) + 1
		local token = extra.click
		task.spawn(function()
			while extra.click == token do
				local at = input:GetMouseLocation()
				pcall(vim.SendMouseButtonEvent, vim, at.X, at.Y, 0, true, game, 1)
				pcall(vim.SendMouseButtonEvent, vim, at.X, at.Y, 0, false, game, 1)
				task.wait(every)
			end
		end)
		_nvL.notify("AutoClick", "Every " .. every .. "s")
	end)
	reg("unautoclick", "Stop autoclick", "", {"unac"}, function()
		extra.click = (extra.click or 0) + 1
		_nvL.notify("AutoClick", "Off")
	end)
	reg("autojump", "Jump again every time you land", "", {"aj"}, function()
		if extra.hop then _nvL.notify("AutoJump", "Already on") return end
		extra.hop = runService.Heartbeat:Connect(function()
			local _, hum = body()
			if hum and hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() ~= Enum.HumanoidStateType.Jumping then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
		_nvL.notify("AutoJump", "On")
	end)
	reg("unautojump", "Stop autojump", "", {"unaj"}, function()
		if extra.hop then extra.hop:Disconnect() extra.hop = nil end
		_nvL.notify("AutoJump", "Off")
	end)
	reg("lay", "Lie down", "", {"laydown"}, function()
		local root, hum = body()
		if not (root and hum) then _nvL.notify("Lay", "No character found") return end
		hum.Sit = true
		task.delay(0.1, function()
			if not root.Parent then return end
			root.CFrame = root.CFrame * CFrame.Angles(math.rad(90), 0, 0)
			for _, track in hum:GetPlayingAnimationTracks() do track:Stop() end
		end)
	end)
	reg("norotate", "Stop your character turning with the camera", "", function()
		local _, hum = body()
		if not hum then _nvL.notify("Rotate", "No character found") return end
		hum.AutoRotate = false
		_nvL.notify("Rotate", "Locked")
	end)
	reg("unnorotate", "Let your character turn again", "", function()
		local _, hum = body()
		if not hum then _nvL.notify("Rotate", "No character found") return end
		hum.AutoRotate = true
		_nvL.notify("Rotate", "Free")
	end)
	reg("animspeed", "Play your animations faster or slower", "<n>", function(a)
		extra.pace = math.clamp(tonumber(a[2]) or 2, 0, 10)
		if not extra.paceConn then
			extra.paceConn = runService.Heartbeat:Connect(function()
				local _, hum = body()
				if not hum then return end
				for _, track in hum:GetPlayingAnimationTracks() do track:AdjustSpeed(extra.pace) end
			end)
		end
		_nvL.notify("AnimSpeed", "x" .. extra.pace)
	end)
	reg("unanimspeed", "Play your animations at normal speed", "", function()
		if extra.paceConn then extra.paceConn:Disconnect() extra.paceConn = nil end
		local _, hum = body()
		for _, track in hum and hum:GetPlayingAnimationTracks() or {} do track:AdjustSpeed(1) end
		_nvL.notify("AnimSpeed", "Normal")
	end)
	reg("refresh", "Respawn and return to the same spot", "", {"re"}, function()
		local root, hum = body()
		if not (root and hum) then _nvL.notify("Refresh", "No character found") return end
		local spot = root.CFrame
		local once
		once = _nvL.lp.CharacterAdded:Connect(function(char)
			once:Disconnect()
			settle(char, spot)
		end)
		hum.Health = 0
		_nvL.notify("Refresh", "Respawning here")
	end)
	reg("spawnpoint", "Respawn where you are standing now", "", {"setspawn"}, function()
		local root = body()
		if not root then _nvL.notify("Spawn", "No character found") return end
		extra.spawn = root.CFrame
		if not extra.spawnConn then
			extra.spawnConn = _nvL.lp.CharacterAdded:Connect(function(char)
				if extra.spawn then settle(char, extra.spawn) end
			end)
		end
		_nvL.notify("Spawn", "Set to this spot")
	end)
	reg("nospawnpoint", "Respawn at the game's spawn again", "", {"removespawn"}, function()
		if extra.spawnConn then extra.spawnConn:Disconnect() extra.spawnConn = nil end
		extra.spawn = nil
		_nvL.notify("Spawn", "Cleared")
	end)
	reg("clicktp", "Hold Ctrl and click to teleport there", "", {"ctp", "clickteleport"}, function()
		if extra.jump then _nvL.notify("ClickTP", "Already on") return end
		local mouse = _nvL.lp:GetMouse()
		local input = game:GetService("UserInputService")
		extra.jump = input.InputBegan:Connect(function(press, handled)
			local root = body()
			if handled or press.UserInputType ~= Enum.UserInputType.MouseButton1 or not root then return end
			if input:IsKeyDown(Enum.KeyCode.LeftControl) and mouse.Target then
				root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)) * root.CFrame.Rotation
			end
		end)
		_nvL.notify("ClickTP", "Hold Ctrl and click")
	end)
	reg("unclicktp", "Stop click teleport", "", {"unctp"}, function()
		if extra.jump then extra.jump:Disconnect() extra.jump = nil end
		_nvL.notify("ClickTP", "Off")
	end)
	reg("pausemusic", "Pause the song that is playing", "", {"pause", "stopmusic"}, function()
		if _G._nv_mp3IsPlaying ~= true then _nvL.notify("Music", "Nothing is playing") return end
		if _G._nv_mp3Toggle then _G._nv_mp3Toggle() end
	end)
	reg("playmusic", "Resume the paused song", "", {"resume", "resumemusic"}, function()
		if _G._nv_mp3IsPlaying == true then _nvL.notify("Music", "Already playing") return end
		if _G._nv_mp3Toggle then _G._nv_mp3Toggle() end
	end)
	reg("nextsong", "Skip to the next song", "", {"skip", "skipsong"}, function()
		if _G._nv_mp3Next then _G._nv_mp3Next() end
	end)
	reg("prevsong", "Go back to the previous song", "", {"previoussong"}, function()
		if _G._nv_mp3Prev then _G._nv_mp3Prev() end
	end)
	reg("newchat", "Start a fresh conversation with the assistant", "", {"clearchat"}, function()
		if _G._nv_assist then _G._nv_assist.fresh() end
		_nvL.notify("Assistant", "New chat started, the old one is saved")
	end)
	reg("chats", "Open your saved assistant chats", "", {"chathistory"}, function()
		if _G._nv_islandBar then task.defer(_G._nv_islandBar.show, {chat = true, browse = true}) end
	end)
	reg("copyplaceid", "Copy this game's place id", "", {"placeid"}, function()
		copy("Place", game.PlaceId)
	end)
	reg("copyuserid", "Copy a player's user id", "<p>", {"userid"}, function(a)
		local target = findPlayers(a[2] or "me")[1]
		if not target then _nvL.notify("UserId", "Player not found") return end
		copy("UserId", target.UserId)
	end)
	reg("themepack", "Pack a folder from Novoline/themes into a .nvtheme file", "<s>", {"packtheme"}, function(a)
		local _, said = false, "Themes are unavailable"
		if _G._nv_themePack then _, said = _G._nv_themePack(table.concat(a, " ", 2)) end
		_nvL.notify("Themes", said)
	end)
	reg("themereload", "Load the themes in Novoline/themes again", "", {"reloadthemes"}, function()
		local count = _G._nv_themeScan and _G._nv_themeScan() or 0
		_nvL.notify("Themes", count .. " loaded from Novoline/themes")
	end)
end
