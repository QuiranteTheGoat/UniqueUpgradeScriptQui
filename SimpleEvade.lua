--// Simple Evade  |  by Quirante
local env = (getgenv and getgenv()) or _G
if env.QuiEvadeStop then pcall(env.QuiEvadeStop) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local function tryRequire(...)
	local node = RS
	for _, n in ipairs({ ... }) do node = node and node:FindFirstChild(n) end
	if not node then return nil end
	local ok, mod = pcall(require, node)
	return ok and mod or nil
end
local CS = tryRequire("Services", "Asset", "CharacterService")
local Shops = tryRequire("Client", "Services", "UserData", "Shops")
local Registry = tryRequire("Items", "Registry")
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local running, conns = true, {}
local stopAt = env.SNStop
local S = { tg = false, tgMult = 2, jumpMult = 2, carry = false, heal = false, farm = false, cola = false, colaEvery = 8, tp = true }
local status, busy, skip = "Idle", false, {}

local function connect(signal, fn) conns[#conns + 1] = signal:Connect(fn) end
local function ctrl()
	if not CS then return nil end
	local ok, c = pcall(CS.GetLocalCharacter, CS)
	return ok and c or nil
end
local function char()
	local folder = workspace:FindFirstChild("Players")
	return LP.Character or (folder and folder:FindFirstChild(LP.Name))
end
local function rootOf(m) return m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function humOf(m) return m and m:FindFirstChildOfClass("Humanoid") end
local function myRoot() return rootOf(char()) end
local function alive()
	local h = humOf(char())
	return h ~= nil and h.Health > 0 and myRoot() ~= nil
end
local function regGet(model, key)
	if not (CS and model) then return nil end
	local ok, v = pcall(function()
		local c = CS:GetCharacterFromTag(model:GetAttribute("Tag"))
		return c and c.DataRegistry:Get(key)
	end)
	if ok then return v end
	return nil
end
local function truthy(v) return v ~= nil and v ~= false and v ~= 0 end
local function isDowned(m)
	local h = humOf(m)
	if not h or h.Health > 0 then return false end
	local state = regGet(m, "State")
	return state == nil or state == "Downed" or state == "Frozen"
end
local function isCarried(m) return truthy(regGet(m, "Carried")) end
local function myCarry()
	local v = regGet(char(), "Carrying")
	return truthy(v) and v or nil
end
local function teammates()
	local list, folder, me = {}, workspace:FindFirstChild("Players"), char()
	if not folder then return list end
	local team = me and me:GetAttribute("Team")
	for _, m in ipairs(folder:GetChildren()) do
		if m.Name ~= LP.Name and Players:FindFirstChild(m.Name) and (not team or m:GetAttribute("Team") == team) then
			list[#list + 1] = m
		end
	end
	return list
end
local function nearestDowned(range, filter)
	local r = myRoot()
	if not r then return nil end
	local best, bestD = nil, range
	for _, m in ipairs(teammates()) do
		local mr = rootOf(m)
		if mr and m:GetAttribute("Tag") and isDowned(m) and not isCarried(m) then
			local d = (mr.Position - r.Position).Magnitude
			if d < bestD and (not filter or filter(m, mr)) then best, bestD = m, d end
		end
	end
	return best
end
local function botDistance(pos)
	local best = math.huge
	local folder = workspace:FindFirstChild("Players")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local r = m:GetAttribute("Team") == "Nextbot" and rootOf(m)
		if r then best = math.min(best, (r.Position - pos).Magnitude) end
	end
	return best
end
local function teleport(pos)
	local r, h = myRoot(), humOf(char())
	if not r then return end
	if h and h.SeatPart then h.Sit = false task.wait() end
	r.CFrame = CFrame.new(pos) * r.CFrame.Rotation
	r.AssemblyLinearVelocity = Vector3.zero
end

-- remembered ground spots, used by Auto Farm to drop people away from Nextbots
local spots = {}
local function recordSpots()
	local models = teammates()
	models[#models + 1] = char()
	for _, m in ipairs(models) do
		local r, h = rootOf(m), humOf(m)
		if r and h and h.Health > 0 and not isCarried(m) and math.abs(r.AssemblyLinearVelocity.Y) < 1 and r.Position.Magnitude < 20000 then
			local p = r.Position
			spots[math.floor(p.X / 14) .. "," .. math.floor(p.Y / 14) .. "," .. math.floor(p.Z / 14)] = { pos = p, t = os.clock() }
		end
	end
end
local function solid(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char(), workspace:FindFirstChild("Players"), workspace:FindFirstChild("Effects"), workspace:FindFirstChild("Rigs") }
	local from, down = pos + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0)
	local first = workspace:Raycast(from, down, params)
	if not first or first.Material == Enum.Material.Water or first.Instance.Name:lower():find("water") then return false end
	params.RespectCanCollide = true
	return workspace:Raycast(from, down, params) ~= nil
end
local function safeSpot()
	local r = myRoot()
	if not r then return nil end
	local best, bestD = nil, -1
	for key, s in pairs(spots) do
		if os.clock() - s.t > 240 then
			spots[key] = nil
		else
			local d = botDistance(s.pos)
			if d == math.huge then d = (s.pos - r.Position).Magnitude end
			if d > bestD and solid(s.pos) then best, bestD = s.pos, d end
		end
	end
	return best
end

-- TG: speed, jump power, air jump, hold jump to fly
local controls
pcall(function() controls = require(LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)):GetControls() end)
local function flatMove()
	local ok, v = pcall(function() return controls:GetMoveVector() end)
	if not ok or not v then return Vector3.zero end
	local cf = workspace.CurrentCamera.CFrame
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
	if look.Magnitude < 0.01 then return Vector3.zero end
	local d = look.Unit * -v.Z + right.Unit * v.X
	return d.Magnitude > 1 and d.Unit or d
end
local function step(root, delta)
	if delta.Magnitude < 0.001 then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char(), workspace:FindFirstChild("Players"), workspace:FindFirstChild("Effects") }
	params.RespectCanCollide = true
	if workspace:Raycast(root.Position, delta.Unit * (delta.Magnitude + 1.8), params) then return end
	root.CFrame = root.CFrame + delta
end
local jumpPressedAt, wasHeld, heldSince = 0, false, nil
connect(UIS.JumpRequest, function() jumpPressedAt = os.clock() end)
local function jumpHeld()
	local c = ctrl()
	if c and c.Movement then return c.Movement.JumpHeldDown == true or UIS:IsKeyDown(Enum.KeyCode.Space) end
	return os.clock() - jumpPressedAt < 0.15 or UIS:IsKeyDown(Enum.KeyCode.Space)
end
local function applySpeed(value)
	local c = ctrl()
	if c and c.Movement and c.Movement.MoveStats then
		pcall(function() c.Movement.MoveStats:SpeedChange("QuiTG", value) end)
		return true
	end
	return false
end
local jumpStats, jumpBase
local function applyJump(mult)
	pcall(function()
		local stats = ctrl().Movement.MoveStats:GetMoveStats()
		if jumpStats ~= stats then jumpStats, jumpBase = stats, stats.JumpHeight end
		stats.JumpHeight = jumpBase * (mult or 1)
	end)
end
connect(RunService.Heartbeat, function(dt)
	local r = myRoot()
	if not r then return end
	local sp = applySpeed(S.tg and S.tgMult or nil)
	applyJump(S.tg and S.jumpMult or nil)
	if not (S.tg and alive()) then wasHeld, heldSince = false, nil return end
	if not sp then step(r, flatMove() * 18 * (S.tgMult - 1) * dt) end
	local held, c = jumpHeld(), ctrl()
	if held and not wasHeld then
		heldSince = os.clock()
		if not regGet(char(), "Grounded") and c and c.Movement then
			pcall(function() c.Movement:Jump(c.Movement.MoveStats:GetMoveStats(), true) end)
		end
	end
	wasHeld = held
	if held and heldSince and os.clock() - heldSince > 0.3 then
		local state = tostring(regGet(char(), "State"))
		if not (state:find("Wallrun") or state:find("Climb") or state:find("Slid")) then
			r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, 12 * S.tgMult, r.AssemblyLinearVelocity.Z)
			step(r, flatMove() * 12 * S.tgMult * dt)
		end
	end
end)

-- carry / heal / farm
local remotes = RS:FindFirstChild("Remotes")
local Interact = remotes and remotes:FindFirstChild("Character") and remotes.Character:FindFirstChild("Interact")
local function interact(...) if Interact then Interact:FireServer(...) end end
local function reviveLength() return tonumber(regGet(char(), "ReviveLength")) or 3 end
local function notify(text) SN:Notify({ Title = "Simple Evade", Content = text, Duration = 3 }) end
local function waitFor(seconds, fn)
	local t = os.clock()
	while os.clock() - t < seconds do
		if fn() then return true end
		task.wait(0.05)
	end
	return fn()
end
local function guarded(fn)
	if busy then return end
	busy = true
	local ok, err = pcall(fn)
	busy = false
	if not ok then warn("[Simple Evade] " .. tostring(err)) end
end

-- holds the revive for the game's own revive time
local function revive(m, keepGoing)
	local tag = m:GetAttribute("Tag")
	local function valid()
		local mr, r = rootOf(m), myRoot()
		return running and keepGoing() and mr and r and alive() and isDowned(m) and not isCarried(m) and (mr.Position - r.Position).Magnitude < 7
	end
	if not valid() then return end
	status = "Healing " .. m.Name
	interact("Revive", tag, true)
	local t0, len = os.clock(), reviveLength()
	while valid() and os.clock() - t0 < len + 0.15 do task.wait(0.1) end
	interact("Revive", tag)
	waitFor(0.6, function() return not isDowned(m) end)
	status = "Idle"
end

local function pickUp(m)
	local tag = m:GetAttribute("Tag")
	for _ = 1, 2 do
		local mr = rootOf(m)
		if not (mr and alive() and isDowned(m)) then return false end
		teleport(mr.Position + Vector3.new(0, 2, 0))
		task.wait(0.35)
		interact("Carry", tag)
		if waitFor(1.2, function() return myCarry() == tag end) then return true end
	end
	return false
end

local function farmRescue(m)
	status = "Rescuing " .. m.Name
	if pickUp(m) then
		local spot = safeSpot()
		if spot and botDistance(myRoot().Position) < 90 then teleport(spot) end
		task.wait(0.7)
		interact("Carry")
		waitFor(1.2, function() return myCarry() == nil end)
		task.wait(0.3)
	end
	local started = os.clock()
	while S.farm and running and alive() and isDowned(m) and os.clock() - started < 12 do
		local mr = rootOf(m)
		if not mr or botDistance(mr.Position) < 20 then break end
		if (myRoot().Position - mr.Position).Magnitude > 6 then
			teleport(mr.Position + Vector3.new(0, 2, 0))
			task.wait(0.2)
		end
		revive(m, function() return S.farm end)
	end
	if isDowned(m) then skip[m] = os.clock() + 4 end
	status = "Idle"
end

-- cola: records the game's own drink call once, then repeats it
local colaCalls, recordUntil, lastCola = {}, 0, 0
env.QuiColaRecord = function(remote, args)
	if not running or os.clock() > recordUntil or #colaCalls >= 6 then return end
	local p = remote.Parent
	if p and remote.Name ~= "Interact" and (p.Name == "Character" or p.Name == "Items") then
		colaCalls[#colaCalls + 1] = { remote, args }
	end
end
if not env.QuiColaHook and hookmetamethod then
	env.QuiColaHook = true
	local old
	old = hookmetamethod(game, "__namecall", function(self, ...)
		local f = env.QuiColaRecord
		if f and not checkcaller() and getnamecallmethod() == "FireServer" then
			f(self, table.pack(...))
			setnamecallmethod("FireServer")
		end
		return old(self, ...)
	end)
end
local function colaStep()
	if #colaCalls == 0 or os.clock() < recordUntil or os.clock() - lastCola < S.colaEvery then return end
	lastCola = os.clock()
	for _, c in ipairs(colaCalls) do
		c[1]:FireServer(table.unpack(c[2], 1, c[2].n))
		task.wait(0.4)
	end
end

-- GUI: logo + SET / TP / TLP panel
local parent = gethui and gethui() or LP:WaitForChild("PlayerGui")
local hud = Instance.new("ScreenGui")
hud.Name, hud.ResetOnSpawn, hud.IgnoreGuiInset, hud.DisplayOrder = "QuiEvadeHud", false, true, 999
hud.Parent = parent
local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function draggable(handle, frame, onTap)
	local input0, start, origin, moved
	connect(handle.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			input0, start, origin, moved = i, i.Position, frame.Position, false
		end
	end)
	connect(UIS.InputChanged, function(i)
		if not input0 then return end
		if i == input0 or (input0.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			if d.Magnitude > 8 then moved = true end
			if moved then frame.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y) end
		end
	end)
	connect(UIS.InputEnded, function(i)
		if input0 and (i == input0 or i.UserInputType == input0.UserInputType and i.UserInputType == Enum.UserInputType.MouseButton1) then
			input0 = nil
			if not moved then onTap() end
		end
	end)
end
local function button(parentGui, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Text, b.Size, b.Position = text, size, pos
	b.BackgroundColor3 = color or Color3.fromRGB(30, 32, 40)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font, b.TextSize = Enum.Font.GothamBold, 13
	b.Parent = parentGui
	corner(b, 8)
	return b
end
local logo = button(hud, "Q", UDim2.fromOffset(40, 40), UDim2.new(0, 12, 0.35, 0), Color3.fromRGB(79, 140, 255))
logo.TextSize = 22
corner(logo, 20)
local tpFrame = Instance.new("Frame")
tpFrame.Size, tpFrame.Position = UDim2.fromOffset(240, 40), UDim2.new(1, -254, 0.52, 0)
tpFrame.BackgroundColor3, tpFrame.Parent = Color3.fromRGB(18, 20, 26), hud
corner(tpFrame, 10)
local function tpButton(i, text) return button(tpFrame, text, UDim2.fromOffset(72, 32), UDim2.fromOffset((i - 1) * 78 + 6, 4)) end
local setB, tpB, tlpB = tpButton(1, "SET"), tpButton(2, "TP"), tpButton(3, "TLP")
local function flash(b, text, back)
	b.Text = text
	task.delay(0.8, function() b.Text = back end)
end
local savedCF
draggable(setB, tpFrame, function()
	local r = myRoot()
	if r then savedCF = r.CFrame flash(setB, "SAVED", "SET") end
end)
draggable(tpB, tpFrame, function()
	if savedCF and alive() then teleport(savedCF.Position) else flash(tpB, savedCF and "DOWN" or "SET 1ST", "TP") end
end)
local function tlp()
	if not savedCF then return flash(tlpB, "SET 1ST", "TLP") end
	if not alive() then return flash(tlpB, "DOWN", "TLP") end
	if busy then return flash(tlpB, "BUSY", "TLP") end
	guarded(function()
		if not myCarry() then
			local m = nearestDowned(math.huge)
			if not m then return notify("No downed player") end
			if not pickUp(m) then return notify("Could not carry " .. m.Name) end
			task.wait(0.4)
		end
		teleport(savedCF.Position)
	end)
end
draggable(tlpB, tpFrame, function() task.spawn(tlp) end)

-- loops
local blocked, holding, lastTry = {}, nil, 0
task.spawn(function()
	local lastSpot = 0
	while running do
		if env.SNStop ~= stopAt then env.QuiEvadeStop() break end
		local ok, err = pcall(function()
			if os.clock() - lastSpot > 1 then lastSpot = os.clock() recordSpots() end
			-- 5 second block starts when you put someone down
			local now = myCarry()
			if holding and holding ~= now then blocked[holding] = os.clock() + 5 end
			holding = now
			if S.carry and not S.heal and not busy and alive() and not now and os.clock() - lastTry > 1 then
				local m = nearestDowned(5, function(x) return (blocked[x:GetAttribute("Tag")] or 0) < os.clock() end)
				if m then lastTry = os.clock() interact("Carry", m:GetAttribute("Tag")) end
			end
		end)
		if not ok then warn("[Simple Evade] " .. tostring(err)) end
		task.wait(0.1)
	end
end)
task.spawn(function()
	while running do
		if S.cola and alive() then pcall(colaStep) end
		task.wait(0.5)
	end
end)
task.spawn(function()
	while running do
		if alive() then
			local near = S.heal and not myCarry() and nearestDowned(6)
			if near then
				guarded(function() revive(near, function() return S.heal end) end)
			elseif S.farm then
				guarded(function()
					local m = nearestDowned(math.huge, function(x, xr) return (skip[x] or 0) < os.clock() and solid(xr.Position) end)
					if m then farmRescue(m) else status = "Waiting for a downed player" end
				end)
			end
		end
		task.wait(0.3)
	end
end)

-- menu
local function shopGroups()
	local groups, cola = {}, nil
	if not Shops then return groups, cola end
	local function add(group, id, e)
		if not e or e.Currency == "Robux" or not e.Price or not e.ItemId then return end
		local ok, cfg = pcall(function() return Registry.GetConfig(e.ItemId) end)
		local name = ok and cfg and cfg.AppearanceInfo and cfg.AppearanceInfo.Name or ("Item " .. tostring(id))
		local item = { id = id, name = name, price = e.Price, currency = e.Currency, qty = (e.Increment or 1) * (e.MinAmount or 1) }
		if name == "Cola" and e.AppearsIn == "Shop" then cola = item end
		groups[group] = groups[group] or {}
		table.insert(groups[group], item)
	end
	pcall(function()
		for id, e in pairs(Shops.Stock.All()) do
			if e.AppearsIn == "Shop" then
				local cats = e.Categories or {}
				add(cats[2] == "Loadout" and ("Tools - " .. tostring(cats[3])) or ("Items - " .. tostring(cats[2] or "Other")), id, e)
			end
		end
	end)
	for title, key in pairs({ ["Daily Shop (today)"] = "Daily", ["Event Shop"] = "Event" }) do
		pcall(function()
			for _, id in ipairs(Shops.Stock.Lineup(Shops[key].Slots())) do add(title, id, Shops.Stock.Get(id)) end
		end)
	end
	return groups, cola
end

local Window
local function buildMenu()
	Window = SN:CreateWindow({ Title = "Simple Evade", Subtitle = "by Quirante", Size = UDim2.fromOffset(430, 300), OnClose = function() Window = nil end })
	local main = Window:CreateTab({ Name = "Main", Icon = "home" })
	local shop = Window:CreateTab({ Name = "Shop", Icon = "coins" })
	local function toggle(name, key, desc, after)
		main:CreateToggle({ Name = name, Default = S[key], Description = desc, Callback = function(on)
			S[key] = on
			if after then after(on) end
		end })
	end
	local function slider(name, key, min, max, stepSize, suffix)
		main:CreateSlider({ Name = name, Min = min, Max = max, Step = stepSize, Default = S[key], Suffix = suffix, Callback = function(n) S[key] = n end })
	end
	toggle("Auto Carry", "carry", "Run into a downed player; 5s block after you put them down")
	toggle("Heal", "heal", "Auto revive nearby players at normal game speed")
	toggle("Auto Farm", "farm", "TP to downed players, carry to safety, revive")
	toggle("TG", "tg", "Speed, jump power, air jump, hold jump to fly")
	slider("TG speed", "tgMult", 1, 5, 0.25, "x")
	slider("TG jump power", "jumpMult", 1, 5, 0.25, "x")
	toggle("SET / TP / TLP buttons", "tp", nil, function(on) tpFrame.Visible = on end)
	toggle("Auto Drink Cola", "cola", "Record one drink first")
	slider("Drink every", "colaEvery", 4, 30, 1, "s")
	main:CreateButton({ Name = "Record cola drink (10s)", Callback = function()
		table.clear(colaCalls)
		recordUntil = os.clock() + 10
		notify("Drink one cola now")
	end })
	local statusLabel = main:CreateLabel("Status: " .. status)
	main:CreateButton({ Name = "Unload script", Callback = function() env.QuiEvadeStop() end })

	local groups, cola = shopGroups()
	local function buy(item)
		if not item then return notify("Pick an item first") end
		local ok, result = pcall(Shops.Buy, item.id, item.qty, false)
		notify((ok and result) and ("Bought " .. item.name) or (item.name .. " not bought (owned, level or balance)"))
	end
	if not Shops then shop:CreateLabel("Shop is not supported on this executor") end
	if cola then shop:CreateButton({ Name = "★ Buy Cola - " .. cola.price .. " " .. cola.currency, Callback = function() buy(cola) end }) end
	local names = {}
	for g in pairs(groups) do names[#names + 1] = g end
	table.sort(names)
	for _, g in ipairs(names) do
		local options, byText, selected = {}, {}, nil
		table.sort(groups[g], function(a, b) return a.name < b.name end)
		for _, it in ipairs(groups[g]) do
			local text = it.name .. "  -  " .. it.price .. " " .. it.currency
			if byText[text] then text = text .. " #" .. tostring(it.id) end
			options[#options + 1] = text
			byText[text] = it
		end
		shop:CreateDropdown({ Name = g, Options = options, Callback = function(v) selected = byText[v] end })
		shop:CreateButton({ Name = "Buy (" .. g .. ")", Callback = function() buy(selected) end })
	end

	local win = Window
	task.spawn(function()
		while running and Window == win do
			statusLabel:SetText("Status: " .. status)
			task.wait(0.5)
		end
	end)
end
draggable(logo, logo, function()
	if Window then Window:Toggle() else buildMenu() end
end)

env.QuiEvadeStop = function()
	if not running then return end
	running = false
	S.tg, S.carry, S.heal, S.farm, S.cola = false, false, false, false, false
	applySpeed(nil)
	applyJump(nil)
	for _, c in ipairs(conns) do c:Disconnect() end
	if Window then pcall(function() Window:Destroy() end) end
	hud:Destroy()
	env.QuiEvadeStop = nil
end

buildMenu()
print("[SN] Simple Evade loaded")
