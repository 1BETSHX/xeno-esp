-- esp_visuals.lua — Чистый WH (Скелет + Тонкий Бокс) для Xeno
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local CoreGui = game:GetService("CoreGui")

local Config = {
    Enabled = true,
    Skeleton = true,
    Boxes = true,
    Names = true,
    Distance = true,
    MaxDistance = 2000,
    Color = Color3.fromRGB(0, 255, 140),     -- Зеленый
    EnemyColor = Color3.fromRGB(255, 60, 60), -- Красный
    TeamCheck = false,
}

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
    ESP.objects[player] = nil
end

-- Базовые кости для скелета (R6 и R15)
local BonesR6 = {
    {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
    {"Torso", "Left Leg"}, {"Torso", "Right Leg"}
}
local BonesR15 = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"}
}

local function createESP(player)
    if player == LocalPlayer then return end
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if Config.TeamCheck and player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then return end

    local color = Config.Color
    if player.Team and LocalPlayer.Team and player.Team ~= LocalPlayer.Team then
        color = Config.EnemyColor
    end

    local obj = { drawings = {}, player = player }

    if Config.Boxes then
        obj.box = newDrawing("Square", { Thickness = 1, Filled = false, Color = color, Transparency = 0.8, Visible = false, ZIndex = 2 })
    end

    if Config.Names then
        obj.name = newDrawing("Text", { Size = 13, Center = true, Outline = true, Color = color, Transparency = 1, Visible = false, ZIndex = 3 })
    end
    
    if Config.Distance then
        obj.dist = newDrawing("Text", { Size = 11, Center = true, Outline = true, Color = Color3.fromRGB(200, 200, 200), Transparency = 1, Visible = false, ZIndex = 3 })
    end

    if Config.Skeleton then
        local isR15 = char:FindFirstChild("UpperTorso") ~= nil
        local bones = isR15 and BonesR15 or BonesR6
        obj.skeletonLines = {}
        for i, _ in ipairs(bones) do
            obj.skeletonLines[i] = newDrawing("Line", { Thickness = 1.5, Color = color, Transparency = 1, Visible = false, ZIndex = 1 })
        end
    end

    ESP.objects[player] = obj
end

RunService.RenderStepped:Connect(function()
    if not Config.Enabled then
        for p in pairs(ESP.objects) do clearPlayer(p) end
        return
    end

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
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        if not (hum and hrp and head) or hum.Health <= 0 then
            clearPlayer(player)
            continue
        end

        local dist = (Camera.CFrame.Position - hrp.Position).Magnitude
        if dist > Config.MaxDistance then
            if obj.box then obj.box.Visible = false end
            if obj.name then obj.name.Visible = false end
            if obj.dist then obj.dist.Visible = false end
            if obj.skeletonLines then for _, l in ipairs(obj.skeletonLines) do l.Visible = false end end
            continue
        end

        local headScreen, onScreen = Camera:WorldToViewportPoint(head.Position)
        local rootScreen = Camera:WorldToViewportPoint(hrp.Position)

        if not onScreen then
            if obj.box then obj.box.Visible = false end
            if obj.name then obj.name.Visible = false end
            if obj.dist then obj.dist.Visible = false end
            if obj.skeletonLines then for _, l in ipairs(obj.skeletonLines) do l.Visible = false end end
            continue
        end

        -- 1. Бокс
        if obj.box then
            local h = math.abs(headScreen.Y - rootScreen.Y) * 1.7
            local w = h * 0.5
            obj.box.Size = Vector2.new(w, h)
            obj.box.Position = Vector2.new(headScreen.X - w/2, headScreen.Y - h*0.1)
            obj.box.Visible = true
        end

        -- 2. Имя и Дистанция
        if obj.name and obj.dist then
            local h = math.abs(headScreen.Y - rootScreen.Y) * 1.7
            obj.name.Text = player.DisplayName or player.Name
            obj.name.Position = Vector2.new(headScreen.X, headScreen.Y - h*0.1 - 16)
            obj.name.Visible = true
            
            obj.dist.Text = string.format("[%dm]", math.floor(dist))
            obj.dist.Position = Vector2.new(headScreen.X, headScreen.Y + h*0.9 + 2)
            obj.dist.Visible = true
        end

        -- 3. Скелет
        if Config.Skeleton and obj.skeletonLines then
            local isR15 = char:FindFirstChild("UpperTorso") ~= nil
            local bones = isR15 and BonesR15 or BonesR6
            for i, bonePair in ipairs(bones) do
                local p1 = char:FindFirstChild(bonePair[1])
                local p2 = char:FindFirstChild(bonePair[2])
                local line = obj.skeletonLines[i]
                if p1 and p2 and line then
                    local s1, on1 = Camera:WorldToViewportPoint(p1.Position)
                    local s2, on2 = Camera:WorldToViewportPoint(p2.Position)
                    if on1 and on2 then
                        line.From = Vector2.new(s1.X, s1.Y)
                        line.To = Vector2.new(s2.X, s2.Y)
                        line.Visible = true
                    else
                        line.Visible = false
                    end
                end
            end
        end
    end
end)
Players.PlayerRemoving:Connect(clearPlayer)
print("[XenoWH] loaded. clean wallhack active.")
