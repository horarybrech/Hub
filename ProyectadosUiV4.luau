-- ProyectadosUI Library (Standalone External Module)
local ProyectadosUI = {}

local services = {
	Players = game:GetService("Players"),
	UserInputService = game:GetService("UserInputService"),
	HttpService = game:GetService("HttpService"),
	TweenService = game:GetService("TweenService"),
	CoreGui = game:GetService("CoreGui")
}

local localPlayer = services.Players.LocalPlayer
if not localPlayer then return ProyectadosUI end

-- Limpieza de instancias previas si se recarga la UI
for _, conn in ipairs(_G.ProyectadosUIConnections or {}) do
	pcall(function() conn:Disconnect() end)
end
_G.ProyectadosUIConnections = {}
_G.ProyectadosUIGeneration = (_G.ProyectadosUIGeneration or 0) + 1
local currentGen = _G.ProyectadosUIGeneration

local function isCurrent()
	return currentGen == _G.ProyectadosUIGeneration
end

local function connect(signal, callback)
	if not signal or type(callback) ~= "function" then return nil end
	local ok, conn = pcall(function()
		return signal:Connect(function(...)
			if isCurrent() then
				callback(...)
			end
		end)
	end)
	if ok and conn then
		table.insert(_G.ProyectadosUIConnections, conn)
		return conn
	end
	return nil
end

function ProyectadosUI:CreateWindow(options)
	options = options or {}
	local titleText = tostring(options.Title or "PROYECTADOS HUB")
	local floatText = tostring(options.FloatingText or "PH")
	local guiName = tostring(options.GuiName or "PH_NativeUI")
	local designFile = tostring(options.ConfigFile or "Proyectados_Design.json")
	local fixedScale = tonumber(options.Scale) or 0.75

	pcall(function()
		local old = services.CoreGui:FindFirstChild(guiName) or (localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild(guiName))
		if old then old:Destroy() end
	end)

	local designConfig = {
		Theme = tostring(options.DefaultTheme or "Royal Purple"),
		FontScale = tonumber(options.DefaultFontScale) or 1.0
	}

	local function saveDesignConfig()
		pcall(function()
			if type(writefile) == "function" then
				writefile(designFile, services.HttpService:JSONEncode(designConfig))
			end
		end)
	end

	local function loadDesignConfig()
		pcall(function()
			if type(isfile) == "function" and type(readfile) == "function" and isfile(designFile) then
				local decoded = services.HttpService:JSONDecode(readfile(designFile))
				if type(decoded) == "table" then
					if type(decoded.Theme) == "string" and decoded.Theme ~= "" then
						designConfig.Theme = decoded.Theme
					end
					if type(decoded.FontScale) == "number" then
						designConfig.FontScale = math.clamp(decoded.FontScale, 0.75, 1.35)
					end
				end
			end
		end)
	end

	loadDesignConfig()

	local uiParent
	do
		local okCore = pcall(function()
			local f = Instance.new("Frame")
			f.Parent = services.CoreGui
			f:Destroy()
		end)
		if okCore then
			uiParent = services.CoreGui
		else
			uiParent = localPlayer:FindFirstChild("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 10)
		end
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = guiName
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.DisplayOrder = 50
	screenGui.Parent = uiParent

	local themeOrder = {
		"Royal Purple", "Emerald Dark", "Crimson Red", "Neon Blue", "Solar Gold",
		"Glass Purple", "Glass Emerald", "Glass Crimson", "Glass Blue", "Glass Gold"
	}

	local themes = {
		["Royal Purple"] = {
			bg = Color3.fromRGB(15, 15, 22), panel = Color3.fromRGB(22, 20, 32), item = Color3.fromRGB(30, 28, 44),
			itemHover = Color3.fromRGB(40, 37, 58), accent = Color3.fromRGB(138, 43, 226), accentGrad = Color3.fromRGB(95, 25, 185),
			text = Color3.fromRGB(245, 245, 252), muted = Color3.fromRGB(150, 150, 170), border = Color3.fromRGB(65, 52, 98),
			on = Color3.fromRGB(75, 215, 130), off = Color3.fromRGB(55, 53, 70), isGlass = false,
			bgTrans = 0, panelTrans = 0, itemTrans = 0, gradC1 = Color3.fromRGB(22, 20, 32), gradC2 = Color3.fromRGB(15, 15, 22), gradRot = 90
		},
		["Emerald Dark"] = {
			bg = Color3.fromRGB(13, 19, 17), panel = Color3.fromRGB(19, 28, 25), item = Color3.fromRGB(26, 38, 34),
			itemHover = Color3.fromRGB(34, 50, 45), accent = Color3.fromRGB(16, 185, 129), accentGrad = Color3.fromRGB(5, 135, 95),
			text = Color3.fromRGB(240, 252, 248), muted = Color3.fromRGB(145, 170, 160), border = Color3.fromRGB(45, 85, 70),
			on = Color3.fromRGB(16, 185, 129), off = Color3.fromRGB(48, 62, 57), isGlass = false,
			bgTrans = 0, panelTrans = 0, itemTrans = 0, gradC1 = Color3.fromRGB(19, 28, 25), gradC2 = Color3.fromRGB(13, 19, 17), gradRot = 90
		},
		["Crimson Red"] = {
			bg = Color3.fromRGB(20, 13, 15), panel = Color3.fromRGB(29, 19, 22), item = Color3.fromRGB(40, 26, 30),
			itemHover = Color3.fromRGB(52, 34, 39), accent = Color3.fromRGB(225, 45, 75), accentGrad = Color3.fromRGB(165, 25, 50),
			text = Color3.fromRGB(252, 242, 244), muted = Color3.fromRGB(170, 145, 150), border = Color3.fromRGB(90, 45, 55),
			on = Color3.fromRGB(75, 215, 130), off = Color3.fromRGB(65, 48, 52), isGlass = false,
			bgTrans = 0, panelTrans = 0, itemTrans = 0, gradC1 = Color3.fromRGB(29, 19, 22), gradC2 = Color3.fromRGB(20, 13, 15), gradRot = 90
		},
		["Neon Blue"] = {
			bg = Color3.fromRGB(12, 16, 24), panel = Color3.fromRGB(18, 24, 36), item = Color3.fromRGB(25, 33, 50),
			itemHover = Color3.fromRGB(33, 44, 66), accent = Color3.fromRGB(56, 145, 255), accentGrad = Color3.fromRGB(30, 95, 210),
			text = Color3.fromRGB(242, 247, 255), muted = Color3.fromRGB(145, 160, 185), border = Color3.fromRGB(48, 72, 115),
			on = Color3.fromRGB(56, 145, 255), off = Color3.fromRGB(48, 58, 78), isGlass = false,
			bgTrans = 0, panelTrans = 0, itemTrans = 0, gradC1 = Color3.fromRGB(18, 24, 36), gradC2 = Color3.fromRGB(12, 16, 24), gradRot = 90
		},
		["Solar Gold"] = {
			bg = Color3.fromRGB(22, 19, 11), panel = Color3.fromRGB(32, 28, 16), item = Color3.fromRGB(44, 38, 22),
			itemHover = Color3.fromRGB(58, 50, 29), accent = Color3.fromRGB(245, 190, 25), accentGrad = Color3.fromRGB(195, 135, 10),
			text = Color3.fromRGB(255, 252, 238), muted = Color3.fromRGB(185, 172, 135), border = Color3.fromRGB(105, 84, 32),
			on = Color3.fromRGB(245, 190, 25), off = Color3.fromRGB(68, 60, 40), isGlass = false,
			bgTrans = 0, panelTrans = 0, itemTrans = 0, gradC1 = Color3.fromRGB(32, 28, 16), gradC2 = Color3.fromRGB(22, 19, 11), gradRot = 90
		},
		["Glass Purple"] = {
			bg = Color3.fromRGB(255, 255, 255), panel = Color3.fromRGB(28, 20, 48), item = Color3.fromRGB(42, 30, 72),
			itemHover = Color3.fromRGB(62, 44, 105), accent = Color3.fromRGB(168, 85, 247), accentGrad = Color3.fromRGB(107, 33, 168),
			text = Color3.fromRGB(248, 245, 255), muted = Color3.fromRGB(185, 175, 215), border = Color3.fromRGB(145, 95, 225),
			on = Color3.fromRGB(168, 85, 247), off = Color3.fromRGB(65, 55, 95), isGlass = true,
			bgTrans = 0.24, panelTrans = 0.36, itemTrans = 0.28, gradC1 = Color3.fromRGB(58, 22, 105), gradC2 = Color3.fromRGB(16, 12, 32), gradRot = 135
		},
		["Glass Emerald"] = {
			bg = Color3.fromRGB(255, 255, 255), panel = Color3.fromRGB(16, 36, 30), item = Color3.fromRGB(24, 54, 45),
			itemHover = Color3.fromRGB(34, 76, 63), accent = Color3.fromRGB(16, 185, 129), accentGrad = Color3.fromRGB(4, 120, 87),
			text = Color3.fromRGB(240, 255, 250), muted = Color3.fromRGB(165, 205, 190), border = Color3.fromRGB(45, 175, 130),
			on = Color3.fromRGB(16, 185, 129), off = Color3.fromRGB(45, 72, 63), isGlass = true,
			bgTrans = 0.24, panelTrans = 0.36, itemTrans = 0.28, gradC1 = Color3.fromRGB(12, 74, 56), gradC2 = Color3.fromRGB(10, 22, 19), gradRot = 135
		},
		["Glass Crimson"] = {
			bg = Color3.fromRGB(255, 255, 255), panel = Color3.fromRGB(42, 16, 22), item = Color3.fromRGB(64, 24, 34),
			itemHover = Color3.fromRGB(88, 34, 48), accent = Color3.fromRGB(244, 63, 94), accentGrad = Color3.fromRGB(159, 18, 57),
			text = Color3.fromRGB(255, 242, 245), muted = Color3.fromRGB(215, 170, 180), border = Color3.fromRGB(215, 70, 95),
			on = Color3.fromRGB(244, 63, 94), off = Color3.fromRGB(80, 46, 55), isGlass = true,
			bgTrans = 0.24, panelTrans = 0.36, itemTrans = 0.28, gradC1 = Color3.fromRGB(95, 18, 38), gradC2 = Color3.fromRGB(24, 11, 15), gradRot = 135
		},
		["Glass Blue"] = {
			bg = Color3.fromRGB(255, 255, 255), panel = Color3.fromRGB(16, 28, 50), item = Color3.fromRGB(24, 42, 74),
			itemHover = Color3.fromRGB(34, 60, 104), accent = Color3.fromRGB(56, 189, 248), accentGrad = Color3.fromRGB(29, 78, 216),
			text = Color3.fromRGB(242, 248, 255), muted = Color3.fromRGB(165, 190, 225), border = Color3.fromRGB(70, 155, 235),
			on = Color3.fromRGB(56, 189, 248), off = Color3.fromRGB(46, 64, 96), isGlass = true,
			bgTrans = 0.24, panelTrans = 0.36, itemTrans = 0.28, gradC1 = Color3.fromRGB(18, 56, 115), gradC2 = Color3.fromRGB(10, 17, 32), gradRot = 135
		},
		["Glass Gold"] = {
			bg = Color3.fromRGB(255, 255, 255), panel = Color3.fromRGB(44, 36, 14), item = Color3.fromRGB(66, 54, 22),
			itemHover = Color3.fromRGB(92, 75, 30), accent = Color3.fromRGB(250, 204, 21), accentGrad = Color3.fromRGB(180, 120, 10),
			text = Color3.fromRGB(255, 252, 238), muted = Color3.fromRGB(220, 202, 150), border = Color3.fromRGB(225, 175, 45),
			on = Color3.fromRGB(250, 204, 21), off = Color3.fromRGB(82, 70, 40), isGlass = true,
			bgTrans = 0.24, panelTrans = 0.36, itemTrans = 0.28, gradC1 = Color3.fromRGB(105, 78, 16), gradC2 = Color3.fromRGB(24, 19, 9), gradRot = 135
		}
	}

	if not themes[designConfig.Theme] then
		designConfig.Theme = "Royal Purple"
	end

	local palette = {}
	for k, v in pairs(themes[designConfig.Theme]) do palette[k] = v end
	local themeListeners = {}

	local function registerThemeListener(fn)
		table.insert(themeListeners, fn)
	end

	local function applyTheme(themeName, shouldSave)
		local selected = themes[themeName]
		if not selected then return end
		designConfig.Theme = themeName
		for k, v in pairs(selected) do palette[k] = v end
		for _, fn in ipairs(themeListeners) do
			pcall(fn)
		end
		if shouldSave ~= false then
			saveDesignConfig()
		end
	end

	local currentFontScale = designConfig.FontScale
	local baseTextSizes = setmetatable({}, { __mode = "k" })
	local scalableContainers = setmetatable({}, { __mode = "k" })

	local function registerScalableContainer(guiObj, baseHeight)
		if not guiObj then return end
		scalableContainers[guiObj] = baseHeight
		local mult = math.max(1.0, currentFontScale)
		guiObj.Size = UDim2.new(guiObj.Size.X.Scale, guiObj.Size.X.Offset, guiObj.Size.Y.Scale, math.floor(baseHeight * mult + 0.5))
	end

	local function applyFontScaleToObject(obj)
		if not obj or not obj.Parent then return end
		if obj:GetAttribute("IgnoreFontScale") == true then return end
		if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
			local base = baseTextSizes[obj]
			if base == nil then
				base = obj.TextSize
				baseTextSizes[obj] = base
			end
			local maxAllowed = obj:GetAttribute("MaxScaledTextSize") or 22
			local scaled = math.clamp(math.floor(base * currentFontScale + 0.5), 8, maxAllowed)
			if obj.TextSize ~= scaled then
				obj.TextSize = scaled
			end
		end
	end

	local function setGlobalFontScale(newScale, shouldSave)
		currentFontScale = math.clamp(tonumber(newScale) or 1.0, 0.75, 1.35)
		designConfig.FontScale = currentFontScale
		local mult = math.max(1.0, currentFontScale)
		for guiObj, baseH in pairs(scalableContainers) do
			if guiObj and guiObj.Parent then
				pcall(function()
					guiObj.Size = UDim2.new(guiObj.Size.X.Scale, guiObj.Size.X.Offset, guiObj.Size.Y.Scale, math.floor(baseH * mult + 0.5))
				end)
			end
		end
		for _, obj in ipairs(screenGui:GetDescendants()) do
			pcall(applyFontScaleToObject, obj)
		end
		if shouldSave ~= false then
			saveDesignConfig()
		end
	end

	connect(screenGui.DescendantAdded, function(obj)
		if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
			task.defer(function()
				if obj and obj.Parent and isCurrent() then
					pcall(applyFontScaleToObject, obj)
				end
			end)
		end
	end)

	local function addCorner(inst, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius or 6)
		c.Parent = inst
		return c
	end

	local function addStroke(inst, color, thickness)
		local s = Instance.new("UIStroke")
		s.Color = color or palette.border
		s.Thickness = thickness or 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = inst
		return s
	end

	local function addGradient(inst, c1, c2, rot)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(1, c2)
		})
		g.Rotation = rot or 90
		g.Parent = inst
		return g
	end

	local function tweenObj(obj, duration, props, style)
		pcall(function()
			services.TweenService:Create(
				obj,
				TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				props
			):Play()
		end)
	end

	-- Sistema de notificaciones
	local notifHolder = Instance.new("Frame")
	notifHolder.Name = "Notifications"
	notifHolder.Size = UDim2.fromOffset(260, 300)
	notifHolder.Position = UDim2.new(1, -276, 1, -316)
	notifHolder.BackgroundTransparency = 1
	notifHolder.ZIndex = 120
	notifHolder.Parent = screenGui

	local notifLayout = Instance.new("UIListLayout")
	notifLayout.Padding = UDim.new(0, 6)
	notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notifLayout.Parent = notifHolder

	local function notify(title, text, duration)
		pcall(function()
			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, 0, 0, 52)
			card.BackgroundColor3 = palette.panel
			card.BackgroundTransparency = 1
			card.ClipsDescendants = true
			card.ZIndex = 121
			card.Parent = notifHolder
			addCorner(card, 8)
			local st = addStroke(card, palette.accent, 1.2)
			st.Transparency = 1

			local bar = Instance.new("Frame")
			bar.Size = UDim2.new(0, 4, 1, 0)
			bar.BackgroundColor3 = palette.accent
			bar.BorderSizePixel = 0
			bar.ZIndex = 122
			bar.Parent = card

			local tLbl = Instance.new("TextLabel")
			tLbl.Size = UDim2.new(1, -18, 0, 20)
			tLbl.Position = UDim2.fromOffset(12, 6)
			tLbl.BackgroundTransparency = 1
			tLbl.Text = tostring(title or titleText)
			tLbl.TextColor3 = palette.text
			tLbl.TextTransparency = 1
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 12
			tLbl:SetAttribute("IgnoreFontScale", true)
			tLbl.ZIndex = 122
			tLbl.Parent = card

			local dLbl = Instance.new("TextLabel")
			dLbl.Size = UDim2.new(1, -18, 0, 18)
			dLbl.Position = UDim2.fromOffset(12, 26)
			dLbl.BackgroundTransparency = 1
			dLbl.Text = tostring(text or "")
			dLbl.TextColor3 = palette.muted
			dLbl.TextTransparency = 1
			dLbl.TextXAlignment = Enum.TextXAlignment.Left
			dLbl.TextTruncate = Enum.TextTruncate.AtEnd
			dLbl.Font = Enum.Font.Gotham
			dLbl.TextSize = 11
			dLbl:SetAttribute("IgnoreFontScale", true)
			dLbl.ZIndex = 122
			dLbl.Parent = card

			local targetTrans = palette.isGlass and 0.18 or 0.05
			tweenObj(card, 0.25, { BackgroundTransparency = targetTrans })
			tweenObj(st, 0.25, { Transparency = 0 })
			tweenObj(tLbl, 0.25, { TextTransparency = 0 })
			tweenObj(dLbl, 0.25, { TextTransparency = 0 })

			task.delay(tonumber(duration) or 4, function()
				if not card or not card.Parent then return end
				tweenObj(card, 0.25, { BackgroundTransparency = 1 })
				tweenObj(st, 0.25, { Transparency = 1 })
				tweenObj(tLbl, 0.25, { TextTransparency = 1 })
				tweenObj(dLbl, 0.25, { TextTransparency = 1 })
				task.wait(0.28)
				if card and card.Parent then card:Destroy() end
			end)
		end)
	end

	-- Overlay para Dropdowns
	local dropdownOverlay = Instance.new("TextButton")
	dropdownOverlay.Name = "DropdownOverlay"
	dropdownOverlay.Size = UDim2.fromScale(1, 1)
	dropdownOverlay.BackgroundTransparency = 1
	dropdownOverlay.Text = ""
	dropdownOverlay.AutoButtonColor = false
	dropdownOverlay.Modal = false
	dropdownOverlay.Active = true
	dropdownOverlay.Visible = false
	dropdownOverlay.ZIndex = 90
	dropdownOverlay.Parent = screenGui

	local activeDropdownCloseFn = nil
	local function closeActiveDropdown()
		if type(activeDropdownCloseFn) == "function" then
			local fn = activeDropdownCloseFn
			activeDropdownCloseFn = nil
			pcall(fn)
		end
		dropdownOverlay.Visible = false
	end

	dropdownOverlay.MouseButton1Click:Connect(closeActiveDropdown)

	local function makeDraggable(frame, handle, onMoved)
		local dragging, moved, dragInput = false, false, nil
		local dragStart, startPos = Vector2.zero, frame.Position

		connect(handle.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				closeActiveDropdown()
				dragging = true
				moved = false
				dragStart = input.Position
				startPos = frame.Position
				dragInput = input
				connect(input.Changed, function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
						if type(onMoved) == "function" then onMoved(moved) end
					end
				end)
			end
		end)

		connect(handle.InputChanged, function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)

		connect(services.UserInputService.InputChanged, function(input)
			if dragging and input == dragInput then
				local delta = input.Position - dragStart
				if delta.Magnitude > 5 then moved = true end
				frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
	end

	-- Ventana Principal
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.fromOffset(690, 455)
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.BackgroundColor3 = palette.bg
	mainFrame.BackgroundTransparency = palette.bgTrans
	mainFrame.Visible = options.StartVisible ~= false
	mainFrame.Parent = screenGui
	addCorner(mainFrame, 10)

	local mainStroke = addStroke(mainFrame, palette.accent, 1.5)
	local mainGrad = addGradient(mainFrame, palette.gradC1, palette.gradC2, palette.gradRot)
	mainGrad.Enabled = palette.isGlass

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = fixedScale
	uiScale.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 40)
	topBar.BackgroundColor3 = Color3.new(1, 1, 1)
	topBar.BackgroundTransparency = palette.isGlass and 0.35 or 0
	topBar.Parent = mainFrame
	addCorner(topBar, 10)
	local topGrad = addGradient(topBar, palette.panel, palette.bg, 0)
	makeDraggable(mainFrame, topBar)

	local accentLine = Instance.new("Frame")
	accentLine.Size = UDim2.new(1, 0, 0, 2)
	accentLine.Position = UDim2.new(0, 0, 1, -2)
	accentLine.BackgroundColor3 = palette.accent
	accentLine.BorderSizePixel = 0
	accentLine.Parent = topBar

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -110, 1, 0)
	titleLbl.Position = UDim2.fromOffset(14, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = titleText
	titleLbl.TextColor3 = palette.text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 13
	titleLbl:SetAttribute("MaxScaledTextSize", 16)
	titleLbl.Parent = topBar

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.fromOffset(30, 24)
	minBtn.Position = UDim2.new(1, -72, 0.5, -12)
	minBtn.BackgroundColor3 = palette.item
	minBtn.BackgroundTransparency = palette.itemTrans
	minBtn.Text = "-"
	minBtn.TextColor3 = palette.text
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 14
	minBtn:SetAttribute("IgnoreFontScale", true)
	minBtn.Parent = topBar
	addCorner(minBtn, 6)

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(30, 24)
	closeBtn.Position = UDim2.new(1, -36, 0.5, -12)
	closeBtn.BackgroundColor3 = Color3.fromRGB(185, 50, 68)
	closeBtn.BackgroundTransparency = palette.isGlass and 0.15 or 0
	closeBtn.Text = "X"
	closeBtn.TextColor3 = palette.text
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn:SetAttribute("IgnoreFontScale", true)
	closeBtn.Parent = topBar
	addCorner(closeBtn, 6)

	local bodyFrame = Instance.new("Frame")
	bodyFrame.Size = UDim2.new(1, 0, 1, -40)
	bodyFrame.Position = UDim2.fromOffset(0, 40)
	bodyFrame.BackgroundTransparency = 1
	bodyFrame.Parent = mainFrame

	local sideNav = Instance.new("ScrollingFrame")
	sideNav.Size = UDim2.new(0, 162, 1, -12)
	sideNav.Position = UDim2.fromOffset(8, 6)
	sideNav.BackgroundColor3 = palette.panel
	sideNav.BackgroundTransparency = palette.panelTrans
	sideNav.ScrollBarThickness = 2
	sideNav.CanvasSize = UDim2.fromOffset(0, 0)
	sideNav.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sideNav.Parent = bodyFrame
	addCorner(sideNav, 8)
	local sideStroke = addStroke(sideNav, palette.border, 1)

	local sideList = Instance.new("UIListLayout")
	sideList.Padding = UDim.new(0, 4)
	sideList.SortOrder = Enum.SortOrder.LayoutOrder
	sideList.Parent = sideNav

	local sidePad = Instance.new("UIPadding")
	sidePad.PaddingTop = UDim.new(0, 6)
	sidePad.PaddingBottom = UDim.new(0, 6)
	sidePad.PaddingLeft = UDim.new(0, 6)
	sidePad.PaddingRight = UDim.new(0, 6)
	sidePad.Parent = sideNav

	local pagesHolder = Instance.new("Frame")
	pagesHolder.Size = UDim2.new(1, -182, 1, -12)
	pagesHolder.Position = UDim2.fromOffset(176, 6)
	pagesHolder.BackgroundColor3 = palette.panel
	pagesHolder.BackgroundTransparency = palette.panelTrans
	pagesHolder.Parent = bodyFrame
	addCorner(pagesHolder, 8)
	local pagesStroke = addStroke(pagesHolder, palette.border, 1)

	local isMinimized = false
	minBtn.MouseButton1Click:Connect(function()
		closeActiveDropdown()
		isMinimized = not isMinimized
		bodyFrame.Visible = not isMinimized
		tweenObj(mainFrame, 0.2, { Size = isMinimized and UDim2.fromOffset(690, 40) or UDim2.fromOffset(690, 455) })
		minBtn.Text = isMinimized and "+" or "-"
	end)

	closeBtn.MouseButton1Click:Connect(function()
		closeActiveDropdown()
		mainFrame.Visible = false
	end)

	connect(services.UserInputService.InputBegan, function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift and mainFrame.Parent then
			closeActiveDropdown()
			mainFrame.Visible = not mainFrame.Visible
		end
	end)

	-- Botón Flotante (Móvil / PC)
	local floatingBtn = Instance.new("TextButton")
	floatingBtn.Name = "FloatingToggleBtn"
	floatingBtn.Size = UDim2.fromOffset(46, 46)
	floatingBtn.Position = UDim2.new(0, 16, 0.5, -23)
	floatingBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	floatingBtn.BackgroundTransparency = palette.isGlass and 0.15 or 0
	floatingBtn.Text = floatText
	floatingBtn.TextColor3 = palette.text
	floatingBtn.Font = Enum.Font.GothamBold
	floatingBtn.TextSize = 14
	floatingBtn:SetAttribute("IgnoreFontScale", true)
	floatingBtn.Visible = options.StartVisible ~= false
	floatingBtn.ZIndex = 20
	floatingBtn.Parent = screenGui
	addCorner(floatingBtn, 23)
	local floatGrad = addGradient(floatingBtn, palette.accent, palette.accentGrad, 45)
	local floatStroke = addStroke(floatingBtn, palette.text, 1.2)

	local wasDragged = false
	makeDraggable(floatingBtn, floatingBtn, function(didMove)
		wasDragged = didMove
	end)

	floatingBtn.MouseButton1Click:Connect(function()
		if wasDragged then
			wasDragged = false
			return
		end
		if mainFrame and mainFrame.Parent then
			closeActiveDropdown()
			mainFrame.Visible = not mainFrame.Visible
		end
	end)

	registerThemeListener(function()
		mainFrame.BackgroundColor3 = palette.bg
		mainFrame.BackgroundTransparency = palette.bgTrans
		mainGrad.Enabled = palette.isGlass
		mainGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, palette.gradC1),
			ColorSequenceKeypoint.new(1, palette.gradC2)
		})
		mainGrad.Rotation = palette.gradRot
		mainStroke.Color = palette.accent
		topBar.BackgroundTransparency = palette.isGlass and 0.35 or 0
		if palette.isGlass then
			topGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette.gradC1), ColorSequenceKeypoint.new(1, palette.panel) })
		else
			topGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette.panel), ColorSequenceKeypoint.new(1, palette.bg) })
		end
		accentLine.BackgroundColor3 = palette.accent
		titleLbl.TextColor3 = palette.text
		minBtn.BackgroundColor3 = palette.item
		minBtn.BackgroundTransparency = palette.itemTrans
		closeBtn.BackgroundTransparency = palette.isGlass and 0.15 or 0
		sideNav.BackgroundColor3 = palette.panel
		sideNav.BackgroundTransparency = palette.panelTrans
		sideStroke.Color = palette.border
		pagesHolder.BackgroundColor3 = palette.panel
		pagesHolder.BackgroundTransparency = palette.panelTrans
		pagesStroke.Color = palette.border
		floatingBtn.BackgroundTransparency = palette.isGlass and 0.15 or 0
		floatGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette.accent), ColorSequenceKeypoint.new(1, palette.accentGrad) })
		floatStroke.Color = palette.text
	end)

	local allTabRegistry = {}
	local activeSingleTabIndex = 1
	local navOrderCounter = 0

	local function applyTabVisibility()
		for i, entry in ipairs(allTabRegistry) do
			local isShown = (i == activeSingleTabIndex)
			entry.page.Visible = isShown
			tweenObj(entry.navBtn, 0.15, {
				BackgroundColor3 = isShown and palette.accent or palette.item,
				BackgroundTransparency = isShown and (palette.isGlass and 0.12 or 0) or palette.itemTrans
			})
		end
	end

	registerThemeListener(applyTabVisibility)

	local windowObj = {}
	windowObj.ScreenGui = screenGui
	windowObj.MainFrame = mainFrame
	windowObj.FloatingButton = floatingBtn
	windowObj.ThemeOrder = themeOrder

	function windowObj:Notify(title, text, duration)
		notify(title, text, duration)
	end

	function windowObj:SetVisible(visible)
		closeActiveDropdown()
		mainFrame.Visible = (visible == true)
		floatingBtn.Visible = true
	end

	function windowObj:SetTheme(themeName, save)
		applyTheme(themeName, save ~= false)
	end

	function windowObj:GetTheme()
		return designConfig.Theme
	end

	function windowObj:SetFontScale(scale, save)
		setGlobalFontScale(scale, save ~= false)
	end

	function windowObj:GetFontScale()
		return currentFontScale
	end

	function windowObj:Destroy()
		closeActiveDropdown()
		_G.ProyectadosUIGeneration = (_G.ProyectadosUIGeneration or 0) + 1
		if screenGui and screenGui.Parent then
			screenGui:Destroy()
		end
	end

	function windowObj:AddTab(tabName, iconText)
		local page = Instance.new("ScrollingFrame")
		page.Name = tostring(tabName) .. "Page"
		page.Size = UDim2.new(1, 0, 1, 0)
		page.BackgroundTransparency = 1
		page.ScrollBarThickness = 3
		page.CanvasSize = UDim2.fromOffset(0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = (#allTabRegistry == 0)
		page.Parent = pagesHolder

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = page

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = page

		navOrderCounter = navOrderCounter + 1
		local navBtn = Instance.new("TextButton")
		navBtn.LayoutOrder = navOrderCounter
		navBtn.Size = UDim2.new(1, 0, 0, 28)
		navBtn.BackgroundColor3 = (#allTabRegistry == 0) and palette.accent or palette.item
		navBtn.BackgroundTransparency = (#allTabRegistry == 0) and (palette.isGlass and 0.12 or 0) or palette.itemTrans
		navBtn.Text = (iconText and (iconText .. "  ") or "") .. tostring(tabName)
		navBtn.TextColor3 = palette.text
		navBtn.TextXAlignment = Enum.TextXAlignment.Left
		navBtn.TextTruncate = Enum.TextTruncate.AtEnd
		navBtn.Font = Enum.Font.GothamSemibold
		navBtn.TextSize = 11
		navBtn:SetAttribute("MaxScaledTextSize", 14)
		navBtn.Parent = sideNav
		addCorner(navBtn, 6)
		registerScalableContainer(navBtn, 28)

		local navPad = Instance.new("UIPadding")
		navPad.PaddingLeft = UDim.new(0, 8)
		navPad.PaddingRight = UDim.new(0, 6)
		navPad.Parent = navBtn

		local idx = #allTabRegistry + 1
		allTabRegistry[idx] = { index = idx, name = tabName, page = page, navBtn = navBtn }

		local function activateTab()
			closeActiveDropdown()
			activeSingleTabIndex = idx
			applyTabVisibility()
		end

		navBtn.MouseButton1Click:Connect(activateTab)
		navBtn.MouseEnter:Connect(function()
			if activeSingleTabIndex ~= idx then
				tweenObj(navBtn, 0.12, { BackgroundColor3 = palette.itemHover })
			end
		end)
		navBtn.MouseLeave:Connect(function()
			if activeSingleTabIndex ~= idx then
				tweenObj(navBtn, 0.12, { BackgroundColor3 = palette.item })
			end
		end)

		local orderCounter = 0
		local function nextOrder()
			orderCounter = orderCounter + 1
			return orderCounter
		end

		local tabApi = { Name = tabName }
		function tabApi:Show() activateTab() end

		function tabApi:AddLabel(text)
			local lbl = Instance.new("TextLabel")
			lbl.LayoutOrder = nextOrder()
			lbl.Size = UDim2.new(1, 0, 0, 22)
			lbl.AutomaticSize = Enum.AutomaticSize.Y
			lbl.BackgroundColor3 = palette.item
			lbl.BackgroundTransparency = palette.isGlass and 0.58 or 0.5
			lbl.Text = tostring(text or "")
			lbl.TextColor3 = palette.text
			lbl.TextWrapped = true
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 11
			lbl:SetAttribute("MaxScaledTextSize", 16)
			lbl.Parent = page
			addCorner(lbl, 5)
			local p = Instance.new("UIPadding")
			p.PaddingTop = UDim.new(0, 4)
			p.PaddingBottom = UDim.new(0, 4)
			p.PaddingLeft = UDim.new(0, 8)
			p.PaddingRight = UDim.new(0, 8)
			p.Parent = lbl

			registerThemeListener(function()
				lbl.BackgroundColor3 = palette.item
				lbl.BackgroundTransparency = palette.isGlass and 0.58 or 0.5
			end)
			return lbl
		end

		function tabApi:AddButton(text, callback)
			local btn = Instance.new("TextButton")
			btn.LayoutOrder = nextOrder()
			btn.Size = UDim2.new(1, 0, 0, 30)
			btn.BackgroundColor3 = palette.item
			btn.BackgroundTransparency = palette.itemTrans
			btn.Text = tostring(text or "Button")
			btn.TextColor3 = palette.text
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn:SetAttribute("MaxScaledTextSize", 16)
			btn.Parent = page
			addCorner(btn, 6)
			local st = addStroke(btn, palette.border, 1)
			registerScalableContainer(btn, 30)

			btn.MouseEnter:Connect(function()
				tweenObj(btn, 0.12, { BackgroundColor3 = palette.itemHover })
				tweenObj(st, 0.12, { Color = palette.accent })
			end)
			btn.MouseLeave:Connect(function()
				tweenObj(btn, 0.12, { BackgroundColor3 = palette.item })
				tweenObj(st, 0.12, { Color = palette.border })
			end)
			btn.MouseButton1Click:Connect(function()
				closeActiveDropdown()
				if type(callback) == "function" then pcall(callback) end
			end)

			registerThemeListener(function()
				btn.BackgroundColor3 = palette.item
				btn.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
			end)
			return btn
		end

		function tabApi:AddSwitch(text, callback)
			local state = false
			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, 32)
			holder.BackgroundColor3 = palette.item
			holder.BackgroundTransparency = palette.itemTrans
			holder.Parent = page
			addCorner(holder, 6)
			local st = addStroke(holder, palette.border, 1)
			registerScalableContainer(holder, 32)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -64, 1, 0)
			lbl.Position = UDim2.fromOffset(10, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(text or "Switch")
			lbl.TextColor3 = palette.text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 16)
			lbl.Parent = holder

			local track = Instance.new("TextButton")
			track.Size = UDim2.fromOffset(42, 20)
			track.Position = UDim2.new(1, -50, 0.5, -10)
			track.BackgroundColor3 = palette.off
			track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			track.Text = ""
			track.AutoButtonColor = false
			track.Parent = holder
			addCorner(track, 10)

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(14, 14)
			knob.Position = UDim2.fromOffset(3, 3)
			knob.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
			knob.Parent = track
			addCorner(knob, 7)

			local swObj = {}
			local function setState(newVal, fireCb)
				state = (newVal == true)
				tweenObj(track, 0.16, { BackgroundColor3 = state and palette.on or palette.off })
				tweenObj(knob, 0.16, { Position = state and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3) })
				if fireCb ~= false and type(callback) == "function" then
					pcall(callback, state)
				end
			end

			function swObj:Set(val) setState(val, true) end
			function swObj:Get() return state end

			track.MouseButton1Click:Connect(function() setState(not state, true) end)
			holder.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					setState(not state, true)
				end
			end)

			registerThemeListener(function()
				holder.BackgroundColor3 = palette.item
				holder.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
				track.BackgroundColor3 = state and palette.on or palette.off
				track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			end)

			return swObj
		end

		function tabApi:AddTextBox(labelText, callback, opts)
			opts = opts or {}
			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, 34)
			holder.BackgroundColor3 = palette.item
			holder.BackgroundTransparency = palette.itemTrans
			holder.Parent = page
			addCorner(holder, 6)
			local st = addStroke(holder, palette.border, 1)
			registerScalableContainer(holder, 34)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.54, -10, 1, 0)
			lbl.Position = UDim2.fromOffset(10, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(labelText or "Input")
			lbl.TextColor3 = palette.text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 15)
			lbl.Parent = holder

			local box = Instance.new("TextBox")
			box.Size = UDim2.new(0.44, -6, 0, 24)
			box.Position = UDim2.new(0.56, 0, 0.5, -12)
			box.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
			box.BackgroundTransparency = palette.isGlass and 0.25 or 0
			box.Text = tostring(opts.default or "")
			box.PlaceholderText = tostring(opts.placeholder or "Enter value...")
			box.TextColor3 = palette.text
			box.PlaceholderColor3 = palette.muted
			box.Font = Enum.Font.Gotham
			box.TextSize = 11
			box:SetAttribute("MaxScaledTextSize", 14)
			box.ClearTextOnFocus = (opts.clear == true)
			box.Parent = holder
			addCorner(box, 5)
			local boxSt = addStroke(box, palette.border, 1)

			box.Focused:Connect(function()
				tweenObj(boxSt, 0.15, { Color = palette.accent })
			end)
			box.FocusLost:Connect(function()
				tweenObj(boxSt, 0.15, { Color = palette.border })
				if type(callback) == "function" then pcall(callback, box.Text) end
			end)

			registerThemeListener(function()
				holder.BackgroundColor3 = palette.item
				holder.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
				box.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
				box.BackgroundTransparency = palette.isGlass and 0.25 or 0
				boxSt.Color = palette.border
			end)

			return box
		end

		function tabApi:AddDropdown(labelText, callback, opts)
			opts = opts or {}
			local items = {}
			local selectedVal = nil
			local isOpen = false
			local multiToggleMode = (opts.multiToggle == true)

			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, 34)
			holder.BackgroundColor3 = palette.item
			holder.BackgroundTransparency = palette.itemTrans
			holder.Parent = page
			addCorner(holder, 6)
			local st = addStroke(holder, palette.border, 1)
			registerScalableContainer(holder, 34)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.38, -10, 1, 0)
			lbl.Position = UDim2.fromOffset(10, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(labelText or "Dropdown")
			lbl.TextColor3 = palette.text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 15)
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Parent = holder

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0.60, -6, 0, 24)
			btn.Position = UDim2.new(0.40, 0, 0.5, -12)
			btn.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
			btn.BackgroundTransparency = palette.isGlass and 0.25 or 0
			btn.Text = "Select... ▼"
			btn.TextColor3 = palette.text
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 11
			btn:SetAttribute("MaxScaledTextSize", 14)
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Active = true
			btn.Parent = holder
			addCorner(btn, 5)
			local btnSt = addStroke(btn, palette.border, 1)

			local menuFrame = Instance.new("ScrollingFrame")
			menuFrame.Name = "DropdownMenu"
			menuFrame.BackgroundColor3 = palette.panel
			menuFrame.BackgroundTransparency = palette.isGlass and 0.14 or 0
			menuFrame.ScrollBarThickness = 3
			menuFrame.ScrollingEnabled = true
			menuFrame.CanvasSize = UDim2.fromOffset(0, 0)
			menuFrame.Visible = false
			menuFrame.Active = true
			menuFrame.ZIndex = 95
			menuFrame.Parent = dropdownOverlay
			addCorner(menuFrame, 6)
			local menuSt = addStroke(menuFrame, palette.accent, 1.5)

			local menuLayout = Instance.new("UIListLayout")
			menuLayout.Padding = UDim.new(0, 3)
			menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
			menuLayout.Parent = menuFrame

			local menuPad = Instance.new("UIPadding")
			menuPad.PaddingTop = UDim.new(0, 4)
			menuPad.PaddingBottom = UDim.new(0, 4)
			menuPad.PaddingLeft = UDim.new(0, 4)
			menuPad.PaddingRight = UDim.new(0, 4)
			menuPad.Parent = menuFrame

			local function syncMenuCanvas()
				local contentY = menuLayout.AbsoluteContentSize.Y + 8
				menuFrame.CanvasSize = UDim2.fromOffset(0, math.max(contentY, 28))
			end
			connect(menuLayout:GetPropertyChangedSignal("AbsoluteContentSize"), syncMenuCanvas)

			local function getOptionHeight()
				return math.floor(24 * math.max(1.0, currentFontScale) + 0.5)
			end

			local function rebuildMenu()
				for _, child in ipairs(menuFrame:GetChildren()) do
					if child:IsA("TextButton") then child:Destroy() end
				end
				local optH = getOptionHeight()
				for i, val in ipairs(items) do
					local isMarked = false
					if type(opts.isSelected) == "function" then
						local okM, resM = pcall(opts.isSelected, val)
						isMarked = okM and (resM == true)
					else
						isMarked = (selectedVal == val)
					end

					local optBtn = Instance.new("TextButton")
					optBtn.LayoutOrder = i
					optBtn.Size = UDim2.new(1, -6, 0, optH)
					optBtn.BackgroundColor3 = isMarked and palette.accent or palette.item
					optBtn.BackgroundTransparency = isMarked and (palette.isGlass and 0.1 or 0) or palette.itemTrans
					optBtn.Text = (isMarked and multiToggleMode and "✔ " or "") .. tostring(val)
					optBtn.TextColor3 = palette.text
					optBtn.Font = Enum.Font.Gotham
					optBtn.TextSize = 11
					optBtn:SetAttribute("MaxScaledTextSize", 14)
					optBtn.TextXAlignment = Enum.TextXAlignment.Left
					optBtn.TextTruncate = Enum.TextTruncate.AtEnd
					optBtn.ZIndex = 96
					optBtn.Parent = menuFrame
					addCorner(optBtn, 4)
					applyFontScaleToObject(optBtn)

					local optPad = Instance.new("UIPadding")
					optPad.PaddingLeft = UDim.new(0, 6)
					optPad.PaddingRight = UDim.new(0, 6)
					optPad.Parent = optBtn

					optBtn.MouseButton1Click:Connect(function()
						selectedVal = val
						if not multiToggleMode then
							btn.Text = tostring(val) .. " ▼"
							closeActiveDropdown()
						end
						if type(callback) == "function" then pcall(callback, val) end
						if multiToggleMode and isOpen then rebuildMenu() end
					end)
				end
				syncMenuCanvas()
			end

			local function closeMenu()
				isOpen = false
				menuFrame.Visible = false
			end

			local function positionAndOpenMenu()
				if #items == 0 then
					btn.Text = "Empty (0) ▼"
					return
				end
				rebuildMenu()
				local absPos = btn.AbsolutePosition
				local absSize = btn.AbsoluteSize
				local rowHeight = getOptionHeight() + 3
				local desiredHeight = math.min(#items * rowHeight + 10, 195)
				local screenHeight = dropdownOverlay.AbsoluteSize.Y
				local screenWidth = dropdownOverlay.AbsoluteSize.X
				local openUpwards = (absPos.Y + absSize.Y + desiredHeight > screenHeight - 8) and (absPos.Y > desiredHeight + 8)
				local posY = openUpwards and (absPos.Y - desiredHeight - 2) or (absPos.Y + absSize.Y + 2)
				local width = math.clamp(math.max(absSize.X, 175), 140, math.max(140, screenWidth - 16))
				local posX = math.clamp(absPos.X, 8, math.max(8, screenWidth - width - 8))

				menuFrame.Position = UDim2.fromOffset(posX, posY)
				menuFrame.Size = UDim2.fromOffset(width, desiredHeight)
				menuFrame.Visible = true
				dropdownOverlay.Visible = true
				isOpen = true
				activeDropdownCloseFn = closeMenu
				syncMenuCanvas()
			end

			btn.MouseButton1Click:Connect(function()
				if isOpen then closeActiveDropdown() else closeActiveDropdown(); positionAndOpenMenu() end
			end)

			registerThemeListener(function()
				holder.BackgroundColor3 = palette.item
				holder.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
				btn.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
				btn.BackgroundTransparency = palette.isGlass and 0.25 or 0
				btnSt.Color = palette.border
				menuFrame.BackgroundColor3 = palette.panel
				menuFrame.BackgroundTransparency = palette.isGlass and 0.14 or 0
				menuSt.Color = palette.accent
			end)

			local dd = {}
			function dd:Add(val)
				table.insert(items, val)
				if not multiToggleMode and selectedVal == nil then
					selectedVal = val
					btn.Text = tostring(val) .. " ▼"
				elseif multiToggleMode then
					btn.Text = string.format("Select (%d) ▼", #items)
				end
				if isOpen then rebuildMenu() end
			end
			function dd:Select(val)
				for _, v in ipairs(items) do
					if v == val then
						selectedVal = val
						btn.Text = tostring(val) .. " ▼"
						return true
					end
				end
				return false
			end
			function dd:SetButtonText(newText)
				btn.Text = tostring(newText or "Select... ▼")
			end
			function dd:Clear()
				if isOpen then closeActiveDropdown() end
				table.clear(items)
				selectedVal = nil
				btn.Text = "Select... ▼"
				rebuildMenu()
			end
			function dd:SetValues(list)
				self:Clear()
				for _, v in ipairs(list or {}) do self:Add(v) end
			end
			function dd:GetValue() return selectedVal end
			function dd:GetCount() return #items end
			return dd
		end

		return tabApi
	end

	-- Método opcional para añadir la pestaña Design (temas + tamaño de fuente) automáticamente
	function windowObj:AddDesignTab(tabName, iconText)
		local designTab = self:AddTab(tabName or "Design", iconText or "🎨")
		designTab:AddLabel("INTERFACE THEMES")
		local activeThemeLbl = designTab:AddLabel("Active Theme: " .. designConfig.Theme)

		local themeDd = designTab:AddDropdown("Select Theme", function(tName)
			applyTheme(tName, true)
			activeThemeLbl.Text = "Active Theme: " .. tName
			notify("Theme Saved", "Theme applied: " .. tName, 2.5)
		end)
		for _, tName in ipairs(themeOrder) do themeDd:Add(tName) end
		themeDd:Select(designConfig.Theme)

		designTab:AddLabel("FONT SIZE (AUTO-SAVED)")
		local fontScaleLbl = designTab:AddLabel(string.format("Current Font Scale: %d%%", math.floor(currentFontScale * 100 + 0.5)))

		local fontScaleDd = designTab:AddDropdown("Font Scale Preset", function(opt)
			local pct = tonumber(tostring(opt):match("(%d+)"))
			if pct then
				setGlobalFontScale(pct / 100, true)
				fontScaleLbl.Text = string.format("Current Font Scale: %d%%", pct)
			end
		end)
		for _, pct in ipairs({80, 90, 100, 110, 120, 130}) do fontScaleDd:Add(tostring(pct) .. "%") end
		fontScaleDd:Select(tostring(math.floor(currentFontScale * 100 + 0.5)) .. "%")

		designTab:AddButton("Font Size + (Bigger)", function()
			setGlobalFontScale(currentFontScale + 0.05, true)
			fontScaleLbl.Text = string.format("Current Font Scale: %d%%", math.floor(currentFontScale * 100 + 0.5))
		end)

		designTab:AddButton("Font Size - (Smaller)", function()
			setGlobalFontScale(currentFontScale - 0.05, true)
			fontScaleLbl.Text = string.format("Current Font Scale: %d%%", math.floor(currentFontScale * 100 + 0.5))
		end)

		designTab:AddButton("Reset Design (Default)", function()
			applyTheme("Royal Purple", true)
			themeDd:Select("Royal Purple")
			activeThemeLbl.Text = "Active Theme: Royal Purple"
			setGlobalFontScale(1.0, true)
			fontScaleDd:Select("100%")
			fontScaleLbl.Text = "Current Font Scale: 100%"
			notify("Design Reset", "Default theme & font scale restored.", 2.5)
		end)

		return designTab
	end

	return windowObj
end

return ProyectadosUI
