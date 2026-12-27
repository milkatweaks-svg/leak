--[[
  GOOF [HORREUR] — Script custom : Radar Gofan + Controle du Lobby (Rayfield gen2)
  Genere apres analyse du jeu (PlaceId 115294138309655).
]]

local okRay, Rayfield = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
end)
if not okRay or not Rayfield then
    warn("[GOOF] Impossible de charger Rayfield:", tostring(Rayfield))
    return
end

-- Cleanup d'une charge precedente
if getgenv()._GOOF_CLEANUP then
    pcall(getgenv()._GOOF_CLEANUP)
end
if getgenv()._GOOF_WINDOW then
    local old = getgenv()._GOOF_WINDOW
    pcall(function() if old.screenGui then old.screenGui:Destroy() end end)
    pcall(function() old:Unload() end)
    getgenv()._GOOF_WINDOW = nil
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local pg = lp:FindFirstChildOfClass("PlayerGui")

local cfg = {
    radar = true,
    radarRange = 140,
    esp = true,
    espRange = 120,
    espColor = Color3.fromRGB(255, 60, 60),
    playerBlips = true,
    ws = 18.4,
    jp = 53.6,
    noclip = false,
    antiAFK = false,
    autoInteract = false,
}

local Window = Rayfield:CreateWindow({
    Name = "GOOF [HORREUR] — Custom",
    Icon = 0,
    LoadingTitle = "GOOF Custom",
    LoadingSubtitle = "Radar + Lobby",
    ConfigurationSaving = { Enabled = false },
    Discord = { Enabled = false },
    KeySystem = false,
})
getgenv()._GOOF_WINDOW = Window

-- ===================== RADAR 2D =====================

local radarGui = Instance.new("ScreenGui")
radarGui.Name = "GOOF_CUSTOM_RADAR"
radarGui.ResetOnSpawn = false
radarGui.IgnoreGuiInset = true
radarGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
radarGui.Parent = pg

local radarFrame = Instance.new("Frame")
radarFrame.Name = "Radar"
radarFrame.Size = UDim2.new(0, 168, 0, 168)
radarFrame.Position = UDim2.new(1, -190, 1, -190)
radarFrame.AnchorPoint = Vector2.new(0, 0)
radarFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
radarFrame.BackgroundTransparency = 0.25
radarFrame.BorderSizePixel = 0
radarFrame.Parent = radarGui
Instance.new("UICorner", radarFrame).CornerRadius = UDim.new(0.5, 0)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(120, 120, 160)
stroke.Thickness = 2
stroke.Transparency = 0.3
stroke.Parent = radarFrame

local ring = Instance.new("Frame")
ring.Size = UDim2.new(0.5, 0, 0.5, 0)
ring.Position = UDim2.new(0.25, 0, 0.25, 0)
ring.BackgroundTransparency = 1
ring.BorderSizePixel = 0
ring.Parent = radarFrame
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.5, 0)
corner.Parent = ring
local ringStroke = Instance.new("UIStroke")
ringStroke.Color = Color3.fromRGB(70, 70, 100)
ringStroke.Thickness = 1
ringStroke.Parent = ring

local crossH = Instance.new("Frame")
crossH.Size = UDim2.new(0.9, 0, 0, 1)
crossH.Position = UDim2.new(0.05, 0, 0.5, 0)
crossH.BackgroundColor3 = Color3.fromRGB(70, 70, 100)
crossH.BorderSizePixel = 0
crossH.Parent = radarFrame

local crossV = Instance.new("Frame")
crossV.Size = UDim2.new(0, 1, 0.9, 0)
crossV.Position = UDim2.new(0.5, 0, 0.05, 0)
crossV.BackgroundColor3 = Color3.fromRGB(70, 70, 100)
crossV.BorderSizePixel = 0
crossV.Parent = radarFrame

local sweep = Instance.new("Frame")
sweep.Size = UDim2.new(0.5, 0, 2, 0)
sweep.Position = UDim2.new(0.5, 0, 0.5, 0)
sweep.AnchorPoint = Vector2.new(0, 0.5)
sweep.BackgroundColor3 = Color3.fromRGB(90, 220, 180)
sweep.BackgroundTransparency = 0.8
sweep.BorderSizePixel = 0
sweep.Parent = radarFrame
Instance.new("UICorner", sweep).CornerRadius = UDim.new(0, 1)

local centerDot = Instance.new("Frame")
centerDot.Size = UDim2.new(0, 6, 0, 6)
centerDot.Position = UDim2.new(0.5, 0, 0.5, 0)
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
centerDot.BorderSizePixel = 0
centerDot.Parent = radarFrame
Instance.new("UICorner", centerDot).CornerRadius = UDim.new(0.5, 0)

local radarTitle = Instance.new("TextLabel")
radarTitle.Size = UDim2.new(1, 0, 0, 16)
radarTitle.Position = UDim2.new(0, 0, 1, 4)
radarTitle.BackgroundTransparency = 1
radarTitle.Text = "GOOF RADAR"
radarTitle.TextColor3 = Color3.fromRGB(200, 200, 230)
radarTitle.TextSize = 11
radarTitle.Font = Enum.Font.SourceSansBold
radarTitle.Parent = radarFrame

local blipsFolder = Instance.new("Folder")
blipsFolder.Name = "Blips"
blipsFolder.Parent = radarFrame

-- ===================== ETAT =====================

local tracked = {}       -- [model] = {hum, kind, label, hl, bb, blip}
local lastScan = 0
local lastStats = 0
local lastInteract = 0
local lastAFK = os.clock()

local function clearTrack(entry)
    if entry.hl then pcall(function() entry.hl:Destroy() end) end
    if entry.bb then pcall(function() entry.bb:Destroy() end) end
    if entry.blip then pcall(function() entry.blip:Destroy() end) end
end

local function cleanupAll()
    for _, e in pairs(tracked) do clearTrack(e) end
    table.clear(tracked)
    pcall(function() radarGui:Destroy() end)
end
getgenv()._GOOF_CLEANUP = cleanupAll

local function addESP(entry)
    local model = entry.model
    local anchor = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
    if not anchor then return end

    local hl = Instance.new("Highlight")
    hl.Name = "GOOF_ESP_HL"
    hl.Adornee = model
    hl.FillColor = entry.kind == "entity" and cfg.espColor or Color3.fromRGB(80, 200, 255)
    hl.OutlineColor = Color3.new(1, 1, 1)
    hl.FillTransparency = 0.55
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = model

    local bb = Instance.new("BillboardGui")
    bb.Name = "GOOF_ESP_BB"
    bb.Adornee = anchor
    bb.Size = UDim2.new(0, 170, 0, 40)
    bb.StudsOffset = Vector3.new(0, 2.4, 0)
    bb.AlwaysOnTop = true
    bb.Parent = anchor

    local nameL = Instance.new("TextLabel")
    nameL.Size = UDim2.new(1, 0, 0.5, 0)
    nameL.BackgroundTransparency = 1
    nameL.Text = entry.label
    nameL.TextColor3 = entry.kind == "entity" and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(180, 240, 255)
    nameL.TextStrokeTransparency = 0.2
    nameL.TextScaled = true
    nameL.Font = Enum.Font.SourceSansBold
    nameL.Parent = bb

    local distL = Instance.new("TextLabel")
    distL.Position = UDim2.new(0, 0, 0.5, 0)
    distL.Size = UDim2.new(1, 0, 0.5, 0)
    distL.BackgroundTransparency = 1
    distL.Text = ""
    distL.TextColor3 = Color3.new(1, 1, 1)
    distL.TextStrokeTransparency = 0.2
    distL.TextScaled = true
    distL.Font = Enum.Font.SourceSans
    distL.Parent = bb

    entry.hl = hl
    entry.bb = bb
    entry.distL = distL
end

local function removeESP(entry)
    if entry.hl then pcall(function() entry.hl:Destroy() end); entry.hl = nil end
    if entry.bb then pcall(function() entry.bb:Destroy() end); entry.bb = nil end
    entry.distL = nil
end

local function scanEntities()
    local char = lp.Character
    if not char then return end
    local myHrp = char:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end

    -- Retire les entrees disparues
    for model, e in pairs(tracked) do
        if not model.Parent or not e.hum or e.hum.Health <= 0 then
            clearTrack(e)
            tracked[model] = nil
        end
    end

    local playerModels = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then playerModels[p.Character] = p end
    end

    for _, obj in ipairs(game.Workspace:GetDescendants()) do
        if obj:IsA("Humanoid") and obj.Health > 0 and obj.Parent then
            local model = obj.Parent
            if model ~= char and (model:IsA("Model") or model:IsA("Accessory")) then
                local player = playerModels[model]
                local kind = player and "player" or "entity"
                if tracked[model] then
                    tracked[model].hum = obj
                    tracked[model].label = player and (player.DisplayName .. " (@" .. player.Name .. ")") or model.Name
                else
                    local e = {
                        model = model,
                        hum = obj,
                        kind = kind,
                        label = player and (player.DisplayName .. " (@" .. player.Name .. ")") or model.Name,
                    }
                    local blip = Instance.new("Frame")
                    blip.Size = UDim2.new(0, 8, 0, 8)
                    blip.AnchorPoint = Vector2.new(0.5, 0.5)
                    blip.BorderSizePixel = 0
                    blip.BackgroundColor3 = kind == "entity" and cfg.espColor or Color3.fromRGB(80, 200, 255)
                    blip.Parent = blipsFolder
                    Instance.new("UICorner", blip).CornerRadius = UDim.new(0.5, 0)
                    e.blip = blip
                    tracked[model] = e
                end
            end
        end
    end
end

-- ===================== ONGLETS =====================

local TabRadar = Window:CreateTab({ Name = "Radar" })
local radarInfo = TabRadar:CreateText({ Name = "Radar Gofan / Entites", Text = "Detection active." })

TabRadar:CreateToggle({
    Name = "Radar 2D a l'ecran",
    CurrentValue = cfg.radar,
    Callback = function(v) cfg.radar = v; radarFrame.Visible = v end,
})

TabRadar:CreateSlider({
    Name = "Portee du radar",
    Range = { 40, 400 },
    Increment = 10,
    CurrentValue = cfg.radarRange,
    Suffix = " studs",
    Callback = function(v) cfg.radarRange = v end,
})

TabRadar:CreateToggle({
    Name = "ESP 3D (highlight + nom)",
    CurrentValue = cfg.esp,
    Callback = function(v)
        cfg.esp = v
        if not v then
            for _, e in pairs(tracked) do removeESP(e) end
        end
    end,
})

TabRadar:CreateSlider({
    Name = "Portee ESP 3D",
    Range = { 30, 300 },
    Increment = 10,
    CurrentValue = cfg.espRange,
    Suffix = " studs",
    Callback = function(v) cfg.espRange = v end,
})

TabRadar:CreateToggle({
    Name = "Afficher les joueurs",
    CurrentValue = cfg.playerBlips,
    Callback = function(v)
        cfg.playerBlips = v
        for _, e in pairs(tracked) do
            if e.kind == "player" then
                e.blip.Visible = v
                if not v then removeESP(e) end
            end
        end
    end,
})

TabRadar:CreateColorPicker({
    Name = "Couleur entites / Gofan",
    Color = cfg.espColor,
    Callback = function(v)
        cfg.espColor = v
        for _, e in pairs(tracked) do
            if e.kind == "entity" then
                if e.blip then e.blip.BackgroundColor3 = v end
                if e.hl then e.hl.FillColor = v end
            end
        end
    end,
})

local TabLobby = Window:CreateTab({ Name = "Lobby" })
local lobbyInfo = TabLobby:CreateText({ Name = "Ascenseurs", Text = "Lecture en direct..." })

local function clickBtn(btn)
    if not btn then
        Window:Notify({ Title = "Lobby", Content = "Bouton introuvable (tu n'es pas au lobby ?)", Duration = 3 })
        return false
    end
    local ok = pcall(function() firesignal(btn.MouseButton1Click) end)
    if not ok then ok = pcall(function() btn.MouseButton1Click:fire() end) end
    return ok
end

local function findTextButton(guiName, text)
    local g = pg:FindFirstChild(guiName)
    if not g then return nil end
    for _, v in ipairs(g:GetDescendants()) do
        if v:IsA("TextButton") and v.Text == text and v.Visible then return v end
    end
    return nil
end

TabLobby:CreateButton({
    Name = "Lancer l'ascenseur (LEAVE)",
    Callback = function()
        local hud = pg:FindFirstChild("LobbyHud")
        local panel = hud and hud:FindFirstChild("ElevatorPanel")
        local ok = clickBtn(panel and panel:FindFirstChild("Leave"))
        Window:Notify({ Title = "Ascenseur", Content = ok and "Signal LEAVE envoye." or "Bouton LEAVE introuvable.", Duration = 3 })
    end,
})

TabLobby:CreateButton({
    Name = "Ouvrir le shop de tokens",
    Callback = function()
        local ok = clickBtn(findTextButton("LobbyHud", "SHOP"))
        Window:Notify({ Title = "Shop", Content = ok and "Shop ouvert." or "Bouton SHOP introuvable.", Duration = 3 })
    end,
})

TabLobby:CreateButton({
    Name = "Demarrer une partie custom",
    Callback = function()
        local g = pg:FindFirstChild("CustomElevator")
        local btn = g and g:FindFirstChild("Panel") and g.Panel:FindFirstChild("TextButton")
        local ok = clickBtn(btn)
        Window:Notify({ Title = "Custom", Content = ok and "Signal START envoye." or "Panneau custom introuvable.", Duration = 3 })
    end,
})

TabLobby:CreateToggle({
    Name = "Auto-Interact (bouton E mobile)",
    CurrentValue = cfg.autoInteract,
    Callback = function(v) cfg.autoInteract = v end,
})

TabLobby:CreateText({
    Name = "Remotes detectes",
    Text = "LobbyRemotes: SnowballThrow, SnowballFx, Notice, LeaveElevator, CustomSettings, CustomStart, Depart\nTokenShopRemotes: Buy, BuyUpgrade, BuyPackTest\nAutres: LaserGunFire, PianoRemote, SettingsRemotes",
})

local TabPlayer = Window:CreateTab({ Name = "Player" })

local function applyHumanoid()
    local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = cfg.ws
        hum.UseJumpPower = true
        hum.JumpPower = cfg.jp
    end
end

TabPlayer:CreateSlider({
    Name = "WalkSpeed",
    Range = { 10, 100 },
    Increment = 1,
    CurrentValue = cfg.ws,
    Callback = function(v) cfg.ws = v; applyHumanoid() end,
})

TabPlayer:CreateSlider({
    Name = "JumpPower",
    Range = { 50, 250 },
    Increment = 5,
    CurrentValue = cfg.jp,
    Callback = function(v) cfg.jp = v; applyHumanoid() end,
})

TabPlayer:CreateToggle({
    Name = "NoClip",
    CurrentValue = cfg.noclip,
    Callback = function(v)
        cfg.noclip = v
        if not v and lp.Character then
            for _, p in ipairs(lp.Character:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
    end,
})

TabPlayer:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = cfg.antiAFK,
    Callback = function(v) cfg.antiAFK = v end,
})

local TabStats = Window:CreateTab({ Name = "Stats" })
local statsBox = TabStats:CreateText({ Name = "Live", Text = "..." })

-- Respawn : re-applique les stats
lp.CharacterAdded:Connect(function()
    task.wait(0.2)
    applyHumanoid()
end)

-- ===================== BOUCLE PRINCIPALE =====================

local sweepAngle = 0
RunService.Heartbeat:Connect(function(dt)
    local char = lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end

    if hum.WalkSpeed ~= cfg.ws then hum.WalkSpeed = cfg.ws end
    if hum.UseJumpPower ~= true then hum.UseJumpPower = true end
    if hum.JumpPower ~= cfg.jp then hum.JumpPower = cfg.jp end

    if cfg.noclip then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end

    if cfg.autoInteract and os.clock() - lastInteract > 0.6 then
        lastInteract = os.clock()
        local ib = pg.InteractButton and pg.InteractButton:FindFirstChild("ImageButton")
        if ib then pcall(function() firesignal(ib.MouseButton1Click) end) end
    end

    if cfg.antiAFK and os.clock() - lastAFK > 25 then
        lastAFK = os.clock()
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end

    -- Rotation du balayage radar
    if cfg.radar then
        sweepAngle = (sweepAngle + dt * 90) % 360
        sweep.Rotation = sweepAngle
    end

    local now = os.clock()
    if now - lastScan >= 0.45 then
        lastScan = now
        scanEntities()
    end

    -- Mise a jour radar + ESP + stats (2x/sec)
    if now - lastStats >= 0.5 then
        lastStats = now
        local cam = game.Workspace.CurrentCamera
        local look = cam and -cam.CFrame.LookVector or Vector3.new(0, 0, -1)
        local forward = Vector3.new(look.X, 0, look.Z)
        if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
        forward = forward.Unit
        local right = Vector3.new(-forward.Z, 0, forward.X)

        local entities, playersCount = 0, 0
        local recent = {}
        for model, e in pairs(tracked) do
            local target = e.hum and e.hum.Parent and e.hum.Parent:FindFirstChild("HumanoidRootPart")
                or model:FindFirstChild("HumanoidRootPart")
            if not target then continue end
            local delta = target.Position - hrp.Position
            local dist = delta.Magnitude
            local show = (e.kind == "entity") or cfg.playerBlips

            if show then
                local rx = delta:Dot(right)
                local fy = delta:Dot(forward)
                local scale = math.min(dist, cfg.radarRange) / cfg.radarRange * 0.46
                local len = math.sqrt(rx * rx + fy * fy)
                if len > 0.001 then
                    local ux, uy = rx / len, fy / len
                    local px = 0.5 + ux * scale
                    local py = 0.5 - uy * scale
                    e.blip.Position = UDim2.new(px, 0, py, 0)
                    e.blip.Visible = cfg.radar and dist <= cfg.radarRange
                else
                    e.blip.Position = UDim2.new(0.5, 0, 0.5, 0)
                    e.blip.Visible = cfg.radar
                end

                if cfg.esp and e.kind == "entity" and dist <= cfg.espRange then
                    if not e.hl then addESP(e) end
                    if e.distL then e.distL.Text = string.format("[%.0f studs]", dist) end
                elseif e.hl then
                    removeESP(e)
                end

                if e.kind == "entity" then entities += 1 else playersCount += 1 end
                if dist <= cfg.radarRange and #recent < 8 then
                    table.insert(recent, string.format("  %s [%s] %.0fm", e.label, e.kind == "entity" and "ENTITE" or "JOUEUR", dist))
                end
            else
                e.blip.Visible = false
                if e.hl then removeESP(e) end
            end
        end

        if cfg.radar then
            radarInfo:SetTitle("Radar — " .. entities .. " entites, " .. playersCount .. " joueurs")
            radarInfo:Set("Portee: " .. cfg.radarRange .. " studs\nSaumon = entites / Gofan\nBleu = joueurs\n\n" .. table.concat(recent, "\n"))
        end

        -- Infos lobby
        local elevs = {}
        local E = game.Workspace.Lobby and game.Workspace.Lobby.Elevators
        if E then
            for _, m in ipairs(E:GetChildren()) do
                local count, status, num = "", "", m.Name
                for _, v in ipairs(m:GetDescendants()) do
                    if v:IsA("TextLabel") then
                        if v.Name == "Count" then count = v.Text end
                        if v.Name == "Status" then status = v.Text end
                        if v.Name == "Number" then num = v.Text end
                    end
                end
                table.insert(elevs, "  " .. num .. ": " .. count .. " | " .. status)
            end
        end
        lobbyInfo:SetTitle("Ascenseurs (" .. #elevs .. ")")
        lobbyInfo:Set(table.concat(elevs, "\n"))

        -- Stats joueur
        local ls = lp:FindFirstChild("leaderstats")
        local escapes = ls and ls:FindFirstChild("Escapes") and ls.Escapes.Value or 0
        local tokens = lp:GetAttribute("Tokens") or 0
        local endings = tostring(lp:GetAttribute("Endings") or "")
        statsBox:SetTitle("GOOF [HORREUR] — Live")
        statsBox:Set(string.format("Tokens: %s | Escapes: %s | Endings: %s\nPosition: %s\nHumain: HP %d | WS %.1f | JP %.1f\nEntites suivies: %d",
            tostring(tokens), tostring(escapes), endings == "" and "0/3" or endings,
            tostring(hrp.Position), hum.Health, hum.WalkSpeed, hum.JumpPower, entities))
    end
end)

print("[GOOF Custom] Radar + Lobby + Player charges. Scan des entites en cours...")
Window:Notify({ Title = "GOOF Custom", Content = "Radar Gofan + Lobby pret.", Duration = 4 })
