return function(env)
local _cs = env._cs
local _nvL = env._nvL
local cmdReg = env.cmdReg
local findPlayers = env.findPlayers
local getRootPart = env.getRootPart
local players = env.players
local reg = env.reg
local runService = env.runService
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
	local function me()
		local char = _nvL.lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return char, hum, char and getRootPart(char)
	end
	local function num(v, default, lo, hi)
		return math.clamp(tonumber(v) or default, lo, hi)
	end
	local function typing()
		return userInputService:GetFocusedTextBox() ~= nil
	end
	local function key(k)
		return not typing() and userInputService:IsKeyDown(k)
	end
	local function other(q)
		if not q or q == "" then return nil end
		for _, p in findPlayers(q) do
			if p ~= _nvL.lp then return p end
		end
		return nil
	end
	local function rootOf(p)
		local char = p and p.Character
		return char and getRootPart(char)
	end
	local function place(cf)
		local _, _, root = me()
		if not root then return false end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = cf
		return true
	end
	local function needPlayer(title, a)
		local p = other(a[2])
		if not p then _nvL.notify(title, "Player not found") return nil end
		if not rootOf(p) then _nvL.notify(title, p.DisplayName .. " has no character") return nil end
		return p
	end

	local function steer(hum, seat)
		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local right = cam.CFrame.RightVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.zAxis
		local fwd, side = 0, 0
		local md = hum.MoveDirection
		if md.Magnitude > 0.05 then
			fwd, side = md:Dot(flat), md:Dot(right)
		elseif seat and seat:IsA("VehicleSeat") and (seat.Throttle ~= 0 or seat.Steer ~= 0) then
			fwd, side = seat.Throttle, seat.Steer
		else
			fwd = (key(Enum.KeyCode.W) and 1 or 0) - (key(Enum.KeyCode.S) and 1 or 0)
			side = (key(Enum.KeyCode.D) and 1 or 0) - (key(Enum.KeyCode.A) and 1 or 0)
		end
		local up = ((key(Enum.KeyCode.E) or key(Enum.KeyCode.Space)) and 1 or 0) - ((key(Enum.KeyCode.Q) or key(Enum.KeyCode.LeftControl)) and 1 or 0)
		local dir = look * fwd + right * side + Vector3.yAxis * up
		if dir.Magnitude > 1 then dir = dir.Unit end
		return dir, flat
	end

	toggle("movement", "cframefly", {"cfly"}, "Fly by moving your position directly, gets past some anticheats", "<speed>", "CFrame fly", function(a)
		local speed = num(a[2], 60, 5, 800)
		local pos
		local conn = runService.Heartbeat:Connect(function(dt)
			local _, hum, root = me()
			if not (hum and root) then return end
			hum.PlatformStand = true
			local dir, flat = steer(hum)
			if not pos or (root.Position - pos).Magnitude > 4 then pos = root.Position end
			pos += dir * speed * dt
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(pos, pos + flat)
		end)
		return function()
			conn:Disconnect()
			local _, hum, root = me()
			if hum then hum.PlatformStand = false end
			if root then root.AssemblyLinearVelocity = Vector3.zero end
		end
	end)

	toggle("movement", "vfly", {"vehiclefly", "carfly"}, "Fly the vehicle you are sitting in", "<speed>", "Vehicle fly", function(a)
		local speed = num(a[2], 80, 5, 800)
		local _, hum = me()
		if not (hum and hum.SeatPart) then _nvL.notify("Vehicle fly", "Sit in a vehicle first") return nil end
		local pos
		local conn = runService.Heartbeat:Connect(function(dt)
			local _, h = me()
			local seat = h and h.SeatPart
			if not seat then return end
			local base = seat.AssemblyRootPart or seat
			local dir = steer(h, seat)
			if not pos or (base.Position - pos).Magnitude > 4 then pos = base.Position end
			pos += dir * speed * dt
			base.AssemblyLinearVelocity = Vector3.zero
			base.AssemblyAngularVelocity = Vector3.zero
			base.CFrame = base.CFrame.Rotation + pos
		end)
		return function() conn:Disconnect() end
	end)

	toggle("movement", "vehiclespeed", {"vspeed", "carspeed"}, "Raise the top speed of the car you drive", "<n>", "Vehicle speed", function(a)
		local top = num(a[2], 120, 10, 1000)
		local saved = {}
		local conn = runService.Heartbeat:Connect(function(dt)
			local _, hum = me()
			local seat = hum and hum.SeatPart
			if not (seat and seat:IsA("VehicleSeat")) then return end
			if saved[seat] == nil then saved[seat] = seat.MaxSpeed end
			seat.MaxSpeed = top
			if seat.Throttle == 0 then return end
			local base = seat.AssemblyRootPart or seat
			local heading = seat.CFrame.LookVector * seat.Throttle
			local v = base.AssemblyLinearVelocity
			local along = v:Dot(heading)
			if along < top then
				base.AssemblyLinearVelocity = v + heading * math.min(top - along, top * dt * 1.5)
			end
		end)
		return function()
			conn:Disconnect()
			for seat, was in saved do
				if seat.Parent then seat.MaxSpeed = was end
			end
		end
	end)

	local function shift(title, a, fn)
		local _, _, root = me()
		if not root then _nvL.notify(title, "No character") return false end
		place(fn(root, num(a[2], 10, -100000, 100000)))
		_nvL.notify(title, "Moved")
	end
	add("movement", "tpup", "Teleport straight up", "<n>", {}, function(a)
		return shift("TP up", a, function(root, n) return root.CFrame + Vector3.new(0, n, 0) end)
	end)
	add("movement", "tpdown", "Teleport straight down", "<n>", {}, function(a)
		return shift("TP down", a, function(root, n) return root.CFrame - Vector3.new(0, n, 0) end)
	end)
	add("movement", "thru", "Teleport forward through a wall", "<n>", {"through"}, function(a)
		return shift("Thru", a, function(root, n) return root.CFrame + root.CFrame.LookVector * n end)
	end)

	local function xyz(a)
		local x, y, z = tonumber(a[2]), tonumber(a[3]), tonumber(a[4])
		if not (x and y and z) then
			local packed = a[2] and string.split(a[2], ",")
			if packed and #packed == 3 then x, y, z = tonumber(packed[1]), tonumber(packed[2]), tonumber(packed[3]) end
		end
		if x and y and z then return Vector3.new(x, y, z) end
		return nil
	end
	add("movement", "tppos", "Teleport to x y z coordinates", "<x> <y> <z>", {"tpcoords"}, function(a)
		local pos = xyz(a)
		if not pos then _nvL.notify("TP pos", "Give x y z, like tppos 0 50 0") return false end
		local _, _, root = me()
		if not root then return false end
		place(root.CFrame.Rotation + pos)
		_nvL.notify("TP pos", string.format("%d, %d, %d", pos.X, pos.Y, pos.Z))
	end)
	add("movement", "offset", "Move yourself by x y z studs", "<x> <y> <z>", {}, function(a)
		local by = xyz(a)
		if not by then _nvL.notify("Offset", "Give x y z, like offset 0 10 0") return false end
		local _, _, root = me()
		if not root then return false end
		place(root.CFrame + by)
		_nvL.notify("Offset", "Moved")
	end)

	local lastDeath
	local function watchDeath(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum then return end
		hum.Died:Connect(function()
			local root = getRootPart(char) or char:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y > workspace.FallenPartsDestroyHeight + 5 then lastDeath = root.CFrame end
		end)
	end
	if _nvL.lp.Character then task.spawn(watchDeath, _nvL.lp.Character) end
	_nvL.lp.CharacterAdded:Connect(function(char) task.spawn(watchDeath, char) end)
	local function backTo(spot, char)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		if not root then return end
		local held, began = 0, os.clock()
		while root.Parent and held < 0.4 and os.clock() - began < 4 do
			if (root.Position - spot.Position).Magnitude > 4 then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = spot
				held = 0
			else
				held += runService.Heartbeat:Wait()
			end
		end
	end
	add("movement", "flashback", "Teleport to where you last died", "", {"lastdeath"}, function()
		if not lastDeath then _nvL.notify("Flashback", "You have not died yet") return false end
		place(lastDeath)
		_nvL.notify("Flashback", "Back where you died")
	end)
	toggle("movement", "autoflashback", {"autofb"}, "Go back to where you died every time you respawn", "", "Auto flashback", function()
		local conn = _nvL.lp.CharacterAdded:Connect(function(char)
			local spot = lastDeath
			if spot then task.spawn(backTo, spot, char) end
		end)
		return function() conn:Disconnect() end
	end)

	toggle("movement", "edgejump", {"ej"}, "Jump by itself when you walk off an edge", "", "Edge jump", function()
		local grounded = false
		local conn = runService.Heartbeat:Connect(function()
			local _, hum = me()
			if not hum then return end
			local now = hum.FloorMaterial ~= Enum.Material.Air
			if grounded and not now and hum:GetState() == Enum.HumanoidStateType.Freefall then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			grounded = now
		end)
		return function() conn:Disconnect() end
	end)

	toggle("movement", "flyjump", {"fj"}, "Hold jump to keep rising", "", "Fly jump", function()
		local conn = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (hum and root) or hum.Sit then return end
			if hum.Jump or key(Enum.KeyCode.Space) then
				local rise = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, math.max(rise, 30) * 0.8), v.Z)
			end
		end)
		return function() conn:Disconnect() end
	end)

	toggle("movement", "climb", {"wallclimb"}, "Climb any wall you walk into", "", "Climb", function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local conn = runService.Heartbeat:Connect(function()
			local char, hum, root = me()
			if not (hum and root) or hum.MoveDirection.Magnitude < 0.1 then return end
			params.FilterDescendantsInstances = {char}
			local hit = workspace:Raycast(root.Position, hum.MoveDirection.Unit * 2.8, params)
			if hit and math.abs(hit.Normal.Y) < 0.5 then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, hum.WalkSpeed), v.Z)
			end
		end)
		return function() conn:Disconnect() end
	end)

	toggle("movement", "jumpboost", {"jb"}, "Add extra height to every jump", "<n>", "Jump boost", function(a)
		local extra = num(a[2], 40, 1, 500)
		local was
		local conn = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (hum and root) then return end
			local now = hum:GetState()
			if now == Enum.HumanoidStateType.Jumping and was ~= now then
				task.defer(function()
					if root.Parent then root.AssemblyLinearVelocity += Vector3.new(0, extra, 0) end
				end)
			end
			was = now
		end)
		return function() conn:Disconnect() end
	end)

	toggle("character", "nofall", {"nofalldamage"}, "Slow down right before you hit the ground so falls do no damage", "", "No fall", function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local braking = false
		local conn = runService.Heartbeat:Connect(function(dt)
			local char, hum, root = me()
			if not (hum and root) then return end
			local v = root.AssemblyLinearVelocity
			if hum.FloorMaterial ~= Enum.Material.Air then braking = false return end
			if v.Y > (braking and -10 or -45) then return end
			params.FilterDescendantsInstances = {char}
			local reach = -v.Y * dt * 4 + hum.HipHeight + 8
			if workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params) then
				braking = true
				root.AssemblyLinearVelocity = Vector3.new(v.X, -10, v.Z)
			end
		end)
		return function() conn:Disconnect() end
	end)

	local function pushed(root)
		for _, d in root:GetChildren() do
			if d:IsA("BodyMover") or d:IsA("LinearVelocity") or d:IsA("VectorForce") or d:IsA("AlignPosition") then return true end
		end
		return false
	end
	toggle("character", "antiknockback", {"akb", "nokb"}, "Cancel hits that knock you around", "", "Anti knockback", function()
		local conn = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (hum and root) or hum.PlatformStand or hum.Sit or _cs.flingActive or pushed(root) then return end
			local v = root.AssemblyLinearVelocity
			local flat = Vector3.new(v.X, 0, v.Z)
			local cap = math.max(hum.WalkSpeed * 1.6, 30)
			if flat.Magnitude > cap or v.Y > 90 then
				local walk = hum.MoveDirection * hum.WalkSpeed
				root.AssemblyLinearVelocity = Vector3.new(walk.X, math.min(v.Y, 50), walk.Z)
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end)
		return function() conn:Disconnect() end
	end)

	toggle("character", "antianchor", {"aa"}, "Stop the game from anchoring you in place", "", "Anti anchor", function()
		local acc = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.1 then return end
			acc = 0
			local char = _nvL.lp.Character
			if not char then return end
			for _, d in char:GetDescendants() do
				if d:IsA("BasePart") and d.Anchored then d.Anchored = false end
			end
		end)
		return function() conn:Disconnect() end
	end)

	local tripStates = {Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll}
	toggle("character", "antitrip", {"notrip"}, "Never fall over or ragdoll", "", "Anti trip", function()
		local conn = runService.Heartbeat:Connect(function()
			local _, hum = me()
			if not hum then return end
			for _, s in tripStates do
				if hum:GetStateEnabled(s) then hum:SetStateEnabled(s, false) end
			end
			local now = hum:GetState()
			if now == Enum.HumanoidStateType.FallingDown or now == Enum.HumanoidStateType.Ragdoll then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
		return function()
			conn:Disconnect()
			local _, hum = me()
			if hum then
				for _, s in tripStates do hum:SetStateEnabled(s, true) end
			end
		end
	end)

	local weight = {}
	local function setWeight(title, d)
		local char = _nvL.lp.Character
		if not char then return false end
		for _, part in char:GetDescendants() do
			if part:IsA("BasePart") then
				if weight[part] == nil then weight[part] = part.CustomPhysicalProperties or false end
				part.CustomPhysicalProperties = PhysicalProperties.new(d, 0.3, 0.5)
			end
		end
		_nvL.notify(title, "Density " .. d)
	end
	local function resetWeight()
		for part, was in weight do
			if part.Parent then part.CustomPhysicalProperties = was or nil end
		end
		table.clear(weight)
		_nvL.notify("Density", "Back to normal")
	end
	add("character", "strengthen", "Make your character heavier and harder to push", "<n>", {"heavy"}, function(a)
		return setWeight("Strengthen", num(a[2], 100, 0.01, 100))
	end)
	add("character", "weaken", "Make your character lighter", "<n>", {}, function(a)
		return setWeight("Weaken", num(a[2], 0.01, 0.01, 100))
	end)
	add("character", "unstrengthen", "Turn off strengthen", "", {}, resetWeight)
	add("character", "unweaken", "Turn off weaken", "", {}, resetWeight)

	toggle("movement", "loopgoto", {"lgoto", "looptp"}, "Keep teleporting behind a player", "<p>", "Loop goto", function(a)
		local p = needPlayer("Loop goto", a)
		if not p then return nil end
		local conn = runService.Heartbeat:Connect(function()
			local troot = rootOf(p)
			if troot then place(troot.CFrame * CFrame.new(0, 0, 3)) end
		end)
		local gone = players.PlayerRemoving:Connect(function(left)
			if left == p and live.loopgoto then live.loopgoto() live.loopgoto = nil end
		end)
		return function() conn:Disconnect() gone:Disconnect() end
	end)
	add("movement", "pulsetp", "Teleport to a player for a moment, then come back", "<p> <secs>", {"ptp"}, function(a)
		local p = needPlayer("Pulse TP", a)
		local _, _, root = me()
		if not (p and root) then return false end
		local home = root.CFrame
		local secs = num(a[3], 1, 0.05, 30)
		place(rootOf(p).CFrame * CFrame.new(0, 0, 3))
		task.delay(secs, function() place(home) end)
		_nvL.notify("Pulse TP", p.DisplayName .. " for " .. secs .. "s")
	end)
	add("movement", "torandom", "Teleport to a random player", "", {"tprandom"}, function()
		local pool = {}
		for _, p in players:GetPlayers() do
			if p ~= _nvL.lp and rootOf(p) then pool[#pool + 1] = p end
		end
		if #pool == 0 then _nvL.notify("Random", "Nobody to go to") return false end
		local p = pool[math.random(#pool)]
		place(rootOf(p).CFrame * CFrame.new(0, 0, 3))
		_nvL.notify("Random", p.DisplayName)
	end)
	add("troll", "scare", "Pop up in front of a player for half a second", "<p>", {"jumpscare"}, function(a)
		local p = needPlayer("Scare", a)
		local _, _, root = me()
		if not (p and root) then return false end
		local home = root.CFrame
		local troot = rootOf(p)
		local spot = (troot.CFrame * CFrame.new(0, 0, -2.5)).Position
		place(CFrame.lookAt(spot, troot.Position))
		task.delay(0.5, function() place(home) end)
		_nvL.notify("Scare", p.DisplayName)
	end)
	add("troll", "creep", "Teleport right behind a player", "<p>", {"behind"}, function(a)
		local p = needPlayer("Creep", a)
		if not p then return false end
		place(rootOf(p).CFrame * CFrame.new(0, 0, 2.2))
		_nvL.notify("Creep", "Behind " .. p.DisplayName)
	end)

	toggle("misc", "lookat", {"camlock", "lockon"}, "Keep your camera pointed at a player", "<p>", "Look at", function(a)
		local p = needPlayer("Look at", a)
		if not p then return nil end
		local bind = "NvLookAt"
		runService:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 1, function()
			local char = p.Character
			local aim = char and (char:FindFirstChild("Head") or getRootPart(char))
			local cam = workspace.CurrentCamera
			if aim and cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, aim.Position) end
		end)
		return function() pcall(function() runService:UnbindFromRenderStep(bind) end) end
	end)

	local heads = {}
	toggle("exploit", "headsize", {"bighead"}, "Make players' heads bigger on your screen", "<p> <n>", "Head size", function(a)
		local q, n = a[2], tonumber(a[3])
		if tonumber(q) and not n then q, n = "others", tonumber(q) end
		n = math.clamp(n or 5, 1, 50)
		q = q or "others"
		local acc = 0
		local function apply()
			for _, p in findPlayers(q) do
				local head = p ~= _nvL.lp and p.Character and p.Character:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					if not heads[head] then heads[head] = {head.Size, head.CanCollide, head.Massless} end
					head.Size = Vector3.new(n, n, n)
					head.CanCollide = false
					head.Massless = true
				end
			end
			for head in heads do
				if not head.Parent then heads[head] = nil end
			end
		end
		apply()
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.5 then return end
			acc = 0
			apply()
		end)
		return function()
			conn:Disconnect()
			for head, was in heads do
				if head.Parent then head.Size, head.CanCollide, head.Massless = was[1], was[2], was[3] end
			end
			table.clear(heads)
		end
	end)

	add("misc", "gotocamera", "Teleport to where your camera is", "", {"gotocam", "tpcam"}, function()
		local cam = workspace.CurrentCamera
		local _, _, root = me()
		if not (cam and root) then return false end
		place(root.CFrame.Rotation + cam.CFrame.Position)
		_nvL.notify("Go to camera", "Moved")
	end)
	add("misc", "fixcam", "Put your camera back to normal", "", {"resetcam"}, function()
		local cam = workspace.CurrentCamera
		local _, hum = me()
		local sp = game:GetService("StarterPlayer")
		pcall(function() runService:UnbindFromRenderStep("NvLookAt") end)
		if live.lookat then live.lookat() live.lookat = nil end
		if live.loopfov then live.loopfov() live.loopfov = nil end
		cam.CameraType = Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum end
		cam.FieldOfView = 70
		_nvL.lp.CameraMode = Enum.CameraMode.Classic
		_nvL.lp.CameraMinZoomDistance = sp.CameraMinZoomDistance
		_nvL.lp.CameraMaxZoomDistance = math.max(sp.CameraMaxZoomDistance, 128)
		_nvL.notify("Camera", "Reset")
	end)
	add("misc", "camdistance", "Set how far your camera sits from you", "<n>", {"camdist", "zoom"}, function(a)
		local n = tonumber(a[2])
		if not n then _nvL.notify("Camera", "Give a distance") return false end
		n = math.clamp(n, 0.5, 100000)
		local lp = _nvL.lp
		local min = lp.CameraMinZoomDistance
		if lp.CameraMaxZoomDistance < n then lp.CameraMaxZoomDistance = n end
		lp.CameraMinZoomDistance = n
		task.delay(0.15, function() lp.CameraMinZoomDistance = math.min(min, n) end)
		_nvL.notify("Camera", "Distance " .. n)
	end)
	add("misc", "minzoom", "Set your closest camera zoom", "<n>", {}, function(a)
		local n = tonumber(a[2])
		if not n then _nvL.notify("Camera", "Give a distance") return false end
		_nvL.lp.CameraMinZoomDistance = math.clamp(n, 0.5, _nvL.lp.CameraMaxZoomDistance)
		_nvL.notify("Camera", "Min zoom " .. _nvL.lp.CameraMinZoomDistance)
	end)
	toggle("misc", "loopfov", {"lfov"}, "Keep your field of view locked", "<n>", "Loop FOV", function(a)
		local n = num(a[2], 90, 1, 120)
		local conn = runService.RenderStepped:Connect(function()
			local cam = workspace.CurrentCamera
			if cam and cam.FieldOfView ~= n then cam.FieldOfView = n end
		end)
		return function()
			conn:Disconnect()
			workspace.CurrentCamera.FieldOfView = 70
		end
	end)

	local function bag()
		return _nvL.lp:FindFirstChildOfClass("Backpack")
	end
	local function held()
		local char = _nvL.lp.Character
		return char and char:FindFirstChildOfClass("Tool")
	end
	add("misc", "equiptool", "Hold a tool from your backpack by name", "<name>", {"holdtool"}, function(a)
		local q = table.concat(a, " ", 2):lower()
		local _, hum = me()
		local pack = bag()
		if q == "" or not (hum and pack) then _nvL.notify("Equip", "Give a tool name") return false end
		local found
		for _, t in pack:GetChildren() do
			if t:IsA("Tool") then
				local n = t.Name:lower()
				if n == q then found = t break end
				if not found and n:find(q, 1, true) then found = t end
			end
		end
		if not found then _nvL.notify("Equip", "No tool called " .. q) return false end
		hum:EquipTool(found)
		_nvL.notify("Equip", found.Name)
	end)
	add("misc", "usetools", "Use every tool in your backpack at once", "", {"activatetools"}, function()
		local char = _nvL.lp.Character
		local pack = bag()
		if not (char and pack) then return false end
		local used = {}
		for _, t in pack:GetChildren() do
			if t:IsA("Tool") then t.Parent = char used[#used + 1] = t end
		end
		local h = held()
		if h and not table.find(used, h) then used[#used + 1] = h end
		if #used == 0 then _nvL.notify("Use tools", "No tools") return false end
		for _, t in used do pcall(function() t:Activate() end) end
		task.delay(0.25, function()
			for _, t in used do
				if t.Parent == char then t.Parent = pack end
			end
		end)
		_nvL.notify("Use tools", #used .. " used")
	end)
	add("misc", "grippos", "Move the tool in your hand by x y z", "<x> <y> <z>", {"grip"}, function(a)
		local t = held()
		local by = xyz(a)
		if not t then _nvL.notify("Grip", "Hold a tool first") return false end
		if not by then _nvL.notify("Grip", "Give x y z") return false end
		local pack, char = bag(), t.Parent
		t.Grip = CFrame.new(by)
		t.Parent = pack
		task.defer(function() t.Parent = char end)
		_nvL.notify("Grip", "Moved")
	end)

	local function hitWith(tool, char)
		local handle = tool:FindFirstChild("Handle")
		if not (handle and handle:IsA("BasePart")) then return end
		pcall(function() tool:Activate() end)
		for _, part in char:GetChildren() do
			if part:IsA("BasePart") then
				firetouchinterest(handle, part, 0)
				firetouchinterest(handle, part, 1)
			end
		end
	end
	local function canTouch(title)
		if typeof(firetouchinterest) ~= "function" then _nvL.notify(title, "Your executor has no firetouchinterest") return false end
		return true
	end
	toggle("troll", "aura", {"killaura", "toolaura"}, "Hit everyone near you with the tool you hold", "<range>", "Aura", function(a)
		if not canTouch("Aura") then return nil end
		local range = num(a[2], 14, 2, 60)
		local acc = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.1 then return end
			acc = 0
			local _, _, root = me()
			local tool = held()
			if not (root and tool) then return end
			for _, p in players:GetPlayers() do
				local char = p ~= _nvL.lp and p.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local troot = char and getRootPart(char)
				if hum and troot and hum.Health > 0 and (troot.Position - root.Position).Magnitude <= range then
					hitWith(tool, char)
				end
			end
		end)
		return function() conn:Disconnect() end
	end)
	add("troll", "handlekill", "Hit a player with your tool until they die", "<p>", {"hkill"}, function(a)
		if not canTouch("Handle kill") then return false end
		local p = needPlayer("Handle kill", a)
		if not p then return false end
		if not held() then _nvL.notify("Handle kill", "Hold a tool first") return false end
		task.spawn(function()
			local began = os.clock()
			while os.clock() - began < 10 do
				local char = p.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local tool = held()
				if not (hum and tool) or hum.Health <= 0 then break end
				hitWith(tool, char)
				task.wait(0.1)
			end
		end)
		_nvL.notify("Handle kill", p.DisplayName)
	end)
end
