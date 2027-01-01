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
local UI_VERSION = "2.0"

pcall(function()
	local hosts = { CoreGui, localPlayer:FindFirstChild("PlayerGui") }
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then table.insert(hosts, h) end
	end
	for _, host in ipairs(hosts) do
		for _, name in ipairs({ "ProyectadosSelectorUI", "ProyectadosUnsupportedUI", "ProyectadosToastUI" }) do
			local old = host:FindFirstChild(name)
			if old then old:Destroy() end
		end
	end
end)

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

local function sendExecutionLog(supportedGame)
	task.spawn(function()
		local req = getRequestFunc()
		if not req or TRACKER_URL == "" then return end

		local okInfo, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		local gameName = okInfo and info and info.Name or (supportedGame and supportedGame.Name)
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

local function Padding(all)
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, all),
		PaddingRight = UDim.new(0, all),
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
	})
end

local function Gradient(colors, rotation, offset)
	return New("UIGradient", {
		Rotation = rotation or 0,
		Offset = offset or Vector2.new(),
		Color = ColorSequence.new(colors),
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
	TweenService:Create(button, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { BackgroundColor3 = color }):Play()
end

local function addHover(button, strength)
	strength = strength or 0.07
	button.AutoButtonColor = false
	button:SetAttribute("Base", button.BackgroundColor3)
	local function go(target, amount)
		local base = button:GetAttribute("Base")
		if typeof(base) ~= "Color3" then return end
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			BackgroundColor3 = base:Lerp(target, amount)
		}):Play()
	end
	button.MouseEnter:Connect(function() go(Color3.new(1, 1, 1), strength) end)
	button.MouseLeave:Connect(function() go(Color3.new(1, 1, 1), 0) end)
	button.MouseButton1Down:Connect(function() go(Color3.new(0, 0, 0), 0.1) end)
	button.MouseButton1Up:Connect(function() go(Color3.new(1, 1, 1), strength) end)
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

-- ==================== PALETA ====================
local PALETTE = {
	Bg = Color3.fromRGB(11, 11, 17),
	Panel = Color3.fromRGB(17, 17, 26),
	Card = Color3.fromRGB(25, 25, 38),
	CardHi = Color3.fromRGB(33, 33, 50),
	Line = Color3.fromRGB(45, 45, 68),
	Accent = Color3.fromRGB(152, 108, 255),
	Text = Color3.fromRGB(245, 243, 252),
	Sub = Color3.fromRGB(148, 145, 172),
	Success = Color3.fromRGB(92, 236, 152),
	Error = Color3.fromRGB(255, 100, 116),
	Warn = Color3.fromRGB(255, 198, 80),
	BLURPLE = Color3.fromRGB(88, 101, 242),
}

-- ==================== TOASTS ====================
local toastGui = New("ScreenGui", {
	Name = "ProyectadosToastUI",
	ResetOnSpawn = false,
	DisplayOrder = 1000,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
mountGui(toastGui)

local toastHolder = New("Frame", {
	Size = UDim2.fromOffset(300, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(1, -18, 0, 18),
	AnchorPoint = Vector2.new(1, 0),
	BackgroundTransparency = 1,
	Parent = toastGui,
}, {
	New("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}),
})

local toastOrder = 0
local function toast(titleText, bodyText, color)
	toastOrder += 1
	local order = toastOrder
	local outer = New("Frame", {
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		LayoutOrder = -order,
		Parent = toastHolder,
	})
	local inner = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(0, 50, 0, 0),
		BackgroundColor3 = PALETTE.CardHi,
		BackgroundTransparency = 1,
		Parent = outer,
	}, {
		Corner(12),
		Stroke(color or PALETTE.Accent, 1.2, 1),
		Padding(16),
	})
	local bar = New("Frame", {
		Size = UDim2.new(0, 4, 1, -20),
		Position = UDim2.new(0, 0, 0, 10),
		BackgroundColor3 = color or PALETTE.Accent,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Parent = inner,
	}, { Corner(2) })
	local titleLbl = New("TextLabel", {
		Size = UDim2.new(1, -14, 0, 18),
		Position = UDim2.fromOffset(14, 0),
		BackgroundTransparency = 1,
		Text = titleText,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextTransparency = 1,
		Parent = inner,
	})
	local bodyLbl = New("TextLabel", {
		Size = UDim2.new(1, -14, 0, 28),
		Position = UDim2.fromOffset(14, 18),
		BackgroundTransparency = 1,
		Text = bodyText or "",
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = PALETTE.Sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextTransparency = 1,
		Parent = inner,
	})

	local stroke = inner:FindFirstChildOfClass("UIStroke")
	TweenService:Create(inner, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 0,
	}):Play()
	TweenService:Create(stroke, TweenInfo.new(0.22), { Transparency = 0.35 }):Play()
	TweenService:Create(bar, TweenInfo.new(0.22), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(titleLbl, TweenInfo.new(0.22), { TextTransparency = 0 }):Play()
	TweenService:Create(bodyLbl, TweenInfo.new(0.22), { TextTransparency = 0 }):Play()

	task.delay(3.6, function()
		if not outer.Parent then return end
		TweenService:Create(inner, TweenInfo.new(0.2), {
			Position = UDim2.new(0, 50, 0, 0),
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = 1 }):Play()
		TweenService:Create(titleLbl, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		TweenService:Create(bodyLbl, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		task.delay(0.24, function() outer:Destroy() end)
	end)
	return outer
end

-- ==================== ICONO DE JUEGO ====================
local function GameIcon(parent, entry, size, position)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = position or UDim2.new(),
		BackgroundColor3 = entry.Color and entry.Color:Lerp(PALETTE.Bg, 0.65) or PALETTE.CardHi,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Corner(math.clamp(math.floor(size * 0.24), 6, 18)),
		Stroke(entry.Color or PALETTE.Accent, 1, 0.55),
	})

	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = entry.Name:sub(1, 1),
		Font = Enum.Font.GothamBlack,
		TextSize = math.floor(size * 0.46),
		TextColor3 = PALETTE.Text,
		TextTransparency = 0.2,
		Parent = holder,
	})

	New("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = string.format("rbxthumb://type=GameIcon&id=%d&w=150&h=150", entry.UniverseId),
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
		Parent = holder,
	}, { Corner(math.clamp(math.floor(size * 0.24), 6, 18)) })

	return holder
end

-- ==================== BOTÓN DISCORD ====================
local function DiscordButton(parent, height, position, idleSubtitle, onClick)
	local button = New("TextButton", {
		Size = UDim2.new(1, 0, 0, height),
		Position = position or UDim2.new(),
		BackgroundColor3 = PALETTE.BLURPLE,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	}, {
		Corner(11),
		Stroke(Color3.fromRGB(160, 168, 255), 1, 0.4),
		Gradient({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 190, 255)),
		}, 25),
	})
	addHover(button, 0.1)

	local icon = New("Frame", {
		Size = UDim2.fromOffset(20, 18),
		Position = UDim2.new(0, 10, 0.5, -9),
		BackgroundTransparency = 1,
		Parent = button,
	})
	New("Frame", {
		Size = UDim2.fromOffset(7, 7),
		Position = UDim2.fromOffset(3, 9),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = icon,
	})
	local bubble = New("Frame", {
		Size = UDim2.fromOffset(20, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = icon,
	}, { Corner(5) })
	for i = 0, 2 do
		New("Frame", {
			Size = UDim2.fromOffset(3, 3),
			Position = UDim2.fromOffset(4 + i * 5, 6),
			BackgroundColor3 = PALETTE.BLURPLE,
			BorderSizePixel = 0,
			Parent = bubble,
		}, { Corner(2) })
	end

	local function line(y, height, font, textSize)
		return New("TextLabel", {
			Size = UDim2.new(1, -42, 0, height),
			Position = UDim2.new(0, 36, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		})
	end
	local title = line(-13, 14, Enum.Font.GothamBold, 12)
	local subtitle = line(1, 12, Enum.Font.Gotham, 10)
	title.Text = "Unirse al Discord"
	subtitle.Text = idleSubtitle

	local clickId = 0
	button.MouseButton1Click:Connect(function()
		clickId += 1
		local thisClick = clickId
		local copied = safeCopy(DISCORD_INVITE)
		local shortLink = (DISCORD_INVITE:gsub("^https?://", ""))
		title.Text = copied and "Invitación copiada" or "No se pudo copiar"
		subtitle.Text = copied and "Pégala en tu navegador" or shortLink
		if copied then setBase(button, Color3.fromRGB(46, 160, 105)) end
		if onClick then onClick(copied) end
		task.delay(2.5, function()
			if button.Parent and thisClick == clickId then
				title.Text = "Unirse al Discord"
				subtitle.Text = idleSubtitle
				setBase(button, PALETTE.BLURPLE)
			end
		end)
	end)

	return button
end

-- ==================== BOTÓN ANTILAG ====================
local ANTILAG_URL = "https://raw.githubusercontent.com/horarybrech/Hub/refs/heads/main/AntiLag"
local antiLagLoaded = false

local function AntiLagButton(parent, height, position)
	local GREEN = Color3.fromRGB(45, 235, 150)
	local DONE = Color3.fromRGB(140, 240, 190)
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
		Size = UDim2.new(1, 0, 0, height),
		Position = position or UDim2.new(),
		BackgroundColor3 = antiLagLoaded and DONE or GREEN,
		BorderSizePixel = 0,
		Text = "",
		Parent = parent,
	}, { Corner(11), glow, gradient })
	addHover(button, 0.1)

	local badge = New("TextLabel", {
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(0, 7, 0.5, -12),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		Text = "⚡",
		TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 225, 60),
		Parent = button,
	}, { Corner(12) })

	local function line(y, h, font, textSize)
		return New("TextLabel", {
			Size = UDim2.new(1, -42, 0, h),
			Position = UDim2.new(0, 36, 0.5, y),
			BackgroundTransparency = 1,
			Font = font,
			TextSize = textSize,
			TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = button,
		})
	end
	local title = line(-13, 14, Enum.Font.GothamBlack, 12)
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
			title.Text, subtitle.Text = "AntiLag activo", "Listo para jugar"
			setBase(button, DONE)
		elseif state == "loading" then
			title.Text, subtitle.Text = "Cargando...", "Espera un momento"
		else
			title.Text, subtitle.Text = "BOOST FPS", "Cargar AntiLag"
			pulse:Play()
			shine:Play()
		end
	end
	render(antiLagLoaded and "loaded" or "idle")

	button.MouseButton1Click:Connect(function()
		if antiLagLoaded then
			toast("AntiLag", "Ya estaba cargado.", GREEN)
			return
		end
		antiLagLoaded = true
		render("loading")

		task.spawn(function()
			local source = httpGet(ANTILAG_URL)
			local fn = source and type(loadstring) == "function" and loadstring(source)
			local ok, err = false, "descarga o compilación fallida"
			if fn then ok, err = pcall(fn) end

			antiLagLoaded = ok
			if button.Parent then render(ok and "loaded" or "idle") end
			if not ok then
				warn("[Proyectados Selector] AntiLag:", err)
				toast("AntiLag", "No se pudo cargar. Revisa F9.", PALETTE.Error)
				notify("Proyectados Hub", "AntiLag failed to load. Check F9.", 4)
			else
				toast("AntiLag", "Boost de FPS activado.", GREEN)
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
		BackgroundColor3 = Color3.fromRGB(4, 4, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local stroke = Stroke(Color3.fromRGB(140, 96, 240), 1.2, 1)

	local card = New("Frame", {
		Size = UDim2.fromOffset(392, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(13, 13, 21),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		Corner(16),
		stroke,
		New("UIPadding", {
			PaddingLeft = UDim.new(0, 22),
			PaddingRight = UDim.new(0, 22),
			PaddingTop = UDim.new(0, 20),
			PaddingBottom = UDim.new(0, 18),
		}),
		New("UIListLayout", {
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local camera = workspace.CurrentCamera
	if camera then
		local vp = camera.ViewportSize
		New("UIScale", { Scale = math.clamp(math.min(vp.X / 430, vp.Y / 430), 0.62, 1), Parent = card })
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

	local header = New("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
		Parent = card,
	})
	New("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = "Juego no soportado",
		Font = Enum.Font.GothamBlack,
		TextSize = 17,
		TextColor3 = PALETTE.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})
	New("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 22),
		BackgroundTransparency = 1,
		Text = "Proyectados Hub  ·  v" .. UI_VERSION,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = PALETTE.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local subText = text(2, 30, "Este lugar todavía no está en nuestra lista de juegos compatibles.", Enum.Font.Gotham, 11, PALETTE.Sub)
	subText.TextWrapped = true

	local idBox = New("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(20, 20, 32),
		BorderSizePixel = 0,
		Parent = card,
	}, {
		Corner(8),
		New("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = string.format("placeId %d   ·   gameId %d", game.PlaceId, game.GameId),
			Font = Enum.Font.Code,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(186, 180, 212),
		}),
	})

	New("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = PALETTE.Line,
		BorderSizePixel = 0,
		Parent = card,
	})

	text(5, 12, "JUEGOS SOPORTADOS", Enum.Font.GothamBold, 10, Color3.fromRGB(120, 116, 148))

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
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = PALETTE.Card,
			BorderSizePixel = 0,
			Parent = list,
		}, { Corner(9) })
		GameIcon(row, s, 28, UDim2.fromOffset(5, 5))
		New("TextLabel", {
			Size = UDim2.new(1, -110, 1, 0),
			Position = UDim2.fromOffset(41, 0),
			BackgroundTransparency = 1,
			Text = s.Name,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(224, 220, 240),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		New("TextLabel", {
			Size = UDim2.new(0, 66, 1, 0),
			Position = UDim2.new(1, -72, 0, 0),
			BackgroundTransparency = 1,
			Text = s.Category or "Game",
			Font = Enum.Font.Gotham,
			TextSize = 10,
			TextColor3 = PALETTE.Sub,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = row,
		})
	end

	AntiLagButton(card, 42).LayoutOrder = 7
	local discordBtn = DiscordButton(card, 42, nil, (DISCORD_INVITE:gsub("^https?://", "")), function()
		toast("Discord", "Invitación lista en el portapapeles.", PALETTE.BLURPLE)
	end)
	discordBtn.LayoutOrder = 8

	text(9, 14, "ESC o clic derecho para cerrar", Enum.Font.Gotham, 10,
		Color3.fromRGB(112, 108, 140), Enum.TextXAlignment.Center)

	TweenService:Create(bg, TweenInfo.new(0.25), { BackgroundTransparency = 0.5 }):Play()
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

-- ==================== SELECTOR PRINCIPAL ====================
local TARGET_SIZE = UDim2.fromOffset(700, 430)

local gui = New("ScreenGui", {
	Name = "ProyectadosSelectorUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
})
mountGui(gui)

local connections = {}
local setStatus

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
	Corner(16),
	Stroke(PALETTE.Line, 1.2),
	Gradient({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 15, 24)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 9, 14)),
	}, 115),
})

local uiScale = New("UIScale", { Parent = main })
local camera = workspace.CurrentCamera
local function updateScale()
	if not camera then return end
	local vp = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(vp.X / 760, vp.Y / 490), 0.5, 1)
end
updateScale()
if camera then
	track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = PALETTE.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	}
	for k, v in pairs(props) do base[k] = v end
	return New("TextLabel", base)
end

local function chip(parent, textValue, color, width)
	local holder = New("Frame", {
		Size = UDim2.fromOffset(width or 84, 18),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Corner(9), Stroke(color, 1, 0.55) })
	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = textValue,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35),
		Parent = holder,
	})
	return holder
end

-- Arrastre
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

-- ==================== BARRA LATERAL ====================
local sidebar = New("Frame", {
	Size = UDim2.fromOffset(208, 430),
	BackgroundColor3 = PALETTE.Panel,
	BorderSizePixel = 0,
	Parent = main,
}, {
	Corner(16),
	Gradient({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(21, 21, 32)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 15, 24)),
	}, 90),
})

New("Frame", {
	Size = UDim2.new(0, 1, 1, -32),
	Position = UDim2.new(0, 207, 0, 16),
	BackgroundColor3 = PALETTE.Line,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Parent = sidebar,
})

local brand = New("Frame", {
	Size = UDim2.new(1, 0, 0, 54),
	BackgroundTransparency = 1,
	Parent = sidebar,
})
makeDragHandle(brand)

New("Frame", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.fromOffset(14, 14),
	BackgroundColor3 = PALETTE.Accent,
	BorderSizePixel = 0,
	Parent = brand,
}, {
	Corner(9),
	Gradient({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(178, 128, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(104, 72, 220)),
	}, 45),
	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "P",
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
	}),
})

label(brand, {
	Size = UDim2.new(1, -60, 0, 16),
	Position = UDim2.fromOffset(50, 13),
	Text = "Proyectados",
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
})
label(brand, {
	Size = UDim2.new(1, -60, 0, 12),
	Position = UDim2.fromOffset(50, 29),
	Text = "HUB  ·  v" .. UI_VERSION,
	Font = Enum.Font.GothamMedium,
	TextSize = 9,
	TextColor3 = PALETTE.Accent,
})

local searchBox = New("TextBox", {
	Size = UDim2.fromOffset(184, 36),
	Position = UDim2.fromOffset(12, 64),
	BackgroundColor3 = Color3.fromRGB(11, 11, 18),
	BorderSizePixel = 0,
	PlaceholderText = "Buscar juego...",
	PlaceholderColor3 = PALETTE.Sub,
	Text = "",
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = PALETTE.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = sidebar,
}, {
	Corner(9),
	Stroke(PALETTE.Line, 1, 0.3),
	New("UIPadding", { PaddingLeft = UDim.new(0, 30) }),
})

New("TextLabel", {
	Size = UDim2.fromOffset(18, 18),
	Position = UDim2.fromOffset(18, 73),
	BackgroundTransparency = 1,
	Text = "⌕",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = PALETTE.Sub,
	Parent = sidebar,
})

local clearSearch = New("TextButton", {
	Size = UDim2.fromOffset(20, 20),
	Position = UDim2.fromOffset(174, 72),
	BackgroundTransparency = 1,
	Text = "✕",
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextColor3 = PALETTE.Sub,
	Visible = false,
	Parent = sidebar,
})
clearSearch.MouseButton1Click:Connect(function()
	searchBox.Text = ""
end)

local gameList = New("ScrollingFrame", {
	Size = UDim2.fromOffset(184, 202),
	Position = UDim2.fromOffset(12, 108),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PALETTE.Accent,
	ScrollBarImageTransparency = 0.4,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = sidebar,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingLeft = UDim.new(0, 2) }),
})

local emptyLbl = label(sidebar, {
	Size = UDim2.fromOffset(184, 30),
	Position = UDim2.fromOffset(12, 150),
	Text = "Sin resultados",
	TextColor3 = PALETTE.Sub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})

AntiLagButton(sidebar, 44, UDim2.fromOffset(12, 322))

DiscordButton(sidebar, 44, UDim2.fromOffset(12, 374), "Clic para copiar invitación", function(copied)
	if copied then
		setStatus("Invitación copiada: " .. DISCORD_INVITE, PALETTE.Success)
	else
		setStatus("Copia manual: " .. DISCORD_INVITE, PALETTE.Error)
	end
end)

-- ==================== HERO DEL JUEGO ====================
local hero = New("Frame", {
	Size = UDim2.fromOffset(464, 118),
	Position = UDim2.fromOffset(222, 14),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = main,
}, { Corner(16) })
makeDragHandle(hero)

local heroGradient = New("UIGradient", {
	Rotation = 18,
	Parent = hero,
})

local heroSheen = New("Frame", {
	Size = UDim2.fromOffset(120, 300),
	Position = UDim2.new(0, -140, 0.5, -150),
	Rotation = 20,
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Parent = hero,
})

local heroIcon = New("Frame", {
	Size = UDim2.fromOffset(74, 74),
	Position = UDim2.fromOffset(20, 22),
	BackgroundTransparency = 1,
	Parent = hero,
})

local heroTitle = label(hero, {
	Size = UDim2.fromOffset(250, 26),
	Position = UDim2.fromOffset(108, 20),
	Font = Enum.Font.GothamBlack,
	TextSize = 19,
})

local heroChipRow = New("Frame", {
	Size = UDim2.new(0, 250, 0, 20),
	Position = UDim2.fromOffset(108, 50),
	BackgroundTransparency = 1,
	Parent = hero,
})

local heroCategoryChip = chip(heroChipRow, "Game", PALETTE.Sub, 78)
heroCategoryChip.Position = UDim2.fromOffset(0, 1)

local heroStatusChip = chip(heroChipRow, "Online", PALETTE.Success, 74)
heroStatusChip.Position = UDim2.fromOffset(84, 1)

local heroBadge = New("Frame", {
	Size = UDim2.fromOffset(140, 22),
	Position = UDim2.fromOffset(108, 76),
	BackgroundColor3 = Color3.fromRGB(10, 26, 18),
	BorderSizePixel = 0,
	Parent = hero,
}, {
	Corner(11),
	Stroke(PALETTE.Success, 1, 0.45),
	New("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "Estás en este juego",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = PALETTE.Success,
	}),
})

local closeBtn = New("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -40, 0, 12),
	BackgroundColor3 = Color3.fromRGB(16, 16, 26),
	BorderSizePixel = 0,
	Text = "✕",
	TextColor3 = PALETTE.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	Parent = hero,
}, { Corner(14), Stroke(PALETTE.Line, 1, 0.5) })
addHover(closeBtn, 0.12)

-- ==================== LISTA DE VERSIONES ====================
local versionsScroll = New("ScrollingFrame", {
	Size = UDim2.fromOffset(464, 226),
	Position = UDim2.fromOffset(222, 142),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = PALETTE.Accent,
	ScrollBarImageTransparency = 0.35,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = main,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- ==================== PIE DE ESTADO ====================
local footer = New("Frame", {
	Size = UDim2.fromOffset(464, 34),
	Position = UDim2.fromOffset(222, 382),
	BackgroundTransparency = 1,
	Parent = main,
})

local statusDot = New("Frame", {
	Size = UDim2.fromOffset(8, 8),
	Position = UDim2.new(0, 2, 0.5, -4),
	BackgroundColor3 = PALETTE.Sub,
	BorderSizePixel = 0,
	Parent = footer,
}, { Corner(4) })

local statusLbl = label(footer, {
	Size = UDim2.new(1, -164, 1, 0),
	Position = UDim2.fromOffset(18, 0),
	Text = "Elige una versión y pulsa Cargar",
	TextColor3 = PALETTE.Sub,
	TextSize = 11,
})

local inviteBtn = New("TextButton", {
	Size = UDim2.fromOffset(150, 30),
	Position = UDim2.new(1, -150, 0.5, -15),
	BackgroundColor3 = PALETTE.Card,
	BorderSizePixel = 0,
	Text = "Invitar staff",
	TextColor3 = PALETTE.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	Parent = footer,
}, { Corner(9), Stroke(PALETTE.Line, 1, 0.4) })
addHover(inviteBtn, 0.1)

function setStatus(text, color)
	statusLbl.Text = text
	local c = color or PALETTE.Sub
	statusLbl.TextColor3 = c
	TweenService:Create(statusDot, TweenInfo.new(0.18), { BackgroundColor3 = c }):Play()
end

-- ==================== LÓGICA ====================
local loading, closing = false, false
local loadButtons = {}
local gameButtons = {}

local function setLoading(state)
	loading = state
	for _, b in ipairs(loadButtons) do
		if b.Parent then
			local t = b:FindFirstChild("Label")
			if t then t.Text = state and "Cargando" or "Cargar" end
		end
	end
end

local function closeSelector(callback)
	if closing then return end
	closing = true
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(connections)
	pcall(function()
		local tw = TweenService:Create(
			main,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }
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
	setStatus(string.format("Descargando %s · %s...", gameEntry.Name, versionEntry.Label), PALETTE.Accent)

	task.spawn(function()
		local source = httpGet(versionEntry.Url)
		if not source then
			setStatus("Error: no se pudo descargar el script.", PALETTE.Error)
			setLoading(false)
			toast("Error de descarga", "Revisa tu conexión e inténtalo de nuevo.", PALETTE.Error)
			return
		end
		if type(loadstring) ~= "function" then
			setStatus("Error: loadstring no está disponible en este ejecutor.", PALETTE.Error)
			setLoading(false)
			return
		end
		local fn, err = loadstring(source)
		if not fn then
			warn("[Proyectados Selector] Compile error:", err)
			setStatus("Error: error de sintaxis en el script remoto.", PALETTE.Error)
			setLoading(false)
			toast("Error de compilación", "El script remoto no compila. Revisa F9.", PALETTE.Error)
			return
		end

		toast("Proyectados Hub", string.format("%s · %s%s", gameEntry.Name, versionEntry.Label, creditText), gameEntry.Color)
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
	local card = New("Frame", {
		Size = UDim2.new(1, 0, 0, 104),
		BackgroundColor3 = PALETTE.Card,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		LayoutOrder = idx,
		Parent = versionsScroll,
	}, {
		Corner(13),
		Stroke(PALETTE.Line, 1, 0.35),
	})

	local accent = New("Frame", {
		Size = UDim2.fromOffset(4, 68),
		Position = UDim2.fromOffset(12, 18),
		BackgroundColor3 = entry.Color,
		BorderSizePixel = 0,
		Parent = card,
	}, {
		Corner(2),
		Gradient({
			ColorSequenceKeypoint.new(0, entry.Color),
			ColorSequenceKeypoint.new(1, entry.Color:Lerp(Color3.new(1, 1, 1), 0.35)),
		}, 90),
	})

	local titleLbl = label(card, {
		Size = UDim2.new(1, -160, 0, 20),
		Position = UDim2.fromOffset(26, 12),
		Text = ver.Label or "Versión",
		Font = Enum.Font.GothamBold,
		TextSize = 14,
	})

	label(card, {
		Size = UDim2.new(1, -160, 0, 32),
		Position = UDim2.fromOffset(26, 34),
		Text = ver.Description or "",
		TextColor3 = PALETTE.Sub,
		TextSize = 11,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	if ver.Tag then
		local tagChip = chip(card, ver.Tag, entry.Color or PALETTE.Accent, 84)
		tagChip.Position = UDim2.new(1, -108, 0, 12)
	end

	local creditsRow = New("Frame", {
		Size = UDim2.new(1, -160, 0, 16),
		Position = UDim2.fromOffset(26, 74),
		BackgroundTransparency = 1,
		Parent = card,
	})
	New("Frame", {
		Size = UDim2.fromOffset(6, 6),
		Position = UDim2.new(0, 0, 0.5, -3),
		BackgroundColor3 = PALETTE.Accent,
		BorderSizePixel = 0,
		Parent = creditsRow,
	}, { Corner(3) })
	label(creditsRow, {
		Size = UDim2.new(1, -14, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		Text = ver.Credits or "Comunidad",
		TextColor3 = PALETTE.Sub,
		TextSize = 10,
	})

	local loadBtn = New("TextButton", {
		Size = UDim2.fromOffset(96, 34),
		Position = UDim2.new(1, -110, 0, 54),
		BackgroundColor3 = idx == 1 and PALETTE.Accent or PALETTE.CardHi,
		BorderSizePixel = 0,
		Text = "",
		Parent = card,
	}, {
		Corner(10),
		Stroke(idx == 1 and Color3.fromRGB(190, 160, 255) or PALETTE.Line, 1, idx == 1 and 0.3 or 0.4),
	})
	if idx == 1 then
		Gradient({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(176, 128, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(126, 84, 236)),
		}, 45).Parent = loadBtn
	end
	addHover(loadBtn, 0.12)

	local btnLabel = New("TextLabel", {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = loading and "Cargando" or "Cargar",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = PALETTE.Text,
		Parent = loadBtn,
	})
	table.insert(loadButtons, loadBtn)

	loadBtn.MouseButton1Click:Connect(function()
		launchVersion(entry, ver)
	end)
	loadBtn.MouseEnter:Connect(function()
		TweenService:Create(loadBtn, TweenInfo.new(0.12), { Size = UDim2.fromOffset(100, 36) }):Play()
	end)
	loadBtn.MouseLeave:Connect(function()
		TweenService:Create(loadBtn, TweenInfo.new(0.12), { Size = UDim2.fromOffset(96, 34) }):Play()
	end)

	-- entrada escalonada
	task.delay(0.04 * idx, function()
		if not card.Parent then return end
		TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0,
		}):Play()
	end)

	return card
end

local function renderGame(entry)
	for _, item in ipairs(gameButtons) do
		local sel = item.Entry == entry
		setBase(item.Button, sel and PALETTE.CardHi or PALETTE.Panel)
		item.Stroke.Color = sel and (entry.Color or PALETTE.Accent) or PALETTE.Line
		item.Stroke.Transparency = sel and 0.25 or 0.85
	end

	local colA = entry.Color and entry.Color:Lerp(PALETTE.Bg, 0.55) or PALETTE.CardHi
	local colB = entry.Color and entry.Color:Lerp(PALETTE.Bg, 0.86) or PALETTE.Card
	heroGradient.Color = ColorSequence.new(colA, colB)
	heroGradient.Rotation = 18

	heroIcon:ClearAllChildren()
	GameIcon(heroIcon, entry, 74)
	heroTitle.Text = entry.Name
	setStatus("Elige una versión y pulsa Cargar", PALETTE.Sub)

	local catChip = heroCategoryChip:FindFirstChildOfClass("TextLabel")
	if catChip then catChip.Text = (entry.Category or "Game"):upper() end
	heroCategoryChip:FindFirstChildOfClass("UIStroke").Color = entry.Color or PALETTE.Sub

	local stChip = heroStatusChip:FindFirstChildOfClass("TextLabel")
	if stChip then stChip.Text = (entry.Status or "Online"):upper() end

	heroBadge.Visible = detectedGame == entry

	for _, child in ipairs(versionsScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	table.clear(loadButtons)

	for idx, ver in ipairs(entry.Versions or {}) do
		buildVersionCard(entry, ver, idx)
	end

	if #(entry.Versions or {}) == 0 then
		local empty = label(versionsScroll, {
			Size = UDim2.new(1, 0, 0, 40),
			Text = "Sin versiones disponibles todavía.",
			TextColor3 = PALETTE.Sub,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		empty.LayoutOrder = 1
	end
end

for idx, entry in ipairs(GAMES_CATALOG) do
	local stroke = Stroke(PALETTE.Line, 1, 0.85)
	local btn = New("TextButton", {
		Name = entry.Id or entry.Name,
		Size = UDim2.new(1, -4, 0, 48),
		BackgroundColor3 = PALETTE.Panel,
		BorderSizePixel = 0,
		Text = "",
		LayoutOrder = detectedGame == entry and 0 or idx,
		Parent = gameList,
	}, { Corner(11), stroke })
	addHover(btn, 0.08)
	GameIcon(btn, entry, 34, UDim2.fromOffset(7, 7))
	label(btn, {
		Size = UDim2.new(1, -64, 0, 16),
		Position = UDim2.fromOffset(48, 9),
		Text = entry.Name,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	})
	local count = #(entry.Versions or {})
	label(btn, {
		Size = UDim2.new(1, -64, 0, 12),
		Position = UDim2.fromOffset(48, 26),
		Text = count == 1 and "1 versión" or (count .. " versiones"),
		TextColor3 = PALETTE.Sub,
		TextSize = 9,
	})
	local dot = New("Frame", {
		Size = UDim2.fromOffset(6, 6),
		Position = UDim2.new(1, -14, 0, 10),
		BackgroundColor3 = PALETTE.Success,
		BorderSizePixel = 0,
		Parent = btn,
	}, { Corner(3) })

	btn.MouseButton1Click:Connect(function() renderGame(entry) end)
	table.insert(gameButtons, {
		Entry = entry,
		Button = btn,
		Stroke = stroke,
		Dot = dot,
		SearchName = (entry.Name .. " " .. (entry.Category or "")):lower(),
	})
end

renderGame(detectedGame)

track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower():match("^%s*(.-)%s*$")
	local visible = 0
	for _, item in ipairs(gameButtons) do
		local show = q == "" or item.SearchName:find(q, 1, true) ~= nil
		item.Button.Visible = show
		if show then visible += 1 end
	end
	emptyLbl.Visible = visible == 0
	clearSearch.Visible = #searchBox.Text > 0
end))

clearSearch.MouseButton1Click:Connect(function()
	searchBox.Text = ""
	searchBox:CaptureFocus()
end)

closeBtn.MouseButton1Click:Connect(function() closeSelector(nil) end)

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Escape then closeSelector(nil) end
end))

-- ==================== INVITAR STAFF ====================
local inviting = false
inviteBtn.MouseButton1Click:Connect(function()
	local req = getRequestFunc()
	if inviting or not req then
		setStatus("No se pudo contactar al servidor de invitaciones.", PALETTE.Error)
		return
	end
	inviting = true
	setStatus("Enviando invitación...", PALETTE.Accent)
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
	inviting = not sent
	setStatus(sent and "Staff invitado a tu servidor" or "No se pudo enviar la invitación",
		sent and PALETTE.Success or PALETTE.Error)
	if sent then
		toast("Proyectados Hub", "Invitación enviada al staff.", PALETTE.Success)
	end
end)

-- ==================== APERTURA ====================
main.Size = UDim2.fromOffset(0, 0)
main.BackgroundTransparency = 1
TweenService:Create(
	main,
	TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	{ Size = TARGET_SIZE, BackgroundTransparency = 0 }
):Play()

task.spawn(function()
	while gui.Parent do
		TweenService:Create(heroSheen, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			Position = UDim2.new(0, 520, 0.5, -150)
		}):Play()
		task.wait(3.4)
		if not heroSheen.Parent then break end
		heroSheen.Position = UDim2.new(0, -140, 0.5, -150)
	end
end)
