repeat
	task.wait()
until game:IsLoaded()

setthreadidentity(8)

local function cloneS(service)
	local Game = cloneref(game)
	local raw = Game:GetService(service)
	local cloned = cloneref(raw)
	return cloned, Game
end

local plrs, Game = cloneS("Players")
local rep = cloneS("ReplicatedStorage")
local rs = cloneS("RunService")
local lgt = cloneS("Lighting")
local cg = cloneS("CoreGui")
local dbs = cloneS("Debris")
local hs = cloneS("HttpService")
local uis = cloneS("UserInputService")

local lp = plrs.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")

local function wLoad()
	while true do
		local ls = pgui:FindFirstChild("LoadingScreen")
		local bl = lgt:FindFirstChild("LoadingScreen")
		local act = false

		if ls and ls:IsA("ScreenGui") then
			local mf = ls:FindFirstChild("MainFrame")
			local mfAct = mf and mf:IsA("GuiObject") and mf.Active
			if ls.Enabled or mfAct then
				act = true
			end
		end

		if bl and bl:IsA("BlurEffect") and bl.Enabled then
			act = true
		end

		if not act then
			break
		end

		task.wait(0.1)
	end
end

wLoad()

local blockedModRemotes = {
	Ban = true,
	Kick = true,
	Unban = true,
	UpdateBanData = true,
	RequestPlayerData = true,
	PardonRedFlags = true,
	LockBans = true,
	Warn = true,
	Restrict = true
}

local modRemFolder = nil
local blockedRemoteSet = {}
local modHooked = false

local function registerBlockedRemote(inst)
	if inst and typeof(inst) == "Instance" and blockedModRemotes[inst.Name] then
		blockedRemoteSet[inst] = true
	end
end

local function isBlockedModRemote(inst)
	if typeof(inst) ~= "Instance" then
		return false
	end
	if blockedRemoteSet[inst] then
		return true
	end
	if blockedModRemotes[inst.Name] then
		local ok, match = pcall(function()
			if modRemFolder and inst:IsDescendantOf(modRemFolder) then
				return true
			end
			local par = inst.Parent
			return par ~= nil and par.Name == "Moderator"
		end)
		if ok and match then
			blockedRemoteSet[inst] = true
			return true
		end
	end
	return false
end

local function initModBlocker()
	if modHooked then
		return
	end
	modHooked = true

	task.spawn(function()
		local remsRoot = rep:FindFirstChild("Remotes") or rep:WaitForChild("Remotes", 5)
		if not remsRoot then
			return
		end
		local folder = remsRoot:FindFirstChild("Moderator") or remsRoot:WaitForChild("Moderator", 5)
		if not folder then
			return
		end
		modRemFolder = folder
		for _, child in ipairs(folder:GetDescendants()) do
			registerBlockedRemote(child)
		end
		folder.DescendantAdded:Connect(registerBlockedRemote)
	end)

	if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		local prevNamecall
		local okHook = pcall(function()
			prevNamecall = hookmetamethod(Game, "__namecall", function(self, ...)
				local method = getnamecallmethod()
				if method == "FireServer" or method == "InvokeServer" then
					if isBlockedModRemote(self) then
						return nil
					end
				end
				return prevNamecall(self, ...)
			end)
		end)
		if not okHook or type(prevNamecall) ~= "function" then
			modHooked = false
		end
	end

	if typeof(hookfunction) == "function" then
		local okFire, origFireServer = pcall(function()
			local sampleRemote = Instance.new("RemoteEvent")
			local fn = sampleRemote.FireServer
			sampleRemote:Destroy()
			return fn
		end)
		if okFire and type(origFireServer) == "function" then
			local prevFire
			pcall(function()
				prevFire = hookfunction(origFireServer, function(self, ...)
					if isBlockedModRemote(self) then
						return nil
					end
					return prevFire(self, ...)
				end)
			end)
		end

		local okInvoke, origInvokeServer = pcall(function()
			local sampleFunc = Instance.new("RemoteFunction")
			local fn = sampleFunc.InvokeServer
			sampleFunc:Destroy()
			return fn
		end)
		if okInvoke and type(origInvokeServer) == "function" then
			local prevInvoke
			pcall(function()
				prevInvoke = hookfunction(origInvokeServer, function(self, ...)
					if isBlockedModRemote(self) then
						return nil
					end
					return prevInvoke(self, ...)
				end)
			end)
		end
	end
end

initModBlocker()

local mods = rep:WaitForChild("Modules")
local rems = rep:WaitForChild("Remotes")

local cons = require(mods:WaitForChild("CONSTANTS"))
local elib = require(mods:WaitForChild("EnumLibrary"))
local util = require(mods:WaitForChild("Utility"))
local dlib = require(mods:WaitForChild("DuelLibrary"))

local psc = lp:WaitForChild("PlayerScripts")
local ctrls = psc:WaitForChild("Controllers")
local fctrl = require(ctrls:WaitForChild("FighterController"))
local mctrl = require(ctrls:WaitForChild("MatchmakingController"))

local useRem = rems:WaitForChild("Replication"):WaitForChild("Fighter"):WaitForChild("UseItem")

local cd = 0.00002
local bmDur = 1.4
local kBurstDur = 0.85
local kPauseDur = 0.75
local rMinDist = 11
local rMaxDist = 18
local rHeightOff = 3.5
local rSamples = 36
local rJitterInterval = 0.14
local voidPos = Vector3.new(399596939496949, 4959693949694949, 4959695949495)
local aimBindName = "RudraAimbotLock"
local aimPriority = Enum.RenderPriority.Camera.Value + 1
local aimRandInterval = 0.25
local pcToggleKey = Enum.KeyCode.RightShift
local uiUrl = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"
local cfgRoot = "Rudra Rivals Ragebot"
local cfgDir = cfgRoot .. "/Configs"
local cfgFile = cfgDir .. "/autoqueue_cfg.json"
local userCfgDir = cfgRoot .. "/Presets"

local rng = Random.new()

local st = {
	on = false,
	mode = "Humanoid",
	csync = false,
	voidspam = false,
	aimOn = false,
	aimMode = "Humanoid",
	aimPartMode = "Head",
	aimSmooth = 0,
	aimSavedCamType = nil,
	aimRandPart = nil,
	aimRandModel = nil,
	aimRandLast = 0,
	aqOn = false,
	aqSel = "1v1",
	qOnceSel = "1v1",
	aqRun = false,
	lgtOn = false,
	lgtColor = Color3.fromRGB(165, 200, 255),
	lgtTime = 14,
	lgtBrightness = 2,
	lgtExposure = 0,
	lgtFogEnd = 100000,
	lgtGlobalShadows = true,
	lgtSaved = nil,
	lgtConn = nil,
	lgtPickerGui = nil,
	lgtPickerOpen = false,
	cfgName = "",
	cfgSel = "",
	cfgDropdown = nil,
	cfgStatusLbl = nil,
	conn = nil,
	pcKeyConn = nil,
	pcGuiRoot = nil,
	pcGuiBtn = nil,
	pcGuiOpen = true,
	isMobile = false,
	uiLib = nil,
	uiWin = nil,
	stLbl = nil,
	mdLbl = nil,
	aimMdLbl = nil,
	aimPartLbl = nil,
	aqLbl = nil,
	rbTog = nil,
	csTog = nil,
	vsTog = nil,
	aimTog = nil,
	aqTog = nil,
	lgtTog = nil,
	lgtTimeSlider = nil,
	lgtBrightSlider = nil,
	lgtExpSlider = nil,
	lgtFogSlider = nil,
	lgtShadowTog = nil,
	kState = "idle",
	kPhaseStart = 0,
	kSaveCf = nil,
	kSaveVel = nil,
	kSaveRot = nil,
	rLastRoll = 0,
	rCachedPos = nil,
	rCachedTgt = nil
}

local function detectMobile()
	local okTouch, touch = pcall(function()
		return uis.TouchEnabled
	end)
	local okKb, kb = pcall(function()
		return uis.KeyboardEnabled
	end)
	if okTouch and touch and not (okKb and kb) then
		return true
	end
	local cam = workspace.CurrentCamera
	if cam then
		local vp = cam.ViewportSize
		if okTouch and touch and math.min(vp.X, vp.Y) < 600 then
			return true
		end
	end
	return false
end

local function setSt(t)
	if st.stLbl then
		pcall(function()
			st.stLbl:SetText(t)
		end)
	end
end

local function setMd()
	if st.mdLbl then
		pcall(function()
			st.mdLbl:SetText("Target Mode: " .. st.mode)
		end)
	end
	if st.on then
		setSt("Status: Active (" .. st.mode .. (st.csync and " | Csync" or "") .. (st.voidspam and " | Voidspam" or "") .. ")")
	end
end

local function setAimMd()
	if st.aimMdLbl then
		pcall(function()
			st.aimMdLbl:SetText("Aimbot Mode: " .. st.aimMode)
		end)
	end
end

local function setAimPartMd()
	if st.aimPartLbl then
		pcall(function()
			st.aimPartLbl:SetText("Lock Target: " .. st.aimPartMode)
		end)
	end
end

local function setAqSt(t)
	if st.aqLbl then
		pcall(function()
			st.aqLbl:SetText(t)
		end)
	end
end

local function setCfgSt(t)
	if st.cfgStatusLbl then
		pcall(function()
			st.cfgStatusLbl:SetText("Config Status: " .. tostring(t))
		end)
	end
end

local function syncTog(tog, val)
	if not tog then
		return
	end
	pcall(function()
		if typeof(tog.SetValue) == "function" then
			tog:SetValue(val)
		elseif typeof(tog.Set) == "function" then
			tog:Set(val)
		end
	end)
end

local function syncSlider(sld, val)
	if not sld then
		return
	end
	pcall(function()
		if typeof(sld.SetValue) == "function" then
			sld:SetValue(val)
		elseif typeof(sld.Set) == "function" then
			sld:Set(val)
		end
	end)
end

local function hasFs()
	return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
end

local function ensDir()
	if typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		if not isfolder(cfgRoot) then
			pcall(makefolder, cfgRoot)
		end
		if not isfolder(cfgDir) then
			pcall(makefolder, cfgDir)
		end
		if not isfolder(userCfgDir) then
			pcall(makefolder, userCfgDir)
		end
	end
end

local function svCfg()
	if not hasFs() then
		return
	end
	ensDir()
	local ok, enc = pcall(function()
		return hs:JSONEncode({
			on = st.on,
			mode = st.mode,
			csync = st.csync,
			voidspam = st.voidspam,
			aqSel = st.aqSel
		})
	end)
	if ok and enc then
		pcall(writefile, cfgFile, enc)
	end
end

local function delCfg()
	if hasFs() and isfile(cfgFile) and typeof(delfile) == "function" then
		pcall(delfile, cfgFile)
	end
end

local function sanitizeCfgName(name)
	local s = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	s = s:gsub("[^%w%-%_ ]", "")
	return s
end

local function listUserConfigs()
	local files = {}
	if not hasFs() or typeof(listfiles) ~= "function" then
		return files
	end
	ensDir()
	local ok, res = pcall(listfiles, userCfgDir)
	if not ok or type(res) ~= "table" then
		return files
	end
	for _, path in ipairs(res) do
		local nm = tostring(path):match("([^/\\]+)$") or tostring(path)
		if nm:sub(-5) == ".json" then
			nm = nm:sub(1, -6)
		end
		if #nm > 0 then
			table.insert(files, nm)
		end
	end
	table.sort(files)
	return files
end

local function refreshCfgDropdown(selectName)
	local list = listUserConfigs()
	if selectName and #selectName > 0 then
		st.cfgSel = selectName
	elseif #list > 0 and not table.find(list, st.cfgSel) then
		st.cfgSel = list[1]
	elseif #list == 0 then
		st.cfgSel = ""
	end
	if st.cfgDropdown then
		pcall(function()
			if typeof(st.cfgDropdown.SetValues) == "function" then
				st.cfgDropdown:SetValues(list)
			elseif typeof(st.cfgDropdown.Refresh) == "function" then
				st.cfgDropdown:Refresh(list)
			end
			if #st.cfgSel > 0 and typeof(st.cfgDropdown.SetValue) == "function" then
				st.cfgDropdown:SetValue(st.cfgSel)
			end
		end)
	end
end

local function captureLighting()
	local saved = {
		ClockTime = lgt.ClockTime,
		Brightness = lgt.Brightness,
		ExposureCompensation = lgt.ExposureCompensation,
		FogEnd = lgt.FogEnd,
		GlobalShadows = lgt.GlobalShadows,
		Ambient = lgt.Ambient,
		OutdoorAmbient = lgt.OutdoorAmbient,
		ColorShift_Top = lgt.ColorShift_Top,
		ColorShift_Bottom = lgt.ColorShift_Bottom
	}
	return saved
end

local function applyLighting()
	if not st.lgtOn then
		return
	end
	local col = st.lgtColor or Color3.fromRGB(165, 200, 255)
	pcall(function()
		lgt.ClockTime = tonumber(st.lgtTime) or 14
		lgt.Brightness = tonumber(st.lgtBrightness) or 2
		lgt.ExposureCompensation = tonumber(st.lgtExposure) or 0
		lgt.FogEnd = tonumber(st.lgtFogEnd) or 100000
		lgt.GlobalShadows = st.lgtGlobalShadows and true or false
		lgt.Ambient = col
		lgt.OutdoorAmbient = col
		lgt.ColorShift_Top = col
	end)
end

local function restoreLighting()
	local saved = st.lgtSaved
	if not saved then
		return
	end
	pcall(function()
		lgt.ClockTime = saved.ClockTime
		lgt.Brightness = saved.Brightness
		lgt.ExposureCompensation = saved.ExposureCompensation
		lgt.FogEnd = saved.FogEnd
		lgt.GlobalShadows = saved.GlobalShadows
		lgt.Ambient = saved.Ambient
		lgt.OutdoorAmbient = saved.OutdoorAmbient
		lgt.ColorShift_Top = saved.ColorShift_Top
		lgt.ColorShift_Bottom = saved.ColorShift_Bottom
	end)
	st.lgtSaved = nil
end

local function setLightingEn(v)
	st.lgtOn = v
	syncTog(st.lgtTog, v)
	if v then
		if not st.lgtSaved then
			st.lgtSaved = captureLighting()
		end
		applyLighting()
		if not st.lgtConn then
			st.lgtConn = rs.RenderStepped:Connect(function()
				if st.lgtOn then
					applyLighting()
				end
			end)
		end
	else
		if st.lgtConn then
			st.lgtConn:Disconnect()
			st.lgtConn = nil
		end
		restoreLighting()
	end
end

local function toggleRgbPicker(forceState)
	if forceState ~= nil then
		st.lgtPickerOpen = forceState and true or false
	else
		st.lgtPickerOpen = not st.lgtPickerOpen
	end

	if not st.lgtPickerOpen then
		if st.lgtPickerGui then
			st.lgtPickerGui.Enabled = false
		end
		return
	end

	if st.lgtPickerGui then
		st.lgtPickerGui.Enabled = true
		return
	end

	local parentTarget = nil
	if typeof(cg) == "Instance" then
		pcall(function()
			local g = Instance.new("ScreenGui")
			g.Name = "RudraRgbPicker"
			g.ResetOnSpawn = false
			g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			g.Parent = cg
			parentTarget = g
		end)
	end
	if not parentTarget then
		local g = Instance.new("ScreenGui")
		g.Name = "RudraRgbPicker"
		g.ResetOnSpawn = false
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.Parent = pgui
		parentTarget = g
	end
	st.lgtPickerGui = parentTarget

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 270, 0, 195)
	frame.Position = UDim2.new(0.5, -135, 0.5, -97)
	frame.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	frame.Active = true
	frame.Draggable = true
	frame.Parent = parentTarget

	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 10)
	fc.Parent = frame

	local fs = Instance.new("UIStroke")
	fs.Color = Color3.fromRGB(70, 130, 255)
	fs.Thickness = 1.2
	fs.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 30)
	title.Position = UDim2.new(0, 12, 0, 4)
	title.BackgroundTransparency = 1
	title.Text = "Lighting RGB Picker"
	title.TextColor3 = Color3.fromRGB(240, 244, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 26, 0, 26)
	closeBtn.Position = UDim2.new(1, -32, 0, 6)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 25, 32)
	closeBtn.TextColor3 = Color3.fromRGB(255, 210, 220)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.Text = "X"
	closeBtn.Parent = frame

	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 6)
	cc.Parent = closeBtn

	local preview = Instance.new("Frame")
	preview.Size = UDim2.new(1, -24, 0, 24)
	preview.Position = UDim2.new(0, 12, 0, 38)
	preview.BackgroundColor3 = st.lgtColor
	preview.Parent = frame

	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0, 6)
	pc.Parent = preview

	local rVal = math.floor(st.lgtColor.R * 255 + 0.5)
	local gVal = math.floor(st.lgtColor.G * 255 + 0.5)
	local bVal = math.floor(st.lgtColor.B * 255 + 0.5)

	local function makeChannel(labelText, yPos, initVal, accentCol, onChange)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0, 68, 0, 20)
		lbl.Position = UDim2.new(0, 12, 0, yPos)
		lbl.BackgroundTransparency = 1
		lbl.Text = labelText .. ": " .. tostring(initVal)
		lbl.TextColor3 = Color3.fromRGB(220, 226, 240)
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = frame

		local bar = Instance.new("TextButton")
		bar.Size = UDim2.new(1, -96, 0, 16)
		bar.Position = UDim2.new(0, 84, 0, yPos + 2)
		bar.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
		bar.Text = ""
		bar.AutoButtonColor = false
		bar.Parent = frame

		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 5)
		bc.Parent = bar

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(initVal / 255, 0, 1, 0)
		fill.BackgroundColor3 = accentCol
		fill.BorderSizePixel = 0
		fill.Parent = bar

		local fc2 = Instance.new("UICorner")
		fc2.CornerRadius = UDim.new(0, 5)
		fc2.Parent = fill

		local dragging = false
		local function updateFromX(x)
			local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
			local v = math.floor(rel * 255 + 0.5)
			fill.Size = UDim2.new(v / 255, 0, 1, 0)
			lbl.Text = labelText .. ": " .. tostring(v)
			onChange(v)
		end

		bar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				updateFromX(input.Position.X)
			end
		end)
		bar.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		uis.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				updateFromX(input.Position.X)
			end
		end)
	end

	local function refreshColor()
		st.lgtColor = Color3.fromRGB(rVal, gVal, bVal)
		preview.BackgroundColor3 = st.lgtColor
		if st.lgtOn then
			applyLighting()
		end
	end

	makeChannel("R", 74, rVal, Color3.fromRGB(235, 70, 85), function(v)
		rVal = v
		refreshColor()
	end)
	makeChannel("G", 108, gVal, Color3.fromRGB(70, 225, 120), function(v)
		gVal = v
		refreshColor()
	end)
	makeChannel("B", 142, bVal, Color3.fromRGB(75, 145, 255), function(v)
		bVal = v
		refreshColor()
	end)

	closeBtn.MouseButton1Click:Connect(function()
		toggleRgbPicker(false)
	end)
end

local function serializeAllSettings()
	return {
		on = st.on,
		mode = st.mode,
		csync = st.csync,
		voidspam = st.voidspam,
		aimOn = st.aimOn,
		aimMode = st.aimMode,
		aimPartMode = st.aimPartMode,
		aimSmooth = st.aimSmooth,
		aqOn = st.aqOn,
		aqSel = st.aqSel,
		qOnceSel = st.qOnceSel,
		lgtOn = st.lgtOn,
		lgtColor = {
			math.floor(st.lgtColor.R * 255 + 0.5),
			math.floor(st.lgtColor.G * 255 + 0.5),
			math.floor(st.lgtColor.B * 255 + 0.5)
		},
		lgtTime = st.lgtTime,
		lgtBrightness = st.lgtBrightness,
		lgtExposure = st.lgtExposure,
		lgtFogEnd = st.lgtFogEnd,
		lgtGlobalShadows = st.lgtGlobalShadows
	}
end

local function applySerializedSettings(dat)
	if type(dat) ~= "table" then
		return
	end
	if type(dat.mode) == "string" then
		st.mode = dat.mode
		setMd()
	end
	if type(dat.csync) == "boolean" then
		setCsEn(dat.csync)
	end
	if type(dat.voidspam) == "boolean" then
		setVsEn(dat.voidspam)
	end
	if type(dat.on) == "boolean" then
		setEn(dat.on)
	end
	if type(dat.aimMode) == "string" then
		st.aimMode = dat.aimMode
		setAimMd()
	end
	if type(dat.aimPartMode) == "string" then
		st.aimPartMode = dat.aimPartMode
		setAimPartMd()
	end
	if type(dat.aimSmooth) == "number" then
		st.aimSmooth = dat.aimSmooth
	end
	if type(dat.aimOn) == "boolean" then
		setAimEn(dat.aimOn)
	end
	if type(dat.aqSel) == "string" then
		st.aqSel = dat.aqSel
	end
	if type(dat.qOnceSel) == "string" then
		st.qOnceSel = dat.qOnceSel
	end
	if type(dat.aqOn) == "boolean" then
		setAqEn(dat.aqOn)
	end
	if type(dat.lgtColor) == "table" and #dat.lgtColor >= 3 then
		st.lgtColor = Color3.fromRGB(
			math.clamp(tonumber(dat.lgtColor[1]) or 165, 0, 255),
			math.clamp(tonumber(dat.lgtColor[2]) or 200, 0, 255),
			math.clamp(tonumber(dat.lgtColor[3]) or 255, 0, 255)
		)
	end
	if type(dat.lgtTime) == "number" then
		st.lgtTime = dat.lgtTime
		syncSlider(st.lgtTimeSlider, st.lgtTime)
	end
	if type(dat.lgtBrightness) == "number" then
		st.lgtBrightness = dat.lgtBrightness
		syncSlider(st.lgtBrightSlider, st.lgtBrightness)
	end
	if type(dat.lgtExposure) == "number" then
		st.lgtExposure = dat.lgtExposure
		syncSlider(st.lgtExpSlider, st.lgtExposure)
	end
	if type(dat.lgtFogEnd) == "number" then
		st.lgtFogEnd = dat.lgtFogEnd
		syncSlider(st.lgtFogSlider, st.lgtFogEnd)
	end
	if type(dat.lgtGlobalShadows) == "boolean" then
		st.lgtGlobalShadows = dat.lgtGlobalShadows
		syncTog(st.lgtShadowTog, st.lgtGlobalShadows)
	end
	if type(dat.lgtOn) == "boolean" then
		setLightingEn(dat.lgtOn)
	end
end

local function saveNamedConfig(name)
	if not hasFs() then
		setCfgSt("Executor file API unavailable")
		return
	end
	local clean = sanitizeCfgName(name)
	if #clean == 0 then
		setCfgSt("Enter a valid config name")
		return
	end
	ensDir()
	local path = userCfgDir .. "/" .. clean .. ".json"
	local okEnc, enc = pcall(function()
		return hs:JSONEncode(serializeAllSettings())
	end)
	if not okEnc or not enc then
		setCfgSt("Failed to encode config")
		return
	end
	local okWrite = pcall(writefile, path, enc)
	if okWrite then
		refreshCfgDropdown(clean)
		setCfgSt("Saved '" .. clean .. "'")
	else
		setCfgSt("Failed to write '" .. clean .. "'")
	end
end

local function loadNamedConfig(name)
	if not hasFs() then
		setCfgSt("Executor file API unavailable")
		return
	end
	local clean = sanitizeCfgName(name)
	if #clean == 0 then
		setCfgSt("No config selected")
		return
	end
	local path = userCfgDir .. "/" .. clean .. ".json"
	if not isfile(path) then
		setCfgSt("Config not found: " .. clean)
		return
	end
	local okRead, raw = pcall(readfile, path)
	if not okRead or type(raw) ~= "string" then
		setCfgSt("Failed to read '" .. clean .. "'")
		return
	end
	local okDec, dat = pcall(function()
		return hs:JSONDecode(raw)
	end)
	if not okDec or type(dat) ~= "table" then
		setCfgSt("Invalid JSON in '" .. clean .. "'")
		return
	end
	applySerializedSettings(dat)
	setCfgSt("Loaded '" .. clean .. "'")
end

local function deleteNamedConfig(name)
	if not hasFs() or typeof(delfile) ~= "function" then
		setCfgSt("Executor delete API unavailable")
		return
	end
	local clean = sanitizeCfgName(name)
	if #clean == 0 then
		setCfgSt("No config selected")
		return
	end
	local path = userCfgDir .. "/" .. clean .. ".json"
	if not isfile(path) then
		setCfgSt("Config not found: " .. clean)
		return
	end
	local okDel = pcall(delfile, path)
	if okDel then
		refreshCfgDropdown("")
		setCfgSt("Deleted '" .. clean .. "'")
	else
		setCfgSt("Failed to delete '" .. clean .. "'")
	end
end

local function gRoot(m)
	if not m then
		return nil
	end
	return m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
end

local function gHead(m)
	if not m then
		return nil
	end
	return m:FindFirstChild("Head") or gRoot(m)
end

local function gAimPart(m)
	if not m then
		return nil
	end
	if st.aimPartMode == "Head" then
		return gHead(m)
	elseif st.aimPartMode == "Humanoid" then
		return gRoot(m) or gHead(m)
	elseif st.aimPartMode == "Random" then
		local now = tick()
		if st.aimRandPart and st.aimRandModel == m and st.aimRandPart:IsDescendantOf(m) and (now - st.aimRandLast) < aimRandInterval then
			return st.aimRandPart
		end
		local parts = {}
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		if #parts > 0 then
			local picked = parts[rng:NextInteger(1, #parts)]
			st.aimRandPart = picked
			st.aimRandModel = m
			st.aimRandLast = now
			return picked
		end
		return gHead(m) or gRoot(m)
	end
	return gHead(m) or gRoot(m)
end

local function gHum(m)
	if not m or typeof(m) ~= "Instance" then
		return nil
	end
	if m:IsA("Humanoid") then
		return m
	end
	if m:IsA("Model") then
		return m:FindFirstChildOfClass("Humanoid")
	end
	return nil
end

local function hasFf(m)
	if not m or typeof(m) ~= "Instance" then
		return false
	end
	if m:FindFirstChildOfClass("ForceField") then
		return true
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("ForceField") then
			return true
		end
	end
	return false
end

local function hasInv(f)
	if not f then
		return false
	end
	if f:Get("Invincibility") == true or f:Get("IsInvincible") == true then
		return true
	end
	local ent = f.Entity
	if ent and typeof(ent.Get) == "function" then
		local ok1, v1 = pcall(ent.Get, ent, "Invincibility")
		if ok1 and v1 == true then
			return true
		end
		local ok2, v2 = pcall(ent.Get, ent, "IsInvincible")
		if ok2 and v2 == true then
			return true
		end
	end
	return false
end

local function isProt(f, m)
	return hasInv(f) or hasFf(m)
end

local threatKw = { "knife", "katana", "shotgun", "shorty", "chainsaw" }

local function chkThreatStr(s)
	if type(s) ~= "string" then
		return false
	end
	local l = string.lower(s)
	for _, kw in ipairs(threatKw) do
		if l:find(kw, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function chkItmThreat(itm)
	if not itm then
		return false
	end
	if typeof(itm) == "Instance" then
		if chkThreatStr(itm.Name) then
			return true
		end
		for _, v in ipairs(itm:GetDescendants()) do
			if chkThreatStr(v.Name) then
				return true
			end
		end
		return false
	end
	if type(itm) == "table" then
		if chkThreatStr(itm.Name) or chkThreatStr(itm._name) or chkThreatStr(itm.ItemName) then
			return true
		end
		local inf = itm.Info
		if type(inf) == "table" then
			if chkThreatStr(inf.Name) or chkThreatStr(inf.DisplayName) or chkThreatStr(inf.Class) or chkThreatStr(inf.Type) then
				return true
			end
		end
	end
	return false
end

local function hasThreatWpn(f, m)
	if f then
		if chkItmThreat(f.EquippedItem) then
			return true
		end
		if type(f.Items) == "table" then
			for _, itm in pairs(f.Items) do
				if chkItmThreat(itm) then
					return true
				end
			end
		end
		local p = f.Player
		if typeof(p) == "Instance" and p:IsA("Player") then
			local bp = p:FindFirstChildOfClass("Backpack")
			if bp then
				for _, t in ipairs(bp:GetChildren()) do
					if chkThreatStr(t.Name) then
						return true
					end
				end
			end
		end
	end
	if m and typeof(m) == "Instance" then
		for _, d in ipairs(m:GetDescendants()) do
			if (d:IsA("Tool") or d:IsA("BasePart") or d:IsA("Model")) and chkThreatStr(d.Name) then
				return true
			end
		end
	end
	return false
end

local function isHumOk(m, lc)
	if not m or not (typeof(m) == "Instance") or not m:IsA("Model") then
		return false
	end
	if lc and (m == lc or m:IsDescendantOf(lc) or lc:IsDescendantOf(m)) then
		return false
	end
	local h = gHum(m)
	if not h or h.Health <= 0 then
		return false
	end
	local r = gRoot(m)
	if not r or not r:IsDescendantOf(workspace) then
		return false
	end
	return true
end

local function isEnm(f, lf)
	if not f or f == lf or f.IsLocalPlayer then
		return false
	end
	local p = f.Player
	if not p or not p:IsA("Player") or p == lp then
		return false
	end
	local lt = lf and lf:Get("TeamID")
	local tt = f:Get("TeamID")
	if lt ~= nil and tt ~= nil then
		return tt ~= lt
	end
	return true
end

local function gTgt(lf)
	local lc = lp.Character
	local lr = gRoot(lc)
	if not lr then
		return nil
	end

	local lpPos = lr.Position
	local bm = nil
	local bf = nil
	local bd = math.huge
	local seen = {}

	local function addM(m, f)
		if not m or seen[m] then
			return
		end
		seen[m] = true
		if not isHumOk(m, lc) then
			return
		end
		local r = gRoot(m)
		if r then
			local d = (r.Position - lpPos).Magnitude
			if d < bd then
				bd = d
				bm = m
				bf = f
			end
		end
	end

	if st.mode == "Enemy" then
		for _, f in pairs(fctrl.Objects or {}) do
			if isEnm(f, lf) then
				local m = (f.Entity and f.Entity.Model) or (f.Player and f.Player.Character)
				addM(m, f)
			end
		end
	else
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("Humanoid") and o.Health > 0 then
				local par = o.Parent
				if par and par:IsA("Model") then
					addM(par, nil)
				end
			end
		end
		for _, f in pairs(fctrl.Objects or {}) do
			if f ~= lf and not f.IsLocalPlayer then
				local m = (f.Entity and f.Entity.Model) or (f.Player and f.Player.Character)
				addM(m, f)
			end
		end
	end

	if bm then
		return {
			Model = bm,
			Fighter = bf
		}
	end

	return nil
end

local function gAimTgt(lf, cam)
	local lc = lp.Character
	local lr = gRoot(lc)
	if not lr or not cam then
		return nil
	end

	local vp = cam.ViewportSize
	local mid = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local lpPos = lr.Position
	local bestPart = nil
	local bestScore = math.huge
	local seen = {}

	local function evalM(m, f)
		if not m or seen[m] then
			return
		end
		seen[m] = true
		if not isHumOk(m, lc) then
			return
		end
		if st.aimMode == "Enemy" and isProt(f, m) then
			return
		end

		local ap = gAimPart(m)
		local r = gRoot(m)
		if not ap or not r then
			return
		end

		local sp, onScr = cam:WorldToViewportPoint(ap.Position)
		if not onScr or sp.Z <= 0 then
			return
		end

		local scrDist = (Vector2.new(sp.X, sp.Y) - mid).Magnitude
		local worldDist = (r.Position - lpPos).Magnitude
		local score = scrDist + worldDist * 0.01

		if score < bestScore then
			bestScore = score
			bestPart = ap
		end
	end

	if st.aimMode == "Enemy" then
		for _, f in pairs(fctrl.Objects or {}) do
			if isEnm(f, lf) then
				local m = (f.Entity and f.Entity.Model) or (f.Player and f.Player.Character)
				evalM(m, f)
			end
		end
	else
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("Humanoid") and o.Health > 0 then
				local par = o.Parent
				if par and par:IsA("Model") then
					evalM(par, nil)
				end
			end
		end
		for _, f in pairs(fctrl.Objects or {}) do
			if f ~= lf and not f.IsLocalPlayer then
				local m = (f.Entity and f.Entity.Model) or (f.Player and f.Player.Character)
				evalM(m, f)
			end
		end
	end

	return bestPart
end

local function stepAimbot()
	if not st.aimOn then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end

	cam.CameraType = Enum.CameraType.Scriptable

	local lf = fctrl.LocalFighter or fctrl:GetFighter(lp)
	local ap = gAimTgt(lf, cam)
	if not ap then
		return
	end

	local curCf = cam.CFrame
	local goalCf = CFrame.lookAt(curCf.Position, ap.Position)
	local sm = math.clamp(tonumber(st.aimSmooth) or 0, 0, 100)

	if sm <= 0 then
		cam.CFrame = goalCf
	else
		local alpha = math.clamp(1 - (sm / 100), 0.01, 1)
		cam.CFrame = curCf:Lerp(goalCf, alpha)
	end
end

local function setAimEn(v)
	st.aimOn = v
	syncTog(st.aimTog, v)

	if v then
		local cam = workspace.CurrentCamera
		if cam then
			if st.aimSavedCamType == nil then
				st.aimSavedCamType = cam.CameraType
			end
			cam.CameraType = Enum.CameraType.Scriptable
		end
		pcall(function()
			rs:UnbindFromRenderStep(aimBindName)
		end)
		rs:BindToRenderStep(aimBindName, aimPriority, stepAimbot)
	else
		pcall(function()
			rs:UnbindFromRenderStep(aimBindName)
		end)
		st.aimRandPart = nil
		st.aimRandModel = nil
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = st.aimSavedCamType or Enum.CameraType.Custom
		end
		st.aimSavedCamType = nil
	end
end

local function setUiVisible(vis)
	st.pcGuiOpen = vis and true or false
	if st.pcGuiBtn then
		st.pcGuiBtn.Text = st.pcGuiOpen and "UI: ON" or "UI: OFF"
	end

	local win = st.uiWin
	local lib = st.uiLib
	local handled = false

	if win then
		for _, mName in ipairs({ "Toggle", "SetVisible", "Show", "Hide" }) do
			local fn = win[mName]
			if type(fn) == "function" then
				local ok = pcall(function()
					if mName == "Show" then
						fn(win)
					elseif mName == "Hide" then
						fn(win)
					elseif mName == "SetVisible" then
						fn(win, st.pcGuiOpen)
					elseif mName == "Toggle" then
						fn(win, st.pcGuiOpen)
					end
				end)
				if ok then
					handled = true
					break
				end
			end
		end
		if not handled then
			for _, pName in ipairs({ "Visible", "Enabled", "Open" }) do
				local okSet = pcall(function()
					win[pName] = st.pcGuiOpen
				end)
				if okSet then
					handled = true
				end
			end
		end
	end

	if lib then
		for _, instObj in ipairs({ lib.ScreenGui, lib.MainFrame, lib.Container, lib.Holder }) do
			if typeof(instObj) == "Instance" then
				pcall(function()
					if instObj:IsA("LayerCollector") then
						instObj.Enabled = st.pcGuiOpen
					elseif instObj:IsA("GuiObject") then
						instObj.Visible = st.pcGuiOpen
					end
				end)
				handled = true
			end
		end
	end

	if not handled and not st.isMobile then
		local containers = {}
		if typeof(cg) == "Instance" then
			table.insert(containers, cg)
		end
		if typeof(pgui) == "Instance" then
			table.insert(containers, pgui)
		end
		for _, root in ipairs(containers) do
			for _, child in ipairs(root:GetChildren()) do
				if child ~= st.pcGuiRoot and child ~= st.lgtPickerGui and (child:IsA("ScreenGui") or child:IsA("GuiObject")) then
					local nm = string.lower(child.Name)
					if nm:find("obsidian") or nm:find("ragebot") or nm:find("rudra") or nm:find("rivals") then
						pcall(function()
							if child:IsA("LayerCollector") then
								child.Enabled = st.pcGuiOpen
							elseif child:IsA("GuiObject") then
								child.Visible = st.pcGuiOpen
							end
						end)
					end
				end
			end
		end
	end
end

local function createPcGuiToggle()
	if st.pcGuiRoot then
		return
	end

	local parentTarget = nil
	if typeof(cg) == "Instance" then
		local ok = pcall(function()
			local testGui = Instance.new("ScreenGui")
			testGui.Name = "RudraPcGuiToggle"
			testGui.ResetOnSpawn = false
			testGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			testGui.Parent = cg
			parentTarget = testGui
		end)
		if not ok then
			parentTarget = nil
		end
	end

	if not parentTarget then
		local gui = Instance.new("ScreenGui")
		gui.Name = "RudraPcGuiToggle"
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = pgui
		parentTarget = gui
	end

	st.pcGuiRoot = parentTarget

	local btn = Instance.new("TextButton")
	btn.Name = "PcToggleButton"
	btn.Size = UDim2.new(0, 118, 0, 34)
	btn.Position = UDim2.new(0, 14, 0.5, -17)
	btn.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
	btn.TextColor3 = Color3.fromRGB(240, 244, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Text = "UI: ON"
	btn.AutoButtonColor = true
	btn.Active = true
	btn.Draggable = true
	btn.Parent = parentTarget

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(70, 130, 255)
	stroke.Thickness = 1.2
	stroke.Parent = btn

	btn.MouseButton1Click:Connect(function()
		setUiVisible(not st.pcGuiOpen)
	end)

	st.pcGuiBtn = btn

	if st.pcKeyConn then
		st.pcKeyConn:Disconnect()
		st.pcKeyConn = nil
	end

	st.pcKeyConn = uis.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.KeyCode == pcToggleKey then
			setUiVisible(not st.pcGuiOpen)
		end
	end)
end

local function isMel(eq)
	if not eq then
		return false
	end
	local inf = eq.Info
	local ic = inf and inf.Class
	local it = inf and inf.Type
	return ic == "Melee" or it == "Melee" or (typeof(eq.StartShooting) ~= "function" and typeof(eq.Swing) == "function")
end

local function gEq(lf)
	if not lf then
		return nil
	end
	local eq = lf.EquippedItem
	if not eq or eq._destroyed then
		return nil
	end
	if eq.IsEquipped == false then
		return nil
	end
	local inf = eq.Info
	local ic = inf and inf.Class
	local it = inf and inf.Type
	local mel = isMel(eq)
	local wpn = (typeof(eq.StartShooting) == "function") or (ic ~= nil and ic ~= "Melee" and ic ~= "Utility" and ic ~= "Consumable")
	if wpn or mel then
		return eq
	end
	return nil
end

local function hasAnyWpn()
	local lf = fctrl.LocalFighter or fctrl:GetFighter(lp)
	if lf and gEq(lf) then
		return true
	end
	if lf and type(lf.Items) == "table" then
		for _, itm in pairs(lf.Items) do
			if itm and not itm._destroyed and (isMel(itm) or typeof(itm.StartShooting) == "function") then
				return true
			end
		end
	end
	local bp = lp:FindFirstChildOfClass("Backpack")
	if bp and #bp:GetChildren() > 0 then
		return true
	end
	local lc = lp.Character
	if lc and lc:FindFirstChildOfClass("Tool") then
		return true
	end
	return false
end

local function isClearLine(fromPos, toPos, tgtModel, lc)
	local dir = toPos - fromPos
	local dist = dir.Magnitude
	if dist < 0.05 then
		return true
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ign = {}
	if lc then
		table.insert(ign, lc)
	end
	if tgtModel then
		table.insert(ign, tgtModel)
	end
	params.FilterDescendantsInstances = ign
	params.IgnoreWater = true

	local res = workspace:Raycast(fromPos, dir.Unit * dist, params)
	return res == nil
end

local function isValidSpot(cand, anc, aimPt, tgtModel, lc)
	local gRay = RaycastParams.new()
	gRay.FilterType = Enum.RaycastFilterType.Exclude
	local gIgn = {}
	if lc then
		table.insert(gIgn, lc)
	end
	if tgtModel then
		table.insert(gIgn, tgtModel)
	end
	gRay.FilterDescendantsInstances = gIgn
	gRay.IgnoreWater = true

	local orig = anc.Position + Vector3.new(0, 1, 0)
	local delta = cand - orig
	if delta.Magnitude > 0.05 then
		if workspace:Raycast(orig, delta, gRay) then
			return false
		end
	end

	return isClearLine(cand, aimPt, tgtModel, lc)
end

local function gRangedThreatCf(th, tr, tgtModel, lc)
	local anc = tr or th
	local aimPt = (th and th.Position) or anc.Position
	local now = tick()

	if st.rCachedPos and st.rCachedTgt == tgtModel and (now - st.rLastRoll) < rJitterInterval then
		if isValidSpot(st.rCachedPos, anc, aimPt, tgtModel, lc) then
			return st.rCachedPos, CFrame.lookAt(st.rCachedPos, aimPt)
		end
	end

	local valid = {}
	for _ = 1, rSamples do
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(rMinDist, rMaxDist)
		local hOff = rHeightOff + rng:NextNumber(-1.5, 2.8)
		local radial = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local cand = anc.Position + radial * dist + Vector3.new(0, hOff, 0)
		if isValidSpot(cand, anc, aimPt, tgtModel, lc) then
			table.insert(valid, cand)
		end
	end

	if #valid > 0 then
		local picked = valid[rng:NextInteger(1, #valid)]
		st.rCachedPos = picked
		st.rCachedTgt = tgtModel
		st.rLastRoll = now
		return picked, CFrame.lookAt(picked, aimPt)
	end

	local fbAng = rng:NextNumber(0, math.pi * 2)
	local fbDist = rng:NextNumber(rMinDist, rMaxDist)
	local fbPos = anc.Position + Vector3.new(math.cos(fbAng), 0, math.sin(fbAng)) * fbDist + Vector3.new(0, rHeightOff, 0)
	st.rCachedPos = fbPos
	st.rCachedTgt = tgtModel
	st.rLastRoll = now
	return fbPos, CFrame.lookAt(fbPos, aimPt)
end

local function gTpCf(eq, th, tr, isThreat, tgtModel, lc)
	local anc = tr or th
	if isMel(eq) then
		local bPos = anc.Position - anc.CFrame.LookVector * 3.5
		local aPt = th and th.Position or anc.Position
		return bPos, CFrame.lookAt(bPos, aPt)
	end

	if isThreat then
		return gRangedThreatCf(th, tr, tgtModel, lc)
	end

	local aPos = th.Position + Vector3.new(0, 4.5, 0)
	return aPos, CFrame.lookAt(aPos, th.Position)
end

local function hasAmmo(eq)
	if not eq then
		return false
	end
	if typeof(eq.StartShooting) ~= "function" then
		return true
	end
	local am = eq:Get("Ammo")
	local infA = eq.ClientFighter and eq.ClientFighter:Get("InfiniteAmmo") == true
	if infA or am == math.huge then
		return true
	end
	if type(am) == "number" then
		return am > 0
	end
	return true
end

local function gWpnPos(eq, fbPos)
	if eq and eq.ViewModel and typeof(eq.ViewModel.GetMuzzlePosition) == "function" then
		local ok, mp = pcall(eq.ViewModel.GetMuzzlePosition, eq.ViewModel)
		if ok and typeof(mp) == "Vector3" then
			return mp
		end
	end
	local lc = lp.Character
	local lh = lc and (lc:FindFirstChild("Head") or gRoot(lc))
	return (lh and lh.Position) or fbPos
end

local function mkSeq(a, b)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(0.5, (a + b) * 0.5),
		NumberSequenceKeypoint.new(1, b)
	})
end

local function spBm(a0, a1, c0, c1, w0, w1, baseAlpha, emiss, dur, shrink)
	local bm = Instance.new("Beam")
	bm.Attachment0 = a0
	bm.Attachment1 = a1
	bm.Color = ColorSequence.new(c0, c1)
	bm.Width0 = w0
	bm.Width1 = w1
	bm.FaceCamera = true
	bm.LightEmission = emiss
	bm.LightInfluence = 0
	bm.Texture = "rbxassetid://446111271"
	bm.TextureMode = Enum.TextureMode.Stretch
	bm.TextureSpeed = 0
	bm.Transparency = mkSeq(baseAlpha, math.clamp(baseAlpha + 0.25, 0, 1))
	bm.Parent = a0.Parent

	task.spawn(function()
		local elapsed = 0
		while elapsed < dur and bm.Parent do
			local prog = math.clamp(elapsed / dur, 0, 1)
			local fade = 1 - (1 - prog) ^ 3
			local aStart = math.clamp(baseAlpha + (1 - baseAlpha) * fade, 0, 1)
			local aEnd = math.clamp(aStart + 0.22 * (1 - prog * 0.6), 0, 1)
			bm.Transparency = mkSeq(aStart, aEnd)
			if shrink then
				local scale = math.max(0.05, 1 - (prog ^ 1.5) * 0.65)
				bm.Width0 = w0 * scale
				bm.Width1 = w1 * scale
			end
			local dt = rs.RenderStepped:Wait()
			elapsed = elapsed + dt
		end
		if bm and bm.Parent then
			bm:Destroy()
		end
	end)

	return bm
end

local function spCsBms(eq, origPos, hitPos)
	local mPos = gWpnPos(eq, origPos)
	local dist = (hitPos - mPos).Magnitude
	if dist < 0.05 then
		return
	end

	local a0Part = Instance.new("Part")
	a0Part.Anchored = true
	a0Part.CanCollide = false
	a0Part.CanTouch = false
	a0Part.CanQuery = false
	a0Part.Transparency = 1
	a0Part.Size = Vector3.new(0.05, 0.05, 0.05)
	a0Part.CFrame = CFrame.new(mPos)
	a0Part.Parent = workspace

	local a1Part = Instance.new("Part")
	a1Part.Anchored = true
	a1Part.CanCollide = false
	a1Part.CanTouch = false
	a1Part.CanQuery = false
	a1Part.Transparency = 1
	a1Part.Size = Vector3.new(0.05, 0.05, 0.05)
	a1Part.CFrame = CFrame.new(hitPos)
	a1Part.Parent = workspace

	local att0 = Instance.new("Attachment")
	att0.Parent = a0Part

	local att1 = Instance.new("Attachment")
	att1.Parent = a1Part

	spBm(att0, att1, Color3.fromRGB(6, 8, 14), Color3.fromRGB(12, 16, 28), 0.26, 0.14, 0.12, 0, bmDur, true)
	spBm(att0, att1, Color3.fromRGB(0, 155, 255), Color3.fromRGB(80, 220, 255), 0.12, 0.06, 0.04, 0.95, bmDur, true)
	spBm(att0, att1, Color3.fromRGB(175, 240, 255), Color3.fromRGB(230, 252, 255), 0.04, 0.02, 0.02, 1, bmDur * 0.75, true)

	dbs:AddItem(a0Part, bmDur + 0.1)
	dbs:AddItem(a1Part, bmDur + 0.1)
end

local function bCam(lf, tm, offCf, rawCf, ovOrig)
	local hd = gHead(tm)
	local rt = gRoot(tm)
	local aPos = hd and hd.Position or (rt and rt.Position)
	if not aPos then
		return nil
	end

	local lc = lp.Character
	local lh = lc and (lc:FindFirstChild("Head") or gRoot(lc))
	local oPos = ovOrig or (lh and lh.Position) or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position) or aPos

	local lCf = CFrame.lookAt(oPos, aPos)
	if offCf then
		lCf = lCf * offCf
	end

	local oCf = CFrame.new(oPos) * lCf.Rotation

	local wl = {}
	if lf and typeof(lf.GetRaycastWhitelist) == "function" then
		local ok, w = pcall(lf.GetRaycastWhitelist, lf, true)
		if ok and type(w) == "table" then
			wl = w
		end
	end
	if hd and not table.find(wl, hd) then
		table.insert(wl, hd)
	end
	if rt and not table.find(wl, rt) then
		table.insert(wl, rt)
	end

	local maxD = cons.MAX_RAYCAST_DISTANCE or 1000
	local ray = util:Raycast(oPos, oPos + lCf.LookVector * maxD, maxD, wl, Enum.RaycastFilterType.Include)

	local hInst = (ray and ray.Instance) or hd or rt
	local hPos = (ray and ray.Instance and ray.Position) or aPos
	local rCf = hInst.CFrame:ToObjectSpace(CFrame.new(hPos))

	local dat = {
		[utf8.char(0)] = oCf,
		[utf8.char(1)] = lCf
	}

	if hInst then
		dat[utf8.char(2)] = hInst
		dat[utf8.char(3)] = rCf
	end

	if not rawCf then
		for _, k in ipairs({ utf8.char(0), utf8.char(1), utf8.char(3) }) do
			if dat[k] then
				dat[k] = util:EncodeCFrame(dat[k])
			end
		end
	end

	return dat, ray, oPos, hPos
end

local function setFastCd(eq)
	if not eq then
		return
	end
	eq._shoot_cooldown = tick() + cd
	eq._shoot_cooldown_no_ammo = 0
	eq._reload_cooldown = 0
	eq._reload_cancel_cooldown = 0
	eq._is_revolver_quick_shooting = nil
	eq._is_input_queueing = false
	if eq.Info then
		eq.Info.ShootCooldown = cd
		eq.Info.BurstCooldown = cd
		eq.Info.QuickShotCooldown = cd
	end
end

local function wVis(eq, fn)
	if not eq then
		return fn()
	end
	local vm = eq.ViewModel
	local oMuz = vm and vm.MuzzleFlash
	local oTrac = eq._Tracers
	local oLTrac = eq._LocalTracers
	local oProj = eq._ProjectileEffect
	local oImp = eq._TryImpactMarkers
	local oRec = eq._Recoil
	local oSnd = eq.CreateSound
	local oPlayAnim = vm and vm.PlayAnimation
	local oInfoTrac = eq.Info and eq.Info.DisableTracerEffects

	if vm then
		vm.MuzzleFlash = function() end
		if oPlayAnim then
			vm.PlayAnimation = function(self, animName, ...)
				if type(animName) == "string" and (animName:find("Shoot") or animName:find("QuickShot")) then
					return
				end
				return oPlayAnim(self, animName, ...)
			end
		end
	end
	eq._Tracers = function() end
	eq._LocalTracers = function() end
	eq._ProjectileEffect = function() end
	eq._TryImpactMarkers = function() end
	eq._Recoil = function() end
	eq.CreateSound = function() end
	if eq.Info then
		eq.Info.DisableTracerEffects = true
	end

	local ok, r1, r2, r3 = pcall(fn)

	if vm then
		vm.MuzzleFlash = oMuz
		if oPlayAnim then
			vm.PlayAnimation = oPlayAnim
		end
	end
	eq._Tracers = oTrac
	eq._LocalTracers = oLTrac
	eq._ProjectileEffect = oProj
	eq._TryImpactMarkers = oImp
	eq._Recoil = oRec
	eq.CreateSound = oSnd
	if eq.Info then
		eq.Info.DisableTracerEffects = oInfoTrac
	end

	if not ok then
		error(r1)
	end
	return r1, r2, r3
end

local function fireTgt(lf, eq, tm, ovOrig, csBm)
	if not eq or not hasAmmo(eq) then
		return
	end

	eq.IsEquipped = true
	eq._destroyed = false
	setFastCd(eq)

	local origCam = lf.GetCameraData
	lf.GetCameraData = function(_, wl, offCf, rawCf)
		local d = bCam(lf, tm, offCf, rawCf, ovOrig)
		if d then
			return d
		end
		return origCam(lf, wl, offCf, rawCf)
	end

	local enc, _, oPos, hPos = bCam(lf, tm, nil, false, ovOrig)
	if not enc then
		lf.GetCameraData = origCam
		return
	end

	if csBm and oPos and hPos then
		spCsBms(eq, oPos, hPos)
	end

	wVis(eq, function()
		local hnd = false
		if typeof(eq.Input) == "function" then
			local ok, didF = pcall(function()
				return eq:Input("StartShooting", false, false)
			end)
			if ok and didF then
				hnd = true
			end
		end

		if not hnd then
			if typeof(eq.StartShooting) == "function" then
				pcall(eq.StartShooting, eq, false, false)
			end
			local oid = eq:Get("ObjectID")
			if oid then
				local act = eq:ToEnum("StartShooting") or elib:ToEnum("StartShooting")
				useRem:FireServer(oid, act, enc, true, false)
			end
		end
	end)

	lf.GetCameraData = origCam
	setFastCd(eq)
end

local function spShot(lf, eq, tm, ovOrig, csBm)
	task.spawn(function()
		pcall(function()
			fireTgt(lf, eq, tm, ovOrig, csBm)
		end)
	end)
end

local function tpVoid(lr, statusText)
	if not st.voidspam or not lr or not lr.Parent then
		return false
	end

	local goalCf = CFrame.new(voidPos)
	setSt(statusText)

	if st.csync then
		local oldCFrame = lr.CFrame
		local oldVel = lr.AssemblyLinearVelocity
		local oldRot = lr.AssemblyAngularVelocity

		lr.CFrame = goalCf

		pcall(function()
			rs:UnbindFromRenderStep("restore")
		end)

		rs:BindToRenderStep("restore", 101, function()
			if lr and lr.Parent then
				lr.CFrame = oldCFrame
				lr.AssemblyLinearVelocity = oldVel
				lr.AssemblyAngularVelocity = oldRot
			end
			rs:UnbindFromRenderStep("restore")
		end)
	else
		lr.AssemblyLinearVelocity = Vector3.zero
		lr.AssemblyAngularVelocity = Vector3.zero
		lr.CFrame = goalCf
	end

	return true
end

local function gCtx()
	if not st.on then
		return nil
	end

	local lf = fctrl.LocalFighter or fctrl:GetFighter(lp)
	if not lf then
		setSt("Status: Waiting for fighter")
		return nil
	end

	local lc = lp.Character or lp.CharacterAdded:Wait()
	local hum = lc and lc:FindFirstChildOfClass("Humanoid")
	local lr = gRoot(lc)
	if not lr or not hum or hum.Health <= 0 then
		setSt("Status: Waiting for character")
		return nil
	end

	local eq = gEq(lf)
	if not eq then
		if not tpVoid(lr, "Status: Voidspam (No Weapon)") then
			setSt("Status: Equip weapon or melee")
		end
		return nil
	end

	if not hasAmmo(eq) then
		if not tpVoid(lr, "Status: Voidspam (Reloading)") then
			setSt("Status: Reloading...")
		end
		return nil
	end

	local tgt = gTgt(lf)
	if not tgt then
		st.kState = "idle"
		st.kSaveCf = nil
		st.rCachedPos = nil
		st.rCachedTgt = nil
		if not tpVoid(lr, "Status: Voidspam (No Target)") then
			setSt("Status: Searching (" .. st.mode .. ")")
		end
		return nil
	end

	if st.mode == "Enemy" and isProt(tgt.Fighter, tgt.Model) then
		if not tpVoid(lr, "Status: Voidspam (ForceField)") then
			setSt("Status: Waiting (ForceField)")
		end
		return nil
	end

	local th = gHead(tgt.Model)
	local tr = gRoot(tgt.Model)
	if not th or not tr then
		return nil
	end

	return {
		lf = lf,
		eq = eq,
		lc = lc,
		hum = hum,
		lr = lr,
		tgt = tgt,
		th = th,
		tr = tr
	}
end

local function updThreatCycle(c, isCsync)
	local now = tick()
	if st.kState == "idle" or not st.kSaveCf then
		st.kState = "burst"
		st.kPhaseStart = now
		st.kSaveCf = c.lr.CFrame
		st.kSaveVel = c.lr.AssemblyLinearVelocity
		st.kSaveRot = c.lr.AssemblyAngularVelocity
	elseif st.kState == "burst" then
		if now - st.kPhaseStart >= kBurstDur then
			st.kState = "pause"
			st.kPhaseStart = now
			if c.lr and c.lr.Parent then
				c.lr.CFrame = st.kSaveCf
				c.lr.AssemblyLinearVelocity = st.kSaveVel or Vector3.zero
				c.lr.AssemblyAngularVelocity = st.kSaveRot or Vector3.zero
			end
			if not isCsync and workspace.CurrentCamera then
				workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			end
		end
	elseif st.kState == "pause" then
		if now - st.kPhaseStart >= kPauseDur then
			st.kState = "burst"
			st.kPhaseStart = now
			st.kSaveCf = c.lr.CFrame
			st.kSaveVel = c.lr.AssemblyLinearVelocity
			st.kSaveRot = c.lr.AssemblyAngularVelocity
		end
	end

	if st.kState == "pause" then
		if c.lr and c.lr.Parent and st.kSaveCf then
			c.lr.CFrame = st.kSaveCf
			c.lr.AssemblyLinearVelocity = st.kSaveVel or Vector3.zero
			c.lr.AssemblyAngularVelocity = st.kSaveRot or Vector3.zero
		end
		setSt("Status: Threat Pause (" .. st.mode .. (isCsync and " | Csync" or "") .. ")")
		return false
	end

	return true
end

local function stepNorm()
	local c = gCtx()
	if not c then
		return
	end

	local hasT = hasThreatWpn(c.tgt.Fighter, c.tgt.Model)
	if hasT then
		if not updThreatCycle(c, false) then
			return
		end
	else
		st.kState = "idle"
		st.kSaveCf = nil
	end

	setSt("Status: Locking (" .. st.mode .. (hasT and " | Threat" or "") .. ")")

	local tpPos, tpCf = gTpCf(c.eq, c.th, c.tr, hasT, c.tgt.Model, c.lc)

	c.lr.AssemblyLinearVelocity = Vector3.zero
	c.lr.AssemblyAngularVelocity = Vector3.zero
	c.lr.CFrame = tpCf

	if workspace.CurrentCamera then
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		workspace.CurrentCamera.CFrame = CFrame.lookAt(tpPos, c.th.Position)
	end

	fireTgt(c.lf, c.eq, c.tgt.Model, tpPos, false)
end

local function stepCs()
	local c = gCtx()
	if not c then
		return
	end

	local hasT = hasThreatWpn(c.tgt.Fighter, c.tgt.Model)
	if hasT then
		if not updThreatCycle(c, true) then
			return
		end
	else
		st.kState = "idle"
		st.kSaveCf = nil
	end

	setSt("Status: Csync (" .. st.mode .. (hasT and " | Threat" or "") .. ")")

	local currentCFrame = c.lr.CFrame
	local oldCFrame = currentCFrame
	local currentVel = c.lr.AssemblyLinearVelocity
	local currentRotVel = c.lr.AssemblyAngularVelocity

	local tpPos, nCf = gTpCf(c.eq, c.th, c.tr, hasT, c.tgt.Model, c.lc)

	c.lr.CFrame = nCf

	pcall(function()
		rs:UnbindFromRenderStep("restore")
	end)

	rs:BindToRenderStep("restore", 101, function()
		if c.lr and c.lr.Parent then
			c.lr.CFrame = oldCFrame
			c.lr.AssemblyLinearVelocity = currentVel
			c.lr.AssemblyAngularVelocity = currentRotVel
		end
		rs:UnbindFromRenderStep("restore")
	end)

	spShot(c.lf, c.eq, c.tgt.Model, tpPos, true)
end

local function stepLoop()
	if not st.on then
		return
	end
	if st.csync then
		stepCs()
	else
		stepNorm()
	end
end

local function stopLoop()
	if st.conn then
		st.conn:Disconnect()
		st.conn = nil
	end
	st.kState = "idle"
	st.kSaveCf = nil
	st.rCachedPos = nil
	st.rCachedTgt = nil
	pcall(function()
		rs:UnbindFromRenderStep("restore")
	end)
	if workspace.CurrentCamera then
		workspace.CurrentCamera.CameraType = st.aimOn and Enum.CameraType.Scriptable or Enum.CameraType.Custom
	end
end

local function setEn(v)
	st.on = v
	syncTog(st.rbTog, v)

	if v then
		setSt("Status: Active (" .. st.mode .. (st.csync and " | Csync" or "") .. (st.voidspam and " | Voidspam" or "") .. ")")
		if not st.conn then
			st.conn = rs.Heartbeat:Connect(stepLoop)
		end
	else
		stopLoop()
		setSt("Status: Idle")
	end
end

local function setCsEn(v)
	st.csync = v
	syncTog(st.csTog, v)
	if st.on then
		if not v then
			pcall(function()
				rs:UnbindFromRenderStep("restore")
			end)
		end
		setSt("Status: Active (" .. st.mode .. (st.csync and " | Csync" or "") .. (st.voidspam and " | Voidspam" or "") .. ")")
	end
end

local function setVsEn(v)
	st.voidspam = v
	syncTog(st.vsTog, v)
	if st.on then
		setSt("Status: Active (" .. st.mode .. (st.csync and " | Csync" or "") .. (st.voidspam and " | Voidspam" or "") .. ")")
	end
end

local function gQOpts()
	local opts = {}
	local seen = {}
	for _, qn in ipairs(dlib.MatchmakingQueueOrder or {}) do
		local qd = dlib.MatchmakingQueues and dlib.MatchmakingQueues[qn]
		local dn = (qd and qd.DisplayName) or qn
		local low = string.lower(tostring(dn) .. " " .. tostring(qn))
		if not low:find("free for all") and not low:find("freeforall") and not low:find("deathmatch") and not low:find("team death") then
			if not seen[dn] then
				seen[dn] = true
				table.insert(opts, dn)
			end
		end
	end
	if #opts == 0 then
		return { "1v1", "2v2", "3v3", "4v4", "5v5", "Ranked 1v1", "Ranked 2v2", "Ranked 3v3" }
	end
	return opts
end

local function resQName(sel)
	if dlib.MatchmakingQueueDisplayNameToQueueName and dlib.MatchmakingQueueDisplayNameToQueueName[sel] then
		return dlib.MatchmakingQueueDisplayNameToQueueName[sel]
	end
	if dlib.MatchmakingQueues and dlib.MatchmakingQueues[sel] then
		return sel
	end
	for qn, qd in pairs(dlib.MatchmakingQueues or {}) do
		if qd.DisplayName == sel then
			return qn
		end
	end
	return sel
end

local function doQOnce(sel)
	local chosen = (type(sel) == "string" and #sel > 0) and sel or st.qOnceSel or st.aqSel
	local qn = resQName(chosen)
	setAqSt("Queue: Joining " .. tostring(chosen) .. "...")
	task.spawn(function()
		local ok, res = pcall(function()
			return mctrl:QueueInto(qn)
		end)
		if ok then
			setAqSt("Queue: Sent (" .. tostring(chosen) .. ")")
		else
			setAqSt("Queue Error: " .. tostring(res))
		end
	end)
end

local function runAqLoop()
	if st.aqRun then
		return
	end
	st.aqRun = true
	svCfg()

	task.spawn(function()
		while st.aqOn do
			local qn = resQName(st.aqSel)
			setAqSt("AutoQueue: Joining " .. tostring(st.aqSel) .. "...")
			pcall(function()
				mctrl:QueueInto(qn)
			end)

			setAqSt("AutoQueue: Waiting for weapon...")
			while st.aqOn and not hasAnyWpn() do
				task.wait(0.25)
			end
			if not st.aqOn then
				break
			end

			setAqSt("AutoQueue: Weapon active (waiting for match end)...")
			while st.aqOn and hasAnyWpn() do
				task.wait(0.25)
			end
			if not st.aqOn then
				break
			end

			setAqSt("AutoQueue: Match ended, re-queuing...")
			task.wait(0.35)
		end

		st.aqRun = false
		if not st.aqOn then
			setAqSt("AutoQueue: Idle")
		end
	end)
end

local function setAqEn(v)
	st.aqOn = v
	syncTog(st.aqTog, v)
	if v then
		svCfg()
		runAqLoop()
	else
		delCfg()
		setAqSt("AutoQueue: Idle (Config deleted)")
	end
end

local function ldCfg()
	if not hasFs() or not isfile(cfgFile) then
		return
	end
	local ok, raw = pcall(readfile, cfgFile)
	if not ok or type(raw) ~= "string" then
		return
	end
	local okDec, dat = pcall(function()
		return hs:JSONDecode(raw)
	end)
	if not okDec or type(dat) ~= "table" then
		return
	end

	if type(dat.aqSel) == "string" then
		st.aqSel = dat.aqSel
	end
	if type(dat.mode) == "string" then
		st.mode = dat.mode
		setMd()
	end
	if type(dat.csync) == "boolean" then
		setCsEn(dat.csync)
	end
	if type(dat.voidspam) == "boolean" then
		setVsEn(dat.voidspam)
	end
	if dat.on == true then
		setEn(true)
	end

	setAqEn(true)
end

local function ldUi()
	local ok, src = pcall(function()
		return Game:HttpGet(uiUrl)
	end)
	if not ok or type(src) ~= "string" or #src == 0 then
		return nil
	end
	local fn, err = loadstring(src)
	if not fn then
		warn("Failed to load Obsidian UI:", err)
		return nil
	end
	local okRun, lib = pcall(fn)
	if not okRun then
		warn("Failed to run Obsidian UI:", lib)
		return nil
	end
	return lib
end

local function initUi()
	st.isMobile = detectMobile()

	local lib = ldUi()
	if not lib then
		warn("Obsidian UI library could not be loaded.")
		return
	end

	st.uiLib = lib

	local winArgs = {
		Title = "Rudra's Ragebot",
		Footer = "RIVALS",
		Center = true,
		AutoShow = true
	}

	if not st.isMobile then
		winArgs.ToggleKeybind = pcToggleKey
	end

	local win = lib:CreateWindow(winArgs)
	st.uiWin = win

	if not st.isMobile then
		createPcGuiToggle()
	end

	local rageTab = win:AddTab("Rage")
	local box = rageTab:AddLeftGroupbox("Ragebot")

	st.rbTog = box:AddToggle("RagebotEnabled", {
		Text = "Ragebot",
		Default = false,
		Callback = function(v)
			setEn(v)
			if st.aqOn then
				svCfg()
			end
		end
	})

	st.csTog = box:AddToggle("CsyncEnabled", {
		Text = "Csync",
		Default = false,
		Callback = function(v)
			setCsEn(v)
			if st.on then
				if not v then
					pcall(function()
						rs:UnbindFromRenderStep("restore")
					end)
				end
				setSt("Status: Active (" .. st.mode .. (st.csync and " | Csync" or "") .. (st.voidspam and " | Voidspam" or "") .. ")")
			end
			if st.aqOn then
				svCfg()
			end
		end
	})

	st.vsTog = box:AddToggle("VoidspamEnabled", {
		Text = "Voidspam",
		Default = false,
		Callback = function(v)
			setVsEn(v)
			if st.aqOn then
				svCfg()
			end
		end
	})

	box:AddButton({
		Text = "Humanoid",
		Func = function()
			st.mode = "Humanoid"
			setMd()
			if st.aqOn then
				svCfg()
			end
		end
	})

	box:AddButton({
		Text = "Enemy Only",
		Func = function()
			st.mode = "Enemy"
			setMd()
			if st.aqOn then
				svCfg()
			end
		end
	})

	st.mdLbl = box:AddLabel("Target Mode: Humanoid")
	st.stLbl = box:AddLabel("Status: Idle")

	local combatTab = win:AddTab("Combat")
	local aimBox = combatTab:AddLeftGroupbox("Aimbot")

	st.aimTog = aimBox:AddToggle("AimbotEnabled", {
		Text = "Aimbot",
		Default = false,
		Callback = function(v)
			setAimEn(v)
		end
	})

	aimBox:AddSlider("AimbotSmoothness", {
		Text = "Smoothness",
		Default = 0,
		Min = 0,
		Max = 100,
		Rounding = 0,
		Callback = function(v)
			st.aimSmooth = tonumber(v) or 0
		end
	})

	aimBox:AddButton({
		Text = "Humanoid",
		Func = function()
			st.aimMode = "Humanoid"
			setAimMd()
		end
	})

	aimBox:AddButton({
		Text = "Enemy Only",
		Func = function()
			st.aimMode = "Enemy"
			setAimMd()
		end
	})

	aimBox:AddButton({
		Text = "Head",
		Func = function()
			st.aimPartMode = "Head"
			st.aimRandPart = nil
			st.aimRandModel = nil
			setAimPartMd()
		end
	})

	aimBox:AddButton({
		Text = "Humanoid",
		Func = function()
			st.aimPartMode = "Humanoid"
			st.aimRandPart = nil
			st.aimRandModel = nil
			setAimPartMd()
		end
	})

	aimBox:AddButton({
		Text = "Random",
		Func = function()
			st.aimPartMode = "Random"
			st.aimRandPart = nil
			st.aimRandModel = nil
			setAimPartMd()
		end
	})

	st.aimMdLbl = aimBox:AddLabel("Aimbot Mode: Humanoid")
	st.aimPartLbl = aimBox:AddLabel("Lock Target: Head")

	local visualsTab = win:AddTab("Visuals")
	local lgtBox = visualsTab:AddLeftGroupbox("Lighting")

	st.lgtTog = lgtBox:AddToggle("LightingEnabled", {
		Text = "Lighting",
		Default = false,
		Callback = function(v)
			setLightingEn(v)
		end
	})

	lgtBox:AddButton({
		Text = "Toggle RGB Picker",
		Func = function()
			toggleRgbPicker()
		end
	})

	st.lgtTimeSlider = lgtBox:AddSlider("LightingTime", {
		Text = "Time of Day",
		Default = st.lgtTime,
		Min = 0,
		Max = 24,
		Rounding = 1,
		Callback = function(v)
			st.lgtTime = tonumber(v) or 14
			if st.lgtOn then
				applyLighting()
			end
		end
	})

	st.lgtBrightSlider = lgtBox:AddSlider("LightingBrightness", {
		Text = "Brightness",
		Default = st.lgtBrightness,
		Min = 0,
		Max = 10,
		Rounding = 1,
		Callback = function(v)
			st.lgtBrightness = tonumber(v) or 2
			if st.lgtOn then
				applyLighting()
			end
		end
	})

	st.lgtExpSlider = lgtBox:AddSlider("LightingExposure", {
		Text = "Exposure",
		Default = st.lgtExposure,
		Min = -4,
		Max = 4,
		Rounding = 1,
		Callback = function(v)
			st.lgtExposure = tonumber(v) or 0
			if st.lgtOn then
				applyLighting()
			end
		end
	})

	st.lgtFogSlider = lgtBox:AddSlider("LightingFogEnd", {
		Text = "Fog End",
		Default = st.lgtFogEnd,
		Min = 50,
		Max = 100000,
		Rounding = 0,
		Callback = function(v)
			st.lgtFogEnd = tonumber(v) or 100000
			if st.lgtOn then
				applyLighting()
			end
		end
	})

	st.lgtShadowTog = lgtBox:AddToggle("LightingShadows", {
		Text = "Global Shadows",
		Default = st.lgtGlobalShadows,
		Callback = function(v)
			st.lgtGlobalShadows = v and true or false
			if st.lgtOn then
				applyLighting()
			end
		end
	})

	local qTab = win:AddTab("Queue")
	local aqBox = qTab:AddLeftGroupbox("Auto Queue")
	local qOpts = gQOpts()
	if not table.find(qOpts, st.aqSel) and #qOpts > 0 then
		st.aqSel = qOpts[1]
	end
	if not table.find(qOpts, st.qOnceSel) and #qOpts > 0 then
		st.qOnceSel = qOpts[1]
	end

	aqBox:AddLabel("put in auto-exec for it to work")

	aqBox:AddDropdown("AutoQueueMode", {
		Text = "Auto Queue Mode",
		Values = qOpts,
		Default = st.aqSel,
		Callback = function(v)
			if type(v) == "string" and #v > 0 then
				st.aqSel = v
				if st.aqOn then
					svCfg()
				end
			end
		end
	})

	st.aqTog = aqBox:AddToggle("AutoQueueEnabled", {
		Text = "Auto Queue",
		Default = false,
		Callback = function(v)
			setAqEn(v)
		end
	})

	aqBox:AddDropdown("QueueOnceMode", {
		Text = "Queue Once",
		Values = qOpts,
		Default = st.qOnceSel,
		Callback = function(v)
			if type(v) == "string" and #v > 0 then
				st.qOnceSel = v
			end
		end
	})

	aqBox:AddButton({
		Text = "Queue Once",
		Func = function()
			doQOnce(st.qOnceSel)
		end
	})

	st.aqLbl = aqBox:AddLabel("AutoQueue: Idle")

	local cfgTab = win:AddTab("Configs")
	local cfgBox = cfgTab:AddLeftGroupbox("Config Manager")
	local initConfigs = listUserConfigs()
	if #initConfigs > 0 then
		st.cfgSel = initConfigs[1]
	end

	cfgBox:AddInput("ConfigNameInput", {
		Text = "Config Name",
		Default = "",
		Placeholder = "e.g. ranked_csync",
		Callback = function(v)
			st.cfgName = tostring(v or "")
		end
	})

	cfgBox:AddButton({
		Text = "Save Config",
		Func = function()
			saveNamedConfig(st.cfgName)
		end
	})

	st.cfgDropdown = cfgBox:AddDropdown("SavedConfigsDropdown", {
		Text = "Saved Configs",
		Values = initConfigs,
		Default = st.cfgSel,
		Callback = function(v)
			if type(v) == "string" then
				st.cfgSel = v
			end
		end
	})

	cfgBox:AddButton({
		Text = "Load Config",
		Func = function()
			loadNamedConfig(st.cfgSel)
		end
	})

	cfgBox:AddButton({
		Text = "Delete Config",
		Func = function()
			deleteNamedConfig(st.cfgSel)
		end
	})

	st.cfgStatusLbl = cfgBox:AddLabel("Config Status: Idle")

	ldCfg()
end

initUi()

print("Rudra's RIVALS Ragebot Loaded!")
warn("Rudra's RIVALS Ragebot Loaded!")
