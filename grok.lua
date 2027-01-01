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

-- ==================== CATÁLOGO DE JUEGOS ====================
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
	if ok and type(res) == "string" and res \~= "" then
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

local function Stroke(color, thickness, transparency)
	return New("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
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
	TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { BackgroundColor3 = color }):Play()
end

local function addHover(button, intensity)
	intensity = intensity or 0.08
	button.AutoButtonColor = false
	button:SetAttribute("Base", button.BackgroundColor3)
	local function go(target, amount)
		local base = button:GetAttribute("Base")
		if typeof(base) \~= "Color3" then return end
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			BackgroundColor3 = base:Lerp(target, amount)
		}):Play()
	end
	button.MouseEnter:Connect(function() go(Color3.new(1, 1, 1), intensity) end)
	button.MouseLeave:Connect(function() go(Color3.new(1, 1, 1), 0) end)
	button.MouseButton1Down:Connect(function() go(Color3.new(0, 0, 0), 0.14) end)
	button.MouseButton1Up:Connect(function() go(Color3.new(1, 1, 1), intensity) end)
end

local function httpGet(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and res \~= "" then return res end
	local req = getRequestFunc()
	if req then
		local ok2, r = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(r) == "table" and r.StatusCode == 200
			and type(r.Body) == "string" and r.Body \~= "" then
			return r.Body
		end
	end
	return nil
end

-- ==================== UTILIDADES ====================
local function safeCopy(text)
	local ok, done = pcall(function()
		local clip = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
		if type(clip) \~= "function" then return false end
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

-- ==================== ICONOS Y BOTONES ====================
local function GameIcon(parent, entry, size, position)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = position or UDim2.new(),
		BackgroundColor3 = Color3.fromRGB(40, 36, 58),
		BorderSizePixel = 0,
		Parent = parent,
	}, { Corner(math.floor(size * 0.22)) })

	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = entry.Name:sub(1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = math.floor(size * 0.42),
		TextColor3 = Color3.fromRGB(220, 215, 240),
		Parent = holder,
	})

	New("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", entry.UniverseId),
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
		Parent = holder,
	}, { Corner(math.floor(size * 0.22)) })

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
		Stroke(Color3.fromRGB(140, 155, 255), 1, 0.4),
	})
	addHover(button, 0.1)

	local icon = New("Frame", {
		Size = UDim2.fromOffset(22, 20),
		Position = UDim2.new(0, 10, 0.5, -10),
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
			Position = UDim2.new(0, 40, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		})
	end
	local title = line(-13, 15, Enum.Font.GothamBold, 12)
	local subtitle = line(2, 13, Enum.Font.Gotham, 10)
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

-- ==================== ANTILAG ====================
local ANTILAG_URL = "https://raw.githubusercontent.com/horarybrech/Hub/refs/heads/main/AntiLag"
local antiLagLoaded = false

local function AntiLagButton(parent, size, position)
	local GREEN = Color3.fromRGB(40, 200, 130)
	local DONE = Color3.fromRGB(70, 190, 140)
	local INK = Color3.fromRGB(8, 28, 22)

	local button = New("TextButton", {
		Size = size,
		Position = position or UDim2.new(),
		BackgroundColor3 = antiLagLoaded and DONE or GREEN,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	}, {
		Corner(10),
		Stroke(Color3.fromRGB(80, 255, 180), 1, 0.55),
	})
	addHover(button, 0.1)

	local badge = New("TextLabel", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, 7, 0.5, -13),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Text = "⚡",
		TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 220, 60),
		Parent = button,
	}, { Corner(13) })

	local function line(y, height, font, textSize)
		return New("TextLabel", {
			Size = UDim2.new(1, -44, 0, height),
			Position = UDim2.new(0, 40, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = button,
		})
	end
	local title = line(-13, 15, Enum.Font.GothamBold, 13)
	local subtitle = line(2, 12, Enum.Font.GothamMedium, 10)

	local function render(state)
		if state == "loaded" then
			badge.Text = "✓"
			title.Text, subtitle.Text = "AntiLag ON", "Ready to play"
			setBase(button, DONE)
		elseif state == "loading" then
			title.Text, subtitle.Text = "Loading...", "Please wait"
		else
			title.Text, subtitle.Text = "BOOST FPS", "Load AntiLag"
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

-- ==================== MODAL JUEGO NO SOPORTADO ====================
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

	local stroke = Stroke(Color3.fromRGB(145, 100, 255), 1.5, 1)

	local card = New("Frame", {
		Size = UDim2.fromOffset(380, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(18, 16, 28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		Corner(14),
		stroke,
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 22),
			PaddingRight = UDim.new(0, 22),
			PaddingTop = UDim.new(0, 20),
			PaddingBottom = UDim.new(0, 18),
		}),
		New("UIListLayout", {
			Padding = UDim.new(0, 11),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local camera = workspace.CurrentCamera
	if camera then
		local vp = camera.ViewportSize
		New("UIScale", { Scale = math.clamp(math.min(vp.X / 420, vp.Y / 420), 0.6, 1), Parent = card })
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

	text(1, 20, "Proyectados Hub", Enum.Font.GothamBlack, 16, Color3.fromRGB(245, 242, 255))
	text(2, 15, "This game is not supported yet", Enum.Font.GothamMedium, 12, Color3.fromRGB(160, 152, 185))

	New("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(28, 25, 42),
		BorderSizePixel = 0,
		Parent = card,
	}, {
		Corner(8),
		New("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = string.format("placeId: %d  ·  gameId: %d", game.PlaceId, game.GameId),
			Font = Enum.Font.Code,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(185, 175, 215),
		}),
	})

	New("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Color3.fromRGB(50, 44, 72),
		BorderSizePixel = 0,
		Parent = card,
	})

	text(5, 13, "SUPPORTED GAMES", Enum.Font.GothamBold, 10, Color3.fromRGB(130, 122, 160))

	local list = New("Frame", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 7) }),
	})

	for _, s in ipairs(GAMES_CATALOG) do
		local row = New("Frame", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = Color3.fromRGB(26, 23, 40),
			BorderSizePixel = 0,
			Parent = list,
		}, { Corner(9) })

		GameIcon(row, s, 28, UDim2.fromOffset(6, 4))
		New("TextLabel", {
			Size = UDim2.new(1, -115, 1, 0),
			Position = UDim2.fromOffset(42, 0),
			BackgroundTransparency = 1,
			Text = s.Name,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(230, 225, 245),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		New("TextLabel", {
			Size = UDim2.new(0, 70, 1, 0),
			Position = UDim2.new(1, -76, 0, 0),
			BackgroundTransparency = 1,
			Text = s.Category or "Game",
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(140, 132, 165),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end

	AntiLagButton(card, UDim2.new(1, 0, 0, 42)).LayoutOrder = 7
	local discordBtn = DiscordButton(card, UDim2.new(1, 0, 0, 42), nil,
		(DISCORD_INVITE:gsub("^https?://", "")))
	discordBtn.LayoutOrder = 8

	text(9, 14, "ESC / Right-Click to close  ·  auto-close in 8s", Enum.Font.Gotham, 10,
		Color3.fromRGB(110, 105, 135), Enum.TextXAlignment.Center)

	TweenService:Create(bg, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.5 }):Play()
	TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Back), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.28), { Transparency = 0 }):Play()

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

-- ==================== SELECTOR PRINCIPAL ====================
local PALETTE = {
	Bg          = Color3.fromRGB(14, 13, 22),
	Panel       = Color3.fromRGB(22, 20, 34),
	Card        = Color3.fromRGB(30, 27, 46),
	CardHover   = Color3.fromRGB(38, 34, 58),
	Accent      = Color3.fromRGB(168, 110, 255),
	AccentSoft  = Color3.fromRGB(130, 90, 220),
	TextMain    = Color3.fromRGB(245, 243, 255),
	TextSub     = Color3.fromRGB(155, 148, 180),
	Stroke      = Color3.fromRGB(55, 48, 80),
	Success     = Color3.fromRGB(80, 230, 145),
	Error       = Color3.fromRGB(255, 95, 110),
}

local TARGET_SIZE = UDim2.fromOffset(640, 380)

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

local main = New("Frame", {
	Name = "MainFrame",
	Size = UDim2.fromOffset(0, 0),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = PALETTE.Bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = true,
	Parent = gui,
}, {
	Corner(18),
	Stroke(PALETTE.Stroke, 1.5, 0.3),
})

local uiScale = New("UIScale", { Parent = main })
local camera = workspace.CurrentCamera
local function updateScale()
	if not camera then return end
	local vp = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(vp.X / 680, vp.Y / 420), 0.55, 1)
end
updateScale()
if camera then
	track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = PALETTE.TextMain,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	}
	for k, v in pairs(props) do base[k] = v end
	return New("TextLabel", base)
end

-- Drag
local dragging, dragStart, startPos = false, nil, nil
local function makeDragHandle(handle)
	handle.Active = true
	track(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			local c
			c = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					c:Disconnect()
				end
			end)
		end
	end))
end
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local d = (input.Position - dragStart) / uiScale.Scale
		main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end
end))

-- ==================== SIDEBAR ====================
local sidebar = New("Frame", {
	Size = UDim2.fromOffset(200, 380),
	BackgroundColor3 = PALETTE.Panel,
	BorderSizePixel = 0,
	Parent = main,
}, { Corner(18) })

-- Soft right edge
New("Frame", {
	Size = UDim2.new(0, 1, 1, 0),
	Position = UDim2.new(1, -1, 0, 0),
	BackgroundColor3 = Color3.fromRGB(45, 40, 65),
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
	Parent = sidebar,
})

local brand = New("Frame", {
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	Parent = sidebar,
})
makeDragHandle(brand)

label(brand, {
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.fromOffset(16, 0),
	Text = "Proyectados",
	Font = Enum.Font.GothamBlack,
	TextSize = 17,
	TextColor3 = PALETTE.TextMain,
})

-- Search
local searchBox = New("TextBox", {
	Size = UDim2.fromOffset(172, 32),
	Position = UDim2.fromOffset(14, 50),
	BackgroundColor3 = Color3.fromRGB(18, 16, 28),
	BorderSizePixel = 0,
	PlaceholderText = "Search games...",
	PlaceholderColor3 = Color3.fromRGB(110, 105, 135),
	Text = "",
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = PALETTE.TextMain,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = sidebar,
}, {
	Corner(9),
	Stroke(Color3.fromRGB(50, 45, 70), 1, 0.5),
	New("UIPadding", { PaddingLeft = UDim.new(0, 12) }),
})

local gameList = New("ScrollingFrame", {
	Size = UDim2.fromOffset(172, 188),
	Position = UDim2.fromOffset(14, 92),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PALETTE.Accent,
	ScrollBarImageTransparency = 0.4,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = sidebar,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 1) }),
})

local emptyLbl = label(sidebar, {
	Size = UDim2.fromOffset(172, 30),
	Position = UDim2.fromOffset(14, 100),
	Text = "No results found",
	TextColor3 = PALETTE.TextSub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})

-- ==================== HERO ====================
local hero = New("Frame", {
	Size = UDim2.fromOffset(420, 118),
	Position = UDim2.fromOffset(210, 12),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = main,
}, { Corner(14) })
makeDragHandle(hero)

local heroGradient = New("UIGradient", {
	Rotation = 18,
	Parent = hero,
})

local heroIcon = New("Frame", {
	Size = UDim2.fromOffset(82, 82),
	Position = UDim2.fromOffset(18, 18),
	BackgroundTransparency = 1,
	Parent = hero,
})

local heroTitle = label(hero, {
	Size = UDim2.fromOffset(270, 28),
	Position = UDim2.fromOffset(114, 24),
	Font = Enum.Font.GothamBlack,
	TextSize = 21,
})

local heroSub = label(hero, {
	Size = UDim2.fromOffset(280, 18),
	Position = UDim2.fromOffset(114, 54),
	TextSize = 13,
	TextColor3 = Color3.fromRGB(220, 215, 240),
})

local heroBadge = New("Frame", {
	Size = UDim2.fromOffset(118, 22),
	Position = UDim2.fromOffset(114, 78),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	Parent = hero,
}, { Corner(11) })

label(heroBadge, {
	Size = UDim2.fromScale(1, 1),
	Text = "● You're in this game",
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextColor3 = PALETTE.Success,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local closeBtn = New("TextButton", {
	Size = UDim2.fromOffset(30, 30),
	Position = UDim2.new(1, -40, 0, 10),
	BackgroundColor3 = Color3.fromRGB(20, 18, 32),
	BorderSizePixel = 0,
	Text = "✕",
	TextColor3 = PALETTE.TextMain,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	Parent = hero,
}, { Corner(15) })
addHover(closeBtn, 0.12)

-- ==================== VERSIONS ====================
local versionsScroll = New("ScrollingFrame", {
	Size = UDim2.fromOffset(420, 200),
	Position = UDim2.fromOffset(210, 140),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PALETTE.Accent,
	ScrollBarImageTransparency = 0.35,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = main,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local statusLbl = label(main, {
	Size = UDim2.fromOffset(260, 22),
	Position = UDim2.fromOffset(214, 348),
	Text = "Choose a version and press Load",
	TextColor3 = PALETTE.TextSub,
	TextSize = 12,
})

local function setStatus(text, color)
	statusLbl.Text = text
	statusLbl.TextColor3 = color or PALETTE.TextSub
end

AntiLagButton(sidebar, UDim2.fromOffset(172, 38), UDim2.fromOffset(14, 288))

DiscordButton(sidebar, UDim2.fromOffset(172, 38), UDim2.fromOffset(14, 332),
	"Click to copy invite", function(copied)
		if copied then
			setStatus("Copied: " .. DISCORD_INVITE, PALETTE.Success)
		else
			setStatus("Copy manually: " .. DISCORD_INVITE, PALETTE.Error)
		end
	end)

local inviteBtn = New("TextButton", {
	Size = UDim2.fromOffset(148, 26),
	Position = UDim2.fromOffset(480, 346),
	BackgroundColor3 = PALETTE.Card,
	BorderSizePixel = 0,
	Text = "Invite staff to server",
	TextColor3 = PALETTE.TextMain,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	Parent = main,
}, {
	Corner(8),
	Stroke(Color3.fromRGB(60, 55, 85), 1, 0.4),
})
addHover(inviteBtn, 0.1)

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
		local tw = TweenService:Create(
			main,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.fromOffset(0, 0) }
		)
		tw:Play()
		tw.Completed:Wait()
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
		local source = httpGet(versionEntry.Url)
		if not source then
			setStatus("Error: failed to fetch script.", PALETTE.Error)
			setLoading(false)
			return
		end
		if type(loadstring) \~= "function" then
			setStatus("Error: loadstring is not available in this executor.", PALETTE.Error)
			setLoading(false)
			return
		end
		local fn, err = loadstring(source)
		if not fn then
			warn("[Proyectados Selector] Compile error:", err)
			setStatus("Error: syntax error in remote script.", PALETTE.Error)
			setLoading(false)
			return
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

local function renderGame(entry)
	for _, item in ipairs(gameButtons) do
		local sel = item.Entry == entry
		setBase(item.Button, sel and PALETTE.Card or Color3.fromRGB(24, 22, 36))
		item.Stroke.Transparency = sel and 0 or 0.7
		item.Stroke.Color = sel and entry.Color or Color3.fromRGB(60, 55, 85)
	end

	heroGradient.Color = ColorSequence.new(
		entry.Color:Lerp(Color3.fromRGB(20, 18, 32), 0.45),
		PALETTE.Panel
	)
	heroIcon:ClearAllChildren()
	GameIcon(heroIcon, entry, 82)
	heroTitle.Text = entry.Name
	heroSub.Text = string.format("%s  ·  %s", entry.Category or "Game", entry.Status or "Online")
	heroBadge.Visible = detectedGame == entry

	for _, child in ipairs(versionsScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	table.clear(loadButtons)

	for idx, ver in ipairs(entry.Versions or {}) do
		local card = New("Frame", {
			Size = UDim2.new(1, -8, 0, 94),
			BackgroundColor3 = PALETTE.Card,
			BorderSizePixel = 0,
			LayoutOrder = idx,
			Parent = versionsScroll,
		}, {
			Corner(13),
			Stroke(Color3.fromRGB(55, 50, 78), 1, 0.45),
		})

		-- Accent bar
		New("Frame", {
			Size = UDim2.fromOffset(4, 58),
			Position = UDim2.fromOffset(10, 18),
			BackgroundColor3 = entry.Color,
			BorderSizePixel = 0,
			Parent = card,
		}, { Corner(2) })

		label(card, {
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.fromOffset(24, 14),
			Text = ver.Tag and (ver.Label .. "  ·  " .. ver.Tag) or ver.Label,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
		})
		label(card, {
			Size = UDim2.new(1, -140, 0, 32),
			Position = UDim2.fromOffset(24, 36),
			Text = ver.Description or "",
			TextColor3 = PALETTE.TextSub,
			TextSize = 12,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		label(card, {
			Size = UDim2.new(1, -140, 0, 14),
			Position = UDim2.fromOffset(24, 70),
			Text = ver.Credits or "",
			TextColor3 = PALETTE.Accent,
			TextSize = 11,
		})

		local loadBtn = New("TextButton", {
			Size = UDim2.fromOffset(92, 40),
			Position = UDim2.new(1, -106, 0.5, -20),
			BackgroundColor3 = idx == 1 and PALETTE.Accent or Color3.fromRGB(55, 50, 78),
			BorderSizePixel = 0,
			Text = loading and "..." or "Load",
			TextColor3 = PALETTE.TextMain,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			Parent = card,
		}, { Corner(20) })
		addHover(loadBtn, 0.12)
		table.insert(loadButtons, loadBtn)
		loadBtn.MouseButton1Click:Connect(function()
			launchVersion(entry, ver)
		end)
	end
end

for idx, entry in ipairs(GAMES_CATALOG) do
	local stroke = Stroke(entry.Color, 1.5, 0.7)
	local btn = New("TextButton", {
		Name = entry.Id or entry.Name,
		Size = UDim2.new(1, -4, 0, 52),
		BackgroundColor3 = Color3.fromRGB(24, 22, 36),
		BorderSizePixel = 0,
		Text = "",
		LayoutOrder = detectedGame == entry and 0 or idx,
		Parent = gameList,
	}, { Corner(11), stroke })
	addHover(btn, 0.08)

	GameIcon(btn, entry, 38, UDim2.fromOffset(7, 7))
	label(btn, {
		Size = UDim2.new(1, -56, 0, 18),
		Position = UDim2.fromOffset(52, 9),
		Text = entry.Name,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
	})
	label(btn, {
		Size = UDim2.new(1, -56, 0, 14),
		Position = UDim2.fromOffset(52, 28),
		Text = #(entry.Versions or {}) == 1 and "1 version" or (#(entry.Versions or {}) .. " versions"),
		TextColor3 = PALETTE.TextSub,
		TextSize = 11,
	})

	btn.MouseButton1Click:Connect(function() renderGame(entry) end)
	table.insert(gameButtons, {
		Entry = entry,
		Button = btn,
		Stroke = stroke,
		SearchName = entry.Name:lower()
	})
end

renderGame(detectedGame)

track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower():match("^%s*(.-)%s*$")
	local visible = 0
	for _, item in ipairs(gameButtons) do
		local show = q == "" or item.SearchName:find(q, 1, true) \~= nil
		item.Button.Visible = show
		if show then visible += 1 end
	end
	emptyLbl.Visible = visible == 0
end))

closeBtn.MouseButton1Click:Connect(function() closeSelector(nil) end)

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Escape then closeSelector(nil) end
end))

-- Entrada elegante
TweenService:Create(
	main,
	TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	{ Size = TARGET_SIZE }
):Play()