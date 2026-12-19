--========================================================--
--         ICESTAL HUB            --
--========================================================--
local HUB_NAME    = "Icestal Hub"
local HUB_VERSION = "1.0.0"
local RAW_URL     = "https://raw.githubusercontent.com/horarybrech/Hub/main/ProyectadosUiV2.luau"

local nativeTask = task
local RS         = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Players    = game:GetService("Players")

local runtime = {Alive = true, Threads = {}, Connections = {}, Cleanups = {}}

function runtime:Schedule(schedule, callback, ...)
	if not self.Alive then return end
	local arguments = table.pack(...)
	local thread
	thread = coroutine.create(function()
		if not self.Alive then self.Threads[thread] = nil return end
		local results = table.pack(pcall(callback, table.unpack(arguments, 1, arguments.n)))
		self.Threads[thread] = nil
		if not results[1] then error(results[2], 0) end
		return table.unpack(results, 2, results.n)
	end)
	self.Threads[thread] = true
	schedule(thread)
	return thread
end

function runtime:Spawn(callback, ...)
	return self:Schedule(nativeTask.spawn, callback, ...)
end

function runtime:Defer(callback, ...)
	return self:Schedule(nativeTask.defer, callback, ...)
end

function runtime:Delay(seconds, callback, ...)
	return self:Schedule(function(thread) nativeTask.delay(seconds, thread) end, callback, ...)
end

function runtime:Connect(signal, callback)
	if not self.Alive then return end
	local connection = signal:Connect(function(...)
		self:Spawn(callback, ...)
	end)
	self.Connections[connection] = true
	return connection
end

function runtime:AddCleanup(callback)
	if self.Alive then
		table.insert(self.Cleanups, callback)
	else
		pcall(callback)
	end
	return callback
end

function runtime:Destroy()
	if not self.Alive then return end
	self.Alive = false
	for connection in pairs(self.Connections) do
		pcall(function() connection:Disconnect() end)
	end
	table.clear(self.Connections)
	local current = coroutine.running()
	for thread in pairs(self.Threads) do
		if thread ~= current and coroutine.status(thread) ~= "dead" then
			pcall(nativeTask.cancel, thread)
		end
	end
	table.clear(self.Threads)
	for index = #self.Cleanups, 1, -1 do
		pcall(self.Cleanups[index])
	end
	table.clear(self.Cleanups)
	if _G.IcestalRuntime == self then _G.IcestalRuntime = nil end
end

if _G.IcestalRuntime then
	_G.IcestalRuntime:Destroy()
end
_G.IcestalRuntime = runtime
runtime.Threads[coroutine.running()] = true

local isSolara = false
do
	local success, executorName = pcall(function()
		local identify = identifyexecutor
		if type(identify) ~= "function" then identify = getexecutorname end
		if type(identify) == "function" then return identify() end
	end)
	isSolara = success and type(executorName) == "string" and string.lower(executorName) == "solara"
end

local cloneref = type(cloneref) == "function" and cloneref or function(...) return ... end
local CoreGui
if not isSolara then pcall(function() CoreGui = game:GetService("CoreGui") end) end
if CoreGui then pcall(function() CoreGui = cloneref(CoreGui) end) end

local ui_options = {
	main_color = Color3.fromRGB(110, 50, 160),
	min_size   = Vector2.new(660, 360),
	toggle_key = Enum.KeyCode.RightShift,
	can_resize = true,
}

local function httpGetRaw(url)
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok and type(body) == "string" and #body > 0 then
		return body
	end

	ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(body) == "string" and #body > 0 then
		return body
	end

	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if type(req) == "function" then
		local okReq, res = pcall(req, {Url = url, Method = "GET"})
		if okReq and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
			return res.Body
		end
	end
	return nil
end

local function createFallbackLibrary()
	warn("[Icestal Hub] Usando UI fallback local.")

	local function getGuiParent()
		if not isSolara and type(gethui) == "function" then
			local ok, gh = pcall(gethui)
			if ok and gh then return gh end
		end
		if CoreGui then return CoreGui end
		return Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "IcestalFallbackUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pcall(function() gui.Parent = getGuiParent() end)
	runtime:AddCleanup(function() pcall(function() gui:Destroy() end) end)

	local fallbackLib = {Runtime = runtime}
	function fallbackLib:Destroy()
		runtime:Destroy()
	end
	function fallbackLib:EnableAntiAFK()
		local player = Players.LocalPlayer
		local vu = game:GetService("VirtualUser")
		return runtime:Connect(player.Idled, function()
			pcall(function()
				vu:CaptureController()
				vu:ClickButton2(Vector2.new())
			end)
		end)
	end
	function fallbackLib:CreatePrivacyRedactor()
		return {SetEnabled = function() end}
	end

	function fallbackLib:AddWindow(title, opts)
		opts = opts or ui_options
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(0, (opts.min_size and opts.min_size.X) or 620, 0, (opts.min_size and opts.min_size.Y) or 360)
		frame.Position = UDim2.new(0.5, -310, 0.5, -180)
		frame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Draggable = true
		frame.Parent = gui

		local header = Instance.new("TextLabel")
		header.Size = UDim2.new(1, 0, 0, 30)
		header.BackgroundColor3 = opts.main_color or ui_options.main_color
		header.Text = "  " .. tostring(title) .. " (Fallback)"
		header.TextColor3 = Color3.new(1, 1, 1)
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.Font = Enum.Font.GothamBold
		header.TextSize = 14
		header.Parent = frame

		local tabBar = Instance.new("ScrollingFrame")
		tabBar.Size = UDim2.new(1, -16, 0, 30)
		tabBar.Position = UDim2.new(0, 8, 0, 36)
		tabBar.BackgroundTransparency = 1
		tabBar.ScrollBarThickness = 2
		tabBar.Parent = frame

		local tabLayout = Instance.new("UIListLayout")
		tabLayout.FillDirection = Enum.FillDirection.Horizontal
		tabLayout.Padding = UDim.new(0, 6)
		tabLayout.Parent = tabBar

		local body = Instance.new("Frame")
		body.Size = UDim2.new(1, -16, 1, -76)
		body.Position = UDim2.new(0, 8, 0, 70)
		body.BackgroundTransparency = 1
		body.Parent = frame

		runtime:Connect(UIS.InputBegan, function(input, gp)
			if not gp and input.KeyCode == (ui_options.toggle_key or Enum.KeyCode.RightShift) then
				gui.Enabled = not gui.Enabled
			end
		end)

		local pages = {}
		local win = {}

		function win:AddTab(name)
			local page = Instance.new("ScrollingFrame")
			page.Size = UDim2.new(1, 0, 1, 0)
			page.BackgroundTransparency = 1
			page.ScrollBarThickness = 4
			page.AutomaticCanvasSize = Enum.AutomaticSize.Y
			page.CanvasSize = UDim2.new(0, 0, 0, 0)
			page.Visible = false
			page.Parent = body
			table.insert(pages, page)

			local layout = Instance.new("UIListLayout")
			layout.Padding = UDim.new(0, 6)
			layout.Parent = page

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 90, 1, 0)
			btn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Text = tostring(name)
			btn.Font = Enum.Font.GothamSemibold
			btn.TextSize = 12
			btn.Parent = tabBar

			local tabObj = {}
			function tabObj:Show()
				for _, p in ipairs(pages) do p.Visible = false end
				page.Visible = true
			end
			runtime:Connect(btn.MouseButton1Click, function() tabObj:Show() end)

			function tabObj:AddLabel(txt)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -8, 0, 20)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextWrapped = true
				lbl.AutomaticSize = Enum.AutomaticSize.Y
				lbl.Font = Enum.Font.Gotham
				lbl.TextSize = 13
				lbl.Text = tostring(txt)
				lbl.Parent = page
				return lbl
			end

			function tabObj:AddButton(txt, cb)
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 26)
				b.BackgroundColor3 = opts.main_color or ui_options.main_color
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Font = Enum.Font.GothamSemibold
				b.TextSize = 13
				b.Text = tostring(txt)
				b.Parent = page
				runtime:Connect(b.MouseButton1Click, function() if type(cb) == "function" then pcall(cb) end end)
				return b
			end

			function tabObj:AddSwitch(txt, cb)
				local state = false
				local api = {}
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 26)
				b.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Font = Enum.Font.GothamSemibold
				b.TextSize = 13
				b.Parent = page
				local function sync()
					b.Text = (state and "[ON]  " or "[OFF] ") .. tostring(txt)
				end
				sync()
				function api:Set(val)
					state = not not val
					sync()
					if type(cb) == "function" then pcall(cb, state) end
				end
				runtime:Connect(b.MouseButton1Click, function() api:Set(not state) end)
				return api, b
			end

			function tabObj:AddTextBox(placeholder, cb)
				local tb = Instance.new("TextBox")
				tb.Size = UDim2.new(1, -8, 0, 26)
				tb.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
				tb.TextColor3 = Color3.new(1, 1, 1)
				tb.PlaceholderText = tostring(placeholder)
				tb.Font = Enum.Font.Gotham
				tb.TextSize = 13
				tb.Parent = page
				runtime:Connect(tb.FocusLost, function(enter)
					if enter and type(cb) == "function" then pcall(cb, tb.Text) end
				end)
				return tb
			end

			function tabObj:AddSlider(txt, cb, sOpts)
				sOpts = sOpts or {}
				local minV, maxV = sOpts.min or 0, sOpts.max or 100
				local cur = minV
				local api = {}
				local lbl = tabObj:AddLabel(txt .. ": " .. tostring(cur))
				function api:Set(v)
					cur = math.clamp(tonumber(v) or minV, minV, maxV)
					lbl.Text = txt .. ": " .. tostring(cur)
					if type(cb) == "function" then pcall(cb, cur) end
				end
				return api, lbl
			end

			function tabObj:AddKeybind(txt, cb, kOpts)
				local key = (kOpts and kOpts.standard) or Enum.KeyCode.RightShift
				local api = {SetKeybind = function(_, k) key = k end}
				tabObj:AddLabel(txt .. " [" .. tostring(key.Name) .. "]")
				return api
			end

			function tabObj:AddDropdown(txt, cb)
				local api = {}
				tabObj:AddLabel(txt)
				function api:Add(item)
					tabObj:AddButton("  • " .. tostring(item), function()
						if type(cb) == "function" then pcall(cb, item) end
					end)
				end
				function api:Clear() end
				return api
			end

			function tabObj:AddColorPicker(cb)
				return {Set = function(_, col) if type(cb) == "function" then pcall(cb, col) end end}
			end

			function tabObj:AddHorizontalAlignment()
				local rowApi = {}
				function rowApi:AddButton(txt, cb)
					return tabObj:AddButton(txt, cb)
				end
				return rowApi
			end

			function tabObj:AddFolder(name)
				tabObj:AddLabel("── " .. tostring(name) .. " ──")
				return tabObj
			end

			return tabObj
		end

		return win, frame
	end

	return fallbackLib
end

local function loadLibrary()
	local source = httpGetRaw(RAW_URL)
	if not source then
		warn("[Icestal Hub] No se pudo descargar ProyectadosUiV2.luau desde raw.")
		return createFallbackLibrary()
	end

	local chunk, compileErr = loadstring(source)
	if not chunk then
		warn("[Icestal Hub] Error de compilación en ProyectadosUiV2.luau: " .. tostring(compileErr))
		return createFallbackLibrary()
	end

	local ok, lib = pcall(chunk)
	if not ok or type(lib) ~= "table" or type(lib.AddWindow) ~= "function" then
		warn("[Icestal Hub] El módulo remoto no devolvió una librería válida: " .. tostring(lib))
		return createFallbackLibrary()
	end

	return lib
end

local library = loadLibrary()

local function getToggleGui()
	local function searchIn(parent)
		if not parent or not parent.FindFirstChild then return nil end
		local t = parent:FindFirstChild("ToggleUI")
		if t and t:IsA("ScreenGui") then return t end
	end
	local t = searchIn(CoreGui)
	if not t and Players.LocalPlayer then
		t = searchIn(Players.LocalPlayer:FindFirstChild("PlayerGui"))
	end
	if not t and not isSolara and type(gethui) == "function" then
		local ok, gh = pcall(gethui)
		if ok then t = searchIn(gh) end
	end
	return t
end

local function setFloatingColor(color)
	local t = getToggleGui()
	local btn = t and t:FindFirstChild("OpenCloseBtn", true)
	if btn and btn:IsA("GuiObject") then
		pcall(function() btn.BackgroundColor3 = color end)
	end
end

local function setFloatingVisible(visible)
	local t = getToggleGui()
	local btn = t and t:FindFirstChild("OpenCloseBtn", true)
	if btn and btn:IsA("GuiObject") then
		pcall(function() btn.Visible = visible end)
	end
end

--========================================================--
--               ICESTAL HUB  (MODULOS)                   --
--========================================================--
local Window = library:AddWindow(HUB_NAME, ui_options)

local Home     = Window:AddTab("Home")
local Main     = Window:AddTab("Main")
local Murderer = Window:AddTab("Murderer")
local Sheriff  = Window:AddTab("Sheriff")
local Player   = Window:AddTab("Player")
local Fling    = Window:AddTab("Fling")
local Spectate = Window:AddTab("Spectate")
local Visual   = Window:AddTab("Visual")
local Autofarm = Window:AddTab("Autofarm")
local Setting  = Window:AddTab("Setting")

local function guarded(tabObject, name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[Icestal Hub] " .. name .. " error: " .. tostring(err))
		pcall(function() tabObject:AddLabel(name .. " error: " .. tostring(err)) end)
	end
end

--========================================================--
--                         HOME                           --
--========================================================--
guarded(Home, "Home", function()
	local StatsService       = game:GetService("Stats")
	local MarketplaceService = game:GetService("MarketplaceService")
	local TeleportService    = game:GetService("TeleportService")
	local HttpService        = game:GetService("HttpService")
	local LocalPlayer        = Players.LocalPlayer

	local function copy(text)
		local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
		if type(fn) == "function" then
			return pcall(fn, tostring(text))
		end
		return false
	end

	Home:AddLabel(HUB_NAME .. "  v" .. HUB_VERSION)
	Home:AddLabel("Welcome, " .. LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")")
	local statsLabel  = Home:AddLabel("FPS: --  |  Ping: --  |  Players: --")
	local statusLabel = Home:AddLabel("Status: ready")

	local statusToken = 0
	local function setStatus(text)
		statusToken = statusToken + 1
		local token = statusToken
		statusLabel.Text = "Status: " .. text
		runtime:Delay(3, function()
			if token == statusToken then
				statusLabel.Text = "Status: ready"
			end
		end)
	end

	local infoFolder = Home:AddFolder("Account & Server")
	infoFolder:AddLabel("Username: " .. LocalPlayer.Name)
	infoFolder:AddLabel("Display name: " .. LocalPlayer.DisplayName)
	infoFolder:AddLabel("User ID: " .. LocalPlayer.UserId)
	infoFolder:AddLabel("Account age: " .. LocalPlayer.AccountAge .. " days")
	local gameLabel = infoFolder:AddLabel("Game: loading...")
	infoFolder:AddLabel("Place ID: " .. game.PlaceId)
	infoFolder:AddLabel("Server ID: " .. (game.JobId ~= "" and game.JobId or "N/A (Studio)"))
	local uptimeLabel = infoFolder:AddLabel("Server uptime: --")

	runtime:Spawn(function()
		local ok, data = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		gameLabel.Text = "Game: " .. ((ok and data and data.Name) or "Unknown")
	end)

	runtime:Spawn(function()
		local frames, elapsed = 0, 0
		while runtime.Alive do
			local dt = RS.Heartbeat:Wait()
			frames = frames + 1
			elapsed = elapsed + dt
			if elapsed >= 0.5 then
				local fps = math.floor(frames / elapsed + 0.5)
				frames, elapsed = 0, 0

				local ping = "--"
				pcall(function()
					ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) .. " ms"
				end)

				statsLabel.Text = string.format(
					"FPS: %d  |  Ping: %s  |  Players: %d/%d",
					fps, ping, #Players:GetPlayers(), Players.MaxPlayers
				)

				local t = math.floor(workspace.DistributedGameTime)
				uptimeLabel.Text = string.format(
					"Server uptime: %02d:%02d:%02d",
					math.floor(t / 3600), math.floor(t / 60) % 60, t % 60
				)
			end
		end
	end)

	local serverFolder = Home:AddFolder("Server")

	_G.IcestalVisitedServers = _G.IcestalVisitedServers or {}
	_G.IcestalVisitedServers[game.JobId] = true
	local visited = _G.IcestalVisitedServers

	local function fetchServers(sortOrder)
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true",
			game.PlaceId, sortOrder
		)
		local body = httpGetRaw(url)
		if not body then return nil end
		local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
		if ok and type(data) == "table" and type(data.data) == "table" then
			return data.data
		end
	end

	local busy = false
	local function hop(sortOrder, pickRandom, label)
		if busy then return end
		busy = true
		setStatus("Searching servers...")
		local list = fetchServers(sortOrder)
		if not list then
			busy = false
			setStatus("Server list unavailable (HttpGet blocked?)")
			return
		end

		local candidates = {}
		for _, server in ipairs(list) do
			if server.id ~= game.JobId
				and not visited[server.id]
				and type(server.playing) == "number"
				and server.playing < (server.maxPlayers or Players.MaxPlayers) then
				table.insert(candidates, server)
			end
		end
		if #candidates == 0 then
			table.clear(visited)
			visited[game.JobId] = true
			busy = false
			setStatus("No new server found, try again")
			return
		end

		local pick = pickRandom and candidates[math.random(1, #candidates)] or candidates[1]
		visited[pick.id] = true
		setStatus(string.format("%s: joining (%d/%d players)", label, pick.playing, pick.maxPlayers or Players.MaxPlayers))
		local ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LocalPlayer)
		end)
		if not ok then setStatus("Teleport failed") end
		runtime:Delay(5, function() busy = false end)
	end

	serverFolder:AddButton("Rejoin Server", function()
		setStatus("Rejoining...")
		local ok = pcall(function()
			if #Players:GetPlayers() <= 1 then
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			else
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
			end
		end)
		if not ok then setStatus("Rejoin failed") end
	end)

	serverFolder:AddButton("Server Hop (Random)", function()
		hop("Desc", true, "Random hop")
	end)

	serverFolder:AddButton("Hop to Smallest Server", function()
		hop("Asc", false, "Smallest hop")
	end)

	serverFolder:AddButton("Hop to Fullest Server", function()
		hop("Desc", false, "Fullest hop")
	end)

	local joinId = ""
	serverFolder:AddTextBox("Server ID (JobId)", function(text)
		joinId = text:gsub("%s", "")
	end, {clear = false})

	serverFolder:AddButton("Join Server ID", function()
		if joinId == "" then
			setStatus("Enter a Server ID first")
			return
		end
		setStatus("Joining server...")
		local ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, joinId, LocalPlayer)
		end)
		if not ok then setStatus("Join failed") end
	end)

	serverFolder:AddButton("Copy Server ID", function()
		setStatus(copy(game.JobId) and "Server ID copied" or "Clipboard not supported")
	end)

	serverFolder:AddButton("Copy Join Script", function()
		local script_text = string.format(
			'game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game.Players.LocalPlayer)',
			game.PlaceId, game.JobId
		)
		setStatus(copy(script_text) and "Join script copied" or "Clipboard not supported")
	end)

	local utils = Home:AddFolder("Utilities")

	utils:AddButton("Copy User ID", function()
		setStatus(copy(LocalPlayer.UserId) and "User ID copied" or "Clipboard not supported")
	end)

	local afkConnection
	utils:AddSwitch("Anti-AFK", function(state)
		if state then
			afkConnection = library:EnableAntiAFK()
		elseif afkConnection then
			pcall(function() afkConnection:Disconnect() end)
			afkConnection = nil
		end
	end)

	local ui = Home:AddFolder("Interface")

	local toggleKeybind = ui:AddKeybind("Toggle UI", nil, {standard = ui_options.toggle_key})
	do
		local baseSetKeybind = toggleKeybind.SetKeybind
		toggleKeybind.SetKeybind = function(self, key)
			if typeof(key) ~= "EnumItem" or key == Enum.KeyCode.Unknown then
				baseSetKeybind(self, ui_options.toggle_key)
				return
			end
			baseSetKeybind(self, key)
			ui_options.toggle_key = key
		end
	end

	ui:AddLabel("Accent color")
	local accentPicker = ui:AddColorPicker(function(color)
		ui_options.main_color = color
		setFloatingColor(color)
	end)
	accentPicker:Set(ui_options.main_color)

	ui:AddButton("Destroy UI", function()
		library:Destroy()
	end)

	Home:AddLabel("Open/close the menu with the floating button or your toggle key.")
end)

--========================================================--
--                     VISUAL  +  ESP                     --
--========================================================--
guarded(Visual, "ESP", function()
	local LocalPlayer = Players.LocalPlayer

	local ROLE_COLORS = {
		Murderer = Color3.fromRGB(255, 60, 60),
		Sheriff  = Color3.fromRGB(70, 140, 255),
		Innocent = Color3.fromRGB(80, 255, 120),
		Dead     = Color3.fromRGB(150, 150, 150),
	}
	local GUN_COLOR = Color3.fromRGB(255, 215, 60)

	local state = {
		enabled     = false,
		style       = "Chams",
		names       = true,
		distance    = true,
		tracers     = false,
		gun         = true,
		Murderer    = true,
		Sheriff     = true,
		Innocent    = true,
		Dead        = true,
		fill        = 0.5,
		maxDistance = 0,
	}

	local hasDrawing = false
	pcall(function() hasDrawing = Drawing ~= nil and type(Drawing.new) == "function" end)

	local espRoot = Instance.new("Folder")
	espRoot.Name = "IcestalESP"
	if not isSolara and type(gethui) == "function" then
		pcall(function() espRoot.Parent = gethui() end)
	end
	if not espRoot.Parent and CoreGui then pcall(function() espRoot.Parent = CoreGui end) end
	if not espRoot.Parent then espRoot.Parent = LocalPlayer:WaitForChild("PlayerGui") end

	local objects = {}
	local gunEntry, gunTarget

	local function destroyEntry(entry)
		if not entry then return end
		if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
		if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
		if entry.box then pcall(function() entry.box:Destroy() end) end
		if entry.line then pcall(function() entry.line:Remove() end) end
	end

	local function createEntry(withLine)
		local entry = {}

		local hl = Instance.new("Highlight")
		hl.Name = "ESP_Highlight"
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.OutlineTransparency = 0
		hl.Parent = espRoot
		entry.highlight = hl

		if withLine then
			local sb = Instance.new("SelectionBox")
			sb.Name = "ESP_Box"
			sb.LineThickness = 0.04
			sb.SurfaceTransparency = 1
			sb.Visible = false
			sb.Parent = espRoot
			entry.box = sb
		end

		local bb = Instance.new("BillboardGui")
		bb.Name = "ESP_Name"
		bb.AlwaysOnTop = true
		bb.Size = UDim2.new(0, 200, 0, 36)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.ResetOnSpawn = false
		bb.Parent = espRoot
		entry.billboard = bb

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextStrokeTransparency = 0
		lbl.Text = ""
		lbl.Parent = bb
		entry.label = lbl

		if withLine and hasDrawing then
			local ok, line = pcall(function()
				local l = Drawing.new("Line")
				l.Thickness = 1.5
				l.Transparency = 1
				l.Visible = false
				return l
			end)
			if ok then entry.line = line end
		end

		return entry
	end

	local function clearGun()
		if gunEntry then destroyEntry(gunEntry) end
		gunEntry, gunTarget = nil, nil
	end

	local function clearAll()
		for plr, entry in pairs(objects) do
			destroyEntry(entry)
			objects[plr] = nil
		end
		clearGun()
	end

	runtime:AddCleanup(function()
		clearAll()
		pcall(function() espRoot:Destroy() end)
	end)

	runtime:Connect(Players.PlayerRemoving, function(plr)
		destroyEntry(objects[plr])
		objects[plr] = nil
	end)

	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local roleData = {}

	local function ingestRoleData(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = {Role = info.Role}
				found = true
			end
		end
		if found then roleData = map end
	end

	local function fetchRoleData()
		local fn = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
		if fn and fn:IsA("RemoteFunction") then
			local ok, data = pcall(function() return fn:InvokeServer() end)
			if ok then ingestRoleData(data) end
		end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestRoleData)
		end
	end

	runtime:Spawn(function()
		while runtime.Alive do
			if state.enabled then fetchRoleData() end
			nativeTask.wait(2)
		end
	end)

	local function getRole(plr)
		local info = roleData[plr.Name]
		if info then
			if info.Role == "Murderer" then return "Murderer" end
			if info.Role == "Sheriff" or info.Role == "Hero" then return "Sheriff" end
		end
		local char = plr.Character
		local backpack = plr:FindFirstChildOfClass("Backpack")
		local function has(name)
			return (char and char:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
		end
		if has("Knife") then return "Murderer" end
		if has("Gun") then return "Sheriff" end
		return "Innocent"
	end

	local function refreshGunTarget()
		if not (state.enabled and state.gun) then
			clearGun()
			return
		end
		local drop = workspace:FindFirstChild("GunDrop", true)
		if drop and not drop:IsA("BasePart") then
			drop = drop:FindFirstChildWhichIsA("BasePart", true)
		end
		if drop ~= gunTarget then
			clearGun()
			if drop then
				gunTarget = drop
				gunEntry = createEntry(false)
				gunEntry.highlight.Adornee = drop
				gunEntry.highlight.FillColor = GUN_COLOR
				gunEntry.highlight.OutlineColor = GUN_COLOR
				gunEntry.highlight.FillTransparency = 0.3
				gunEntry.billboard.Adornee = drop
				gunEntry.billboard.StudsOffset = Vector3.new(0, 2, 0)
				gunEntry.label.TextColor3 = GUN_COLOR
			end
		end
	end

	local function update()
		local cam = workspace.CurrentCamera
		if not cam then return end

		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local viewport = cam.ViewportSize
		local tracerFrom = Vector2.new(viewport.X / 2, viewport.Y)

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local char = plr.Character
				local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("Head"))
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local entry = objects[plr]

				local visible = false
				local role, dist
				if root and hum then
					role = (hum.Health <= 0) and "Dead" or getRole(plr)
					dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0
					visible = state[role] and (state.maxDistance <= 0 or dist <= state.maxDistance)
				end

				if visible then
					if not entry then
						entry = createEntry(true)
						objects[plr] = entry
					end
					local color = ROLE_COLORS[role]

					local style  = state.style
					local useHl  = (style ~= "Box")
					local useBox = (style == "Box" or style == "Chams + Box")

					local hl = entry.highlight
					hl.Adornee = useHl and char or nil
					hl.Enabled = useHl
					hl.FillColor = color
					hl.OutlineColor = color
					hl.FillTransparency = (style == "Outline") and 1 or state.fill

					if entry.box then
						entry.box.Adornee = useBox and char or nil
						entry.box.Visible = useBox
						entry.box.Color3 = color
					end

					entry.billboard.Adornee = char:FindFirstChild("Head") or root
					entry.billboard.Enabled = state.names
					entry.label.TextColor3 = color
					entry.label.Text = plr.DisplayName .. "\n[" .. role .. "]"
						.. (state.distance and (" " .. math.floor(dist) .. "m") or "")

					if entry.line then
						local pos, onScreen = cam:WorldToViewportPoint(root.Position)
						if state.tracers and onScreen then
							entry.line.From = tracerFrom
							entry.line.To = Vector2.new(pos.X, pos.Y)
							entry.line.Color = color
							entry.line.Visible = true
						else
							entry.line.Visible = false
						end
					end
				elseif entry then
					destroyEntry(entry)
					objects[plr] = nil
				end
			end
		end

		if gunEntry and gunTarget and gunTarget.Parent then
			local d = myRoot and (gunTarget.Position - myRoot.Position).Magnitude
			gunEntry.label.Text = "Gun Drop" .. ((state.distance and d) and (" [" .. math.floor(d) .. "m]") or "")
		elseif gunEntry then
			clearGun()
		end
	end

	runtime:Spawn(function()
		local gunTimer = 0
		while runtime.Alive do
			RS.RenderStepped:Wait()
			if state.enabled then
				local now = os.clock()
				if now - gunTimer >= 0.5 then
					gunTimer = now
					pcall(refreshGunTarget)
				end
				pcall(update)
			end
		end
	end)

	local esp = Visual:AddFolder("ESP")

	esp:AddSwitch("Enable ESP", function(on)
		state.enabled = on
		if not on then clearAll() end
	end)

	local function addToggle(text, key, default)
		local data = esp:AddSwitch(text, function(on) state[key] = on end)
		if default then data:Set(true) end
		return data
	end

	esp:AddLabel("Style (default: Chams)")
	local styleDropdown = esp:AddDropdown("Select style", function(choice)
		state.style = choice
	end)
	for _, styleName in ipairs({"Chams", "Outline", "Box", "Chams + Box"}) do
		styleDropdown:Add(styleName)
	end

	esp:AddLabel("Display")
	addToggle("Names + role", "names", true)
	addToggle("Distance", "distance", true)
	if hasDrawing then
		addToggle("Tracers", "tracers", false)
	else
		esp:AddLabel("Tracers unavailable (no Drawing API)")
	end
	addToggle("Gun drop", "gun", true)

	esp:AddLabel("Roles")
	addToggle("Murderer", "Murderer", true)
	addToggle("Sheriff", "Sheriff", true)
	addToggle("Innocents", "Innocent", true)
	addToggle("Dead", "Dead", true)

	esp:AddLabel("Settings")
	local fillSlider = esp:AddSlider("Fill transparency", function(v) state.fill = v / 100 end, {min = 0, max = 100})
	fillSlider:Set(50)
	esp:AddSlider("Max dist x10 (0 = off)", function(v) state.maxDistance = v * 10 end, {min = 0, max = 100})

	esp:AddLabel("Red = Murderer | Blue = Sheriff | Green = Innocent | Gray = Dead | Yellow = Gun")
end)

--========================================================--
--         SHERIFF  +  AUTO PICK UP GUN + AUTO SHOOT      --
--========================================================--
guarded(Sheriff, "Sheriff", function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer       = Players.LocalPlayer

	local hasTouch = type(firetouchinterest) == "function"
	local cfg = {
		enabled = false,
		method  = hasTouch and "Touch" or "Teleport",
	}
	local cachedDrop
	local lastAttempt, lastSearch, attempts = 0, 0, 0

	local statusLabel = Sheriff:AddLabel("Gun: waiting...")
	local function setStatus(text)
		if statusLabel.Text ~= text then statusLabel.Text = text end
	end

	local function findGunDrop()
		if cachedDrop and cachedDrop.Parent then return cachedDrop end
		cachedDrop = nil
		local drop = workspace:FindFirstChild("GunDrop") or workspace:FindFirstChild("GunDrop", true)
		if drop and not drop:IsA("BasePart") then
			drop = drop:FindFirstChildWhichIsA("BasePart", true)
		end
		if drop then attempts = 0 end
		cachedDrop = drop
		return drop
	end

	runtime:Connect(workspace.DescendantAdded, function(inst)
		if inst.Name == "GunDrop" then
			cachedDrop = nil
			lastSearch = 0
		end
	end)

	local function holds(name)
		local char = LocalPlayer.Character
		local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
		return (char and char:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
	end

	local function grab(drop)
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (root and hum and hum.Health > 0 and drop and drop.Parent) then
			return false
		end

		if cfg.method == "Touch" and hasTouch then
			local head = char:FindFirstChild("Head")
			pcall(firetouchinterest, root, drop, 0)
			pcall(firetouchinterest, root, drop, 1)
			if head then
				pcall(firetouchinterest, head, drop, 0)
				pcall(firetouchinterest, head, drop, 1)
			end
		else
			local original = root.CFrame
			root.CFrame = drop.CFrame
			nativeTask.wait(0.12)
			if root.Parent then
				root.CFrame = original
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		return true
	end

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if cfg.enabled then
				local now = os.clock()
				local drop = (cachedDrop and cachedDrop.Parent) and cachedDrop or nil
				if not drop and now - lastSearch >= 0.1 then
					lastSearch = now
					drop = findGunDrop()
				end

				if drop then
					if holds("Gun") then
						setStatus("Gun: picked up!")
					elseif holds("Knife") then
						setStatus("Gun: murderers can't pick it up")
					else
						local cooldown = (cfg.method == "Touch" and hasTouch and attempts < 40) and 0 or 0.3
						if now - lastAttempt >= cooldown then
							lastAttempt = now
							attempts = attempts + 1
							setStatus("Gun: picking up...")
							if not grab(drop) then
								setStatus("Gun: can't pick up now (dead?)")
							end
						end
					end
				else
					setStatus(holds("Gun") and "Gun: picked up!" or "Gun: waiting...")
				end
			end
		end
	end)

	Sheriff:AddSwitch("Auto Pick Up Gun", function(on)
		cfg.enabled = on
		attempts = 0
		setStatus(on and "Gun: waiting..." or "Gun: auto pick up off")
	end)

	Sheriff:AddButton("Pick Up Gun Now", function()
		runtime:Spawn(function()
			cachedDrop = nil
			local drop = findGunDrop()
			if not drop then
				setStatus("Gun: no gun on the ground")
			elseif holds("Gun") then
				setStatus("Gun: you already have it")
			elseif holds("Knife") then
				setStatus("Gun: murderers can't pick it up")
			elseif grab(drop) then
				setStatus("Gun: picking up...")
			else
				setStatus("Gun: can't pick up now (dead?)")
			end
		end)
	end)

	Sheriff:AddLabel("Pick up method")
	local methodDropdown = Sheriff:AddDropdown("Select method", function(choice)
		cfg.method = choice
	end)
	methodDropdown:Add("Touch")
	methodDropdown:Add("Teleport")
	Sheriff:AddLabel(hasTouch
		and "Touch = instant (default). Teleport = quick trip to the gun and back."
		or "Your executor has no firetouchinterest: using Teleport.")

	local shootCfg = {
		enabled    = false,
		prediction = 0.12,
		wallCheck  = true,
		wallBang   = false,
		autoEquip  = true,
		cooldown   = 0.35,
		range      = 250,
		aimPart    = "HumanoidRootPart",
	}

	local shootRoles = {}
	local function ingestShootRoles(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = info.Role
				found = true
			end
		end
		if found then shootRoles = map end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestShootRoles)
		end
	end

	local function getMurderer()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local isMurd = (shootRoles[plr.Name] == "Murderer")
				if not isMurd then
					local c = plr.Character
					local bp = plr:FindFirstChildOfClass("Backpack")
					isMurd = (c and c:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife"))
				end
				if isMurd then
					local char = plr.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					local part = char and (char:FindFirstChild(shootCfg.aimPart) or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
					if hum and hum.Health > 0 and part then
						return plr, part, char
					end
				end
			end
		end
	end

	local function hasLineOfSight(origin, targetPart, targetChar)
		if shootCfg.wallBang or not shootCfg.wallCheck then return true end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {LocalPlayer.Character, targetChar}
		local result = workspace:Raycast(origin, targetPart.Position - origin, params)
		return result == nil
	end

	local function getPredictedPos(part)
		local vel = part.AssemblyLinearVelocity
		return part.Position + (vel * shootCfg.prediction)
	end

	local function wallbangOrigin(myChar, myRoot, aimPos, targetChar)
		local head = myChar and myChar:FindFirstChild("Head")
		local current = (head and head.Position) or myRoot.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {myChar, targetChar}
		params.IgnoreWater = true
		for _ = 1, 12 do
			local direction = aimPos - current
			if direction.Magnitude < 0.5 then return current end
			local hit = workspace:Raycast(current, direction, params)
			if not hit then return current end
			current = hit.Position + direction.Unit * 0.08
		end
		return current
	end

	local function hasGunAvailable()
		local char = LocalPlayer.Character
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		return (char and char:FindFirstChild("Gun")) or (bp and bp:FindFirstChild("Gun"))
	end

	local function equipGunIfNeeded()
		local char = LocalPlayer.Character
		if not char then return nil, false end
		local gun = char:FindFirstChild("Gun")
		if gun then return gun, false end

		if shootCfg.autoEquip then
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			local bpGun = bp and bp:FindFirstChild("Gun")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if bpGun and hum then
				hum:EquipTool(bpGun)
				return bpGun, true
			end
		end
		return nil, false
	end

	local function fireGun(gun, targetPos, originPos)
		local myChar = LocalPlayer.Character
		local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar:FindFirstChild("Head"))
		if not myRoot then return false end

		local shootRemote = gun:FindFirstChild("Shoot")
		if not shootRemote then
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			local bpGun = bp and bp:FindFirstChild("Gun")
			shootRemote = bpGun and bpGun:FindFirstChild("Shoot")
		end

		if shootRemote and shootRemote:IsA("RemoteEvent") then
			local from = originPos or myRoot.Position
			local originCF = ((targetPos - from).Magnitude > 0.01)
				and CFrame.lookAt(from, targetPos)
				or myRoot.CFrame
			local targetCF = CFrame.new(targetPos)
			local ok = pcall(function()
				shootRemote:FireServer(originCF, targetCF)
			end)
			return ok
		end
		return false
	end

	local shootStatus = Sheriff:AddLabel("Auto Shoot: off")
	local lastShot = 0

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if shootCfg.enabled then
				local now = os.clock()
				if now - lastShot >= shootCfg.cooldown then
					local myChar = LocalPlayer.Character
					local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
					local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

					if myRoot and myHum and myHum.Health > 0 then
						if hasGunAvailable() then
							local murd, targetPart, murdChar = getMurderer()
							if murd and targetPart then
								local dist = (targetPart.Position - myRoot.Position).Magnitude
								if dist <= shootCfg.range then
									if hasLineOfSight(myRoot.Position, targetPart, murdChar) then
										local gun, justEquipped = equipGunIfNeeded()
										if gun then
											if justEquipped then
												nativeTask.wait(0.08)
											end
											if targetPart.Parent and myRoot.Parent and hasLineOfSight(myRoot.Position, targetPart, murdChar) then
												local aimPos = getPredictedPos(targetPart)
												local fromPos
												if shootCfg.wallBang then
													fromPos = wallbangOrigin(myChar, myRoot, aimPos, murdChar)
												end
												lastShot = os.clock()
												if fireGun(gun, aimPos, fromPos) then
													shootStatus.Text = "Auto Shoot: firing at " .. murd.DisplayName
												else
													shootStatus.Text = "Auto Shoot: Shoot remote not found"
												end
											end
										end
									else
										shootStatus.Text = "Auto Shoot: waiting for murderer (wall)"
									end
								else
									shootStatus.Text = "Auto Shoot: target out of range (" .. math.floor(dist) .. "m)"
								end
							else
								shootStatus.Text = "Auto Shoot: searching murderer..."
							end
						else
							shootStatus.Text = "Auto Shoot: waiting for Gun..."
						end
					end
				end
			end
		end
	end)

	local shootFolder = Sheriff:AddFolder("Auto Shoot")

	shootFolder:AddSwitch("Enable Auto Shoot", function(on)
		shootCfg.enabled = on
		shootStatus.Text = on and "Auto Shoot: active" or "Auto Shoot: off"
	end)

	local wallSwitch = shootFolder:AddSwitch("Wall check (Line of Sight)", function(on)
		shootCfg.wallCheck = on
	end)
	wallSwitch:Set(true)

	local wallBangSwitch = shootFolder:AddSwitch("Wall bang (shoot through walls)", function(on)
		shootCfg.wallBang = on
	end)
	wallBangSwitch:Set(false)

	local equipSwitch = shootFolder:AddSwitch("Auto equip Gun", function(on)
		shootCfg.autoEquip = on
	end)
	equipSwitch:Set(true)

	local predSlider = shootFolder:AddSlider("Prediction (x0.01s)", function(v)
		shootCfg.prediction = v * 0.01
	end, {min = 0, max = 50})
	predSlider:Set(24)

	local rangeSlider = shootFolder:AddSlider("Max range (studs)", function(v)
		shootCfg.range = v
	end, {min = 30, max = 500})
	rangeSlider:Set(47)
end)

--========================================================--
--            MURDERER  >  AUTO THROW KNIFE               --
--========================================================--
guarded(Murderer, "Murderer", function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer       = Players.LocalPlayer

	local hasNilAPI = type(getnilinstances) == "function"
	local cfg = {
		enabled    = false,
		targetMode = "Nearest",
		prediction = 0.15,
		wallCheck  = true,
		autoEquip  = true,
		cooldown   = 0.5,
		range      = 200,
		aimPart    = "HumanoidRootPart",
	}

	local statusLabel = Murderer:AddLabel("Knife: off")
	local function setStatus(text)
		if statusLabel.Text ~= text then statusLabel.Text = text end
	end

	local roleData = {}
	local function ingestRoles(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = {Role = info.Role}
				found = true
			end
		end
		if found then roleData = map end
	end

	local function fetchRoles()
		local fn = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
		if fn and fn:IsA("RemoteFunction") then
			local ok, data = pcall(function() return fn:InvokeServer() end)
			if ok then ingestRoles(data) end
		end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestRoles)
		end
	end

	runtime:Spawn(function()
		while runtime.Alive do
			if cfg.enabled and cfg.targetMode == "Sheriff first" then
				fetchRoles()
			end
			nativeTask.wait(2)
		end
	end)

	local cachedRemote, lastKnife, lastRemoteScan = nil, nil, 0

	runtime:Connect(LocalPlayer.CharacterAdded, function()
		cachedRemote = nil
		lastKnife = nil
		lastRemoteScan = 0
	end)

	local function findKnife()
		local char = LocalPlayer.Character
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		return (char and char:FindFirstChild("Knife")) or (bp and bp:FindFirstChild("Knife"))
	end

	local function findKnifeThrown(knife)
		if knife ~= lastKnife then
			cachedRemote = nil
			lastKnife = knife
			lastRemoteScan = 0
		end

		if cachedRemote and typeof(cachedRemote) == "Instance" and cachedRemote:IsA("RemoteEvent") then
			return cachedRemote
		end

		local now = os.clock()
		if now - lastRemoteScan < 0.5 then
			return nil
		end
		lastRemoteScan = now

		local found = knife and knife:FindFirstChild("KnifeThrown", true)
		if found and found:IsA("RemoteEvent") then
			cachedRemote = found
			return found
		end

		found = ReplicatedStorage:FindFirstChild("KnifeThrown", true)
		if found and found:IsA("RemoteEvent") then
			cachedRemote = found
			return found
		end

		if hasNilAPI then
			local ok, list = pcall(getnilinstances)
			if ok and type(list) == "table" then
				for _, obj in ipairs(list) do
					if typeof(obj) == "Instance" and obj.Name == "KnifeThrown" and obj:IsA("RemoteEvent") then
						cachedRemote = obj
						return obj
					end
				end
			end
		end

		return nil
	end

	local function isSheriff(plr)
		local r = roleData[plr.Name]
		if r and (r.Role == "Sheriff" or r.Role == "Hero") then return true end
		local c = plr.Character
		local bp = plr:FindFirstChildOfClass("Backpack")
		return (c and c:FindFirstChild("Gun")) or (bp and bp:FindFirstChild("Gun"))
	end

	local function getOriginPos(myChar, myRoot, knife)
		if knife and myChar and knife.Parent == myChar then
			local handle = knife:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				return handle.Position
			end
		end
		local head = myChar and myChar:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			return head.Position
		end
		return myRoot.Position
	end

	local function hasLineOfSight(originPos, targetPart, targetChar)
		if not cfg.wallCheck then return true end
		local myChar = LocalPlayer.Character
		if not myChar then return false end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {myChar, targetChar}
		local direction = targetPart.Position - originPos
		if direction.Magnitude < 0.01 then return true end
		return workspace:Raycast(originPos, direction, params) == nil
	end

	local function getPredictedPos(part)
		return part.Position + (part.AssemblyLinearVelocity * cfg.prediction)
	end

	local cycleIndex = 0
	local function pickTarget(originPos, advanceCycle)
		local visible = {}
		local anyAlive, anyInRange, blockedByWall = false, false, false

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local part = char and (char:FindFirstChild(cfg.aimPart) or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
				if hum and hum.Health > 0 and part then
					anyAlive = true
					local dist = (part.Position - originPos).Magnitude
					if dist <= cfg.range then
						anyInRange = true
						if hasLineOfSight(originPos, part, char) then
							table.insert(visible, {
								plr = plr,
								part = part,
								char = char,
								dist = dist,
								sheriff = isSheriff(plr),
							})
						else
							blockedByWall = true
						end
					end
				end
			end
		end

		if #visible == 0 then
			if blockedByWall then return nil, "wall" end
			if anyAlive and not anyInRange then return nil, "range" end
			return nil, "none"
		end

		if cfg.targetMode == "Sheriff first" then
			local bestSheriff, bestAny
			for _, entry in ipairs(visible) do
				if entry.sheriff and (not bestSheriff or entry.dist < bestSheriff.dist) then
					bestSheriff = entry
				end
				if not bestAny or entry.dist < bestAny.dist then
					bestAny = entry
				end
			end
			return bestSheriff or bestAny, nil
		elseif cfg.targetMode == "All (Cycle)" then
			table.sort(visible, function(a, b) return a.plr.UserId < b.plr.UserId end)
			local idx = (cycleIndex % #visible) + 1
			if advanceCycle then cycleIndex = idx end
			return visible[idx], nil
		else
			local best = visible[1]
			for i = 2, #visible do
				if visible[i].dist < best.dist then
					best = visible[i]
				end
			end
			return best, nil
		end
	end

	local function equipKnifeIfNeeded()
		local char = LocalPlayer.Character
		if not char then return nil, false end
		local equipped = char:FindFirstChild("Knife")
		if equipped then return equipped, false end

		if cfg.autoEquip then
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			local bpKnife = bp and bp:FindFirstChild("Knife")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if bpKnife and hum then
				hum:EquipTool(bpKnife)
				return bpKnife, true
			end
		end
		return nil, false
	end

	local function fireKnife(knife, originPos, aimPos)
		local remote = findKnifeThrown(knife)
		if not remote then
			return false, "Knife: KnifeThrown remote not found"
		end

		local originCF = ((aimPos - originPos).Magnitude > 0.01)
			and CFrame.lookAt(originPos, aimPos)
			or CFrame.new(originPos)
		local targetCF = CFrame.new(aimPos)

		local ok = pcall(function()
			remote:FireServer(originCF, targetCF)
		end)
		if not ok then
			cachedRemote = nil
			return false, "Knife: FireServer failed"
		end
		return true
	end

	local function attemptThrow(advanceCycle)
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not (myRoot and myHum and myHum.Health > 0) then
			return false, "Knife: waiting for character"
		end

		local availableKnife = findKnife()
		if not availableKnife then
			return false, "Knife: waiting for Knife..."
		end

		local scanOrigin = getOriginPos(myChar, myRoot, nil)
		local target, reason = pickTarget(scanOrigin, false)
		if not target then
			if reason == "wall" then return false, "Knife: waiting for target (wall)" end
			if reason == "range" then return false, "Knife: targets out of range" end
			return false, "Knife: searching target..."
		end

		local knife, justEquipped = equipKnifeIfNeeded()
		if not knife then
			return false, "Knife: equip your Knife"
		end

		if justEquipped then
			nativeTask.wait(0.08)
		end

		if not (myChar.Parent and myRoot.Parent and target.part.Parent) then
			return false, "Knife: target lost"
		end

		local originPos = getOriginPos(myChar, myRoot, knife)
		if not hasLineOfSight(originPos, target.part, target.char) then
			return false, "Knife: waiting for target (wall)"
		end

		local aimPos = getPredictedPos(target.part)
		local ok, errMsg = fireKnife(knife, originPos, aimPos)
		if not ok then
			return false, errMsg
		end

		if advanceCycle and cfg.targetMode == "All (Cycle)" then
			cycleIndex = cycleIndex + 1
		end
		return true, "Knife: throwing at " .. target.plr.DisplayName
	end

	local lastThrow = 0
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if cfg.enabled then
				local now = os.clock()
				if now - lastThrow >= cfg.cooldown then
					local fired, msg = attemptThrow(true)
					setStatus(msg)
					if fired then
						lastThrow = os.clock()
					end
				end
			end
		end
	end)

	local throwFolder = Murderer:AddFolder("Auto Throw Knife")

	throwFolder:AddSwitch("Enable Auto Throw Knife", function(on)
		cfg.enabled = on
		if on then
			lastRemoteScan = 0
			setStatus("Knife: active")
		else
			setStatus("Knife: off")
		end
	end)

	throwFolder:AddButton("Throw Knife Now", function()
		runtime:Spawn(function()
			lastRemoteScan = 0
			local _, msg = attemptThrow(true)
			setStatus(msg)
		end)
	end)

	throwFolder:AddLabel("Target mode (default: Nearest)")
	local modeDropdown = throwFolder:AddDropdown("Select target mode", function(choice)
		cfg.targetMode = choice
		cycleIndex = 0
	end)
	modeDropdown:Add("Nearest")
	modeDropdown:Add("Sheriff first")
	modeDropdown:Add("All (Cycle)")

	local wallSwitch = throwFolder:AddSwitch("Wall check (Line of Sight)", function(on)
		cfg.wallCheck = on
	end)
	wallSwitch:Set(true)

	local equipSwitch = throwFolder:AddSwitch("Auto equip Knife", function(on)
		cfg.autoEquip = on
	end)
	equipSwitch:Set(true)

	local predSlider = throwFolder:AddSlider("Prediction (x0.01s)", function(v)
		cfg.prediction = v * 0.01
	end, {min = 0, max = 50})
	predSlider:Set(30)

	local rangeSlider = throwFolder:AddSlider("Max range (studs)", function(v)
		cfg.range = v
	end, {min = 20, max = 420})
	rangeSlider:Set(45)

	local cdSlider = throwFolder:AddSlider("Cooldown (x0.05s)", function(v)
		cfg.cooldown = math.max(v * 0.05, 0.1)
	end, {min = 0, max = 40})
	cdSlider:Set(25)

	Murderer:AddLabel(hasNilAPI
		and "Searches KnifeThrown in Knife, ReplicatedStorage and nil instances."
		or "Your executor has no getnilinstances(): only finds KnifeThrown if parented.")
end)

--========================================================--
--                AUTOFARM  +  COINS         --
--========================================================--
guarded(Autofarm, "Autofarm", function()
	local TweenService      = game:GetService("TweenService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer       = Players.LocalPlayer

	local hasTouch = type(firetouchinterest) == "function"
	local cfg = {
		enabled         = false,
		method          = "Tween",
		planeMode       = "Under",
		speed           = 20,
		tpSpeed         = 25,
		position        = "On",
		delay           = 0.05,
		teleportDelay   = 0.35,
		stopWhenFull    = true,
		nearestFirst    = true,
		bagSize         = 40,
		voidWhenFull    = false,
		voidBeforeRound = false,
		underExtra      = 1.5,
		underMapDepth   = 15,
		overMapHeight   = 15,
	}

	local container, lastSearch = nil, 0
	local bounds
	local enteredAt
	local MAP_MARGIN = 80
	local START_DELAY = 0
	local POSITION_OFFSETS = {On = 0, In = 0}
	local visited = setmetatable({}, {__mode = "k"})
	local retries = setmetatable({}, {__mode = "k"})
	local visitedPos = {}
	local pending = {}
	local roundCollected = 0
	local collected = 0
	local farming = false
	local currentTween
	local platformStandOwned = false
	local hoverBV
	local planeReturn
	local lastMinY
	local lastMaxY
	local safePlatform
	local bagCurrent, bagMax = nil, nil
	local lastMaterialCount, lastMaterialName = nil, nil

	local statusLabel = Autofarm:AddLabel("Coins: off")
	local countLabel  = Autofarm:AddLabel("Collected this session: 0")
	local function setStatus(text)
		text = "Coins: " .. text
		if statusLabel.Text ~= text then statusLabel.Text = text end
	end

	local function usesPlane()
		return cfg.method == "Tween" or cfg.method == "Teleport"
	end

	local function getRoot()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			return root, char, hum
		end
	end

	local function setPlatformStand(hum, state)
		if state then
			if hum and not hum.PlatformStand then
				hum.PlatformStand = true
				platformStandOwned = true
			end
		elseif platformStandOwned then
			platformStandOwned = false
			local _, _, curHum = getRoot()
			if curHum then
				curHum.PlatformStand = false
			elseif hum and hum.Parent then
				hum.PlatformStand = false
			end
		end
	end

	local function setHover(root, state)
		if state then
			if not root or not root.Parent then return end
			if hoverBV and hoverBV.Parent == root then
				hoverBV.Velocity = Vector3.zero
				return
			end
			if hoverBV then pcall(function() hoverBV:Destroy() end) end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "IcestalHover"
			bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
			bv.P = 1e4
			bv.Velocity = Vector3.zero
			bv.Parent = root
			hoverBV = bv
		elseif hoverBV then
			pcall(function() hoverBV:Destroy() end)
			hoverBV = nil
		end
	end

	local function uprightLookVector(root)
		local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.01 then
			return flat.Unit
		end
		return Vector3.new(0, 0, -1)
	end

	local function findContainer()
		if container and container.Parent then return container end
		container = nil
		bounds = nil
		local now = os.clock()
		if now - lastSearch < 1.5 then return nil end
		lastSearch = now
		local found = workspace:FindFirstChild("CoinContainer", true)
		if not found then
			local part = workspace:FindFirstChild("Coin_Server", true)
			found = part and part.Parent
		end
		container = found
		return container
	end

	local function growBounds(pos)
		if not bounds then
			bounds = {min = pos, max = pos}
		else
			bounds.min = Vector3.new(math.min(bounds.min.X, pos.X), math.min(bounds.min.Y, pos.Y), math.min(bounds.min.Z, pos.Z))
			bounds.max = Vector3.new(math.max(bounds.max.X, pos.X), math.max(bounds.max.Y, pos.Y), math.max(bounds.max.Z, pos.Z))
		end
	end

	local function getUnderMapY(fallbackY)
		local baseY = (bounds and bounds.min.Y) or lastMinY or fallbackY or 0
		local y = baseY - cfg.underMapDepth
		return math.max(y, workspace.FallenPartsDestroyHeight + 60)
	end

	local function getOverMapY(fallbackY)
		local baseY = (bounds and bounds.max.Y) or lastMaxY or fallbackY or 0
		return baseY + cfg.overMapHeight
	end

	local function getPlaneY(fallbackY)
		if cfg.planeMode == "Up" then
			return getOverMapY(fallbackY)
		end
		return getUnderMapY(fallbackY)
	end

	local function ensureSafePlatform(x, z, refY)
		local underY = getUnderMapY(refY)
		if not safePlatform or not safePlatform.Parent then
			safePlatform = Instance.new("Part")
			safePlatform.Name = "IcestalSafePlatform"
			safePlatform.Anchored = true
			safePlatform.CanCollide = true
			safePlatform.CanTouch = false
			safePlatform.CanQuery = false
			safePlatform.Transparency = 0.65
			safePlatform.Color = Color3.fromRGB(110, 50, 160)
			safePlatform.Size = Vector3.new(24, 2, 24)
			safePlatform.Parent = workspace
		end
		safePlatform.CFrame = CFrame.new(x, underY - 3, z)
		return safePlatform
	end

	local function goSafePlatform(root, useCurrentPos)
		if not root or not root.Parent then return end
		local x = useCurrentPos and root.Position.X
			or (bounds and ((bounds.min.X + bounds.max.X) * 0.5) or root.Position.X)
		local z = useCurrentPos and root.Position.Z
			or (bounds and ((bounds.min.Z + bounds.max.Z) * 0.5) or root.Position.Z)
		local refY = (bounds and bounds.min.Y) or lastMinY or root.Position.Y
		local plat = ensureSafePlatform(x, z, refY)
		root.CFrame = CFrame.new(plat.Position.X, plat.Position.Y + 4, plat.Position.Z)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end

	local function isOnFarmPlane(root)
		if not bounds then return false end
		if cfg.planeMode == "Up" then
			return root.Position.Y > (bounds.max.Y + 3)
		end
		return root.Position.Y < (bounds.min.Y - 3)
	end

	local function inMap(root)
		if not bounds then return false end
		local p = root.Position
		local minY = math.min(bounds.min.Y, getUnderMapY(bounds.min.Y))
		local maxY = math.max(bounds.max.Y, getOverMapY(bounds.max.Y))
		return p.X >= bounds.min.X - MAP_MARGIN and p.X <= bounds.max.X + MAP_MARGIN
			and p.Y >= minY - MAP_MARGIN and p.Y <= maxY + MAP_MARGIN
			and p.Z >= bounds.min.Z - MAP_MARGIN and p.Z <= bounds.max.Z + MAP_MARGIN
	end

	local kindFull = {}
	local coinsStartedAt = 0
	local coinHasInterest = false
	local function coinUsable(coin)
		if not coin or not coin.Parent or not coin.CanTouch then return false end
		if coin:GetAttribute("Collected") then return false end
		local id = coin:GetAttribute("CoinID")
		if id ~= nil and kindFull[id] then return false end
		if coin:FindFirstChild("TouchInterest") then
			coinHasInterest = true
		elseif coinHasInterest then
			return false
		end
		return true
	end

	local tpState = {lastAt = nil, lastPos = nil, touchCoin = nil, touchAt = 0, latency = 0.1, speedScale = 1}
	local function flatDist(a, b)
		local dx, dz = a.X - b.X, a.Z - b.Z
		return math.sqrt(dx * dx + dz * dz)
	end

	local function wasVisited(pos)
		for i = 1, #visitedPos do
			if (visitedPos[i] - pos).Magnitude < 1.5 then return true end
		end
		return false
	end

	local function markVisited(coin)
		visited[coin] = true
		table.insert(visitedPos, coin.Position)
	end

	local function updateCountLabel()
		local cap = bagMax or cfg.bagSize
		countLabel.Text = "Collected this session: " .. collected .. " (bag " .. roundCollected .. "/" .. cap .. ")"
	end

	local localCredit, eventCredit = 0, 0
	local remoteCounting = false
	local function countCoin()
		if eventCredit > 0 then
			eventCredit = eventCredit - 1
			return
		end
		localCredit = localCredit + 1
		collected = collected + 1
		roundCollected = roundCollected + 1
		updateCountLabel()
	end

	local voidPart, voidReturn
	local VOID_DEPTH = 150
	local function isInVoid(root)
		return voidPart ~= nil and voidPart.Parent ~= nil and (root.Position - voidPart.Position).Magnitude < 45
	end
	local function goVoid(root)
		if not voidPart or not voidPart.Parent then
			voidPart = Instance.new("Part")
			voidPart.Name = "IcestalVoid"
			voidPart.Anchored = true
			voidPart.CanCollide = true
			voidPart.CanTouch = false
			voidPart.CanQuery = false
			voidPart.Transparency = 1
			voidPart.Size = Vector3.new(60, 2, 60)
			voidPart.Parent = workspace
		end
		if not isInVoid(root) then voidReturn = root.CFrame end
		local y = math.min(lastMinY or root.Position.Y, root.Position.Y) - VOID_DEPTH
		y = math.max(y, workspace.FallenPartsDestroyHeight + 60)
		voidPart.CFrame = CFrame.new(root.Position.X, y - 4, root.Position.Z)
		root.CFrame = CFrame.new(root.Position.X, y, root.Position.Z)
		root.AssemblyLinearVelocity = Vector3.zero
	end

	runtime:AddCleanup(function()
		setHover(nil, false)
		setPlatformStand(nil, false)
		if voidPart then pcall(function() voidPart:Destroy() end) end
		if safePlatform then pcall(function() safePlatform:Destroy() end) end
	end)

	local PENDING_GRACE = 0.9
	local function settlePending()
		for coin, since in pairs(pending) do
			if not coinUsable(coin) then
				pending[coin] = nil
				retries[coin] = nil
				countCoin()
			elseif os.clock() - since >= PENDING_GRACE then
				pending[coin] = nil
			end
		end
	end

	local coinCache, lastCoinScan = {}, 0
	local function getCachedCoins()
		local now = os.clock()
		if now - lastCoinScan < 0.15 then
			local alive, total = {}, 0
			for _, d in ipairs(coinCache) do
				if d.Parent then
					total = total + 1
					if not visited[d] and not pending[d] and coinUsable(d) and not wasVisited(d.Position) then
						table.insert(alive, d)
					end
				end
			end
			return alive, total
		end
		lastCoinScan = now
		local list, total, raw = {}, 0, {}
		local folder = findContainer()
		if folder then
			for _, d in ipairs(folder:GetDescendants()) do
				if d.Name == "Coin_Server" and d:IsA("BasePart") then
					table.insert(raw, d)
					total = total + 1
					growBounds(d.Position)
					if not visited[d] and not pending[d] and coinUsable(d) and not wasVisited(d.Position) then
						table.insert(list, d)
					end
				end
			end
		end
		coinCache = raw
		return list, total
	end

	local function pickCoin(list, root)
		if not cfg.nearestFirst then return list[1] end
		if cfg.method == "Teleport" and #list > 1 then
			local prev = (tpState.lastPos and tpState.lastAt and os.clock() - tpState.lastAt < 20) and tpState.lastPos or nil
			local best, lowest
			for _, coin in ipairs(list) do
				local n1, n2, n3 = math.huge, math.huge, math.huge
				for _, other in ipairs(list) do
					if other ~= coin then
						local d = (other.Position - coin.Position).Magnitude
						if d < n1 then n1, n2, n3 = d, n1, n2
						elseif d < n2 then n2, n3 = d, n2
						elseif d < n3 then n3 = d end
					end
				end
				local score
				if prev then
					score = flatDist(coin.Position, prev) + 0.25 * (math.min(n1, 120) + math.min(n2, 120))
				else
					score = math.min(n1, 300) + math.min(n2, 300) + math.min(n3, 300)
				end
				if not lowest or score < lowest then best, lowest = coin, score end
			end
			return best
		end
		local best, bestDist
		for _, coin in ipairs(list) do
			local d = (coin.Position - root.Position).Magnitude
			if not bestDist or d < bestDist then
				best, bestDist = coin, d
			end
		end
		return best
	end

	local fullCache, fullCheckedAt = false, 0
	do
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local inv = remotes and remotes:FindFirstChild("Inventory")
		local invChanged = inv and inv:FindFirstChild("InventoryDataChanged")
		if invChanged and invChanged:IsA("BindableEvent") then
			runtime:Connect(invChanged.Event, function(category, itemName, amount)
				if category == "Materials" and type(amount) == "number" then
					if lastMaterialName == itemName and type(lastMaterialCount) == "number" and amount > lastMaterialCount then
						local delta = remoteCounting and 0 or (amount - lastMaterialCount)
						local matched = math.min(delta, localCredit)
						localCredit = localCredit - matched
						local extra = delta - matched
						if extra > 0 then
							eventCredit = eventCredit + extra
							roundCollected = roundCollected + extra
							collected = collected + extra
							updateCountLabel()
						end
					end
					lastMaterialName = itemName
					lastMaterialCount = amount
					fullCheckedAt = 0
				end
			end)
		end
	end

	local function onServerCoin(kind, count, maximum)
		local now = os.clock()
		remoteCounting = true
		if type(kind) == "string" and type(count) == "number" and type(maximum) == "number" then
			kindFull[kind] = count >= maximum
		end
		if coinsStartedAt == 0 then coinsStartedAt = now end
		if type(maximum) == "number" then bagMax = maximum end
		tpState.lastAt = now
		local touched = tpState.touchCoin
		if touched and touched.Parent and now - tpState.touchAt < 1.5 then
			tpState.lastPos = touched.Position
		else
			local r = getRoot()
			if r then tpState.lastPos = r.Position end
		end
		if localCredit > 0 then
			localCredit = localCredit - 1
		else
			eventCredit = eventCredit + 1
			roundCollected = roundCollected + 1
			collected = collected + 1
			updateCountLabel()
		end
		fullCheckedAt = 0
	end
	runtime:Spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
		local gameplay = remotes and remotes:WaitForChild("Gameplay", 20)
		if not gameplay then return end
		local function listen(name, callback)
			local ev = gameplay:FindFirstChild(name)
			if ev and ev:IsA("RemoteEvent") then runtime:Connect(ev.OnClientEvent, callback) end
		end
		listen("CoinCollected", onServerCoin)
		listen("RoundStart", function()
			table.clear(kindFull)
			coinsStartedAt = 0
		end)
		listen("CoinsStarted", function()
			table.clear(kindFull)
			coinsStartedAt = os.clock()
		end)
		listen("RoundEndFade", function()
			table.clear(kindFull)
			coinsStartedAt = 0
		end)
	end)

	local bagGui, bagItems, bagItemsAt = nil, {}, 0
	local function refreshBagItems()
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local main = gui and gui:FindFirstChild("MainGUI")
		local gameGui = main and main:FindFirstChild("Game")
		bagGui = gameGui and gameGui:FindFirstChild("CoinBags") or nil
		bagItems = {}
		if not bagGui then return end
		for _, item in ipairs(bagGui:GetDescendants()) do
			if item.Name == "Full" and item:IsA("GuiObject")
				and not item:FindFirstAncestorWhichIsA("LuaSourceContainer") then
				table.insert(bagItems, item)
			end
		end
	end

	local function bagFullNow()
		local anyKind, allFull = false, true
		for _, isFull in pairs(kindFull) do
			anyKind = true
			if not isFull then allFull = false end
		end
		if anyKind and allFull then return true end

		local now = os.clock()
		local startedAt = coinsStartedAt ~= 0 and coinsStartedAt or (enteredAt or 0)
		if startedAt == 0 or now - startedAt < 2 then return false end
		if not bagGui or not bagGui.Parent or now - bagItemsAt > 2 then
			bagItemsAt = now
			refreshBagItems()
		end
		if not bagGui then return false end
		local okVisible, visible = pcall(function() return bagGui.Visible end)
		if okVisible and visible == false then return false end
		for _, item in ipairs(bagItems) do
			if item.Parent and item.Visible then return true end
		end
		return false
	end

	local function targetCFrame(coin, root, char)
		if cfg.position == "Under" then
			local head = char and char:FindFirstChild("Head")
			local headTop = head and (head.Position.Y + head.Size.Y / 2 - root.Position.Y) or 2.5
			local half = math.min(coin.Size.Y / 2, 1.5)
			local y = coin.Position.Y - half + 0.2 - headTop - cfg.underExtra
			return CFrame.new(coin.Position.X, y, coin.Position.Z) * (root.CFrame - root.CFrame.Position)
		end
		return CFrame.new(coin.Position + Vector3.new(0, POSITION_OFFSETS[cfg.position] or 0, 0))
	end

	local function assistTouch(root, char, coin, forceTouch)
		if not (forceTouch or cfg.position == "Under") or not hasTouch or not coin.Parent then return end
		local parts = {
			char:FindFirstChild("Head"),
			root,
			char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"),
			char:FindFirstChild("LowerTorso"),
		}
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Accessory") then
				local handle = child:FindFirstChild("Handle")
				if handle then table.insert(parts, handle) end
			end
		end
		for _, p in ipairs(parts) do
			if p and p:IsA("BasePart") then
				pcall(firetouchinterest, p, coin, 0)
				pcall(firetouchinterest, p, coin, 1)
			end
		end
	end

	local function tweenTo(root, char, targetCF, speed, coin, touchDuring)
		local dist = (targetCF.Position - root.Position).Magnitude
		if dist < 0.25 then
			root.CFrame = targetCF
			root.AssemblyLinearVelocity = Vector3.zero
			if touchDuring and coin then assistTouch(root, char, coin, true) end
			return true
		end
		local duration = math.max(dist / math.max(speed, 10), 0.04)
		local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCF})
		currentTween = tween
		local done = false
		local conn = tween.Completed:Connect(function() done = true end)
		tween:Play()

		local started = os.clock()
		local maxTime = duration + 0.5
		while not done and cfg.enabled and runtime.Alive and root.Parent do
			if coin and (not coinUsable(coin)) then
				break
			end
			if (os.clock() - started) >= maxTime then
				break
			end
			if touchDuring and coin and (root.Position - coin.Position).Magnitude <= 6 then
				assistTouch(root, char, coin, true)
			end
			RS.Heartbeat:Wait()
		end
		conn:Disconnect()
		if not done then pcall(function() tween:Cancel() end) end
		if currentTween == tween then currentTween = nil end
		return done
	end

	local function collectPlaneTP(root, char, hum, coin)
		local planeY = getPlaneY(root.Position.Y)
		local coinPos = coin.Position
		local upVec = uprightLookVector(root)
		local planeCoinPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		local planeLookCF = (math.abs(coinPos.Y - planeY) > 0.05)
			and CFrame.lookAt(planeCoinPos, coinPos, upVec)
			or CFrame.lookAt(planeCoinPos, planeCoinPos + upVec)
		local planeIdleCF = CFrame.lookAt(planeCoinPos, planeCoinPos + upVec)

		local collectPos = (cfg.position == "Under") and targetCFrame(coin, root, char).Position or coinPos
		if cfg.planeMode == "Under" and collectPos.Y < planeY then
			collectPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		elseif cfg.planeMode == "Up" and collectPos.Y > planeY then
			collectPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		end
		local collectCF = CFrame.lookAt(collectPos, collectPos + upVec)

		setPlatformStand(hum, true)
		setHover(root, true)

		local function alive()
			if not (cfg.enabled and runtime.Alive and root.Parent and coinUsable(coin)) then return false end
			if (cfg.stopWhenFull or cfg.voidWhenFull) and bagFullNow() then return false end
			return true
		end
		local function hold(cf)
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
		end

		local speed = math.clamp(cfg.tpSpeed, 10, 26) * tpState.speedScale
		speed = math.max(speed, 6)
		local arrival = os.clock()
		if tpState.lastAt and tpState.lastPos then
			local travel = flatDist(coinPos, tpState.lastPos) / speed - 0.4 * tpState.latency
			arrival = math.max(tpState.lastAt + cfg.teleportDelay, tpState.lastAt + travel)
		end

		while alive() and os.clock() < arrival - 0.35 do
			nativeTask.wait(0.03)
		end
		if not alive() then return false end
		while alive() and os.clock() < arrival do
			hold(planeLookCF)
			nativeTask.wait(0.03)
		end
		if not alive() then return false end

		tpState.touchCoin, tpState.touchAt = coin, os.clock()
		local touchStart = os.clock()
		while alive() and os.clock() - touchStart < 0.9 do
			hold(collectCF)
			assistTouch(root, char, coin, true)
			nativeTask.wait(0.05)
		end

		if not coinUsable(coin) then
			local latency = os.clock() - touchStart
			if latency < 0.6 then
				tpState.latency = math.clamp(tpState.latency * 0.8 + latency * 0.2, 0.03, 0.3)
			end
			tpState.speedScale = math.min(1, tpState.speedScale + 0.02)
		elseif cfg.enabled and runtime.Alive then
			tpState.speedScale = math.max(0.6, tpState.speedScale - 0.1)
		end

		if cfg.enabled and runtime.Alive and root.Parent then
			hold(planeIdleCF)
		end
		return true
	end

	local function collectPlaneTween(root, char, hum, coin)
		local planeY = getPlaneY(root.Position.Y)
		local coinPos = coin.Position
		local upVec = uprightLookVector(root)
		local vertSpeed = math.max(cfg.speed * 1.5, 45)

		local planeCurPos  = Vector3.new(root.Position.X, planeY, root.Position.Z)
		local planeCoinPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		local planeCurCF   = CFrame.lookAt(planeCurPos, planeCurPos + upVec)
		local planeCoinCF  = CFrame.lookAt(planeCoinPos, planeCoinPos + upVec)

		local collectPos = targetCFrame(coin, root, char).Position
		if cfg.planeMode == "Under" and collectPos.Y < planeY then
			collectPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		elseif cfg.planeMode == "Up" and collectPos.Y > planeY then
			collectPos = Vector3.new(coinPos.X, planeY, coinPos.Z)
		end
		local collectCF = CFrame.lookAt(collectPos, collectPos + upVec)

		setPlatformStand(hum, true)
		setHover(root, true)

		if math.abs(root.Position.Y - planeY) > 1.5 then
			tweenTo(root, char, planeCurCF, vertSpeed, nil, false)
		end
		if not (cfg.enabled and runtime.Alive and root.Parent) then
			return false
		end

		local reachedPlane = tweenTo(root, char, planeCoinCF, cfg.speed, coin, false)
		if not reachedPlane or not (cfg.enabled and runtime.Alive and coinUsable(coin) and root.Parent) then
			return false
		end

		local reachedCoin = tweenTo(root, char, collectCF, vertSpeed, coin, true)
		if reachedCoin then
			local waitAtCoin = 0
			while waitAtCoin < 0.16 and cfg.enabled and runtime.Alive and coinUsable(coin) and root.Parent do
				assistTouch(root, char, coin, true)
				nativeTask.wait(0.04)
				waitAtCoin = waitAtCoin + 0.04
			end
		end

		if cfg.enabled and runtime.Alive and root.Parent then
			local returnPos = Vector3.new(root.Position.X, planeY, root.Position.Z)
			local returnCF  = CFrame.lookAt(returnPos, returnPos + upVec)
			tweenTo(root, char, returnCF, vertSpeed, nil, false)
		end
		return reachedCoin
	end

	local function collectAt(root, char, hum, coin)
		if cfg.method == "Touch" and hasTouch then
			assistTouch(root, char, coin, true)
			return true
		elseif cfg.method == "Teleport" then
			return collectPlaneTP(root, char, hum, coin)
		else
			return collectPlaneTween(root, char, hum, coin)
		end
	end

	runtime:AddCleanup(function()
		if currentTween then pcall(function() currentTween:Cancel() end) end
	end)

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Stepped:Wait()
			if farming and cfg.enabled then
				local root, char = getRoot()
				if char then
					for _, part in ipairs(char:GetChildren()) do
						if part:IsA("BasePart") then part.CanCollide = false end
					end
					if root then
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
					end
				end
			end
		end
	end)

	local farmSwitch

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if not cfg.enabled then
				farming = false
				enteredAt = nil
				setHover(nil, false)
				setPlatformStand(nil, false)
			else
				local root, char, hum = getRoot()
				if not root then
					farming = false
					enteredAt = nil
					setStatus("waiting for your character")
					nativeTask.wait(0.3)
				else
					local list, total = getCachedCoins()
					settlePending()
					if bounds then
						lastMinY = bounds.min.Y
						lastMaxY = bounds.max.Y
					end
					if total == 0 then
						farming = false
						setHover(nil, false)
						setPlatformStand(hum, false)
						table.clear(visited)
						table.clear(visitedPos)
						table.clear(pending)
						table.clear(coinCache)
						table.clear(retries)
						lastCoinScan = 0
						roundCollected = 0
						localCredit, eventCredit = 0, 0
						table.clear(kindFull)
						coinsStartedAt = 0
						tpState.lastAt, tpState.lastPos, tpState.touchCoin, tpState.speedScale = nil, nil, nil, 1
						bagCurrent, bagMax = nil, nil
						fullCache, fullCheckedAt = false, 0
						bounds, enteredAt, planeReturn = nil, nil, nil
						if cfg.voidBeforeRound then
							if not isInVoid(root) then goVoid(root) end
							setStatus("in void (waiting for the round)")
						else
							setStatus("no round (no coins)")
						end
						nativeTask.wait(0.25)
					elseif isInVoid(root) and cfg.voidWhenFull and bagFullNow() then
						farming = false
						setHover(nil, false)
						setPlatformStand(hum, false)
						setStatus("in void (bag full " .. roundCollected .. "/" .. (bagMax or cfg.bagSize) .. ")")
						nativeTask.wait(0.3)
					elseif not inMap(root) and not isInVoid(root) then
						farming = false
						setHover(nil, false)
						setPlatformStand(hum, false)
						enteredAt = nil
						setStatus("you're in the lobby / not in the round")
						nativeTask.wait(0.25)
					elseif not enteredAt then
						enteredAt = os.clock()
						setStatus("entered the map, starting soon...")
					elseif os.clock() - enteredAt < START_DELAY then
						setStatus("entered the map, starting soon...")
						nativeTask.wait(0.1)
					elseif (cfg.stopWhenFull or cfg.voidWhenFull) and bagFullNow() then
						farming = false
						if currentTween then pcall(function() currentTween:Cancel() end) end
						setHover(nil, false)
						setPlatformStand(hum, false)
						if cfg.voidWhenFull then
							if not isInVoid(root) then goVoid(root) end
							setStatus("bag full (" .. roundCollected .. "/" .. (bagMax or cfg.bagSize) .. ") - TP to void")
						else
							cfg.enabled = false
							goSafePlatform(root, false)
							if farmSwitch then farmSwitch:Set(false) end
							setStatus("bag full (" .. roundCollected .. "/" .. (bagMax or cfg.bagSize) .. ") - stopped, on safe platform")
						end
						nativeTask.wait(0.3)
					elseif #list == 0 then
						if usesPlane() and isOnFarmPlane(root) then
							farming = true
							setPlatformStand(hum, true)
							setHover(root, true)
						else
							farming = false
							setHover(nil, false)
							setPlatformStand(hum, false)
						end
						setStatus("no coin left to collect")
						nativeTask.wait(0.3)
					else
						farming = true
						local coin = pickCoin(list, root)
						setStatus("collecting (" .. #list .. " left) [" .. cfg.planeMode .. "]")

						if usesPlane() then
							if not isOnFarmPlane(root) and not isInVoid(root) then
								planeReturn = root.CFrame
							end
							setPlatformStand(hum, true)
							setHover(root, true)
							if isInVoid(root) then
								local planeY = getPlaneY(root.Position.Y)
								local upVec = uprightLookVector(root)
								local entryPos = Vector3.new(coin.Position.X, planeY, coin.Position.Z)
								root.CFrame = CFrame.lookAt(entryPos, entryPos + upVec)
								root.AssemblyLinearVelocity = Vector3.zero
								nativeTask.wait(0.05)
							end
						elseif isInVoid(root) then
							root.CFrame = targetCFrame(coin, root, char)
							nativeTask.wait(0.05)
						end

						local reachedCoin = collectAt(root, char, hum, coin)

						local waited, maxWait = 0, math.max(cfg.delay, 0.1)
						while waited < maxWait and runtime.Alive and cfg.enabled and coinUsable(coin) do
							nativeTask.wait(0.04)
							waited = waited + 0.04
						end
						if cfg.enabled and runtime.Alive then
							local near = cfg.method == "Touch" or reachedCoin
							local fullNow = (cfg.stopWhenFull or cfg.voidWhenFull) and bagFullNow()
							if not coinUsable(coin) then
								markVisited(coin)
								retries[coin] = nil
								pending[coin] = nil
								countCoin()
							elseif not fullNow then
								local count = (retries[coin] or 0) + 1
								retries[coin] = count
								if near then pending[coin] = os.clock() end
								if count >= (near and 2 or 3) then
									markVisited(coin)
								end
							end
						end
						local pause = cfg.delay
						if cfg.method ~= "Tween" and cfg.method ~= "Teleport" then
							pause = math.max(cfg.delay, cfg.teleportDelay)
						end
						pause = pause * (0.85 + math.random() * 0.3)
						if pause > waited then nativeTask.wait(pause - waited) end
					end
				end
			end
		end
	end)

	runtime:Spawn(function()
		while runtime.Alive do
			nativeTask.wait(0.3)
			if cfg.voidBeforeRound and not cfg.enabled then
				local root = getRoot()
				if root then
					local _, total = getCachedCoins()
					if total == 0 and not isInVoid(root) then
						goVoid(root)
						setStatus("in void (waiting for the round)")
					end
				end
			end
		end
	end)

	farmSwitch = Autofarm:AddSwitch("Auto Farm Coins", function(on)
		cfg.enabled = on
		if on then
			setStatus("starting...")
		else
			farming = false
			enteredAt = nil
			if currentTween then pcall(function() currentTween:Cancel() end) end
			setHover(nil, false)
			setPlatformStand(nil, false)
			local r = getRoot()
			if r and (bounds or lastMinY or isOnFarmPlane(r) or isInVoid(r)) then
				goSafePlatform(r, true)
				setStatus("off (on safe platform)")
			else
				setStatus("off")
			end
		end
	end)

	Autofarm:AddLabel("Method (default: Tween)")
	local methodDropdown = Autofarm:AddDropdown("Select method", function(choice)
		cfg.method = choice
	end)
	methodDropdown:Add("Tween")
	methodDropdown:Add("Teleport")
	methodDropdown:Add("Touch")

	Autofarm:AddLabel("Map plane (default: Under)")
	local planeDropdown = Autofarm:AddDropdown("Select plane", function(choice)
		cfg.planeMode = (choice == "Up") and "Up" or "Under"
	end)
	planeDropdown:Add("Under")
	planeDropdown:Add("Up")

	local speedSlider = Autofarm:AddSlider("Tween speed (studs/s)", function(v)
		cfg.speed = math.clamp(v, 5, 30)
	end, {min = 5, max = 30})
	speedSlider:Set(20)

	local underMapSlider = Autofarm:AddSlider("Under map depth (studs)", function(v)
		cfg.underMapDepth = math.clamp(v, 5, 50)
	end, {min = 5, max = 50})
	underMapSlider:Set(23)

	local overMapSlider = Autofarm:AddSlider("Over map height (studs)", function(v)
		cfg.overMapHeight = math.clamp(v, 5, 80)
	end, {min = 5, max = 80})
	overMapSlider:Set(15)

	Autofarm:AddLabel("Position on the coin (default: On)")
	local positionDropdown = Autofarm:AddDropdown("Select position", function(choice)
		cfg.position = choice
	end)
	positionDropdown:Add("On")
	positionDropdown:Add("In")
	positionDropdown:Add("Under")

	local underSlider = Autofarm:AddSlider("Under depth (x0.5 stud below the coin)", function(v)
		cfg.underExtra = math.clamp(v, 0, 20) * 0.5
	end, {min = 0, max = 20})
	underSlider:Set(15.5)

	local delaySlider = Autofarm:AddSlider("Delay between coins (x0.02s)", function(v)
		cfg.delay = v * 0.02
	end, {min = 0, max = 100})
	delaySlider:Set(2.5)

	local fullSwitch = Autofarm:AddSwitch("Stop farming when bag is full", function(on) cfg.stopWhenFull = on end)
	fullSwitch:Set(true)
	Autofarm:AddSwitch("TP to Void when full bag", function(on)
		cfg.voidWhenFull = on
		if not on then
			local r = getRoot()
			if r and isInVoid(r) and voidReturn and not cfg.voidBeforeRound then
				r.CFrame = voidReturn
			end
		end
	end)
	Autofarm:AddSwitch("TP to Void before round start", function(on)
		cfg.voidBeforeRound = on
		if not on then
			local r = getRoot()
			if r and isInVoid(r) and voidReturn and not (cfg.voidWhenFull and bagFullNow()) then
				r.CFrame = voidReturn
			end
		end
	end)
	local nearestSwitch = Autofarm:AddSwitch("Nearest coin first", function(on) cfg.nearestFirst = on end)
	nearestSwitch:Set(true)

	Autofarm:AddLabel("Only farms while you are inside the map (not in the lobby).")
	Autofarm:AddLabel(hasTouch
		and "Under = below map -> rise to coin -> return. Up = above map -> drop to coin -> return."
		or "No firetouchinterest here: Touch will act like Teleport.")
end)

--========================================================--
--         AUTOFARM  +  VOTE       --
--========================================================--
guarded(Autofarm, "Vote", function()
	local StatsService = game:GetService("Stats")
	local LocalPlayer  = Players.LocalPlayer

	local PRIORITY_SLOTS = 4
	local MAX_VOTES      = 100
	local VOTE_DURATION  = 15

	local cfg = {
		autoVote = false,
		autoDupe = false,
		count    = 10,
		silent   = true,
		fast     = true,
		fallback = "leading",
		priority = {},
	}

	local state = {
		busy = false, stop = false, done = 0, want = 0, status = "", sel = 1,
		wasActive = false, autoRan = false, autoPending = false, startT = nil, hidden = nil,
	}

	local KNOWN_MAPS = {
		{key = "bank2", name = "Bank 2", icon = "rbxassetid://3214475169"},
		{key = "biolab", name = "Bio Lab", icon = "rbxassetid://3214475802"},
		{key = "factory", name = "Factory", icon = "rbxassetid://3214476069"},
		{key = "hospital3", name = "Hospital 3", icon = "rbxassetid://3214476562"},
		{key = "hotel2", name = "Hotel 2", icon = "rbxassetid://3214477063"},
		{key = "house2", name = "House 2", icon = "rbxassetid://3214477411"},
		{key = "mansion2", name = "Mansion 2", icon = "rbxassetid://3214477676"},
		{key = "milbase", name = "Mil Base", icon = "rbxassetid://3214477899"},
		{key = "office3", name = "Office 3", icon = "rbxassetid://3214478924"},
		{key = "policestation", name = "Police Station", icon = "rbxassetid://3214479176"},
		{key = "researchfacility", name = "Research Facility", icon = "rbxassetid://4751350477"},
		{key = "workplace", name = "Workplace", icon = "rbxassetid://3214479481"},
	}

	local maps, mapList, byName = {}, {}, {}
	local iconKeys, iconCandidates = {}, {}
	local priorityDropdowns = {}

	local function mapKey(name)
		return (string.lower(tostring(name or "")):gsub("[^%w]", ""))
	end

	local function addMap(key, name, icon)
		if maps[key] then return end
		local map = {key = key, name = name, icon = icon}
		maps[key] = map
		byName[name] = key
		table.insert(mapList, map)
		if icon and icon ~= "" then iconKeys[icon] = key end
		for _, dropdown in ipairs(priorityDropdowns) do
			dropdown:Add(name)
		end
	end
	for _, map in ipairs(KNOWN_MAPS) do
		addMap(map.key, map.name, map.icon)
	end

	local padsCache, padsScanAt = nil, 0

	local function findPads()
		if padsCache and padsCache.parent.Parent then
			return padsCache.parent, padsCache.detectors
		end
		padsCache = nil
		local now = os.clock()
		if now - padsScanAt < 0.5 then return nil end
		padsScanAt = now

		local lobby = workspace:FindFirstChild("RegularLobby")
		local pads = lobby and lobby:FindFirstChild("VotePads")
		if pads and lobby:FindFirstChild("VotePad1") then
			padsCache = {parent = lobby, detectors = pads}
		else
			for _, model in ipairs(workspace:GetChildren()) do
				if model:IsA("Model") then
					local folder = model:FindFirstChild("VotePads")
					if folder then
						if model:FindFirstChild("VotePad1") then
							padsCache = {parent = model, detectors = folder}
							break
						end
						if folder:FindFirstChild("VotePad1") then
							padsCache = {parent = folder, detectors = folder}
							break
						end
					end
				end
			end
		end
		if padsCache then
			return padsCache.parent, padsCache.detectors
		end
		return nil
	end

	local function readPad(index)
		local parent, detectors = findPads()
		if not parent then return nil end
		local pad = parent:FindFirstChild("VotePad" .. index)
		local detector = (detectors and detectors:FindFirstChild("Detector" .. index)) or (pad and pad:FindFirstChild("Pad"))
		if not pad or not detector then return nil end

		local result = {index = index, model = pad, detector = detector, name = "", mode = "", votes = 0, icon = ""}
		pcall(function()
			local container = pad.VoteInfoGui.Container
			result.name = container.MapName.Text
			result.votes = tonumber(container.Votes.Text:match("%d+")) or 0
		end)
		pcall(function()
			result.icon = pad.MapInfoGui.MapIcon.Image
			result.mode = pad.MapInfoGui.GameMode.Text
		end)
		result.active = result.icon ~= ""
		return result
	end

	local function padStatus(padModel)
		local votes, active = 0, false
		pcall(function()
			votes = tonumber(padModel.VoteInfoGui.Container.Votes.Text:match("%d+")) or 0
		end)
		pcall(function()
			active = padModel.MapInfoGui.MapIcon.Image ~= ""
		end)
		return votes, active
	end

	local function snapshot()
		local pads, active = {}, false
		for index = 1, 3 do
			local pad = readPad(index)
			pads[index] = pad
			if pad and pad.active then active = true end
		end
		return pads, active
	end

	local function keyForPad(pad)
		local key = pad.icon ~= "" and iconKeys[pad.icon]
		if key then return key end
		if pad.name ~= "" and pad.name ~= "MAP NAME" then
			return mapKey(pad.name)
		end
		return nil
	end

	local function discover(pad, now)
		if pad.icon ~= "" and iconKeys[pad.icon] then return end
		if pad.name == "" or pad.name == "MAP NAME" then return end
		local key = mapKey(pad.name)
		if key == "" then return end
		if not maps[key] then addMap(key, pad.name, nil) end
		if pad.icon == "" or maps[key].icon then return end

		local candidate = iconCandidates[key]
		if candidate and candidate.icon == pad.icon then
			if now - candidate.time >= 0.4 then
				iconKeys[pad.icon] = key
				maps[key].icon = pad.icon
				iconCandidates[key] = nil
			end
		else
			iconCandidates[key] = {icon = pad.icon, time = now}
		end
	end

	local function choose(pads)
		local ranks, rank = {}, 0
		for slot = 1, PRIORITY_SLOTS do
			local key = cfg.priority[slot]
			if key and not ranks[key] then
				rank = rank + 1
				ranks[key] = rank
			end
		end

		local chosen, bestRank
		for index = 1, 3 do
			local pad = pads[index]
			if pad and pad.active then
				local key = keyForPad(pad)
				local padRank = key and ranks[key]
				if padRank and (not bestRank or padRank < bestRank) then
					chosen, bestRank = index, padRank
				end
			end
		end
		if chosen then return chosen end

		if cfg.fallback == "first" then
			for index = 1, 3 do
				if pads[index] and pads[index].active then return index end
			end
		elseif cfg.fallback == "leading" then
			local bestVotes
			for index = 1, 3 do
				local pad = pads[index]
				if pad and pad.active and (bestVotes == nil or pad.votes > bestVotes) then
					chosen, bestVotes = index, pad.votes
				end
			end
		end
		return chosen
	end

	local function setStatus(text)
		state.status = text
	end

	local function waitCharacter(previous, timeout)
		local started = os.clock()
		while os.clock() - started < timeout do
			if state.stop or not runtime.Alive then return nil end
			local character = LocalPlayer.Character
			if character and character ~= previous then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local root = character:FindFirstChild("HumanoidRootPart")
				if humanoid and root and humanoid.Health > 0 then
					return character, humanoid, root
				end
			end
			RS.Heartbeat:Wait()
		end
		return nil
	end

	local function hideFades(list)
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not gui then return end
		for _, name in ipairs({"SpawnFade", "CameraFade", "Fade"}) do
			local fade = gui:FindFirstChild(name)
			if fade and fade:IsA("ScreenGui") and fade.Enabled then
				table.insert(list, fade)
				pcall(function() fade.Enabled = false end)
			end
		end
	end

	local function restoreFades(list)
		if #list == 0 then return end
		runtime:Spawn(function()
			local started = os.clock()
			while os.clock() - started < 4 do
				local opaque = false
				for _, fade in ipairs(list) do
					for _, child in ipairs(fade:GetChildren()) do
						if child:IsA("Frame") and child.Visible and child.BackgroundTransparency < 0.98 then
							opaque = true
						end
					end
				end
				if not opaque then break end
				nativeTask.wait(0.1)
			end
			for _, fade in ipairs(list) do
				pcall(function() if fade.Parent then fade.Enabled = true end end)
			end
		end)
	end

	local function protectGui()
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local gui = playerGui and playerGui:FindFirstChild("MainGUI")
		if not gui or not gui:IsA("ScreenGui") or not gui.ResetOnSpawn then return nil end
		local ok = pcall(function() gui.ResetOnSpawn = false end)
		if not ok then return nil end
		return {gui = gui, resets = 0}
	end

	local function restoreGui(saved)
		if not saved or not saved.gui or not saved.gui.Parent then return end
		if saved.resets > 0 then
			nativeTask.defer(function() pcall(saved.gui.Destroy, saved.gui) end)
			return
		end
		pcall(function() saved.gui.ResetOnSpawn = true end)
	end

	local function muteDeath(character)
		for _, object in ipairs(character:GetDescendants()) do
			if object:IsA("Sound") and (object.Name == "Died" or string.find(string.lower(object.Name), "death", 1, true)) then
				pcall(function()
					object.Volume = 0
					object:Stop()
				end)
			end
		end
	end

	runtime:AddCleanup(function()
		state.stop = true
		if state.hidden then
			for _, fade in ipairs(state.hidden) do
				pcall(function() if fade.Parent then fade.Enabled = true end end)
			end
		end
	end)

	local function confirmDelay()
		if not cfg.fast then return 0.18 end
		local ping = 100
		pcall(function()
			ping = StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		return math.clamp(ping / 1000 * 0.8, 0.03, 0.18)
	end

	local function run(index, count)
		state.busy, state.stop, state.sel, state.done, state.want = true, false, index, 0, count
		setStatus("Voting")

		local hidden = {}
		state.hidden = hidden
		if cfg.silent then hideFades(hidden) end
		local gui = protectGui()

		local ok, raised = pcall(function()
			local character, humanoid, root = waitCharacter(nil, 15)
			local failures = 0

			while state.done < count do
				if state.stop or not runtime.Alive then
					setStatus("Stopped")
					break
				end
				if not character then
					setStatus("No character")
					break
				end

				local pad = readPad(index)
				if not pad or not pad.active then
					setStatus("Voting ended")
					break
				end
				setStatus("Voting")

				local detector = pad.detector
				local before, started = pad.votes, os.clock()
				local target = CFrame.new(detector.Position - Vector3.new(0, 1.2, 0))
				local minDelay = confirmDelay()
				local counted, ended = false, false

				if root.Parent then
					root.CFrame = target * (root.CFrame - root.CFrame.Position)
					root.AssemblyLinearVelocity = Vector3.zero
				end

				while os.clock() - started < 1.2 and not state.stop do
					local votes, active = padStatus(pad.model)
					if not active then
						ended = true
						break
					end
					if votes > before and os.clock() - started >= minDelay then
						counted = true
						break
					end
					if root.Parent and detector.Parent then
						local delta = root.Position - detector.Position
						if Vector3.new(delta.X, 0, delta.Z).Magnitude > 1.5 or math.abs(delta.Y) > 3.5 then
							root.CFrame = target * (root.CFrame - root.CFrame.Position)
							root.AssemblyLinearVelocity = Vector3.zero
						end
					end
					RS.Heartbeat:Wait()
				end

				if counted then
					state.done = state.done + 1
					failures = 0
				else
					if ended then
						setStatus("Voting ended")
						break
					end
					failures = failures + 1
					if failures >= 2 then
						setStatus("Vote not counted")
						break
					end
				end

				if state.done >= count or state.stop then break end

				setStatus("Respawning")
				if cfg.silent then pcall(muteDeath, character) end
				if gui then gui.resets = gui.resets + 1 end
				pcall(function() humanoid.Health = 0 end)
				character, humanoid, root = waitCharacter(character, 15)
				if cfg.silent then hideFades(hidden) end
			end

			if state.done >= count then setStatus("Done") end
		end)

		if not ok then
			setStatus("Error")
			warn("[Icestal Hub] Vote error: " .. tostring(raised))
		end
		restoreGui(gui)
		restoreFades(hidden)
		state.busy = false
	end

	local function start(index, count)
		if state.busy then return false end
		local pad = readPad(index)
		if not pad or not pad.active then
			setStatus("Waiting for vote")
			return false
		end
		state.busy = true
		runtime:Spawn(run, index, count)
		return true
	end

	local function voteBest(count)
		local pads, active = snapshot()
		if not active then
			setStatus("Waiting for vote")
			return
		end
		local now = os.clock()
		for index = 1, 3 do
			local pad = pads[index]
			if pad and pad.active then discover(pad, now) end
		end
		local selected = choose(pads)
		if not selected then
			setStatus("No map matches your priority")
			return
		end
		start(selected, count)
	end

	local function autoStart()
		if state.autoRan or state.busy or not (cfg.autoVote or cfg.autoDupe) then return end

		local stableTime = cfg.fast and 0.05 or 0.12
		local started = os.clock()
		local changedAt, previous = started, nil
		while os.clock() - started < 1.2 do
			local signature, identified = "", 0
			for index = 1, 3 do
				local pad = readPad(index)
				if pad and pad.active then
					signature = signature .. "|" .. pad.icon
					if iconKeys[pad.icon] or (pad.name ~= "" and pad.name ~= "MAP NAME") then
						identified = identified + 1
					end
				end
			end
			if signature ~= previous then
				previous, changedAt = signature, os.clock()
			end
			if identified >= 3 and os.clock() - changedAt >= stableTime then break end
			RS.Heartbeat:Wait()
		end

		if state.autoRan or state.busy or not (cfg.autoVote or cfg.autoDupe) then return end
		local _, active = snapshot()
		if not active then return end
		state.autoRan = true
		voteBest(cfg.autoDupe and cfg.count or 1)
	end

	local function statusText(active)
		local suffix = ""
		if active and state.startT then
			suffix = "  |  " .. math.max(0, math.ceil(VOTE_DURATION - (os.clock() - state.startT))) .. "s"
		end
		if state.busy then
			return state.status .. "  " .. state.done .. "/" .. state.want .. suffix
		end
		if state.status ~= "" then
			return state.status .. (state.done > 0 and ("  +" .. state.done) or "") .. suffix
		end
		return (active and "Voting open" or "Waiting for vote") .. suffix
	end

	local function padsText(pads)
		local parts = {}
		for index = 1, 3 do
			local pad = pads[index]
			if pad and pad.active then
				local key = keyForPad(pad)
				local map = key and maps[key]
				local label = (map and map.name) or (pad.name ~= "" and pad.name) or "?"
				table.insert(parts, index .. ": " .. label .. " (" .. pad.votes .. ")")
			end
		end
		if #parts == 0 then return "Pads: none" end
		return table.concat(parts, "  |  ")
	end

	local vote = Autofarm:AddFolder("Vote")

	local statusLabel = vote:AddLabel("Waiting for vote")
	local padsLabel   = vote:AddLabel("Pads: none")

	vote:AddSwitch("Auto Vote (1 vote on best map)", function(on)
		cfg.autoVote = on
	end)

	vote:AddSwitch("Auto Dupe Vote (N votes on best map)", function(on)
		cfg.autoDupe = on
	end)

	local countSlider = vote:AddSlider("Votes to add (dupe)", function(v)
		cfg.count = math.clamp(math.floor(tonumber(v) or 10), 1, MAX_VOTES)
	end, {min = 1, max = MAX_VOTES})
	countSlider:Set(10)

	local silentSwitch = vote:AddSwitch("Silent respawn (no fade / death sound)", function(on)
		cfg.silent = on
	end)
	silentSwitch:Set(true)

	local fastSwitch = vote:AddSwitch("Fast mode (ping based confirm delay)", function(on)
		cfg.fast = on
	end)
	fastSwitch:Set(true)

	vote:AddButton("Dupe Votes Now (best map)", function()
		runtime:Spawn(function()
			voteBest(cfg.count)
		end)
	end)

	local padRow = vote:AddHorizontalAlignment()
	for index = 1, 3 do
		padRow:AddButton("Dupe Pad " .. index, function()
			start(index, cfg.count)
		end)
	end

	vote:AddButton("Stop", function()
		state.stop = true
	end)

	vote:AddLabel("Map priority: the first listed map found on the pads gets the votes.")
	for slot = 1, PRIORITY_SLOTS do
		local dropdown = vote:AddDropdown("Priority " .. slot, function(choice)
			cfg.priority[slot] = byName[choice]
		end)
		dropdown:Add("None")
		for _, map in ipairs(mapList) do
			dropdown:Add(map.name)
		end
		table.insert(priorityDropdowns, dropdown)
	end

	vote:AddLabel("Other maps (default: Most voted)")
	local fallbackDropdown = vote:AddDropdown("Select fallback", function(choice)
		if choice == "Skip" then
			cfg.fallback = "skip"
		elseif choice == "First map" then
			cfg.fallback = "first"
		else
			cfg.fallback = "leading"
		end
	end)
	fallbackDropdown:Add("Most voted")
	fallbackDropdown:Add("First map")
	fallbackDropdown:Add("Skip")

	vote:AddLabel("Disable 'TP to Void before round start' while voting (it would pull you out of the lobby).")
	vote:AddLabel("Auto Dupe Vote overrides Auto Vote. Votes are only possible while the vote pads are active.")

	runtime:Spawn(function()
		local lastStatus, lastPads = "", ""
		while runtime.Alive do
			pcall(function()
				local now = os.clock()
				local pads, active = snapshot()

				if active then
					for index = 1, 3 do
						local pad = pads[index]
						if pad and pad.active then discover(pad, now) end
					end
					if not state.wasActive then
						state.startT = now
						if not state.busy then
							state.done, state.status = 0, ""
						end
					end
					if (cfg.autoVote or cfg.autoDupe) and not state.autoRan and not state.busy and not state.autoPending then
						state.autoPending = true
						runtime:Spawn(function()
							pcall(autoStart)
							state.autoPending = false
						end)
					end
				elseif state.wasActive then
					state.autoRan, state.startT = false, nil
				end
				state.wasActive = active

				local text = statusText(active)
				if text ~= lastStatus then
					lastStatus = text
					statusLabel.Text = text
				end
				local padsInfo = padsText(pads)
				if padsInfo ~= lastPads then
					lastPads = padsInfo
					padsLabel.Text = padsInfo
				end
			end)
			local watching = cfg.fast and (cfg.autoVote or cfg.autoDupe) and not state.busy
			nativeTask.wait(watching and 0.05 or 0.15)
		end
	end)
end)

--========================================================--
--            ANTII FLING + FLING            --
--========================================================--
guarded(Fling, "Fling", function()
	local StarterGui  = game:GetService("StarterGui")
	local Workspace   = game:GetService("Workspace")
	local LocalPlayer = Players.LocalPlayer

	local originalDestroyHeight = Workspace.FallenPartsDestroyHeight
	local originalGravity       = Workspace.Gravity

	local function notify(title, text, duration)
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = title,
				Text = text,
				Duration = duration or 2,
			})
		end)
	end

	pcall(function()
		if hookmetamethod and LocalPlayer then
			local oldIndex
			local oldNamecall
			if hookfunction and LocalPlayer.Kick then
				pcall(hookfunction, LocalPlayer.Kick, function() end)
			end
			oldIndex = hookmetamethod(game, "__index", function(self, method)
				if self == LocalPlayer and type(method) == "string" and method:lower() == "kick" then
					return error("Expected ':' not '.' calling member function Kick", 2)
				end
				return oldIndex(self, method)
			end)
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				if self == LocalPlayer and getnamecallmethod():lower() == "kick" then
					return nil
				end
				return oldNamecall(self, ...)
			end)
		end
	end)

	pcall(function()
		if filtergc and Hooks and REnv and REnv.debug and REnv.debug.info then
			local detected = filtergc("function", {
				Constants = { " - On Xbox", " - On mobile", "_" },
				IgnoreExecutor = true,
			})
			detected = detected and detected[1]
			if detected then
				local iDetour = Hooks.Create(REnv.debug.info)
				local dDetour = Hooks.Create(detected)
				local a, b, c, d, e, f = REnv.debug.info(detected, "slanf")
				iDetour:SetDetour(function(...)
					local args = { ... }
					if args[1] == detected and args[2] == "slanf" then
						return a, b, c, d, e, f
					end
					return iDetour:Original(...)
				end)
				dDetour:SetDetour(function() return nativeTask.wait(9e10) end)
				iDetour:Enable()
				dDetour:Enable()
			end
		end
	end)

	local antiCfg = {
		enabled       = false,
		noCollide     = true,
		velocityGuard = true,
		maxSpeed      = 100,
		maxSpin       = 60,
	}
	local blocked = 0
	local touched = setmetatable({}, { __mode = "k" })
	local lastSafeCF

	local antiFolder = Fling:AddFolder("Anti Fling")
	local antiStatusLabel = antiFolder:AddLabel("Anti-Fling: off")
	local lastAntiText = ""
	local function refreshAntiStatus()
		local txt = antiCfg.enabled and ("Anti-Fling: ON  |  flings blocked: " .. blocked) or "Anti-Fling: off"
		if txt ~= lastAntiText then
			lastAntiText = txt
			antiStatusLabel.Text = txt
		end
	end

	local function restoreCollisions()
		for part in pairs(touched) do
			if part and part.Parent then
				pcall(function() part.CanCollide = true end)
			end
			touched[part] = nil
		end
	end
	runtime:AddCleanup(restoreCollisions)

	runtime:Connect(LocalPlayer.CharacterAdded, function()
		lastSafeCF = nil
	end)

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Stepped:Wait()
			if antiCfg.enabled and antiCfg.noCollide then
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= LocalPlayer and plr.Character then
						for _, part in ipairs(plr.Character:GetChildren()) do
							if part:IsA("BasePart") and part.CanCollide then
								touched[part] = true
								part.CanCollide = false
							end
						end
					end
				end
			end
		end
	end)

	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if antiCfg.enabled and antiCfg.velocityGuard then
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum  = char and char:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					local vel, spin = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
					local flat = Vector3.new(vel.X, 0, vel.Z).Magnitude
					if flat > antiCfg.maxSpeed or vel.Y > antiCfg.maxSpeed * 2 or spin.Magnitude > antiCfg.maxSpin then
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
						if lastSafeCF and (root.Position - lastSafeCF.Position).Magnitude > 15 then
							root.CFrame = lastSafeCF
						end
						blocked = blocked + 1
						refreshAntiStatus()
					else
						lastSafeCF = root.CFrame
					end
				end
			end
		end
	end)

	antiFolder:AddSwitch("Anti Fling", function(on)
		antiCfg.enabled = on
		lastSafeCF = nil
		if not on then restoreCollisions() end
		refreshAntiStatus()
	end)
	local collideSwitch = antiFolder:AddSwitch("Ignore other players' collisions", function(on)
		antiCfg.noCollide = on
		if not on then restoreCollisions() end
	end)
	collideSwitch:Set(true)
	local guardSwitch = antiFolder:AddSwitch("Velocity guard (cancel launch + return)", function(on)
		antiCfg.velocityGuard = on
	end)
	guardSwitch:Set(true)
	local antiSpeedSlider = antiFolder:AddSlider("Max speed (studs/s)", function(v)
		antiCfg.maxSpeed = math.clamp(v, 50, 300)
	end, { min = 50, max = 300 })
	antiSpeedSlider:Set(20)
	antiFolder:AddButton("Reset counter", function()
		blocked = 0
		refreshAntiStatus()
	end)

	local v50Folder = Fling:AddFolder("Fling GUI")
	local statusLabel = v50Folder:AddLabel("Status: Waiting...")
	local speedLabel  = v50Folder:AddLabel("Speed: 0 studs/s")

	local flingActive = false
	local hiddenfling = false
	local flingMode = 1
	local currentInput = ""
	local processedPlayers = {}
	local fpdProtectionEnabled = false
	local wasFlingActiveBeforeFPD = false
	local oldNewIndex = nil
	local flingSwitch

	local MODE_NAMES = {
		[1] = "1: SkidFling",
		[2] = "2: shhhlol",
		[3] = "3: yeet",
		[4] = "4: clickFling",
	}

	local function parseSearchTerms(input)
		local terms = {}
		for term in string.gmatch(input, "([^,]+)") do
			term = string.match(term, "^%s*(.-)%s*$")
			if term ~= "" then table.insert(terms, term) end
		end
		return terms
	end

	local function playerMatchesTerms(player, terms)
		local pName = string.lower(player.Name)
		local dName = player.DisplayName and string.lower(player.DisplayName) or ""
		for _, term in ipairs(terms) do
			if string.find(pName, term, 1, true) or string.find(dName, term, 1, true) then
				return true
			end
		end
		return false
	end

	local function isNonFriend(player)
		local ok, isFriend = pcall(function() return player:IsFriendsWith(LocalPlayer.UserId) end)
		return not (ok and isFriend)
	end

	local function isMassInput(input)
		return input == "all" or input == "nonfriends"
	end

	local function sortPlayers(list)
		table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
		return list
	end

	local function getTargets(input)
		local out = {}
		input = string.lower(input or "")
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				if input == "all" then
					table.insert(out, plr)
				elseif input == "nonfriends" and isNonFriend(plr) then
					table.insert(out, plr)
				elseif not isMassInput(input) and playerMatchesTerms(plr, parseSearchTerms(input)) then
					table.insert(out, plr)
				end
			end
		end
		if isMassInput(input) then sortPlayers(out) end
		return out
	end

	local function chooseTargetPart(rootPart, head)
		if rootPart and head and (rootPart.Position - head.Position).Magnitude > 5 then
			return head
		end
		return rootPart or head
	end

	local PREDICT = { PingScale = 1.0, MaxLeadTime = 0.4, MaxLead = 25 }
	local function predictPosition(part)
		local pos, vel = part.Position, part.AssemblyLinearVelocity
		if not (vel.Magnitude < 1000) then return pos end
		local ping = math.clamp(LocalPlayer:GetNetworkPing() * PREDICT.PingScale, 0, PREDICT.MaxLeadTime)
		local flat = Vector3.new(vel.X, 0, vel.Z) * ping
		if flat.Magnitude > PREDICT.MaxLead then flat = flat.Unit * PREDICT.MaxLead end
		local dy = 0
		if math.abs(vel.Y) > 2 then
			dy = math.clamp(vel.Y * ping - 0.5 * Workspace.Gravity * ping * ping, -PREDICT.MaxLead, PREDICT.MaxLead)
		end
		return pos + flat + Vector3.new(0, dy, 0)
	end

	local function returnToOldPos(character, humanoid, root)
		local oldPos = getgenv().OldPos
		if not oldPos then return end
		local deadline = os.clock() + 2
		repeat
			if not (root and root.Parent) then break end
			root.CFrame = oldPos * CFrame.new(0, 0.5, 0)
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			for _, x in ipairs(character:GetDescendants()) do
				if x:IsA("BasePart") then
					x.AssemblyLinearVelocity = Vector3.zero
					x.AssemblyAngularVelocity = Vector3.zero
				end
			end
			nativeTask.wait()
		until not flingActive or (root.Position - oldPos.Position).Magnitude < 25 or os.clock() > deadline
	end

	local function SkidFling(targetPlayer, duration)
		local char = LocalPlayer.Character
		local hum  = char and char:FindFirstChildOfClass("Humanoid")
		local root = hum and hum.RootPart
		local tChar = targetPlayer.Character
		local tHum  = tChar and tChar:FindFirstChildOfClass("Humanoid")
		local tRoot = tHum and tHum.RootPart
		local tHead = tChar and tChar:FindFirstChild("Head")
		if not (char and hum and root and tChar and tHum) then return end

		if root.AssemblyLinearVelocity.Magnitude < 50 then getgenv().OldPos = root.CFrame end
		local prevHeight = Workspace.FallenPartsDestroyHeight
		Workspace.FallenPartsDestroyHeight = 0 / 0

		local bv = Instance.new("BodyVelocity")
		bv.Name = "EpixVel"
		bv.Velocity = Vector3.new(9e8, 9e8, 9e8)
		bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		bv.Parent = root

		hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		local targetPart = chooseTargetPart(tRoot, tHead)
		local deadline = os.clock() + (duration or 2)
		local angle = 0

		while flingActive and runtime.Alive and targetPart and targetPart.Parent == tChar and os.clock() < deadline do
			angle += 100
			local cf = CFrame.new(targetPart.Position) * CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(angle), 0, 0)
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7)
			root.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
			if targetPart.AssemblyLinearVelocity.Magnitude > 500 or tHum.Sit then break end
			nativeTask.wait()
		end

		bv:Destroy()
		hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
		returnToOldPos(char, hum, root)
		Workspace.FallenPartsDestroyHeight = prevHeight
	end

	local function shhhlol(targetPlayer, duration)
		local char = LocalPlayer.Character
		local hum  = char and char:FindFirstChildOfClass("Humanoid")
		local root = hum and hum.RootPart
		local tChar = targetPlayer.Character
		local tHum  = tChar and tChar:FindFirstChildOfClass("Humanoid")
		local tRoot = tHum and tHum.RootPart
		local tHead = tChar and tChar:FindFirstChild("Head")
		if not (char and hum and root and tChar and tHum) then return end

		if root.AssemblyLinearVelocity.Magnitude < 50 then getgenv().OldPos = root.CFrame end
		local prevHeight = Workspace.FallenPartsDestroyHeight
		Workspace.FallenPartsDestroyHeight = 0 / 0

		local targetPart = chooseTargetPart(tRoot, tHead)
		local deadline = os.clock() + (duration or 0.6)
		while flingActive and runtime.Alive and targetPart and targetPart.Parent == tChar and os.clock() < deadline do
			local flip = math.random(1, 2) == 1 and 0 or math.pi
			root.CFrame = CFrame.new(targetPart.Position) * CFrame.Angles(flip, flip, flip)
			root.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8)
			if targetPart.AssemblyLinearVelocity.Magnitude > 1000 or hum.Health <= 0 then break end
			nativeTask.wait()
		end

		returnToOldPos(char, hum, root)
		Workspace.FallenPartsDestroyHeight = prevHeight
	end

	local function yeet(targetPlayer, duration)
		local char = LocalPlayer.Character
		local hum  = char and char:FindFirstChildOfClass("Humanoid")
		local root = hum and hum.RootPart
		local tRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not (char and hum and root and tRoot) then return end

		if root.AssemblyLinearVelocity.Magnitude < 50 then getgenv().OldPos = root.CFrame end
		local prevHeight = Workspace.FallenPartsDestroyHeight
		Workspace.FallenPartsDestroyHeight = 0 / 0

		local thrust = Instance.new("BodyThrust")
		thrust.Name = "YeetForce"
		thrust.Force = Vector3.new(9999, 9999, 9999)
		thrust.Parent = root

		local deadline = os.clock() + (duration or 3)
		while flingActive and runtime.Alive and tRoot.Parent and os.clock() < deadline do
			root.CFrame = CFrame.new(predictPosition(tRoot))
			thrust.Location = tRoot.Position
			RS.Heartbeat:Wait()
		end

		thrust:Destroy()
		returnToOldPos(char, hum, root)
		Workspace.FallenPartsDestroyHeight = prevHeight
	end

	local function clickFling(targetPlayer, duration)
		local char = LocalPlayer.Character
		local hum  = char and char:FindFirstChildOfClass("Humanoid")
		local root = hum and hum.RootPart
		local tRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not (char and hum and root and tRoot) then return end

		if root.AssemblyLinearVelocity.Magnitude < 50 then getgenv().OldPos = root.CFrame end
		local oldPos = getgenv().OldPos
		local prevHeight = Workspace.FallenPartsDestroyHeight
		Workspace.FallenPartsDestroyHeight = 0 / 0

		local deadline = os.clock() + (duration or 5)
		while flingActive and runtime.Alive and tRoot.Parent and os.clock() < deadline do
			root.CFrame = CFrame.new(predictPosition(tRoot) - Vector3.new(0, 2, 0))
			root.AssemblyLinearVelocity = Vector3.new(0, 1e6, 0)
			if tRoot.AssemblyLinearVelocity.Magnitude >= 1000 then break end
			RS.Heartbeat:Wait()
		end

		if root.Parent and oldPos then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = oldPos * CFrame.new(0, 0.5, 0)
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
		Workspace.FallenPartsDestroyHeight = prevHeight
	end

	local FLING_MODES = { SkidFling, shhhlol, yeet, clickFling }

	local function flingLoop()
		while flingActive and runtime.Alive do
			local targets = {}
			for plr in pairs(processedPlayers) do
				if plr.Parent == Players and plr.Character then
					table.insert(targets, plr)
				end
			end
			if isMassInput(currentInput) then sortPlayers(targets) end
			for _, plr in ipairs(targets) do
				if not flingActive or not runtime.Alive then break end
				statusLabel.Text = "Status: Flinging " .. plr.Name
				local fn = FLING_MODES[flingMode]
				if fn then pcall(fn, plr, isMassInput(currentInput) and 1.5 or nil) end
			end
			nativeTask.wait(0.1)
		end
		statusLabel.Text = "Status: Stopped"
	end

	local function toggleFPDProtection()
		fpdProtectionEnabled = not fpdProtectionEnabled
		if fpdProtectionEnabled then
			wasFlingActiveBeforeFPD = flingActive
			flingActive = false
			if flingSwitch then flingSwitch:Set(false) end
			Workspace.FallenPartsDestroyHeight = 0 / 0
			pcall(function()
				if getrawmetatable and setreadonly then
					local mt = getrawmetatable(Workspace)
					oldNewIndex = mt.__newindex
					setreadonly(mt, false)
					mt.__newindex = function(t, k, v)
						if k == "FallenPartsDestroyHeight" then
							rawset(t, k, 0 / 0)
							return
						end
						return oldNewIndex(t, k, v)
					end
					setreadonly(mt, true)
				end
			end)
			statusLabel.Text = "Status: FPD Protection Active"
			notify("FPD Protection", "Enabled")
		else
			pcall(function()
				if oldNewIndex and getrawmetatable and setreadonly then
					local mt = getrawmetatable(Workspace)
					setreadonly(mt, false)
					mt.__newindex = oldNewIndex
					setreadonly(mt, true)
				end
			end)
			statusLabel.Text = "Status: FPD Protection Off"
			notify("FPD Protection", "Disabled")
			if wasFlingActiveBeforeFPD then
				flingActive = true
				if flingSwitch then flingSwitch:Set(true) end
				runtime:Spawn(flingLoop)
			end
		end
	end

	v50Folder:AddTextBox("nickname, all, nonfriends or ;fpd", function(text)
		local lower = string.lower(text)
		if lower == ";fpd" then
			toggleFPDProtection()
			return
		end
		currentInput = lower
		if flingActive then
			processedPlayers = {}
			for _, plr in ipairs(getTargets(currentInput)) do
				processedPlayers[plr] = true
			end
		end
	end, { clear = false })

	local modeDropdown = v50Folder:AddDropdown("Fling mode (1: Skid)", function(choice)
		for idx, label in pairs(MODE_NAMES) do
			if label == choice then flingMode = idx break end
		end
	end)
	for i = 1, #MODE_NAMES do modeDropdown:Add(MODE_NAMES[i]) end

	flingSwitch = v50Folder:AddSwitch("Fling Players", function(on)
		if fpdProtectionEnabled then
			flingActive = false
			statusLabel.Text = "Status: Locked by FPD Protection"
			return
		end
		flingActive = on
		if on then
			local targets = getTargets(currentInput)
			if #targets == 0 then
				flingActive = false
				statusLabel.Text = "Status: No players found!"
				return
			end
			processedPlayers = {}
			for _, plr in ipairs(targets) do processedPlayers[plr] = true end
			runtime:Spawn(flingLoop)
		else
			processedPlayers = {}
			statusLabel.Text = "Status: Stopped"
		end
	end)

	v50Folder:AddSwitch("Touch Fling", function(on)
		hiddenfling = on
		if on then
			runtime:Spawn(function()
				local movel = 0.1
				while hiddenfling and runtime.Alive do
					RS.Heartbeat:Wait()
					local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
					if hrp then
						local vel = hrp.AssemblyLinearVelocity
						hrp.AssemblyLinearVelocity = vel * 1e35 + Vector3.new(0, 1e35, 0)
						RS.RenderStepped:Wait()
						if hrp.Parent then hrp.AssemblyLinearVelocity = vel end
						RS.Stepped:Wait()
						if hrp.Parent then
							hrp.AssemblyLinearVelocity = vel + Vector3.new(0, movel, 0)
							movel = -movel
						end
					end
				end
			end)
		end
	end)

	v50Folder:AddButton("Punch Fling (External)", function()
		runtime:Spawn(function()
			local body = httpGetRaw("https://github.com/sovetskii-shashlik/Test/raw/main/PunchFling")
			local chunk = body and loadstring(body)
			local ok = chunk and pcall(chunk)
			if not ok then statusLabel.Text = "Status: PunchFling failed" end
		end)
	end)

	v50Folder:AddButton("Toggle FPD Protection", toggleFPDProtection)

	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local roleCache = {}

	local function ingestFlingRoles(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = info.Role
				found = true
			end
		end
		if found then roleCache = map end
	end

	local function fetchFlingRoles()
		local fn = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
		if fn and fn:IsA("RemoteFunction") then
			local ok, data = pcall(function() return fn:InvokeServer() end)
			if ok then ingestFlingRoles(data) end
		end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestFlingRoles)
		end
	end

	local function findPlayerByRole(targetRole)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local r = roleCache[plr.Name]
				local char = plr.Character
				local bp = plr:FindFirstChildOfClass("Backpack")
				if targetRole == "Murderer" then
					if r == "Murderer"
						or (char and char:FindFirstChild("Knife"))
						or (bp and bp:FindFirstChild("Knife")) then
						return plr
					end
				elseif targetRole == "Sheriff" then
					if r == "Sheriff" or r == "Hero"
						or (char and char:FindFirstChild("Gun"))
						or (bp and bp:FindFirstChild("Gun")) then
						return plr
					end
				end
			end
		end
		return nil
	end

	local function flingRoleOnce(targetRole)
		if fpdProtectionEnabled then
			statusLabel.Text = "Status: Locked by FPD Protection"
			return
		end
		runtime:Spawn(function()
			fetchFlingRoles()
			local target = findPlayerByRole(targetRole)
			if not target then
				statusLabel.Text = "Status: " .. targetRole .. " not found!"
				notify("Fling " .. targetRole, "Not found", 2)
				return
			end

			local wasActive = flingActive
			flingActive = true
			statusLabel.Text = "Status: Flinging " .. targetRole .. " (" .. target.Name .. ")"

			local fn = FLING_MODES[flingMode]
			if fn then
				pcall(fn, target, 2.5)
			end

			if not wasActive then
				flingActive = false
				statusLabel.Text = "Status: Done (" .. targetRole .. ")"
			end
		end)
	end

	local roleFlingRow = v50Folder:AddHorizontalAlignment()
	roleFlingRow:AddButton("Fling Murder", function()
		flingRoleOnce("Murderer")
	end)
	roleFlingRow:AddButton("Fling Sheriff", function()
		flingRoleOnce("Sheriff")
	end)

	runtime:Connect(Players.PlayerAdded, function(plr)
		if flingActive and currentInput ~= "" then
			for _, t in ipairs(getTargets(currentInput)) do
				if t == plr then processedPlayers[plr] = true end
			end
		end
	end)

	local physFolder = Fling:AddFolder("Protections & Physics")

	local noclipEnabled = false
	physFolder:AddSwitch("Noclip", function(on) noclipEnabled = on end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Stepped:Wait()
			if noclipEnabled and LocalPlayer.Character then
				for _, p in ipairs(LocalPlayer.Character:GetDescendants()) do
					if p:IsA("BasePart") then p.CanCollide = false end
				end
			end
		end
	end)

	local antiKillEnabled = false
	physFolder:AddSwitch("Anti Kill Parts", function(on) antiKillEnabled = on end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if antiKillEnabled and LocalPlayer.Character then
				local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					for _, part in ipairs(Workspace:GetPartBoundsInRadius(hrp.Position, 10)) do
						part.CanTouch = false
					end
				end
			end
		end
	end)

	local antiTornadoEnabled = false
	local MOVER_CLASSES = {
		"BodyVelocity", "BodyGyro", "BodyPosition", "BodyAngularVelocity",
		"VectorForce", "LineForce", "Torque", "RocketPropulsion", "AlignPosition", "AlignOrientation",
	}
	physFolder:AddSwitch("Anti Tornado", function(on) antiTornadoEnabled = on end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if antiTornadoEnabled and LocalPlayer.Character then
				for _, inst in ipairs(LocalPlayer.Character:GetDescendants()) do
					for _, cls in ipairs(MOVER_CLASSES) do
						if inst:IsA(cls) then pcall(function() inst:Destroy() end) end
					end
				end
			end
		end
	end)

	local antiFlyerEnabled = false
	physFolder:AddSwitch("Magnitude Anti-Flyer", function(on) antiFlyerEnabled = on end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if antiFlyerEnabled and LocalPlayer.Character then
				local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { LocalPlayer.Character }
					local hit = Workspace:Raycast(hrp.Position, Vector3.new(0, -20, 0), params)
					if hit then
						hrp.CFrame = CFrame.new(hrp.Position.X, hit.Position.Y + 3, hrp.Position.Z) * (hrp.CFrame - hrp.Position)
					end
				end
			end
		end
	end)

	local antiRagdollEnabled = false
	physFolder:AddSwitch("Anti Ragdoll", function(on) antiRagdollEnabled = on end)
	runtime:Connect(RS.Heartbeat, function()
		if antiRagdollEnabled and LocalPlayer.Character then
			local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.PlatformStand = false
				local st = hum:GetState()
				if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll then
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end
			end
		end
	end)

	local antiSitEnabled = false
	physFolder:AddSwitch("Anti Sit", function(on)
		antiSitEnabled = on
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Seated, not on)
			if on then hum.Sit = false end
		end
	end)

	local function applyDensity(density)
		local char = LocalPlayer.Character
		if not char then return end
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0.5)
			end
		end
	end
	physFolder:AddSwitch("Strength (Density 100)", function(on) applyDensity(on and 100 or 0.7) end)
	physFolder:AddSwitch("Lightness (Density 0.001)", function(on) applyDensity(on and 0.001 or 0.7) end)

	local bigGravity = false
	physFolder:AddSwitch("Big Gravity", function(on)
		bigGravity = on
		Workspace.Gravity = on and 1e12 or originalGravity
	end)

	local autoEquipEnabled = false
	local autoEquipToolName = nil
	physFolder:AddSwitch("Auto Equip Tool", function(on)
		autoEquipEnabled = on
		if on then
			local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Tool")
			autoEquipToolName = tool and tool.Name or nil
		else
			autoEquipToolName = nil
		end
	end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Heartbeat:Wait()
			if autoEquipEnabled and autoEquipToolName and LocalPlayer.Character then
				local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				local bp  = LocalPlayer:FindFirstChild("Backpack")
				if hum and bp and not LocalPlayer.Character:FindFirstChild(autoEquipToolName) then
					local tool = bp:FindFirstChild(autoEquipToolName)
					if tool then hum:EquipTool(tool) end
				end
			end
		end
	end)

	runtime:Spawn(function()
		while runtime.Alive do
			nativeTask.wait(0.15)
			local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local spd = math.floor(hrp.AssemblyLinearVelocity.Magnitude)
				speedLabel.Text = "Speed: " .. spd .. " studs/s"
			else
				speedLabel.Text = "Speed: N/A"
			end
		end
	end)

	runtime:AddCleanup(function()
		flingActive = false
		hiddenfling = false
		Workspace.Gravity = originalGravity
		Workspace.FallenPartsDestroyHeight = originalDestroyHeight
	end)
end)

--========================================================--
--                   SPECTATE        --
--========================================================--
guarded(Spectate, "Spectate", function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer       = Players.LocalPlayer

	local cfg = {
		autoNext      = false,
		skipDead      = true,
		autoMurderer  = false,
	}
	local target
	local entries = {}
	local notice, noticeUntil = "", 0

	local function humanoidOf(plr)
		local char = plr and plr.Character
		return char and char:FindFirstChildOfClass("Humanoid"), char
	end

	local function isAlive(plr)
		local hum = humanoidOf(plr)
		return hum ~= nil and hum.Health > 0
	end

	local function setNotice(text)
		notice, noticeUntil = text, os.clock() + 3
	end

	local function playerList()
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then table.insert(list, plr) end
		end
		table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
		return list
	end

	local roleData = {}
	local function ingestRoles(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = {Role = info.Role}
				found = true
			end
		end
		if found then roleData = map end
	end

	local function fetchRoles()
		local fn = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
		if fn and fn:IsA("RemoteFunction") then
			local ok, data = pcall(function() return fn:InvokeServer() end)
			if ok then ingestRoles(data) end
		end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestRoles)
		end
	end

	local function getRole(plr)
		local info = roleData[plr.Name]
		if info then
			if info.Role == "Murderer" then return "Murderer" end
			if info.Role == "Sheriff" or info.Role == "Hero" then return "Sheriff" end
		end
		local char = plr.Character
		local bp = plr:FindFirstChildOfClass("Backpack")
		local function has(name)
			return (char and char:FindFirstChild(name)) or (bp and bp:FindFirstChild(name))
		end
		if has("Knife") then return "Murderer" end
		if has("Gun") then return "Sheriff" end
		return "Innocent"
	end

	local function findByRole(role)
		for _, plr in ipairs(playerList()) do
			if isAlive(plr) and getRole(plr) == role then return plr end
		end
	end

	local function findNearest()
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myRoot then return nil end
		local best, bestDist
		for _, plr in ipairs(playerList()) do
			local hum, char = humanoidOf(plr)
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and root then
				local d = (root.Position - myRoot.Position).Magnitude
				if not bestDist or d < bestDist then best, bestDist = plr, d end
			end
		end
		return best
	end

	local function labelOf(plr)
		return plr.DisplayName .. " (@" .. plr.Name .. ")"
	end

	local function applyCamera(subject)
		local cam = workspace.CurrentCamera
		if cam and subject then cam.CameraSubject = subject end
	end

	local function stop()
		target = nil
		local hum = humanoidOf(LocalPlayer)
		if hum then applyCamera(hum) end
	end

	local function spectate(plr)
		if not plr or plr == LocalPlayer or not plr.Parent then
			stop()
			return false
		end
		target = plr
		local hum = humanoidOf(plr)
		if hum then applyCamera(hum) end
		return true
	end

	local function cycle(step)
		local list = playerList()
		if #list == 0 then
			stop()
			setNotice("No other players")
			return
		end
		local idx = 0
		for i, plr in ipairs(list) do
			if plr == target then idx = i break end
		end
		for attempt = 1, #list do
			local nextIdx = ((idx - 1 + step * attempt) % #list) + 1
			local candidate = list[nextIdx]
			if not cfg.skipDead or isAlive(candidate) then
				spectate(candidate)
				return
			end
		end
		setNotice("No alive players")
	end

	local function refreshDropdown(dd)
		dd:Clear()
		table.clear(entries)
		for _, plr in ipairs(playerList()) do
			local label = labelOf(plr)
			entries[label] = plr
			dd:Add(label)
		end
	end

	local function followRole(role, label)
		fetchRoles()
		local plr = findByRole(role)
		if plr then
			spectate(plr)
		else
			setNotice("No alive " .. label)
		end
	end

	local statusLabel = Spectate:AddLabel("Spectating: off")
	local infoLabel   = Spectate:AddLabel("Role: --  |  HP: --  |  Distance: --")

	local dropdown = Spectate:AddDropdown("Select player", function(choice)
		local plr = entries[choice]
		if plr and plr.Parent then spectate(plr) else setNotice("Player left") end
	end)
	refreshDropdown(dropdown)

	runtime:Connect(Players.PlayerAdded, function() refreshDropdown(dropdown) end)
	runtime:Connect(Players.PlayerRemoving, function(plr)
		if plr == target then
			if cfg.autoNext then cycle(1) else stop() end
		end
		runtime:Defer(refreshDropdown, dropdown)
	end)

	local nav = Spectate:AddHorizontalAlignment()
	nav:AddButton("< Prev", function() cycle(-1) end)
	nav:AddButton("Next >", function() cycle(1) end)
	nav:AddButton("Stop", function()
		cfg.autoMurderer = false
		stop()
	end)

	local quick = Spectate:AddHorizontalAlignment()
	quick:AddButton("Murderer", function() followRole("Murderer", "murderer") end)
	quick:AddButton("Sheriff", function() followRole("Sheriff", "sheriff") end)
	quick:AddButton("Nearest", function()
		local plr = findNearest()
		if plr then spectate(plr) else setNotice("No alive players") end
	end)

	local opts = Spectate:AddFolder("Options")
	opts:AddSwitch("Auto-next when target dies or leaves", function(on) cfg.autoNext = on end)
	local skipSwitch = opts:AddSwitch("Skip dead players", function(on) cfg.skipDead = on end)
	skipSwitch:Set(true)
	opts:AddSwitch("Auto-spectate Murderer", function(on)
		cfg.autoMurderer = on
		if on then followRole("Murderer", "murderer") end
	end)

	opts:AddButton("Teleport to target", function()
		if not target then setNotice("No target selected") return end
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local _, tChar = humanoidOf(target)
		local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
		if myRoot and tRoot then
			myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, -3)
			myRoot.AssemblyLinearVelocity = Vector3.zero
		else
			setNotice("Cannot teleport right now")
		end
	end)

	opts:AddButton("Refresh player list", function() refreshDropdown(dropdown) end)

	runtime:Spawn(function()
		local lastRoleCheck = 0
		local lastStatus, lastInfo = "", ""
		while runtime.Alive do
			nativeTask.wait(0.2)
			local now = os.clock()

			if (target or cfg.autoMurderer) and now - lastRoleCheck >= 2 then
				lastRoleCheck = now
				fetchRoles()
			end

			if cfg.autoMurderer and (not target or not isAlive(target) or getRole(target) ~= "Murderer") then
				local murd = findByRole("Murderer")
				if murd and murd ~= target then spectate(murd) end
			end

			if target then
				if not target.Parent then
					if cfg.autoNext then cycle(1) else stop() end
				else
					local hum, char = humanoidOf(target)
					if hum then
						local cam = workspace.CurrentCamera
						if cam and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
						if cfg.autoNext and hum.Health <= 0 then
							cycle(1)
						end
					end

					if target then
						local myChar = LocalPlayer.Character
						local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
						local tRoot  = char and char:FindFirstChild("HumanoidRootPart")
						local dist   = (myRoot and tRoot) and (math.floor((tRoot.Position - myRoot.Position).Magnitude) .. "m") or "--"
						local hp     = hum and (math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)) or "--"
						local role   = (hum and hum.Health <= 0) and "Dead" or getRole(target)

						local status = "Spectating: " .. target.DisplayName .. " (@" .. target.Name .. ")"
						local info   = "Role: " .. role .. "  |  HP: " .. hp .. "  |  Distance: " .. dist
						if status ~= lastStatus then lastStatus = status statusLabel.Text = status end
						if info ~= lastInfo then lastInfo = info infoLabel.Text = info end
					end
				end
			else
				local status = (now < noticeUntil) and notice or "Spectating: off"
				local info   = "Role: --  |  HP: --  |  Distance: --"
				if status ~= lastStatus then lastStatus = status statusLabel.Text = status end
				if info ~= lastInfo then lastInfo = info infoLabel.Text = info end
			end
		end
	end)

	runtime:AddCleanup(stop)
end)

--========================================================--
--                     MAIN            --
--========================================================--
guarded(Main, "Main", function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer       = Players.LocalPlayer

	local roleData = {}
	local function ingestRoles(data)
		if type(data) ~= "table" then return end
		local map, found = {}, false
		for key, info in pairs(data) do
			if type(info) == "table" and type(info.Role) == "string" then
				local name = (typeof(key) == "Instance") and key.Name or tostring(key)
				map[name] = {Role = info.Role}
				found = true
			end
		end
		if found then roleData = map end
	end

	local function fetchRoles()
		local fn = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
		if fn and fn:IsA("RemoteFunction") then
			local ok, data = pcall(function() return fn:InvokeServer() end)
			if ok then ingestRoles(data) end
		end
	end

	do
		local ev = ReplicatedStorage:FindFirstChild("PlayerDataChanged", true)
		if ev and ev:IsA("RemoteEvent") then
			runtime:Connect(ev.OnClientEvent, ingestRoles)
		end
	end

	local function getRole(plr)
		local info = roleData[plr.Name]
		if info then
			if info.Role == "Murderer" then return "Murderer" end
			if info.Role == "Sheriff" or info.Role == "Hero" then return "Sheriff" end
		end
		local char = plr.Character
		local bp = plr:FindFirstChildOfClass("Backpack")
		local function has(name)
			return (char and char:FindFirstChild(name)) or (bp and bp:FindFirstChild(name))
		end
		if has("Knife") then return "Murderer" end
		if has("Gun") then return "Sheriff" end
		return "Innocent"
	end

	local function findRoleName(role)
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and getRole(plr) == role then
				return plr.DisplayName .. " (@" .. plr.Name .. ")"
			end
		end
		return "--"
	end

	local function findGunDrop()
		local drop = workspace:FindFirstChild("GunDrop") or workspace:FindFirstChild("GunDrop", true)
		if drop and not drop:IsA("BasePart") then
			drop = drop:FindFirstChildWhichIsA("BasePart", true)
		end
		return drop
	end

	local round = Main:AddFolder("Round Info")
	local roleLabel     = round:AddLabel("Your role: --")
	local murdererLabel = round:AddLabel("Murderer: --")
	local sheriffLabel  = round:AddLabel("Sheriff: --")
	local aliveLabel    = round:AddLabel("Alive: --")
	local gunLabel      = round:AddLabel("Gun drop: no")

	runtime:Spawn(function()
		local lastFetch = 0
		while runtime.Alive do
			local now = os.clock()
			if now - lastFetch >= 2 then
				lastFetch = now
				fetchRoles()
			end
			local alive = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then alive = alive + 1 end
			end
			roleLabel.Text     = "Your role: " .. getRole(LocalPlayer)
			murdererLabel.Text = "Murderer: " .. findRoleName("Murderer")
			sheriffLabel.Text  = "Sheriff: " .. findRoleName("Sheriff")
			aliveLabel.Text    = "Alive: " .. alive .. "/" .. #Players:GetPlayers()
			gunLabel.Text      = "Gun drop: " .. (findGunDrop() and "YES" or "no")
			nativeTask.wait(0.5)
		end
	end)

	local function getRoot()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end

	local function teleportTo(cf)
		local root = getRoot()
		if root and cf then
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end

	local tp = Main:AddFolder("Teleports")

	local tpStatus = tp:AddLabel("Ready")
	local function setStatus(t) tpStatus.Text = t end

	local row = tp:AddHorizontalAlignment()
	row:AddButton("To Murderer", function()
		fetchRoles()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and getRole(plr) == "Murderer" then
				local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if r then teleportTo(r.CFrame * CFrame.new(0, 0, -4)) setStatus("TP to " .. plr.DisplayName) return end
			end
		end
		setStatus("Murderer not found")
	end)
	row:AddButton("To Sheriff", function()
		fetchRoles()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and getRole(plr) == "Sheriff" then
				local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if r then teleportTo(r.CFrame * CFrame.new(0, 0, -4)) setStatus("TP to " .. plr.DisplayName) return end
			end
		end
		setStatus("Sheriff not found")
	end)
	row:AddButton("To Gun Drop", function()
		local drop = findGunDrop()
		if drop then teleportTo(drop.CFrame + Vector3.new(0, 2, 0)) setStatus("TP to gun drop") else setStatus("No gun drop") end
	end)

	tp:AddButton("To Lobby", function()
		local spawn = workspace:FindFirstChild("SpawnLocation", true)
		if spawn and spawn:IsA("BasePart") then
			teleportTo(spawn.CFrame + Vector3.new(0, 4, 0))
			setStatus("TP to lobby")
		else
			local lobby = workspace:FindFirstChild("RegularLobby") or workspace:FindFirstChild("Lobby")
			local part = lobby and lobby:FindFirstChildWhichIsA("BasePart", true)
			if part then teleportTo(part.CFrame + Vector3.new(0, 5, 0)) setStatus("TP to lobby") else setStatus("Lobby not found") end
		end
	end)

	tp:AddButton("To Map", function()
		local container = workspace:FindFirstChild("CoinContainer", true)
		local coin = container and container:FindFirstChild("Coin_Server", true)
		if coin and coin:IsA("BasePart") then
			teleportTo(coin.CFrame + Vector3.new(0, 4, 0))
			setStatus("TP to map")
		else
			setStatus("No active round map")
		end
	end)

	local entries = {}
	local tpDropdown = tp:AddDropdown("TP to player", function(choice)
		local plr = entries[choice]
		local r = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if r then teleportTo(r.CFrame * CFrame.new(0, 0, -3)) setStatus("TP to " .. plr.DisplayName) else setStatus("Player unavailable") end
	end)
	local function refreshPlayers()
		tpDropdown:Clear()
		table.clear(entries)
		local list = Players:GetPlayers()
		table.sort(list, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
		for _, plr in ipairs(list) do
			if plr ~= LocalPlayer then
				local label = plr.DisplayName .. " (@" .. plr.Name .. ")"
				entries[label] = plr
				tpDropdown:Add(label)
			end
		end
	end
	refreshPlayers()
	runtime:Connect(Players.PlayerAdded, refreshPlayers)
	runtime:Connect(Players.PlayerRemoving, function() runtime:Defer(refreshPlayers) end)

	local chat = Main:AddFolder("Chat Utilities")
	local function sendChat(msg)
		pcall(function()
			local tcs = game:GetService("TextChatService")
			local channel = tcs:FindFirstChild("TextChannels") and tcs.TextChannels:FindFirstChild("RBXGeneral")
			if channel then channel:SendAsync(msg) return end
		end)
		pcall(function()
			local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
			local say = chatEvents and chatEvents:FindFirstChild("SayMessageRequest")
			if say then say:FireServer(msg, "All") end
		end)
	end

	chat:AddButton("Expose Murderer in chat", function()
		fetchRoles()
		for _, plr in ipairs(Players:GetPlayers()) do
			if getRole(plr) == "Murderer" then
				sendChat("Murderer is " .. plr.DisplayName .. " (@" .. plr.Name .. ")")
				return
			end
		end
	end)
	chat:AddButton("Expose Sheriff in chat", function()
		fetchRoles()
		for _, plr in ipairs(Players:GetPlayers()) do
			if getRole(plr) == "Sheriff" then
				sendChat("Sheriff is " .. plr.DisplayName .. " (@" .. plr.Name .. ")")
				return
			end
		end
	end)
end)

--========================================================--
--                 PLAYER               --
--========================================================--
guarded(Player, "Player", function()
	local LocalPlayer = Players.LocalPlayer

	local cfg = {
		walkSpeed  = 16,
		jumpPower  = 50,
		infJump    = false,
		noclip     = false,
		fly        = false,
		flySpeed   = 50,
		fullbright = false,
	}

	local function getChar() return LocalPlayer.Character end
	local function getHum()
		local c = getChar()
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function getRoot()
		local c = getChar()
		return c and c:FindFirstChild("HumanoidRootPart")
	end

	local moveFolder = Player:AddFolder("Movement")

	moveFolder:AddSlider("WalkSpeed", function(v)
		cfg.walkSpeed = v
		local hum = getHum()
		if hum then hum.WalkSpeed = v end
	end, {min = 16, max = 120})

	moveFolder:AddSlider("JumpPower", function(v)
		cfg.jumpPower = v
		local hum = getHum()
		if hum then
			hum.UseJumpPower = true
			hum.JumpPower = v
		end
	end, {min = 50, max = 200})

	moveFolder:AddSwitch("Infinite Jump", function(on) cfg.infJump = on end)
	runtime:Connect(UIS.JumpRequest, function()
		if cfg.infJump then
			local hum = getHum()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end
	end)

	moveFolder:AddSwitch("Noclip", function(on) cfg.noclip = on end)
	runtime:Spawn(function()
		while runtime.Alive do
			RS.Stepped:Wait()
			if cfg.noclip then
				local c = getChar()
				if c then
					for _, part in ipairs(c:GetDescendants()) do
						if part:IsA("BasePart") then part.CanCollide = false end
					end
				end
			end
		end
	end)

	local flyBV, flyBG
	local function stopFly()
		if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
		if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
	end
	runtime:AddCleanup(stopFly)

	moveFolder:AddSwitch("Fly", function(on)
		cfg.fly = on
		if not on then stopFly() end
	end)
	local flySpeedSlider = moveFolder:AddSlider("Fly Speed", function(v) cfg.flySpeed = v end, {min = 10, max = 200})
	flySpeedSlider:Set(21)

	runtime:Spawn(function()
		while runtime.Alive do
			RS.RenderStepped:Wait()
			if cfg.fly then
				local root = getRoot()
				local cam = workspace.CurrentCamera
				if root and cam then
					if not flyBV or flyBV.Parent ~= root then
						stopFly()
						flyBV = Instance.new("BodyVelocity")
						flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
						flyBV.Parent = root
						flyBG = Instance.new("BodyGyro")
						flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
						flyBG.P = 9e4
						flyBG.Parent = root
					end
					local dir = Vector3.zero
					if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
					if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
					if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
					if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
					if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.yAxis end
					if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.yAxis end
					flyBV.Velocity = (dir.Magnitude > 0 and dir.Unit or Vector3.zero) * cfg.flySpeed
					flyBG.CFrame = cam.CFrame
				end
			else
				stopFly()
			end
		end
	end)

	local charFolder = Player:AddFolder("Character")
	charFolder:AddButton("Reset Character", function()
		local hum = getHum()
		if hum then hum.Health = 0 end
	end)

	local lighting = game:GetService("Lighting")
	local savedLighting = {
		Brightness = lighting.Brightness,
		ClockTime = lighting.ClockTime,
		FogEnd = lighting.FogEnd,
		GlobalShadows = lighting.GlobalShadows,
		Ambient = lighting.Ambient,
	}
	charFolder:AddSwitch("Fullbright", function(on)
		cfg.fullbright = on
		if on then
			lighting.Brightness = 2
			lighting.ClockTime = 14
			lighting.FogEnd = 1e5
			lighting.GlobalShadows = false
			lighting.Ambient = Color3.new(1, 1, 1)
		else
			for k, v in pairs(savedLighting) do pcall(function() lighting[k] = v end) end
		end
	end)
	runtime:AddCleanup(function()
		if cfg.fullbright then
			for k, v in pairs(savedLighting) do pcall(function() lighting[k] = v end) end
		end
	end)

	runtime:Connect(LocalPlayer.CharacterAdded, function()
		stopFly()
	end)
end)

--========================================================--
--                        SETTING                         --
--========================================================--
guarded(Setting, "Setting", function()
	local LocalPlayer = Players.LocalPlayer

	local theme = Setting:AddFolder("Theme")
	local presetDropdown = theme:AddDropdown("Color preset", function(choice)
		local presets = {
			Purple = Color3.fromRGB(110, 50, 160),
			Red    = Color3.fromRGB(185, 45, 65),
			Blue   = Color3.fromRGB(45, 110, 210),
			Green  = Color3.fromRGB(45, 160, 100),
			Gold   = Color3.fromRGB(205, 155, 35),
			Pink   = Color3.fromRGB(205, 65, 155),
		}
		if presets[choice] then
			ui_options.main_color = presets[choice]
			setFloatingColor(presets[choice])
		end
	end)
	for _, name in ipairs({"Purple", "Red", "Blue", "Green", "Gold", "Pink"}) do
		presetDropdown:Add(name)
	end

	theme:AddLabel("Custom accent color")
	local picker = theme:AddColorPicker(function(color)
		ui_options.main_color = color
		setFloatingColor(color)
	end)
	picker:Set(ui_options.main_color)

	local privacy = Setting:AddFolder("Privacy")
	local redactor = library:CreatePrivacyRedactor(LocalPlayer, "IcestalHub")
	privacy:AddSwitch("Hide username & stats (Streamer mode)", function(on)
		redactor:SetEnabled(on)
	end)

	local uiFolder = Setting:AddFolder("UI")
	uiFolder:AddSwitch("Show floating toggle button", function(on)
		setFloatingVisible(on)
	end):Set(true)

	uiFolder:AddButton("Destroy UI", function()
		library:Destroy()
	end)

	Setting:AddLabel(HUB_NAME .. " v" .. HUB_VERSION)
	Setting:AddLabel("Press RightShift (or the floating button) to toggle the menu.")
end)

Home:Show()
