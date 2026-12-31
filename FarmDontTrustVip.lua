-- FarmDontTrustVip.lua
local Players, RunService, UIS = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local lp = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if env.DTClean then pcall(env.DTClean) end
if env.FCClean then pcall(env.FCClean) end
if env.DTFarmClean then pcall(env.DTFarmClean) end
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local ok, root = pcall(function() return gethui() end)
if not ok or not root then root = game:GetService("CoreGui") end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DontTrustvip", false
if not pcall(function() gui.Parent = root end) then root = lp.PlayerGui gui.Parent = root end

local conns, tags, alive = {}, {}, true
local function sweep(seen)
	for m, t in tags do
		if not seen[m] then t[1]:Destroy() t[2]:Destroy() tags[m] = nil end
	end
end
local function clean()
	if not alive then return end
	alive = false
	for _, c in conns do c:Disconnect() end
	sweep({})
	gui:Destroy()
end
env.DTClean = clean

local function parts()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid"), c
end
local function children(name)
	local f = workspace:FindFirstChild(name)
	return f and f:GetChildren() or {}
end
local function monsters()
	local list = {}
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and (m.Name == "Monster" or m:GetAttribute("SkinOf")) then table.insert(list, m) end
	end
	return list
end
local function zone()
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("SafeZone")
end
local function inElevator(pos, extra)
	local e = extra or 0
	local z = zone()
	if not z then return false end
	local r = z.CFrame:PointToObjectSpace(pos)
	return math.abs(r.X) < z.Size.X / 2 + 2 + e and math.abs(r.Y) < z.Size.Y / 2 + 3 + e and math.abs(r.Z) < z.Size.Z / 2 + 2 + e
end
local function promptPos(p)
	local a = p.Parent
	if a:IsA("Attachment") then return a.WorldPosition end
	return a:IsA("BasePart") and a.Position or nil
end

-- ESP (distance shown in real meters)
local function mark(model, text, color, seen)
	local t = tags[model]
	if not t then
		local h = Instance.new("Highlight") h.Adornee, h.FillTransparency, h.Parent = model, 0.7, gui
		local b = Instance.new("BillboardGui") b.Adornee, b.AlwaysOnTop, b.Parent = model, true, gui
		b.Size, b.StudsOffset = UDim2.fromOffset(240, 34), Vector3.new(0, 4, 0)
		local l = Instance.new("TextLabel") l.BackgroundTransparency, l.Size, l.Parent = 1, UDim2.fromScale(1, 1), b
		l.Font, l.TextSize, l.TextStrokeTransparency = Enum.Font.GothamBold, 13, 0
		t = { h, b, l } tags[model] = t
	end
	local hrp = parts()
	local pos = model:GetPivot().Position
	t[1].Enabled, t[2].Enabled = pos.Y > -100, pos.Y > -100
	t[1].FillColor, t[1].OutlineColor, t[3].TextColor3 = color, color, color
	t[3].Text = text .. (hrp and ("  " .. math.floor((pos - hrp.Position).Magnitude * 0.28) .. "m") or "")
	seen[model] = true
end
local function espPass()
	local seen = {}
	for _, p in Players:GetPlayers() do
		if p ~= lp and p.Character then mark(p.Character, "PLAYER " .. p.DisplayName, Color3.fromRGB(80, 255, 120), seen) end
	end
	for _, m in monsters() do
		local text, id = "SKINWALKER", m:GetAttribute("SkinOf")
		local who = m:GetAttribute("Skinned") and id and Players:GetPlayerByUserId(id)
		if who then text = text .. " (" .. who.DisplayName .. ")" end
		mark(m, text, Color3.fromRGB(255, 60, 60), seen)
	end
	for _, a in children("Anomalies") do
		mark(a, "ANOMALY " .. tostring(a:GetAttribute("Kind") or a.Name), Color3.fromRGB(255, 170, 40), seen)
	end
	sweep(seen)
end

-- Holds a prompt for its full time (items, gifts, lucky blocks)
local holding = false
local LOOT_REACH = 5 / 0.28 -- 5 meters in studs
local function use(p)
	local hold, dist, sight = p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight
	p.MaxActivationDistance, p.RequiresLineOfSight = math.max(dist, LOOT_REACH), false
	holding = true
	if hold <= 0 and fireproximityprompt then
		fireproximityprompt(p)
	else
		task.wait() -- let the longer reach apply
		p:InputHoldBegin()
		task.wait(hold + 0.15)
		p:InputHoldEnd()
	end
	p.MaxActivationDistance, p.RequiresLineOfSight = dist, sight
	holding = false
end

-- Instant pickup: fires right away, restores the prompt afterwards
local original = setmetatable({}, { __mode = "k" })
local function grab(p)
	original[p] = original[p] or { p.MaxActivationDistance, p.RequiresLineOfSight }
	p.MaxActivationDistance, p.RequiresLineOfSight = math.max(original[p][1], LOOT_REACH), false
	fireproximityprompt(p)
	task.delay(0.3, function()
		local o = original[p]
		if o then p.MaxActivationDistance, p.RequiresLineOfSight = o[1], o[2] original[p] = nil end
	end)
end

-- Auto loot / auto hold: everything in reach, never inside the elevator
local skip = {}
local function lootPass(holdOnly, instantOnly)
	local hrp = parts()
	if not hrp or inElevator(hrp.Position) then return end
	for _, name in { "Pickups", "Gifts", "LuckyBlocks" } do
		for _, obj in children(name) do
			local p = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
			local pos = p and p.Enabled and promptPos(p)
			if pos and (skip[obj] or 0) < os.clock() and not inElevator(pos, 6)
				and (not instantOnly or p.HoldDuration <= 0)
				and (not holdOnly or p.HoldDuration > 0)
				and (pos - hrp.Position).Magnitude <= math.max(p.MaxActivationDistance, LOOT_REACH)
				and p.MaxActivationDistance > 0
				and (name ~= "LuckyBlocks" or p.ActionText:find("FREE")) then
				if p.HoldDuration <= 0 and fireproximityprompt then
					skip[obj] = os.clock() + 0.2
					grab(p)
				elseif not holding then
					skip[obj] = os.clock() + 1.5
					task.spawn(use, p)
				end
			end
		end
	end
end

-- Auto drop carried loot inside the elevator (equips it for you)
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local dropping, farmOn = false, false
local function dropPass()
	local hrp, hum, char = parts()
	if farmOn or not hrp or not hum or not inElevator(hrp.Position) then return end
	for _, bag in { char, lp.Backpack } do
		for _, tool in bag:GetChildren() do
			if tool:IsA("Tool") and tool:GetAttribute("Value") and not tool:GetAttribute("Weapon") then
				dropping = true
				if tool.Parent ~= char then hum:EquipTool(tool) task.wait(0.05) end
				if tool.Parent == char then remotes.Drop:FireServer() task.wait(0.12) end
				dropping = false
				return
			end
		end
	end
end

-- Auto shot: needs a gun, only fires with a clear line of sight
local GUNS = { Pistol = 0.75, AK47 = 0.1, Minigun = 0.075 }
local lastShot = 0
local function shotPass()
	local _, hum, char = parts()
	local head = char and char:FindFirstChild("Head")
	if dropping or not hum or not head or lp:GetAttribute("State") ~= "Alive" then return end
	local gun, item
	for _, bag in { char, lp.Backpack } do
		for _, tool in bag:GetChildren() do
			local n = tool:GetAttribute("Item")
			if not gun and n and GUNS[n] and (n ~= "AK47" or lp:GetAttribute("Class") == "Soldier") then gun, item = tool, n end
		end
	end
	if not gun or os.clock() - lastShot < GUNS[item] then return end
	for _, m in monsters() do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and r.Position.Y > -50 and m:GetAttribute("State") ~= "Hidden" then
			local dir = r.Position - head.Position
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char, m, workspace:FindFirstChild("Pickups") }
			if dir.Magnitude <= 140 and not workspace:Raycast(head.Position, dir, rp) then
				if gun.Parent ~= char then hum:EquipTool(gun) task.wait(0.1) end
				lastShot = os.clock()
				remotes.Weapon:FireServer("Shoot", item, r.Position - head.Position)
				return
			end
		end
	end
end

-- Teleports and auto avoid
local spots = {}
local escapeTo, avoidMeters, avoidOn, speedOn, jumpOn = "Elevator", 2, false, false, false
local speed, oldSpeed, lastEscape, last = 30, nil, 0, {}
local function tp(cf)
	local hrp = parts()
	if hrp and cf then hrp.CFrame = cf hrp.AssemblyLinearVelocity = Vector3.zero end
end
local function note(text) SN:Notify({ Title = "DontTrustvip", Content = text, Duration = 2 }) end

local function threats()
	local list = {}
	for _, m in monsters() do
		if not m:GetAttribute("Stunned") and m:GetPivot().Position.Y > -100 then table.insert(list, m) end
	end
	for _, a in children("Anomalies") do
		if a:IsA("Model") and a:GetAttribute("Health") ~= 0 then table.insert(list, a) end
	end
	return list
end
local function avoid(dt)
	local hrp = parts()
	if not hrp or hrp.Anchored or lp:GetAttribute("State") ~= "Alive" then return end
	local reach, danger, near = avoidMeters / 0.28, false, {}
	for _, m in threats() do
		local pos = m:GetPivot().Position
		local vel = last[m] and (pos - last[m]) / math.max(dt, 0.001) or Vector3.zero
		if vel.Magnitude > 60 then vel = Vector3.zero end
		last[m] = pos
		table.insert(near, pos)
		-- also look 0.25s ahead so a running monster is caught in time
		if (pos - hrp.Position).Magnitude <= reach or (pos + vel * 0.25 - hrp.Position).Magnitude <= reach then danger = true end
	end
	if not danger or os.clock() - lastEscape < 1 then return end
	local z = zone()
	local lift = z and CFrame.new(z.Position)
	local first, second = lift, spots[1] or spots[2]
	if escapeTo == "Set spot" then first, second = second, lift end
	local function safe(cf)
		if not cf then return false end
		for _, s in near do if (s - cf.Position).Magnitude < reach + 6 then return false end end
		return true
	end
	local dest = safe(first) and first or safe(second) and second
	if dest then lastEscape = os.clock() tp(dest) note("Danger close - escaped") end
end

-- Auto farm: best item first, drop when full, stop at max value, resume next floor
local maxValue, doneFloor, lastDown, farmSkip = 0, nil, 0, {}
local function carried()
	local list, count = {}, 0
	local _, _, char = parts()
	for _, bag in { char, lp.Backpack } do
		for _, t in bag:GetChildren() do
			if t:IsA("Tool") then
				count += 1
				if t:GetAttribute("Value") and not t:GetAttribute("Weapon") then table.insert(list, t) end
			end
		end
	end
	return list, count
end
local function capacity()
	local good, n = pcall(function()
		local shared = game:GetService("ReplicatedStorage").Shared
		return require(shared.Config).Player.MaxItems + require(shared.ClassConfig).extraSlots(lp)
	end)
	return good and n or 4
end
local function best()
	local pick, prompt, top = nil, nil, -1
	for _, obj in children("Pickups") do
		local p = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
		local value, pos = obj:GetAttribute("Value") or 0, obj:GetPivot().Position
		if p and p.Enabled and value > top and pos.Y > -100 and (farmSkip[obj] or 0) < os.clock() and not inElevator(pos, 6) then
			local safe = true
			for _, m in threats() do if (m:GetPivot().Position - pos).Magnitude < 25 then safe = false end end
			if safe then pick, prompt, top = obj, p, value end
		end
	end
	return pick, prompt
end
local function toElevator()
	local z = zone()
	if z then tp(CFrame.new(z.Position)) end
end
local function farmDrop()
	toElevator() task.wait(0.25)
	dropping = true
	for _, tool in (carried()) do
		local _, hum, char = parts()
		if not farmOn or not hum then break end
		hum:EquipTool(tool) task.wait(0.05)
		if tool.Parent == char then remotes.Drop:FireServer() task.wait(0.12) end
	end
	dropping = false
end
local function goDown()
	local z, map = zone(), workspace:FindFirstChild("Map")
	local lift = map and map:FindFirstChild("Lift")
	local down = lift and lift:FindFirstChild("Down")
	local p = down and down:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not z or not p then return end
	tp(CFrame.new(p.Parent.WorldPosition:Lerp(z.Position, 0.3))) task.wait(0.3)
	use(p)
end
local function farmStep()
	local hrp = parts()
	if not hrp or lp:GetAttribute("State") ~= "Alive" or workspace:GetAttribute("Phase") ~= "Playing" then return end
	local floor = workspace:GetAttribute("Floor")
	if doneFloor and doneFloor ~= floor then
		doneFloor = nil
		table.clear(farmSkip)
		task.wait(3)
		return
	end
	local list, count = carried()
	local quota, banked = workspace:GetAttribute("Quota"), workspace:GetAttribute("LiftValue") or 0
	local held = 0
	for _, t in list do held += t:GetAttribute("Value") end
	local limit = maxValue > 0 and maxValue or quota
	if doneFloor or (limit and banked >= limit) then
		if not doneFloor then
			if #list > 0 then farmDrop() end
			toElevator()
			doneFloor = floor
			note("Target reached - waiting for next floor")
		end
		if quota and banked >= quota and os.clock() - lastDown > 10 then lastDown = os.clock() goDown() end
	elseif #list > 0 and (count >= capacity() or (limit and banked + held >= limit)) then
		farmDrop()
	else
		local obj, p = best()
		if not obj then
			if #list > 0 then farmDrop() elseif not inElevator(hrp.Position) then toElevator() end
			return
		end
		local folder, start = obj.Parent, os.clock()
		tp(CFrame.new(obj:GetPivot().Position + Vector3.new(0, 3, 0)))
		repeat
			task.wait(0.08)
			if p.HoldDuration <= 0 and fireproximityprompt then grab(p) else use(p) end
		until obj.Parent ~= folder or os.clock() - start > 0.8 or not farmOn
		if obj.Parent == folder then
			farmSkip[obj] = os.clock() + 10
			if #list > 0 then farmDrop() end
		end
	end
end

-- Always day
local Lighting = game:GetService("Lighting")
local dayOld
local function dayPass()
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	dayOld = dayOld or { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd, air = air, density = air and air.Density }
	Lighting.ClockTime, Lighting.Brightness, Lighting.FogEnd = 14, 2, 100000
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180), Color3.fromRGB(180, 180, 180)
	if air then air.Density = 0 end
end
local function dayOff()
	if not dayOld then return end
	for _, k in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "FogEnd" } do Lighting[k] = dayOld[k] end
	if dayOld.air then dayOld.air.Density = dayOld.density end
	dayOld = nil
end

-- Draggable buttons (tap vs drag)
local function drag(handle, target, onTap, onPress)
	table.insert(conns, handle.InputBegan:Connect(function(i)
		local mouse = i.UserInputType == Enum.UserInputType.MouseButton1
		if not mouse and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if onPress then onPress() end
		local start, from, moved, move, stop = i.Position, target.Position, false, nil, nil
		move = UIS.InputChanged:Connect(function(m)
			if m == i or (mouse and m.UserInputType == Enum.UserInputType.MouseMovement) then
				local d = m.Position - start
				if d.Magnitude > 8 then moved = true end
				if moved then target.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y) end
			end
		end)
		stop = UIS.InputEnded:Connect(function(e)
			if e == i or (mouse and e.UserInputType == Enum.UserInputType.MouseButton1) then
				move:Disconnect() stop:Disconnect()
				if not moved and onTap then onTap() end
			end
		end)
	end))
end
local function box(class, parent, text, pos, w, h)
	local b = Instance.new(class)
	b.Position, b.Size, b.Parent = pos, UDim2.fromOffset(w, h), parent
	b.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
	if class ~= "Frame" then
		b.Text, b.TextColor3, b.Font, b.TextSize = text, Color3.new(1, 1, 1), Enum.Font.GothamBold, 14
	end
	Instance.new("UICorner").Parent = b
	return b
end
local function jump()
	local hrp = parts()
	if jumpOn and hrp then
		local v = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(v.X, 50, v.Z)
	end
end
local jumpButton = box("TextButton", gui, "JUMP", UDim2.new(1, -90, 1, -205), 62, 62)
jumpButton.Visible = false
drag(jumpButton, jumpButton, nil, jump)

-- TP 1 / TP 2: first tap saves, next tap teleports, hold 1s to clear. Drag to move.
local panel = box("Frame", gui, nil, UDim2.new(0.6, 0, 0.3, 0), 112, 52)
panel.Visible = false
for n = 1, 2 do
	local b = box("TextButton", panel, "TP", UDim2.fromOffset(5 + (n - 1) * 54, 5), 48, 42)
	b.BackgroundColor3 = Color3.fromRGB(48, 52, 72)
	local tag = Instance.new("TextLabel")
	tag.BackgroundTransparency, tag.Position, tag.Size = 1, UDim2.new(1, -12, 0, 1), UDim2.fromOffset(10, 11)
	tag.Text, tag.TextSize, tag.Font, tag.TextColor3, tag.Parent = tostring(n), 10, Enum.Font.GothamBold, Color3.fromRGB(90, 220, 255), b
	local pressed = 0
	drag(b, panel, function()
		local hrp = parts()
		if os.clock() - pressed >= 1 then
			spots[n] = nil note("TP " .. n .. " cleared")
		elseif spots[n] then
			tp(spots[n])
		elseif hrp then
			spots[n] = hrp.CFrame note("TP " .. n .. " saved")
		end
	end, function() pressed = os.clock() end)
end

-- Menu (everything starts off)
local Window = SN:CreateWindow({ Title = "DontTrustvip", Size = UDim2.fromOffset(340, 320), OnClose = clean })
local Main, Tele = Window:CreateTab("Main"), Window:CreateTab("Teleport")
local function loop(name, pass, gap, off)
	Main:CreateToggle({ Name = name, Callback = function(on, active)
		while active() and alive do pass() task.wait(gap) end
		if off and (not on or not alive) then off() end
	end })
end
loop("ESP", espPass, 0.4, function() sweep({}) end)
loop("Auto loot (when close)", lootPass, 0)
loop("Auto hold (items/boxes)", function() lootPass(true) end, 0.05)
loop("Auto drop at elevator", dropPass, 0.05)
loop("Auto shot skinwalker", shotPass, 0.05)
loop("Always day", dayPass, 0, dayOff)
Main:CreateToggle({ Name = "Speed", Callback = function(on)
	local _, hum = parts()
	speedOn = on
	if hum and on then oldSpeed = hum.WalkSpeed elseif hum and oldSpeed then hum.WalkSpeed = oldSpeed end
end })
Main:CreateSlider({ Name = "Speed value", Min = 12, Max = 50, Default = 30, Callback = function(n) speed = n end })
Main:CreateToggle({ Name = "Infinite jump", Callback = function(on) jumpOn = on end })
Main:CreateToggle({ Name = "Auto avoid monster/anomaly", Callback = function(on) avoidOn = on end })
Main:CreateDropdown({ Name = "Escape to", Options = { "Elevator", "Set spot" }, Default = "Elevator", Callback = function(v) escapeTo = v end })
Main:CreateSlider({ Name = "Escape when within", Min = 2, Max = 15, Default = 2, Suffix = " m", Callback = function(n) avoidMeters = n end })

local Farm = Window:CreateTab("Farm")
Farm:CreateToggle({ Name = "Auto farm", Callback = function(on, active)
	farmOn, doneFloor = on, nil
	task.spawn(function()
		while active() and alive do
			if not doneFloor then pcall(lootPass, false, true) end
			task.wait()
		end
	end)
	while active() and alive do
		local good, err = pcall(farmStep)
		if not good then dropping = false warn("[DTFarm] " .. tostring(err)) task.wait(1) end
		task.wait(0.05)
	end
end })
Farm:CreateSlider({ Name = "Max value (0 = quota)", Min = 0, Max = 20000, Default = 0, Callback = function(n) maxValue, doneFloor = n, nil end })

Tele:CreateToggle({ Name = "TP buttons", Callback = function(on) if alive then panel.Visible = on end end })
local pick
local itemList = Tele:CreateDropdown({ Name = "Item on this floor", Options = {}, Callback = function(v) pick = v end })
local function nearest(name)
	local hrp = parts()
	local best, dist = nil, math.huge
	for _, obj in children("Pickups") do
		local pos = obj:GetPivot().Position
		if hrp and obj.Name == name and not inElevator(pos) and (pos - hrp.Position).Magnitude < dist then
			best, dist = pos, (pos - hrp.Position).Magnitude
		end
	end
	return best
end
Tele:CreateButton({ Name = "TP to item", Callback = function()
	local pos = pick and nearest(pick)
	if pos then tp(CFrame.new(pos + Vector3.new(0, 3, 0))) else note("Pick an item first") end
end })
task.spawn(function() -- keeps the item list matched to the current floor
	local shown = ""
	while alive do
		local names, seen = {}, {}
		for _, obj in children("Pickups") do
			if not seen[obj.Name] and not inElevator(obj:GetPivot().Position) then
				seen[obj.Name] = true table.insert(names, obj.Name)
			end
		end
		table.sort(names)
		local key = table.concat(names, ",")
		if key ~= shown then shown = key itemList:Refresh(names, true) end
		task.wait(3)
	end
end)

table.insert(conns, RunService.Heartbeat:Connect(function(dt)
	if avoidOn then avoid(dt) end
end))
table.insert(conns, RunService.PreSimulation:Connect(function()
	local hrp, hum = parts()
	if speedOn and hrp and hum then
		hum.WalkSpeed = speed
		-- the game rewrites WalkSpeed every frame, so push the movement too
		local d, v = hum.MoveDirection, hrp.AssemblyLinearVelocity
		if d.Magnitude > 0 and not hrp.Anchored and not hum.SeatPart then
			hrp.AssemblyLinearVelocity = Vector3.new(d.X * speed, v.Y, d.Z * speed)
		end
	end
	-- own JUMP button only when the game has none
	local g = lp.PlayerGui:FindFirstChild("JumpButton", true)
	jumpButton.Visible = jumpOn and not (g and g.Visible)
end))
table.insert(conns, UIS.JumpRequest:Connect(jump))

-- Q logo: drag to move, tap to open the menu
local logo = box("TextButton", gui, "Q", UDim2.new(0, 70, 0.4, 0), 40, 40)
logo.TextColor3, logo.TextSize = Color3.fromRGB(90, 220, 255), 20
logo:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
drag(logo, logo, function() Window:Toggle() end)
Window:Toggle(false)
-- hide the library's own button so Q is the only opener
local lib = root:FindFirstChild("ScriptNowUI") or game:GetService("CoreGui"):FindFirstChild("ScriptNowUI")
for _, b in lib and lib:GetChildren() or {} do
	if b:IsA("TextButton") then
		b.Visible = false
		b:GetPropertyChangedSignal("Visible"):Connect(function() b.Visible = false end)
	end
end
