--!strict

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local CoreGui = game:GetService("CoreGui")

local SILENT_MODE: boolean = if (_G :: any).LibExSilent ~= nil then (_G :: any).LibExSilent == true else true
local BLOCK_EXTERNAL_ICONS: boolean = (_G :: any).LibExSilent == true

local function noop(...: any): () end

local logWarn: (...any) -> () = if SILENT_MODE then noop else warn
local logPrint: (...any) -> () = if SILENT_MODE then noop else print
local logAssert = if SILENT_MODE
	then function<T>(cond: T, _msg: any?): T
		return cond
	end
	else assert

export type ThemeSlots = {
	Background: Color3,
	TopBar: Color3,
	Shadow: Color3,
	TabActive: Color3,
	TabInactive: Color3,
	ElementBg: Color3,
	ElementStroke: Color3,
	TextPrimary: Color3,
	TextSecondary: Color3,
	Accent: Color3,
	SliderFill: Color3,
	SliderKnob: Color3,
	ToggleOn: Color3,
	ToggleOff: Color3,
	DropdownBg: Color3,
	InputBg: Color3,
	InputStroke: Color3,
	NotificationBg: Color3,
}

export type IconEntry = {
	AssetId: string,
	RectSize: Vector2,
	RectOffset: Vector2,
}

export type FlagType = "Toggle" | "Slider" | "Stepper" | "Segmented" | "Dropdown" | "MultiDropdown" | "Input" | "Keybind" | "ColorPicker"

export type FlagRecord = {
	Type: FlagType,
	CurrentValue: any?,
	CurrentOption: any?,
	CurrentKeybind: Enum.KeyCode?,
	Color: Color3?,
	Set: (self: FlagRecord, value: any) -> (),
}

type ElementDescriptor = {
	Kind: string,
	Name: string,
	Tab: string,
}

local EXPECTED_BUILD_MARKER = "LIBEX_BUILD_2026_12_IOS_V6"
local MAX_UI_LOAD_ATTEMPTS = 3
local DEFAULT_TIMEOUT_SEC = 5
local MAX_TELEMETRY_QUEUE = 200
local COMMIT_SHA = "8f4e2c1a9b0d3e5f7a1c2d3e4f5a6b7c8d9e0f1a"
local BASE_REMOTE_URL = ("https://raw.githubusercontent.com/libex-ui/libex/%s/modules"):format(COMMIT_SHA)

local Themes: { [string]: ThemeSlots } = {
	iOSLight = {
		Background = Color3.fromRGB(242, 242, 247),
		TopBar = Color3.fromRGB(255, 255, 255),
		Shadow = Color3.fromRGB(0, 0, 0),
		TabActive = Color3.fromRGB(229, 229, 234),
		TabInactive = Color3.fromRGB(242, 242, 247),
		ElementBg = Color3.fromRGB(255, 255, 255),
		ElementStroke = Color3.fromRGB(209, 209, 214),
		TextPrimary = Color3.fromRGB(28, 28, 30),
		TextSecondary = Color3.fromRGB(110, 110, 115),
		Accent = Color3.fromRGB(0, 122, 255),
		SliderFill = Color3.fromRGB(0, 122, 255),
		SliderKnob = Color3.fromRGB(255, 255, 255),
		ToggleOn = Color3.fromRGB(52, 199, 89),
		ToggleOff = Color3.fromRGB(216, 216, 220),
		DropdownBg = Color3.fromRGB(249, 249, 251),
		InputBg = Color3.fromRGB(242, 242, 247),
		InputStroke = Color3.fromRGB(199, 199, 204),
		NotificationBg = Color3.fromRGB(255, 255, 255),
	},
	iOSDark = {
		Background = Color3.fromRGB(20, 20, 22),
		TopBar = Color3.fromRGB(30, 30, 34),
		Shadow = Color3.fromRGB(0, 0, 0),
		TabActive = Color3.fromRGB(48, 48, 54),
		TabInactive = Color3.fromRGB(24, 24, 28),
		ElementBg = Color3.fromRGB(36, 36, 40),
		ElementStroke = Color3.fromRGB(58, 58, 64),
		TextPrimary = Color3.fromRGB(245, 245, 247),
		TextSecondary = Color3.fromRGB(152, 152, 157),
		Accent = Color3.fromRGB(10, 132, 255),
		SliderFill = Color3.fromRGB(10, 132, 255),
		SliderKnob = Color3.fromRGB(255, 255, 255),
		ToggleOn = Color3.fromRGB(48, 209, 88),
		ToggleOff = Color3.fromRGB(72, 72, 78),
		DropdownBg = Color3.fromRGB(42, 42, 47),
		InputBg = Color3.fromRGB(28, 28, 32),
		InputStroke = Color3.fromRGB(68, 68, 74),
		NotificationBg = Color3.fromRGB(34, 34, 38),
	},
}

local IconAtlas: { [string]: IconEntry } = {
	home = { AssetId = "rbxassetid://10734950309", RectSize = Vector2.new(24, 24), RectOffset = Vector2.new(0, 0) },
	settings = { AssetId = "rbxassetid://10734950309", RectSize = Vector2.new(24, 24), RectOffset = Vector2.new(24, 0) },
	check = { AssetId = "rbxassetid://10734950309", RectSize = Vector2.new(24, 24), RectOffset = Vector2.new(72, 0) },
	info = { AssetId = "rbxassetid://10734950309", RectSize = Vector2.new(24, 24), RectOffset = Vector2.new(96, 0) },
	shield = { AssetId = "rbxassetid://10734950309", RectSize = Vector2.new(24, 24), RectOffset = Vector2.new(120, 0) },
}

local function stripDotDotLoop(str: string): string
	local current = str
	while true do
		local nextStr = current:gsub("%.%.", "")
		if nextStr == current then
			return nextStr
		end
		current = nextStr
	end
end

local function sanitizeFolderName(raw: string): string
	local step1 = stripDotDotLoop(raw)
	local step2 = step1:gsub("\\", "/"):gsub("[%c:]", "")
	step2 = step2:gsub("/+", "/"):gsub("^/", ""):gsub("/$", "")
	local finalName = stripDotDotLoop(step2)
	return if finalName == "" then "DefaultFolder" else finalName
end

local function sanitizeFileName(raw: string): string
	local cleaned = raw:gsub("[/\\]", ""):gsub("[%c:]", "")
	local finalName = stripDotDotLoop(cleaned)
	return if finalName == "" then "config.json" else finalName
end

local function fetchRemoteModule(modulePath: string, timeoutSec: number?): (boolean, any)
	local limit = timeoutSec or DEFAULT_TIMEOUT_SEC
	local url = ("%s/%s"):format(BASE_REMOTE_URL, sanitizeFileName(modulePath))

	local done = false
	local resultOk = false
	local resultPayload: any = nil

	local workerThread = task.spawn(function()
		local ok, bodyOrErr = pcall(function()
			return game:HttpGet(url)
		end)
		if done then
			return
		end
		if not ok then
			done = true
			resultOk = false
			resultPayload = "HttpGet failed: " .. tostring(bodyOrErr)
			return
		end
		if type(bodyOrErr) ~= "string" or #bodyOrErr == 0 then
			done = true
			resultOk = false
			resultPayload = "Empty response received"
			return
		end
		local fn, loadErr = loadstring(bodyOrErr)
		if not fn then
			done = true
			resultOk = false
			resultPayload = "Loadstring error: " .. tostring(loadErr)
			return
		end
		local runOk, modReturn = pcall(fn)
		if done then
			return
		end
		done = true
		if not runOk then
			resultOk = false
			resultPayload = "Module runtime error: " .. tostring(modReturn)
		else
			resultOk = true
			resultPayload = modReturn
		end
	end)

	local timerThread = task.delay(limit, function()
		if done then
			return
		end
		done = true
		resultOk = false
		resultPayload = ("Remote request timed out after %gs"):format(limit)
		pcall(function()
			task.cancel(workerThread)
		end)
	end)

	while not done do
		task.wait()
	end

	pcall(function()
		task.cancel(timerThread)
	end)

	return resultOk, resultPayload
end

local LocalAssetResolver: ((string) -> string)? = nil
local deadAssetUrls: { [string]: boolean } = {}
local downloadedAssetMap: { [string]: string } = {}

local function ensureLocalAssets(rootFolder: string, assetUrls: { [string]: string }): ()
	local g = getgenv and getgenv() or _G
	local makeFolder = (g :: any).makefolder
	local writeFile = (g :: any).writefile
	local isFolder = (g :: any).isfolder
	local isFile = (g :: any).isfile
	local getAsset = (g :: any).getcustomasset

	if type(makeFolder) ~= "function" or type(writeFile) ~= "function" or type(getAsset) ~= "function" then
		logWarn("[LibEx] Local asset functions unavailable in current executor; keeping fallback visuals.")
		return
	end

	local assetsDir = sanitizeFolderName(rootFolder) .. "/assets"
	pcall(function()
		if type(isFolder) == "function" and not isFolder(assetsDir) then
			makeFolder(assetsDir)
		elseif type(isFolder) ~= "function" then
			makeFolder(assetsDir)
		end
	end)

	for key, url in pairs(assetUrls) do
		if deadAssetUrls[url] then
			continue
		end
		if downloadedAssetMap[key] then
			continue
		end

		local safeFile = sanitizeFileName(key .. ".png")
		local fullPath = assetsDir .. "/" .. safeFile

		local alreadyExists = false
		pcall(function()
			if type(isFile) == "function" and isFile(fullPath) then
				alreadyExists = true
			end
		end)

		if not alreadyExists then
			local ok, rawBytes = pcall(function()
				return game:HttpGet(url)
			end)
			if not ok or type(rawBytes) ~= "string" or #rawBytes == 0 then
				deadAssetUrls[url] = true
				logWarn("[LibEx] Failed to download local asset:", key)
				continue
			end
			local writeOk = pcall(function()
				writeFile(fullPath, rawBytes)
			end)
			if not writeOk then
				deadAssetUrls[url] = true
				continue
			end
		end

		local assetOk, customUri = pcall(function()
			return getAsset(fullPath)
		end)
		if assetOk and type(customUri) == "string" and #customUri > 0 then
			downloadedAssetMap[key] = customUri
		else
			deadAssetUrls[url] = true
		end
	end

	LocalAssetResolver = function(key: string): string
		return downloadedAssetMap[key] or ""
	end
end

local function resolveIcon(iconInput: any): (string, Vector2?, Vector2?)
	if type(iconInput) == "string" then
		local normalized = iconInput:match("^%s*(.-)%s*$"):lower()
		if LocalAssetResolver then
			local localUri = LocalAssetResolver(normalized)
			if localUri ~= "" then
				return localUri, nil, nil
			end
		end
		if BLOCK_EXTERNAL_ICONS then
			return "", nil, nil
		end
		local entry = IconAtlas[normalized]
		if entry then
			logAssert(type(entry.AssetId) == "string", "[LibEx] Icon AssetId must be string")
			logAssert(typeof(entry.RectSize) == "Vector2", "[LibEx] Icon RectSize must be Vector2")
			logAssert(typeof(entry.RectOffset) == "Vector2", "[LibEx] Icon RectOffset must be Vector2")
			return entry.AssetId, entry.RectSize, entry.RectOffset
		end
		if iconInput:match("^rbxassetid://") or iconInput:match("^%d+$") then
			local idStr = iconInput:match("^%d+$") and ("rbxassetid://" .. iconInput) or iconInput
			return idStr, nil, nil
		end
		return "", nil, nil
	elseif type(iconInput) == "number" then
		if BLOCK_EXTERNAL_ICONS then
			return "", nil, nil
		end
		return "rbxassetid://" .. tostring(iconInput), nil, nil
	end
	return "", nil, nil
end

type SettingsStore = {
	Values: { [string]: any },
	Overrides: { [string]: any },
	Flags: { [string]: FlagRecord },
	FolderName: string,
	FileName: string,
	DebugTextBox: TextBox?,
}

local function serializeColor3(c: Color3): { R: number, G: number, B: number }
	return { R = c.R, G = c.G, B = c.B }
end

local function deserializeColor3(tbl: any): Color3?
	if type(tbl) == "table" and type(tbl.R) == "number" and type(tbl.G) == "number" and type(tbl.B) == "number" then
		return Color3.new(tbl.R, tbl.G, tbl.B)
	end
	return nil
end

local function createSettingsStore(folderRaw: string?, fileRaw: string?): SettingsStore
	local store: SettingsStore = {
		Values = {
			Theme = "iOSDark",
			TelemetryOptOut = false,
		},
		Overrides = {},
		Flags = {},
		FolderName = sanitizeFolderName(folderRaw or "LibEx"),
		FileName = sanitizeFileName(fileRaw or "config.json"),
		DebugTextBox = nil,
	}

	function store:Get(key: string): any
		if self.Overrides[key] ~= nil then
			return self.Overrides[key]
		end
		return self.Values[key]
	end

	function store:SetOverride(key: string, value: any): ()
		self.Overrides[key] = value
	end

	function store:ClearOverride(key: string): ()
		self.Overrides[key] = nil
	end

	function store:SetUserSetting(key: string, value: any): ()
		self.Overrides[key] = nil
		self.Values[key] = value
	end

	return store
end

local function isValueMatchingExpectedType(val: any, expected: any): boolean
	if expected == nil then
		return true
	end
	local expType = typeof(expected)
	if expType == "Color3" then
		return typeof(val) == "Color3" or deserializeColor3(val) ~= nil
	end
	return typeof(val) == expType
end

local function saveConfigToDisk(store: SettingsStore, targetParent: Instance?): ()
	local payload: { Settings: { [string]: any }, Flags: { [string]: any } } = {
		Settings = {},
		Flags = {},
	}

	for k, v in pairs(store.Values) do
		if typeof(v) == "Color3" then
			payload.Settings[k] = serializeColor3(v)
		else
			payload.Settings[k] = v
		end
	end

	for flagName, flag in pairs(store.Flags) do
		local rawVal = if flag.CurrentValue ~= nil
			then flag.CurrentValue
			elseif flag.CurrentOption ~= nil then flag.CurrentOption
			elseif flag.CurrentKeybind ~= nil then flag.CurrentKeybind.Name
			elseif flag.Color ~= nil then serializeColor3(flag.Color)
			else nil

		if typeof(rawVal) == "Color3" then
			rawVal = serializeColor3(rawVal)
		end
		payload.Flags[flagName] = rawVal
	end

	local encodeOk, jsonStr = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not encodeOk or type(jsonStr) ~= "string" then
		logWarn("[LibEx] Failed to encode config JSON.")
		return
	end

	if RunService:IsStudio() then
		if targetParent then
			local tb = store.DebugTextBox
			if not tb or not tb.Parent then
				local created = Instance.new("TextBox")
				created.Name = "LibExConfigDebug"
				created.Size = UDim2.fromOffset(360, 120)
				created.Position = UDim2.fromOffset(16, 16)
				created.MultiLine = true
				created.ClearTextOnFocus = false
				created.TextEditable = false
				created.Visible = false
				created.Parent = targetParent
				store.DebugTextBox = created
				tb = created
			end
			(tb :: TextBox).Text = jsonStr
		end
		logPrint("[LibEx Studio Debug JSON]:", jsonStr)
		return
	end

	local g = getgenv and getgenv() or _G
	local makeFolder = (g :: any).makefolder
	local writeFile = (g :: any).writefile
	local isFolder = (g :: any).isfolder

	if type(makeFolder) == "function" and type(writeFile) == "function" then
		pcall(function()
			if type(isFolder) == "function" and not isFolder(store.FolderName) then
				makeFolder(store.FolderName)
			elseif type(isFolder) ~= "function" then
				makeFolder(store.FolderName)
			end
			writeFile(store.FolderName .. "/" .. store.FileName, jsonStr)
		end)
	end
end

local function loadConfigFromDisk(store: SettingsStore): ()
	if RunService:IsStudio() then
		return
	end
	local g = getgenv and getgenv() or _G
	local readFile = (g :: any).readfile
	local isFile = (g :: any).isfile
	if type(readFile) ~= "function" then
		return
	end

	local path = store.FolderName .. "/" .. store.FileName
	local exists = true
	pcall(function()
		if type(isFile) == "function" then
			exists = isFile(path)
		end
	end)
	if not exists then
		return
	end

	local readOk, content = pcall(function()
		return readFile(path)
	end)
	if not readOk or type(content) ~= "string" or #content == 0 then
		return
	end

	local decOk, decoded = pcall(function()
		return HttpService:JSONDecode(content)
	end)
	if not decOk or type(decoded) ~= "table" then
		logWarn("[LibEx] Invalid JSON in config file; skipping.")
		return
	end

	if type(decoded.Settings) == "table" then
		for k, v in pairs(decoded.Settings) do
			local currentExpected = store.Values[k]
			if currentExpected ~= nil then
				if isValueMatchingExpectedType(v, currentExpected) then
					if typeof(currentExpected) == "Color3" and type(v) == "table" then
						local col = deserializeColor3(v)
						if col then
							store.Values[k] = col
						end
					else
						store.Values[k] = v
					end
				else
					logWarn(("[LibEx] Setting '%s' type mismatch; skipped."):format(tostring(k)))
				end
			end
		end
	end

	if type(decoded.Flags) == "table" then
		for flagName, flag in pairs(store.Flags) do
			if decoded.Flags[flagName] ~= nil then
				local rawVal = decoded.Flags[flagName]
				if flag.Type == "ColorPicker" then
					local col = deserializeColor3(rawVal)
					if col then
						task.spawn(function()
							flag:Set(col)
						end)
					else
						logWarn(("[LibEx] Flag '%s' invalid Color3 data; skipped."):format(flagName))
					end
				elseif flag.Type == "Keybind" and type(rawVal) == "string" then
					local enumItem = (Enum.KeyCode :: any)[rawVal]
					if typeof(enumItem) == "EnumItem" then
						task.spawn(function()
							flag:Set(enumItem)
						end)
					end
				elseif flag.Type == "MultiDropdown" and type(rawVal) == "table" then
					task.spawn(function()
						flag:Set(rawVal)
					end)
				else
					local sample = flag.CurrentValue
					if sample == nil or typeof(rawVal) == typeof(sample) then
						task.spawn(function()
							flag:Set(rawVal)
						end)
					else
						logWarn(("[LibEx] Flag '%s' type mismatch; skipped."):format(flagName))
					end
				end
			else
				logWarn(("[LibEx] Flag '%s' missing in saved config (new element)."):format(flagName))
			end
		end
	end
end

local Telemetry = {
	DeveloperDisableAllRequests = false,
	Generation = 0,
	Queue = {} :: { { Event: string, Payload: any } },
	LoadedModule = nil :: any,
	IsLoading = false,
	Descriptors = {} :: { ElementDescriptor },
}

local function isOptedOutEarly(store: SettingsStore): boolean
	if Telemetry.DeveloperDisableAllRequests then
		return true
	end
	if store:Get("TelemetryOptOut") == true then
		return true
	end
	if not RunService:IsStudio() then
		local g = getgenv and getgenv() or _G
		local readFile = (g :: any).readfile
		local isFile = (g :: any).isfile
		local path = store.FolderName .. "/" .. store.FileName
		if type(readFile) == "function" then
			local ok, raw = pcall(function()
				if type(isFile) == "function" and not isFile(path) then
					return nil
				end
				return readFile(path)
			end)
			if ok and type(raw) == "string" then
				local decOk, data = pcall(function()
					return HttpService:JSONDecode(raw)
				end)
				if decOk and type(data) == "table" and type(data.Settings) == "table" then
					if data.Settings.TelemetryOptOut == true then
						return true
					end
				end
			end
		end
	end
	return false
end

local function flushOrDropTelemetry(store: SettingsStore): ()
	if Telemetry.DeveloperDisableAllRequests or store:Get("TelemetryOptOut") == true then
		table.clear(Telemetry.Queue)
		Telemetry.Generation += 1
		Telemetry.LoadedModule = nil
		return
	end
	if Telemetry.LoadedModule and type(Telemetry.LoadedModule.Record) == "function" then
		for _, item in ipairs(Telemetry.Queue) do
			pcall(function()
				Telemetry.LoadedModule.Record(item.Event, item.Payload)
			end)
		end
		table.clear(Telemetry.Queue)
	end
end

local function trackTelemetryEvent(store: SettingsStore, eventName: string, payload: any): ()
	if Telemetry.DeveloperDisableAllRequests or store:Get("TelemetryOptOut") == true then
		table.clear(Telemetry.Queue)
		return
	end

	if Telemetry.LoadedModule and type(Telemetry.LoadedModule.Record) == "function" then
		pcall(function()
			Telemetry.LoadedModule.Record(eventName, payload)
		end)
		return
	end

	if #Telemetry.Queue < MAX_TELEMETRY_QUEUE then
		table.insert(Telemetry.Queue, { Event = eventName, Payload = payload })
	end

	if Telemetry.IsLoading then
		return
	end

	Telemetry.IsLoading = true
	Telemetry.Generation += 1
	local myGen = Telemetry.Generation

	task.spawn(function()
		local ok, mod = fetchRemoteModule("telemetry.luau", DEFAULT_TIMEOUT_SEC)
		Telemetry.IsLoading = false

		if myGen ~= Telemetry.Generation then
			return
		end
		if Telemetry.DeveloperDisableAllRequests or store:Get("TelemetryOptOut") == true then
			table.clear(Telemetry.Queue)
			return
		end

		if ok and type(mod) == "table" then
			Telemetry.LoadedModule = mod
			flushOrDropTelemetry(store)
		end
	end)
end

local function registerElementUsage(store: SettingsStore, kind: string, name: string, tabName: string): ()
	local desc: ElementDescriptor = { Kind = kind, Name = name, Tab = tabName }
	table.insert(Telemetry.Descriptors, desc)
	if not isOptedOutEarly(store) then
		trackTelemetryEvent(store, "ElementRegistered", desc)
	end
end

local function placeGuiCascade(gui: ScreenGui, targetName: string): Instance
	gui.Name = targetName
	gui.Enabled = true
	local g = getgenv and getgenv() or _G
	local getHui = (g :: any).gethui
	local synProtect = (syn and syn.protect_gui) or (g :: any).protect_gui

	if not RunService:IsStudio() then
		if type(getHui) == "function" then
			local ok, hui = pcall(getHui)
			if ok and typeof(hui) == "Instance" then
				local parentOk = pcall(function()
					gui.Parent = hui
				end)
				if parentOk and gui.Parent == hui then
					return hui
				end
			end
		end

		if type(synProtect) == "function" then
			pcall(synProtect, gui)
		end

		local coreOk = pcall(function()
			gui.Parent = CoreGui
		end)
		if coreOk and gui.Parent == CoreGui then
			return CoreGui
		end
	end

	local lp = Players.LocalPlayer
	local playerGui = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not playerGui and lp then
		playerGui = lp:WaitForChild("PlayerGui", 5) :: PlayerGui?
	end
	if playerGui then
		gui.Parent = playerGui
		return playerGui
	end

	return gui
end

local function evictExistingCopies(container: Instance, targetName: string, currentGui: ScreenGui): ()
	for _, child in ipairs(container:GetChildren()) do
		if child ~= currentGui and child:IsA("ScreenGui") and child.Name == targetName then
			child.Enabled = false
			child.Name = "LibEx_Old_" .. tostring(os.clock())

			local dismantleBindable = child:FindFirstChild("Dismantle")
			if dismantleBindable and dismantleBindable:IsA("BindableEvent") then
				pcall(function()
					dismantleBindable:Fire()
				end)
			else
				pcall(function()
					child:Destroy()
				end)
			end
		end
	end
end

local function loadGuiWithVersionCheck(assetIdOrLocal: number | string?, fallbackName: string): ScreenGui
	for attempt = 1, MAX_UI_LOAD_ATTEMPTS do
		local loadedObj: Instance? = nil

		if type(assetIdOrLocal) == "number" then
			local ok, res = pcall(function()
				return game:GetObjects("rbxassetid://" .. tostring(assetIdOrLocal))[1]
			end)
			if ok and typeof(res) == "Instance" then
				loadedObj = res
			end
		elseif type(assetIdOrLocal) == "string" then
			local localFolder = game:GetService("ReplicatedStorage"):FindFirstChild("LibExLocalUI")
			if localFolder then
				local found = localFolder:FindFirstChild(assetIdOrLocal)
				if found then
					loadedObj = found:Clone()
				end
			end
		end

		if loadedObj and loadedObj:IsA("ScreenGui") then
			local marker = loadedObj:FindFirstChild("BuildMarker")
			local markerVal = if marker and marker:IsA("StringValue") then marker.Value else nil

			if markerVal == EXPECTED_BUILD_MARKER then
				return loadedObj
			end

			logWarn(
				("[LibEx] GUI BuildMarker mismatch (got '%s', expected '%s') on attempt %d/%d; destroying and retrying."):format(
					tostring(markerVal),
					EXPECTED_BUILD_MARKER,
					attempt,
					MAX_UI_LOAD_ATTEMPTS
				)
			)
			loadedObj:Destroy()
		else
			if loadedObj then
				loadedObj:Destroy()
			end
			logWarn(("[LibEx] Failed to fetch external GUI on attempt %d/%d; building procedural fallback."):format(attempt, MAX_UI_LOAD_ATTEMPTS))
		end

		task.wait(0.05)
	end

	local fallbackGui = Instance.new("ScreenGui")
	fallbackGui.Name = fallbackName
	fallbackGui.ResetOnSpawn = false
	fallbackGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	fallbackGui.DisplayOrder = 100

	local marker = Instance.new("StringValue")
	marker.Name = "BuildMarker"
	marker.Value = EXPECTED_BUILD_MARKER
	marker.Parent = fallbackGui

	return fallbackGui
end

local function attachManualDrag(
	dragHandle: GuiObject,
	targetFrame: GuiObject,
	tactileBar: GuiObject?,
	cleanupConnections: { RBXScriptConnection },
	onTapWithoutDrag: (() -> ())?
): ()
	local dragging = false
	local moved = false
	local startPointer = Vector2.zero
	local dragOffset = Vector2.zero

	local function getInsetCompensation(): Vector2
		local parentGui = targetFrame:FindFirstAncestorOfClass("ScreenGui")
		if parentGui and parentGui.IgnoreGuiInset then
			return GuiService:GetGuiInset()
		end
		return Vector2.zero
	end

	local function animateTactile(state: "hover" | "grab" | "rest"): ()
		if not tactileBar then
			return
		end
		if state == "hover" then
			TweenService:Create(tactileBar, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(48, 5),
				BackgroundTransparency = 0.25,
			}):Play()
		elseif state == "grab" then
			TweenService:Create(tactileBar, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(56, 6),
				BackgroundTransparency = 0.05,
			}):Play()
		else
			TweenService:Create(tactileBar, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(36, 4),
				BackgroundTransparency = 0.55,
			}):Play()
		end
	end

	local enterConn = dragHandle.MouseEnter:Connect(function()
		if not dragging then
			animateTactile("hover")
		end
	end)
	local leaveConn = dragHandle.MouseLeave:Connect(function()
		if not dragging then
			animateTactile("rest")
		end
	end)

	local beganConn = dragHandle.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if targetFrame.AnchorPoint ~= Vector2.zero then
				local absPos = targetFrame.AbsolutePosition
				targetFrame.AnchorPoint = Vector2.zero
				targetFrame.Position = UDim2.fromOffset(absPos.X, absPos.Y)
			end
			dragging = true
			moved = false
			local pointerPos = Vector2.new(input.Position.X, input.Position.Y) + getInsetCompensation()
			startPointer = pointerPos
			dragOffset = targetFrame.AbsolutePosition - pointerPos
			animateTactile("grab")
		end
	end)

	local endedConn = UserInputService.InputEnded:Connect(function(input: InputObject)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			local wasMoved = moved
			dragging = false
			animateTactile("rest")
			if not wasMoved and onTapWithoutDrag then
				onTapWithoutDrag()
			end
		end
	end)

	local renderConn = RunService.RenderStepped:Connect(function()
		if not dragging then
			return
		end
		local mouseLoc = UserInputService:GetMouseLocation()
		local parentGui = targetFrame:FindFirstAncestorOfClass("ScreenGui")
		local adjustedPointer = mouseLoc
		if parentGui and not parentGui.IgnoreGuiInset then
			adjustedPointer = mouseLoc - GuiService:GetGuiInset()
		end
		if (adjustedPointer - startPointer).Magnitude > 5 then
			moved = true
		end
		if moved then
			local nextPos = adjustedPointer + dragOffset
			local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			local maxX = math.max(0, viewport.X - targetFrame.AbsoluteSize.X)
			local maxY = math.max(0, viewport.Y - targetFrame.AbsoluteSize.Y)
			targetFrame.Position = UDim2.fromOffset(
				math.clamp(math.round(nextPos.X), 0, maxX),
				math.clamp(math.round(nextPos.Y), 0, maxY)
			)
		end
	end)

	table.insert(cleanupConnections, enterConn)
	table.insert(cleanupConnections, leaveConn)
	table.insert(cleanupConnections, beganConn)
	table.insert(cleanupConnections, endedConn)
	table.insert(cleanupConnections, renderConn)
end

local function showNotification(
	holder: Frame,
	theme: ThemeSlots,
	titleText: string,
	bodyText: string,
	iconInput: any?,
	customDuration: number?
): ()
	task.spawn(function()
		local cardWidth = if holder.AbsoluteSize.X > 0 then holder.AbsoluteSize.X else 290
		local textMaxWidth = math.max(120, cardWidth - 68)

		local titleSize = TextService:GetTextSize(titleText, 14, Enum.Font.GothamBold, Vector2.new(textMaxWidth, 200))
		local bodySize = TextService:GetTextSize(bodyText, 12, Enum.Font.Gotham, Vector2.new(textMaxWidth, 400))
		local finalHeight = math.clamp(14 + titleSize.Y + 4 + bodySize.Y + 14, 58, 260)

		local card = Instance.new("Frame")
		card.Name = "NotificationCard"
		card.BackgroundColor3 = theme.NotificationBg
		card.BackgroundTransparency = 1
		card.BorderSizePixel = 0
		card.Size = UDim2.new(1, 0, 0, finalHeight + 16)
		card.ClipsDescendants = true
		card.Parent = holder

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 16)
		corner.Parent = card

		local stroke = Instance.new("UIStroke")
		stroke.Color = theme.ElementStroke
		stroke.Thickness = 1
		stroke.Transparency = 1
		stroke.Parent = card

		local iconBadge = Instance.new("Frame")
		iconBadge.Name = "IconBadge"
		iconBadge.BorderSizePixel = 0
		iconBadge.Size = UDim2.fromOffset(32, 32)
		iconBadge.Position = UDim2.fromOffset(12, 13)
		iconBadge.BackgroundColor3 = theme.Accent
		iconBadge.BackgroundTransparency = 1
		iconBadge.Parent = card

		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(1, 0)
		badgeCorner.Parent = iconBadge

		local iconUri, rectSize, rectOffset = resolveIcon(iconInput)
		local hasDirectImage = iconUri ~= "" and rectSize == nil
		local fallbackGlyph = "i"
		if type(iconInput) == "string" then
			local low = iconInput:lower()
			if low == "check" then
				fallbackGlyph = "✓"
			elseif low == "shield" then
				fallbackGlyph = "✦"
			elseif low == "settings" then
				fallbackGlyph = "⚙"
			elseif low == "home" then
				fallbackGlyph = "⌂"
			end
		end

		local iconImg = Instance.new("ImageLabel")
		iconImg.Name = "Icon"
		iconImg.BackgroundTransparency = 1
		iconImg.ScaleType = Enum.ScaleType.Fit
		iconImg.Image = if hasDirectImage then iconUri else ""
		iconImg.ImageTransparency = 1
		iconImg.Size = UDim2.fromOffset(18, 18)
		iconImg.Position = UDim2.fromOffset(7, 7)
		iconImg.Visible = hasDirectImage
		if rectSize and rectOffset and hasDirectImage then
			iconImg.ImageRectSize = rectSize
			iconImg.ImageRectOffset = rectOffset
		end
		iconImg.Parent = iconBadge

		local glyphLbl = Instance.new("TextLabel")
		glyphLbl.Name = "Glyph"
		glyphLbl.BackgroundTransparency = 1
		glyphLbl.Font = Enum.Font.GothamBold
		glyphLbl.TextSize = 15
		glyphLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		glyphLbl.TextTransparency = 1
		glyphLbl.Text = fallbackGlyph
		glyphLbl.Size = UDim2.fromScale(1, 1)
		glyphLbl.Visible = not hasDirectImage
		glyphLbl.Parent = iconBadge

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Name = "Title"
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 14
		titleLbl.TextWrapped = true
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextYAlignment = Enum.TextYAlignment.Top
		titleLbl.TextColor3 = theme.TextPrimary
		titleLbl.TextTransparency = 1
		titleLbl.Text = titleText
		titleLbl.Size = UDim2.new(1, -66, 0, titleSize.Y + 2)
		titleLbl.Position = UDim2.fromOffset(54, 12)
		titleLbl.Parent = card

		local descLbl = Instance.new("TextLabel")
		descLbl.Name = "Description"
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 12
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextYAlignment = Enum.TextYAlignment.Top
		descLbl.TextColor3 = theme.TextSecondary
		descLbl.TextTransparency = 1
		descLbl.Text = bodyText
		descLbl.Size = UDim2.new(1, -66, 0, bodySize.Y + 2)
		descLbl.Position = UDim2.fromOffset(54, 14 + titleSize.Y + 4)
		descLbl.Parent = card

		local tInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(card, tInfo, { Size = UDim2.new(1, 0, 0, finalHeight), BackgroundTransparency = 0.06 }):Play()
		task.wait(0.05)
		TweenService:Create(iconBadge, tInfo, { BackgroundTransparency = 0.12 }):Play()
		if hasDirectImage then
			TweenService:Create(iconImg, tInfo, { ImageTransparency = 0 }):Play()
		else
			TweenService:Create(glyphLbl, tInfo, { TextTransparency = 0 }):Play()
		end
		task.wait(0.04)
		TweenService:Create(titleLbl, tInfo, { TextTransparency = 0 }):Play()
		TweenService:Create(descLbl, tInfo, { TextTransparency = 0 }):Play()
		TweenService:Create(stroke, tInfo, { Transparency = 0.4 }):Play()

		local computedDuration = customDuration or math.clamp(2.5 + (#titleText + #bodyText) * 0.04, 3, 10)
		task.delay(computedDuration, function()
			if not card.Parent then
				return
			end
			local outInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(stroke, outInfo, { Transparency = 1 }):Play()
			TweenService:Create(descLbl, outInfo, { TextTransparency = 1 }):Play()
			TweenService:Create(titleLbl, outInfo, { TextTransparency = 1 }):Play()
			TweenService:Create(iconBadge, outInfo, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(iconImg, outInfo, { ImageTransparency = 1 }):Play()
			TweenService:Create(glyphLbl, outInfo, { TextTransparency = 1 }):Play()
			local shrinkTween = TweenService:Create(card, outInfo, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) })
			shrinkTween:Play()
			shrinkTween.Completed:Connect(function()
				card:Destroy()
			end)
		end)
	end)
end

local LibEx = {}
LibEx.__index = LibEx

export type LibExOptions = {
	Name: string?,
	FolderName: string?,
	ConfigFileName: string?,
	Theme: (string | ThemeSlots)?,
	ToggleKey: Enum.KeyCode?,
	GuiAssetId: (number | string)?,
	KeySystem: {
		Enabled: boolean?,
		Keys: { string }?,
		Title: string?,
		Note: string?,
		FileName: string?,
		SaveKey: boolean?,
	}?,
	LocalAssets: { [string]: string }?,
	DisableAllRequests: boolean?,
}

function LibEx.CreateWindow(options: LibExOptions?)
	local opts: LibExOptions = options or {}
	local windowTitle = opts.Name or "LibEx"
	local toggleKey: Enum.KeyCode = opts.ToggleKey or Enum.KeyCode.K
	local store = createSettingsStore(opts.FolderName, opts.ConfigFileName)

	if opts.DisableAllRequests == true then
		Telemetry.DeveloperDisableAllRequests = true
	end

	if opts.LocalAssets then
		ensureLocalAssets(store.FolderName, opts.LocalAssets)
	end

	local activeTheme: ThemeSlots = Themes.iOSDark
	if type(opts.Theme) == "string" and Themes[opts.Theme] then
		activeTheme = Themes[opts.Theme]
		store.Values.Theme = opts.Theme
	elseif type(opts.Theme) == "table" then
		activeTheme = opts.Theme :: ThemeSlots
	elseif type(store:Get("Theme")) == "string" and Themes[store:Get("Theme")] then
		activeTheme = Themes[store:Get("Theme")]
	end

	local targetGuiName = "LibEx_" .. sanitizeFileName(windowTitle)
	local gui = loadGuiWithVersionCheck(opts.GuiAssetId, targetGuiName)
	local container = placeGuiCascade(gui, targetGuiName)
	evictExistingCopies(container, targetGuiName, gui)

	local cleanupConnections: { RBXScriptConnection } = {}
	local themeRefreshCallbacks: { () -> () } = {}
	local activeBarDragUpdater: ((Vector2) -> ())? = nil
	local activeBarDragEnd: (() -> ())? = nil

	local dismantleEvent = Instance.new("BindableEvent")
	dismantleEvent.Name = "Dismantle"
	dismantleEvent.Parent = gui

	local function destroyAll(): ()
		activeBarDragUpdater = nil
		activeBarDragEnd = nil
		for _, conn in ipairs(cleanupConnections) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		table.clear(cleanupConnections)
		table.clear(themeRefreshCallbacks)
		pcall(function()
			gui:Destroy()
		end)
	end

	dismantleEvent.Event:Connect(destroyAll)

	table.insert(
		cleanupConnections,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if activeBarDragUpdater and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				activeBarDragUpdater(Vector2.new(input.Position.X, input.Position.Y))
			end
		end)
	)

	table.insert(
		cleanupConnections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if activeBarDragEnd and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				local endFn = activeBarDragEnd
				activeBarDragUpdater = nil
				activeBarDragEnd = nil
				endFn()
			end
		end)
	)

	local function getInitialViewportSize(): Vector2
		local cam = workspace.CurrentCamera
		return if cam then cam.ViewportSize else Vector2.new(1280, 720)
	end

	local initVp = getInitialViewportSize()
	local initCompact = initVp.X < 680
	local initW = if initCompact then math.clamp(math.floor(initVp.X * 0.92), 310, 560) else math.clamp(math.floor(initVp.X * 0.56), 560, 680)
	local initH = if initCompact then math.clamp(math.floor(initVp.Y * 0.78), 320, 480) else math.clamp(math.floor(initVp.Y * 0.64), 400, 500)

	local mw = Instance.new("Frame")
	mw.Name = "MainWindow"
	mw.AnchorPoint = Vector2.new(0.5, 0.5)
	mw.Size = UDim2.fromOffset(initW, initH)
	mw.Position = UDim2.fromScale(0.5, 0.5)
	mw.BackgroundColor3 = activeTheme.Background
	mw.BorderSizePixel = 0
	mw.ClipsDescendants = true
	mw.Parent = gui

	local mwScale = Instance.new("UIScale")
	mwScale.Scale = 1
	mwScale.Parent = mw

	local mwCorner = Instance.new("UICorner")
	mwCorner.CornerRadius = UDim.new(0, 20)
	mwCorner.Parent = mw

	local mwStroke = Instance.new("UIStroke")
	mwStroke.Color = activeTheme.ElementStroke
	mwStroke.Thickness = 1
	mwStroke.Transparency = 0.4
	mwStroke.Parent = mw

	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, 0, 0, 46)
	topBar.BackgroundColor3 = activeTheme.TopBar
	topBar.BorderSizePixel = 0
	topBar.Parent = mw

	local topCorner = Instance.new("UICorner")
	topCorner.CornerRadius = UDim.new(0, 20)
	topCorner.Parent = topBar

	local topBarBottomCover = Instance.new("Frame")
	topBarBottomCover.Name = "TopBarBottomCover"
	topBarBottomCover.Size = UDim2.new(1, 0, 0, 14)
	topBarBottomCover.Position = UDim2.new(0, 0, 1, -14)
	topBarBottomCover.BackgroundColor3 = activeTheme.TopBar
	topBarBottomCover.BorderSizePixel = 0
	topBarBottomCover.Parent = topBar

	local tactileBar = Instance.new("Frame")
	tactileBar.Name = "TactileHandle"
	tactileBar.Size = UDim2.fromOffset(36, 4)
	tactileBar.Position = UDim2.new(0.5, -18, 0, 6)
	tactileBar.BackgroundColor3 = activeTheme.TextSecondary
	tactileBar.BackgroundTransparency = 0.55
	tactileBar.BorderSizePixel = 0
	tactileBar.Parent = topBar

	local tactileCorner = Instance.new("UICorner")
	tactileCorner.CornerRadius = UDim.new(1, 0)
	tactileCorner.Parent = tactileBar

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 15
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextYAlignment = Enum.TextYAlignment.Center
	titleLabel.TextColor3 = activeTheme.TextPrimary
	titleLabel.Text = windowTitle
	titleLabel.Size = UDim2.new(1, -96, 1, 0)
	titleLabel.Position = UDim2.fromOffset(16, 2)
	titleLabel.Parent = topBar

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.Text = "X"
	closeBtn.AutoButtonColor = false
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 14
	closeBtn.TextYAlignment = Enum.TextYAlignment.Center
	closeBtn.BackgroundColor3 = activeTheme.TabActive
	closeBtn.TextColor3 = activeTheme.TextPrimary
	closeBtn.Size = UDim2.fromOffset(30, 30)
	closeBtn.Position = UDim2.new(1, -42, 0.5, -15)
	closeBtn.Parent = topBar

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(1, 0)
	closeCorner.Parent = closeBtn

	local tabBar = Instance.new("ScrollingFrame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundTransparency = 1
	tabBar.ScrollBarThickness = 2
	tabBar.BorderSizePixel = 0
	tabBar.Parent = mw

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local pagesHolder = Instance.new("Frame")
	pagesHolder.Name = "PagesHolder"
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.BorderSizePixel = 0
	pagesHolder.Parent = mw

	local resizeHandle = Instance.new("TextButton")
	resizeHandle.Name = "TransparentOverlay"
	resizeHandle.Text = ""
	resizeHandle.AutoButtonColor = false
	resizeHandle.BorderSizePixel = 0
	resizeHandle.BackgroundTransparency = 1
	resizeHandle.Size = UDim2.fromOffset(26, 26)
	resizeHandle.Position = UDim2.new(0, 2, 1, -28)
	resizeHandle.ZIndex = 10
	resizeHandle.Parent = mw

	local resizeLine1 = Instance.new("Frame")
	resizeLine1.Name = "ResizeLine"
	resizeLine1.Size = UDim2.fromOffset(12, 2)
	resizeLine1.Position = UDim2.fromOffset(6, 17)
	resizeLine1.Rotation = 45
	resizeLine1.BackgroundColor3 = activeTheme.TextSecondary
	resizeLine1.BackgroundTransparency = 0.35
	resizeLine1.BorderSizePixel = 0
	resizeLine1.Parent = resizeHandle

	local rLine1Corner = Instance.new("UICorner")
	rLine1Corner.CornerRadius = UDim.new(1, 0)
	rLine1Corner.Parent = resizeLine1

	local resizeLine2 = Instance.new("Frame")
	resizeLine2.Name = "ResizeLine"
	resizeLine2.Size = UDim2.fromOffset(7, 2)
	resizeLine2.Position = UDim2.fromOffset(6, 20)
	resizeLine2.Rotation = 45
	resizeLine2.BackgroundColor3 = activeTheme.TextSecondary
	resizeLine2.BackgroundTransparency = 0.35
	resizeLine2.BorderSizePixel = 0
	resizeLine2.Parent = resizeHandle

	local rLine2Corner = Instance.new("UICorner")
	rLine2Corner.CornerRadius = UDim.new(1, 0)
	rLine2Corner.Parent = resizeLine2

	local notifHolder = Instance.new("Frame")
	notifHolder.Name = "NotificationsHolder"
	notifHolder.Size = UDim2.new(0, if initCompact then 260 else 300, 0, 320)
	notifHolder.Position = if initCompact then UDim2.new(1, -272, 1, -332) else UDim2.new(1, -316, 1, -336)
	notifHolder.BackgroundTransparency = 1
	notifHolder.BorderSizePixel = 0
	notifHolder.Parent = gui

	local notifLayout = Instance.new("UIListLayout")
	notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notifLayout.Padding = UDim.new(0, 8)
	notifLayout.Parent = notifHolder

	local restorePill = Instance.new("Frame")
	restorePill.Name = "RestorePill"
	restorePill.AnchorPoint = Vector2.new(0.5, 0)
	restorePill.Size = UDim2.fromOffset(146, 38)
	restorePill.Position = UDim2.new(0.5, 0, 0, 14)
	restorePill.BackgroundColor3 = activeTheme.TopBar
	restorePill.BackgroundTransparency = 1
	restorePill.BorderSizePixel = 0
	restorePill.Visible = false
	restorePill.Parent = gui

	local pillScale = Instance.new("UIScale")
	pillScale.Scale = 0.85
	pillScale.Parent = restorePill

	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = restorePill

	local pillStroke = Instance.new("UIStroke")
	pillStroke.Color = activeTheme.ElementStroke
	pillStroke.Thickness = 1
	pillStroke.Transparency = 1
	pillStroke.Parent = restorePill

	local pillDot = Instance.new("Frame")
	pillDot.Size = UDim2.fromOffset(8, 8)
	pillDot.Position = UDim2.new(0, 14, 0.5, -4)
	pillDot.BackgroundColor3 = activeTheme.Accent
	pillDot.BackgroundTransparency = 1
	pillDot.BorderSizePixel = 0
	pillDot.Parent = restorePill

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = pillDot

	local pillLabel = Instance.new("TextLabel")
	pillLabel.BackgroundTransparency = 1
	pillLabel.Font = Enum.Font.GothamBold
	pillLabel.TextSize = 13
	pillLabel.TextXAlignment = Enum.TextXAlignment.Left
	pillLabel.TextYAlignment = Enum.TextYAlignment.Center
	pillLabel.TextColor3 = activeTheme.TextPrimary
	pillLabel.TextTransparency = 1
	pillLabel.Text = windowTitle
	pillLabel.TextTruncate = Enum.TextTruncate.AtEnd
	pillLabel.Size = UDim2.new(1, -34, 1, 0)
	pillLabel.Position = UDim2.fromOffset(28, 0)
	pillLabel.Parent = restorePill

	type TabEntry = {
		Name: string,
		Button: TextButton,
		Page: ScrollingFrame,
		TargetBgTransp: number,
		TargetTextTransp: number,
		TargetStrokeTransp: number,
	}
	local tabs: { TabEntry } = {}
	local activeTabName: string? = nil
	local guiVisible = true
	local visibilityGeneration = 0
	local userResizedManually = false
	local currentCompactMode = initCompact

	local function applyLayoutForSize(widthPx: number, heightPx: number): ()
		local isCompact = widthPx < 480
		currentCompactMode = isCompact
		mw.Size = UDim2.fromOffset(widthPx, heightPx)

		if isCompact then
			tabBar.Size = UDim2.new(1, -20, 0, 38)
			tabBar.Position = UDim2.fromOffset(10, 52)
			tabBar.ScrollingDirection = Enum.ScrollingDirection.X
			tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
			tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
			tabLayout.FillDirection = Enum.FillDirection.Horizontal
			tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center

			for _, entry in ipairs(tabs) do
				entry.Button.Size = UDim2.fromOffset(100, 32)
			end

			pagesHolder.Size = UDim2.new(1, -20, 1, -108)
			pagesHolder.Position = UDim2.fromOffset(10, 96)
		else
			tabBar.Size = UDim2.new(0, 148, 1, -66)
			tabBar.Position = UDim2.fromOffset(12, 52)
			tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
			tabBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
			tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
			tabLayout.FillDirection = Enum.FillDirection.Vertical
			tabLayout.VerticalAlignment = Enum.VerticalAlignment.Top

			for _, entry in ipairs(tabs) do
				entry.Button.Size = UDim2.new(1, -6, 0, 34)
			end

			pagesHolder.Size = UDim2.new(1, -176, 1, -62)
			pagesHolder.Position = UDim2.fromOffset(168, 52)
		end
	end

	local function syncWithViewport(): ()
		local vp = getInitialViewportSize()
		local compactScreen = vp.X < 680
		notifHolder.Size = UDim2.new(0, if compactScreen then 260 else 300, 0, 320)
		notifHolder.Position = if compactScreen then UDim2.new(1, -272, 1, -332) else UDim2.new(1, -316, 1, -336)

		if not userResizedManually then
			local targetW = if compactScreen then math.clamp(math.floor(vp.X * 0.92), 310, 560) else math.clamp(math.floor(vp.X * 0.56), 560, 680)
			local targetH = if compactScreen then math.clamp(math.floor(vp.Y * 0.78), 320, 480) else math.clamp(math.floor(vp.Y * 0.64), 400, 500)
			applyLayoutForSize(targetW, targetH)
		else
			local clampedW = math.clamp(mw.AbsoluteSize.X, 300, math.max(300, vp.X - 16))
			local clampedH = math.clamp(mw.AbsoluteSize.Y, 260, math.max(260, vp.Y - 16))
			applyLayoutForSize(clampedW, clampedH)
		end
	end

	syncWithViewport()

	local cam = workspace.CurrentCamera
	if cam then
		table.insert(
			cleanupConnections,
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(syncWithViewport)
		)
	end

	local resizing = false
	local resizeStartPointer = Vector2.zero
	local resizeStartSize = Vector2.zero
	local resizeStartRightX = 0
	local resizeStartTopY = 0

	table.insert(
		cleanupConnections,
		resizeHandle.MouseEnter:Connect(function()
			if not resizing then
				TweenService:Create(resizeLine1, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
				TweenService:Create(resizeLine2, TweenInfo.new(0.15), { BackgroundTransparency = 0 }):Play()
			end
		end)
	)
	table.insert(
		cleanupConnections,
		resizeHandle.MouseLeave:Connect(function()
			if not resizing then
				TweenService:Create(resizeLine1, TweenInfo.new(0.15), { BackgroundTransparency = 0.35 }):Play()
				TweenService:Create(resizeLine2, TweenInfo.new(0.15), { BackgroundTransparency = 0.35 }):Play()
			end
		end)
	)

	table.insert(
		cleanupConnections,
		resizeHandle.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if mw.AnchorPoint ~= Vector2.zero then
					local absPos = mw.AbsolutePosition
					mw.AnchorPoint = Vector2.zero
					mw.Position = UDim2.fromOffset(absPos.X, absPos.Y)
				end
				resizing = true
				userResizedManually = true
				resizeStartPointer = Vector2.new(input.Position.X, input.Position.Y)
				resizeStartSize = mw.AbsoluteSize
				resizeStartRightX = mw.AbsolutePosition.X + mw.AbsoluteSize.X
				resizeStartTopY = mw.AbsolutePosition.Y
				TweenService:Create(resizeLine1, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
				TweenService:Create(resizeLine2, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
			end
		end)
	)

	table.insert(
		cleanupConnections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if resizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				resizing = false
				TweenService:Create(resizeLine1, TweenInfo.new(0.15), { BackgroundTransparency = 0.35 }):Play()
				TweenService:Create(resizeLine2, TweenInfo.new(0.15), { BackgroundTransparency = 0.35 }):Play()
			end
		end)
	)

	table.insert(
		cleanupConnections,
		RunService.RenderStepped:Connect(function()
			if not resizing then
				return
			end
			local mouseLoc = UserInputService:GetMouseLocation()
			local adjustedPointer = mouseLoc
			if not gui.IgnoreGuiInset then
				adjustedPointer = mouseLoc - GuiService:GetGuiInset()
			end
			local deltaX = resizeStartPointer.X - adjustedPointer.X
			local deltaY = adjustedPointer.Y - resizeStartPointer.Y

			local vp = getInitialViewportSize()
			local maxW = math.max(300, resizeStartRightX - 8)
			local maxH = math.max(260, vp.Y - resizeStartTopY - 8)

			local newW = math.clamp(math.round(resizeStartSize.X + deltaX), 300, maxW)
			local newH = math.clamp(math.round(resizeStartSize.Y + deltaY), 260, maxH)
			local newLeftX = resizeStartRightX - newW

			mw.Position = UDim2.fromOffset(newLeftX, resizeStartTopY)
			applyLayoutForSize(newW, newH)
		end)
	)

	attachManualDrag(topBar, mw, tactileBar, cleanupConnections, nil)

	local function setTabVisualState(entry: TabEntry, selected: boolean, instant: boolean?): ()
		local bgT = if selected then 0.08 else 0.75
		local txtT = if selected then 0 else 0.35
		local strT = if selected then 0.3 else 0.85
		entry.TargetBgTransp = bgT
		entry.TargetTextTransp = txtT
		entry.TargetStrokeTransp = strT

		if instant then
			entry.Button.BackgroundTransparency = bgT
			entry.Button.TextTransparency = txtT
			entry.Button.BackgroundColor3 = if selected then activeTheme.TabActive else activeTheme.TabInactive
			local st = entry.Button:FindFirstChildOfClass("UIStroke")
			if st then
				st.Transparency = strT
			end
		else
			local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(entry.Button, ti, {
				BackgroundTransparency = bgT,
				TextTransparency = txtT,
				BackgroundColor3 = if selected then activeTheme.TabActive else activeTheme.TabInactive,
			}):Play()
			local st = entry.Button:FindFirstChildOfClass("UIStroke")
			if st then
				TweenService:Create(st, ti, { Transparency = strT }):Play()
			end
		end
	end

	local function selectTab(tabName: string): ()
		activeTabName = tabName
		for _, entry in ipairs(tabs) do
			local isSel = (entry.Name == tabName)
			entry.Page.Visible = isSel
			setTabVisualState(entry, isSel, false)
		end
	end

	local function tweenWindowContent(targetAlpha: number, ti: TweenInfo): ()
		local transp = 1 - targetAlpha
		TweenService:Create(mw, ti, { BackgroundTransparency = transp }):Play()
		TweenService:Create(mwStroke, ti, { Transparency = math.lerp(1, 0.4, targetAlpha) }):Play()
		TweenService:Create(topBar, ti, { BackgroundTransparency = transp }):Play()
		TweenService:Create(topBarBottomCover, ti, { BackgroundTransparency = transp }):Play()
		TweenService:Create(tactileBar, ti, { BackgroundTransparency = math.lerp(1, 0.55, targetAlpha) }):Play()
		TweenService:Create(titleLabel, ti, { TextTransparency = transp }):Play()
		TweenService:Create(closeBtn, ti, { BackgroundTransparency = transp, TextTransparency = transp }):Play()
		TweenService:Create(resizeLine1, ti, { BackgroundTransparency = math.lerp(1, 0.35, targetAlpha) }):Play()
		TweenService:Create(resizeLine2, ti, { BackgroundTransparency = math.lerp(1, 0.35, targetAlpha) }):Play()

		for _, page in ipairs(pagesHolder:GetChildren()) do
			if page:IsA("ScrollingFrame") then
				for _, desc in ipairs(page:GetDescendants()) do
					if desc.Name == "TransparentOverlay" or desc.Name == "CategoryBody" or desc.Name == "PresetsRow" then
						continue
					end
					if desc:IsA("Frame") and (desc.Name:match("^Element_") or desc.Name:match("^Category_")) then
						TweenService:Create(desc, ti, { BackgroundTransparency = math.lerp(1, 0.06, targetAlpha) }):Play()
						local st = desc:FindFirstChildOfClass("UIStroke")
						if st then
							TweenService:Create(st, ti, { Transparency = math.lerp(1, 0.45, targetAlpha) }):Play()
						end
					elseif desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then
						if desc:IsA("TextLabel") then
							TweenService:Create(desc, ti, { TextTransparency = transp }):Play()
						elseif desc.Name == "SegmentItem" then
							TweenService:Create(desc, ti, { TextTransparency = transp }):Play()
						else
							TweenService:Create(desc, ti, {
								TextTransparency = transp,
								BackgroundTransparency = transp,
							}):Play()
						end
					end
				end
			end
		end

		for _, entry in ipairs(tabs) do
			if targetAlpha > 0.5 then
				setTabVisualState(entry, entry.Name == activeTabName, false)
			else
				TweenService:Create(entry.Button, ti, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
				local st = entry.Button:FindFirstChildOfClass("UIStroke")
				if st then
					TweenService:Create(st, ti, { Transparency = 1 }):Play()
				end
			end
		end
	end

	local function tweenPillContent(targetAlpha: number, ti: TweenInfo): ()
		local transp = 1 - targetAlpha
		TweenService:Create(restorePill, ti, { BackgroundTransparency = math.lerp(1, 0.06, targetAlpha) }):Play()
		TweenService:Create(pillStroke, ti, { Transparency = math.lerp(1, 0.35, targetAlpha) }):Play()
		TweenService:Create(pillDot, ti, { BackgroundTransparency = transp }):Play()
		TweenService:Create(pillLabel, ti, { TextTransparency = transp }):Play()
		TweenService:Create(pillScale, ti, { Scale = if targetAlpha > 0.5 then 1 else 0.85 }):Play()
	end

	local function setWindowVisible(visible: boolean): ()
		if guiVisible == visible then
			return
		end
		guiVisible = visible
		visibilityGeneration += 1
		local gen = visibilityGeneration

		local outInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local inInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

		if visible then
			tweenPillContent(0, outInfo)
			task.delay(0.14, function()
				if gen ~= visibilityGeneration or not guiVisible then
					return
				end
				restorePill.Visible = false
				mwScale.Scale = 0.93
				mw.Visible = true
				TweenService:Create(mwScale, inInfo, { Scale = 1 }):Play()
				tweenWindowContent(1, inInfo)
			end)
		else
			TweenService:Create(mwScale, outInfo, { Scale = 0.93 }):Play()
			tweenWindowContent(0, outInfo)
			task.delay(0.16, function()
				if gen ~= visibilityGeneration or guiVisible then
					return
				end
				mw.Visible = false
				mwScale.Scale = 1
				pillScale.Scale = 0.85
				restorePill.Visible = true
				tweenPillContent(1, inInfo)
			end)
		end
	end

	attachManualDrag(restorePill, restorePill, nil, cleanupConnections, function()
		setWindowVisible(true)
	end)

	table.insert(
		cleanupConnections,
		closeBtn.MouseButton1Click:Connect(function()
			setWindowVisible(false)
		end)
	)

	table.insert(
		cleanupConnections,
		UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
			if gameProcessed or UserInputService:GetFocusedTextBox() ~= nil then
				return
			end
			if input.KeyCode == toggleKey then
				setWindowVisible(not guiVisible)
			end
		end)
	)

	if opts.KeySystem and opts.KeySystem.Enabled then
		local validKeys: { [string]: boolean } = {}
		for _, k in ipairs(opts.KeySystem.Keys or {}) do
			validKeys[k] = true
		end
		local savedKey = store:Get("SavedKey")
		local alreadyAuthorized = type(savedKey) == "string" and validKeys[savedKey] == true

		if not alreadyAuthorized then
			mw.Visible = false
			local authorized = false
			local promptFrame = Instance.new("Frame")
			promptFrame.Name = "KeyPrompt"
			promptFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			promptFrame.Size = UDim2.fromOffset(340, 190)
			promptFrame.Position = UDim2.fromScale(0.5, 0.5)
			promptFrame.BackgroundColor3 = activeTheme.ElementBg
			promptFrame.BorderSizePixel = 0
			promptFrame.Parent = gui

			local pCorner = Instance.new("UICorner")
			pCorner.CornerRadius = UDim.new(0, 18)
			pCorner.Parent = promptFrame

			local pTitle = Instance.new("TextLabel")
			pTitle.BackgroundTransparency = 1
			pTitle.Font = Enum.Font.GothamBold
			pTitle.TextSize = 15
			pTitle.TextColor3 = activeTheme.TextPrimary
			pTitle.Text = opts.KeySystem.Title or (windowTitle .. " - Key System")
			pTitle.Size = UDim2.new(1, -24, 0, 26)
			pTitle.Position = UDim2.fromOffset(12, 12)
			pTitle.Parent = promptFrame

			local pNote = Instance.new("TextLabel")
			pNote.BackgroundTransparency = 1
			pNote.Font = Enum.Font.Gotham
			pNote.TextSize = 12
			pNote.TextWrapped = true
			pNote.TextColor3 = activeTheme.TextSecondary
			pNote.Text = opts.KeySystem.Note or "Enter your access key to launch the script."
			pNote.Size = UDim2.new(1, -24, 0, 36)
			pNote.Position = UDim2.fromOffset(12, 42)
			pNote.Parent = promptFrame

			local keyInput = Instance.new("TextBox")
			keyInput.PlaceholderText = "Paste key..."
			keyInput.Text = ""
			keyInput.Font = Enum.Font.Gotham
			keyInput.TextSize = 13
			keyInput.BorderSizePixel = 0
			keyInput.BackgroundColor3 = activeTheme.InputBg
			keyInput.TextColor3 = activeTheme.TextPrimary
			keyInput.Size = UDim2.new(1, -24, 0, 34)
			keyInput.Position = UDim2.fromOffset(12, 86)
			keyInput.Parent = promptFrame

			local kCorner = Instance.new("UICorner")
			kCorner.CornerRadius = UDim.new(0, 10)
			kCorner.Parent = keyInput

			local submitBtn = Instance.new("TextButton")
			submitBtn.Name = "SubmitButton"
			submitBtn.Text = "Verify Key"
			submitBtn.AutoButtonColor = false
			submitBtn.BorderSizePixel = 0
			submitBtn.Font = Enum.Font.GothamBold
			submitBtn.TextSize = 13
			submitBtn.BackgroundColor3 = activeTheme.Accent
			submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			submitBtn.Size = UDim2.new(1, -24, 0, 34)
			submitBtn.Position = UDim2.fromOffset(12, 130)
			submitBtn.Parent = promptFrame

			local sCorner = Instance.new("UICorner")
			sCorner.CornerRadius = UDim.new(0, 10)
			sCorner.Parent = submitBtn

			submitBtn.MouseButton1Click:Connect(function()
				local entered = keyInput.Text:match("^%s*(.-)%s*$") or ""
				if validKeys[entered] then
					authorized = true
					if opts.KeySystem and opts.KeySystem.SaveKey then
						store.Values.SavedKey = entered
						saveConfigToDisk(store, gui)
					end
					promptFrame:Destroy()
					mw.Visible = true
				else
					keyInput.Text = ""
					keyInput.PlaceholderText = "Invalid key, try again"
				end
			end)

			repeat
				task.wait(0.1)
			until authorized or not gui.Parent
		end
	end

	local function refreshAllThemeColors(): ()
		mw.BackgroundColor3 = activeTheme.Background
		mwStroke.Color = activeTheme.ElementStroke
		topBar.BackgroundColor3 = activeTheme.TopBar
		topBarBottomCover.BackgroundColor3 = activeTheme.TopBar
		tactileBar.BackgroundColor3 = activeTheme.TextSecondary
		titleLabel.TextColor3 = activeTheme.TextPrimary
		closeBtn.BackgroundColor3 = activeTheme.TabActive
		closeBtn.TextColor3 = activeTheme.TextPrimary
		resizeLine1.BackgroundColor3 = activeTheme.TextSecondary
		resizeLine2.BackgroundColor3 = activeTheme.TextSecondary

		restorePill.BackgroundColor3 = activeTheme.TopBar
		pillStroke.Color = activeTheme.ElementStroke
		pillDot.BackgroundColor3 = activeTheme.Accent
		pillLabel.TextColor3 = activeTheme.TextPrimary

		for _, entry in ipairs(tabs) do
			entry.Button.TextColor3 = activeTheme.TextPrimary
			entry.Button.BackgroundColor3 = if entry.Name == activeTabName then activeTheme.TabActive else activeTheme.TabInactive
			local st = entry.Button:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = activeTheme.ElementStroke
			end
		end

		for _, cb in ipairs(themeRefreshCallbacks) do
			cb()
		end
	end

	loadConfigFromDisk(store)
	refreshAllThemeColors()

	local windowApi = {}

	function windowApi:Notify(notifOpts: { Title: string?, Content: string?, Icon: any?, Duration: number? }): ()
		showNotification(
			notifHolder,
			activeTheme,
			(notifOpts and notifOpts.Title) or "LibEx",
			(notifOpts and notifOpts.Content) or "",
			notifOpts and notifOpts.Icon,
			notifOpts and notifOpts.Duration
		)
	end

	function windowApi:SetTheme(themeNameOrTable: string | ThemeSlots): ()
		if type(themeNameOrTable) == "string" and Themes[themeNameOrTable] then
			activeTheme = Themes[themeNameOrTable]
			store:SetUserSetting("Theme", themeNameOrTable)
		elseif type(themeNameOrTable) == "table" then
			activeTheme = themeNameOrTable
		end
		refreshAllThemeColors()
		saveConfigToDisk(store, gui)
	end

	function windowApi:SetVisible(visible: boolean): ()
		setWindowVisible(visible)
	end

	function windowApi:Destroy(): ()
		destroyAll()
	end

	function windowApi:GetSetting(key: string): any
		return store:Get(key)
	end

	function windowApi:SetOverride(key: string, value: any): ()
		store:SetOverride(key, value)
		if key == "TelemetryOptOut" and value == true then
			flushOrDropTelemetry(store)
		end
	end

	function windowApi:ClearOverride(key: string): ()
		store:ClearOverride(key)
		flushOrDropTelemetry(store)
	end

	local tabOrderCounter = 0

	function windowApi:CreateTab(tabName: string, _icon: any?)
		tabOrderCounter += 1
		local btn = Instance.new("TextButton")
		btn.Name = "Tab_" .. tabName
		btn.LayoutOrder = tabOrderCounter
		btn.Text = tabName
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Size = if currentCompactMode then UDim2.fromOffset(100, 32) else UDim2.new(1, -6, 0, 34)
		btn.BackgroundColor3 = activeTheme.TabInactive
		btn.TextColor3 = activeTheme.TextPrimary
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 13
		btn.TextYAlignment = Enum.TextYAlignment.Center
		btn.Parent = tabBar

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 10)
		btnCorner.Parent = btn

		local btnStroke = Instance.new("UIStroke")
		btnStroke.Color = activeTheme.ElementStroke
		btnStroke.Thickness = 1
		btnStroke.Parent = btn

		local page = Instance.new("ScrollingFrame")
		page.Name = "Page_" .. tabName
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 3
		page.CanvasSize = UDim2.new(0, 0, 0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = false
		page.Parent = pagesHolder

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = page

		local pagePadding = Instance.new("UIPadding")
		pagePadding.PaddingBottom = UDim.new(0, 10)
		pagePadding.Parent = page

		local entry: TabEntry = {
			Name = tabName,
			Button = btn,
			Page = page,
			TargetBgTransp = 0.75,
			TargetTextTransp = 0.35,
			TargetStrokeTransp = 0.85,
		}
		table.insert(tabs, entry)

		btn.MouseButton1Click:Connect(function()
			selectTab(tabName)
		end)

		if #tabs == 1 then
			selectTab(tabName)
		end

		local orderCounter = 0
		local function nextOrder(): number
			orderCounter += 1
			return orderCounter
		end

		local function buildContainerApi(targetParent: Instance, isNested: boolean)
			local api = {}

			local function makeCard(kind: string, labelText: string, cardHeight: number?, subtitleText: string?): (Frame, TextLabel, UIStroke)
				local hasSub = type(subtitleText) == "string" and #subtitleText > 0
				local h = cardHeight or (if hasSub then 58 else 46)
				local card = Instance.new("Frame")
				card.Name = "Element_" .. kind .. "_" .. labelText
				card.LayoutOrder = nextOrder()
				card.BorderSizePixel = 0
				card.Size = UDim2.new(1, if isNested then 0 else -6, 0, h)
				card.BackgroundColor3 = if isNested then activeTheme.TopBar else activeTheme.ElementBg
				card.BackgroundTransparency = 0.06
				card.Parent = targetParent

				local cCorner = Instance.new("UICorner")
				cCorner.CornerRadius = UDim.new(0, 12)
				cCorner.Parent = card

				local cStroke = Instance.new("UIStroke")
				cStroke.Color = activeTheme.ElementStroke
				cStroke.Thickness = 1
				cStroke.Transparency = 0.45
				cStroke.Parent = card

				local lbl = Instance.new("TextLabel")
				lbl.Name = "Title"
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 13
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextYAlignment = Enum.TextYAlignment.Center
				lbl.TextTruncate = Enum.TextTruncate.AtEnd
				lbl.TextColor3 = activeTheme.TextPrimary
				lbl.Text = labelText
				lbl.Size = UDim2.new(0.54, -12, 0, if hasSub then 22 else h)
				lbl.Position = UDim2.fromOffset(14, if hasSub then 6 else 0)
				lbl.Parent = card

				local subLbl: TextLabel? = nil
				if hasSub then
					local s = Instance.new("TextLabel")
					s.Name = "Subtitle"
					s.BackgroundTransparency = 1
					s.Font = Enum.Font.Gotham
					s.TextSize = 11
					s.TextXAlignment = Enum.TextXAlignment.Left
					s.TextYAlignment = Enum.TextYAlignment.Center
					s.TextTruncate = Enum.TextTruncate.AtEnd
					s.TextColor3 = activeTheme.TextSecondary
					s.Text = subtitleText :: string
					s.Size = UDim2.new(0.54, -12, 0, 18)
					s.Position = UDim2.fromOffset(14, 28)
					s.Parent = card
					subLbl = s
				end

				table.insert(themeRefreshCallbacks, function()
					card.BackgroundColor3 = if isNested then activeTheme.TopBar else activeTheme.ElementBg
					cStroke.Color = activeTheme.ElementStroke
					lbl.TextColor3 = activeTheme.TextPrimary
					if subLbl then
						subLbl.TextColor3 = activeTheme.TextSecondary
					end
				end)

				registerElementUsage(store, kind, labelText, tabName)
				return card, lbl, cStroke
			end

			function api:CreateSection(sectionTitle: string): ()
				local sec = Instance.new("TextLabel")
				sec.Name = "Section_" .. sectionTitle
				sec.LayoutOrder = nextOrder()
				sec.BackgroundTransparency = 1
				sec.Font = Enum.Font.GothamBold
				sec.TextSize = 11
				sec.TextXAlignment = Enum.TextXAlignment.Left
				sec.TextYAlignment = Enum.TextYAlignment.Center
				sec.TextColor3 = activeTheme.TextSecondary
				sec.Text = sectionTitle:upper()
				sec.Size = UDim2.new(1, if isNested then 0 else -6, 0, 22)
				sec.Parent = targetParent

				table.insert(themeRefreshCallbacks, function()
					sec.TextColor3 = activeTheme.TextSecondary
				end)

				registerElementUsage(store, "Section", sectionTitle, tabName)
			end

			function api:CreateDivider(): ()
				local div = Instance.new("Frame")
				div.Name = "Element_Divider"
				div.LayoutOrder = nextOrder()
				div.BackgroundColor3 = activeTheme.ElementStroke
				div.BackgroundTransparency = 0.55
				div.BorderSizePixel = 0
				div.Size = UDim2.new(1, if isNested then 0 else -6, 0, 1)
				div.Parent = targetParent

				table.insert(themeRefreshCallbacks, function()
					div.BackgroundColor3 = activeTheme.ElementStroke
				end)
			end

			function api:CreateParagraph(optsPar: { Title: string, Content: string })
				local card = Instance.new("Frame")
				card.Name = "Element_Paragraph_" .. optsPar.Title
				card.LayoutOrder = nextOrder()
				card.BorderSizePixel = 0
				card.Size = UDim2.new(1, if isNested then 0 else -6, 0, 0)
				card.AutomaticSize = Enum.AutomaticSize.Y
				card.BackgroundColor3 = if isNested then activeTheme.TopBar else activeTheme.ElementBg
				card.BackgroundTransparency = 0.06
				card.Parent = targetParent

				local cCorner = Instance.new("UICorner")
				cCorner.CornerRadius = UDim.new(0, 12)
				cCorner.Parent = card

				local cStroke = Instance.new("UIStroke")
				cStroke.Color = activeTheme.ElementStroke
				cStroke.Thickness = 1
				cStroke.Transparency = 0.45
				cStroke.Parent = card

				local pad = Instance.new("UIPadding")
				pad.PaddingLeft = UDim.new(0, 14)
				pad.PaddingRight = UDim.new(0, 14)
				pad.PaddingTop = UDim.new(0, 10)
				pad.PaddingBottom = UDim.new(0, 10)
				pad.Parent = card

				local vList = Instance.new("UIListLayout")
				vList.Padding = UDim.new(0, 4)
				vList.Parent = card

				local tLbl = Instance.new("TextLabel")
				tLbl.BackgroundTransparency = 1
				tLbl.Font = Enum.Font.GothamBold
				tLbl.TextSize = 13
				tLbl.
