return function(env)
local _nvL = env._nvL
local _nv_profileStore = env._nv_profileStore
local _nv_safety = env._nv_safety
local cmdReg = env.cmdReg
local reg = env.reg
local saveAutoExec = env.saveAutoExec
local saveBinds = env.saveBinds
local saveSettings = env.saveSettings
local startSpatialShield = env.startSpatialShield
local stopSpatialShield = env.stopSpatialShield
	_G._nvHS2st = {conn=nil, diedConn=nil, jumpConn=nil, physConn=nil, parts={}}
	local _nv_prof = _G._nv_profileRuntime or {
		muted = false,
		activeArgs = {},
		activeOrder = {},
		bypass = { profile = true, clearsettings = true, clearprofiles = true, r = true },
		manualInverse = {
			disablebinds = "enablebinds",
			disablesit = "enablesit",
			disableanims = "enableanims",
			untexturebp = "texturebp",
			infbaseplate = "removebaseplate",
			nogravity = "resetgravity",
			gravity = "resetgravity",
			nolights = "lights",
			fullbright = "nofullbright",
			mute = "unmute",
			mutevc = "unmutevc",
			vcbooster = "unvcbooster",
		},
		argForward = { hide = true, loopdelete = true, mute = true, mutevc = true, vcbooster = true },
	}
	_G._nv_profileRuntime = _nv_prof
	_nv_prof.listeners = _nv_prof.listeners or {}
	_nv_prof.valueCmds = { flyspeed = true, speed = true, jump = true, fov = true, volume = true, gravity = true, hipheight = true }
	_nv_prof.errorWords = { "error", "fail", "invalid", "not found", "couldn", "cannot", "can't", "unable", "denied", "missing", "blocked", "enter a", "usage" }
	function _nv_prof.onChanged(fn)
		local list = _nv_prof.listeners
		list[#list + 1] = fn
		return function()
			local i = table.find(list, fn)
			if i then table.remove(list, i) end
		end
	end
	function _nv_prof:changed()
		if self.changePending then return end
		self.changePending = true
		task.defer(function()
			self.changePending = false
			for _, fn in table.clone(self.listeners) do pcall(fn) end
		end)
	end
	function _nv_prof:find(name)
		for _, c in cmdReg do
			if c.name == name then return c end
		end
		return nil
	end
	function _nv_prof:remove(name)
		if self.activeArgs[name] == nil then return end
		self.activeArgs[name] = nil
		for i = #self.activeOrder, 1, -1 do
			if self.activeOrder[i] == name then table.remove(self.activeOrder, i); break end
		end
		self:changed()
	end
	function _nv_prof:drop(name)
		self:remove(name)
		if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
		if _G._nv_syncCmdRowToggles then task.defer(pcall, _G._nv_syncCmdRowToggles) end
	end
	function _nv_prof:set(name, argsText)
		if self.activeArgs[name] == nil then self.activeOrder[#self.activeOrder + 1] = name end
		local was = self.activeArgs[name]
		self.activeArgs[name] = argsText or ""
		if was ~= self.activeArgs[name] then self:changed() end
	end
	function _nv_prof:getInverse(name)
		local manual = self.manualInverse[name]
		if manual and self:find(manual) then return manual end
		if name:sub(1, 2) ~= "un" then
			local auto = "un" .. name
			if self:find(auto) then return auto end
		end
		return nil
	end
	_nv_prof.panelCmds = { facebang = true, facebang2 = true, bang = true, bang2 = true, asseat = true, asseat2 = true }
	function _nv_prof:track(name, isActive)
		if not self:getInverse(name) then return end
		if isActive then
			if self.activeArgs[name] == nil then self:set(name, "") end
		elseif self.activeArgs[name] ~= nil then
			self:drop(name)
		end
	end
	function _nv_prof:update(cmdName, parts)
		if self.muted or self.bypass[cmdName] or self.panelCmds[cmdName] then return nil end
		if cmdName == "resetgravity" then self:remove("gravity") ; self:remove("nogravity") ; return "clear" end
		if cmdName:sub(1, 2) == "un" then
			local base = cmdName:sub(3)
			if self:find(base) then self:remove(base) end
			for k, v in self.manualInverse do if v == cmdName then self:remove(k) end end
			return "clear"
		end
		local inverse = self:getInverse(cmdName)
		if inverse then
			local argsText = (#parts > 1) and table.concat(parts, " ", 2) or ""
			self:set(cmdName, argsText)
			return "set"
		end
		for k, v in self.manualInverse do
			if v == cmdName and self:find(k) then
				self:remove(k)
				return "clear"
			end
		end
		return nil
	end
	function _nv_prof:getList()
		local out = {}
		for _, name in self.activeOrder do
			local argsText = self.activeArgs[name]
			out[#out + 1] = (argsText and argsText ~= "") and (name .. " " .. argsText) or name
		end
		return out
	end
	function _nv_prof:clear(execFn)
		local wasMuted = self.muted
		self.muted = true
		for i = #self.activeOrder, 1, -1 do
			local name = self.activeOrder[i]
			local inverse = self:getInverse(name)
			local inverseDef = inverse and self:find(inverse)
			if inverse and inverseDef then
				local argsText = self.activeArgs[name]
				local cmd = inverse
				if (self.argForward[name] or (inverseDef.args and inverseDef.args ~= "")) and argsText and argsText ~= "" then
					cmd = inverse .. " " .. argsText
				end
				pcall(execFn, cmd, false)
			end
		end
		self.activeArgs = {}
		self.activeOrder = {}
		_nv_profileStore:applySettings(_nv_profileStore.defaults)
		saveSettings()
		self.muted = wasMuted
		self:changed()
	end
	_nvL.execCmd = function(raw, fromChat)
		local parts = {}
		for w in raw:gmatch("%S+") do parts[#parts+1] = w end
		if #parts == 0 then return end
		local name = parts[1]:lower()
		local best = nil
		local aliasBest = nil
		for _, c in cmdReg do
			if c.name:sub(1, #name) == name and (not c.exact or #c.name == #name) then
				if not best or #c.name < #best.name then best = c end
			end
			if not aliasBest then
				for _, al in c.aliases or {} do
					if al:lower() == name then aliasBest = c ; break end
				end
			end
		end
		if not best then best = aliasBest end
		if best then
			if best.name ~= "r" then
				_G._nv_lastGameCmd = raw
			end
			local _notifyFired = false
			local _realNotify = _nvL.notify
			local _execThread = coroutine.running()
			local _quietThreads = _G._nv_quietThreads
			local _wantValue = _nv_prof.valueCmds[best.name] and _G._nv_islandValue and _G._nv_islandValues ~= false
				and not _G._nvQuietNotify and not _nv_prof.muted and not _G._nvEffectPanelInternal
				and not (_quietThreads and _quietThreads[_execThread])
			local _held = _wantValue and {} or nil
			_nvL.notify = function(t, m, d, ...)
				_notifyFired = true
				if _held and coroutine.running() == _execThread and not (type(d) == "table" and d.force == true) then
					_held[#_held + 1] = table.pack(t, m, d, ...)
					return
				end
				_realNotify(t, m, d, ...)
			end
			local _wins = _G._nv_windows
			local _visBefore = _wins and _wins.visibleSet()
			_G._nvRunningCmd = best.name
			local _okExec, _execRet = pcall(best.exec, parts)
			_G._nvRunningCmd = nil
			if _visBefore then
				_wins.mark(_visBefore, best.name)
				task.defer(_wins.mark, _visBefore, best.name)
			end
			_nvL.notify = _realNotify
			if _okExec and _execRet ~= false then
				_nv_prof:update(best.name, parts)
				if _G._nv_syncEffectPanels then
					task.defer(_G._nv_syncEffectPanels)
				end
			end
			local _heldNow, _valueShown = _held, false
			_held = nil
			if _heldNow then
				local clean = _okExec and _execRet ~= false
				for _, h in _heldNow do
					local said = (tostring(h[1] or "") .. " " .. tostring(h[2] or "")):lower()
					for _, kw in _nv_prof.errorWords do
						if said:find(kw, 1, true) then clean = false ; break end
					end
				end
				if clean then
					local okHook, took = pcall(_G._nv_islandValue, best.name)
					_valueShown = okHook and took == true
				end
				if not _valueShown then
					for _, h in _heldNow do _realNotify(table.unpack(h, 1, h.n)) end
				end
			end
			if not _notifyFired and not _valueShown then
				local label = best.name:upper()
				if parts[2] then
					label = label .. " " .. table.concat(parts, " ", 2)
				end
				_realNotify(label, best.desc or "Command executed", 3)
			end
			return _okExec and _execRet ~= false
		end
	end
	_G._nv_execCmd = _nvL.execCmd
	_G._nv_cmdReg = cmdReg
	reg("clearsettings", "Disable active toggles and restore default settings", "", {"cs"}, function()
		_nv_prof:clear(_nvL.execCmd)
		_nvL._nv_binds = {}
		_nvL._nv_autoexec = {}
		saveBinds()
		saveAutoExec()
		if _G._nv_refreshCmdUi then task.defer(_G._nv_refreshCmdUi) end
		if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
		if _G._nv_disableSpoof then
			if _nvL.spoofEnabled or _nvL.spoofVerified then pcall(_G._nv_enableSpoof) else pcall(_G._nv_disableSpoof) end
		end
		if _nv_safety.spatialShield then task.defer(startSpatialShield) else stopSpatialShield() end
		_nvL.notify("Profiles", "Active settings, binds, and autoexecute cleared")
	end)
	reg("profile", "Save/load/list/delete profiles", "<save|load|list|delete> <name>", {"profiles"}, function(parts)
		local sub = tostring(parts[2] or "list"):lower()

		local function readName(fromIndex)
			local name = table.concat(parts, " ", fromIndex):match("^%s*(.-)%s*$")
			return name
		end

		local function listProfiles()
			local total = 0
			for _ in _nv_profileStore.data.profiles or {} do total = total + 1 end
			if total == 0 then
				_nvL.notify("Profiles", "No saved profiles")
				return
			end
			local names = {}
			for _, key in _nv_profileStore.data.order or {} do
				local p = _nv_profileStore.data.profiles[key]
				if type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
					names[#names + 1] = p.name
				end
			end
			if #names == 0 then
				for _, p in _nv_profileStore.data.profiles or {} do
					if type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
						names[#names + 1] = p.name
					end
				end
				table.sort(names)
			end
			_nvL.notify("Profiles", "Saved: " .. table.concat(names, ", "))
		end

		if sub == "list" then
			listProfiles()
			return
		end

		if sub == "save" then
			local name = readName(3)
			if not name or name == "" then _nvL.notify("Profiles", "Usage: profile save <name>") ; return end
			local key = name:lower()
			local prof = {
				name = name,
				updatedAt = os.time(),
				settings = _nv_profileStore:captureSettings(),
				binds = _nv_profileStore:clone(_nvL._nv_binds),
				autoexec = _nv_profileStore:clone(_nvL._nv_autoexec),
				activeCommands = _nv_prof:getList(),
			}
			_nv_profileStore.data.profiles[key] = prof
			local exists = false
			for _, k in _nv_profileStore.data.order do if k == key then exists = true ; break end end
			if not exists then _nv_profileStore.data.order[#_nv_profileStore.data.order + 1] = key end
			_nv_profileStore:save()
			_nvL.notify("Profiles", "Saved profile: " .. name)
			return
		end

		if sub == "delete" then
			local name = readName(3)
			if not name or name == "" then _nvL.notify("Profiles", "Usage: profile delete <name>") ; return end
			local key = name:lower()
			if not _nv_profileStore.data.profiles[key] then _nvL.notify("Profiles", "Profile not found: " .. name) ; return end
			_nv_profileStore.data.profiles[key] = nil
			for i = #_nv_profileStore.data.order, 1, -1 do
				if _nv_profileStore.data.order[i] == key then table.remove(_nv_profileStore.data.order, i) end
			end
			_nv_profileStore:save()
			_nvL.notify("Profiles", "Deleted profile: " .. name)
			return
		end

		if sub == "load" then
			local name = readName(3)
			if not name or name == "" then _nvL.notify("Profiles", "Usage: profile load <name>") ; return end
			local key = name:lower()
			local prof = _nv_profileStore.data.profiles[key]
			if type(prof) ~= "table" then _nvL.notify("Profiles", "Profile not found: " .. name) ; return end

			_nv_prof:clear(_nvL.execCmd)

			_nv_profileStore:applySettings(prof.settings)
			if _G._nv_disableSpoof then
				if _nvL.spoofEnabled or _nvL.spoofVerified then pcall(_G._nv_enableSpoof) else pcall(_G._nv_disableSpoof) end
			end
			if _nv_safety.spatialShield then task.defer(startSpatialShield) else stopSpatialShield() end

			_nvL._nv_binds = (type(prof.binds) == "table") and _nv_profileStore:clone(prof.binds) or {}
			_nvL._nv_autoexec = (type(prof.autoexec) == "table") and _nv_profileStore:clone(prof.autoexec) or {}

			saveSettings()
			saveBinds()
			saveAutoExec()
			if _G._nv_refreshCmdUi then task.defer(_G._nv_refreshCmdUi) end

			local applied = 0
			if type(prof.activeCommands) == "table" then
				_G._nvEffectPanelInternal = true
				for _, cmd in prof.activeCommands do
					if type(cmd) == "string" and cmd ~= "" then
						local ok = pcall(_nvL.execCmd, cmd, false)
						if ok then applied = applied + 1 end
					end
				end
				_G._nvEffectPanelInternal = false
				if _G._nv_syncEffectPanels then task.defer(_G._nv_syncEffectPanels) end
			end
			_nvL.notify("Profiles", ("Loaded %s (%d active command%s)"):format(prof.name or name, applied, applied == 1 and "" or "s"))
			return
		end

		_nvL.notify("Profiles", "Usage: profile <save|load|list|delete> <name>")
	end)
	_G._npcControl = {
		enabled = false,
		conn = nil,
		target = nil,
		moveCooldown = 0,
		jumpCooldown = 0,
		moveTimeout = 0
	}
end
