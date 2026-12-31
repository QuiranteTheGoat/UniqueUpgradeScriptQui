-- ============================================================================
--  ReCreate by Quirante  (ReCreateGoat.lua)
--  Standalone Client LocalScript — Compact Landscape Purple & White Edition
--  UNIVERSAL: ALLOWED_GAME_ID = 0 -> runs in every Roblox game.
--  Set ALLOWED_GAME_ID = 0 for Universal (works in every Roblox game),
--  or replace 0 with your specific PlaceId / GameId to restrict.
-- ============================================================================

local ALLOWED_GAME_ID = 0 -- <-- Change 0 to your Game ID / Place ID here!
if ALLOWED_GAME_ID ~= 0 and game.GameId ~= ALLOWED_GAME_ID and game.PlaceId ~= ALLOWED_GAME_ID then
    return
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[ReCreate] Must run as a client LocalScript.")
    return
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function getGuiParent()
    local ok, h = pcall(function()
        if type(gethui) == "function" then return gethui() end
    end)
    if ok and h then return h end
    return PlayerGui
end

-- Clean up any prior instance on re-execute
if type(_G.__ReCreateGoatCleanup) == "function" then
    pcall(_G.__ReCreateGoatCleanup)
end
if type(_G.__ReCreateCleanup) == "function" then
    pcall(_G.__ReCreateCleanup)
end
for _, container in ipairs({ PlayerGui, getGuiParent() }) do
    pcall(function()
        if not container then return end
        for _, oldName in ipairs({ "ReCreateGoatUI", "ReCreateUI" }) do
            local oldGui = container:FindFirstChild(oldName)
            if oldGui then oldGui:Destroy() end
        end
    end)
end
local oldHl = workspace:FindFirstChild("ReCreateHighlights")
if oldHl then oldHl:Destroy() end

-- Connection & lifecycle tracking
local connections = {}
local unloaded = false
local function track(conn)
    if conn then table.insert(connections, conn) end
    return conn
end

-- Theme Defaults (live editable in the Settings tab!)
local theme = {
    bgDark     = Color3.fromRGB(9, 7, 15),
    bgCell     = Color3.fromRGB(18, 14, 28),
    bgInput    = Color3.fromRGB(13, 10, 22),
    accent     = Color3.fromRGB(155, 48, 255),
    accentHi   = Color3.fromRGB(186, 108, 255),
    border     = Color3.fromRGB(115, 50, 195),
    white      = Color3.fromRGB(252, 250, 255),
    muted      = Color3.fromRGB(185, 172, 212),
    green      = Color3.fromRGB(45, 230, 110),
    red        = Color3.fromRGB(255, 68, 92),
    yellow     = Color3.fromRGB(255, 220, 50),
    gold       = Color3.fromRGB(255, 200, 45),
    panelTrans = 0.04, -- Main + mini-GUI panel transparency (0.00 - 0.85)
    ghostTrans = 0.00, -- Ghost side icon & corner badge transparency (0.00 - 0.90)
    ghostColor = Color3.fromRGB(155, 48, 255),
}

-- Runtime State (ALL toggles start OFF by default!)
local state = {
    -- Main Movement & Abilities
    infiniteJump = false,
    speedOn = false,
    speed = 25, -- Default speed = 25
    slowMove = false,
    fly = false,
    flySpeed = 60, -- Fly speed, adjusted by the very small - / + beside the FLY button (10 - 300)
    noclip = false,
    noclipToolActive = false,
    noclipJumpscareActive = false,
    noclipPenetrateActive = false, -- only while the Penetrate troll mode is passing through someone
    slowFall = false,
    swim = false,
    freeCam = false,
    night = false,
    day = false,
    forceThirdPerson = false,
    forceFirstPerson = false,
    antiFling = false,
    flingOn = false,
    autoClick = false,
    autoClickCps = 20,
    clickTpTool = false,
    tpFlingTool = false,
    noclipTool = false,
    detectTool = false,
    walkBlock = false,
    walkBlockFollow = true,
    walkBlockSize = 6,
    walkBlockY = nil,

    -- Aura Farming (equip the tool -> your joystick movement becomes small teleports!)
    auraFarm = false, -- Master switch: gives the Aura Farming Tool, or opens the small Aura GUI when the game has NO inventory
    auraActive = false, -- Tool equipped / pill on -> teleport movement is live
    auraMeter = 1, -- studs per teleport (0.5 - 25; 0.1 steps under 1 stud, 0.5 above)


    -- Attack Speed (multiplies whatever attack-speed value a game already uses)
    -- QUI: auto TP back to a place you chose
    quiOn = false,      -- the small Qui GUI is open
    autoTpOn = false,   -- the leash itself
    quiMode = "spawn",  -- "spawn" = the game's spawn base | "set" = a spot you saved
    quiSetCF = nil,     -- the CFrame saved by "Set TP"

    attackSpeedOn = false,
    attackSpeed = 5, -- default 5x, - / + move it by exactly 1, clamped 1 - 10

    -- View (spectate any player in 1st / 3rd person with free look)
    viewMenu = false,
    viewListOpen = false,
    viewTarget = nil,
    viewFirstPerson = false,
    viewFreeLook = false,

    autoFarmCoins = false,
    autoLoot = false,
    autoLootMenu = false,
    lootDistance = 35, -- Close distance loot default (adjustable!)
    lootHoldMode = false, -- false = Tap to loot, true = Hold to loot
    lootTpFallback = false, -- OFF by default — only TP to manual lootables when turned ON
    stopLootTp = false, -- OFF by default — when ON, stops & blocks Auto Loot TP even without manual looting!
    inventoryMenu = false,
    emoteMenu = false,

    -- Mini-GUI visibility & ESP
    espMenu = false,
    espHighlights = false,
    espSkeleton = false,
    espName = false,
    espDistance = false,
    espBox = false,
    mapOn = false,
    mapListOpen = false,
    gotoMenu = false,
    tpMenu = false,

    -- Camera Lock
    camLock = false,
    camPov = 70, -- POV = the camera Field of View, adjustable 1 - 100 (Roblox default 70)
    camClosest = true,
    camRandom = false,
    showFov = true,
    fovRadius = 75,
    camSmoothness = 0.25,
    camMaxDist = 150,
    camTargetName = "None",
    camTargetPlayer = nil,

    -- Teleport Waypoint
    savedTpCFrame = nil,

    -- Troll
    selectedTrollPlayer = nil,
    activeTrollMode = nil,
    trollRunning = false,
    trollJumpscareCycle = 0,
}

-- Grouped UI & Runtime Tables (keeps top-level local count well below 200!)
local ui = {
    gui = nil, main = nil, content = nil, header = nil, ghostBadge = nil, ghostBadgeIcon = nil,
    sideGhost = nil, sideGhostIcon = nil,
    tabButtons = {}, tabIndicators = {}, pages = {},
    mainToggles = {}, trollButtons = {},
    themedPanels = {}, themedStrokes = {}, themedActiveBtns = {}, themedAccents = {},
    espPanel = nil, tpPanel = nil, gotoPanel = nil, gotoList = nil,
    walkBlockPanel = nil, walkBlockFollowPill = nil,
    flyPanel = nil, flyBtn = nil,
    auraPanel = nil, auraPill = nil, auraStatusLabel = nil, auraMeterBox = nil,
    quiPanel = nil, quiStatusLabel = nil, quiAutoPill = nil, quiSpawnBtn = nil, quiSetBtn = nil,
    atkSpeedBox = nil,
    viewPanel = nil, viewArrowBtn = nil, viewTargetLabel = nil,
    viewListPanel = nil, viewListScroll = nil, viewPov1stBtn = nil, viewPov3rdBtn = nil,
    autoLootPanel = nil,
    invPanel = nil, invScroll = nil, emotePanel = nil, emoteToggleBtn = nil,
    detectPanel = nil, detectLabels = {}, detectDistBar = nil, detectDistLabel = nil,
    lockPovBox = nil,
    mapWrap = nil, mapCircle = nil, mapFooter = nil, mapArrowBtn = nil,
    mapListPanel = nil, mapListScroll = nil,
    fovCircle = nil,
    trollPlayerScroll = nil, trollCountLabel = nil, trollActionBtn = nil,
    lockTargetLabel = nil, infoStatsLabel = nil, speedBox = nil, autoClickBox = nil,
    panelTransBox = nil, ghostTransBox = nil, panelRgbBox = nil, ghostRgbBox = nil,
}

local gadgets = {
    clickTpTool = nil, clickTpConn = nil,
    tpFlingTool = nil, tpFlingConns = {},
    tpFlingTarget = nil, tpFlingReturnCF = nil, tpFlingEndTime = 0,
    noclipTool = nil, noclipConns = {},
    detectTool = nil, detectConns = {},
    walkBlockPart = nil,
    -- Aura Farming tool & vanish bookkeeping
    auraTool = nil, auraConns = {}, auraMeterNextStep = 0,
    atkSpeedBase = {}, atkSpeedObjs = {}, atkSpeedFound = 0, atkSpeedScanCount = 0,
    atkSpeedLastScan = nil, -- nil = "never scanned", so the very first Heartbeat always runs
    -- Qui / Auto TP
    quiNextTp = 0, quiSpawnCache = nil, quiSpawnCacheAt = nil, origCamFov = nil,
    camLockAimY = 0,
    findSpawnPart = nil, quiDestination = nil, setQuiMode = nil, setAutoTp = nil, syncQuiUi = nil,
    trollRunVelocity = nil,
    -- Small Fly GUI tap button (tap = rise burst, hold = keep rising — never a toggle!)
    flyHoldInput = nil, flyPulseUntil = 0, flyJumpUntil = 0, jumpBtnHooked = nil,
    -- View / spectate camera
    viewYaw = 0, viewPitch = 0, viewDist = 12, viewDrag = false, viewTouchId = nil, viewTouchLast = nil,
    slapGameCache = nil, slapGameCacheAt = nil,
    origLighting = nil,
    origCamPerspective = nil,
    freeCamPos = nil, freeCamYaw = 0, freeCamPitch = 0, freeCamTouchId = nil, freeCamTouchLast = nil,
    freeCamTouch2Id = nil, freeCamTouch2Last = nil,
    trollLastCF = nil, trollStartClock = 0, trollUpdate = nil,
    mapDots = {},
    espPlayers = {},
    espBoxes = {},
    applySpeed = nil,
    stopFreeCam = nil,
    refreshPlayerLists = nil,
    refreshInventory = nil,
    applyPanelTheme = nil,
    applyGhostTheme = nil,
    ensureWalkBlock = nil,
    removeWalkBlock = nil,
    giveAuraFarmTool = nil,
    removeAuraFarmTool = nil,
    setAuraActive = nil,
    setAuraMeter = nil,
    setAuraMeterValue = nil,
    refreshAuraMeterBox = nil,
    setAttackSpeed = nil,
    setAttackSpeedValue = nil,
    setFlySpeed = nil,
    setCamPov = nil,
    setCamPovValue = nil,
    stopView = nil,
    startView = nil,
    refreshViewList = nil,
    stopEmote = nil,
    playEmote = nil,
    collectOwnEmotes = nil,
    refreshOwnEmotes = nil,
    ownEmoteCount = 0,
    restoreAttackSpeed = nil,
    syncNoclipNow = nil,
    setFlyNow = nil,
}

local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "ReCreateHighlights"
highlightFolder.Parent = workspace

-- ============================================================================
--  Core Helper Functions
-- ============================================================================
local function make(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do inst[k] = v end
    inst.Parent = parent
    return inst
end

local function corner(parent, r)
    return make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function stroke(parent, color, thick, trans, trackAccent)
    local st = make("UIStroke", {
        Color = color or theme.accent,
        Thickness = thick or 1.4,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
    if trackAccent then table.insert(ui.themedStrokes, st) end
    return st
end

local function label(parent, text, size, pos, textSize, color, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        Text = text,
        TextColor3 = color or theme.white,
        TextSize = textSize or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function getCamera() return workspace.CurrentCamera end
local function getChar() return LocalPlayer.Character end
local function getHum()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getBackpack() return LocalPlayer:FindFirstChildOfClass("Backpack") end
local function isPlayerChar(inst)
    if not inst then return false end
    local m = inst:FindFirstAncestorOfClass("Model")
    return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end

-- Pure Luau Vector Ghost Icon (live color & transparency updates!)
local function drawGhost(parent, size)
    local sz = size or 22
    local box = make("Frame", {
        Name = "GhostIcon",
        Size = UDim2.fromOffset(sz, sz),
        BackgroundTransparency = 1,
    }, parent)
    local body = make("Frame", {
        Name = "Body",
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.72)),
        Position = UDim2.new(0.5, 0, 0.44, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(body, math.floor(sz * 0.36))
    make("Frame", {
        Name = "Skirt",
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.24)),
        Position = UDim2.new(0.5, 0, 0.70, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    for i, xOff in ipairs({ 0.24, 0.50, 0.76 }) do
        make("Frame", {
            Name = "Foot" .. i,
            Size = UDim2.fromOffset(math.floor(sz * 0.22), math.floor(sz * 0.22)),
            Position = UDim2.fromScale(xOff, 0.80),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.white,
            BorderSizePixel = 0,
        }, box)
    end
    for idx, ex in ipairs({ 0.37, 0.63 }) do
        local eye = make("Frame", {
            Name = "Eye" .. idx,
            Size = UDim2.fromOffset(math.max(2, math.floor(sz * 0.12)), math.max(2, math.floor(sz * 0.15))),
            Position = UDim2.fromScale(ex, 0.42),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.bgDark,
            BorderSizePixel = 0,
        }, box)
        corner(eye, 99)
    end
    return box
end

local function drawUserGlyph(parent, size)
    local sz = size or 16
    local box = make("Frame", { Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1 }, parent)
    local head = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.38), math.floor(sz * 0.38)),
        Position = UDim2.new(0.5, 0, 0.30, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(head, 99)
    local torso = make("Frame", {
        Size = UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.36)),
        Position = UDim2.new(0.5, 0, 0.78, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.white,
        BorderSizePixel = 0,
    }, box)
    corner(torso, 99)
    return box
end

-- Click-vs-Drag helper (PC & Mobile)
local function makeDraggable(handle, targetFrame, onMoved)
    local dragging, dragStart, startPos, moved, dragId = false, nil, nil, false, nil
    handle.Active = true -- sink the input so the drag is ours, not the camera's
    handle.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            -- A second finger must never hijack a drag that is already running.
            if dragging then return end
            dragging = true
            moved = false
            dragId = input
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or
                   input.UserInputState == Enum.UserInputState.Cancel then
                    dragging = false
                    if dragId == input then dragId = nil end
                end
            end)
        end
    end)
    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not dragStart then return end
        -- On touch, only follow THE finger that started this drag.
        if input.UserInputType == Enum.UserInputType.Touch and dragId and input ~= dragId then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local d = input.Position - dragStart
            if d.Magnitude > 6 and not moved then
                moved = true
                if onMoved then onMoved(true) end
            end
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end))
end

-- Tile Button (NO ON/OFF text — tap turns glowing accent ON, tap again turns dark OFF!)
local function makeTileBtn(parent, text, size, pos, callback, textSize)
    local active = false
    local btn = make("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = theme.bgCell,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = theme.white,
        TextSize = textSize or 10,
        Font = Enum.Font.GothamSemibold,
        TextWrapped = true,
        AutoButtonColor = false,
    }, parent)
    corner(btn, 7)
    local st = stroke(btn, theme.border, 1.2, 0.12, true)

    local ctrl = {}
    function ctrl.set(val, silent)
        active = val == true
        btn.BackgroundColor3 = active and theme.accent or theme.bgCell
        st.Color = active and theme.accentHi or theme.border
        st.Thickness = active and 1.6 or 1.2
        if active then ui.themedActiveBtns[btn] = true else ui.themedActiveBtns[btn] = nil end
        if not silent and callback then callback(active, ctrl) end
    end
    function ctrl.get() return active end
    function ctrl.toggle(silent) ctrl.set(not active, silent) end

    btn.MouseButton1Click:Connect(function() ctrl.toggle(false) end)
    return btn, ctrl
end

-- Compact Pill Toggle (NO ON/OFF text!)
local function makeMiniPill(parent, callback, initial)
    local isOn = initial == true
    local btn = make("TextButton", {
        Size = UDim2.fromOffset(34, 17),
        Position = UDim2.new(1, -38, 0.5, -8.5),
        BackgroundColor3 = isOn and theme.accent or Color3.fromRGB(46, 36, 68),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, parent)
    corner(btn, 9)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(13, 13),
        Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2),
        BackgroundColor3 = isOn and theme.accentHi or Color3.fromRGB(140, 118, 175),
        BorderSizePixel = 0,
    }, btn)
    corner(knob, 99)

    local ctrl = {}
    function ctrl.set(val, silent)
        isOn = val == true
        btn.BackgroundColor3 = isOn and theme.accent or Color3.fromRGB(46, 36, 68)
        knob.BackgroundColor3 = isOn and theme.accentHi or Color3.fromRGB(140, 118, 175)
        knob.Position = isOn and UDim2.new(1, -15, 0.5, -6.5) or UDim2.fromOffset(2, 2)
        if isOn then ui.themedActiveBtns[btn] = true else ui.themedActiveBtns[btn] = nil end
        if not silent and callback then callback(isOn) end
    end
    function ctrl.get() return isOn end
    btn.MouseButton1Click:Connect(function() ctrl.set(not isOn, false) end)
    return ctrl
end

-- Draggable Mini-GUI Factory (automatically tracks Theme & Transparency!)
local function createMiniPanel(name, titleText, width, height, pos, parent)
    local panel = make("Frame", {
        Name = name,
        Size = UDim2.fromOffset(width, height),
        Position = pos,
        BackgroundColor3 = theme.bgDark,
        BackgroundTransparency = theme.panelTrans,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 12,
    }, parent)
    corner(panel, 11)
    stroke(panel, theme.accent, 1.8, 0, true)
    table.insert(ui.themedPanels, panel)

    local head = make("Frame", {
        Name = tostring(name) .. "Head", -- the drag handle of this small GUI
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        -- Active + Selectable make the header SINK the touch, so dragging a small GUI
        -- no longer leaks through to the game camera / joystick underneath it.
        Active = true,
        Selectable = false,
        ZIndex = 13,
    }, panel)
    makeDraggable(head, panel)
    label(head, titleText, UDim2.new(1, -48, 1, 0), UDim2.fromOffset(8, 0), 12, theme.white, true).ZIndex = 14

    local closeBtn = make("TextButton", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(1, -23, 0, 2),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = theme.white,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        ZIndex = 14,
    }, head)
    return panel, head, closeBtn
end

-- ============================================================================
--  ScreenGui Root & FOV Circle Overlay
-- ============================================================================
ui.gui = make("ScreenGui", {
    Name = "ReCreateGoatUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, getGuiParent())

ui.fovCircle = make("Frame", {
    Name = "FovCircle",
    Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 3,
}, ui.gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.fovCircle)
stroke(ui.fovCircle, theme.accentHi, 1.5, 0.12, true)

-- ============================================================================
--  Movement, Walk Block (Frozen Vertically Unless Jumping/Flying!),
--  Superhero Fly, Slow Move, Slow Fall, Swim,
--  Free Cam (NO Character Freeze — Move with Joystick & Equip Tools Freely!)
-- ============================================================================
local updatingSpeed = false
gadgets.applySpeed = function()
    local hum = getHum()
    if not hum then return end
    updatingSpeed = true
    local target = 16
    if state.slowMove then
        target = 8 -- Running Slow!
    elseif state.speedOn then
        target = math.clamp(state.speed, 1, 500)
    end
    if hum.WalkSpeed ~= target then hum.WalkSpeed = target end
    -- Slow Move = Running Slow: scale active RunAnim & WalkAnim tracks so legs run smoothly in slow-motion!
    pcall(function()
        local anim = getChar() and getChar():FindFirstChild("Animate")
        if anim then
            local runObj = anim:FindFirstChild("run")
            local walkObj = anim:FindFirstChild("walk")
            local runId = runObj and runObj:FindFirstChild("RunAnim") and runObj.RunAnim.AnimationId
            local walkId = walkObj and walkObj:FindFirstChild("WalkAnim") and walkObj.WalkAnim.AnimationId
            for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
                local id = tr.Animation and tr.Animation.AnimationId
                if id and id ~= "" and (id == runId or id == walkId) then
                    tr:AdjustSpeed(state.slowMove and 0.55 or 1)
                end
            end
        end
    end)
    updatingSpeed = false
end

-- Keep Slow Move running animation smoothly paced while moving!
track(RunService.Heartbeat:Connect(function()
    if not state.slowMove then return end
    local hum = getHum()
    if not hum or hum.MoveDirection.Magnitude < 0.05 then return end
    pcall(function()
        local anim = getChar() and getChar():FindFirstChild("Animate")
        local runId = anim and anim:FindFirstChild("run") and anim.run:FindFirstChild("RunAnim") and anim.run.RunAnim.AnimationId
        local walkId = anim and anim:FindFirstChild("walk") and anim.walk:FindFirstChild("WalkAnim") and anim.walk.WalkAnim.AnimationId
        for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
            local id = tr.Animation and tr.Animation.AnimationId
            if id and id ~= "" and (id == runId or id == walkId) and math.abs(tr.Speed - 0.55) > 0.05 then
                tr:AdjustSpeed(0.55)
            end
        end
    end)
end))

local function isNoclipEffective()
    return state.noclip or state.noclipToolActive or state.noclipJumpscareActive or state.noclipPenetrateActive
end

gadgets.syncNoclipNow = function()
    if isNoclipEffective() then return end
    local char = getChar()
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
            obj.CanCollide = true
        end
    end
end

-- Helper: exact real distance from HumanoidRootPart center down to the bottom of the character's feet (works on R15 AND R6!)
local function getFootOffset(root, hum)
    local char = getChar()
    if root and char then
        local lf = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
        local rf = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
        local foot = lf or rf
        if foot and foot:IsA("BasePart") then
            local bottomY = math.min(
                lf and lf:IsA("BasePart") and (lf.Position.Y - lf.Size.Y * 0.5) or math.huge,
                rf and rf:IsA("BasePart") and (rf.Position.Y - rf.Size.Y * 0.5) or math.huge
            )
            if bottomY < math.huge then
                return math.clamp(root.Position.Y - bottomY, 1.5, 6.0)
            end
        end
    end
    if not root then return 3.0 end
    local hh = (hum and hum.RigType == Enum.HumanoidRigType.R6) and 2.0 or ((hum and hum.HipHeight) or 2.0)
    return (root.Size.Y * 0.5) + hh
end

-- Walk Block: Thin sleek hover plate cleanly BELOW your feet (NEVER lifts/flies you when standing still!)
gadgets.ensureWalkBlock = function()
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then return gadgets.walkBlockPart end
    local root, hum = getRoot(), getHum()
    local halfThick = 0.11 -- Thin 0.22-stud plate so it NEVER intersects legs!
    local plateY = root and (root.Position.Y - getFootOffset(root, hum) - halfThick - 0.04) or 0
    state.walkBlockY = plateY
    local p = make("Part", {
        Name = "ReCreateWalkBlock",
        Size = Vector3.new(state.walkBlockSize, halfThick * 2, state.walkBlockSize),
        Color = theme.accent,
        Material = Enum.Material.Neon,
        Transparency = 0.22,
        Anchored = true,
        CanCollide = true,
        CastShadow = false,
    }, workspace)
    if root then
        p.CFrame = CFrame.new(root.Position.X, plateY, root.Position.Z)
    end
    stroke(p, theme.white, 0.04, 0.45)
    gadgets.walkBlockPart = p
    return p
end

gadgets.removeWalkBlock = function()
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then
        gadgets.walkBlockPart:Destroy()
    end
    gadgets.walkBlockPart = nil
    state.walkBlockY = nil
end

-- HOLD JUMP WHILE FLYING = fly upwards.
-- A tap of the jump button only fires JumpRequest once, and the mobile on-screen button
-- does not report "held" through it, so we listen to all three sources: the JumpRequest
-- event, Humanoid.Jump being set, and the actual TouchGui jump button being held down.
track(UserInputService.JumpRequest:Connect(function()
    if state.fly then gadgets.flyJumpUntil = os.clock() + 0.28 end
end))

-- The mobile jump button lives in PlayerGui.TouchGui.TouchFrame.JumpButton and only
-- appears once a character spawns, so it is hooked lazily and re-checked every second.
local jumpBtnHeld = false
local function hookTouchJumpButton()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local tg = pg and pg:FindFirstChild("TouchGui")
    local tf = tg and tg:FindFirstChild("TouchFrame")
    local jb = tf and tf:FindFirstChild("JumpButton")
    if not jb or gadgets.jumpBtnHooked == jb then return end
    gadgets.jumpBtnHooked = jb
    jumpBtnHeld = false
    track(jb.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or
           inp.UserInputType == Enum.UserInputType.MouseButton1 then
            jumpBtnHeld = true
        end
    end))
    track(jb.InputEnded:Connect(function() jumpBtnHeld = false end))
end
gadgets.flyJumpHeld = function()
    if jumpBtnHeld then return true end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then return true end
    if UserInputService:IsKeyDown(Enum.KeyCode.ButtonA) then return true end
    local hum = getHum()
    if hum and hum.Jump == true then
        hum.Jump = false -- rise with the fly engine instead of doing a real jump
        return true
    end
    return gadgets.flyJumpUntil > os.clock()
end
track(RunService.Heartbeat:Connect(function()
    hookTouchJumpButton()
end))

-- Infinite Jump
track(UserInputService.JumpRequest:Connect(function()
    if not state.infiniteJump then return end
    local hum = getHum()
    if hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

-- Stepped Loop: Troll CFrame Lock, Noclip, Walk Block, Anti-Fling
track(RunService.Stepped:Connect(function()
    local char = getChar()
    local hum = getHum()
    local root = getRoot()

    -- Re-apply Troll CFrame right before physics step so Roblox never slips off target
    if state.trollRunning and gadgets.trollUpdate then
        gadgets.trollUpdate()
    end

    -- Noclip
    if isNoclipEffective() and char then
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" and obj.CanCollide then
                obj.CanCollide = false
            end
        end
    end

    -- Walk Block + FLY FIX: while flying, the plate must NEVER collide under your feet,
    -- otherwise Roblox treats the plate as ground and keeps interrupting your flight!
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then
        local plateShouldCollide = not state.fly
        if gadgets.walkBlockPart.CanCollide ~= plateShouldCollide then
            gadgets.walkBlockPart.CanCollide = plateShouldCollide
        end
    end

    -- Walk Block: Thin plate sits cleanly BELOW feet; tracks (X,Z) when Feet Follow ON, only rises on Jump/Fly!
    if state.walkBlock and state.walkBlockFollow and gadgets.walkBlockPart and gadgets.walkBlockPart.Parent and root and hum then
        local halfThick = 0.11
        local desiredPlateY = root.Position.Y - getFootOffset(root, hum) - halfThick - 0.04
        if not state.walkBlockY then
            state.walkBlockY = desiredPlateY
        elseif state.fly or (desiredPlateY > state.walkBlockY + 0.35) then
            -- Only moves higher when you jump or fly upward; NEVER pushes upward when standing still!
            state.walkBlockY = desiredPlateY
        end
        gadgets.walkBlockPart.CFrame = CFrame.new(root.Position.X, state.walkBlockY, root.Position.Z)
    end

    -- Anti-Fling
    if state.antiFling and not state.flingOn and not gadgets.tpFlingTarget then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                for _, obj in ipairs(p.Character:GetDescendants()) do
                    if obj:IsA("BasePart") and obj.CanCollide then obj.CanCollide = false end
                end
            end
        end
        if hum and root and not state.fly and not state.trollRunning then
            if hum.Sit then hum.Sit = false end
            if hum.PlatformStand then hum.PlatformStand = false end
            if root.AssemblyAngularVelocity.Magnitude > 35 then
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end
end))

-- Heartbeat Loop: 4-Second TP Fling + Auto Return, Superhero Fly, Swim, Slow Fall, Fling
track(RunService.Heartbeat:Connect(function(dt)
    local hum = getHum()
    local root = getRoot()
    local cam = getCamera()
    if not hum or not root or hum.Health <= 0 then return end

    -- Fused 4-Second High-Speed TP Fling Tool + Automatic Return to Starting Spot!
    if gadgets.tpFlingTarget then
        if os.clock() >= gadgets.tpFlingEndTime then
            -- 4 seconds done -> TP cleanly back to original saved spot!
            local ret = gadgets.tpFlingReturnCF
            gadgets.tpFlingTarget = nil
            gadgets.tpFlingReturnCF = nil
            root.AssemblyAngularVelocity = Vector3.zero
            root.AssemblyLinearVelocity = Vector3.zero
            if ret then root.CFrame = ret end
            hum.AutoRotate = true
            hum.PlatformStand = false
            return
        end
        local tChar = gadgets.tpFlingTarget.Character
        local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if tRoot and tHum and tHum.Health > 0 then
            hum.PlatformStand = false
            hum.AutoRotate = false
            local spinOffset = CFrame.Angles(0, os.clock() * 30, 0).LookVector * 1.45
            root.CFrame = CFrame.new(tRoot.Position + spinOffset + Vector3.new(0, 0.35, 0))
            root.AssemblyLinearVelocity = (tRoot.Position - root.Position) * 24
            root.AssemblyAngularVelocity = Vector3.new(0, 140000, 0)
            return
        else
            -- Target left/died early -> return cleanly!
            local ret = gadgets.tpFlingReturnCF
            gadgets.tpFlingTarget = nil
            gadgets.tpFlingReturnCF = nil
            root.AssemblyAngularVelocity = Vector3.zero
            root.AssemblyLinearVelocity = Vector3.zero
            if ret then root.CFrame = ret end
            hum.AutoRotate = true
            return
        end
    end

    -- Fling with FULL FREE MOVEMENT
    if state.flingOn then
        local pos = root.Position
        local look = root.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(pos, pos + flat.Unit) end
        root.AssemblyLinearVelocity = Vector3.new(hum.MoveDirection.X * hum.WalkSpeed, root.AssemblyLinearVelocity.Y, hum.MoveDirection.Z * hum.WalkSpeed)
        root.AssemblyAngularVelocity = Vector3.new(0, 99999, 0)
    end

    -- Superhero Fly: Joystick/WASD drives smooth laying superhero flight, zero freeze!
    if state.fly and cam and not state.trollRunning then
        hum.PlatformStand = false
        hum.AutoRotate = false
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local dir = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += look end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= look end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += right end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= right end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then dir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.new(0, 1, 0) end

        if hum.MoveDirection.Magnitude > 0.04 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            dir += (look * hum.MoveDirection:Dot(flatLook)) + (right * hum.MoveDirection:Dot(flatRight))
        end

        -- HOLD JUMP (mobile jump button, Space or gamepad A) = keep flying upwards.
        -- The small Fly GUI tap button still works too: TAP = one short rise burst,
        -- HOLD = keep rising (never a toggle!)
        local flyClock = os.clock()
        if gadgets.flyJumpHeld() then
            gadgets.flyJumpUntil = flyClock + 0.1 -- keep it alive while the button is down
            dir += Vector3.new(0, 1, 0) * 1.15
        end
        local holdInput = gadgets.flyHoldInput
        if holdInput then
            local okState, liveState = pcall(function() return holdInput.UserInputState end)
            if not okState or liveState == Enum.UserInputState.End then
                gadgets.flyHoldInput = nil
                holdInput = nil
            end
        end
        if holdInput or gadgets.flyPulseUntil > flyClock then
            dir += Vector3.new(0, 1, 0) * 1.15
        end

        local spd = math.clamp(state.flySpeed, 10, 300)
        if dir.Magnitude > 0.05 then
            local flyDir = dir.Unit
            root.AssemblyLinearVelocity = flyDir * spd
            -- FIXED: body stays perfectly UPRIGHT (just standing!) — NO superhero dive/laying tilt!
            local flatDir = Vector3.new(flyDir.X, 0, flyDir.Z)
            local standCF
            if flatDir.Magnitude > 0.05 then
                standCF = CFrame.lookAt(root.Position, root.Position + flatDir.Unit)
            else
                -- Flying straight up/down: keep your current facing, stay vertical!
                standCF = CFrame.new(root.Position) * (root.CFrame - root.CFrame.Position)
            end
            root.CFrame = root.CFrame:Lerp(standCF, math.min(1, dt * 11))
        else
            local bob = math.sin(os.clock() * 2.8) * 0.4
            root.AssemblyLinearVelocity = Vector3.new(0, bob + workspace.Gravity * dt, 0)
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude > 0.01 then
                root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + flatLook.Unit), math.min(1, dt * 8))
            end
        end
        root.AssemblyAngularVelocity = Vector3.zero
        return
    elseif not state.trollRunning and not gadgets.tpFlingTarget then
        if not hum.AutoRotate then hum.AutoRotate = true end
    end

    -- Swim (3D air swim)
    if state.swim and cam and not state.trollRunning then
        hum.PlatformStand = false
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local swimDir = Vector3.zero
        if hum.MoveDirection.Magnitude > 0.04 then
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
            if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
            swimDir += look * hum.MoveDirection:Dot(flatLook) + right * hum.MoveDirection:Dot(flatRight)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then swimDir += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then swimDir -= Vector3.new(0, 1, 0) end
        if swimDir.Magnitude > 0.05 then
            root.AssemblyLinearVelocity = swimDir.Unit * math.max(state.speed, 28)
            root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + swimDir.Unit) * CFrame.Angles(math.rad(-40), 0, 0), math.min(1, dt * 8))
        else
            root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * dt, 0)
        end
    -- Slow Fall
    elseif state.slowFall and not state.fly and not state.trollRunning then
        local vel = root.AssemblyLinearVelocity
        if vel.Y < -10 then root.AssemblyLinearVelocity = Vector3.new(vel.X, -10, vel.Z) end
    end
end))

-- ============================================================================
--  AURA FARMING  — equip the tool and your joystick movement becomes teleports.
--                  NO vanishing: you stay fully visible, it is teleport ONLY.
--  TP METER      — a completely separate tool with its own separate meter, for
--                  small teleports while you walk normally.
--  The two NEVER share a value and never run at the same time.
--  Separate Heartbeat handlers so they always run AFTER the main movement loop
--  and can never be swallowed by its early `return`s.
-- ============================================================================

-- Aura Farming teleport distance: 0.5 studs minimum, 25 studs maximum.
-- Below 1 stud it steps by 0.1 (0.5, 0.6, 0.7 ... 1.0); from 1 stud up it steps by 0.5
-- (1.0, 1.5, 2.0 ... 25.0) so 25 is reachable without 245 taps. The box is typeable,
-- so any exact value in between works too.
local METER_MIN, METER_MAX = 0.5, 25
local METER_FINE_STEP, METER_COARSE_STEP = 0.1, 0.5

local function fmtMeter(v) return string.format("%.1f", v) end

-- Snap onto an exact 0.1 step so repeated -/+ can never drift into float fuzz.
local function snapMeter(v)
    v = tonumber(v) or METER_MIN
    local snapped = math.floor(v * 10 + 0.5) / 10 -- exact 0.1 grid, no float fuzz
    return math.clamp(snapped, METER_MIN, METER_MAX)
end

-- How far the next -/+ tap moves: fine below 1 stud, coarse from 1 stud up.
local function meterStep(cur, goingUp)
    if goingUp then return (cur < 1.0 - 1e-9) and METER_FINE_STEP or METER_COARSE_STEP end
    return (cur > 1.0 + 1e-9) and METER_COARSE_STEP or METER_FINE_STEP
end

-- THE small teleport step. `flat` is the normalised horizontal joystick direction,
-- `meter` the distance in studs. A short ground probe means: on the floor it lands
-- ON the floor (stairs, slopes, small ledges), and in mid-air it finds nothing so
-- your fall keeps going naturally.
local function smallTpStep(hum, root, flat, meter)
    local char = getChar()
    if not char then return false end
    local footOff = getFootOffset(root, hum)
    local dest = root.Position + flat * meter

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ig = { char, highlightFolder }
    if gadgets.walkBlockPart then table.insert(ig, gadgets.walkBlockPart) end
    params.FilterDescendantsInstances = ig

    local hit = workspace:Raycast(dest + Vector3.new(0, footOff + 1, 0), Vector3.new(0, -(footOff + 12), 0), params)
    local newY = hit and (hit.Position.Y + footOff) or dest.Y

    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = CFrame.new(dest.X, newY, dest.Z) * (root.CFrame - root.CFrame.Position)
    return true
end

-- Step timing: a small meter = many small TPs, a big meter = fewer longer ones, and
-- the ground you cover per second always matches your walk speed. `timerKey` keeps
-- Aura Farming on its own clock.
local function meterStepReady(hum, meter, timerKey)
    local now = os.clock()
    if now < gadgets[timerKey] then return false end
    gadgets[timerKey] = now + math.clamp(meter / math.max(hum.WalkSpeed, 4), 1 / 120, 2)
    return true
end

local function syncAuraUi()
    if ui.auraStatusLabel then
        ui.auraStatusLabel.Text = state.auraActive and "TP Move: ON" or "TP Move: OFF"
        ui.auraStatusLabel.TextColor3 = state.auraActive and theme.green or theme.muted
    end
    if ui.auraPill then pcall(function() ui.auraPill.set(state.auraActive, true) end) end
end

-- Aura Farming master switch. Equipping the tool (or tapping the pill) turns teleport
-- movement on; unequipping it turns it back off. Nothing is ever hidden.
gadgets.setAuraActive = function(on)
    on = (on == true)
    if state.auraActive == on then syncAuraUi() return end
    state.auraActive = on
    gadgets.auraMeterNextStep = 0
    local hum = getHum()
    if hum and not on then hum.AutoRotate = true end
    syncAuraUi()
end

-- ---- Aura Farming meter (0.5 - 25 studs, typeable) ----
gadgets.refreshAuraMeterBox = function()
    if ui.auraMeterBox and not ui.auraMeterBox:IsFocused() then ui.auraMeterBox.Text = fmtMeter(state.auraMeter) end
end
-- `dir` only needs a sign: +anything steps up, -anything steps down, by the adaptive
-- step for wherever the meter currently sits.
gadgets.setAuraMeter = function(dir)
    dir = tonumber(dir) or 0
    if dir == 0 then gadgets.refreshAuraMeterBox() return state.auraMeter end
    local cur = snapMeter(state.auraMeter)
    local up = dir > 0
    state.auraMeter = snapMeter(cur + meterStep(cur, up) * (up and 1 or -1))
    gadgets.refreshAuraMeterBox()
    return state.auraMeter
end
gadgets.setAuraMeterValue = function(v)
    v = tonumber(v)
    state.auraMeter = snapMeter(v or state.auraMeter)
    gadgets.refreshAuraMeterBox()
    return state.auraMeter
end

gadgets.setFlySpeed = function(delta)
    state.flySpeed = math.clamp(math.floor(state.flySpeed + (delta or 0)), 10, 300)
    if ui.flyBtn then ui.flyBtn.Text = "FLY " .. tostring(state.flySpeed) end
    return state.flySpeed
end

-- POV = the camera's FIELD OF VIEW, adjustable from 1 up to a maximum of 100.
local POV_MIN, POV_MAX, POV_STEP, POV_DEFAULT = 1, 100, 1, 70
local function writePovBox()
    if ui.lockPovBox and not ui.lockPovBox:IsFocused() then
        ui.lockPovBox.Text = tostring(math.floor(state.camPov + 0.5))
    end
end
gadgets.setCamPov = function(delta)
    state.camPov = math.clamp(math.floor(state.camPov + (delta or 0) + 0.5), POV_MIN, POV_MAX)
    writePovBox()
    gadgets.applyCamPov()
    return state.camPov
end
gadgets.setCamPovValue = function(v)
    v = tonumber(v)
    state.camPov = math.clamp(math.floor((v or state.camPov) + 0.5), POV_MIN, POV_MAX)
    writePovBox()
    gadgets.applyCamPov()
    return state.camPov
end
-- Write it straight onto the camera. Roblox (and many games) reset FieldOfView, so this
-- is re-asserted every rendered frame below; the value the game started with is
-- remembered once and handed back when the script unloads.
gadgets.applyCamPov = function()
    local cam = getCamera()
    if not cam then return end
    if gadgets.origCamFov == nil then
        local ok, fov = pcall(function() return cam.FieldOfView end)
        gadgets.origCamFov = (ok and type(fov) == "number" and fov > 0) and fov or POV_DEFAULT
    end
    if cam.FieldOfView ~= state.camPov then cam.FieldOfView = state.camPov end
end
track(RunService.RenderStepped:Connect(function()
    gadgets.applyCamPov()
end))

-- AURA FARMING loop: teleport movement while the tool is equipped.
-- While Jumping it does NOT fire; while Falling it fires automatically.
track(RunService.Heartbeat:Connect(function()
    if not state.auraActive then return end
    if state.fly or state.swim or state.freeCam then return end
    if state.trollRunning or gadgets.tpFlingTarget then return end
    local hum, root = getHum(), getRoot()
    if not hum or not root or hum.Health <= 0 then return end
    local hs = hum:GetState()
    if hs == Enum.HumanoidStateType.Dead then return end
    if hs == Enum.HumanoidStateType.Jumping then return end -- no TP mid-jump

    hum.PlatformStand = false
    local move = hum.MoveDirection
    if move.Magnitude <= 0.05 then
        root.AssemblyLinearVelocity = Vector3.zero
        gadgets.auraMeterNextStep = 0
        return
    end
    local flat = Vector3.new(move.X, 0, move.Z)
    if flat.Magnitude <= 0.01 then return end
    flat = flat.Unit

    local meter = snapMeter(state.auraMeter)
    if not meterStepReady(hum, meter, "auraMeterNextStep") then return end
    hum.AutoRotate = false
    smallTpStep(hum, root, flat, meter)
end))

-- ============================================================================
--  ATTACK SPEED  (1x - 10x, default 5x, - / + move it by exactly 1)
--  If a game exposes an attack-speed style value we multiply it. The game's OWN
--  base value is always kept: we remember it, and if the game changes it we adopt
--  the new base and re-apply the multiplier on top (so 5x means exactly 5x the
--  game's current value, never 5x of 5x). Nothing is boosted if the game has none.
-- ============================================================================
local ATK_SPEED_KEYS = {
    "attackspeed", "atkspeed", "atkspd", "attackrate", "atkrate", "attackspd",
    "swingspeed", "swingrate", "hitspeed", "hitrate", "firerate", "rateoffire",
    "aspd", "dps", "slashspeed", "punchspeed", "shootspeed", "attackspeedmult",
}
local ATK_COOLDOWN_KEYS = {
    "attackcooldown", "atkcooldown", "attackcd", "atkcd", "swingcooldown", "swingcd",
    "attackdelay", "atkdelay", "hitdelay", "swingdelay", "shotcooldown", "firecooldown",
}
local ATK_NAME_SKIP = { "walkspeed", "walkspd", "movespeed", "maxhealth", "health", "jumppower", "speedboost" }

local function matchesAtkKeys(name, keys)
    local low = tostring(name or ""):lower()
    for _, skip in ipairs(ATK_NAME_SKIP) do
        if low:find(skip, 1, true) then return false end
    end
    for _, kw in ipairs(keys) do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

-- Remember the game's own value, then write base * mult (or base / mult for cooldowns).
local function boostAttribute(inst, name, mult, isCooldown)
    local cur = inst:GetAttribute(name)
    if type(cur) ~= "number" then return false end
    local rec = gadgets.atkSpeedBase[inst]
    if not rec then rec = {}; gadgets.atkSpeedBase[inst] = rec end
    local e = rec[name]
    local base
    if not e then
        base = cur -- first time we see it: this IS the game's own value
    elseif e.mult ~= mult then
        base = isCooldown and (cur * e.mult) or (cur / e.mult) -- undo the old multiplier first
    elseif math.abs(cur - e.applied) > 1e-6 then
        base = cur -- the game wrote its own new value: that IS the new base, multiply it
    else
        base = e.base
    end
    local applied = isCooldown and (base / mult) or (base * mult)
    rec[name] = { base = base, mult = mult, applied = applied }
    if cur ~= applied then pcall(function() inst:SetAttribute(name, applied) end) end
    return true
end

local function boostValueObject(obj, mult, isCooldown)
    local ok, cur = pcall(function() return obj.Value end)
    if not ok or type(cur) ~= "number" then return false end
    local e = gadgets.atkSpeedObjs[obj]
    local base
    if not e then
        base = cur
    elseif e.mult ~= mult then
        base = isCooldown and (cur * e.mult) or (cur / e.mult)
    elseif math.abs(cur - e.applied) > 1e-6 then
        base = cur -- the game wrote its own new value: that IS the new base
    else
        base = e.base
    end
    local applied = isCooldown and (base / mult) or (base * mult)
    gadgets.atkSpeedObjs[obj] = { base = base, mult = mult, applied = applied }
    if cur ~= applied then pcall(function() obj.Value = applied end) end
    return true
end

-- Put every original value straight back and forget them all.
gadgets.restoreAttackSpeed = function()
    for inst, rec in pairs(gadgets.atkSpeedBase) do
        if inst and inst.Parent then
            for name, e in pairs(rec) do pcall(function() inst:SetAttribute(name, e.base) end) end
        end
    end
    table.clear(gadgets.atkSpeedBase)
    for obj, e in pairs(gadgets.atkSpeedObjs) do
        if obj and obj.Parent then pcall(function() obj.Value = e.base end) end
    end
    table.clear(gadgets.atkSpeedObjs)
    gadgets.atkSpeedFound = 0
    if ui.atkSpeedBox and not ui.atkSpeedBox:IsFocused() then
        ui.atkSpeedBox.Text = tostring(state.attackSpeed) .. "x"
    end
end

local function scanAttackSpeedTargets(mult, deep)
    local found = 0
    local char = getChar()
    local hum = getHum()
    local targets = { LocalPlayer, char, hum, char and char:FindFirstChild("HumanoidRootPart") }
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then table.insert(targets, ls) end
    for _, inst in ipairs(targets) do
        if inst then
            local ok, attrs = pcall(function() return inst:GetAttributes() end)
            if ok and type(attrs) == "table" then
                for name in pairs(attrs) do
                    if matchesAtkKeys(name, ATK_SPEED_KEYS) then
                        if boostAttribute(inst, name, mult, false) then found += 1 end
                    elseif matchesAtkKeys(name, ATK_COOLDOWN_KEYS) then
                        if boostAttribute(inst, name, mult, true) then found += 1 end
                    end
                end
            end
        end
    end
    if not deep then return found end
    -- Deeper sweep: ValueBase objects + attributes anywhere on you or your stuff.
    -- GuiObjects are skipped on purpose - our own menu lives under the player and would
    -- eat the whole budget before the sweep ever reached the game's values.
    local scanned = 0
    local function sweep(container)
        if not container then return end
        local ok, kids = pcall(function() return container:GetDescendants() end)
        if not ok or type(kids) ~= "table" then return end
        for _, d in ipairs(kids) do
            -- Skip GUI: our own menu lives under the player and would eat the whole budget.
            if not (d:IsA("GuiObject") or d:IsA("LayerCollector") or d:IsA("UIComponent")) then
                scanned += 1
                if scanned > 700 then return end
                if d:IsA("NumberValue") or d:IsA("IntValue") then
                    if matchesAtkKeys(d.Name, ATK_SPEED_KEYS) then
                        if boostValueObject(d, mult, false) then found += 1 end
                    elseif matchesAtkKeys(d.Name, ATK_COOLDOWN_KEYS) then
                        if boostValueObject(d, mult, true) then found += 1 end
                    end
                else
                    local okA, attrs = pcall(function() return d:GetAttributes() end)
                    if okA and type(attrs) == "table" then
                        for name in pairs(attrs) do
                            if matchesAtkKeys(name, ATK_SPEED_KEYS) then
                                if boostAttribute(d, name, mult, false) then found += 1 end
                            elseif matchesAtkKeys(name, ATK_COOLDOWN_KEYS) then
                                if boostAttribute(d, name, mult, true) then found += 1 end
                            end
                        end
                    end
                end
            end
        end
    end
    pcall(sweep, char)
    pcall(sweep, getBackpack())
    pcall(sweep, ls)
    pcall(sweep, LocalPlayer:FindFirstChildOfClass("PlayerScripts"))
    pcall(sweep, LocalPlayer)
    return found
end

track(RunService.Heartbeat:Connect(function()
    if not state.attackSpeedOn then return end
    local now = os.clock()
    if gadgets.atkSpeedLastScan ~= nil and now - gadgets.atkSpeedLastScan < 0.2 then return end
    gadgets.atkSpeedScanCount = (gadgets.atkSpeedScanCount or 0) + 1
    local deep = (gadgets.atkSpeedScanCount % 5) == 1 -- deep sweep on the 1st pass and every 5th after
    gadgets.atkSpeedLastScan = now
    local mult = math.clamp(math.floor(state.attackSpeed), 1, 10)
    local n = scanAttackSpeedTargets(mult, deep)
    if n > gadgets.atkSpeedFound then gadgets.atkSpeedFound = n end
end))

gadgets.setAttackSpeed = function(delta)
    state.attackSpeed = math.clamp(math.floor(state.attackSpeed + (delta or 0)), 1, 10)
    if ui.atkSpeedBox and not ui.atkSpeedBox:IsFocused() then
        ui.atkSpeedBox.Text = tostring(state.attackSpeed) .. "x"
    end
    gadgets.atkSpeedLastScan = nil; gadgets.atkSpeedScanCount = 0 -- re-apply on the very next Heartbeat
    return state.attackSpeed
end
gadgets.setAttackSpeedValue = function(v)
    v = tonumber(v)
    state.attackSpeed = math.clamp(math.floor(v or state.attackSpeed), 1, 10)
    if ui.atkSpeedBox and not ui.atkSpeedBox:IsFocused() then
        ui.atkSpeedBox.Text = tostring(state.attackSpeed) .. "x"
    end
    gadgets.atkSpeedLastScan = nil; gadgets.atkSpeedScanCount = 0
    return state.attackSpeed
end

-- ============================================================================
--  QUI  —  AUTO TP
--  Pick where you belong: the game's SPAWN BASE, or a SET TP spot you saved
--  yourself. Switch Auto TP on and the moment you move about 5 studs away from it
--  you are teleported straight back to it, over and over.
-- ============================================================================
local QUI_LEASH = 5 -- studs: wander this far from the saved place and you snap back

-- Find the spawn you actually belong to: your team's spawn first, then any neutral one.
gadgets.findSpawnPart = function()
    local now = os.clock()
    local cached = gadgets.quiSpawnCache
    if cached and gadgets.quiSpawnCacheAt and now - gadgets.quiSpawnCacheAt < 5 then
        if cached.Parent then return cached end
    end
    local chosen, fallback
    local ok, kids = pcall(function() return workspace:GetDescendants() end)
    if ok and type(kids) == "table" then
        local scanned = 0
        local myTeam = LocalPlayer.Team
        for _, d in ipairs(kids) do
            scanned += 1
            if scanned > 3000 then break end
            if d:IsA("SpawnLocation") and d.Enabled ~= false then
                if d.Neutral == true then
                    fallback = fallback or d
                elseif myTeam and d.TeamColor == myTeam.TeamColor then
                    chosen = d
                    break
                else
                    fallback = fallback or d
                end
            end
        end
    end
    chosen = chosen or fallback
    gadgets.quiSpawnCache = chosen
    gadgets.quiSpawnCacheAt = now
    return chosen
end

-- Where Auto TP wants you to be: a CFrame standing ON TOP of the place, not inside it.
gadgets.quiDestination = function()
    if state.quiMode == "set" then return state.quiSetCF end
    local sp = gadgets.findSpawnPart()
    if not sp then return nil end
    local sizeY = 0
    pcall(function() sizeY = (sp.Size and sp.Size.Y) or 0 end)
    return sp.CFrame * CFrame.new(0, (sizeY / 2) + 3, 0)
end

gadgets.syncQuiUi = function()
    if ui.quiAutoPill then pcall(function() ui.quiAutoPill.set(state.autoTpOn == true, true) end) end
    if ui.quiSpawnBtn then pcall(function() ui.quiSpawnBtn.set(state.quiMode ~= "set", true) end) end
    if ui.quiSetBtn then pcall(function() ui.quiSetBtn.set(state.quiMode == "set", true) end) end
end

-- "set" saves exactly where you are standing the moment you tap it.
gadgets.setQuiMode = function(mode)
    mode = (mode == "set") and "set" or "spawn"
    if mode == "set" then
        local root = getRoot()
        if not root then
            if ui.quiStatusLabel then ui.quiStatusLabel.Text = "No character - cannot set TP" end
            return false
        end
        state.quiSetCF = root.CFrame
    end
    state.quiMode = mode
    gadgets.quiNextTp = 0
    gadgets.syncQuiUi()
    return true
end

gadgets.setAutoTp = function(on)
    state.autoTpOn = (on == true)
    gadgets.quiNextTp = 0
    gadgets.syncQuiUi()
    return state.autoTpOn
end

-- This Heartbeat is connected after the movement engines, so Auto TP always has the
-- final say about where you are standing.
track(RunService.Heartbeat:Connect(function()
    if not state.autoTpOn then return end
    local root, hum = getRoot(), getHum()
    if not root or not hum or hum.Health <= 0 then return end
    if state.trollRunning or gadgets.tpFlingTarget then return end
    local dest = gadgets.quiDestination()
    if not dest then
        if ui.quiStatusLabel then
            ui.quiStatusLabel.Text = (state.quiMode == "set") and "Set TP: nothing saved yet" or "No spawn found in this game"
        end
        return
    end
    local away = (root.Position - dest.Position).Magnitude
    if ui.quiStatusLabel then
        ui.quiStatusLabel.Text = string.format("%s | %.1f studs away",
            (state.quiMode == "set") and "Set TP" or "Spawn Base", away)
    end
    if away <= QUI_LEASH then return end
    local now = os.clock()
    if now < gadgets.quiNextTp then return end
    gadgets.quiNextTp = now + 0.25 -- never machine-gun the teleport
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = dest
end))

-- ============================================================================
--  Auto Farm Coins (Auto Walk to Coins!) & Auto Loot Engine (Close Distance, Tap/Hold, Optional TP Fallback + Stop TP!)
-- ============================================================================
local COIN_KEYS = { "coin", "cash", "money", "gem", "gold", "token", "dollar", "credit", "candy", "star", "orb", "buck", "yen", "reward" }
local LOOT_KEYS = {
    "chest", "box", "crate", "treasure", "safe", "loot", "drop", "pickup", "item",
    "gift", "present", "coin", "gem", "bag", "supply", "orb", "tree", "log", "wood",
    "stone", "rock", "ore", "coal", "mine", "bush", "plant", "herb", "berry", "scrap",
}

local function matchesKeywords(name, list)
    local low = name:lower()
    for _, kw in ipairs(list) do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

local function safeTriggerPrompt(prompt, holdMode)
    pcall(function()
        if holdMode or (prompt.HoldDuration and prompt.HoldDuration > 0.05 and type(fireproximityprompt) ~= "function") then
            prompt:InputHoldBegin()
            local dur = math.max(prompt.HoldDuration or 0.25, 0.1)
            task.delay(dur + 0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
        elseif type(fireproximityprompt) == "function" then
            fireproximityprompt(prompt)
        else
            prompt:InputHoldBegin()
            task.delay(0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
        end
    end)
end

local function safeTouchPart(part, root)
    pcall(function()
        if type(firetouchinterest) == "function" then
            firetouchinterest(root, part, 0)
            firetouchinterest(root, part, 1)
        end
    end)
end

task.spawn(function()
    local lastManualTarget = nil
    while not unloaded do
        if state.autoFarmCoins or state.autoLoot then
            local root, hum = getRoot(), getHum()
            if root and hum and hum.Health > 0 then
                local handled = 0
                local tpCandidatePos = nil
                local tpCandidateInst = nil

                -- 1. Auto Coins: Auto-WALK physically to coins & collect them!
                if state.autoFarmCoins then
                    local bestCoin, bestDist = nil, 260
                    local scanned = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        scanned += 1
                        if scanned > 900 then break end
                        if inst:IsA("BasePart") and not inst:IsA("Terrain") and not isPlayerChar(inst) and inst.Name ~= "ReCreateWalkBlock" and inst.Transparency < 1 then
                            local isCoin = (matchesKeywords(inst.Name, COIN_KEYS) or (inst.Parent and matchesKeywords(inst.Parent.Name, COIN_KEYS))) and inst.Size.Magnitude < 12
                            if isCoin then
                                local d = (inst.Position - root.Position).Magnitude
                                if d < bestDist then bestDist = d bestCoin = inst end
                            end
                        end
                    end
                    if bestCoin and bestCoin.Parent then
                        if bestDist <= 5 then
                            safeTouchPart(bestCoin, root)
                        else
                            hum:MoveTo(bestCoin.Position)
                            if bestCoin.Position.Y > root.Position.Y + 2.2 and bestDist < 10 then hum.Jump = true end
                        end
                        handled += 1
                    end
                end

                -- 2. Auto Loot (Close Distance + Tap/Hold + Optional TP Fallback for Boxes/Items/Trees/Stones/Coals + Stop TP!)
                if state.autoLoot then
                    local maxD = math.clamp(state.lootDistance, 5, 250)
                    local holdMode = state.lootHoldMode
                    local scanned = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        scanned += 1
                        if scanned > 900 then break end
                        if inst:IsA("ProximityPrompt") and inst.Enabled then
                            local parentObj = inst.Parent
                            local pName = (parentObj and parentObj.Name) or ""
                            local aName = inst.ActionText or ""
                            local oName = inst.ObjectText or ""
                            if matchesKeywords(pName .. " " .. aName .. " " .. oName, LOOT_KEYS) or (aName == "" and oName == "") then
                                local pos = parentObj and parentObj:IsA("BasePart") and parentObj.Position or (parentObj and parentObj:IsA("Model") and parentObj:GetPivot().Position)
                                if pos then
                                    local d = (pos - root.Position).Magnitude
                                    if d <= maxD then
                                        safeTriggerPrompt(inst, holdMode)
                                        if d > (inst.MaxActivationDistance + 1) and not tpCandidateInst then
                                            tpCandidateInst = parentObj; tpCandidatePos = pos
                                        end
                                        handled += 1
                                        if handled >= 4 then break end
                                    end
                                end
                            end
                        elseif inst:IsA("BasePart") and not inst:IsA("Terrain") and not isPlayerChar(inst) and inst.Name ~= "ReCreateWalkBlock" and inst.Transparency < 1 then
                            local d = (inst.Position - root.Position).Magnitude
                            if d > 1.5 and d <= maxD then
                                local isLootObj = (inst:FindFirstChildOfClass("TouchTransmitter") ~= nil or (inst:FindFirstChildWhichIsA("ClickDetector") ~= nil))
                                    and matchesKeywords(inst.Name, LOOT_KEYS) and inst.Size.Magnitude < 28
                                if isLootObj then
                                    safeTouchPart(inst, root)
                                    if not tpCandidateInst and lastManualTarget ~= inst then
                                        tpCandidateInst = inst; tpCandidatePos = inst.Position
                                    end
                                end
                            end
                        end
                    end

                    -- Optional TP Fallback (ONLY runs if TP Fallback ON AND Stop TP OFF!)
                    if state.lootTpFallback and not state.stopLootTp and tpCandidateInst and tpCandidatePos then
                        if lastManualTarget ~= tpCandidateInst then
                            lastManualTarget = tpCandidateInst
                            root.AssemblyLinearVelocity = Vector3.zero
                            root.CFrame = CFrame.new(tpCandidatePos + Vector3.new(0, 3.0, 2.5))
                            hum:MoveTo(tpCandidatePos)
                        end
                    elseif not tpCandidateInst then
                        lastManualTarget = nil
                    end
                end
            end
            task.wait(0.26)
        else
            lastManualTarget = nil
            task.wait(0.25)
        end
    end
end)

-- ============================================================================
--  Lighting & Camera Perspective & FIXED Free Cam (Zero Character Freeze!)
-- ============================================================================
local function saveOrigLighting()
    if not gadgets.origLighting then
        gadgets.origLighting = {
            clockTime = Lighting.ClockTime, brightness = Lighting.Brightness,
            ambient = Lighting.Ambient, outdoorAmbient = Lighting.OutdoorAmbient,
        }
    end
end

local function applyTimeOfDay(mode)
    saveOrigLighting()
    if mode == "Night" then
        Lighting.ClockTime = 0; Lighting.Brightness = 1.2
        Lighting.Ambient = Color3.fromRGB(35, 32, 58); Lighting.OutdoorAmbient = Color3.fromRGB(30, 28, 52)
    elseif mode == "Day" then
        Lighting.ClockTime = 13.5; Lighting.Brightness = 2.6
        Lighting.Ambient = Color3.fromRGB(165, 165, 175); Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 185)
    elseif gadgets.origLighting then
        Lighting.ClockTime = gadgets.origLighting.clockTime
        Lighting.Brightness = gadgets.origLighting.brightness
        Lighting.Ambient = gadgets.origLighting.ambient
        Lighting.OutdoorAmbient = gadgets.origLighting.outdoorAmbient
    end
end

local function applyPerspective(mode)
    if not gadgets.origCamPerspective then
        gadgets.origCamPerspective = {
            mode = LocalPlayer.CameraMode,
            minZoom = LocalPlayer.CameraMinZoomDistance,
            maxZoom = LocalPlayer.CameraMaxZoomDistance,
        }
    end
    state.forceThirdPerson = (mode == "Third")
    state.forceFirstPerson = (mode == "First")
    -- While you are spectating someone, the View loop owns CameraMode: it points the
    -- camera at THEIR character and uses this 1st/3rd choice to pick the perspective,
    -- so Force 1st / Force 3rd work through the other player instead of fighting it.
    if state.viewTarget then
        state.viewFirstPerson = state.forceFirstPerson
        if gadgets.syncViewPovButtons then pcall(gadgets.syncViewPovButtons) end
        if mode == "Third" then
            LocalPlayer.CameraMinZoomDistance = 10
            LocalPlayer.CameraMaxZoomDistance = math.max(24, gadgets.origCamPerspective.maxZoom)
        elseif mode == "Default" and gadgets.origCamPerspective then
            LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
            LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
        end
        return
    end
    if mode == "Third" then
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        LocalPlayer.CameraMinZoomDistance = 10
        LocalPlayer.CameraMaxZoomDistance = math.max(24, gadgets.origCamPerspective.maxZoom)
    elseif mode == "First" then
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
    elseif gadgets.origCamPerspective then
        LocalPlayer.CameraMode = gadgets.origCamPerspective.mode
        LocalPlayer.CameraMinZoomDistance = gadgets.origCamPerspective.minZoom
        LocalPlayer.CameraMaxZoomDistance = gadgets.origCamPerspective.maxZoom
    end
end

-- Free Cam: Character is NEVER frozen (walk with joystick & equip any tool freely!),
-- while the camera roams freely anywhere & looks anywhere through walls with full noclip!
gadgets.stopFreeCam = function()
    state.freeCam = false
    gadgets.freeCamPos = nil
    gadgets.freeCamTouchId = nil
    gadgets.freeCamTouchLast = nil
    gadgets.freeCamTouch2Id = nil
    gadgets.freeCamTouch2Last = nil
    local cam = getCamera()
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        local hum = getHum()
        if hum then cam.CameraSubject = hum end
    end
    gadgets.applySpeed()
end

track(UserInputService.InputBegan:Connect(function(input, gpe)
    if not state.freeCam or gpe then return end
    if input.UserInputType == Enum.UserInputType.Touch then
        local cam = getCamera()
        if cam and input.Position.X > cam.ViewportSize.X * 0.32 then
            if not gadgets.freeCamTouchId then
                gadgets.freeCamTouchId = input
                gadgets.freeCamTouchLast = input.Position
            elseif not gadgets.freeCamTouch2Id then
                gadgets.freeCamTouch2Id = input
                gadgets.freeCamTouch2Last = input.Position
            end
        end
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if not state.freeCam then return end
    if input == gadgets.freeCamTouchId and gadgets.freeCamTouchLast then
        local d = input.Position - gadgets.freeCamTouchLast
        gadgets.freeCamTouchLast = input.Position
        gadgets.freeCamYaw -= d.X * 0.006
        gadgets.freeCamPitch = math.clamp(gadgets.freeCamPitch - d.Y * 0.006, -1.48, 1.48)
    elseif input == gadgets.freeCamTouch2Id and gadgets.freeCamTouch2Last then
        local d = input.Position - gadgets.freeCamTouch2Last
        gadgets.freeCamTouch2Last = input.Position
        local rotCF = CFrame.Angles(gadgets.freeCamPitch, gadgets.freeCamYaw, 0)
        gadgets.freeCamPos += (rotCF.LookVector * d.Y + rotCF.RightVector * d.X) * 0.35
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input == gadgets.freeCamTouchId then
        gadgets.freeCamTouchId = nil
        gadgets.freeCamTouchLast = nil
    elseif input == gadgets.freeCamTouch2Id then
        gadgets.freeCamTouch2Id = nil
        gadgets.freeCamTouch2Last = nil
    end
end))

track(RunService.RenderStepped:Connect(function(dt)
    if not state.freeCam then return end
    local cam = getCamera()
    if not cam then return end
    if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
    if not gadgets.freeCamPos then
        gadgets.freeCamPos = cam.CFrame.Position
        local rx, ry = cam.CFrame:ToEulerAnglesYXZ()
        gadgets.freeCamPitch = rx; gadgets.freeCamYaw = ry
    end

    -- Look anywhere freely with Right-Click drag OR I/J/K/L OR Touch drag!
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local delta = UserInputService:GetMouseDelta()
        gadgets.freeCamYaw -= delta.X * 0.0048
        gadgets.freeCamPitch = math.clamp(gadgets.freeCamPitch - delta.Y * 0.0048, -1.48, 1.48)
    end
    local lookSpd = 2.1 * dt
    if UserInputService:IsKeyDown(Enum.KeyCode.J) then gadgets.freeCamYaw -= lookSpd end
    if UserInputService:IsKeyDown(Enum.KeyCode.L) then gadgets.freeCamYaw += lookSpd end
    if UserInputService:IsKeyDown(Enum.KeyCode.I) then gadgets.freeCamPitch = math.min(1.48, gadgets.freeCamPitch + lookSpd) end
    if UserInputService:IsKeyDown(Enum.KeyCode.K) then gadgets.freeCamPitch = math.max(-1.48, gadgets.freeCamPitch - lookSpd) end

    -- Roam freely anywhere through walls (Arrow keys, Right-Click+WASD, E/Q, or 2-finger touch drag!)
    local rotCF = CFrame.Angles(gadgets.freeCamPitch, gadgets.freeCamYaw, 0)
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.Up) then move += rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Down) then move -= rotCF.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Right) then move += rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Left) then move -= rotCF.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rotCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rotCF.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rotCF.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rotCF.RightVector end
    end
    if gadgets.freeCamTouch2Id then
        move += rotCF.LookVector * 0.75
    end

    if move.Magnitude > 0.01 then
        gadgets.freeCamPos += move.Unit * (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 130 or 62) * dt
    end
    cam.CFrame = CFrame.new(gadgets.freeCamPos) * rotCF
end))

-- ============================================================================
--  VIEW (Spectate any player: 1st person, 3rd person, or free look ANYWHERE!)
--  A small GUI with a very small down-arrow opens the player list; tapping a
--  name starts viewing them. Tapping the same name again stops the view.
-- ============================================================================
gadgets.stopView = function()
    state.viewTarget = nil
    state.viewFreeLook = false
    gadgets.viewTouchId = nil
    gadgets.viewTouchLast = nil
    local cam = getCamera()
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        if not state.freeCam then
            local hum = getHum()
            if hum then cam.CameraSubject = hum end
        end
    end
    -- Hand the camera back to your own character and your own perspective
    state.viewFirstPerson = false
    if gadgets.syncViewPovButtons then pcall(gadgets.syncViewPovButtons) end
    if not state.freeCam then
        if state.forceFirstPerson then applyPerspective("First")
        elseif state.forceThirdPerson then applyPerspective("Third")
        else applyPerspective("Default") end
    end
    if ui.viewTargetLabel then ui.viewTargetLabel.Text = "Viewing: None" end
    if gadgets.refreshViewList then pcall(gadgets.refreshViewList) end
end

gadgets.startView = function(target)
    if not target or target == LocalPlayer then return false end
    local tChar = target.Character
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not tChar or not tHum then return false end
    -- Free Cam and View both own the camera: View wins, Free Cam is stopped cleanly
    if state.freeCam and gadgets.stopFreeCam then gadgets.stopFreeCam() end
    if ui.mainToggles.freeCam then pcall(function() ui.mainToggles.freeCam.set(false, true) end) end
    state.viewTarget = target
    gadgets.viewYaw = 0
    gadgets.viewPitch = 0
    gadgets.viewDist = 12
    -- Force 1st already on? Then watch them in first person straight away.
    state.viewFirstPerson = (state.forceFirstPerson == true)
    if gadgets.syncViewPovButtons then pcall(gadgets.syncViewPovButtons) end
    if ui.viewTargetLabel then ui.viewTargetLabel.Text = "Viewing: " .. tostring(target.DisplayName or target.Name) end
    if gadgets.refreshViewList then pcall(gadgets.refreshViewList) end
    return true
end

-- Rebuild the player list (called whenever the list is opened or a player joins/leaves)
gadgets.refreshViewList = function()
    local scroll = ui.viewListScroll
    if not scroll or not scroll.Parent then return end
    for _, c in ipairs(scroll:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then table.insert(list, p) end
    end
    table.sort(list, function(a, b) return tostring(a.Name):lower() < tostring(b.Name):lower() end)
    if #list == 0 then
        local none = label(scroll, "No other players here", UDim2.new(1, 0, 0, 22), UDim2.new(), 10, theme.muted, true)
        none.ZIndex = 14
        return
    end
    for idx, p in ipairs(list) do
        local pl = p -- captured, so a later PlayerRemoving can never break this closure
        local btn, ctrl = makeTileBtn(scroll, tostring(pl.DisplayName or pl.Name), UDim2.new(1, 0, 0, 24), UDim2.new(), function()
            if state.viewTarget == pl then gadgets.stopView() else gadgets.startView(pl) end
        end, 10)
        btn.LayoutOrder = idx
        btn.ZIndex = 14
        if state.viewTarget == pl then ctrl.set(true, true) end -- silent: highlight only, never re-fire
    end
end

track(RunService.RenderStepped:Connect(function()
    local target = state.viewTarget
    if not target then return end
    if state.freeCam then return end -- Free Cam owns the camera; never fight it
    local cam = getCamera()
    if not cam then return end
    if not target.Parent then gadgets.stopView() return end

    local tChar = target.Character
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    local tHead = tChar and (tChar:FindFirstChild("Head") or tChar:FindFirstChild("HumanoidRootPart"))
    if not tChar or not tHum or not tHead or tHum.Health <= 0 then gadgets.stopView() return end

    if state.viewFreeLook then
        -- Orbit them and look freely anywhere (drag / right-mouse / I-J-K-L)
        if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
        gadgets.viewYaw = math.clamp(gadgets.viewYaw, -math.pi * 4, math.pi * 4)
        gadgets.viewPitch = math.clamp(gadgets.viewPitch, -1.45, 1.45)
        local rot = CFrame.Angles(gadgets.viewPitch, gadgets.viewYaw, 0)
        cam.CFrame = CFrame.new(tHead.Position - rot.LookVector * math.clamp(gadgets.viewDist, 1.5, 200)) * rot
    else
        -- 1st / 3rd person THROUGH THEIR character. Their Humanoid becomes the camera
        -- subject and CameraMode picks the perspective, so the main grid's Force 1st /
        -- Force 3rd tiles and this panel's 1st POV / 3rd POV buttons do the same thing.
        if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
        if cam.CameraSubject ~= tHum then cam.CameraSubject = tHum end
        local wantFirst = (state.viewFirstPerson or state.forceFirstPerson) == true
        local wantMode = wantFirst and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
        if LocalPlayer.CameraMode ~= wantMode then LocalPlayer.CameraMode = wantMode end
        if wantFirst and LocalPlayer.CameraMinZoomDistance ~= 0 then
            LocalPlayer.CameraMinZoomDistance = 0 -- let the camera get right into their head
        end
    end
end))

-- Keep this panel's 1st POV / 3rd POV buttons lit to match whatever is actually in use
-- (they can also be driven by the main grid's Force 1st / Force 3rd tiles).
gadgets.syncViewPovButtons = function()
    local first = (state.viewFirstPerson or state.forceFirstPerson) == true
    if ui.viewPov1stBtn then pcall(function() ui.viewPov1stBtn.set(first, true) end) end
    if ui.viewPov3rdBtn then pcall(function() ui.viewPov3rdBtn.set(not first, true) end) end
end

-- Free-look controls for the View camera (mouse wheel = zoom, drag / IJKL = look)
track(UserInputService.InputChanged:Connect(function(input, gpe)
    if not state.viewTarget or not state.viewFreeLook then return end
    if gpe and input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
    if input.UserInputType == Enum.UserInputType.MouseWheel then
        gadgets.viewDist = math.clamp(gadgets.viewDist - input.Position.Z * 2, 1.5, 200)
    end
end))

track(UserInputService.InputBegan:Connect(function(input, gpe)
    if not state.viewTarget or not state.viewFreeLook then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        gadgets.viewDrag = true
    elseif input.UserInputType == Enum.UserInputType.Touch and not gpe then
        gadgets.viewTouchId = input
        gadgets.viewTouchLast = input.Position
    end
end))

track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then gadgets.viewDrag = false end
    if input == gadgets.viewTouchId then gadgets.viewTouchId = nil gadgets.viewTouchLast = nil end
end))

track(UserInputService.InputChanged:Connect(function(input, gpe)
    if not state.viewTarget or not state.viewFreeLook then return end
    if gadgets.viewDrag and input.UserInputType == Enum.UserInputType.MouseMovement then
        gadgets.viewYaw = gadgets.viewYaw - input.Delta.X * 0.005
        gadgets.viewPitch = math.clamp(gadgets.viewPitch - input.Delta.Y * 0.005, -1.45, 1.45)
    elseif input == gadgets.viewTouchId and input.UserInputType == Enum.UserInputType.Touch then
        local last = gadgets.viewTouchLast or input.Position
        gadgets.viewYaw = gadgets.viewYaw - (input.Position.X - last.X) * 0.008
        gadgets.viewPitch = math.clamp(gadgets.viewPitch - (input.Position.Y - last.Y) * 0.008, -1.45, 1.45)
        gadgets.viewTouchLast = input.Position
    end
end))

track(RunService.RenderStepped:Connect(function(dt)
    if not state.viewTarget or not state.viewFreeLook then return end
    local k = 1.9 * (dt or 0.016)
    if UserInputService:IsKeyDown(Enum.KeyCode.J) then gadgets.viewYaw -= k end
    if UserInputService:IsKeyDown(Enum.KeyCode.L) then gadgets.viewYaw += k end
    if UserInputService:IsKeyDown(Enum.KeyCode.I) then gadgets.viewPitch = math.clamp(gadgets.viewPitch + k, -1.45, 1.45) end
    if UserInputService:IsKeyDown(Enum.KeyCode.K) then gadgets.viewPitch = math.clamp(gadgets.viewPitch - k, -1.45, 1.45) end
end))

-- ============================================================================
--  Common Roblox Entity Detection Engine (Players, NPCs, Anomalies, Roles, Slapper!)
-- ============================================================================
local ROLE_WEAPONS = {
    Murderer = { "knife", "murderer", "blade", "dagger", "machete", "scythe" },
    Sheriff  = { "gun", "revolver", "pistol", "sheriff", "deagle", "magnum" },
    Imposter = { "imposter", "impostor", "sabotage", "killer", "traitor" },
    Slapper  = {
        "slap", "slapper", "glove", "extended", "za hand", "god's hand", "godhand",
        "overkill", "reaper", "killstreak", "one shot", "shukuchi", "tableflip",
        "brick", "snow", "pusher", "booster", "default", "mitten", "swapper", "bob",
    },
}
local SLAP_KEYS = {
    "slap", "slapper", "slaps", "slapping", "slap battles", "slapstick", "glove",
    "killstreak", "za hand", "god's hand", "godhand", "extended", "shukuchi",
    "tableflip", "overkill", "reaper", "one shot",
}

-- Is THIS player performing a slap action right now? (any game with slap animations!)
local function isSlappingNow(player)
    local char = player.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if hum:GetAttribute("Slapping") == true or hum:GetAttribute("isSlapping") == true then return true end
    if player:GetAttribute("Slapping") == true then return true end
    local ok, tracks = pcall(function() return hum:GetPlayingAnimationTracks() end)
    if ok and type(tracks) == "table" then
        for _, tr in ipairs(tracks) do
            local nm = ""
            pcall(function() nm = tostring(tr.Name or ""):lower() end)
            local aid = ""
            pcall(function() aid = tostring(tr.Animation and tr.Animation.AnimationId or ""):lower() end)
            if nm:find("slap", 1, true) or aid:find("slap", 1, true) then return true end
        end
    end
    return false
end

local UNSAFE_NPC_KEYS = {
    "anomaly", "monster", "entity", "killer", "boss", "zombie", "enemy", "hostile",
    "chaser", "stalker", "demon", "beast", "hunter", "mimic", "seek", "figure",
    "rush", "ambush", "screech", "nextbot", "slender", "wendigo", "skinwalker",
    "ghost", "shadow", "creepy", "scary", "murder", "imposter", "creature", "mutant",
}
local ANOMALY_KEYS = {
    "anomaly", "monster", "entity", "creature", "beast", "demon", "stalker",
    "mimic", "nextbot", "seek", "figure", "rush", "ambush", "wendigo", "skinwalker", "slender",
}

local function hasMatchingTool(player, keywords)
    local function scan(container)
        if not container then return false end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local nm = item.Name:lower()
                for _, kw in ipairs(keywords) do
                    if nm:find(kw, 1, true) then return true end
                end
            end
        end
        return false
    end
    if player.Character and scan(player.Character) then return true end
    return scan(player:FindFirstChildOfClass("Backpack"))
end

local function getPlayerRole(player)
    local attrRole = player:GetAttribute("Role") or player:GetAttribute("TeamRole") or player:GetAttribute("Class")
    if type(attrRole) == "string" and attrRole ~= "" then
        local low = attrRole:lower()
        if low:find("murder") then return "Murderer" end
        if low:find("sheriff") then return "Sheriff" end
        if low:find("impost") or low:find("killer") or low:find("traitor") then return "Imposter" end
    end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, child in ipairs(ls:GetChildren()) do
            if child:IsA("StringValue") then
                local low = child.Value:lower()
                if low:find("murder") then return "Murderer" end
                if low:find("sheriff") then return "Sheriff" end
                if low:find("impost") then return "Imposter" end
            end
        end
    end
    if player.Team then
        local tn = player.Team.Name:lower()
        if tn:find("murder") then return "Murderer" end
        if tn:find("sheriff") then return "Sheriff" end
        if tn:find("impost") then return "Imposter" end
    end
    if hasMatchingTool(player, ROLE_WEAPONS.Murderer) then return "Murderer" end
    if hasMatchingTool(player, ROLE_WEAPONS.Sheriff) then return "Sheriff" end
    if hasMatchingTool(player, ROLE_WEAPONS.Imposter) then return "Imposter" end
    -- Slapper Detection — works in ANY game that has slap actions, not just Slap Battles:
    -- glove / slap tools, Slaps or Killstreaks leaderstats, Glove/Slapper/Slaps attributes,
    -- and a live slap animation or "Slapping" attribute while they are actually swinging!
    local attrGlove = player:GetAttribute("Glove") or player:GetAttribute("Slapper")
        or player:GetAttribute("Slaps") or player:GetAttribute("Slap")
        or player:GetAttribute("EquippedGlove") or player:GetAttribute("SelectedGlove")
        or player:GetAttribute("Killstreak") or player:GetAttribute("SlapPower")
    if attrGlove and tostring(attrGlove) ~= "" then return "Slapper" end
    if ls then
        local slaps = ls:FindFirstChild("Slaps") or ls:FindFirstChild("Glove")
            or ls:FindFirstChild("Killstreaks") or ls:FindFirstChild("Slap")
        if slaps then return "Slapper" end
    end
    if isSlappingNow(player) then return "Slapper" end
    if hasMatchingTool(player, ROLE_WEAPONS.Slapper) then return "Slapper" end
    return nil
end

local function isUnsafeNameOrAttr(inst)
    if inst:GetAttribute("Hostile") == true or inst:GetAttribute("Unsafe") == true or inst:GetAttribute("Safe") == false then return true end
    if inst:GetAttribute("Safe") == true or inst:GetAttribute("Friendly") == true then return false end
    return matchesKeywords(inst.Name, UNSAFE_NPC_KEYS)
end

local function isAnomalyModel(inst)
    for _, tag in ipairs({ "Anomaly", "Monster", "Entity", "Nextbot" }) do
        if CollectionService:HasTag(inst, tag) then return true end
    end
    return matchesKeywords(inst.Name, ANOMALY_KEYS)
end

-- Does THIS game have slap actions at all? Bounded scan + cached (re-checked every 10s
-- while nothing is found yet, so a game that streams slap content in late still gets caught).
local function detectSlapGame()
    if gadgets.slapGameCache == true then return true end
    local now = os.clock()
    -- Only trust a cached "no" for 10s, so a game that streams slap content in late is still caught.
    if gadgets.slapGameCache ~= nil and gadgets.slapGameCacheAt and (now - gadgets.slapGameCacheAt) < 10 then
        return false
    end
    gadgets.slapGameCacheAt = now
    local found = false
    local scanned = 0
    local function scanContainer(container)
        if not container or found then return end
        for _, inst in ipairs(container:GetDescendants()) do
            scanned += 1
            if scanned > 1200 then return end
            local low = tostring(inst.Name or ""):lower()
            for _, kw in ipairs(SLAP_KEYS) do
                if low:find(kw, 1, true) then found = true return end
            end
            if inst:IsA("ProximityPrompt") then
                local at = tostring(inst.ActionText or ""):lower()
                local ot = tostring(inst.ObjectText or ""):lower()
                if at:find("slap", 1, true) or ot:find("slap", 1, true) then found = true return end
            end
        end
    end
    local rs = nil
    pcall(function() rs = game:GetService("ReplicatedStorage") end)
    pcall(scanContainer, rs)
    if not found then pcall(scanContainer, LocalPlayer:FindFirstChildOfClass("Backpack")) end
    if not found then pcall(scanContainer, getChar()) end
    if not found then pcall(scanContainer, workspace) end
    if not found then
        for _, p in ipairs(Players:GetPlayers()) do
            if p:GetAttribute("Glove") or p:GetAttribute("Slapper") or p:GetAttribute("Slaps") then found = true break end
            local pls = p:FindFirstChild("leaderstats")
            if pls and (pls:FindFirstChild("Slaps") or pls:FindFirstChild("Glove") or pls:FindFirstChild("Killstreaks")) then found = true break end
        end
    end
    gadgets.slapGameCache = found
    return found
end

local function scanGameEntities()
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or Vector3.zero
    local result = {
        players = {}, npcs = {}, anomalies = {},
        counts = { Player = 0, NPC = 0, Anomaly = 0, Imposter = 0, Murderer = 0, Sheriff = 0, Slapper = 0 },
        nearestDist = nil,
        slapGame = detectSlapGame(), -- does this game actually have slap actions?
    }
    local function noteDist(d)
        if not result.nearestDist or d < result.nearestDist then result.nearestDist = d end
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local pr = p.Character:FindFirstChild("HumanoidRootPart")
            local ph = p.Character:FindFirstChildOfClass("Humanoid")
            if pr and ph and ph.Health > 0 then
                local d = (pr.Position - myPos).Magnitude
                local role = getPlayerRole(p)
                table.insert(result.players, { player = p, name = p.DisplayName, pos = pr.Position, dist = d, role = role })
                result.counts.Player += 1
                if role and result.counts[role] ~= nil then result.counts[role] += 1 end
                noteDist(d)
            end
        end
    end

    local seenModels = {}
    local scanned = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        scanned += 1
        if scanned > 900 then break end
        if inst:IsA("Model") and not seenModels[inst] and not isPlayerChar(inst) and inst ~= getChar() then
            local hum = inst:FindFirstChildOfClass("Humanoid")
            local hrp = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChild("Head")
            if isAnomalyModel(inst) and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            elseif hum and hum.Health > 0 and hrp then
                seenModels[inst] = true
                local d = (hrp.Position - myPos).Magnitude
                table.insert(result.npcs, { model = inst, name = inst.Name, pos = hrp.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.NPC += 1
                noteDist(d)
            end
        elseif inst:IsA("BasePart") and not seenModels[inst] and not isPlayerChar(inst) and inst.Parent and inst.Parent ~= workspace then
            if isAnomalyModel(inst) and not inst:IsA("Terrain") and inst.Size.Magnitude > 2 then
                seenModels[inst] = true
                local d = (inst.Position - myPos).Magnitude
                table.insert(result.anomalies, { model = inst, name = inst.Name, pos = inst.Position, dist = d, safe = not isUnsafeNameOrAttr(inst) })
                result.counts.Anomaly += 1
                noteDist(d)
            end
        end
    end
    return result
end

local function formatDist1mTo1km(studs)
    if not studs then return "--" end
    local meters = math.clamp(math.floor(studs * 0.28 + 0.5), 1, 1000)
    if meters >= 1000 then return "1km"
    elseif meters >= 100 then return string.format("%.2fkm", meters / 1000) end
    return tostring(meters) .. "m"
end

-- ============================================================================
--  Tools: Click TP, 4-Second TP Fling + Auto Return, Noclip Tool, Detect Tool
-- ============================================================================

-- 1. Click TP Tool
local function removeClickTpTool()
    if gadgets.clickTpConn then pcall(function() gadgets.clickTpConn:Disconnect() end) gadgets.clickTpConn = nil end
    if gadgets.clickTpTool then gadgets.clickTpTool:Destroy() gadgets.clickTpTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Click TP Tool") then c:FindFirstChild("Click TP Tool"):Destroy() end
    end
end

local function giveClickTpTool()
    removeClickTpTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Click TP Tool", RequiresHandle = false, ToolTip = "Tap/click anywhere to teleport" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.3, 0.9, 0.3), Material = Enum.Material.Neon, Color = theme.accent, CanCollide = false, Massless = true }, tool)
    gadgets.clickTpTool = tool
    gadgets.clickTpConn = tool.Activated:Connect(function()
        local root, cam = getRoot(), getCamera()
        if not root or not cam then return end
        local mp = UserInputService:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        if getChar() then params.FilterDescendantsInstances = { getChar() } end
        local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
        local targetPos = res and res.Position or (ray.Origin + ray.Direction * 60)
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3.2, 0))
    end)
end

-- 2. Fused 4-Second High-Speed TP Fling Tool + Auto Return (Fused SET TP + Return!)
local function stopTpFlingAndReturn()
    local ret = gadgets.tpFlingReturnCF
    gadgets.tpFlingTarget = nil
    gadgets.tpFlingReturnCF = nil
    gadgets.tpFlingEndTime = 0
    local root, hum = getRoot(), getHum()
    if root then
        root.AssemblyAngularVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        if ret then root.CFrame = ret end
    end
    if hum then
        hum.AutoRotate = true
        hum.PlatformStand = false
    end
end

local function removeTpFlingTool()
    stopTpFlingAndReturn()
    for _, c in ipairs(gadgets.tpFlingConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.tpFlingConns)
    if gadgets.tpFlingTool then gadgets.tpFlingTool:Destroy() gadgets.tpFlingTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("TP Fling Tool") then c:FindFirstChild("TP Fling Tool"):Destroy() end
    end
end

local function pickPlayerOnTapOrAim()
    local root, cam = getRoot(), getCamera()
    if not root or not cam then return nil end
    local mp = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mp.X, mp.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if getChar() then params.FilterDescendantsInstances = { getChar() } end
    local res = workspace:Raycast(ray.Origin, ray.Direction * 160, params)
    if res and res.Instance then
        local m = res.Instance:FindFirstAncestorOfClass("Model")
        local p = m and Players:GetPlayerFromCharacter(m)
        if p and p ~= LocalPlayer then return p end
    end
    local best, bestDist = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tRoot = p.Character:FindFirstChild("HumanoidRootPart")
            local tHum = p.Character:FindFirstChildOfClass("Humanoid")
            if tRoot and tHum and tHum.Health > 0 then
                local d = (tRoot.Position - root.Position).Magnitude
                local dot = ray.Direction.Unit:Dot((tRoot.Position - ray.Origin).Unit)
                if dot > 0.72 and d < bestDist then bestDist = d best = p end
            end
        end
    end
    return best
end

local function giveTpFlingTool()
    removeTpFlingTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "TP Fling Tool", RequiresHandle = false, ToolTip = "Tap player: 4s high-speed fling then TP back!" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.8, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.tpFlingTool = tool
    table.insert(gadgets.tpFlingConns, tool.Activated:Connect(function()
        if gadgets.tpFlingTarget then return end -- already in active 4s fling
        local root = getRoot()
        local p = pickPlayerOnTapOrAim()
        if root and p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            -- Save exact starting position (fused SET TP + Return after 4s!)
            gadgets.tpFlingReturnCF = root.CFrame
            gadgets.tpFlingTarget = p
            gadgets.tpFlingEndTime = os.clock() + 4.0
            root.CFrame = p.Character.HumanoidRootPart.CFrame + Vector3.new(0, 0.5, 0)
        end
    end))
    table.insert(gadgets.tpFlingConns, tool.Unequipped:Connect(function()
        stopTpFlingAndReturn()
    end))
end

-- 3. Noclip Tool (Equip = Noclip ON, Unequip = Noclip OFF!)
local function removeNoclipTool()
    state.noclipToolActive = false
    for _, c in ipairs(gadgets.noclipConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.noclipConns)
    if gadgets.noclipTool then gadgets.noclipTool:Destroy() gadgets.noclipTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Noclip Tool") then c:FindFirstChild("Noclip Tool"):Destroy() end
    end
    gadgets.syncNoclipNow()
end

local function giveNoclipTool()
    removeNoclipTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Noclip Tool", RequiresHandle = false, ToolTip = "Equip for Noclip — unequip turns Noclip OFF" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.75, 0.35), Material = Enum.Material.Neon, Color = theme.accent, CanCollide = false, Massless = true }, tool)
    gadgets.noclipTool = tool
    table.insert(gadgets.noclipConns, tool.Equipped:Connect(function() state.noclipToolActive = true end))
    table.insert(gadgets.noclipConns, tool.Unequipped:Connect(function() state.noclipToolActive = false gadgets.syncNoclipNow() end))
end

-- 5. Detect Tool (opens Detection panel while held!)
local function removeDetectTool()
    for _, c in ipairs(gadgets.detectConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.detectConns)
    if gadgets.detectTool then gadgets.detectTool:Destroy() gadgets.detectTool = nil end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c and c:FindFirstChild("Detect Tool") then c:FindFirstChild("Detect Tool"):Destroy() end
    end
    if ui.detectPanel then ui.detectPanel.Visible = false end
end

local function refreshDetectionPanel()
    if not ui.detectPanel or not ui.detectPanel.Visible then return end
    local scan = scanGameEntities()
    local c = scan.counts
    if ui.detectLabels.Player then ui.detectLabels.Player.Text = "Player: " .. tostring(c.Player) end
    if ui.detectLabels.NPC then
        ui.detectLabels.NPC.Text = "NPC: " .. tostring(c.NPC)
        ui.detectLabels.NPC.TextColor3 = c.NPC > 0 and theme.white or theme.muted
    end
    if ui.detectLabels.NPCBadge then
        if c.NPC > 0 then
            local anyUnsafe = false
            for _, n in ipairs(scan.npcs) do if not n.safe then anyUnsafe = true break end end
            ui.detectLabels.NPCBadge.Text = anyUnsafe and "Unsafe" or "Safe"
            ui.detectLabels.NPCBadge.TextColor3 = anyUnsafe and theme.red or theme.green
        else ui.detectLabels.NPCBadge.Text = "" end
    end
    if ui.detectLabels.Anomaly then
        ui.detectLabels.Anomaly.Text = "Anomaly: " .. tostring(c.Anomaly)
        ui.detectLabels.Anomaly.TextColor3 = c.Anomaly > 0 and theme.red or theme.muted
    end
    if ui.detectLabels.AnomalyBadge then
        if c.Anomaly > 0 then
            local anySafe = false
            for _, a in ipairs(scan.anomalies) do if a.safe then anySafe = true break end end
            ui.detectLabels.AnomalyBadge.Text = anySafe and "Safe" or "Unsafe"
            ui.detectLabels.AnomalyBadge.TextColor3 = anySafe and theme.green or theme.red
        else ui.detectLabels.AnomalyBadge.Text = "" end
    end
    if ui.detectLabels.Imposter then ui.detectLabels.Imposter.Text = "Imposter: " .. tostring(c.Imposter) end
    if ui.detectLabels.Murderer then ui.detectLabels.Murderer.Text = "Murderer: " .. tostring(c.Murderer) end
    if ui.detectLabels.Sheriff  then ui.detectLabels.Sheriff.Text  = "Sheriff: " .. tostring(c.Sheriff) end
    if ui.detectLabels.Slapper  then
        ui.detectLabels.Slapper.Text = "Slapper: " .. tostring(c.Slapper)
        ui.detectLabels.Slapper.TextColor3 = c.Slapper > 0 and theme.gold or theme.muted
    end
    if ui.detectLabels["Slap Action"] then
        local yes = scan.slapGame == true
        ui.detectLabels["Slap Action"].Text = "Slap Action: " .. (yes and "Yes" or "No")
        ui.detectLabels["Slap Action"].TextColor3 = yes and theme.gold or theme.muted
    end
    if ui.detectDistLabel and ui.detectDistBar then
        ui.detectDistLabel.Text = "Dist: " .. formatDist1mTo1km(scan.nearestDist)
        local ratio = scan.nearestDist and math.clamp(1 - (scan.nearestDist / 1200), 0.08, 1) or 0
        ui.detectDistBar.Size = UDim2.new(ratio, 0, 1, 0)
    end
end

local function giveDetectTool()
    removeDetectTool()
    local bp = getBackpack()
    if not bp then return end
    local tool = make("Tool", { Name = "Detect Tool", RequiresHandle = false, ToolTip = "Hold to open Detection panel" }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.7, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.detectTool = tool
    table.insert(gadgets.detectConns, tool.Equipped:Connect(function()
        if ui.detectPanel then ui.detectPanel.Visible = true refreshDetectionPanel() end
    end))
    table.insert(gadgets.detectConns, tool.Unequipped:Connect(function()
        if ui.detectPanel then ui.detectPanel.Visible = false end
    end))
    table.insert(gadgets.detectConns, task.spawn(function()
        while not unloaded and gadgets.detectTool and gadgets.detectTool.Parent do
            refreshDetectionPanel()
            task.wait(0.35)
        end
    end))
end

-- 6. Aura Farming Tool (Vanish on a spot — whenever the joystick moves you TP there!)
--    Gives a real Tool when the game HAS an inventory (Backpack). When the game has NO
--    inventory option, no Tool is created and the small Aura GUI does the exact same job.
gadgets.removeAuraFarmTool = function()
    if gadgets.setAuraActive then gadgets.setAuraActive(false) end -- dropping the tool = off
    for _, c in ipairs(gadgets.auraConns) do pcall(function() c:Disconnect() end) end
    table.clear(gadgets.auraConns)
    if gadgets.auraTool then
        pcall(function() gadgets.auraTool:Destroy() end)
        gadgets.auraTool = nil
    end
    for _, c in ipairs({ getBackpack(), getChar() }) do
        if c then
            local found = c:FindFirstChild("Aura Farming")
            if found then pcall(function() found:Destroy() end) end
        end
    end
end

gadgets.giveAuraFarmTool = function()
    gadgets.removeAuraFarmTool()
    local bp = getBackpack()
    if not bp then return false end -- No inventory in this game -> the small Aura GUI takes over!
    local tool = make("Tool", {
        Name = "Aura Farming",
        RequiresHandle = false,
        ToolTip = "Equip: move the joystick and you teleport instead of walk (0.5 - 25 studs)!",
    }, bp)
    make("Part", { Name = "Handle", Size = Vector3.new(0.35, 0.8, 0.35), Material = Enum.Material.Neon, Color = theme.accentHi, CanCollide = false, Massless = true }, tool)
    gadgets.auraTool = tool
    -- Equipping the tool IS the on switch; unequipping is the off switch.
    table.insert(gadgets.auraConns, tool.Equipped:Connect(function()
        gadgets.setAuraActive(true)
        if ui.auraPanel then ui.auraPanel.Visible = true end
    end))
    table.insert(gadgets.auraConns, tool.Unequipped:Connect(function()
        gadgets.setAuraActive(false)
    end))
    -- Put it straight in your hand so the tile does something immediately; from then on
    -- every re-equip switches it back on and every unequip switches it off.
    local hum2 = getHum()
    if hum2 then pcall(function() hum2:EquipTool(tool) end) end
    return true
end

-- ============================================================================
--  ESP System (Highlights, Skeleton, Name, Distance, + Box/Treasure ESP!)
-- ============================================================================
local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", CFrame.new(0, 0, 0), "Torso", CFrame.new(0, 1, 0) },
    { "Torso", CFrame.new(0, 1, 0), "Torso", CFrame.new(0, -1, 0) },
    { "Torso", CFrame.new(-1, 0.8, 0), "Left Arm", CFrame.new(0, 0.8, 0) },
    { "Left Arm", CFrame.new(0, 0.8, 0), "Left Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(1, 0.8, 0), "Right Arm", CFrame.new(0, 0.8, 0) },
    { "Right Arm", CFrame.new(0, 0.8, 0), "Right Arm", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(-0.5, -1, 0), "Left Leg", CFrame.new(0, 0.8, 0) },
    { "Left Leg", CFrame.new(0, 0.8, 0), "Left Leg", CFrame.new(0, -0.8, 0) },
    { "Torso", CFrame.new(0.5, -1, 0), "Right Leg", CFrame.new(0, 0.8, 0) },
    { "Right Leg", CFrame.new(0, 0.8, 0), "Right Leg", CFrame.new(0, -0.8, 0) },
}

local function makeLine2D(parent, col, thick)
    return make("Frame", {
        Size = UDim2.fromOffset(0, thick), BackgroundColor3 = col or theme.accentHi,
        BorderSizePixel = 0, Visible = false, ZIndex = 4,
    }, parent)
end

local function posLine2D(frame, p1, p2, thick)
    local d = (p2 - p1).Magnitude
    frame.Size = UDim2.fromOffset(d, thick or 1.5)
    frame.Position = UDim2.fromOffset(p1.X, p1.Y)
    frame.Rotation = math.deg(math.atan2(p2.Y - p1.Y, p2.X - p1.X))
    frame.Visible = true
end

local function getOrCreateEsp(plr)
    local e = gadgets.espPlayers[plr]
    if e then return e end
    local hl = make("Highlight", {
        Adornee = nil, Enabled = false,
        FillColor = theme.accent, FillTransparency = 0.6,
        OutlineColor = theme.white, OutlineTransparency = 0.1,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, highlightFolder)
    local lbl = make("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 20), AnchorPoint = Vector2.new(0.5, 1),
        Font = Enum.Font.GothamBold, Text = "", TextColor3 = theme.white, TextSize = 12,
        TextStrokeTransparency = 0.15, TextStrokeColor3 = theme.bgDark, Visible = false, ZIndex = 5,
    }, ui.gui)
    e = { highlight = hl, label = lbl, bones = {} }
    gadgets.espPlayers[plr] = e
    return e
end

local function removeEsp(plr)
    local e = gadgets.espPlayers[plr]
    if not e then return end
    if e.highlight then e.highlight:Destroy() end
    if e.label then e.label:Destroy() end
    for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    gadgets.espPlayers[plr] = nil
end

local TREASURE_KEYS = { "box", "chest", "treasure", "crate", "safe", "gift", "present", "loot", "vault", "case", "cache", "coffer" }

local function clearBoxEsp()
    for adornee, data in pairs(gadgets.espBoxes) do
        if data.hl then data.hl:Destroy() end
        if data.lbl then data.lbl:Destroy() end
        gadgets.espBoxes[adornee] = nil
    end
end

local boxScanTimer = 0
track(RunService.RenderStepped:Connect(function(dt)
    local cam, myRoot = getCamera(), getRoot()
    if not cam then return end

    -- Player ESP
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local e = getOrCreateEsp(plr)
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hrp and hum and hum.Health > 0 then
                if state.espHighlights then
                    e.highlight.Adornee = char
                    e.highlight.Enabled = true
                    e.highlight.FillColor = theme.accent
                else e.highlight.Enabled = false end
                if state.espName or state.espDistance then
                    local head = char:FindFirstChild("Head") or hrp
                    local sp = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2.4, 0))
                    if sp.Z > 0 then
                        local txt = state.espName and plr.DisplayName or ""
                        if state.espDistance then
                            local d = myRoot and math.floor((hrp.Position - myRoot.Position).Magnitude) or 0
                            txt = (txt ~= "" and (txt .. " ") or "") .. "[" .. tostring(d) .. "m]"
                        end
                        e.label.Text = txt; e.label.Position = UDim2.fromOffset(sp.X, sp.Y); e.label.Visible = true
                    else e.label.Visible = false end
                else e.label.Visible = false end
                if state.espSkeleton then
                    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
                    local bones = isR15 and R15_BONES or R6_BONES
                    while #e.bones < #bones do table.insert(e.bones, makeLine2D(ui.gui, theme.accentHi, 1.8)) end
                    for idx, bone in ipairs(bones) do
                        local seg = e.bones[idx]
                        local spA, spB
                        if isR15 then
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[2])
                            if pA and pB then spA = cam:WorldToViewportPoint(pA.Position) spB = cam:WorldToViewportPoint(pB.Position) end
                        else
                            local pA, pB = char:FindFirstChild(bone[1]), char:FindFirstChild(bone[3])
                            if pA and pB then spA = cam:WorldToViewportPoint((pA.CFrame * bone[2]).Position) spB = cam:WorldToViewportPoint((pB.CFrame * bone[4]).Position) end
                        end
                        if spA and spB and spA.Z > 0 and spB.Z > 0 then
                            seg.BackgroundColor3 = theme.accentHi
                            posLine2D(seg, Vector2.new(spA.X, spA.Y), Vector2.new(spB.X, spB.Y), 1.8)
                        else seg.Visible = false end
                    end
                    for idx = #bones + 1, #e.bones do e.bones[idx].Visible = false end
                else
                    for _, seg in ipairs(e.bones) do seg.Visible = false end
                end
            else
                e.highlight.Enabled = false; e.label.Visible = false
                for _, seg in ipairs(e.bones) do seg.Visible = false end
            end
        end
    end

    -- Box / Treasure ESP
    if not state.espBox then
        if next(gadgets.espBoxes) ~= nil then clearBoxEsp() end
    else
        boxScanTimer -= dt
        if boxScanTimer <= 0 then
            boxScanTimer = 0.75
            local activeSet = {}
            local scanned = 0
            for _, inst in ipairs(workspace:GetDescendants()) do
                scanned += 1
                if scanned > 900 then break end
                if inst:IsA("BasePart") and not inst:IsA("Terrain") and not isPlayerChar(inst) and inst.Name ~= "ReCreateWalkBlock" then
                    local target = inst
                    if inst.Parent and inst.Parent:IsA("Model") and matchesKeywords(inst.Parent.Name, TREASURE_KEYS) then
                        target = inst.Parent
                    elseif not matchesKeywords(inst.Name, TREASURE_KEYS) then
                        target = nil
                    end
                    if target and not activeSet[target] then
                        activeSet[target] = true
                        if not gadgets.espBoxes[target] then
                            local hl = make("Highlight", {
                                Adornee = target, Enabled = true,
                                FillColor = theme.gold, FillTransparency = 0.55,
                                OutlineColor = theme.white, OutlineTransparency = 0.05,
                                DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                            }, highlightFolder)
                            local lbl = make("TextLabel", {
                                BackgroundTransparency = 1, Size = UDim2.fromOffset(180, 18), AnchorPoint = Vector2.new(0.5, 1),
                                Font = Enum.Font.GothamBold, Text = target.Name, TextColor3 = theme.gold, TextSize = 11,
                                TextStrokeTransparency = 0.15, TextStrokeColor3 = theme.bgDark, Visible = false, ZIndex = 5,
                            }, ui.gui)
                            gadgets.espBoxes[target] = { hl = hl, lbl = lbl }
                        end
                    end
                end
            end
            for adornee, data in pairs(gadgets.espBoxes) do
                if not activeSet[adornee] or not adornee.Parent then
                    if data.hl then data.hl:Destroy() end
                    if data.lbl then data.lbl:Destroy() end
                    gadgets.espBoxes[adornee] = nil
                end
            end
        end
        for adornee, data in pairs(gadgets.espBoxes) do
            if adornee and adornee.Parent then
                local pos = adornee:IsA("BasePart") and adornee.Position or adornee:GetPivot().Position
                local sp = cam:WorldToViewportPoint(pos + Vector3.new(0, 2.2, 0))
                if sp.Z > 0 then
                    local d = myRoot and math.floor((pos - myRoot.Position).Magnitude) or 0
                    data.lbl.Text = "[Treasure] " .. adornee.Name .. " [" .. tostring(d) .. "m]"
                    data.lbl.Position = UDim2.fromOffset(sp.X, sp.Y)
                    data.lbl.Visible = true
                else data.lbl.Visible = false end
            end
        end
    end
end))

track(Players.PlayerRemoving:Connect(removeEsp))

-- ============================================================================
--  Camera FOV Lock (FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
local randomLockChoice = nil
local randomLockTimer = 0

track(RunService.RenderStepped:Connect(function(dt)
    if not (state.camLock and state.showFov) then
        if ui.fovCircle then ui.fovCircle.Visible = false end
    else ui.fovCircle.Visible = true end
    if not state.camLock then return end
    local cam = getCamera()
    if not cam then return end

    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    ui.fovCircle.Position = UDim2.fromOffset(center.X, center.Y)
    ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)

    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position
    local chosenPlayer, chosenPos, chosenName = nil, nil, "None"

    if state.camRandom then
        randomLockTimer -= dt
        if randomLockTimer <= 0 or not randomLockChoice or not randomLockChoice.Parent then
            local pool = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 and (hrp.Position - myPos).Magnitude <= state.camMaxDist then
                        table.insert(pool, p)
                    end
                end
            end
            randomLockChoice = (#pool > 0) and pool[math.random(1, #pool)] or nil
            randomLockTimer = 2.5
        end
        if randomLockChoice and randomLockChoice.Character then
            local hrp = randomLockChoice.Character:FindFirstChild("HumanoidRootPart")
            if hrp then chosenPlayer = randomLockChoice chosenPos = hrp.Position chosenName = randomLockChoice.DisplayName end
        end
    else
        local bestDist = math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if part and hum and hum.Health > 0 then
                    local studs = (part.Position - myPos).Magnitude
                    if studs <= state.camMaxDist then
                        local sp = cam:WorldToViewportPoint(part.Position)
                        if sp.Z > 0 then
                            local px = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if px <= state.fovRadius and studs < bestDist then
                                bestDist = studs; chosenPlayer = p; chosenPos = part.Position
                                chosenName = p.DisplayName .. " (" .. tostring(math.floor(studs)) .. "m)"
                            end
                        end
                    end
                end
            end
        end
    end

    state.camTargetPlayer = chosenPlayer
    state.camTargetName = chosenName
    if ui.lockTargetLabel then ui.lockTargetLabel.Text = "Target: " .. chosenName end
    -- POV adjustment: aim that many studs above (or below) the target's head / centre
    if chosenPos and gadgets.camLockAimY and gadgets.camLockAimY ~= 0 then
        chosenPos = chosenPos + Vector3.new(0, gadgets.camLockAimY, 0)
    end

    if state.viewTarget then return end -- spectating someone: never wrestle the View camera
    if chosenPos and (chosenPos - cam.CFrame.Position).Magnitude > 0.05 then
        local desired = CFrame.lookAt(cam.CFrame.Position, chosenPos)
        cam.CFrame = cam.CFrame:Lerp(desired, math.clamp(state.camSmoothness * (dt * 60), 0.04, 1))
    end
end))

-- ============================================================================
--  FIXED TROLL ENGINE (Real Roblox Sitting Pose on Head/Back/Chair +
--  Clean Surface Clearance on Arrow/Face/Back/Side/Tree/Under — Zero Penetration!)
-- ============================================================================
local function applyTrollCFrame(myRoot, myHum, targetCF, modeKind)
    if not myRoot or not targetCF then return end
    if modeKind == "Sit" then
        -- Literal Roblox sitting pose (bent legs just like the Roblox "I'm sitting" emote!)
        if myHum then
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            if myHum:GetState() ~= Enum.HumanoidStateType.Seated then
                myHum.Sit = true
            end
        end
    elseif modeKind == "Walk" or modeKind == "Run" then
        if myHum then
            myHum.Sit = false
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            local st = myHum:GetState()
            if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Seated then
                pcall(function() myHum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end
        end
    else
        if myHum then
            myHum.Sit = false
            myHum.PlatformStand = false
            myHum.AutoRotate = false
            if myHum:GetState() ~= Enum.HumanoidStateType.Physics then
                pcall(function() myHum:ChangeState(Enum.HumanoidStateType.Physics) end)
            end
        end
    end
    myRoot.CFrame = targetCF
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero
    if modeKind == "Run" and gadgets.trollRunVelocity then
        -- keeps the run animation alive while the CFrame does the actual dashing
        myRoot.AssemblyLinearVelocity = gadgets.trollRunVelocity
    end
    gadgets.trollLastCF = targetCF
end

gadgets.trollUpdate = function()
    if not state.trollRunning or not state.activeTrollMode then return end
    local target = state.selectedTrollPlayer
    local myRoot, myHum = getRoot(), getHum()
    local tChar = target and target.Character
    local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not myRoot or not myHum or myHum.Health <= 0 then return end
    if not tRoot or not tHum or tHum.Health <= 0 then return end

    local elapsed = math.max(0, os.clock() - gadgets.trollStartClock)
    local mode = state.activeTrollMode
    local tCF = tRoot.CFrame
    local tPos = tRoot.Position
    local look = tCF.LookVector
    local right = tCF.RightVector
    local tHead = tChar:FindFirstChild("Head")

    -- Exact surface clearance radii so feet/body NEVER fully penetrate the target!
    local myHalfY = myRoot.Size.Y * 0.5
    local myHalfZ = myRoot.Size.Z * 0.5
    local tHalfZ  = tRoot.Size.Z * 0.5
    local tHalfX  = tRoot.Size.X * 0.5
    local bodyClearBack  = tHalfZ + myHalfZ + 0.35
    local bodyClearSide  = tHalfX + myHalfZ + 0.35
    local headTopY       = (tHead and (tHead.Position.Y - tPos.Y + (tHead.Size.Y * 0.5)) or 1.8) + 0.75

    local modeKind = "Physics"
    local targetCF = nil

    if mode == "Sit Head" then
        modeKind = "Sit"
        local topPos = (tHead and tHead.Position or tPos + Vector3.new(0, 1.5, 0)) + Vector3.new(0, headTopY - (tHead and tHead.Position.Y - tPos.Y or 1.5), 0)
        targetCF = CFrame.lookAt(topPos, topPos + look)
    elseif mode == "Sit Back" then
        -- Literal Roblox sitting pose on their back facing backward like a backpack!
        modeKind = "Sit"
        local backPos = tPos - look * (tHalfZ + 0.95) + Vector3.new(0, 0.45, 0)
        targetCF = CFrame.lookAt(backPos, backPos - look)
    elseif mode == "Chair" then
        modeKind = "Sit"
        local sidePos = tPos + right * (tHalfX + 1.8) + Vector3.new(0, -0.4, 0)
        targetCF = CFrame.lookAt(sidePos, tPos)
    elseif mode == "Stick Side" then
        targetCF = CFrame.new(tPos + right * bodyClearSide, tPos + right * bodyClearSide + look) * CFrame.Angles(0, 0, math.rad(90))
    elseif mode == "Stick Back" then
        targetCF = CFrame.lookAt(tPos - look * bodyClearBack, tPos + look * 4)
    elseif mode == "Stick Face" then
        -- Horizontal stick cleanly on the front of their face (no penetration!)
        local facePos = (tHead and tHead.Position or (tPos + Vector3.new(0, 1.2, 0))) + look * (0.85 + myHalfZ + 0.25)
        targetCF = CFrame.lookAt(facePos, facePos + look * 5) * CFrame.Angles(math.rad(-90), 0, 0)
    elseif mode == "Stick Tree" then
        -- Perpendicular outward cleanly from their front/back surface without clipping inside!
        local outPos = tPos + look * (tHalfZ + myHalfY + 0.35) + Vector3.new(0, 0.5, 0)
        targetCF = CFrame.lookAt(outPos, outPos + look * 5) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Arrow" then
        -- Lodged cleanly against their back like an arrow without penetrating through their body!
        local arrowPos = tPos - look * (tHalfZ + myHalfY + 0.35) + Vector3.new(0, 0.35, 0)
        targetCF = CFrame.lookAt(arrowPos, arrowPos + look * 5) * CFrame.Angles(math.rad(90), 0, 0)
    elseif mode == "Stick Under" then
        targetCF = CFrame.lookAt(tPos - Vector3.new(0, myHalfY + tHalfZ + 0.8, 0), tPos - Vector3.new(0, myHalfY + tHalfZ + 0.8, 0) + look)
    elseif mode == "Bounce" then
        local bounceY = math.abs(math.sin(elapsed * 7.5)) * 5.0
        targetCF = CFrame.lookAt(tPos + Vector3.new(0, headTopY + 0.5 + bounceY, 0), tPos + Vector3.new(0, headTopY + 0.5 + bounceY, 0) + look)
    elseif mode == "Bounce Back" then
        local bounceY = math.abs(math.sin(elapsed * 8.0)) * 4.2
        targetCF = CFrame.lookAt(tPos - look * bodyClearBack + Vector3.new(0, 0.6 + bounceY, 0), tPos - look * 6 + Vector3.new(0, 0.6 + bounceY, 0))
    elseif mode == "Creepy Walk" then
        modeKind = "Walk"
        local ang = elapsed * 2.2
        local pos = tPos + Vector3.new(math.cos(ang) * 4.2, 0, math.sin(ang) * 4.2)
        targetCF = CFrame.lookAt(pos, tPos + Vector3.new(0, 1.1, 0))
    elseif mode == "Tilt Head" then
        modeKind = "Sit"
        local topPos = (tHead and tHead.Position or tPos + Vector3.new(0, 1.5, 0)) + Vector3.new(0, headTopY - (tHead and tHead.Position.Y - tPos.Y or 1.5), 0)
        targetCF = CFrame.lookAt(topPos, topPos + right) * CFrame.Angles(0, 0, math.rad(26))
    elseif mode == "Spin" then
        local ang = elapsed * 8.5
        local pos = tPos + Vector3.new(math.cos(ang) * 3.2, 0.6, math.sin(ang) * 3.2)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Backwards" then
        modeKind = "Walk"
        local pos = tPos + look * 3.5
        targetCF = CFrame.lookAt(pos, pos + look)
    elseif mode == "Orbit" then
        local ang = elapsed * 4.8
        local pos = tPos + Vector3.new(math.cos(ang) * 5.0, 1.2, math.sin(ang) * 5.0)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Follow" then
        modeKind = "Walk"
        local pos = tPos - look * 4.2
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Helicopter" then
        targetCF = CFrame.new(tPos + Vector3.new(0, 5.2, 0)) * CFrame.Angles(math.rad(82), elapsed * 14, 0)
    elseif mode == "Elevator" then
        local h = 1.5 + (math.sin(elapsed * 2.5) + 1) * 3.8
        local pos = tPos + right * 3.4 + Vector3.new(0, h, 0)
        targetCF = CFrame.lookAt(pos, tPos)
    elseif mode == "Crash Back" or mode == "Crash Front" or mode == "Crash Side" or mode == "Crash Left" then
        local period = 1.1
        local phase = (elapsed % period) / period
        local dirVec = look
        if mode == "Crash Back" then dirVec = -look
        elseif mode == "Crash Front" then dirVec = look
        elseif mode == "Crash Side" then dirVec = right
        elseif mode == "Crash Left" then dirVec = -right end
        local clearD = (dirVec == look or dirVec == -look) and (tHalfZ + myHalfY + 0.35) or (tHalfX + myHalfY + 0.35)
        local dist
        if phase < 0.42 then
            local a = phase / 0.42
            dist = 14 * (1 - a) + clearD * a
        elseif phase < 0.62 then
            dist = clearD + math.abs(math.sin(elapsed * 50)) * 0.25
        else
            local b = (phase - 0.62) / 0.38
            dist = clearD + 14 * b
        end
        local hitPoint = tPos + dirVec * dist + Vector3.new(0, 0.4, 0)
        targetCF = CFrame.lookAt(hitPoint, tPos - dirVec * 8 + Vector3.new(0, 0.4, 0)) * CFrame.Angles(math.rad(-88), 0, 0)
    elseif mode == "Penetrate" then
        -- Run at them VERY fast and straight THROUGH them, then loop around to the
        -- next side: back -> front -> right side -> left side, forever.
        modeKind = "Run"
        local CYCLE = 1.5
        local sideIdx = (math.floor(elapsed / CYCLE) % 4) + 1
        local axis
        if sideIdx == 1 then axis = -look      -- charge in from behind them
        elseif sideIdx == 2 then axis = look   -- charge in from the front
        elseif sideIdx == 3 then axis = right  -- charge in from their right side
        else axis = -right end                 -- charge in from their left side
        local ph = (elapsed % CYCLE) / CYCLE
        local DASH = 26
        local u
        if ph < 0.16 then
            u = -1                              -- wind up out of reach
        elseif ph < 0.60 then
            local a = (ph - 0.16) / 0.44
            u = -1 + 2 * (a * a * (3 - 2 * a))  -- smoothstep: blasts through the middle
        else
            u = 1 + ((ph - 0.60) / 0.40) * 0.45 -- coast out the other side
        end
        local dist = DASH * u
        local pos = tPos + axis * dist + Vector3.new(0, 0.3, 0)
        -- noclip ONLY while actually inside their body, so you penetrate instead of bouncing
        local bodyR = math.max(tHalfZ, tHalfX) + myHalfZ + 2
        local inside = math.abs(dist) < bodyR
        if inside ~= state.noclipPenetrateActive then
            state.noclipPenetrateActive = inside
            gadgets.syncNoclipNow()
        end
        targetCF = CFrame.lookAt(pos, pos + axis)
        gadgets.trollRunVelocity = axis * 120 -- very fast run
        if ui.trollActionBtn then
            ui.trollActionBtn.Text = "Penetrate: " .. ({ "Back", "Front", "Right", "Left" })[sideIdx]
        end
    elseif mode == "Jumpscare" then
        if not state.noclipJumpscareActive then state.noclipJumpscareActive = true end
        local cycle = math.floor(elapsed / 11) + 1
        state.trollJumpscareCycle = cycle
        local rem = elapsed % 11
        if rem < 10 then
            targetCF = CFrame.new(tPos - Vector3.new(0, 120, 0))
            if ui.trollActionBtn then ui.trollActionBtn.Text = "Scare (" .. tostring(math.ceil(10 - rem)) .. "s)" end
        else
            if (cycle % 2) == 1 then
                targetCF = CFrame.lookAt(tPos + look * (tHalfZ + myHalfZ + 0.45) + Vector3.new(0, 1.15, 0), tPos + Vector3.new(0, 1.15, 0))
            else
                targetCF = CFrame.lookAt(tPos - Vector3.new(0, 3.1, 0), tPos + Vector3.new(0, 2.0, 0))
            end
            if ui.trollActionBtn then ui.trollActionBtn.Text = "BOO! (1s)" end
        end
    end

    if targetCF then
        applyTrollCFrame(myRoot, myHum, targetCF, modeKind)
    end
end

track(RunService.RenderStepped:Connect(function()
    if state.trollRunning and gadgets.trollUpdate then gadgets.trollUpdate() end
end))

-- ============================================================================
--  Circular Radar Map Renderer (Green=Players, Yellow=NPCs, Red=Anomalies)
-- ============================================================================
track(RunService.Heartbeat:Connect(function()
    if not state.mapOn or not ui.mapCircle or not ui.mapCircle.Visible then return end
    local myRoot = getRoot()
    if not myRoot then return end
    local scan = scanGameEntities()

    for _, d in ipairs(gadgets.mapDots) do if d and d.Parent then d:Destroy() end end
    table.clear(gadgets.mapDots)

    local radiusPx, rangeStuds = 52, 180
    local origin = myRoot.Position
    local yaw = math.atan2(myRoot.CFrame.LookVector.X, myRoot.CFrame.LookVector.Z)
    local cosY, sinY = math.cos(yaw), math.sin(yaw)

    local function addBlip(worldPos, color, sizePx)
        local rel = worldPos - origin
        local rx = rel.X * cosY - rel.Z * sinY
        local rz = rel.X * sinY + rel.Z * cosY
        local nx = math.clamp(rx / rangeStuds, -1, 1)
        local nz = math.clamp(-rz / rangeStuds, -1, 1)
        local mag = math.sqrt(nx * nx + nz * nz)
        if mag > 0.92 then nx = (nx / mag) * 0.92 nz = (nz / mag) * 0.92 end
        local dot = make("Frame", {
            Size = UDim2.fromOffset(sizePx, sizePx),
            Position = UDim2.new(0.5, nx * radiusPx - sizePx * 0.5, 0.5, nz * radiusPx - sizePx * 0.5),
            BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 16,
        }, ui.mapCircle)
        corner(dot, 99)
        table.insert(gadgets.mapDots, dot)
    end

    local selfDot = make("Frame", {
        Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0.5, -3, 0.5, -3),
        BackgroundColor3 = theme.white, BorderSizePixel = 0, ZIndex = 17,
    }, ui.mapCircle)
    corner(selfDot, 99)
    table.insert(gadgets.mapDots, selfDot)

    for _, p in ipairs(scan.players) do addBlip(p.pos, theme.green, 5) end
    for _, n in ipairs(scan.npcs) do addBlip(n.pos, theme.yellow, 5) end
    for _, a in ipairs(scan.anomalies) do addBlip(a.pos, theme.red, 5) end

    if ui.mapFooter then
        ui.mapFooter.Text = "P:" .. scan.counts.Player .. " N:" .. scan.counts.NPC .. " A:" .. scan.counts.Anomaly
    end
end))

-- ============================================================================
--  MAIN LANDSCAPE WINDOW (488 x 278 — Compact Purple & White Design!)
-- ============================================================================
ui.main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(488, 278),
    Position = UDim2.new(0.5, -244, 0.5, -139),
    BackgroundColor3 = theme.bgDark,
    BackgroundTransparency = theme.panelTrans,
    BorderSizePixel = 0,
    Visible = false, -- Starts closed until tapping the xxsmall Ghost icon!
    ZIndex = 8,
}, ui.gui)
corner(ui.main, 13)
stroke(ui.main, theme.accent, 2.2, 0, true)
table.insert(ui.themedPanels, ui.main)

local uiScale = make("UIScale", { Scale = 1 }, ui.main)
local function updateMenuScale()
    local cam = getCamera()
    if not cam then return end
    local v = cam.ViewportSize
    if v.X > 0 and v.Y > 0 then
        uiScale.Scale = math.clamp(math.min(v.X / 600, v.Y / 395), 0.65, 1)
    end
end
updateMenuScale()
local lastCam = getCamera()
track(RunService.Heartbeat:Connect(function()
    local cam = getCamera()
    if cam ~= lastCam then lastCam = cam updateMenuScale() end
end))

-- Header Bar (36px)
ui.header = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ZIndex = 9 }, ui.main)
makeDraggable(ui.header, ui.main)
local headerLine = make("Frame", {
    Size = UDim2.new(1, -10, 0, 1), Position = UDim2.fromOffset(5, 36),
    BackgroundColor3 = theme.border, BorderSizePixel = 0, ZIndex = 9,
}, ui.main)
table.insert(ui.themedAccents, headerLine)

-- Perched Top-Left Ghost Badge (live color & transparency!)
ui.ghostBadge = make("Frame", {
    Name = "GhostBadge",
    Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(-10, -8),
    BackgroundColor3 = theme.bgDark, BackgroundTransparency = theme.ghostTrans,
    BorderSizePixel = 0, ZIndex = 10,
}, ui.main)
corner(ui.ghostBadge, 8)
stroke(ui.ghostBadge, theme.ghostColor, 2, 0)
ui.ghostBadgeIcon = drawGhost(ui.ghostBadge, 24)
ui.ghostBadgeIcon.Position = UDim2.fromOffset(4, 4)

label(ui.header, "ReCreate", UDim2.fromOffset(88, 34), UDim2.fromOffset(26, 1), 16, theme.white, true)

local closeMainBtn = make("TextButton", {
    Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -30, 0, 4),
    BackgroundTransparency = 1, Text = "×", TextColor3 = theme.white, TextSize = 20, Font = Enum.Font.GothamBold, ZIndex = 10,
}, ui.header)

ui.content = make("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -14, 1, -42),
    Position = UDim2.fromOffset(7, 39),
    BackgroundTransparency = 1,
    ZIndex = 9,
}, ui.main)

-- 5 Compact Tabs inside Header: Main | Info | Lock | Troll | Set
local tabList = { "Main", "Info", "Lock", "Troll", "Set" }
local function showTab(name)
    for tName, page in pairs(ui.pages) do page.Visible = (tName == name) end
    for tName, btn in pairs(ui.tabButtons) do
        local active = (tName == name)
        btn.TextColor3 = active and theme.white or theme.muted
        btn.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        if ui.tabIndicators[tName] then ui.tabIndicators[tName].Visible = active end
    end
end

for idx, tName in ipairs(tabList) do
    local tx = 114 + (idx - 1) * 65
    local tb = make("TextButton", {
        Size = UDim2.fromOffset(58, 34), Position = UDim2.fromOffset(tx, 1),
        BackgroundTransparency = 1, Text = tName, TextColor3 = theme.muted, TextSize = 12,
        Font = Enum.Font.GothamMedium, ZIndex = 10,
    }, ui.header)
    local ind = make("Frame", {
        Size = UDim2.fromOffset(42, 3), Position = UDim2.new(0.5, -21, 1, -4),
        BackgroundColor3 = theme.accentHi, BorderSizePixel = 0, Visible = false, ZIndex = 11,
    }, tb)
    corner(ind, 2)
    table.insert(ui.themedAccents, ind)
    ui.tabButtons[tName] = tb
    ui.tabIndicators[tName] = ind

    local page = make("Frame", {
        Name = tName .. "Page", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = false, ZIndex = 9,
    }, ui.content)
    ui.pages[tName] = page
    tb.MouseButton1Click:Connect(function() showTab(tName) end)
end

-- ============================================================================
--  TAB 1: MAIN (Compact 4x9 Grid — Tool grouped next to Tool, ALL Off by Default!)
--  Row 1-2 = Movement | Row 3-4 = Tools | Row 5-6 = View & Combat
--  Row 7 = Farm & Items | Row 8 = Navigation | Row 9 = Server
-- ============================================================================
do
    local page = ui.pages.Main
    local cols, rows, pad = 4, 9, 3.5
    local cellW = (474 - pad * (cols - 1)) / cols
    local cellH = (234 - pad * (rows - 1)) / rows
    local function cellPos(col, row)
        return UDim2.fromOffset((col - 1) * (cellW + pad), (row - 1) * (cellH + pad))
    end
    -- `wide` = how many grid columns the tile spans (default 1)
    local function addMainToggle(key, title, col, row, cb, wide)
        wide = wide or 1
        local w = cellW * wide + pad * (wide - 1)
        local _, ctrl = makeTileBtn(page, title, UDim2.fromOffset(w, cellH), cellPos(col, row), cb, 9)
        ui.mainToggles[key] = ctrl
        return ctrl
    end

    -- ======================= ROWS 1-2: MOVEMENT =======================
    -- Row 1: Infinite Jump | Speed [25] | Slow Move | Noclip
    addMainToggle("infiniteJump", "Infinite Jump", 1, 1, function(on) state.infiniteJump = on end)

    local spdCell = make("Frame", {
        Size = UDim2.fromOffset(cellW, cellH), Position = cellPos(2, 1),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(spdCell, 6); local spdStroke = stroke(spdCell, theme.border, 1.2, 0.12, true)
    local spdBtn = make("TextButton", {
        Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1,
        Text = "Speed", TextColor3 = theme.white, TextSize = 9, Font = Enum.Font.GothamSemibold, ZIndex = 11,
    }, spdCell)
    ui.speedBox = make("TextBox", {
        Size = UDim2.new(0.42, -2, 0, cellH - 6), Position = UDim2.new(0.56, 0, 0, 3),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "25",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 11,
    }, spdCell)
    corner(ui.speedBox, 4); stroke(ui.speedBox, theme.border, 1, 0.1, true)
    ui.themedAccents[#ui.themedAccents + 1] = ui.speedBox
    local spdOn = false
    local function setSpeedToggle(val)
        spdOn = val == true; state.speedOn = spdOn
        spdCell.BackgroundColor3 = spdOn and theme.accent or theme.bgCell
        spdStroke.Color = spdOn and theme.accentHi or theme.border
        if spdOn then ui.themedActiveBtns[spdCell] = true else ui.themedActiveBtns[spdCell] = nil end
        gadgets.applySpeed()
    end
    ui.mainToggles.speedOn = { set = setSpeedToggle, get = function() return spdOn end }
    spdBtn.MouseButton1Click:Connect(function() setSpeedToggle(not spdOn) end)
    ui.speedBox.FocusLost:Connect(function()
        local n = tonumber(ui.speedBox.Text)
        state.speed = n and math.clamp(n, 1, 500) or 25
        ui.speedBox.Text = tostring(state.speed)
        gadgets.applySpeed()
    end)

    addMainToggle("slowMove", "Slow Move", 3, 1, function(on)
        state.slowMove = on
        gadgets.applySpeed()
    end)
    addMainToggle("noclip", "Noclip", 4, 1, function(on)
        state.noclip = on; if not on then gadgets.syncNoclipNow() end
    end)

    -- Row 2: Fly | Swim | Slow Fall
    local function setFly(val)
        state.fly = val == true
        if ui.mainToggles.fly then ui.mainToggles.fly.set(state.fly, true) end
        if ui.mainToggles.walkBlockFly then ui.mainToggles.walkBlockFly.set(state.fly, true) end
        -- Small Fly GUI: appears the instant Fly turns ON, disappears the instant it turns OFF!
        if ui.flyPanel then ui.flyPanel.Visible = state.fly end
        if not state.fly then gadgets.flyHoldInput = nil gadgets.flyPulseUntil = 0 end
    end
    -- Shared so the Walk Block panel's Fly button opens the small Fly GUI too (bound once, at build time)
    gadgets.setFlyNow = setFly
    addMainToggle("fly", "Fly", 1, 2, function(on) setFly(on) end)
    addMainToggle("swim", "Swim", 2, 2, function(on) state.swim = on end)
    addMainToggle("slowFall", "Slow Fall", 3, 2, function(on) state.slowFall = on end)
    addMainToggle("qui", "Qui", 4, 2, function(on)
        state.quiOn = on
        if ui.quiPanel then ui.quiPanel.Visible = on end
        if on then
            if gadgets.syncQuiUi then gadgets.syncQuiUi() end
        elseif gadgets.setAutoTp then
            gadgets.setAutoTp(false)
        end
    end)

    -- ======================== ROWS 3-4: TOOLS =========================
    -- Row 3: Click TP | TP Fling (4s+Return) | Noclip Tool | Detect Tool
    addMainToggle("clickTpTool", "Click TP", 1, 3, function(on)
        state.clickTpTool = on; if on then giveClickTpTool() else removeClickTpTool() end
    end)
    addMainToggle("tpFlingTool", "TP Fling", 2, 3, function(on)
        state.tpFlingTool = on; if on then giveTpFlingTool() else removeTpFlingTool() end
    end)
    addMainToggle("noclipTool", "Noclip Tool", 3, 3, function(on)
        state.noclipTool = on; if on then giveNoclipTool() else removeNoclipTool() end
    end)

    addMainToggle("detectTool", "Detect Tool", 4, 3, function(on)
        state.detectTool = on; if on then giveDetectTool() else removeDetectTool() end
    end)
    -- Row 4: Aura Farming (double wide) | Walk Block | Inventory
    addMainToggle("auraFarm", "Aura Farming", 1, 4, function(on)
        state.auraFarm = on
        -- Small Aura GUI always shows so you can tap it ON/OFF (also the ONLY control
        -- when the game has no inventory option and no Tool can be given!)
        if ui.auraPanel then ui.auraPanel.Visible = on end
        if on then
            if gadgets.giveAuraFarmTool then gadgets.giveAuraFarmTool() end
        else
            if gadgets.setAuraActive then gadgets.setAuraActive(false) end
            if gadgets.removeAuraFarmTool then gadgets.removeAuraFarmTool() end
        end
    end, 2) -- double wide: it fills the space the removed TP Meter tile left
    addMainToggle("walkBlock", "Walk Block", 3, 4, function(on)
        state.walkBlock = on
        if ui.walkBlockPanel then ui.walkBlockPanel.Visible = on end
        if on then gadgets.ensureWalkBlock() else gadgets.removeWalkBlock() end
    end)

    -- ==================== ROWS 5-6: VIEW & COMBAT =====================
    -- Row 5: Free Cam | View | Force 3rd | Force 1st
    addMainToggle("freeCam", "Free Cam", 1, 5, function(on)
        if on then
            state.freeCam = true; gadgets.freeCamPos = nil
            if gadgets.stopView then gadgets.stopView() end -- only ONE system may own the camera
            -- Character NEVER freezes and stays free to walk with joystick & equip tools!
        else
            gadgets.stopFreeCam()
        end
    end)
    addMainToggle("viewMenu", "View", 2, 5, function(on)
        state.viewMenu = on
        if ui.viewPanel then ui.viewPanel.Visible = on end
        if not on then
            state.viewListOpen = false
            if ui.viewListPanel then ui.viewListPanel.Visible = false end
            if gadgets.stopView then gadgets.stopView() end
        end
    end)
    addMainToggle("force3rd", "Force 3rd", 3, 5, function(on)
        if on then
            if ui.mainToggles.force1st then ui.mainToggles.force1st.set(false, true) state.forceFirstPerson = false end
            applyPerspective("Third")
        elseif not state.forceFirstPerson then applyPerspective("Default") end
    end)
    addMainToggle("force1st", "Force 1st", 4, 5, function(on)
        if on then
            if ui.mainToggles.force3rd then ui.mainToggles.force3rd.set(false, true) state.forceThirdPerson = false end
            applyPerspective("First")
        elseif not state.forceThirdPerson then applyPerspective("Default") end
    end)
    -- Row 6: Night | Day | Anti Fling | Fling
    addMainToggle("night", "Night", 1, 6, function(on)
        if on then
            if ui.mainToggles.day then ui.mainToggles.day.set(false, true) state.day = false end
            applyTimeOfDay("Night")
        else applyTimeOfDay(nil) end
    end)

    addMainToggle("day", "Day", 2, 6, function(on)
        if on then
            if ui.mainToggles.night then ui.mainToggles.night.set(false, true) state.night = false end
            applyTimeOfDay("Day")
        else applyTimeOfDay(nil) end
    end)
    addMainToggle("antiFling", "Anti Fling", 3, 6, function(on) state.antiFling = on end)
    addMainToggle("flingOn", "Fling", 4, 6, function(on) state.flingOn = on end)

    local acCell = make("Frame", {
        Size = UDim2.fromOffset(cellW, cellH), Position = cellPos(1, 7),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(acCell, 6); local acStroke = stroke(acCell, theme.border, 1.2, 0.12, true)
    local acBtn = make("TextButton", {
        Size = UDim2.new(0.58, 0, 1, 0), BackgroundTransparency = 1,
        Text = "AutoClick", TextColor3 = theme.white, TextSize = 8.5, Font = Enum.Font.GothamSemibold, ZIndex = 11,
    }, acCell)
    ui.autoClickBox = make("TextBox", {
        Size = UDim2.new(0.39, -2, 0, cellH - 6), Position = UDim2.new(0.59, 0, 0, 3),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "20",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 11,
    }, acCell)
    corner(ui.autoClickBox, 4); stroke(ui.autoClickBox, theme.border, 1, 0.1, true)
    ui.themedAccents[#ui.themedAccents + 1] = ui.autoClickBox
    local acOn = false
    local function setAc(val)
        acOn = val == true; state.autoClick = acOn
        acCell.BackgroundColor3 = acOn and theme.accent or theme.bgCell
        acStroke.Color = acOn and theme.accentHi or theme.border
        if acOn then ui.themedActiveBtns[acCell] = true else ui.themedActiveBtns[acCell] = nil end
    end
    ui.mainToggles.autoClick = { set = setAc, get = function() return acOn end }
    acBtn.MouseButton1Click:Connect(function() setAc(not acOn) end)
    ui.autoClickBox.FocusLost:Connect(function()
        local n = tonumber(ui.autoClickBox.Text)
        state.autoClickCps = n and math.clamp(n, 1, 60) or 20
        ui.autoClickBox.Text = tostring(state.autoClickCps)
    end)

    -- ==================== ROW 7: FARM & ITEMS =========================
    -- Row 7: AutoClick [20] | Auto Coins | Auto Loot | ESP
    addMainToggle("autoFarmCoins", "Auto Coins", 2, 7, function(on) state.autoFarmCoins = on end)
    addMainToggle("autoLoot", "Auto Loot", 3, 7, function(on)
        state.autoLoot = on
        state.autoLootMenu = on
        if ui.autoLootPanel then ui.autoLootPanel.Visible = on end
        if not on then state.stopLootTp = false end
    end)
    addMainToggle("inventoryMenu", "Inventory", 4, 4, function(on)
        state.inventoryMenu = on
        if ui.invPanel then ui.invPanel.Visible = on end
        if on and gadgets.refreshInventory then gadgets.refreshInventory() end
        if not on then state.emoteMenu = false if ui.emotePanel then ui.emotePanel.Visible = false end end
    end)
    addMainToggle("espMenu", "ESP", 4, 7, function(on)
        state.espMenu = on; if ui.espPanel then ui.espPanel.Visible = on end
    end)

    -- ===================== ROW 8: NAVIGATION ==========================
    -- Row 8: Map | Go To | TP | Rejoin
    addMainToggle("mapOn", "Map", 1, 8, function(on)
        state.mapOn = on
        if ui.mapWrap then ui.mapWrap.Visible = on end
        if not on then
            state.mapListOpen = false
            if ui.mapListPanel then ui.mapListPanel.Visible = false end
            if ui.mapArrowBtn then ui.mapArrowBtn.Text = "▼" end
        end
    end)
    addMainToggle("gotoMenu", "Go To", 2, 8, function(on)
        state.gotoMenu = on
        if ui.gotoPanel then ui.gotoPanel.Visible = on end
        if on and gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
    end)
    addMainToggle("tpMenu", "TP", 3, 8, function(on)
        state.tpMenu = on; if ui.tpPanel then ui.tpPanel.Visible = on end
    end)
    makeTileBtn(page, "Rejoin", UDim2.fromOffset(cellW, cellH), cellPos(4, 8), function()
        pcall(function()
            if #game.JobId > 0 then TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
            else TeleportService:Teleport(game.PlaceId, LocalPlayer) end
        end)
    end, 9)

    -- =================== ROW 9: ATTACK SPEED + SERVER ==================
    -- Row 9: Atk Spd [ - 5x + ] (left half) | Server Hop (right half)
    -- The game's own attack-speed value is never overwritten, only multiplied.
    local halfW = cellW * 2 + pad
    local atkCell = make("Frame", {
        Name = "AtkSpeedCell",
        Size = UDim2.fromOffset(halfW, cellH), Position = cellPos(1, 9),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(atkCell, 6); local atkStroke = stroke(atkCell, theme.border, 1.2, 0.12, true)
    local atkBtn = make("TextButton", {
        Size = UDim2.new(0.40, 0, 1, 0), BackgroundTransparency = 1,
        Text = "Atk Spd", TextColor3 = theme.white, TextSize = 9, Font = Enum.Font.GothamSemibold, ZIndex = 11,
    }, atkCell)
    makeTileBtn(atkCell, "-", UDim2.fromOffset(26, cellH - 5), UDim2.new(0.40, 3, 0, 2.5), function(_, c)
        if gadgets.setAttackSpeed then gadgets.setAttackSpeed(-1) end -- exactly 1 per tap
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 11)
    ui.atkSpeedBox = make("TextBox", {
        Name = "AtkSpeedBox",
        Size = UDim2.new(0.28, 0, 0, cellH - 7), Position = UDim2.new(0.40, 32, 0, 3.5),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "5x",
        PlaceholderText = "5x", ClearTextOnFocus = false,
        Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 11,
    }, atkCell)
    corner(ui.atkSpeedBox, 4); stroke(ui.atkSpeedBox, theme.border, 1, 0.1, true)
    table.insert(ui.themedAccents, ui.atkSpeedBox)
    ui.atkSpeedBox.FocusLost:Connect(function()
        local cleaned = tostring(ui.atkSpeedBox.Text):gsub("[^%d%.%-]", "")
        if gadgets.setAttackSpeedValue then gadgets.setAttackSpeedValue(tonumber(cleaned)) end
    end)
    makeTileBtn(atkCell, "+", UDim2.fromOffset(26, cellH - 5), UDim2.new(1, -28, 0, 2.5), function(_, c)
        if gadgets.setAttackSpeed then gadgets.setAttackSpeed(1) end -- exactly 1 per tap
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 11)
    local atkOn = false
    local function setAtkToggle(val)
        atkOn = val == true; state.attackSpeedOn = atkOn
        atkCell.BackgroundColor3 = atkOn and theme.accent or theme.bgCell
        atkStroke.Color = atkOn and theme.accentHi or theme.border
        if atkOn then ui.themedActiveBtns[atkCell] = true else ui.themedActiveBtns[atkCell] = nil end
        if atkOn then
            gadgets.atkSpeedLastScan = nil; gadgets.atkSpeedScanCount = 0 -- apply on the very next Heartbeat
        elseif gadgets.restoreAttackSpeed then
            gadgets.restoreAttackSpeed() -- put every original game value straight back
        end
    end
    ui.mainToggles.attackSpeed = { set = setAtkToggle, get = function() return atkOn end }
    atkBtn.MouseButton1Click:Connect(function() setAtkToggle(not atkOn) end)

    makeTileBtn(page, "Server Hop", UDim2.fromOffset(halfW, cellH), cellPos(3, 9), function()
        task.spawn(function()
            pcall(function()
                local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
                local data = game:GetService("HttpService"):JSONDecode(game:HttpGet(url))
                if data and type(data.data) == "table" then
                    for _, srv in ipairs(data.data) do
                        if srv.id and srv.id ~= game.JobId and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                            return
                        end
                    end
                end
            end)
        end)
    end, 9)
end

-- ============================================================================
--  TAB 2: INFO (ReCreate by Quirante + Universal Game ID)
-- ============================================================================
do
    local page = ui.pages.Info
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(card, 10); stroke(card, theme.border, 1.3, 0.1, true)
    label(card, "ReCreate by Quirante", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(12, 8), 18, theme.accentHi, true).ZIndex = 11
    ui.infoStatsLabel = label(card, "", UDim2.new(1, -24, 0, 134), UDim2.fromOffset(12, 38), 12, theme.white, false)
    ui.infoStatsLabel.TextWrapped = true; ui.infoStatsLabel.TextYAlignment = Enum.TextYAlignment.Top; ui.infoStatsLabel.ZIndex = 11

    local function refreshInfo()
        if not ui.infoStatsLabel then return end
        local lockMode = ALLOWED_GAME_ID == 0 and "Universal (Game ID = 0)" or ("Locked to Game ID: " .. tostring(ALLOWED_GAME_ID))
        ui.infoStatsLabel.Text = "Script: ReCreate by Quirante (ReCreateGoat.lua)\n"
            .. "Access: " .. lockMode .. "\n"
            .. "Place ID: " .. tostring(game.PlaceId) .. "\n"
            .. "Players in Server: " .. tostring(#Players:GetPlayers()) .. "\n"
            .. "Default Speed: 25  |  Auto Click: 20 CPS\n"
            .. "Tools: Click TP, TP Fling (4s+Return), Noclip, Detect, Aura Farming\n"
            .. "Tip: Drag Ghost icon to move • Tap Ghost to toggle menu."
    end
    refreshInfo()
    track(Players.PlayerAdded:Connect(refreshInfo))
    track(Players.PlayerRemoving:Connect(refreshInfo))
end

-- ============================================================================
--  TAB 3: LOCK (Camera Lock + FOV Circle + Smoothness + Closest Distance / Random)
-- ============================================================================
do
    local page = ui.pages.Lock
    local bw = 114
    local _, cLock = makeTileBtn(page, "Camera Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(0, 0), function(on) state.camLock = on end, 11)
    local _, cClosest = makeTileBtn(page, "Closest Dist", UDim2.fromOffset(bw, 30), UDim2.fromOffset(120, 0), function(on)
        state.camClosest = on; if on then state.camRandom = false end
    end, 11)
    cClosest.set(true, true)
    makeTileBtn(page, "Random Lock", UDim2.fromOffset(bw, 30), UDim2.fromOffset(240, 0), function(on)
        state.camRandom = on; if on then state.camClosest = false cClosest.set(false, true) end
    end, 11)
    local _, cFovShow = makeTileBtn(page, "FOV Circle", UDim2.fromOffset(bw, 30), UDim2.fromOffset(360, 0), function(on) state.showFov = on end, 11)
    cFovShow.set(true, true)
    ui.mainToggles.camLock = cLock

    local function addLockInput(lblText, defaultStr, y, cb)
        local r = make("Frame", {
            Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, y),
            BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
        }, page)
        corner(r, 8); stroke(r, theme.border, 1.2, 0.12, true)
        label(r, lblText, UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(12, 0), 12, theme.white, true).ZIndex = 11
        local box = make("TextBox", {
            Size = UDim2.fromOffset(96, 24), Position = UDim2.new(1, -104, 0.5, -12),
            BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = defaultStr,
            ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 11,
        }, r)
        corner(box, 6); stroke(box, theme.border, 1, 0.1, true)
        box.FocusLost:Connect(function() cb(box) end)
        return box
    end

    addLockInput("FOV Circle Size (15 - 500)", tostring(state.fovRadius), 38, function(box)
        local n = tonumber(box.Text); state.fovRadius = n and math.clamp(n, 15, 500) or 75
        box.Text = tostring(state.fovRadius); ui.fovCircle.Size = UDim2.fromOffset(state.fovRadius * 2, state.fovRadius * 2)
    end)
    addLockInput("Camera Smoothness (0.05 - 1)", tostring(state.camSmoothness), 76, function(box)
        local n = tonumber(box.Text); state.camSmoothness = n and math.clamp(n, 0.05, 1) or 0.25
        box.Text = tostring(state.camSmoothness)
    end)
    addLockInput("Closest Distance (10 - 2000)", tostring(state.camMaxDist), 114, function(box)
        local n = tonumber(box.Text); state.camMaxDist = n and math.clamp(n, 10, 2000) or 150
        box.Text = tostring(state.camMaxDist)
    end)

    local stBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 154),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(stBar, 8); stroke(stBar, theme.accent, 1.3, 0.1, true)
    ui.lockTargetLabel = label(stBar, "Target: None", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 12, theme.accentHi, true)
    ui.lockTargetLabel.ZIndex = 11

    -- POV adjustment for the lock: tiny - / + plus a box you can type the number into directly
    local povRow = make("Frame", {
        Name = "PovRow",
        Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 192),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(povRow, 8); stroke(povRow, theme.border, 1.2, 0.12, true)
    label(povRow, "POV / Field of View (1 - 100)", UDim2.new(1, -150, 1, 0), UDim2.fromOffset(12, 0), 12, theme.white, true).ZIndex = 11
    makeTileBtn(povRow, "-", UDim2.fromOffset(26, 26), UDim2.new(1, -116, 0.5, -13), function(_, c)
        if gadgets.setCamPov then gadgets.setCamPov(-1) end
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 13)
    ui.lockPovBox = make("TextBox", {
        Name = "PovBox",
        Size = UDim2.fromOffset(52, 26), Position = UDim2.new(1, -86, 0.5, -13),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "70",
        PlaceholderText = "70", ClearTextOnFocus = false,
        Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 11,
    }, povRow)
    corner(ui.lockPovBox, 6); stroke(ui.lockPovBox, theme.border, 1, 0.1, true)
    table.insert(ui.themedAccents, ui.lockPovBox)
    ui.lockPovBox.FocusLost:Connect(function()
        if gadgets.setCamPovValue then gadgets.setCamPovValue(tonumber(ui.lockPovBox.Text)) end
    end)
    makeTileBtn(povRow, "+", UDim2.fromOffset(26, 26), UDim2.new(1, -30, 0.5, -13), function(_, c)
        if gadgets.setCamPov then gadgets.setCamPov(1) end
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 13)
end

-- ============================================================================
--  TAB 4: TROLL (25 Fixed Modes — Left Grid | Right Scrollable Player List)
-- ============================================================================
do
    local page = ui.pages.Troll
    local leftFrame = make("Frame", { Size = UDim2.fromOffset(282, 234), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 10 }, page)

    local trollModes = {
        "Sit Head",    "Sit Back",     "Stick Side",
        "Stick Back",  "Stick Face",   "Stick Tree",
        "Stick Arrow", "Stick Under",  "Bounce",
        "Bounce Back", "Creepy Walk",  "Tilt Head",
        "Spin",        "Backwards",    "Chair",
        "Orbit",       "Follow",       "Helicopter",
        "Elevator",    "Crash Back",   "Crash Front",
        "Crash Side",  "Crash Left",   "Jumpscare",
        "Penetrate",
    }
    local cols, pad = 3, 3
    local cw = (282 - pad * (cols - 1)) / cols
    local ch = (234 - 3.5 * 8) / 9 -- 25 modes = 9 rows, and they still fit the page exactly

    local function stopActiveTroll()
        state.trollRunning = false
        state.activeTrollMode = nil
        gadgets.trollLastCF = nil
        if state.noclipJumpscareActive then
            state.noclipJumpscareActive = false
            gadgets.syncNoclipNow()
        end
        if state.noclipPenetrateActive then
            state.noclipPenetrateActive = false
            gadgets.syncNoclipNow()
        end
        gadgets.trollRunVelocity = nil
        local hum = getHum()
        if hum then
            hum.AutoRotate = true
            hum.PlatformStand = false
            hum.Sit = false
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
        for _, c in pairs(ui.trollButtons) do c.set(false, true) end
        if ui.trollActionBtn then
            ui.trollActionBtn.BackgroundColor3 = theme.accent
            ui.trollActionBtn.Text = "Troll Player"
        end
    end

    local function selectTrollMode(modeName)
        if not state.selectedTrollPlayer then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then state.selectedTrollPlayer = p break end
            end
        end
        if not state.selectedTrollPlayer then
            if ui.trollActionBtn then
                ui.trollActionBtn.Text = "No Player!"
                task.delay(1, function() if ui.trollActionBtn and not state.trollRunning then ui.trollActionBtn.Text = "Troll Player" end end)
            end
            return
        end
        if state.activeTrollMode == modeName then stopActiveTroll() return end
        if state.noclipJumpscareActive and modeName ~= "Jumpscare" then
            state.noclipJumpscareActive = false; gadgets.syncNoclipNow()
        end
        if state.noclipPenetrateActive and modeName ~= "Penetrate" then
            state.noclipPenetrateActive = false; gadgets.syncNoclipNow()
        end
        state.activeTrollMode = modeName
        state.trollRunning = true
        state.trollJumpscareCycle = 0
        gadgets.trollStartClock = os.clock()
        for nm, c in pairs(ui.trollButtons) do c.set(nm == state.activeTrollMode, true) end
        if ui.trollActionBtn then
            ui.trollActionBtn.BackgroundColor3 = theme.accentHi
            ui.trollActionBtn.Text = "Stop: " .. modeName
        end
        if gadgets.trollUpdate then gadgets.trollUpdate() end
    end

    for idx, modeName in ipairs(trollModes) do
        local c = ((idx - 1) % cols) + 1
        local r = math.floor((idx - 1) / cols) + 1
        local _, ctrl = makeTileBtn(
            leftFrame, modeName,
            UDim2.fromOffset(cw, ch),
            UDim2.fromOffset((c - 1) * (cw + pad), (r - 1) * (ch + 3.5)),
            function() selectTrollMode(modeName) end,
            9
        )
        ui.trollButtons[modeName] = ctrl
    end

    local rightFrame = make("Frame", {
        Size = UDim2.fromOffset(184, 234), Position = UDim2.fromOffset(290, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(rightFrame, 9); stroke(rightFrame, theme.border, 1.3, 0.1, true)

    ui.trollCountLabel = label(rightFrame, "Players (1/" .. tostring(#Players:GetPlayers()) .. ")", UDim2.fromOffset(134, 22), UDim2.fromOffset(8, 4), 11, theme.white, true)
    ui.trollCountLabel.ZIndex = 11

    local refreshBtn = make("TextButton", {
        Size = UDim2.fromOffset(26, 20), Position = UDim2.new(1, -30, 0, 4),
        BackgroundColor3 = theme.bgDark, Text = ">", TextColor3 = theme.white, TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 11,
    }, rightFrame)
    corner(refreshBtn, 6); stroke(refreshBtn, theme.border, 1, 0.1, true)

    ui.trollPlayerScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -68), Position = UDim2.fromOffset(6, 28),
        BackgroundColor3 = theme.bgDark, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 11,
    }, rightFrame)
    corner(ui.trollPlayerScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.trollPlayerScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.trollPlayerScroll)

    ui.trollActionBtn = make("TextButton", {
        Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 1, -34),
        BackgroundColor3 = theme.accent, Text = "Troll Player", TextColor3 = theme.white,
        TextSize = 11, Font = Enum.Font.GothamBold, ZIndex = 11,
    }, rightFrame)
    corner(ui.trollActionBtn, 8); stroke(ui.trollActionBtn, theme.accentHi, 1.4, 0, true)
    ui.trollActionBtn.MouseButton1Click:Connect(function()
        if state.trollRunning then stopActiveTroll() else selectTrollMode("Bounce") end
    end)
    refreshBtn.MouseButton1Click:Connect(function() if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end end)
end

-- ============================================================================
--  TAB 5: SET (Panel Transparency & Color + Ghost Logo Transparency & Color!)
-- ============================================================================
do
    local page = ui.pages.Set
    local presets = {
        { "Purple",  Color3.fromRGB(155, 48, 255) },
        { "Crimson", Color3.fromRGB(239, 26, 36) },
        { "Cyan",    Color3.fromRGB(34, 211, 238) },
        { "Emerald", Color3.fromRGB(16, 185, 129) },
        { "Gold",    Color3.fromRGB(245, 158, 11) },
        { "Pink",    Color3.fromRGB(236, 72, 153) },
    }
    local ghostPresets = {
        { "White",   Color3.fromRGB(252, 250, 255) },
        { "Purple",  Color3.fromRGB(155, 48, 255) },
        { "Crimson", Color3.fromRGB(239, 26, 36) },
        { "Cyan",    Color3.fromRGB(34, 211, 238) },
        { "Emerald", Color3.fromRGB(16, 185, 129) },
        { "Gold",    Color3.fromRGB(245, 158, 11) },
    }

    local pCard = make("Frame", {
        Size = UDim2.fromOffset(232, 234), Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(pCard, 9); stroke(pCard, theme.border, 1.3, 0.1, true)
    label(pCard, "Panel Style", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 4), 12, theme.accentHi, true).ZIndex = 11
    label(pCard, "Transparency (0 - 0.85)", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 28), 10, theme.muted, true).ZIndex = 11

    ui.panelTransBox = make("TextBox", {
        Size = UDim2.fromOffset(64, 24), Position = UDim2.fromOffset(84, 46),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.white, Text = string.format("%.2f", theme.panelTrans),
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, pCard)
    corner(ui.panelTransBox, 5); stroke(ui.panelTransBox, theme.border, 1, 0.1, true)

    local function setPanelTrans(val)
        theme.panelTrans = math.clamp(math.floor(val * 100 + 0.5) / 100, 0, 0.85)
        if ui.panelTransBox then ui.panelTransBox.Text = string.format("%.2f", theme.panelTrans) end
        if gadgets.applyPanelTheme then gadgets.applyPanelTheme(theme.accent) end
    end
    makeTileBtn(pCard, "-", UDim2.fromOffset(56, 24), UDim2.fromOffset(10, 46), function(_, c) setPanelTrans(theme.panelTrans - 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    makeTileBtn(pCard, "+", UDim2.fromOffset(56, 24), UDim2.fromOffset(166, 46), function(_, c) setPanelTrans(theme.panelTrans + 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    ui.panelTransBox.FocusLost:Connect(function() setPanelTrans(tonumber(ui.panelTransBox.Text) or 0.04) end)

    label(pCard, "Panel Color", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 76), 10, theme.muted, true).ZIndex = 11
    for idx, pr in ipairs(presets) do
        local col = ((idx - 1) % 3); local row = math.floor((idx - 1) / 3)
        local sw = make("TextButton", {
            Size = UDim2.fromOffset(68, 26), Position = UDim2.fromOffset(10 + col * 72, 96 + row * 30),
            BackgroundColor3 = pr[2], Text = pr[1], TextColor3 = theme.white, TextSize = 10, Font = Enum.Font.GothamBold, ZIndex = 11,
        }, pCard)
        corner(sw, 6)
        sw.MouseButton1Click:Connect(function() if gadgets.applyPanelTheme then gadgets.applyPanelTheme(pr[2]) end end)
    end

    ui.panelRgbBox = make("TextBox", {
        Size = UDim2.fromOffset(146, 26), Position = UDim2.fromOffset(10, 162),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "155, 48, 255",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, pCard)
    corner(ui.panelRgbBox, 6); stroke(ui.panelRgbBox, theme.border, 1, 0.1, true)
    makeTileBtn(pCard, "Set RGB", UDim2.fromOffset(64, 26), UDim2.fromOffset(160, 162), function(_, c)
        local r, g, b = ui.panelRgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b and gadgets.applyPanelTheme then
            gadgets.applyPanelTheme(Color3.fromRGB(math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)))
        end
        task.delay(0.18, function() c.set(false, true) end)
    end, 10)
    label(pCard, "Format: R, G, B (0-255)", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(10, 196), 9.5, theme.muted, false).ZIndex = 11

    local gCard = make("Frame", {
        Size = UDim2.fromOffset(234, 234), Position = UDim2.fromOffset(240, 0),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 10,
    }, page)
    corner(gCard, 9); stroke(gCard, theme.border, 1.3, 0.1, true)
    label(gCard, "Ghost Logo Style", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(10, 4), 12, theme.accentHi, true).ZIndex = 11
    label(gCard, "Ghost Transparency (0 - 0.90)", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 28), 10, theme.muted, true).ZIndex = 11

    ui.ghostTransBox = make("TextBox", {
        Size = UDim2.fromOffset(64, 24), Position = UDim2.fromOffset(85, 46),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.white, Text = string.format("%.2f", theme.ghostTrans),
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, gCard)
    corner(ui.ghostTransBox, 5); stroke(ui.ghostTransBox, theme.border, 1, 0.1, true)

    local function setGhostTrans(val)
        theme.ghostTrans = math.clamp(math.floor(val * 100 + 0.5) / 100, 0, 0.90)
        if ui.ghostTransBox then ui.ghostTransBox.Text = string.format("%.2f", theme.ghostTrans) end
        if gadgets.applyGhostTheme then gadgets.applyGhostTheme(theme.ghostColor) end
    end
    makeTileBtn(gCard, "-", UDim2.fromOffset(56, 24), UDim2.fromOffset(10, 46), function(_, c) setGhostTrans(theme.ghostTrans - 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    makeTileBtn(gCard, "+", UDim2.fromOffset(56, 24), UDim2.fromOffset(168, 46), function(_, c) setGhostTrans(theme.ghostTrans + 0.1) task.delay(0.15, function() c.set(false, true) end) end, 13)
    ui.ghostTransBox.FocusLost:Connect(function() setGhostTrans(tonumber(ui.ghostTransBox.Text) or 0) end)

    label(gCard, "Ghost Logo Color", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 76), 10, theme.muted, true).ZIndex = 11
    for idx, pr in ipairs(ghostPresets) do
        local col = ((idx - 1) % 3); local row = math.floor((idx - 1) / 3)
        local sw = make("TextButton", {
            Size = UDim2.fromOffset(69, 26), Position = UDim2.fromOffset(10 + col * 73, 96 + row * 30),
            BackgroundColor3 = pr[2], Text = pr[1],
            TextColor3 = (pr[1] == "White") and theme.bgDark or theme.white,
            TextSize = 10, Font = Enum.Font.GothamBold, ZIndex = 11,
        }, gCard)
        corner(sw, 6)
        sw.MouseButton1Click:Connect(function() if gadgets.applyGhostTheme then gadgets.applyGhostTheme(pr[2]) end end)
    end

    ui.ghostRgbBox = make("TextBox", {
        Size = UDim2.fromOffset(148, 26), Position = UDim2.fromOffset(10, 162),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "155, 48, 255",
        ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 11,
    }, gCard)
    corner(ui.ghostRgbBox, 6); stroke(ui.ghostRgbBox, theme.border, 1, 0.1, true)
    makeTileBtn(gCard, "Set RGB", UDim2.fromOffset(64, 26), UDim2.fromOffset(162, 162), function(_, c)
        local r, g, b = ui.ghostRgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b and gadgets.applyGhostTheme then
            gadgets.applyGhostTheme(Color3.fromRGB(math.clamp(tonumber(r), 0, 255), math.clamp(tonumber(g), 0, 255), math.clamp(tonumber(b), 0, 255)))
        end
        task.delay(0.18, function() c.set(false, true) end)
    end, 10)
    label(gCard, "Custom Ghost RGB (0-255)", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(10, 196), 9.5, theme.muted, false).ZIndex = 11
end

-- ============================================================================
--  LIVE THEME & TRANSPARENCY APPLIERS (Panel + Ghost Logo)
-- ============================================================================
gadgets.applyPanelTheme = function(newColor)
    theme.accent = newColor
    theme.accentHi = Color3.fromRGB(
        math.min(255, math.floor(newColor.R * 255 + 32)),
        math.min(255, math.floor(newColor.G * 255 + 32)),
        math.min(255, math.floor(newColor.B * 255 + 32))
    )
    theme.border = Color3.fromRGB(
        math.max(0, math.floor(newColor.R * 210)),
        math.max(0, math.floor(newColor.G * 210)),
        math.max(0, math.floor(newColor.B * 210))
    )
    for _, pnl in ipairs(ui.themedPanels) do
        if pnl and pnl.Parent then pnl.BackgroundColor3 = theme.bgDark pnl.BackgroundTransparency = theme.panelTrans end
    end
    for _, st in ipairs(ui.themedStrokes) do
        if st and st.Parent then st.Color = theme.accent end
    end
    for btn, _ in pairs(ui.themedActiveBtns) do
        if btn and btn.Parent then btn.BackgroundColor3 = theme.accent end
    end
    for _, el in ipairs(ui.themedAccents) do
        if el and el.Parent then
            if el:IsA("UIStroke") then el.Color = theme.border
            elseif el:IsA("TextBox") then el.TextColor3 = theme.accentHi
            else el.BackgroundColor3 = theme.accentHi end
        end
    end
    if gadgets.walkBlockPart and gadgets.walkBlockPart.Parent then
        gadgets.walkBlockPart.Color = theme.accent
    end
    if ui.panelRgbBox then
        ui.panelRgbBox.Text = string.format("%d, %d, %d", math.floor(newColor.R * 255), math.floor(newColor.G * 255), math.floor(newColor.B * 255))
    end
end

gadgets.applyGhostTheme = function(newColor)
    theme.ghostColor = newColor
    for _, box in ipairs({ ui.ghostBadgeIcon, ui.sideGhostIcon }) do
        if box and box.Parent then
            for _, ch in ipairs(box:GetChildren()) do
                if ch:IsA("Frame") then
                    if ch.Name:find("Eye") then
                        ch.BackgroundColor3 = theme.bgDark
                        ch.BackgroundTransparency = math.min(1, theme.ghostTrans)
                    else
                        ch.BackgroundColor3 = newColor
                        ch.BackgroundTransparency = theme.ghostTrans
                    end
                end
            end
        end
    end
    for _, holder in ipairs({ ui.ghostBadge, ui.sideGhost }) do
        if holder and holder.Parent then
            holder.BackgroundColor3 = theme.bgDark
            holder.BackgroundTransparency = math.min(1, theme.ghostTrans + 0.04)
            local st = holder:FindFirstChildOfClass("UIStroke")
            if st then st.Color = newColor end
        end
    end
    if ui.ghostRgbBox then
        ui.ghostRgbBox.Text = string.format("%d, %d, %d", math.floor(newColor.R * 255), math.floor(newColor.G * 255), math.floor(newColor.B * 255))
    end
end

-- ============================================================================
--  COMPACT DRAGGABLE MINI-GUIs (All Off Until Tapped!)
-- ============================================================================

-- 1. ESP Mini-GUI (Highlights, Skeleton, Name, Distance, + Box/Treasure!)
do
    local panel, _, closeBtn = createMiniPanel("EspMini", "ESP", 152, 152, UDim2.new(0.5, -416, 0.5, -76), ui.gui)
    ui.espPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.espMenu = false; panel.Visible = false
        if ui.mainToggles.espMenu then ui.mainToggles.espMenu.set(false, true) end
    end)
    local espItems = {
        { "Highlights",    "espHighlights" },
        { "Skeleton",      "espSkeleton" },
        { "Name",          "espName" },
        { "Distance",      "espDistance" },
        { "Box/Treasure",  "espBox" },
    }
    for idx, item in ipairs(espItems) do
        local row = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26 + (idx - 1) * 24), BackgroundTransparency = 1, ZIndex = 13 }, panel)
        label(row, item[1], UDim2.new(0.72, 0, 1, 0), UDim2.fromOffset(4, 0), 11.5, item[1] == "Box/Treasure" and theme.gold or theme.white, false).ZIndex = 14
        makeMiniPill(row, function(on) state[item[2]] = on end, false)
    end
end

-- 2. TP Mini-GUI (ONLY "SET" and "TP")
do
    local panel, _, closeBtn = createMiniPanel("TpMini", "TP", 128, 76, UDim2.new(0.5, 258, 0.5, -156), ui.gui)
    ui.tpPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.tpMenu = false; panel.Visible = false
        if ui.mainToggles.tpMenu then ui.mainToggles.tpMenu.set(false, true) end
    end)
    local setStatus = label(panel, "Not Set", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(7, 23), 10, theme.muted, false)
    setStatus.TextXAlignment = Enum.TextXAlignment.Center; setStatus.ZIndex = 13
    local btnRow = make("Frame", { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 41), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(btnRow, "SET", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, ctrl)
        local root = getRoot()
        if root then
            state.savedTpCFrame = root.CFrame
            setStatus.Text = "Pos Saved!"; setStatus.TextColor3 = theme.accentHi
            task.delay(0.3, function() ctrl.set(false, true) end)
        end
    end, 12)
    makeTileBtn(btnRow, "TP", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, ctrl)
        local root = getRoot()
        if root and state.savedTpCFrame then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = state.savedTpCFrame + Vector3.new(0, 1.5, 0)
            setStatus.Text = "Teleported!"; setStatus.TextColor3 = theme.green
            task.delay(0.3, function() ctrl.set(false, true) end)
        else setStatus.Text = "Tap SET first" end
    end, 12)
end

-- 3. Walk Block Mini-GUI (ONLY Feet Follow pill, Size - / Size +, and Fly button — NO Up/Down!)
do
    local panel, _, closeBtn = createMiniPanel("WalkBlockMini", "Walk Block", 158, 108, UDim2.new(0.5, 96, 0.5, 42), ui.gui)
    ui.walkBlockPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.walkBlock = false; panel.Visible = false
        gadgets.removeWalkBlock()
        if ui.mainToggles.walkBlock then ui.mainToggles.walkBlock.set(false, true) end
    end)

    local fRow = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    label(fRow, "Feet Follow", UDim2.new(0.7, 0, 1, 0), UDim2.fromOffset(4, 0), 11, theme.white, true).ZIndex = 14
    ui.walkBlockFollowPill = makeMiniPill(fRow, function(on)
        state.walkBlockFollow = on
        if on then
            local root, hum = getRoot(), getHum()
            if root then
                state.walkBlockY = root.Position.Y - getFootOffset(root, hum) - 0.15
            end
        end
    end, true)

    local rSize = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 52), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(rSize, "Size -", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, c)
        state.walkBlockSize = math.max(3, state.walkBlockSize - 2)
        if gadgets.walkBlockPart then gadgets.walkBlockPart.Size = Vector3.new(state.walkBlockSize, 0.22, state.walkBlockSize) end
        task.delay(0.15, function() c.set(false, true) end)
    end, 10)
    makeTileBtn(rSize, "Size +", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, c)
        state.walkBlockSize = math.min(24, state.walkBlockSize + 2)
        if gadgets.walkBlockPart then gadgets.walkBlockPart.Size = Vector3.new(state.walkBlockSize, 0.22, state.walkBlockSize) end
        task.delay(0.15, function() c.set(false, true) end)
    end, 10)

    local rFly = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 79), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local _, wfCtrl = makeTileBtn(rFly, "Fly", UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 0), function(on)
        if gadgets.setFlyNow then
            gadgets.setFlyNow(on) -- keeps Main tile + small Fly GUI + state perfectly in sync
        else
            state.fly = on
            if ui.mainToggles.fly then ui.mainToggles.fly.set(on, true) end
        end
    end, 11)
    ui.mainToggles.walkBlockFly = wfCtrl
end

-- 3B. Fly Mini-GUI (appears ONLY while Fly is ON — a single TAP-ONLY Fly button!)
--     Tap = one rise burst, hold = keep rising. It is NOT an ON/OFF toggle: turning Fly
--     off is always done from the Main menu / Walk Block panel, never from this button.
do
    -- VERY SMALL: only the Fly button, with a tiny - and + on each side to adjust fly speed.
    local panel, _, closeBtn = createMiniPanel("FlyMini", "Fly", 152, 62, UDim2.new(0.5, 96, 0.5, -150), ui.gui)
    ui.flyPanel = panel
    closeBtn.Visible = false -- "only has fly option on it" -> no close button at all!

    local row = make("Frame", {
        Name = "FlyRow",
        Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 26),
        BackgroundTransparency = 1, ZIndex = 13,
    }, panel)

    -- tiny - (fly speed DOWN)
    makeTileBtn(row, "-", UDim2.fromOffset(26, 30), UDim2.fromOffset(0, 0), function(_, ctrl)
        if gadgets.setFlySpeed then gadgets.setFlySpeed(-5) end
        task.delay(0.12, function() pcall(function() ctrl.set(false, true) end) end)
    end, 14)

    -- the Fly button itself: tap = one rise burst, hold = keep rising. NEVER a toggle!
    local btn = make("TextButton", {
        Name = "FlyTapBtn",
        Size = UDim2.fromOffset(82, 30), Position = UDim2.fromOffset(29, 0),
        BackgroundColor3 = theme.accent, BorderSizePixel = 0,
        Text = "FLY " .. tostring(state.flySpeed), TextColor3 = theme.white, TextSize = 12,
        Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 14,
    }, row)
    corner(btn, 7); stroke(btn, theme.accentHi, 1.6, 0, true)
    ui.themedActiveBtns[btn] = true
    ui.flyBtn = btn

    -- tiny + (fly speed UP)
    makeTileBtn(row, "+", UDim2.fromOffset(26, 30), UDim2.fromOffset(114, 0), function(_, ctrl)
        if gadgets.setFlySpeed then gadgets.setFlySpeed(5) end
        task.delay(0.12, function() pcall(function() ctrl.set(false, true) end) end)
    end, 14)

    -- Finger/mouse DOWN = hold to rise. UP = a short tap burst. Never latches ON!
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            gadgets.flyHoldInput = input
        end
    end)
    btn.InputEnded:Connect(function(input)
        if input == gadgets.flyHoldInput then
            gadgets.flyHoldInput = nil
            gadgets.flyPulseUntil = os.clock() + 0.34
        end
    end)
end

-- 3C. Aura Farming Mini-GUI — teleport movement ONLY (nothing is ever hidden).
--     Equip the Aura Farming tool and it switches on by itself; this panel is also the
--     ONLY control when the game has no inventory option (no Tool could be given).
do
    local panel, _, closeBtn = createMiniPanel("AuraMini", "Aura Farming", 158, 86, UDim2.new(0.5, -416, 0.5, -196), ui.gui)
    ui.auraPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.auraFarm = false
        panel.Visible = false
        if gadgets.setAuraActive then gadgets.setAuraActive(false) end
        if gadgets.removeAuraFarmTool then gadgets.removeAuraFarmTool() end
        if ui.mainToggles.auraFarm then ui.mainToggles.auraFarm.set(false, true) end
    end)

    -- Row 1: status + the tap on/off pill
    local aRow = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    ui.auraStatusLabel = label(aRow, "TP Move: OFF", UDim2.new(0.7, 0, 1, 0), UDim2.fromOffset(4, 0), 11, theme.white, true)
    ui.auraStatusLabel.ZIndex = 14
    ui.auraPill = makeMiniPill(aRow, function(on)
        if gadgets.setAuraActive then gadgets.setAuraActive(on) end
    end, false)

    -- Row 2: its OWN meter — tiny - / + and a box you can type the number into directly
    local mRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 52), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    makeTileBtn(mRow, "-", UDim2.fromOffset(24, 24), UDim2.fromOffset(0, 0), function(_, c)
        if gadgets.setAuraMeter then gadgets.setAuraMeter(-1) end
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 14)
    local box = make("TextBox", {
        Name = "AuraMeterBox",
        Size = UDim2.new(1, -56, 0, 20), Position = UDim2.fromOffset(28, 2),
        BackgroundColor3 = theme.bgInput, TextColor3 = theme.accentHi, Text = "1.0",
        PlaceholderText = "meter", ClearTextOnFocus = false,
        Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 14,
    }, mRow)
    corner(box, 5); stroke(box, theme.border, 1, 0.1, true)
    table.insert(ui.themedAccents, box)
    ui.auraMeterBox = box
    box.FocusLost:Connect(function()
        if gadgets.setAuraMeterValue then gadgets.setAuraMeterValue(tonumber(box.Text)) end
    end)
    makeTileBtn(mRow, "+", UDim2.fromOffset(24, 24), UDim2.new(1, -24, 0, 0), function(_, c)
        if gadgets.setAuraMeter then gadgets.setAuraMeter(1) end
        task.delay(0.12, function() pcall(function() c.set(false, true) end) end)
    end, 14)

    if gadgets.refreshAuraMeterBox then gadgets.refreshAuraMeterBox() end
    if syncAuraUi then syncAuraUi() end
end

-- 3F. Qui Mini-GUI — ABOVE: the Auto TP switch. BELOW: Spawn Base or Set TP.
do
    local panel, _, closeBtn = createMiniPanel("QuiMini", "Qui", 158, 96, UDim2.new(0.5, 96, 0.5, -66), ui.gui)
    ui.quiPanel = panel
    panel.Visible = false
    closeBtn.MouseButton1Click:Connect(function()
        state.quiOn = false; panel.Visible = false
        if gadgets.setAutoTp then gadgets.setAutoTp(false) end
        if ui.mainToggles.qui then ui.mainToggles.qui.set(false, true) end
    end)

    -- Row 1 (ABOVE): Auto TP on / off
    local aRow = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local aLbl = label(aRow, "Auto TP", UDim2.new(0.7, 0, 1, 0), UDim2.fromOffset(4, 0), 11, theme.white, true)
    aLbl.ZIndex = 14
    ui.quiAutoPill = makeMiniPill(aRow, function(on)
        if gadgets.setAutoTp then gadgets.setAutoTp(on) end
    end, false)

    -- Row 2 (BELOW): teleport to the game's spawn base, or to the spot you set
    local mRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 52), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    ui.quiSpawnBtn = select(2, makeTileBtn(mRow, "Spawn Base", UDim2.new(0.5, -2, 1, 0), UDim2.fromOffset(0, 0), function()
        if gadgets.setQuiMode then gadgets.setQuiMode("spawn") end -- syncQuiUi re-lights the right one
    end, 10))
    ui.quiSetBtn = select(2, makeTileBtn(mRow, "Set TP", UDim2.new(0.5, -2, 1, 0), UDim2.new(0.5, 2, 0, 0), function()
        if gadgets.setQuiMode then gadgets.setQuiMode("set") end -- saves where you stand right now
    end, 10))

    -- Row 3: live read-out
    ui.quiStatusLabel = label(panel, "Spawn Base | 0.0 studs away", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(7, 78), 9, theme.muted, false)
    ui.quiStatusLabel.TextXAlignment = Enum.TextXAlignment.Center
    ui.quiStatusLabel.ZIndex = 13

    if gadgets.syncQuiUi then gadgets.syncQuiUi() end
end

-- 3D. View Mini-GUI — a VERY SMALL down-arrow opens the player list; tap a name to
--     watch them in 1st person, 3rd person, or with free look anywhere.
do
    local panel, head, closeBtn = createMiniPanel("ViewMini", "View", 148, 100, UDim2.new(0.5, 258, 0.5, -266), ui.gui)
    ui.viewPanel = panel
    panel.Visible = false
    closeBtn.MouseButton1Click:Connect(function()
        state.viewMenu = false; panel.Visible = false
        state.viewListOpen = false
        if ui.viewListPanel then ui.viewListPanel.Visible = false end
        if gadgets.stopView then gadgets.stopView() end
        if ui.mainToggles.viewMenu then ui.mainToggles.viewMenu.set(false, true) end
    end)

    -- the very small arrow pointing BELOW (opens / closes the player list)
    ui.viewArrowBtn = make("TextButton", {
        Name = "ViewDropdownArrow",
        Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -45, 0, 2),
        BackgroundColor3 = theme.bgDark, BorderSizePixel = 0,
        Text = "▼", TextColor3 = theme.white, TextSize = 9,
        Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 15,
    }, head)
    corner(ui.viewArrowBtn, 5); stroke(ui.viewArrowBtn, theme.accent, 1.3, 0, true)
    table.insert(ui.themedPanels, ui.viewArrowBtn)

    ui.viewTargetLabel = label(panel, "Viewing: None", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 26), 10, theme.muted, true)
    ui.viewTargetLabel.ZIndex = 14

    -- 1st / 3rd person POV (mutually exclusive, 3rd is the default way to watch someone)
    local povRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 46), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local pov1st, pov3rd
    -- These drive the SAME thing as the main grid's Force 1st / Force 3rd tiles: which
    -- perspective you watch the other player's character from.
    pov1st = select(2, makeTileBtn(povRow, "1st POV", UDim2.new(0.5, -2, 1, 0), UDim2.fromOffset(0, 0), function(on)
        state.viewFirstPerson = (on == true)
        if state.viewFirstPerson then
            state.viewFreeLook = false
            if ui.viewFreePill then pcall(function() ui.viewFreePill.set(false, true) end) end
            -- keep the main grid in step so nothing fights over CameraMode
            if ui.mainToggles.force3rd then pcall(function() ui.mainToggles.force3rd.set(false, true) end) end
            state.forceThirdPerson = false
            state.forceFirstPerson = true
            if ui.mainToggles.force1st and not ui.mainToggles.force1st.get() then
                pcall(function() ui.mainToggles.force1st.set(true, true) end)
            end
            if pov3rd then pov3rd.set(false, true) end
        elseif pov3rd then pov3rd.set(true, true) end
    end, 10))
    pov3rd = select(2, makeTileBtn(povRow, "3rd POV", UDim2.new(0.5, -2, 1, 0), UDim2.new(0.5, 2, 0, 0), function(on)
        state.viewFirstPerson = not (on == true)
        if not state.viewFirstPerson then
            state.viewFreeLook = false
            if ui.viewFreePill then pcall(function() ui.viewFreePill.set(false, true) end) end
            state.forceFirstPerson = false
            if ui.mainToggles.force1st and ui.mainToggles.force1st.get() then
                pcall(function() ui.mainToggles.force1st.set(false, true) end)
            end
            if pov1st then pov1st.set(false, true) end
        elseif pov1st then pov1st.set(true, true) end
    end, 10))
    ui.viewPov1stBtn, ui.viewPov3rdBtn = pov1st, pov3rd
    pov3rd.set(true, true) -- silent: highlight only

    -- Free look: orbit them and look absolutely anywhere (drag / right-mouse / I-J-K-L, wheel = zoom)
    local freeRow = make("Frame", { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 72), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local freeLbl = label(freeRow, "Free Look (drag to look)", UDim2.new(1, -44, 1, 0), UDim2.fromOffset(2, 0), 9, theme.white, true)
    freeLbl.ZIndex = 14
    ui.viewFreePill = makeMiniPill(freeRow, function(on)
        state.viewFreeLook = on == true
        gadgets.viewTouchId = nil; gadgets.viewTouchLast = nil; gadgets.viewDrag = false
        gadgets.viewYaw = 0; gadgets.viewPitch = 0
    end, false)

    ui.viewArrowBtn.MouseButton1Click:Connect(function()
        state.viewListOpen = not state.viewListOpen
        if ui.viewListPanel then
            ui.viewListPanel.Visible = state.viewListOpen
            if state.viewListOpen and gadgets.refreshViewList then gadgets.refreshViewList() end
        end
        ui.viewArrowBtn.Text = state.viewListOpen and "▲" or "▼"
    end)
end

-- 3E. View Player List (opens from the small down-arrow; tap a name to view / tap again to stop)
do
    local vList, _, vClose = createMiniPanel("ViewListMini", "View Players", 172, 184, UDim2.new(0.5, -180, 0.5, -250), ui.gui)
    ui.viewListPanel = vList
    vList.Visible = false
    vClose.MouseButton1Click:Connect(function()
        state.viewListOpen = false; vList.Visible = false
        if ui.viewArrowBtn then ui.viewArrowBtn.Text = "▼" end
    end)

    ui.viewListScroll = make("ScrollingFrame", {
        Name = "ViewListScroll",
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, vList)
    corner(ui.viewListScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, ui.viewListScroll)
    make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, ui.viewListScroll)
end

-- 4. Inventory (Backpack) Mini-GUI + Small Emote Button & Side Emote Pop-out on Top-Right!
do
    local panel, head, closeBtn = createMiniPanel("InvMini", "Backpack", 184, 188, UDim2.new(0.5, -416, 0.5, 76), ui.gui)
    ui.invPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.inventoryMenu = false; state.emoteMenu = false
        panel.Visible = false; if ui.emotePanel then ui.emotePanel.Visible = false end
        if ui.mainToggles.inventoryMenu then ui.mainToggles.inventoryMenu.set(false, true) end
    end)

    local emoteBtn = make("TextButton", {
        Size = UDim2.fromOffset(44, 18), Position = UDim2.new(1, -70, 0, 3),
        BackgroundColor3 = theme.accent, Text = "Emote", TextColor3 = theme.white,
        TextSize = 9.5, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 14,
    }, head)
    corner(emoteBtn, 5); stroke(emoteBtn, theme.accentHi, 1, 0, true)
    ui.themedActiveBtns[emoteBtn] = true

    ui.invScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, panel)
    corner(ui.invScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.invScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.invScroll)

    gadgets.refreshInventory = function()
        if not ui.invScroll or not ui.invScroll.Parent then return end
        for _, c in ipairs(ui.invScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local char = getChar()
        local bp = getBackpack()
        local equippedTool = char and char:FindFirstChildOfClass("Tool")
        local items = {}
        if equippedTool and equippedTool:IsA("Tool") then table.insert(items, { tool = equippedTool, eq = true }) end
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then table.insert(items, { tool = t, eq = false }) end
            end
        end
        if #items == 0 then
            local empty = label(ui.invScroll, "Backpack Empty", UDim2.new(1, 0, 0, 26), UDim2.new(), 11, theme.muted, false)
            empty.TextXAlignment = Enum.TextXAlignment.Center
            return
        end
        for idx, entry in ipairs(items) do
            local t = entry.tool
            local b = makeTileBtn(ui.invScroll, (entry.eq and "[Equipped] " or "") .. t.Name, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, c)
                local hum = getHum()
                if not hum then return end
                if t.Parent == getChar() then hum:UnequipTools() else hum:EquipTool(t) end
                task.delay(0.1, function()
                    c.set(false, true)
                    if gadgets.refreshInventory then gadgets.refreshInventory() end
                end)
            end, 10)
            b.LayoutOrder = idx
            if entry.eq then b.BackgroundColor3 = theme.accent ui.themedActiveBtns[b] = true end
        end
    end

    local emPanel, _, emClose = createMiniPanel("EmoteMini", "Emotes", 128, 174, UDim2.new(0.5, -226, 0.5, 76), ui.gui)
    ui.emotePanel = emPanel
    emClose.MouseButton1Click:Connect(function()
        state.emoteMenu = false; emPanel.Visible = false
        if gadgets.stopEmote then gadgets.stopEmote() end
    end)
    emoteBtn.MouseButton1Click:Connect(function()
        state.emoteMenu = not state.emoteMenu
        emPanel.Visible = state.emoteMenu
        -- rebuild from YOUR OWN emotes every time it opens (you may have changed them)
        if state.emoteMenu and gadgets.refreshOwnEmotes then gadgets.refreshOwnEmotes() end
        emoteBtn.BackgroundColor3 = state.emoteMenu and theme.accentHi or theme.accent
    end)

    local emScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -10, 1, -30), Position = UDim2.fromOffset(5, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, emPanel)
    corner(emScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, emScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, emScroll)

    local EMOTE_BIND = "ReCreateEmoteRender"
    local activeTracks = {}

    -- Locomotion clips are not emotes; never offer them.
    local LOCOMOTION_NAMES = {
        idle = true, idle2 = true, walk = true, run = true, jump = true, fall = true,
        climb = true, sit = true, swim = true, swimidle = true, fly = true, toolnone = true,
        toolslash = true, toollunge = true, toolraise = true, slash = true, lunge = true,
        getup = true, spawn = true, death = true, die = true, dead = true, respawn = true,
        animate = true,
    }

    local function isEmoteAnimation(anim)
        if not anim or not anim:IsA("Animation") then return false end
        local id = tostring(anim.AnimationId or "")
        if id == "" or id == "0" then return false end -- nothing to actually play
        local nm = tostring(anim.Name or ""):lower()
        if LOCOMOTION_NAMES[nm] then return false end
        return true
    end

    -- Find the emotes YOU actually have: real Animation assets on your character, your
    -- Animate script, PlayerScripts, Backpack, StarterPlayer and ReplicatedStorage.
    -- The old hand-made Wave / Dance / Spin / Hero / T-Pose / Zombie / Cheer are gone.
    gadgets.collectOwnEmotes = function()
        local found, seen = {}, {}
        local function add(anim)
            if not isEmoteAnimation(anim) then return end
            local key = tostring(anim.AnimationId) .. "|" .. tostring(anim.Name):lower()
            if seen[key] then return end
            seen[key] = true
            local nm = tostring(anim.Name)
            if nm == "" or nm == "Animation" then nm = "Emote " .. tostring(#found + 1) end
            table.insert(found, { name = nm, anim = anim })
        end
        local char = getChar()
        local sources = {
            char,
            char and char:FindFirstChild("Animate"),
            LocalPlayer:FindFirstChildOfClass("PlayerScripts"),
            getBackpack(),
        }
        pcall(function() table.insert(sources, game:GetService("StarterPlayer")) end)
        pcall(function() table.insert(sources, game:GetService("ReplicatedStorage")) end)
        local scanned = 0
        for _, src in ipairs(sources) do
            if src then
                pcall(function()
                    for _, d in ipairs(src:GetDescendants()) do
                        scanned += 1
                        if scanned > 900 then return end
                        if d:IsA("Animation") then add(d) end
                    end
                end)
            end
            if #found >= 24 then break end
        end
        table.sort(found, function(a, b) return a.name:lower() < b.name:lower() end)
        return found
    end

    gadgets.stopEmote = function()
        for _, tr in ipairs(activeTracks) do pcall(function() tr:Stop() end) end
        table.clear(activeTracks)
        pcall(function() RunService:UnbindFromRenderStep(EMOTE_BIND) end)
        local char, hum = getChar(), getHum()
        if hum then
            pcall(function() hum.Sit = false end)
            pcall(function() hum.PlatformStand = false end)
        end
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("Motor6D") then part.Transform = CFrame.new() end
            end
        end
    end

    -- Play it through the real animation system, exactly like the Roblox emote wheel does.
    gadgets.playEmote = function(entry)
        gadgets.stopEmote()
        local hum = getHum()
        if not hum or type(entry) ~= "table" or not entry.anim then return false end
        local animator = hum:FindFirstChildOfClass("Animator") or hum
        local ok, tr = pcall(function() return animator:LoadAnimation(entry.anim) end)
        if not ok or not tr then return false end
        pcall(function() tr:Play() end)
        table.insert(activeTracks, tr)
        pcall(function()
            tr.Ended:Connect(function()
                for i = #activeTracks, 1, -1 do
                    if activeTracks[i] == tr then table.remove(activeTracks, i) end
                end
            end)
        end)
        return true
    end

    local function rebuildOwnEmotes()
        if not emScroll or not emScroll.Parent then return end
        for _, c in ipairs(emScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local list = gadgets.collectOwnEmotes()
        gadgets.ownEmoteCount = #list
        if #list == 0 then
            local none = label(emScroll, "No emotes found", UDim2.new(1, 0, 0, 22), UDim2.new(), 10, theme.muted, true)
            none.LayoutOrder = 0; none.ZIndex = 14
        end
        for idx, e in ipairs(list) do
            local eb, ec = makeTileBtn(emScroll, e.name, UDim2.new(1, 0, 0, 24), UDim2.new(), function()
                gadgets.playEmote(e)
            end, 10)
            eb.LayoutOrder = idx; ec.set(false, true)
        end
        local sb, sc = makeTileBtn(emScroll, "Stop Emote", UDim2.new(1, 0, 0, 24), UDim2.new(), function()
            gadgets.stopEmote()
            state.emoteMenu = false
            emPanel.Visible = false
        end, 10)
        sb.LayoutOrder = 999; sc.set(false, true)
    end
    gadgets.refreshOwnEmotes = rebuildOwnEmotes
    rebuildOwnEmotes()
end

-- 5. Go To Mini-GUI
do
    local panel, _, closeBtn = createMiniPanel("GotoMini", "Go To", 164, 174, UDim2.new(0.5, 258, 0.5, 78), ui.gui)
    ui.gotoPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.gotoMenu = false; panel.Visible = false
        if ui.mainToggles.gotoMenu then ui.mainToggles.gotoMenu.set(false, true) end
    end)
    ui.gotoList = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, panel)
    corner(ui.gotoList, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.gotoList)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.gotoList)
end

-- 6. Detection Mini-GUI (Opens when holding Detect Tool — includes Slapper; Safe/Unsafe ONLY on NPC & Anomaly!)
do
    local panel, _, closeBtn = createMiniPanel("DetectMini", "Detection", 178, 186, UDim2.new(0, 14, 0.5, -93), ui.gui)
    ui.detectPanel = panel
    closeBtn.MouseButton1Click:Connect(function() panel.Visible = false end)

    local rows = {
        { "Player", theme.white }, { "NPC", theme.white }, { "Anomaly", theme.red },
        { "Imposter", theme.accentHi }, { "Murderer", theme.red }, { "Sheriff", theme.green },
        { "Slapper", theme.gold }, { "Slap Action", theme.gold },
    }
    for idx, r in ipairs(rows) do
        local y = 26 + (idx - 1) * 17
        local lbl = label(panel, r[1] .. (r[1] == "Slap Action" and ": No" or ": 0"), UDim2.new(0.68, 0, 0, 16), UDim2.fromOffset(8, y), 11, r[2], true)
        lbl.ZIndex = 13; ui.detectLabels[r[1]] = lbl
        if r[1] == "NPC" or r[1] == "Anomaly" then
            local badge = label(panel, "", UDim2.new(0.32, -6, 0, 16), UDim2.new(0.68, 0, 0, y), 10, theme.green, true)
            badge.TextXAlignment = Enum.TextXAlignment.Right; badge.ZIndex = 13
            ui.detectLabels[r[1] .. "Badge"] = badge
        end
    end

    local distWrap = make("Frame", {
        Size = UDim2.new(1, -14, 0, 22), Position = UDim2.fromOffset(7, 161),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0, ZIndex = 13,
    }, panel)
    corner(distWrap, 5); stroke(distWrap, theme.green, 1, 0.35)
    local barBg = make("Frame", {
        Size = UDim2.new(1, -10, 0, 3), Position = UDim2.fromOffset(5, 17),
        BackgroundColor3 = Color3.fromRGB(20, 48, 30), BorderSizePixel = 0, ZIndex = 14,
    }, distWrap)
    ui.detectDistBar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = theme.green, BorderSizePixel = 0, ZIndex = 15 }, barBg)
    ui.detectDistLabel = label(distWrap, "Dist: --", UDim2.new(1, -10, 0, 14), UDim2.fromOffset(5, 1), 10, theme.green, true)
    ui.detectDistLabel.ZIndex = 15
end

-- 6B. Auto Loot Mini-GUI (Close Distance, Tap/Hold Mode, Optional TP Fallback + Stop TP!)
do
    local panel, _, closeBtn = createMiniPanel("AutoLootMini", "Auto Loot", 182, 148, UDim2.new(0.5, 258, 0.5, -76), ui.gui)
    ui.autoLootPanel = panel
    closeBtn.MouseButton1Click:Connect(function()
        state.autoLoot = false; state.autoLootMenu = false; state.stopLootTp = false
        panel.Visible = false
        if ui.mainToggles.autoLoot then ui.mainToggles.autoLoot.set(false, true) end
    end)

    -- Loot Distance control (-5 / value / +5)
    local distRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 26), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local distValLbl = nil
    makeTileBtn(distRow, "-", UDim2.fromOffset(26, 24), UDim2.fromOffset(0, 0), function(_, c)
        state.lootDistance = math.max(5, state.lootDistance - 5)
        if distValLbl then distValLbl.Text = "Dist: " .. tostring(state.lootDistance) .. "m" end
        task.delay(0.12, function() c.set(false, true) end)
    end, 12)
    distValLbl = label(distRow, "Dist: " .. tostring(state.lootDistance) .. "m", UDim2.new(1, -88, 0, 24), UDim2.fromOffset(34, 0), 11, theme.white, true)
    distValLbl.TextXAlignment = Enum.TextXAlignment.Center; distValLbl.ZIndex = 14
    makeTileBtn(distRow, "+", UDim2.fromOffset(26, 24), UDim2.new(1, -26, 0, 0), function(_, c)
        state.lootDistance = math.min(250, state.lootDistance + 5)
        if distValLbl then distValLbl.Text = "Dist: " .. tostring(state.lootDistance) .. "m" end
        task.delay(0.12, function() c.set(false, true) end)
    end, 12)

    -- Tap to Loot / Hold to Loot selector (clearly highlights active mode!)
    local modeRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 55), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    local tapBtn, holdBtn = nil, nil
    local function syncLootModeBtns()
        if tapBtn then tapBtn.BackgroundColor3 = (not state.lootHoldMode) and theme.accent or theme.bgCell end
        if holdBtn then holdBtn.BackgroundColor3 = state.lootHoldMode and theme.accent or theme.bgCell end
    end
    tapBtn = makeTileBtn(modeRow, "Tap Loot", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0), function(_, c)
        state.lootHoldMode = false
        syncLootModeBtns()
        task.delay(0.12, function() c.set(false, true) end)
    end, 10)
    holdBtn = makeTileBtn(modeRow, "Hold Loot", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0), function(_, c)
        state.lootHoldMode = true
        syncLootModeBtns()
        task.delay(0.12, function() c.set(false, true) end)
    end, 10)
    syncLootModeBtns()

    -- TP Fallback toggle (OFF by default — teleports to boxes/items/trees/stones/coals for manual collection!)
    local tpRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 84), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    label(tpRow, "TP to Loot", UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(4, 0), 10.5, theme.white, true).ZIndex = 14
    makeMiniPill(tpRow, function(on) state.lootTpFallback = on end, false)

    -- Stop TP toggle (works ONLY when turned ON; stops active TP & blocks TP to another lootable even without manual collection!)
    local stopRow = make("Frame", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 114), BackgroundTransparency = 1, ZIndex = 13 }, panel)
    label(stopRow, "Stop TP", UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(4, 0), 10.5, theme.red, true).ZIndex = 14
    makeMiniPill(stopRow, function(on) state.stopLootTp = on end, false)
end

-- 7. Circular Radar Map + Very Small Down Arrow (▼) -> Dropdown Player/Entity Teleport List!
do
    ui.mapWrap = make("Frame", {
        Name = "MapWrap", Size = UDim2.fromOffset(124, 144), Position = UDim2.new(1, -140, 0, 56),
        BackgroundTransparency = 1, Visible = false, ZIndex = 12,
    }, ui.gui)
    local mapDragged = false
    makeDraggable(ui.mapWrap, ui.mapWrap, function(moved) mapDragged = moved end)

    ui.mapCircle = make("TextButton", {
        Name = "MapRadar", Size = UDim2.fromOffset(114, 114), Position = UDim2.fromOffset(5, 0),
        BackgroundColor3 = theme.bgDark, BackgroundTransparency = math.min(1, theme.panelTrans + 0.06),
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 13,
    }, ui.mapWrap)
    make("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.mapCircle)
    stroke(ui.mapCircle, theme.accent, 2, 0, true)
    table.insert(ui.themedPanels, ui.mapCircle)
    makeDraggable(ui.mapCircle, ui.mapWrap, function(moved) mapDragged = moved end)

    make("Frame", { Size = UDim2.new(1, -12, 0, 1), Position = UDim2.fromOffset(6, 56), BackgroundColor3 = theme.border, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)
    make("Frame", { Size = UDim2.new(0, 1, 1, -12), Position = UDim2.fromOffset(56, 6), BackgroundColor3 = theme.border, BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 14 }, ui.mapCircle)

    ui.mapArrowBtn = make("TextButton", {
        Name = "MapDropdownArrow", Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -20, 0, 0),
        BackgroundColor3 = theme.bgDark, Text = "▼", TextColor3 = theme.white, TextSize = 9,
        Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 18,
    }, ui.mapWrap)
    corner(ui.mapArrowBtn, 5); stroke(ui.mapArrowBtn, theme.accent, 1.3, 0, true)

    ui.mapFooter = label(ui.mapWrap, "P:0 N:0 A:0", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 118), 10, theme.white, true)
    ui.mapFooter.BackgroundColor3 = theme.bgDark; ui.mapFooter.BackgroundTransparency = theme.panelTrans
    ui.mapFooter.TextXAlignment = Enum.TextXAlignment.Center; ui.mapFooter.ZIndex = 13
    corner(ui.mapFooter, 6); stroke(ui.mapFooter, theme.accent, 1.2, 0.1, true)
    table.insert(ui.themedPanels, ui.mapFooter)

    local mList, _, mClose = createMiniPanel("MapListMini", "Map Players", 172, 184, UDim2.new(1, -322, 0, 56), ui.gui)
    ui.mapListPanel = mList
    mClose.MouseButton1Click:Connect(function()
        state.mapListOpen = false; mList.Visible = false
        if ui.mapArrowBtn then ui.mapArrowBtn.Text = "▼" end
    end)

    ui.mapListScroll = make("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -30), Position = UDim2.fromOffset(6, 25),
        BackgroundColor3 = theme.bgCell, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = theme.accentHi,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13,
    }, mList)
    corner(ui.mapListScroll, 7)
    make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ui.mapListScroll)
    make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ui.mapListScroll)

    local function rebuildMapTeleportList()
        if not ui.mapListScroll then return end
        for _, c in ipairs(ui.mapListScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local scan = scanGameEntities()
        local function addEntry(tag, name, pos, color)
            local b = makeTileBtn(ui.mapListScroll, "[" .. tag .. "] " .. name, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, ctrl)
                local root = getRoot()
                if root and pos then
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
                    task.delay(0.22, function() ctrl.set(false, true) end)
                end
            end, 10)
            b.TextColor3 = color or theme.white; b.TextXAlignment = Enum.TextXAlignment.Left
        end
        for _, p in ipairs(scan.players) do addEntry("P", p.name, p.pos, theme.green) end
        for _, n in ipairs(scan.npcs) do addEntry(n.safe and "NPC Safe" or "NPC Unsafe", n.name, n.pos, theme.yellow) end
        for _, a in ipairs(scan.anomalies) do addEntry("Anomaly", a.name, a.pos, theme.red) end
    end

    local function toggleMapList()
        state.mapListOpen = not state.mapListOpen
        mList.Visible = state.mapListOpen
        if ui.mapArrowBtn then ui.mapArrowBtn.Text = state.mapListOpen and "▲" or "▼" end
        if state.mapListOpen then rebuildMapTeleportList() end
    end
    ui.mapArrowBtn.MouseButton1Click:Connect(toggleMapList)
    ui.mapCircle.MouseButton1Click:Connect(function()
        if mapDragged then mapDragged = false return end
        toggleMapList()
    end)
    ui.refreshMapList = rebuildMapTeleportList
end

-- ============================================================================
--  Unified Player Lists & Inventory Refreshers
-- ============================================================================
gadgets.refreshPlayerLists = function(leaving)
    if state.viewTarget == leaving then gadgets.stopView() end
    if ui.viewListPanel and ui.viewListPanel.Visible and gadgets.refreshViewList then gadgets.refreshViewList() end
    if ui.trollPlayerScroll and ui.trollPlayerScroll.Parent then
        for _, c in ipairs(ui.trollPlayerScroll:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then table.insert(list, p) end
        end
        if state.selectedTrollPlayer == leaving then
            state.selectedTrollPlayer = nil; state.trollRunning = false; state.activeTrollMode = nil
            if state.noclipJumpscareActive then state.noclipJumpscareActive = false gadgets.syncNoclipNow() end
        end
        if not state.selectedTrollPlayer and #list > 0 then state.selectedTrollPlayer = list[1] end
        if ui.trollCountLabel then
            ui.trollCountLabel.Text = "Players (" .. (state.selectedTrollPlayer and "1" or "0") .. "/" .. tostring(#Players:GetPlayers()) .. ")"
        end
        for i, p in ipairs(list) do
            local sel = (state.selectedTrollPlayer == p)
            local rowBtn = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = sel and theme.accent or theme.bgCell,
                BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = i, ZIndex = 12,
            }, ui.trollPlayerScroll)
            corner(rowBtn, 6)
            if sel then ui.themedActiveBtns[rowBtn] = true end
            local ic = drawUserGlyph(rowBtn, 15)
            ic.Position = UDim2.fromOffset(5, 5)
            label(rowBtn, p.DisplayName, UDim2.new(1, -26, 1, 0), UDim2.fromOffset(24, 0), 11, theme.white, sel).ZIndex = 13
            rowBtn.MouseButton1Click:Connect(function()
                state.selectedTrollPlayer = p
                if gadgets.refreshPlayerLists then gadgets.refreshPlayerLists() end
            end)
        end
    end

    if ui.gotoList and ui.gotoList.Parent then
        for _, c in ipairs(ui.gotoList:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        local idx = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= leaving then
                idx += 1
                local b = makeTileBtn(ui.gotoList, p.DisplayName, UDim2.new(1, 0, 0, 25), UDim2.new(), function(_, ctrl)
                    local root = getRoot()
                    local tRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if root and tRoot then
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.CFrame = tRoot.CFrame + Vector3.new(0, 2.2, 1.5)
                        task.delay(0.22, function() ctrl.set(false, true) end)
                    end
                end, 11)
                b.LayoutOrder = idx
            end
        end
    end

    if state.mapListOpen and ui.refreshMapList then ui.refreshMapList() end
end

gadgets.refreshPlayerLists()
track(Players.PlayerAdded:Connect(function() task.defer(gadgets.refreshPlayerLists) end))
track(Players.PlayerRemoving:Connect(function(p)
    if gadgets.tpFlingTarget == p then stopTpFlingAndReturn() end
    gadgets.refreshPlayerLists(p)
end))

-- ============================================================================
--  XXSmall Draggable Ghost Side Button (Live Color & Transparency!)
-- ============================================================================
ui.sideGhost = make("TextButton", {
    Name = "GhostSideButton",
    Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -50, 1, -52),
    BackgroundColor3 = theme.bgDark, BackgroundTransparency = math.min(1, theme.ghostTrans + 0.04),
    BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 20,
}, ui.gui)
corner(ui.sideGhost, 9)
stroke(ui.sideGhost, theme.ghostColor, 2, 0)
ui.sideGhostIcon = drawGhost(ui.sideGhost, 26)
ui.sideGhostIcon.Position = UDim2.fromOffset(5, 5)

local ghostDragged = false
makeDraggable(ui.sideGhost, ui.sideGhost, function(moved) ghostDragged = moved end)
ui.sideGhost.MouseButton1Click:Connect(function()
    if ghostDragged then ghostDragged = false return end
    ui.main.Visible = not ui.main.Visible
end)
closeMainBtn.MouseButton1Click:Connect(function() ui.main.Visible = false end)

showTab("Main")

-- ============================================================================
--  Character Respawn, Slow Move Speed Guard, & Inventory Watchers
-- ============================================================================
local function watchContainer(container)
    if not container then return end
    track(container.ChildAdded:Connect(function()
        task.defer(function() if gadgets.refreshInventory then gadgets.refreshInventory() end end)
    end))
    track(container.ChildRemoved:Connect(function()
        task.defer(function() if gadgets.refreshInventory then gadgets.refreshInventory() end end)
    end))
end
watchContainer(getBackpack())

local function setupCharacter(char)
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum or unloaded then return end
    hum.AutoRotate = true
    hum.PlatformStand = false
    gadgets.applySpeed()
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if (state.speedOn or state.slowMove) and not updatingSpeed then
            local expected = state.slowMove and 8 or math.clamp(state.speed, 1, 500)
            if hum.WalkSpeed ~= expected then gadgets.applySpeed() end
        end
    end)
    watchContainer(char)
    LocalPlayer:WaitForChild("Backpack", 5)
    if not unloaded then
        task.defer(function()
            if state.clickTpTool then giveClickTpTool() end
            if state.tpFlingTool then giveTpFlingTool() end
            if state.noclipTool then giveNoclipTool() end
            if state.detectTool then giveDetectTool() end
            if state.auraFarm and gadgets.giveAuraFarmTool then gadgets.giveAuraFarmTool() end
            if gadgets.refreshInventory then gadgets.refreshInventory() end
            -- Respawned while Aura Farming was running? Keep it running on the new body.
            if state.auraActive then
                gadgets.auraMeterNextStep = 0
                if syncAuraUi then syncAuraUi() end
            end
            -- Fly survived the respawn? Bring the small Fly GUI back with it!
            if state.fly and ui.flyPanel then ui.flyPanel.Visible = true end
        end)
    end
end
if LocalPlayer.Character then task.spawn(setupCharacter, LocalPlayer.Character) end
track(LocalPlayer.CharacterAdded:Connect(setupCharacter))

-- ============================================================================
--  Clean Unload / Cleanup
-- ============================================================================
local function cleanupScript()
    if unloaded then return end
    unloaded = true

    state.infiniteJump = false; state.speedOn = false; state.slowMove = false
    state.fly = false; state.noclip = false; state.noclipToolActive = false
    state.noclipJumpscareActive = false; state.noclipPenetrateActive = false; gadgets.trollRunVelocity = nil
    state.slowFall = false; state.swim = false; state.freeCam = false
    state.antiFling = false; state.flingOn = false; state.autoClick = false
    state.autoFarmCoins = false; state.autoLoot = false; state.autoLootMenu = false; state.stopLootTp = false; state.lootTpFallback = false; state.espBox = false
    state.camLock = false; state.showFov = false; state.mapOn = false
    state.walkBlock = false; state.detectTool = false; state.clickTpTool = false
    state.tpFlingTool = false; state.noclipTool = false; state.inventoryMenu = false
    state.trollRunning = false; state.activeTrollMode = nil; gadgets.trollLastCF = nil
    state.auraFarm = false; state.auraActive = false
    state.attackSpeedOn = false; state.attackSpeed = 5; state.noclipPenetrateActive = false
    state.quiOn = false; state.autoTpOn = false; state.quiMode = "spawn"; state.quiSetCF = nil
    gadgets.quiNextTp = 0; gadgets.quiSpawnCache = nil; gadgets.quiSpawnCacheAt = nil
    if gadgets.restoreAttackSpeed then pcall(gadgets.restoreAttackSpeed) end
    gadgets.auraMeterNextStep = 0
    state.flySpeed = 60
    if gadgets.origCamFov then
        local cam = getCamera()
        if cam then pcall(function() cam.FieldOfView = gadgets.origCamFov end) end
    end
    state.camPov = POV_DEFAULT
    state.viewMenu = false; state.viewListOpen = false; state.viewFirstPerson = false; state.viewFreeLook = false
    gadgets.flyHoldInput = nil; gadgets.flyPulseUntil = 0; gadgets.flyJumpUntil = 0
    gadgets.viewDrag = false; gadgets.viewTouchId = nil; gadgets.viewTouchLast = nil
    gadgets.slapGameCache = nil; gadgets.slapGameCacheAt = nil

    removeClickTpTool()
    removeTpFlingTool()
    removeNoclipTool()
    removeDetectTool()
    -- Drop the Aura Farming Tool (this also switches teleport movement off)!
    if gadgets.removeAuraFarmTool then gadgets.removeAuraFarmTool() end
    if gadgets.setAuraActive then pcall(gadgets.setAuraActive, false) end
    gadgets.removeWalkBlock()
    clearBoxEsp()
    pcall(function() RunService:UnbindFromRenderStep("ReCreateEmoteRender") end)
    if gadgets.stopEmote then pcall(gadgets.stopEmote) end
    gadgets.stopFreeCam()
    if gadgets.stopView then pcall(gadgets.stopView) end
    applyTimeOfDay(nil)
    applyPerspective("Default")

    local hum = getHum()
    if hum then
        pcall(function() hum.AutoRotate = true end)
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum.Sit = false end)
        pcall(function() hum.WalkSpeed = 16 end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end

    for _, e in pairs(gadgets.espPlayers) do
        if e.highlight then e.highlight:Destroy() end
        if e.label then e.label:Destroy() end
        for _, b in ipairs(e.bones) do if b and b.Parent then b:Destroy() end end
    end
    table.clear(gadgets.espPlayers)

    for _, conn in ipairs(connections) do
        pcall(function()
            if type(conn) == "thread" then task.cancel(conn)
            elseif conn and conn.Disconnect then conn:Disconnect() end
        end)
    end
    table.clear(connections)

    _G.__ReCreateCleanup = nil
    if highlightFolder and highlightFolder.Parent then highlightFolder:Destroy() end
    if ui.gui and ui.gui.Parent then ui.gui:Destroy() end
end

_G.__ReCreateGoatCleanup = cleanupScript
_G.__ReCreateCleanup = cleanupScript
print("ReCreate by Quirante (ReCreateGoat.lua) loaded | UNIVERSAL | ALLOWED_GAME_ID = " .. tostring(ALLOWED_GAME_ID))
