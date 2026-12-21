-- ============================================================
-- AUTO LOAD: paste your loadstring between the [==[ and ]==] below.
-- Example:  loadstring(game:HttpGet("https://your-link/script.lua"))()
-- It runs again every time you teleport / server hop / rejoin.
-- ============================================================
do
	local slot = [==[
loadstring(game:HttpGet("https://raw.githubusercontent.com/ianmuthui513-a11y/MM2-HUB-2/refs/heads/main/ChristmasAutofarm_v4.lua"))()
]==]
	pcall(function() getgenv().NormalAutofarmAutoLoadCode = slot end)
	AUTOLOAD_CODE_FALLBACK = slot
end

-- an older copy of this script that is still running gets deleted first (GUI, ESP, loops), then this one runs
pcall(function()
	local cleanup = getgenv().NormalAutofarmCleanup
	if cleanup then cleanup() end
end)

local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local VirtualUser        = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local cfg = {
	autoFarm   = false,
	antiAFK    = true,
	autoLoad   = true,        -- re-run the loadstring at the top after every teleport / rejoin
	farmSpeed  = 30,
	loopDelay  = 0.16,
	mode       = "Teleport",  -- "Teleport" | "Walking" | "Fast"
	coinName   = "SnowToken", -- CoinID attribute of the coin to farm (parts are named Coin_Server)
	bagMax     = 40,          -- fallback bag size if the game doesn't report one
	killAll    = false,       -- at full bag: (murderer) equip knife and stab everyone
	shootMurderer = false,    -- at full bag: (sheriff) equip gun and shoot the murderer
	killAllAny = false,       -- any game: loop through every player with the held tool
	lastTab    = "Combat",    -- tab that was open last time
	serverHop  = false,       -- hop to a new server every 25-30 minutes
	hopMinPlayers = 5,        -- minimum players in the server to hop into
	buttonShape = "Circle",   -- open button shape: "Squircle" | "Square" | "Circle"
	noclip     = false,       -- Misc: walk through walls (not saved)
	fly        = false,       -- Misc: fly (not saved)
	flySpeed   = 50,          -- Misc: fly speed in studs per second
	theme      = "Default",   -- "Default" or the asset id of the background theme
	resetOnFull = false,      -- reset the character when the bag is full (innocent only)
	autoGrabGun = false,      -- picks up the dropped gun
	fling      = false,       -- while farming: fling players who get close
	avoidMurder = false,      -- farm: skip coins near the murderer
	murderDistance = 24,      -- avoid radius in studs (coins inside are skipped, inside 2x are less attractive)
	avoidContested = true,    -- farm: skip coins another player is heading to (comes back if they miss it)
	autoVote   = false,       -- lobby: vote for 1 random map every vote
	periodicPause = true,     -- farm: stop for 2s every 20-25s so other players can collect
	silentAim  = false,      -- gun shots always aim at the murderer
	wallbang   = false,       -- gun shots go through walls and always hit the murderer
	prediction = true,        -- lead the murderer by your ping
	espMurderer = false,
	espSheriff  = false,
	espInnocent = false,
	espName     = true,
	espDistance = true,
	espHealth   = true,
	espTracers  = false,
	espChams    = true,
	espFill     = true,
	espGunDrop  = false,
	mobileShoot = false,      -- show the on-screen Shoot Murder button
	mobileBomb  = false,      -- show the on-screen Bomb Jump button
	shootSize   = 90,         -- Shoot Murder button size in pixels
	bombSize    = 90,         -- Bomb Jump button size in pixels
	lockHome      = false,    -- the open (home) button cannot be moved
	lockButtons   = false,    -- the on-screen mobile buttons cannot be moved
	mobileRage    = false,    -- show the on-screen Rage Shoot button
	mobileKillAll = false,    -- show the on-screen Kill All button
	rageSize      = 90,       -- Rage Shoot button size in pixels
	killAllSize   = 90,       -- Kill All button size in pixels
	tpLobbyOnFull = false,    -- full bag: teleport to the lobby (innocent / sheriff only)
	mobileFlingMurd    = false, -- show the on-screen Fling Murder button
	mobileFlingSheriff = false, -- show the on-screen Fling Sheriff button
	flingMurdSize      = 90,
	flingSheriffSize   = 90,
	mobileTpGame  = false,    -- show the on-screen Teleport to Game button
	mobileTpLobby = false,    -- show the on-screen Teleport to Lobby button
	tpGameSize    = 90,
	buttonPos     = {},       -- saved positions of the floating buttons
	tpLobbySize   = 90,
	projWeeks   = 0,          -- earnings calculator: weeks
	projDays    = 1,          -- earnings calculator: days
	projHours   = 0,          -- earnings calculator: hours
	rateTokens  = 0,          -- tokens earned while Auto Farm was on (all sessions)
	rateSeconds = 0,          -- seconds Auto Farm was on (all sessions)
}

-- Data save: settings persist per account in the executor workspace
local HttpService = game:GetService("HttpService")
local SAVE_FILE   = "NormalAutofarm_" .. tostring(LocalPlayer.UserId) .. ".json"
local SAVED_KEYS  = { "autoFarm", "antiAFK", "autoLoad", "farmSpeed", "mode", "resetOnFull", "autoGrabGun", "fling", "avoidMurder", "murderDistance", "avoidContested", "autoVote", "periodicPause", "killAllAny", "lastTab", "theme", "buttonShape", "serverHop", "hopMinPlayers", "killAll", "shootMurderer",
	"silentAim", "wallbang", "prediction", "espMurderer", "espSheriff", "espInnocent", "espName",
	"espDistance", "espHealth", "espTracers", "espChams", "espFill", "espGunDrop",
	"mobileShoot", "mobileBomb", "shootSize", "bombSize", "mobileRage", "mobileKillAll", "rageSize", "killAllSize", "tpLobbyOnFull", "mobileFlingMurd", "mobileFlingSheriff", "flingMurdSize", "flingSheriffSize", "mobileTpGame", "mobileTpLobby", "tpGameSize", "tpLobbySize", "buttonPos", "lockHome", "lockButtons",
	"projWeeks", "projDays", "projHours", "rateTokens", "rateSeconds" }

-- Only the newest execution may write the save file. An older copy that is still running
-- would otherwise overwrite your settings with its stale values.
cfg._run = tostring(os.clock()) .. "-" .. tostring(math.random(1, 1000000000))
pcall(function() getgenv().NormalAutofarmRun = cfg._run end)

-- false as soon as a newer copy of the script starts: every loop and hook of this copy checks it and stops
cfg.alive = function()
	local ok, current = pcall(function() return getgenv().NormalAutofarmRun end)
	return not ok or current == nil or current == cfg._run
end

local function loadSettings()
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end

	-- reads one save file, retries a few times (the executor can return an empty read right at startup)
	local function readJson(path)
		for _ = 1, 3 do
			local exists = false
			pcall(function() exists = isfile(path) end)
			if not exists then return nil end
			local ok, data = pcall(function()
				local raw = readfile(path)
				if typeof(raw) ~= "string" or raw == "" then return nil end
				return HttpService:JSONDecode(raw)
			end)
			if ok and typeof(data) == "table" then return data end
			task.wait(0.1)
		end
		return nil
	end

	-- main file first, the backup of the last good save if the main one is broken
	local data = readJson(SAVE_FILE) or readJson(SAVE_FILE .. ".bak")
	if typeof(data) ~= "table" then return end
	for _, key in ipairs(SAVED_KEYS) do
		local v = data[key]
		if v ~= nil and typeof(v) == typeof(cfg[key]) then
			cfg[key] = v
		end
	end
	-- sanity checks on loaded values (old Underground / All saves fall back to Teleport)
	if cfg.mode ~= "Teleport" and cfg.mode ~= "Walking" and cfg.mode ~= "Fast" then
		cfg.mode = "Teleport"
	end
	cfg.farmSpeed = math.clamp(cfg.farmSpeed, 5, 120)
	if cfg.buttonShape ~= "Squircle" and cfg.buttonShape ~= "Square" then cfg.buttonShape = "Circle" end
	cfg.hopMinPlayers = math.clamp(math.floor(cfg.hopMinPlayers), 5, 10)
	cfg.murderDistance = cfg.murderDistance < 10 and 24 or math.clamp(math.floor(cfg.murderDistance), 10, 60)
	cfg.shootSize = math.clamp(cfg.shootSize, 60, 200)
	cfg.bombSize = math.clamp(cfg.bombSize, 60, 200)
	cfg.flingMurdSize = math.clamp(cfg.flingMurdSize, 60, 200)
	cfg.flingSheriffSize = math.clamp(cfg.flingSheriffSize, 60, 200)
	cfg.tpGameSize = math.clamp(cfg.tpGameSize, 60, 200)
	cfg.tpLobbySize = math.clamp(cfg.tpLobbySize, 60, 200)
	cfg.projWeeks = math.clamp(math.floor(cfg.projWeeks), 0, 52)
	cfg.projDays = math.clamp(math.floor(cfg.projDays), 0, 30)
	cfg.projHours = math.clamp(math.floor(cfg.projHours), 0, 23)
	cfg.rateTokens = math.max(cfg.rateTokens, 0)
	cfg.rateSeconds = math.max(cfg.rateSeconds, 0)
end

local saveQueued = false
local function saveSettings()
	if typeof(writefile) ~= "function" or saveQueued then return end
	saveQueued = true
	-- debounce so dragging the slider doesn't spam the disk
	task.delay(0.25, function()
		saveQueued = false
		-- an older copy of the script must never overwrite the newest one's settings
		local okRun, current = pcall(function() return getgenv().NormalAutofarmRun end)
		if okRun and current ~= nil and current ~= cfg._run then return end

		local out = {}
		for _, key in ipairs(SAVED_KEYS) do out[key] = cfg[key] end
		local okJson, json = pcall(function() return HttpService:JSONEncode(out) end)
		if not okJson or typeof(json) ~= "string" then return end

		pcall(function()
			-- keep the last good save as a backup in case this write gets cut off
			if typeof(isfile) == "function" and typeof(readfile) == "function" and isfile(SAVE_FILE) then
				local prev = readfile(SAVE_FILE)
				if typeof(prev) == "string" and prev ~= "" and prev ~= json
					and pcall(function() return HttpService:JSONDecode(prev) end) then
					writefile(SAVE_FILE .. ".bak", prev)
				end
			end
			writefile(SAVE_FILE, json)
		end)
	end)
end

loadSettings()

-- saved button positions: dragging a button stores where it was dropped
cfg.loadPos = function(name, default)
	local p = typeof(cfg.buttonPos) == "table" and cfg.buttonPos[name]
	if typeof(p) == "table" and typeof(p[1]) == "number" and typeof(p[2]) == "number"
		and typeof(p[3]) == "number" and typeof(p[4]) == "number" then
		return UDim2.new(p[1], p[2], p[3], p[4])
	end
	return default
end

-- every floating button registers itself here; the Save Locations button stores all of them
cfg.posButtons = {}

cfg.saveAllPos = function()
	if typeof(cfg.buttonPos) ~= "table" then cfg.buttonPos = {} end
	for name, btn in pairs(cfg.posButtons) do
		local pos = btn.Position
		cfg.buttonPos[name] = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
	end
	saveSettings()
	if cfg.notify then
		cfg.notify("Button locations saved", Color3.fromRGB(70, 200, 110), "📍", "Locations", "saved")
	end
end

-- Auto Load: re-runs your loadstring after every teleport / server hop (queue_on_teleport)
-- and after every normal rejoin (a copy is saved into the executor's autoexec folder)
do
	local NAME = "NormalAutofarm_AutoExec.lua"
	local MM2_PLACE, MM2_UNIVERSE = 142823291, 66654135
	local LOCAL_COPY = "ChristmasAutofarm_v4.lua" -- optional: a copy of this script in the workspace, used if the link fails
	local DIRS = { "autoexec", "Autoexec", "AutoExec", "autoexecute", "Autoexecute", "AutoExecute", "../autoexec" }

	local function getCode()
		local code = AUTOLOAD_CODE_FALLBACK
		pcall(function() code = getgenv().NormalAutofarmAutoLoadCode or code end)
		return typeof(code) == "string" and code or ""
	end

	cfg.autoLoadReady = function()
		local code = getCode():gsub("^%s+", ""):gsub("%s+$", "")
		return code ~= "" and not code:find("PASTE YOUR LOADSTRING HERE", 1, true)
	end

	-- wraps the loadstring: waits for the game, retries when the link is slow, never starts twice at once
	local function buildBoot(code, mm2Only)
		local head = ""
		if mm2Only then
			head = "if game.PlaceId ~= " .. MM2_PLACE .. " and game.GameId ~= " .. MM2_UNIVERSE .. " then return end\n"
		end
		return head
			.. "local g = getgenv and getgenv() or _G\n"
			.. "if g.NormalAutofarmBoot and os.time() - g.NormalAutofarmBoot < 20 then return end\n"
			.. "g.NormalAutofarmBoot = os.time()\n"
			.. "if not game:IsLoaded() then game.Loaded:Wait() end\n"
			.. "task.wait(2)\n"
			.. "for attempt = 1, 6 do\n"
			.. "\tlocal ok, err = pcall(function()\n"
			.. code .. "\n"
			.. "\tend)\n"
			.. "\tif ok then return end\n"
			.. "\twarn('[Autofarm autoload] attempt ' .. attempt .. ' failed: ' .. tostring(err))\n"
			.. "\tif attempt >= 2 and typeof(isfile) == 'function' and isfile('" .. LOCAL_COPY .. "') then\n"
			.. "\t\tif pcall(function() loadstring(readfile('" .. LOCAL_COPY .. "'))() end) then return end\n"
			.. "\tend\n"
			.. "\ttask.wait(4)\n"
			.. "end\n"
	end

	cfg.queueAutoLoad = function()
		if not cfg.autoLoad or not cfg.autoLoadReady() then return false end
		local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
		if not q then return false end
		return (pcall(q, buildBoot(getCode(), false)))
	end

	-- saves the boot file into the executor's autoexec folder; returns (saved, path)
	cfg.syncAutoexec = function()
		if typeof(writefile) ~= "function" then return false, nil end
		local want = cfg.autoLoad and cfg.autoLoadReady()
		local boot = want and buildBoot(getCode(), true) or nil
		local savedPath = nil
		local function exists(path)
			return typeof(isfile) == "function" and (pcall(isfile, path)) and isfile(path)
		end
		local function folderExists(dir)
			return typeof(isfolder) == "function" and (pcall(isfolder, dir)) and isfolder(dir)
		end

		-- plain copy in the workspace: can be dropped into the autoexec folder by hand
		pcall(function()
			if want then
				writefile(NAME, boot)
			elseif exists(NAME) and typeof(delfile) == "function" then
				delfile(NAME)
			end
		end)

		for _, dir in ipairs(DIRS) do
			local path = dir .. "/" .. NAME
			if want then
				if not savedPath and (folderExists(dir) or dir == "autoexec") then
					pcall(writefile, path, boot)
					if exists(path) then savedPath = path end
				end
			elseif exists(path) and typeof(delfile) == "function" then
				pcall(delfile, path)
			end
		end
		return savedPath ~= nil, savedPath
	end

	-- some executors clear the queue after use, so it is queued again whenever a teleport starts
	pcall(function()
		LocalPlayer.OnTeleport:Connect(function(state)
			if cfg.alive() and state == Enum.TeleportState.Started then cfg.queueAutoLoad() end
		end)
	end)
	cfg.queueAutoLoad()
	cfg.syncAutoexec()
end

local stats = {
	coins   = 0,
	started = os.clock(),
}

-- token stats + earnings calculator (UI rows and logic are filled in further down)
local TokenCalc = {}

local C = {
	bgTop    = Color3.fromRGB(26, 84, 54),
	bgBot    = Color3.fromRGB(8, 24, 16),
	card     = Color3.fromRGB(12, 38, 26),
	glass    = Color3.fromRGB(24, 66, 46),
	glassTop = Color3.fromRGB(36, 94, 66),
	accent   = Color3.fromRGB(214, 48, 52),
	accent2  = Color3.fromRGB(255, 232, 232),
	green    = Color3.fromRGB(70, 190, 100),
	trackOff = Color3.fromRGB(50, 88, 68),
	ink      = Color3.fromRGB(252, 252, 252),
	inkSoft  = Color3.fromRGB(176, 214, 188),
}

local function corner(inst, r)
	local u = Instance.new("UICorner")
	u.CornerRadius = UDim.new(0, r or 8)
	u.Parent = inst
	return u
end

local function pad(inst, p)
	local u = Instance.new("UIPadding")
	u.PaddingLeft   = UDim.new(0, p)
	u.PaddingRight  = UDim.new(0, p)
	u.PaddingTop    = UDim.new(0, p)
	u.PaddingBottom = UDim.new(0, p)
	u.Parent = inst
	return u
end

local function gradient(inst, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 90
	g.Parent = inst
	return g
end

local function stroke(inst, col, thick, trans)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick or 1
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function addPop(btn, down)
	local sc = Instance.new("UIScale")
	sc.Parent = btn
	local target = down or 0.9
	local function to(v)
		TweenService:Create(sc, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	btn.MouseButton1Down:Connect(function() to(target) end)
	btn.MouseButton1Up:Connect(function() to(1) end)
	btn.MouseLeave:Connect(function() to(1) end)
end

local guiParent = PlayerGui
do
	local ok, hui = pcall(function() return gethui and gethui() end)
	if ok and hui then
		guiParent = hui
	else
		local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
		if ok2 and cg then guiParent = cg end
	end
end

for _, where in ipairs({ guiParent, PlayerGui, game:GetService("CoreGui") }) do
	pcall(function()
		for _, name in ipairs({ "ChristmasAutofarm", "NormalAutofarm", "HalloweenAutofarm", "SummerAutofarm", "Heatwave", "XHub" }) do
			local old = where:FindFirstChild(name)
			if old then old:Destroy() end
		end
	end)
end

local killAllAnyGame -- defined with the farming logic below
local shootMurdererNow
local mobileShootAction -- defined with the mobile buttons logic below
local mobileBombAction
local applyMobileButtons

local gui = Instance.new("ScreenGui")
gui.Name = "ChristmasAutofarm"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
if not pcall(function() gui.Parent = guiParent end) then
	gui.Parent = PlayerGui
end

-- notifications: slide-in toast in the top right corner for 3 seconds with a sound.
-- cfg.notify(text, color, icon, title, highlight): highlight is the part of text drawn in the color
do
	local holder = Instance.new("Frame")
	holder.Name = "Notifications"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -12, 0, 34)
	holder.Size = UDim2.new(0, 262, 0, 400)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 50
	holder.Parent = gui

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.Parent = holder

	local DURATION = 3
	local order = 0

	cfg.notify = function(text, color, icon, title, highlight, duration)
		if not cfg.alive() then return end
		local DURATION = duration or DURATION
		order += 1
		color = color or C.accent

		-- the layout slot, the toast itself slides inside it
		local slot = Instance.new("Frame")
		slot.Size = UDim2.new(0, 250, 0, 56)
		slot.LayoutOrder = order
		slot.BackgroundTransparency = 1
		slot.Parent = holder

		local toast = Instance.new("Frame")
		toast.Size = UDim2.new(1, 0, 1, 0)
		toast.Position = UDim2.new(1, 40, 0, 0)
		toast.BackgroundColor3 = C.card
		toast.BackgroundTransparency = 1
		toast.BorderSizePixel = 0
		toast.ClipsDescendants = true
		toast.ZIndex = 50
		toast.Parent = slot
		corner(toast, 10)
		local outline = stroke(toast, color, 1.5, 1)

		-- colored edge on the left
		local edge = Instance.new("Frame")
		edge.Size = UDim2.new(0, 4, 1, 0)
		edge.BackgroundColor3 = color
		edge.BorderSizePixel = 0
		edge.ZIndex = 52
		edge.Parent = toast

		local iconLabel = Instance.new("TextLabel")
		iconLabel.Position = UDim2.new(0, 12, 0, 0)
		iconLabel.Size = UDim2.new(0, 30, 1, 0)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Text = icon or "🔔"
		iconLabel.TextSize = 22
		iconLabel.TextTransparency = 1
		iconLabel.Font = Enum.Font.GothamBold
		iconLabel.ZIndex = 52
		iconLabel.Parent = toast

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Position = UDim2.new(0, 48, 0, 8)
		titleLabel.Size = UDim2.new(1, -56, 0, 12)
		titleLabel.BackgroundTransparency = 1
		titleLabel.Text = string.upper(title or "Notice")
		titleLabel.TextColor3 = color
		titleLabel.TextTransparency = 1
		titleLabel.TextSize = 10
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		titleLabel.ZIndex = 52
		titleLabel.Parent = toast

		local body = text
		if highlight then
			local from, to = string.find(text, highlight, 1, true)
			if from then
				body = string.sub(text, 1, from - 1)
					.. '<font color="#' .. color:ToHex() .. '">' .. string.sub(text, from, to) .. "</font>"
					.. string.sub(text, to + 1)
			end
		end
		local message = Instance.new("TextLabel")
		message.Position = UDim2.new(0, 48, 0, 22)
		message.Size = UDim2.new(1, -56, 0, 20)
		message.BackgroundTransparency = 1
		message.RichText = true
		message.Text = body
		message.TextColor3 = C.ink
		message.TextTransparency = 1
		message.TextSize = 14
		message.Font = Enum.Font.GothamBold
		message.TextXAlignment = Enum.TextXAlignment.Left
		message.TextTruncate = Enum.TextTruncate.AtEnd
		if #text > 24 then
			message.TextScaled = true
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 14
			limit.MinTextSize = 8
			limit.Parent = message
		end
		message.ZIndex = 52
		message.Parent = toast

		-- progress bar that rolls out over the 3 seconds, then the toast leaves
		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(0, 1)
		track.Position = UDim2.new(0, 0, 1, 0)
		track.Size = UDim2.new(1, 0, 0, 3)
		track.BackgroundColor3 = color
		track.BackgroundTransparency = 0.6
		track.BorderSizePixel = 0
		track.ZIndex = 52
		track.Parent = toast
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(1, 0, 1, 0)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.ZIndex = 53
		bar.Parent = track

		local inInfo = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local fadeInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad)
		TweenService:Create(toast, inInfo, { Position = UDim2.new(0, 0, 0, 0) }):Play()
		TweenService:Create(toast, fadeInfo, { BackgroundTransparency = 0.04 }):Play()
		TweenService:Create(outline, fadeInfo, { Transparency = 0.35 }):Play()
		for _, l in ipairs({ iconLabel, titleLabel, message }) do
			TweenService:Create(l, fadeInfo, { TextTransparency = 0 }):Play()
		end
		TweenService:Create(bar, TweenInfo.new(DURATION, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 1, 0) }):Play()

		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://71450094482101"
		sound.Volume = 1
		sound.Parent = gui
		sound:Play()
		task.delay(6, function() sound:Destroy() end)

		task.delay(DURATION, function()
			local outInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(toast, outInfo, { Position = UDim2.new(1, 40, 0, 0) }):Play()
			TweenService:Create(toast, outInfo, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(outline, outInfo, { Transparency = 1 }):Play()
			for _, l in ipairs({ iconLabel, titleLabel, message }) do
				TweenService:Create(l, outInfo, { TextTransparency = 1 }):Play()
			end
			task.wait(0.3)
			slot:Destroy()
		end)
	end

	-- "Shot fired at <name>": one notification at a time, the next one only after this one has ended
	local SHOT_NOTE_TIME = 2
	cfg.shotFired = function(name)
		if not name or os.clock() - (cfg._lastShotNote or -10) < SHOT_NOTE_TIME + 0.4 then return end
		cfg._lastShotNote = os.clock()
		cfg.notify("Shot fired at " .. name, Color3.fromRGB(255, 150, 60), "🎯", "Shot fired", name, SHOT_NOTE_TIME)
	end

	-- red "Everyone Killed!" after a kill all run
	cfg.everyoneKilled = function()
		if os.clock() - (cfg._lastKillNote or -10) < 4 then return end
		cfg._lastKillNote = os.clock()
		cfg.notify("Everyone Killed!", Color3.fromRGB(255, 70, 70), "☠", "Kill all", "Everyone Killed!")
	end

	-- role colors match the ESP: red murderer, blue sheriff, green innocent
	cfg.roleColors = {
		Murderer = Color3.fromRGB(255, 70, 70),
		Sheriff  = Color3.fromRGB(70, 140, 255),
		Innocent = Color3.fromRGB(80, 220, 120),
		Hero     = Color3.fromRGB(255, 205, 70),
	}
end

local WIN_W, WIN_H = 440, 316
local HEADER_H, SIDE_W = 46, 108

local win = Instance.new("Frame")
win.Name = "Window"
win.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2)
win.Size = UDim2.new(0, WIN_W, 0, WIN_H)
win.BackgroundColor3 = C.card
win.BorderSizePixel = 0
win.ZIndex = 2
win.Active = true
win.ClipsDescendants = true
win.Parent = gui
corner(win, 14)
gradient(win, C.bgTop, C.bgBot, 90)
stroke(win, Color3.fromRGB(245, 245, 245), 1.5, 0.4)

local shadow = Instance.new("ImageLabel")
shadow.Name = "Shadow"
shadow.BackgroundTransparency = 1
shadow.Image = "rbxassetid://6014261993"
shadow.ImageColor3 = Color3.fromRGB(200, 40, 50)
shadow.ImageTransparency = 0.5
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(49, 49, 450, 450)
shadow.ZIndex = 1
shadow.Parent = gui
local function syncShadow()
	local p, s = win.Position, win.Size
	shadow.Position = UDim2.new(p.X.Scale, p.X.Offset - 22, p.Y.Scale, p.Y.Offset - 18)
	shadow.Size = UDim2.new(s.X.Scale, s.X.Offset + 44, s.Y.Scale, s.Y.Offset + 46)
end
win:GetPropertyChangedSignal("Position"):Connect(syncShadow)
win:GetPropertyChangedSignal("Size"):Connect(syncShadow)
syncShadow()

-- theme background (sits behind everything in the window); kept in a do block to save top-level locals
do
	local themeBg = Instance.new("ImageLabel")
	themeBg.Name = "ThemeBackground"
	themeBg.Size = UDim2.new(1, 0, 1, 0)
	themeBg.BackgroundTransparency = 1
	themeBg.ScaleType = Enum.ScaleType.Crop
	themeBg.ZIndex = 0
	themeBg.Visible = false
	themeBg.Parent = win
	corner(themeBg, 14)

	local themeShade = Instance.new("Frame")
	themeShade.Name = "ThemeShade"
	themeShade.Size = UDim2.new(1, 0, 1, 0)
	themeShade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	themeShade.BackgroundTransparency = 0.6
	themeShade.BorderSizePixel = 0
	themeShade.ZIndex = 0
	themeShade.Visible = false
	themeShade.Parent = win
	corner(themeShade, 14)

	local themeToken = 0
	cfg.applyTheme = function(id)
		themeToken = themeToken + 1
		local token = themeToken
		if not id or id == "Default" then
			themeBg.Visible = false
			themeShade.Visible = false
			themeBg.Image = ""
			return
		end
		themeBg.Image = "rbxassetid://" .. id
		themeBg.Visible = true
		themeShade.Visible = true
		-- decal ids do not always load as images, fall back to the thumbnail of the asset
		task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync({ themeBg }) end)
			if token ~= themeToken then return end
			if not themeBg.IsLoaded then
				themeBg.Image = "rbxthumb://type=Asset&id=" .. id .. "&w=768&h=432"
			end
		end)
	end
	-- the theme also has its own save file that is written the moment a theme is picked
	cfg._themeFile = "NormalAutofarm_theme_" .. tostring(LocalPlayer.UserId) .. ".txt"
	pcall(function()
		if isfile and readfile and isfile(cfg._themeFile) then
			local saved = tostring(readfile(cfg._themeFile)):gsub("%s", "")
			if saved == "Default" or saved:match("^%d+$") then cfg.theme = saved end
		end
	end)
	cfg.applyTheme(cfg.theme)
end

-- candy-cane stripe
do
	local SEGMENTS = 36
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(1, 0, 0, 4)
	stripe.BackgroundTransparency = 1
	stripe.ZIndex = 6
	stripe.Parent = win
	for i = 0, SEGMENTS - 1 do
		local seg = Instance.new("Frame")
		seg.Size = UDim2.new(1 / SEGMENTS, 0, 1, 0)
		seg.Position = UDim2.new(i / SEGMENTS, 0, 0, 0)
		seg.BackgroundColor3 = (i % 2 == 0) and C.accent or Color3.fromRGB(255, 255, 255)
		seg.BorderSizePixel = 0
		seg.ZIndex = 6
		seg.Parent = stripe
	end
end

-- header
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, HEADER_H)
header.BackgroundTransparency = 1
header.Parent = win

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -24, 0, 1)
divider.Position = UDim2.new(0, 12, 1, -1)
divider.BackgroundColor3 = C.ink
divider.BackgroundTransparency = 0.9
divider.BorderSizePixel = 0
divider.Parent = header

local badge = Instance.new("Frame")
badge.Size = UDim2.new(0, 28, 0, 28)
badge.AnchorPoint = Vector2.new(0, 0.5)
badge.Position = UDim2.new(0, 12, 0.5, 2)
badge.BackgroundColor3 = C.accent
badge.BorderSizePixel = 0
badge.Parent = header
corner(badge, 8)
gradient(badge, C.accent2, C.accent, 115)

local badgeIcon = Instance.new("TextLabel")
badgeIcon.Size = UDim2.new(1, 0, 1, 0)
badgeIcon.BackgroundTransparency = 1
badgeIcon.Text = "🎄"
badgeIcon.TextSize = 17
badgeIcon.Font = Enum.Font.GothamBold
badgeIcon.Parent = badge

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 220, 0, 18)
title.Position = UDim2.new(0, 48, 0, 9)
title.BackgroundTransparency = 1
title.Text = "Christmas Autofarm"
title.TextColor3 = C.ink
title.TextSize = 15
title.Font = Enum.Font.GothamBlack
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 7, 0, 7)
statusDot.Position = UDim2.new(0, 49, 0, 31)
statusDot.BackgroundColor3 = C.inkSoft
statusDot.BorderSizePixel = 0
statusDot.Parent = header
corner(statusDot, 4)

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0, 220, 0, 14)
subtitle.Position = UDim2.new(0, 62, 0, 27)
subtitle.BackgroundTransparency = 1
subtitle.Text = "mm2 · RightShift to toggle"
subtitle.TextColor3 = C.inkSoft
subtitle.TextSize = 11
subtitle.Font = Enum.Font.GothamMedium
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -44, 0.5, 2)
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.BackgroundColor3 = C.glass
minBtn.BackgroundTransparency = 0.2
minBtn.Text = "–"
minBtn.TextColor3 = C.ink
minBtn.TextSize = 20
minBtn.Font = Enum.Font.GothamBold
minBtn.AutoButtonColor = false
minBtn.Parent = header
corner(minBtn, 8)
stroke(minBtn, C.accent, 1, 0.75)
addPop(minBtn)

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -12, 0.5, 2)
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.BackgroundColor3 = C.accent
closeBtn.BackgroundTransparency = 0.1
closeBtn.Text = "×"
closeBtn.TextColor3 = C.ink
closeBtn.TextSize = 20
closeBtn.Font = Enum.Font.GothamBold
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
corner(closeBtn, 8)
addPop(closeBtn)

-- sidebar + content
local sidebar = Instance.new("ScrollingFrame")
sidebar.Name = "Sidebar"
sidebar.Active = true
sidebar.ScrollingDirection = Enum.ScrollingDirection.Y
sidebar.ScrollBarThickness = 3
sidebar.ScrollBarImageColor3 = C.accent
sidebar.ScrollBarImageTransparency = 0.4
sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
sidebar.Position = UDim2.new(0, 0, 0, HEADER_H)
sidebar.Size = UDim2.new(0, SIDE_W, 1, -HEADER_H)
sidebar.BackgroundColor3 = C.bgBot
sidebar.BackgroundTransparency = 0.55
sidebar.BorderSizePixel = 0
sidebar.Parent = win
pad(sidebar, 8)

local sideList = Instance.new("UIListLayout")
sideList.Padding = UDim.new(0, 6)
sideList.SortOrder = Enum.SortOrder.LayoutOrder
sideList.Parent = sidebar

local content = Instance.new("Frame")
content.Name = "Content"
content.Position = UDim2.new(0, SIDE_W, 0, HEADER_H)
content.Size = UDim2.new(1, -SIDE_W, 1, -HEADER_H)
content.BackgroundTransparency = 1
content.ClipsDescendants = true
content.Parent = win

local pages, tabButtons = {}, {}
local activePage

local function selectTab(name)
	if cfg.lastTab ~= name then
		cfg.lastTab = name
		saveSettings()
	end
	local ti = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
	for n, page in pairs(pages) do
		local on = (n == name)
		page.Visible = on
		TweenService:Create(tabButtons[n], ti, {
			BackgroundColor3 = on and C.accent or C.glass,
			BackgroundTransparency = on and 0 or 0.45,
		}):Play()
	end
end

local function createTab(name, icon)
	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Active = true
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = C.accent
	page.ScrollBarImageTransparency = 0.55
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = content
	pad(page, 10)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.LayoutOrder = #sidebar:GetChildren()
	btn.BackgroundColor3 = C.glass
	btn.BackgroundTransparency = 0.45
	btn.AutoButtonColor = false
	btn.Text = icon .. "  " .. name
	btn.TextColor3 = C.ink
	btn.TextSize = 13
	btn.Font = Enum.Font.GothamBold
	btn.Parent = sidebar
	corner(btn, 9)
	addPop(btn, 0.95)
	btn.MouseButton1Click:Connect(function() selectTab(name) end)

	pages[name], tabButtons[name] = page, btn
	return page
end

local function sectionLabel(text)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16)
	l.BackgroundTransparency = 1
	l.Text = string.upper(text)
	l.TextColor3 = C.inkSoft
	l.TextSize = 11
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.LayoutOrder = #activePage:GetChildren()
	l.Parent = activePage
	return l
end

local function card(height)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, height)
	f.BackgroundColor3 = C.glass
	f.BackgroundTransparency = 0.12
	f.BorderSizePixel = 0
	f.LayoutOrder = #activePage:GetChildren()
	f.Parent = activePage
	corner(f, 10)

	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(C.glassTop, C.glass)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.0),
		NumberSequenceKeypoint.new(1, 0.28),
	})
	g.Parent = f

	stroke(f, Color3.fromRGB(110, 190, 140), 1, 0.55)
	return f
end

local function toggle(label, sub, initial, onChange)
	local f = card(sub and 54 or 44)

	local name = Instance.new("TextLabel")
	name.Position = UDim2.new(0, 12, 0, sub and 8 or 0)
	name.Size = UDim2.new(1, -80, 0, sub and 20 or 44)
	name.BackgroundTransparency = 1
	name.Text = label
	name.TextColor3 = C.ink
	name.TextSize = 14
	name.Font = Enum.Font.GothamSemibold
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextYAlignment = sub and Enum.TextYAlignment.Bottom or Enum.TextYAlignment.Center
	name.Parent = f

	if sub then
		local d = Instance.new("TextLabel")
		d.Position = UDim2.new(0, 12, 0, 28)
		d.Size = UDim2.new(1, -80, 0, 16)
		d.BackgroundTransparency = 1
		d.Text = sub
		d.TextColor3 = C.inkSoft
		d.TextSize = 11
		d.Font = Enum.Font.Gotham
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.Parent = f
	end

	local track = Instance.new("TextButton")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -12, 0.5, 0)
	track.Size = UDim2.new(0, 46, 0, 24)
	track.AutoButtonColor = false
	track.Text = ""
	track.BackgroundColor3 = initial and C.green or C.trackOff
	track.Parent = f
	corner(track, 12)
	addPop(track, 0.94)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = initial and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(255, 240, 222)
	knob.BorderSizePixel = 0
	knob.Parent = track
	corner(knob, 9)

	local state = initial
	local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	track.MouseButton1Click:Connect(function()
		state = not state
		TweenService:Create(track, ti, { BackgroundColor3 = state and C.green or C.trackOff }):Play()
		TweenService:Create(knob, ti, {
			Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9),
		}):Play()
		onChange(state)
	end)

	return f
end

local function slider(label, minV, maxV, initial, suffix, onChange)
	local f = card(58)

	local name = Instance.new("TextLabel")
	name.Position = UDim2.new(0, 12, 0, 8)
	name.Size = UDim2.new(1, -80, 0, 18)
	name.BackgroundTransparency = 1
	name.Text = label
	name.TextColor3 = C.ink
	name.TextSize = 14
	name.Font = Enum.Font.GothamSemibold
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = f

	local val = Instance.new("TextLabel")
	val.AnchorPoint = Vector2.new(1, 0)
	val.Position = UDim2.new(1, -12, 0, 8)
	val.Size = UDim2.new(0, 70, 0, 18)
	val.BackgroundTransparency = 1
	val.Text = tostring(initial) .. (suffix or "")
	val.TextColor3 = C.accent
	val.TextSize = 14
	val.Font = Enum.Font.GothamBold
	val.TextXAlignment = Enum.TextXAlignment.Right
	val.Parent = f

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 12, 0, 38)
	track.Size = UDim2.new(1, -24, 0, 8)
	track.BackgroundColor3 = C.trackOff
	track.BorderSizePixel = 0
	track.Parent = f
	corner(track, 4)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new((initial - minV) / (maxV - minV), 0, 1, 0)
	fill.BackgroundColor3 = C.accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	corner(fill, 4)
	gradient(fill, C.accent2, C.accent, 0)

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new((initial - minV) / (maxV - minV), 0, 0.5, 0)
	knob.Size = UDim2.new(0, 16, 0, 16)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 2
	knob.Parent = track
	corner(knob, 8)
	stroke(knob, C.accent, 1.4, 0.15)

	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Position = UDim2.new(0, 0, 0, -12)
	hit.Size = UDim2.new(1, 0, 0, 32)
	hit.ZIndex = 3
	hit.Parent = track

	local dragging = false

	local function setFromX(px)
		local a = math.clamp((px - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = math.floor(minV + a * (maxV - minV) + 0.5)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		val.Text = tostring(v) .. (suffix or "")
		onChange(v)
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return f
end

local function statRow(label, initial)
	local f = card(36)
	local n = Instance.new("TextLabel")
	n.Position = UDim2.new(0, 12, 0, 0)
	n.Size = UDim2.new(0.6, 0, 1, 0)
	n.BackgroundTransparency = 1
	n.Text = label
	n.TextColor3 = C.inkSoft
	n.TextSize = 13
	n.Font = Enum.Font.GothamMedium
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.Parent = f

	local v = Instance.new("TextLabel")
	v.AnchorPoint = Vector2.new(1, 0)
	v.Position = UDim2.new(1, -12, 0, 0)
	v.Size = UDim2.new(0.4, 0, 1, 0)
	v.BackgroundTransparency = 1
	v.Text = tostring(initial)
	v.TextColor3 = C.accent
	v.TextSize = 15
	v.Font = Enum.Font.GothamBold
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.Parent = f
	return v
end

local function actionButton(label, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 36)
	b.LayoutOrder = #activePage:GetChildren()
	b.BackgroundColor3 = C.accent
	b.AutoButtonColor = false
	b.Text = label
	b.TextColor3 = C.ink
	b.TextSize = 13
	b.Font = Enum.Font.GothamBold
	b.Parent = activePage
	corner(b, 10)
	addPop(b, 0.95)
	b.MouseButton1Click:Connect(onClick)
	return b
end

local function modeSelector(options, initial, descriptions, onChange)
	local f = card(80)

	local row = Instance.new("Frame")
	row.Position = UDim2.new(0, 10, 0, 10)
	row.Size = UDim2.new(1, -20, 0, 30)
	row.BackgroundTransparency = 1
	row.Parent = f

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.Parent = row

	local desc = Instance.new("TextLabel")
	desc.Position = UDim2.new(0, 12, 0, 46)
	desc.Size = UDim2.new(1, -24, 0, 28)
	desc.BackgroundTransparency = 1
	desc.TextColor3 = C.inkSoft
	desc.TextSize = 11
	desc.Font = Enum.Font.Gotham
	desc.TextWrapped = true
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.Text = descriptions[initial] or ""
	desc.Parent = f

	local buttons = {}
	local ti = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
	local function select(name)
		for n, b in pairs(buttons) do
			TweenService:Create(b, ti, {
				BackgroundColor3 = (n == name) and C.accent or C.trackOff,
			}):Play()
		end
		desc.Text = descriptions[name] or ""
	end

	local w = 1 / #options
	for _, name in ipairs(options) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(w, -5, 1, 0)
		b.BackgroundColor3 = (name == initial) and C.accent or C.trackOff
		b.AutoButtonColor = false
		b.Text = name
		b.TextColor3 = C.ink
		b.TextSize = 12
		b.Font = Enum.Font.GothamBold
		b.Parent = row
		corner(b, 8)
		addPop(b, 0.94)
		buttons[name] = b
		b.MouseButton1Click:Connect(function()
			select(name)
			onChange(name)
		end)
	end
	return f
end

----------------------------------------------------------------------
-- Tab: Farm
----------------------------------------------------------------------
activePage = createTab("Farm", "🌲")

sectionLabel("Harvest")
toggle("Auto Farm", "collect every snow token", cfg.autoFarm, function(s)
	cfg.autoFarm = s
	TweenService:Create(statusDot, TweenInfo.new(0.2), {
		BackgroundColor3 = s and C.green or C.inkSoft,
	}):Play()
	saveSettings()
end)
statusDot.BackgroundColor3 = cfg.autoFarm and C.green or C.inkSoft

toggle("Reset on Full Bag", "innocent only, murderer/sheriff keep role", cfg.resetOnFull, function(s)
	cfg.resetOnFull = s
	saveSettings()
end)

toggle("Fling", "flings players who come close", cfg.fling, function(s)
	cfg.fling = s
	saveSettings()
end)

toggle("Periodic Pause", "stops 2s every 20-25s", cfg.periodicPause, function(s)
	cfg.periodicPause = s
	saveSettings()
end)

toggle("Avoid Contested Coins", "skips coins other players run to", cfg.avoidContested, function(s)
	cfg.avoidContested = s
	saveSettings()
end)

toggle("Avoid Murderer", "skips coins near the murderer", cfg.avoidMurder, function(s)
	cfg.avoidMurder = s
	saveSettings()
end)

slider("Avoid Radius", 10, 60, cfg.murderDistance, " studs", function(v)
	cfg.murderDistance = v
	saveSettings()
end)

sectionLabel("Farm Mode")
modeSelector(
	{ "Teleport", "Walking", "Fast" },
	cfg.mode,
	{
		Teleport = "Teleports and collects snow tokens one after another until your bag is full.",
		Walking  = "Your character walks to each snow token by itself with noclip. Speed uses the Farm Speed below.",
		Fast     = "Flies to each snow token and collects it using the Farm Speed below.",
	},
	function(m) cfg.mode = m saveSettings() end
)

slider("Farm Speed", 5, 120, cfg.farmSpeed, "", function(v)
	cfg.farmSpeed = v
	saveSettings()
end)

sectionLabel("Server Hop")
toggle("Server Hop", "new server every 25-30 min, re-runs script", cfg.serverHop, function(s)
	cfg.serverHop = s
	saveSettings()
end)
slider("Min Players", 5, 10, cfg.hopMinPlayers, "", function(v)
	cfg.hopMinPlayers = math.floor(v)
	saveSettings()
end)
actionButton("ServerHop", function()
	if cfg.hopNow then task.spawn(cfg.hopNow) end
end)

-- server hop: searches about 20 seconds for a public server with enough players,
-- says "Found server", then teleports (and tries another one if the teleport fails)
do
	-- the script is re-executed after the teleport: set HOP_URL to a raw link, or leave it empty
	-- and keep a copy of this script in the executor workspace under HOP_FILE
	local HOP_URL  = ""
	local HOP_FILE = "ChristmasAutofarm_v3.lua"
	local SEARCH_TIME = 20 -- seconds spent looking for servers
	local HOSTS = { "games.roblox.com", "games.roproxy.com" }

	local teleportService = game:GetService("TeleportService")
	local red = Color3.fromRGB(255, 70, 70)
	local green = Color3.fromRGB(70, 200, 110)

	-- GET a Roblox API path through the executor request function, tries each host until one answers
	local function httpJson(path)
		local fn = request or (syn and syn.request) or http_request
		if not fn then return nil end
		for _, host in ipairs(HOSTS) do
			local ok, res = pcall(fn, { Url = "https://" .. host .. path, Method = "GET" })
			if ok and typeof(res) == "table" and res.StatusCode == 200 and typeof(res.Body) == "string" then
				local okJson, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
				if okJson and typeof(data) == "table" then return data end
			end
		end
		return nil
	end

	-- pages through the public server list for SEARCH_TIME seconds and keeps every server
	-- that has at least Min Players, is not full and is not the one we are in
	local function findServers()
		local found, seen = {}, {}
		local startedAt = os.clock()
		local cursor = nil
		while cfg.alive() and os.clock() - startedAt < SEARCH_TIME do
			local path = "/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
			if cursor then path = path .. "&cursor=" .. cursor end
			local data = httpJson(path)
			if data and typeof(data.data) == "table" then
				for _, sv in ipairs(data.data) do
					if sv.id ~= game.JobId and not seen[sv.id] and sv.playing and sv.maxPlayers
						and sv.playing >= cfg.hopMinPlayers and sv.playing < sv.maxPlayers - 1 then
						seen[sv.id] = true
						table.insert(found, sv)
					end
				end
				cursor = data.nextPageCursor
				if not cursor then
					-- end of the list: done if something was found, otherwise look again from the top
					if #found > 0 then break end
					task.wait(2)
				else
					task.wait(0.5)
				end
			else
				-- rate limited or the request failed, wait and try again
				task.wait(2)
			end
		end
		return found
	end

	local function queueScript()
		-- Auto Load already queues the loadstring, so the hop does not queue the script a second time
		if cfg.autoLoad and cfg.autoLoadReady() and cfg.queueAutoLoad() then return end
		local code
		if HOP_URL ~= "" then
			code = 'loadstring(game:HttpGet("' .. HOP_URL .. '"))()'
		else
			code = 'loadstring(readfile("' .. HOP_FILE .. '"))()'
		end
		local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
		if q then pcall(q, code) end
	end

	-- every way of asking Roblox for one specific server; the next one is tried when nothing happens
	local function teleportMethods(sv)
		return {
			function()
				teleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer)
			end,
			function()
				local options = Instance.new("TeleportOptions")
				options.ServerInstanceId = sv.id
				teleportService:TeleportAsync(game.PlaceId, { LocalPlayer }, options)
			end,
			function()
				local old = typeof(getthreadidentity) == "function" and getthreadidentity() or 8
				if typeof(setthreadidentity) == "function" then setthreadidentity(2) end
				local ok, err = pcall(function()
					teleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer)
				end)
				if typeof(setthreadidentity) == "function" then setthreadidentity(old) end
				if not ok then error(err) end
			end,
		}
	end

	-- search, notify, teleport; returns true once a teleport has started
	local function attemptHop()
		cfg.notify("Looking for a server with " .. cfg.hopMinPlayers .. "+ players...", C.accent, "🌐", "Server Hop", "server", 4)
		local servers = findServers()
		if #servers == 0 then
			cfg.notify("No server found, try again", red, "⚠", "Server Hop", "No server found")
			return false
		end

		queueScript()
		for _ = 1, 4 do
			if #servers == 0 then break end
			local sv = table.remove(servers, math.random(#servers))
			cfg.notify("Found server (" .. sv.playing .. "/" .. sv.maxPlayers .. " players)", green, "✔", "Server Hop", "Found server")
			task.wait(1.5)

			local started, failedReason = false, nil
			local connections = {}
			-- teleport begun: the state changes, or the game reports a failure with its reason
			table.insert(connections, LocalPlayer.OnTeleport:Connect(function(state)
				if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress
					or state == Enum.TeleportState.WaitingForServer then
					started = true
				end
			end))
			table.insert(connections, teleportService.TeleportInitFailed:Connect(function(player, result, message)
				if player == LocalPlayer then failedReason = tostring(message ~= "" and message or result) end
			end))

			for index, method in ipairs(teleportMethods(sv)) do
				failedReason = nil
				local okCall, err = pcall(method)
				if not okCall then failedReason = tostring(err) end

				-- wait for proof that the teleport began, or for the reason it did not
				local t0 = os.clock()
				while not started and not failedReason and os.clock() - t0 < 6 do task.wait(0.2) end
				if started then break end
				warn("[Autofarm] server hop method " .. index .. ": " .. tostring(failedReason or "no response"))
				-- the server itself refused (full / gone): another method will not help
				if failedReason and (string.find(failedReason, "Full", 1, true) or string.find(failedReason, "full", 1, true)
					or string.find(failedReason, "Flooded", 1, true) or string.find(failedReason, "Unauthorized", 1, true)) then
					break
				end
			end

			if started then
				-- the teleport is under way, give it time to take us out of this server
				local t1 = os.clock()
				while not failedReason and os.clock() - t1 < 25 do task.wait(0.25) end
				for _, connection in ipairs(connections) do connection:Disconnect() end
				if not failedReason then return true end
			else
				for _, connection in ipairs(connections) do connection:Disconnect() end
			end

			cfg.notify("Teleport failed: " .. tostring(failedReason or "no response"), red, "⚠", "Server Hop", "failed", 4)
			task.wait(1)
		end
		return false
	end

	local hopping = false
	local deadline = os.clock() + math.random(25 * 60, 30 * 60)

	-- one hop at a time, the 25-30 minute timer starts over after every attempt
	local function hop()
		if hopping then return false end
		hopping = true
		local started = false
		local ok, err = pcall(function() started = attemptHop() end)
		if not ok then warn("[Autofarm] server hop: " .. tostring(err)) end
		deadline = os.clock() + math.random(25 * 60, 30 * 60)
		if started then task.wait(15) end
		hopping = false
		return started
	end

	-- ServerHop button: hops right now
	cfg.hopNow = hop

	task.spawn(function()
		while cfg.alive() do
			task.wait(1)
			if not cfg.serverHop then
				deadline = os.clock() + math.random(25 * 60, 30 * 60)
			elseif os.clock() >= deadline and not hopping then
				-- no server found or teleport failed: try again shortly
				if not hop() then deadline = os.clock() + 20 end
			end
		end
	end)
end

sectionLabel("Full Bag Actions")
toggle("Kill All", "full bag + knife: stabs everyone", cfg.killAll, function(s)
	cfg.killAll = s
	saveSettings()
end)

toggle("Shoot Murderer", "full bag + gun: shoots murderer", cfg.shootMurderer, function(s)
	cfg.shootMurderer = s
	saveSettings()
end)

toggle("Teleport to Lobby", "full bag: innocent / sheriff go to lobby", cfg.tpLobbyOnFull, function(s)
	cfg.tpLobbyOnFull = s
	saveSettings()
end)

sectionLabel("Any Game")
toggle("Kill All (Loop)", "works in every game with a tool", cfg.killAllAny, function(s)
	cfg.killAllAny = s
	saveSettings()
end)

sectionLabel("Utility")
toggle("Anti AFK", "no ghosting out of the server", cfg.antiAFK, function(s)
	cfg.antiAFK = s
	saveSettings()
end)

toggle("Auto Load", "re-runs your loadstring after every rejoin", cfg.autoLoad, function(s)
	cfg.autoLoad = s
	saveSettings()
	local saved, where = cfg.syncAutoexec()
	if not s then return end
	local red, green = Color3.fromRGB(255, 70, 70), Color3.fromRGB(70, 200, 110)
	if not cfg.autoLoadReady() then
		cfg.notify("Paste your loadstring at the top", red, "⚠", "Auto Load", "loadstring")
		return
	end
	local queued = cfg.queueAutoLoad()
	local exe = "your executor"
	pcall(function() exe = identifyexecutor() or exe end)
	if saved then
		cfg.notify("Saved to " .. where, green, "✔", "Auto Load", where)
	elseif typeof(writefile) == "function" then
		cfg.notify("No autoexec folder found", red, "⚠", "Auto Load", "No autoexec")
		warn("[Autofarm autoload] No autoexec folder was found. Copy NormalAutofarm_AutoExec.lua from your executor's workspace folder into your executor's autoexec folder by hand.")
	else
		cfg.notify(exe .. " cannot save files", red, "⚠", "Auto Load", "cannot save")
	end
	if not queued then
		cfg.notify(exe .. " has no queue_on_teleport", red, "⚠", "Auto Load", "queue_on_teleport")
	end
end)

sectionLabel("Session")
local coinStat = statRow("Snow tokens collected", 0)
local timeStat = statRow("Time active", "0m 0s")

-- token stats + earnings calculator rows (values are filled by the token logic further down)
do
	-- +/- row, hold the button to count faster
	local function stepperRow(label, minV, maxV, initial, onChange)
		local f = card(44)

		local name = Instance.new("TextLabel")
		name.Position = UDim2.new(0, 12, 0, 0)
		name.Size = UDim2.new(1, -130, 1, 0)
		name.BackgroundTransparency = 1
		name.Text = label
		name.TextColor3 = C.ink
		name.TextSize = 14
		name.Font = Enum.Font.GothamSemibold
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = f

		local value = initial
		local val = Instance.new("TextLabel")
		val.AnchorPoint = Vector2.new(1, 0.5)
		val.Position = UDim2.new(1, -44, 0.5, 0)
		val.Size = UDim2.new(0, 44, 0, 26)
		val.BackgroundTransparency = 1
		val.Text = tostring(value)
		val.TextColor3 = C.accent
		val.TextSize = 15
		val.Font = Enum.Font.GothamBold
		val.Parent = f

		local function stepButton(text, xOffset, delta)
			local b = Instance.new("TextButton")
			b.AnchorPoint = Vector2.new(1, 0.5)
			b.Position = UDim2.new(1, xOffset, 0.5, 0)
			b.Size = UDim2.new(0, 28, 0, 28)
			b.BackgroundColor3 = C.trackOff
			b.AutoButtonColor = false
			b.Text = text
			b.TextColor3 = C.ink
			b.TextSize = 16
			b.Font = Enum.Font.GothamBold
			b.Parent = f
			corner(b, 7)
			addPop(b, 0.9)

			local down, press = false, 0
			local function step()
				value = math.clamp(value + delta, minV, maxV)
				val.Text = tostring(value)
				onChange(value)
			end
			b.MouseButton1Down:Connect(function()
				down = true
				press += 1
				local id = press
				step()
				task.delay(0.4, function()
					while down and press == id do
						step()
						task.wait(0.08)
					end
				end)
			end)
			b.MouseButton1Up:Connect(function() down = false end)
			b.MouseLeave:Connect(function() down = false end)
		end

		stepButton("–", -92, -1)
		stepButton("+", -12, 1)
		return f
	end

	sectionLabel("Token Stats")
	TokenCalc.current = statRow("Current tokens", "-")
	TokenCalc.session = statRow("Earned this session", 0)
	TokenCalc.rate    = statRow("Rate per hour", "measuring…")

	sectionLabel("Earnings Calculator")
	stepperRow("Weeks", 0, 52, cfg.projWeeks, function(v)
		cfg.projWeeks = v
		saveSettings()
		TokenCalc.refresh()
	end)
	stepperRow("Days", 0, 30, cfg.projDays, function(v)
		cfg.projDays = v
		saveSettings()
		TokenCalc.refresh()
	end)
	stepperRow("Hours", 0, 23, cfg.projHours, function(v)
		cfg.projHours = v
		saveSettings()
		TokenCalc.refresh()
	end)
	TokenCalc.period    = statRow("Period", "-")
	TokenCalc.estimate  = statRow("You can earn", "-")
	TokenCalc.projected = statRow("Total after", "-")
	actionButton("Reset Rate Data", function()
		TokenCalc.resetRate()
	end)
end

----------------------------------------------------------------------
-- Tab: Maps
----------------------------------------------------------------------
activePage = createTab("Maps", "🗺")
local mapsPage = activePage

local LIB_FILE = "MM2_MapLibrary.json"
local MAX_VOTES = 99
local library, libraryRows = {}, {}

local function saveLibrary()
	if typeof(writefile) ~= "function" then return end
	pcall(function() writefile(LIB_FILE, HttpService:JSONEncode(library)) end)
end

if typeof(isfile) == "function" and typeof(readfile) == "function" then
	local ok, data = pcall(function()
		if not isfile(LIB_FILE) then return nil end
		return HttpService:JSONDecode(readfile(LIB_FILE))
	end)
	if ok and typeof(data) == "table" then
		for name, image in pairs(data) do
			if typeof(name) == "string" and typeof(image) == "string" then
				library[name] = image
			end
		end
	end
end

local function imageId(image)
	return string.match(image or "", "%d+")
end

local function getVotePads()
	local lobby = workspace:FindFirstChild("Lobby")
	local folder = lobby and lobby:FindFirstChild("VotePads")
	local list = {}
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			table.insert(list, model)
		end
		table.sort(list, function(a, b) return a.Name < b.Name end)
	end
	return list
end

-- Reads one vote pad: map name, game mode, icon image and live vote count
local function readPad(model)
	local infoGui = model:FindFirstChild("MapInfoGui")
	local voteGui = model:FindFirstChild("VoteInfoGui")
	local container = voteGui and voteGui:FindFirstChild("Container")
	local nameLabel = container and container:FindFirstChild("MapName")
	local votesLabel = container and container:FindFirstChild("Votes")
	local icon = infoGui and infoGui:FindFirstChild("MapIcon")
	local mode = infoGui and infoGui:FindFirstChild("GameMode")

	local name = nameLabel and nameLabel.Text or ""
	if name == "" then return nil end

	return {
		pad   = model:FindFirstChild("Pad"),
		name  = name,
		mode  = mode and mode.Text or "",
		image = icon and icon.Image or "",
		votes = tonumber(votesLabel and string.match(votesLabel.Text, "%d+")) or 0,
	}
end

local function findPadByName(mapName)
	for _, model in ipairs(getVotePads()) do
		local info = readPad(model)
		if info and info.name == mapName and info.pad then
			return info
		end
	end
	return nil
end

local function waitForCharacter()
	local t0 = os.clock()
	while os.clock() - t0 < 10 do
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			return char, hrp, hum
		end
		task.wait(0.1)
	end
	return nil
end

sectionLabel("Vote Now")
toggle("Auto Random Vote", "votes 1 random map every vote", cfg.autoVote, function(s)
	cfg.autoVote = s
	saveSettings()
end)
local statusCard = card(30)
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 1, 0)
statusLabel.Position = UDim2.new(0, 10, 0, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "No vote running"
statusLabel.TextColor3 = C.inkSoft
statusLabel.TextSize = 12
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusCard

local slots = {}
local voting, voteToken = false, 0

local function refreshButtons()
	for _, s in ipairs(slots) do
		s.vote.Text = voting and "Stop" or ("Vote x" .. s.count)
		s.vote.BackgroundColor3 = voting and C.trackOff or C.accent
	end
end

local function stopVoting(message)
	voteToken += 1
	voting = false
	refreshButtons()
	if message then statusLabel.Text = message end
end

local function waitForNewCharacter(oldChar, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if char ~= oldChar and hrp and hum and hum.Health > 0 then
			return char, hrp, hum
		end
		RunService.Heartbeat:Wait()
	end
	return nil
end

-- Steps on the chosen pad (1 vote), resets, comes back, repeats - no fixed delays
local function startVoting(slot)
	local mapName, count = slot.info.name, slot.count
	voteToken += 1
	local token = voteToken
	voting = true
	refreshButtons()

	task.spawn(function()
		local sent = 0
		local endMessage = nil
		local char, hrp, hum = waitForCharacter()

		for i = 1, count do
			if token ~= voteToken then return end

			local info = findPadByName(mapName)
			if not info then
				endMessage = "Vote ended · " .. sent .. " sent"
				break
			end
			if not char then
				endMessage = "No character · " .. sent .. " sent"
				break
			end

			-- touch the pad every frame until the vote count moves (0.5s cap)
			local before = info.votes
			local t0 = os.clock()
			while os.clock() - t0 < 0.35 and token == voteToken do
				hrp.CFrame = CFrame.new(info.pad.Position)
				hrp.AssemblyLinearVelocity = Vector3.zero
				if typeof(firetouchinterest) == "function" then
					-- several touches per frame so the vote registers on the first frame
					pcall(function()
						for _ = 1, 3 do
							firetouchinterest(hrp, info.pad, 0)
							firetouchinterest(hrp, info.pad, 1)
						end
					end)
				end
				RunService.Heartbeat:Wait()
				local now = findPadByName(mapName)
				if not now or now.votes > before then break end
			end
			if token ~= voteToken then return end

			sent = i
			statusLabel.Text = string.format("%s · %d/%d", mapName, i, count)

			if i < count then
				pcall(function() hum.Health = 0 end)
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
				char, hrp, hum = waitForNewCharacter(char, 15)
			end
		end

		if token == voteToken then
			voting = false
			refreshButtons()
			statusLabel.Text = endMessage or (mapName .. " · " .. sent .. " votes sent")
		end
	end)
end

local function buildSlot()
	local s = { count = 1, info = nil }
	local f = card(84)

	s.icon = Instance.new("ImageLabel")
	s.icon.Position = UDim2.new(0, 10, 0, 12)
	s.icon.Size = UDim2.new(0, 60, 0, 60)
	s.icon.BackgroundColor3 = C.card
	s.icon.BorderSizePixel = 0
	s.icon.ScaleType = Enum.ScaleType.Crop
	s.icon.Image = ""
	s.icon.Parent = f
	corner(s.icon, 8)

	s.placeholder = Instance.new("TextLabel")
	s.placeholder.Size = UDim2.new(1, 0, 1, 0)
	s.placeholder.BackgroundTransparency = 1
	s.placeholder.Text = "🗺"
	s.placeholder.TextSize = 24
	s.placeholder.Parent = s.icon

	s.name = Instance.new("TextLabel")
	s.name.Position = UDim2.new(0, 80, 0, 10)
	s.name.Size = UDim2.new(1, -90, 0, 18)
	s.name.BackgroundTransparency = 1
	s.name.Text = "Waiting for maps…"
	s.name.TextColor3 = C.ink
	s.name.TextSize = 13
	s.name.Font = Enum.Font.GothamBold
	s.name.TextXAlignment = Enum.TextXAlignment.Left
	s.name.Parent = f

	s.sub = Instance.new("TextLabel")
	s.sub.Position = UDim2.new(0, 80, 0, 28)
	s.sub.Size = UDim2.new(1, -90, 0, 16)
	s.sub.BackgroundTransparency = 1
	s.sub.Text = "No vote running"
	s.sub.TextColor3 = C.inkSoft
	s.sub.TextSize = 11
	s.sub.Font = Enum.Font.Gotham
	s.sub.TextXAlignment = Enum.TextXAlignment.Left
	s.sub.Parent = f

	local function stepButton(text, x)
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, x, 0, 50)
		b.Size = UDim2.new(0, 26, 0, 26)
		b.BackgroundColor3 = C.trackOff
		b.AutoButtonColor = false
		b.Text = text
		b.TextColor3 = C.ink
		b.TextSize = 16
		b.Font = Enum.Font.GothamBold
		b.Parent = f
		corner(b, 7)
		addPop(b, 0.9)
		return b
	end

	local minus = stepButton("–", 80)
	local plus = stepButton("+", 148)

	s.countLabel = Instance.new("TextLabel")
	s.countLabel.Position = UDim2.new(0, 108, 0, 50)
	s.countLabel.Size = UDim2.new(0, 38, 0, 26)
	s.countLabel.BackgroundTransparency = 1
	s.countLabel.Text = "1"
	s.countLabel.TextColor3 = C.accent
	s.countLabel.TextSize = 15
	s.countLabel.Font = Enum.Font.GothamBold
	s.countLabel.Parent = f

	s.vote = Instance.new("TextButton")
	s.vote.Position = UDim2.new(0, 182, 0, 50)
	s.vote.Size = UDim2.new(1, -192, 0, 26)
	s.vote.BackgroundColor3 = C.accent
	s.vote.AutoButtonColor = false
	s.vote.Text = "Vote x1"
	s.vote.TextColor3 = C.ink
	s.vote.TextSize = 12
	s.vote.Font = Enum.Font.GothamBold
	s.vote.Parent = f
	corner(s.vote, 7)
	addPop(s.vote, 0.95)

	local function setCount(n)
		s.count = math.clamp(n, 1, MAX_VOTES)
		s.countLabel.Text = tostring(s.count)
		refreshButtons()
	end
	minus.MouseButton1Click:Connect(function() setCount(s.count - 1) end)
	plus.MouseButton1Click:Connect(function() setCount(s.count + 1) end)

	s.vote.MouseButton1Click:Connect(function()
		if voting then
			stopVoting("Stopped")
		elseif s.info then
			startVoting(s)
		end
	end)

	table.insert(slots, s)
	return s
end

for _ = 1, 3 do buildSlot() end

local function updateSlot(s, info)
	s.info = info
	if not info then
		s.name.Text = "Waiting for maps…"
		s.sub.Text = "No vote running"
		s.icon.Image = ""
		s.placeholder.Visible = true
		return
	end
	s.name.Text = info.name
	s.sub.Text = string.format("%s  ·  %d votes", info.mode, info.votes)
	s.icon.Image = info.image
	s.placeholder.Visible = (info.image == "")
end

sectionLabel("Known Maps")

local function setLibraryRow(name)
	local image = library[name]
	local row = libraryRows[name]
	if not row then
		local prev = activePage
		activePage = mapsPage
		local f = card(44)
		activePage = prev

		local icon = Instance.new("ImageLabel")
		icon.Position = UDim2.new(0, 8, 0, 6)
		icon.Size = UDim2.new(0, 32, 0, 32)
		icon.BackgroundColor3 = C.card
		icon.BorderSizePixel = 0
		icon.ScaleType = Enum.ScaleType.Crop
		icon.Parent = f
		corner(icon, 6)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Position = UDim2.new(0, 48, 0, 0)
		nameLabel.Size = UDim2.new(1, -170, 1, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = name
		nameLabel.TextColor3 = C.ink
		nameLabel.TextSize = 13
		nameLabel.Font = Enum.Font.GothamSemibold
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.Parent = f

		local idLabel = Instance.new("TextLabel")
		idLabel.AnchorPoint = Vector2.new(1, 0)
		idLabel.Position = UDim2.new(1, -10, 0, 0)
		idLabel.Size = UDim2.new(0, 112, 1, 0)
		idLabel.BackgroundTransparency = 1
		idLabel.TextColor3 = C.inkSoft
		idLabel.TextSize = 11
		idLabel.Font = Enum.Font.Gotham
		idLabel.TextXAlignment = Enum.TextXAlignment.Right
		idLabel.Parent = f

		row = { icon = icon, idLabel = idLabel }
		libraryRows[name] = row
	end

	row.icon.Image = image
	local id = imageId(image)
	row.idLabel.Text = id and ("ID " .. id) or "no image id"
end

local function rememberMap(info)
	local known = library[info.name]
	if known == nil or (info.image ~= "" and known ~= info.image) then
		library[info.name] = info.image ~= "" and info.image or (known or "")
		saveLibrary()
		setLibraryRow(info.name)
	end
end

do
	local names = {}
	for name in pairs(library) do table.insert(names, name) end
	table.sort(names)
	for _, name in ipairs(names) do setLibraryRow(name) end
end

local lastVoteKey, lastVoteAt = nil, 0

task.spawn(function()
	while cfg.alive() do
		local pads = getVotePads()
		local open = 0
		for i, s in ipairs(slots) do
			local info = pads[i] and readPad(pads[i])
			updateSlot(s, info)
			if info then
				open += 1
				rememberMap(info)
			end
		end
		if not voting then
			statusLabel.Text = open > 0 and "Vote open · pick a map" or "No vote running"
		end

		-- auto vote: one random map per vote, never twice for the same vote
		-- never auto vote during a round: stepping on the pad would pull us back to the lobby
		if cfg.autoVote and not voting and open > 0 and not (stats.roundRunning and stats.roundRunning()) then
			local key, choices = "", {}
			for _, s in ipairs(slots) do
				if s.info then
					key = key .. s.info.name .. "|"
					table.insert(choices, s)
				end
			end
			if key ~= lastVoteKey or os.clock() - lastVoteAt > 90 then
				lastVoteKey, lastVoteAt = key, os.clock()
				local pick = choices[math.random(#choices)]
				startVoting({ info = pick.info, count = 1 })
			end
		elseif open == 0 then
			lastVoteKey = nil
		end
		task.wait(0.1)
	end
end)

----------------------------------------------------------------------
-- Tab: Combat
----------------------------------------------------------------------
activePage = createTab("Combat", "🔫")

sectionLabel("Gun")
toggle("Silent Aim", "your gun shots hit the murderer", cfg.silentAim, function(s)
	cfg.silentAim = s
	saveSettings()
end)

toggle("Wallbang", "shots go through walls and always hit", cfg.wallbang, function(s)
	cfg.wallbang = s
	saveSettings()
end)

toggle("Prediction", "leads the murderer by your ping", cfg.prediction, function(s)
	cfg.prediction = s
	saveSettings()
end)

toggle("Auto Grab Gun", "picks up the dropped gun", cfg.autoGrabGun, function(s)
	cfg.autoGrabGun = s
	saveSettings()
end)

sectionLabel("Actions")
actionButton("Wallbang Murderer Now", function()
	task.spawn(function() shootMurdererNow(true, true) end)
end)

----------------------------------------------------------------------
-- Tab: ESP
----------------------------------------------------------------------
activePage = createTab("ESP", "👁")

sectionLabel("Players")
toggle("Show Murderer", "red", cfg.espMurderer, function(s) cfg.espMurderer = s saveSettings() end)
toggle("Show Sheriff", "blue", cfg.espSheriff, function(s) cfg.espSheriff = s saveSettings() end)
toggle("Show Innocents", "green", cfg.espInnocent, function(s) cfg.espInnocent = s saveSettings() end)

sectionLabel("Style")
toggle("Names", nil, cfg.espName, function(s) cfg.espName = s saveSettings() end)
toggle("Distance", nil, cfg.espDistance, function(s) cfg.espDistance = s saveSettings() end)
toggle("Health Bar", nil, cfg.espHealth, function(s) cfg.espHealth = s saveSettings() end)
toggle("Tracers", nil, cfg.espTracers, function(s) cfg.espTracers = s saveSettings() end)
toggle("Outline", "see through walls", cfg.espChams, function(s) cfg.espChams = s saveSettings() end)
toggle("Fill", "solid color on the body", cfg.espFill, function(s) cfg.espFill = s saveSettings() end)

sectionLabel("Items")
toggle("Gun Drop", "highlights the dropped gun", cfg.espGunDrop, function(s) cfg.espGunDrop = s saveSettings() end)

----------------------------------------------------------------------
-- Tab: Mobile
----------------------------------------------------------------------
activePage = createTab("Mobile", "📱")

sectionLabel("Lock")
toggle("Lock Home Button", "the button that opens the menu stays where it is", cfg.lockHome, function(s)
	cfg.lockHome = s
	saveSettings()
end)
toggle("Lock All Buttons", "the mobile buttons stay where they are", cfg.lockButtons, function(s)
	cfg.lockButtons = s
	saveSettings()
end)

sectionLabel("Positions")
actionButton("Save Locations", function()
	cfg.saveAllPos()
end)

sectionLabel("Silent Aim")
toggle("Silent Aim", "shows the Shoot Murder button", cfg.mobileShoot, function(s)
	cfg.mobileShoot = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Shoot Murder Size", 60, 200, cfg.shootSize, "px", function(v)
	cfg.shootSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Rage Shoot")
toggle("Rage Shoot", "shows the Rage Shoot button", cfg.mobileRage, function(s)
	cfg.mobileRage = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Rage Shoot Size", 60, 200, cfg.rageSize, "px", function(v)
	cfg.rageSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Kill All")
toggle("Kill All", "shows the Kill All button", cfg.mobileKillAll, function(s)
	cfg.mobileKillAll = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Kill All Size", 60, 200, cfg.killAllSize, "px", function(v)
	cfg.killAllSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Fling Murder")
toggle("Fling Murder", "shows the Fling Murder button", cfg.mobileFlingMurd, function(s)
	cfg.mobileFlingMurd = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Fling Murder Size", 60, 200, cfg.flingMurdSize, "px", function(v)
	cfg.flingMurdSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Fling Sheriff")
toggle("Fling Sheriff", "shows the Fling Sheriff button", cfg.mobileFlingSheriff, function(s)
	cfg.mobileFlingSheriff = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Fling Sheriff Size", 60, 200, cfg.flingSheriffSize, "px", function(v)
	cfg.flingSheriffSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Teleport to Game")
toggle("Teleport to Game", "shows the Teleport to Game button", cfg.mobileTpGame, function(s)
	cfg.mobileTpGame = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Teleport to Game Size", 60, 200, cfg.tpGameSize, "px", function(v)
	cfg.tpGameSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Teleport to Lobby")
toggle("Teleport to Lobby", "shows the Teleport to Lobby button", cfg.mobileTpLobby, function(s)
	cfg.mobileTpLobby = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Teleport to Lobby Size", 60, 200, cfg.tpLobbySize, "px", function(v)
	cfg.tpLobbySize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

sectionLabel("Bomb Jump")
toggle("Bomb Jump", "shows the Bomb Jump button", cfg.mobileBomb, function(s)
	cfg.mobileBomb = s
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)
slider("Bomb Jump Size", 60, 200, cfg.bombSize, "px", function(v)
	cfg.bombSize = v
	if applyMobileButtons then applyMobileButtons() end
	saveSettings()
end)

----------------------------------------------------------------------
-- Tab: Misc
----------------------------------------------------------------------
activePage = createTab("Misc", "⚙")

sectionLabel("Fling")
actionButton("Fling Murderer", function()
	if cfg.flingRole then task.spawn(cfg.flingRole, "Murderer") end
end)
actionButton("Fling Sheriff", function()
	if cfg.flingRole then task.spawn(cfg.flingRole, "Sheriff") end
end)

sectionLabel("Teleport")
actionButton("Teleport to Lobby", function()
	if cfg.teleportLobby then task.spawn(cfg.teleportLobby) end
end)
actionButton("Teleport to Game", function()
	if cfg.teleportGame then task.spawn(cfg.teleportGame) end
end)

-- teleports to the Lobby model in workspace: lands on one of its spawns, else on top of the model
do
	local red = Color3.fromRGB(255, 70, 70)
	local green = Color3.fromRGB(70, 200, 110)

	cfg.teleportLobby = function()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local lobby = workspace:FindFirstChild("Lobby")
		if not (hrp and lobby) then
			cfg.notify("Lobby not found", red, "⚠", "Teleport", "Lobby")
			return
		end

		local targetPos = nil
		local spawns = lobby:FindFirstChild("Spawns")
		if spawns then
			local parts = {}
			if spawns:IsA("BasePart") then table.insert(parts, spawns) end
			for _, inst in ipairs(spawns:GetDescendants()) do
				if inst:IsA("BasePart") then table.insert(parts, inst) end
			end
			if #parts > 0 then
				targetPos = parts[math.random(#parts)].Position + Vector3.new(0, 4, 0)
			end
		end

		-- no spawns: drop a ray onto the lobby from above its middle
		if not targetPos then
			local okBox, boxCFrame, boxSize = pcall(function() return lobby:GetBoundingBox() end)
			if not okBox then
				cfg.notify("Lobby has no parts", red, "⚠", "Teleport", "Lobby")
				return
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { lobby }
			local top = boxCFrame.Position + Vector3.new(0, boxSize.Y / 2 + 5, 0)
			local hit = workspace:Raycast(top, Vector3.new(0, -(boxSize.Y + 50), 0), params)
			targetPos = (hit and hit.Position or boxCFrame.Position) + Vector3.new(0, 4, 0)
		end

		hrp.CFrame = CFrame.new(targetPos)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		cfg.notify("Teleported to Lobby", green, "🏠", "Teleport", "Lobby")
	end
end

-- remembers where we spawned when the round started, Teleport to Game takes us back there
do
	local recordedFor = nil -- character whose spawn was saved this round
	local lastPos, steady = nil, 0

	-- the map model of the running round (the one that holds the CoinContainer)
	local function findMap()
		for _, m in ipairs(workspace:GetChildren()) do
			if m:IsA("Model") and m:FindFirstChild("CoinContainer") then return m end
		end
		return nil
	end

	-- true once the position is inside the map; while no map exists, true when it is outside the lobby
	local function inGame(pos)
		local map = findMap()
		local target = map or workspace:FindFirstChild("Lobby")
		if not (target and target:IsA("Model")) then return true end
		local ok, boxCFrame, boxSize = pcall(function() return target:GetBoundingBox() end)
		if not ok then return true end
		local rel = boxCFrame:PointToObjectSpace(pos)
		local half = boxSize / 2 + Vector3.new(40, 40, 40)
		local inside = math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
		if map then return inside end
		return not inside
	end

	task.spawn(function()
		while cfg.alive() do
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local alive = LocalPlayer:GetAttribute("Alive") == true and hrp ~= nil
			if not alive then
				recordedFor, lastPos, steady = nil, nil, 0
			elseif recordedFor ~= char then
				-- saved at the first spot inside the game where we stand still, never a lobby position
				if inGame(hrp.Position) and lastPos and (hrp.Position - lastPos).Magnitude < 3 then
					steady += 1
				else
					steady = 0
				end
				lastPos = hrp.Position
				if steady >= 2 then
					stats.gameSpawn = hrp.CFrame
					recordedFor = char
				end
			end
			task.wait(0.1)
		end
	end)

	cfg.teleportGame = function()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		-- the farm also remembers the first spot of every life, use it when the saved one is missing
		if not stats.gameSpawn and stats.spawnFor == char and stats.spawnCFrame then
			stats.gameSpawn = stats.spawnCFrame
		end
		if not stats.gameSpawn then
			cfg.notify("No game spawn saved yet", Color3.fromRGB(255, 70, 70), "⚠", "Teleport", "game spawn")
			return
		end
		if not hrp then return end
		hrp.CFrame = stats.gameSpawn
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		cfg.notify("Teleported to your spawn", Color3.fromRGB(70, 200, 110), "📍", "Teleport", "spawn")
	end
end

sectionLabel("Movement")
toggle("Noclip", "walk through walls", cfg.noclip, function(s) cfg.noclip = s end)
toggle("Fly", "move with WASD / joystick, jump goes up", cfg.fly, function(s) cfg.fly = s end)
slider("Fly Speed", 20, 150, cfg.flySpeed, "", function(v) cfg.flySpeed = v end)

-- noclip + fly loops (stop and clean up when a newer copy of the script starts)
do
	local originals = {}
	local bodyVel = nil
	local SOLID = { HumanoidRootPart = true, Head = true, Torso = true, UpperTorso = true, LowerTorso = true }

	local function restoreNoclip()
		for part, was in pairs(originals) do
			if part.Parent then
				part.CanCollide = SOLID[part.Name] and true or was
			end
		end
		table.clear(originals)
	end

	local function stopFly()
		if bodyVel then
			bodyVel:Destroy()
			bodyVel = nil
		end
	end

	local stepConn, flyConn
	stepConn = RunService.Stepped:Connect(function()
		if not cfg.alive() then
			restoreNoclip()
			stepConn:Disconnect()
			return
		end
		local char = LocalPlayer.Character
		if cfg.noclip and char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					if originals[part] == nil then originals[part] = part.CanCollide end
					part.CanCollide = false
				end
			end
		elseif next(originals) ~= nil then
			restoreNoclip()
		end
	end)

	flyConn = RunService.RenderStepped:Connect(function()
		if not cfg.alive() then
			stopFly()
			flyConn:Disconnect()
			return
		end
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (cfg.fly and hrp and hum and hum.Health > 0) then
			if bodyVel then stopFly() end
			return
		end
		if not bodyVel or bodyVel.Parent ~= hrp then
			stopFly()
			bodyVel = Instance.new("BodyVelocity")
			bodyVel.MaxForce = Vector3.new(1e9, 1e9, 1e9)
			bodyVel.Velocity = Vector3.zero
			bodyVel.Parent = hrp
		end
		hum:ChangeState(Enum.HumanoidStateType.Freefall)

		local cam = workspace.CurrentCamera
		local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local flatRight = Vector3.new(right.X, 0, right.Z)
		flatLook = flatLook.Magnitude > 0 and flatLook.Unit or Vector3.zero
		flatRight = flatRight.Magnitude > 0 and flatRight.Unit or Vector3.zero

		-- joystick / WASD direction relative to where the camera looks (looking up flies up)
		local move = hum.MoveDirection
		local dir = Vector3.zero
		if move.Magnitude > 0 then
			dir = look * move:Dot(flatLook) + right * move:Dot(flatRight)
		end
		local vertical = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then vertical += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical -= 1 end

		bodyVel.Velocity = (dir + Vector3.new(0, vertical, 0)) * cfg.flySpeed
	end)
end

----------------------------------------------------------------------
-- Tab: Themes
----------------------------------------------------------------------
activePage = createTab("Themes", "🎨")

sectionLabel("Background")
do
	local THEMES = {
		{ name = "Default", id = nil },
		{ name = "Theme 1", id = "1340554174" },
		{ name = "Theme 2", id = "6189949965" },
		{ name = "Theme 3", id = "265526159" },
	}
	local themeButtons = {}
	local ti = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
	local function mark(selected)
		for key, b in pairs(themeButtons) do
			TweenService:Create(b, ti, {
				BackgroundColor3 = (key == selected) and C.accent or C.trackOff,
			}):Play()
		end
	end
	for _, t in ipairs(THEMES) do
		local key = t.id or "Default"
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 36)
		b.LayoutOrder = #activePage:GetChildren()
		b.BackgroundColor3 = (cfg.theme == key) and C.accent or C.trackOff
		b.AutoButtonColor = false
		b.Text = t.name
		b.TextColor3 = C.ink
		b.TextSize = 13
		b.Font = Enum.Font.GothamBold
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.Parent = activePage
		corner(b, 10)
		addPop(b, 0.95)
		themeButtons[key] = b
		b.MouseButton1Click:Connect(function()
			cfg.theme = key
			mark(key)
			cfg.applyTheme(t.id)
			saveSettings()
			pcall(function() writefile(cfg._themeFile, key) end)
		end)
		-- use the real asset name as the button label when it can be read
		if t.id then
			task.spawn(function()
				local ok, info = pcall(function()
					return game:GetService("MarketplaceService"):GetProductInfo(tonumber(t.id), Enum.InfoType.Asset)
				end)
				if ok and typeof(info) == "table" and typeof(info.Name) == "string" and info.Name ~= "" then
					b.Text = info.Name
				end
			end)
		end
	end
end

sectionLabel("Button Shape")
modeSelector({ "Squircle", "Square", "Circle" }, cfg.buttonShape, {
	Squircle = "Rounded square like the Delta open button.",
	Square   = "Sharp square open button.",
	Circle   = "Round open button (default).",
}, function(name)
	cfg.buttonShape = name
	if cfg.applyButtonShape then cfg.applyButtonShape(name) end
	saveSettings()
end)

task.defer(function() cfg.applyTheme(cfg.theme) end)
task.delay(1.5, function() if cfg.alive() then cfg.applyTheme(cfg.theme) end end)

for i, name in ipairs({ "Combat", "ESP", "Maps", "Mobile", "Misc", "Themes", "Farm" }) do
	tabButtons[name].LayoutOrder = i
end
selectTab(pages[cfg.lastTab] and cfg.lastTab or "Combat")

----------------------------------------------------------------------
-- Window behaviour
----------------------------------------------------------------------
local function makeDraggable(frame, handle)
	local dragging, startPos, startInput
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = frame.Position
			startInput = input.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - startInput
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end
makeDraggable(win, header)

local collapsed = false
local barTween = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

minBtn.MouseButton1Click:Connect(function()
	collapsed = not collapsed
	minBtn.Text = collapsed and "+" or "–"
	TweenService:Create(win, barTween, {
		Size = UDim2.new(0, WIN_W, 0, collapsed and HEADER_H or WIN_H),
	}):Play()
end)

-- floating open button (shown while the window is closed)
local floatBtn = Instance.new("TextButton")
floatBtn.Name = "OpenButton"
floatBtn.Size = UDim2.new(0, 50, 0, 50)
floatBtn.Position = cfg.loadPos("OpenButton", UDim2.new(0, 16, 0.5, -25))
cfg.posButtons["OpenButton"] = floatBtn
floatBtn.BackgroundColor3 = C.accent
floatBtn.AutoButtonColor = false
floatBtn.Text = "🎄"
floatBtn.TextSize = 28
floatBtn.Font = Enum.Font.GothamBold
floatBtn.Visible = false
floatBtn.ZIndex = 10
floatBtn.Parent = gui
cfg._floatCorner = corner(floatBtn, 25)
cfg.applyButtonShape = function(shape)
	if shape == "Squircle" then
		cfg._floatCorner.CornerRadius = UDim.new(0, 16)
	elseif shape == "Square" then
		cfg._floatCorner.CornerRadius = UDim.new(0, 0)
	else
		cfg._floatCorner.CornerRadius = UDim.new(0.5, 0)
	end
end
cfg.applyButtonShape(cfg.buttonShape)
stroke(floatBtn, Color3.fromRGB(255, 255, 255), 2, 0.15)

local function setOpen(open)
	win.Visible = open
	shadow.Visible = open
	floatBtn.Visible = not open
end

closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)

do
	local dragging, moved, startPos, startInput = false, false, nil, nil
	floatBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging, moved = true, false
			startPos = floatBtn.Position
			startInput = input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - startInput
			if delta.Magnitude > 6 and not cfg.lockHome then moved = true end
			if moved then
				floatBtn.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if not moved then setOpen(true) end
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		setOpen(not win.Visible)
	end
end)

win.Size = UDim2.new(0, WIN_W, 0, 0)
TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
	Size = UDim2.new(0, WIN_W, 0, WIN_H),
}):Play()

LocalPlayer.Idled:Connect(function()
	if cfg.antiAFK then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end
end)

----------------------------------------------------------------------
-- Farming logic
----------------------------------------------------------------------

local function character()
	return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end
local function root()
	return character():WaitForChild("HumanoidRootPart")
end

local roundActive = false

-- true while a round is going on or we are alive in one (lobby players have Alive = false)
-- stored on the stats table so it does not use another top-level local
stats.roundRunning = function()
	return roundActive or LocalPlayer:GetAttribute("Alive") == true
end
local bagFull     = false
local bagMax      = cfg.bagMax
local resetting   = false

-- Kills the character, then clears the bag state once the new one spawns
local function resetCharacter()
	if resetting then return end
	resetting = true
	task.spawn(function()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = 0
		elseif char then
			char:BreakJoints()
		end
		LocalPlayer.CharacterAdded:Wait()
		task.wait(1)
		bagFull = false
		stats.coins = 0
		coinStat.Text = "0"
		resetting = false
	end)
end

local myRole = nil -- set from the RoleSelect event (Innocent / Sheriff / Murderer)

-- role from the player attribute, falling back to the RoleSelect event
local function myRoleName()
	local attr = LocalPlayer:GetAttribute("Role")
	if typeof(attr) == "string" and attr ~= "" then return attr end
	return myRole
end

-- Finds a tool by name in the backpack or hand of any player
local function findTool(player, toolName)
	local holders = { player.Character, player:FindFirstChildOfClass("Backpack") }
	for _, holder in ipairs(holders) do
		if holder then
			for _, tool in ipairs(holder:GetChildren()) do
				if tool:IsA("Tool") and string.lower(tool.Name) == string.lower(toolName) then
					return tool
				end
			end
		end
	end
	return nil
end

-- Waits a few seconds for a tool (weapons are handed out after the role countdown)
local function waitForTool(toolName, timeout)
	local t0 = os.clock()
	local tool = findTool(LocalPlayer, toolName)
	while not tool and os.clock() - t0 < timeout do
		task.wait(0.2)
		tool = findTool(LocalPlayer, toolName)
	end
	return tool
end

local function equipTool(tool)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	if tool.Parent ~= char then
		pcall(function() hum:EquipTool(tool) end)
		task.wait(0.2)
	end
	return tool.Parent == char
end

-- Round data: the game hands every player's role out through this remote.
-- Tools are not enough, other players' knives only exist while they hold them.
local roundData = {}
local playerDataRemote = nil

local function getPlayerDataRemote()
	if playerDataRemote and playerDataRemote.Parent then return playerDataRemote end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local gameplay = remotes and remotes:FindFirstChild("Gameplay")
	playerDataRemote = gameplay and gameplay:FindFirstChild("GetCurrentPlayerData")
	return playerDataRemote
end

task.spawn(function()
	while cfg.alive() do
		local remote = getPlayerDataRemote()
		if remote then
			local ok, result = pcall(function() return remote:InvokeServer() end)
			if ok and typeof(result) == "table" then roundData = result end
		end
		task.wait(1)
	end
end)

-- Returns "Murderer" | "Sheriff" | "Hero" | "Innocent" and whether the player is dead
local function getRole(player)
	local data = roundData[player.Name]
	local role, dead = nil, false
	if typeof(data) == "table" then
		dead = data.Dead == true or data.Killed == true
		local raw = data.Role and string.lower(tostring(data.Role)) or ""
		if string.find(raw, "murder") then role = "Murderer"
		elseif string.find(raw, "sheriff") then role = "Sheriff"
		elseif string.find(raw, "hero") then role = "Hero"
		elseif string.find(raw, "innocent") then role = "Innocent" end
	end
	-- no data yet: fall back to the tools the player is holding
	if not role then
		if findTool(player, "Knife") then role = "Murderer"
		elseif findTool(player, "Gun") then role = "Sheriff"
		else role = "Innocent" end
	elseif role == "Innocent" and findTool(player, "Gun") then
		role = "Hero"
	end
	return role, dead
end

-- The murderer is the living player whose role is Murderer
local function getMurderer()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local role, dead = getRole(player)
			if role == "Murderer" and not dead then return player end
		end
	end
	return nil
end

local function aliveParts(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil
end

-- Alive AND in the round: lobby players and dead players are skipped
local function isRoundAlive(player)
	if not aliveParts(player) then return false end
	if player:GetAttribute("Alive") == false then return false end
	if next(roundData) ~= nil then
		local data = roundData[player.Name]
		if typeof(data) ~= "table" then return false end
		if data.Dead == true or data.Killed == true then return false end
	end
	return true
end

----------------------------------------------------------------------
-- Wallbang: the shot origin is sent by the client, so it is moved right next to
-- the target on a clear line. The shot never crosses a wall and always hits.
----------------------------------------------------------------------
local WALLBANG_GAPS = { 4, 6, 10 } -- studs between the fake origin and the target
local WALLBANG_DIRECTIONS = {
	Vector3.new(0, 1, 0),
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
	Vector3.new(0, -1, 0),
}

local silentRoot = nil -- murderer's HumanoidRootPart, refreshed off the hook
local silentPing = 0   -- seconds

---Build a shot origin beside the target with nothing in between.
---Tries the target's movement line first, then the fixed sides, at growing gaps.
---Pass 1 needs no wall AND no other player on the line, pass 2 only no wall.
---@param targetPos Vector3
---@param targetVel Vector3?
---@param targetChar Instance?
---@return CFrame
local function wallbangOrigin(targetPos, targetVel, targetChar)
	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreAll = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(ignoreAll, player.Character) end
	end
	wallParams.FilterDescendantsInstances = ignoreAll

	-- hits walls and every player except us and the target
	local lineParams = RaycastParams.new()
	lineParams.FilterType = Enum.RaycastFilterType.Exclude
	lineParams.FilterDescendantsInstances = { LocalPlayer.Character, targetChar }

	local directions = {}
	if targetVel then
		local flat = Vector3.new(targetVel.X, 0, targetVel.Z)
		if flat.Magnitude > 2 then
			table.insert(directions, flat.Unit)
			table.insert(directions, -flat.Unit)
		end
	end
	for _, direction in ipairs(WALLBANG_DIRECTIONS) do
		table.insert(directions, direction)
	end

	for _, strict in ipairs({ true, false }) do
		local params = strict and lineParams or wallParams
		for _, gap in ipairs(WALLBANG_GAPS) do
			for _, direction in ipairs(directions) do
				local spot = targetPos + direction * gap
				if not workspace:Raycast(spot, targetPos - spot, params) then
					return CFrame.lookAt(spot, targetPos)
				end
			end
		end
	end
	-- every side blocked: shoot from directly above, still far closer than any wall
	return CFrame.lookAt(targetPos + Vector3.new(0, 3, 0), targetPos)
end

---Fire the gun's Shoot remote at a player through walls.
---@param shoot RemoteEvent
---@param targetRoot BasePart
local function fireWallbang(shoot, targetRoot)
	local pos = targetRoot.Position
	if cfg.prediction then
		pos = pos + targetRoot.AssemblyLinearVelocity * silentPing
	end
	cfg.shotFired(targetRoot.Parent and targetRoot.Parent.Name)
	shoot:FireServer(wallbangOrigin(pos, targetRoot.AssemblyLinearVelocity, targetRoot.Parent), CFrame.new(pos))
end

local actionBusy = false

-- Murderer: moves next to every player and stabs them (KnifeStabbed, then HandleTouched with the victim's part)
local function killAllPlayers(force, filter)
	if actionBusy then return end
	local knife = waitForTool("Knife", myRole == "Murderer" and 4 or 0)
	if not knife then
		if force then cfg.notify("You don't own Knife", C.accent, "⚠", "Missing item") end
		return
	end
	actionBusy = true

	pcall(function()
		if not equipTool(knife) then return end
		local events = knife:FindFirstChild("Events")
		local stabbed = events and events:FindFirstChild("KnifeStabbed")
		local touched = events and events:FindFirstChild("HandleTouched")
		if not (stabbed and touched) then return end

		local lastStab = -10
		local attacked = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if not (force or (cfg.killAll and roundActive)) then break end
			if player == LocalPlayer then continue end
			if not isRoundAlive(player) then continue end
			if filter and not filter(player) then continue end
			attacked += 1

			for _ = 1, 4 do
				local hum, targetRoot = aliveParts(player)
				local myChar = LocalPlayer.Character
				local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
				if not (hum and hrp) then break end
				if knife.Parent ~= myChar and not equipTool(knife) then return end

				-- the client script enforces a 0.85s stab cooldown
				while os.clock() - lastStab < 0.9 do task.wait(0.05) end

				hrp.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 2.5)
				hrp.AssemblyLinearVelocity = Vector3.zero
				lastStab = os.clock()
				stabbed:FireServer()
				task.wait(0.08)
				touched:FireServer(targetRoot)
				task.wait(0.25)

				if hum.Health <= 0 then break end
			end
		end
		if attacked > 0 then cfg.everyoneKilled() end
	end)

	actionBusy = false
end

-- Sheriff: equips the gun and shoots the murderer (Shoot: origin CFrame, target CFrame).
-- With wallbang it shoots from where you stand, otherwise it moves close first.
shootMurdererNow = function(force, forceWallbang)
	if actionBusy then return end
	local gun = waitForTool("Gun", myRole == "Sheriff" and 4 or 0)
	if not gun then
		if force then cfg.notify("You don't own Gun", C.accent, "⚠", "Missing item") end
		return
	end
	actionBusy = true

	pcall(function()
		if not equipTool(gun) then return end
		local shoot = gun:FindFirstChild("Shoot")
		if not shoot then return end
		local useWallbang = cfg.wallbang or forceWallbang

		for _ = 1, 8 do
			if not (force or (cfg.shootMurderer and roundActive)) then break end
			local murderer = getMurderer()
			if not murderer then break end
			local hum, mRoot = aliveParts(murderer)
			local myChar = LocalPlayer.Character
			local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			if not (hum and hrp) then break end
			if gun.Parent ~= myChar and not equipTool(gun) then return end

			if useWallbang then
				-- no teleporting: the shot starts beside the murderer, behind any wall
				fireWallbang(shoot, mRoot)
			else
				-- stand ~10 studs away facing the murderer
				local stand = mRoot.Position + Vector3.new(0, 0, 10)
				hrp.CFrame = CFrame.lookAt(stand, mRoot.Position)
				hrp.AssemblyLinearVelocity = Vector3.zero
				task.wait(0.1)

				local attachment = hrp:FindFirstChild("GunRaycastAttachment")
				local origin = attachment and attachment.WorldCFrame or hrp.CFrame
				shoot:FireServer(origin, CFrame.new(mRoot.Position))
				cfg.shotFired(murderer.Name)
			end
			task.wait(0.5)

			if hum.Health <= 0 then break end
		end
	end)

	actionBusy = false
end

-- Any game: equips a tool, moves to each player and hits with Activate + touch
killAllAnyGame = function(filter, manual)
	if actionBusy then return end
	-- the Kill All buttons need the Knife: without it nothing happens except this notification
	if manual and not findTool(LocalPlayer, "Knife") then
		if os.clock() - (cfg._lastNoKnife or -10) > 2.4 then
			cfg._lastNoKnife = os.clock()
			cfg.notify("You Dont have knife in your inventory!", Color3.fromRGB(255, 70, 70), "🔪", "Missing item", "knife", 2)
		end
		return
	end
	-- MM2 knife owners use the real stab remotes
	if findTool(LocalPlayer, "Knife") then
		killAllPlayers(true, filter)
		return
	end
	actionBusy = true

	pcall(function()
		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool then
			local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
			tool = backpack and backpack:FindFirstChildOfClass("Tool")
			if not tool or not equipTool(tool) then return end
		end

		local startHrp = char and char:FindFirstChild("HumanoidRootPart")
		local home = startHrp and startHrp.CFrame
		local handle = tool:FindFirstChild("Handle")
		local attacked = 0

		for _, player in ipairs(Players:GetPlayers()) do
			if player == LocalPlayer then continue end
			if filter and not filter(player) then continue end
			attacked += 1
			for _ = 1, 6 do
				local hum, targetRoot = aliveParts(player)
				local myChar = LocalPlayer.Character
				local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
				if not (hum and hrp) then break end
				if tool.Parent ~= myChar and not equipTool(tool) then return end

				hrp.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 2.5)
				hrp.AssemblyLinearVelocity = Vector3.zero
				tool:Activate()
				if handle and typeof(firetouchinterest) == "function" then
					firetouchinterest(handle, targetRoot, 0)
					firetouchinterest(handle, targetRoot, 1)
				end
				task.wait(0.25)

				if hum.Health <= 0 then break end
			end
		end

		if attacked > 0 then cfg.everyoneKilled() end
		local myChar = LocalPlayer.Character
		local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if hrp and home then hrp.CFrame = home end
	end)

	actionBusy = false
end

task.spawn(function()
	while cfg.alive() do
		if cfg.killAllAny then killAllAnyGame() end
		task.wait(0.5)
	end
end)

----------------------------------------------------------------------
-- Silent aim
----------------------------------------------------------------------
local statsService = game:GetService("Stats")

task.spawn(function()
	while cfg.alive() do
		local root = nil
		-- wallbang also needs the murderer as the target, so it keeps this running
		if cfg.silentAim or cfg.wallbang then
			local murderer = getMurderer()
			local _, r = nil, nil
			if murderer then _, r = aliveParts(murderer) end
			root = r
		end
		silentRoot = root

		local ok, ms = pcall(function()
			return statsService.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		if ok and typeof(ms) == "number" then silentPing = ms / 1000 end
		task.wait(0.1)
	end
end)

-- Rewrites the gun's Shoot remote so the aim point is always the murderer,
-- and with wallbang the origin is moved beside him so no wall is in the way
local oldSilentNamecall
oldSilentNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
	if (cfg.silentAim or cfg.wallbang) and silentRoot and not checkcaller() and getnamecallmethod() == "FireServer"
		and typeof(self) == "Instance" and self.Name == "Shoot" and cfg.alive() then
		local parent = self.Parent
		if parent and parent.ClassName == "Tool" then
			local args = { ... }
			local pos = silentRoot.Position
			if cfg.prediction then
				pos = pos + silentRoot.AssemblyLinearVelocity * silentPing
			end
			args[2] = CFrame.new(pos)
			if cfg.wallbang then
				args[1] = wallbangOrigin(pos, silentRoot.AssemblyLinearVelocity, silentRoot.Parent)
			end
			local shotName = silentRoot.Parent and silentRoot.Parent.Name
			if shotName then task.spawn(cfg.shotFired, shotName) end
			return oldSilentNamecall(self, unpack(args))
		end
	end
	return oldSilentNamecall(self, ...)
end))

----------------------------------------------------------------------
-- Mobile buttons
----------------------------------------------------------------------
local BOMB_COOLDOWN = 20 -- seconds, my own value: the game has no Bomb Jump to read one from
local BOMB_POWER    = 70 -- upward launch speed in studs per second
local bombReadyAt   = 0
local shootBusy     = false
local lastGunImage  = nil

-- Reads the gun's icon from its tool (own gun first, then anyone holding one)
local function findGunImage()
	local candidates = {}
	local own = findTool(LocalPlayer, "Gun")
	if own then table.insert(candidates, own) end
	for _, player in ipairs(Players:GetPlayers()) do
		local tool = findTool(player, "Gun")
		if tool then table.insert(candidates, tool) end
	end
	for _, tool in ipairs(candidates) do
		local image = tool:GetAttribute("Image")
		if typeof(image) == "string" and image ~= "" then return image end
		if tool.TextureId ~= "" then return tool.TextureId end
		local assetId = tool:GetAttribute("AssetID")
		if assetId then
			return "rbxthumb://type=Asset&w=150&h=150&id=" .. tostring(assetId)
		end
	end
	return nil
end

-- Shoots the murderer from where we stand, no teleporting
mobileShootAction = function()
	if shootBusy or LocalPlayer:GetAttribute("Alive") ~= true then return end
	local murderer = getMurderer()
	local _, mRoot = nil, nil
	if murderer then _, mRoot = aliveParts(murderer) end
	local gun = findTool(LocalPlayer, "Gun")
	if not gun then
		cfg.notify("You don't own Gun", C.accent, "⚠", "Missing item")
		return
	end
	if not mRoot then return end

	shootBusy = true
	pcall(function()
		if not equipTool(gun) then return end
		local shoot = gun:FindFirstChild("Shoot")
		local myChar = LocalPlayer.Character
		local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not (shoot and hrp) then return end

		if cfg.wallbang then
			fireWallbang(shoot, mRoot)
		else
			local attachment = hrp:FindFirstChild("GunRaycastAttachment")
			local origin = attachment and attachment.WorldCFrame or hrp.CFrame
			local pos = mRoot.Position
			if cfg.prediction then
				pos = pos + mRoot.AssemblyLinearVelocity * silentPing
			end
			shoot:FireServer(origin, CFrame.new(pos))
			cfg.shotFired(murderer.Name)
		end
	end)
	task.wait(0.4)
	shootBusy = false
end

-- Launches the character straight up, then waits out the cooldown
mobileBombAction = function()
	-- needs a bomb tool in the backpack or hand
	local ownsBomb = false
	for _, holder in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack") }) do
		if holder then
			for _, tool in ipairs(holder:GetChildren()) do
				if tool:IsA("Tool") and string.find(string.lower(tool.Name), "bomb", 1, true) then ownsBomb = true end
			end
		end
	end
	if not ownsBomb then
		cfg.notify("You don't own Bomb", C.accent, "⚠", "Missing item")
		return
	end
	if os.clock() < bombReadyAt or LocalPlayer:GetAttribute("Alive") ~= true then return end
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum and hum.Health > 0) then return end

	bombReadyAt = os.clock() + BOMB_COOLDOWN
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	local v = hrp.AssemblyLinearVelocity
	hrp.AssemblyLinearVelocity = Vector3.new(v.X, BOMB_POWER, v.Z)
end

-- Round floating button that can be dragged; a tap (no drag) fires onTap
local function makeMobileButton(name, color, startPos, onTap)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = cfg.loadPos(name, startPos)
	cfg.posButtons[name] = btn
	btn.BackgroundColor3 = color
	btn.BackgroundTransparency = 0.15
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.Visible = false
	btn.ZIndex = 8
	btn.Parent = gui

	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.28, 0) -- squircle
	round.Parent = btn
	stroke(btn, Color3.fromRGB(255, 255, 255), 3, 0.1)

	local dragging, moved, startInput, startPos2 = false, false, nil, nil
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging, moved = true, false
			startInput = input.Position
			startPos2 = btn.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - startInput
			if delta.Magnitude > 8 and not cfg.lockButtons then moved = true end
			if moved then
				btn.Position = UDim2.new(
					startPos2.X.Scale, startPos2.X.Offset + delta.X,
					startPos2.Y.Scale, startPos2.Y.Offset + delta.Y
				)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if not moved then task.spawn(onTap) end
		end
	end)
	return btn
end

local shootBtn = makeMobileButton("ShootMurder", C.accent, UDim2.new(0.85, 0, 0.55, 0), function()
	mobileShootAction()
end)
local bombBtn = makeMobileButton("BombJump", Color3.fromRGB(230, 130, 30), UDim2.new(0.85, 0, 0.75, 0), function()
	mobileBombAction()
end)

-- gun icon in the middle of the Shoot Murder button
local gunIcon = Instance.new("ImageLabel")
gunIcon.AnchorPoint = Vector2.new(0.5, 0.5)
gunIcon.Position = UDim2.new(0.5, 0, 0.42, 0)
gunIcon.Size = UDim2.new(0.5, 0, 0.5, 0)
gunIcon.BackgroundTransparency = 1
gunIcon.ScaleType = Enum.ScaleType.Fit
gunIcon.Image = ""
gunIcon.ZIndex = 9
gunIcon.Parent = shootBtn

local gunFallback = Instance.new("TextLabel")
gunFallback.Size = UDim2.new(1, 0, 1, 0)
gunFallback.BackgroundTransparency = 1
gunFallback.Text = "🔫"
gunFallback.TextScaled = true
gunFallback.ZIndex = 9
gunFallback.Parent = gunIcon

local shootLabel = Instance.new("TextLabel")
shootLabel.AnchorPoint = Vector2.new(0.5, 1)
shootLabel.Position = UDim2.new(0.5, 0, 0.92, 0)
shootLabel.Size = UDim2.new(0.9, 0, 0.22, 0)
shootLabel.BackgroundTransparency = 1
shootLabel.Text = "Shoot Murder"
shootLabel.TextColor3 = C.ink
shootLabel.Font = Enum.Font.GothamBold
shootLabel.TextScaled = true
shootLabel.ZIndex = 9
shootLabel.Parent = shootBtn

-- bomb icon, label and cooldown counter on the Bomb Jump button
local bombIcon = Instance.new("TextLabel")
bombIcon.AnchorPoint = Vector2.new(0.5, 0.5)
bombIcon.Position = UDim2.new(0.5, 0, 0.42, 0)
bombIcon.Size = UDim2.new(0.5, 0, 0.5, 0)
bombIcon.BackgroundTransparency = 1
bombIcon.Text = "💣"
bombIcon.TextScaled = true
bombIcon.ZIndex = 9
bombIcon.Parent = bombBtn

local bombLabel = Instance.new("TextLabel")
bombLabel.AnchorPoint = Vector2.new(0.5, 1)
bombLabel.Position = UDim2.new(0.5, 0, 0.92, 0)
bombLabel.Size = UDim2.new(0.9, 0, 0.22, 0)
bombLabel.BackgroundTransparency = 1
bombLabel.Text = "Bomb Jump"
bombLabel.TextColor3 = C.ink
bombLabel.Font = Enum.Font.GothamBold
bombLabel.TextScaled = true
bombLabel.ZIndex = 9
bombLabel.Parent = bombBtn

local bombCooldownLabel = Instance.new("TextLabel")
bombCooldownLabel.Size = UDim2.new(1, 0, 1, 0)
bombCooldownLabel.BackgroundTransparency = 1
bombCooldownLabel.Text = ""
bombCooldownLabel.TextColor3 = C.ink
bombCooldownLabel.Font = Enum.Font.GothamBlack
bombCooldownLabel.TextScaled = true
bombCooldownLabel.Visible = false
bombCooldownLabel.ZIndex = 10
bombCooldownLabel.Parent = bombBtn

applyMobileButtons = function()
	shootBtn.Visible = cfg.mobileShoot
	shootBtn.Size = UDim2.new(0, cfg.shootSize, 0, cfg.shootSize)
	bombBtn.Visible = cfg.mobileBomb
	bombBtn.Size = UDim2.new(0, cfg.bombSize, 0, cfg.bombSize)
end
applyMobileButtons()

-- floating Rage Shoot and Kill All buttons (drag to move, tap to use)
do
	local baseApply = applyMobileButtons

	local function decorate(btn, icon, text)
		local ic = Instance.new("TextLabel")
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(0.5, 0, 0.42, 0)
		ic.Size = UDim2.new(0.5, 0, 0.5, 0)
		ic.BackgroundTransparency = 1
		ic.Text = icon
		ic.TextScaled = true
		ic.ZIndex = 9
		ic.Parent = btn

		local lb = Instance.new("TextLabel")
		lb.AnchorPoint = Vector2.new(0.5, 1)
		lb.Position = UDim2.new(0.5, 0, 0.92, 0)
		lb.Size = UDim2.new(0.9, 0, 0.22, 0)
		lb.BackgroundTransparency = 1
		lb.Text = text
		lb.TextColor3 = C.ink
		lb.Font = Enum.Font.GothamBold
		lb.TextScaled = true
		lb.ZIndex = 9
		lb.Parent = btn
	end

	local rageBtn = makeMobileButton("RageShoot", Color3.fromRGB(190, 35, 35), UDim2.new(0.7, 0, 0.55, 0), function()
		shootMurdererNow(true, true)
	end)
	decorate(rageBtn, "💥", "Rage Shoot")

	local killBtn = makeMobileButton("KillAllButton", Color3.fromRGB(120, 40, 160), UDim2.new(0.7, 0, 0.75, 0), function()
		killAllAnyGame(nil, true)
	end)
	decorate(killBtn, "☠", "Kill All")

	local flingMurdBtn = makeMobileButton("FlingMurder", Color3.fromRGB(200, 50, 50), UDim2.new(0.55, 0, 0.55, 0), function()
		if cfg.flingRole then cfg.flingRole("Murderer") end
	end)
	decorate(flingMurdBtn, "💨", "Fling Murder")

	local flingSheriffBtn = makeMobileButton("FlingSheriff", Color3.fromRGB(50, 110, 220), UDim2.new(0.55, 0, 0.75, 0), function()
		if cfg.flingRole then cfg.flingRole("Sheriff") end
	end)
	decorate(flingSheriffBtn, "💨", "Fling Sheriff")

	local tpGameBtn = makeMobileButton("TeleportGame", Color3.fromRGB(40, 150, 90), UDim2.new(0.4, 0, 0.55, 0), function()
		if cfg.teleportGame then cfg.teleportGame() end
	end)
	decorate(tpGameBtn, "🎮", "TP to Game")

	local tpLobbyBtn = makeMobileButton("TeleportLobby", Color3.fromRGB(150, 100, 40), UDim2.new(0.4, 0, 0.75, 0), function()
		if cfg.teleportLobby then cfg.teleportLobby() end
	end)
	decorate(tpLobbyBtn, "🏠", "TP to Lobby")

	applyMobileButtons = function()
		baseApply()
		tpGameBtn.Visible = cfg.mobileTpGame
		tpGameBtn.Size = UDim2.new(0, cfg.tpGameSize, 0, cfg.tpGameSize)
		tpLobbyBtn.Visible = cfg.mobileTpLobby
		tpLobbyBtn.Size = UDim2.new(0, cfg.tpLobbySize, 0, cfg.tpLobbySize)
		flingMurdBtn.Visible = cfg.mobileFlingMurd
		flingMurdBtn.Size = UDim2.new(0, cfg.flingMurdSize, 0, cfg.flingMurdSize)
		flingSheriffBtn.Visible = cfg.mobileFlingSheriff
		flingSheriffBtn.Size = UDim2.new(0, cfg.flingSheriffSize, 0, cfg.flingSheriffSize)
		rageBtn.Visible = cfg.mobileRage
		rageBtn.Size = UDim2.new(0, cfg.rageSize, 0, cfg.rageSize)
		killBtn.Visible = cfg.mobileKillAll
		killBtn.Size = UDim2.new(0, cfg.killAllSize, 0, cfg.killAllSize)
	end
	applyMobileButtons()
end

-- keeps the gun icon current and shows the Bomb Jump cooldown
task.spawn(function()
	while cfg.alive() do
		local image = findGunImage()
		if image then lastGunImage = image end
		if lastGunImage then
			gunIcon.Image = lastGunImage
			gunFallback.Visible = false
		else
			gunIcon.Image = ""
			gunFallback.Visible = true
		end

		local left = bombReadyAt - os.clock()
		if left > 0 then
			bombCooldownLabel.Text = tostring(math.ceil(left))
			bombCooldownLabel.Visible = true
			bombBtn.BackgroundTransparency = 0.6
		else
			bombCooldownLabel.Visible = false
			bombBtn.BackgroundTransparency = 0.15
		end
		task.wait(0.1)
	end
end)

----------------------------------------------------------------------
-- ESP
----------------------------------------------------------------------
local ROLE_COLORS = {
	Murderer = Color3.fromRGB(255, 60, 60),
	Sheriff  = Color3.fromRGB(70, 130, 255),
	Hero     = Color3.fromRGB(70, 130, 255),
	Innocent = Color3.fromRGB(144, 238, 144),
}

local hasDrawing = typeof(Drawing) == "table" or typeof(Drawing) == "userdata"
local espRoles, espDrawings, espHighlights = {}, {}, {}
local gunDropPart, gunDropHighlight, gunDropText = nil, nil, nil
local currentCamera = workspace.CurrentCamera

local function roleEnabled(role)
	if role == "Murderer" then return cfg.espMurderer end
	if role == "Sheriff" then return cfg.espSheriff end
	return cfg.espInnocent
end

local function newDrawing(kind, props)
	local obj = Drawing.new(kind)
	for k, v in pairs(props) do obj[k] = v end
	return obj
end

local function getDrawings(player)
	local d = espDrawings[player]
	if d then return d end
	d = {
		name       = newDrawing("Text", { Size = 15, Center = true, Outline = true, Visible = false }),
		dist       = newDrawing("Text", { Size = 14, Center = true, Outline = true, Visible = false }),
		healthBack = newDrawing("Line", { Thickness = 5, Color = Color3.new(0, 0, 0), Visible = false }),
		healthBar  = newDrawing("Line", { Thickness = 3, Visible = false }),
		tracer     = newDrawing("Line", { Thickness = 2, Visible = false }),
	}
	espDrawings[player] = d
	return d
end

local function hideDrawings(d)
	for _, obj in pairs(d) do obj.Visible = false end
end

local function removeEsp(player)
	local d = espDrawings[player]
	if d then
		for _, obj in pairs(d) do pcall(function() obj:Remove() end) end
		espDrawings[player] = nil
	end
	local h = espHighlights[player]
	if h then h:Destroy() espHighlights[player] = nil end
	espRoles[player] = nil
end
Players.PlayerRemoving:Connect(removeEsp)

-- Roles and chams refresh a few times a second instead of every frame
task.spawn(function()
	while cfg.alive() do
		for _, player in ipairs(Players:GetPlayers()) do
			if player == LocalPlayer then continue end

			local role = "Innocent"
			if findTool(player, "Knife") then
				role = "Murderer"
			elseif findTool(player, "Gun") then
				role = "Sheriff"
			end
			espRoles[player] = role

			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local show = (cfg.espChams or cfg.espFill) and roleEnabled(role) and hum ~= nil and hum.Health > 0
			local h = espHighlights[player]
			if show then
				if not h then
					h = Instance.new("Highlight")
					h.OutlineTransparency = 0
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.Parent = gui
					espHighlights[player] = h
				end
				h.Adornee = char
				h.FillTransparency = cfg.espFill and 0 or 1
				h.OutlineTransparency = cfg.espChams and 0 or 1
				h.FillColor = ROLE_COLORS[role]
				h.OutlineColor = ROLE_COLORS[role]
				h.Enabled = true
			elseif h then
				h.Enabled = false
			end
		end

		-- the dropped gun lies on the map once the sheriff dies
		if cfg.espGunDrop then
			local found = nil
			for _, inst in ipairs(workspace:GetDescendants()) do
				if inst.Name == "GunDrop" and inst:IsA("BasePart") then
					found = inst
					break
				end
			end
			gunDropPart = found
			if found and not gunDropHighlight then
				gunDropHighlight = Instance.new("Highlight")
				gunDropHighlight.FillColor = Color3.fromRGB(255, 220, 60)
				gunDropHighlight.OutlineColor = Color3.fromRGB(255, 220, 60)
				gunDropHighlight.FillTransparency = 0.4
				gunDropHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				gunDropHighlight.Parent = gui
			end
			if gunDropHighlight then
				gunDropHighlight.Adornee = found
				gunDropHighlight.Enabled = found ~= nil
			end
		else
			gunDropPart = nil
			if gunDropHighlight then gunDropHighlight.Enabled = false end
		end

		task.wait(0.25)
	end
end)

RunService.RenderStepped:Connect(function()
	if not hasDrawing or not cfg.alive() then return end
	currentCamera = workspace.CurrentCamera
	if not currentCamera then return end

	local viewport = currentCamera.ViewportSize
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer then continue end
		local d = getDrawings(player)
		local role = espRoles[player] or "Innocent"
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		if not (hum and hrp and hum.Health > 0 and roleEnabled(role)) then
			hideDrawings(d)
			continue
		end

		local top, onTop = currentCamera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
		local bottom = currentCamera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
		if not onTop or top.Z <= 0 then
			hideDrawings(d)
			continue
		end

		local color = ROLE_COLORS[role]
		local height = math.abs(bottom.Y - top.Y)
		local width = height * 0.55
		local x = top.X - width / 2
		local y = top.Y

		d.name.Visible = cfg.espName
		d.name.Color = color
		d.name.Text = player.DisplayName .. " [" .. role .. "]"
		d.name.Position = Vector2.new(top.X, y - 16)

		local dist = myRoot and math.floor((myRoot.Position - hrp.Position).Magnitude) or 0
		d.dist.Visible = cfg.espDistance
		d.dist.Color = Color3.fromRGB(255, 255, 255)
		d.dist.Text = dist .. " studs"
		d.dist.Position = Vector2.new(top.X, y + height + 2)

		local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		d.healthBack.Visible = cfg.espHealth
		d.healthBack.From = Vector2.new(x - 5, y + height)
		d.healthBack.To = Vector2.new(x - 5, y)
		d.healthBar.Visible = cfg.espHealth
		d.healthBar.Color = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 230, 100), frac)
		d.healthBar.From = Vector2.new(x - 5, y + height)
		d.healthBar.To = Vector2.new(x - 5, y + height - height * frac)

		d.tracer.Visible = cfg.espTracers
		d.tracer.Color = color
		d.tracer.From = Vector2.new(viewport.X / 2, viewport.Y)
		d.tracer.To = Vector2.new(top.X, y + height)
	end

	-- dropped gun label
	if cfg.espGunDrop and gunDropPart and gunDropPart.Parent then
		if not gunDropText then
			gunDropText = newDrawing("Text", { Size = 14, Center = true, Outline = true, Color = Color3.fromRGB(255, 220, 60), Visible = false })
		end
		local pos, onScreen = currentCamera:WorldToViewportPoint(gunDropPart.Position)
		gunDropText.Visible = onScreen and pos.Z > 0
		gunDropText.Text = "Gun Drop"
		gunDropText.Position = Vector2.new(pos.X, pos.Y - 18)
	elseif gunDropText then
		gunDropText.Visible = false
	end
end)

----------------------------------------------------------------------
-- Token stats + earnings calculator
----------------------------------------------------------------------
do
	local labelCache, lastScan = nil, 0
	local lastLabelValue, earnedSinceLabel, sessionEarned = nil, 0, 0
	local lastBag = {}

	-- 1234567 -> "1,234,567"
	local function fmt(n)
		local s = tostring(math.floor(n + 0.5))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end

	-- the game only shows your balance as "You have N Snow Tokens" in its UI
	local function parseBalance(text)
		text = string.gsub(text or "", "<[^>]+>", "")
		local digits = string.match(text, "[Yy]ou have%s+([%d,]+)%s+[Ss]now [Tt]oken")
		return digits and tonumber((string.gsub(digits, ",", "")))
	end

	local function findLabel()
		if labelCache and labelCache.Parent then return labelCache end
		labelCache = nil
		if os.clock() - lastScan < 5 then return nil end
		lastScan = os.clock()
		for _, d in ipairs(PlayerGui:GetDescendants()) do
			if d:IsA("TextLabel") and parseBalance(d.Text) then
				labelCache = d
				return d
			end
		end
		return nil
	end

	local function periodText()
		local parts = {}
		if cfg.projWeeks > 0 then table.insert(parts, cfg.projWeeks .. "w") end
		if cfg.projDays > 0 then table.insert(parts, cfg.projDays .. "d") end
		if cfg.projHours > 0 then table.insert(parts, cfg.projHours .. "h") end
		return #parts > 0 and table.concat(parts, " ") or "none"
	end

	function TokenCalc.refresh()
		local hours = cfg.projWeeks * 168 + cfg.projDays * 24 + cfg.projHours
		-- needs 2 minutes of farm time before the rate means anything
		local perHour = cfg.rateSeconds >= 120 and cfg.rateTokens / (cfg.rateSeconds / 3600) or nil
		local current = lastLabelValue and (lastLabelValue + earnedSinceLabel) or nil

		TokenCalc.current.Text = current and fmt(current) or "-"
		TokenCalc.session.Text = fmt(sessionEarned)
		TokenCalc.rate.Text = perHour and (fmt(perHour) .. "/h") or "measuring…"
		TokenCalc.period.Text = periodText()
		if perHour then
			local estimate = perHour * hours
			TokenCalc.estimate.Text = fmt(estimate)
			TokenCalc.projected.Text = current and fmt(current + estimate) or "-"
		else
			TokenCalc.estimate.Text = "-"
			TokenCalc.projected.Text = "-"
		end
	end

	function TokenCalc.resetRate()
		cfg.rateTokens = 0
		cfg.rateSeconds = 0
		saveSettings()
		TokenCalc.refresh()
	end

	-- called for every CoinCollected event: (coinType, bagCurrent)
	function TokenCalc.onCoin(coinType, current)
		local key = tostring(coinType)
		local gained = 1
		if typeof(current) == "number" then
			local prev = lastBag[key] or 0
			gained = current > prev and (current - prev) or (current < prev and current or 0)
			lastBag[key] = current
		end
		if gained <= 0 then return end
		sessionEarned += gained
		earnedSinceLabel += gained
		if cfg.autoFarm then cfg.rateTokens += gained end
	end

	function TokenCalc.onRoundStart()
		lastBag = {}
	end

	task.spawn(function()
		local tick, saveAt = 0, os.clock()
		while cfg.alive() do
			local label = findLabel()
			if label then
				local value = parseBalance(label.Text)
				if value and value ~= lastLabelValue then
					lastLabelValue, earnedSinceLabel = value, 0
				end
			end

			tick += 1
			if tick % 2 == 0 and cfg.autoFarm then cfg.rateSeconds += 1 end
			if os.clock() - saveAt > 30 then
				saveAt = os.clock()
				if cfg.autoFarm then saveSettings() end
			end

			TokenCalc.refresh()
			task.wait(0.5)
		end
	end)
end

-- Full bag (Pulse style): keeps going until everyone is hit / the murderer is dead / the round ends
local KNIFE_PARTS = { "HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso", "Head" }
local fullBagToken = 0

-- Murderer: touch every living player with the blade and activate it, no teleport
local function knifeSweep()
	local knife = findTool(LocalPlayer, "Knife")
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (knife and hum and hum.Health > 0) then return false end
	if knife.Parent ~= char then
		pcall(function() hum:EquipTool(knife) end)
		task.wait(0.15)
	end
	local handle = knife:FindFirstChild("Handle") or knife:FindFirstChildWhichIsA("BasePart")
	local anyAlive = false

	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer then continue end
		if not isRoundAlive(player) then continue end
		anyAlive = true
		if handle and typeof(firetouchinterest) == "function" then
			for _, partName in ipairs(KNIFE_PARTS) do
				local part = player.Character:FindFirstChild(partName)
				if part then
					pcall(function()
						firetouchinterest(handle, part, 0)
						firetouchinterest(handle, part, 1)
						firetouchinterest(part, handle, 0)
						firetouchinterest(part, handle, 1)
					end)
				end
			end
		end
		pcall(function() knife:Activate() end)
	end
	return anyAlive
end

-- Sheriff / hero: equip the gun and shoot the murderer from where we stand
local function gunShotAtMurderer()
	local gun = findTool(LocalPlayer, "Gun")
	if not gun then return nil end
	local murderer = getMurderer()
	if not murderer then return false end
	local _, mRoot = aliveParts(murderer)
	if not mRoot then return false end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.Health > 0) then return nil end
	if gun.Parent ~= char then
		pcall(function() hum:EquipTool(gun) end)
		task.wait(0.15)
	end
	local shoot = gun:FindFirstChild("Shoot")
	if not shoot then return nil end
	fireWallbang(shoot, mRoot)
	return true
end

local function fullBagRoutine()
	fullBagToken += 1
	local token = fullBagToken
	local lastStab, lastShot = 0, 0

	while token == fullBagToken and roundActive and bagFull do
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (hum and hum.Health > 0) then break end

		if cfg.killAll and findTool(LocalPlayer, "Knife") then
			if not knifeSweep() then break end
			-- stragglers: the stab remotes with a short teleport
			if os.clock() - lastStab > 1.5 then
				lastStab = os.clock()
				killAllPlayers()
			end
		elseif cfg.shootMurderer and findTool(LocalPlayer, "Gun") then
			if os.clock() - lastShot >= 0.4 then
				lastShot = os.clock()
				local result = gunShotAtMurderer()
				if result == false then break end -- murderer dead or gone
			end
		else
			break
		end
		task.wait(0.2)
	end

	if token ~= fullBagToken then return end

	-- teleport to the lobby once the bag is full: innocent and sheriff only, never the murderer
	do
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		local isMurderer = myRoleName() == "Murderer" or findTool(LocalPlayer, "Knife") ~= nil
		if cfg.tpLobbyOnFull and not isMurderer and roundActive and bagFull
			and hum and hum.Health > 0 and not stats.lobbyTpDone then
			stats.lobbyTpDone = true
			if cfg.teleportLobby then cfg.teleportLobby() end
			return
		end
	end

	-- reset only as a plain innocent: murderer and sheriff keep their role
	local role = myRoleName()
	local armed = role == "Murderer" or role == "Sheriff"
		or findTool(LocalPlayer, "Knife") ~= nil
		or findTool(LocalPlayer, "Gun") ~= nil
	if cfg.resetOnFull and not armed and roundActive and bagFull then
		resetCharacter()
	end
end

-- only one full-bag routine at a time
local fullBagRunning = false
local function startFullBag()
	if fullBagRunning then return end
	fullBagRunning = true
	task.spawn(function()
		pcall(fullBagRoutine)
		fullBagRunning = false
	end)
end

-- late weapon: the bag was already full when the gun / knife arrived (dropped gun, role swap),
-- so the routine that started at full bag ended early. Start it again as soon as we hold one.
task.spawn(function()
	while cfg.alive() do
		if roundActive and bagFull and not fullBagRunning and not stats.lobbyTpDone and LocalPlayer:GetAttribute("Alive") == true then
			local lateGun = cfg.shootMurderer and findTool(LocalPlayer, "Gun") and getMurderer()
			local lateKnife = cfg.killAll and findTool(LocalPlayer, "Knife")
			if lateGun or lateKnife then startFullBag() end
		end
		task.wait(0.4)
	end
end)

do
	local gp = ReplicatedStorage:FindFirstChild("Remotes")
	gp = gp and gp:FindFirstChild("Gameplay")
	if gp then
		local coinEv  = gp:FindFirstChild("CoinCollected")
		local startEv = gp:FindFirstChild("RoundStart")
		local endEv   = gp:FindFirstChild("RoundEndFade")
		local roleEv  = gp:FindFirstChild("RoleSelect")
		local coinsStartedEv = gp:FindFirstChild("CoinsStarted")

		-- first argument of RoleSelect is our own role
		if roleEv then
			roleEv.OnClientEvent:Connect(function(role)
				if typeof(role) == "string" then
					myRole = role
					cfg.notify("You have got " .. role, cfg.roleColors[role] or C.accent, "🎭", "Round role", role)
				end
			end)
		end
		if coinsStartedEv then
			coinsStartedEv.OnClientEvent:Connect(function()
				roundActive = true
				bagFull = false
				stats.lobbyTpDone = false
				TokenCalc.onRoundStart()
			end)
		end

		if coinEv then
			-- args seen: (coinType, current, max)
			coinEv.OnClientEvent:Connect(function(coinType, current, max)
				TokenCalc.onCoin(coinType, current)
				local eventFull = false
				if typeof(max) == "number" and max > 0 then
					bagMax = max
					eventFull = typeof(current) == "number" and current >= max
				end
				if typeof(current) == "number" then
					stats.coins = current
					coinStat.Text = tostring(current)
				else
					stats.coins += 1
					coinStat.Text = tostring(stats.coins)
				end
				if eventFull and not bagFull then
					bagFull = true
					stats.lobbyTpDone = false
					cfg.notify("Full bag reached!", Color3.fromRGB(255, 205, 70), "💰", "Bag", "Full bag reached!")
					startFullBag()
				end
			end)
		end
		if startEv then
			startEv.OnClientEvent:Connect(function()
				roundActive = true
				bagFull = false
				stats.lobbyTpDone = false
				stats.coins = 0
				coinStat.Text = "0"
				bagMax = cfg.bagMax
				TokenCalc.onRoundStart()
			end)
		end
		if endEv then
			endEv.OnClientEvent:Connect(function()
				roundActive = false
				bagFull = false
				myRole = nil
				stats.gameSpawn = nil
			end)
		end
	end
end

local function isTargetCoin(part, strict)
	if not part:IsA("BasePart") or not part:FindFirstChild("TouchInterest") then
		return false
	end
	if part:GetAttribute("Collected") then
		return false
	end
	local id = part:GetAttribute("CoinID")
	if strict then
		return typeof(id) == "string"
			and string.find(string.lower(id), string.lower(cfg.coinName), 1, true) ~= nil
	end
	return part.Name == "Coin_Server" or id ~= nil
end

-- Avoid Murderer (Pulse scoring): the murderer is refreshed 4 times a second.
-- Coins inside the radius are skipped, coins inside twice the radius are only less attractive.
-- Nil when the feature is off or when we are the murderer ourselves.
local dangerRoot = nil

task.spawn(function()
	while cfg.alive() do
		local root = nil
		if cfg.avoidMurder and getRole(LocalPlayer) ~= "Murderer" and not findTool(LocalPlayer, "Knife") then
			local murderer = getMurderer()
			local r = nil
			if murderer then _, r = aliveParts(murderer) end
			root = r
		end
		dangerRoot = root
		task.wait(0.25)
	end
end)

-- math.huge = never take this coin, otherwise extra cost added to its distance
local function murderPenalty(position)
	if not dangerRoot then return 0 end
	local d = (position - dangerRoot.Position).Magnitude
	if d < cfg.murderDistance then return math.huge end
	if d < cfg.murderDistance * 2 then return (cfg.murderDistance * 2 - d) * 2 end
	return 0
end

local function coinSafe(coin)
	return murderPenalty(coin.Position) < math.huge
end

-- true while the murderer is closer to us than the avoid radius
local function murdererTooClose(hrp)
	if not dangerRoot then return false end
	local away = hrp.Position - dangerRoot.Position
	return Vector3.new(away.X, 0, away.Z).Magnitude < cfg.murderDistance
end

-- Other players' positions and velocities, used to see who is racing for a coin
local function snapshotRivals()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player:GetAttribute("Alive") ~= false then
			local pc = player.Character
			local pr = pc and pc:FindFirstChild("HumanoidRootPart")
			local ph = pc and pc:FindFirstChildOfClass("Humanoid")
			if pr and ph and ph.Health > 0 then
				table.insert(list, { pos = pr.Position, vel = pr.AssemblyLinearVelocity })
			end
		end
	end
	return list
end

-- true when a rival is closer to the coin than we are and is on it or running at it
local function coinContested(coinPos, myPos, rivals)
	local myDist = (coinPos - myPos).Magnitude
	for _, rival in ipairs(rivals) do
		local offset = coinPos - rival.pos
		local flatOffset = Vector3.new(offset.X, 0, offset.Z)
		local d = offset.Magnitude
		if d < myDist and d < 70 then
			if d < 8 or flatOffset.Magnitude < 0.1 then return true end
			local flatVel = Vector3.new(rival.vel.X, 0, rival.vel.Z)
			if flatVel.Magnitude > 4 and flatVel.Unit:Dot(flatOffset.Unit) > 0.7 then
				return true
			end
		end
	end
	return false
end

-- Coins are the Coin_Server parts inside each map's CoinContainer; CoinID says which currency
-- Coins a rival is racing for are only a fallback: if the rival misses it, it is still there and we take it
local function nearestCoin(fromPos, skip)
	local bestStrict, sStrict, dStrict = nil, math.huge, math.huge
	local bestAny, sAny, dAny = nil, math.huge, math.huge
	local cStrict, csStrict, cdStrict = nil, math.huge, math.huge
	local cAny, csAny, cdAny = nil, math.huge, math.huge
	-- Teleport is instant, so racing rivals never matters there
	local rivals = (cfg.avoidContested and cfg.mode ~= "Teleport") and snapshotRivals() or nil

	for _, m in ipairs(workspace:GetChildren()) do
		local container = m:FindFirstChild("CoinContainer")
		if container then
			for _, part in ipairs(container:GetChildren()) do
				if isTargetCoin(part, false) and not (skip and skip[part] and skip[part] > os.clock()) then
					local penalty = murderPenalty(part.Position)
					if penalty < math.huge then
						local d = (fromPos - part.Position).Magnitude
						local score = d + penalty
						local isStrict = isTargetCoin(part, true)
						if rivals and #rivals > 0 and coinContested(part.Position, fromPos, rivals) then
							if score < csAny then cAny, csAny, cdAny = part, score, d end
							if score < csStrict and isStrict then cStrict, csStrict, cdStrict = part, score, d end
						else
							if score < sAny then bestAny, sAny, dAny = part, score, d end
							if score < sStrict and isStrict then
								bestStrict, sStrict, dStrict = part, score, d
							end
						end
					end
				end
			end
		end
	end

	-- prefer free snow tokens, then free coins, then contested ones so the farm never sits idle
	if bestStrict then return bestStrict, dStrict end
	if bestAny then return bestAny, dAny end
	if cStrict then return cStrict, cdStrict end
	return cAny, cdAny
end

-- executed mid-round: coins already exist, so the round is running
if nearestCoin(Vector3.zero) then
	roundActive = true
end

-- set while a fling is in progress: pauses farming (and noclip) so the collision can happen
local flingBusy = false

----------------------------------------------------------------------
-- Auto grab gun: when the sheriff dies the gun lies on the map as a part named "GunDrop"
----------------------------------------------------------------------
local gunGrabBusy = false
local dropList = {}
local dropSeen, dropSeenAt = nil, 0

-- tracks every GunDrop part the moment it appears, no heavy scans
local function trackDrop(inst)
	if inst.Name == "GunDrop" and inst:IsA("BasePart") then table.insert(dropList, inst) end
end
for _, inst in ipairs(workspace:GetDescendants()) do trackDrop(inst) end
workspace.DescendantAdded:Connect(function(inst)
	trackDrop(inst)
	if inst.Name == "GunDrop" and inst:IsA("BasePart") and os.clock() - (cfg._lastDropNote or -10) > 2 then
		cfg._lastDropNote = os.clock()
		cfg.notify("The gun has dropped", Color3.fromRGB(255, 205, 70), "🔫", "Gun drop")
	end
end)

local function findGunDrop()
	for i = #dropList, 1, -1 do
		local drop = dropList[i]
		if drop.Parent and drop:IsDescendantOf(workspace) then return drop end
		table.remove(dropList, i)
	end
	return nil
end

-- every body part of ours touches the drop (Pulse's pickup)
local function touchDrop(drop)
	if typeof(firetouchinterest) ~= "function" then return end
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetChildren()) do
		local target = part
		if part:IsA("Accessory") then target = part:FindFirstChild("Handle") end
		if target and target:IsA("BasePart") then
			pcall(function()
				firetouchinterest(target, drop, 0)
				firetouchinterest(target, drop, 1)
			end)
		end
	end
end

local function grabDroppedGun()
	if gunGrabBusy or flingBusy then return end
	if LocalPlayer:GetAttribute("Alive") ~= true then return end
	-- only a living plain innocent picks it up: murderer / sheriff / gun owners skip
	local role, dead = getRole(LocalPlayer)
	if dead or role ~= "Innocent" then return end
	if findTool(LocalPlayer, "Gun") or findTool(LocalPlayer, "Knife") then return end

	local drop = findGunDrop()
	if not drop then dropSeen = nil return end
	-- the drop must lie still for a moment before we go for it
	if dropSeen ~= drop then dropSeen, dropSeenAt = drop, os.clock() end
	if os.clock() - dropSeenAt < 0.8 then return end

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	gunGrabBusy = true
	flingBusy = true -- pauses the farm while we pick it up
	local home = hrp.CFrame

	pcall(function()
		-- touch it from where we stand first, then walk onto it
		local t0 = os.clock()
		while not findTool(LocalPlayer, "Gun") and os.clock() - t0 < 2.5 and drop.Parent do
			touchDrop(drop)
			if os.clock() - t0 > 0.35 and hrp.Parent then
				hrp.CFrame = drop.CFrame
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
			task.wait(0.1)
		end
		if hrp.Parent then
			hrp.CFrame = home
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end)

	flingBusy = false
	gunGrabBusy = false
end

task.spawn(function()
	while cfg.alive() do
		if cfg.autoGrabGun and roundActive then
			pcall(grabDroppedGun)
		end
		task.wait(0.15)
	end
end)

-- only farm while we are alive in the round; lobby players have Alive = false
-- set for 2 seconds every 20-25 seconds so other players can collect without being followed
local farmPaused = false

task.spawn(function()
	while cfg.alive() do
		task.wait(math.random(200, 250) / 10)
		-- the murderer never pauses; the role resets every round, so sheriff / innocent pause again
		local isMurderer = myRoleName() == "Murderer" or findTool(LocalPlayer, "Knife") ~= nil
		if cfg.periodicPause and cfg.autoFarm and roundActive and not bagFull and not isMurderer then
			farmPaused = true
			-- noclip turns off during the pause, so go back to the spawn and hold there (no falling off the map)
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and stats.spawnFor == char and stats.spawnCFrame then
				local t0 = os.clock()
				while os.clock() - t0 < 2 and hrp.Parent do
					hrp.CFrame = stats.spawnCFrame
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					RunService.Heartbeat:Wait()
				end
			else
				task.wait(2)
			end
			farmPaused = false
		end
	end
end)

local function canFarm()
	return cfg.alive() and cfg.autoFarm and not farmPaused and roundActive and not bagFull and not flingBusy and LocalPlayer:GetAttribute("Alive") == true
end

local function touchCoin(hrp, coin)
	if typeof(firetouchinterest) == "function" then
		pcall(function()
			firetouchinterest(hrp, coin, 0)
			firetouchinterest(hrp, coin, 1)
		end)
		return true
	end
	return false
end

local function waitCollected(coin, timeout)
	local t0 = os.clock()
	while canFarm() and coin.Parent and coin:FindFirstChild("TouchInterest")
		and os.clock() - t0 < timeout do
		task.wait()
	end
end

-- Keeps the character from falling / being flung while we hold a position
local function freeze(hrp)
	hrp.AssemblyLinearVelocity  = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

-- Distance from Murder: when he gets inside the chosen distance, step away from him
-- onto solid ground. Returns true if the farm should skip this tick.
local function keepDistance(hrp)
	if not murdererTooClose(hrp) then return false end

	local away = hrp.Position - dangerRoot.Position
	local flat = Vector3.new(away.X, 0, away.Z)
	local direction = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
	local target = dangerRoot.Position + direction * (cfg.murderDistance + 4)

	-- only move onto real ground, otherwise just hold still this tick
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character }
	local hit = workspace:Raycast(target + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
	if hit then
		hrp.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0))
	end
	freeze(hrp)
	return true
end

-- remembers each part's original collision so it can be restored afterwards
local noclipOriginal = setmetatable({}, { __mode = "k" })

local function setNoclip(on)
	local char = LocalPlayer.Character
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			if on then
				if noclipOriginal[p] == nil then noclipOriginal[p] = p.CanCollide end
				p.CanCollide = false
			elseif noclipOriginal[p] ~= nil then
				p.CanCollide = noclipOriginal[p]
				noclipOriginal[p] = nil
			end
		end
	end
end

-- noclip stays on for as long as the farm is running, in every mode
local noclipActive = false
local savedOcclusion = nil
RunService.Stepped:Connect(function()
	if canFarm() then
		if not noclipActive then
			savedOcclusion = LocalPlayer.DevCameraOcclusionMode
			LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
		end
		setNoclip(true)
		noclipActive = true
	elseif noclipActive then
		setNoclip(false)
		noclipActive = false
		if savedOcclusion then LocalPlayer.DevCameraOcclusionMode = savedOcclusion end
	end
end)

-- 1) TELEPORT: snap to each coin, one after another, until bag is full
local function farmTeleport(hrp, coin)
	hrp.CFrame = coin.CFrame
	freeze(hrp)
	touchCoin(hrp, coin)
	waitCollected(coin, 0.5)
end

-- 2) WALKING: the character walks to each coin by itself, noclip is already on
local walkTrack, walkTrackChar = nil, nil
local walkActive = false

local function stopWalkAnim()
	if walkTrack then pcall(function() walkTrack:Stop(0.1) end) end
end

-- gives the humanoid back to normal physics once walking stops
local function restoreWalking()
	if not walkActive then return end
	walkActive = false
	stopWalkAnim()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum:GetState() == Enum.HumanoidStateType.Physics then
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

-- loads the character's own walk animation so it looks like normal walking
local function getWalkTrack(char, hum)
	if walkTrack and walkTrackChar == char then return walkTrack end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local animate = char:FindFirstChild("Animate")
	local walkFolder = animate and animate:FindFirstChild("walk")
	local walkAnim = walkFolder and walkFolder:FindFirstChildOfClass("Animation")
	local animation = Instance.new("Animation")
	if walkAnim then
		animation.AnimationId = walkAnim.AnimationId
	elseif hum.RigType == Enum.HumanoidRigType.R15 then
		animation.AnimationId = "rbxassetid://507777826"
	else
		animation.AnimationId = "rbxassetid://180426354"
	end
	local track = animator:LoadAnimation(animation)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Action
	walkTrack, walkTrackChar = track, char
	return track
end

local function farmWalking(hrp)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local track = getWalkTrack(char, hum)

	local coin, t0, lastRepick = nil, os.clock(), 0
	while canFarm() and cfg.mode == "Walking" do
		-- pick the nearest coin again as soon as the current one is gone
		if not (coin and coin.Parent and coin:FindFirstChild("TouchInterest")) then
			coin = nearestCoin(hrp.Position)
			t0 = os.clock()
			lastRepick = os.clock()
			if not coin then break end
		elseif cfg.avoidContested and os.clock() - lastRepick > 0.3 then
			-- re-check the race: switch if a rival is now heading for this coin, switch back if they missed
			lastRepick = os.clock()
			local better = nearestCoin(hrp.Position)
			if better and better ~= coin then coin, t0 = better, os.clock() end
		end
		if os.clock() - t0 > 6 then break end
		-- the murderer got close or reached this coin: let the main loop back off
		if not coinSafe(coin) or murdererTooClose(hrp) then break end

		walkActive = true
		if hum:GetState() ~= Enum.HumanoidStateType.Physics then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end
		if not track.IsPlaying then track:Play(0.1) end
		track:AdjustSpeed(math.clamp(cfg.farmSpeed / 16, 0.6, 3))

		local dt = RunService.Heartbeat:Wait()
		local pos = hrp.Position
		local offset = coin.Position - pos
		local dist = offset.Magnitude

		if dist < 2.5 then
			touchCoin(hrp, coin)
		else
			-- step toward the coin every frame, facing where we walk
			local newPos = pos + offset.Unit * math.min(cfg.farmSpeed * dt, dist)
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local look = flat.Magnitude > 0.1 and flat.Unit or hrp.CFrame.LookVector
			hrp.CFrame = CFrame.lookAt(newPos, newPos + look)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	stopWalkAnim()
end

-- 3) FAST: glide to each coin at the configured Farm Speed.
-- Same per-frame stepping as Walking (no tweens fighting the physics), so the
-- character stays upright, never gets flung and never drops through the map.
local lastSafePos, lastSafeAt = nil, 0

-- logs why we died, and drops the stale safe spot from the previous life or map
local function watchDeath(char)
	lastSafePos = nil
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Died:Connect(function()
		warn(string.format("[Autofarm] died | mode=%s farm=%s bag=%d/%d full=%s scriptReset=%s",
			cfg.mode, tostring(cfg.autoFarm), stats.coins, bagMax, tostring(bagFull), tostring(resetting)))
	end)
end
if LocalPlayer.Character then task.spawn(watchDeath, LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(watchDeath)
local fastSkip = setmetatable({}, { __mode = "k" }) -- coins we just touched, ignored briefly
local FAST_SPEED_SCALE = 0.7  -- Fast mode moves at 70% of the Farm Speed slider
local FAST_SPEED_MAX   = 45   -- hard cap in studs per second, so it never looks like a blur
local FAST_SETTLE      = 0.1  -- short pause after each pickup so it registers and the pace stays natural

local function farmFast(hrp)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	local coin, t0, lastRepick = nil, os.clock(), 0
	lastSafePos = nil
	while canFarm() and cfg.mode == "Fast" do
		if not hrp.Parent or hum.Health <= 0 then break end

		-- pick the nearest coin again as soon as the current one is gone
		if not (coin and coin.Parent and coin:FindFirstChild("TouchInterest")) then
			coin = nearestCoin(hrp.Position, fastSkip)
			t0 = os.clock()
			lastRepick = os.clock()
			if not coin then break end
		elseif cfg.avoidContested and os.clock() - lastRepick > 0.3 then
			-- re-check the race: switch if a rival is now heading for this coin, switch back if they missed
			lastRepick = os.clock()
			local better = nearestCoin(hrp.Position, fastSkip)
			if better and better ~= coin then coin, t0 = better, os.clock() end
		end
		if os.clock() - t0 > 6 then break end
		-- the murderer got close or reached this coin: let the main loop back off
		if not coinSafe(coin) or murdererTooClose(hrp) then break end

		walkActive = true -- keeps the hold below active until restoreWalking() runs
		if hum:GetState() ~= Enum.HumanoidStateType.Physics then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end

		local dt = RunService.Heartbeat:Wait()
		local pos = hrp.Position

		-- void protection: if we ever end up below the map, go back to the last good spot
		if pos.Y < workspace.FallenPartsDestroyHeight + 60 then
			-- only trust a safe spot from the last few seconds, a stale one can drop us into the void
			if not (lastSafePos and os.clock() - lastSafeAt < 3) then break end
			hrp.CFrame = CFrame.new(lastSafePos)
			pos = lastSafePos
		else
			lastSafePos, lastSafeAt = pos, os.clock()
		end

		local offset = coin.Position - pos
		local dist = offset.Magnitude

		if dist < 3.5 then
			-- touch it and head straight for the next coin, no waiting for the server
			touchCoin(hrp, coin)
			fastSkip[coin] = os.clock() + 0.7
			coin = nil
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			task.wait(FAST_SETTLE)
		else
			local speed = math.clamp(cfg.farmSpeed * FAST_SPEED_SCALE, 4, FAST_SPEED_MAX)
			local step = math.min(speed * dt, dist)
			local newPos = pos + offset.Unit * step
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local look = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
			if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
			hrp.CFrame = CFrame.lookAt(newPos, newPos + look.Unit)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

-- while Walking/Fast is active, cancel gravity every physics step so the short gaps
-- between coins can't pull the (noclipping) character through the floor
RunService.Heartbeat:Connect(function()
	if walkActive and canFarm() and (cfg.mode == "Fast" or cfg.mode == "Walking") then
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
	end
end)

-- FLING (ported from Pulse): our root is placed on the target with a huge downward velocity
-- and spin, the target is pushed through the floor, then we snap back to where we were.
local pulseFlingDown
do
	local workspace2, players, runService, localPlayer = workspace, Players, RunService, LocalPlayer
	local function PulseFC(instance, name, recursive) return instance:FindFirstChild(name, recursive) end
	local function PulseFCC(instance, name) return instance:FindFirstChildOfClass(name) end
	local entries = { busy = false, fpdh = nil }
	local function isActive2()
		local ok, ping = pcall(function() return localPlayer:GetNetworkPing() end)
		return ok and tonumber(ping) or 0.08
	end

		pulseFlingDown = function(argument4, maximumValue, calculatedValue)
			calculatedValue = calculatedValue or {}
			if entries.busy then
				return false, "busy"
			end
			if not (argument4 and argument4.Parent) then
				return false, "no-target"
			end
			local cameraSubject = PulseFCC(argument4, "Humanoid")
			local calculatedValue2 = PulseFC(argument4, "HumanoidRootPart") or PulseFC(argument4, "Head")
			if cameraSubject and calculatedValue2 then
				if cameraSubject.Health <= 0 then
					return false, "dead"
				end
			else
				return false, "dead"
			end
			local character = localPlayer.Character
			local calculatedValue3 = character and PulseFCC(character, "Humanoid")
			local calculatedValue4 = character and PulseFC(character, "HumanoidRootPart")
			if calculatedValue3 and calculatedValue4 then
				if calculatedValue3.Health <= 0 then
					return false, "me"
				end
			else
				return false, "me"
			end
			entries.busy = true
			maximumValue = tonumber(maximumValue) or 0.8
			local getgenvResult = getgenv()
			getgenvResult.__pulseManualFling = true
			getgenvResult.__pulseTouchFlinging = true
			getgenvResult.__pulseInvisPause = os.clock() + maximumValue + 1.5
			if entries.fpdh == nil then
				entries.fpdh = workspace2.FallenPartsDestroyHeight
			end
			local transform = calculatedValue.home or calculatedValue4.CFrame
			local camera = workspace2.CurrentCamera
			local cameraSubject2, getStateEnabledResult, platformStand = camera and camera.CameraSubject, true, false
			pcall(function()
				getStateEnabledResult = calculatedValue3:GetStateEnabled(Enum.HumanoidStateType.Seated)
			end)
			pcall(function()
				platformStand = calculatedValue3.PlatformStand
			end)
			pcall(function()
				workspace2.FallenPartsDestroyHeight = 0 / 0
			end)
			pcall(function()
				calculatedValue3:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
			end)
			if calculatedValue.cam ~= false then
				pcall(function()
					if camera then
						camera.CameraSubject = cameraSubject
					end
				end)
			end
			local entries2 = {}
			pcall(function()
				for unused, instance in ipairs(argument4:GetDescendants()) do
					if instance:IsA("BasePart") then
						entries2[#entries2 + 1] = { instance, instance.CanCollide }
					end
				end
			end)
			local function isActive3()
				for index = 1, #entries2, 1 do
					local entry = entries2[index][1]
					if entry.Parent then
						if entry.CanCollide then
							pcall(function()
								entry.CanCollide = false
							end)
						end
					end
				end
			end
			isActive3()
			local calculatedValue5 = tonumber(rawget(getgenvResult, "__pulseFlingDownV")) or 120000
			local y = calculatedValue2.Position.Y
			local localPlayer2 = rawget(getgenvResult, "__pulseAimX")
			local success = localPlayer2 and tonumber(localPlayer2.L) or 0.16
			local calculatedValue6, entries3, counter, calculatedValue7 =
				tonumber(rawget(getgenvResult, "__pulseFlingLead")) or math.clamp(
					success + isActive2() * 2 + 0.05,
					0.15,
					0.6
				),
				{ 1.4, 0.5, 2.3, 0.9 },
				0
			local entries4 = {}
			localPlayer2, success = pcall(function()
				return cameraSubject.MoveDirection.Magnitude * cameraSubject.WalkSpeed
			end)
			local zero = calculatedValue2.AssemblyLinearVelocity
			if zero.Magnitude > 1500 then
				counter = 1
				zero = Vector3.zero
			else
			end
			local magnitude, magnitude2 = Vector3.new(zero.X, 0, zero.Z).Magnitude
			if localPlayer2 and success > 2 or magnitude > 3 or counter > 0 then
				maximumValue = math.max(maximumValue, 1.2)
				magnitude2 = maximumValue
			else
				magnitude2 = maximumValue
			end
			local value = counter
			entries.leadMem = entries.leadMem or {}
			localPlayer2 = players:GetPlayerFromCharacter(argument4)
			success = localPlayer2 and localPlayer2.UserId
			localPlayer2 = success and entries.leadMem[success] or nil
			if localPlayer2 then
				zero = math.huge
			end
			local entries5, entry, calculatedValue8 = {}, 1
			local calculatedValue9 = tonumber(rawget(getgenvResult, "__pulseFlingMaxSpeed")) or 20
			if localPlayer2 then
				math.max(0.3, localPlayer2 - 0.25)
				calculatedValue = localPlayer2 + 0.25
			end
			local value2, value3
			local entries6, position = { 0, 0.3, 0.55, 0.8 }
			local assemblyLinearVelocity = Vector3.zero
			local now, counter, enabled2, text, y2, y3, position2 = os.clock(), 0, false, "timeout", 0, y
			local position3, enabled3 = calculatedValue2.Position, false
			local raycastParams = RaycastParams.new()
			raycastParams.FilterType = Enum.RaycastFilterType.Exclude
			raycastParams.FilterDescendantsInstances = { character, argument4 }
			pcall(function()
				raycastParams.RespectCanCollide = true
			end)
			local connection = runService.Stepped:Connect(function()
				if enabled2 then
					return
				end
				pcall(function()
					calculatedValue4.AssemblyLinearVelocity = assemblyLinearVelocity
					calculatedValue4.AssemblyAngularVelocity = assemblyLinearVelocity
				end)
				isActive3()
			end)
			local connection2 = runService.Heartbeat:Connect(function()
				if enabled2 then
					return
				end
				counter += 1
				if argument4.Parent then
					if calculatedValue2.Parent then
						if cameraSubject.Health <= 0 then
							enabled2, text = true, "gone"
							return
						end
					else
						enabled2, text = true, "gone"
						return
					end
				else
					enabled2, text = true, "gone"
					return
				end
				if calculatedValue4.Parent then
					if calculatedValue3.Health <= 0 then
						enabled2, text = true, "me"
						return
					end
				else
					enabled2, text = true, "me"
					return
				end
				local position4, result, now2 =
					calculatedValue2.Position, calculatedValue2.AssemblyLinearVelocity, os.clock()
				if result.Magnitude > 1500 then
					value += 1
				end
				local calculatedValue
				if (position4 - position3).Magnitude > 60 then
					if value == 0 then
						enabled2, text = true, "tp-target"
						return
					end
					calculatedValue7 = calculatedValue7 or now2
					if now2 - calculatedValue7 > 0.35 then
						if position4.Y < y - 25 then
							enabled2, text = true, "down"
							return
						end
						if (position4 - position3).Magnitude > 300 then
							enabled2, text = true, "tp-target"
							return
						end
						position3, calculatedValue7, calculatedValue = position4, nil, position4
					else
						calculatedValue = position3
					end
				else
					calculatedValue7, position3, calculatedValue = nil, position4, position4
				end
				entries4[#entries4 + 1] = { now2, calculatedValue }
				while #entries4 > 2 and now2 - entries4[1][1] > 0.25 do
					table.remove(entries4, 1)
				end
				position4 = nil
				if value > 0 then
					local calculatedValue2 = now2 - entries4[1][1]
					position4 = calculatedValue2 > 0.06 and (calculatedValue - entries4[1][2]) / calculatedValue2
						or Vector3.zero
				else
					position4 = result
				end
				if position2 then
					if (calculatedValue4.Position - position2).Magnitude > 30 then
						enabled2, text, enabled3 = true, "tp-me", true
						return
					end
				end
				if position4.Y < y2 then
					y2 = position4.Y
				end
				if calculatedValue.Y < y3 then
					y3 = calculatedValue.Y
				end
				if calculatedValue.Y < y - 25 then
					enabled2, text = true, "down"
					return
				end
				if position4.Y < -250 then
					enabled2, text = true, "falling"
					return
				end
				if os.clock() - now > magnitude2 then
					enabled2 = true
					return
				end
				if calculatedValue8 then
					if (calculatedValue4.Position - calculatedValue8).Magnitude > 60 then
						if (calculatedValue - calculatedValue8).Magnitude > 55 then
							enabled2, text = true, "far"
							return
						end
					end
				end
				local success2, result2, calculatedValue2, value4 =
					Vector3.new(position4.X, 0, position4.Z), pcall(function()
						return cameraSubject.MoveDirection, cameraSubject.WalkSpeed
					end)
				local value5
				if result2 and calculatedValue2 and calculatedValue2.Magnitude > 0.1 then
					local calculatedValue7, interpolatedValue = Vector3.new(calculatedValue2.X, 0, calculatedValue2.Z).Unit
						* math.clamp(tonumber(value4) or 16, 0, 60)
					if success2.Magnitude > 40 then
						interpolatedValue = success2
					else
						interpolatedValue = calculatedValue7:Lerp(success2, 0.25)
					end
					value5 = interpolatedValue
				else
					value5 = success2
				end
				local calculatedValue7 = value5.Magnitude > 2
				local now3 = os.clock()
				local entry2, value6, value7
				if calculatedValue7 then
					if position then
						if value3 then
							position4, now2 =
								30 * math.clamp(now3 - value3, 0.004166666666666667, 0.05),
								Vector3.new(calculatedValue.X - position.X, 0, calculatedValue.Z - position.Z)
							now2 = if now2.Magnitude > position4 then now2.Unit * position4 else now2
							position = Vector3.new(position.X + now2.X, calculatedValue.Y, position.Z + now2.Z)
						else
							position = calculatedValue
						end
					else
						position = calculatedValue
					end
					calculatedValue2 = counter % 8
					entry = entries6[calculatedValue2 % 4 + 1]
					local calculatedValue10, calculatedValue11 = value5 * entry
					if calculatedValue10.Magnitude > 25 then
						calculatedValue10 = calculatedValue10.Unit * 25
						calculatedValue11 = calculatedValue10
					else
						calculatedValue11 = calculatedValue10
					end
					if calculatedValue11.Magnitude > 0.1 then
						success2, result = pcall(function()
							local value8, value9 = position, calculatedValue11
							return workspace2:Raycast(value8, value9, raycastParams)
						end)
						if success2 and result then
							calculatedValue11 = calculatedValue11.Unit * math.max(0, result.Distance - 1.5)
						else
						end
					else
					end
					entries5[#entries5 + 1] = { now3, entry }
					while #entries5 > 0 and now3 - entries5[1][1] > 1.2 do
						table.remove(entries5, 1)
					end
					calculatedValue = position + calculatedValue11
					entry2 = calculatedValue2 < 4 and 1.4 or -0.6
					value6, value7 = calculatedValue, entry2
				else
					value4 = counter
					entry2 = entries3[value4 % #entries3 + 1]
					value6, value7 = calculatedValue, entry2
				end
				pcall(function()
					calculatedValue3.PlatformStand = true
					local position5 = Vector3.new(value6.X, math.max(value6.Y, y - 3) + value7, value6.Z)
					if value2 then
						if value3 then
							if calculatedValue7 then
							else
								local calculatedValue10, position6 =
									calculatedValue9 * math.clamp(now3 - value3, 0.004166666666666667, 0.05),
									Vector3.new(position5.X - value2.X, 0, position5.Z - value2.Z)
								if position6.Magnitude > calculatedValue10 then
									local value8 = value2
									local calculatedValue = value8 + position6.Unit * calculatedValue10
									position5 = Vector3.new(calculatedValue.X, position5.Y, calculatedValue.Z)
								else
								end
							end
						else
						end
					else
					end
					local enabled4 = workspace2:Raycast(position5, Vector3.new(0, -15, 0), raycastParams) ~= nil
					if enabled4 then
					else
						local value8 = position3
						local position6 = Vector3.new(value8.X, math.max(value8.Y, y - 3) + value7, value8.Z)
						if
							calculatedValue7
							or not value2
							or Vector3.new(position6.X - value2.X, 0, position6.Z - value2.Z).Magnitude
								<= calculatedValue9 * 0.05
						then
							if workspace2:Raycast(position6, Vector3.new(0, -15, 0), raycastParams) ~= nil then
								position5, enabled4 = position6, true
							else
							end
						else
						end
					end
					if calculatedValue7 then
						local unit = value5.Unit
						calculatedValue4.CFrame = CFrame.lookAt(position5, position5 + Vector3.new(-unit.Z, 0, unit.X))
					else
						calculatedValue4.CFrame = CFrame.new(position5)
					end
					calculatedValue4.AssemblyAngularVelocity = assemblyLinearVelocity
					if enabled4 then
						if calculatedValue7 then
							calculatedValue4.AssemblyLinearVelocity = Vector3.new(value5.X, -calculatedValue5, value5.Z)
							local calculatedValue = tonumber(rawget(getgenvResult, "__pulseFlingSpin")) or 60000
							calculatedValue4.AssemblyAngularVelocity =
								Vector3.new(calculatedValue, calculatedValue, calculatedValue)
						else
							calculatedValue4.AssemblyLinearVelocity = Vector3.new(0, -calculatedValue5, 0)
						end
					else
						calculatedValue4.AssemblyLinearVelocity = assemblyLinearVelocity
					end
					position2, value2, value3 = calculatedValue4.Position, position5, now3
					calculatedValue8 = calculatedValue8 or position5
				end)
			end)
			while cfg.alive() do
				localPlayer2 = not enabled2 and os.clock() - now < magnitude2 + 0.5
				if not localPlayer2 then
					break
				end
				runService.Heartbeat:Wait()
			end
			enabled2 = true
			pcall(function()
				connection2:Disconnect()
			end)
			pcall(function()
				connection:Disconnect()
			end)
			local function success2(argument5)
				local success3, result = pcall(function()
					local raycastParams2 = RaycastParams.new()
					raycastParams2.FilterType = Enum.RaycastFilterType.Exclude
					raycastParams2.FilterDescendantsInstances = { character, argument4 }
					return workspace2:Raycast(argument5 + Vector3.new(0, 2, 0), Vector3.new(0, -90, 0), raycastParams2)
						~= nil
				end)
				return success3 and result
			end
			local success3, result = pcall(function()
				return calculatedValue4.Position
			end)
			local value2, now2, counter2 =
				if enabled3
					then false
					else if success3
							and (result - transform.Position).Magnitude > 35
							and success2(result)
						then false
						else if success2(transform.Position)
							then true
							else if success3 then if success2(result) then false else true else true,
				os.clock(),
				0
			while value2 and os.clock() - now2 < 1.5 do
				if not calculatedValue4.Parent then
					break
				end
				pcall(function()
					calculatedValue4.AssemblyLinearVelocity = assemblyLinearVelocity
					calculatedValue4.AssemblyAngularVelocity = assemblyLinearVelocity
					calculatedValue4.CFrame = transform
				end)
				runService.Heartbeat:Wait()
				result, success2 = pcall(function()
					return (calculatedValue4.Position - transform.Position).Magnitude
				end)
				if result then
					if success2 > 20 then
						break
					end
				end
				counter2 = if result then if success2 < 3 then counter2 + 1 else 0 else 0
				if counter2 >= 3 then
					break
				end
			end
			pcall(function()
				calculatedValue4.AssemblyLinearVelocity = assemblyLinearVelocity
				calculatedValue4.AssemblyAngularVelocity = assemblyLinearVelocity
			end)
			pcall(function()
				calculatedValue3.PlatformStand = platformStand
			end)
			pcall(function()
				if calculatedValue3.Health > 0 then
					calculatedValue3:ChangeState(Enum.HumanoidStateType.GettingUp)
				end
			end)
			pcall(function()
				calculatedValue3:SetStateEnabled(Enum.HumanoidStateType.Seated, getStateEnabledResult)
			end)
			pcall(function()
				if camera then
					if cameraSubject2 then
						camera.CameraSubject = cameraSubject2
					end
				end
			end)
			for index = 1, #entries2, 1 do
				local entry2 = entries2[index]
				if entry2[1].Parent then
					if entry2[1].CanCollide ~= entry2[2] then
						pcall(function()
							entry2[1].CanCollide = entry2[2]
						end)
					end
				end
			end
			if entries.fpdh ~= nil then
				local fallenPartsDestroyHeight = entries.fpdh
				entries.fpdh = nil
				pcall(function()
					workspace2.FallenPartsDestroyHeight = fallenPartsDestroyHeight
				end)
			end
			getgenvResult.__pulseInvisPause = os.clock() + 0.2
			localPlayer2 = success and (text == "down" or text == "falling")
			if localPlayer2 and magnitude > 3 then
				success3, result, now2 = os.clock() - calculatedValue6, math.huge
				for index = #entries5, 1, -1 do
					success2 = math.abs(entries5[index][1] - success3)
					if success2 < result then
						result, now2 = success2, entries5[index][2]
					else
					end
				end
				if now2 then
					entries.leadMem[success] = now2
				end
			end
			getgenvResult.__pulseFlingLast = string.format(
				"down res=%s frames=%d dy=%.1f vmin=%.0f V=%d",
				text,
				counter,
				y3 - y,
				y2,
				calculatedValue5
			)
			success3 = rawget(getgenvResult, "__pulseFlingLog")
			if type(success3) ~= "table" then
				success3 = {}
				getgenvResult.__pulseFlingLog = success3
			else
			end
			success3[#success3 + 1] = string.format(
				"%s %s spd=%.0f lead=%.2f mult=%.2f mem=%s res=%s fr=%d t=%.2f dy=%.1f vmin=%.0f spoof=%d",
				os.date("%H:%M:%S"),
				tostring(argument4.Name),
				magnitude,
				calculatedValue6,
				entry,
				tostring(success and entries.leadMem[success]),
				text,
				counter,
				os.clock() - now,
				y3 - y,
				y2,
				value
			)
			while #success3 > 10 do
				table.remove(success3, 1)
			end
			getgenvResult.__pulseManualFling = false
			getgenvResult.__pulseTouchFlinging = false
			entries.busy = false
			now2, success2 = text == "down" or text == "falling" or text == "gone", text
			return now2, success2
		end
end

-- classic fling: our root sits inside the target's root and spins at huge velocity until they are thrown.
-- Returns true when the target got thrown, then puts us back at home.
cfg.classicFling = function(targetChar, maxTime, home)
	local myChar = LocalPlayer.Character
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
	local targetRoot = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Head"))
	if not (myHum and myRoot and targetHum and targetRoot) then return false end
	if myHum.Health <= 0 or targetHum.Health <= 0 then return false end

	home = home or myRoot.CFrame
	local oldHeight = workspace.FallenPartsDestroyHeight
	pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)

	local offsets = {
		Vector3.new(0, 1.5, 0),
		Vector3.new(0, -1.5, 0),
		Vector3.new(2.25, 1.5, -2.25),
		Vector3.new(-2.25, -1.5, 2.25),
	}
	local flung = false

	pcall(function()
		local startedAt = os.clock()
		local step = 0
		while cfg.alive() and os.clock() - startedAt < (maxTime or 2.5) do
			if not (targetRoot.Parent and targetHum.Health > 0 and myRoot.Parent and myHum.Health > 0) then break end
			-- thrown: moving faster than any player can, or already below the map
			if targetRoot.AssemblyLinearVelocity.Magnitude > 500 or targetRoot.Position.Y < -300 then
				flung = true
				break
			end
			step += 1
			-- stay on top of the target even while they run
			local lead = targetHum.MoveDirection * targetRoot.AssemblyLinearVelocity.Magnitude / 10
			local offset = offsets[step % #offsets + 1]
			myRoot.CFrame = CFrame.new(targetRoot.Position + offset) * CFrame.Angles(math.rad(90 * step), 0, 0) + lead
			myRoot.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
			myRoot.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
			RunService.Heartbeat:Wait()
		end
	end)

	-- stop spinning and go back to where we were
	local backAt, frames = os.clock(), 0
	while cfg.alive() and myRoot.Parent and os.clock() - backAt < 1.5 do
		myRoot.CFrame = home
		for _, part in ipairs(myChar:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
		if myHum.Health > 0 then myHum:ChangeState(Enum.HumanoidStateType.GettingUp) end
		frames += 1
		if frames >= 8 and (myRoot.Position - home.Position).Magnitude < 5 then break end
		RunService.Heartbeat:Wait()
	end
	pcall(function() workspace.FallenPartsDestroyHeight = oldHeight end)
	return flung
end

local FLING_RANGE = 20
local flingCooldown = {}

local function flingNearby()
	if flingBusy or not (cfg.fling and cfg.autoFarm and roundActive) then return end
	if LocalPlayer:GetAttribute("Alive") ~= true then return end
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- closest living player inside the range that is not on cooldown
	local target, best = nil, FLING_RANGE
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and (flingCooldown[p] or 0) < os.clock() then
			local pc = p.Character
			local pr = pc and pc:FindFirstChild("HumanoidRootPart")
			local ph = pc and pc:FindFirstChildOfClass("Humanoid")
			if pr and ph and ph.Health > 0 then
				local d = (pr.Position - hrp.Position).Magnitude
				if d <= best then target, best = p, d end
			end
		end
	end
	if not target then return end

	flingBusy = true
	flingCooldown[target] = os.clock() + 3
	local home = hrp.CFrame
	task.spawn(function()
		local ok, err = pcall(cfg.classicFling, target.Character, 2.5, home)
		if not ok then warn("[Autofarm] fling: " .. tostring(err)) end
		flingBusy = false
	end)
end

task.spawn(function()
	while cfg.alive() do
		flingNearby()
		task.wait(0.1)
	end
end)

-- Misc tab: fling the murderer or the sheriff (the sheriff slot also takes the hero with the gun)
cfg.flingRole = function(roleName)
	if flingBusy then return end
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local target
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and aliveParts(p) then
			local role, dead = getRole(p)
			if not dead and (role == roleName or (roleName == "Sheriff" and role == "Hero")) then
				target = p
				if role == roleName then break end
			end
		end
	end
	if not target then
		cfg.notify(roleName .. " not found", Color3.fromRGB(255, 70, 70), "⚠", "Fling", roleName)
		return
	end

	flingBusy = true
	local ok, flung = pcall(cfg.classicFling, target.Character, 2.5, hrp.CFrame)
	if not ok then warn("[Autofarm] fling: " .. tostring(flung)) end
	flingBusy = false
	local label = roleName == "Murderer" and "Murderer" or "Sheriff"
	if ok and flung then
		cfg.notify("Successfully flinged " .. label, cfg.roleColors[roleName] or C.accent, "💨", "Fling", label)
	else
		cfg.notify("Could not fling " .. label, Color3.fromRGB(255, 70, 70), "⚠", "Fling", label)
	end
end

task.spawn(function()
	while cfg.alive() do
		if canFarm() then
			local ok, err = pcall(function()
				local hrp = root()
				-- remember where this life started (the first farm tick of every new character)
				if stats.spawnFor ~= LocalPlayer.Character then
					stats.spawnFor = LocalPlayer.Character
					stats.spawnCFrame = hrp.CFrame
				end
				-- back away first when the murderer is inside the chosen distance
				if keepDistance(hrp) then return end
				local coin = nearestCoin(hrp.Position)
				if coin then
					if cfg.mode == "Teleport" then
						restoreWalking()
						farmTeleport(hrp, coin)
					elseif cfg.mode == "Walking" then
						farmWalking(hrp)
					else
						farmFast(hrp)
					end
				end
			end)
			if not ok then warn("[Autofarm] " .. tostring(err)) end
		end
		if not canFarm() then restoreWalking() end
		task.wait(cfg.loopDelay)
	end
end)

task.spawn(function()
	while cfg.alive() do
		local secs = math.floor(os.clock() - stats.started)
		timeStat.Text = string.format("%dm %ds", math.floor(secs / 60), secs % 60)
		task.wait(1)
	end
end)

-- lets the next execution delete this copy: GUI, ESP drawings and highlights go away, the loops end on their own
pcall(function()
	getgenv().NormalAutofarmCleanup = function()
		pcall(function() gui:Destroy() end)
		for _, drawings in pairs(espDrawings) do
			for _, obj in pairs(drawings) do pcall(function() obj:Remove() end) end
		end
		if gunDropText then pcall(function() gunDropText:Remove() end) end
		pcall(function() setNoclip(false) end)
		pcall(function() restoreWalking() end)
	end
end)
