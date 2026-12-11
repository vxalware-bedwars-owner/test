return function(env)
local _cmdCats = env._cmdCats
local _cs = env._cs
local _nvL = env._nvL
local cmdReg = env.cmdReg
local commandCountBadge = env.commandCountBadge
local createInstance = env.createInstance
local findPlayers = env.findPlayers
local inputBox = env.inputBox
local makeFloatingPanel = env.makeFloatingPanel
local makePanelTitleBar = env.makePanelTitleBar
local players = env.players
local reg = env.reg
local screen = env.screen
local sg = env.sg
local updateAC = env.updateAC
		local PLUGIN_DIR = "Novoline/plugins"
		local plugins = {}
		local managerPanel
		local function pluginNotify(title, text, length)
			_nvL.notify(tostring(title or "Plugin"), tostring(text or ""), tonumber(length) or 4)
		end
		local function splitString(str, delim)
			local out = {}
			local d = delim or ","
			for piece in tostring(str or ""):gmatch("([^" .. d:gsub("%p", "%%%0") .. "]+)") do
				out[#out + 1] = piece
			end
			return out
		end
		local function getstring(begin, args)
			return table.concat(args, " ", begin)
		end
		local function isNumber(str)
			return tonumber(str) ~= nil or str == "inf"
		end
		local function getRoot(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			return hum and hum.RootPart or nil
		end
		local function rootDistance(p)
			local mine = getRoot(_nvL.lp.Character)
			local theirs = getRoot(p.Character)
			if not mine or not theirs then return nil end
			return (mine.Position - theirs.Position).Magnitude
		end
		local function getPlayer(list, speaker)
			local names, seen = {}, {}
			for _, q in splitString(list or "", ",") do
				q = q:lower()
				local found = {}
				if q == "random" then
					local all = players:GetPlayers()
					found = {all[math.random(1, #all)]}
				elseif q == "nearest" or q == "farthest" then
					local best, bestDist
					for _, p in players:GetPlayers() do
						local d = p ~= _nvL.lp and rootDistance(p)
						if d and (not bestDist or (q == "nearest" and d < bestDist) or (q == "farthest" and d > bestDist)) then
							best, bestDist = p, d
						end
					end
					found = {best}
				else
					found = findPlayers(q)
				end
				for _, p in found do
					if not seen[p] then
						seen[p] = true
						names[#names + 1] = p.Name
					end
				end
			end
			return names
		end
		local function runCommand(cmdStr)
			for piece in tostring(cmdStr or ""):gmatch("[^\\]+") do
				local line = piece:gsub("^%s*[;:!/%.]?", "")
				if line ~= "" then _nvL.execCmd(line) end
			end
		end
		local function refreshCmdUi()
			sg:SetAttribute("CommandCount", #cmdReg)
			commandCountBadge.Text = tostring(#cmdReg) .. " commands"
			if updateAC then updateAC(inputBox.Text) end
		end
		local function builtinTaken(name)
			for _, c in cmdReg do
				if not c.plugin and c.name == name then return true end
			end
			return false
		end
		local function addPluginCmd(info, name, listName, desc, aliases, fn)
			name = tostring(name or ""):lower()
			if name == "" or type(fn) ~= "function" then return end
			if builtinTaken(name) then
				info.conflicts[#info.conflicts + 1] = name
				return
			end
			local cleanAliases = {}
			for _, a in type(aliases) == "table" and aliases or {} do
				cleanAliases[#cleanAliases + 1] = tostring(a):lower()
			end
			cmdReg[#cmdReg + 1] = {
				name = name,
				desc = tostring(desc or info.name),
				args = tostring(listName or ""):match("(%[.+)$") or "",
				cat = "plugins",
				aliases = cleanAliases,
				plugin = info,
				exec = function(parts)
					local args = {table.unpack(parts, 2)}
					task.spawn(function()
						local ok, err = pcall(fn, args, _nvL.lp)
						if not ok then pluginNotify(info.name, tostring(err):sub(1, 140), 5) end
					end)
				end,
			}
			info.cmds[#info.cmds + 1] = name
		end
		local function newPanel(info, title, width)
			width = math.clamp(tonumber(width) or 300, 220, 520)
			local pk = _G._nv_popC
			local pnl = makeFloatingPanel(width, 120, 0.5, 0.5)
			pnl.Name = "PluginPanel"
			pnl.BackgroundTransparency = 0
			local bar = makePanelTitleBar(pnl, tostring(title or info.name), function() pnl.Visible = false end)
			_cs.makePanelDraggable(pnl, bar)
			local body = pk.body(pnl)
			local top = (tonumber(pnl:GetAttribute("UtilityTitleHeight")) or 34) + 6
			local y = 0
			local function place(h)
				local at = y
				y += h + 8
				pnl.Size = UDim2.fromOffset(width, top + y + 10)
				pnl:SetAttribute("_nvDesignH", top + y + 10)
				return at
			end
			local ui = {Frame = pnl, Body = body}
			function ui:Toggle(label, default, callback, sub, icon)
				local g = pk.group(body, place(48), 48)
				return (pk.toggleRow(g, 0, tostring(label), sub, icon or "toggle", default == true, function(v)
					if callback then task.spawn(callback, v) end
				end))
			end
			function ui:Slider(label, minimum, maximum, default, callback)
				local g = pk.group(body, place(52), 52)
				local s = pk.slider(g, 4, tostring(label), tonumber(default) or minimum, minimum, maximum, function(v)
					if callback then task.spawn(callback, v) end
				end)
				return s
			end
			function ui:Button(label, callback, icon)
				local b = pk.button(body, 0, place(40), width - 36, 40, tostring(label), icon)
				b.MouseButton1Click:Connect(function()
					if callback then task.spawn(callback) end
				end)
				return b
			end
			function ui:Input(placeholder, callback, icon)
				local box = pk.field(body, UDim2.fromOffset(0, place(36)), UDim2.new(1, 0, 0, 36), tostring(placeholder or ""), "", icon)
				box.FocusLost:Connect(function(enter)
					if enter and callback then task.spawn(callback, box.Text) end
				end)
				return box
			end
			function ui:Label(text)
				return pk.caption(body, place(16), tostring(text))
			end
			function ui:Show()
				pcall(_nvL.applyThemeTo, pnl)
				pnl.Visible = true
			end
			function ui:Hide() pnl.Visible = false end
			function ui:Toggled()
				if pnl.Visible then ui:Hide() else ui:Show() end
			end
			function ui:Destroy() pnl:Destroy() end
			info.panels[#info.panels + 1] = pnl
			return ui
		end
		local function newOverlay(info, width, height, onMoved)
			local f = createInstance("Frame", {
				Parent = screen,
				Name = "PluginOverlay",
				Size = UDim2.fromOffset(tonumber(width) or 160, tonumber(height) or 100),
				Position = UDim2.fromOffset(24, 300),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = true,
				ZIndex = 40,
			})
			_G._nv_utilitySurface(f)
			_cs.makePanelDraggable(f, f, nil, nil, function()
				if onMoved then task.spawn(onMoved, f.Position) end
			end)
			pcall(_nvL.applyThemeTo, f)
			info.panels[#info.panels + 1] = f
			return f
		end
		local function pluginEnv(info)
			local base = getfenv(0)
			local env = {
				notify = pluginNotify,
				getRoot = getRoot,
				getPlayer = getPlayer,
				getstring = getstring,
				splitString = splitString,
				isNumber = isNumber,
				execCmd = function(cmdStr) runCommand(cmdStr) end,
				addcmd = function(name, aliases, fn)
					addPluginCmd(info, name, name, info.name, aliases, fn)
					refreshCmdUi()
				end,
				r15 = function(p)
					local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					return hum ~= nil and hum.RigType == Enum.HumanoidRigType.R15
				end,
				toClipboard = function(txt)
					if setclipboard then setclipboard(tostring(txt)) pluginNotify("Clipboard", "Copied to clipboard") end
				end,
				COREGUI = game:GetService("CoreGui"),
				IYMouse = _nvL.lp:GetMouse(),
				PlayerGui = _nvL.lp:FindFirstChildWhichIsA("PlayerGui"),
				Novoline = {
					Panel = function(title, width) return newPanel(info, title, width) end,
					Overlay = function(width, height, onMoved) return newOverlay(info, width, height, onMoved) end,
					Notify = pluginNotify,
					Run = runCommand,
				},
			}
			return setmetatable(env, {__index = function(_, k)
				local v = base[k]
				if v == nil and type(k) == "string" and k:match("^%u") then
					local ok, svc = pcall(game.GetService, game, k)
					if ok then v = svc end
				end
				return v
			end})
		end
		local function unloadPlugin(info)
			for i = #cmdReg, 1, -1 do
				if cmdReg[i].plugin == info then table.remove(cmdReg, i) end
			end
			for _, pnl in info.panels do pcall(function() pnl:Destroy() end) end
			table.clear(info.panels)
		end
		local function loadPluginFile(path)
			local fileName = path:match("([^/\\]+)$") or path
			local info = {file = path, fileName = fileName, name = fileName:gsub("%.%w+$", ""), desc = "", cmds = {}, panels = {}, conflicts = {}}
			local okRead, src = pcall(readfile, path)
			if not okRead or type(src) ~= "string" or src == "" then return nil, fileName .. ": file is empty" end
			local fn, err = loadstring(src, "=" .. fileName)
			if not fn then return nil, fileName .. ": " .. tostring(err) end
			local okEnv = pcall(setfenv, fn, pluginEnv(info))
			if not okEnv then return nil, "your executor has no setfenv" end
			local okRun, data = pcall(fn)
			if not okRun then
				unloadPlugin(info)
				return nil, fileName .. ": " .. tostring(data)
			end
			if type(data) ~= "table" then
				unloadPlugin(info)
				return nil, fileName .. ": plugin did not return a table"
			end
			info.name = tostring(data.PluginName or info.name)
			info.desc = tostring(data.PluginDescription or "")
			for cmdName, cmd in pairs(type(data.Commands) == "table" and data.Commands or {}) do
				if type(cmd) == "table" then
					addPluginCmd(info, cmdName, cmd.ListName, cmd.Description, cmd.Aliases, cmd.Function)
				end
			end
			return info
		end
		local function loadPlugins(quiet)
			for _, info in plugins do unloadPlugin(info) end
			table.clear(plugins)
			local errors = {}
			pcall(function()
				if not isfolder("Novoline") then makefolder("Novoline") end
				if not isfolder(PLUGIN_DIR) then makefolder(PLUGIN_DIR) end
				for _, path in listfiles(PLUGIN_DIR) do
					if path:match("%.iy$") or path:match("%.lua$") then
						local info, err = loadPluginFile(path)
						if info then
							plugins[#plugins + 1] = info
							if #info.conflicts > 0 then
								errors[#errors + 1] = info.name .. ": skipped " .. table.concat(info.conflicts, ", ") .. " (name taken)"
							end
						else
							errors[#errors + 1] = err
						end
					end
				end
			end)
			table.sort(plugins, function(a, b) return a.name:lower() < b.name:lower() end)
			refreshCmdUi()
			for _, e in errors do pluginNotify("Plugin error", e, 6) end
			if not quiet then
				local n = 0
				for _, info in plugins do n += #info.cmds end
				pluginNotify("Plugins", #plugins .. " loaded, " .. n .. " commands")
			end
		end
		local function findPlugin(q)
			q = tostring(q or ""):lower()
			if q == "" then return nil end
			for _, info in plugins do
				if info.name:lower() == q or info.fileName:lower() == q or info.fileName:lower():gsub("%.%w+$", "") == q then return info end
			end
			for _, info in plugins do
				if info.name:lower():find(q, 1, true) or info.fileName:lower():find(q, 1, true) then return info end
			end
			return nil
		end
		local function addPluginFromWorkspace(name)
			name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if name == "" then pluginNotify("Plugins", "Give a file name from your workspace folder") return false end
			local path
			for _, candidate in {name, name .. ".iy", name .. ".lua"} do
				if isfile(candidate) then path = candidate break end
			end
			if not path then pluginNotify("Plugins", "No file called " .. name .. " in workspace") return false end
			local fileName = path:match("([^/\\]+)$")
			if not fileName:match("%.iy$") and not fileName:match("%.lua$") then fileName ..= ".iy" end
			if not isfolder(PLUGIN_DIR) then makefolder(PLUGIN_DIR) end
			writefile(PLUGIN_DIR .. "/" .. fileName, readfile(path))
			loadPlugins(true)
			local info = findPlugin(fileName)
			if info then
				pluginNotify("Plugins", "Added " .. info.name .. " (" .. #info.cmds .. " commands)")
			end
			return info ~= nil
		end
		local function removePlugin(info)
			unloadPlugin(info)
			pcall(delfile, info.file)
			table.remove(plugins, table.find(plugins, info))
			refreshCmdUi()
			pluginNotify("Plugins", "Removed " .. info.name)
		end
		local openManager
		openManager = function()
			if managerPanel then managerPanel:Destroy() managerPanel = nil end
			local pk = _G._nv_popC
			local W = 320
			local LIST_MAX = 5
			local rows = math.max(#plugins, 1)
			local listH = math.min(rows, LIST_MAX) * 56
			local top
			managerPanel = makeFloatingPanel(W, 100, 0.5, 0.5)
			managerPanel.Name = "PluginsPanel"
			managerPanel.BackgroundTransparency = 0
			local bar = makePanelTitleBar(managerPanel, "Plugins", function() managerPanel.Visible = false end)
			_cs.makePanelDraggable(managerPanel, bar)
			local body = pk.body(managerPanel)
			top = (tonumber(managerPanel:GetAttribute("UtilityTitleHeight")) or 34) + 6
			local list = createInstance("ScrollingFrame", {
				Parent = body,
				Name = "List",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, 0, 0, listH),
				CanvasSize = UDim2.fromOffset(0, rows * 56),
				ScrollBarThickness = 0,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ZIndex = 20,
			})
			if #plugins == 0 then
				local g = pk.group(list, 0, 48)
				pk.row(g, 0, 48, "No plugins yet", "Put .iy files in workspace/" .. PLUGIN_DIR, "puzzle", 14)
			end
			for i, info in plugins do
				local g = pk.group(list, (i - 1) * 56, 48)
				local sub = #info.cmds .. (#info.cmds == 1 and " command" or " commands")
				if info.desc ~= "" then sub ..= " - " .. info.desc end
				pk.row(g, 0, 48, info.name, sub, "puzzle", 52)
				local del = _G._nv_kit.softButton(g, 0, 10, 28, 28, nil, nil, 14)
				del.AnchorPoint = Vector2.new(1, 0)
				del.Position = UDim2.new(1, -10, 0, 10)
				del.ZIndex = 23
				pk.icon(del, "delete", 14, 7, 7, pk.SUBTLE)
				del.MouseButton1Click:Connect(function()
					removePlugin(info)
					openManager()
				end)
			end
			local y = listH + 8
			local field = pk.field(body, UDim2.fromOffset(0, y), UDim2.new(1, -108, 0, 36), "File in workspace", "", "import")
			local addBtn = pk.button(body, W - 36 - 100, y, 100, 36, "Add", "add")
			local function submit()
				if addPluginFromWorkspace(field.Text) then openManager() end
			end
			field.FocusLost:Connect(function(enter) if enter then submit() end end)
			addBtn.MouseButton1Click:Connect(submit)
			y += 44
			local reloadBtn = pk.button(body, 0, y, W - 36, 40, "Reload plugins", "rejoin")
			reloadBtn.MouseButton1Click:Connect(function()
				loadPlugins(false)
				openManager()
			end)
			y += 40
			managerPanel.Size = UDim2.fromOffset(W, top + y + 18)
			managerPanel:SetAttribute("_nvDesignH", top + y + 18)
			pcall(_nvL.applyThemeTo, managerPanel)
			managerPanel.Visible = true
		end
		_cmdCats.plugins = "plugins"
		_cmdCats.reloadplugins = "plugins"
		_cmdCats.addplugin = "plugins"
		_cmdCats.removeplugin = "plugins"
		reg("plugins", "Open the plugin manager", "", {"plugs"}, function()
			if managerPanel and managerPanel.Visible then managerPanel.Visible = false return end
			openManager()
		end)
		reg("reloadplugins", "Reload every plugin file", "", {"rp"}, function()
			loadPlugins(false)
		end)
		reg("addplugin", "Add a plugin file from your workspace", "<file>", {}, function(a)
			addPluginFromWorkspace(table.concat(a, " ", 2))
		end)
		reg("removeplugin", "Remove a plugin", "<name>", {"unplugin"}, function(a)
			local info = findPlugin(table.concat(a, " ", 2))
			if not info then pluginNotify("Plugins", "No plugin called " .. tostring(a[2] or "")) return false end
			removePlugin(info)
		end)
		_G._nv_plugins = plugins
		task.spawn(loadPlugins, true)
end
