-- ApipHub v2: tampilan horizontal (Elegant Black & Gold + bunga)
local Players, UIS, TS, RS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("RunService")
local TeleportService, HttpService, VU = game:GetService("TeleportService"), game:GetService("HttpService"), game:GetService("VirtualUser")
local lp = Players.LocalPlayer

local GOLD, BLACK, DARK, GREY, WHITE = Color3.fromRGB(212,175,55), Color3.fromRGB(14,14,14), Color3.fromRGB(28,28,28), Color3.fromRGB(70,70,70), Color3.fromRGB(235,235,235)
local DEF_SPEED = 16
local origFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local S = {Jump = false, Speed = false, Value = 50, Noclip = false, Fly = false, FlySpeed = 60, Invis = false, God = false,
    Esp = false, Afk = false, Fov = math.clamp(math.floor(origFov + 0.5), 30, 120), FovOn = false}

-- Helper
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r, sc, th)
    new("UICorner", {CornerRadius = UDim.new(0, r)}, o)
    if sc then new("UIStroke", {Color = sc, Thickness = th or 1}, o) end
end
local function text(parent, t, size, pos, sz, color, font, align)
    return new("TextLabel", {BackgroundTransparency = 1, Text = t, TextSize = size, Position = pos, Size = sz,
        TextColor3 = color or WHITE, Font = font or Enum.Font.GothamMedium, TextXAlignment = align or Enum.TextXAlignment.Left}, parent)
end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

local conns = {}
local function bind(sig, fn) table.insert(conns, sig:Connect(fn)) end

-- Fitur: Speed
local function applySpeed()
    local h = hum()
    if h then h.WalkSpeed = S.Speed and S.Value or DEF_SPEED end
end

-- Fitur: Fly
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

-- Fitur: Invisible (lokal/client-side)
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

-- Fitur: Infinite Health (lokal/client-side)
local origMax = 100
local function restoreHealth()
    local h = hum()
    if h then h.MaxHealth = origMax h.Health = origMax end
end

-- Fitur: No Clip
local ncTouched = setmetatable({}, {__mode = "k"})
local function restoreCollide()
    for p in pairs(ncTouched) do
        if p.Parent then p.CanCollide = true end
        ncTouched[p] = nil
    end
end

-- Fitur: Rejoin & Server Hop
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

-- GUI
local gui = new("ScreenGui", {Name = "ApipHub", ResetOnSpawn = false})
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) or not gui.Parent then
    gui.Parent = lp:WaitForChild("PlayerGui")
end

local W, H, TITLE_H = 520, 262, 40
local main = new("Frame", {Size = UDim2.new(0,W,0,H), Position = UDim2.new(0.5,-W/2,0.5,-H/2), BackgroundColor3 = BLACK, BorderSizePixel = 0, Active = true}, gui)
round(main, 12, GOLD, 1.5)

local title = new("Frame", {Size = UDim2.new(1,0,0,TITLE_H), BackgroundColor3 = DARK, BorderSizePixel = 0}, main)
round(title, 12)
text(title, "❀  APIP HUB", 16, UDim2.new(0,14,0,0), UDim2.new(1,-90,1,0), GOLD, Enum.Font.GothamBold)

local function tbtn(t, x)
    local b = new("TextButton", {Size = UDim2.new(0,26,0,26), Position = UDim2.new(1,x,0,7), BackgroundColor3 = BLACK, Text = t,
        TextColor3 = GOLD, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false}, title)
    round(b, 6, GOLD, 1)
    return b
end
local minBtn, closeBtn = tbtn("–", -62), tbtn("×", -32)

local content = new("Frame", {Position = UDim2.new(0,0,0,TITLE_H), Size = UDim2.new(1,0,1,-TITLE_H), BackgroundTransparency = 1, ClipsDescendants = true}, main)
-- Motif bunga (dekorasi transparan)
text(content, "❀", 120, UDim2.new(1,-120,1,-125), UDim2.new(0,120,0,120), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.88
text(content, "✿", 70, UDim2.new(0,-15,0,-10), UDim2.new(0,80,0,80), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.9
text(content, "❁  ✿  ❀  ✿  ❁", 13, UDim2.new(0,0,1,-22), UDim2.new(1,0,0,20), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

-- Tab horizontal + halaman
local tabBar = new("Frame", {Position = UDim2.new(0,12,0,6), Size = UDim2.new(1,-24,0,28), BackgroundTransparency = 1}, content)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, tabBar)
local pagesHolder = new("Frame", {Position = UDim2.new(0,12,0,42), Size = UDim2.new(1,-24,1,-66), BackgroundTransparency = 1}, content)

local pages, tabBtns = {}, {}
local TABS = {"MOVE", "SELF", "PLAYERS", "SERVER"}
local function showTab(name)
    for n, pg in pairs(pages) do pg.Visible = (n == name) end
    for n, b in pairs(tabBtns) do
        local on = (n == name)
        b.BackgroundColor3 = on and GOLD or DARK
        b.TextColor3 = on and BLACK or GOLD
    end
end
for idx, name in ipairs(TABS) do
    local b = new("TextButton", {Size = UDim2.new(1/#TABS, -(#TABS - 1) * 6 / #TABS, 1, 0), BackgroundColor3 = DARK, Text = name,
        TextColor3 = GOLD, TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false, LayoutOrder = idx}, tabBar)
    round(b, 8, GOLD, 1)
    tabBtns[name] = b
    local pg = new("ScrollingFrame", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, pagesHolder)
    new("UIGridLayout", {CellSize = UDim2.new(0.5,-6,0,46), CellPadding = UDim2.new(0,8,0,8), SortOrder = Enum.SortOrder.LayoutOrder}, pg)
    pages[name] = pg
    b.MouseButton1Click:Connect(function() showTab(name) end)
end

local order = 0
local function nextOrder() order = order + 1 return order end
local function cell(page)
    local c = new("Frame", {BackgroundColor3 = DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    round(c, 8)
    return c
end

local setters = {}
local function toggle(page, name, cb)
    local row = cell(page)
    text(row, name, 14, UDim2.new(0,12,0,0), UDim2.new(1,-70,1,0))
    local track = new("TextButton", {Size = UDim2.new(0,42,0,22), Position = UDim2.new(1,-54,0.5,-11), Text = "", AutoButtonColor = false, BackgroundColor3 = GREY}, row)
    round(track, 11)
    local knob = new("Frame", {Size = UDim2.new(0,16,0,16), Position = UDim2.new(0,3,0.5,-8), BackgroundColor3 = BLACK}, track)
    round(knob, 8)
    local on = false
    local function set(v)
        on = v
        TS:Create(track, TweenInfo.new(0.2), {BackgroundColor3 = on and GOLD or GREY}):Play()
        TS:Create(knob, TweenInfo.new(0.2), {Position = on and UDim2.new(1,-19,0.5,-8) or UDim2.new(0,3,0.5,-8)}):Play()
        cb(on)
    end
    track.MouseButton1Click:Connect(function() set(not on) end)
    table.insert(setters, set)
end

local active, activePage
local function slider(page, name, min, max, default, cb)
    local pg = pages[page]
    local row = cell(page)
    text(row, name, 13, UDim2.new(0,12,0,4), UDim2.new(0.5,0,0,20))
    local val = text(row, tostring(default), 13, UDim2.new(0.5,0,0,4), UDim2.new(0.5,-12,0,20), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local bar = new("Frame", {Position = UDim2.new(0,12,0,32), Size = UDim2.new(1,-24,0,8), BackgroundColor3 = GREY, BorderSizePixel = 0}, row)
    round(bar, 4)
    local fill = new("Frame", {BackgroundColor3 = GOLD, BorderSizePixel = 0}, bar)
    round(fill, 4)
    local handle = new("Frame", {Size = UDim2.new(0,16,0,16), AnchorPoint = Vector2.new(0.5,0.5), BackgroundColor3 = GOLD}, bar)
    round(handle, 8, BLACK, 2)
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
    local b = new("TextButton", {BackgroundColor3 = DARK, BackgroundTransparency = 0.1, Text = label, TextColor3 = GOLD, TextSize = 14,
        Font = Enum.Font.GothamBold, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = nextOrder()}, pages[page])
    round(b, 8, GOLD, 1)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

-- Tombol naik/turun untuk Fly (muncul saat Fly aktif, cocok untuk HP)
local held, keys = {}, {}
local function flyBtn(t, y, key)
    local b = new("TextButton", {Size = UDim2.new(0,48,0,48), Position = UDim2.new(1,-64,0.5,y), BackgroundColor3 = BLACK, Text = t,
        TextColor3 = GOLD, TextSize = 22, Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false}, gui)
    round(b, 24, GOLD, 1.5)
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
                local hl = new("Highlight", {Adornee = c, FillColor = GOLD, FillTransparency = 0.6, OutlineColor = GOLD,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espFolder)
                local bb = new("BillboardGui", {Adornee = r, Size = UDim2.new(0,140,0,28), StudsOffset = Vector3.new(0,3.5,0), AlwaysOnTop = true}, espFolder)
                local lbl = new("TextLabel", {Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = GOLD,
                    TextStrokeTransparency = 0.3, TextSize = 13, Font = Enum.Font.GothamBold}, bb)
                o = {hl = hl, bb = bb, lbl = lbl}
                espObjs[p] = o
            end
            if o and r and myr then
                o.lbl.Text = p.DisplayName .. " [" .. math.floor((r.Position - myr.Position).Magnitude) .. "m]"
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

-- ===== Teleport ke pemain =====
local tpIndex = 1
local function others()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then table.insert(t, p) end
    end
    table.sort(t, function(a, b) return a.Name:lower() < b.Name:lower() end)
    return t
end

-- ===== Menu: MOVE =====
toggle("MOVE", "Infinite Jump", function(v) S.Jump = v end)
toggle("MOVE", "No Clip", function(v) S.Noclip = v if not v then restoreCollide() end end)
toggle("MOVE", "Speed Modifier", function(v) S.Speed = v applySpeed() end)
slider("MOVE", "Walk Speed", 16, 200, S.Value, function(v) S.Value = v if S.Speed then applySpeed() end end)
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

-- ===== Menu: PLAYERS =====
local tpCell = cell("PLAYERS")
local tpName = text(tpCell, "(tidak ada pemain)", 13, UDim2.new(0,44,0,0), UDim2.new(1,-88,1,0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
tpName.TextTruncate = Enum.TextTruncate.AtEnd
local function arrow(t, pos)
    local b = new("TextButton", {Size = UDim2.new(0,30,0,28), Position = pos, BackgroundColor3 = BLACK, Text = t, TextColor3 = GOLD,
        TextSize = 14, Font = Enum.Font.GothamBold, AutoButtonColor = false}, tpCell)
    round(b, 6, GOLD, 1)
    return b
end
local prevB, nextB = arrow("◀", UDim2.new(0,8,0.5,-14)), arrow("▶", UDim2.new(1,-38,0.5,-14))
local function refreshTp()
    local list = others()
    if #list == 0 then tpName.Text = "(tidak ada pemain)" return end
    tpIndex = ((tpIndex - 1) % #list) + 1
    tpName.Text = list[tpIndex].DisplayName
end
prevB.MouseButton1Click:Connect(function() tpIndex = tpIndex - 1 refreshTp() end)
nextB.MouseButton1Click:Connect(function() tpIndex = tpIndex + 1 refreshTp() end)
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

showTab("MOVE")

-- Ikon bulat untuk buka/tutup menu (bisa digeser)
local icon = new("TextButton", {Size = UDim2.new(0,46,0,46), Position = UDim2.new(0,16,0.5,-23), BackgroundColor3 = BLACK, Text = "❀",
    TextColor3 = GOLD, TextSize = 24, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 10}, gui)
round(icon, 23, GOLD, 2)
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
local espT = 0
bind(RS.Heartbeat, function(dt)
    if S.Esp then
        espT = espT + dt
        if espT >= 0.25 then
            espT = 0
            updateEsp()
        end
    end
    local h = hum()
    if not h then return end
    if S.Speed and h.WalkSpeed ~= S.Value then h.WalkSpeed = S.Value end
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
