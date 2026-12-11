return function(env)
local C = env.C
local _cs = env._cs
local _nvL = env._nvL
local _nvN = env._nvN
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local players = env.players
local reg = env.reg
local runService = env.runService
local tween = env.tween
local userInputService = env.userInputService
	do
		local heliTrack, heliAnim, heliSound, heliDiedConn
		local HELI_ANIM = "129132611803602"
		local HELI_SOUND = "99103708154004"

		local function stopHelicopter(keepFly)
			if heliDiedConn then pcall(function() heliDiedConn:Disconnect() end) ; heliDiedConn = nil end
			if heliTrack then pcall(function() heliTrack:Stop(0) end) ; heliTrack = nil end
			if heliAnim then pcall(function() heliAnim:Destroy() end) ; heliAnim = nil end
			if heliSound then
				pcall(function() heliSound:Stop() end)
				pcall(function() heliSound:Destroy() end)
				heliSound = nil
			end
			if not keepFly then
				_nvL.NOFLY()
			end
		end

		reg("helicopter", "Fly while spinning like a helicopter", "", {"heli"}, function()
			local char = _nvL.lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and getRootPart(char)
			if not hum or not root then
				_nvL.notify("Helicopter", "No character")
				return
			end

			stopHelicopter(true)
			_nvL.NOFLY()
			task.wait()
			_nvL.sFLY()

			local animator = hum:FindFirstChildOfClass("Animator")
			if not animator then
				animator = createInstance("Animator", { Parent = hum })
			end

			local anim = nil
			local okObjs, objs = pcall(function()
				return game:GetObjects("rbxassetid://" .. HELI_ANIM)
			end)
			if okObjs and objs and #objs > 0 then
				local item = objs[1]
				if item:IsA("Animation") then
					anim = item
				else
					anim = item:FindFirstChildWhichIsA("Animation", true)
				end
			end
			if not anim then
				anim = createInstance("Animation", { AnimationId = "rbxassetid://" .. HELI_ANIM })
			end
			heliAnim = anim

			local okLoad, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if okLoad and track then
				heliTrack = track
				heliTrack.Priority = Enum.AnimationPriority.Action4
				heliTrack.Looped = true
				pcall(function() heliTrack:Play(0.1, 1, 1) end)
			end

			heliSound = createInstance("Sound", {
				Name = "NovolineHelicopter",
				SoundId = "rbxassetid://" .. HELI_SOUND,
				Volume = 0.35,
				Looped = true,
				RollOffMode = Enum.RollOffMode.InverseTapered,
				Parent = root,
			})
			pcall(function() heliSound:Play() end)

			heliDiedConn = hum.Died:Connect(function()
				stopHelicopter(false)
				local prof = _G._nv_profileRuntime
				if prof and prof.drop then prof:drop("helicopter") end
			end)

			_nvL.notify("Helicopter", "Enabled ,  ;unhelicopter to stop")
		end)

		reg("unhelicopter", "Stop helicopter fly + anim", "", {"unheli", "noheli"}, function()
			stopHelicopter(false)
			_nvL.notify("Helicopter", "Disabled")
		end)
	end
	local function flingRestore()
		local saved = _cs.flingSaved
		_cs.flingSaved = nil
		if not saved then return end
		for part, was in saved do
			if part.Parent then
				pcall(function()
					part.CustomPhysicalProperties = was[1]
					part.Massless = was[2]
				end)
			end
		end
	end
	reg("fling",       "Spin fling yourself",       "", {"fl"},   function()
		if not _nvL.lp.Character or not getRootPart(_nvL.lp.Character) then return end
		_cs.flingActive = false
		_cs.flingSaved = _cs.flingSaved or {}
		for _, part in _nvL.lp.Character:GetDescendants() do
			if part:IsA("BasePart") then
				if not _cs.flingSaved[part] then _cs.flingSaved[part] = {part.CustomPhysicalProperties, part.Massless} end
				part.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5)
			end
		end
		_G._nvMove.setNoclip("fling", true)
		task.wait(0.1)
		local spin = createInstance("BodyAngularVelocity", {
			Parent = getRootPart(_nvL.lp.Character),
			AngularVelocity = Vector3.new(0, 99999, 0),
			MaxTorque = Vector3.new(0, math.huge, 0),
			P = math.huge,
		})
		for _, v in _nvL.lp.Character:GetChildren() do
			if v:IsA("BasePart") then v.Massless = true end
		end
		_cs.flingActive = true
		if _cs.flingDiedConn then _cs.flingDiedConn:Disconnect() end
		_cs.flingDiedConn = _nvL.lp.Character:FindFirstChildOfClass("Humanoid").Died:Connect(function()
			_cs.flingActive = false
			_G._nvMove.setNoclip("fling", false)
			flingRestore()
			local prof = _G._nv_profileRuntime
			if prof and prof.drop then prof:drop("fling") end
		end)
		task.spawn(function()
			repeat
				local root = getRootPart(_nvL.lp.Character)
				if root then
					for _, v in root:GetChildren() do
						if v.ClassName == "BodyAngularVelocity" then v.AngularVelocity = Vector3.new(0, 99999, 0) end
					end
				end
				task.wait(0.2)
				local root2 = getRootPart(_nvL.lp.Character)
				if root2 then
					for _, v in root2:GetChildren() do
						if v.ClassName == "BodyAngularVelocity" then v.AngularVelocity = Vector3.zero end
					end
				end
				task.wait(0.1)
			until not _cs.flingActive
		end)
	end)
	reg("unfling",     "Stop flinging",             "", {"ufl", "nofling"},   function()
		_cs.flingActive = false
		if _cs.flingDiedConn then _cs.flingDiedConn:Disconnect() ; _cs.flingDiedConn = nil end
		task.wait(0.1)
		if _nvL.lp.Character and getRootPart(_nvL.lp.Character) then
			for _, v in getRootPart(_nvL.lp.Character):GetChildren() do
				if v.ClassName == "BodyAngularVelocity" then v:Destroy() end
			end
			local root = getRootPart(_nvL.lp.Character)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		flingRestore()
		_G._nvMove.setNoclip("fling", false)
	end)
	local _cwOriginals = {}
	reg("creepywalk",  "Creepy looped walk/run anim", "", {"cw"}, function()
		local char = _nvL.lp.Character ; if not char then return end
		local animScript = char:FindFirstChild("Animate")
		if not animScript then return end

		local CREEPY_ID = "rbxassetid://88508412373927"
		_cwOriginals = {}

		for _, slotName in {"walk", "run"} do
			local slot = animScript:FindFirstChild(slotName)
			if slot then
				for _, desc in slot:GetDescendants() do
					if desc:IsA("Animation") then
						_cwOriginals[desc] = desc.AnimationId
						desc.AnimationId = CREEPY_ID
					end
				end
			end
		end

		animScript.Disabled = true
		task.wait(0.1)
		animScript.Disabled = false
	end)
	reg("uncreepywalk", "Restore walk/run animation",  "", {"ucw"}, function()
		local char = _nvL.lp.Character
		if not char then _cwOriginals = {} ; return end
		local animScript = char:FindFirstChild("Animate")

		if animScript then
			for anim, origId in _cwOriginals do
				if anim and anim.Parent then
					anim.AnimationId = origId
				end
			end
			animScript.Disabled = true
			task.wait(0.1)
			animScript.Disabled = false
		end
		_cwOriginals = {}
	end)
	reg("facebang",    "Open facebang control panel","", {"fb"},   function()
		local pnl = _cs.fbBuild()
		pnl.Visible = not pnl.Visible
	end)
	reg("unfacebang",  "Stop facebang",             "", {"ufb"},   function()
		if _cs.fbStopNow then _cs.fbStopNow() end
	end)
	reg("facebang2",   "Open facebang2 panel - weld method. Do not use on shitty executors.","", function()
		local pnl = _cs.fb2Build()
		pnl.Visible = not pnl.Visible
	end)
	reg("unfacebang2", "Stop facebang2 - weld method. Do not use on shitty executors.","",   function()
		pcall(function()
			local st = _G._nvFB2
			if not st then return end
			st.active = false
			st.target = nil
			if st.hconn then st.hconn:Disconnect() ; st.hconn = nil end
			pcall(function()
				if st.physConn then st.physConn:Disconnect() end
			end)
			pcall(function()
				if st.followConn then st.followConn:Disconnect() end
			end)
			st.physConn = nil
			st.followConn = nil
			pcall(function()
				local r = getRootPart(_nvL.lp.Character)
				if r and r.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(r, nil)
				end
			end)
			if st.enableAnims then st.enableAnims(_nvL.lp.Character) end
			if st.paint then st.paint(false) end
		end)
	end)
	reg("bang", "Open bang control panel", "", {"bng"}, function()
		pcall(function()
			local pnl = _cs.bangBuild()
			pnl.Visible = not pnl.Visible
		end)
	end)
	reg("bang2", "Open bang2 panel - weld method. Do not use on shitty executors.", "", {"bng2"}, function()
		pcall(function()
			local pnl = _cs.bg2Build()
			pnl.Visible = not pnl.Visible
		end)
	end)
	reg("unbang2", "Stop bang2 - weld method. Do not use on shitty executors.", "", {"ubng2"}, function()
		pcall(function()
			local st = _G._nvBG2
			if not st then return end
			st.active = false ; st.target = nil
			if st.hconn then st.hconn:Disconnect() ; st.hconn = nil end
			pcall(function()
				if st.physConn then st.physConn:Disconnect() end
			end)
			pcall(function()
				if st.followConn then st.followConn:Disconnect() end
			end)
			st.physConn = nil
			st.followConn = nil
			pcall(function()
				local r = getRootPart(_nvL.lp.Character)
				if r and r.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(r, nil)
				end
			end)
			if st.enableAnims then st.enableAnims(_nvL.lp.Character) end
			if st.paint then st.paint(false) end
		end)
	end)
	do
	local rideJump = {}
	local function endRide(name, stop)
		if rideJump[name] then rideJump[name]:Disconnect() ; rideJump[name] = nil end
		pcall(stop)
		local prof = _G._nv_profileRuntime
		if prof and prof.remove then prof:remove(name) end
		if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
		if _G._nv_syncCmdRowToggles then task.defer(pcall, _G._nv_syncCmdRowToggles) end
	end
	local function watchRide(name, stop)
		if rideJump[name] then rideJump[name]:Disconnect() end
		rideJump[name] = userInputService.JumpRequest:Connect(function() endRide(name, stop) end)
	end
	local function stopHeadsit()
		if _nvL.hsConn2 then _nvL.hsConn2:Disconnect() ; _nvL.hsConn2 = nil end
		_nvL.hsTarget = nil
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum2 then hum2.Sit = false end
	end
	local function stopBackpack()
		if _nvL.bpConn2 then _nvL.bpConn2:Disconnect() ; _nvL.bpConn2 = nil end
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum2 then hum2.Sit = false end
	end
	local function stopWeldRide(flag, physKey, followKey)
		_G[flag] = false
		pcall(function() if _G[physKey] then _G[physKey]:Disconnect() end end)
		pcall(function() if _G[followKey] then _G[followKey]:Disconnect() end end)
		_G[physKey] = nil
		_G[followKey] = nil
		pcall(function()
			local r = getRootPart(_nvL.lp.Character)
			if r and r.Parent and typeof(sethiddenproperty) == "function" then
				_G._nv_setRepRoot(r, nil)
			end
		end)
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum2 then hum2.Sit = false end
	end
	local function stopHeadsit2()
		_G._nvHS2Target = nil
		stopWeldRide("_nvHS2", "_nvHS2phys", "_nvHS2follow")
	end
	local function stopBackpack2() stopWeldRide("_nvBP2", "_nvBP2phys", "_nvBP2follow") end

	reg("headsit",     "Sit on player's head",      "<p>", {"hs"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		if _nvL.hsConn2 then _nvL.hsConn2:Disconnect() end
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum2 then hum2.Sit = true end
		_nvL.hsConn2 = runService.Heartbeat:Connect(function()
			local seated = hum2 and hum2.Parent == _nvL.lp.Character and hum2.Sit
			if p.Parent and p.Character and getRootPart(p.Character) and getRootPart(_nvL.lp.Character) and seated then
				local myRoot = getRootPart(_nvL.lp.Character)
				myRoot.CFrame = getRootPart(p.Character).CFrame * CFrame.new(0, 1.6, 0.4)
				myRoot.AssemblyLinearVelocity = Vector3.zero ; myRoot.AssemblyAngularVelocity = Vector3.zero
			elseif not (p.Parent and getRootPart(_nvL.lp.Character) and seated) then
				task.defer(endRide, "headsit", stopHeadsit)
			end
		end)
		_nvL.hsTarget = p
		watchRide("headsit", stopHeadsit)
	end)
	reg("unheadsit",   "Stop headsitting",          "", {"uhs"},   function()
		endRide("headsit", stopHeadsit)
	end)

	reg("headsit2",    "Sit on player's head - weld method. Do not use on shitty executors.", "<p>", {"hs2"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		_G._nvHS2 = false
		_G._nvHS2Target = nil
		pcall(function() if _G._nvHS2phys then _G._nvHS2phys:Disconnect() end end)
		pcall(function() if _G._nvHS2follow then _G._nvHS2follow:Disconnect() end end)
		_G._nvHS2phys = nil
		_G._nvHS2follow = nil
		pcall(function()
			local r = getRootPart(_nvL.lp.Character)
			if r and r.Parent and typeof(sethiddenproperty) == "function" then
				_G._nv_setRepRoot(r, nil)
			end
		end)
		local myChar = _nvL.lp.Character
		local myRoot = myChar and getRootPart(myChar)
		local hum2 = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myRoot or not hum2 then return end
		hum2.Sit = true
		_G._nvHS2 = true
		_G._nvHS2Target = p
		_G._nvHS2phys = runService.Heartbeat:Connect(function()
			if not _G._nvHS2 then return end
			pcall(function()
				local root = getRootPart(_nvL.lp.Character)
				local tp = p.Character and (p.Character:FindFirstChild("Head") or getRootPart(p.Character))
				if tp and root and root.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(root, tp)
				end
			end)
		end)
		_G._nvHS2follow = runService.PreSimulation:Connect(function()
			if not _G._nvHS2 then return end
			local char = _nvL.lp.Character
			local root = char and getRootPart(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not p.Parent or not hum or not hum.Sit or not root then
				_G._nvHS2 = false
				task.defer(endRide, "headsit2", stopHeadsit2)
				return
			end
			pcall(function()
				local tp = p.Character and (p.Character:FindFirstChild("Head") or getRootPart(p.Character))
				if not tp then return end
				root.CFrame = tp.CFrame * CFrame.new(0, 1.6, 0.4)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end)
		end)
		watchRide("headsit2", stopHeadsit2)
		_nvL.notify("Headsit2", "Attached to " .. p.Name .. "'s head, jump to detach")
	end)
	reg("unheadsit2",  "Stop headsit2 - weld method. Do not use on shitty executors.","", {"uhs2"},   function()
		endRide("headsit2", stopHeadsit2)
	end)

	reg("backpack",    "Ride on player's back",     "<p>", {"bp"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		if _nvL.bpConn2 then _nvL.bpConn2:Disconnect() end
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum2 then hum2.Sit = true end
		_nvL.bpConn2 = runService.Heartbeat:Connect(function()
			if p.Character and getRootPart(p.Character) and getRootPart(_nvL.lp.Character) and hum2 and hum2.Sit then
				local myRoot = getRootPart(_nvL.lp.Character)
				myRoot.CFrame = getRootPart(p.Character).CFrame * CFrame.new(0, -0.3, 1.0) * CFrame.Angles(0, math.pi, 0)
				myRoot.AssemblyLinearVelocity = Vector3.zero ; myRoot.AssemblyAngularVelocity = Vector3.zero
			else
				task.defer(endRide, "backpack", stopBackpack)
			end
		end)
		watchRide("backpack", stopBackpack)
	end)
	reg("unbackpack",  "Stop riding back",          "", {"ubp"},   function()
		endRide("backpack", stopBackpack)
	end)

	reg("backpack2",   "Ride on player's back - weld method. Do not use on shitty executors.", "<p>", function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		_G._nvBP2 = false
		pcall(function() if _G._nvBP2phys then _G._nvBP2phys:Disconnect() end end)
		pcall(function() if _G._nvBP2follow then _G._nvBP2follow:Disconnect() end end)
		_G._nvBP2phys = nil
		_G._nvBP2follow = nil
		pcall(function()
			local r = getRootPart(_nvL.lp.Character)
			if r and r.Parent and typeof(sethiddenproperty) == "function" then
				_G._nv_setRepRoot(r, nil)
			end
		end)
		local myChar = _nvL.lp.Character
		local myRoot = myChar and getRootPart(myChar)
		local hum2 = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myRoot or not hum2 then return end
		pcall(function() hum2.Sit = true end)
		_G._nvBP2 = true
		_G._nvBP2phys = runService.Heartbeat:Connect(function()
			if not _G._nvBP2 then return end
			pcall(function()
				local root = getRootPart(_nvL.lp.Character)
				local tp = p.Character and getRootPart(p.Character)
				if tp and root and root.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(root, tp)
				end
			end)
		end)
		_G._nvBP2follow = runService.PreSimulation:Connect(function()
			if not _G._nvBP2 then return end
			local char = _nvL.lp.Character
			local root = char and getRootPart(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or not hum.Sit or not root then
				_G._nvBP2 = false
				task.defer(endRide, "backpack2", stopBackpack2)
				return
			end
			pcall(function()
				local tp = p.Character and getRootPart(p.Character)
				if not tp then return end
				root.CFrame = tp.CFrame * CFrame.new(0, -0.3, 1.0) * CFrame.Angles(0, math.pi, 0)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end)
		end)
		watchRide("backpack2", stopBackpack2)
		_nvL.notify("Backpack2", "Attached to " .. p.Name .. ", jump to detach")
	end)
	reg("unbackpack2", "Stop backpack2 - weld method. Do not use on shitty executors.","",   function()
		endRide("backpack2", stopBackpack2)
	end)
	end
	do
	local SS_OFFSET = CFrame.new(0.95, -0.22, 0.52)
	local function nvShoulderSitCF(char)
		if not char then return nil end
		local cf = nil
		pcall(function()
			local head = char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				cf = head.CFrame * SS_OFFSET
				return
			end
			local root = getRootPart(char)
			if root then
				cf = root.CFrame * CFrame.new(1.1, 1.28, 0.52)
			end
		end)
		return cf
	end
	local function stopShoulderSit()
		pcall(function()
			if _nvL.ssConn then _nvL.ssConn:Disconnect() end
		end)
		_nvL.ssConn = nil
		pcall(function()
			local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
			if hum2 then hum2.Sit = false end
		end)
	end
	local function stopShoulderSit2()
		_G._nvSS2 = false
		pcall(function() if _G._nvSS2phys then _G._nvSS2phys:Disconnect() end end)
		pcall(function() if _G._nvSS2follow then _G._nvSS2follow:Disconnect() end end)
		_G._nvSS2phys = nil
		_G._nvSS2follow = nil
		pcall(function()
			local r = getRootPart(_nvL.lp.Character)
			if r and r.Parent and typeof(sethiddenproperty) == "function" then
				_G._nv_setRepRoot(r, nil)
			end
		end)
		pcall(function()
			local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
			if hum2 then hum2.Sit = false end
		end)
	end

	reg("shouldersit", "Sit on a player's shoulder", "<p>", {"ssit"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		pcall(stopShoulderSit2)
		pcall(stopShoulderSit)
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		pcall(function() if hum2 then hum2.Sit = true end end)
		_nvL.ssConn = runService.Heartbeat:Connect(function()
			local tChar = p.Character
			if players:FindFirstChild(p.Name) and tChar and getRootPart(_nvL.lp.Character) and hum2 and hum2.Sit then
				local sitCF = nvShoulderSitCF(tChar)
				local myRoot = getRootPart(_nvL.lp.Character)
				if sitCF and myRoot then
					pcall(function()
						myRoot.CFrame = sitCF
						myRoot.AssemblyLinearVelocity = Vector3.zero
						myRoot.AssemblyAngularVelocity = Vector3.zero
					end)
				end
			else
				pcall(stopShoulderSit)
			end
		end)
		_nvL.notify("Shouldersit", "Sitting on " .. p.Name .. "'s shoulder")
	end)
	reg("unshouldersit", "Stop sitting on shoulder", "", {"ussit"}, function()
		stopShoulderSit()
		_nvL.notify("Shouldersit", "Stopped")
	end)

	reg("shouldersit2", "Sit on a player's shoulder - weld method. Do not use on shitty executors.", "<p>", {"ssit2"}, function(a)
		local targets = findPlayers(a[2])
		if #targets == 0 then
			local myRoot0 = getRootPart(_nvL.lp.Character)
			local best, bestD = nil, 1e9
			if myRoot0 then
				for _, pl in players:GetPlayers() do
					if pl ~= _nvL.lp and pl.Character then
						local r = getRootPart(pl.Character)
						if r then
							local d = (r.Position - myRoot0.Position).Magnitude
							if d < bestD then bestD = d ; best = pl end
						end
					end
				end
			end
			if best then targets = {best} end
		end
		if #targets == 0 then _nvL.notify("Shouldersit2", "Player not found") ; return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		stopShoulderSit()
		pcall(stopShoulderSit2)
		local myChar = _nvL.lp.Character
		local myRoot = myChar and getRootPart(myChar)
		local hum2 = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myRoot or not hum2 then
			_nvL.notify("Shouldersit2", "No character")
			return
		end
		pcall(function() hum2.Sit = true end)
		_G._nvSS2 = true
		_G._nvSS2phys = runService.Heartbeat:Connect(function()
			if not _G._nvSS2 then return end
			pcall(function()
				local root = getRootPart(_nvL.lp.Character)
				local tp = p.Character and (p.Character:FindFirstChild("Head") or getRootPart(p.Character))
				if tp and root and root.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(root, tp)
				end
			end)
		end)
		_G._nvSS2follow = runService.PreSimulation:Connect(function()
			if not _G._nvSS2 then return end
			local char = _nvL.lp.Character
			local root = char and getRootPart(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or not hum.Sit or not root then
				pcall(stopShoulderSit2)
				return
			end
			pcall(function()
				local sitCF = nvShoulderSitCF(p.Character)
				if not sitCF then return end
				root.CFrame = sitCF
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end)
		end)
		_nvL.notify("Shouldersit2", "Attached to " .. p.Name .. "'s shoulder, jump to detach")
	end)
	reg("unshouldersit2", "Stop shouldersit2 - weld method. Do not use on shitty executors.", "", {"ussit2"}, function()
		stopShoulderSit2()
		_nvL.notify("Shouldersit2", "Stopped")
	end)
	end
	reg("carpet",      "Lie under player",          "<p>", {"cp"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return end
		local hum2 = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid") ; if not hum2 then return end
		if _cs.carpetLoop then _cs.carpetLoop:Disconnect() ; _cs.carpetLoop = nil end
		if _cs.carpetDied then _cs.carpetDied:Disconnect() ; _cs.carpetDied = nil end
		if _cs.carpetTrack then pcall(function() _cs.carpetTrack:Stop() end) ; _cs.carpetTrack = nil end
		if _cs.carpetAnim  then pcall(function() _cs.carpetAnim:Destroy() end) ; _cs.carpetAnim = nil end
		_cs.carpetAnim = createInstance("Animation", { AnimationId = "rbxassetid://282574440" })
		_cs.carpetTrack = hum2:LoadAnimation(_cs.carpetAnim) ; _cs.carpetTrack:Play(0.1, 1, 1)
		local tname = p.Name
		_cs.carpetDied = hum2.Died:Connect(function()
			if _cs.carpetLoop  then _cs.carpetLoop:Disconnect()  ; _cs.carpetLoop = nil end
			if _cs.carpetTrack then pcall(function() _cs.carpetTrack:Stop() end) ; _cs.carpetTrack = nil end
			if _cs.carpetAnim  then pcall(function() _cs.carpetAnim:Destroy() end) ; _cs.carpetAnim = nil end
			if _cs.carpetDied  then _cs.carpetDied:Disconnect()  ; _cs.carpetDied = nil end
			local prof = _G._nv_profileRuntime
			if prof and prof.drop then prof:drop("carpet") end
		end)
		_cs.carpetLoop = runService.Heartbeat:Connect(function()
			pcall(function()
				local tp = players:FindFirstChild(tname)
				if tp and tp.Character then getRootPart(_nvL.lp.Character).CFrame = getRootPart(tp.Character).CFrame end
			end)
		end)
	end)
	reg("uncarpet",    "Stop carpet",               "", {"ucp"},   function()
		if _cs.carpetLoop  then _cs.carpetLoop:Disconnect()  ; _cs.carpetLoop = nil end
		if _cs.carpetDied  then _cs.carpetDied:Disconnect()  ; _cs.carpetDied = nil end
		if _cs.carpetTrack then pcall(function() _cs.carpetTrack:Stop() end) ; _cs.carpetTrack = nil end
		if _cs.carpetAnim  then pcall(function() _cs.carpetAnim:Destroy() end) ; _cs.carpetAnim = nil end
	end)
	reg("stalk",       "Follow player silently",    "<p>", {"sk"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if _cs.stalkConn then _cs.stalkConn:Disconnect() end
		_cs.stalkTarget = p
		_cs.stalkConn = runService.Heartbeat:Connect(function()
			if _cs.stalkTarget ~= p then return end
			pcall(function()
				if p.Character then
					local myRoot = getRootPart(_nvL.lp.Character) ; local tRoot = getRootPart(p.Character)
					if myRoot and tRoot then myRoot.CFrame = tRoot.CFrame * CFrame.new(-3, 0, 5) end
				end
			end)
		end)
	end)
	reg("unstalk",     "Stop stalking",             "", {"usk"},   function()
		_cs.stalkTarget = nil
		if _cs.stalkConn then _cs.stalkConn:Disconnect() ; _cs.stalkConn = nil end
	end)
	local function stareFIXER(char, facePos)
		local root = getRootPart(char)
		if not root then return end
		local pos = root.Position
		local flatTarget = Vector3.new(facePos.X, pos.Y, facePos.Z)
		if (flatTarget - pos).Magnitude < 0.1 then return end
		root.CFrame = CFrame.new(pos, flatTarget)
	end
	reg("stare",    "Stare at a player",          "<p>", function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if _cs.stareConn then _cs.stareConn:Disconnect() ; _cs.stareConn = nil end
		if not (_nvL.lp.Character and getRootPart(_nvL.lp.Character)) then return end
		if not (p and p.Character and getRootPart(p.Character))  then return end
		local hum = _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.AutoRotate = false end
		_cs.stareConn = runService.RenderStepped:Connect(function()
			if _nvL.lp.Character and p.Character and getRootPart(p.Character) then
				stareFIXER(_nvL.lp.Character, getRootPart(p.Character).Position)
			elseif not players:FindFirstChild(p.Name) then
				_cs.stareConn:Disconnect() ; _cs.stareConn = nil
			end
		end)
	end)
	reg("unstare",  "Stop staring",               "",    function()
		if _cs.stareConn then _cs.stareConn:Disconnect() ; _cs.stareConn = nil end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.AutoRotate = true end
	end)
	reg("starenear","Stare at the closest player","",    function()
		if _cs.stareNearConn then _cs.stareNearConn:Disconnect() ; _cs.stareNearConn = nil end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.AutoRotate = false end
		local function getClosest()
			local char = _nvL.lp.Character
			if not (char and getRootPart(char)) then return nil end
			local closest, dist = nil, math.huge
			local pos = getRootPart(char).Position
			for _, p in players:GetPlayers() do
				if p ~= _nvL.lp and p.Character and getRootPart(p.Character) then
					local d = (getRootPart(p.Character).Position - pos).Magnitude
					if d < dist then dist = d ; closest = p end
				end
			end
			return closest
		end
		_cs.stareNearConn = runService.RenderStepped:Connect(function()
			local char = _nvL.lp.Character
			if not (char and getRootPart(char)) then return end
			local target = getClosest()
			if target and target.Character and getRootPart(target.Character) then
				stareFIXER(char, getRootPart(target.Character).Position)
			end
		end)
	end)
	reg("unstarenear","Stop staring at closest",  "",    function()
		if _cs.stareNearConn then _cs.stareNearConn:Disconnect() ; _cs.stareNearConn = nil end
		local hum = _nvL.lp.Character and _nvL.lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.AutoRotate = true end
	end)
	do
	local function clearHeadstandParts()
		if _cs.headstandConn     then _cs.headstandConn:Disconnect()     ; _cs.headstandConn = nil end
		if _cs.headstandDied     then _cs.headstandDied:Disconnect()     ; _cs.headstandDied = nil end
		if _cs.headstandJumpConn then _cs.headstandJumpConn:Disconnect() ; _cs.headstandJumpConn = nil end
		for _, part in _cs.headstandParts do part:Destroy() end
		_cs.headstandParts = {}
	end

	local function stopHeadstand()
		clearHeadstandParts()
		local prof = _G._nv_profileRuntime
		if prof and prof.remove then
			prof:remove("headstand")
			if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
		end
	end

	reg("headstand","Stand on someone's head (jump to stop)", "<p>", {"hst"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then _nvL.notify("Headstand", "Player not found") ; return false end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return false end
		clearHeadstandParts()

		local char = _nvL.lp.Character ; if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid") ; if not hum then return false end

		_cs.headstandDied = hum.Died:Connect(stopHeadstand)
		_cs.headstandJumpConn = userInputService.JumpRequest:Connect(stopHeadstand)

		local thick = 1 ; local halfWidth = 2 ; local halfDepth = 2 ; local halfHeight = 3
		local walls = {
			{offset = CFrame.new(0,  0,  halfDepth  + thick/500), size = Vector3.new(4, 6, thick)},
			{offset = CFrame.new(0,  0, -(halfDepth + thick/500)), size = Vector3.new(4, 6, thick)},
			{offset = CFrame.new( halfWidth + thick/500, 0, 0),   size = Vector3.new(thick, 6, 4)},
			{offset = CFrame.new(-(halfWidth + thick/500), 0, 0), size = Vector3.new(thick, 6, 4)},
			{offset = CFrame.new(0,  halfHeight + thick/500, 0),  size = Vector3.new(4, thick, 4)},
			{offset = CFrame.new(0, -(halfHeight + thick/500), 0), size = Vector3.new(4, thick, 4)},
		}
		for _, wall in walls do
			local part = createInstance("Part", {
				Size = wall.size,
				Anchored = true,
				CanCollide = true,
				Transparency = 1,
				Parent = workspace,
			})
			_cs.headstandParts[#_cs.headstandParts+1] = part
		end

		_cs.headstandConn = runService.PreSimulation:Connect(function()
			local plrChar = p.Character
			if players:FindFirstChild(p.Name) and plrChar and getRootPart(plrChar) and getRootPart(char) then
				local charRoot = getRootPart(char)
				charRoot.CFrame = getRootPart(plrChar).CFrame * CFrame.new(0, 4.6, 0.4)
				for i, wall in walls do
					if _cs.headstandParts[i] then _cs.headstandParts[i].CFrame = charRoot.CFrame * wall.offset end
				end
			else
				stopHeadstand()
			end
		end)
	return end)
	reg("unheadstand","Stop headstand", "", {"uhst"}, function() stopHeadstand() end)
	end
	do
	local function clearHeadstand2Parts()
		local s = _G._nvHS2st
		pcall(function() if s.conn then s.conn:Disconnect() end end)
		pcall(function() if s.diedConn then s.diedConn:Disconnect() end end)
		pcall(function() if s.jumpConn then s.jumpConn:Disconnect() end end)
		pcall(function() if s.physConn then s.physConn:Disconnect() end end)
		s.conn = nil
		s.diedConn = nil
		s.jumpConn = nil
		s.physConn = nil
		for _, part in s.parts do
			pcall(function() part:Destroy() end)
		end
		s.parts = {}
		pcall(function()
			local r = getRootPart(_nvL.lp.Character)
			if r and r.Parent and typeof(sethiddenproperty) == "function" then
				_G._nv_setRepRoot(r, nil)
			end
		end)
	end
	local function stopHeadstand2()
		clearHeadstand2Parts()
		local prof = _G._nv_profileRuntime
		if prof and prof.remove then
			prof:remove("headstand2")
			if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
		end
	end
	reg("headstand2","Stand on head - weld method, jump to stop. Do not use on shitty executors.", "<p>", function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then _nvL.notify("Headstand2", "Player not found") ; return false end
		local p = targets[1]
		if p == _nvL.lp then _nvL.notify("Chat", "Cannot target yourself.") ; return false end
		clearHeadstand2Parts()

		local char = _nvL.lp.Character       ; if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid") ; if not hum then return false end
		local s = _G._nvHS2st

		s.diedConn = hum.Died:Connect(stopHeadstand2)
		s.jumpConn = userInputService.JumpRequest:Connect(stopHeadstand2)

		local thick = 1 ; local halfWidth = 2 ; local halfDepth = 2 ; local halfHeight = 3
		local walls = {
			{offset = CFrame.new(0,  0,  halfDepth  + thick/500), size = Vector3.new(4, 6, thick)},
			{offset = CFrame.new(0,  0, -(halfDepth + thick/500)), size = Vector3.new(4, 6, thick)},
			{offset = CFrame.new( halfWidth + thick/500, 0, 0),   size = Vector3.new(thick, 6, 4)},
			{offset = CFrame.new(-(halfWidth + thick/500), 0, 0), size = Vector3.new(thick, 6, 4)},
			{offset = CFrame.new(0,  halfHeight + thick/500, 0),  size = Vector3.new(4, thick, 4)},
			{offset = CFrame.new(0, -(halfHeight + thick/500), 0), size = Vector3.new(4, thick, 4)},
		}
		for _, wall in walls do
			local part = createInstance("Part", {
				Size = wall.size,
				Anchored = true,
				CanCollide = true,
				Transparency = 1,
				Parent = workspace,
			})
			s.parts[#s.parts+1] = part
		end

		s.physConn = runService.Heartbeat:Connect(function()
			pcall(function()
				local root = getRootPart(_nvL.lp.Character)
				local tp = p.Character and getRootPart(p.Character)
				if tp and root and root.Parent and typeof(sethiddenproperty) == "function" then
					_G._nv_setRepRoot(root, tp)
				end
			end)
		end)

		s.conn = runService.PreSimulation:Connect(function()
			pcall(function()
				local plrChar = p.Character
				local myChar = _nvL.lp.Character
				if not (players:FindFirstChild(p.Name) and plrChar and myChar) then
					stopHeadstand2()
					return
				end
				local tgtRoot = getRootPart(plrChar)
				local charRoot = getRootPart(myChar)
				if not tgtRoot or not charRoot then
					stopHeadstand2()
					return
				end
				charRoot.CFrame = tgtRoot.CFrame * CFrame.new(0, 4.6, 0.4)
				charRoot.AssemblyLinearVelocity = Vector3.zero
				charRoot.AssemblyAngularVelocity = Vector3.zero
				for i, wall in walls do
					if s.parts[i] then s.parts[i].CFrame = charRoot.CFrame * wall.offset end
				end
			end)
		end)
		_nvL.notify("Headstand2", "Standing on " .. p.Name .. ", jump to stop")
	return end)
	reg("unheadstand2","Stop headstand2 - weld method. Do not use on shitty executors.", "", function() stopHeadstand2() end)
	end
	reg("asseat", "Open asseat panel, make people eat your ass.", "", {"as"}, function()
		_G._nvEnsurePanel("_asseatPanel", _G._initAsseatPanel or _initAsseatPanel)
		if _G._asseatPanel then
			_G._asseatPanel.Visible = not _G._asseatPanel.Visible
		end
	end)
	reg("unasseat", "Stop asseat", "", {"uas"}, function()
		if type(_G._nvAsseatStop) == "function" then
			_G._nvAsseatStop()
		end
		_nvL.notify("Asseat", "Disabled")
	end)
	reg("asseat2", "Open asseat2 panel - weld method. Do not use on shitty executors.", "", {"as2"}, function()
		_G._nvEnsurePanel("_asseat2Panel", _G._initAsseat2Panel or _initAsseat2Panel)
		if _G._asseat2Panel then
			_G._asseat2Panel.Visible = not _G._asseat2Panel.Visible
		end
	end)
	reg("unasseat2", "Stop asseat2 - weld method. Do not use on shitty executors.", "", {"uas2"}, function()
		if type(_G._nvAsseat2Stop) == "function" then
			_G._nvAsseat2Stop()
		end
		_nvL.notify("Asseat2", "Disabled")
	end)
	local _fakeoutActive = false
	reg("fakeout", "Briefly void yourself then snap back", "", {"fo"}, function()
		local char = _nvL.lp.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		local root = hum and hum.RootPart
		if not (root and hum) then
			_nvL.notify("Fakeout", "No character found")
			return
		end
		if _fakeoutActive then
			_nvL.notify("Fakeout", "Already running")
			return
		end
		_fakeoutActive = true
		task.spawn(function()
			local _savedCam = workspace.Camera.CameraType
			local savedDestroyHeight = workspace.FallenPartsDestroyHeight
			workspace.Camera.CameraType = Enum.CameraType.Fixed
			workspace.FallenPartsDestroyHeight = math.huge * -1
			local savedPos = root.CFrame
			root.CFrame = savedPos + Vector3.new(0, -1e3, 0)
			task.wait(0.5)
			root.CFrame = savedPos
			workspace.Camera.CameraType = Enum.CameraType.Custom
			workspace.FallenPartsDestroyHeight = savedDestroyHeight
			_fakeoutActive = false
			_nvL.notify("Fakeout", "Done")
		end)
	end)
	reg("annoy",    "Teleport around a player",   "<p>", {"an"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local p = targets[1]
		if _cs.annoyActive then return end
		_cs.annoyActive = true
		task.spawn(function()
			math.randomseed(tick())
			while _cs.annoyActive do
				local tChar = p.Character
				local tRoot = tChar and getRootPart(tChar)
				local myRoot = _nvL.lp.Character and getRootPart(_nvL.lp.Character)
				if not tRoot or not myRoot or not players:FindFirstChild(p.Name) then break end
				local offset = Vector3.new(math.random(-3,3), math.random(0,2), math.random(-3,3))
				myRoot.CFrame = CFrame.new(tRoot.Position + offset)
				task.wait(0.05)
			end
			_cs.annoyActive = false
		end)
	end, true)
	reg("unannoy",  "Stop annoying",               "", {"uan"}, function() _cs.annoyActive = false end)
	reg("touchfling",     "Open TouchFling panel (fling + no-clip toggles)", "", function()
		_G._nvEnsurePanel("_touchFlingPanel", _G._initTouchFlingPanel or _initTouchFlingPanel)
		if _G._touchFlingPanel then _G._touchFlingPanel.Visible = not _G._touchFlingPanel.Visible end
	end)
	reg("delete",     "Hide a player's character",    "<p>", {"del", "remove"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		for _, p in targets do
			if p.Character then
				p.Character.Parent = game:GetService("Lighting")
				_nvL.notify("Delete", p.Name .. "'s character hidden")
			end
		end
	end)
	reg("recover",    "Restore a player's character", "<p>", {"rec"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		for _, p in targets do
			if p.Character and p.Character.Parent == game:GetService("Lighting") then
				p.Character.Parent = workspace
				_nvL.notify("Recover", p.Name .. " restored")
			else
				_nvL.notify("Recover", p.Name .. " is not deleted")
			end
		end
	end)
	local _loopDeleteConns = {}
	reg("loopdelete", "Keep hiding player on respawn","<p>", {"ld"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		for _, p in targets do
			if p.Character then p.Character.Parent = game:GetService("Lighting") end
			local c = p.CharacterAdded:Connect(function(char)
				task.wait() ; char.Parent = game:GetService("Lighting")
			end)
			_loopDeleteConns[p.Name] = c
		end
		_nvL.notify("LoopDelete", "Active on " .. targets[1].Name)
	end)
	reg("unloopdelete","Stop loop deleting player",   "<p>", {"uld"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		for _, p in targets do
			if _loopDeleteConns[p.Name] then
				_loopDeleteConns[p.Name]:Disconnect()
				_loopDeleteConns[p.Name] = nil
			end
		end
		_nvL.notify("LoopDelete", "Stopped")
	end)
	local _attachWeld = nil
	reg("attach",     "Weld yourself to a player",   "<p>", {"att"}, function(a)
		local targets = findPlayers(a[2]) ; if #targets == 0 then return end
		local root = _nvL.lp.Character and _nvL.lp.Character:FindFirstChild("HumanoidRootPart")
		local troot = targets[1].Character and targets[1].Character:FindFirstChild("HumanoidRootPart")
		if not root or not troot then return end
		if _attachWeld then _attachWeld:Destroy() end
		local w = createInstance("WeldConstraint", { Part0 = root, Part1 = troot, Parent = root })
		_attachWeld = w
		_nvL.notify("Attach", "Attached to " .. targets[1].Name)
	end)
	reg("unattach",   "Remove attach weld",           "", {"uatt"},    function()
		if _attachWeld then _attachWeld:Destroy() ; _attachWeld = nil end
		_nvL.notify("Attach", "Detached")
	end)
	reg("nilchar",    "Nil your character (server-side invisible)", "", {"nil"}, function()
		if _nvL.lp.Character then
			_nvL.lp.Character.Parent = nil
			_nvL.notify("NilChar", "Character nilled")
		end
	end)
	reg("unnilchar",  "Restore nilled character",    "", {"unil", "nonilchar"},    function()
		if _nvL.lp.Character then
			_nvL.lp.Character.Parent = workspace
			_nvL.notify("NilChar", "Restored")
		end
	end)
	do
		local LOOPFLING_ID = 0
		local Loopvoid = false
		local LOOPPROTECT = nil

		local function cleanProtect()
			if LOOPPROTECT then pcall(function() LOOPPROTECT:Destroy() end); LOOPPROTECT = nil end
		end

		local function getPlrHumLocal(ch)
			return ch and ch:FindFirstChildOfClass("Humanoid")
		end
		local function getRootLocal(ch)
			return ch and ch:FindFirstChild("HumanoidRootPart")
		end
		local function getHeadLocal(ch)
			return ch and ch:FindFirstChild("Head")
		end

		reg("loopfling", "Loop fling a player", "<p>", {"lfl"}, function(parts)
			local plrArg = parts[2]
			if not plrArg then _nvL.notify("LoopFling", "Usage: loopfling <p>"); return end
			local Targets = { plrArg }

			Loopvoid = false
			task.wait()
			Loopvoid = true
			LOOPFLING_ID = LOOPFLING_ID + 1

			local id = LOOPFLING_ID
			local AllBool = false

			local function alive()
				local ch = _nvL.lp.Character
				if not ch or not ch.Parent then return end
				local hum = getPlrHumLocal(ch)
				local root = getRootLocal(ch)
				if not hum or not root or hum.Health <= 0 then return end
				return ch, hum, root
			end

			local function waitAlive()
				local ch, hum, root = alive()
				while Loopvoid and id == LOOPFLING_ID and not ch do
					task.wait(0.1)
					ch, hum, root = alive()
				end
				return ch, hum, root
			end

			local function startsWith(a, b)
				a = tostring(a or ""):lower()
				b = tostring(b or ""):lower()
				return b ~= "" and a:sub(1, #b) == b
			end

			local function GetPlayer(Name)
				Name = tostring(Name or ""):lower()
				if Name == "all" or Name == "others" then AllBool = true; return end
				if Name == "random" then
					local list = players:GetPlayers()
					for i = #list, 1, -1 do if list[i] == _nvL.lp then table.remove(list, i) end end
					if #list > 0 then return list[math.random(#list)] end
					return
				end
				for _, x in players:GetPlayers() do
					if x ~= _nvL.lp and (startsWith(x.Name, Name) or startsWith(x.DisplayName, Name)) then return x end
				end
			return end

			local function SkidFling(TargetPlayer)
				if not Loopvoid or id ~= LOOPFLING_ID or TargetPlayer == _nvL.lp or TargetPlayer.Parent ~= players then return end
				cleanProtect()
				local Character, Humanoid, HRP = waitAlive()
				if not Character or not Humanoid or not HRP then cleanProtect(); return end
				local TCharacter = TargetPlayer.Character
				if not TCharacter or not TCharacter.Parent then cleanProtect(); return end
				local THumanoid = getPlrHumLocal(TCharacter)
				local TRootPart = getRootLocal(TCharacter)
				local THead = getHeadLocal(TCharacter)
				local Accessory = TCharacter:FindFirstChildOfClass("Accessory")
				local Handle = Accessory and Accessory:FindFirstChild("Handle")
				local function targetChangedOrLost(BasePart)
					local cur = TargetPlayer.Character
					return not cur or cur ~= TCharacter or not BasePart:IsDescendantOf(cur)
				end
				local BaseTarget = TRootPart or THead or Handle
				if not BaseTarget or not BaseTarget:IsA("BasePart") then cleanProtect(); return end
				local camera = workspace.CurrentCamera
				LOOPPROTECT = createInstance("Part", {
					Size = Vector3.new(1, 1, 1),
					Transparency = 1,
					CanCollide = false,
					Anchored = false,
					Massless = true,
					Parent = camera,
				})
				local weld = createInstance("WeldConstraint", { Part0 = HRP, Part1 = LOOPPROTECT, Parent = LOOPPROTECT })
				local bodyGyro = createInstance("BodyGyro", {
					MaxTorque = Vector3.new(400000, 400000, 400000),
					D = 1000,
					P = 2000,
					Parent = LOOPPROTECT,
				})
				local BV = createInstance("BodyVelocity", {
					Parent = LOOPPROTECT,
					Velocity = Vector3.new(math.random(-400,400), math.random(200,500), math.random(-400,400)),
					MaxForce = Vector3.new(1/0, 1/0, 1/0),
				})
				local oldFdh = workspace.FallenPartsDestroyHeight
				local oldCam = camera.CameraSubject
				if THead then camera.CameraSubject = THead
				elseif THumanoid then camera.CameraSubject = THumanoid end
				local function moveTo(cf)
					if not LOOPPROTECT or not Character.Parent or not HRP.Parent or Humanoid.Health <= 0 then return false end
					LOOPPROTECT.CFrame = cf
					pcall(function() Character:PivotTo(cf) end)
					HRP.CFrame = cf
					return true
				end
				local function FPos(BP, Pos, Ang)
					if not BP or not BP.Parent then return false end
					return moveTo(CFrame.new(BP.Position) * Pos * Ang)
				end
				local TimeToWait = 2
				local Time = tick()
				local Angle = 0
				repeat
					Character, Humanoid, HRP = alive()
					if not Character or not Humanoid or not HRP or not BaseTarget or not BaseTarget.Parent then break end
					Angle = _nvN(Angle) + 100
					if not FPos(BaseTarget, CFrame.new(0, 1.5, 0), CFrame.Angles(math.rad(Angle), 0, 0)) then break end
					task.wait()
					if not FPos(BaseTarget, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(Angle), 0, 0)) then break end
					task.wait()
				until not Loopvoid or id ~= LOOPFLING_ID or targetChangedOrLost(BaseTarget)
					or TargetPlayer.Parent ~= players or not alive() or tick() > Time + TimeToWait
				pcall(function() workspace.FallenPartsDestroyHeight = oldFdh end)
				pcall(function() camera.CameraSubject = alive() and select(2, alive()) or oldCam end)
				pcall(function() if BV then BV:Destroy() end end)
				cleanProtect()
			end

			_nvL.notify("LoopFling", "Started on " .. plrArg)

			task.spawn(function()
				while Loopvoid and id == LOOPFLING_ID do
					AllBool = false
					for _, x in Targets do GetPlayer(x) end
					if AllBool then
						for _, x in players:GetPlayers() do
							if x ~= _nvL.lp then pcall(SkidFling, x) end
						end
					else
						for _, x in Targets do
							local TPlayer = GetPlayer(x)
							if TPlayer and TPlayer ~= _nvL.lp then pcall(SkidFling, TPlayer) end
						end
					end
					task.wait(0.05)
				end
				cleanProtect()
			end)
		end)

		reg("unloopfling", "Stop loop flinging", "", {"ulfl"}, function()
			Loopvoid = false
			LOOPFLING_ID = LOOPFLING_ID + 1
			task.spawn(function()
				task.wait()
				cleanProtect()
			end)
			_nvL.notify("LoopFling", "Stopped")
		end)
	end
	reg("timestop", "Open timestop panel / freeze all players", "", {"ts"}, function()
		_G._nvEnsurePanel("_timestopPanel", _G._initTimestopPanel or _initTimestopPanel)
		if _G._timestopPanel then _G._timestopPanel.Visible = not _G._timestopPanel.Visible end
	end)
	reg("untimestop", "Unfreeze all players", "", {"uts"}, function()
		if _G._nvTimestopSetEnable then
			pcall(_G._nvTimestopSetEnable, false, true)
			return
		end
		for _, c in _G._timestopConns do pcall(function() c:Disconnect() end) end
		_G._timestopConns = {}
		for _, plr in players:GetPlayers() do
			if plr ~= _nvL.lp and plr.Character then
				for _, v in plr.Character:GetDescendants() do
					pcall(function() if v:IsA("BasePart") then v.Anchored = false end end)
				end
			end
		end
		_nvL.notify("Timestop", "Time resumed")
	end)
	do
		local suckLoop = nil
		local suckAnim = nil
		local suckDied = nil
		local doSucking = nil
		local suckWalls = {}

		local function cleanSuck()
			suckLoop = nil
			if doSucking then pcall(function() doSucking:Stop() end) end
			if suckAnim  then pcall(function() suckAnim:Destroy() end) end
			if suckDied  then pcall(function() suckDied:Disconnect() end) end
			for _, p in suckWalls do pcall(function() p:Destroy() end) end
			suckWalls = {}
		end

		reg("suck", "Suck a player", "<p> <n>", {"sc"}, function(parts)
			cleanSuck()
			local h = parts[2] ; local d = tonumber(parts[3])
			if not h then _nvL.notify("Suck", "Usage: suck <p> [speed]"); return end
			local targets = findPlayers(h)
			if #targets == 0 then _nvL.notify("Suck", "Player not found"); return end
			local plr = targets[1]
			local targetName = plr.Name
			local speed = d or 10
			local tweenDuration = 1 / speed
			local _tweenInfo = TweenInfo.new(tweenDuration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			suckAnim = createInstance("Animation")
			local char = _nvL.lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum then _nvL.notify("Suck", "No humanoid"); return end
			local isR15 = hum.RigType == Enum.HumanoidRigType.R15
			suckAnim.AnimationId = isR15 and "rbxassetid://5918726674" or "rbxassetid://189854234"
			doSucking = hum:LoadAnimation(suckAnim)
			doSucking:Play(0.1, 1, 1)
			doSucking:AdjustSpeed(speed)
			suckDied = hum.Died:Connect(function()
				cleanSuck()
				local prof = _G._nv_profileRuntime
				if prof and prof.drop then prof:drop("suck") end
			end)
			local thick = 0.2
			local halfWidth, halfDepth, halfHeight = 2, 2, 3
			local walls = {
				{offset=CFrame.new(0,0,halfDepth+thick/500),   size=Vector3.new(4,6,thick)},
				{offset=CFrame.new(0,0,-(halfDepth+thick/500)),size=Vector3.new(4,6,thick)},
				{offset=CFrame.new(halfWidth+thick/500,0,0),   size=Vector3.new(thick,6,4)},
				{offset=CFrame.new(-(halfWidth+thick/500),0,0),size=Vector3.new(thick,6,4)},
				{offset=CFrame.new(0,halfHeight+thick/500,0),  size=Vector3.new(4,thick,4)},
				{offset=CFrame.new(0,-(halfHeight+thick/500),0),size=Vector3.new(4,thick,4)},
			}
			for _, wall in walls do
				local part = createInstance("Part", {
					Size = wall.size,
					Anchored = true,
					CanCollide = true,
					Transparency = 1,
					Parent = workspace,
				})
				suckWalls[#suckWalls+1] = part
			end
			local TweenService = game:GetService("TweenService")
			suckLoop = true
			task.spawn(function()
				while suckLoop do
					local targetPlayer = players:FindFirstChild(targetName)
					local targetChar = targetPlayer and targetPlayer.Character
					local localChar = _nvL.lp.Character
					local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
					local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
					if targetRoot and localRoot then
						local fwdCF = targetRoot.CFrame * CFrame.new(0, -2.3, -2.5) * CFrame.Angles(0, math.pi, 0)
						local bwdCF = targetRoot.CFrame * CFrame.new(0, -2.3, -1.3) * CFrame.Angles(0, math.pi, 0)
						local tw1 = TweenService:Create(localRoot, TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {CFrame=fwdCF})
						tw1:Play() ; tw1.Completed:Wait()
						local tw2 = TweenService:Create(localRoot, TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {CFrame=bwdCF})
						tw2:Play() ; tw2.Completed:Wait()
						for i, wall in walls do
							if suckWalls[i] then suckWalls[i].CFrame = localRoot.CFrame * wall.offset end
						end
					end
					task.wait(0.1)
				end
			end)
			_nvL.notify("Suck", "Started on " .. targetName)
		end)
		reg("unsuck", "Stop suck", "", {"usc"}, function() cleanSuck(); _nvL.notify("Suck", "Stopped") end)
	end
end
