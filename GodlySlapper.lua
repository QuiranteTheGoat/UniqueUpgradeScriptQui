-- GodlySlapper.lua
-- Standalone: its own menu, nothing downloaded. Tap the Q button to open or close it.
-- The menu opens in any game. The slapper features only work in Guess the Slapper.
if not game:IsLoaded() then game.Loaded:Wait() end
local isSlapper = game.PlaceId == 106683702021527

local env = (getgenv and getgenv()) or _G
local KEY = "SN_GodSlapper" -- same key as older versions, so they stop
local run = (env[KEY] or 0) + 1
env[KEY] = run
local stopAt = env.SNStop or 0
local function alive() return env[KEY] == run and (env.SNStop or 0) == stopAt end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local rs = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local ev, arenas -- set further down, only in Guess the Slapper

local PERFECT_WAIT = 4
local flags, power = {}, 100
local status, ghost
local picked = {} -- locked style chosen for on-screen preview

local function say(text)
    print("[SN]", text)
    if status then status.Text = text end
end

local function find(name)
    for _, gui in ipairs(lp.PlayerGui:GetChildren()) do
        local found = gui:FindFirstChild(name)
        if found then return found end
    end
end

-- Menu ---------------------------------------------------------------
if env.FSG_UI then pcall(function() env.FSG_UI:Destroy() end) end
local screen = Instance.new("ScreenGui")
screen.Name = "GodlySlapperUI"
screen.ResetOnSpawn = false
screen.DisplayOrder = 50
if not pcall(function() screen.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
    screen.Parent = lp.PlayerGui
end
env.FSG_UI = screen

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

-- look: color and transparency, changed in the Menu tab
local theme, fade = Color3.fromRGB(90, 100, 160), 0
local themed, toggled = {}, {} -- every button, and which ones are switched ON
local ON_COLOR = Color3.fromRGB(40, 140, 80)
local function shade(amount) return theme:Lerp(Color3.new(0, 0, 0), amount) end

local function button(parent, text, pos, size, onClick)
    local b = make("TextButton", { Text = text, Position = pos or UDim2.new(), Size = size or UDim2.new(1, -8, 0, 30),
        BackgroundColor3 = shade(0.35), BackgroundTransparency = fade, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium,
        TextSize = 14, BorderSizePixel = 0 }, parent)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
    themed[#themed + 1] = b
    if onClick then b.Activated:Connect(function() onClick(b) end) end
    return b
end

local main = make("Frame", { Size = UDim2.fromOffset(300, 290), Position = UDim2.new(0.5, -150, 0.5, -145),
    BackgroundColor3 = shade(0.7), BorderSizePixel = 0, ClipsDescendants = true, Visible = false }, screen)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, main)
local title = make("TextLabel", { Text = "  GodlySlapper", Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
    TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 15, Active = true,
    TextXAlignment = Enum.TextXAlignment.Left }, main)

button(main, "-", UDim2.new(1, -62, 0, 3), UDim2.fromOffset(28, 24), function()
    main.Visible = false -- tap Q to bring it back
end)
button(main, "X", UDim2.new(1, -31, 0, 3), UDim2.fromOffset(28, 24), function()
    env[KEY] = run + 1 -- stops every feature
    if ghost then ghost:Destroy() end
    screen:Destroy()
end)

local logo = make("TextButton", { Text = "Q", Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 12, 0.4, 0),
    BackgroundColor3 = theme, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 26,
    BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 10 }, screen)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, logo)
make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, logo)

-- drag with mouse or finger; a tap that did not move counts as a click
local function draggable(handle, target, onTap)
    local drag, dragStart, startPos
    local moved = false
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, dragStart, moved = i, i.Position, false
            startPos = target.AbsolutePosition - screen.AbsolutePosition
        end
    end)
    local changed = UIS.InputChanged:Connect(function(i)
        if not drag or (i ~= drag and i.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
        local d = i.Position - dragStart
        if not moved and Vector2.new(d.X, d.Y).Magnitude < 8 then return end
        moved = true
        local max = screen.AbsoluteSize - target.AbsoluteSize
        target.Position = UDim2.fromOffset(math.clamp(startPos.X + d.X, 0, math.max(max.X, 0)),
            math.clamp(startPos.Y + d.Y, 0, math.max(max.Y, 0)))
    end)
    local ended = UIS.InputEnded:Connect(function(i)
        if i == drag or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
    end)
    screen.Destroying:Connect(function() changed:Disconnect() ended:Disconnect() end)
    if onTap then
        handle.Activated:Connect(function() if not moved then onTap() end end)
    end
end
draggable(title, main)
draggable(logo, logo, function() main.Visible = not main.Visible end)

local pages = {}
local function page(name, index)
    local p = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 66), Size = UDim2.new(1, -16, 1, -90),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, Visible = index == 1,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, main)
    make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, p)
    pages[#pages + 1] = p
    button(main, name, UDim2.fromOffset(8 + (index - 1) * 72, 33), UDim2.fromOffset(68, 28), function()
        for _, other in ipairs(pages) do other.Visible = other == p end
    end)
    return p
end
status = make("TextLabel", { Position = UDim2.new(0, 8, 1, -22), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(150, 220, 160), Font = Enum.Font.Gotham, TextSize = 12, Text = "ready" }, main)

local setters = {}
local function toggle(parent, key, name)
    local b
    local function set(on)
        flags[key] = on
        b.Text = name .. (on and ":  ON" or ":  OFF")
        toggled[b] = on or nil
        b.BackgroundColor3 = on and ON_COLOR or shade(0.35)
    end
    b = button(parent, name, nil, nil, function() set(not flags[key]) end)
    set(false)
    setters[key] = set
end

local play, arenaPage, stylePage
if isSlapper then
    play, arenaPage, stylePage = page("Play", 1), page("Arena", 2), page("Styles", 3)
end
local menuPage = page("Menu", isSlapper and 4 or 1)

local function applyLook()
    main.BackgroundColor3, main.BackgroundTransparency = shade(0.7), fade
    logo.BackgroundColor3, logo.BackgroundTransparency = theme, math.min(fade, 0.6)
    for _, b in ipairs(themed) do
        if b.BackgroundTransparency < 1 then -- headers stay invisible
            b.BackgroundColor3 = toggled[b] and ON_COLOR or shade(0.35)
            b.BackgroundTransparency = fade
        end
    end
end

local function header(text)
    button(menuPage, text).BackgroundTransparency = 1
end
local function row(height, cell)
    local f = make("Frame", { Size = UDim2.new(1, -8, 0, height), BackgroundTransparency = 1 }, menuPage)
    make("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }, f)
    return f
end

header("- Color -")
local swatches = row(65, UDim2.fromOffset(62, 30))
for i, c in ipairs({ { 90, 100, 160 }, { 220, 60, 60 }, { 240, 140, 30 }, { 230, 200, 40 },
    { 50, 180, 90 }, { 40, 150, 230 }, { 160, 80, 220 }, { 230, 80, 160 } }) do
    local color = Color3.fromRGB(c[1], c[2], c[3])
    local s = make("TextButton", { Text = "", BackgroundColor3 = color, BorderSizePixel = 0, LayoutOrder = i }, swatches)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, s)
    s.Activated:Connect(function() theme = color applyLook() end)
end
header("- Transparency -")
local levels = row(30, UDim2.fromOffset(48, 30))
for i, percent in ipairs({ 0, 20, 40, 60, 80 }) do
    button(levels, percent .. "%", nil, nil, function() fade = percent / 100 applyLook() end).LayoutOrder = i
end

if not isSlapper then
    main.Visible = true
    say("menu only: features need Guess the Slapper")
    return
end
ev = rs:WaitForChild("events")
arenas = workspace:WaitForChild("arenas")

toggle(play, "all", "Auto play all")
toggle(play, "perfect", "Auto perfect slap (4s)")
toggle(play, "slap", "Auto slap")
button(play, "Slap meter: 100%", nil, nil, function(b)
    power = power > 50 and power - 10 or 100
    b.Text = "Slap meter: " .. power .. "%"
end)
toggle(play, "tap", "Auto tap SLAP")
toggle(play, "dodge", "Auto dodge")
toggle(play, "fast", "Auto fast dodge")
toggle(play, "guess", "Auto guess")

-- Style preview: a copy of you that exists only on your screen -------
local function preview(folder, animName)
    if ghost then ghost:Destroy() ghost = nil end
    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local anim = rs:FindFirstChild(folder) and rs[folder]:FindFirstChild(animName)
    if not (hrp and anim) then say("can't preview that one") return end
    local was = char.Archivable
    char.Archivable = true
    local copy = char:Clone()
    char.Archivable = was
    copy.Name = "StylePreview"
    for _, d in ipairs(copy:GetDescendants()) do
        if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Animator") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.CanCollide, d.CanTouch, d.CanQuery, d.Anchored = false, false, false, false
        end
    end
    local root, hum = copy:FindFirstChild("HumanoidRootPart"), copy:FindFirstChildOfClass("Humanoid")
    if not (root and hum) then copy:Destroy() return end
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    root.Anchored = true
    copy:PivotTo(hrp.CFrame * CFrame.new(4, 0, -6) * CFrame.Angles(0, math.pi, 0))
    copy.Parent = workspace
    ghost = copy
    local track = make("Animator", {}, hum):LoadAnimation(anim)
    track.Priority = Enum.AnimationPriority.Action
    track.Looped = true
    track:Play()
    task.delay(5, function()
        if ghost == copy then copy:Destroy() ghost = nil end
    end)
end

local function styleGroup(header, getName, equipName, folder, list)
    button(stylePage, header).BackgroundTransparency = 1
    local buttons, owned = {}, {}
    local function refresh()
        local ok, result = pcall(function() return ev[getName]:InvokeServer() end)
        if ok and type(result) == "table" then owned = result end
        for _, item in ipairs(list) do
            local key, name = item[1], item[2]
            local tag = owned[key] == true and "  [equipped]" or owned[key] == false and "  [tap to equip]" or "  [preview, only you]"
            buttons[key].Text = name .. tag
        end
    end
    for _, item in ipairs(list) do
        local key, name, anim = item[1], item[2], item[3] or item[1]
        buttons[key] = button(stylePage, name, nil, nil, function()
            if owned[key] ~= nil then
                picked[folder] = nil
                ev[equipName]:InvokeServer(key, not owned[key])
                refresh()
            else
                picked[folder] = anim
                preview(folder, anim)
                say(name .. ": only you can see it")
            end
        end)
    end
    refresh()
end

task.spawn(function()
    styleGroup("- Slap styles -", "GetInv", "EquipSlap", "anims", {
        { "hard", "Default", "hardslapper" }, { "spike", "Spike" }, { "bike", "Bicycle Kick", "bikeslapper" },
        { "backhand", "Backhand", "backhandslapper" }, { "backflip", "Backflip", "backflipslapper" },
        { "backkick", "Backkick" }, { "uppercut", "Uppercut" }, { "barrage", "Barrage" }, { "airstrike", "Airstrike" },
        { "dropkick", "Drop Kick" }, { "tableflip", "Table Flip" }, { "rko", "RKO" }, { "dempseyroll", "Dempsey Roll" },
        { "katana", "Katana" }, { "reversalred", "Reversal Red" }, { "delete", "Delete" },
    })
    styleGroup("- Dodge styles -", "GetDodgeInv", "EquipDodge", "dodges", {
        { "default", "Default" }, { "peak", "Peak" }, { "nonchalant", "Nonchalant" }, { "flip", "Flip" },
        { "flicker", "Body Flicker" }, { "popoff", "Pop-Off" }, { "weave", "Weave" },
        { "spideysense", "Spidey Sense" }, { "fake", "Fake" }, { "Teleportation Jutsu", "Teleportation Jutsu" },
    })
end)

-- Arenas -------------------------------------------------------------
local function label(arena)
    local tp = arena:FindFirstChild("insidetp")
    local text = tp and tp:FindFirstChildWhichIsA("TextLabel", true)
    return text and text.Text or ""
end
local function body()
    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then return hrp, hum end
end
local function myArena()
    local hrp = body()
    if not hrp then return end
    for _, arena in ipairs(arenas:GetChildren()) do
        local border = arena:FindFirstChild("border")
        if border then
            local d = hrp.Position - border.Position
            if Vector2.new(d.X, d.Z).Magnitude < 14 then return arena end
        end
    end
end

local joining = false
local function join(want)
    if joining or not body() then return end
    if myArena() then return "you're already in an arena" end
    for _, arena in ipairs(arenas:GetChildren()) do
        local door, border = arena:FindFirstChild("outsidetp"), arena:FindFirstChild("border")
        if door and border and tonumber(label(arena):match("(%d)/5")) == want then
            joining = true
            local hrp, hum = body()
            hrp.CFrame = door.CFrame
            task.wait(0.4)
            hum:MoveTo(border.Position)
            task.wait(3)
            joining = false
            say(myArena() == arena and ("joined a " .. want .. "/5 arena") or "could not join")
            return
        end
    end
    return "no " .. want .. "/5 arena right now"
end

toggle(arenaPage, "join", "Auto enter 4/5")
for _, want in ipairs({ 4, 3 }) do
    button(arenaPage, "Teleport to " .. want .. "/5", nil, nil, function()
        local why = join(want)
        if why then say(why) end
    end)
end
toggle(arenaPage, "skip", "Leave if picked first")
button(arenaPage, "(may cost your streak)").BackgroundTransparency = 1

-- Loops --------------------------------------------------------------
task.spawn(function() -- auto play all, auto enter
    local wasAll = false
    while alive() do
        if (flags.all or false) ~= wasAll then
            wasAll = flags.all
            for _, key in ipairs({ "perfect", "tap", "fast", "guess" }) do setters[key](wasAll) end
        end
        if flags.join and not myArena() then join(4) end
        task.wait(0.3)
    end
end)

task.spawn(function() -- leave if picked first, checked only when a match starts
    local inLobby = false
    while alive() do
        local arena = myArena()
        if arena and label(arena):find("/") then
            inLobby = true
        elseif inLobby then
            inLobby = false
            local seat = arena and arena.Chair:FindFirstChild("Seat")
            if flags.skip and seat then
                for _ = 1, 15 do
                    local hrp = body()
                    if hrp and (seat.Position - hrp.Position).Magnitude < 3.5 then
                        ev.Exit:FireServer()
                        task.wait(0.5)
                        local door = arena:FindFirstChild("outsidetp")
                        if door and myArena() == arena and body() then body().CFrame = door.CFrame end
                        say("picked first, tried to leave")
                        break
                    end
                    task.wait(0.2)
                end
            end
        end
        task.wait(0.2)
    end
end)

task.spawn(function() -- auto tap SLAP
    local wasVisible, nextPress = false, 0
    while alive() do
        local b = find("slapbut")
        local visible = b ~= nil and b.Visible
        if visible and not wasVisible then nextPress = os.clock() + 1 end
        wasVisible = visible
        if flags.tap and visible and os.clock() >= nextPress then
            nextPress = os.clock() + 4
            ev.SlapQueue:FireServer()
            say("tapped SLAP")
        end
        task.wait(0.2)
    end
end)

local shownAt, armed, fired = nil, false, false
local watcher
watcher = RunService.Heartbeat:Connect(function()
    if not alive() then watcher:Disconnect() return end
    local meter = find("meter")
    if not (meter and meter.Visible) then
        shownAt, armed, fired = nil, false, false
        return
    end
    shownAt = shownAt or os.clock()
    if fired or not (flags.slap or flags.perfect) then return end
    if flags.perfect and os.clock() - shownAt < PERFECT_WAIT then armed = false return end
    local bar = meter:FindFirstChild("bar", true)
    if not bar then return end
    local target = flags.perfect and 100 or power
    if bar.Position.Y.Scale < math.min(target / 100, 0.9) then
        armed = true
    elseif armed then
        fired = true
        ev.SendSlap:FireServer(target / 100)
        say("slapped at " .. target .. "%")
    end
end)

local function listen(name, fn)
    local c
    c = ev:WaitForChild(name).OnClientEvent:Connect(function(...)
        if not alive() then c:Disconnect() return end
        fn(...)
    end)
end

local slaps, dodgeAt = {}, nil
listen("SlapPercent", function(player, percent)
    if typeof(player) ~= "Instance" or type(percent) ~= "number" then return end
    if player ~= lp then
        slaps[player] = os.clock()
    elseif picked.anims then
        preview("anims", picked.anims)
    end
end)

listen("DodgePrompt", function()
    dodgeAt = os.clock()
    if not (flags.dodge or flags.fast) then return end
    local function press()
        local b = find("dodgebut")
        if b and firesignal then
            if pcall(firesignal, b.MouseButton1Down) then return end
        end
        ev.Dodge:FireServer(true)
    end
    if flags.fast then task.defer(press) else task.delay(0.05, press) end
end)

listen("DodgeResult", function(success)
    if success and picked.dodges then preview("dodges", picked.dodges) end
    if flags.dodge or flags.fast then say(success and "dodged!" or "dodge failed") end
end)

local guessId = 0
listen("Guess", function(suspects)
    guessId += 1
    local id = guessId
    if type(suspects) ~= "table" or not flags.guess then return end
    local cutoff = (dodgeAt or os.clock()) + 0.2
    local others, best, bestAt = {}, nil, nil
    for _, player in pairs(suspects) do
        if player ~= lp then
            table.insert(others, player)
            local at = slaps[player]
            if at and at <= cutoff and cutoff - at < 8 and (not bestAt or at > bestAt) then
                best, bestAt = player, at
            end
        end
    end
    if not best and #others > 0 then best = others[math.random(#others)] end
    if not best then return end
    task.wait(3)
    if not alive() or id ~= guessId or not flags.guess or best.Parent ~= Players then return end
    ev.Guess:FireServer(best.Name)
    local frame = find("suspects")
    if frame then frame.Visible = false end
    say("guessed " .. best.Name)
end)

say("GodlySlapper ready, all toggles off")
