-- language: Luau, file: mtk.lua, target: Roblox executor
-- Proyectados Hub — selector UI, glass layout with animated ambient and gradient controls

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local localPlayer = Players.LocalPlayer
if not localPlayer then return end

local DISCORD_INVITE = "https://discord.gg/WRJ5RYpq6Z"
local TRACKER_URL = "https://proyectados-tracker.horarybrech.workers.dev/run"
local ANTILAG_URL = "https://raw.githubusercontent.com/horarybrech/Hub/refs/heads/main/AntiLag"

-- Clean previous instances
pcall(function()
    local hosts = { CoreGui, localPlayer:FindFirstChild("PlayerGui") }
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then table.insert(hosts, h) end
    end
    for _, host in ipairs(hosts) do
        if host then
            for _, name in ipairs({ "ProyectadosSelectorUI", "ProyectadosUnsupportedUI" }) do
                local old = host:FindFirstChild(name)
                if old then old:Destroy() end
            end
        end
    end
end)

-- ==================== CATALOG ====================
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
                Url = "https://api.oybofficial.com/api/v1/loader/proyectados.lua",
            },
            {
                Label = "Old UI",
                Tag = "No Key",
                Credits = "Made By Horarybrech",
                Description = "Interfaz estilo Elirium para Muscle Legends.",
                Url = "https://cdn.luaprotect.dev/u/3dfb57/xtq1BhCktbNthgsA",
            },
        },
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
                Url = "https://cdn.luaprotect.dev/u/3dfb57/M67znk6ZLMDlxXUp",
            },
        },
    },
}

-- ==================== PALETTE ====================
local PALETTE = {
    Bg         = Color3.fromRGB(11, 10, 18),
    Panel      = Color3.fromRGB(19, 17, 30),
    Card       = Color3.fromRGB(30, 27, 48),
    CardHover  = Color3.fromRGB(39, 35, 60),
    Row        = Color3.fromRGB(22, 20, 34),
    Accent     = Color3.fromRGB(168, 108, 255),
    Accent2    = Color3.fromRGB(96, 178, 255),
    AccentSoft = Color3.fromRGB(198, 164, 255),
    TextMain   = Color3.fromRGB(246, 244, 255),
    TextSub    = Color3.fromRGB(158, 152, 182),
    TextDim    = Color3.fromRGB(108, 102, 132),
    Stroke     = Color3.fromRGB(54, 48, 82),
    Success    = Color3.fromRGB(96, 236, 150),
    Error      = Color3.fromRGB(255, 104, 120),
}

-- ==================== NETWORK / UTIL ====================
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

local function httpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and res ~= "" then
        return res
    end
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
            Duration = duration or 4,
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
                maxPlayers = Players.MaxPlayers,
            }),
        })
    end)
end

-- ==================== UI HELPERS ====================
local function New(class, props, children)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then
            parent = v
        else
            inst[k] = v
        end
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

local function Circle()
    return New("UICorner", { CornerRadius = UDim.new(1, 0) })
end

local function Stroke(color, thickness, transparency)
    return New("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function Gradient(colorA, colorB, rotation, offset)
    return New("UIGradient", {
        Rotation = rotation or 0,
        Offset = offset or Vector2.new(),
        Color = ColorSequence.new(colorA, colorB),
    })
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

local function chip(text, bg, fg, opts)
    opts = opts or {}
    local height = opts.height or 20
    local textSize = opts.textSize or 10
    local font = opts.font or Enum.Font.GothamBold
    local pad = opts.pad or 10
    local width = math.ceil(TextService:GetTextSize(text, textSize, font, 1000).X) + pad * 2
    local frame = New("Frame", {
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = bg,
        BackgroundTransparency = opts.transparency or 0,
        BorderSizePixel = 0,
        LayoutOrder = opts.order or 0,
    }, { Corner(height / 2) })
    New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = text,
        Font = font,
        TextSize = textSize,
        TextColor3 = fg,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        Parent = frame,
    })
    if opts.stroke then
        New("UIStroke", {
            Color = opts.stroke,
            Thickness = 1,
            Transparency = opts.strokeTransparency or 0.35,
            Parent = frame,
        })
    end
    return frame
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
    TweenService:Create(button, TweenInfo.new(0.14), { BackgroundColor3 = color }):Play()
end

local function addHover(button, lighten, darken)
    button.AutoButtonColor = false
    button:SetAttribute("Base", button.BackgroundColor3)
    local function go(color, alpha)
        local base = button:GetAttribute("Base")
        if typeof(base) ~= "Color3" then return end
        TweenService:Create(button, TweenInfo.new(0.12), {
            BackgroundColor3 = base:Lerp(color, alpha),
        }):Play()
    end
    button.MouseEnter:Connect(function() go(Color3.new(1, 1, 1), lighten or 0.08) end)
    button.MouseLeave:Connect(function() go(Color3.new(1, 1, 1), 0) end)
    button.MouseButton1Down:Connect(function() go(Color3.new(0, 0, 0), darken or 0.12) end)
    button.MouseButton1Up:Connect(function() go(Color3.new(1, 1, 1), lighten or 0.08) end)
end

-- ==================== ICONS / SHARED BUTTONS ====================
local function GameIcon(parent, entry, size, position, radius)
    local r = radius or math.floor(size * 0.22)
    local holder = New("Frame", {
        Size = UDim2.fromOffset(size, size),
        Position = position or UDim2.new(),
        BackgroundColor3 = Color3.fromRGB(46, 39, 72),
        BorderSizePixel = 0,
        Parent = parent,
    }, {
        Corner(r),
        Stroke(entry.Color or PALETTE.Accent, 1, 0.55),
    })
    New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = (entry.Name or "?"):sub(1, 1),
        Font = Enum.Font.GothamBlack,
        TextSize = math.floor(size * 0.44),
        TextColor3 = PALETTE.TextMain,
        Parent = holder,
    })
    New("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = string.format("rbxthumb://type=GameIcon&id=%d&w=180&h=180", entry.UniverseId or 0),
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 2,
        Parent = holder,
    }, { Corner(r) })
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
        Corner(12),
        Stroke(Color3.fromRGB(150, 160, 255), 1, 0.25),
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
    local glow = Stroke(GREEN, 1, 0)
    local button = New("TextButton", {
        Size = size,
        Position = position or UDim2.new(),
        BackgroundColor3 = antiLagLoaded and DONE or GREEN,
        BorderSizePixel = 0,
        Text = "",
        Parent = parent,
    }, { Corner(12), glow, gradient })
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
    }, { Circle() })

    local function line(y, height, font, textSize)
        return New("TextLabel", {
            Size = UDim2.new(1, -44, 0, height),
            Position = UDim2.new(0, 39, 0.5, y),
            BackgroundTransparency = 1,
            Font = font,
            TextSize = textSize,
            TextColor3 = INK,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = button,
        })
    end
    local title = line(-14, 15, Enum.Font.GothamBlack, 13)
    local subtitle = line(1, 12, Enum.Font.GothamMedium, 10)

    local pulse = TweenService:Create(
        glow,
        TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Thickness = 3, Transparency = 0.65 }
    )
    local shine = TweenService:Create(
        gradient,
        TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Offset = Vector2.new(0.35, 0) }
    )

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
            pulse:Cancel()
            shine:Cancel()
            glow.Thickness, glow.Transparency = 1, 0
            gradient.Offset = Vector2.new()
            badge.Text = "…"
            title.Text, subtitle.Text = "Loading...", "Please wait"
            setBase(button, GREEN)
        else
            badge.Text = "⚡"
            title.Text, subtitle.Text = "BOOST FPS", "Load AntiLag"
            setBase(button, GREEN)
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
            if button.Parent then
                render(ok and "loaded" or "idle")
            end
            if not ok then
                warn("[Proyectados Selector] AntiLag:", err)
                notify("Proyectados Hub", "AntiLag failed to load. Check F9.", 4)
            end
        end)
    end)
    return button
end

-- ==================== GAME DETECTION + LOG ====================
local detectedGame = nil
for _, entry in ipairs(GAMES_CATALOG) do
    if isCurrentGame(entry) then
        detectedGame = entry
        break
    end
end

sendExecutionLog(detectedGame)

-- ==================== AMBIENT BEAMS ====================
local function addAmbient(parent)
    local layer = New("Frame", {
        Name = "Ambient",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 1,
        Parent = parent,
    })
    local beams = {
        {
            color = Color3.fromRGB(142, 86, 255),
            pos = UDim2.new(0, -120, 0, -150),
            size = UDim2.fromOffset(560, 440),
            rot = -28,
            drift = Vector2.new(46, -20),
        },
        {
            color = Color3.fromRGB(64, 150, 255),
            pos = UDim2.new(1, -320, 1, -260),
            size = UDim2.fromOffset(500, 400),
            rot = 24,
            drift = Vector2.new(-40, -18),
        },
    }
    for i, b in ipairs(beams) do
        local beam = New("Frame", {
            Size = b.size,
            Position = b.pos,
            Rotation = b.rot,
            BackgroundColor3 = b.color,
            BorderSizePixel = 0,
            BackgroundTransparency = 0.82,
            ZIndex = 1,
            Parent = layer,
        })
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.35),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Color = ColorSequence.new(b.color, b.color),
            Parent = beam,
        })
        local p1 = b.pos
        local p2 = UDim2.new(p1.X.Scale, p1.X.Offset + b.drift.X, p1.Y.Scale, p1.Y.Offset + b.drift.Y)
        TweenService:Create(
            beam,
            TweenInfo.new(8 + i * 3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
            { Position = p2 }
        ):Play()
    end
end

-- ==================== UNSUPPORTED MODAL ====================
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
        BackgroundColor3 = Color3.fromRGB(4, 3, 8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = gui,
    })

    local PADX = 20
    local INNER = 380

    local cardStroke = Stroke(PALETTE.Accent, 1.2, 1)
    local card = New("Frame", {
        Size = UDim2.fromOffset(420, 400),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = PALETTE.Bg,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = gui,
    }, {
        Corner(18),
        cardStroke,
        New("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new(Color3.fromRGB(20, 18, 32), Color3.fromRGB(12, 11, 20)),
        }),
    })

    local y = 18

    -- Header
    local header = New("Frame", {
        Size = UDim2.new(0, INNER, 0, 36),
        Position = UDim2.fromOffset(PADX, y),
        BackgroundTransparency = 1,
        Parent = card,
    })
    local headerIcon = New("Frame", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.fromOffset(0, 3),
        BackgroundColor3 = PALETTE.Accent,
        BorderSizePixel = 0,
        Parent = header,
    }, {
        Corner(10),
        Gradient(PALETTE.Accent, PALETTE.Accent2, 35),
    })
    New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "?",
        Font = Enum.Font.GothamBlack,
        TextSize = 15,
        TextColor3 = PALETTE.TextMain,
        Parent = headerIcon,
    })
    label(header, {
        Size = UDim2.new(1, -42, 0, 18),
        Position = UDim2.fromOffset(42, 0),
        Text = "Game not supported",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
    })
    label(header, {
        Size = UDim2.new(1, -42, 0, 14),
        Position = UDim2.fromOffset(42, 19),
        Text = "This place isn't on the hub's list yet.",
        TextColor3 = PALETTE.TextSub,
        TextSize = 10,
    })
    y = y + 36 + 12

    -- Place id box
    local idBox = New("Frame", {
        Size = UDim2.new(0, INNER, 0, 28),
        Position = UDim2.fromOffset(PADX, y),
        BackgroundColor3 = Color3.fromRGB(23, 21, 36),
        BorderSizePixel = 0,
        Parent = card,
    }, { Corner(9), Stroke(PALETTE.Stroke, 1, 0.4) })
    New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = string.format("placeId: %d  |  gameId: %d", game.PlaceId, game.GameId),
        Font = Enum.Font.Code,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(190, 182, 215),
        Parent = idBox,
    })
    y = y + 28 + 12

    -- Divider
    New("Frame", {
        Size = UDim2.new(0, INNER, 0, 1),
        Position = UDim2.fromOffset(PADX, y),
        BackgroundColor3 = Color3.fromRGB(52, 44, 78),
        BorderSizePixel = 0,
        Parent = card,
    })
    y = y + 1 + 12

    label(card, {
        Size = UDim2.new(0, INNER, 0, 12),
        Position = UDim2.fromOffset(PADX, y),
        Text = "SUPPORTED GAMES",
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextColor3 = PALETTE.TextDim,
    })
    y = y + 12 + 8

    for _, s in ipairs(GAMES_CATALOG) do
        local row = New("Frame", {
            Size = UDim2.new(0, INNER, 0, 38),
            Position = UDim2.fromOffset(PADX, y),
            BackgroundColor3 = Color3.fromRGB(23, 21, 36),
            BorderSizePixel = 0,
            Parent = card,
        }, { Corner(10) })
        GameIcon(row, s, 28, UDim2.fromOffset(6, 5), 8)
        label(row, {
            Size = UDim2.new(1, -120, 1, 0),
            Position = UDim2.fromOffset(42, 0),
            Text = s.Name,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextYAlignment = Enum.TextYAlignment.Center,
        })
        label(row, {
            Size = UDim2.fromOffset(84, 14),
            Position = UDim2.new(1, -92, 0.5, -7),
            Text = s.Category or "Game",
            TextColor3 = PALETTE.TextSub,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
        })
        y = y + 38 + 6
    end
    y = y + 4

    AntiLagButton(card, UDim2.new(0, INNER, 0, 44), UDim2.fromOffset(PADX, y))
    y = y + 44 + 8
    DiscordButton(card, UDim2.new(0, INNER, 0, 44), UDim2.fromOffset(PADX, y), (DISCORD_INVITE:gsub("^https?://", "")))
    y = y + 44 + 8

    local countdownLabel = label(card, {
        Size = UDim2.new(0, INNER, 0, 14),
        Position = UDim2.fromOffset(PADX, y),
        Text = "Closing in 8s · ESC or right-click",
        TextColor3 = PALETTE.TextDim,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    y = y + 14 + 16

    card.Size = UDim2.fromOffset(420, y)

    local camera = workspace.CurrentCamera
    local targetScale = 1
    if camera then
        local vp = camera.ViewportSize
        targetScale = math.clamp(math.min(vp.X / 460, vp.Y / (y + 30)), 0.6, 1)
    end
    local uiScale = New("UIScale", { Parent = card, Scale = targetScale * 0.94 })

    TweenService:Create(bg, TweenInfo.new(0.25), { BackgroundTransparency = 0.55 }):Play()
    TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
    TweenService:Create(cardStroke, TweenInfo.new(0.25), { Transparency = 0.45 }):Play()
    TweenService:Create(uiScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = targetScale }):Play()

    local closingModal = false
    local inputConn
    local function closeUnsupported()
        if closingModal or not gui.Parent then return end
        closingModal = true
        if inputConn then inputConn:Disconnect() end
        TweenService:Create(bg, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(cardStroke, TweenInfo.new(0.2), { Transparency = 1 }):Play()
        TweenService:Create(uiScale, TweenInfo.new(0.2), { Scale = targetScale * 0.94 }):Play()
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

    task.spawn(function()
        for remaining = 8, 1, -1 do
            if closingModal then return end
            countdownLabel.Text = string.format("Closing in %ds · ESC or right-click", remaining)
            task.wait(1)
        end
        if not closingModal then closeUnsupported() end
    end)
end

if not detectedGame then
    showUnsupportedModal()
    return
end

-- ==================== SELECTOR ====================
local W, H = 680, 424
local SIDEBAR_W, SIDEBAR_H = 186, H - 20
local CONTENT_X = 10 + SIDEBAR_W + 12
local CONTENT_W = W - CONTENT_X - 12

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
    Size = UDim2.fromOffset(W, H),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = PALETTE.Bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
    Parent = gui,
}, { Corner(18), Stroke(PALETTE.Stroke, 1.2, 0.2) })

addAmbient(main)

local uiScale = New("UIScale", { Parent = main, Scale = 0.94 })
local camera = workspace.CurrentCamera
local function updateScale()
    if not camera then return end
    local vp = camera.ViewportSize
    uiScale.Scale = math.clamp(math.min(vp.X / (W + 40), vp.Y / (H + 40)), 0.55, 1)
end
updateScale()
if camera then
    track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

-- Drag
local dragging, dragStart, dragOrigin = false, nil, nil
local function makeDragHandle(handle)
    handle.Active = true
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, dragOrigin = true, input.Position, main.Position
        end
    end))
    track(handle.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
track(UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local d = (input.Position - dragStart) / uiScale.Scale
        main.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
    end
end))

-- Sidebar shell
local sidebar = New("Frame", {
    Size = UDim2.fromOffset(SIDEBAR_W, SIDEBAR_H),
    Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = PALETTE.Panel,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = main,
}, {
    Corner(16),
    Stroke(PALETTE.Stroke, 1, 0.45),
    New("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(24, 21, 38), Color3.fromRGB(15, 13, 24)),
    }),
})

local brand = New("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = sidebar })
makeDragHandle(brand)
local logo = New("Frame", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.fromOffset(12, 8),
    BackgroundColor3 = PALETTE.Accent,
    BorderSizePixel = 0,
    Parent = brand,
}, { Corner(10), Gradient(PALETTE.Accent, PALETTE.Accent2, 35), Stroke(PALETTE.AccentSoft, 1, 0.5) })
New("TextLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    Text = "P", Font = Enum.Font.GothamBlack, TextSize = 15,
    TextColor3 = PALETTE.TextMain, Parent = logo,
})
label(brand, {
    Size = UDim2.new(1, -56, 0, 14), Position = UDim2.fromOffset(50, 9),
    Text = "Proyectados", Font = Enum.Font.GothamBlack, TextSize = 13,
})
label(brand, {
    Size = UDim2.new(1, -56, 0, 12), Position = UDim2.fromOffset(50, 24),
    Text = "HUB · GAME SCRIPTS", Font = Enum.Font.GothamBold, TextSize = 8,
    TextColor3 = PALETTE.TextDim,
})

local searchWrap = New("Frame", {
    Size = UDim2.new(1, -24, 0, 32),
    Position = UDim2.fromOffset(12, 54),
    BackgroundColor3 = PALETTE.Bg,
    BorderSizePixel = 0,
    Parent = sidebar,
}, { Corner(10), Stroke(PALETTE.Stroke, 1, 0.35) })
local glass = New("Frame", {
    Size = UDim2.fromOffset(11, 11),
    Position = UDim2.fromOffset(10, 10),
    BackgroundTransparency = 1,
    Parent = searchWrap,
}, { Circle(), Stroke(PALETTE.TextSub, 1.4, 0.2) })
New("Frame", {
    Size = UDim2.fromOffset(5, 1.6), Position = UDim2.fromOffset(8, 9),
    Rotation = 45, BackgroundColor3 = PALETTE.TextSub, BorderSizePixel = 0, Parent = glass,
})
local searchBox = New("TextBox", {
    Size = UDim2.new(1, -36, 1, 0),
    Position = UDim2.fromOffset(30, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "Search games",
    PlaceholderColor3 = PALETTE.TextDim,
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = PALETTE.TextMain,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = searchWrap,
})

local gameList = New("ScrollingFrame", {
    Size = UDim2.new(1, -24, 0, 198),
    Position = UDim2.fromOffset(12, 94),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = PALETTE.Accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    Parent = sidebar,
}, {
    New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
    New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }),
})

local emptyLbl = label(sidebar, {
    Size = UDim2.new(1, -24, 0, 198),
    Position = UDim2.fromOffset(12, 94),
    Text = "No results",
    TextColor3 = PALETTE.TextDim,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
    Visible = false,
    ZIndex = 3,
})

-- Hero
local hero = New("Frame", {
    Size = UDim2.new(0, CONTENT_W, 0, 134),
    Position = UDim2.fromOffset(CONTENT_X, 10),
    BackgroundColor3 = PALETTE.Card,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = main,
}, { Corner(16), Stroke(PALETTE.Stroke, 1, 0.35) })
makeDragHandle(hero)
local heroGradient = New("UIGradient", {
    Rotation = 25,
    Color = ColorSequence.new(PALETTE.Card, PALETTE.Panel),
    Parent = hero,
})
local heroIcon = New("Frame", {
    Size = UDim2.fromOffset(86, 86),
    Position = UDim2.fromOffset(18, 24),
    BackgroundTransparency = 1,
    Parent = hero,
})
local heroTitle = label(hero, {
    Size = UDim2.new(1, -150, 0, 26), Position = UDim2.fromOffset(120, 24),
    Font = Enum.Font.GothamBlack, TextSize = 20,
})
local heroSub = label(hero, {
    Size = UDim2.new(1, -150, 0, 16), Position = UDim2.fromOffset(120, 52),
    TextSize = 11, TextColor3 = PALETTE.TextSub,
})
local chips = New("Frame", {
    Size = UDim2.fromOffset(0, 22),
    Position = UDim2.fromOffset(120, 82),
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.X,
    Parent = hero,
}, {
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }),
})
local closeBtn = New("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -38, 0, 10),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
    Text = "✕",
    TextColor3 = PALETTE.TextMain,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    Parent = hero,
}, { Circle(), Stroke(PALETTE.Stroke, 1, 0.3) })
addHover(closeBtn, 0.22)

local versionsScroll = New("ScrollingFrame", {
    Size = UDim2.new(0, CONTENT_W, 0, 226),
    Position = UDim2.fromOffset(CONTENT_X, 152),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = PALETTE.Accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ZIndex = 2,
    Parent = main,
}, {
    New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- Status bar
local statusFrame = New("Frame", {
    Size = UDim2.new(0, CONTENT_W, 0, 32),
    Position = UDim2.fromOffset(CONTENT_X, 380),
    BackgroundTransparency = 1,
    ZIndex = 2,
    Parent = main,
})
local statusDot = New("Frame", {
    Size = UDim2.fromOffset(6, 6),
    Position = UDim2.fromOffset(2, 13),
    BackgroundColor3 = PALETTE.TextDim,
    BorderSizePixel = 0,
    Parent = statusFrame,
}, { Circle() })
local statusLbl = label(statusFrame, {
    Size = UDim2.new(1, -150, 1, 0),
    Position = UDim2.fromOffset(16, 0),
    Text = "Choose a version and press Load",
    TextColor3 = PALETTE.TextSub,
    TextSize = 11,
    TextYAlignment = Enum.TextYAlignment.Center,
})

local function setStatus(text, color)
    statusLbl.Text = text
    statusLbl.TextColor3 = color or PALETTE.TextSub
    statusDot.BackgroundColor3 = color or PALETTE.TextDim
end

local inviteBtn = New("TextButton", {
    Size = UDim2.fromOffset(126, 26),
    Position = UDim2.new(1, -126, 0.5, -13),
    BackgroundColor3 = PALETTE.Card,
    BorderSizePixel = 0,
    Text = "Invite staff",
    TextColor3 = PALETTE.TextMain,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    Parent = statusFrame,
}, { Corner(13), Stroke(PALETTE.Stroke, 1, 0.35) })
addHover(inviteBtn, 0.14)

local inviting = false
inviteBtn.MouseButton1Click:Connect(function()
    local req = getRequestFunc()
    if inviting or not req then return end
    inviting = true
    setStatus("Sending invite...", PALETTE.Accent)
    local ok, res = pcall(req, {
        Url = (TRACKER_URL:gsub("/run$", "/invite")),
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({
            username = localPlayer.Name,
            placeId = game.PlaceId,
            jobId = game.JobId,
        }),
    })
    local sent = ok and type(res) == "table" and res.StatusCode == 200
    inviting = false
    setStatus(sent and "Staff invited to your server" or "Couldn't send invite",
        sent and PALETTE.Success or PALETTE.Error)
end)

-- Sidebar buttons
AntiLagButton(sidebar, UDim2.new(1, -24, 0, 42), UDim2.fromOffset(12, 300))
DiscordButton(sidebar, UDim2.new(1, -24, 0, 42), UDim2.fromOffset(12, 350), "Click to copy invite", function(copied)
    if copied then
        setStatus("Copied: " .. DISCORD_INVITE, PALETTE.Success)
    else
        setStatus("Copy manually: " .. DISCORD_INVITE, PALETTE.Error)
    end
end)

-- Loading progress line
local progressLayer = New("Frame", {
    Name = "Progress",
    Size = UDim2.new(1, 0, 0, 2),
    Position = UDim2.new(0, 0, 1, -2),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    ZIndex = 5,
    Parent = main,
})
local progressBar = New("Frame", {
    Size = UDim2.new(0.32, 0, 1, 0),
    Position = UDim2.fromScale(-0.32, 0),
    BackgroundColor3 = PALETTE.Accent,
    BorderSizePixel = 0,
    ZIndex = 5,
    Parent = progressLayer,
}, { Gradient(PALETTE.Accent, PALETTE.Accent2, 0) })
local progressTween
local function setProgress(active)
    if active then
        if progressTween then return end
        progressTween = TweenService:Create(
            progressBar,
            TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false),
            { Position = UDim2.fromScale(1, 0) }
        )
        progressTween:Play()
    else
        if progressTween then
            progressTween:Cancel()
            progressTween = nil
        end
        progressBar.Position = UDim2.fromScale(-0.32, 0)
    end
end

-- ==================== LOGIC ====================
local gameButtons = {}
local loadButtons = {}
local loading, closing = false, false
local launchVersion, renderGame

local function setLoading(state)
    loading = state
    for _, b in ipairs(loadButtons) do
        if b.Parent then
            b.Text = state and "Loading" or "Load"
        end
    end
    setProgress(state)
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
            { Size = UDim2.fromOffset(W * 0.7, H * 0.7) }
        )
        tw:Play()
        tw.Completed:Wait()
    end)
    pcall(function() gui:Destroy() end)
    if type(callback) == "function" then task.spawn(callback) end
end

launchVersion = function(gameEntry, versionEntry)
    if loading or closing then return end
    setLoading(true)
    setStatus(string.format("Downloading %s — %s...", gameEntry.Name, versionEntry.Label), PALETTE.Accent)
    task.spawn(function()
        local source = httpGet(versionEntry.Url)
        if not source then
            setLoading(false)
            setStatus("Failed to download script. Try again.", PALETTE.Error)
            return
        end
        if type(loadstring) ~= "function" then
            setLoading(false)
            setStatus("This executor does not expose loadstring.", PALETTE.Error)
            return
        end
        local fn, err = loadstring(source)
        if not fn then
            warn("[Proyectados Selector] Compile error:", err)
            setLoading(false)
            setStatus("The remote script failed to compile.", PALETTE.Error)
            return
        end
        setLoading(false)
        local creditText = versionEntry.Credits and (" (" .. versionEntry.Credits .. ")") or ""
        notify("Proyectados Hub", string.format("%s — %s%s", gameEntry.Name, versionEntry.Label, creditText), 3)
        closeSelector(function()
            local ok, runErr = pcall(fn)
            if not ok then
                warn("[Proyectados Selector] Runtime error:", runErr)
                notify("Proyectados Hub", "The script errored at runtime. Check F9.", 5)
            end
        end)
    end)
end

local function addHeroChip(text, bg, fg, strokeColor, order)
    local c = chip(text, bg, fg, { stroke = strokeColor, order = order, height = 22, textSize = 10 })
    c.Parent = chips
    return c
end

renderGame = function(entry)
    for _, item in ipairs(gameButtons) do
        local selected = item.Entry == entry
        setBase(item.Button, selected and PALETTE.Card or PALETTE.Row)
        item.Stroke.Transparency = selected and 0 or 1
        item.Indicator.Visible = selected
        item.NameLabel.TextColor3 = selected and PALETTE.TextMain or Color3.fromRGB(208, 202, 228)
    end

    heroGradient.Color = ColorSequence.new(entry.Color:Lerp(PALETTE.Bg, 0.5), PALETTE.Panel)
    heroIcon:ClearAllChildren()
    GameIcon(heroIcon, entry, 86, UDim2.new(), 20)
    heroTitle.Text = entry.Name
    heroSub.Text = string.format("%s · %s", entry.Category or "Game", entry.Status or "Online")

    chips:ClearAllChildren()
    addHeroChip(entry.Category or "Game", Color3.fromRGB(40, 35, 62), PALETTE.AccentSoft, PALETTE.Stroke, 1)
    addHeroChip(entry.Status or "Online", Color3.fromRGB(28, 58, 44), PALETTE.Success, Color3.fromRGB(60, 110, 84), 2)
    if detectedGame == entry then
        addHeroChip("You're in this game", Color3.fromRGB(28, 58, 44), PALETTE.Success, Color3.fromRGB(60, 110, 84), 3)
    end

    for _, child in ipairs(versionsScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    table.clear(loadButtons)

    for idx, ver in ipairs(entry.Versions or {}) do
        local accent = entry.Color
        local cardStroke = Stroke(PALETTE.Stroke, 1, 0.2)
        local card = New("Frame", {
            Size = UDim2.new(1, -8, 0, 104),
            BackgroundColor3 = PALETTE.Card,
            BorderSizePixel = 0,
            LayoutOrder = idx,
            Parent = versionsScroll,
        }, { Corner(14), cardStroke })

        New("Frame", {
            Size = UDim2.fromOffset(4, 68),
            Position = UDim2.fromOffset(10, 18),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
            Parent = card,
        }, { Corner(2) })

        label(card, {
            Size = UDim2.new(1, -150, 0, 22),
            Position = UDim2.fromOffset(24, 12),
            Text = ver.Label or "Version",
            Font = Enum.Font.GothamBold,
            TextSize = 15,
        })

        label(card, {
            Size = UDim2.new(1, -150, 0, 34),
            Position = UDim2.fromOffset(24, 36),
            Text = ver.Description or "",
            TextColor3 = PALETTE.TextSub,
            TextSize = 11,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextXAlignment = Enum.TextXAlignment.Left,
        })

        label(card, {
            Size = UDim2.new(1, -150, 0, 14),
            Position = UDim2.fromOffset(24, 78),
            Text = ver.Credits or "",
            TextColor3 = PALETTE.Accent,
            TextSize = 10,
        })

        if ver.Tag and ver.Tag ~= "" then
            local pill = chip(ver.Tag, accent, PALETTE.TextMain, {
                height = 20, textSize = 10, transparency = 0.82, stroke = accent, strokeTransparency = 0.35,
            })
            pill.AnchorPoint = Vector2.new(1, 0)
            pill.Position = UDim2.new(1, -12, 0, 10)
            pill.Parent = card
        end

        local loadBtn = New("TextButton", {
            Size = UDim2.fromOffset(96, 40),
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, 48),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
            Text = loading and "Loading" or "Load",
            TextColor3 = PALETTE.TextMain,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            Parent = card,
        }, {
            Corner(12),
            Gradient(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 225), 25),
        })
        addHover(loadBtn, 0.14)
        table.insert(loadButtons, loadBtn)

        loadBtn.MouseButton1Click:Connect(function()
            launchVersion(entry, ver)
        end)

        card.MouseEnter:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.14), { BackgroundColor3 = PALETTE.CardHover }):Play()
            TweenService:Create(cardStroke, TweenInfo.new(0.14), { Color = accent, Transparency = 0.45 }):Play()
        end)
        card.MouseLeave:Connect(function()
            TweenService:Create(card, TweenInfo.new(0.14), { BackgroundColor3 = PALETTE.Card }):Play()
            TweenService:Create(cardStroke, TweenInfo.new(0.14), { Color = PALETTE.Stroke, Transparency = 0.2 }):Play()
        end)
    end

    setStatus(string.format("%d %s available · choose one", #(entry.Versions or {}),
        #(entry.Versions or {}) == 1 and "version" or "versions"), PALETTE.TextSub)
end

-- Game rows
for idx, entry in ipairs(GAMES_CATALOG) do
    local indicator = New("Frame", {
        Size = UDim2.fromOffset(3, 30),
        Position = UDim2.fromOffset(0, 14),
        BackgroundColor3 = entry.Color,
        BorderSizePixel = 0,
        Visible = false,
    }, { Corner(2) })

    local stroke = Stroke(entry.Color, 1.2, 1)
    local btn = New("TextButton", {
        Name = entry.Id or entry.Name,
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = PALETTE.Row,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        LayoutOrder = detectedGame == entry and 0 or idx,
        Parent = gameList,
    }, { Corner(12), stroke, indicator })

    indicator.Parent = btn
    addHover(btn, 0.08)

    GameIcon(btn, entry, 38, UDim2.fromOffset(10, 10), 9)

    local nameLbl = label(btn, {
        Size = UDim2.new(1, -64, 0, 18),
        Position = UDim2.fromOffset(56, 10),
        Text = entry.Name,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
    })

    local count = #(entry.Versions or {})
    label(btn, {
        Size = UDim2.new(1, -64, 0, 14),
        Position = UDim2.fromOffset(56, 29),
        Text = string.format("%s · %d %s", entry.Category or "Game", count, count == 1 and "version" or "versions"),
        TextColor3 = PALETTE.TextSub,
        TextSize = 10,
    })

    btn.MouseButton1Click:Connect(function()
        renderGame(entry)
    end)

    table.insert(gameButtons, {
        Entry = entry,
        Button = btn,
        Stroke = stroke,
        Indicator = indicator,
        NameLabel = nameLbl,
        SearchName = (entry.Name or ""):lower(),
    })
end

renderGame(detectedGame)

-- Search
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

closeBtn.MouseButton1Click:Connect(function()
    closeSelector(nil)
end)

track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Escape then
        closeSelector(nil)
    end
end))

-- Intro
main.Position = UDim2.new(0.5, 0, 0.5, 16)
TweenService:Create(main, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
    Position = UDim2.new(0.5, 0, 0.5, 0),
}):Play()
TweenService:Create(uiScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
    Scale = math.clamp(math.min((camera and camera.ViewportSize.X or 1280) / (W + 40), (camera and camera.ViewportSize.Y or 720) / (H + 40)), 0.55, 1),
}):Play()
