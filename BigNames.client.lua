﻿-- ESP + قائمة تحكم | LocalScript في StarterPlayerScripts
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- ===== الإعدادات =====
local Settings = {
	Enabled = false,
	ShowNames = true,
	ShowDistance = true,
	TeamOnly = true, -- يظهر زملاء الفريق فقط
	Color = Color3.fromRGB(0, 170, 255),
	ToggleKey = Enum.KeyCode.RightShift, -- زر إخفاء/إظهار القائمة
}

local espObjects = {} -- [Player] = {highlight, billboard, label, character}

-- ===== دوال ESP =====
local function clearEsp(target)
	local data = espObjects[target]
	if data then
		if data.highlight then data.highlight:Destroy() end
		if data.billboard then data.billboard:Destroy() end
		espObjects[target] = nil
	end
end

local function shouldShow(target)
	if not Settings.Enabled or target == player then return false end
	if Settings.TeamOnly then
		return player.Team ~= nil and target.Team == player.Team
	end
	return true
end

local function createEsp(target, character)
	local head = character:FindFirstChild("Head")
	if not head then return end

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Settings.Color
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.6
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = character
	highlight.Parent = character

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(200, 40)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = head
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Settings.Color
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = billboard

	espObjects[target] = {
		highlight = highlight, billboard = billboard,
		label = label, character = character,
	}
end

local function updateEsp()
	local myChar = player.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

	for _, target in ipairs(Players:GetPlayers()) do
		local character = target.Character
		if shouldShow(target) and character then
			local data = espObjects[target]
			if not data or data.character ~= character or not data.highlight.Parent then
				clearEsp(target)
				createEsp(target, character)
				data = espObjects[target]
			end
			if data then
				data.highlight.FillColor = Settings.Color
				data.label.TextColor3 = Settings.Color

				local text = Settings.ShowNames and target.DisplayName or ""
				local root = character:FindFirstChild("HumanoidRootPart")
				if Settings.ShowDistance and myRoot and root then
					local dist = math.floor((myRoot.Position - root.Position).Magnitude)
					text = text .. " [" .. dist .. "m]"
				end
				data.label.Text = text
				data.billboard.Enabled = text ~= ""
			end
		else
			clearEsp(target)
		end
	end
end

Players.PlayerRemoving:Connect(clearEsp)

-- ===== القائمة =====
local gui = Instance.new("ScreenGui")
gui.Name = "ESPMenu"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 260)
frame.Position = UDim2.fromOffset(30, 150)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.Active = true
frame.Draggable = true -- تقدر تسحب القائمة
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundTransparency = 1
title.Text = "ESP Menu"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = frame

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -20, 1, -46)
list.Position = UDim2.fromOffset(10, 40)
list.BackgroundTransparency = 1
list.Parent = frame
local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 6)

local function makeToggle(text, key)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.Font = Enum.Font.Gotham
	btn.TextSize = 15
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Parent = list
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local function refresh()
		local on = Settings[key]
		btn.Text = text .. ": " .. (on and "ON" or "OFF")
		btn.BackgroundColor3 = on and Color3.fromRGB(40, 150, 80) or Color3.fromRGB(60, 60, 70)
	end
	btn.MouseButton1Click:Connect(function()
		Settings[key] = not Settings[key]
		refresh()
		updateEsp()
	end)
	refresh()
end

makeToggle("ESP", "Enabled")
makeToggle("الأسماء", "ShowNames")
makeToggle("المسافة", "ShowDistance")
makeToggle("الفريق فقط", "TeamOnly")

-- زر تغيير اللون
local colors = {
	Color3.fromRGB(0, 170, 255), Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(60, 255, 100), Color3.fromRGB(255, 200, 0),
}
local colorIndex = 1
local colorBtn = Instance.new("TextButton")
colorBtn.Size = UDim2.new(1, 0, 0, 34)
colorBtn.Text = "تغيير اللون"
colorBtn.Font = Enum.Font.Gotham
colorBtn.TextSize = 15
colorBtn.TextColor3 = Color3.new(0, 0, 0)
colorBtn.BackgroundColor3 = Settings.Color
colorBtn.Parent = list
Instance.new("UICorner", colorBtn).CornerRadius = UDim.new(0, 6)
colorBtn.MouseButton1Click:Connect(function()
	colorIndex = colorIndex % #colors + 1
	Settings.Color = colors[colorIndex]
	colorBtn.BackgroundColor3 = Settings.Color
	updateEsp()
end)

-- زر إخفاء/إظهار القائمة
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Settings.ToggleKey then
		frame.Visible = not frame.Visible
	end
end)

-- ===== التحديث =====
task.spawn(function()
	while true do
		updateEsp()
		task.wait(0.2)
	end
end)