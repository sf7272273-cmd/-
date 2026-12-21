local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

---------------------------------------------------------------- الإعدادات
local SETTINGS = {
	Enabled = true,
	TeammatesOnly = false,
	ShowNames = true,
	ShowHealth = true,
	ShowTracers = true,
	SmartThreat = true,
	MaxDistance = 300,

	TeamColor = Color3.fromRGB(0, 255, 120),
	EnemyColor = Color3.fromRGB(255, 60, 60),
	LowThreatColor = Color3.fromRGB(255, 220, 60),
	TopThreatColor = Color3.fromRGB(255, 120, 0),

	MenuKey = Enum.KeyCode.K,
}

---------------------------------------------------------------- القائمة
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ESPMenu"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = localPlayer:WaitForChild("PlayerGui")

local tracerLayer = Instance.new("Folder")
tracerLayer.Name = "Tracers"
tracerLayer.Parent = screenGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 320)
frame.Position = UDim2.new(0, 20, 0.5, -160)
frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundTransparency = 1
title.Text = "ESP Pro  (K للإخفاء)"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = frame

local rows = 0
local function nextY()
	rows += 1
	return 38 + (rows - 1) * 38
end

local function makeToggle(labelText, key)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -20, 0, 32)
	btn.Position = UDim2.new(0, 10, 0, nextY())
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 14
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local function refresh()
		local on = SETTINGS[key]
		btn.Text = labelText .. ": " .. (on and "تشغيل" or "إيقاف")
		btn.BackgroundColor3 = on and Color3.fromRGB(40, 140, 80) or Color3.fromRGB(150, 50, 50)
	end
	btn.MouseButton1Click:Connect(function()
		SETTINGS[key] = not SETTINGS[key]
		refresh()
	end)
	refresh()
end

makeToggle("ESP", "Enabled")
makeToggle("الفريق فقط", "TeammatesOnly")
makeToggle("الأسماء", "ShowNames")
makeToggle("الصحة", "ShowHealth")
makeToggle("الخطوط", "ShowTracers")
makeToggle("التهديد الذكي", "SmartThreat")

-- صف المسافة: - و +
do
	local y = nextY()
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -90, 0, 32)
	label.Position = UDim2.new(0, 10, 0, y)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local function refresh()
		label.Text = "المسافة: " .. SETTINGS.MaxDistance
	end
	local function stepBtn(text, xOffset, delta)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(32, 32)
		b.Position = UDim2.new(1, xOffset, 0, y)
		b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		b.BorderSizePixel = 0
		b.Text = text
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 18
		b.Parent = frame
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		b.MouseButton1Click:Connect(function()
			SETTINGS.MaxDistance = math.clamp(SETTINGS.MaxDistance + delta, 50, 1000)
			refresh()
		end)
	end
	stepBtn("-", -78, -50)
	stepBtn("+", -42, 50)
	refresh()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == SETTINGS.MenuKey then
		frame.Visible = not frame.Visible
	end
end)

---------------------------------------------------------------- ESP
local tracked = {}

local function isTeammate(player)
	return player.Team ~= nil and player.Team == localPlayer.Team
end

local function cleanup(player)
	local d = tracked[player]
	if d then
		d.highlight:Destroy()
		d.gui:Destroy()
		d.tracer:Destroy()
		tracked[player] = nil
	end
end

local function build(player, character)
	cleanup(player)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	local hum = character:WaitForChild("Humanoid", 5)
	if not root or not hum then return end

	local highlight = Instance.new("Highlight")
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = character
	highlight.Parent = character

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 46)
	gui.StudsOffset = Vector3.new(0, 3.6, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = root
	gui.Parent = character

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0, 24)
	name.BackgroundTransparency = 1
	name.TextScaled = true
	name.Font = Enum.Font.GothamBold
	name.TextStrokeTransparency = 0
	name.Parent = gui

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.8, 0, 0, 6)
	barBg.Position = UDim2.new(0.1, 0, 0, 30)
	barBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	barBg.BorderSizePixel = 0
	barBg.Parent = gui

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg

	local tracer = Instance.new("Frame")
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.BorderSizePixel = 0
	tracer.Visible = false
	tracer.Parent = tracerLayer

	tracked[player] = {
		highlight = highlight, gui = gui, name = name, barBg = barBg,
		barFill = barFill, tracer = tracer, root = root, hum = hum,
	}
end

local function onPlayer(player)
	if player == localPlayer then return end
	if player.Character then task.spawn(build, player, player.Character) end
	player.CharacterAdded:Connect(function(char) build(player, char) end)
end

for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(cleanup)

local function hideAll(d)
	d.highlight.Enabled = false
	d.gui.Enabled = false
	d.tracer.Visible = false
end

-- درجة التهديد: القرب 50% + الصحة المنخفضة 30% + إذا يشوفني 20%
local function threatScore(d, dist)
	local near = 1 - math.clamp(dist / SETTINGS.MaxDistance, 0, 1)
	local lowHp = 1 - math.clamp(d.hum.Health / math.max(d.hum.MaxHealth, 1), 0, 1)
	local toMe = (camera.CFrame.Position - d.root.Position).Unit
	local facing = math.max(d.root.CFrame.LookVector:Dot(toMe), 0)
	return near * 0.5 + lowHp * 0.3 + facing * 0.2
end

RunService.RenderStepped:Connect(function()
	local cameraPos = camera.CFrame.Position
	local viewport = camera.ViewportSize
	local scores, topPlayer, topScore = {}, nil, -1

	-- الدورة الأولى: حساب الدرجات وإيجاد أخطر واحد
	for player, d in pairs(tracked) do
		if d.root.Parent and d.hum.Health > 0 then
			local dist = (cameraPos - d.root.Position).Magnitude
			if SETTINGS.SmartThreat and not isTeammate(player) and dist <= SETTINGS.MaxDistance then
				local s = threatScore(d, dist)
				scores[player] = s
				if s > topScore then
					topScore, topPlayer = s, player
				end
			end
		end
	end

	-- الدورة الثانية: الرسم
	for player, d in pairs(tracked) do
		if not (d.root.Parent and d.hum.Health > 0) then
			hideAll(d)
			continue
		end

		local dist = (cameraPos - d.root.Position).Magnitude
		local team = isTeammate(player)
		local visible = SETTINGS.Enabled
			and dist <= SETTINGS.MaxDistance
			and (not SETTINGS.TeammatesOnly or team)

		if not visible then
			hideAll(d)
			continue
		end

		-- اللون
		local color
		local isTop = (player == topPlayer)
		if team then
			color = SETTINGS.TeamColor
		elseif SETTINGS.SmartThreat and scores[player] then
			color = SETTINGS.LowThreatColor:Lerp(SETTINGS.EnemyColor, math.clamp(scores[player] * 1.4, 0, 1))
			if isTop then color = SETTINGS.TopThreatColor end
		else
			color = SETTINGS.EnemyColor
		end

		d.highlight.Enabled = true
		d.highlight.FillColor = color
		d.highlight.OutlineColor = color
		d.highlight.FillTransparency = isTop and (0.45 + 0.25 * math.sin(os.clock() * 7)) or 0.7

		-- الاسم + الصحة
		d.gui.Enabled = SETTINGS.ShowNames or SETTINGS.ShowHealth
		d.name.Visible = SETTINGS.ShowNames
		d.name.TextColor3 = color
		d.name.Text = string.format("%s%s [%dm]", isTop and "⚠ " or "", player.DisplayName, dist)

		d.barBg.Visible = SETTINGS.ShowHealth
		local pct = math.clamp(d.hum.Health / math.max(d.hum.MaxHealth, 1), 0, 1)
		d.barFill.Size = UDim2.fromScale(pct, 1)
		d.barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 255, 90), pct)

		-- الخط من أسفل الشاشة للاعب
		local v, onScreen = camera:WorldToViewportPoint(d.root.Position)
		if SETTINGS.ShowTracers and onScreen then
			local from = Vector2.new(viewport.X / 2, viewport.Y)
			local to = Vector2.new(v.X, v.Y)
			local delta = to - from
			local mid = from + delta / 2
			d.tracer.Visible = true
			d.tracer.BackgroundColor3 = color
			d.tracer.Size = UDim2.fromOffset(delta.Magnitude, isTop and 3 or 1.5)
			d.tracer.Position = UDim2.fromOffset(mid.X, mid.Y)
			d.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		else
			d.tracer.Visible = false
		end
	end
end)