return function(env)
local _cs = env._cs
local _nvL = env._nvL
local cmdReg = env.cmdReg
local createInstance = env.createInstance
local getRootPart = env.getRootPart
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local players = env.players
local reg = env.reg
local runService = env.runService
local userInputService = env.userInputService
	local live = {}
	local lighting = game:GetService("Lighting")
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
	local function xyz(a)
		local x, y, z = tonumber(a[2]), tonumber(a[3]), tonumber(a[4])
		if x and y and z then return Vector3.new(x, y, z) end
		local p = a[2] and string.split(a[2], ",")
		if p and #p == 3 and tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3]) then
			return Vector3.new(tonumber(p[1]), tonumber(p[2]), tonumber(p[3]))
		end
		return nil
	end
	local function camStep(name, fn)
		runService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, fn)
		return function() pcall(function() runService:UnbindFromRenderStep(name) end) end
	end
	local function onKey(code, down, up)
		local a = userInputService.InputBegan:Connect(function(i, gp)
			if gp or typing() or i.KeyCode ~= code then return end
			down()
		end)
		local b = up and userInputService.InputEnded:Connect(function(i)
			if i.KeyCode == code then up() end
		end)
		return function()
			a:Disconnect()
			if b then b:Disconnect() end
		end
	end

	toggle("misc", "topdown", {"birdseye"}, "Look straight down on yourself from above", "<height>", "Top down", function(a)
		local h = num(a[2], 45, 10, 300)
		return camStep("NvTopDown", function()
			local _, _, root = me()
			if root then workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, h, 0.01), root.Position) end
		end)
	end)
	toggle("misc", "sidecam", {"sideview"}, "Watch yourself from the side like a 2D game", "<distance>", "Side camera", function(a)
		local d = num(a[2], 30, 8, 200)
		return camStep("NvSideCam", function()
			local _, _, root = me()
			if root then workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position + Vector3.new(d, 4, 0), root.Position) end
		end)
	end)
	toggle("misc", "tiltcam", {"rollcam"}, "Tilt your camera sideways by degrees", "<deg>", "Tilt camera", function(a)
		local r = math.rad(num(a[2], 15, -180, 180))
		return camStep("NvTilt", function()
			local cam = workspace.CurrentCamera
			cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, r)
		end)
	end)
	add("misc", "cameraoffset", "Nudge your camera by x y z, 0 0 0 resets it", "<x> <y> <z>", {"camoffset"}, function(a)
		local _, hum = me()
		local by = xyz(a)
		if not hum then return false end
		if not by then _nvL.notify("Camera offset", "Give x y z, like cameraoffset 2 1 0") return false end
		hum.CameraOffset = by
		_nvL.notify("Camera offset", by == Vector3.zero and "Reset" or string.format("%g, %g, %g", by.X, by.Y, by.Z))
	end)
	toggle("misc", "viewloop", {"cyclespec"}, "Spectate everyone in turn", "<secs>", "View loop", function(a)
		local secs = num(a[2], 5, 1, 120)
		local on, i = true, 0
		task.spawn(function()
			while on do
				local pool = {}
				for _, p in players:GetPlayers() do
					local h = p ~= _nvL.lp and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if h then pool[#pool + 1] = {p, h} end
				end
				if #pool > 0 then
					i = i % #pool + 1
					workspace.CurrentCamera.CameraSubject = pool[i][2]
					_nvL.notify("Viewing", pool[i][1].DisplayName, 2)
				end
				task.wait(secs)
			end
		end)
		return function()
			on = false
			local _, hum = me()
			if hum then workspace.CurrentCamera.CameraSubject = hum end
		end
	end)
	toggle("misc", "zoomfov", {"scope"}, "Hold Z to zoom in like a scope", "<fov>", "Zoom", function(a)
		local fov = num(a[2], 20, 5, 60)
		local was
		return onKey(Enum.KeyCode.Z, function()
			local cam = workspace.CurrentCamera
			was = was or cam.FieldOfView
			cam.FieldOfView = fov
		end, function()
			if was then workspace.CurrentCamera.FieldOfView = was was = nil end
		end)
	end)
	toggle("misc", "lookback", {"rearview"}, "Hold C to look behind you", "", "Look back", function()
		local held = false
		local stopKey = onKey(Enum.KeyCode.C, function() held = true end, function() held = false end)
		local stopCam = camStep("NvLookBack", function()
			if not held then return end
			local cam = workspace.CurrentCamera
			local f = cam.Focus.Position
			cam.CFrame = CFrame.new(f) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-f) * cam.CFrame
		end)
		return function() stopKey() stopCam() end
	end)
	toggle("misc", "cinematic", {"letterbox"}, "Film mode with black bars and Roblox buttons hidden", "", "Cinematic", function()
		local host = _nvL.lp:FindFirstChildOfClass("PlayerGui")
		local gui = createInstance("ScreenGui", {
			Name = "NvCinematic",
			IgnoreGuiInset = true,
			ResetOnSpawn = false,
			DisplayOrder = 50,
			Parent = gethui and gethui() or host,
		})
		for _, top in {true, false} do
			createInstance("Frame", {
				Parent = gui,
				AnchorPoint = Vector2.new(0, top and 0 or 1),
				Position = UDim2.fromScale(0, top and 0 or 1),
				Size = UDim2.fromScale(1, 0.11),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BorderSizePixel = 0,
			})
		end
		local sg = game:GetService("StarterGui")
		pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
		return function()
			gui:Destroy()
			pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
		end
	end)
	toggle("misc", "orbitcam", {"spincam"}, "Slowly circle the camera around you", "<speed>", "Orbit camera", function(a)
		local speed = num(a[2], 0.4, 0.05, 5)
		local angle = 0
		return camStep("NvOrbitCam", function(dt)
			local _, _, root = me()
			if not root then return end
			angle += dt * speed
			local at = root.Position + Vector3.new(math.cos(angle) * 18, 6, math.sin(angle) * 18)
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at, root.Position + Vector3.new(0, 1.5, 0))
		end)
	end)

	local look = {}
	local function effect(class, name)
		local fx = lighting:FindFirstChild(name)
		if not fx then fx = createInstance(class, { Name = name, Parent = lighting }) end
		return fx
	end
	local function remember(prop)
		if look[prop] == nil then look[prop] = lighting[prop] end
	end
	local function pct(v, lo, hi)
		local n = tonumber(v)
		if not n then return nil end
		if math.abs(n) > 1 then n /= 100 end
		return math.clamp(n, lo, hi)
	end
	local L = {}
	function L.grade(prop, v)
		effect("ColorCorrectionEffect", "NvGrade")[prop] = v
	end
	function L.blur(v)
		if v <= 0 then
			local b = lighting:FindFirstChild("NvBlur")
			if b then b:Destroy() end
		else
			effect("BlurEffect", "NvBlur").Size = v
		end
	end
	function L.clock(v)
		remember("ClockTime")
		lighting.ClockTime = v
	end
	function L.sun(v)
		remember("GeographicLatitude")
		lighting.GeographicLatitude = v
	end

	add("misc", "colorcorrect", "Set brightness and contrast of the screen, no numbers resets it", "<brightness> <contrast>", {"grade"}, function(a)
		local b, c = pct(a[2], -1, 1), pct(a[3], -1, 2)
		if not b and not c then
			local fx = lighting:FindFirstChild("NvGrade")
			if fx then fx:Destroy() end
			_nvL.notify("Colour", "Reset")
			return
		end
		if b then L.grade("Brightness", b) end
		if c then L.grade("Contrast", c) end
		_nvL.notify("Colour", "Updated")
	end)
	add("misc", "saturation", "Make colours stronger or greyer, -100 to 100", "<n>", {"sat"}, function(a)
		local s = pct(a[2], -1, 1)
		if not s then _nvL.notify("Saturation", "Give a number from -100 to 100") return false end
		L.grade("Saturation", s)
		_nvL.notify("Saturation", tostring(math.round(s * 100)))
	end)
	add("misc", "blur", "Blur the screen, 0 removes it", "<n>", {}, function(a)
		local n = num(a[2], 12, 0, 56)
		L.blur(n)
		_nvL.notify("Blur", n == 0 and "Off" or tostring(n))
	end)
	toggle("misc", "nightvision", {"nvision"}, "See in the dark with a green tint", "", "Night vision", function()
		remember("Ambient")
		remember("ExposureCompensation")
		local fx = effect("ColorCorrectionEffect", "NvNightVision")
		fx.TintColor = Color3.fromRGB(170, 255, 170)
		fx.Brightness = 0.12
		fx.Contrast = 0.15
		lighting.Ambient = Color3.fromRGB(150, 150, 150)
		lighting.ExposureCompensation = 1.2
		return function()
			fx:Destroy()
			lighting.Ambient = look.Ambient
			lighting.ExposureCompensation = look.ExposureCompensation
		end
	end)
	local function colour(s)
		s = tostring(s or ""):lower()
		local named = {
			red = Color3.fromRGB(255, 80, 80), orange = Color3.fromRGB(255, 150, 60), yellow = Color3.fromRGB(255, 220, 80),
			green = Color3.fromRGB(80, 220, 120), blue = Color3.fromRGB(70, 150, 255), purple = Color3.fromRGB(160, 100, 255),
			pink = Color3.fromRGB(255, 110, 200), white = Color3.new(1, 1, 1), black = Color3.new(0, 0, 0), gray = Color3.fromRGB(140, 140, 140),
		}
		if named[s] then return named[s] end
		local hex = s:match("^#?(%x%x%x%x%x%x)$")
		if hex then return Color3.fromHex(hex) end
		local r, g, b = s:match("^(%d+),(%d+),(%d+)$")
		if r then return Color3.fromRGB(math.min(255, tonumber(r)), math.min(255, tonumber(g)), math.min(255, tonumber(b))) end
		return nil
	end
	_G._nv_colour = colour
	add("misc", "foghue", "Recolour the fog, reset puts it back", "<colour>", {"fogcolor"}, function(a)
		local atmo = lighting:FindFirstChildOfClass("Atmosphere")
		if (a[2] or ""):lower() == "reset" then
			if look.FogColor then lighting.FogColor = look.FogColor end
			if atmo and look.AtmoColor then atmo.Color = look.AtmoColor end
			_nvL.notify("Fog", "Reset")
			return
		end
		local c = colour(a[2])
		if not c then _nvL.notify("Fog", "Give a colour like blue, #ff8800 or 255,120,0") return false end
		remember("FogColor")
		lighting.FogColor = c
		if atmo then
			if look.AtmoColor == nil then look.AtmoColor = atmo.Color end
			atmo.Color = c
		end
		_nvL.notify("Fog", "Recoloured")
	end)
	add("misc", "sunangle", "Move the sun higher or lower, 0 to 90", "<deg>", {"sunheight"}, function(a)
		local n = tonumber(a[2])
		if not n then _nvL.notify("Sun", "Give a number from 0 to 90") return false end
		L.sun(math.clamp(n, -90, 90))
		_nvL.notify("Sun", tostring(n))
	end)
	toggle("misc", "daycycle", {"timelapse"}, "Run the day and night quickly", "<speed>", "Day cycle", function(a)
		local speed = num(a[2], 1, 0.05, 20)
		remember("ClockTime")
		local conn = runService.Heartbeat:Connect(function(dt)
			lighting.ClockTime = (lighting.ClockTime + dt * 0.2 * speed) % 24
		end)
		return function() conn:Disconnect() end
	end)
	toggle("misc", "rainbowsky", {"rainbowatmo"}, "Cycle the sky colour, only you see it", "", "Rainbow sky", function()
		local atmo = lighting:FindFirstChildOfClass("Atmosphere")
		local made = false
		if not atmo then
			atmo = createInstance("Atmosphere", { Name = "NvAtmosphere", Density = 0.32, Parent = lighting })
			made = true
		end
		local was = {atmo.Color, atmo.Decay}
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			local c = Color3.fromHSV((t * 0.12) % 1, 0.6, 1)
			atmo.Color = c
			atmo.Decay = c
		end)
		return function()
			conn:Disconnect()
			if made then atmo:Destroy() else atmo.Color, atmo.Decay = was[1], was[2] end
		end
	end)
	toggle("misc", "nosky", {"plainsky"}, "Swap the game's sky for the plain Roblox sky", "", "No sky", function()
		local moved = {}
		for _, s in lighting:GetChildren() do
			if s:IsA("Sky") then moved[#moved + 1] = s s.Parent = nil end
		end
		local plain = createInstance("Sky", { Name = "NvPlainSky", CelestialBodiesShown = false, StarCount = 0, Parent = lighting })
		return function()
			plain:Destroy()
			for _, s in moved do s.Parent = lighting end
		end
	end)

	local panel
	add("misc", "lighting", "Open the lighting panel with sliders", "", {"lightpanel"}, function()
		if panel and panel.Parent then panel.Visible = true return end
		local K = _G._nv_popKit
		if not K then return false end
		panel = makeFloatingPanel(300, 512, 0.72, 0.45)
		panel.Name = "LightingPanel"
		panel.BackgroundTransparency = 0
		local bar = makePanelTitleBar(panel, "Lighting", function() panel.Visible = false end)
		_cs.makePanelDraggable(panel, bar)
		local body = K.body(panel)
		local W = 264
		local g1 = K.group(body, 18, 8, W, 52 * 6)
		local fx = lighting:FindFirstChild("NvGrade")
		K.slider(g1, 0, 0, W, "Brightness", -50, 50, fx and math.round(fx.Brightness * 100) or 0, function(v) L.grade("Brightness", v / 100) end)
		K.slider(g1, 0, 52, W, "Contrast", -50, 100, fx and math.round(fx.Contrast * 100) or 0, function(v) L.grade("Contrast", v / 100) end)
		K.slider(g1, 0, 104, W, "Saturation", -100, 100, fx and math.round(fx.Saturation * 100) or 0, function(v) L.grade("Saturation", v / 100) end)
		local blur = lighting:FindFirstChild("NvBlur")
		K.slider(g1, 0, 156, W, "Blur", 0, 40, blur and blur.Size or 0, L.blur)
		K.slider(g1, 0, 208, W, "Time of day", 0, 24, math.round(lighting.ClockTime), L.clock, function(v) return v .. ":00" end)
		K.slider(g1, 0, 260, W, "Sun height", 0, 90, math.round(lighting.GeographicLatitude), L.sun)
		local g2 = K.group(body, 18, 8 + 52 * 6 + 10, W, 132)
		local function flip(name)
			return function(v) _nvL.execCmd((v and "" or "un") .. name) end
		end
		K.toggleRow(g2, 0, W, "Night vision", nil, live.nightvision ~= nil, flip("nightvision"), true)
		K.toggleRow(g2, 44, W, "Day cycle", nil, live.daycycle ~= nil, flip("daycycle"), true)
		K.toggleRow(g2, 88, W, "Rainbow sky", nil, live.rainbowsky ~= nil, flip("rainbowsky"))
		panel.Visible = true
	end)

	toggle("movement", "glide", {"glider"}, "Hold jump in the air to glide down slowly", "", "Glide", function()
		local conn = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (hum and root) or hum.FloorMaterial ~= Enum.Material.Air then return end
			if hum.Jump or (not typing() and userInputService:IsKeyDown(Enum.KeyCode.Space)) then
				local v = root.AssemblyLinearVelocity
				if v.Y < -7 then
					local flat = hum.MoveDirection * hum.WalkSpeed * 1.4
					root.AssemblyLinearVelocity = Vector3.new(flat.X, -7, flat.Z)
				end
			end
		end)
		return function() conn:Disconnect() end
	end)
	toggle("movement", "moonwalk", {"mj"}, "Walk backwards while facing forward", "", "Moonwalk", function()
		local conn = runService.Heartbeat:Connect(function()
			local _, hum, root = me()
			if not (hum and root) then return end
			hum.AutoRotate = false
			local md = hum.MoveDirection
			if md.Magnitude > 0.1 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position - Vector3.new(md.X, 0, md.Z))
			end
		end)
		return function()
			conn:Disconnect()
			local _, hum = me()
			if hum then hum.AutoRotate = true end
		end
	end)
	add("movement", "tweenpos", "Glide smoothly to x y z coordinates", "<x> <y> <z> <speed>", {}, function(a)
		local goal = xyz(a)
		if not goal then _nvL.notify("Tween", "Give x y z, like tweenpos 0 20 0") return false end
		local speed = num(tonumber(a[2]) and a[5] or a[3], 60, 5, 1000)
		local _, hum, root = me()
		if not (hum and root) then return false end
		local token = {}
		live.tweenposToken = token
		task.spawn(function()
			hum.PlatformStand = true
			while live.tweenposToken == token and root.Parent do
				local dt = runService.Heartbeat:Wait()
				local gap = goal - root.Position
				if gap.Magnitude <= speed * dt then root.CFrame = root.CFrame.Rotation + goal break end
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = root.CFrame.Rotation + (root.Position + gap.Unit * speed * dt)
			end
			root.AssemblyLinearVelocity = Vector3.zero
			hum.PlatformStand = false
		end)
		_nvL.notify("Tween", string.format("Going to %d, %d, %d", goal.X, goal.Y, goal.Z))
	end)
	toggle("movement", "sprint", {}, "Hold Shift to run faster", "<times>", "Sprint", function(a)
		local mult = num(a[2], 1.6, 1.1, 5)
		local base
		local stop = onKey(Enum.KeyCode.LeftShift, function()
			local _, hum = me()
			if hum and not base then base = hum.WalkSpeed hum.WalkSpeed = base * mult end
		end, function()
			local _, hum = me()
			if hum and base then hum.WalkSpeed = base end
			base = nil
		end)
		return function()
			stop()
			local _, hum = me()
			if hum and base then hum.WalkSpeed = base end
		end
	end)
	toggle("movement", "wiggle", {"shimmy"}, "Wiggle side to side", "", "Wiggle", function()
		local t = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			t += dt
			local _, hum, root = me()
			if not (hum and root) or hum.MoveDirection.Magnitude > 0.1 then return end
			root.CFrame = root.CFrame * CFrame.Angles(0, math.sin(t * 14) * 0.09, 0)
		end)
		return function() conn:Disconnect() end
	end)
	add("movement", "velocity", "Push yourself with a velocity of x y z", "<x> <y> <z>", {"vel"}, function(a)
		local v = xyz(a)
		local _, _, root = me()
		if not root then return false end
		if not v then _nvL.notify("Velocity", "Give x y z, like velocity 0 100 0") return false end
		root.AssemblyLinearVelocity = v
		_nvL.notify("Velocity", "Pushed")
	end)
	local function launch(fn)
		local _, hum, root = me()
		if not (hum and root) then return false end
		return fn(hum, root)
	end
	add("movement", "groundpound", "Slam down hard from the air", "", {"slam"}, function()
		return launch(function(hum, root)
			if hum.FloorMaterial ~= Enum.Material.Air then _nvL.notify("Ground pound", "Jump first") return false end
			root.AssemblyLinearVelocity = Vector3.new(0, -170, 0)
			_nvL.notify("Ground pound", "Slam")
		end)
	end)
	add("movement", "rocketjump", "Blast up and forward", "<power>", {}, function(a)
		local p = num(a[2], 1, 0.2, 5)
		return launch(function(hum, root)
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = root.CFrame.LookVector * 45 * p + Vector3.new(0, 115 * p, 0)
			_nvL.notify("Rocket jump", "Up")
		end)
	end)
	add("movement", "lunge", "Burst forward", "<power>", {}, function(a)
		local p = num(a[2], 1, 0.2, 5)
		return launch(function(_, root)
			local look = root.CFrame.LookVector
			root.AssemblyLinearVelocity = Vector3.new(look.X, 0, look.Z).Unit * 95 * p + Vector3.new(0, 18, 0)
			_nvL.notify("Lunge", "Go")
		end)
	end)
	toggle("movement", "dash", {"dashkey"}, "Press X to dash forward", "<power>", "Dash", function(a)
		local p = num(a[2], 1, 0.2, 5)
		local ready = 0
		return onKey(Enum.KeyCode.X, function()
			if os.clock() < ready then return end
			ready = os.clock() + 0.6
			local _, hum, root = me()
			if not (hum and root) then return end
			local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or root.CFrame.LookVector
			dir = Vector3.new(dir.X, 0, dir.Z)
			if dir.Magnitude < 0.01 then return end
			root.AssemblyLinearVelocity = dir.Unit * 110 * p + Vector3.new(0, 6, 0)
		end)
	end)
	toggle("movement", "walkonwalls", {"wallwalk"}, "Walk on walls and ceilings. Walk into a wall to climb it, right drag to look, scroll to zoom", "", "Walk on walls", function()
		local char, hum, root = me()
		if not (char and hum and root) then return nil end
		local cam = workspace.CurrentCamera
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {char}
		local function cast(from, dir)
			return workspace:Raycast(from, dir, params)
		end
		local function flat(v, n)
			local p = v - n * v:Dot(n)
			return p.Magnitude > 1e-3 and p.Unit or nil
		end
		local function turn(v, from, to)
			local axis = from:Cross(to)
			local sin = axis.Magnitude
			if sin < 1e-5 then return v end
			return CFrame.fromAxisAngle(axis.Unit, math.atan2(sin, from:Dot(to))):VectorToWorldSpace(v)
		end
		local controls
		pcall(function()
			controls = require(_nvL.lp:WaitForChild("PlayerScripts", 2):WaitForChild("PlayerModule", 2)):GetControls()
		end)
		local function input()
			local mv = controls and controls:GetMoveVector()
			if mv and mv.Magnitude > 0.05 then return -mv.Z, mv.X end
			if typing() then return 0, 0 end
			local k = function(code) return userInputService:IsKeyDown(code) and 1 or 0 end
			return k(Enum.KeyCode.W) - k(Enum.KeyCode.S), k(Enum.KeyCode.D) - k(Enum.KeyCode.A)
		end
		local hover = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + root.Size.Y / 2) or 3
		local S = {on = false, up = Vector3.yAxis, goal = Vector3.yAxis, camUp = Vector3.yAxis, camLook = Vector3.zAxis, pitch = 0, zoom = 14, facing = Vector3.zAxis, lastMove = Vector3.zAxis, air = 0, lock = 0, flatFor = 0, drag = false}
		local walkTrack, at, force
		local conns = {}
		local function engage(normal)
			S.on, S.up, S.goal, S.camUp = true, Vector3.yAxis, normal, Vector3.yAxis
			S.camLook = flat(cam.CFrame.LookVector, Vector3.yAxis) or Vector3.zAxis
			S.pitch = math.clamp(math.asin(math.clamp(cam.CFrame.LookVector.Y, -1, 1)), math.rad(-80), math.rad(70))
			S.zoom = math.clamp((cam.CFrame.Position - cam.Focus.Position).Magnitude, 4, 40)
			S.facing = flat(root.CFrame.LookVector, Vector3.yAxis) or Vector3.zAxis
			S.air, S.lock, S.flatFor = 0, 0, 0
			at = createInstance("Attachment", { Name = "NvWallWalk", Parent = root })
			force = createInstance("VectorForce", {
				Name = "NvWallGravity",
				Attachment0 = at,
				RelativeTo = Enum.ActuatorRelativeTo.World,
				ApplyAtCenterOfMass = true,
				Force = Vector3.zero,
				Parent = root,
			})
			cam.CameraType = Enum.CameraType.Scriptable
			hum.PlatformStand = true
		end
		local function release()
			if not S.on then return end
			S.on = false
			if force then force:Destroy() force = nil end
			if at then at:Destroy() at = nil end
			if walkTrack and walkTrack.IsPlaying then walkTrack:Stop(0.2) end
			userInputService.MouseBehavior = Enum.MouseBehavior.Default
			S.drag = false
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
			if root.Parent then
				local look = flat(root.CFrame.LookVector, Vector3.yAxis) or flat(S.camLook, Vector3.yAxis) or Vector3.zAxis
				root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
				root.AssemblyAngularVelocity = Vector3.zero
			end
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		conns[#conns + 1] = userInputService.InputBegan:Connect(function(i, gp)
			if S.on and i.UserInputType == Enum.UserInputType.MouseButton2 and not gp then
				S.drag = true
				userInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end)
		conns[#conns + 1] = userInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton2 and S.drag then
				S.drag = false
				userInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end)
		conns[#conns + 1] = userInputService.InputChanged:Connect(function(i, gp)
			if gp or not S.on then return end
			if i.UserInputType == Enum.UserInputType.MouseWheel then
				S.zoom = math.clamp(S.zoom - i.Position.Z * 2, 4, 40)
			elseif i.UserInputType == Enum.UserInputType.Touch then
				local d = i.Delta
				S.camLook = CFrame.fromAxisAngle(S.camUp, -d.X * 0.008):VectorToWorldSpace(S.camLook)
				S.pitch = math.clamp(S.pitch - d.Y * 0.008, math.rad(-80), math.rad(70))
			end
		end)
		conns[#conns + 1] = _nvL.lp.CharacterAdded:Connect(function()
			if live.walkonwalls then live.walkonwalls() live.walkonwalls = nil end
		end)
		conns[#conns + 1] = runService.Heartbeat:Connect(function(dt)
			if not root.Parent or hum.Health <= 0 then return end
			if not S.on then
				local md = hum.MoveDirection
				if md.Magnitude < 0.1 or hum.Sit then return end
				local wall = cast(root.Position - Vector3.yAxis * (hover * 0.4), md.Unit * 2.4)
				if wall and math.abs(wall.Normal.Y) < 0.55 then engage(wall.Normal) end
				return
			end
			hum.PlatformStand = true
			local up = S.up
			local f, sd = input()
			local fwd = flat(S.camLook, up) or S.facing
			local move = fwd * f + fwd:Cross(up) * sd
			if move.Magnitude > 1 then move = move.Unit end
			local ground = cast(root.Position, -up * (hover + 2.5))
			local grounded = ground ~= nil and ground.Distance <= hover + 0.8
			if ground then
				if ground.Normal:Dot(up) > 0.3 then S.goal = ground.Normal end
				S.air = 0
			else
				S.air += dt
				local wrap = S.air < 0.35 and cast(root.Position - up * (hover + 1.2), -S.lastMove * 3)
				if wrap then
					S.goal = wrap.Normal
				elseif S.air > 0.6 then
					S.goal = Vector3.yAxis
				end
			end
			if move.Magnitude > 0.05 then
				S.lastMove = move.Unit
				local wall = cast(root.Position - up * (hover * 0.4), S.lastMove * 3)
				if wall and wall.Normal:Dot(up) < 0.6 and (grounded or S.air < 0.3) then S.goal = wall.Normal end
			end
			up = up:Lerp(S.goal, math.min(1, dt * 12))
			up = up.Magnitude > 1e-3 and up.Unit or Vector3.yAxis
			S.up = up
			if up.Y > 0.97 and S.goal.Y > 0.97 then
				S.flatFor += dt
				if S.flatFor > 0.2 then release() return end
			else
				S.flatFor = 0
			end
			force.Force = (Vector3.yAxis - up) * root.AssemblyMass * workspace.Gravity
			local normal = root.AssemblyLinearVelocity:Dot(up)
			S.lock = math.max(0, S.lock - dt)
			if grounded and S.lock <= 0 then
				normal = math.clamp((hover - ground.Distance) * 15, -60, 60)
				if hum.Jump or (not typing() and userInputService:IsKeyDown(Enum.KeyCode.Space)) then
					normal = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
					S.lock = 0.3
				end
			end
			root.AssemblyLinearVelocity = move * hum.WalkSpeed + up * normal
			if move.Magnitude > 0.05 then S.facing = move.Unit end
			S.facing = flat(S.facing, up) or fwd
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.fromMatrix(root.Position, S.facing:Cross(up), up)
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator and not walkTrack then
				local animate = char:FindFirstChild("Animate")
				local folder = animate and (animate:FindFirstChild("walk") or animate:FindFirstChild("run"))
				local anim = folder and folder:FindFirstChildWhichIsA("Animation")
				if anim then walkTrack = animator:LoadAnimation(anim) end
			end
			if walkTrack then
				if move.Magnitude > 0.05 and grounded then
					if not walkTrack.IsPlaying then walkTrack:Play(0.15) end
					walkTrack:AdjustSpeed(hum.WalkSpeed / 16 * move.Magnitude)
				elseif walkTrack.IsPlaying then
					walkTrack:Stop(0.2)
				end
			end
		end)
		runService:BindToRenderStep("NvWallCam", Enum.RenderPriority.Camera.Value + 1, function(dt)
			if not (S.on and root.Parent) then return end
			local was = S.camUp
			local camUp = was:Lerp(S.up, math.min(1, dt * 8))
			camUp = camUp.Magnitude > 1e-3 and camUp.Unit or Vector3.yAxis
			S.camUp = camUp
			S.camLook = flat(turn(S.camLook, was, camUp), camUp) or flat(S.facing, camUp) or S.camLook
			if S.drag then
				local d = userInputService:GetMouseDelta()
				S.camLook = CFrame.fromAxisAngle(camUp, -d.X * 0.006):VectorToWorldSpace(S.camLook)
				S.pitch = math.clamp(S.pitch - d.Y * 0.006, math.rad(-80), math.rad(70))
			end
			local view = CFrame.fromAxisAngle(S.camLook:Cross(camUp), S.pitch):VectorToWorldSpace(S.camLook)
			local focus = root.Position + camUp * 1.6
			local back = cast(focus, -view * S.zoom)
			local dist = back and math.max(1, back.Distance - 0.6) or S.zoom
			cam.CFrame = CFrame.lookAt(focus - view * dist, focus, camUp)
		end)
		return function()
			pcall(function() runService:UnbindFromRenderStep("NvWallCam") end)
			for _, c in conns do c:Disconnect() end
			release()
		end
	end)
	toggle("movement", "wallrun", {"wr"}, "Run along walls for a moment when you jump next to them", "", "Wall run", function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local used = 0
		local conn = runService.Heartbeat:Connect(function(dt)
			local char, hum, root = me()
			if not (hum and root) then return end
			if hum.FloorMaterial ~= Enum.Material.Air then used = 0 return end
			if used > 1.6 or hum.MoveDirection.Magnitude < 0.1 then return end
			params.FilterDescendantsInstances = {char}
			local side = root.CFrame.RightVector * 2.6
			local hit = workspace:Raycast(root.Position, side, params) or workspace:Raycast(root.Position, -side, params)
			if hit and math.abs(hit.Normal.Y) < 0.3 then
				used += dt
				local run = hum.MoveDirection * hum.WalkSpeed * 1.35
				root.AssemblyLinearVelocity = Vector3.new(run.X, math.max(root.AssemblyLinearVelocity.Y, 1.5), run.Z)
			end
		end)
		return function() conn:Disconnect() end
	end)
end
