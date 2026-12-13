--!nonstrict
-- ProyectadosUI Library v6 - REDISEÑO TOTAL (sin sombra)
--
-- Layout nuevo:
--  * Header: logo, título/subtítulo, botón de menú y controles tipo "semáforo"
--  * Barra lateral colapsable: solo iconos o iconos + texto (botón ≡)
--  * Contenido en TARJETAS agrupadas con divisores finos (estilo "ajustes")
--  * Pestaña activa con indicador lateral + fondo tintado
--  * Notificaciones tipo toast que entran deslizándose 
--
-- API compatible con V4/V5:
--  CreateWindow, AddTab, AddLabel, AddButton, AddSwitch, AddTextBox, AddDropdown,
--  AddSlider, AddKeybind, AddSection, AddDesignTab, Notify, SetVisible, SetTheme...
--
-- Novedades de API:
--  * AddLabel("TEXTO EN MAYÚSCULAS") se convierte solo en encabezado de sección
--    (AddLabel(text, {header = true/false}) para forzarlo)
--  * tab:NewGroup()  -> cierra la tarjeta actual y empieza otra
--  * tab:AddColorChoices(label, {{name=, color=, glass=}}, callback, default)
--  * AddSlider(..., {onRelease = fn}) se llama al soltar el slider
--  * CreateWindow({Subtitle = "...", SidebarOpen = true/false})
--  * win:SetSidebarOpen(bool)

local ProyectadosUI = {}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer

export type SwitchObject = {
	Set: (self: SwitchObject, value: boolean, silent: boolean?) -> (),
	Get: (self: SwitchObject) -> boolean,
}

export type SliderObject = {
	Set: (self: SliderObject, value: number, silent: boolean?) -> (),
	Get: (self: SliderObject) -> number,
}

export type KeybindObject = {
	Set: (self: KeybindObject, key: Enum.KeyCode?) -> (),
	Get: (self: KeybindObject) -> Enum.KeyCode?,
}

export type ChoicesObject = {
	Select: (self: ChoicesObject, name: string, silent: boolean?) -> (),
	Get: (self: ChoicesObject) -> string?,
}

export type DropdownObject = {
	Add: (self: DropdownObject, value: any) -> (),
	Select: (self: DropdownObject, value: any) -> boolean,
	SetButtonText: (self: DropdownObject, text: string) -> (),
	Clear: (self: DropdownObject) -> (),
	SetValues: (self: DropdownObject, list: { any }) -> (),
	GetValue: (self: DropdownObject) -> any,
	GetCount: (self: DropdownObject) -> number,
}

-- ============================ UTILIDADES ============================

local function safeCall(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[ProyectadosUI] " .. tostring(err))
	end
end

local function newMaid()
	local maid = { _items = {} }
	function maid:Connect(signal, fn)
		if not signal then return nil end
		local conn = signal:Connect(fn)
		table.insert(self._items, conn)
		return conn
	end
	function maid:Clean()
		for _, c in ipairs(self._items) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(self._items)
	end
	return maid
end

local function isPointerInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- ============================== TEMAS ==============================

local rgb = Color3.fromRGB

local function solid(t)
	t.isGlass = false
	t.bgTrans, t.panelTrans, t.itemTrans = 0, 0, 0
	t.gradC1, t.gradC2, t.gradRot = t.panel, t.bg, 90
	return t
end

local function glass(t)
	t.bg = rgb(255, 255, 255)
	t.isGlass = true
	t.bgTrans, t.panelTrans, t.itemTrans = 0.24, 0.36, 0.28
	t.gradRot = 135
	return t
end

local THEME_ORDER = {
	"Royal Purple", "Emerald Dark", "Crimson Red", "Neon Blue", "Solar Gold",
	"Glass Purple", "Glass Emerald", "Glass Crimson", "Glass Blue", "Glass Gold",
}

local THEMES = {
	["Royal Purple"] = solid({
		bg = rgb(15, 15, 22), panel = rgb(22, 20, 32), item = rgb(30, 28, 44), itemHover = rgb(40, 37, 58),
		accent = rgb(138, 43, 226), accentGrad = rgb(95, 25, 185), text = rgb(245, 245, 252),
		muted = rgb(150, 150, 170), border = rgb(65, 52, 98), on = rgb(75, 215, 130), off = rgb(55, 53, 70),
	}),
	["Emerald Dark"] = solid({
		bg = rgb(13, 19, 17), panel = rgb(19, 28, 25), item = rgb(26, 38, 34), itemHover = rgb(34, 50, 45),
		accent = rgb(16, 185, 129), accentGrad = rgb(5, 135, 95), text = rgb(240, 252, 248),
		muted = rgb(145, 170, 160), border = rgb(45, 85, 70), on = rgb(16, 185, 129), off = rgb(48, 62, 57),
	}),
	["Crimson Red"] = solid({
		bg = rgb(20, 13, 15), panel = rgb(29, 19, 22), item = rgb(40, 26, 30), itemHover = rgb(52, 34, 39),
		accent = rgb(225, 45, 75), accentGrad = rgb(165, 25, 50), text = rgb(252, 242, 244),
		muted = rgb(170, 145, 150), border = rgb(90, 45, 55), on = rgb(75, 215, 130), off = rgb(65, 48, 52),
	}),
	["Neon Blue"] = solid({
		bg = rgb(12, 16, 24), panel = rgb(18, 24, 36), item = rgb(25, 33, 50), itemHover = rgb(33, 44, 66),
		accent = rgb(56, 145, 255), accentGrad = rgb(30, 95, 210), text = rgb(242, 247, 255),
		muted = rgb(145, 160, 185), border = rgb(48, 72, 115), on = rgb(56, 145, 255), off = rgb(48, 58, 78),
	}),
	["Solar Gold"] = solid({
		bg = rgb(22, 19, 11), panel = rgb(32, 28, 16), item = rgb(44, 38, 22), itemHover = rgb(58, 50, 29),
		accent = rgb(245, 190, 25), accentGrad = rgb(195, 135, 10), text = rgb(255, 252, 238),
		muted = rgb(185, 172, 135), border = rgb(105, 84, 32), on = rgb(245, 190, 25), off = rgb(68, 60, 40),
	}),
	["Glass Purple"] = glass({
		panel = rgb(28, 20, 48), item = rgb(42, 30, 72), itemHover = rgb(62, 44, 105),
		accent = rgb(168, 85, 247), accentGrad = rgb(107, 33, 168), text = rgb(248, 245, 255),
		muted = rgb(185, 175, 215), border = rgb(145, 95, 225), on = rgb(168, 85, 247), off = rgb(65, 55, 95),
		gradC1 = rgb(58, 22, 105), gradC2 = rgb(16, 12, 32),
	}),
	["Glass Emerald"] = glass({
		panel = rgb(16, 36, 30), item = rgb(24, 54, 45), itemHover = rgb(34, 76, 63),
		accent = rgb(16, 185, 129), accentGrad = rgb(4, 120, 87), text = rgb(240, 255, 250),
		muted = rgb(165, 205, 190), border = rgb(45, 175, 130), on = rgb(16, 185, 129), off = rgb(45, 72, 63),
		gradC1 = rgb(12, 74, 56), gradC2 = rgb(10, 22, 19),
	}),
	["Glass Crimson"] = glass({
		panel = rgb(42, 16, 22), item = rgb(64, 24, 34), itemHover = rgb(88, 34, 48),
		accent = rgb(244, 63, 94), accentGrad = rgb(159, 18, 57), text = rgb(255, 242, 245),
		muted = rgb(215, 170, 180), border = rgb(215, 70, 95), on = rgb(244, 63, 94), off = rgb(80, 46, 55),
		gradC1 = rgb(95, 18, 38), gradC2 = rgb(24, 11, 15),
	}),
	["Glass Blue"] = glass({
		panel = rgb(16, 28, 50), item = rgb(24, 42, 74), itemHover = rgb(34, 60, 104),
		accent = rgb(56, 189, 248), accentGrad = rgb(29, 78, 216), text = rgb(242, 248, 255),
		muted = rgb(165, 190, 225), border = rgb(70, 155, 235), on = rgb(56, 189, 248), off = rgb(46, 64, 96),
		gradC1 = rgb(18, 56, 115), gradC2 = rgb(10, 17, 32),
	}),
	["Glass Gold"] = glass({
		panel = rgb(44, 36, 14), item = rgb(66, 54, 22), itemHover = rgb(92, 75, 30),
		accent = rgb(250, 204, 21), accentGrad = rgb(180, 120, 10), text = rgb(255, 252, 238),
		muted = rgb(220, 202, 150), border = rgb(225, 175, 45), on = rgb(250, 204, 21), off = rgb(82, 70, 40),
		gradC1 = rgb(105, 78, 16), gradC2 = rgb(24, 19, 9),
	}),
}

-- ============================== VENTANA ==============================

function ProyectadosUI:CreateWindow(options)
	assert(localPlayer, "ProyectadosUI: requiere un cliente (LocalPlayer no disponible)")
	options = options or {}

	local titleText = tostring(options.Title or "PROYECTADOS HUB")
	local subtitleText = options.Subtitle and tostring(options.Subtitle) or nil
	local floatText = tostring(options.FloatingText or "PH")
	local guiName = tostring(options.GuiName or "PH_NativeUI")
	local designFile = tostring(options.ConfigFile or "Proyectados_Design.json")
	local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	local baseSize = options.Size or Vector2.new(660, 430)
	local fixedScale = tonumber(options.Scale) -- nil = automático
	local maxAutoScale = tonumber(options.MaxScale) or 0.8
	local MAX_NOTIFS = tonumber(options.MaxNotifications) or 5

	local HEADER_H = 46
	local SIDE_OPEN, SIDE_CLOSED = 164, 54
	local sidebarOpen = options.SidebarOpen ~= false

	-- Recarga segura: destruye la ventana anterior con el mismo nombre
	_G.ProyectadosUICleanups = _G.ProyectadosUICleanups or {}
	local previous = _G.ProyectadosUICleanups[guiName]
	if previous then pcall(previous) end
	pcall(function()
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		local old = CoreGui:FindFirstChild(guiName) or (playerGui and playerGui:FindFirstChild(guiName))
		if old then old:Destroy() end
	end)

	local maid = newMaid()
	local alive = true

	-- ---------- Configuración persistente ----------
	local designConfig = {
		Theme = tostring(options.DefaultTheme or "Royal Purple"),
		FontScale = tonumber(options.DefaultFontScale) or 1.0,
	}

	local function saveDesignConfig()
		pcall(function()
			if type(writefile) == "function" then
				writefile(designFile, HttpService:JSONEncode(designConfig))
			end
		end)
	end

	pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(designFile) then
			local decoded = HttpService:JSONDecode(readfile(designFile))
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

	if not THEMES[designConfig.Theme] then
		designConfig.Theme = "Royal Purple"
	end

	-- ---------- ScreenGui ----------
	local uiParent
	do
		local okCore = pcall(function()
			local f = Instance.new("Frame")
			f.Parent = CoreGui
			f:Destroy()
		end)
		uiParent = okCore and CoreGui or (localPlayer:FindFirstChild("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 10))
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = guiName
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.DisplayOrder = 50
	screenGui.Parent = uiParent

	-- ---------- Paleta y temas ----------
	local palette = {}
	for k, v in pairs(THEMES[designConfig.Theme]) do palette[k] = v end

	local themeListeners = {}
	-- Devuelve una función de desregistro; si se pasa `owner`, se desregistra solo al destruirse.
	local function registerThemeListener(fn, owner)
		themeListeners[fn] = true
		local function unregister() themeListeners[fn] = nil end
		if owner then owner.Destroying:Connect(unregister) end
		return unregister
	end

	local function applyTheme(themeName, shouldSave)
		local selected = THEMES[themeName]
		if not selected then return end
		designConfig.Theme = themeName
		for k, v in pairs(selected) do palette[k] = v end
		for fn in pairs(themeListeners) do
			pcall(fn)
		end
		if shouldSave ~= false then saveDesignConfig() end
	end

	local function inputBg() return palette.isGlass and palette.panel or palette.bg end
	local function inputTrans() return palette.isGlass and 0.2 or 0 end

	-- ---------- Escala de fuente ----------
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
			if obj.TextSize ~= scaled then obj.TextSize = scaled end
		end
	end

	local function setGlobalFontScale(newScale, shouldSave)
		currentFontScale = math.clamp(tonumber(newScale) or 1.0, 0.75, 1.35)
		designConfig.FontScale = currentFontScale
		local mult = math.max(1.0, currentFontScale)
		for guiObj, baseH in pairs(scalableContainers) do
			if guiObj and guiObj.Parent then
				guiObj.Size = UDim2.new(guiObj.Size.X.Scale, guiObj.Size.X.Offset, guiObj.Size.Y.Scale, math.floor(baseH * mult + 0.5))
			end
		end
		for _, obj in ipairs(screenGui:GetDescendants()) do
			pcall(applyFontScaleToObject, obj)
		end
		if shouldSave ~= false then saveDesignConfig() end
	end

	maid:Connect(screenGui.DescendantAdded, function(obj)
		if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
			task.defer(function()
				if alive and obj and obj.Parent then
					pcall(applyFontScaleToObject, obj)
				end
			end)
		end
	end)

	-- ---------- Helpers de UI ----------
	local function addCorner(inst, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius or 8)
		c.Parent = inst
		return c
	end

	local function addStroke(inst, color, thickness, transparency)
		local s = Instance.new("UIStroke")
		s.Color = color or palette.border
		s.Thickness = thickness or 1
		s.Transparency = transparency or 0
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = inst
		return s
	end

	local function addGradient(inst, c1, c2, rot)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(1, c2),
		})
		g.Rotation = rot or 90
		g.Parent = inst
		return g
	end

	local function addPadding(inst, top, bottom, left, right)
		local p = Instance.new("UIPadding")
		p.PaddingTop = UDim.new(0, top or 0)
		p.PaddingBottom = UDim.new(0, bottom or 0)
		p.PaddingLeft = UDim.new(0, left or 0)
		p.PaddingRight = UDim.new(0, right or 0)
		p.Parent = inst
		return p
	end

	local function tweenObj(obj, duration, props, style)
		pcall(function()
			TweenService:Create(
				obj,
				TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				props
			):Play()
		end)
	end

	-- ---------- Notificaciones (toast) ----------
	local notifHolder = Instance.new("Frame")
	notifHolder.Name = "Notifications"
	notifHolder.Size = UDim2.fromOffset(270, 330)
	notifHolder.Position = UDim2.new(1, -286, 1, -346)
	notifHolder.BackgroundTransparency = 1
	notifHolder.ZIndex = 120
	notifHolder.Parent = screenGui

	local notifLayout = Instance.new("UIListLayout")
	notifLayout.Padding = UDim.new(0, 8)
	notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notifLayout.Parent = notifHolder

	local activeNotifs = {}
	local function removeNotif(wrap)
		local i = table.find(activeNotifs, wrap)
		if i then table.remove(activeNotifs, i) end
		if wrap and wrap.Parent then wrap:Destroy() end
	end

	local function notify(title, text, duration)
		pcall(function()
			while #activeNotifs >= MAX_NOTIFS do
				removeNotif(activeNotifs[1])
			end
			duration = tonumber(duration) or 4

			local wrap = Instance.new("Frame")
			wrap.Size = UDim2.new(1, 0, 0, 58)
			wrap.BackgroundTransparency = 1
			wrap.ZIndex = 121
			wrap.Parent = notifHolder
			table.insert(activeNotifs, wrap)

			local card = Instance.new("Frame")
			card.Size = UDim2.fromScale(1, 1)
			card.Position = UDim2.new(1, 40, 0, 0)
			card.BackgroundColor3 = palette.panel
			card.BackgroundTransparency = palette.isGlass and 0.12 or 0.02
			card.ClipsDescendants = true
			card.ZIndex = 121
			card.Parent = wrap
			addCorner(card, 12)
			addStroke(card, palette.accent, 1, 0.45)

			local dot = Instance.new("Frame")
			dot.Size = UDim2.fromOffset(8, 8)
			dot.Position = UDim2.fromOffset(14, 15)
			dot.BackgroundColor3 = palette.accent
			dot.BorderSizePixel = 0
			dot.ZIndex = 122
			dot.Parent = card
			addCorner(dot, 4)

			local tLbl = Instance.new("TextLabel")
			tLbl.Size = UDim2.new(1, -38, 0, 18)
			tLbl.Position = UDim2.fromOffset(30, 8)
			tLbl.BackgroundTransparency = 1
			tLbl.Text = tostring(title or titleText)
			tLbl.TextColor3 = palette.text
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.TextTruncate = Enum.TextTruncate.AtEnd
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 12
			tLbl:SetAttribute("IgnoreFontScale", true)
			tLbl.ZIndex = 122
			tLbl.Parent = card

			local dLbl = Instance.new("TextLabel")
			dLbl.Size = UDim2.new(1, -30, 0, 16)
			dLbl.Position = UDim2.fromOffset(14, 29)
			dLbl.BackgroundTransparency = 1
			dLbl.Text = tostring(text or "")
			dLbl.TextColor3 = palette.muted
			dLbl.TextXAlignment = Enum.TextXAlignment.Left
			dLbl.TextTruncate = Enum.TextTruncate.AtEnd
			dLbl.Font = Enum.Font.Gotham
			dLbl.TextSize = 11
			dLbl:SetAttribute("IgnoreFontScale", true)
			dLbl.ZIndex = 122
			dLbl.Parent = card

			local progress = Instance.new("Frame")
			progress.Size = UDim2.new(1, 0, 0, 2)
			progress.Position = UDim2.new(0, 0, 1, -2)
			progress.BackgroundColor3 = palette.accent
			progress.BackgroundTransparency = 0.2
			progress.BorderSizePixel = 0
			progress.ZIndex = 122
			progress.Parent = card
			TweenService:Create(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()

			tweenObj(card, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)

			task.delay(duration, function()
				if not wrap.Parent then return end
				tweenObj(card, 0.25, { Position = UDim2.new(1, 40, 0, 0) }, Enum.EasingStyle.Quad)
				task.wait(0.28)
				removeNotif(wrap)
			end)
		end)
	end

	-- ---------- Overlay de dropdowns ----------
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

	-- ---------- Arrastre ----------
	local function makeDraggable(frame, handle, onMoved)
		local dragging, moved, dragInput = false, false, nil
		local dragStart, startPos = Vector2.zero, frame.Position

		handle.InputBegan:Connect(function(input)
			if not isPointerInput(input) then return end
			closeActiveDropdown()
			dragging, moved = true, false
			dragStart, startPos, dragInput = input.Position, frame.Position, input

			local endConn
			endConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					endConn:Disconnect()
					if type(onMoved) == "function" then onMoved(moved) end
				end
			end)
		end)

		maid:Connect(UserInputService.InputChanged, function(input)
			if not dragging then return end
			if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then moved = true end
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end)
	end

	-- =====================================================================
	--                          VENTANA PRINCIPAL
	-- =====================================================================
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.fromOffset(baseSize.X, baseSize.Y)
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.BackgroundColor3 = palette.bg
	mainFrame.BackgroundTransparency = palette.bgTrans
	mainFrame.ClipsDescendants = true
	mainFrame.Visible = options.StartVisible ~= false
	mainFrame.Parent = screenGui
	addCorner(mainFrame, 16)

	local mainStroke = addStroke(mainFrame, palette.accent, 1.2, 0.45)
	local mainGrad = addGradient(mainFrame, palette.gradC1, palette.gradC2, palette.gradRot)
	mainGrad.Enabled = palette.isGlass

	-- Escala responsive
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = mainFrame

	local targetScale = 0.75
	local function updateScale()
		local cam = workspace.CurrentCamera
		if fixedScale then
			targetScale = fixedScale
		elseif cam then
			local vp = cam.ViewportSize
			local fit = math.min(vp.X / (baseSize.X + 40), vp.Y / (baseSize.Y + 60))
			targetScale = math.clamp(fit, 0.45, maxAutoScale)
		else
			targetScale = 0.75
		end
		uiScale.Scale = targetScale
	end
	updateScale()
	if workspace.CurrentCamera then
		maid:Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), updateScale)
	end

	-- Abrir/cerrar con animación "pop"
	local visibilityToken = 0
	local function setMainVisible(visible)
		visibilityToken = visibilityToken + 1
		local token = visibilityToken
		closeActiveDropdown()
		if visible then
			uiScale.Scale = targetScale * 0.9
			mainFrame.Visible = true
			tweenObj(uiScale, 0.22, { Scale = targetScale }, Enum.EasingStyle.Back)
		else
			tweenObj(uiScale, 0.14, { Scale = targetScale * 0.92 })
			task.delay(0.15, function()
				if alive and token == visibilityToken then
					mainFrame.Visible = false
					uiScale.Scale = targetScale
				end
			end)
		end
	end

	-- ---------- Header ----------
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, HEADER_H)
	header.BackgroundTransparency = 1
	header.Parent = mainFrame
	makeDraggable(mainFrame, header)

	local headerLine = Instance.new("Frame")
	headerLine.Size = UDim2.new(1, -24, 0, 1)
	headerLine.Position = UDim2.new(0, 12, 1, -1)
	headerLine.BackgroundColor3 = palette.border
	headerLine.BackgroundTransparency = 0.5
	headerLine.BorderSizePixel = 0
	headerLine.Parent = header

	-- Botón de menú (≡) dibujado con barras
	local menuBtn = Instance.new("TextButton")
	menuBtn.Size = UDim2.fromOffset(32, 32)
	menuBtn.Position = UDim2.fromOffset(10, 7)
	menuBtn.BackgroundColor3 = palette.itemHover
	menuBtn.BackgroundTransparency = 1
	menuBtn.Text = ""
	menuBtn.AutoButtonColor = false
	menuBtn.Parent = header
	addCorner(menuBtn, 9)
	local menuBars = {}
	for i = 0, 2 do
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(14, 2)
		bar.Position = UDim2.fromOffset(9, 10 + i * 5)
		bar.BackgroundColor3 = palette.muted
		bar.BorderSizePixel = 0
		bar.Parent = menuBtn
		addCorner(bar, 1)
		table.insert(menuBars, bar)
	end
	menuBtn.MouseEnter:Connect(function() tweenObj(menuBtn, 0.12, { BackgroundTransparency = 0.5 }) end)
	menuBtn.MouseLeave:Connect(function() tweenObj(menuBtn, 0.15, { BackgroundTransparency = 1 }) end)

	-- Logo
	local logo = Instance.new("Frame")
	logo.Size = UDim2.fromOffset(28, 28)
	logo.Position = UDim2.fromOffset(48, 9)
	logo.BackgroundColor3 = Color3.new(1, 1, 1)
	logo.BorderSizePixel = 0
	logo.Parent = header
	addCorner(logo, 9)
	local logoGrad = addGradient(logo, palette.accent, palette.accentGrad, 45)

	local logoText = Instance.new("TextLabel")
	logoText.Size = UDim2.fromScale(1, 1)
	logoText.BackgroundTransparency = 1
	logoText.Text = floatText
	logoText.TextColor3 = Color3.new(1, 1, 1)
	logoText.Font = Enum.Font.GothamBold
	logoText.TextSize = 11
	logoText:SetAttribute("IgnoreFontScale", true)
	logoText.Parent = logo

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = subtitleText and UDim2.new(1, -170, 0, 18) or UDim2.new(1, -170, 1, 0)
	titleLbl.Position = subtitleText and UDim2.fromOffset(86, 7) or UDim2.fromOffset(86, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = titleText
	titleLbl.TextColor3 = palette.text
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 13
	titleLbl:SetAttribute("MaxScaledTextSize", 16)
	titleLbl.Parent = header

	local subtitleLbl
	if subtitleText then
		subtitleLbl = Instance.new("TextLabel")
		subtitleLbl.Size = UDim2.new(1, -170, 0, 14)
		subtitleLbl.Position = UDim2.fromOffset(86, 25)
		subtitleLbl.BackgroundTransparency = 1
		subtitleLbl.Text = subtitleText
		subtitleLbl.TextColor3 = palette.muted
		subtitleLbl.TextXAlignment = Enum.TextXAlignment.Left
		subtitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		subtitleLbl.Font = Enum.Font.Gotham
		subtitleLbl.TextSize = 10
		subtitleLbl:SetAttribute("IgnoreFontScale", true)
		subtitleLbl.Parent = header
	end

	-- Controles tipo "semáforo"
	local function makeDot(xOffset, color)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(20, 20)
		b.Position = UDim2.new(1, xOffset, 0.5, -10)
		b.BackgroundColor3 = color
		b.Text = ""
		b.TextColor3 = rgb(40, 25, 30)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.AutoButtonColor = false
		b:SetAttribute("IgnoreFontScale", true)
		b.Parent = header
		addCorner(b, 10)
		return b
	end
	local minBtn = makeDot(-58, rgb(250, 190, 60))
	local closeBtn = makeDot(-32, rgb(240, 85, 95))

	-- ---------- Cuerpo ----------
	local bodyFrame = Instance.new("Frame")
	bodyFrame.Size = UDim2.new(1, 0, 1, -HEADER_H)
	bodyFrame.Position = UDim2.fromOffset(0, HEADER_H)
	bodyFrame.BackgroundTransparency = 1
	bodyFrame.Parent = mainFrame

	local sideNav = Instance.new("ScrollingFrame")
	sideNav.Name = "Sidebar"
	sideNav.Size = UDim2.new(0, SIDE_OPEN, 1, -8)
	sideNav.Position = UDim2.fromOffset(8, 2)
	sideNav.BackgroundColor3 = palette.panel
	sideNav.BackgroundTransparency = palette.panelTrans
	sideNav.BorderSizePixel = 0
	sideNav.ScrollBarThickness = 0
	sideNav.CanvasSize = UDim2.fromOffset(0, 0)
	sideNav.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sideNav.ClipsDescendants = true
	sideNav.Parent = bodyFrame
	addCorner(sideNav, 12)
	local sideStroke = addStroke(sideNav, palette.border, 1, 0.5)

	local sideList = Instance.new("UIListLayout")
	sideList.Padding = UDim.new(0, 4)
	sideList.SortOrder = Enum.SortOrder.LayoutOrder
	sideList.Parent = sideNav
	addPadding(sideNav, 6, 6, 6, 6)

	local pagesHolder = Instance.new("Frame")
	pagesHolder.Name = "Pages"
	pagesHolder.Size = UDim2.new(1, -(SIDE_OPEN + 24), 1, -8)
	pagesHolder.Position = UDim2.fromOffset(SIDE_OPEN + 16, 2)
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.ClipsDescendants = true
	pagesHolder.Parent = bodyFrame

	local allTabRegistry = {}
	local activeTabIndex = 1
	local navOrderCounter = 0

	local function applySidebar(animated)
		local w = sidebarOpen and SIDE_OPEN or SIDE_CLOSED
		local sideSize = UDim2.new(0, w, 1, -8)
		local pagePos = UDim2.fromOffset(w + 16, 2)
		local pageSize = UDim2.new(1, -(w + 24), 1, -8)
		if animated then
			tweenObj(sideNav, 0.25, { Size = sideSize }, Enum.EasingStyle.Quint)
			tweenObj(pagesHolder, 0.25, { Position = pagePos, Size = pageSize }, Enum.EasingStyle.Quint)
		else
			sideNav.Size = sideSize
			pagesHolder.Position = pagePos
			pagesHolder.Size = pageSize
		end
		for _, entry in ipairs(allTabRegistry) do
			if animated then
				tweenObj(entry.text, 0.2, { TextTransparency = sidebarOpen and 0 or 1 })
			else
				entry.text.TextTransparency = sidebarOpen and 0 or 1
			end
		end
	end
	applySidebar(false)

	menuBtn.Activated:Connect(function()
		closeActiveDropdown()
		sidebarOpen = not sidebarOpen
		applySidebar(true)
	end)

	-- Minimizar / cerrar
	local isMinimized = false
	local function refreshMinGlyph() minBtn.Text = isMinimized and "+" or "–" end
	minBtn.MouseEnter:Connect(refreshMinGlyph)
	minBtn.MouseLeave:Connect(function() minBtn.Text = "" end)
	closeBtn.MouseEnter:Connect(function() closeBtn.Text = "×" end)
	closeBtn.MouseLeave:Connect(function() closeBtn.Text = "" end)

	minBtn.Activated:Connect(function()
		closeActiveDropdown()
		isMinimized = not isMinimized
		refreshMinGlyph()
		bodyFrame.Visible = not isMinimized
		tweenObj(mainFrame, 0.22, {
			Size = isMinimized and UDim2.fromOffset(baseSize.X, HEADER_H) or UDim2.fromOffset(baseSize.X, baseSize.Y),
		}, Enum.EasingStyle.Quint)
	end)

	closeBtn.Activated:Connect(function()
		setMainVisible(false)
	end)

	maid:Connect(UserInputService.InputBegan, function(input, processed)
		if not processed and input.KeyCode == toggleKey and mainFrame.Parent then
			setMainVisible(not mainFrame.Visible)
		end
	end)

	-- ---------- Botón flotante (móvil / PC) ----------
	local floatingBtn = Instance.new("TextButton")
	floatingBtn.Name = "FloatingToggleBtn"
	floatingBtn.Size = UDim2.fromOffset(44, 44)
	floatingBtn.Position = UDim2.new(0, 16, 0.5, -22)
	floatingBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	floatingBtn.BackgroundTransparency = palette.isGlass and 0.12 or 0
	floatingBtn.Text = floatText
	floatingBtn.TextColor3 = Color3.new(1, 1, 1)
	floatingBtn.Font = Enum.Font.GothamBold
	floatingBtn.TextSize = 13
	floatingBtn.AutoButtonColor = false
	floatingBtn:SetAttribute("IgnoreFontScale", true)
	floatingBtn.Visible = options.StartVisible ~= false
	floatingBtn.ZIndex = 20
	floatingBtn.Parent = screenGui
	addCorner(floatingBtn, 14)
	local floatGrad = addGradient(floatingBtn, palette.accent, palette.accentGrad, 45)
	local floatStroke = addStroke(floatingBtn, palette.text, 1.2, 0.55)

	local wasDragged = false
	makeDraggable(floatingBtn, floatingBtn, function(didMove)
		wasDragged = didMove
	end)

	floatingBtn.MouseButton1Click:Connect(function()
		if wasDragged then
			wasDragged = false
			return
		end
		if mainFrame.Parent then
			setMainVisible(not mainFrame.Visible)
		end
	end)

	-- ---------- Estado visual de las pestañas ----------
	local function applyTabVisibility()
		for i, entry in ipairs(allTabRegistry) do
			local isShown = (i == activeTabIndex)
			local wasShown = entry.page.Visible
			entry.page.Visible = isShown
			if isShown and not wasShown then
				entry.page.Position = UDim2.fromOffset(0, 14)
				tweenObj(entry.page, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
			end
			tweenObj(entry.navBtn, 0.18, {
				BackgroundColor3 = isShown and palette.accent or palette.itemHover,
				BackgroundTransparency = isShown and (palette.isGlass and 0.72 or 0.82) or 1,
			})
			tweenObj(entry.indicator, 0.18, { BackgroundTransparency = isShown and 0 or 1 })
			tweenObj(entry.text, 0.18, { TextColor3 = isShown and palette.text or palette.muted })
			tweenObj(entry.icon, 0.18, { TextColor3 = isShown and palette.accent or palette.muted })
		end
	end

	registerThemeListener(function()
		mainFrame.BackgroundColor3 = palette.bg
		mainFrame.BackgroundTransparency = palette.bgTrans
		mainGrad.Enabled = palette.isGlass
		mainGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, palette.gradC1),
			ColorSequenceKeypoint.new(1, palette.gradC2),
		})
		mainGrad.Rotation = palette.gradRot
		mainStroke.Color = palette.accent
		headerLine.BackgroundColor3 = palette.border
		menuBtn.BackgroundColor3 = palette.itemHover
		for _, bar in ipairs(menuBars) do bar.BackgroundColor3 = palette.muted end
		logoGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette.accent), ColorSequenceKeypoint.new(1, palette.accentGrad) })
		titleLbl.TextColor3 = palette.text
		if subtitleLbl then subtitleLbl.TextColor3 = palette.muted end
		sideNav.BackgroundColor3 = palette.panel
		sideNav.BackgroundTransparency = palette.panelTrans
		sideStroke.Color = palette.border
		floatingBtn.BackgroundTransparency = palette.isGlass and 0.12 or 0
		floatGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette.accent), ColorSequenceKeypoint.new(1, palette.accentGrad) })
		floatStroke.Color = palette.text
		applyTabVisibility()
	end)

	-- ---------- Destrucción ----------
	local function destroyWindow()
		if not alive then return end
		alive = false
		closeActiveDropdown()
		maid:Clean()
		table.clear(themeListeners)
		if screenGui.Parent then screenGui:Destroy() end
		if _G.ProyectadosUICleanups and _G.ProyectadosUICleanups[guiName] == destroyWindow then
			_G.ProyectadosUICleanups[guiName] = nil
		end
	end
	_G.ProyectadosUICleanups[guiName] = destroyWindow

	-- ---------- API de la ventana ----------
	local windowObj = {}
	windowObj.ScreenGui = screenGui
	windowObj.MainFrame = mainFrame
	windowObj.FloatingButton = floatingBtn
	windowObj.ThemeOrder = THEME_ORDER

	function windowObj:Notify(title, text, duration) notify(title, text, duration) end

	function windowObj:SetVisible(visible)
		setMainVisible(visible == true)
		floatingBtn.Visible = true
	end

	function windowObj:Toggle() self:SetVisible(not mainFrame.Visible) end
	function windowObj:SetSidebarOpen(open)
		sidebarOpen = (open == true)
		applySidebar(true)
	end
	function windowObj:SetTheme(themeName, save) applyTheme(themeName, save ~= false) end
	function windowObj:GetTheme() return designConfig.Theme end
	function windowObj:SetFontScale(scale, save) setGlobalFontScale(scale, save ~= false) end
	function windowObj:GetFontScale() return currentFontScale end
	function windowObj:Destroy() destroyWindow() end

	-- =====================================================================
	--                              PESTAÑAS
	-- =====================================================================
	function windowObj:AddTab(tabName, iconText)
		local isFirst = (#allTabRegistry == 0)

		-- Página (scroll)
		local page = Instance.new("ScrollingFrame")
		page.Name = tostring(tabName) .. "Page"
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 3
		page.ScrollBarImageColor3 = palette.accent
		page.ScrollBarImageTransparency = 0.3
		page.CanvasSize = UDim2.fromOffset(0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = isFirst
		page.Parent = pagesHolder

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = page
		addPadding(page, 2, 14, 2, 8)

		registerThemeListener(function() page.ScrollBarImageColor3 = palette.accent end, page)

		-- Botón de navegación (icono + texto + indicador)
		navOrderCounter = navOrderCounter + 1
		local navBtn = Instance.new("TextButton")
		navBtn.LayoutOrder = navOrderCounter
		navBtn.Size = UDim2.new(1, 0, 0, 40)
		navBtn.BackgroundColor3 = isFirst and palette.accent or palette.itemHover
		navBtn.BackgroundTransparency = isFirst and (palette.isGlass and 0.72 or 0.82) or 1
		navBtn.Text = ""
		navBtn.AutoButtonColor = false
		navBtn.ClipsDescendants = true
		navBtn.Parent = sideNav
		addCorner(navBtn, 10)
		registerScalableContainer(navBtn, 40)

		local indicator = Instance.new("Frame")
		indicator.Size = UDim2.fromOffset(3, 18)
		indicator.Position = UDim2.new(0, 0, 0.5, -9)
		indicator.BackgroundColor3 = palette.accent
		indicator.BackgroundTransparency = isFirst and 0 or 1
		indicator.BorderSizePixel = 0
		indicator.Parent = navBtn
		addCorner(indicator, 2)
		registerThemeListener(function() indicator.BackgroundColor3 = palette.accent end, indicator)

		local iconLbl = Instance.new("TextLabel")
		iconLbl.Size = UDim2.new(0, 40, 1, 0)
		iconLbl.BackgroundTransparency = 1
		iconLbl.Text = iconText and tostring(iconText) or string.upper(string.sub(tostring(tabName), 1, 1))
		iconLbl.TextColor3 = isFirst and palette.accent or palette.muted
		iconLbl.Font = Enum.Font.GothamBold
		iconLbl.TextSize = 15
		iconLbl:SetAttribute("IgnoreFontScale", true)
		iconLbl.Parent = navBtn

		local textLbl = Instance.new("TextLabel")
		textLbl.Size = UDim2.new(1, -44, 1, 0)
		textLbl.Position = UDim2.fromOffset(40, 0)
		textLbl.BackgroundTransparency = 1
		textLbl.Text = tostring(tabName)
		textLbl.TextColor3 = isFirst and palette.text or palette.muted
		textLbl.TextTransparency = sidebarOpen and 0 or 1
		textLbl.TextXAlignment = Enum.TextXAlignment.Left
		textLbl.TextTruncate = Enum.TextTruncate.AtEnd
		textLbl.Font = Enum.Font.GothamMedium
		textLbl.TextSize = 12
		textLbl:SetAttribute("MaxScaledTextSize", 15)
		textLbl.Parent = navBtn

		local idx = #allTabRegistry + 1
		allTabRegistry[idx] = {
			index = idx, name = tabName, page = page, navBtn = navBtn,
			indicator = indicator, text = textLbl, icon = iconLbl,
		}

		local function activateTab()
			closeActiveDropdown()
			activeTabIndex = idx
			applyTabVisibility()
		end

		navBtn.Activated:Connect(activateTab)
		navBtn.MouseEnter:Connect(function()
			if activeTabIndex ~= idx then tweenObj(navBtn, 0.12, { BackgroundTransparency = 0.55 }) end
		end)
		navBtn.MouseLeave:Connect(function()
			if activeTabIndex ~= idx then tweenObj(navBtn, 0.15, { BackgroundTransparency = 1 }) end
		end)

		-- ---------- Sistema de tarjetas ----------
		local orderCounter = 0
		local function nextOrder()
			orderCounter = orderCounter + 1
			return orderCounter
		end

		local currentCard, cardCount = nil, 0

		local function getCard()
			if currentCard and currentCard.Parent then return currentCard end
			local card = Instance.new("Frame")
			card.LayoutOrder = nextOrder()
			card.Size = UDim2.new(1, 0, 0, 0)
			card.AutomaticSize = Enum.AutomaticSize.Y
			card.BackgroundColor3 = palette.item
			card.BackgroundTransparency = palette.itemTrans
			card.ClipsDescendants = true
			card.Parent = page
			addCorner(card, 12)
			local st = addStroke(card, palette.border, 1, 0.5)

			local cardLayout = Instance.new("UIListLayout")
			cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
			cardLayout.Parent = card

			registerThemeListener(function()
				card.BackgroundColor3 = palette.item
				card.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
			end, card)

			currentCard, cardCount = card, 0
			return card
		end

		-- Crea una fila dentro de la tarjeta actual (con divisor superior si no es la primera)
		local function newRowFrame(height, autoSize)
			local card = getCard()
			cardCount = cardCount + 1
			local row = Instance.new("Frame")
			row.LayoutOrder = cardCount
			row.Size = UDim2.new(1, 0, 0, height)
			row.BackgroundTransparency = 1
			if autoSize then row.AutomaticSize = Enum.AutomaticSize.Y end
			row.Parent = card

			if cardCount > 1 then
				local div = Instance.new("Frame")
				div.Size = UDim2.new(1, -28, 0, 1)
				div.Position = UDim2.fromOffset(14, 0)
				div.BackgroundColor3 = palette.border
				div.BackgroundTransparency = 0.55
				div.BorderSizePixel = 0
				div.Parent = row
				registerThemeListener(function() div.BackgroundColor3 = palette.border end, div)
			end
			return row
		end

		local function makeRow(height)
			local row = newRowFrame(height, false)
			registerScalableContainer(row, height)
			return row
		end

		local function makeRowLabel(parent, text, widthScale, widthOffset)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(widthScale, widthOffset, 1, 0)
			lbl.Position = UDim2.fromOffset(14, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(text or "")
			lbl.TextColor3 = palette.text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 16)
			lbl.Parent = parent
			registerThemeListener(function() lbl.TextColor3 = palette.text end, lbl)
			return lbl
		end

		-- Superficie clicable de una fila con hover/pulsación
		local function styleHover(btn, restTrans)
			restTrans = restTrans or 1
			btn.MouseEnter:Connect(function() tweenObj(btn, 0.12, { BackgroundTransparency = 0.65 }) end)
			btn.MouseLeave:Connect(function() tweenObj(btn, 0.15, { BackgroundTransparency = restTrans }) end)
			btn.MouseButton1Down:Connect(function() tweenObj(btn, 0.06, { BackgroundTransparency = 0.4 }) end)
			btn.MouseButton1Up:Connect(function() tweenObj(btn, 0.14, { BackgroundTransparency = 0.65 }) end)
			registerThemeListener(function() btn.BackgroundColor3 = palette.itemHover end, btn)
		end

		-- Estilo común de "píldora" para controles a la derecha (input, dropdown, keybind)
		local function stylePill(inst)
			inst.BackgroundColor3 = inputBg()
			inst.BackgroundTransparency = inputTrans()
			addCorner(inst, 8)
			local st = addStroke(inst, palette.border, 1, 0.35)
			registerThemeListener(function()
				inst.BackgroundColor3 = inputBg()
				inst.BackgroundTransparency = inputTrans()
				inst.TextColor3 = palette.text
				st.Color = palette.border
			end, inst)
			return st
		end

		local tabApi = { Name = tabName }
		function tabApi:Show() activateTab() end

		-- Cierra la tarjeta actual: lo siguiente empieza una nueva
		function tabApi:NewGroup()
			currentCard = nil
		end

		-- ---------- Encabezado de sección ----------
		function tabApi:AddSection(text)
			currentCard = nil
			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, 22)
			holder.BackgroundTransparency = 1
			holder.Parent = page

			local pill = Instance.new("Frame")
			pill.Size = UDim2.fromOffset(3, 12)
			pill.Position = UDim2.new(0, 4, 0.5, -6)
			pill.BackgroundColor3 = palette.accent
			pill.BorderSizePixel = 0
			pill.Parent = holder
			addCorner(pill, 2)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Text = string.upper(tostring(text or ""))
			lbl.TextColor3 = palette.muted
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 10
			lbl:SetAttribute("MaxScaledTextSize", 14)
			lbl.Parent = holder
			addPadding(lbl, 0, 0, 14, 0)

			registerThemeListener(function()
				pill.BackgroundColor3 = palette.accent
				lbl.TextColor3 = palette.muted
			end, holder)
			return lbl
		end

		-- ---------- Label ----------
		-- Texto TODO EN MAYÚSCULAS => encabezado de sección (o fuerza con opts.header)
		function tabApi:AddLabel(text, opts)
			opts = opts or {}
			local str = tostring(text or "")
			local asHeader = opts.header
			if asHeader == nil then
				asHeader = (str ~= "" and not str:find("%l"))
			end
			if asHeader then
				return self:AddSection(str)
			end

			local row = newRowFrame(0, true)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 0, 0)
			lbl.AutomaticSize = Enum.AutomaticSize.Y
			lbl.BackgroundTransparency = 1
			lbl.Text = str
			lbl.TextColor3 = palette.text
			lbl.TextWrapped = true
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 16)
			lbl.Parent = row
			addPadding(lbl, 11, 11, 14, 14)

			-- Si ocultan el label (Visible=false), la fila entera desaparece
			lbl:GetPropertyChangedSignal("Visible"):Connect(function()
				row.Visible = lbl.Visible
			end)

			registerThemeListener(function() lbl.TextColor3 = palette.text end, lbl)
			return lbl
		end

		-- ---------- Botón ----------
		function tabApi:AddButton(text, callback)
			local row = makeRow(38)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromScale(1, 1)
			btn.BackgroundColor3 = palette.itemHover
			btn.BackgroundTransparency = 1
			btn.Text = tostring(text or "Button")
			btn.TextColor3 = palette.text
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn.AutoButtonColor = false
			btn:SetAttribute("MaxScaledTextSize", 16)
			btn.Parent = row
			addPadding(btn, 0, 0, 14, 38)
			styleHover(btn)

			local chev = Instance.new("TextLabel")
			chev.Size = UDim2.new(0, 20, 1, 0)
			chev.Position = UDim2.new(1, -30, 0, 0)
			chev.BackgroundTransparency = 1
			chev.Text = "›"
			chev.TextColor3 = palette.muted
			chev.Font = Enum.Font.GothamBold
			chev.TextSize = 18
			chev.ZIndex = 2
			chev:SetAttribute("IgnoreFontScale", true)
			chev.Parent = row

			btn.MouseEnter:Connect(function()
				tweenObj(chev, 0.15, { Position = UDim2.new(1, -25, 0, 0), TextColor3 = palette.accent })
			end)
			btn.MouseLeave:Connect(function()
				tweenObj(chev, 0.15, { Position = UDim2.new(1, -30, 0, 0), TextColor3 = palette.muted })
			end)

			btn.Activated:Connect(function()
				closeActiveDropdown()
				safeCall(callback)
			end)

			registerThemeListener(function()
				btn.TextColor3 = palette.text
				chev.TextColor3 = palette.muted
			end, btn)
			return btn
		end

		-- ---------- Switch ----------
		function tabApi:AddSwitch(text, callback, default)
			local state = false
			local row = makeRow(40)
			makeRowLabel(row, text or "Switch", 1, -72)

			local track = Instance.new("Frame")
			track.Size = UDim2.fromOffset(42, 24)
			track.Position = UDim2.new(1, -56, 0.5, -12)
			track.BackgroundColor3 = palette.off
			track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			track.Parent = row
			addCorner(track, 12)

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(18, 18)
			knob.Position = UDim2.fromOffset(3, 3)
			knob.BackgroundColor3 = rgb(245, 245, 250)
			knob.Parent = track
			addCorner(knob, 9)

			-- Único punto de entrada (sin doble toggle, funciona en táctil)
			local hit = Instance.new("TextButton")
			hit.Size = UDim2.fromScale(1, 1)
			hit.BackgroundColor3 = palette.itemHover
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.AutoButtonColor = false
			hit.ZIndex = 5
			hit.Parent = row
			styleHover(hit)

			local swObj = {}
			local function setState(newVal, silent)
				state = (newVal == true)
				tweenObj(track, 0.18, { BackgroundColor3 = state and palette.on or palette.off })
				tweenObj(knob, 0.24, { Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
				if not silent then safeCall(callback, state) end
			end

			function swObj:Set(val, silent) setState(val, silent == true) end
			function swObj:Get() return state end

			hit.Activated:Connect(function()
				closeActiveDropdown()
				setState(not state, false)
			end)

			registerThemeListener(function()
				track.BackgroundColor3 = state and palette.on or palette.off
				track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			end, row)

			if default == true then setState(true, true) end
			return swObj
		end

		-- ---------- Slider ----------
		function tabApi:AddSlider(text, minVal, maxVal, default, callback, opts)
			opts = opts or {}
			minVal, maxVal = tonumber(minVal) or 0, tonumber(maxVal) or 100
			if maxVal <= minVal then maxVal = minVal + 1 end
			local step = math.max(tonumber(opts.step) or 1, 1e-6)
			local suffix = tostring(opts.suffix or "")
			local value = math.clamp(tonumber(default) or minVal, minVal, maxVal)

			local row = makeRow(56)
			local lbl = makeRowLabel(row, text or "Slider", 0.6, -14)
			lbl.Size = UDim2.new(0.6, -14, 0, 22)
			lbl.Position = UDim2.fromOffset(14, 7)

			local valueLbl = Instance.new("TextLabel")
			valueLbl.Size = UDim2.new(0.4, -14, 0, 22)
			valueLbl.Position = UDim2.new(0.6, 0, 0, 7)
			valueLbl.BackgroundTransparency = 1
			valueLbl.TextXAlignment = Enum.TextXAlignment.Right
			valueLbl.TextColor3 = palette.accent
			valueLbl.Font = Enum.Font.GothamBold
			valueLbl.TextSize = 11
			valueLbl:SetAttribute("MaxScaledTextSize", 15)
			valueLbl.Parent = row

			local hitArea = Instance.new("TextButton")
			hitArea.Size = UDim2.new(1, -20, 0, 26)
			hitArea.Position = UDim2.fromOffset(10, 28)
			hitArea.BackgroundTransparency = 1
			hitArea.Text = ""
			hitArea.AutoButtonColor = false
			hitArea.Parent = row

			local bar = Instance.new("Frame")
			bar.Size = UDim2.new(1, -8, 0, 6)
			bar.Position = UDim2.new(0, 4, 0.5, -3)
			bar.BackgroundColor3 = palette.off
			bar.BorderSizePixel = 0
			bar.Parent = hitArea
			addCorner(bar, 3)

			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(0, 1)
			fill.BackgroundColor3 = palette.accent
			fill.BorderSizePixel = 0
			fill.Parent = bar
			addCorner(fill, 3)

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(14, 14)
			knob.AnchorPoint = Vector2.new(0.5, 0.5)
			knob.BackgroundColor3 = rgb(245, 245, 250)
			knob.ZIndex = 3
			knob.Parent = bar
			addCorner(knob, 7)

			local function snap(v)
				local snapped = math.floor((v - minVal) / step + 0.5) * step + minVal
				return math.clamp(snapped, minVal, maxVal)
			end

			local function render()
				local alpha = (value - minVal) / (maxVal - minVal)
				fill.Size = UDim2.new(alpha, 0, 1, 0)
				knob.Position = UDim2.new(alpha, 0, 0.5, 0)
				valueLbl.Text = string.format("%g", value) .. suffix
			end

			local function setValue(v, silent)
				local newVal = snap(v)
				local changed = newVal ~= value
				value = newVal
				render()
				if changed and not silent then safeCall(callback, value) end
			end

			local function fromPointer(posX)
				local alpha = math.clamp((posX - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
				setValue(minVal + alpha * (maxVal - minVal), false)
			end

			local dragging = false
			local function stopDrag()
				if not dragging then return end
				dragging = false
				page.ScrollingEnabled = true
				tweenObj(knob, 0.15, { Size = UDim2.fromOffset(14, 14) })
				safeCall(opts.onRelease, value)
			end

			hitArea.InputBegan:Connect(function(input)
				if not isPointerInput(input) then return end
				closeActiveDropdown()
				dragging = true
				page.ScrollingEnabled = false -- evita scroll de la página mientras arrastras
				tweenObj(knob, 0.12, { Size = UDim2.fromOffset(18, 18) })
				fromPointer(input.Position.X)
			end)
			maid:Connect(UserInputService.InputChanged, function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromPointer(input.Position.X)
				end
			end)
			maid:Connect(UserInputService.InputEnded, function(input)
				if isPointerInput(input) then stopDrag() end
			end)

			registerThemeListener(function()
				bar.BackgroundColor3 = palette.off
				fill.BackgroundColor3 = palette.accent
				valueLbl.TextColor3 = palette.accent
			end, row)

			render()
			local slObj = {}
			function slObj:Set(v, silent) setValue(tonumber(v) or value, silent == true) end
			function slObj:Get() return value end
			return slObj
		end

		-- ---------- Keybind ----------
		function tabApi:AddKeybind(text, defaultKey, callback, onChange)
			local key = defaultKey
			local listening = false

			local row = makeRow(40)
			makeRowLabel(row, text or "Keybind", 1, -120)

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(88, 26)
			btn.Position = UDim2.new(1, -102, 0.5, -13)
			btn.TextColor3 = palette.text
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 11
			btn.AutoButtonColor = false
			btn:SetAttribute("MaxScaledTextSize", 14)
			btn.Parent = row
			local btnSt = stylePill(btn)

			local function render()
				btn.Text = listening and "..." or (key and key.Name or "None")
				tweenObj(btnSt, 0.12, { Color = listening and palette.accent or palette.border })
			end
			render()

			btn.Activated:Connect(function()
				closeActiveDropdown()
				listening = true
				render()
			end)

			maid:Connect(UserInputService.InputBegan, function(input, processed)
				if listening then
					if input.UserInputType == Enum.UserInputType.Keyboard then
						listening = false
						key = (input.KeyCode ~= Enum.KeyCode.Escape) and input.KeyCode or nil -- Esc = quitar tecla
						render()
						safeCall(onChange, key)
					end
					return
				end
				if not processed and key and input.KeyCode == key then
					safeCall(callback)
				end
			end)

			local kbObj = {}
			function kbObj:Set(newKey) key = newKey; render() end
			function kbObj:Get() return key end
			return kbObj
		end

		-- ---------- TextBox ----------
		function tabApi:AddTextBox(labelText, callback, opts)
			opts = opts or {}
			local row = makeRow(40)
			makeRowLabel(row, labelText or "Input", 0.5, -14)

			local box = Instance.new("TextBox")
			box.Size = UDim2.new(0.5, -14, 0, 26)
			box.Position = UDim2.new(0.5, 0, 0.5, -13)
			box.Text = tostring(opts.default or "")
			box.PlaceholderText = tostring(opts.placeholder or "Enter value...")
			box.TextColor3 = palette.text
			box.PlaceholderColor3 = palette.muted
			box.Font = Enum.Font.Gotham
			box.TextSize = 11
			box:SetAttribute("MaxScaledTextSize", 14)
			box.ClearTextOnFocus = (opts.clear == true)
			box.Parent = row
			local boxSt = stylePill(box)
			addPadding(box, 0, 0, 8, 8)

			box.Focused:Connect(function() tweenObj(boxSt, 0.15, { Color = palette.accent }) end)
			box.FocusLost:Connect(function()
				tweenObj(boxSt, 0.15, { Color = palette.border })
				safeCall(callback, box.Text)
			end)

			registerThemeListener(function() box.PlaceholderColor3 = palette.muted end, box)
			return box
		end

		-- ---------- Opciones de color (chips) ----------
		-- choices = { {name = "Nombre", color = Color3, glass = bool?}, ... }
		function tabApi:AddColorChoices(labelText, choices, callback, default)
			local selected = nil
			local row = makeRow(64)
			local lbl = makeRowLabel(row, labelText or "Choose", 0.6, -14)
			lbl.Size = UDim2.new(0.6, -14, 0, 22)
			lbl.Position = UDim2.fromOffset(14, 8)

			local valueLbl = Instance.new("TextLabel")
			valueLbl.Size = UDim2.new(0.4, -14, 0, 22)
			valueLbl.Position = UDim2.new(0.6, 0, 0, 8)
			valueLbl.BackgroundTransparency = 1
			valueLbl.TextXAlignment = Enum.TextXAlignment.Right
			valueLbl.TextColor3 = palette.accent
			valueLbl.Font = Enum.Font.GothamBold
			valueLbl.TextSize = 11
			valueLbl:SetAttribute("MaxScaledTextSize", 15)
			valueLbl.Parent = row

			local chipsHolder = Instance.new("Frame")
			chipsHolder.Size = UDim2.new(1, -28, 0, 24)
			chipsHolder.Position = UDim2.fromOffset(14, 34)
			chipsHolder.BackgroundTransparency = 1
			chipsHolder.Parent = row
			local chipsLayout = Instance.new("UIListLayout")
			chipsLayout.FillDirection = Enum.FillDirection.Horizontal
			chipsLayout.Padding = UDim.new(0, 8)
			chipsLayout.SortOrder = Enum.SortOrder.LayoutOrder
			chipsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			chipsLayout.Parent = chipsHolder

			local chips = {}
			local function refresh()
				for name, chip in pairs(chips) do
					tweenObj(chip.stroke, 0.15, { Transparency = (name == selected) and 0 or 1 })
				end
				valueLbl.Text = selected or ""
			end

			local function select(name, silent)
				if not chips[name] then return end
				selected = name
				refresh()
				if not silent then safeCall(callback, name) end
			end

			for i, choice in ipairs(choices or {}) do
				local chip = Instance.new("TextButton")
				chip.LayoutOrder = i
				chip.Size = UDim2.fromOffset(22, 22)
				chip.BackgroundColor3 = choice.color
				chip.BackgroundTransparency = choice.glass and 0.35 or 0
				chip.Text = ""
				chip.AutoButtonColor = false
				chip.Parent = chipsHolder
				addCorner(chip, 11)
				local st = addStroke(chip, palette.text, 2, 1)
				chips[choice.name] = { button = chip, stroke = st }

				chip.MouseEnter:Connect(function()
					if selected ~= choice.name then tweenObj(st, 0.12, { Transparency = 0.6 }) end
				end)
				chip.MouseLeave:Connect(function()
					if selected ~= choice.name then tweenObj(st, 0.12, { Transparency = 1 }) end
				end)
				chip.Activated:Connect(function()
					closeActiveDropdown()
					select(choice.name, false)
				end)
			end

			registerThemeListener(function()
				valueLbl.TextColor3 = palette.accent
				for _, chip in pairs(chips) do chip.stroke.Color = palette.text end
			end, row)

			if default then select(default, true) end

			local obj = {}
			function obj:Select(name, silent) select(name, silent == true) end
			function obj:Get() return selected end
			return obj
		end

		-- ---------- Dropdown (con búsqueda automática) ----------
		function tabApi:AddDropdown(labelText, callback, opts)
			opts = opts or {}
			local items = {}
			local selectedVal = nil
			local isOpen = false
			local multiToggleMode = (opts.multiToggle == true)
			local searchThreshold = tonumber(opts.searchThreshold) or 8
			local maxMenuHeight = tonumber(opts.maxHeight) or 200
			local query = ""
			local SEARCH_H = 34

			local row = makeRow(40)
			makeRowLabel(row, labelText or "Dropdown", 0.4, -14)

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0.6, -14, 0, 26)
			btn.Position = UDim2.new(0.4, 0, 0.5, -13)
			btn.Text = "Select... ▼"
			btn.TextColor3 = palette.text
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 11
			btn:SetAttribute("MaxScaledTextSize", 14)
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.AutoButtonColor = false
			btn.Parent = row
			local btnSt = stylePill(btn)
			addPadding(btn, 0, 0, 8, 8)

			-- Menú flotante (vive en el overlay)
			local menuFrame = Instance.new("Frame")
			menuFrame.Name = "DropdownMenu"
			menuFrame.BackgroundColor3 = palette.panel
			menuFrame.BackgroundTransparency = palette.isGlass and 0.1 or 0
			menuFrame.ClipsDescendants = true
			menuFrame.Visible = false
			menuFrame.Active = true
			menuFrame.ZIndex = 95
			menuFrame.Parent = dropdownOverlay
			addCorner(menuFrame, 12)
			local menuSt = addStroke(menuFrame, palette.accent, 1.2, 0.35)

			local searchBox = Instance.new("TextBox")
			searchBox.Size = UDim2.new(1, -12, 0, 26)
			searchBox.Position = UDim2.fromOffset(6, 6)
			searchBox.BackgroundColor3 = palette.item
			searchBox.BackgroundTransparency = palette.itemTrans
			searchBox.PlaceholderText = "Search..."
			searchBox.PlaceholderColor3 = palette.muted
			searchBox.Text = ""
			searchBox.TextColor3 = palette.text
			searchBox.Font = Enum.Font.Gotham
			searchBox.TextSize = 11
			searchBox:SetAttribute("MaxScaledTextSize", 14)
			searchBox.ClearTextOnFocus = false
			searchBox.Visible = false
			searchBox.ZIndex = 96
			searchBox.Parent = menuFrame
			addCorner(searchBox, 8)
			addPadding(searchBox, 0, 0, 8, 8)

			local list = Instance.new("ScrollingFrame")
			list.Size = UDim2.fromScale(1, 1)
			list.BackgroundTransparency = 1
			list.BorderSizePixel = 0
			list.ScrollBarThickness = 3
			list.ScrollBarImageColor3 = palette.accent
			list.CanvasSize = UDim2.fromOffset(0, 0)
			list.AutomaticCanvasSize = Enum.AutomaticSize.Y
			list.ZIndex = 96
			list.Parent = menuFrame

			local menuLayout = Instance.new("UIListLayout")
			menuLayout.Padding = UDim.new(0, 2)
			menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
			menuLayout.Parent = list
			addPadding(list, 6, 6, 6, 6)

			local function getOptionHeight()
				return math.floor(28 * math.max(1.0, currentFontScale) + 0.5)
			end

			local function rebuildMenu()
				for _, child in ipairs(list:GetChildren()) do
					if child:IsA("TextButton") then child:Destroy() end
				end
				local optH = getOptionHeight()
				local q = query:lower()
				for i, val in ipairs(items) do
					local valText = tostring(val)
					if q == "" or valText:lower():find(q, 1, true) then
						local isMarked
						if type(opts.isSelected) == "function" then
							local okM, resM = pcall(opts.isSelected, val)
							isMarked = okM and (resM == true)
						else
							isMarked = (selectedVal == val)
						end

						local optBtn = Instance.new("TextButton")
						optBtn.LayoutOrder = i
						optBtn.Size = UDim2.new(1, -6, 0, optH)
						optBtn.BackgroundColor3 = isMarked and palette.accent or palette.itemHover
						optBtn.BackgroundTransparency = isMarked and 0.7 or 1
						optBtn.Text = (isMarked and multiToggleMode and "✔  " or "") .. valText
						optBtn.TextColor3 = isMarked and palette.text or palette.muted
						optBtn.Font = isMarked and Enum.Font.GothamMedium or Enum.Font.Gotham
						optBtn.TextSize = 11
						optBtn:SetAttribute("MaxScaledTextSize", 14)
						optBtn.TextXAlignment = Enum.TextXAlignment.Left
						optBtn.TextTruncate = Enum.TextTruncate.AtEnd
						optBtn.AutoButtonColor = false
						optBtn.ZIndex = 97
						optBtn.Parent = list
						addCorner(optBtn, 8)
						addPadding(optBtn, 0, 0, 10, 8)
						applyFontScaleToObject(optBtn)

						optBtn.MouseEnter:Connect(function()
							if not isMarked then tweenObj(optBtn, 0.1, { BackgroundTransparency = 0.6 }) end
						end)
						optBtn.MouseLeave:Connect(function()
							if not isMarked then tweenObj(optBtn, 0.12, { BackgroundTransparency = 1 }) end
						end)

						optBtn.Activated:Connect(function()
							selectedVal = val
							if not multiToggleMode then
								btn.Text = valText .. " ▼"
								closeActiveDropdown()
							end
							safeCall(callback, val)
							if multiToggleMode and isOpen then rebuildMenu() end
						end)
					end
				end
			end

			searchBox:GetPropertyChangedSignal("Text"):Connect(function()
				query = searchBox.Text
				if isOpen then rebuildMenu() end
			end)

			local function closeMenu()
				isOpen = false
				menuFrame.Visible = false
				tweenObj(btnSt, 0.12, { Color = palette.border })
			end

			local function positionAndOpenMenu()
				if #items == 0 then
					btn.Text = "Empty (0) ▼"
					return
				end
				query = ""
				searchBox.Text = ""
				local hasSearch = #items > searchThreshold
				searchBox.Visible = hasSearch
				local topOffset = hasSearch and SEARCH_H or 0
				list.Position = UDim2.fromOffset(0, topOffset)
				list.Size = UDim2.new(1, 0, 1, -topOffset)
				rebuildMenu()

				local absPos, absSize = btn.AbsolutePosition, btn.AbsoluteSize
				local rowHeight = getOptionHeight() + 2
				local desiredHeight = math.min(#items * rowHeight + 12, maxMenuHeight) + topOffset
				local screenHeight = dropdownOverlay.AbsoluteSize.Y
				local screenWidth = dropdownOverlay.AbsoluteSize.X
				local openUpwards = (absPos.Y + absSize.Y + desiredHeight > screenHeight - 8) and (absPos.Y > desiredHeight + 8)
				local posY = openUpwards and (absPos.Y - desiredHeight - 4) or (absPos.Y + absSize.Y + 4)
				local width = math.clamp(math.max(absSize.X, 180), 140, math.max(140, screenWidth - 16))
				local posX = math.clamp(absPos.X + absSize.X - width, 8, math.max(8, screenWidth - width - 8))

				menuFrame.Size = UDim2.fromOffset(width, 0)
				menuFrame.Position = UDim2.fromOffset(posX, openUpwards and (absPos.Y - 4) or posY)
				menuFrame.Visible = true
				tweenObj(menuFrame, 0.18, {
					Size = UDim2.fromOffset(width, desiredHeight),
					Position = UDim2.fromOffset(posX, posY),
				}, Enum.EasingStyle.Quint)
				tweenObj(btnSt, 0.12, { Color = palette.accent })

				dropdownOverlay.Visible = true
				isOpen = true
				activeDropdownCloseFn = closeMenu
			end

			btn.Activated:Connect(function()
				local wasOpen = isOpen
				closeActiveDropdown()
				if not wasOpen then positionAndOpenMenu() end
			end)

			-- El menú vive en el overlay: hay que destruirlo junto con la fila
			row.Destroying:Connect(function()
				if isOpen then closeActiveDropdown() end
				menuFrame:Destroy()
			end)

			registerThemeListener(function()
				menuFrame.BackgroundColor3 = palette.panel
				menuFrame.BackgroundTransparency = palette.isGlass and 0.1 or 0
				menuSt.Color = palette.accent
				list.ScrollBarImageColor3 = palette.accent
				searchBox.BackgroundColor3 = palette.item
				searchBox.BackgroundTransparency = palette.itemTrans
				searchBox.TextColor3 = palette.text
				searchBox.PlaceholderColor3 = palette.muted
			end, row)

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
			function dd:SetButtonText(newText) btn.Text = tostring(newText or "Select... ▼") end
			function dd:Clear()
				if isOpen then closeActiveDropdown() end
				table.clear(items)
				selectedVal = nil
				btn.Text = "Select... ▼"
			end
			function dd:SetValues(newList)
				self:Clear()
				for _, v in ipairs(newList or {}) do self:Add(v) end
			end
			function dd:GetValue() return selectedVal end
			function dd:GetCount() return #items end
			return dd
		end

		return tabApi
	end

	-- Pestaña opcional "Design" (temas + tamaño de fuente)
	function windowObj:AddDesignTab(tabName, iconText)
		local designTab = self:AddTab(tabName or "Design", iconText or "🎨")

		designTab:AddSection("Interface Theme")
		local choices = {}
		for _, tName in ipairs(THEME_ORDER) do
			table.insert(choices, {
				name = tName,
				color = THEMES[tName].accent,
				glass = THEMES[tName].isGlass,
			})
		end
		local themeChoices
		themeChoices = designTab:AddColorChoices("Theme", choices, function(tName)
			applyTheme(tName, true)
			notify("Theme Saved", "Theme applied: " .. tName, 2.5)
		end, designConfig.Theme)

		designTab:AddSection("Text Size")
		local fontSlider = designTab:AddSlider("Font Scale", 80, 130, math.floor(currentFontScale * 100 + 0.5), function(v)
			setGlobalFontScale(v / 100, false)
		end, {
			step = 5,
			suffix = "%",
			onRelease = function() saveDesignConfig() end,
		})

		designTab:AddSection("Reset")
		designTab:AddButton("Reset Design (Default)", function()
			applyTheme("Royal Purple", true)
			themeChoices:Select("Royal Purple", true)
			setGlobalFontScale(1.0, true)
			fontSlider:Set(100, true)
			notify("Design Reset", "Default theme & font scale restored.", 2.5)
		end)

		return designTab
	end

	-- Aplica el tema / escala guardados a lo ya creado
	if designConfig.Theme ~= "Royal Purple" then
		for fn in pairs(themeListeners) do pcall(fn) end
	end
	if math.abs(currentFontScale - 1.0) > 0.001 then
		setGlobalFontScale(currentFontScale, false)
	end

	return windowObj
end

return ProyectadosUI
