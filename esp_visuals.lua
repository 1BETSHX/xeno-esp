-- esp_visuals.lua — ESP + визуалы для Xeno
-- Красиво: Highlight, Box (Drawing), Name, Health, Tracer, Distance

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local CoreGui = game:GetService("CoreGui")

-- ====== НАСТРОЙКИ ======
local Config = {
    Enabled = true,
    Boxes = true,
    Names = true,
    Health = true,
    Tracers = true,
    Distance = true,
    Glow = true,           -- Highlight-свечение
    TeamCheck = false,     -- не рисовать своих
    MaxDistance = 1500,
    BoxColor = Color3.fromRGB(0, 255, 140),
    EnemyColor = Color3.fromRGB(255, 60, 60),
    TracerOrigin = "Bottom", -- "Bottom" / "Middle" / "Top"
}

-- ====== СЛУЖЕБНОЕ ======
local ESP = { objects = {}, drawings = {} }

local function newDrawing(kind, props)
    local d = Drawing.new(kind)
    for k, v in pairs(props or {}) do d[k] = v end
    table.insert(ESP.drawings, d)
    return d
end

local function clearPlayer(player)
    local obj = ESP.objects[player]
    if not obj then return end
    for _, d in pairs(obj.drawings or {}) do
        if d and d.Remove then d:Remove() end
    end
    if obj.highlight then obj.highlight:Destroy() end
    ESP.objects[player] = nil
end

-- ====== СОЗДАНИЕ ======
local function createESP(player)
    if player == LocalPlayer then return end
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not (hrp and head and hum) then return end

    if Config.TeamCheck and player.Team and LocalPlayer.Team
        and player.Team == LocalPlayer.Team then return end

    local color = Config.BoxColor
    if player.Team and LocalPlayer.Team and player.Team ~= LocalPlayer.Team then
        color = Config.EnemyColor
    end

    local obj = { drawings = {}, player = player, char = char, hrp = hrp, head = head, hum = hum }

    -- Highlight (свечение)
    if Config.Glow then
        local hl = Instance.new("Highlight")
        hl.Name = "XenoESP"
        hl.Adornee = char
        hl.FillColor = color
        hl.OutlineColor = Color3.new(1, 1, 1)
        hl.FillTransparency = 0.5
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = CoreGui
        obj.highlight = hl
    end

    -- Box
    if Config.Boxes then
        obj.box = newDrawing("Square", {
            Thickness = 2, Filled = false, Color = color,
            Transparency = 1, Visible = false, ZIndex = 2
        })
    end

    -- Name
    if Config.Names then
        obj.name = newDrawing("Text", {
            Size = 14, Center = true, Outline = true, Color = color,
            Transparency = 1, Visible = false, ZIndex = 3
        })
    end

    -- Health
    if Config.Health then
        obj.healthBg = newDrawing("Square", {
            Thickness = 1, Filled = true, Color = Color3.fromRGB(20, 20, 25),
            Transparency = 0.7, Visible = false, ZIndex = 1
        })
        obj.healthFill = newDrawing("Square", {
            Thickness = 0, Filled = true, Color = Color3.fromRGB(0, 255, 100),
            Transparency = 1, Visible = false, ZIndex = 2
        })
    end

    -- Tracer
    if Config.Tracers then
        obj.tracer = newDrawing("Line", {
            Thickness = 2, Color = color, Transparency = 1, Visible = false, ZIndex = 1
        })
    end

    -- Distance
    if Config.Distance then
        obj.dist = newDrawing("Text", {
            Size = 12, Center = true, Outline = true,
            Color = Color3.fromRGB(200, 200, 200),
            Transparency = 1, Visible = false, ZIndex = 3
        })
    end

    ESP.objects[player] = obj
end

-- ====== ОБНОВЛЕНИЕ (RenderStepped) ======
RunService.RenderStepped:Connect(function()
    if not Config.Enabled then
        for p in pairs(ESP.objects) do clearPlayer(p) end
        return
    end

    -- синхронизация списка игроков
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and not ESP.objects[p] then
            p.CharacterAdded:Connect(function() task.wait(0.5); createESP(p) end)
            createESP(p)
        end
    end
    for p in pairs(ESP.objects) do
        if not p.Parent or not p.Character then clearPlayer(p) end
    end

    for player, obj in pairs(ESP.objects) do
        local char = player.Character
        if not char then clearPlayer(player); continue end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local head = char:FindFirstChild("Head")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not (hrp and head and hum) then clearPlayer(player); continue end
        if hum.Health <= 0 then clearPlayer(player); continue end

        local rootPos, headPos = hrp.Position, head.Position
        local dist = (Camera.CFrame.Position - rootPos).Magnitude
        if dist > Config.MaxDistance then
            -- прячем всё
            for _, d in pairs(obj.drawings or {}) do d.Visible = false end
            if obj.box then obj.box.Visible = false end
            if obj.name then obj.name.Visible = false end
            if obj.healthBg then obj.healthBg.Visible = false end
            if obj.healthFill then obj.healthFill.Visible = false end
            if obj.tracer then obj.tracer.Visible = false end
            if obj.dist then obj.dist.Visible = false end
            continue
        end

        local headScreen, onScreen = Camera:WorldToViewportPoint(headPos)
        local rootScreen = Camera:WorldToViewportPoint(rootPos)
        if not onScreen then
            if obj.box then obj.box.Visible = false end
            if obj.name then obj.name.Visible = false end
            if obj.healthBg then obj.healthBg.Visible = false end
            if obj.healthFill then obj.healthFill.Visible = false end
            if obj.tracer then obj.tracer.Visible = false end
            if obj.dist then obj.dist.Visible = false end
            continue
        end

        -- размеры бокса
        local h = math.abs(headScreen.Y - rootScreen.Y) * 1.8
        local w = h * 0.55
        local boxPos = Vector2.new(headScreen.X - w / 2, headScreen.Y - h * 0.15)

        -- Box
        if obj.box then
            obj.box.Size = Vector2.new(w, h)
            obj.box.Position = boxPos
            obj.box.Visible = true
        end

        -- Name
        if obj.name then
            obj.name.Text = player.DisplayName or player.Name
            obj.name.Position = Vector2.new(headScreen.X, boxPos.Y - 18)
            obj.name.Visible = true
        end

        -- Health
        if obj.healthBg and obj.healthFill then
            local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local barH = h
            local barW = 3
            obj.healthBg.Size = Vector2.new(barW, barH)
            obj.healthBg.Position = Vector2.new(boxPos.X - barW - 4, boxPos.Y)
            obj.healthBg.Visible = true
            obj.healthFill.Size = Vector2.new(barW, barH * hp)
            obj.healthFill.Position = Vector2.new(boxPos.X - barW - 4, boxPos.Y + barH * (1 - hp))
            obj.healthFill.Color = Color3.fromRGB(
                255 * (1 - hp), 255 * hp, 80
            )
            obj.healthFill.Visible = true
        end

        -- Tracer
        if obj.tracer then
            local vp = Camera.ViewportSize
            local originY
            if Config.TracerOrigin == "Bottom" then originY = vp.Y
            elseif Config.TracerOrigin == "Middle" then originY = vp.Y / 2
            else originY = 0 end
            obj.tracer.From = Vector2.new(vp.X / 2, originY)
            obj.tracer.To = Vector2.new(headScreen.X, headScreen.Y + h * 0.2)
            obj.tracer.Visible = true
        end

        -- Distance
        if obj.dist then
            obj.dist.Text = string.format("[%d m]", math.floor(dist))
            obj.dist.Position = Vector2.new(headScreen.X, boxPos.Y + h + 4)
            obj.dist.Visible = true
        end
    end
end)

Players.PlayerRemoving:Connect(clearPlayer)

print("[XenoESP] loaded. visuals on.")