-- ==========================================
-- UNIFIED HUB (IMPROVED FULL BUILD)
-- ==========================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local FireRemote = Remotes and Remotes:WaitForChild("Fire", 15)
local ReloadRemote = Remotes and Remotes:WaitForChild("Reload", 15)

local Config = {
	-- Combat (Wallbang)
	WallbangEnabled = false,
	WallbangMode = "Auto All",
	TargetScope = "All Alive",
	FocusedPlayerName = "",
	PlayersFirst = true,
	ClosestFirst = true,
	HitPart = "Head",
	HitsPerShot = 5,
	CycleDelay = 0.14,
	IgnoreForceField = false,
	TargetNPCs = true,
	IgnorePlayers = false,
	ShowFOV = true,
	FOVRadius = 125,

	-- Geno Mode ("Гено-игры")
	GenoModeEnabled = false,
	GenoTargetsRaw = "",
	GenoRespectWhitelist = true,
	GenoBatchSize = 3,
	GenoBatchDelay = 0.14,
	GenoReloadInterval = 0.65,
	GenoAutoRandomTP = false,
	GenoRandomTPInterval = 0.65,

	-- Visuals
	ESPEnabled = false,

	-- Auto Reload & Auto Spas-12
	AutoReload = true,
	ReloadSpeed = 0.04,
	AutoGetSpas12 = false,

	-- Movement, Hide & Desync
	DesyncEnabled = false,
	AutoDesyncOnSpawn = false,
	DesyncHeight = 500,
	SkyHideEnabled = false,
	AutoSkyHideOnSpawn = false,
	SkyHideHeight = 25000,

	-- World & Misc
	InstantPrompts = true,
	CustomLighting = true,
	CleanMapTraps = true,
	Whitelist = {"djdokdmdkdk"},

	-- Keybinds
	Binds = {
		ToggleUI = Enum.KeyCode.RightShift,
		ToggleWallbang = Enum.KeyCode.V,
		CycleWallbangMode = Enum.KeyCode.B,
		ToggleGenoMode = Enum.KeyCode.M,
		RandomMapTP = Enum.KeyCode.J,
		ToggleSkyHide = Enum.KeyCode.H,
		ToggleESP = Enum.KeyCode.N,
		ToggleDesync = Enum.KeyCode.X,
		DetonateC4 = Enum.KeyCode.Y,
		ForceReload = Enum.KeyCode.R,
		GetSpas12 = Enum.KeyCode.T,
		TP1 = Enum.KeyCode.One,
		TP2 = Enum.KeyCode.Two,
		TP3 = Enum.KeyCode.Three,
		TP4 = Enum.KeyCode.Four,
		TP5 = Enum.KeyCode.Five,
		TPVoid = Enum.KeyCode.Zero,
	}
}

local uiRefreshers = {}
local function refreshUI()
	for _, fn in ipairs(uiRefreshers) do
		pcall(fn)
	end
end

local function trimLower(str)
	return string.lower(string.match(tostring(str or ""), "^%s*(.-)%s*$") or "")
end

-- ==========================================
-- 1. ОСВЕЩЕНИЕ И ОЧИСТКА КАРТЫ
-- ==========================================
local savedLighting = {}
local function snapshotLighting()
	if #savedLighting > 0 then return end
	for _, child in ipairs(Lighting:GetChildren()) do
		table.insert(savedLighting, child:Clone())
	end
end
snapshotLighting()

local function restoreLighting()
	for _, child in ipairs(Lighting:GetChildren()) do
		child:Destroy()
	end
	for _, clone in ipairs(savedLighting) do
		clone:Clone().Parent = Lighting
	end
end

local function applyLighting()
	if not Config.CustomLighting then
		restoreLighting()
		return
	end
	for _, child in pairs(Lighting:GetChildren()) do
		child:Destroy()
	end

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.35
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(199, 170, 140)
	atmosphere.Decay = Color3.fromRGB(80, 60, 50)
	atmosphere.Glare = 0.1
	atmosphere.Haze = 4
	atmosphere.Parent = Lighting

	local dof = Instance.new("DepthOfFieldEffect")
	dof.FarIntensity = 0.1
	dof.FocusDistance = 0
	dof.InFocusRadius = 65
	dof.NearIntensity = 0.75
	dof.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Size = 24
	bloom.Threshold = 0.95
	bloom.Parent = Lighting

	local sunrays = Instance.new("SunRaysEffect")
	sunrays.Intensity = 0.08
	sunrays.Spread = 0.5
	sunrays.Parent = Lighting

	Lighting.Ambient = Color3.fromRGB(90, 80, 75)
	Lighting.OutdoorAmbient = Color3.fromRGB(152, 78, 66)
	Lighting.Brightness = 2.2
	Lighting.ShadowSoftness = 0.35
	Lighting.GeographicLatitude = -20
end

local function cleanMap()
	if not Config.CleanMapTraps then return end
	task.spawn(function()
		local map = workspace:FindFirstChild("Map")
		local tower = map and map:FindFirstChild("Tower")
		if not tower then return end

		local traps = tower:FindFirstChild("Traps")
		local buttons = traps and traps:FindFirstChild("buttons")
		local miscObjects = tower:FindFirstChild("MiscObjects")

		local toDestroy = {}
		if buttons then
			for _, name in ipairs({"Blowup", "BreakJoints", "Hurt100Brick", "Hurt35Brick", "Hurt15Brick"}) do
				local obj = buttons:FindFirstChild(name)
				if obj then table.insert(toDestroy, obj) end
			end
		end
		if miscObjects then
			local sawMap = miscObjects:FindFirstChild("sawtrapmap")
			if sawMap and sawMap:FindFirstChild("Saw") then table.insert(toDestroy, sawMap.Saw) end
			for _, name in ipairs({"redblobthing", "Sign"}) do
				local obj = miscObjects:FindFirstChild(name)
				if obj then table.insert(toDestroy, obj) end
			end
			local pg = miscObjects:FindFirstChild("Playground")
			local tube = pg and pg:FindFirstChild("Tube Slide")
			local holder = tube and tube:FindFirstChild("slideholderrrr")
			local entry = holder and holder:FindFirstChild("slidentry")
			if entry then
				local ti = entry:FindFirstChild("TouchInterest")
				if ti then table.insert(toDestroy, ti) end
				entry.CanCollide = false
			end
		end
		local secret = map:FindFirstChild("secret")
		if secret and secret:FindFirstChild("Truss") then table.insert(toDestroy, secret.Truss) end

		for _, inst in ipairs(toDestroy) do
			pcall(function() inst:Destroy() end)
		end

		if not workspace:FindFirstChild("HubSecretTruss") then
			local truss = Instance.new("TrussPart")
			truss.Name = "HubSecretTruss"
			truss.Size = Vector3.new(2, 30.766, 2)
			truss.Position = Vector3.new(701.2, 2379.076, 244)
			truss.Transparency = 1
			truss.Anchored = true
			truss.Parent = workspace
		end
	end)
end

applyLighting()
cleanMap()

-- ==========================================
-- 2. ESP
-- ==========================================
local function setCharacterESP(char, enabled)
	if not char then return end
	local hl = char:FindFirstChild("UnifiedHubESP")
	if enabled then
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "UnifiedHubESP"
			hl.FillColor = Color3.fromRGB(255, 65, 85)
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.FillTransparency = 0.55
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = char
		end
	elseif hl then
		hl:Destroy()
	end
end

local function updateESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			setCharacterESP(plr.Character, Config.ESPEnabled)
		end
	end
end

Players.PlayerRemoving:Connect(function(plr)
	if plr.Character then
		setCharacterESP(plr.Character, false)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.75)
		updateESP()
	end
end)

-- ==========================================
-- 3. ОРУЖИЕ, ПЕРЕЗАРЯДКА И ПОКОЛЕНИЯ
-- ==========================================
local genoGen = 0
local charGen = 0
local reloading = false
local reloadStartedAt = 0
local ammoConnections = {}
local fetchingSpas = false
local fetchSpasStartedAt = 0
local lastReloadPulseClock = 0

local function isCharReady(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return false, nil, nil end
	if hum:GetState() == Enum.HumanoidStateType.Dead then return false, hum, root end
	return true, hum, root
end

local function getAmmo(tool)
	if not tool or not tool.Parent then return nil, nil end
	local current = tool:GetAttribute("CurrentAmmo") or tool:GetAttribute("ClientAmmo") or tool:GetAttribute("Ammo") or tool:GetAttribute("Bullets")
	local max = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("MagSize") or tool:GetAttribute("MaxBullets")
	return current, max
end

local function invokeReload(tool, action)
	if not ReloadRemote or not tool or not tool.Parent then return end
	task.spawn(function()
		pcall(ReloadRemote.InvokeServer, ReloadRemote, tool, action)
	end)
end

local function doReload(tool, force)
	if not tool or not tool.Parent then return end
	if reloading and (os.clock() - reloadStartedAt) < 2.2 then return end
	local current, max = getAmmo(tool)
	if not force and current and max and current >= max then return end
	local myGen = charGen

	reloading = true
	reloadStartedAt = os.clock()
	task.spawn(function()
		pcall(function()
			if myGen ~= charGen or not tool.Parent then return end
			invokeReload(tool, "Start Reload")
			task.wait(Config.ReloadSpeed)
			local steps = (current and max and max > current) and math.max(1, max - current) or 3
			for _ = 1, steps do
				if myGen ~= charGen or not tool.Parent then break end
				if not Config.GenoModeEnabled then
					local fresh, freshMax = getAmmo(tool)
					if fresh and freshMax and fresh >= freshMax then break end
				end
				invokeReload(tool, "New Shell")
				invokeReload(tool, "Insert Shell")
				task.wait(Config.ReloadSpeed)
			end
			invokeReload(tool, "Stop Reload")
		end)
		if myGen == charGen then
			reloading = false
		end
	end)
end

local function spamReloadPulse(tool)
	local now = os.clock()
	if (now - lastReloadPulseClock) < Config.GenoReloadInterval then return end
	lastReloadPulseClock = now
	if not tool or not tool.Parent then return end
	invokeReload(tool, "Start Reload")
	invokeReload(tool, "New Shell")
	invokeReload(tool, "Insert Shell")
	invokeReload(tool, "Stop Reload")
end

local function findSpasTool()
	local char = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), "spas") then
				return item, true
			end
		end
	end
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), "spas") then
				return item, false
			end
		end
	end
	return nil, false
end

local function ensureSpasEquipped(char, hum)
	if not hum or hum.Health <= 0 then return nil end
	local tool, equipped = findSpasTool()
	if tool then
		if not equipped then
			pcall(function() hum:EquipTool(tool) end)
		end
		return tool
	end
	return nil
end

local savedBeforeSkyHide = nil
local function setSkyHide(state)
	Config.SkyHideEnabled = state
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local plat = workspace:FindFirstChild("UnifiedHubSkyPlatform")
	if Config.SkyHideEnabled then
		if root and not savedBeforeSkyHide then
			savedBeforeSkyHide = root.CFrame
		end
		if not plat then
			plat = Instance.new("Part")
			plat.Name = "UnifiedHubSkyPlatform"
			plat.Size = Vector3.new(40, 2, 40)
			plat.Anchored = true
			plat.Transparency = 0.75
			plat.Color = Color3.fromRGB(60, 130, 230)
			plat.Parent = workspace
		end
		local pos = Vector3.new(750, Config.SkyHideHeight, 250)
		plat.Position = pos - Vector3.new(0, 4, 0)
		if root then
			root.CFrame = CFrame.new(pos)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	else
		if plat then plat:Destroy() end
		if root and savedBeforeSkyHide then
			root.CFrame = savedBeforeSkyHide
		end
		savedBeforeSkyHide = nil
	end
	refreshUI()
end

local function acquireAndEquipSpas12()
	if fetchingSpas and (os.clock() - fetchSpasStartedAt) < 4 then return end
	local ready, hum, root = isCharReady(LocalPlayer.Character)
	if not ready then return end
	if ensureSpasEquipped(LocalPlayer.Character, hum) then return end

	local map = workspace:FindFirstChild("Map")
	local weaponTables = map and map:FindFirstChild("Weapon Tables")
	if not weaponTables then return end

	local spasTables = {}
	for _, obj in ipairs(weaponTables:GetChildren()) do
		if obj.Name == "Spas 12" then
			local base = obj:FindFirstChild("Base")
			local prompt = base and base:FindFirstChildOfClass("ProximityPrompt")
			if base and prompt then
				table.insert(spasTables, {base = base, prompt = prompt})
			end
		end
	end
	if #spasTables == 0 then return end

	fetchingSpas = true
	fetchSpasStartedAt = os.clock()
	local myGen = charGen
	local savedCFrame = root.CFrame

	task.spawn(function()
		pcall(function()
			for _, tbl in ipairs(spasTables) do
				local okChar, _, curRoot = isCharReady(LocalPlayer.Character)
				if not okChar or myGen ~= charGen then break end
				if tbl.prompt and tbl.prompt.Enabled then
					tbl.prompt.HoldDuration = 0
					curRoot.CFrame = tbl.base.CFrame + Vector3.new(0, 3, 0)
					task.wait(0.06)
					for _ = 1, 3 do
						if findSpasTool() then break end
						if fireproximityprompt then
							pcall(fireproximityprompt, tbl.prompt)
						else
							pcall(function()
								tbl.prompt:InputHoldBegin()
								task.wait(0.02)
								tbl.prompt:InputHoldEnd()
							end)
						end
						task.wait(0.05)
					end
					if findSpasTool() then break end
				end
			end
			local okChar, curHum, curRoot = isCharReady(LocalPlayer.Character)
			if okChar and myGen == charGen then
				if Config.SkyHideEnabled then
					setSkyHide(true)
				else
					curRoot.CFrame = savedCFrame
				end
				task.wait(0.05)
				ensureSpasEquipped(LocalPlayer.Character, curHum)
			end
		end)
		if myGen == charGen then
			fetchingSpas = false
		end
	end)
end

-- ==========================================
-- 4. DESYNC
-- ==========================================
local desyncConn = nil
local realCF, realVel = nil, nil
local DESYNC_BIND = "UnifiedHubDesync"

local function setCharTransparency(val)
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in pairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and not part:FindFirstAncestorOfClass("Tool") then
			part.Transparency = val
		end
	end
end

local function toggleDesync(state)
	Config.DesyncEnabled = state
	if desyncConn then desyncConn:Disconnect() desyncConn = nil end
	pcall(function() RunService:UnbindFromRenderStep(DESYNC_BIND) end)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if Config.DesyncEnabled then
		setCharTransparency(0.5)
		RunService:BindToRenderStep(DESYNC_BIND, Enum.RenderPriority.First.Value, function()
			local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if r and realCF then
				r.CFrame = realCF
				if realVel then r.AssemblyLinearVelocity = realVel end
			end
		end)
		desyncConn = RunService.Heartbeat:Connect(function()
			local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not r then return end
			realCF = r.CFrame
			realVel = r.AssemblyLinearVelocity
			r.CFrame = realCF * CFrame.new(0, Config.DesyncHeight, 0)
			r.AssemblyLinearVelocity = Vector3.zero
		end)
	else
		setCharTransparency(0)
		if root and realCF then
			root.CFrame = realCF
			if realVel then root.AssemblyLinearVelocity = realVel end
		end
		realCF, realVel = nil, nil
	end
	refreshUI()
end

-- ==========================================
-- 5. ЦЕЛИ И СТРЕЛЬБА
-- ==========================================
local fovCircle = Drawing and Drawing.new("Circle") or nil
if fovCircle then
	fovCircle.Visible = false
	fovCircle.Thickness = 1.5
	fovCircle.NumSides = 80
	fovCircle.Radius = Config.FOVRadius
	fovCircle.Filled = false
	fovCircle.Transparency = 1
	fovCircle.Color = Color3.fromRGB(0, 255, 140)
end

local function isWhitelisted(plr)
	if not plr then return false end
	local nameLower = string.lower(plr.Name)
	local dispLower = string.lower(plr.DisplayName or "")
	for _, entry in ipairs(Config.Whitelist) do
		local clean = trimLower(entry)
		if clean ~= "" and (nameLower == clean or dispLower == clean or string.find(nameLower, clean, 1, true)) then
			return true
		end
	end
	return false
end

local function getGenoTargetFilters()
	local filters = {}
	for part in string.gmatch(Config.GenoTargetsRaw or "", "[^,]+") do
		local clean = trimLower(part)
		if clean ~= "" then
			table.insert(filters, clean)
		end
	end
	return filters
end

local function matchesGenoPlayer(plr)
	if not plr or plr == LocalPlayer then return false end
	if Config.GenoRespectWhitelist and isWhitelisted(plr) then return false end
	local filters = getGenoTargetFilters()
	if #filters == 0 then return true end
	local nameLower = string.lower(plr.Name)
	local dispLower = string.lower(plr.DisplayName or "")
	for _, f in ipairs(filters) do
		if nameLower == f or dispLower == f or string.find(nameLower, f, 1, true) then
			return true
		end
	end
	return false
end

local function matchesFocus(plr)
	if Config.GenoModeEnabled then return matchesGenoPlayer(plr) end
	if Config.TargetScope ~= "Focused Only" then return true end
	local targetName = trimLower(Config.FocusedPlayerName)
	if targetName == "" then return true end
	local nameLower = string.lower(plr.Name)
	local dispLower = string.lower(plr.DisplayName or "")
	return nameLower == targetName or dispLower == targetName or string.find(nameLower, targetName, 1, true) ~= nil
end

local function isValidModelTarget(model)
	if not model or model == LocalPlayer.Character then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	if Config.IgnoreForceField and model:FindFirstChildOfClass("ForceField") then return nil end
	return model:FindFirstChild(Config.HitPart) or model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
end

local function collectAllTargetParts()
	local playerParts, npcParts, addedModels = {}, {}, {}
	local ignorePlayers = (not Config.GenoModeEnabled) and Config.IgnorePlayers
	if not ignorePlayers then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				addedModels[plr.Character] = true
				local allowed = Config.GenoModeEnabled and matchesGenoPlayer(plr) or ((not isWhitelisted(plr)) and matchesFocus(plr))
				if allowed then
					local part = isValidModelTarget(plr.Character)
					if part then table.insert(playerParts, part) end
				end
			end
		end
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then addedModels[plr.Character] = true end
		end
	end

	local includeNPCs = Config.TargetNPCs and (not Config.GenoModeEnabled) and (Config.TargetScope ~= "Focused Only")
	if includeNPCs and not (Config.PlayersFirst and #playerParts > 0) then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Humanoid") then
				local model = obj.Parent
				if model and model:IsA("Model") and not addedModels[model] and model ~= LocalPlayer.Character then
					if not Players:GetPlayerFromCharacter(model) then
						addedModels[model] = true
						local part = isValidModelTarget(model)
						if part then table.insert(npcParts, part) end
					end
				end
			end
		end
	end

	local result = {}
	for _, p in ipairs(playerParts) do table.insert(result, p) end
	for _, p in ipairs(npcParts) do table.insert(result, p) end
	if Config.ClosestFirst and #result > 1 then
		local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if myRoot then
			table.sort(result, function(a, b)
				return (a.Position - myRoot.Position).Magnitude < (b.Position - myRoot.Position).Magnitude
			end)
		end
	end
	return result
end

local function getTargetsForAttack()
	local cam = workspace.CurrentCamera or Camera
	local allParts = collectAllTargetParts()
	if #allParts == 0 then return {} end
	if Config.GenoModeEnabled or Config.WallbangMode == "Auto All" then return allParts end
	if Config.WallbangMode == "Cursor FOV (LMB)" then
		if not cam then return {} end
		local closest, shortest = nil, Config.FOVRadius
		local mousePos = UserInputService:GetMouseLocation()
		for _, part in ipairs(allParts) do
			local screen, onScreen = cam:WorldToViewportPoint(part.Position)
			if onScreen then
				local dist = (Vector2.new(screen.X, screen.Y) - mousePos).Magnitude
				if dist < shortest then shortest = dist closest = part end
			end
		end
		return closest and {closest} or {}
	elseif Config.WallbangMode == "Closest (LMB)" then
		local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not myRoot then return {} end
		local closest, shortest = nil, math.huge
		for _, part in ipairs(allParts) do
			local dist = (part.Position - myRoot.Position).Magnitude
			if dist < shortest then shortest = dist closest = part end
		end
		return closest and {closest} or {}
	end
	return {}
end

local function fireWallbangAt(tool, char, targetPart)
	if not FireRemote or not tool or not tool.Parent or not char or not targetPart or not targetPart.Parent then return end
	if not Config.GenoModeEnabled then
		local cur, _ = getAmmo(tool)
		if cur and cur <= 0 then
			if Config.AutoReload then doReload(tool, false) end
			return
		end
	end
	local origin = (char:FindFirstChild("Head") and char.Head.Position) or targetPart.Position
	local dir = targetPart.Position - origin
	dir = dir.Magnitude > 0 and dir.Unit or Vector3.new(0, 0, -1)
	pcall(function()
		FireRemote:FireServer(tool, "Fire", {
			velocity = 5000,
			bullet = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Bullets") and ReplicatedStorage.Models.Bullets:FindFirstChild("Default") or nil,
			origin = origin,
			direction = dir
		})
		for _ = 1, Config.HitsPerShot do
			FireRemote:FireServer(tool.Name, "Hit", {
				hit = targetPart,
				normal = Vector3.new(0, 1, 0),
				position = targetPart.Position,
				velocity = Vector3.new(0, -100, 0),
				bullet_cframe = targetPart.CFrame
			})
		end
	end)
end

-- ==========================================
-- 6. ТЕЛЕПОРТЫ И ЦИКЛ ГЕНО-ИГР
-- ==========================================
local TP_POSITIONS = {
	TP1 = Vector3.new(732, 2390, 248),
	TP2 = Vector3.new(795, 2437, 265),
	TP3 = Vector3.new(608, 1565, 233),
	TP4 = Vector3.new(811, 2390, 546),
	TP5 = Vector3.new(431, 2418, 349),
	TPVoid = Vector3.new(1000000, 1000000, 1000000),
}

local SAFE_MAP_POINTS = {
	TP_POSITIONS.TP1, TP_POSITIONS.TP2, TP_POSITIONS.TP3, TP_POSITIONS.TP4, TP_POSITIONS.TP5,
	Vector3.new(701.2, 2385, 244), Vector3.new(750, 2390, 250),
}

local function isSafeMapPosition(pos)
	return typeof(pos) == "Vector3" and pos.Magnitude <= 25000 and math.abs(pos.X) <= 10000 and math.abs(pos.Z) <= 10000 and pos.Y >= -200 and pos.Y <= 15000
end

local function pickRandomMapPosition()
	local candidates = {}
	for _, p in ipairs(SAFE_MAP_POINTS) do
		if isSafeMapPosition(p) then table.insert(candidates, p) end
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _ = 1, 10 do
			local children = map:GetChildren()
			if #children == 0 then break end
			local pick = children[math.random(1, #children)]
			local cf = nil
			if pick:IsA("BasePart") then cf = pick.CFrame
			elseif pick:IsA("Model") then
				local ok, pivot = pcall(function() return pick:GetPivot() end)
				if ok then cf = pivot end
			end
			if cf and isSafeMapPosition(cf.Position) then
				table.insert(candidates, cf.Position + Vector3.new(0, 4, 0))
				break
			end
		end
	end
	return #candidates > 0 and candidates[math.random(1, #candidates)] or TP_POSITIONS.TP1
end

local function teleportTo(pos)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root and pos then
		root.CFrame = CFrame.new(pos)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function teleportToRandomMapPoint()
	teleportTo(pickRandomMapPosition())
end

local function runGenoLoop(myGenoGen)
	task.spawn(function()
		local lastTP = 0
		local cursor = 1
		while Config.GenoModeEnabled and myGenoGen == genoGen do
			local char = LocalPlayer.Character
			local ready, hum = isCharReady(char)
			if ready then
				local tool = ensureSpasEquipped(char, hum) or char:FindFirstChildOfClass("Tool")
				if not tool and not fetchingSpas then
					acquireAndEquipSpas12()
				elseif tool and tool.Name ~= "C4" then
					local targets = collectAllTargetParts()
					local total = #targets
					if total > 0 then
						local batchSize = math.clamp(Config.GenoBatchSize, 1, total)
						for i = 0, batchSize - 1 do
							if not Config.GenoModeEnabled or myGenoGen ~= genoGen then break end
							local idx = ((cursor + i - 1) % total) + 1
							fireWallbangAt(tool, char, targets[idx])
						end
						cursor = (cursor + batchSize - 1) % total + 1
					end
					spamReloadPulse(tool)
				end
				local now = os.clock()
				if Config.GenoAutoRandomTP and not fetchingSpas and (now - lastTP) >= Config.GenoRandomTPInterval then
					lastTP = now
					teleportToRandomMapPoint()
				end
			end
			task.wait(math.max(0.08, Config.GenoBatchDelay))
		end
	end)
end

local function setGenoMode(state)
	Config.GenoModeEnabled = state
	genoGen += 1
	fetchingSpas = false
	reloading = false
	if Config.GenoModeEnabled then
		Config.WallbangEnabled = true
		Config.WallbangMode = "Auto All"
		Config.IgnorePlayers = false
		Config.AutoGetSpas12 = true
		Config.AutoReload = true
		acquireAndEquipSpas12()
		runGenoLoop(genoGen)
	end
	refreshUI()
end

local lastShotClock = 0
RunService.Heartbeat:Connect(function()
	if Config.GenoModeEnabled then return end
	if not Config.WallbangEnabled or Config.WallbangMode ~= "Auto All" then return end
	local now = os.clock()
	if (now - lastShotClock) < Config.CycleDelay then return end
	lastShotClock = now
	local char = LocalPlayer.Character
	local ready = isCharReady(char)
	local tool = char and char:FindFirstChildOfClass("Tool")
	if ready then
		if not tool and Config.AutoGetSpas12 then
			acquireAndEquipSpas12()
		elseif tool and tool.Name ~= "C4" then
			for _, part in ipairs(getTargetsForAttack()) do
				fireWallbangAt(tool, char, part)
			end
		end
	end
end)

local function watchTool(tool)
	for _, c in pairs(ammoConnections) do c:Disconnect() end
	ammoConnections = {}
	if not tool then return end
	for _, attr in ipairs({"CurrentAmmo", "ClientAmmo", "Ammo", "Bullets"}) do
		if tool:GetAttribute(attr) ~= nil then
			table.insert(ammoConnections, tool:GetAttributeChangedSignal(attr):Connect(function()
				if Config.AutoReload then
					local cur, _ = getAmmo(tool)
					if cur and cur <= 0 then doReload(tool, false) end
				end
			end))
		end
	end
end

local charConnAdded, charConnRemoved = nil, nil
local function onCharacter(character)
	charGen += 1
	fetchingSpas = false
	reloading = false
	lastShotClock = 0
	lastReloadPulseClock = 0
	savedBeforeSkyHide = nil

	if charConnAdded then charConnAdded:Disconnect() end
	if charConnRemoved then charConnRemoved:Disconnect() end

	charConnAdded = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then watchTool(child) end
	end)
	charConnRemoved = character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			for _, c in pairs(ammoConnections) do c:Disconnect() end
			ammoConnections = {}
			reloading = false
			if Config.GenoModeEnabled or Config.AutoGetSpas12 then
				task.defer(function()
					local ok, hum = isCharReady(LocalPlayer.Character)
					if ok and not fetchingSpas then ensureSpasEquipped(LocalPlayer.Character, hum) end
				end)
			end
		end
	end)

	local tool = character:FindFirstChildOfClass("Tool")
	if tool then watchTool(tool) end

	local myCharGen = charGen
	task.spawn(function()
		character:WaitForChild("HumanoidRootPart", 6)
		local hum = character:WaitForChild("Humanoid", 6)
		if myCharGen ~= charGen then return end
		if Config.AutoDesyncOnSpawn then toggleDesync(true) end
		if Config.GenoModeEnabled or Config.AutoGetSpas12 then
			if not ensureSpasEquipped(character, hum) then acquireAndEquipSpas12() end
			task.wait(0.25)
		end
		if myCharGen ~= charGen then return end
		if Config.GenoModeEnabled and Config.GenoAutoRandomTP then teleportToRandomMapPoint() end
		if Config.AutoSkyHideOnSpawn and not Config.GenoModeEnabled then setSkyHide(true) end
		if Config.GenoModeEnabled then runGenoLoop(genoGen) end
	end)
end

local hookedPlayers = {}
local function hookPlayerSpawnWatcher(plr)
	if plr == LocalPlayer or hookedPlayers[plr] then return end
	hookedPlayers[plr] = true
	plr.CharacterAdded:Connect(function(char)
		if Config.ESPEnabled then
			task.defer(function() setCharacterESP(char, true) end)
		end
		if not Config.GenoModeEnabled or not matchesGenoPlayer(plr) then return end
		local myGenoGen = genoGen
		task.spawn(function()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if not root then return end
			for _ = 1, 6 do
				if not Config.GenoModeEnabled or myGenoGen ~= genoGen then break end
				local myChar = LocalPlayer.Character
				local ready, myHum = isCharReady(myChar)
				local myTool = myChar and (ensureSpasEquipped(myChar, myHum) or myChar:FindFirstChildOfClass("Tool"))
				local targetPart = isValidModelTarget(char)
				if ready and myTool and myTool.Name ~= "C4" and targetPart then
					fireWallbangAt(myTool, myChar, targetPart)
					spamReloadPulse(myTool)
				end
				task.wait(0.14)
			end
		end)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do hookPlayerSpawnWatcher(plr) end
Players.PlayerAdded:Connect(hookPlayerSpawnWatcher)

if LocalPlayer.Character then onCharacter(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(onCharacter)

local function detonateC4()
	if not FireRemote then return end
	local char = LocalPlayer.Character
	local tool = char and (char:FindFirstChild("C4") or LocalPlayer.Backpack:FindFirstChild("C4"))
	if tool then pcall(function() FireRemote:FireServer(tool, "Detonate") end) end
end

local function applyInstantPrompts()
	if not Config.InstantPrompts then return end
	for _, v in pairs(workspace:GetDescendants()) do
		if v:IsA("ProximityPrompt") then v.HoldDuration = 0 end
	end
end
applyInstantPrompts()
workspace.DescendantAdded:Connect(function(v)
	if Config.InstantPrompts and v:IsA("ProximityPrompt") then v.HoldDuration = 0 end
end)

-- ==========================================
-- 7. GUI
-- ==========================================
local guiParent = CoreGui
local okGui = pcall(function()
	local oldGui = CoreGui:FindFirstChild("UnifiedCombatHub")
	if oldGui then oldGui:Destroy() end
end)
if not okGui then
	guiParent = LocalPlayer:WaitForChild("PlayerGui")
	local oldGui = guiParent:FindFirstChild("UnifiedCombatHub")
	if oldGui then oldGui:Destroy() end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UnifiedCombatHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = guiParent

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 560, 0, 445)
Main.Position = UDim2.new(0.5, -280, 0.5, -222)
Main.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = Color3.fromRGB(55, 65, 85)
MainStroke.Thickness = 1.5

local TopBar = Instance.new("Frame", Main)
TopBar.Size = UDim2.new(1, 0, 0, 38)
TopBar.BackgroundColor3 = Color3.fromRGB(26, 29, 38)
TopBar.BorderSizePixel = 0
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel", TopBar)
Title.Size = UDim2.new(1, -80, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "UNIFIED HUB  |  GENO MODE + SPAS-12 + WALLBANG"
Title.TextColor3 = Color3.fromRGB(235, 240, 250)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left

local CloseBtn = Instance.new("TextButton", TopBar)
CloseBtn.Size = UDim2.new(0, 28, 0, 24)
CloseBtn.Position = UDim2.new(1, -35, 0.5, -12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 55, 65)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)
CloseBtn.MouseButton1Click:Connect(function() Main.Visible = false end)

local TabBar = Instance.new("Frame", Main)
TabBar.Size = UDim2.new(0, 130, 1, -46)
TabBar.Position = UDim2.new(0, 8, 0, 42)
TabBar.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
TabBar.BorderSizePixel = 0
Instance.new("UICorner", TabBar).CornerRadius = UDim.new(0, 8)
local TabListLayout = Instance.new("UIListLayout", TabBar)
TabListLayout.Padding = UDim.new(0, 6)
TabListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
Instance.new("UIPadding", TabBar).PaddingTop = UDim.new(0, 8)

local ContentHolder = Instance.new("Frame", Main)
ContentHolder.Size = UDim2.new(1, -152, 1, -46)
ContentHolder.Position = UDim2.new(0, 144, 0, 42)
ContentHolder.BackgroundColor3 = Color3.fromRGB(25, 28, 36)
ContentHolder.BorderSizePixel = 0
Instance.new("UICorner", ContentHolder).CornerRadius = UDim.new(0, 8)

local pages, tabButtons = {}, {}
local function createTab(name)
	local btn = Instance.new("TextButton", TabBar)
	btn.Size = UDim2.new(1, -14, 0, 32)
	btn.BackgroundColor3 = Color3.fromRGB(35, 39, 50)
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(185, 195, 215)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local page = Instance.new("ScrollingFrame", ContentHolder)
	page.Size = UDim2.new(1, -12, 1, -12)
	page.Position = UDim2.new(0, 6, 0, 6)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	Instance.new("UIListLayout", page).Padding = UDim.new(0, 7)

	btn.MouseButton1Click:Connect(function()
		for _, p in pairs(pages) do p.Visible = false end
		for _, b in pairs(tabButtons) do
			b.BackgroundColor3 = Color3.fromRGB(35, 39, 50)
			b.TextColor3 = Color3.fromRGB(185, 195, 215)
		end
		page.Visible = true
		btn.BackgroundColor3 = Color3.fromRGB(50, 120, 220)
		btn.TextColor3 = Color3.new(1, 1, 1)
	end)
	table.insert(pages, page)
	table.insert(tabButtons, btn)
	return page
end

local function addToggle(page, labelText, getVal, setVal)
	local row = Instance.new("Frame", page)
	row.Size = UDim2.new(1, -6, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -75, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0, 56, 0, 22)
	btn.Position = UDim2.new(1, -64, 0.5, -11)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
	local function update()
		local v = getVal()
		btn.Text = v and "ON" or "OFF"
		btn.BackgroundColor3 = v and Color3.fromRGB(45, 175, 95) or Color3.fromRGB(70, 75, 90)
		btn.TextColor3 = Color3.new(1, 1, 1)
	end
	btn.MouseButton1Click:Connect(function() setVal(not getVal()) update() end)
	update()
	table.insert(uiRefreshers, update)
end

local function addSelector(page, labelText, options, getVal, setVal)
	local row = Instance.new("Frame", page)
	row.Size = UDim2.new(1, -6, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(0.48, 0, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0.48, -10, 0, 22)
	btn.Position = UDim2.new(0.52, 0, 0.5, -11)
	btn.BackgroundColor3 = Color3.fromRGB(50, 95, 175)
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 11
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
	local function update() btn.Text = tostring(getVal()) end
	btn.MouseButton1Click:Connect(function()
		local idx = table.find(options, getVal()) or 0
		setVal(options[(idx % #options) + 1])
		update()
	end)
	update()
	table.insert(uiRefreshers, update)
end

local function addNumberStepper(page, labelText, step, minV, maxV, getVal, setVal)
	local row = Instance.new("Frame", page)
	row.Size = UDim2.new(1, -6, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(0.55, 0, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	local minus = Instance.new("TextButton", row)
	minus.Size = UDim2.new(0, 24, 0, 22)
	minus.Position = UDim2.new(1, -110, 0.5, -11)
	minus.BackgroundColor3 = Color3.fromRGB(65, 70, 85)
	minus.Text = "-"
	minus.TextColor3 = Color3.new(1, 1, 1)
	minus.Font = Enum.Font.GothamBold
	Instance.new("UICorner", minus).CornerRadius = UDim.new(0, 5)
	local valLbl = Instance.new("TextLabel", row)
	valLbl.Size = UDim2.new(0, 50, 0, 22)
	valLbl.Position = UDim2.new(1, -83, 0.5, -11)
	valLbl.BackgroundTransparency = 1
	valLbl.TextColor3 = Color3.fromRGB(120, 210, 255)
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 12
	local plus = Instance.new("TextButton", row)
	plus.Size = UDim2.new(0, 24, 0, 22)
	plus.Position = UDim2.new(1, -30, 0.5, -11)
	plus.BackgroundColor3 = Color3.fromRGB(65, 70, 85)
	plus.Text = "+"
	plus.TextColor3 = Color3.new(1, 1, 1)
	plus.Font = Enum.Font.GothamBold
	Instance.new("UICorner", plus).CornerRadius = UDim.new(0, 5)
	local function update() valLbl.Text = tostring(getVal()) end
	minus.MouseButton1Click:Connect(function() setVal(math.max(minV, math.floor((getVal() - step) * 1000 + 0.5) / 1000)) update() end)
	plus.MouseButton1Click:Connect(function() setVal(math.min(maxV, math.floor((getVal() + step) * 1000 + 0.5) / 1000)) update() end)
	update()
	table.insert(uiRefreshers, update)
end

local function addTextInput(page, labelText, placeholderText, getVal, setVal)
	local row = Instance.new("Frame", page)
	row.Size = UDim2.new(1, -6, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(0.42, 0, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	local box = Instance.new("TextBox", row)
	box.Size = UDim2.new(0.54, -10, 0, 22)
	box.Position = UDim2.new(0.44, 0, 0.5, -11)
	box.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
	box.Text = tostring(getVal() or "")
	box.PlaceholderText = placeholderText
	box.TextColor3 = Color3.new(1, 1, 1)
	box.PlaceholderColor3 = Color3.fromRGB(145, 155, 175)
	box.Font = Enum.Font.Gotham
	box.TextSize = 11
	box.ClearTextOnFocus = false
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
	local function update() box.Text = tostring(getVal() or "") end
	box.FocusLost:Connect(function() setVal(box.Text) update() end)
	update()
	table.insert(uiRefreshers, update)
end

local function addButton(page, buttonText, callback)
	local btn = Instance.new("TextButton", page)
	btn.Size = UDim2.new(1, -6, 0, 32)
	btn.BackgroundColor3 = Color3.fromRGB(45, 85, 155)
	btn.Text = buttonText
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	btn.MouseButton1Click:Connect(callback)
end

local listeningBind = nil
local function addKeybind(page, labelText, bindKey)
	local row = Instance.new("Frame", page)
	row.Size = UDim2.new(1, -6, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -115, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0, 98, 0, 22)
	btn.Position = UDim2.new(1, -104, 0.5, -11)
	btn.BackgroundColor3 = Color3.fromRGB(55, 60, 75)
	btn.TextColor3 = Color3.fromRGB(240, 240, 250)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
	local function update()
		if listeningBind == bindKey then
			btn.Text = "[ Нажми... ]"
			btn.BackgroundColor3 = Color3.fromRGB(210, 130, 40)
		else
			local kc = Config.Binds[bindKey]
			btn.Text = kc and kc.Name or "None"
			btn.BackgroundColor3 = Color3.fromRGB(55, 60, 75)
		end
	end
	btn.MouseButton1Click:Connect(function() listeningBind = bindKey update() end)
	update()
	table.insert(uiRefreshers, update)
end

local combatTab = createTab("Combat")
local moveTab   = createTab("Move & TP")
local miscTab   = createTab("Misc & World")
local bindsTab  = createTab("Keybinds")

addToggle(combatTab, "Режим \"Гено-игры\" (Фарм всех волнами)", function() return Config.GenoModeEnabled end, function(v) setGenoMode(v) end)
addToggle(combatTab, "Не бить Whitelist в Гено-играх", function() return Config.GenoRespectWhitelist end, function(v) Config.GenoRespectWhitelist = v end)
addTextInput(combatTab, "Ник цели (или пусто = все)", "Введи ник (или ник1, ник2)...", function() return Config.GenoTargetsRaw end, function(v) Config.GenoTargetsRaw = v end)
addNumberStepper(combatTab, "Целей за волну (Batch)", 1, 1, 10, function() return Config.GenoBatchSize end, function(v) Config.GenoBatchSize = v end)
addNumberStepper(combatTab, "Пауза между волнами (сек)", 0.02, 0.08, 0.6, function() return Config.GenoBatchDelay end, function(v) Config.GenoBatchDelay = v end)
addToggle(combatTab, "Мгновенное ТП на случайную точку (не Void)", function() return Config.GenoAutoRandomTP end, function(v) Config.GenoAutoRandomTP = v end)
addButton(combatTab, "Телепорт на случайную точку карты сейчас", teleportToRandomMapPoint)
addNumberStepper(combatTab, "Частота перезарядки Гено (сек)", 0.05, 0.15, 1.5, function() return Config.GenoReloadInterval end, function(v) Config.GenoReloadInterval = v end)

addToggle(combatTab, "Wallbang / Kill Aura", function() return Config.WallbangEnabled end, function(v) Config.WallbangEnabled = v end)
addSelector(combatTab, "Режим Wallbang", {"Auto All", "Cursor FOV (LMB)", "Closest (LMB)"}, function() return Config.WallbangMode end, function(v) Config.WallbangMode = v end)
addSelector(combatTab, "Круг целей", {"All Alive", "Focused Only"}, function() return Config.TargetScope end, function(v) Config.TargetScope = v end)
addTextInput(combatTab, "Фокус-игрок (ник)", "Введи ник цели...", function() return Config.FocusedPlayerName end, function(v) Config.FocusedPlayerName = v end)
addTextInput(combatTab, "Whitelist (через запятую)", "ник1, ник2...", function() return table.concat(Config.Whitelist, ", ") end, function(v)
	local list = {}
	for part in string.gmatch(v or "", "[^,]+") do table.insert(list, part) end
	Config.Whitelist = list
end)
addToggle(combatTab, "Приоритет игроков над НПС", function() return Config.PlayersFirst end, function(v) Config.PlayersFirst = v end)
addToggle(combatTab, "Сначала ближайшие цели", function() return Config.ClosestFirst end, function(v) Config.ClosestFirst = v end)
addToggle(combatTab, "Атаковать НПС (NPC)", function() return Config.TargetNPCs end, function(v) Config.TargetNPCs = v end)
addToggle(combatTab, "Игнорировать игроков (только НПС)", function() return Config.IgnorePlayers end, function(v) Config.IgnorePlayers = v end)
addSelector(combatTab, "Часть тела (HitPart)", {"Head", "HumanoidRootPart"}, function() return Config.HitPart end, function(v) Config.HitPart = v end)
addNumberStepper(combatTab, "Пакетов за залп (Hits)", 1, 1, 25, function() return Config.HitsPerShot end, function(v) Config.HitsPerShot = v end)
addNumberStepper(combatTab, "Задержка залпа (сек)", 0.02, 0.04, 0.6, function() return Config.CycleDelay end, function(v) Config.CycleDelay = v end)
addToggle(combatTab, "Игнорировать ForceField", function() return Config.IgnoreForceField end, function(v) Config.IgnoreForceField = v end)
addToggle(combatTab, "Показывать круг FOV", function() return Config.ShowFOV end, function(v) Config.ShowFOV = v end)
addNumberStepper(combatTab, "Радиус FOV", 25, 50, 800, function() return Config.FOVRadius end, function(v) Config.FOVRadius = v end)
addToggle(combatTab, "Авто-взятие Spas 12 со стола", function() return Config.AutoGetSpas12 end, function(v) Config.AutoGetSpas12 = v if v then acquireAndEquipSpas12() end end)
addButton(combatTab, "Взять и экипировать Spas 12 сейчас", acquireAndEquipSpas12)
addToggle(combatTab, "Быстрая AutoReload", function() return Config.AutoReload end, function(v) Config.AutoReload = v end)
addNumberStepper(combatTab, "Задержка перезарядки", 0.01, 0.02, 0.2, function() return Config.ReloadSpeed end, function(v) Config.ReloadSpeed = v end)
addButton(combatTab, "Принудительно перезарядить сейчас", function()
	local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
	if tool then doReload(tool, true) end
end)

addToggle(moveTab, "Desync (Анти-хит вверху)", function() return Config.DesyncEnabled end, function(v) toggleDesync(v) end)
addToggle(moveTab, "Авто-Desync при спавне", function() return Config.AutoDesyncOnSpawn end, function(v) Config.AutoDesyncOnSpawn = v end)
addNumberStepper(moveTab, "Высота Desync", 100, 100, 2000, function() return Config.DesyncHeight end, function(v) Config.DesyncHeight = v end)
addToggle(moveTab, "Sky Hide (Платформа в небе)", function() return Config.SkyHideEnabled end, function(v) setSkyHide(v) end)
addToggle(moveTab, "Авто-Sky Hide при спавне", function() return Config.AutoSkyHideOnSpawn end, function(v) Config.AutoSkyHideOnSpawn = v end)
addNumberStepper(moveTab, "Высота Sky Hide", 2500, 2500, 60000, function() return Config.SkyHideHeight end, function(v) Config.SkyHideHeight = v if Config.SkyHideEnabled then setSkyHide(true) end end)
addButton(moveTab, "Телепорт на случайную точку (не Void)", teleportToRandomMapPoint)
addButton(moveTab, "Телепорт 1 (732, 2390, 248)", function() teleportTo(TP_POSITIONS.TP1) end)
addButton(moveTab, "Телепорт 2 (795, 2437, 265)", function() teleportTo(TP_POSITIONS.TP2) end)
addButton(moveTab, "Телепорт 3 (608, 1565, 233)", function() teleportTo(TP_POSITIONS.TP3) end)
addButton(moveTab, "Телепорт 4 (811, 2390, 546)", function() teleportTo(TP_POSITIONS.TP4) end)
addButton(moveTab, "Телепорт 5 (431, 2418, 349)", function() teleportTo(TP_POSITIONS.TP5) end)
addButton(moveTab, "Телепорт в пустоту (Void)", function() teleportTo(TP_POSITIONS.TPVoid) end)

addToggle(miscTab, "ESP Подсветка игроков", function() return Config.ESPEnabled end, function(v) Config.ESPEnabled = v updateESP() end)
addButton(miscTab, "Взорвать C4 (Detonate)", detonateC4)
addToggle(miscTab, "Мгновенные E (ProximityPrompts)", function() return Config.InstantPrompts end, function(v) Config.InstantPrompts = v if v then applyInstantPrompts() end end)
addToggle(miscTab, "Очистка ловушек карты", function() return Config.CleanMapTraps end, function(v) Config.CleanMapTraps = v if v then cleanMap() end end)
addToggle(miscTab, "Кастомное освещение", function() return Config.CustomLighting end, function(v) Config.CustomLighting = v applyLighting() end)

addKeybind(bindsTab, "Открыть / Скрыть меню", "ToggleUI")
addKeybind(bindsTab, "Вкл / Выкл Гено-игры", "ToggleGenoMode")
addKeybind(bindsTab, "Случайная точка карты (не Void)", "RandomMapTP")
addKeybind(bindsTab, "Вкл / Выкл Wallbang", "ToggleWallbang")
addKeybind(bindsTab, "Сменить режим Wallbang", "CycleWallbangMode")
addKeybind(bindsTab, "Вкл / Выкл Sky Hide", "ToggleSkyHide")
addKeybind(bindsTab, "Вкл / Выкл ESP", "ToggleESP")
addKeybind(bindsTab, "Взять Spas 12 со стола", "GetSpas12")
addKeybind(bindsTab, "Вкл / Выкл Desync", "ToggleDesync")
addKeybind(bindsTab, "Взорвать C4", "DetonateC4")
addKeybind(bindsTab, "Быстрая перезарядка", "ForceReload")
addKeybind(bindsTab, "Ctrl + Клавиша: TP 1", "TP1")
addKeybind(bindsTab, "Ctrl + Клавиша: TP 2", "TP2")
addKeybind(bindsTab, "Ctrl + Клавиша: TP 3", "TP3")
addKeybind(bindsTab, "Ctrl + Клавиша: TP 4", "TP4")
addKeybind(bindsTab, "Ctrl + Клавиша: TP 5", "TP5")
addKeybind(bindsTab, "Ctrl + Клавиша: TP Void", "TPVoid")

pages[1].Visible = true
tabButtons[1].BackgroundColor3 = Color3.fromRGB(50, 120, 220)
tabButtons[1].TextColor3 = Color3.new(1, 1, 1)

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera or Camera
	if fovCircle and cam then
		fovCircle.Visible = Config.ShowFOV and Config.WallbangEnabled and (Config.WallbangMode == "Cursor FOV (LMB)") and (not Config.GenoModeEnabled)
		fovCircle.Radius = Config.FOVRadius
		fovCircle.Position = UserInputService:GetMouseLocation()
	end
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if listeningBind and input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode ~= Enum.KeyCode.Escape then Config.Binds[listeningBind] = input.KeyCode end
		listeningBind = nil
		refreshUI()
		return
	end
	if not gpe and input.UserInputType == Enum.UserInputType.MouseButton1 then
		if Config.WallbangEnabled and Config.WallbangMode ~= "Auto All" and not Config.GenoModeEnabled then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool and tool.Name ~= "C4" then
				for _, part in ipairs(getTargetsForAttack()) do fireWallbangAt(tool, char, part) end
			end
		end
		return
	end
	if gpe or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local kc = input.KeyCode
	if kc == Config.Binds.ToggleUI then Main.Visible = not Main.Visible return end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
		if kc == Config.Binds.TP1 then teleportTo(TP_POSITIONS.TP1) return end
		if kc == Config.Binds.TP2 then teleportTo(TP_POSITIONS.TP2) return end
		if kc == Config.Binds.TP3 then teleportTo(TP_POSITIONS.TP3) return end
		if kc == Config.Binds.TP4 then teleportTo(TP_POSITIONS.TP4) return end
		if kc == Config.Binds.TP5 then teleportTo(TP_POSITIONS.TP5) return end
		if kc == Config.Binds.TPVoid then teleportTo(TP_POSITIONS.TPVoid) return end
	end
	if kc == Config.Binds.ToggleGenoMode then setGenoMode(not Config.GenoModeEnabled)
	elseif kc == Config.Binds.RandomMapTP then teleportToRandomMapPoint()
	elseif kc == Config.Binds.ToggleWallbang then Config.WallbangEnabled = not Config.WallbangEnabled refreshUI()
	elseif kc == Config.Binds.CycleWallbangMode then
		local modes = {"Auto All", "Cursor FOV (LMB)", "Closest (LMB)"}
		local idx = table.find(modes, Config.WallbangMode) or 0
		Config.WallbangMode = modes[(idx % #modes) + 1]
		refreshUI()
	elseif kc == Config.Binds.ToggleSkyHide then setSkyHide(not Config.SkyHideEnabled)
	elseif kc == Config.Binds.ToggleESP then Config.ESPEnabled = not Config.ESPEnabled updateESP() refreshUI()
	elseif kc == Config.Binds.GetSpas12 then acquireAndEquipSpas12()
	elseif kc == Config.Binds.ToggleDesync then toggleDesync(not Config.DesyncEnabled)
	elseif kc == Config.Binds.DetonateC4 then detonateC4()
	elseif kc == Config.Binds.ForceReload then
		local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
		if tool then doReload(tool, true) end
	end
end)