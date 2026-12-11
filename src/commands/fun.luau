return function(env)
local C = env.C
local _nvL = env._nvL
local cmdReg = env.cmdReg
local createInstance = env.createInstance
local getRootPart = env.getRootPart
local reg = env.reg
local runService = env.runService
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
	local function accent()
		return typeof(_G._nv_themeColor) == "Color3" and _G._nv_themeColor or C.ACCENT
	end
	local function persist(apply, revert)
		local current = _nvL.lp.Character
		if current then apply(current) end
		local conn = _nvL.lp.CharacterAdded:Connect(function(char)
			current = char
			char:WaitForChild("Humanoid", 10)
			task.wait(0.3)
			if char.Parent then apply(char) end
		end)
		return function()
			conn:Disconnect()
			if current and current.Parent then revert(current) end
		end
	end
	local function bodyParts(char)
		local out = {}
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then out[#out + 1] = d end
		end
		return out
	end
	local function faces(char)
		local head = char:FindFirstChild("Head")
		local out = {}
		if not head then return out end
		for _, d in head:GetChildren() do
			if d:IsA("Decal") then out[#out + 1] = d end
		end
		return out
	end
	local function joint(char, names)
		for _, d in char:GetDescendants() do
			if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and table.find(names, d.Name) then return d end
		end
		return nil
	end
	local function pose(j)
		if j:IsA("Motor6D") then return j.C0 end
		return j.Attachment0 and j.Attachment0.CFrame
	end
	local function setPose(j, cf)
		if j:IsA("Motor6D") then j.C0 = cf elseif j.Attachment0 then j.Attachment0.CFrame = cf end
	end

	local function scaled(cat, name, aliases, desc, title, size)
		toggle(cat, name, aliases, desc, "", title, function()
			local char = _nvL.lp.Character
			if not char then return nil end
			local ok = pcall(function() char:ScaleTo(size) end)
			if not ok then _nvL.notify(title, "Your character cannot be scaled") return nil end
			return function()
				local c = _nvL.lp.Character
				if c then pcall(function() c:ScaleTo(1) end) end
			end
		end)
	end
	scaled("character", "giant", {"big"}, "Grow your whole body, only you see it", "Giant", 2.5)
	scaled("character", "tinymode", {"tiny", "small"}, "Shrink your whole body, only you see it", "Tiny", 0.4)

	local headSizes = {}
	toggle("character", "headscale", {}, "Scale your own head, only you see it", "<n>", "Head scale", function(a)
		local n = num(a[2], 2, 0.2, 10)
		return persist(function(char)
			local head = char:FindFirstChild("Head")
			if not (head and head:IsA("BasePart")) then return end
			local mesh = head:FindFirstChildOfClass("SpecialMesh")
			headSizes[head] = {head.Size, mesh and mesh.Scale}
			head.Size *= n
			if mesh then mesh.Scale *= n end
		end, function(char)
			for head, was in headSizes do
				if head.Parent then
					head.Size = was[1]
					local mesh = head:FindFirstChildOfClass("SpecialMesh")
					if mesh and was[2] then mesh.Scale = was[2] end
				end
			end
			table.clear(headSizes)
		end)
	end)

	toggle("character", "longneck", {"neck"}, "Stretch your neck, only you see it", "<n>", "Long neck", function(a)
		local n = num(a[2], 2.5, 0.5, 20)
		local saved = {}
		return persist(function(char)
			local neck = joint(char, {"Neck"})
			local was = neck and pose(neck)
			if not was then return end
			saved[neck] = was
			setPose(neck, was * CFrame.new(0, n, 0))
		end, function()
			for j, cf in saved do
				if j.Parent then setPose(j, cf) end
			end
			table.clear(saved)
		end)
	end)

	toggle("character", "outline", {"glowme"}, "Draw a glowing outline around you, only you see it", "", "Outline", function()
		local hl
		local paint
		local undo = persist(function(char)
			if hl then hl:Destroy() end
			hl = createInstance("Highlight", {
				Name = "NvOutline",
				Adornee = char,
				FillTransparency = 1,
				OutlineColor = accent(),
				OutlineTransparency = 0,
				DepthMode = Enum.HighlightDepthMode.Occluded,
				Parent = char,
			})
		end, function()
			if hl then hl:Destroy() hl = nil end
		end)
		paint = runService.Heartbeat:Connect(function()
			if hl then hl.OutlineColor = accent() end
		end)
		return function() paint:Disconnect() undo() end
	end)

	toggle("character", "rainbowbody", {"rainbowme"}, "Cycle your body colours, only you see it", "", "Rainbow body", function()
		local saved = {}
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			local char = _nvL.lp.Character
			if not char then return end
			local col = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
			for _, p in bodyParts(char) do
				if not p:FindFirstAncestorOfClass("Accessory") then
					if saved[p] == nil then saved[p] = p.Color end
					p.Color = col
				end
			end
		end)
		return function()
			conn:Disconnect()
			for p, was in saved do
				if p.Parent then p.Color = was end
			end
		end
	end)

	local function transparencyLook(cat, name, aliases, desc, title, pick, amount)
		toggle(cat, name, aliases, desc, "", title, function()
			local char = _nvL.lp.Character
			if char and #pick(char) == 0 then
				_nvL.notify(title, "Your avatar's face is part of its head, try headless")
				return nil
			end
			local saved = {}
			return persist(function(char)
				for _, obj in pick(char) do
					if saved[obj] == nil then saved[obj] = obj.Transparency end
					obj.Transparency = math.max(obj.Transparency, amount)
				end
			end, function()
				for obj, was in saved do
					if obj.Parent then obj.Transparency = was end
				end
				table.clear(saved)
			end)
		end)
	end
	transparencyLook("character", "ghostbody", {"ghostme"}, "Make your body see-through, only you see it", "Ghost body", bodyParts, 0.65)
	transparencyLook("character", "noface", {"faceless"}, "Remove your face, only you see it", "No face", faces, 1)
	transparencyLook("character", "headless", {"nohead"}, "Hide your head, only you see it", "Headless", function(char)
		local out = faces(char)
		local head = char:FindFirstChild("Head")
		if head and head:IsA("BasePart") then out[#out + 1] = head end
		return out
	end, 1)

	toggle("character", "potato", {"potatohead"}, "Swap your head for a potato, only you see it", "", "Potato", function()
		local saved, spud = {}, nil
		return persist(function(char)
			local head = char:FindFirstChild("Head")
			if not (head and head:IsA("BasePart")) then return end
			for _, obj in faces(char) do saved[obj] = obj.Transparency obj.Transparency = 1 end
			saved[head] = head.Transparency
			head.Transparency = 1
			if spud then spud:Destroy() end
			spud = createInstance("Part", {
				Name = "NvPotato",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.9, 1.4, 1.4),
				Color = Color3.fromRGB(176, 128, 74),
				Material = Enum.Material.Sand,
				CanCollide = false,
				Massless = true,
				CFrame = head.CFrame,
				Parent = char,
			})
			createInstance("WeldConstraint", { Part0 = head, Part1 = spud, Parent = spud })
		end, function()
			for obj, was in saved do
				if obj.Parent then obj.Transparency = was end
			end
			table.clear(saved)
			if spud then spud:Destroy() spud = nil end
		end)
	end)

	toggle("character", "bodyangle", {"lean"}, "Lean your upper body by degrees, only you see it", "<deg>", "Body angle", function(a)
		local deg = num(a[2], 25, -90, 90)
		local saved = {}
		return persist(function(char)
			local waist = joint(char, {"Waist", "RootJoint"})
			local was = waist and pose(waist)
			if not was then return end
			saved[waist] = was
			setPose(waist, was * CFrame.Angles(math.rad(deg), 0, 0))
		end, function()
			for j, cf in saved do
				if j.Parent then setPose(j, cf) end
			end
			table.clear(saved)
		end)
	end)

	toggle("character", "ragdollself", {"ragdoll", "flop"}, "Go limp like a ragdoll", "", "Ragdoll", function()
		local char, hum = me()
		if not (char and hum) then return nil end
		local made, motors, collide, sockets = {}, {}, {}, {}
		local function loosen(part)
			if part and not part.CanCollide and part.Name ~= "Head" and part.Name ~= "HumanoidRootPart" and collide[part] == nil then
				collide[part] = false
				part.CanCollide = true
			end
		end
		for _, m in char:GetDescendants() do
			if m:IsA("Motor6D") and m.Part0 and m.Part1 and m.Name ~= "Root" and m.Name ~= "RootJoint" then
				local a0 = createInstance("Attachment", { Name = "NvRag0", CFrame = m.C0, Parent = m.Part0 })
				local a1 = createInstance("Attachment", { Name = "NvRag1", CFrame = m.C1, Parent = m.Part1 })
				local socket = createInstance("BallSocketConstraint", {
					Name = "NvRagSocket",
					Attachment0 = a0,
					Attachment1 = a1,
					LimitsEnabled = true,
					TwistLimitsEnabled = true,
					UpperAngle = 70,
					TwistLowerAngle = -45,
					TwistUpperAngle = 45,
					Parent = m.Part0,
				})
				made[#made + 1] = a0
				made[#made + 1] = a1
				made[#made + 1] = socket
				motors[#motors + 1] = m
				m.Enabled = false
				loosen(m.Part1)
			elseif m:IsA("AnimationConstraint") and m.Name ~= "Root" and m.Attachment0 and m.Attachment1 then
				local socket = m.Parent:FindFirstChild(m.Name .. "BallSocket")
				if socket and socket:IsA("BallSocketConstraint") then
					sockets[socket] = socket.Enabled
					socket.Enabled = true
				else
					socket = createInstance("BallSocketConstraint", {
						Name = "NvRagSocket",
						Attachment0 = m.Attachment0,
						Attachment1 = m.Attachment1,
						LimitsEnabled = true,
						UpperAngle = 70,
						Parent = m.Parent,
					})
					made[#made + 1] = socket
				end
				motors[#motors + 1] = m
				m.Enabled = false
				loosen(m.Attachment1.Parent)
			end
		end
		if #motors == 0 then _nvL.notify("Ragdoll", "Your character has no joints to loosen") return nil end
		hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		hum.PlatformStand = true
		return function()
			for _, obj in made do obj:Destroy() end
			for _, m in motors do
				if m.Parent then m.Enabled = true end
			end
			for socket, was in sockets do
				if socket.Parent then socket.Enabled = was end
			end
			for p, was in collide do
				if p.Parent then p.CanCollide = was end
			end
			if hum.Parent then
				hum.PlatformStand = false
				hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
	end)

	toggle("character", "spinhats", {"hatspin"}, "Spin your accessories, only you see it", "<speed>", "Spin hats", function(a)
		local speed = num(a[2], 4, 0.5, 40)
		local saved = {}
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			local char = _nvL.lp.Character
			if not char then return end
			for _, acc in char:GetChildren() do
				local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
				local weld = handle and handle:FindFirstChildWhichIsA("Weld")
				local rigid = handle and not weld and handle:FindFirstChildWhichIsA("RigidConstraint")
				local spot = rigid and ((rigid.Attachment0 and rigid.Attachment0.Parent == handle and rigid.Attachment0) or (rigid.Attachment1 and rigid.Attachment1.Parent == handle and rigid.Attachment1))
				if weld then
					if saved[weld] == nil then saved[weld] = weld.C0 end
					weld.C0 = saved[weld] * CFrame.Angles(0, t * speed, 0)
				elseif spot then
					if saved[spot] == nil then saved[spot] = spot.CFrame end
					spot.CFrame = saved[spot] * CFrame.Angles(0, t * speed, 0)
				end
			end
		end)
		return function()
			conn:Disconnect()
			for obj, cf in saved do
				if obj.Parent then
					if obj:IsA("Weld") then obj.C0 = cf else obj.CFrame = cf end
				end
			end
		end
	end)

	local emoteTrack
	local function emote(name, title)
		local char, hum = me()
		local animate = char and char:FindFirstChild("Animate")
		local folder = animate and animate:FindFirstChild(name)
		local list = {}
		if folder then
			for _, d in folder:GetChildren() do
				if d:IsA("Animation") then list[#list + 1] = d end
			end
		end
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if #list == 0 or not animator then _nvL.notify(title, "This game has no " .. name .. " animation") return false end
		if emoteTrack then emoteTrack:Stop(0.2) end
		local track = animator:LoadAnimation(list[math.random(#list)])
		emoteTrack = track
		track.Priority = Enum.AnimationPriority.Action
		track:Play(0.2)
		task.spawn(function()
			while track.IsPlaying do
				if hum.MoveDirection.Magnitude > 0.1 then track:Stop(0.2) break end
				task.wait(0.1)
			end
		end)
		_nvL.notify(title, "Playing")
	end
	add("character", "dance", "Dance with your character's own dance", "", {"dance1"}, function() return emote("dance", "Dance") end)
	add("character", "wave", "Wave", "", {}, function() return emote("wave", "Wave") end)
	add("character", "point", "Point forward", "", {}, function() return emote("point", "Point") end)
	add("character", "cheer", "Cheer", "", {}, function() return emote("cheer", "Cheer") end)
	add("character", "laugh", "Laugh", "", {"lol"}, function() return emote("laugh", "Laugh") end)
	add("character", "frontflip", "Do a front flip", "", {"fflip"}, function()
		local _, hum, root = me()
		if not (hum and root) then return false end
		local yaw = root.CFrame.LookVector
		hum.PlatformStand = true
		root.AssemblyLinearVelocity = Vector3.new(0, 48, 0) + yaw * 14
		root.AssemblyAngularVelocity = root.CFrame.RightVector * -11.5
		task.delay(0.55, function()
			if not root.Parent then return end
			root.AssemblyAngularVelocity = Vector3.zero
			local flat = Vector3.new(yaw.X, 0, yaw.Z)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + (flat.Magnitude > 0 and flat or Vector3.zAxis))
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
		_nvL.notify("Front flip", "Flip")
	end)

	add("misc", "confetti", "Burst confetti around you", "", {"party"}, function()
		local _, _, root = me()
		if not root then return false end
		local at = createInstance("Attachment", { Name = "NvConfetti", Parent = root })
		local base = accent()
		local fx = createInstance("ParticleEmitter", {
			Parent = at,
			Rate = 0,
			Lifetime = NumberRange.new(1.6, 2.6),
			Speed = NumberRange.new(22, 36),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -30, 0),
			Drag = 1.5,
			RotSpeed = NumberRange.new(-300, 300),
			Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new(0.35),
			LightEmission = 0.3,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, base),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 214, 92)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 210, 255)),
			}),
		})
		fx:Emit(160)
		task.delay(3, function() at:Destroy() end)
		_nvL.notify("Confetti", "Pop")
	end)

	local function grade(name)
		local lighting = game:GetService("Lighting")
		local fx = lighting:FindFirstChild(name)
		if not fx then fx = createInstance("ColorCorrectionEffect", { Name = name, Parent = lighting }) end
		return fx
	end
	toggle("misc", "discoball", {}, "Flash the world in party colours, only you see it", "", "Disco", function()
		local fx = grade("NvDisco")
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			fx.TintColor = Color3.fromHSV(math.floor(t * 4) / 8 % 1, 0.55, 1)
		end)
		return function() conn:Disconnect() fx:Destroy() end
	end)
	toggle("misc", "earthquake", {"shake"}, "Shake your screen", "<n>", "Earthquake", function(a)
		local power = num(a[2], 1, 0.1, 5)
		local bind = "NvQuake"
		runService:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			local r = function(s) return (math.random() - 0.5) * s * power end
			cam.CFrame = cam.CFrame * CFrame.new(r(0.6), r(0.6), 0) * CFrame.Angles(r(0.02), r(0.02), r(0.03))
		end)
		return function() pcall(function() runService:UnbindFromRenderStep(bind) end) end
	end)
	toggle("misc", "snow", {"letitsnow"}, "Make snow fall around you, only you see it", "", "Snow", function()
		local cloud = createInstance("Part", {
			Name = "NvSnow",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Transparency = 1,
			Size = Vector3.new(160, 1, 160),
			Parent = workspace.CurrentCamera,
		})
		createInstance("ParticleEmitter", {
			Parent = cloud,
			Rate = 260,
			Lifetime = NumberRange.new(7, 9),
			Speed = NumberRange.new(6, 10),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(12, 12),
			Acceleration = Vector3.new(1.5, 0, 0.8),
			Size = NumberSequence.new(0.28),
			Color = ColorSequence.new(Color3.new(1, 1, 1)),
			LightEmission = 0.4,
		})
		local conn = runService.Heartbeat:Connect(function()
			local cam = workspace.CurrentCamera
			if cam then cloud.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 45, 0)) end
		end)
		return function() conn:Disconnect() cloud:Destroy() end
	end)
	toggle("misc", "trail", {"mytrail"}, "Leave a glowing trail behind you, only you see it", "", "Trail", function()
		local made = {}
		local undo = persist(function(char)
			local root = getRootPart(char)
			if not root then return end
			for _, obj in made do obj:Destroy() end
			table.clear(made)
			local a0 = createInstance("Attachment", { Name = "NvTrail0", Position = Vector3.new(0, 1, 0), Parent = root })
			local a1 = createInstance("Attachment", { Name = "NvTrail1", Position = Vector3.new(0, -1.2, 0), Parent = root })
			local tr = createInstance("Trail", {
				Name = "NvTrail",
				Attachment0 = a0,
				Attachment1 = a1,
				Lifetime = 0.7,
				LightEmission = 0.8,
				FaceCamera = true,
				Color = ColorSequence.new(accent(), Color3.new(1, 1, 1)),
				Transparency = NumberSequence.new(0.15, 1),
				Parent = root,
			})
			made = {a0, a1, tr}
		end, function()
			for _, obj in made do obj:Destroy() end
			table.clear(made)
		end)
		return undo
	end)
	local clones = {}
	add("misc", "clone", "Leave a frozen copy of yourself here, only you see it", "", {"copyme"}, function()
		local char = _nvL.lp.Character
		if not char then return false end
		local was = char.Archivable
		char.Archivable = true
		local copy = char:Clone()
		char.Archivable = was
		if not copy then return false end
		for _, d in copy:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("ModuleScript") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		local hum = copy:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
		copy.Name = "NvClone"
		copy.Parent = workspace
		clones[#clones + 1] = copy
		_nvL.notify("Clone", #clones .. " here, unclone removes them")
	end)
	add("misc", "unclone", "Remove your clones", "", {}, function()
		for _, c in clones do c:Destroy() end
		local n = #clones
		table.clear(clones)
		_nvL.notify("Clone", n .. " removed")
	end)
	toggle("movement", "balloonfloat", {"balloon"}, "Float up slowly holding a balloon", "", "Balloon", function()
		local made = {}
		local lift
		local undo = persist(function(char)
			local root = getRootPart(char)
			local head = char:FindFirstChild("Head")
			if not (root and head) then return end
			for _, obj in made do obj:Destroy() end
			local ball = createInstance("Part", {
				Name = "NvBalloon",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(2.6, 2.6, 2.6),
				Color = accent(),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				Massless = true,
				CFrame = head.CFrame * CFrame.new(1.4, 4.5, 0),
				Parent = char,
			})
			createInstance("WeldConstraint", { Part0 = head, Part1 = ball, Parent = ball })
			local cord = createInstance("Part", {
				Name = "NvBalloonString",
				Size = Vector3.new(0.06, 3.6, 0.06),
				Color = Color3.new(1, 1, 1),
				CanCollide = false,
				Massless = true,
				CFrame = head.CFrame * CFrame.new(1.1, 2.4, 0) * CFrame.Angles(0, 0, math.rad(-12)),
				Parent = char,
			})
			createInstance("WeldConstraint", { Part0 = head, Part1 = cord, Parent = cord })
			local at = createInstance("Attachment", { Name = "NvLift", Parent = root })
			lift = createInstance("VectorForce", {
				Name = "NvLiftForce",
				Attachment0 = at,
				RelativeTo = Enum.ActuatorRelativeTo.World,
				ApplyAtCenterOfMass = true,
				Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 1.08, 0),
				Parent = root,
			})
			made = {ball, cord, at, lift}
		end, function()
			for _, obj in made do obj:Destroy() end
			table.clear(made)
		end)
		local keep = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (lift and lift.Parent and root) then return end
			lift.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 1.08, 0)
			local v = root.AssemblyLinearVelocity
			if v.Y > 7 then root.AssemblyLinearVelocity = Vector3.new(v.X, 7, v.Z) end
			if hum and hum.FloorMaterial ~= Enum.Material.Air and hum:GetState() ~= Enum.HumanoidStateType.Freefall then
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
			end
		end)
		return function() keep:Disconnect() undo() end
	end)
end
