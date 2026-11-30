-- ApipHub v4: Combat, Misc, GodMode, daftar pemain, tema Gold/Silver/Black & White
local Players, UIS, TS, RS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("RunService")
local TeleportService, HttpService, VU, Stats, SoundService = game:GetService("TeleportService"), game:GetService("HttpService"), game:GetService("VirtualUser"), game:GetService("Stats"), game:GetService("SoundService")
local lp = Players.LocalPlayer

-- Tutup instance lama kalau script dijalankan ulang
local env = (getgenv and getgenv()) or _G
if env.ApipHubClose then pcall(env.ApipHubClose) end

-- ===== Tema =====
local THEMES = {
    ["Gold"] = {ACC = Color3.fromRGB(212,175,55), BG = Color3.fromRGB(14,14,14), PNL = Color3.fromRGB(28,28,28), MUT = Color3.fromRGB(70,70,70), TXT = Color3.fromRGB(235,235,235)},
    ["Silver"] = {ACC = Color3.fromRGB(192,196,204), BG = Color3.fromRGB(15,16,19), PNL = Color3.fromRGB(30,32,37), MUT = Color3.fromRGB(78,82,92), TXT = Color3.fromRGB(238,240,244)},
    ["Black & White"] = {ACC = Color3.fromRGB(245,245,245), BG = Color3.fromRGB(8,8,8), PNL = Color3.fromRGB(24,24,24), MUT = Color3.fromRGB(85,85,85), TXT = Color3.fromRGB(215,215,215)},
}
local themeName = "Gold"
local T = THEMES["Gold"]
local themed, refreshers = {}, {}

local function reg(inst, prop, key)
    table.insert(themed, {inst, prop, key})
    inst[prop] = T[key]
    return inst
end
local function paint(inst, map)
    for prop, key in pairs(map) do reg(inst, prop, key) end
    return inst
end
local function applyTheme(name)
    if not THEMES[name] then return end
    themeName = name
    T = THEMES[name]
    for _, e in ipairs(themed) do e[1][e[2]] = T[e[3]] end
    for _, f in ipairs(refreshers) do f() end
end

-- ===== State =====
local DEF_SPEED = 16
local origFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local S = {Jump = false, Speed = false, Value = 50, Noclip = false, Fly = false, FlySpeed = 60, Invis = false, God = false,
    Esp = false, Afk = false, Fov = math.clamp(math.floor(origFov + 0.5), 30, 120), FovOn = false,
    Jp = false, JpVal = 100, Hud = false, Spec = false,
    Aim = false, AimFov = 150, AimSmooth = 6, AimPart = "Head", TeamCheck = false, WallCheck = true,
    Hb = false, HbSize = 8, Xray = false, XrayVal = 60}

-- ===== Helper =====
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r, key, th)
    new("UICorner", {CornerRadius = UDim.new(0, r)}, o)
    if key then reg(new("UIStroke", {Thickness = th or 1}, o), "Color", key) end
end
local function text(parent, t, size, pos, sz, key, font, align)
    local l = new("TextLabel", {BackgroundTransparency = 1, Text = t, TextSize = size, Position = pos, Size = sz,
        Font = font or Enum.Font.GothamMedium, TextXAlignment = align or Enum.TextXAlignment.Left}, parent)
    return reg(l, "TextColor3", key or "TXT")
end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isEnemy(p)
    if p == lp then return false end
    if S.TeamCheck and p.Team and p.Team == lp.Team then return false end
    return true
end

local conns = {}
local function bind(sig, fn) table.insert(conns, sig:Connect(fn)) end

-- ===== Fitur: Speed =====
local function applySpeed()
    local h = hum()
    if h then h.WalkSpeed = S.Speed and S.Value or DEF_SPEED end
end

-- ===== Fitur: Jump Power =====
local jpOrig, jpUse
local function applyJump(on)
    local h = hum()
    if not h then return end
    if on then
        jpOrig, jpUse = h.JumpPower, h.UseJumpPower
        h.UseJumpPower = true
        h.JumpPower = S.JpVal
    else
        if jpUse ~= nil then h.UseJumpPower = jpUse end
        h.JumpPower = jpOrig or 50
    end
end

-- ===== Fitur: Fly =====
local flyBV, flyBG
local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local h = hum()
    if h then h.PlatformStand = false end
end
local function startFly()
    local r, h = root(), hum()
    if not r or not h then return end
    stopFly()
    flyBV = new("BodyVelocity", {MaxForce = Vector3.new(1e9,1e9,1e9), Velocity = Vector3.zero}, r)
    flyBG = new("BodyGyro", {MaxTorque = Vector3.new(1e9,1e9,1e9), P = 9e4, CFrame = r.CFrame}, r)
    h.PlatformStand = true
end

-- ===== Fitur: Invisible (Lokal) =====
local invOrig = setmetatable({}, {__mode = "k"})
local function setInvisible(on)
    local c = lp.Character
    if not c then return end
    for _, d in ipairs(c:GetDescendants()) do
        if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
            if on then
                if invOrig[d] == nil then invOrig[d] = d.Transparency end
                d.Transparency = 1
            elseif invOrig[d] ~= nil then
                d.Transparency = invOrig[d]
                invOrig[d] = nil
            end
        end
    end
end

-- ===== Fitur: GodMode =====
local origMax = 100
local godConn
local function applyGod(on)
    if godConn then godConn:Disconnect() godConn = nil end
    local h = hum()
    if not h then return end
    if on then
        if h.MaxHealth < 1e9 then origMax = h.MaxHealth end
        h.MaxHealth = 1e9
        h.Health = 1e9
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        godConn = h.HealthChanged:Connect(function(hp)
            if S.God and hp < h.MaxHealth then h.Health = h.MaxHealth end
        end)
    else
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
        h.MaxHealth = origMax
        h.Health = origMax
    end
end

-- ===== Fitur: No Clip =====
local ncTouched = setmetatable({}, {__mode = "k"})
local function restoreCollide()
    for p in pairs(ncTouched) do
        if p.Parent then p.CanCollide = true end
        ncTouched[p] = nil
    end
end

-- ===== Fitur: Rejoin & Server Hop =====
local function rejoin()
    if #Players:GetPlayers() <= 1 then
        TeleportService:Teleport(game.PlaceId, lp)
    else
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
    end
end
local function serverHop()
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
    end)
    if not ok or type(res) ~= "table" or not res.data then return false end
    local list = {}
    for _, s in ipairs(res.data) do
        if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers - 1 then
            table.insert(list, s.id)
        end
    end
    if #list == 0 then return false end
    TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(#list)], lp)
    return true
end

-- ===== Fitur: Ping =====
local function getPing()
    local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    if ok and v then return math.floor(v + 0.5) end
    local ok2, p = pcall(function() return lp:GetNetworkPing() * 1000 end)
    return ok2 and math.floor(p + 0.5) or 0
end

-- ===== Fitur: Hitbox Expander =====
local hbOrig = setmetatable({}, {__mode = "k"})
local function hbRestoreAll()
    for r, o in pairs(hbOrig) do
        if r.Parent then
            r.Size, r.Transparency, r.CanCollide, r.Material, r.Color = o[1], o[2], o[3], o[4], o[5]
        end
        hbOrig[r] = nil
    end
end
local function hbApply()
    for _, p in ipairs(Players:GetPlayers()) do
        local r = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if r then
            if S.Hb and isEnemy(p) then
                if not hbOrig[r] then hbOrig[r] = {r.Size, r.Transparency, r.CanCollide, r.Material, r.Color} end
                r.Size = Vector3.new(S.HbSize, S.HbSize, S.HbSize)
                r.Transparency = 0.8
                r.CanCollide = false
                r.Material = Enum.Material.Neon
                r.Color = T.ACC
            elseif hbOrig[r] then
                local o = hbOrig[r]
                r.Size, r.Transparency, r.CanCollide, r.Material, r.Color = o[1], o[2], o[3], o[4], o[5]
                hbOrig[r] = nil
            end
        end
    end
end

-- ===== Fitur: Wallhack (X-Ray dinding, lokal) =====
local xrayParts = setmetatable({}, {__mode = "k"})
local xrayConn
local function inCharacter(p)
    local m = p:FindFirstAncestorOfClass("Model")
    return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
local function xrayPart(p)
    if p:IsA("BasePart") and not p:IsA("Terrain") and not inCharacter(p) then
        xrayParts[p] = true
        p.LocalTransparencyModifier = S.XrayVal / 100
    end
end
local function xrayOn()
    task.spawn(function()
        local n = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if not S.Xray then break end
            xrayPart(d)
            n = n + 1
            if n % 400 == 0 then task.wait() end
        end
    end)
    xrayConn = workspace.DescendantAdded:Connect(function(d) if S.Xray then xrayPart(d) end end)
end
local function xrayOff()
    if xrayConn then xrayConn:Disconnect() xrayConn = nil end
    for p in pairs(xrayParts) do
        if p.Parent then p.LocalTransparencyModifier = 0 end
        xrayParts[p] = nil
    end
end

-- ===== Fitur: Aimbot =====
local function aimPart(c)
    if S.AimPart == "Head" then return c:FindFirstChild("Head") end
    return c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or c:FindFirstChild("HumanoidRootPart")
end
local function visibleTo(cam, part, char)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {lp.Character, char}
    return workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, params) == nil
end
local function aimTarget(cam)
    local center = cam.ViewportSize / 2
    local best, bestD
    for _, p in ipairs(Players:GetPlayers()) do
        if isEnemy(p) then
            local c = p.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local part = c and aimPart(c)
            if h and h.Health > 0 and part then
                local v, on = cam:WorldToViewportPoint(part.Position)
                if on then
                    local d = (Vector2.new(v.X, v.Y) - center).Magnitude
                    if d <= S.AimFov and (not bestD or d < bestD) then
                        if not S.WallCheck or visibleTo(cam, part, c) then
                            best, bestD = part, d
                        end
                    end
                end
            end
        end
    end
    return best
end

-- ===== Fitur: Musik (lokal, hanya terdengar olehmu) =====
local music = new("Sound", {Name = "ApipMusic", Looped = true, Volume = 0.5}, SoundService)

-- ===== GUI =====
local gui = new("ScreenGui", {Name = "ApipHub", ResetOnSpawn = false, IgnoreGuiInset = true})
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) or not gui.Parent then
    gui.Parent = lp:WaitForChild("PlayerGui")
end

-- HUD FPS & Ping
local hud = new("Frame", {Size = UDim2.new(0,180,0,26), Position = UDim2.new(0.5,-90,0,6), BorderSizePixel = 0, BackgroundTransparency = 0.15, Visible = false}, gui)
paint(hud, {BackgroundColor3 = "BG"})
round(hud, 13, "ACC", 1)
local hudLbl = text(hud, "FPS --  •  Ping --", 12, UDim2.new(0,0,0,0), UDim2.new(1,0,1,0), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)

-- Lingkaran FOV Aimbot
local aimCircle = new("Frame", {AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.5,0), Size = UDim2.new(0,S.AimFov*2,0,S.AimFov*2),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, gui)
new("UICorner", {CornerRadius = UDim.new(1,0)}, aimCircle)
reg(new("UIStroke", {Thickness = 1.5}, aimCircle), "Color", "ACC")

local W, H, TITLE_H = 560, 300, 40
local main = new("Frame", {Size = UDim2.new(0,W,0,H), Position = UDim2.new(0.5,-W/2,0.5,-H/2), BorderSizePixel = 0, Active = true}, gui)
paint(main, {BackgroundColor3 = "BG"})
round(main, 12, "ACC", 1.5)

local title = new("Frame", {Size = UDim2.new(1,0,0,TITLE_H), BorderSizePixel = 0}, main)
paint(title, {BackgroundColor3 = "PNL"})
round(title, 12)
text(title, "❀  APIP HUB", 16, UDim2.new(0,14,0,0), UDim2.new(1,-90,1,0), "ACC", Enum.Font.GothamBold)

local function tbtn(t, x)
    local b = new("TextButton", {Size = UDim2.new(0,26,0,26), Position = UDim2.new(1,x,0,7), Text = t, TextSize = 16,
        Font = Enum.Font.GothamBold, AutoButtonColor = false}, title)
    paint(b, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
    round(b, 6, "ACC", 1)
    return b
end
local minBtn, closeBtn = tbtn("–", -62), tbtn("×", -32)

local content = new("Frame", {Position = UDim2.new(0,0,0,TITLE_H), Size = UDim2.new(1,0,1,-TITLE_H), BackgroundTransparency = 1, ClipsDescendants = true}, main)
-- Motif bunga (dekorasi transparan)
text(content, "❀", 120, UDim2.new(1,-120,1,-125), UDim2.new(0,120,0,120), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.88
text(content, "✿", 70, UDim2.new(0,-15,0,-10), UDim2.new(0,80,0,80), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.9
text(content, "❁  ✿  ❀  ✿  ❁", 13, UDim2.new(0,0,1,-22), UDim2.new(1,0,0,20), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)

-- Tab horizontal + halaman
local tabBar = new("Frame", {Position = UDim2.new(0,12,0,6), Size = UDim2.new(1,-24,0,28), BackgroundTransparency = 1}, content)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, tabBar)
local pagesHolder = new("Frame", {Position = UDim2.new(0,12,0,42), Size = UDim2.new(1,-24,1,-66), BackgroundTransparency = 1}, content)

local pages, tabBtns = {}, {}
local TABS = {"MOVE", "COMBAT", "SELF", "PLAYERS", "MISC", "SERVER", "SETTINGS"}
local curTab = "MOVE"
local function showTab(name)
    curTab = name
    for n, pg in pairs(pages) do pg.Visible = (n == name) end
    for n, b in pairs(tabBtns) do
        local on = (n == name)
        b.BackgroundColor3 = on and T.ACC or T.PNL
        b.TextColor3 = on and T.BG or T.ACC
    end
end
for idx, name in ipairs(TABS) do
    local b = new("TextButton", {Size = UDim2.new(1/#TABS, -(#TABS - 1) * 6 / #TABS, 1, 0), Text = name,
        TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false, LayoutOrder = idx}, tabBar)
    round(b, 8, "ACC", 1)
    tabBtns[name] = b
    local pg = new("ScrollingFrame", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, pagesHolder)
    reg(pg, "ScrollBarImageColor3", "ACC")
    new("UIGridLayout", {CellSize = UDim2.new(0.5,-6,0,46), CellPadding = UDim2.new(0,8,0,8), SortOrder = Enum.SortOrder.LayoutOrder}, pg)
    pages[name] = pg
    b.MouseButton1Click:Connect(function() showTab(name) end)
end
table.insert(refreshers, function() showTab(curTab) end)

local order = 0
local function nextOrder() order = order + 1 return order end
local function cell(page)
    local c = new("Frame", {BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    paint(c, {BackgroundColor3 = "PNL"})
    round(c, 8)
    return c
end
local function infoCell(page, name)
    local c = cell(page)
    text(c, name, 12, UDim2.new(0,12,0,0), UDim2.new(0.45,0,1,0))
    return text(c, "-", 12, UDim2.new(0.4,0,0,0), UDim2.new(0.6,-12,1,0), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Right)
end

local setters = {}
local function toggle(page, name, cb)
    local row = cell(page)
    text(row, name, 14, UDim2.new(0,12,0,0), UDim2.new(1,-70,1,0))
    local track = new("TextButton", {Size = UDim2.new(0,42,0,22), Position = UDim2.new(1,-54,0.5,-11), Text = "", AutoButtonColor = false}, row)
    round(track, 11)
    local knob = new("Frame", {Size = UDim2.new(0,16,0,16), Position = UDim2.new(0,3,0.5,-8)}, track)
    round(knob, 8)
    local on = false
    local function paintToggle()
        track.BackgroundColor3 = on and T.ACC or T.MUT
        knob.BackgroundColor3 = T.BG
    end
    table.insert(refreshers, paintToggle)
    paintToggle()
    local function set(v)
        on = v
        TS:Create(track, TweenInfo.new(0.2), {BackgroundColor3 = on and T.ACC or T.MUT}):Play()
        TS:Create(knob, TweenInfo.new(0.2), {Position = on and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8)}):Play()
        cb(on)
    end
    track.MouseButton1Click:Connect(function() set(not on) end)
    table.insert(setters, set)
    return set
end

local active, activePage
local function slider(page, name, min, max, default, cb)
    local pg = pages[page]
    local row = cell(page)
    text(row, name, 13, UDim2.new(0,12,0,4), UDim2.new(0.5,0,0,20))
    local val = text(row, tostring(default), 13, UDim2.new(0.5,0,0,4), UDim2.new(0.5,-12,0,20), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local bar = new("Frame", {Position = UDim2.new(0,12,0,32), Size = UDim2.new(1,-24,0,8), BorderSizePixel = 0}, row)
    paint(bar, {BackgroundColor3 = "MUT"})
    round(bar, 4)
    local fill = new("Frame", {BorderSizePixel = 0}, bar)
    paint(fill, {BackgroundColor3 = "ACC"})
    round(fill, 4)
    local handle = new("Frame", {Size = UDim2.new(0,16,0,16), AnchorPoint = Vector2.new(0.5,0.5)}, bar)
    paint(handle, {BackgroundColor3 = "ACC"})
    round(handle, 8, "BG", 2)
    local function setAlpha(a)
        a = math.clamp(a, 0, 1)
        local v = math.floor(min + (max - min) * a + 0.5)
        fill.Size = UDim2.new(a, 0, 1, 0)
        handle.Position = UDim2.new(a, 0, 0.5, 0)
        val.Text = tostring(v)
        cb(v)
    end
    local function fromInput(i) setAlpha((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end
    bar.InputBegan:Connect(function(i)
        if isPress(i) then
            active, activePage = fromInput, pg
            pg.ScrollingEnabled = false
            fromInput(i)
        end
    end)
    setAlpha((default - min) / (max - min))
end

local function button(page, label, cb)
    local b = new("TextButton", {BackgroundTransparency = 0.1, Text = label, TextSize = 14, Font = Enum.Font.GothamBold,
        AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    paint(b, {BackgroundColor3 = "PNL", TextColor3 = "ACC"})
    round(b, 8, "ACC", 1)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

-- Tombol naik/turun untuk Fly (muncul saat Fly aktif, cocok untuk HP)
local held, keys = {}, {}
local function flyBtn(t, y, key)
    local b = new("TextButton", {Size = UDim2.new(0,48,0,48), Position = UDim2.new(1,-64,0.5,y), Text = t,
        TextSize = 22, Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false}, gui)
    paint(b, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
    round(b, 24, "ACC", 1.5)
    b.InputBegan:Connect(function(i) if isPress(i) then held[key] = i end end)
    return b
end
local upBtn, downBtn = flyBtn("▲", -56, "up"), flyBtn("▼", 6, "down")

-- ===== ESP Pemain =====
local espFolder
local espObjs = {}
local function destroyEsp(o) pcall(function() o.hl:Destroy() o.bb:Destroy() end) end
local function clearEsp()
    for p, o in pairs(espObjs) do
        destroyEsp(o)
        espObjs[p] = nil
    end
    if espFolder then espFolder:Destroy() espFolder = nil end
end
local function updateEsp()
    if not espFolder then return end
    local myr = root()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local c = p.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            local o = espObjs[p]
            if r and (not o or o.hl.Adornee ~= c) then
                if o then destroyEsp(o) end
                local hl = new("Highlight", {Adornee = c, FillColor = T.ACC, FillTransparency = 0.6, OutlineColor = T.ACC,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espFolder)
                local bb = new("BillboardGui", {Adornee = r, Size = UDim2.new(0,140,0,28), StudsOffset = Vector3.new(0,3.5,0), AlwaysOnTop = true}, espFolder)
                local lbl = new("TextLabel", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = T.ACC,
                    TextStrokeTransparency = 0.3, TextSize = 13, Font = Enum.Font.GothamBold}, bb)
                o = {hl = hl, bb = bb, lbl = lbl}
                espObjs[p] = o
            end
            if o then
                o.hl.FillColor, o.hl.OutlineColor, o.lbl.TextColor3 = T.ACC, T.ACC, T.ACC
                if r and myr then
                    o.lbl.Text = p.DisplayName .. " [" .. math.floor((r.Position - myr.Position).Magnitude) .. "m]"
                end
            end
        end
    end
    for p, o in pairs(espObjs) do
        if not p.Parent then
            destroyEsp(o)
            espObjs[p] = nil
        end
    end
end

-- ===== Pemain terpilih (Teleport & Spectate) =====
local selPlayer
local specSet
local selLbl
local plBtns = {}
local function others()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Parent then table.insert(t, p) end
    end
    table.sort(t, function(a, b) return a.Name:lower() < b.Name:lower() end)
    return t
end
local function stopSpectate()
    local cam, h = workspace.CurrentCamera, hum()
    if cam and h then cam.CameraSubject = h end
end
local function refreshSel()
    for p, d in pairs(plBtns) do
        local sel = (p == selPlayer)
        d.b.BackgroundColor3 = sel and T.ACC or T.PNL
        d.b.TextColor3 = sel and T.BG or T.ACC
        d.s.Color = T.ACC
    end
    if selLbl then selLbl.Text = selPlayer and selPlayer.DisplayName or "-" end
end
table.insert(refreshers, refreshSel)
local function rebuildPlayers()
    for p, d in pairs(plBtns) do
        d.b:Destroy()
        plBtns[p] = nil
    end
    for i, p in ipairs(others()) do
        local b = new("TextButton", {BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = p.DisplayName, TextSize = 13,
            Font = Enum.Font.GothamMedium, AutoButtonColor = false, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1000 + i}, pages["PLAYERS"])
        new("UICorner", {CornerRadius = UDim.new(0,8)}, b)
        local s = new("UIStroke", {Thickness = 1}, b)
        plBtns[p] = {b = b, s = s}
        b.MouseButton1Click:Connect(function()
            selPlayer = p
            refreshSel()
        end)
    end
    if selPlayer and not plBtns[selPlayer] then selPlayer = nil end
    refreshSel()
end

-- ===== Menu: MOVE =====
toggle("MOVE", "Infinite Jump", function(v) S.Jump = v end)
toggle("MOVE", "No Clip", function(v) S.Noclip = v if not v then restoreCollide() end end)
toggle("MOVE", "Speed Modifier", function(v) S.Speed = v applySpeed() end)
slider("MOVE", "Walk Speed", 16, 200, S.Value, function(v) S.Value = v if S.Speed then applySpeed() end end)
toggle("MOVE", "Jump Power", function(v) S.Jp = v applyJump(v) end)
slider("MOVE", "Jump Value", 50, 350, S.JpVal, function(v) S.JpVal = v if S.Jp then applyJump(true) end end)
toggle("MOVE", "Fly", function(v)
    S.Fly = v
    upBtn.Visible, downBtn.Visible = v, v
    if v then startFly() else stopFly() end
end)
slider("MOVE", "Fly Speed", 10, 200, S.FlySpeed, function(v) S.FlySpeed = v end)

-- ===== Menu: COMBAT =====
toggle("COMBAT", "Aimbot", function(v) S.Aim = v aimCircle.Visible = v end)
slider("COMBAT", "Aim FOV", 50, 500, S.AimFov, function(v)
    S.AimFov = v
    aimCircle.Size = UDim2.new(0, v * 2, 0, v * 2)
end)
slider("COMBAT", "Smoothness", 1, 30, S.AimSmooth, function(v) S.AimSmooth = v end)
button("COMBAT", "Target: Head", function(b)
    S.AimPart = (S.AimPart == "Head") and "Torso" or "Head"
    b.Text = "Target: " .. S.AimPart
end)
toggle("COMBAT", "Team Check", function(v) S.TeamCheck = v end)
local wallSet = toggle("COMBAT", "Wall Check", function(v) S.WallCheck = v end)
wallSet(true)
toggle("COMBAT", "Hitbox Expander", function(v)
    S.Hb = v
    if v then hbApply() else hbRestoreAll() end
end)
slider("COMBAT", "Hitbox Size", 2, 30, S.HbSize, function(v) S.HbSize = v if S.Hb then hbApply() end end)
toggle("COMBAT", "Wallhack (X-Ray)", function(v)
    S.Xray = v
    if v then xrayOn() else xrayOff() end
end)
slider("COMBAT", "Wall Transp.", 20, 90, S.XrayVal, function(v)
    S.XrayVal = v
    if S.Xray then
        for p in pairs(xrayParts) do p.LocalTransparencyModifier = v / 100 end
    end
end)

-- ===== Menu: SELF =====
toggle("SELF", "Invisible (Lokal)", function(v) S.Invis = v setInvisible(v) end)
toggle("SELF", "GodMode", function(v) S.God = v applyGod(v) end)
toggle("SELF", "Anti AFK", function(v) S.Afk = v end)
local fovInit = true
slider("SELF", "FOV", 30, 120, S.Fov, function(v)
    S.Fov = v
    if not fovInit then S.FovOn = true end
end)
fovInit = false
toggle("SELF", "FPS & Ping HUD", function(v) S.Hud = v hud.Visible = v end)

-- ===== Menu: PLAYERS =====
button("PLAYERS", "TELEPORT", function()
    local p = selPlayer
    local myr = root()
    local tr = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if myr and tr then myr.CFrame = tr.CFrame * CFrame.new(0, 0, 3) end
end)
specSet = toggle("PLAYERS", "Spectate", function(v)
    S.Spec = v
    if v then
        if not selPlayer then specSet(false) end
    else
        stopSpectate()
    end
end)
toggle("PLAYERS", "ESP Pemain", function(v)
    S.Esp = v
    if v then
        espFolder = new("Folder", {Name = "ApipEsp"}, gui.Parent)
        updateEsp()
    else
        clearEsp()
    end
end)
selLbl = infoCell("PLAYERS", "Terpilih")
rebuildPlayers()
bind(Players.PlayerAdded, function() task.delay(0.2, rebuildPlayers) end)
bind(Players.PlayerRemoving, function() task.delay(0.2, rebuildPlayers) end)

-- ===== Menu: MISC =====
local idCell = cell("MISC")
local idBox = new("TextBox", {Size = UDim2.new(1,-16,0,28), Position = UDim2.new(0,8,0.5,-14), Text = "", PlaceholderText = "Masukkan ID lagu",
    ClearTextOnFocus = false, TextSize = 13, Font = Enum.Font.GothamMedium, BorderSizePixel = 0}, idCell)
paint(idBox, {BackgroundColor3 = "BG", TextColor3 = "TXT", PlaceholderColor3 = "MUT"})
round(idBox, 6, "ACC", 1)
local musicStatus
button("MISC", "▶  Putar", function()
    local id = tostring(idBox.Text or ""):gsub("%D", "")
    if id == "" then musicStatus.Text = "ID tidak valid" return end
    music:Stop()
    music.SoundId = "rbxassetid://" .. id
    musicStatus.Text = "Memuat..."
    task.spawn(function()
        local t = 0
        while not music.IsLoaded and t < 6 do
            task.wait(0.2)
            t = t + 0.2
        end
        if music.IsLoaded and music.TimeLength > 0 then
            music:Play()
            musicStatus.Text = "Memutar"
        else
            musicStatus.Text = "Gagal memuat"
        end
    end)
end)
button("MISC", "■  Stop", function()
    music:Stop()
    musicStatus.Text = "Berhenti"
end)
slider("MISC", "Volume", 0, 100, 50, function(v) music.Volume = v / 100 end)
local loopSet = toggle("MISC", "Loop", function(v) music.Looped = v end)
loopSet(true)
musicStatus = infoCell("MISC", "Status lagu")
musicStatus.Text = "Belum ada"

local ageLbl = infoCell("MISC", "Umur server")
local verLbl = infoCell("MISC", "Versi server")
local plyLbl = infoCell("MISC", "Pemain")
local pidLbl = infoCell("MISC", "Place ID")
local jidLbl = infoCell("MISC", "Job ID")
button("MISC", "Copy Job ID", function(b)
    local ok = pcall(function() setclipboard(game.JobId) end)
    b.Text = ok and "Tersalin ✓" or "Tidak didukung"
    task.delay(1.5, function() b.Text = "Copy Job ID" end)
end)

local function fmtTime(s)
    s = math.floor(s)
    local h, m, sec = math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60
    if h > 0 then return h .. "j " .. m .. "m" end
    return m .. "m " .. sec .. "d"
end
local function updateInfo()
    ageLbl.Text = fmtTime(workspace.DistributedGameTime)
    verLbl.Text = "v" .. tostring(game.PlaceVersion)
    plyLbl.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
    pidLbl.Text = tostring(game.PlaceId)
    jidLbl.Text = (game.JobId ~= "" and string.sub(game.JobId, 1, 8) .. "…") or "Studio"
end
updateInfo()

-- ===== Menu: SERVER =====
button("SERVER", "Rejoin", function(b)
    b.Text = "Rejoining..."
    rejoin()
end)
local hopping = false
button("SERVER", "Server Hop", function(b)
    if hopping then return end
    hopping = true
    b.Text = "Mencari server..."
    task.spawn(function()
        if not serverHop() then
            b.Text = "Tidak ada server"
            task.wait(2)
            b.Text = "Server Hop"
        end
        hopping = false
    end)
end)

-- ===== Menu: SETTINGS (tema) =====
local themeBtns = {}
for _, name in ipairs({"Gold", "Silver", "Black & White"}) do
    local label = (name == "Gold") and "Gold (Default)" or name
    themeBtns[name] = {b = button("SETTINGS", label, function() applyTheme(name) end), label = label}
end
local infoCell2 = cell("SETTINGS")
local infoLbl = text(infoCell2, "", 13, UDim2.new(0,0,0,0), UDim2.new(1,0,1,0), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)
table.insert(refreshers, function()
    for name, d in pairs(themeBtns) do
        local sel = (name == themeName)
        d.b.BackgroundColor3 = sel and T.ACC or T.PNL
        d.b.TextColor3 = sel and T.BG or T.ACC
        d.b.Text = (sel and "✓  " or "") .. d.label
    end
    infoLbl.Text = "Tema: " .. themeName
end)

-- Ikon bulat untuk buka/tutup menu (bisa digeser)
local icon = new("TextButton", {Size = UDim2.new(0,46,0,46), Position = UDim2.new(0,16,0.5,-23), Text = "❀",
    TextSize = 24, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 10}, gui)
paint(icon, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
round(icon, 23, "ACC", 2)
local iDrag, iStart, iPos, iMoved = false, nil, nil, false
icon.InputBegan:Connect(function(i)
    if isPress(i) then iDrag, iStart, iPos, iMoved = true, i.Position, icon.Position, false end
end)

-- ===== Input global =====
local function keyUpdate(i, state)
    local k = i.KeyCode
    if k == Enum.KeyCode.Space or k == Enum.KeyCode.E then keys.up = state
    elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.LeftControl then keys.down = state end
end

local dragging, dStart, dPos = false
title.InputBegan:Connect(function(i) if isPress(i) then dragging, dStart, dPos = true, i.Position, main.Position end end)

bind(UIS.InputBegan, function(i, gpe) if not gpe then keyUpdate(i, true) end end)
bind(UIS.InputChanged, function(i)
    if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
    if active then active(i) end
    if dragging then
        local d = i.Position - dStart
        main.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset + d.X, dPos.Y.Scale, dPos.Y.Offset + d.Y)
    end
    if iDrag then
        local d = i.Position - iStart
        if d.Magnitude > 6 then iMoved = true end
        if iMoved then icon.Position = UDim2.new(iPos.X.Scale, iPos.X.Offset + d.X, iPos.Y.Scale, iPos.Y.Offset + d.Y) end
    end
end)
bind(UIS.InputEnded, function(i)
    keyUpdate(i, false)
    if isPress(i) then
        active, dragging = nil, false
        if activePage then activePage.ScrollingEnabled = true activePage = nil end
        if iDrag then
            iDrag = false
            if not iMoved then main.Visible = not main.Visible end
        end
    end
    for k, v in pairs(held) do if v == i then held[k] = nil end end
end)
bind(UIS.JumpRequest, function()
    local h = hum()
    if S.Jump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)
bind(RS.Stepped, function()
    if not S.Noclip then return end
    local c = lp.Character
    if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            p.CanCollide = false
            ncTouched[p] = true
        end
    end
end)
bind(RS.RenderStepped, function()
    if S.FovOn then
        local cam = workspace.CurrentCamera
        if cam and cam.FieldOfView ~= S.Fov then cam.FieldOfView = S.Fov end
    end
end)

-- Aimbot dijalankan setelah script kamera Roblox
pcall(function() RS:UnbindFromRenderStep("ApipAim") end)
RS:BindToRenderStep("ApipAim", Enum.RenderPriority.Camera.Value + 1, function()
    if not S.Aim then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local t = aimTarget(cam)
    if t then
        local alpha = math.clamp(1 / S.AimSmooth, 0.03, 1)
        cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, t.Position), alpha)
    end
end)

local espT, hudT, hudF, hbT, infoT = 0, 0, 0, 0, 0
bind(RS.Heartbeat, function(dt)
    -- ESP
    if S.Esp then
        espT = espT + dt
        if espT >= 0.25 then
            espT = 0
            updateEsp()
        end
    end
    -- Hitbox
    if S.Hb then
        hbT = hbT + dt
        if hbT >= 0.3 then
            hbT = 0
            hbApply()
        end
    end
    -- Info server
    infoT = infoT + dt
    if infoT >= 1 then
        infoT = 0
        updateInfo()
    end
    -- FPS & Ping HUD
    hudT, hudF = hudT + dt, hudF + 1
    if hudT >= 0.5 then
        if S.Hud then
            hudLbl.Text = "FPS " .. math.floor(hudF / hudT + 0.5) .. "  •  Ping " .. getPing() .. " ms"
        end
        hudT, hudF = 0, 0
    end
    -- Spectate
    if S.Spec then
        local cam = workspace.CurrentCamera
        local p = selPlayer
        if not p or not p.Parent then
            specSet(false)
        else
            local th = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            if cam and th and cam.CameraSubject ~= th then cam.CameraSubject = th end
        end
    end
    local h = hum()
    if not h then return end
    if S.Speed and h.WalkSpeed ~= S.Value then h.WalkSpeed = S.Value end
    if S.Jp then
        if not h.UseJumpPower then h.UseJumpPower = true end
        if h.JumpPower ~= S.JpVal then h.JumpPower = S.JpVal end
    end
    if S.God and h.MaxHealth < 1e9 then applyGod(true) end
    if S.Fly then
        local r, cam = root(), workspace.CurrentCamera
        if not r or not cam then return end
        if not flyBV or flyBV.Parent ~= r then startFly() end
        local rel = cam.CFrame:VectorToObjectSpace(h.MoveDirection)
        local vert = ((keys.up or held.up) and 1 or 0) - ((keys.down or held.down) and 1 or 0)
        local dir = cam.CFrame.LookVector * (-rel.Z) + cam.CFrame.RightVector * rel.X + Vector3.new(0, vert, 0)
        flyBV.Velocity = dir * S.FlySpeed
        flyBG.CFrame = cam.CFrame
    end
end)
bind(lp.CharacterAdded, function()
    if S.Invis then task.wait(1) setInvisible(true) end
end)
bind(lp.Idled, function()
    if S.Afk then
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end
end)

-- ===== Minimize & close =====
local mini = false
minBtn.MouseButton1Click:Connect(function()
    mini = not mini
    content.Visible = not mini
    TS:Create(main, TweenInfo.new(0.2), {Size = UDim2.new(0, W, 0, mini and TITLE_H or H)}):Play()
end)
local function closeAll()
    for _, s in ipairs(setters) do pcall(s, false) end
    S.FovOn = false
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = origFov end
    pcall(function() RS:UnbindFromRenderStep("ApipAim") end)
    pcall(function() music:Destroy() end)
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
    env.ApipHubClose = nil
end
env.ApipHubClose = closeAll
closeBtn.MouseButton1Click:Connect(closeAll)

applyTheme("Gold")- ApipHub v3: tampilan horizontal + tema (Gold / Silver / Black & White)
local Players, UIS, TS, RS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("RunService")
local TeleportService, HttpService, VU, Stats = game:GetService("TeleportService"), game:GetService("HttpService"), game:GetService("VirtualUser"), game:GetService("Stats")
local lp = Players.LocalPlayer

-- ===== Tema =====
local THEMES = {
    ["Gold"] = {ACC = Color3.fromRGB(212,175,55), BG = Color3.fromRGB(14,14,14), PNL = Color3.fromRGB(28,28,28), MUT = Color3.fromRGB(70,70,70), TXT = Color3.fromRGB(235,235,235)},
    ["Silver"] = {ACC = Color3.fromRGB(192,196,204), BG = Color3.fromRGB(15,16,19), PNL = Color3.fromRGB(30,32,37), MUT = Color3.fromRGB(78,82,92), TXT = Color3.fromRGB(238,240,244)},
    ["Black & White"] = {ACC = Color3.fromRGB(245,245,245), BG = Color3.fromRGB(8,8,8), PNL = Color3.fromRGB(24,24,24), MUT = Color3.fromRGB(85,85,85), TXT = Color3.fromRGB(215,215,215)},
}
local themeName = "Gold"
local T = THEMES["Gold"]
local themed, refreshers = {}, {}

local function reg(inst, prop, key)
    table.insert(themed, {inst, prop, key})
    inst[prop] = T[key]
    return inst
end
local function paint(inst, map)
    for prop, key in pairs(map) do reg(inst, prop, key) end
    return inst
end
local function applyTheme(name)
    if not THEMES[name] then return end
    themeName = name
    T = THEMES[name]
    for _, e in ipairs(themed) do e[1][e[2]] = T[e[3]] end
    for _, f in ipairs(refreshers) do f() end
end

-- ===== State =====
local DEF_SPEED = 16
local origFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local S = {Jump = false, Speed = false, Value = 50, Noclip = false, Fly = false, FlySpeed = 60, Invis = false, God = false,
    Esp = false, Afk = false, Fov = math.clamp(math.floor(origFov + 0.5), 30, 120), FovOn = false,
    Jp = false, JpVal = 100, Hud = false, Spec = false}

-- ===== Helper =====
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r, key, th)
    new("UICorner", {CornerRadius = UDim.new(0, r)}, o)
    if key then reg(new("UIStroke", {Thickness = th or 1}, o), "Color", key) end
end
local function text(parent, t, size, pos, sz, key, font, align)
    local l = new("TextLabel", {BackgroundTransparency = 1, Text = t, TextSize = size, Position = pos, Size = sz,
        Font = font or Enum.Font.GothamMedium, TextXAlignment = align or Enum.TextXAlignment.Left}, parent)
    return reg(l, "TextColor3", key or "TXT")
end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

local conns = {}
local function bind(sig, fn) table.insert(conns, sig:Connect(fn)) end

-- ===== Fitur: Speed =====
local function applySpeed()
    local h = hum()
    if h then h.WalkSpeed = S.Speed and S.Value or DEF_SPEED end
end

-- ===== Fitur: Jump Power =====
local jpOrig, jpUse
local function applyJump(on)
    local h = hum()
    if not h then return end
    if on then
        jpOrig, jpUse = h.JumpPower, h.UseJumpPower
        h.UseJumpPower = true
        h.JumpPower = S.JpVal
    else
        if jpUse ~= nil then h.UseJumpPower = jpUse end
        h.JumpPower = jpOrig or 50
    end
end

-- ===== Fitur: Fly =====
local flyBV, flyBG
local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local h = hum()
    if h then h.PlatformStand = false end
end
local function startFly()
    local r, h = root(), hum()
    if not r or not h then return end
    stopFly()
    flyBV = new("BodyVelocity", {MaxForce = Vector3.new(1e9,1e9,1e9), Velocity = Vector3.zero}, r)
    flyBG = new("BodyGyro", {MaxTorque = Vector3.new(1e9,1e9,1e9), P = 9e4, CFrame = r.CFrame}, r)
    h.PlatformStand = true
end

-- ===== Fitur: Invisible (lokal/client-side) =====
local invOrig = setmetatable({}, {__mode = "k"})
local function setInvisible(on)
    local c = lp.Character
    if not c then return end
    for _, d in ipairs(c:GetDescendants()) do
        if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
            if on then
                if invOrig[d] == nil then invOrig[d] = d.Transparency end
                d.Transparency = 1
            elseif invOrig[d] ~= nil then
                d.Transparency = invOrig[d]
                invOrig[d] = nil
            end
        end
    end
end

-- ===== Fitur: Infinite Health (lokal/client-side) =====
local origMax = 100
local function restoreHealth()
    local h = hum()
    if h then h.MaxHealth = origMax h.Health = origMax end
end

-- ===== Fitur: No Clip =====
local ncTouched = setmetatable({}, {__mode = "k"})
local function restoreCollide()
    for p in pairs(ncTouched) do
        if p.Parent then p.CanCollide = true end
        ncTouched[p] = nil
    end
end

-- ===== Fitur: Rejoin & Server Hop =====
local function rejoin()
    if #Players:GetPlayers() <= 1 then
        TeleportService:Teleport(game.PlaceId, lp)
    else
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
    end
end
local function serverHop()
    local ok, res = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
    end)
    if not ok or type(res) ~= "table" or not res.data then return false end
    local list = {}
    for _, s in ipairs(res.data) do
        if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers - 1 then
            table.insert(list, s.id)
        end
    end
    if #list == 0 then return false end
    TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(#list)], lp)
    return true
end

-- ===== Fitur: Ping =====
local function getPing()
    local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    if ok and v then return math.floor(v + 0.5) end
    local ok2, p = pcall(function() return lp:GetNetworkPing() * 1000 end)
    return ok2 and math.floor(p + 0.5) or 0
end

-- ===== GUI =====
local gui = new("ScreenGui", {Name = "ApipHub", ResetOnSpawn = false})
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) or not gui.Parent then
    gui.Parent = lp:WaitForChild("PlayerGui")
end

-- HUD FPS & Ping
local hud = new("Frame", {Size = UDim2.new(0,180,0,26), Position = UDim2.new(0.5,-90,0,6), BorderSizePixel = 0, BackgroundTransparency = 0.15, Visible = false}, gui)
paint(hud, {BackgroundColor3 = "BG"})
round(hud, 13, "ACC", 1)
local hudLbl = text(hud, "FPS --  •  Ping --", 12, UDim2.new(0,0,0,0), UDim2.new(1,0,1,0), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)

local W, H, TITLE_H = 520, 262, 40
local main = new("Frame", {Size = UDim2.new(0,W,0,H), Position = UDim2.new(0.5,-W/2,0.5,-H/2), BorderSizePixel = 0, Active = true}, gui)
paint(main, {BackgroundColor3 = "BG"})
round(main, 12, "ACC", 1.5)

local title = new("Frame", {Size = UDim2.new(1,0,0,TITLE_H), BorderSizePixel = 0}, main)
paint(title, {BackgroundColor3 = "PNL"})
round(title, 12)
text(title, "❀  APIP HUB", 16, UDim2.new(0,14,0,0), UDim2.new(1,-90,1,0), "ACC", Enum.Font.GothamBold)

local function tbtn(t, x)
    local b = new("TextButton", {Size = UDim2.new(0,26,0,26), Position = UDim2.new(1,x,0,7), Text = t, TextSize = 16,
        Font = Enum.Font.GothamBold, AutoButtonColor = false}, title)
    paint(b, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
    round(b, 6, "ACC", 1)
    return b
end
local minBtn, closeBtn = tbtn("–", -62), tbtn("×", -32)

local content = new("Frame", {Position = UDim2.new(0,0,0,TITLE_H), Size = UDim2.new(1,0,1,-TITLE_H), BackgroundTransparency = 1, ClipsDescendants = true}, main)
-- Motif bunga (dekorasi transparan)
text(content, "❀", 120, UDim2.new(1,-120,1,-125), UDim2.new(0,120,0,120), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.88
text(content, "✿", 70, UDim2.new(0,-15,0,-10), UDim2.new(0,80,0,80), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.9
text(content, "❁  ✿  ❀  ✿  ❁", 13, UDim2.new(0,0,1,-22), UDim2.new(1,0,0,20), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)

-- Tab horizontal + halaman
local tabBar = new("Frame", {Position = UDim2.new(0,12,0,6), Size = UDim2.new(1,-24,0,28), BackgroundTransparency = 1}, content)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, tabBar)
local pagesHolder = new("Frame", {Position = UDim2.new(0,12,0,42), Size = UDim2.new(1,-24,1,-66), BackgroundTransparency = 1}, content)

local pages, tabBtns = {}, {}
local TABS = {"MOVE", "SELF", "PLAYERS", "SERVER", "SETTINGS"}
local curTab = "MOVE"
local function showTab(name)
    curTab = name
    for n, pg in pairs(pages) do pg.Visible = (n == name) end
    for n, b in pairs(tabBtns) do
        local on = (n == name)
        b.BackgroundColor3 = on and T.ACC or T.PNL
        b.TextColor3 = on and T.BG or T.ACC
    end
end
for idx, name in ipairs(TABS) do
    local b = new("TextButton", {Size = UDim2.new(1/#TABS, -(#TABS - 1) * 6 / #TABS, 1, 0), Text = name,
        TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false, LayoutOrder = idx}, tabBar)
    round(b, 8, "ACC", 1)
    tabBtns[name] = b
    local pg = new("ScrollingFrame", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, pagesHolder)
    reg(pg, "ScrollBarImageColor3", "ACC")
    new("UIGridLayout", {CellSize = UDim2.new(0.5,-6,0,46), CellPadding = UDim2.new(0,8,0,8), SortOrder = Enum.SortOrder.LayoutOrder}, pg)
    pages[name] = pg
    b.MouseButton1Click:Connect(function() showTab(name) end)
end
table.insert(refreshers, function() showTab(curTab) end)

local order = 0
local function nextOrder() order = order + 1 return order end
local function cell(page)
    local c = new("Frame", {BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    paint(c, {BackgroundColor3 = "PNL"})
    round(c, 8)
    return c
end

local setters = {}
local function toggle(page, name, cb)
    local row = cell(page)
    text(row, name, 14, UDim2.new(0,12,0,0), UDim2.new(1,-70,1,0))
    local track = new("TextButton", {Size = UDim2.new(0,42,0,22), Position = UDim2.new(1,-54,0.5,-11), Text = "", AutoButtonColor = false}, row)
    round(track, 11)
    local knob = new("Frame", {Size = UDim2.new(0,16,0,16), Position = UDim2.new(0,3,0.5,-8)}, track)
    round(knob, 8)
    local on = false
    local function paintToggle()
        track.BackgroundColor3 = on and T.ACC or T.MUT
        knob.BackgroundColor3 = T.BG
    end
    table.insert(refreshers, paintToggle)
    paintToggle()
    local function set(v)
        on = v
        TS:Create(track, TweenInfo.new(0.2), {BackgroundColor3 = on and T.ACC or T.MUT}):Play()
        TS:Create(knob, TweenInfo.new(0.2), {Position = on and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8)}):Play()
        cb(on)
    end
    track.MouseButton1Click:Connect(function() set(not on) end)
    table.insert(setters, set)
    return set
end

local active, activePage
local function slider(page, name, min, max, default, cb)
    local pg = pages[page]
    local row = cell(page)
    text(row, name, 13, UDim2.new(0,12,0,4), UDim2.new(0.5,0,0,20))
    local val = text(row, tostring(default), 13, UDim2.new(0.5,0,0,4), UDim2.new(0.5,-12,0,20), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local bar = new("Frame", {Position = UDim2.new(0,12,0,32), Size = UDim2.new(1,-24,0,8), BorderSizePixel = 0}, row)
    paint(bar, {BackgroundColor3 = "MUT"})
    round(bar, 4)
    local fill = new("Frame", {BorderSizePixel = 0}, bar)
    paint(fill, {BackgroundColor3 = "ACC"})
    round(fill, 4)
    local handle = new("Frame", {Size = UDim2.new(0,16,0,16), AnchorPoint = Vector2.new(0.5,0.5)}, bar)
    paint(handle, {BackgroundColor3 = "ACC"})
    round(handle, 8, "BG", 2)
    local function setAlpha(a)
        a = math.clamp(a, 0, 1)
        local v = math.floor(min + (max - min) * a + 0.5)
        fill.Size = UDim2.new(a, 0, 1, 0)
        handle.Position = UDim2.new(a, 0, 0.5, 0)
        val.Text = tostring(v)
        cb(v)
    end
    local function fromInput(i) setAlpha((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end
    bar.InputBegan:Connect(function(i)
        if isPress(i) then
            active, activePage = fromInput, pg
            pg.ScrollingEnabled = false
            fromInput(i)
        end
    end)
    setAlpha((default - min) / (max - min))
end

local function button(page, label, cb)
    local b = new("TextButton", {BackgroundTransparency = 0.1, Text = label, TextSize = 14, Font = Enum.Font.GothamBold,
        AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    paint(b, {BackgroundColor3 = "PNL", TextColor3 = "ACC"})
    round(b, 8, "ACC", 1)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

-- Tombol naik/turun untuk Fly (muncul saat Fly aktif, cocok untuk HP)
local held, keys = {}, {}
local function flyBtn(t, y, key)
    local b = new("TextButton", {Size = UDim2.new(0,48,0,48), Position = UDim2.new(1,-64,0.5,y), Text = t,
        TextSize = 22, Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false}, gui)
    paint(b, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
    round(b, 24, "ACC", 1.5)
    b.InputBegan:Connect(function(i) if isPress(i) then held[key] = i end end)
    return b
end
local upBtn, downBtn = flyBtn("▲", -56, "up"), flyBtn("▼", 6, "down")

-- ===== ESP Pemain =====
local espFolder
local espObjs = {}
local function destroyEsp(o) pcall(function() o.hl:Destroy() o.bb:Destroy() end) end
local function clearEsp()
    for p, o in pairs(espObjs) do
        destroyEsp(o)
        espObjs[p] = nil
    end
    if espFolder then espFolder:Destroy() espFolder = nil end
end
local function updateEsp()
    if not espFolder then return end
    local myr = root()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local c = p.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            local o = espObjs[p]
            if r and (not o or o.hl.Adornee ~= c) then
                if o then destroyEsp(o) end
                local hl = new("Highlight", {Adornee = c, FillColor = T.ACC, FillTransparency = 0.6, OutlineColor = T.ACC,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espFolder)
                local bb = new("BillboardGui", {Adornee = r, Size = UDim2.new(0,140,0,28), StudsOffset = Vector3.new(0,3.5,0), AlwaysOnTop = true}, espFolder)
                local lbl = new("TextLabel", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = T.ACC,
                    TextStrokeTransparency = 0.3, TextSize = 13, Font = Enum.Font.GothamBold}, bb)
                o = {hl = hl, bb = bb, lbl = lbl}
                espObjs[p] = o
            end
            if o then
                o.hl.FillColor, o.hl.OutlineColor, o.lbl.TextColor3 = T.ACC, T.ACC, T.ACC
                if r and myr then
                    o.lbl.Text = p.DisplayName .. " [" .. math.floor((r.Position - myr.Position).Magnitude) .. "m]"
                end
            end
        end
    end
    for p, o in pairs(espObjs) do
        if not p.Parent then
            destroyEsp(o)
            espObjs[p] = nil
        end
    end
end

-- ===== Teleport & Spectate =====
local tpIndex = 1
local specPlayer
local specSet
local function others()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then table.insert(t, p) end
    end
    table.sort(t, function(a, b) return a.Name:lower() < b.Name:lower() end)
    return t
end
local function stopSpectate()
    local cam, h = workspace.CurrentCamera, hum()
    if cam and h then cam.CameraSubject = h end
end

-- ===== Menu: MOVE =====
toggle("MOVE", "Infinite Jump", function(v) S.Jump = v end)
toggle("MOVE", "No Clip", function(v) S.Noclip = v if not v then restoreCollide() end end)
toggle("MOVE", "Speed Modifier", function(v) S.Speed = v applySpeed() end)
slider("MOVE", "Walk Speed", 16, 200, S.Value, function(v) S.Value = v if S.Speed then applySpeed() end end)
toggle("MOVE", "Jump Power", function(v) S.Jp = v applyJump(v) end)
slider("MOVE", "Jump Value", 50, 350, S.JpVal, function(v) S.JpVal = v if S.Jp then applyJump(true) end end)
toggle("MOVE", "Fly", function(v)
    S.Fly = v
    upBtn.Visible, downBtn.Visible = v, v
    if v then startFly() else stopFly() end
end)
slider("MOVE", "Fly Speed", 10, 200, S.FlySpeed, function(v) S.FlySpeed = v end)

-- ===== Menu: SELF =====
toggle("SELF", "Invisible", function(v) S.Invis = v setInvisible(v) end)
toggle("SELF", "Infinite Health", function(v) S.God = v if not v then restoreHealth() end end)
toggle("SELF", "Anti AFK", function(v) S.Afk = v end)
local fovInit = true
slider("SELF", "FOV", 30, 120, S.Fov, function(v)
    S.Fov = v
    if not fovInit then S.FovOn = true end
end)
fovInit = false
toggle("SELF", "FPS & Ping HUD", function(v) S.Hud = v hud.Visible = v end)

-- ===== Menu: PLAYERS =====
local tpCell = cell("PLAYERS")
local tpName = text(tpCell, "(tidak ada pemain)", 13, UDim2.new(0,44,0,0), UDim2.new(1,-88,1,0), "TXT", Enum.Font.GothamBold, Enum.TextXAlignment.Center)
tpName.TextTruncate = Enum.TextTruncate.AtEnd
local function arrow(t, pos)
    local b = new("TextButton", {Size = UDim2.new(0,30,0,28), Position = pos, Text = t, TextSize = 14, Font = Enum.Font.GothamBold, AutoButtonColor = false}, tpCell)
    paint(b, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
    round(b, 6, "ACC", 1)
    return b
end
local prevB, nextB = arrow("◀", UDim2.new(0,8,0.5,-14)), arrow("▶", UDim2.new(1,-38,0.5,-14))
local function refreshTp()
    local list = others()
    if #list == 0 then tpName.Text = "(tidak ada pemain)" return end
    tpIndex = ((tpIndex - 1) % #list) + 1
    tpName.Text = list[tpIndex].DisplayName
end
local function onPick()
    refreshTp()
    if S.Spec then specPlayer = others()[tpIndex] end
end
prevB.MouseButton1Click:Connect(function() tpIndex = tpIndex - 1 onPick() end)
nextB.MouseButton1Click:Connect(function() tpIndex = tpIndex + 1 onPick() end)
button("PLAYERS", "TELEPORT", function()
    local p = others()[tpIndex]
    local myr = root()
    local tr = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if myr and tr then myr.CFrame = tr.CFrame * CFrame.new(0, 0, 3) end
end)
refreshTp()
bind(Players.PlayerAdded, refreshTp)
bind(Players.PlayerRemoving, function() task.defer(refreshTp) end)

toggle("PLAYERS", "ESP Pemain", function(v)
    S.Esp = v
    if v then
        espFolder = new("Folder", {Name = "ApipEsp"}, gui.Parent)
        updateEsp()
    else
        clearEsp()
    end
end)
specSet = toggle("PLAYERS", "Spectate", function(v)
    S.Spec = v
    if v then
        specPlayer = others()[tpIndex]
    else
        specPlayer = nil
        stopSpectate()
    end
end)

-- ===== Menu: SERVER =====
button("SERVER", "Rejoin", function(b)
    b.Text = "Rejoining..."
    rejoin()
end)
local hopping = false
button("SERVER", "Server Hop", function(b)
    if hopping then return end
    hopping = true
    b.Text = "Mencari server..."
    task.spawn(function()
        if not serverHop() then
            b.Text = "Tidak ada server"
            task.wait(2)
            b.Text = "Server Hop"
        end
        hopping = false
    end)
end)

-- ===== Menu: SETTINGS (tema) =====
local themeBtns = {}
for _, name in ipairs({"Gold", "Silver", "Black & White"}) do
    local label = (name == "Gold") and "Gold (Default)" or name
    themeBtns[name] = {b = button("SETTINGS", label, function() applyTheme(name) end), label = label}
end
local infoCell = cell("SETTINGS")
local infoLbl = text(infoCell, "", 13, UDim2.new(0,0,0,0), UDim2.new(1,0,1,0), "ACC", Enum.Font.GothamBold, Enum.TextXAlignment.Center)
table.insert(refreshers, function()
    for name, d in pairs(themeBtns) do
        local sel = (name == themeName)
        d.b.BackgroundColor3 = sel and T.ACC or T.PNL
        d.b.TextColor3 = sel and T.BG or T.ACC
        d.b.Text = (sel and "✓  " or "") .. d.label
    end
    infoLbl.Text = "Tema: " .. themeName
end)

-- Ikon bulat untuk buka/tutup menu (bisa digeser)
local icon = new("TextButton", {Size = UDim2.new(0,46,0,46), Position = UDim2.new(0,16,0.5,-23), Text = "❀",
    TextSize = 24, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 10}, gui)
paint(icon, {BackgroundColor3 = "BG", TextColor3 = "ACC"})
round(icon, 23, "ACC", 2)
local iDrag, iStart, iPos, iMoved = false, nil, nil, false
icon.InputBegan:Connect(function(i)
    if isPress(i) then iDrag, iStart, iPos, iMoved = true, i.Position, icon.Position, false end
end)

-- Input global
local function keyUpdate(i, state)
    local k = i.KeyCode
    if k == Enum.KeyCode.Space or k == Enum.KeyCode.E then keys.up = state
    elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.LeftControl then keys.down = state end
end

local dragging, dStart, dPos = false
title.InputBegan:Connect(function(i) if isPress(i) then dragging, dStart, dPos = true, i.Position, main.Position end end)

bind(UIS.InputBegan, function(i, gpe) if not gpe then keyUpdate(i, true) end end)
bind(UIS.InputChanged, function(i)
    if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
    if active then active(i) end
    if dragging then
        local d = i.Position - dStart
        main.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset + d.X, dPos.Y.Scale, dPos.Y.Offset + d.Y)
    end
    if iDrag then
        local d = i.Position - iStart
        if d.Magnitude > 6 then iMoved = true end
        if iMoved then icon.Position = UDim2.new(iPos.X.Scale, iPos.X.Offset + d.X, iPos.Y.Scale, iPos.Y.Offset + d.Y) end
    end
end)
bind(UIS.InputEnded, function(i)
    keyUpdate(i, false)
    if isPress(i) then
        active, dragging = nil, false
        if activePage then activePage.ScrollingEnabled = true activePage = nil end
        if iDrag then
            iDrag = false
            if not iMoved then main.Visible = not main.Visible end
        end
    end
    for k, v in pairs(held) do if v == i then held[k] = nil end end
end)
bind(UIS.JumpRequest, function()
    local h = hum()
    if S.Jump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)
bind(RS.Stepped, function()
    if not S.Noclip then return end
    local c = lp.Character
    if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            p.CanCollide = false
            ncTouched[p] = true
        end
    end
end)
bind(RS.RenderStepped, function()
    if S.FovOn then
        local cam = workspace.CurrentCamera
        if cam and cam.FieldOfView ~= S.Fov then cam.FieldOfView = S.Fov end
    end
end)

local espT, hudT, hudF = 0, 0, 0
bind(RS.Heartbeat, function(dt)
    -- ESP
    if S.Esp then
        espT = espT + dt
        if espT >= 0.25 then
            espT = 0
            updateEsp()
        end
    end
    -- FPS & Ping HUD
    hudT, hudF = hudT + dt, hudF + 1
    if hudT >= 0.5 then
        if S.Hud then
            hudLbl.Text = "FPS " .. math.floor(hudF / hudT + 0.5) .. "  •  Ping " .. getPing() .. " ms"
        end
        hudT, hudF = 0, 0
    end
    -- Spectate
    if S.Spec then
        local cam = workspace.CurrentCamera
        local th = specPlayer and specPlayer.Character and specPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not specPlayer or not specPlayer.Parent then
            specSet(false)
        elseif cam and th and cam.CameraSubject ~= th then
            cam.CameraSubject = th
        end
    end
    local h = hum()
    if not h then return end
    if S.Speed and h.WalkSpeed ~= S.Value then h.WalkSpeed = S.Value end
    if S.Jp then
        if not h.UseJumpPower then h.UseJumpPower = true end
        if h.JumpPower ~= S.JpVal then h.JumpPower = S.JpVal end
    end
    if S.God then
        if h.MaxHealth < 1e9 then origMax = h.MaxHealth h.MaxHealth = 1e9 end
        if h.Health < h.MaxHealth then h.Health = h.MaxHealth end
    end
    if S.Fly then
        local r, cam = root(), workspace.CurrentCamera
        if not r or not cam then return end
        if not flyBV or flyBV.Parent ~= r then startFly() end
        local rel = cam.CFrame:VectorToObjectSpace(h.MoveDirection)
        local vert = ((keys.up or held.up) and 1 or 0) - ((keys.down or held.down) and 1 or 0)
        local dir = cam.CFrame.LookVector * (-rel.Z) + cam.CFrame.RightVector * rel.X + Vector3.new(0, vert, 0)
        flyBV.Velocity = dir * S.FlySpeed
        flyBG.CFrame = cam.CFrame
    end
end)
bind(lp.CharacterAdded, function()
    if S.Invis then task.wait(1) setInvisible(true) end
end)
bind(lp.Idled, function()
    if S.Afk then
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end
end)

-- Minimize & close
local mini = false
minBtn.MouseButton1Click:Connect(function()
    mini = not mini
    content.Visible = not mini
    TS:Create(main, TweenInfo.new(0.2), {Size = UDim2.new(0, W, 0, mini and TITLE_H or H)}):Play()
end)
closeBtn.MouseButton1Click:Connect(function()
    for _, s in ipairs(setters) do s(false) end
    S.FovOn = false
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = origFov end
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
end)

applyTheme("Gold")
