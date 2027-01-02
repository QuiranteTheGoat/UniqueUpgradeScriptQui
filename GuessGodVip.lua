-- GuessGodVip.lua | made by Quirante
local Players, CS, UIS = game:GetService("Players"), game:GetService("CollectionService"), game:GetService("UserInputService")
local lp = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if env.GVClean then pcall(env.GVClean) end
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()

local ok, root = pcall(function() return gethui() end)
if not ok or not root then root = lp:WaitForChild("PlayerGui") end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "GuessingVip", false
if not pcall(function() gui.Parent = root end) then root = lp:WaitForChild("PlayerGui") gui.Parent = root end

local alive, esp, hide, wasHidden, murderer = true, false, false, false, nil
local suspect, lastPos = nil, {}
local marks, conns = {}, {}
local function unmark(c)
	marks[c][1]:Destroy() marks[c][2]:Destroy()
	marks[c] = nil
end
local function showOthers(value)
	for _, p in Players:GetPlayers() do
		if p ~= lp and p.Character then
			for _, x in p.Character:GetDescendants() do
				if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = value end
			end
		end
	end
end
local function clean()
	if not alive then return end
	alive = false
	for _, c in conns do c:Disconnect() end
	if wasHidden then showOthers(0) end
	gui:Destroy()
end
env.GVClean = clean

local Window = SN:CreateWindow({ Title = "GuessingVip", Subtitle = "made by Quirante", Size = UDim2.fromOffset(320, 300), OnClose = clean })
local Main, Settings = Window:CreateTab("Main"), Window:CreateTab("Settings")
Main:CreateToggle({ Name = "ESP + murderer name", Callback = function(v) esp = v end }):Set(true)
local count = Settings:CreateLabel("Players: -")
local who = Settings:CreateLabel("Murderer: not found yet")
Settings:CreateLabel("Game ID: " .. game.PlaceId)
Settings:CreateLabel("Script user: @" .. lp.Name)
Settings:CreateToggle({ Name = "Hide players", Callback = function(v) hide = v end })
Settings:CreateParagraph({ Title = "Credits", Content = "made by Quirante" })

-- Q logo: drag to move, tap to open
local logo = Instance.new("TextButton")
logo.Size, logo.Position, logo.Text, logo.Parent = UDim2.fromOffset(40, 40), UDim2.fromOffset(70, 200), "Q", gui
logo.BackgroundColor3, logo.TextColor3 = Color3.fromRGB(28, 30, 42), Color3.fromRGB(90, 220, 255)
logo.Font, logo.TextSize = Enum.Font.GothamBold, 20
Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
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
Window:Toggle(false)
local lib = root:FindFirstChild("ScriptNowUI") or game:GetService("CoreGui"):FindFirstChild("ScriptNowUI")
for _, b in lib and lib:GetChildren() or {} do
	if b:IsA("TextButton") then
		b.Visible = false
		b:GetPropertyChangedSignal("Visible"):Connect(function() b.Visible = false end)
	end
end

task.spawn(function()
	while alive do
		-- only players who are in the round
		local live = CS:GetTagged("LivingParticipant")
		if #live == 0 then murderer, suspect = nil, nil end
		local now = {}
		for _, c in live do now[c.Name] = c:GetPivot().Position end
		-- someone just left the round: guess the closest player who isn't the sheriff
		for name, pos in lastPos do
			if not now[name] and #live > 1 then
				local best, dist = nil, 20
				for _, c in live do
					local d = (c:GetPivot().Position - pos).Magnitude
					if d < dist and c.Name ~= lp.Name and not CS:HasTag(c, "Sheriff") then best, dist = c.Name, d end
				end
				suspect = best or suspect
			end
		end
		lastPos = now
		for _, c in live do
			-- the drawn knife is "KnifeAccessory"; everyone's holstered one has another name
			local knife = c:FindFirstChild("KnifeAccessory", true)
			local handle = knife and knife:FindFirstChild("Handle")
			if handle and handle.Transparency < 1 then murderer = c.Name end
		end
		local seen = {}
		if esp then
			for _, c in live do
				if c ~= lp.Character then
					seen[c] = true
					local m = marks[c]
					if not m then
						local h = Instance.new("Highlight")
						h.Adornee, h.FillTransparency, h.Parent = c, 0.6, gui
						local b = Instance.new("BillboardGui")
						b.Adornee, b.AlwaysOnTop, b.Parent = c:FindFirstChild("Head") or c, true, gui
						b.Size, b.StudsOffset = UDim2.fromOffset(220, 24), Vector3.new(0, 2.5, 0)
						local l = Instance.new("TextLabel", b)
						l.BackgroundTransparency, l.Size, l.Font, l.TextSize = 1, UDim2.fromScale(1, 1), Enum.Font.GothamBold, 14
						l.TextColor3, l.TextStrokeTransparency = Color3.fromRGB(255, 70, 70), 0
						m = { h, b, l }
						marks[c] = m
					end
					local bad = c.Name == murderer
					local guess = not murderer and c.Name == suspect
					local color = bad and Color3.fromRGB(255, 50, 50)
						or guess and Color3.fromRGB(255, 160, 40)
						or CS:HasTag(c, "Sheriff") and Color3.fromRGB(70, 150, 255)
						or Color3.fromRGB(80, 255, 120)
					m[1].FillColor, m[1].OutlineColor = color, color
					local p = Players:FindFirstChild(c.Name)
					m[2].Enabled = bad or guess
					m[3].Text = (bad and "MURDERER: " or "SUSPECT: ") .. (p and p.Name or c.Name)
				end
			end
		end
		for c in marks do
			if not seen[c] then unmark(c) end
		end
		if hide then
			showOthers(1)
		elseif wasHidden then
			showOthers(0)
		end
		wasHidden = hide
		local p = murderer and Players:FindFirstChild(murderer)
		count:SetText("Players: " .. #Players:GetPlayers() .. " (" .. #live .. " in round)")
		local g = not p and suspect and Players:FindFirstChild(suspect)
		who:SetText(p and ("Murderer: " .. (p == lp and "you" or p.Name))
			or g and ("Suspect (guess): " .. g.Name) or "Murderer: not found yet")
		task.wait(0.1)
	end
end)
