repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local localPlayer = Players.LocalPlayer
if not localPlayer then return end

local DISCORD_INVITE = "https://discord.gg/WRJ5RYpq6Z"
local TRACKER_URL = "https://proyectados-tracker.horarybrech.workers.dev/run"

-- Limpiar instancias anteriores
pcall(function()
	local hosts = { CoreGui, localPlayer:FindFirstChild("PlayerGui") }
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then table.insert(hosts, h) end
	end
	for _, host in ipairs(hosts) do
		for _, name in ipairs({"ProyectadosSelectorUI", "ProyectadosUnsupportedUI"}) do
			local old = host:FindFirstChild(name)
			if old then old:Destroy() end
		end
	end
end)

-- ==================== CATÁLOGO DE JUEGOS Y UIS ====================
local GAMES_CATALOG = {
	{
		Id = "muscle_legends",
		Name = "Muscle Legends",
		Category = "Simulator",
		UniverseId = 1268927906,
		Color = Color3.fromRGB(255, 150, 50),
		PlaceIds = { 3623096087 },
		Status = "Online",
		Versions = {
			{
				Label = "Nueva UI",
				Tag = "Key",
				Credits = "Made By Horarybrech",
				Description = "Versión principal actualizada con todas las funciones.",
				Url = "https://api.oybofficial.com/api/v1/loader/proyectados.lua"
			},
			{
				Label = "Old UI",
				Tag = "No Key",
				Credits = "Made By Horarybrech",
				Description = "Interfaz estilo Elirium para Muscle Legends.",
				Url = "https://cdn.luaprotect.dev/u/3dfb57/xtq1BhCktbNthgsA"
			}
		}
	},
	{
		Id = "mm2",
		Name = "Murder Mystery 2",
		Category = "Mystery",
		UniverseId = 66654135,
		Color = Color3.fromRGB(230, 60, 80),
		PlaceIds = { 142823291 },
		Status = "Online",
		Versions = {
			{
				Label = "Icestal Hub",
				Tag = "MM2",
				Credits = "Made By lidzd and Horarybrech",
				Description = "Script principal para Murder Mystery 2.",
				Url = "https://cdn.luaprotect.dev/u/3dfb57/M67znk6ZLMDlxXUp"
			}
		}
	}
}

-- ==================== REGISTRO DE EJECUCIONES ====================
local function getRequestFunc()
	return (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (syn and type(syn.request) == "function" and syn.request)
		or (fluxus and type(fluxus.request) == "function" and fluxus.request)
end

local function getExecutorName()
	local name = "Desconocido"
	local ok, res = pcall(function()
		if type(identifyexecutor) == "function" then
			return identifyexecutor()
		elseif type(getexecutorname) == "function" then
			return getexecutorname()
		end
		return nil
	end)
	if ok and type(res) == "string" and res ~= "" then
		name = res
	end
	return name
end

local function sendExecutionLog(supportedGame)
	task.spawn(function()
		local req = getRequestFunc()
		if not req or TRACKER_URL == "" then return end

		local okInfo, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		local gameName = okInfo and info and info.Name
			or (supportedGame and supportedGame.Name)

		local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

		pcall(req, {
			Url = TRACKER_URL,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({
				userId = localPlayer.UserId,
				displayName = localPlayer.DisplayName,
				username = localPlayer.Name,
				accountAge = localPlayer.AccountAge,
				platform = isMobile and "Mobile" or "PC",
				executor = getExecutorName(),
				gameName = gameName,
				gameId = game.GameId,
				placeId = game.PlaceId,
				playersCount = #Players:GetPlayers(),
				maxPlayers = Players.MaxPlayers
			})
		})
	end)
end

-- ==================== HELPERS DE UI ====================
local function New(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then inst.Parent = parent end
	return inst
end

local function Corner(r)
	return New("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function Stroke(color, thickness)
	return New("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function mountGui(g)
	local ok = pcall(function()
		g.Parent = (type(gethui) == "function" and gethui()) or CoreGui
	end)
	if not ok or not g.Parent then
		g.Parent = localPlayer:WaitForChild("PlayerGui")
	end
end

local function setBase(button, color)
	button:SetAttribute("Base", color)
	TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
end

local function addHover(button)
	button.AutoButtonColor = false
	button:SetAttribute("Base", button.BackgroundColor3)
	local function go(target, amount)
		local base = button:GetAttribute("Base")
		if typeof(base) ~= "Color3" then return end
		TweenService:Create(button, TweenInfo.new(0.12), {
			BackgroundColor3 = base:Lerp(target, amount)
		}):Play()
	end
	button.MouseEnter:Connect(function() go(Color3.new(1, 1, 1), 0.08) end)
	button.MouseLeave:Connect(function() go(Color3.new(1, 1, 1), 0) end)
	button.MouseButton1Down:Connect(function() go(Color3.new(0, 0, 0), 0.12) end)
	button.MouseButton1Up:Connect(function() go(Color3.new(1, 1, 1), 0.08) end)
end

local function httpGet(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and res ~= "" then return res end
	local req = getRequestFunc()
	if req then
		local ok2, r = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(r) == "table" and r.StatusCode == 200
			and type(r.Body) == "string" and r.Body ~= "" then
			return r.Body
		end
	end
	return nil
end

-- ==================== UTILIDADES ====================
local function safeCopy(text)
	local ok, done = pcall(function()
		local clip = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
		if type(clip) ~= "function" then return false end
		clip(tostring(text or ""))
		return true
	end)
	return ok and done == true
end

local function notify(title, text, duration)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 4
		})
	end)
end

local function isCurrentGame(entry)
	if entry.UniverseId and game.GameId == entry.UniverseId then
		return true
	end
	if entry.PlaceIds then
		for _, pid in ipairs(entry.PlaceIds) do
			if game.PlaceId == pid then
				return true
			end
		end
	end
	return false
end

local detectedGame = nil
for _, entry in ipairs(GAMES_CATALOG) do
	if isCurrentGame(entry) then
		detectedGame = entry
		break
	end
end

sendExecutionLog(detectedGame)

-- ==================== ICONOS Y BOTÓN DE DISCORD ====================
local function GameIcon(parent, entry, size, position)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = position or UDim2.new(),
		BackgroundColor3 = Color3.fromRGB(52, 44, 78),
		BorderSizePixel = 0,
		Parent = parent,
	}, { Corner(8) })

	-- La inicial queda visible si la miniatura no carga
	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = entry.Name:sub(1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = math.floor(size * 0.45),
		TextColor3 = Color3.fromRGB(245, 243, 252),
		Parent = holder,
	})

	New("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", entry.UniverseId),
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
		Parent = holder,
	}, { Corner(8) })

	return holder
end

local BLURPLE = Color3.fromRGB(88, 101, 242)

local function DiscordButton(parent, size, position, idleSubtitle, onClick)
	local button = New("TextButton", {
		Size = size,
		Position = position or UDim2.new(),
		BackgroundColor3 = BLURPLE,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	}, {
		Corner(10),
		Stroke(Color3.fromRGB(150, 160, 255), 1),
		New("UIGradient", {
			Rotation = 25,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 190, 255)),
		}),
	})
	addHover(button)

	local icon = New("Frame", {
		Size = UDim2.fromOffset(22, 20),
		Position = UDim2.new(0, 9, 0.5, -10),
		BackgroundTransparency = 1,
		Parent = button,
	})
	New("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.fromOffset(3, 10),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = icon,
	})
	local bubble = New("Frame", {
		Size = UDim2.fromOffset(22, 16),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = icon,
	}, { Corner(6) })
	for i = 0, 2 do
		New("Frame", {
			Size = UDim2.fromOffset(3, 3),
			Position = UDim2.fromOffset(4 + i * 6, 7),
			BackgroundColor3 = BLURPLE,
			BorderSizePixel = 0,
			Parent = bubble,
		}, { Corner(2) })
	end

	local function line(y, height, font, textSize)
		return New("TextLabel", {
			Size = UDim2.new(1, -44, 0, height),
			Position = UDim2.new(0, 39, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		})
	end
	local title = line(-14, 15, Enum.Font.GothamBold, 12)
	local subtitle = line(1, 13, Enum.Font.Gotham, 10)
	title.Text = "Join our Discord"
	subtitle.Text = idleSubtitle

	local clickId = 0
	button.MouseButton1Click:Connect(function()
		clickId += 1
		local thisClick = clickId
		local copied = safeCopy(DISCORD_INVITE)
		local shortLink = (DISCORD_INVITE:gsub("^https?://", ""))
		title.Text = copied and "Invite copied" or "Couldn't copy"
		subtitle.Text = copied and "Paste it in your browser" or shortLink
		if copied then setBase(button, Color3.fromRGB(46, 160, 105)) end
		if onClick then onClick(copied) end
		task.delay(2.5, function()
			if button.Parent and thisClick == clickId then
				title.Text = "Join our Discord"
				subtitle.Text = idleSubtitle
				setBase(button, BLURPLE)
			end
		end)
	end)

	return button
end

-- ==================== ANTILAG UNIVERSAL ====================
local ANTILAG_URL = "https://raw.githubusercontent.com/horarybrech/Hub/refs/heads/main/AntiLag"
local antiLagLoaded = false

local function AntiLagButton(parent, size, position)
	local GREEN = Color3.fromRGB(45, 235, 150)
	local DONE = Color3.fromRGB(150, 245, 190)
	local INK = Color3.fromRGB(6, 32, 24)

	local gradient = New("UIGradient", {
		Rotation = 15,
		Offset = Vector2.new(-0.35, 0),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(210, 255, 225)),
			ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 190, 255)),
		}),
	})
	local glow = Stroke(GREEN, 1)
	local button = New("TextButton", {
		Size = size,
		Position = position or UDim2.new(),
		BackgroundColor3 = antiLagLoaded and DONE or GREEN,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	}, { Corner(10), glow, gradient })
	addHover(button)

	local badge = New("TextLabel", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, 6, 0.5, -13),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Text = "⚡",
		TextSize = 15,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 225, 60),
		Parent = button,
	}, { Corner(13) })

	local function line(y, height, font, textSize)
		return New("TextLabel", {
			Size = UDim2.new(1, -44, 0, height),
			Position = UDim2.new(0, 39, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = button,
		})
	end
	local title = line(-14, 15, Enum.Font.GothamBlack, 13)
	local subtitle = line(1, 12, Enum.Font.GothamMedium, 10)

	local pulse = TweenService:Create(glow,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Thickness = 3, Transparency = 0.65 })
	local shine = TweenService:Create(gradient,
		TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Offset = Vector2.new(0.35, 0) })

	local function render(state)
		if state == "loaded" then
			pulse:Cancel()
			shine:Cancel()
			glow.Thickness, glow.Transparency = 1, 0
			gradient.Offset = Vector2.new()
			badge.Text = "✓"
			title.Text, subtitle.Text = "AntiLag ON", "Ready to play"
			setBase(button, DONE)
		elseif state == "loading" then
			title.Text, subtitle.Text = "Loading...", "Please wait"
		else
			title.Text, subtitle.Text = "BOOST FPS", "Load AntiLag"
			pulse:Play()
			shine:Play()
		end
	end
	render(antiLagLoaded and "loaded" or "idle")

	button.MouseButton1Click:Connect(function()
		if antiLagLoaded then
			notify("Proyectados Hub", "AntiLag is already loaded.", 3)
			return
		end
		antiLagLoaded = true
		render("loading")

		task.spawn(function()
			local source = httpGet(ANTILAG_URL)
			local fn = source and type(loadstring) == "function" and loadstring(source)
			local ok, err = false, "download or compile failed"
			if fn then ok, err = pcall(fn) end

			antiLagLoaded = ok
			if button.Parent then render(ok and "loaded" or "idle") end
			if not ok then
				warn("[Proyectados Selector] AntiLag:", err)
				notify("Proyectados Hub", "AntiLag failed to load. Check F9.", 4)
			end
		end)
	end)

	return button
end

-- ==================== MODAL JUEGO NO SOPORTADO + DISCORD ====================
local function showUnsupportedModal()
	local gui = New("ScreenGui", {
		Name = "ProyectadosUnsupportedUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
	})
	mountGui(gui)

	local bg = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local stroke = Stroke(Color3.fromRGB(122, 140, 255), 1.4)
	stroke.Transparency = 1

	local card = New("Frame", {
		Size = UDim2.fromOffset(370, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(13, 15, 24),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		Corner(18),
		stroke,
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 20),
			PaddingRight = UDim.new(0, 20),
			PaddingTop = UDim.new(0, 18),
			PaddingBottom = UDim.new(0, 16),
		}),
		New("UIListLayout", {
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- Escala para que la tarjeta quepa en pantallas pequeñas
	local camera = workspace.CurrentCamera
	if camera then
		local vp = camera.ViewportSize
		New("UIScale", { Scale = math.clamp(math.min(vp.X / 410, vp.Y / 400), 0.6, 1), Parent = card })
	end

	local function text(order, height, content, font, textSize, color, align)
		return New("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			Text = content,
			Font = font,
			TextSize = textSize,
			TextColor3 = color,
			TextXAlignment = align or Enum.TextXAlignment.Left,
			Parent = card,
		})
	end

	text(1, 18, "Game not supported", Enum.Font.GothamBlack, 15, Color3.fromRGB(240, 243, 255))
	text(2, 14, "This place isn't on our supported list yet.", Enum.Font.Gotham, 11, Color3.fromRGB(148, 156, 184))

	New("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = Color3.fromRGB(29, 33, 49),
		BorderSizePixel = 0,
		Parent = card,
	}, {
		Corner(8),
		New("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = string.format("placeId: %d  |  gameId: %d", game.PlaceId, game.GameId),
			Font = Enum.Font.Code,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(190, 198, 225),
		}),
	})

	New("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Color3.fromRGB(48, 54, 78),
		BorderSizePixel = 0,
		Parent = card,
	})

	text(5, 12, "Supported games", Enum.Font.GothamMedium, 10, Color3.fromRGB(148, 156, 184))

	local list = New("Frame", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 6) }),
	})

	for _, s in ipairs(GAMES_CATALOG) do
		local row = New("Frame", {
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundTransparency = 1,
			Parent = list,
		})
		GameIcon(row, s, 32)
		New("TextLabel", {
			Size = UDim2.new(1, -120, 1, 0),
			Position = UDim2.fromOffset(42, 0),
			BackgroundTransparency = 1,
			Text = s.Name,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(240, 243, 255),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		New("TextLabel", {
			Size = UDim2.new(0, 75, 1, 0),
			Position = UDim2.new(1, -75, 0, 0),
			BackgroundTransparency = 1,
			Text = s.Category or "Game",
			Font = Enum.Font.Gotham,
			TextSize = 10,
			TextColor3 = s.Color,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end

	local discordBtn = DiscordButton(card, UDim2.new(1, 0, 0, 44), nil,
		(DISCORD_INVITE:gsub("^https?://", "")))
	discordBtn.LayoutOrder = 8
	AntiLagButton(card, UDim2.new(1, 0, 0, 44)).LayoutOrder = 7

	text(9, 14, "ESC / Right-Click to close · auto-close in 8s", Enum.Font.Gotham, 10,
		Color3.fromRGB(115, 122, 150), Enum.TextXAlignment.Center)

	TweenService:Create(bg, TweenInfo.new(0.25), { BackgroundTransparency = 0.55 }):Play()
	TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 0 }):Play()

	local closing = false
	local inputConn
	local function closeUnsupported()
		if closing or not gui.Parent then return end
		closing = true
		if inputConn then inputConn:Disconnect() end
		TweenService:Create(bg, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = 1 }):Play()
		task.delay(0.22, function()
			if gui.Parent then gui:Destroy() end
		end)
	end

	inputConn = UserInputService.InputBegan:Connect(function(i, p)
		if p then return end
		if i.KeyCode == Enum.KeyCode.Escape or i.UserInputType == Enum.UserInputType.MouseButton2 then
			closeUnsupported()
		end
	end)

	task.delay(8, closeUnsupported)
end

if not detectedGame then
	showUnsupportedModal()
	return
end

-- ==================== SELECTOR DE UI (JUEGO SOPORTADO) ====================
local PALETTE = {
	Bg = Color3.fromRGB(13, 15, 24),
	Panel = Color3.fromRGB(20, 23, 35),
	Card = Color3.fromRGB(29, 33, 49),
	Accent = Color3.fromRGB(122, 140, 255),
	TextMain = Color3.fromRGB(240, 243, 255),
	TextSub = Color3.fromRGB(148, 156, 184),
	Stroke = Color3.fromRGB(48, 54, 78),
	Success = Color3.fromRGB(80, 228, 160),
	Error = Color3.fromRGB(255, 100, 112),
}
local WHITE = Color3.new(1, 1, 1)
local FAST = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local gui = New("ScreenGui", {
	Name = "ProyectadosSelectorUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
})
mountGui(gui)

local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

local mainStroke = Stroke(WHITE, 1.4)
local mainStrokeGrad = New("UIGradient", { Rotation = 35, Parent = mainStroke })

local main = New("Frame", {
	Name = "MainFrame",
	Size = UDim2.fromOffset(620, 360),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = PALETTE.Bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = true,
	Parent = gui,
}, { Corner(18), mainStroke })

local uiScale = New("UIScale", { Scale = 0, Parent = main })
local baseScale = 1
local camera = workspace.CurrentCamera
local function computeScale()
	if not camera then return 1 end
	local vp = camera.ViewportSize
	return math.clamp(math.min(vp.X / 660, vp.Y / 400), 0.55, 1)
end
baseScale = computeScale()
if camera then
	track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		baseScale = computeScale()
		if main.Visible then uiScale.Scale = baseScale end
	end))
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = PALETTE.TextMain,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	}
	for k, v in pairs(props) do base[k] = v end
	return New("TextLabel", base)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function makeDraggable(handle, target, getScale)
	local dragging, dragStart, startPos, moved = false, nil, nil, false
	handle.Active = true
	track(handle.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		dragging, moved, dragStart, startPos = true, false, input.Position, target.Position
		local c
		c = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				c:Disconnect()
			end
		end)
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement
			and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local d = input.Position - dragStart
		if d.Magnitude > 6 then moved = true end
		d = d / getScale()
		target.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end))
	return function() return moved end
end
local function mainScale() return uiScale.Scale end

-- Barra lateral
local sidebar = New("Frame", {
	Size = UDim2.fromOffset(196, 360),
	BackgroundColor3 = PALETTE.Panel,
	BorderSizePixel = 0,
	Parent = main,
}, { Corner(18) })

local brand = New("Frame", {
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	Parent = sidebar,
})
makeDraggable(brand, main, mainScale)

local avatar = New("ImageLabel", {
	Size = UDim2.fromOffset(32, 32),
	Position = UDim2.fromOffset(12, 9),
	BackgroundColor3 = PALETTE.Card,
	BorderSizePixel = 0,
	Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", localPlayer.UserId),
	Parent = brand,
}, { Corner(16) })
local avatarStroke = Stroke(PALETTE.Accent, 1.5)
avatarStroke.Parent = avatar

label(brand, {
	Size = UDim2.new(1, -60, 0, 17),
	Position = UDim2.fromOffset(52, 9),
	Text = "Proyectados Hub",
	Font = Enum.Font.GothamBlack,
	TextSize = 13,
})
label(brand, {
	Size = UDim2.new(1, -60, 0, 14),
	Position = UDim2.fromOffset(52, 27),
	Text = localPlayer.DisplayName,
	TextColor3 = PALETTE.TextSub,
	TextSize = 10,
})

local searchStroke = Stroke(PALETTE.Stroke, 1)
local searchBox = New("TextBox", {
	Size = UDim2.fromOffset(172, 30),
	Position = UDim2.fromOffset(12, 52),
	BackgroundColor3 = PALETTE.Bg,
	BorderSizePixel = 0,
	PlaceholderText = "Search game...",
	PlaceholderColor3 = PALETTE.TextSub,
	Text = "",
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = PALETTE.TextMain,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = sidebar,
}, { Corner(10), searchStroke, New("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })

local gameList = New("ScrollingFrame", {
	Size = UDim2.fromOffset(172, 174),
	Position = UDim2.fromOffset(12, 90),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = PALETTE.Accent,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = sidebar,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
})

local emptyLbl = label(sidebar, {
	Size = UDim2.fromOffset(172, 30),
	Position = UDim2.fromOffset(12, 96),
	Text = "No results",
	TextColor3 = PALETTE.TextSub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})

-- Portada
local hero = New("Frame", {
	Size = UDim2.fromOffset(408, 116),
	Position = UDim2.fromOffset(204, 8),
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = main,
}, { Corner(14) })
makeDraggable(hero, main, mainScale)
local heroGradient = New("UIGradient", { Rotation = 12, Parent = hero })

-- Arte grande y tenue del juego al fondo
local heroArt = New("ImageLabel", {
	Size = UDim2.fromOffset(190, 190),
	Position = UDim2.fromOffset(238, -36),
	BackgroundTransparency = 1,
	ImageTransparency = 0.72,
	Rotation = -10,
	Parent = hero,
}, { Corner(28) })

local heroIcon = New("Frame", {
	Size = UDim2.fromOffset(84, 84),
	Position = UDim2.fromOffset(16, 16),
	BackgroundTransparency = 1,
	ZIndex = 2,
	Parent = hero,
})

local heroTitle = label(hero, {
	Size = UDim2.fromOffset(240, 28),
	Position = UDim2.fromOffset(114, 20),
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
	TextScaled = true,
	ZIndex = 2,
})
New("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 14, Parent = heroTitle })

local heroSub = label(hero, {
	Size = UDim2.fromOffset(240, 16),
	Position = UDim2.fromOffset(114, 52),
	TextSize = 12,
	ZIndex = 2,
})

local heroBadge = label(hero, {
	Size = UDim2.fromOffset(122, 22),
	Position = UDim2.fromOffset(114, 76),
	BackgroundTransparency = 0.4,
	BackgroundColor3 = Color3.new(0, 0, 0),
	Text = "●  You're in this game",
	TextSize = 10,
	Font = Enum.Font.GothamBold,
	TextColor3 = PALETTE.Success,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 2,
})
Corner(11).Parent = heroBadge

local function windowButton(text, xOffset)
	local b = New("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, xOffset, 0, 8),
		BackgroundColor3 = PALETTE.Bg,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = PALETTE.TextMain,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		ZIndex = 3,
		Parent = hero,
	}, { Corner(14) })
	addHover(b)
	return b
end
local minBtn = windowButton("–", -70)
local closeBtn = windowButton("✕", -36)

-- Botón flotante al minimizar
local bubble = New("TextButton", {
	Size = UDim2.fromOffset(52, 52),
	Position = UDim2.new(0, 16, 0.4, 0),
	BackgroundColor3 = PALETTE.Panel,
	BorderSizePixel = 0,
	Text = "PH",
	TextColor3 = PALETTE.TextMain,
	Font = Enum.Font.GothamBlack,
	TextSize = 16,
	Visible = false,
	Parent = gui,
}, { Corner(26) })
local bubbleStroke = Stroke(PALETTE.Accent, 2)
bubbleStroke.Parent = bubble
local bubbleMoved = makeDraggable(bubble, bubble, function() return 1 end)

local versionsScroll = New("ScrollingFrame", {
	Size = UDim2.fromOffset(408, 188),
	Position = UDim2.fromOffset(204, 132),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PALETTE.Accent,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = main,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 1), PaddingLeft = UDim.new(0, 1) }),
})

local statusDot = New("Frame", {
	Size = UDim2.fromOffset(8, 8),
	Position = UDim2.fromOffset(208, 337),
	BackgroundColor3 = PALETTE.TextSub,
	BorderSizePixel = 0,
	Parent = main,
}, { Corner(4) })

local statusLbl = label(main, {
	Size = UDim2.fromOffset(232, 22),
	Position = UDim2.fromOffset(222, 330),
	Text = "Choose a version and press Load",
	TextColor3 = PALETTE.TextSub,
})

-- Barra de progreso (visible mientras descarga)
local progress = New("Frame", {
	Size = UDim2.fromOffset(408, 3),
	Position = UDim2.fromOffset(204, 324),
	BackgroundColor3 = PALETTE.Card,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Parent = main,
}, { Corner(2) })
local progressFill = New("Frame", {
	Size = UDim2.fromScale(0.3, 1),
	BackgroundColor3 = PALETTE.Accent,
	BorderSizePixel = 0,
	Parent = progress,
}, { Corner(2) })
local progressTween = TweenService:Create(progressFill,
	TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Position = UDim2.fromScale(0.7, 0) })

local function setStatus(text, color)
	statusLbl.Text = text
	statusLbl.TextColor3 = color or PALETTE.TextSub
	statusDot.BackgroundColor3 = color or PALETTE.TextSub
end

AntiLagButton(sidebar, UDim2.fromOffset(172, 36), UDim2.fromOffset(12, 272))

DiscordButton(sidebar, UDim2.fromOffset(172, 36), UDim2.fromOffset(12, 314),
	"Click to copy invite", function(copied)
		if copied then
			setStatus("Copied: " .. DISCORD_INVITE, PALETTE.Success)
		else
			setStatus("Copy manually: " .. DISCORD_INVITE, PALETTE.Error)
		end
	end)

-- El enlace al servidor solo se envía si el jugador pulsa este botón
local inviteBtn = New("TextButton", {
	Size = UDim2.fromOffset(146, 24),
	Position = UDim2.fromOffset(462, 329),
	BackgroundColor3 = PALETTE.Card,
	BorderSizePixel = 0,
	Text = "Invite staff to server",
	TextColor3 = PALETTE.TextMain,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	Parent = main,
}, { Corner(12), Stroke(PALETTE.Stroke, 1) })
addHover(inviteBtn)

local inviting = false
inviteBtn.MouseButton1Click:Connect(function()
	local req = getRequestFunc()
	if inviting or not req then return end
	inviting = true
	local ok, res = pcall(req, {
		Url = (TRACKER_URL:gsub("/run$", "/invite")),
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = HttpService:JSONEncode({
			username = localPlayer.Name,
			placeId = game.PlaceId,
			jobId = game.JobId
		})
	})
	local sent = ok and type(res) == "table" and res.StatusCode == 200
	inviting = sent
	setStatus(sent and "Staff invited to your server" or "Couldn't send invite",
		sent and PALETTE.Success or PALETTE.Error)
end)

-- ==================== LÓGICA ====================
local loading, closing = false, false
local loadButtons = {}
local gameButtons = {}

local function setLoading(state)
	loading = state
	progress.Visible = state
	if state then progressTween:Play() else progressTween:Cancel() end
	for _, b in ipairs(loadButtons) do
		if b.Parent then b.Text = state and "..." or "Load" end
	end
end

local function closeSelector(callback)
	if closing then return end
	closing = true
	for _, c in ipairs(connections) do c:Disconnect() end
	table.clear(connections)
	pcall(function()
		tween(uiScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }).Completed:Wait()
	end)
	pcall(function() gui:Destroy() end)
	if type(callback) == "function" then task.spawn(callback) end
end

local function launchVersion(gameEntry, versionEntry)
	if loading or closing then return end
	setLoading(true)
	local creditText = versionEntry.Credits and (" (" .. versionEntry.Credits .. ")") or ""
	setStatus(string.format("Downloading %s - %s...", gameEntry.Name, versionEntry.Label), PALETTE.Accent)

	task.spawn(function()
		local function fail(msg)
			setStatus(msg, PALETTE.Error)
			setLoading(false)
		end
		local source = httpGet(versionEntry.Url)
		if not source then return fail("Error: failed to fetch script.") end
		if type(loadstring) ~= "function" then
			return fail("Error: loadstring is not available in this executor.")
		end
		local fn, err = loadstring(source)
		if not fn then
			warn("[Proyectados Selector] Compile error:", err)
			return fail("Error: syntax error in remote script.")
		end

		notify("Proyectados Hub", string.format("%s - %s%s", gameEntry.Name, versionEntry.Label, creditText), 3)
		closeSelector(function()
			local ok, runErr = pcall(fn)
			if not ok then
				warn("[Proyectados Selector] Runtime error:", runErr)
				notify("Proyectados Hub", "The script errored while running. Check the console (F9).", 5)
			end
		end)
	end)
end

local function buildVersionCard(entry, ver, idx)
	local primary = idx == 1
	local card = New("Frame", {
		Size = UDim2.new(1, -8, 0, 88),
		BackgroundColor3 = PALETTE.Card,
		BorderSizePixel = 0,
		LayoutOrder = idx,
		Parent = versionsScroll,
	}, {
		Corner(14),
		Stroke(primary and entry.Color:Lerp(PALETTE.Card, 0.35) or PALETTE.Stroke, 1),
	})

	label(card, {
		Size = UDim2.new(1, -126, 0, 20),
		Position = UDim2.fromOffset(14, 9),
		Text = ver.Label,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	})
	label(card, {
		Size = UDim2.new(1, -126, 0, 28),
		Position = UDim2.fromOffset(14, 31),
		Text = ver.Description or "",
		TextColor3 = PALETTE.TextSub,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local creditX = 14
	if ver.Tag then
		local pill = label(card, {
			Size = UDim2.fromOffset(52, 16),
			Position = UDim2.fromOffset(14, 63),
			BackgroundTransparency = 0.8,
			BackgroundColor3 = entry.Color,
			Text = ver.Tag,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = entry.Color:Lerp(WHITE, 0.4),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Corner(8).Parent = pill
		creditX = 74
	end
	label(card, {
		Size = UDim2.new(1, -(creditX + 112), 0, 16),
		Position = UDim2.fromOffset(creditX, 63),
		Text = ver.Credits or "",
		TextColor3 = PALETTE.TextSub,
		TextSize = 10,
	})

	local loadBtn = New("TextButton", {
		Size = UDim2.fromOffset(88, 40),
		Position = UDim2.new(1, -100, 0.5, -20),
		BackgroundColor3 = primary and entry.Color or PALETTE.Stroke,
		BorderSizePixel = 0,
		Text = loading and "..." or "Load",
		TextColor3 = primary and PALETTE.Bg or PALETTE.TextMain,
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		Parent = card,
	}, { Corner(12) })
	addHover(loadBtn)
	table.insert(loadButtons, loadBtn)
	loadBtn.MouseButton1Click:Connect(function()
		launchVersion(entry, ver)
	end)
end

local function renderGame(entry)
	for _, item in ipairs(gameButtons) do
		local sel = item.Entry == entry
		setBase(item.Button, sel and PALETTE.Card or PALETTE.Panel)
		tween(item.Bar, FAST, { Size = UDim2.fromOffset(3, sel and 28 or 0) })
	end

	-- El color de toda la ventana sigue al juego elegido
	heroGradient.Color = ColorSequence.new(entry.Color:Lerp(PALETTE.Bg, 0.3), PALETTE.Panel)
	mainStrokeGrad.Color = ColorSequence.new(entry.Color, PALETTE.Stroke)
	tween(avatarStroke, FAST, { Color = entry.Color })
	tween(bubbleStroke, FAST, { Color = entry.Color })
	versionsScroll.ScrollBarImageColor3 = entry.Color
	versionsScroll.CanvasPosition = Vector2.zero
	progressFill.BackgroundColor3 = entry.Color

	heroArt.Image = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", entry.UniverseId)
	heroIcon:ClearAllChildren()
	GameIcon(heroIcon, entry, 84)
	heroTitle.Text = entry.Name
	heroSub.Text = string.format("%s, %s", entry.Category or "Game", entry.Status or "Online")
	heroBadge.Visible = detectedGame == entry

	for _, child in ipairs(versionsScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	table.clear(loadButtons)

	for idx, ver in ipairs(entry.Versions or {}) do
		buildVersionCard(entry, ver, idx)
	end
end

for idx, entry in ipairs(GAMES_CATALOG) do
	local btn = New("TextButton", {
		Name = entry.Id or entry.Name,
		Size = UDim2.new(1, -6, 0, 48),
		BackgroundColor3 = PALETTE.Panel,
		BorderSizePixel = 0,
		Text = "",
		LayoutOrder = detectedGame == entry and 0 or idx,
		Parent = gameList,
	}, { Corner(12) })
	addHover(btn)
	local bar = New("Frame", {
		Size = UDim2.fromOffset(3, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = entry.Color,
		BorderSizePixel = 0,
		Parent = btn,
	}, { Corner(2) })
	GameIcon(btn, entry, 36, UDim2.fromOffset(8, 6))
	label(btn, {
		Size = UDim2.new(1, -56, 0, 18),
		Position = UDim2.fromOffset(51, 7),
		Text = entry.Name,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	})
	local count = #(entry.Versions or {})
	label(btn, {
		Size = UDim2.new(1, -56, 0, 14),
		Position = UDim2.fromOffset(51, 26),
		Text = count == 1 and "1 version" or (count .. " versions"),
		TextColor3 = PALETTE.TextSub,
		TextSize = 10,
	})
	btn.MouseButton1Click:Connect(function() renderGame(entry) end)
	table.insert(gameButtons, { Entry = entry, Button = btn, Bar = bar, SearchName = entry.Name:lower() })
end

renderGame(detectedGame)

track(searchBox.Focused:Connect(function() tween(searchStroke, FAST, { Color = PALETTE.Accent }) end))
track(searchBox.FocusLost:Connect(function() tween(searchStroke, FAST, { Color = PALETTE.Stroke }) end))

track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower():match("^%s*(.-)%s*$")
	local visible = 0
	for _, item in ipairs(gameButtons) do
		local show = q == "" or item.SearchName:find(q, 1, true) ~= nil
		item.Button.Visible = show
		if show then visible += 1 end
	end
	emptyLbl.Visible = visible == 0
end))

local function showWindow(show)
	if closing then return end
	if show then
		bubble.Visible = false
		main.Visible = true
		tween(uiScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale })
	else
		tween(uiScale, FAST, { Scale = 0 }).Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not closing then
				main.Visible = false
				bubble.Visible = true
			end
		end)
	end
end

minBtn.MouseButton1Click:Connect(function() showWindow(false) end)
bubble.MouseButton1Click:Connect(function()
	if not bubbleMoved() then showWindow(true) end
end)
closeBtn.MouseButton1Click:Connect(function() closeSelector(nil) end)

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Escape then closeSelector(nil) end
end))

showWindow(true)
