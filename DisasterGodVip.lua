-- DisasterGodVip.lua | made by Quirante
local Players, RunService, UIS = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local lp = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if env.NDClean then pcall(env.NDClean) end
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local ok, root = pcall(function() return gethui() end)
if not ok or not root then ok, root = pcall(function() return game:GetService("CoreGui"):FindFirstChild("RobloxGui") and game:GetService("CoreGui") end) end
if not ok or not root then root = lp:WaitForChild("PlayerGui") end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "NDVip", false
if not pcall(function() gui.Parent = root end) then root = lp:WaitForChild("PlayerGui") gui.Parent = root end

local alive, on, conns, tools, toggles = true, {}, {}, {}, {}
local speed, power, flySpeed, orbitDist = 30, 70, 50, 18
local solid = {} -- parts that noclip switched off
local water = Instance.new("Part")
water.Anchored, water.Transparency, water.Size = true, 1, Vector3.new(6, 2, 6)

local function parts()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid"), c
end
local function tp(pos)
	local hrp = parts()
	if hrp then hrp.CFrame = CFrame.new(pos) hrp.AssemblyLinearVelocity = Vector3.zero end
end
local function tower()
	local f = workspace:FindFirstChild("Spawns")
	local s = f and f:FindFirstChildWhichIsA("SpawnLocation")
	return (s and s.Position or Vector3.new(-280, 177, 341)) + Vector3.new(0, 4, 0)
end
local function note(text) SN:Notify({ Title = "Disaster God VIP", Content = text, Duration = 4 }) end

-- Telekinesis
local MAX = 15
local held, grabbing, locked, mode, aim = {}, false, false, 1, nil
local MODES = { "Steady", "Orbit", "Spin" }
local function release()
	for _, h in held do
		for x, v in h[2] do
			if x.Parent then x.CanCollide = v end
		end
	end
	table.clear(held)
	aim = nil
end
local function isHeld(p)
	for _, h in held do if h[1] == p then return true end end
	return false
end
local claiming = false
local function claim(p, again) -- the game only lets you move blocks you've been close to
	if not isnetworkowner then return end
	while claiming do task.wait() end -- one block at a time
	local hrp = parts()
	if not hrp or not isHeld(p) or isnetworkowner(p) then return end
	claiming = true
	local home, start = hrp.CFrame, os.clock()
	while p.Parent and isHeld(p) and os.clock() - start < 2.5 and not isnetworkowner(p) do
		hrp.CFrame = CFrame.new(p.Position + Vector3.new(0, 10, 0))
		hrp.AssemblyLinearVelocity = Vector3.zero
		task.wait()
	end
	task.wait(0.3)
	if p.Parent and isnetworkowner(p) then -- bring it with you, or control can be lost when you leave
		p.CFrame, p.AssemblyLinearVelocity = home + Vector3.new(0, 12, 0), Vector3.zero
	end
	hrp.CFrame = home
	hrp.AssemblyLinearVelocity = Vector3.zero
	claiming = false
	if not again and p.Parent and isHeld(p) and not isnetworkowner(p) then claim(p, true) end -- one retry
end
local function grab(p)
	if not p or not p:IsA("BasePart") or p.Anchored or #held >= MAX then return end
	p = p.AssemblyRootPart
	if not p or p.Anchored or isHeld(p) then return end
	local m = p:FindFirstAncestorWhichIsA("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then return end
	local saved, list = {}, p:GetConnectedParts(true)
	table.insert(list, p)
	for _, x in list do if x:IsA("Seat") or x:IsA("VehicleSeat") then return end end -- grabbing a seat can fling you
	for _, x in list do
		if saved[x] == nil then saved[x] = x.CanCollide end
		x.CanCollide = false
	end
	table.insert(held, { p, saved })
	note("Grabbed " .. #held .. "/" .. MAX)
	task.spawn(claim, p)
end
local function moveHeld(hrp, char, dt)
	if locked then
		local cf = workspace.CurrentCamera.CFrame
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local ignore = { char }
		for _, h in held do table.insert(ignore, h[1]) end
		rp.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(cf.Position, cf.LookVector * 200, rp)
		aim = hit and hit.Position or cf.Position + cf.LookVector * 60
	end
	local base = aim or hrp.Position + Vector3.new(0, 10, 0)
	for i = #held, 1, -1 do
		local p = held[i][1]
		if not p.Parent or p.Anchored then
			table.remove(held, i)
		else
			local target, push, cap = nil, Vector3.zero, 60
			if mode == 2 then -- tornado around you: higher blocks circle wider
				local r = orbitDist + i * 0.5
				local w = math.min(3, 60 / r) -- wider circles turn slower so blocks keep up
				local a = os.clock() * w + i * 2.4
				target = hrp.Position + Vector3.new(math.cos(a) * r, i - 2, math.sin(a) * r)
				push, cap = Vector3.new(-math.sin(a), 0, math.cos(a)) * r * w + hrp.AssemblyLinearVelocity, 120
			else
				local a, r = i / #held * math.pi * 2, #held > 1 and 5 or 0
				target = base + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			end
			local v = (target - p.Position) * 8 + push
			if v.Magnitude > cap then v = v.Unit * cap end
			p.AssemblyLinearVelocity = v + Vector3.new(0, workspace.Gravity * dt, 0)
			p.AssemblyAngularVelocity = mode == 3 and Vector3.new(0, 4, 0) or Vector3.zero
		end
	end
end

-- GUI helpers
local function button(parent, text, x, y, w, h)
	local b = Instance.new("TextButton")
	b.Position, b.Size, b.Text, b.Parent = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), text, parent
	b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(28, 30, 42), Color3.new(1, 1, 1)
	b.Font, b.TextSize = Enum.Font.GothamBold, 11
	Instance.new("UICorner").Parent = b
	return b
end

local mini = Instance.new("Frame")
mini.Position, mini.Size, mini.BackgroundTransparency = UDim2.new(0.5, -108, 1, -130), UDim2.fromOffset(216, 24), 1
mini.Visible, mini.Parent = false, gui
local bGrab, bLock = button(mini, "Grab", 0, 0, 40, 24), button(mini, "Lock", 44, 0, 40, 24)
local bFly, bMode = button(mini, "Fly", 88, 0, 36, 24), button(mini, "Steady", 128, 0, 46, 24)
local bDrop = button(mini, "Drop", 178, 0, 38, 24)
local stopFly = button(gui, "Stop Fly", 0, 0, 74, 32) -- always on screen while flying
stopFly.Position, stopFly.Visible = UDim2.new(1, -90, 0.4, 0), false
stopFly.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
local function paint(b, v) b.BackgroundColor3 = v and Color3.fromRGB(40, 150, 90) or Color3.fromRGB(28, 30, 42) end
bGrab.Activated:Connect(function() grabbing = not grabbing paint(bGrab, grabbing) end)
bLock.Activated:Connect(function() locked = not locked paint(bLock, locked) end)
bMode.Activated:Connect(function() mode = mode % 3 + 1 bMode.Text = MODES[mode] end)
bDrop.Activated:Connect(release)

-- Tracer: hold and drag, the grabbed blocks move with it
local tracer = button(gui, "Tracer", 0, 0, 64, 64)
local HOME = UDim2.new(0.78, 0, 0.55, 0)
tracer.AnchorPoint, tracer.Position, tracer.Visible = Vector2.new(0.5, 0.5), HOME, false
tracer:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local drag
local function tracerDown(pos, input)
	local hrp = parts()
	if not hrp or #held == 0 then note("Grab a block first") return end
	mode, locked, bMode.Text = 1, false, MODES[1]
	paint(bLock)
	drag = { input = input, start = pos, aim = aim or hrp.Position + Vector3.new(0, 10, 0) }
end
local function tracerMove(pos)
	if not drag then return end
	local d, cf = pos - drag.start, workspace.CurrentCamera.CFrame
	aim = drag.aim + (cf.RightVector * d.X - cf.UpVector * d.Y) * 0.15
	tracer.Position = HOME + UDim2.fromOffset(d.X, d.Y)
end
local function tracerUp()
	drag, tracer.Position = nil, HOME
end
tracer.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then tracerDown(i.Position, i) end
end)
table.insert(conns, UIS.InputChanged:Connect(function(i)
	if drag and (i == drag.input or i.UserInputType == Enum.UserInputType.MouseMovement) then tracerMove(i.Position) end
end))
table.insert(conns, UIS.InputEnded:Connect(function(i)
	if drag and (i == drag.input or i.UserInputType == Enum.UserInputType.MouseButton1) then tracerUp() end
end))

-- Block destroyer: one block per 3 seconds
local ready = 0
local function destroyBlock(p)
	if not p or not p:IsA("BasePart") or p:IsA("Terrain") or os.clock() < ready then return false end
	local m = p:FindFirstAncestorWhichIsA("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then return false end
	ready = os.clock() + 3
	if not p.Anchored and #p:GetJoints() == 0 and isnetworkowner and isnetworkowner(p) then -- loose and yours: into the void
		p.CFrame = CFrame.new(p.Position.X, workspace.FallenPartsDestroyHeight + 5, p.Position.Z)
		p.AssemblyLinearVelocity = Vector3.new(0, -100, 0)
	end
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	for _, x in p:GetChildren() do if x:IsA("Decal") then x.Transparency = 1 end end
	note("Block destroyed (3s cooldown)")
	return true
end

local function stopTele()
	mini.Visible, grabbing, locked = false, false, false
	paint(bGrab) paint(bLock)
	release()
end
local function giveTool(name)
	local bag = lp:FindFirstChildOfClass("Backpack")
	local old = tools[name]
	if not alive or not bag or (old and (old.Parent == bag or old.Parent == lp.Character)) then return end
	if old then old:Destroy() end -- left over from before a respawn
	local t = Instance.new("Tool")
	t.Name, t.RequiresHandle, t.CanBeDropped = name, false, false
	local mouse = lp:GetMouse()
	if name == "Click TP" then
		t.Activated:Connect(function() tp(mouse.Hit.Position + Vector3.new(0, 3, 0)) end)
	elseif name == "Destroyer" then
		t.Activated:Connect(function() destroyBlock(mouse.Target) end)
	else
		t.Equipped:Connect(function() mini.Visible = true end)
		t.Activated:Connect(function()
			if grabbing then
				local p = mouse.Target
				if p and p.Anchored then -- missed a small piece: take the closest loose one
					for _, x in workspace:GetPartBoundsInRadius(mouse.Hit.Position, 5) do
						if not x.Anchored and not x.Parent:FindFirstChildOfClass("Humanoid") then p = x break end
					end
				end
				grab(p)
			elseif not locked then
				aim = mouse.Hit.Position
			end
		end)
	end
	t.Parent, tools[name] = bag, t
end

-- Menu
local function clean()
	if not alive then return end
	alive = false
	for _, c in conns do c:Disconnect() end
	release()
	for x in solid do x.CanCollide = true end
	for _, t in tools do t:Destroy() end
	water:Destroy()
	gui:Destroy()
end
env.NDClean = clean
local Window = SN:CreateWindow({ Title = "Disaster God VIP", Subtitle = "made by Quirante", Size = UDim2.fromOffset(340, 320), OnClose = clean })
local Main, Tool, Settings = Window:CreateTab("Main"), Window:CreateTab("Tool"), Window:CreateTab("Settings")

local function toggle(name, key, off)
	toggles[key] = Main:CreateToggle({ Name = name, Callback = function(v)
		on[key] = v
		if not v and off then off(parts()) end
	end })
	return toggles[key]
end
local status = Main:CreateLabel("Disaster: waiting...")
toggle("Next disaster alert", "warn")
toggle("Auto farm win", "farm")
Main:CreateButton({ Name = "TP to tower", Callback = function() tp(tower()) end })
toggle("Noclip (walk through blocks)", "noclip", function()
	for x in solid do x.CanCollide = true end
	table.clear(solid)
end)
toggle("Anti fling", "anti")
toggle("Speed", "speed", function(_, hum) if hum then hum.WalkSpeed = 16 end end)
Main:CreateSlider({ Name = "Speed value", Min = 16, Max = 150, Default = speed, Callback = function(n) speed = n end })
toggle("Jump power", "jump", function(_, hum) if hum then hum.JumpPower = 50 end end)
Main:CreateSlider({ Name = "Jump value", Min = 50, Max = 200, Default = power, Callback = function(n) power = n end })
toggle("Infinite jump", "inf")
toggles.fly = Main:CreateToggle({ Name = "Fly", Callback = function(v)
	on.fly = v
	stopFly.Visible = v
	paint(bFly, v)
	if not v then
		local hrp, hum = parts()
		if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
		if hum then hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end
end })
Main:CreateSlider({ Name = "Fly speed", Min = 20, Max = 150, Default = flySpeed, Callback = function(n) flySpeed = n end })
toggle("No fall damage", "nofall", function(_, hum)
	if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, true) end
end)
toggle("Walk on water", "water", function() water.Parent = nil end)
bFly.Activated:Connect(function() toggles.fly:Set(not on.fly) end)
stopFly.Activated:Connect(function() toggles.fly:Set(false) end)

-- Tool toggles: while on, the tool is put back after every respawn
for _, d in { { "clicktp", "Click TP" }, { "tele", "Telekinesis" }, { "destroyer", "Destroyer" } } do
	local key, name = d[1], d[2]
	toggles[key] = Tool:CreateToggle({ Name = name .. " tool", Callback = function(v, active)
		while active() and alive do
			giveTool(name)
			task.wait(0.5)
		end
		if not v and tools[name] then tools[name]:Destroy() tools[name] = nil end
	end })
end

toggles.tracer = Tool:CreateToggle({ Name = "Tracer (hold and drag)", Callback = function(v)
	tracer.Visible = v
	if not v then tracerUp() end
end })
local orbit = Tool:CreateSlider({ Name = "Orbit distance", Min = 8, Max = 50, Default = orbitDist, Callback = function(n) orbitDist = n end })

Settings:CreateLabel("Game ID: " .. game.PlaceId)
local count = Settings:CreateLabel("Players: " .. #Players:GetPlayers())
Settings:CreateDropdown({ Name = "TP to player", Players = true, Callback = function(p)
	if p and p.Character then tp(p.Character:GetPivot().Position + Vector3.new(0, 3, 0)) end
end })

-- Q logo: drag to move, tap to open
local logo = button(gui, "Q", 70, 200, 40, 40)
logo.TextSize, logo.TextColor3 = 20, Color3.fromRGB(90, 220, 255)
logo:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local press, start, from, moved
table.insert(conns, logo.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		press, start, from, moved = i, i.Position, logo.Position, false
	end
end))
table.insert(conns, UIS.InputChanged:Connect(function(i)
	if press and (i == press or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position - start
		if d.Magnitude > 8 then moved = true end
		if moved then logo.Position = UDim2.fromOffset(from.X.Offset + d.X, from.Y.Offset + d.Y) end
	end
end))
table.insert(conns, UIS.InputEnded:Connect(function(i)
	if press and (i == press or i.UserInputType == Enum.UserInputType.MouseButton1) then
		press = nil
		if not moved then Window:Toggle() end
	end
end))
Settings:CreateColorPicker({ Name = "Menu color", Default = Color3.fromRGB(90, 220, 255), Callback = function(c)
	Window:SetAccent(c)
	logo.TextColor3 = c
end })
Settings:CreateParagraph({ Title = "Credits", Content = "made by Quirante" })
Window:Toggle(false)
local lib = root:FindFirstChild("ScriptNowUI")
for _, b in lib and lib:GetChildren() or {} do
	if b:IsA("TextButton") then
		b.Visible = false
		b:GetPropertyChangedSignal("Visible"):Connect(function() b.Visible = false end)
	end
end

table.insert(conns, UIS.JumpRequest:Connect(function()
	local _, hum = parts()
	if on.inf and hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end))
table.insert(conns, RunService.Stepped:Connect(function(_, dt)
	local hrp, hum, char = parts()
	local tele = tools.Telekinesis
	if mini.Visible and not (tele and tele.Parent == char) then stopTele() end -- unequipped, removed or died
	if not hrp or not hum then return end
	if on.noclip then
		for _, x in char:GetDescendants() do
			if x:IsA("BasePart") and x.CanCollide then solid[x], x.CanCollide = true, false end
		end
	end
	if #held > 0 then
		if sethiddenproperty then pcall(sethiddenproperty, lp, "SimulationRadius", 1000) end
		moveHeld(hrp, char, dt)
	end
	if on.speed then hum.WalkSpeed = speed end
	if on.jump then hum.UseJumpPower, hum.JumpPower = true, power end
	if on.nofall then -- the damage script is server-side: no freefall state, slow fall
		hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
		local v = hrp.AssemblyLinearVelocity
		if v.Y < -35 then hrp.AssemblyLinearVelocity = Vector3.new(v.X, -35, v.Z) end
	end
	if on.fly then
		local cf, md = workspace.CurrentCamera.CFrame, hum.MoveDirection
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local v = Vector3.zero
		if md.Magnitude > 0 and flat.Magnitude > 0 then
			v = cf.LookVector * md:Dot(flat.Unit) + cf.RightVector * md:Dot(cf.RightVector)
		end
		hrp.AssemblyLinearVelocity = v * flySpeed + Vector3.new(0, workspace.Gravity * dt, 0)
	end
	if on.anti then
		for _, p in Players:GetPlayers() do
			if p ~= lp and p.Character then
				for _, x in p.Character:GetDescendants() do
					if x:IsA("BasePart") then x.CanCollide = false end
				end
			end
		end
		if hrp.AssemblyAngularVelocity.Magnitude > 50 then hrp.AssemblyAngularVelocity = Vector3.zero end
		if not on.fly and hrp.AssemblyLinearVelocity.Magnitude > 350 then hrp.AssemblyLinearVelocity = Vector3.zero end
	end
	if on.water then
		local level = workspace:FindFirstChild("WaterLevel")
		local sea = false
		if level then
			local y, pos = level.Position.Y, hrp.Position
			local rp = RaycastParams.new()
			rp.FilterType, rp.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
			rp.FilterDescendantsInstances = { char, water, level }
			local from = Vector3.new(pos.X, math.max(pos.Y, y + 1), pos.Z)
			sea = not workspace:Raycast(from, Vector3.new(0, y - 0.5 - from.Y, 0), rp) -- no ground above the water
			if sea then
				if pos.Y < y + 3 then -- in the water: lift back on top
					hrp.CFrame = hrp.CFrame + Vector3.new(0, y + 4.5 - pos.Y, 0)
					local v = hrp.AssemblyLinearVelocity
					hrp.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
				end
				water.CFrame = CFrame.new(pos.X, y, pos.Z)
			end
		end
		water.Parent = sea and workspace or nil
	end
end))

-- Disaster watch + auto farm (the lobby tower is out of reach of the disasters)
task.spawn(function()
	local last
	while alive do
		local disaster
		for _, p in Players:GetPlayers() do
			local tag = p.Character and p.Character:FindFirstChild("SurvivalTag")
			if tag then disaster = tostring(tag.Value) break end
		end
		if disaster ~= last then
			last = disaster
			status:SetText("Disaster: " .. (disaster or "waiting..."))
			if disaster and on.warn then note("Next disaster: " .. disaster) end
		end
		local hrp = parts()
		if on.farm and disaster and hrp and (hrp.Position - tower()).Magnitude > 40 then tp(tower()) end
		count:SetText("Players: " .. #Players:GetPlayers())
		task.wait(0.3)
	end
end)
env.NDTest = { toggles = toggles, grab = grab, held = held, orbit = orbit, tracer = tracer, down = tracerDown, move = tracerMove, up = tracerUp, destroy = destroyBlock,
	mode = function(m) mode, bMode.Text = m, MODES[m] end }
