-- ApipHub: Infinite Jump, Speed, No Clip, Fly, Invisible, Infinite Health
-- Tema: Elegant Black & Gold dengan motif bunga
local Players, UIS, TS, RS = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("RunService")
local lp = Players.LocalPlayer

local GOLD, BLACK, DARK, GREY, WHITE = Color3.fromRGB(212,175,55), Color3.fromRGB(14,14,14), Color3.fromRGB(28,28,28), Color3.fromRGB(70,70,70), Color3.fromRGB(235,235,235)
local DEF_SPEED = 16
local S = {Jump = false, Speed = false, Value = 50, Noclip = false, Fly = false, FlySpeed = 60, Invis = false, God = false}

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

-- GUI
local gui = new("ScreenGui", {Name = "ApipHub", ResetOnSpawn = false})
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) or not gui.Parent then
    gui.Parent = lp:WaitForChild("PlayerGui")
end

local FULL_H, MINI_H = 380, 40
local main = new("Frame", {Size = UDim2.new(0,300,0,FULL_H), Position = UDim2.new(0.5,-150,0.5,-190), BackgroundColor3 = BLACK, BorderSizePixel = 0, Active = true}, gui)
round(main, 12, GOLD, 1.5)

local title = new("Frame", {Size = UDim2.new(1,0,0,MINI_H), BackgroundColor3 = DARK, BorderSizePixel = 0}, main)
round(title, 12)
text(title, "❀  APIP HUB", 16, UDim2.new(0,14,0,0), UDim2.new(1,-90,1,0), GOLD, Enum.Font.GothamBold)

local function tbtn(t, x)
    local b = new("TextButton", {Size = UDim2.new(0,26,0,26), Position = UDim2.new(1,x,0,7), BackgroundColor3 = BLACK, Text = t,
        TextColor3 = GOLD, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false}, title)
    round(b, 6, GOLD, 1)
    return b
end
local minBtn, closeBtn = tbtn("–", -62), tbtn("×", -32)

local content = new("Frame", {Position = UDim2.new(0,0,0,MINI_H), Size = UDim2.new(1,0,1,-MINI_H), BackgroundTransparency = 1, ClipsDescendants = true}, main)
-- Motif bunga (dekorasi transparan)
text(content, "❀", 120, UDim2.new(1,-120,1,-130), UDim2.new(0,120,0,120), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.88
text(content, "✿", 70, UDim2.new(0,-15,0,-10), UDim2.new(0,80,0,80), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center).TextTransparency = 0.9
text(content, "❁  ✿  ❀  ✿  ❁", 13, UDim2.new(0,0,1,-22), UDim2.new(1,0,0,20), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center)

local scroll = new("ScrollingFrame", {Size = UDim2.new(1,0,1,-24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, content)
new("UIListLayout", {Padding = UDim.new(0,8), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
new("UIPadding", {PaddingLeft = UDim.new(0,12), PaddingRight = UDim.new(0,14), PaddingTop = UDim.new(0,8), PaddingBottom = UDim.new(0,8)}, scroll)

local order = 0
local function nextOrder() order = order + 1 return order end

local function header(t)
    new("TextLabel", {Size = UDim2.new(1,0,0,20), BackgroundTransparency = 1, Text = "✿  " .. t .. "  ✿", TextColor3 = GOLD,
        TextSize = 12, Font = Enum.Font.GothamBold, LayoutOrder = nextOrder()}, scroll)
end

local setters = {}
local function toggle(name, cb)
    local row = new("Frame", {Size = UDim2.new(1,0,0,38), BackgroundColor3 = DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, scroll)
    round(row, 8)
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

local active -- fungsi slider yang sedang digeser
local function slider(name, min, max, default, cb)
    local row = new("Frame", {Size = UDim2.new(1,0,0,58), BackgroundColor3 = DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, scroll)
    round(row, 8)
    text(row, name, 13, UDim2.new(0,12,0,6), UDim2.new(0.5,0,0,20))
    local val = text(row, tostring(default), 13, UDim2.new(0.5,0,0,6), UDim2.new(0.5,-12,0,20), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    local bar = new("Frame", {Position = UDim2.new(0,12,0,38), Size = UDim2.new(1,-24,0,8), BackgroundColor3 = GREY, BorderSizePixel = 0}, row)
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
            active = fromInput
            scroll.ScrollingEnabled = false
            fromInput(i)
        end
    end)
    setAlpha((default - min) / (max - min))
end

-- Menu
header("MOVEMENT")
toggle("Infinite Jump", function(v) S.Jump = v end)
toggle("Speed Modifier", function(v) S.Speed = v applySpeed() end)
slider("Walk Speed", 16, 200, S.Value, function(v) S.Value = v if S.Speed then applySpeed() end end)
toggle("No Clip", function(v) S.Noclip = v if not v then restoreCollide() end end)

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

header("FLY")
toggle("Fly", function(v)
    S.Fly = v
    upBtn.Visible, downBtn.Visible = v, v
    if v then startFly() else stopFly() end
end)
slider("Fly Speed", 10, 200, S.FlySpeed, function(v) S.FlySpeed = v end)

header("PLAYER")
toggle("Invisible", function(v) S.Invis = v setInvisible(v) end)
toggle("Infinite Health", function(v) S.God = v if not v then restoreHealth() end end)

-- Input global
local function keyUpdate(i, state)
    local k = i.KeyCode
    if k == Enum.KeyCode.Space or k == Enum.KeyCode.E then keys.up = state
    elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.LeftControl then keys.down = state end
end

local dragging, dStart, dPos = false
title.InputBegan:Connect(function(i) if isPress(i) then dragging, dStart, dPos = true, i.Position, main.Position end end)

local conns = {
    UIS.InputBegan:Connect(function(i, gpe) if not gpe then keyUpdate(i, true) end end),
    UIS.InputChanged:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if active then active(i) end
        if dragging then
            local d = i.Position - dStart
            main.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset + d.X, dPos.Y.Scale, dPos.Y.Offset + d.Y)
        end
    end),
    UIS.InputEnded:Connect(function(i)
        keyUpdate(i, false)
        if isPress(i) then
            active, dragging = nil, false
            scroll.ScrollingEnabled = true
        end
        for k, v in pairs(held) do if v == i then held[k] = nil end end
    end),
    UIS.JumpRequest:Connect(function()
        local h = hum()
        if S.Jump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end),
    RS.Stepped:Connect(function()
        if not S.Noclip then return end
        local c = lp.Character
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                p.CanCollide = false
                ncTouched[p] = true
            end
        end
    end),
    RS.Heartbeat:Connect(function()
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
    end),
    lp.CharacterAdded:Connect(function()
        if S.Invis then task.wait(1) setInvisible(true) end
    end),
}

-- Minimize & close
local mini = false
minBtn.MouseButton1Click:Connect(function()
    mini = not mini
    content.Visible = not mini
    TS:Create(main, TweenInfo.new(0.2), {Size = UDim2.new(0, 300, 0, mini and MINI_H or FULL_H)}):Play()
end)
closeBtn.MouseButton1Click:Connect(function()
    for _, s in ipairs(setters) do s(false) end
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
end)
