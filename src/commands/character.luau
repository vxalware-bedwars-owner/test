return function(env)
local _cs = env._cs
local _isMobile = env._isMobile
local _mv = env._mv
local _nvL = env._nvL
local _nvN = env._nvN
local _safeHttpGet = env._safeHttpGet
local _safeLoadstring = env._safeLoadstring
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local players = env.players
local reg = env.reg
local runService = env.runService
local userInputService = env.userInputService
	reg("copyemote", "Copy target player's animation", "<p>", {"syncemote", "copyanim"}, function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then _nvL.notify("Commands", "Player not found"); return end
		local target = targets[1]
		local tChar = target.Character ; if not tChar then return end
		local tHum = tChar:FindFirstChildOfClass("Humanoid") ; if not tHum then return end

		local mChar = _nvL.lp.Character ; if not mChar then return end
		local mHum = mChar:FindFirstChildOfClass("Humanoid") ; if not mHum then return end

		for _, v1 in mHum:GetPlayingAnimationTracks() do
			v1:Stop()
		end

		local copied = false
		for _, v1 in tHum:GetPlayingAnimationTracks() do
			if v1.Animation and not string.find(v1.Animation.AnimationId, "507768375") then
				local ANIM = mHum:LoadAnimation(v1.Animation)
				ANIM:Play(.1, 1, v1.Speed)
				ANIM.TimePosition = v1.TimePosition
				task.spawn(function()
					v1.Stopped:Wait()
					ANIM:Stop()
					ANIM:Destroy()
				end)
				copied = true
			end
		end

		if not copied then
			_nvL.notify("CopyEmote", target.Name .. " is not playing any copyable animations")
		else
			_nvL.notify("CopyEmote", "Syncing with " .. target.Name)
		end
	end)
	local function watchFlyDeath()
		if _cs.flyDiedConn then _cs.flyDiedConn:Disconnect() ; _cs.flyDiedConn = nil end
		if _isMobile or not _G._nvMove.FLYING then return end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		_cs.flyDiedConn = hum.Died:Connect(function()
			if _cs.flyDiedConn then _cs.flyDiedConn:Disconnect() ; _cs.flyDiedConn = nil end
			if _G._nvMove.FLYING then pcall(_nvL.NOFLY) end
			local prof = _G._nv_profileRuntime
			if prof and prof.drop then prof:drop("fly") end
		end)
	end
	reg("fly",         "Start flying; optional speed",  "<s>", {"f"},     function(a)
		local v = tonumber(a[2])
		if v and _G._nvMove.FLYING then _nvL.setFlySpeed(v) ; _nvL.notify("Fly", "Speed " .. v, 3) ; return end
		_nvL.NOFLY() ; task.wait() ; _nvL.sFLY()
		watchFlyDeath()
		if v then _nvL.setFlySpeed(v) end
	end)
	reg("zip", "Open Zip panel; teleport forward", "", function()
		_G._nvEnsurePanel("_zipPanel", _G._initZipPanel or _initZipPanel)
		if _G._zipPanel then _G._zipPanel.Visible = not _G._zipPanel.Visible end
	end)
	reg("unfly",       "Stop flying",                   "", {"uf", "nofly"},        function()
		_nvL.NOFLY()
	end)
	reg("superfly",    "Open Superfly panel (mouse/touch flight)", "<s>", {"sfly", "sflymode"}, function(a)
		if a[2] and tonumber(a[2]) then _nvL.setFlySpeed(tonumber(a[2])) end
		_G._nvEnsurePanel("_flyPanel", _G._initFlyPanel or _initFlyPanel)
		if _G._flyPanel then _G._flyPanel.Visible = not _G._flyPanel.Visible end
	end)
	reg("unsuperfly",  "Disable superfly mode",         "", {"usfly", "nosuperfly"}, function()
		if _G._nvSuperfly then
			_G._nvSuperfly.enabled = false
			if _G._nvSuperfly.conn then _G._nvSuperfly.conn:Disconnect() ; _G._nvSuperfly.conn = nil end
			if _G._nvSuperfly.stopTracks then pcall(_G._nvSuperfly.stopTracks) end
		end
		_nvL.NOFLY()
		if _G._flyToggleSet then pcall(_G._flyToggleSet, false, false) end
		_nvL.notify("Superfly", "Disabled")
	end)
	reg("hatfly",      "Fly your hat while body is parked under map", "", {"hf"}, function()
		local ok, msg = _nvL.StartHatFly()
		if not ok then _nvL.notify("HatFly", msg or "Failed to start") ; return end
		_nvL.notify("HatFly", "Enabled")
	end)
	reg("unhatfly",    "Stop hatfly and restore your character", "", {"uhf", "nohatfly"}, function()
		_nvL.StopHatFly()
		_nvL.notify("HatFly", "Disabled")
	end)
	reg("togglefly",   "Toggle fly on/off",             "", {"tf"},        function()
		if _G._nvMove.FLYING then _nvL.NOFLY() else _nvL.NOFLY() ; task.wait() ; _nvL.sFLY() end
		watchFlyDeath()
		local prof = _G._nv_profileRuntime
		if prof and prof.drop then
			if _G._nvMove.FLYING then prof:set("fly", prof.activeArgs.fly or "") else prof:drop("fly") end
		end
	end)
	reg("noclip",      "Walk through walls",        "", {"nc"},   function()
		_G._nvMove.setNoclip("user", true)
	end)
	reg("unnoclip",    "Restore collision",         "", {"unc", "clip"},   function()
		_G._nvMove.setNoclip("user", false)
	end)
	do
	local function infJumpStopState()
		pcall(function()
			if _mv.infJumpStateConn then _mv.infJumpStateConn:Disconnect() end
		end)
		_mv.infJumpStateConn = nil
		pcall(function()
			if _mv.infJumpCharConn then _mv.infJumpCharConn:Disconnect() end
		end)
		_mv.infJumpCharConn = nil
	end

	local function infJumpBindState(hum)
		pcall(function()
			if _mv.infJumpStateConn then _mv.infJumpStateConn:Disconnect() end
		end)
		_mv.infJumpStateConn = nil
		if not hum then return end
		_mv.infJumpStateConn = hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Landed then
				_mv.infJumpLastLand = tick()
			end
		end)
	end

	local function infJumpTry()
		local h = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not h then return end
		if not _mv.infJumpLandOnly then
			pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end)
			return
		end
		local grounded = false
		pcall(function()
			local st = h:GetState()
			grounded = h.FloorMaterial ~= Enum.Material.Air
				or st == Enum.HumanoidStateType.Landed
				or st == Enum.HumanoidStateType.Running
				or st == Enum.HumanoidStateType.RunningNoPhysics
				or st == Enum.HumanoidStateType.Climbing
				or (tick() - (_mv.infJumpLastLand or 0)) < 0.12
		end)
		if grounded then
			pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end)
		end
	end

	local function startInfJump()
		pcall(function()
			if _mv.infJumpConn then _mv.infJumpConn:Disconnect() end
		end)
		infJumpStopState()
		infJumpBindState(_nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid"))
		_mv.infJumpCharConn = _nvL.lp.CharacterAdded:Connect(function(char)
			task.defer(function()
				if not _mv.infJumpConn then return end
				infJumpBindState(char and char:FindFirstChildOfClass("Humanoid"))
			end)
		end)
		_mv.infJumpConn = userInputService.JumpRequest:Connect(function()
			infJumpTry()
		end)
	end

	local function stopInfJump()
		pcall(function()
			if _mv.infJumpConn then _mv.infJumpConn:Disconnect() end
		end)
		_mv.infJumpConn = nil
		infJumpStopState()
		if _G._nvInfJumpSetEnable then
			pcall(_G._nvInfJumpSetEnable, false, false)
		end
	end

	_initInfJumpPanel = function()
		if _G._infJumpPanel then return end
		local pnl = makeFloatingPanel(260, 155, 0.5, 0.45)
		pnl.Name = "InfJumpPanel"
		pnl.BackgroundTransparency = 0
		_G._infJumpPanel = pnl

		local bar = makePanelTitleBar(pnl, "INFJUMP", function() pnl.Visible = false end)
		if _cs and _cs.makePanelDraggable then
			_cs.makePanelDraggable(pnl, bar)
		end

		local pk = _G._nv_popC
		local card = pk.group(pk.body(pnl), 0, 97)

		_G._nvInfJumpSetEnable = pk.toggleRow(card, 0, "Enable", "Jump again in mid air", "run", false, function(on)
			if on then
				startInfJump()
				_nvL.notify("InfJump", "Enabled")
			else
				pcall(function()
					if _mv.infJumpConn then _mv.infJumpConn:Disconnect() end
				end)
				_mv.infJumpConn = nil
				infJumpStopState()
				_nvL.notify("InfJump", "Disabled")
			end
			if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("infjump", on) end
		end)
		pk.line(card, 48)
		pk.toggleRow(card, 49, "Land then jump", "Off lets held jump keep flying", "walk", _mv.infJumpLandOnly == true, function(on)
			_mv.infJumpLandOnly = on and true or false
			_nvL.notify("InfJump", on and "Land then jump" or "Hold jump flies")
		end)

		pcall(function() _nvL.applyThemeTo(pnl) end)
	end
	_G._initInfJumpPanel = _initInfJumpPanel
	_G._nvPanelEnable = _G._nvPanelEnable or {}
	_G._nvPanelEnable.infjump = {
		ensure = function()
			_G._nvEnsurePanel("_infJumpPanel", _G._initInfJumpPanel or _initInfJumpPanel)
			if _G._infJumpPanel then _G._infJumpPanel.Visible = true end
		end,
		setOn = function(on, fire)
			if _G._nvInfJumpSetEnable then _G._nvInfJumpSetEnable(on, fire ~= false) end
		end,
	}

	reg("infjump",     "Open infjump panel",        "", {"ij", "infinitejump"},   function()
		_G._nvEnsurePanel("_infJumpPanel", _G._initInfJumpPanel or _initInfJumpPanel)
		if _G._infJumpPanel then
			_G._infJumpPanel.Visible = not _G._infJumpPanel.Visible
		end
	end)
	reg("uninfjump",   "Disable infinite jump",     "", {"uij", "noinfjump"},   function()
		stopInfJump()
	end)
	end
	do
	local _swOn = false
	local _swSpeed = 4
	local _swOrigWs = 16
	local _swConn, _swCharConn, _swTrack

	local function swCharParts()
		local char = _nvL.lp.Character
		if not char then return nil, nil, nil end
		return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
	end

	local function swStopTrack()
		pcall(function()
			if _swTrack then _swTrack:Stop(0.15) end
		end)
		_swTrack = nil
	end

	local _swOrigAnims = {}
	local SW_RUN_R15 = "rbxassetid://507767714"
	local SW_RUN_R6 = "rbxassetid://913376220"

	local function swNormId(id)
		local s = tostring(id or "")
		return s:match("(%d+)") or s
	end

	local function swFindAnim(char, slotName)
		local found = nil
		pcall(function()
			local animate = char:FindFirstChild("Animate")
			if not animate then return end
			local slot = animate:FindFirstChild(slotName)
			if not slot then return end
			for _, d in slot:GetDescendants() do
				if d:IsA("Animation") and d.AnimationId ~= "" then
					found = d
					return
				end
			end
		end)
		return found
	end

	local function swRunIdFor(char, hum)
		local runAnim = swFindAnim(char, "run")
		local walkAnim = swFindAnim(char, "walk")
		local runId = runAnim and runAnim.AnimationId or ""
		local walkId = walkAnim and walkAnim.AnimationId or ""
		if runId ~= "" and swNormId(runId) ~= swNormId(walkId) then
			return runId
		end
		local r6 = false
		pcall(function()
			r6 = hum and hum.RigType == Enum.HumanoidRigType.R6
		end)
		if r6 then return SW_RUN_R6 end
		return SW_RUN_R15
	end

	local function swBounceAnimate(char)
		pcall(function()
			local animate = char and char:FindFirstChild("Animate")
			if not animate then return end
			animate.Disabled = true
			task.defer(function()
				pcall(function()
					if animate and animate.Parent then animate.Disabled = false end
				end)
			end)
		end)
	end

	local function swRestoreAnims(char)
		pcall(function()
			for _, rec in _swOrigAnims do
				if rec.anim and rec.anim.Parent then
					rec.anim.AnimationId = rec.id
				end
			end
		end)
		_swOrigAnims = {}
		if char then swBounceAnimate(char) end
	end

	local function swStopLocomotion(hum)
		pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator") or hum
			for _, track in animator:GetPlayingAnimationTracks() do
				if track ~= _swTrack then
					local n = string.lower(tostring(track.Name))
					if n:find("walk", 1, true) or n:find("run", 1, true) then
						pcall(function() track:Stop(0) end)
					end
				end
			end
		end)
	end

	local function swApplyRunAnims(char, hum)
		swRestoreAnims(nil)
		local runId = swRunIdFor(char, hum)
		pcall(function()
			local animate = char and char:FindFirstChild("Animate")
			if not animate then return end
			for _, slotName in {"walk", "run"} do
				local slot = animate:FindFirstChild(slotName)
				if slot then
					for _, d in slot:GetDescendants() do
						if d:IsA("Animation") then
							_swOrigAnims[#_swOrigAnims + 1] = {anim = d, id = d.AnimationId}
							d.AnimationId = runId
						end
					end
				end
			end
		end)
		swStopLocomotion(hum)
		swBounceAnimate(char)
	end

	local function swPlayRun(char, hum)
		if _swTrack and _swTrack.IsPlaying then
			pcall(function() _swTrack:AdjustSpeed(1) end)
			return
		end
		local runId = swRunIdFor(char, hum)
		pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator") or hum
			local anim = createInstance("Animation", { AnimationId = runId })
			_swTrack = animator:LoadAnimation(anim)
			_swTrack.Priority = Enum.AnimationPriority.Action
			_swTrack.Looped = true
			_swTrack:Play(0.08)
			_swTrack:AdjustSpeed(1)
		end)
	end

	local function swTick()
		if not _swOn then return end
		local char, hum = swCharParts()
		if not hum then return end
		pcall(function()
			if hum.WalkSpeed ~= _swSpeed then
				hum.WalkSpeed = _swSpeed
			end
		end)
		local moving = false
		pcall(function()
			moving = hum.MoveDirection.Magnitude > 0.05
		end)
		if not moving then
			swStopTrack()
			return
		end
		local runId = swRunIdFor(char, hum)
		local runNum = swNormId(runId)
		local nativeRun = false
		pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator") or hum
			for _, track in animator:GetPlayingAnimationTracks() do
				if track == _swTrack then
					pcall(function() track:AdjustSpeed(1) end)
				else
					local n = string.lower(tostring(track.Name))
					local id = ""
					pcall(function()
						id = track.Animation and track.Animation.AnimationId or ""
					end)
					local idNum = swNormId(id)
					local isLoc = n:find("walk", 1, true) or n:find("run", 1, true) or idNum == runNum
					if isLoc then
						if idNum ~= "" and idNum ~= runNum then
							pcall(function() track:Stop(0) end)
						else
							pcall(function() track:AdjustSpeed(1) end)
							nativeRun = true
						end
					end
				end
			end
		end)
		if nativeRun then
			swStopTrack()
		else
			swPlayRun(char, hum)
		end
	end

	local function stopStatWalk(silent)
		_swOn = false
		pcall(function()
			if _swConn then _swConn:Disconnect() end
		end)
		_swConn = nil
		pcall(function()
			if _swCharConn then _swCharConn:Disconnect() end
		end)
		_swCharConn = nil
		swStopTrack()
		local char, hum = swCharParts()
		swRestoreAnims(char)
		pcall(function()
			if hum then hum.WalkSpeed = _swOrigWs end
		end)
		if _G._nvStatWalkSetEnable then
			pcall(_G._nvStatWalkSetEnable, false, false)
		end
		if not silent then
			_nvL.notify("StatWalk", "Disabled")
		end
	end

	local function startStatWalk()
		if _swOn then return end
		local char, hum = swCharParts()
		pcall(function()
			if hum then _swOrigWs = hum.WalkSpeed or 16 end
		end)
		_swOn = true
		pcall(function()
			if _swConn then _swConn:Disconnect() end
		end)
		pcall(function()
			if _swCharConn then _swCharConn:Disconnect() end
		end)
		swApplyRunAnims(char, hum)
		_swCharConn = _nvL.lp.CharacterAdded:Connect(function(newChar)
			task.defer(function()
				if not _swOn then return end
				_swOrigAnims = {}
				swStopTrack()
				local c, h = swCharParts()
				pcall(function()
					if h then h.WalkSpeed = _swSpeed end
				end)
				swApplyRunAnims(c or newChar, h)
			end)
		end)
		_swConn = runService.Heartbeat:Connect(function()
			swTick()
		end)
		swTick()
	end

	_initStatWalkPanel = function()
		if _G._statWalkPanel then return end
		local pnl = makeFloatingPanel(260, 159, 0.5, 0.45)
		pnl.Name = "StatWalkPanel"
		pnl.BackgroundTransparency = 0
		_G._statWalkPanel = pnl

		local bar = makePanelTitleBar(pnl, "STATIONARYWALK", function() pnl.Visible = false end)
		if _cs and _cs.makePanelDraggable then
			_cs.makePanelDraggable(pnl, bar)
		end

		local pk = _G._nv_popC
		local enableCard = pk.group(pk.body(pnl), 0, 101)
		local row = pk.row(enableCard, 0, 48, "Enable", "Full speed animations, slower walk", "walk")
		local setSwitch = pk.switch(row, _swOn)
		local btn = row
		local function setEnable(on, fire)
			local v = on and true or false
			pcall(setSwitch, v, true)
			if fire then
				if v then
					startStatWalk()
					_nvL.notify("StatWalk", "Enabled")
				else
					stopStatWalk(true)
					_nvL.notify("StatWalk", "Disabled")
				end
				if _G._nvMarkCmdToggle then _G._nvMarkCmdToggle("stationarywalk", v) end
			end
		end
		_G._nvStatWalkSetEnable = function(on, fire)
			setEnable(on, fire)
		end
		btn.MouseButton1Click:Connect(function()
			setEnable(not _swOn, true)
		end)

		pk.line(enableCard, 48)
		pk.slider(enableCard, 53, "Speed", math.clamp(math.round(_swSpeed), 0, 16), 0, 16,
			function(v)
				_swSpeed = v
				if _swOn then
					pcall(function()
						local _, hum = swCharParts()
						if hum then hum.WalkSpeed = _swSpeed end
					end)
				end
			end)
		pcall(function() _nvL.applyThemeTo(pnl) end)
	end
	_G._initStatWalkPanel = _initStatWalkPanel
	_G._nvPanelEnable = _G._nvPanelEnable or {}
	_G._nvPanelEnable.stationarywalk = {
		ensure = function()
			_G._nvEnsurePanel("_statWalkPanel", _G._initStatWalkPanel or _initStatWalkPanel)
			if _G._statWalkPanel then _G._statWalkPanel.Visible = true end
		end,
		setOn = function(on, fire)
			if _G._nvStatWalkSetEnable then _G._nvStatWalkSetEnable(on, fire ~= false) end
		end,
	}

	reg("stationarywalk", "Full-speed walk anims while moving slower", "", {"swalk", "statwalk"}, function()
		_G._nvEnsurePanel("_statWalkPanel", _G._initStatWalkPanel or _initStatWalkPanel)
		if _G._statWalkPanel then
			_G._statWalkPanel.Visible = not _G._statWalkPanel.Visible
		end
	end)
	reg("unstationarywalk", "Disable stationary walk", "", {"uswalk", "unstatwalk"}, function()
		stopStatWalk()
	end)
	end
	reg("invisible",   "Open invisible panel",       "", {"inv"},   function()
		if _cs.invisPanel then _cs.invisPanel.Visible = not _cs.invisPanel.Visible end
	end)
	reg("fakelag",     "Open fakelag panel",        "", {"lag"},   function()
		_G._nvEnsurePanel("_fakelagPanel", _G._initFakelagPanel or _initFakelagPanel)
		if _G._fakelagPanel then _G._fakelagPanel.Visible = not _G._fakelagPanel.Visible end
	end)
	reg("swim",        "Float in zero-gravity swim","", {"sw"},   function()
		if _nvL.swimming then return end
		local h = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not h then return end
		_nvL.swimGrav = workspace.Gravity ; workspace.Gravity = 0
		local enums = Enum.HumanoidStateType:GetEnumItems()
		table.remove(enums, table.find(enums, Enum.HumanoidStateType.None))
		for _, v in enums do h:SetStateEnabled(v, false) end
		h:ChangeState(Enum.HumanoidStateType.Swimming)
		_nvL.swimConn = runService.Heartbeat:Connect(function()
			pcall(function()
				local root = getRootPart(_nvL.lp.Character)
				if root then
					root.Velocity = (h.MoveDirection ~= Vector3.new() or userInputService:IsKeyDown(Enum.KeyCode.Space))
						and root.Velocity or Vector3.zero
				end
			end)
		end)
		_nvL.swimming = true
	end)
	reg("unswim",      "Stop swimming",             "", {"usw", "noswim"},   function()
		if not _nvL.swimming then return end
		workspace.Gravity = _nvL.swimGrav or 196.2 ; _nvL.swimming = false
		if _nvL.swimConn then _nvL.swimConn:Disconnect() ; _nvL.swimConn = nil end
		local h = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if h then
			local enums = Enum.HumanoidStateType:GetEnumItems()
			table.remove(enums, table.find(enums, Enum.HumanoidStateType.None))
			for _, v in enums do h:SetStateEnabled(v, true) end
		end
	end)
	reg("antifling",   "Disable others' collision", "", {"af"},   function()
		if _cs.afConn then _cs.afConn:Disconnect() end
		_cs.afWas = _cs.afWas or setmetatable({}, {__mode = "k"})
		_cs.afConn = runService.Stepped:Connect(function()
			for _, p in players:GetPlayers() do
				if p ~= _nvL.lp and p.Character then
					for _, v in p.Character:GetDescendants() do
						if v:IsA("BasePart") and v.CanCollide then
							_cs.afWas[v] = true
							v.CanCollide = false
						end
					end
				end
			end
		end)
		if _cs.afWatch then _cs.afWatch:Disconnect() end
		local FAST, SPIN = 1000, 500
		local hits, quiet = setmetatable({}, {__mode = "k"}), setmetatable({}, {__mode = "k"})
		local lastScan, ownAt = 0, -9
		local function flinging(root)
			return root.AssemblyLinearVelocity.Magnitude > FAST or root.AssemblyAngularVelocity.Magnitude > SPIN
		end
		_cs.afWatch = runService.Heartbeat:Connect(function()
			local now = os.clock()
			if now - lastScan < 0.1 then return end
			lastScan = now
			local alert = _G._nv_islandAlert
			if not alert or _G._nv_islandAlerts == false or not _nvL.notifEnabled then return end
			local me = _nvL.lp.Character and _nvL.lp.Character:FindFirstChild("HumanoidRootPart")
			if not me then return end
			if _cs.flingActive or _cs.tfFlingOn or flinging(me) then ownAt = now end
			if now - ownAt < 3 then return end
			for _, p in players:GetPlayers() do
				local char = p ~= _nvL.lp and p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and now >= (quiet[p] or 0) and (root.Position - me.Position).Magnitude <= 15 and flinging(root) then
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 and not hum.Sit and not hum.SeatPart then
						if now - (hits[p] or -9) <= 0.5 then
							hits[p], quiet[p] = nil, now + 8
							alert({
								kind = "fling",
								title = "Possible fling from " .. p.DisplayName,
								sub = "Collision is off",
								source = p.DisplayName,
								icon = "shield",
							})
						else
							hits[p] = now
						end
					end
				end
			end
		end)
	end)
	reg("unantifling", "Re-enable others' collision","", {"uaf"},  function()
		if _cs.afConn then _cs.afConn:Disconnect() ; _cs.afConn = nil end
		if _cs.afWatch then _cs.afWatch:Disconnect() ; _cs.afWatch = nil end
		if _cs.afWas then
			for v in _cs.afWas do
				if v.Parent then pcall(function() v.CanCollide = true end) end
			end
			_cs.afWas = nil
		end
	end)
	reg("sitwalk",     "Walk with sit animation",   "", {"sitw"},   function()
		local char = _nvL.lp.Character ; if not char then return end
		local anims = char:FindFirstChild("Animate") ; if not anims then return end
		local hum = char:FindFirstChildOfClass("Humanoid") ; if not hum then return end
		local sitSlot = anims:FindFirstChild("sit") ; if not sitSlot then return end
		local sitId = sitSlot:FindFirstChildWhichIsA("Animation") ; if not sitId then return end
		_nvL.sitWalkOriginals = {}
		for _, n in {"idle","walk","run","jump"} do
			local slot = anims:FindFirstChild(n)
			if slot then local a = slot:FindFirstChildWhichIsA("Animation")
				if a then _nvL.sitWalkOriginals[n] = a.AnimationId end end
		end
		for _, n in {"idle","walk","run","jump"} do
			local slot = anims:FindFirstChild(n)
			if slot then local a = slot:FindFirstChildWhichIsA("Animation")
				if a then a.AnimationId = sitId.AnimationId end end
		end
		hum.HipHeight = hum.RigType == Enum.HumanoidRigType.R6 and -1.5 or 0.5
	end)
	reg("unsitwalk",   "Restore walk animation",    "", {"usitw"},   function()
		local char = _nvL.lp.Character ; if not char or not _nvL.sitWalkOriginals then return end
		local anims = char:FindFirstChild("Animate")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if anims then
			for n, id in _nvL.sitWalkOriginals do
				local slot = anims:FindFirstChild(n)
				if slot then local a = slot:FindFirstChildWhichIsA("Animation")
					if a then a.AnimationId = id end end
			end
		end
		if hum then hum.HipHeight = hum.RigType == Enum.HumanoidRigType.R6 and 0 or 1.35 end
		_nvL.sitWalkOriginals = nil
	end)
	reg("spasm",       "Play spasm animation",      "", {"sp"},   function()
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid") ; if not hum2 then return end
		if _nvL.spasmTrack then pcall(function() _nvL.spasmTrack:Stop() end) end
		if _nvL.spasmAnim  then pcall(function() _nvL.spasmAnim:Destroy() end) end
		_nvL.spasmAnim = createInstance("Animation", { AnimationId = "rbxassetid://33796059" })
		_nvL.spasmTrack = hum2:LoadAnimation(_nvL.spasmAnim) ; _nvL.spasmTrack:Play() ; _nvL.spasmTrack:AdjustSpeed(99)
	end)
	reg("unspasm",     "Stop spasm",                "", {"usp"},   function()
		if _nvL.spasmTrack then pcall(function() _nvL.spasmTrack:Stop() end) ; _nvL.spasmTrack = nil end
		if _nvL.spasmAnim  then pcall(function() _nvL.spasmAnim:Destroy() end) ; _nvL.spasmAnim = nil end
	end)
	reg("sexyflip",    "Play Hot Backflip once",    "", {"sflip"}, function()
		local char = _nvL.lp.Character
		if not char then _nvL.notify("Sexyflip", "No character"); return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then _nvL.notify("Sexyflip", "No humanoid"); return end
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			animator = createInstance("Animator", { Parent = hum })
		end
		local anim = nil
		local s, objs = pcall(function() return game:GetObjects("rbxassetid://128779579295748") end)
		if s and objs and #objs > 0 then
			local item = objs[1]
			if item:IsA("Animation") then
				anim = item
			else
				anim = item:FindFirstChildWhichIsA("Animation", true)
			end
		end
		if not anim then _nvL.notify("Sexyflip", "Failed to load emote"); return end
		local track = animator:LoadAnimation(anim)
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		track:Play()
		_nvL.notify("Sexyflip", "Playing Hot Backflip")
	end)
	reg("speed",       "Set walk speed",            "<n>", {"ws", "walkspeed"}, function(a)
		local v = tonumber(a[2]) or 16
		local h = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = v end
	end)
	reg("jump",        "Set jump power",            "<n>", {"jp"}, function(a)
		local v = tonumber(a[2]) or 50
		local h = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if h then h.JumpPower = v end
	end)
	reg("fov",         "Set field of view",         "<n>", {"cam"}, function(a)
		local v = tonumber(a[2]) ; if not v then return end
		if _nvL.bootZoomStop then _nvL.bootZoomStop() end
		workspace.CurrentCamera.FieldOfView = v
	end)
	reg("char",        "Wear any player's avatar",  "<username>", {"copyavatar"}, function(a)
		local name = a[2]
		if not name or name == "" then _nvL.notify("Char", "Type a username, like ;char builderman", 4); return end
		if type(_G._nv_charSet) ~= "function" then _nvL.notify("Char", "Avatar copy is not ready yet", 4); return end
		local low = name:lower()
		if low ~= "all" and low ~= "others" and low ~= "me" and low ~= "." then
			local found = findPlayers(name)[1]
			if found then name = found.Name end
		end
		task.spawn(function()
			local ok, res = _G._nv_charSet(name)
			if ok then
				_nvL.notify("Char", "Wearing @" .. tostring(type(res) == "table" and res.Username or name), 3)
			else
				_nvL.notify("Char", tostring(res or "Could not wear that avatar"), 4)
			end
		end)
	end)
	reg("unchar",      "Go back to your own avatar", "", {"uncopyavatar"}, function()
		local active = type(_G._nv_charStop) == "function" and _G._nv_charStop()
		if type(_G._nv_charSet) == "function" then _G._nv_charSet("") end
		if active then
			_nvL.notify("Char", "Back to your own avatar", 3)
		else
			_nvL.notify("Char", "You are already wearing your own avatar", 3)
		end
	end)
	reg("friends",        "Open friends online panel",    "", {"fr"}, function()
		_G._nvEnsurePanel("_friendsPanel", _G._initFriendsPanel or _initFriendsPanel)
		if _G._friendsPanel then _G._friendsPanel.Visible = not _G._friendsPanel.Visible end
	end)
	reg("ugc2",           "Open UGC emote menu",         "",    function()
		task.spawn(function() pcall(function() _safeLoadstring(_safeHttpGet(game, "https://raw.githubusercontent.com/7yd7/Hub/refs/heads/Branch/GUIS/Emotes.lua"))() end) end)
	end)
	local function applyLoopWs()
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not hum or not _cs.loopWsVal then return end
		hum.WalkSpeed = _cs.loopWsVal
		if _cs.loopWsConn then _cs.loopWsConn:Disconnect() end
		_cs.loopWsConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			if _cs.loopWsVal and hum.WalkSpeed ~= _cs.loopWsVal then hum.WalkSpeed = _cs.loopWsVal end
		end)
	end
	reg("loopws",   "Loop walkspeed",              "<n>", {"lws"}, function(a)
		_cs.loopWsVal = tonumber(a[2]) or 16
		applyLoopWs()
		if _cs.loopWsCharConn then _cs.loopWsCharConn:Disconnect() end
		_cs.loopWsCharConn = _nvL.lp.CharacterAdded:Connect(function()
			task.wait(0.1)
			if _cs.loopWsVal then applyLoopWs() end
		end)
	end)
	reg("unloopws", "Stop looping walkspeed",      "", {"ulws"}, function()
		_cs.loopWsVal = nil
		if _cs.loopWsConn     then _cs.loopWsConn:Disconnect()     ; _cs.loopWsConn = nil end
		if _cs.loopWsCharConn then _cs.loopWsCharConn:Disconnect() ; _cs.loopWsCharConn = nil end
	end)
	local function applyLoopJp()
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not hum or not _cs.loopJpVal then return end
		if _cs.loopJpConn then _cs.loopJpConn:Disconnect() end
		if hum.UseJumpPower then
			hum.JumpPower = _cs.loopJpVal
			_cs.loopJpConn = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
				if _cs.loopJpVal and hum.JumpPower ~= _cs.loopJpVal then hum.JumpPower = _cs.loopJpVal end
			end)
		else
			hum.JumpHeight = _cs.loopJpVal
			_cs.loopJpConn = hum:GetPropertyChangedSignal("JumpHeight"):Connect(function()
				if _cs.loopJpVal and hum.JumpHeight ~= _cs.loopJpVal then hum.JumpHeight = _cs.loopJpVal end
			end)
		end
	end
	reg("loopjp",   "Loop jump power/height",      "<n>", {"ljp"}, function(a)
		_cs.loopJpVal = tonumber(a[2]) or 50
		applyLoopJp()
		if _cs.loopJpCharConn then _cs.loopJpCharConn:Disconnect() end
		_cs.loopJpCharConn = _nvL.lp.CharacterAdded:Connect(function()
			task.wait(0.1)
			if _cs.loopJpVal then applyLoopJp() end
		end)
	end)
	reg("unloopjp", "Stop looping jump power",     "", {"uljp"}, function()
		_cs.loopJpVal = nil
		if _cs.loopJpConn     then _cs.loopJpConn:Disconnect()     ; _cs.loopJpConn = nil end
		if _cs.loopJpCharConn then _cs.loopJpCharConn:Disconnect() ; _cs.loopJpCharConn = nil end
	end)
	reg("reanim",         "Open reanim animations panel","",   function()
		_G._nvEnsurePanel("_reanimPanel", _G._initReanimPanel or _initReanimPanel)
		if not _G._reanimPanel then return end
		_G._reanimPanel.Visible = not _G._reanimPanel.Visible
		if _G._reanimPanel.Visible and not _G._reanimLoaded then
			_G.loadReanimAPI(nil)
		end
	end)
	reg("rewind",         "Open rewind panel (hold key to rewind position)", "", function()
		_G._nvEnsurePanel("_rewindPanel", _G._initRewindPanel or _initRewindPanel)
		if _G._rewindPanel then _G._rewindPanel.Visible = not _G._rewindPanel.Visible end
	end)
	reg("freeze",     "Anchor all your character parts (client)", "", {"fr"}, function()
		local char = _nvL.lp.Character ; if not char then return end
		for _, part in char:GetChildren() do
			if part:IsA("BasePart") then part.Anchored = true end
		end
		_nvL.notify("Freeze", "Character frozen")
	end)
	reg("unfreeze",   "Unanchor your character",      "", {"ufr", "thaw"},    function()
		local char = _nvL.lp.Character ; if not char then return end
		for _, part in char:GetChildren() do
			if part:IsA("BasePart") then part.Anchored = false end
		end
		_nvL.notify("Freeze", "Character unfrozen")
	end)
	reg("shiftlock",  "Enable shift-lock (if game has it off)", "", {"sl"}, function()
		_nvL.lp.DevEnableMouseLock = true
		_nvL.notify("Shiftlock", "Enabled")
	end)
	local _disableSitConn = nil
	reg("disablesit", "Prevent your character from sitting", "", {"ds"}, function()
		if _disableSitConn then _nvL.notify("DisableSit", "Already active") ; return end
		local function hookHum(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if _disableSitConn then _disableSitConn:Disconnect() end
				_disableSitConn = hum:GetPropertyChangedSignal("Sit"):Connect(function()
					runService.Heartbeat:Wait()
					local wasSat, seat = hum.Sit, hum.SeatPart
					hum.Sit = false
					if not wasSat then return end
					task.wait(0.1)
					if hum.Sit or hum.SeatPart or not hum.Parent then return end
					local alert = _G._nv_islandAlert
					if not alert then return end
					local owner
					for _, p in players:GetPlayers() do
						if p ~= _nvL.lp and p.Character and seat and seat:IsDescendantOf(p.Character) then owner = p; break end
					end
					alert({
						kind = "seat",
						title = "Kept you from sitting",
						sub = owner and ("Seat from " .. owner.DisplayName .. "'s character") or nil,
						source = owner and owner.DisplayName or nil,
						icon = "prohibited",
					})
				end)
			end
		end
		hookHum(_nvL.lp.Character)
		if _cs.disableSitAdded then _cs.disableSitAdded:Disconnect() end
		_cs.disableSitAdded = _nvL.lp.CharacterAdded:Connect(function(c) hookHum(c) end)
		_nvL.notify("DisableSit", "Sitting disabled")
	end)
	reg("enablesit",  "Re-enable sitting",           "",    function()
		if _disableSitConn then _disableSitConn:Disconnect() ; _disableSitConn = nil end
		if _cs.disableSitAdded then _cs.disableSitAdded:Disconnect() ; _cs.disableSitAdded = nil end
		_nvL.notify("DisableSit", "Sitting re-enabled")
	end)
	reg("disableanims","Disable character animations","",        function()
		local char = _nvL.lp.Character
		local anim = char and char:FindFirstChild("Animate")
		if anim then anim.Disabled = true end
		_nvL.notify("Anims", "Disabled")
	end)
	reg("enableanims", "Enable character animations", "",        function()
		local char = _nvL.lp.Character
		local anim = char and char:FindFirstChild("Animate")
		if anim then anim.Disabled = false end
		_nvL.notify("Anims", "Enabled")
	end)
	reg("hipheight",  "Set humanoid hip height",      "<n>", {"hh"},     function(a)
		local v = tonumber(a[2])
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum and v then hum.HipHeight = v ; _nvL.notify("HipHeight", "Set to " .. v) end
	end)
	local _antisitConn = nil
	reg("antisit",     "Prevent being sat in a seat",         "", {"as2"},       function()
		if _antisitConn then _nvL.notify("AntiSit", "Already active") ; return end
		_antisitConn = runService.Heartbeat:Connect(function()
			local char = _nvL.lp.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root.AssemblyLinearVelocity == Vector3.zero then
				local seat = char:FindFirstChildOfClass("Seat") or char.Parent and char.Parent:FindFirstChildOfClass("Seat")
				if seat then pcall(function() seat:Sit(nil) end) end
			end
		end)
		_nvL.notify("AntiSit", "Enabled")
	end)
	reg("unantisit",   "Disable antisit",                     "", {"uas"},       function()
		if _antisitConn then _antisitConn:Disconnect() ; _antisitConn = nil end
		_nvL.notify("AntiSit", "Disabled")
	end)
	do
	local _animConn = nil
	local _animPresets = {
		dance=182435998, dance2=182491277, dance3=182491423,
		sit=178130996,   idle=180435571,   walk=180426354,
		jump=125750702,  fall=180436148,   climb=180436334,
	}
	reg("anim",       "Play animation by name or ID", "<s>", {"ani"}, function(a)
		local arg = a[2] or ""
		local id = tonumber(arg) or _animPresets[arg:lower()]
		if not id then
			_nvL.notify("Anim", "Unknown anim. Try: dance dance2 dance3 sit idle walk jump fall climb, or an ID")
			return
		end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if _animConn then pcall(function() _animConn:Disconnect() end) end
		local anim = createInstance("Animation", { AnimationId = "rbxassetid://" .. id })
		local track = hum:LoadAnimation(anim)
		track:Play()
		_animConn = track.Stopped:Connect(function() track:Play(0.1, 1, 1) end)
		_nvL.notify("Anim", "Playing " .. arg)
	end)
	reg("stopanim",   "Stop looping animation",       "", {"sa", "stopani"},    function()
		if _animConn then _animConn:Disconnect() ; _animConn = nil end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then for _, t in hum:GetPlayingAnimationTracks() do t:Stop() end end
		_nvL.notify("Anim", "Stopped")
	end)
	end
	reg("sit",        "Make your character sit",      "",    function()
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Sit = true end
		_nvL.notify("Sit", "Sitting")
	end)
	do
	local _drift = { on = false }
	local function stopDrift(silent)
		_drift.on = false
		if _drift.hb then pcall(function() _drift.hb:Disconnect() end) ; _drift.hb = nil end
		if _drift.died then pcall(function() _drift.died:Disconnect() end) ; _drift.died = nil end
		if _drift.charAdded then pcall(function() _drift.charAdded:Disconnect() end) ; _drift.charAdded = nil end
		local char = _nvL.lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and getRootPart(char)
		if root then
			pcall(function()
				local g = root:FindFirstChild("_nvDriftGyro")
				local v = root:FindFirstChild("_nvDriftVel")
				if g then g:Destroy() end
				if v then v:Destroy() end
			end)
		end
		if hum then
			pcall(function()
				hum.Sit = false
				hum.AutoRotate = true
				if _drift.walkSpeed then hum.WalkSpeed = _drift.walkSpeed end
			end)
		end
		_drift.walkSpeed = nil
		if not silent then _nvL.notify("Drift", "Disabled") end
	end
	reg("drift",      "Sit and ice-slide with WASD",  "<s>", {"ice", "slide"}, function(a)
		if _isMobile then
			_nvL.notify("Drift", "You are unable to use this command.")
			return
		end
		local liveMul = tonumber(a[2])
		if _drift.on and liveMul then
			liveMul = math.clamp(liveMul, 0.2, 8)
			_drift.max = 78 * liveMul
			_drift.accel = 52 * liveMul
			_nvL.notify("Drift", "Speed x" .. liveMul, 3)
			return
		end
		if _drift.on then stopDrift(true) end
		local char = _nvL.lp.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = getRootPart(char)
		if not hum or not root then return end
		pcall(_nvL.NOFLY)
		local spdMul = tonumber(a[2]) or 1
		if spdMul < 0.2 then spdMul = 0.2 end
		if spdMul > 8 then spdMul = 8 end
		_drift.walkSpeed = hum.WalkSpeed
		_drift.on = true
		pcall(function()
			hum.Sit = true
			hum.AutoRotate = false
			hum.WalkSpeed = 0
		end)
		local lv = root.CFrame.LookVector
		local yaw = math.atan2(-lv.X, -lv.Z)
		local vel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
		local bg = createInstance("BodyGyro", {
			Name = "_nvDriftGyro",
			MaxTorque = Vector3.new(8e5, 8e5, 8e5),
			P = 2e4,
			D = 800,
			CFrame = CFrame.Angles(0, yaw, 0),
			Parent = root,
		})
		local bv = createInstance("BodyVelocity", {
			Name = "_nvDriftVel",
			MaxForce = Vector3.new(6e4, 0, 6e4),
			Velocity = vel,
			Parent = root,
		})
		_drift.max = 78 * spdMul
		_drift.accel = 52 * spdMul
		_drift.died = hum.Died:Connect(function()
			stopDrift(true)
			local prof = _G._nv_profileRuntime
			if prof and prof.drop then prof:drop("drift") end
		end)
		_drift.charAdded = _nvL.lp.CharacterAdded:Connect(function()
			stopDrift(true)
			local prof = _G._nv_profileRuntime
			if prof and prof.drop then prof:drop("drift") end
		end)
		_drift.hb = runService.Heartbeat:Connect(function(dt)
			if not _drift.on then return end
			if not root or not root.Parent then
				root = getRootPart(_nvL.lp.Character)
				hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
				if not root or not hum then return end
				bg.Parent = root
				bv.Parent = root
			end
			if hum and hum.Parent then
				if not hum.Sit then hum.Sit = true end
				if hum.AutoRotate then hum.AutoRotate = false end
			end
			dt = math.clamp(_nvN(dt), 0.001, 0.05)
			local throttle = 0
			local steer = 0
			if not userInputService:GetFocusedTextBox() then
				if userInputService:IsKeyDown(Enum.KeyCode.W) then throttle = _nvN(throttle) + 1 end
				if userInputService:IsKeyDown(Enum.KeyCode.S) then throttle = _nvN(throttle) - 1 end
				if userInputService:IsKeyDown(Enum.KeyCode.A) then steer = _nvN(steer) + 1 end
				if userInputService:IsKeyDown(Enum.KeyCode.D) then steer = _nvN(steer) - 1 end
			end
			local speed = vel.Magnitude
			local turn = 2.35 * (0.32 + 0.68 * (1 - math.clamp(speed / math.max(_drift.max, 1), 0, 1)))
			yaw = _nvN(yaw) + _nvN(steer) * turn * dt
			local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
			if throttle > 0 then
				vel = vel + fwd * (_drift.accel * dt)
			elseif throttle < 0 then
				vel = vel - fwd * (_drift.accel * 0.55 * dt)
			end
			local along = fwd * vel:Dot(fwd)
			local side = vel - along
			side = side * math.exp(-1.05 * dt)
			vel = (along + side) * math.exp(-0.16 * dt)
			if vel.Magnitude > _drift.max then
				vel = vel.Unit * _drift.max
			end
			bv.Velocity = Vector3.new(vel.X, 0, vel.Z)
			bg.CFrame = CFrame.Angles(0, yaw, 0)
		end)
		_nvL.notify("Drift", "Enabled ,  WASD to slide")
	end)
	reg("undrift",    "Stop drifting",                "", {"udrift", "nodrift", "unice"}, function()
		if not _drift.on then
			_nvL.notify("Drift", "Not active")
			return
		end
		stopDrift(false)
	end)
	end
	local _savedHats = {}
	reg("nohats",     "Remove your accessories",      "", {"nh"},    function()
		local char = _nvL.lp.Character ; if not char then return end
		_savedHats = {}
		for _, v in char:GetChildren() do
			if v:IsA("Accessory") or v:IsA("Hat") then
				_savedHats[#_savedHats+1] = { obj = v, name = v.Name }
				v.Parent = nil
			end
		end
		_nvL.notify("NoHats", "Removed " .. #_savedHats .. " accessories")
	end)
	reg("hats",       "Restore removed accessories",  "", {"rh"},    function()
		local char = _nvL.lp.Character ; if not char then return end
		for _, d in _savedHats do
			pcall(function() d.obj.Parent = char end)
		end
		_savedHats = {}
		_nvL.notify("Hats", "Restored")
	end)
	reg("drophats",   "Drop hats as physical objects","", {"dh"},    function()
		local char = _nvL.lp.Character ; if not char then return end
		local count = 0
		for _, v in char:GetChildren() do
			if v:IsA("Accessory") or v:IsA("Hat") then
				local handle = v:FindFirstChild("Handle")
				if handle then
					handle.Parent = workspace
					count = count + 1
				end
			end
		end
		_nvL.notify("DropHats", "Dropped " .. count)
	end)
	reg("respawn",    "Respawn your character",       "", {"resp"},    function()
		_nvL.lp:LoadCharacter()
		_nvL.notify("Respawn", "Respawning...")
	end)
	reg("naked", "Remove all clothing", "", {"nkd"}, function()
		local char = _nvL.lp.Character
		if not char then return end
		for _, clothes in char:GetChildren() do
			if clothes:IsA("Shirt") or clothes:IsA("Pants") or clothes:IsA("ShirtGraphic") then
				clothes:Destroy()
			end
		end
		_nvL.notify("Naked", "Clothing removed")
	end)
	local function doNPC(enabled)
		_G._npcControl.enabled = enabled
		if not enabled then
			if _G._npcControl.conn then _G._npcControl.conn:Disconnect() ; _G._npcControl.conn = nil end
			return
		end

		local function moveToRandom()
			local char = _nvL.lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (char and hum and root) then return end
			local offset = Vector3.new(math.random(-30, 30), 0, math.random(-30, 30))
			local tar = root.Position + offset
			_G._npcControl.target = tar
			hum:MoveTo(tar)
		end

		if _G._npcControl.conn then _G._npcControl.conn:Disconnect() end
		_G._npcControl.conn = runService.Heartbeat:Connect(function(dt)
			local char = _nvL.lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (char and hum and root) then return end

			local ctrl = _G._npcControl
			ctrl.moveCooldown = ctrl.moveCooldown - dt
			ctrl.jumpCooldown = (ctrl.jumpCooldown or 0) - dt
			ctrl.moveTimeout = (ctrl.moveTimeout or 0) + dt

			if hum.Sit then
				hum.Sit = false
				hum.Jump = true
				ctrl.jumpCooldown = 1.5
				return
			end

			if ctrl.target and (root.Position - ctrl.target).Magnitude < 2 then
				ctrl.target = nil
			end

			if not ctrl.target or ctrl.moveTimeout > 5 then
				if ctrl.moveCooldown <= 0 then
					moveToRandom()
					ctrl.moveCooldown = math.random(2, 4)
					ctrl.moveTimeout = 0
				end
			end

			local fwd = root.CFrame.LookVector
			local origin = root.Position + Vector3.new(0, 2, 0)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = {char}
			local res = workspace:Raycast(origin, fwd * 3 + Vector3.new(0, -2, 0), rp)

			if res and ctrl.jumpCooldown <= 0 then
				local part = res.Instance
				local model = part and part:FindFirstAncestorOfClass("Model")
				local isPlr = model and players:GetPlayerFromCharacter(model)
				if part.CanCollide and not isPlr then
					if hum:GetState() == Enum.HumanoidStateType.Running then
						hum.Jump = true
						ctrl.jumpCooldown = 1.5
					end
				end
			end
		end)
	end
	reg("npc", "Start acting like an NPC", "", function()
		doNPC(true)
		_nvL.notify("NPC", "Started acting like an NPC")
	end)
	reg("unnpc", "Stop acting like an NPC", "", function()
		doNPC(false)
		_nvL.notify("NPC", "Stopped acting like an NPC")
	end)
	reg("stopnpc", "Stop acting like an NPC", "", function()
		doNPC(false)
		_nvL.notify("NPC", "Stopped acting like an NPC")
	end)
	do
		local wallTpConn = nil
		local _wallTpState = nil

		local function wallTpFlat(v)
			if typeof(v) ~= "Vector3" then return nil end
			v = Vector3.new(v.X, 0, v.Z)
			if v.Magnitude <= 0.05 then return nil end
			return v.Unit
		end

		local function wallTpHumModel(inst)
			if not (inst and typeof(inst) == "Instance") then return nil end
			local cur = inst
			while cur and cur ~= workspace do
				if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return cur end
				cur = cur.Parent
			end
			return nil
		end

		local function wallTpValidPart(part, char)
			if not (part and part:IsA("BasePart")) then return false end
			if char and part:IsDescendantOf(char) then return false end
			local ok, cc = pcall(function() return part.CanCollide end)
			if not ok or cc ~= true then return false end
			if wallTpHumModel(part) then return false end
			return true
		end

		local function wallTpStop(silent)
			if wallTpConn then wallTpConn:Disconnect(); wallTpConn = nil end
			_wallTpState = nil
			if not silent then _nvL.notify("WallTP", "Disabled") end
		end

		reg("walltp", "Toggle wall top teleport", "", {"wtp"}, function()
			if wallTpConn then
				wallTpStop()
				local prof = _G._nv_profileRuntime
				if prof and prof.drop then task.defer(prof.drop, prof, "walltp") end
				return
			end
			local st = { acc = 0, last = nil, t = 0 }
			_wallTpState = st
			wallTpConn = runService.Heartbeat:Connect(function(dt)
				st.acc = _nvN(st.acc) + _nvN(dt)
				if st.acc < 0.06 then return end
				st.acc = 0
				local char = _nvL.lp.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not (char and root and hum and hum.Health > 0) then return end
				local params = RaycastParams.new()
				pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
				pcall(function() params.FilterDescendantsInstances = { char } end)
				local rs = Vector3.new(2, 2, 1)
				local dist = 2.25
				local look = wallTpFlat(root.CFrame.LookVector)
				local right = wallTpFlat(root.CFrame.RightVector)
				local mv = wallTpFlat(hum.MoveDirection)
				local dirs = {}
				if mv    then dirs[#dirs+1] = mv    end
				if look  then dirs[#dirs+1] = look  ; dirs[#dirs+1] = -look  end
				if right then dirs[#dirs+1] = right ; dirs[#dirs+1] = -right end
				if #dirs == 0 then return end
				local best, bestD
				for _, dir in dirs do
					local res = workspace:Raycast(root.Position, dir * dist, params)
					if res and res.Instance and wallTpValidPart(res.Instance, char) and math.abs((res.Normal or Vector3.zero).Y) < 0.6 then
						local d = (res.Position - root.Position).Magnitude
						if not bestD or d < bestD then best = res ; bestD = d end
					end
				end
				if not best then st.last = nil; return end
				local part = best.Instance
				local now = os.clock()
				if st.last == part and now - st.t < 0.4 then return end
				local partTop = part.Position.Y + part.Size.Y * 0.5
				if root.Position.Y > partTop + 1.5 then return end
				st.last = part ; st.t = now
				local hip = tonumber(hum.HipHeight) or 2
				local pad = math.max(hip + rs.Y * 0.5 + 0.35, rs.Y + 1)
				local pos = Vector3.new(root.Position.X, partTop + pad, root.Position.Z)
				local lk = wallTpFlat(root.CFrame.LookVector) or Vector3.new(0,0,-1)
				local cf = CFrame.new(pos, pos + lk)
				pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
				pcall(function() root.CFrame = cf end)
				pcall(function() char:PivotTo(cf) end)
			end)
			_nvL.notify("WallTP", "Enabled")
		end)
		reg("unwalltp", "Disable wall top teleport", "", {"uwtp"}, function() wallTpStop() end)
	end
	do
		local spinPart = nil
		local spinThingy = nil

		local function doSpin(speed)
			if spinThingy and spinThingy.Parent and spinPart and spinPart.Parent then
				spinThingy.AngularVelocity = Vector3.new(0, speed, 0)
				_nvL.notify("Spin", "Spinning at speed " .. tostring(speed))
				return
			end
			if spinThingy then pcall(function() spinThingy:Destroy() end); spinThingy = nil end
			if spinPart   then pcall(function() spinPart:Destroy()   end); spinPart = nil end
			local char = _nvL.lp.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then _nvL.notify("Spin", "No character"); return end
			spinPart = createInstance("Part", {
				Anchored = false,
				CanCollide = false,
				Transparency = 1,
				Size = Vector3.new(1, 1, 1),
				CFrame = root.CFrame,
				Parent = workspace,
			})
			spinThingy = createInstance("BodyAngularVelocity", { Parent = spinPart, MaxTorque = Vector3.new(0, math.huge, 0), AngularVelocity = Vector3.new(0, speed, 0) })
			local weld = createInstance("WeldConstraint", { Part0 = spinPart, Part1 = root, Parent = spinPart })
			_nvL.notify("Spin", "Spinning at speed " .. tostring(speed))
		end

		local function doUnspin()
			if spinThingy then pcall(function() spinThingy:Destroy() end); spinThingy = nil end
			if spinPart   then pcall(function() spinPart:Destroy()   end); spinPart = nil end
			_nvL.notify("Spin", "Stopped")
		end

		reg("spin",   "Spin your character",   "<n>", {"sn"}, function(parts) doSpin(tonumber(parts[2]) or 20) end)
		reg("unspin", "Stop spinning",         "", {"usn"},         function() doUnspin() end)
	end
	do
		local hamsterActive = false
		local hamsterSpeed = 30
		local hamsterRenderConn = nil
		local hamsterJumpConn = nil
		local hamsterDiedConn = nil
		local hamsterBall = nil
		local hamsterOldCollide = {}
		local hamsterOldCamSubj = nil
		local hamsterRootState = nil
		local hamsterHumState = nil

		local function hamsterCleanup(silent)
			hamsterActive = false
			if hamsterRenderConn then hamsterRenderConn:Disconnect(); hamsterRenderConn = nil end
			if hamsterJumpConn   then hamsterJumpConn:Disconnect(); hamsterJumpConn = nil end
			if hamsterDiedConn   then hamsterDiedConn:Disconnect(); hamsterDiedConn = nil end
			if hamsterBall and hamsterRootState then
				pcall(function()
					hamsterBall.Shape = hamsterRootState.Shape
					hamsterBall.Size = hamsterRootState.Size
					hamsterBall.Transparency = hamsterRootState.Transparency
					hamsterBall.Material = hamsterRootState.Material
				end)
			end
			if hamsterHumState then
				local char = _nvL.lp.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum then pcall(function()
					hum.HipHeight = hamsterHumState.HipHeight
					hum.PlatformStand = hamsterHumState.PlatformStand
					hum.AutoRotate = hamsterHumState.AutoRotate
				end) end
			end
			for part, col in hamsterOldCollide do
				pcall(function() part.CanCollide = col end)
			end
			hamsterOldCollide = {}
			local cam = workspace.CurrentCamera
			if cam and hamsterOldCamSubj then
				pcall(function() cam.CameraSubject = hamsterOldCamSubj end)
			end
			hamsterBall = nil ; hamsterRootState = nil ; hamsterHumState = nil ; hamsterOldCamSubj = nil
			if not silent then _nvL.notify("Hamster", "Disabled") end
		end

		reg("hamster", "Turn into a hamster ball", "<n>", {"hm"}, function(parts)
			if hamsterActive then
				local v = tonumber(parts[2])
				if v then hamsterSpeed = v; _nvL.notify("Hamster", "Speed " .. v, 3) else _nvL.notify("Hamster", "Already enabled") end
				return
			end
			hamsterSpeed = tonumber(parts[2]) or 30
			local JUMP_POWER = 60
			local JUMP_GAP = 0.3
			local char = _nvL.lp.Character
			if not char then _nvL.notify("Hamster", "No character"); return end
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			local ball = char:FindFirstChild("HumanoidRootPart")
			if not humanoid or not ball then _nvL.notify("Hamster", "Missing humanoid/root"); return end
			local cam = workspace.CurrentCamera
			hamsterOldCamSubj = cam and cam.CameraSubject or nil
			hamsterOldCollide = {}
			hamsterRootState = { Shape=ball.Shape, Size=ball.Size, Transparency=ball.Transparency, Material=ball.Material }
			hamsterHumState = { HipHeight=humanoid.HipHeight, PlatformStand=humanoid.PlatformStand, AutoRotate=humanoid.AutoRotate }
			for _, v in char:GetDescendants() do
				if v:IsA("BasePart") then hamsterOldCollide[v] = v.CanCollide ; v.CanCollide = false end
			end
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(5, 5, 5)
			local params = RaycastParams.new()
			pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
			pcall(function() params.FilterDescendantsInstances = { char } end)
			hamsterActive = true
			hamsterBall = ball
			if cam then cam.CameraSubject = ball end
			local CONTROL_RESPONSE = 12
			local MAX_ANGULAR_SPEED = 30
			hamsterRenderConn = runService.PreSimulation:Connect(function(delta)
				if not hamsterActive or not ball.Parent or not humanoid.Parent then return end
				ball.CanCollide = true
				humanoid.PlatformStand = true
				if game:GetService("UserInputService"):GetFocusedTextBox() then return end
				local move = humanoid.MoveDirection
				local horizontalMove = Vector3.new(move.X, 0, move.Z)
				local targetAngularVelocity = Vector3.zero
				if horizontalMove.Magnitude > 0.001 then
					local rollingAxis = Vector3.yAxis:Cross(horizontalMove.Unit)
					local angularSpeed = math.min(hamsterSpeed / (ball.Size.Y * 0.5), MAX_ANGULAR_SPEED)
					targetAngularVelocity = rollingAxis * angularSpeed
				end
				local alpha = 1 - math.exp(-CONTROL_RESPONSE * delta)
				ball.AssemblyAngularVelocity = ball.AssemblyAngularVelocity:Lerp(targetAngularVelocity, alpha)
			end)
			hamsterJumpConn = game:GetService("UserInputService").JumpRequest:Connect(function()
				if not hamsterActive or not ball or not ball.Parent then return end
				local res = workspace:Raycast(ball.Position, Vector3.new(0, -((ball.Size.Y/2)+JUMP_GAP), 0), params)
				if res then ball.Velocity = ball.Velocity + Vector3.new(0, JUMP_POWER, 0) end
			end)
			hamsterDiedConn = humanoid.Died:Connect(function()
				hamsterCleanup(true)
				local prof = _G._nv_profileRuntime
				if prof and prof.drop then prof:drop("hamster") end
			end)
			_nvL.notify("Hamster", "Enabled ,  jump with space!")
		end)
		reg("unhamster", "Disable hamster ball", "", {"uhm"}, function()
			if not hamsterActive then _nvL.notify("Hamster", "Not active"); return end
			hamsterCleanup(false)
		end)
	end
end
