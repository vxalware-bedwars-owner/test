return function(env)
local _nv_prof = env._nv_prof
local cmdReg = env.cmdReg
	do
		local skipPanel = {
			esp = true, aimbot = true, superfly = true, antilag = true,
			facebang = true, facebang2 = true, bang = true, bang2 = true, asseat = true, asseat2 = true,
			fakelag = true, radar = true, player = true, timestop = true, raknet = true, touchfling = true,
			rewind = true, gamepass = true, chat = true, ugc = true, ugc2 = true,
			friends = true, automate = true, animbundle = true, invisible = true,
			vcbypasser = true, unlockcam = true, serverhop = true,
			infjump = true, chatedit = true, mute = true, mutevc = true, chatmute = true, friend = true, hide = true, untexturebp = true, texturebp = true, reanim = true, vcbooster = true, stationarywalk = true, shaders = true, antikick = true, infbaseplate = true,
			chams = true, showhitboxes = true,
		}
		_G._nvSkipPanel = skipPanel
		_G._nvCmdPanels = _G._nvCmdPanels or {}
		local byName = {}
		for _, c in cmdReg do
			byName[c.name] = c
		end
		local wrapped = {}
		for _, c in cmdReg do
			local name = c.name
			if not skipPanel[name] and not wrapped[name] and type(name) == "string" and name:sub(1, 2) ~= "un" then
				local unName = nil
				if _nv_prof and _nv_prof.getInverse then
					unName = _nv_prof:getInverse(name)
				end
				if not unName then
					local auto = "un" .. name
					if byName[auto] then unName = auto end
				end
				if unName and byName[unName] then
					wrapped[name] = true
					local originalExec = c.exec
					local hasArgs = type(c.args) == "string" and c.args ~= ""
					local function getPanel()
						local ensure = _G._nv_ensureEffectPanel or _G._nvEnsureEffectPanel
						if not ensure then return nil end
						return ensure(name, {
							title = string.upper(name),
							args = c.args,
							hasArgs = hasArgs,
							startFn = originalExec,
							unCmd = unName,
						})
					end
					_G._nvCmdPanels[name] = function()
						local api = getPanel()
						if api then api.show() end
					end
					c.exec = function(parts)
						if _G._nvEffectPanelInternal then
							return originalExec(parts)
						end
						local api = getPanel()
						if not api then
							return originalExec(parts)
						end
						local argsText = (#parts > 1) and table.concat(parts, " ", 2) or ""
						if _G._nv_autoOpenPanels ~= false then api.show() end
						if argsText ~= "" then api.setArgs(argsText) end
						local ret = _G._nv_runWithPanelHint(name, originalExec, parts)
						api.setEnabled(ret ~= false, false)
						return ret
					end
				end
			end
		end
		local panelHooks = _G._nvPanelEnable
		if type(panelHooks) == "table" then
			for name, spec in panelHooks do
				local c = byName[name]
				if c and skipPanel[name] and not wrapped[name] then
					wrapped[name] = true
					_G._nvCmdPanels[name] = function()
						if spec.ensure then spec.ensure(true) end
					end
					local originalExec = c.exec
					c.exec = function(parts)
						if _G._nvEffectPanelInternal then
							return originalExec(parts)
						end
						if type(_G._nvApplyPanelEnable) == "function" then
							_G._nvApplyPanelEnable(name, true)
							return true
						end
						return originalExec(parts)
					end
				end
			end
		end
	end
end
