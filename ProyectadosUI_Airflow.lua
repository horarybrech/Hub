-- Proyectados UI (AirFlow edition)
-- Reemplaza a ProyectadosUiV6.luau con la misma API, dibujada con AirFlow, que se
-- descarga del repo (Incognitos Solo Gui.txt). El script principal no cambia.
if not game:IsLoaded() then
    game.Loaded:Wait()
end

-- ============================================================================
-- Capa de compatibilidad: API vieja de ProyectadosUI -> AirFlow
-- ============================================================================
local environment = (type(getgenv) == "function" and getgenv()) or _G
local PlayersService = game:GetService("Players")

-- La libreria vive en el repo; se descarga y se recorta justo antes de la parte que
-- construye el menu "Incognitos", para recibir solo la tabla Library.
local LIBRARY_URL = "https://raw.githubusercontent.com/horarybrech/Hub/refs/heads/main/Incognitos%20Solo%20Gui.txt"

local function fetchAirflow()
    local okGet, source = pcall(game.HttpGet, game, LIBRARY_URL)
    if not okGet or type(source) ~= "string" or source == "" then
        error("no se pudo descargar la libreria: " .. tostring(source))
    end
    local first = source:find("local function LoadAirflow()", 1, true)
    local last = source:find("\nlocal Library, T", 1, true)
    if not first or not last or last < first then
        error("el archivo de la libreria cambio de estructura (no se hallo LoadAirflow o su final)")
    end
    local chunk, err = loadstring(source:sub(first, last) .. "\nreturn LoadAirflow()", "=AirFlow")
    if not chunk then
        error("la libreria no compila: " .. tostring(err))
    end
    return chunk()
end

local okLib, Library = pcall(fetchAirflow)
if not okLib or type(Library) ~= "table" then
    warn("[ProyectadosUI] AirFlow no cargo: " .. tostring(Library))
    return nil
end

local TAB_ICONS = {
    ["⚡"] = "zap", ["🔥"] = "flame", ["♻"] = "refresh-cw", ["⚙"] = "map",
    ["🐾"] = "paw-print", ["👑"] = "crown", ["❄"] = "snowflake", ["⚔"] = "swords",
    ["🛡"] = "shield", ["✨"] = "sparkles", ["🔄"] = "server", ["🎨"] = "palette",
    ["💾"] = "save",
}

local function resolveIcon(icon)
    if type(icon) == "string" then
        if TAB_ICONS[icon] then
            return TAB_ICONS[icon]
        end
        if icon:match("^[%a][%w%-]*$") then
            return icon
        end
    end
    return "layout-grid"
end

local function makeScreenGui(name)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local parent
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and typeof(hui) == "Instance" then
            parent = hui
        end
    end
    local ok = pcall(function()
        gui.Parent = parent or game:GetService("CoreGui")
    end)
    if not ok or not gui.Parent then
        gui.Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui")
    end
    return gui
end

-- ---- Label: el script lo trata como un TextLabel (.Text/.TextColor3/.Visible) ----
local LabelProxy = {}
LabelProxy.__index = function(self, key)
    local state = rawget(self, "_state")
    if state[key] ~= nil then
        return state[key]
    end
    return LabelProxy[key]
end
LabelProxy.__newindex = function(self, key, value)
    local state = rawget(self, "_state")
    local element = rawget(self, "_el")
    state[key] = value
    if not element then
        return
    end
    if key == "Text" then
        pcall(element.Set, element, tostring(value))
    elseif key == "TextColor3" then
        pcall(element.SetColor, element, value)
    elseif key == "Visible" then
        pcall(element.SetVisible, element, value == true)
    end
end

local function newLabel(element, text)
    local proxy = setmetatable({}, LabelProxy)
    rawset(proxy, "_el", element)
    rawset(proxy, "_state", { Text = text, Visible = true })
    return proxy
end

-- ---- Dropdown: Add/Clear/SetValues/Select/SetButtonText sobre AirFlow ----
local DropdownProxy = {}
DropdownProxy.__index = DropdownProxy

function DropdownProxy:_flush()
    if self._pending then
        return
    end
    self._pending = true
    task.defer(function()
        self._pending = false
        local element = self._el
        if not element then
            return
        end
        pcall(element.Refresh, element, table.clone(self._list), true, true)
        self:_sync()
    end)
end

-- En multi, el script es dueno de la seleccion (isSelected): se refleja en el menu.
function DropdownProxy:_sync()
    if not self._multi or type(self._isSelected) ~= "function" or self._busy then
        return
    end
    local picked, map = {}, {}
    for _, option in ipairs(self._list) do
        local ok, selected = pcall(self._isSelected, option)
        if ok and selected then
            picked[#picked + 1] = option
            map[option] = true
        end
    end
    self._prev = map
    if self._el then
        pcall(self._el.Set, self._el, picked, true)
    end
end

function DropdownProxy:Add(item)
    self._list[#self._list + 1] = tostring(item)
    self:_flush()
end

function DropdownProxy:Clear()
    self._list = {}
    self:_flush()
end

function DropdownProxy:SetValues(list)
    self._list = {}
    for _, item in ipairs(list or {}) do
        self._list[#self._list + 1] = tostring(item)
    end
    self:_flush()
end

function DropdownProxy:Select(item)
    if self._el and not self._multi then
        pcall(self._el.Set, self._el, item, true)
    end
end

function DropdownProxy:SetButtonText()
    self:_sync()
end

function DropdownProxy:Get()
    return self._el and self._el:Get()
end

-- ---- Tab ----
local TabProxy = {}
TabProxy.__index = TabProxy

function TabProxy:AddLabel(text)
    text = tostring(text == nil and "" or text)
    -- Textos sin minusculas ("FARM CONTROLS", "#1  INDUSTRIAL ZONE") son encabezados.
    if text:find("%u") and not text:find("%l") then
        pcall(self._tab.Section, self._tab, text)
        return newLabel(nil, text)
    end
    local element = self._tab:CreateLabel({ Text = text })
    return newLabel(element, text)
end

function TabProxy:AddButton(text, callback)
    return self._tab:CreateButton({
        Name = tostring(text),
        Callback = function()
            if callback then
                callback()
            end
        end,
    })
end

function TabProxy:AddSwitch(text, callback)
    local element = self._tab:CreateToggle({
        Name = tostring(text),
        CurrentValue = false,
        Callback = function(value)
            if callback then
                callback(value)
            end
        end,
    })
    return {
        _el = element,
        Set = function(_, value)
            element:Set(value == true)
        end,
        Get = function()
            return element:Get()
        end,
    }
end

function TabProxy:AddTextBox(text, callback, options)
    options = options or {}
    local element
    element = self._tab:CreateInput({
        Name = tostring(text),
        PlaceholderText = "...",
        CurrentValue = options.default ~= nil and tostring(options.default) or "",
        Callback = function(value)
            if callback then
                callback(value)
            end
            if options.clear == true and element then
                pcall(element.Set, element, "")
            end
        end,
    })
    return element
end

function TabProxy:AddDropdown(text, callback, options)
    options = options or {}
    local proxy = setmetatable({
        _list = {},
        _multi = options.multiToggle == true,
        _isSelected = options.isSelected,
        _prev = {},
        _busy = false,
        _pending = false,
    }, DropdownProxy)

    local function onChange(value)
        if not callback then
            return
        end
        if proxy._multi then
            local list = type(value) == "table" and value or {}
            local current, changed = {}, {}
            for _, item in ipairs(list) do
                current[item] = true
                if not proxy._prev[item] then
                    changed[#changed + 1] = item
                end
            end
            for item in pairs(proxy._prev) do
                if not current[item] then
                    changed[#changed + 1] = item
                end
            end
            proxy._prev = current
            proxy._busy = true
            for _, item in ipairs(changed) do
                pcall(callback, item)
            end
            proxy._busy = false
        else
            if type(value) == "table" then
                value = value[1]
            end
            if value ~= nil then
                callback(value)
            end
        end
    end

    proxy._el = self._tab:CreateDropdown({
        Name = tostring(text),
        Options = {},
        MultipleOptions = proxy._multi,
        AllowNone = proxy._multi,
        MaxRows = 8,
        Callback = onChange,
    })
    return proxy
end

-- ---- Window ----
local WindowProxy = {}
WindowProxy.__index = WindowProxy

function WindowProxy:AddTab(name, icon)
    local tab = self._window:CreateTab({ Name = tostring(name), Icon = resolveIcon(icon) })
    return setmetatable({ _tab = tab }, TabProxy)
end

function WindowProxy:AddDesignTab(name, icon)
    local proxy = self:AddTab(name, icon)
    pcall(function()
        proxy._tab:CreateThemeManager({ Name = "Themes", Side = "Left" })
    end)
    return proxy
end

function WindowProxy:Notify(title, text, duration)
    pcall(self._window.Notify, self._window, {
        Title = tostring(title or ""),
        Content = tostring(text or ""),
        Duration = tonumber(duration) or 4,
    })
end

function WindowProxy:SetVisible(visible)
    self._wantVisible = visible == true
    if self._ready and not self._window._destroyed then
        pcall(self._window.Toggle, self._window, self._wantVisible)
    end
end

local UI = {}

function UI:CreateWindow(options)
    options = options or {}

    local previous = environment.ProyectadosAirflowWindow
    if previous and not previous._destroyed then
        pcall(previous.Destroy, previous)
    end
    local previousGui = environment.ProyectadosAirflowGui
    if typeof(previousGui) == "Instance" then
        pcall(previousGui.Destroy, previousGui)
    end

    local title = tostring(options.Title or "Proyectados Hub")
    local opened, window = pcall(Library.CreateWindow, Library, {
        Name = title,
        Title = title,
        LoadingTitle = "PROYECTADOS HUB",
        LoadingSubtitle = "Muscle Legends",
        LoadingDuration = 0.6,
        ToggleUIKeybind = "RightControl",
        Theme = "Nebula",
        DefaultTheme = "Nebula",
        ConfigurationSaving = { Enabled = true, FolderName = "ProyectadosHub/UI" },
        ToggleButton = { Platform = "Both", Icon = "layout-grid" },
        Home = {
            Tier = false,
            Features = false,
            Stats = { "Players", "Session", "FPS", "Ping" },
        },
    })
    if not opened or type(window) ~= "table" then
        error("AirFlow CreateWindow fallo: " .. tostring(window))
    end
    environment.ProyectadosAirflowWindow = window

    local proxy = setmetatable({
        _window = window,
        _ready = false,
        _wantVisible = options.StartVisible ~= false,
    }, WindowProxy)

    -- Pantalla propia para el panel de llave y cualquier GUI extra del script.
    proxy.ScreenGui = makeScreenGui(tostring(options.GuiName or "PH_NativeUI"))
    environment.ProyectadosAirflowGui = proxy.ScreenGui
    if typeof(window.Gui) == "Instance" then
        window.Gui.Destroying:Connect(function()
            if proxy.ScreenGui then
                pcall(proxy.ScreenGui.Destroy, proxy.ScreenGui)
            end
        end)
    end

    -- Toggle() no hace nada hasta que termina la intro; mientras no haya permiso
    -- (llave sin validar) el menu se mantiene cerrado.
    task.spawn(function()
        while not window._introDone and not window._destroyed do
            task.wait(0.1)
        end
        if window._destroyed then
            return
        end
        proxy._ready = true
        pcall(window.Toggle, window, proxy._wantVisible)
        while not proxy._wantVisible and not window._destroyed do
            if window.Open then
                pcall(window.Toggle, window, false)
            end
            task.wait(0.15)
        end
    end)

    return proxy
end

return UI
