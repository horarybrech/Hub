--!nonstrict
-- ProyectadosUI Library v5.1 (módulo independiente) - diseño moderno
-- Cambios vs V4:
--  * Switch: un solo handler (sin doble toggle) + soporte táctil + estado inicial + Set(val, silent)
--  * Fuga de conexiones corregida (Maid propio por ventana, sin _G compartido)
--  * Theme listeners con desregistro automático al destruir el objeto
--  * Escala responsive (según viewport) con tope configurable
--  * Temas Glass generados con helper (menos código repetido)
--  * Dropdown con búsqueda automática en listas largas
--  * Notificaciones con límite máximo visible
--  * Nuevos: AddSlider, AddKeybind, AddSection, ToggleKey configurable
--  * Errores de callbacks ya no se tragan en silencio (warn)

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
	local floatText = tostring(options.FloatingText or "PH")
	local guiName = tostring(options.GuiName or "PH_NativeUI")
	local designFile = tostring(options.ConfigFile or "Proyectados_Design.json")
	local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	local baseSize = options.Size or Vector2.new(690, 455)
	local fixedScale = tonumber(options.Scale) -- nil = automático
	local maxAutoScale = tonumber(options.MaxScale) or 0.8
	local MAX_NOTIFS = tonumber(options.MaxNotifications) or 5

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

	-- ---------- Notificaciones (con límite) ----------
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

	local activeNotifs = {}
	local function removeNotif(card)
		local i = table.find(activeNotifs, card)
		if i then table.remove(activeNotifs, i) end
		if card and card.Parent then card:Destroy() end
	end

	local function notify(title, text, duration)
		pcall(function()
			while #activeNotifs >= MAX_NOTIFS do
				removeNotif(activeNotifs[1])
			end

			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, 0, 0, 52)
			card.BackgroundColor3 = palette.panel
			card.BackgroundTransparency = 1
			card.ClipsDescendants = true
			card.ZIndex = 121
			card.Parent = notifHolder
			addCorner(card, 10)
			local st = addStroke(card, palette.accent, 1.2)
			st.Transparency = 1
			table.insert(activeNotifs, card)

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

			local progress = Instance.new("Frame")
			progress.Size = UDim2.new(1, 0, 0, 2)
			progress.Position = UDim2.new(0, 0, 1, -2)
			progress.BackgroundColor3 = palette.accent
			progress.BorderSizePixel = 0
			progress.ZIndex = 122
			progress.Parent = card
			TweenService:Create(progress, TweenInfo.new(tonumber(duration) or 4, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()

			tweenObj(card, 0.25, { BackgroundTransparency = palette.isGlass and 0.18 or 0.05 })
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
				removeNotif(card)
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

	-- ---------- Arrastre (sin fugas de conexiones) ----------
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

	-- ---------- Ventana principal ----------
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.ZIndex = 2
	mainFrame.Size = UDim2.fromOffset(baseSize.X, baseSize.Y)
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.BackgroundColor3 = palette.bg
	mainFrame.BackgroundTransparency = palette.bgTrans
	mainFrame.Visible = options.StartVisible ~= false
	mainFrame.Parent = screenGui
	addCorner(mainFrame, 14)

	local mainStroke = addStroke(mainFrame, palette.accent, 1.5)
	mainStroke.Transparency = 0.35
	local mainGrad = addGradient(mainFrame, palette.gradC1, palette.gradC2, palette.gradRot)
	mainGrad.Enabled = palette.isGlass

	-- Escala responsive: se adapta al viewport (con tope), o fija si pasas options.Scale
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

	-- Sombra suave: hermano de mainFrame (detrás), sincronizado en posición, tamaño y escala
	local shadow = Instance.new("ImageLabel")
	shadow.Name = "MainShadow"
	shadow.BackgroundTransparency = 1
	shadow.Image = "rbxassetid://1316045217"
	shadow.ImageColor3 = Color3.new(0, 0, 0)
	shadow.ImageTransparency = 0.55
	shadow.ScaleType = Enum.ScaleType.Slice
	shadow.SliceCenter = Rect.new(10, 10, 118, 118)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.ZIndex = 1
	shadow.Parent = screenGui
	local shadowScale = Instance.new("UIScale")
	shadowScale.Parent = shadow

	local function syncShadow()
		shadow.Visible = mainFrame.Visible
		shadow.Position = mainFrame.Position + UDim2.fromOffset(0, 8)
		shadow.Size = mainFrame.Size + UDim2.fromOffset(56, 56)
		shadowScale.Scale = uiScale.Scale
	end
	mainFrame:GetPropertyChangedSignal("Position"):Connect(syncShadow)
	mainFrame:GetPropertyChangedSignal("Size"):Connect(syncShadow)
	mainFrame:GetPropertyChangedSignal("Visible"):Connect(syncShadow)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(syncShadow)
	syncShadow()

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

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 40)
	topBar.BackgroundColor3 = Color3.new(1, 1, 1)
	topBar.BackgroundTransparency = palette.isGlass and 0.35 or 0
	topBar.Parent = mainFrame
	addCorner(topBar, 14)
	local topGrad = addGradient(topBar, palette.panel, palette.bg, 0)
	makeDraggable(mainFrame, topBar)

	local accentLine = Instance.new("Frame")
	accentLine.Size = UDim2.new(1, 0, 0, 2)
	accentLine.Position = UDim2.new(0, 0, 1, -2)
	accentLine.BackgroundColor3 = palette.accent
	accentLine.BorderSizePixel = 0
	accentLine.Parent = topBar
	local lineFade = Instance.new("UIGradient")
	lineFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	lineFade.Parent = accentLine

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
	closeBtn.BackgroundColor3 = rgb(185, 50, 68)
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
	sideNav.BorderSizePixel = 0
	sideNav.ScrollBarThickness = 2
	sideNav.CanvasSize = UDim2.fromOffset(0, 0)
	sideNav.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sideNav.Parent = bodyFrame
	addCorner(sideNav, 12)
	local sideStroke = addStroke(sideNav, palette.border, 1)

	local sideList = Instance.new("UIListLayout")
	sideList.Padding = UDim.new(0, 4)
	sideList.SortOrder = Enum.SortOrder.LayoutOrder
	sideList.Parent = sideNav
	addPadding(sideNav, 6, 6, 6, 6)

	local pagesHolder = Instance.new("Frame")
	pagesHolder.Size = UDim2.new(1, -182, 1, -12)
	pagesHolder.Position = UDim2.fromOffset(176, 6)
	pagesHolder.BackgroundColor3 = palette.panel
	pagesHolder.BackgroundTransparency = palette.panelTrans
	pagesHolder.ClipsDescendants = true
	pagesHolder.Parent = bodyFrame
	addCorner(pagesHolder, 12)
	local pagesStroke = addStroke(pagesHolder, palette.border, 1)

	local isMinimized = false
	minBtn.MouseButton1Click:Connect(function()
		closeActiveDropdown()
		isMinimized = not isMinimized
		bodyFrame.Visible = not isMinimized
		tweenObj(mainFrame, 0.2, {
			Size = isMinimized and UDim2.fromOffset(baseSize.X, 40) or UDim2.fromOffset(baseSize.X, baseSize.Y),
		})
		minBtn.Text = isMinimized and "+" or "-"
	end)

	closeBtn.MouseButton1Click:Connect(function()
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
		if mainFrame.Parent then
			setMainVisible(not mainFrame.Visible)
		end
	end)

	-- ---------- Tabs ----------
	local allTabRegistry = {}
	local activeTabIndex = 1
	local navOrderCounter = 0

	local function applyTabVisibility()
		for i, entry in ipairs(allTabRegistry) do
			local isShown = (i == activeTabIndex)
			local wasShown = entry.page.Visible
			entry.page.Visible = isShown
			if isShown and not wasShown then
				entry.page.Position = UDim2.fromOffset(0, 12)
				tweenObj(entry.page, 0.25, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
			end
			if entry.navGrad then entry.navGrad.Enabled = isShown end
			tweenObj(entry.navBtn, 0.15, {
				BackgroundColor3 = isShown and palette.accent or palette.item,
				BackgroundTransparency = isShown and (palette.isGlass and 0.12 or 0) or palette.itemTrans,
			})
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
	function windowObj:SetTheme(themeName, save) applyTheme(themeName, save ~= false) end
	function windowObj:GetTheme() return designConfig.Theme end
	function windowObj:SetFontScale(scale, save) setGlobalFontScale(scale, save ~= false) end
	function windowObj:GetFontScale() return currentFontScale end
	function windowObj:Destroy() destroyWindow() end

	function windowObj:AddTab(tabName, iconText)
		local page = Instance.new("ScrollingFrame")
		page.Name = tostring(tabName) .. "Page"
		page.Size = UDim2.new(1, 0, 1, 0)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 3
		page.CanvasSize = UDim2.fromOffset(0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = (#allTabRegistry == 0)
		page.Parent = pagesHolder

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = page
		addPadding(page, 8, 10, 8, 8)

		navOrderCounter = navOrderCounter + 1
		local isFirst = (#allTabRegistry == 0)
		local navBtn = Instance.new("TextButton")
		navBtn.LayoutOrder = navOrderCounter
		navBtn.Size = UDim2.new(1, 0, 0, 28)
		navBtn.BackgroundColor3 = isFirst and palette.accent or palette.item
		navBtn.BackgroundTransparency = isFirst and (palette.isGlass and 0.12 or 0) or palette.itemTrans
		navBtn.Text = (iconText and (iconText .. "  ") or "") .. tostring(tabName)
		navBtn.TextColor3 = palette.text
		navBtn.TextXAlignment = Enum.TextXAlignment.Left
		navBtn.TextTruncate = Enum.TextTruncate.AtEnd
		navBtn.Font = Enum.Font.GothamSemibold
		navBtn.TextSize = 11
		navBtn:SetAttribute("MaxScaledTextSize", 14)
		navBtn.Parent = sideNav
		addCorner(navBtn, 8)
		registerScalableContainer(navBtn, 28)
		addPadding(navBtn, 0, 0, 8, 6)
		local navGrad = Instance.new("UIGradient")
		navGrad.Color = ColorSequence.new(rgb(255, 255, 255), rgb(185, 185, 185))
		navGrad.Rotation = 90
		navGrad.Enabled = isFirst
		navGrad.Parent = navBtn

		local idx = #allTabRegistry + 1
		allTabRegistry[idx] = { index = idx, name = tabName, page = page, navBtn = navBtn, navGrad = navGrad }

		local function activateTab()
			closeActiveDropdown()
			activeTabIndex = idx
			applyTabVisibility()
		end

		navBtn.MouseButton1Click:Connect(activateTab)
		navBtn.MouseEnter:Connect(function()
			if activeTabIndex ~= idx then tweenObj(navBtn, 0.12, { BackgroundColor3 = palette.itemHover }) end
		end)
		navBtn.MouseLeave:Connect(function()
			if activeTabIndex ~= idx then tweenObj(navBtn, 0.12, { BackgroundColor3 = palette.item }) end
		end)

		local orderCounter = 0
		local function nextOrder()
			orderCounter = orderCounter + 1
			return orderCounter
		end

		-- Crea el contenedor base (fila) que usan casi todos los componentes
		local function makeRow(height)
			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, height)
			holder.BackgroundColor3 = palette.item
			holder.BackgroundTransparency = palette.itemTrans
			holder.Parent = page
			addCorner(holder, 8)
			local st = addStroke(holder, palette.border, 1)
			st.Transparency = 0.35
			registerScalableContainer(holder, height)
			registerThemeListener(function()
				holder.BackgroundColor3 = palette.item
				holder.BackgroundTransparency = palette.itemTrans
				st.Color = palette.border
			end, holder)
			return holder, st
		end

		local function makeRowLabel(parent, text, widthScale, widthOffset)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(widthScale, widthOffset, 1, 0)
			lbl.Position = UDim2.fromOffset(10, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = tostring(text or "")
			lbl.TextColor3 = palette.text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.Gotham
			lbl.TextSize = 12
			lbl:SetAttribute("MaxScaledTextSize", 16)
			lbl.Parent = parent
			registerThemeListener(function() lbl.TextColor3 = palette.text end, lbl)
			return lbl
		end

		local tabApi = { Name = tabName }
		function tabApi:Show() activateTab() end

		-- ---------- Label ----------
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
			addPadding(lbl, 4, 4, 8, 8)

			registerThemeListener(function()
				lbl.BackgroundColor3 = palette.item
				lbl.BackgroundTransparency = palette.isGlass and 0.58 or 0.5
				lbl.TextColor3 = palette.text
			end, lbl)
			return lbl
		end

		-- ---------- Sección (título con línea de acento) ----------
		function tabApi:AddSection(text)
			local holder = Instance.new("Frame")
			holder.LayoutOrder = nextOrder()
			holder.Size = UDim2.new(1, 0, 0, 24)
			holder.BackgroundTransparency = 1
			holder.Parent = page

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 1, -4)
			lbl.BackgroundTransparency = 1
			lbl.Text = string.upper(tostring(text or ""))
			lbl.TextColor3 = palette.accent
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 11
			lbl:SetAttribute("MaxScaledTextSize", 15)
			lbl.Parent = holder
			addPadding(lbl, 0, 0, 4, 0)

			local line = Instance.new("Frame")
			line.Size = UDim2.new(1, 0, 0, 1)
			line.Position = UDim2.new(0, 0, 1, -1)
			line.BackgroundColor3 = palette.accent
			line.BackgroundTransparency = 0.6
			line.BorderSizePixel = 0
			line.Parent = holder

			registerThemeListener(function()
				lbl.TextColor3 = palette.accent
				line.BackgroundColor3 = palette.accent
			end, holder)
			return lbl
		end

		-- ---------- Botón ----------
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
			addCorner(btn, 8)
			local st = addStroke(btn, palette.border, 1)
			st.Transparency = 0.35
			registerScalableContainer(btn, 30)

			-- Efecto de pulsación
			local pressScale = Instance.new("UIScale")
			pressScale.Parent = btn
			btn.MouseButton1Down:Connect(function() tweenObj(pressScale, 0.08, { Scale = 0.97 }) end)
			btn.MouseButton1Up:Connect(function() tweenObj(pressScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
			btn.MouseLeave:Connect(function() tweenObj(pressScale, 0.12, { Scale = 1 }) end)

			btn.MouseEnter:Connect(function()
				tweenObj(btn, 0.12, { BackgroundColor3 = palette.itemHover })
				tweenObj(st, 0.12, { Color = palette.accent })
			end)
			btn.MouseLeave:Connect(function()
				tweenObj(btn, 0.12, { BackgroundColor3 = palette.item })
				tweenObj(st, 0.12, { Color = palette.border })
			end)
			btn.Activated:Connect(function()
				closeActiveDropdown()
				safeCall(callback)
			end)

			registerThemeListener(function()
				btn.BackgroundColor3 = palette.item
				btn.BackgroundTransparency = palette.itemTrans
				btn.TextColor3 = palette.text
				st.Color = palette.border
			end, btn)
			return btn
		end

		-- ---------- Switch ----------
		function tabApi:AddSwitch(text, callback, default)
			local state = false
			local holder = makeRow(32)
			makeRowLabel(holder, text or "Switch", 1, -64)

			local track = Instance.new("Frame")
			track.Size = UDim2.fromOffset(44, 22)
			track.Position = UDim2.new(1, -54, 0.5, -11)
			track.BackgroundColor3 = palette.off
			track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			track.Parent = holder
			addCorner(track, 11)

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(16, 16)
			knob.Position = UDim2.fromOffset(3, 3)
			knob.BackgroundColor3 = rgb(245, 245, 250)
			knob.Parent = track
			addCorner(knob, 8)

			-- Único punto de entrada de input (evita el doble toggle y soporta táctil)
			local hit = Instance.new("TextButton")
			hit.Size = UDim2.fromScale(1, 1)
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.AutoButtonColor = false
			hit.ZIndex = 5
			hit.Parent = holder

			local swObj = {}
			local function setState(newVal, silent)
				state = (newVal == true)
				tweenObj(track, 0.16, { BackgroundColor3 = state and palette.on or palette.off })
				tweenObj(knob, 0.22, { Position = state and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
				if not silent then safeCall(callback, state) end
			end

			function swObj:Set(val, silent) setState(val, silent == true) end
			function swObj:Get() return state end

			hit.Activated:Connect(function()
				closeActiveDropdown()
				setState(not state, false)
			end)
			hit.MouseEnter:Connect(function() tweenObj(holder, 0.12, { BackgroundColor3 = palette.itemHover }) end)
			hit.MouseLeave:Connect(function() tweenObj(holder, 0.12, { BackgroundColor3 = palette.item }) end)

			registerThemeListener(function()
				track.BackgroundColor3 = state and palette.on or palette.off
				track.BackgroundTransparency = palette.isGlass and 0.15 or 0
			end, holder)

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

			local holder = makeRow(46)
			local lbl = makeRowLabel(holder, text or "Slider", 0.6, -10)
			lbl.Size = UDim2.new(0.6, -10, 0, 24)
			lbl.Position = UDim2.fromOffset(10, 2)

			local valueLbl = Instance.new("TextLabel")
			valueLbl.Size = UDim2.new(0.4, -12, 0, 24)
			valueLbl.Position = UDim2.new(0.6, 0, 0, 2)
			valueLbl.BackgroundTransparency = 1
			valueLbl.TextXAlignment = Enum.TextXAlignment.Right
			valueLbl.TextColor3 = palette.muted
			valueLbl.Font = Enum.Font.GothamMedium
			valueLbl.TextSize = 11
			valueLbl:SetAttribute("MaxScaledTextSize", 14)
			valueLbl.Parent = holder

			local bar = Instance.new("TextButton")
			bar.Size = UDim2.new(1, -24, 0, 8)
			bar.Position = UDim2.new(0, 12, 1, -14)
			bar.BackgroundColor3 = palette.off
			bar.Text = ""
			bar.AutoButtonColor = false
			bar.Parent = holder
			addCorner(bar, 4)

			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(0, 1)
			fill.BackgroundColor3 = palette.accent
			fill.BorderSizePixel = 0
			fill.Parent = bar
			addCorner(fill, 4)

			local knob = Instance.new("Frame")
			knob.Size = UDim2.fromOffset(12, 12)
			knob.AnchorPoint = Vector2.new(0.5, 0.5)
			knob.BackgroundColor3 = rgb(245, 245, 250)
			knob.ZIndex = 3
			knob.Parent = bar
			addCorner(knob, 6)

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
				tweenObj(knob, 0.15, { Size = UDim2.fromOffset(12, 12) })
			end

			bar.InputBegan:Connect(function(input)
				if not isPointerInput(input) then return end
				closeActiveDropdown()
				dragging = true
				page.ScrollingEnabled = false -- evita que la página haga scroll mientras arrastras
				tweenObj(knob, 0.12, { Size = UDim2.fromOffset(16, 16) })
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
				valueLbl.TextColor3 = palette.muted
			end, holder)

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

			local holder = makeRow(32)
			makeRowLabel(holder, text or "Keybind", 1, -110)

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(90, 24)
			btn.Position = UDim2.new(1, -98, 0.5, -12)
			btn.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
			btn.BackgroundTransparency = palette.isGlass and 0.25 or 0
			btn.TextColor3 = palette.text
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 11
			btn:SetAttribute("MaxScaledTextSize", 14)
			btn.Parent = holder
			addCorner(btn, 5)
			local btnSt = addStroke(btn, palette.border, 1)

			local function render()
				btn.Text = listening and "..." or (key and key.Name or "None")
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

			registerThemeListener(function()
				btn.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
				btn.BackgroundTransparency = palette.isGlass and 0.25 or 0
				btn.TextColor3 = palette.text
				btnSt.Color = palette.border
			end, holder)

			local kbObj = {}
			function kbObj:Set(newKey) key = newKey; render() end
			function kbObj:Get() return key end
			return kbObj
		end

		-- ---------- TextBox ----------
		function tabApi:AddTextBox(labelText, callback, opts)
			opts = opts or {}
			local holder = makeRow(34)
			makeRowLabel(holder, labelText or "Input", 0.54, -10)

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

			box.Focused:Connect(function() tweenObj(boxSt, 0.15, { Color = palette.accent }) end)
			box.FocusLost:Connect(function()
				tweenObj(boxSt, 0.15, { Color = palette.border })
				safeCall(callback, box.Text)
			end)

			registerThemeListener(function()
				box.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
				box.BackgroundTransparency = palette.isGlass and 0.25 or 0
				box.TextColor3 = palette.text
				box.PlaceholderColor3 = palette.muted
				boxSt.Color = palette.border
			end, holder)

			return box
		end

		-- ---------- Dropdown (con búsqueda automática) ----------
		function tabApi:AddDropdown(labelText, callback, opts)
			opts = opts or {}
			local items = {}
			local selectedVal = nil
			local isOpen = false
			local multiToggleMode = (opts.multiToggle == true)
			local searchThreshold = tonumber(opts.searchThreshold) or 8
			local maxMenuHeight = tonumber(opts.maxHeight) or 195
			local query = ""
			local SEARCH_H = 32

			local holder = makeRow(34)
			makeRowLabel(holder, labelText or "Dropdown", 0.38, -10)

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
			btn.Parent = holder
			addCorner(btn, 5)
			local btnSt = addStroke(btn, palette.border, 1)

			-- Menú flotante (vive en el overlay)
			local menuFrame = Instance.new("Frame")
			menuFrame.Name = "DropdownMenu"
			menuFrame.BackgroundColor3 = palette.panel
			menuFrame.BackgroundTransparency = palette.isGlass and 0.14 or 0
			menuFrame.Visible = false
			menuFrame.Active = true
			menuFrame.ZIndex = 95
			menuFrame.Parent = dropdownOverlay
			addCorner(menuFrame, 10)
			menuFrame.ClipsDescendants = true
			local menuSt = addStroke(menuFrame, palette.accent, 1.5)

			local searchBox = Instance.new("TextBox")
			searchBox.Size = UDim2.new(1, -8, 0, 24)
			searchBox.Position = UDim2.fromOffset(4, 4)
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
			addCorner(searchBox, 6)

			local list = Instance.new("ScrollingFrame")
			list.Size = UDim2.fromScale(1, 1)
			list.BackgroundTransparency = 1
			list.BorderSizePixel = 0
			list.ScrollBarThickness = 3
			list.CanvasSize = UDim2.fromOffset(0, 0)
			list.AutomaticCanvasSize = Enum.AutomaticSize.Y
			list.ZIndex = 96
			list.Parent = menuFrame

			local menuLayout = Instance.new("UIListLayout")
			menuLayout.Padding = UDim.new(0, 3)
			menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
			menuLayout.Parent = list
			addPadding(list, 4, 4, 4, 4)

			local function getOptionHeight()
				return math.floor(24 * math.max(1.0, currentFontScale) + 0.5)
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
						optBtn.BackgroundColor3 = isMarked and palette.accent or palette.item
						optBtn.BackgroundTransparency = isMarked and (palette.isGlass and 0.1 or 0) or palette.itemTrans
						optBtn.Text = (isMarked and multiToggleMode and "✔ " or "") .. valText
						optBtn.TextColor3 = palette.text
						optBtn.Font = Enum.Font.Gotham
						optBtn.TextSize = 11
						optBtn:SetAttribute("MaxScaledTextSize", 14)
						optBtn.TextXAlignment = Enum.TextXAlignment.Left
						optBtn.TextTruncate = Enum.TextTruncate.AtEnd
						optBtn.ZIndex = 97
						optBtn.Parent = list
						addCorner(optBtn, 6)
						addPadding(optBtn, 0, 0, 6, 6)
						applyFontScaleToObject(optBtn)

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
				local rowHeight = getOptionHeight() + 3
				local desiredHeight = math.min(#items * rowHeight + 10, maxMenuHeight) + topOffset
				local screenHeight = dropdownOverlay.AbsoluteSize.Y
				local screenWidth = dropdownOverlay.AbsoluteSize.X
				local openUpwards = (absPos.Y + absSize.Y + desiredHeight > screenHeight - 8) and (absPos.Y > desiredHeight + 8)
				local posY = openUpwards and (absPos.Y - desiredHeight - 2) or (absPos.Y + absSize.Y + 2)
				local width = math.clamp(math.max(absSize.X, 175), 140, math.max(140, screenWidth - 16))
				local posX = math.clamp(absPos.X, 8, math.max(8, screenWidth - width - 8))

				menuFrame.Size = UDim2.fromOffset(width, 0)
				menuFrame.Position = UDim2.fromOffset(posX, openUpwards and (absPos.Y - 2) or posY)
				menuFrame.Visible = true
				tweenObj(menuFrame, 0.16, {
					Size = UDim2.fromOffset(width, desiredHeight),
					Position = UDim2.fromOffset(posX, posY),
				}, Enum.EasingStyle.Quint)
				dropdownOverlay.Visible = true
				isOpen = true
				activeDropdownCloseFn = closeMenu
			end

			btn.Activated:Connect(function()
				local wasOpen = isOpen
				closeActiveDropdown()
				if not wasOpen then positionAndOpenMenu() end
			end)

			-- Limpieza: el menú vive en el overlay, hay que destruirlo junto con la fila
			holder.Destroying:Connect(function()
				if isOpen then closeActiveDropdown() end
				menuFrame:Destroy()
			end)

			registerThemeListener(function()
				btn.BackgroundColor3 = palette.isGlass and palette.panel or palette.bg
				btn.BackgroundTransparency = palette.isGlass and 0.25 or 0
				btn.TextColor3 = palette.text
				btnSt.Color = palette.border
				menuFrame.BackgroundColor3 = palette.panel
				menuFrame.BackgroundTransparency = palette.isGlass and 0.14 or 0
				menuSt.Color = palette.accent
				searchBox.BackgroundColor3 = palette.item
				searchBox.BackgroundTransparency = palette.itemTrans
				searchBox.TextColor3 = palette.text
				searchBox.PlaceholderColor3 = palette.muted
			end, holder)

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
		designTab:AddSection("Interface Themes")
		local activeThemeLbl = designTab:AddLabel("Active Theme: " .. designConfig.Theme)

		local themeDd = designTab:AddDropdown("Select Theme", function(tName)
			applyTheme(tName, true)
			activeThemeLbl.Text = "Active Theme: " .. tName
			notify("Theme Saved", "Theme applied: " .. tName, 2.5)
		end)
		for _, tName in ipairs(THEME_ORDER) do themeDd:Add(tName) end
		themeDd:Select(designConfig.Theme)

		designTab:AddSection("Font Size (auto-saved)")
		local function scaleText()
			return string.format("Current Font Scale: %d%%", math.floor(currentFontScale * 100 + 0.5))
		end
		local fontScaleLbl = designTab:AddLabel(scaleText())

		local fontScaleDd = designTab:AddDropdown("Font Scale Preset", function(opt)
			local pct = tonumber(tostring(opt):match("(%d+)"))
			if pct then
				setGlobalFontScale(pct / 100, true)
				fontScaleLbl.Text = scaleText()
			end
		end)
		for _, pct in ipairs({ 80, 90, 100, 110, 120, 130 }) do fontScaleDd:Add(tostring(pct) .. "%") end
		fontScaleDd:Select(tostring(math.floor(currentFontScale * 100 + 0.5)) .. "%")

		designTab:AddButton("Font Size + (Bigger)", function()
			setGlobalFontScale(currentFontScale + 0.05, true)
			fontScaleLbl.Text = scaleText()
		end)
		designTab:AddButton("Font Size - (Smaller)", function()
			setGlobalFontScale(currentFontScale - 0.05, true)
			fontScaleLbl.Text = scaleText()
		end)
		designTab:AddButton("Reset Design (Default)", function()
			applyTheme("Royal Purple", true)
			themeDd:Select("Royal Purple")
			activeThemeLbl.Text = "Active Theme: Royal Purple"
			setGlobalFontScale(1.0, true)
			fontScaleDd:Select("100%")
			fontScaleLbl.Text = scaleText()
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
