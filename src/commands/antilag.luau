return function(env)
local _nvL = env._nvL
local reg = env.reg
	local lighting = game:GetService("Lighting")
	local players = game:GetService("Players")
	local runService = game:GetService("RunService")
	local BUDGET = 0.003
	local A = {on = false, saved = {}, queue = {}, head = 1, token = 0}
	local OFF_CLASSES = {"ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles"}

	local function isCharacterPart(d)
		local model = d:FindFirstAncestorWhichIsA("Model")
		while model do
			if players:GetPlayerFromCharacter(model) then return true end
			model = model:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end
	local function set(d, prop, value)
		local ok, cur = pcall(function() return d[prop] end)
		if not ok or cur == value then return end
		local s = A.saved[d]
		if not s then
			s = {}
			A.saved[d] = s
		end
		if s[prop] == nil then s[prop] = cur end
		pcall(function() d[prop] = value end)
	end
	local function lower(d)
		if d:IsA("BasePart") then
			set(d, "CastShadow", false)
			if not isCharacterPart(d) then
				set(d, "Material", Enum.Material.Plastic)
				set(d, "Reflectance", 0)
			end
			return
		end
		if d:IsA("Decal") then
			if not isCharacterPart(d) then set(d, "Transparency", 1) end
			return
		end
		for _, class in OFF_CLASSES do
			if d:IsA(class) then
				set(d, "Enabled", false)
				return
			end
		end
		if d:IsA("ForceField") or d:IsA("Explosion") then
			set(d, "Visible", false)
		elseif d:IsA("Clouds") then
			set(d, "Enabled", false)
		end
	end
	local function lowerWorld()
		set(lighting, "GlobalShadows", false)
		set(lighting, "EnvironmentDiffuseScale", 0)
		set(lighting, "EnvironmentSpecularScale", 0)
		set(lighting, "FogStart", 9e9)
		set(lighting, "FogEnd", 9e9)
		for _, d in lighting:GetDescendants() do
			if d:IsA("PostEffect") and d.Name:sub(1, 3) ~= "_NV" then set(d, "Enabled", false) end
		end
		local terrain = workspace:FindFirstChildWhichIsA("Terrain")
		if terrain then
			set(terrain, "WaterWaveSize", 0)
			set(terrain, "WaterWaveSpeed", 0)
			set(terrain, "WaterReflectance", 0)
			set(terrain, "WaterTransparency", 1)
			set(terrain, "Decoration", false)
		end
		pcall(function()
			local rendering = settings().Rendering
			A.quality = rendering.QualityLevel
			rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
	end
	local drain
	drain = function(token)
		if A.draining then return end
		A.draining = true
		task.spawn(function()
			while A.token == token and A.head <= #A.queue do
				local start = os.clock()
				while A.head <= #A.queue and os.clock() - start < BUDGET do
					pcall(lower, A.queue[A.head])
					A.head += 1
				end
				if A.head <= #A.queue then runService.Heartbeat:Wait() end
			end
			A.draining = false
			if A.token == token then
				A.queue, A.head = {}, 1
			elseif A.on and A.head <= #A.queue then
				drain(A.token)
			end
		end)
	end
	local function start()
		if A.on then return end
		A.on = true
		A.token += 1
		local token = A.token
		lowerWorld()
		A.queue, A.head = workspace:GetDescendants(), 1
		A.added = workspace.DescendantAdded:Connect(function(d)
			A.queue[#A.queue + 1] = d
			drain(token)
		end)
		drain(token)
	end
	local function stop()
		if not A.on then return end
		A.on = false
		A.token += 1
		if A.added then
			A.added:Disconnect()
			A.added = nil
		end
		A.queue, A.head = {}, 1
		local saved = A.saved
		A.saved = {}
		if A.quality then
			pcall(function() settings().Rendering.QualityLevel = A.quality end)
			A.quality = nil
		end
		task.spawn(function()
			local begin = os.clock()
			for d, props in saved do
				if A.on then
					local s = A.saved[d] or {}
					for prop, value in props do s[prop] = value end
					A.saved[d] = s
				elseif d.Parent then
					for prop, value in props do pcall(function() d[prop] = value end) end
				end
				if os.clock() - begin > BUDGET then
					runService.Heartbeat:Wait()
					begin = os.clock()
				end
			end
		end)
	end

	reg("antilag", "Lower graphics for more FPS, undo with unantilag", "", {"boostfps", "lowgraphics"}, function()
		start()
		_nvL.notify("Low Graphics", "On")
	end)
	reg("unantilag", "Restore graphics after antilag", "", {"uantilag"}, function()
		stop()
		_nvL.notify("Low Graphics", "Off")
	end)
	local gui = _G._nv_stageGui
	if gui then gui.Destroying:Connect(stop) end
end
