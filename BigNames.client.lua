﻿--[[
	أسماء كبيرة وواضحة (Big Readable Names)
	--------------------------------------
	يكبّر أسماء اللاعبين ويخليها بخط عريض وخلفية غامقة عشان تنقرا بسهولة.
	- ما تبين من ورا الجدران (الجدار يغطي الاسم مثل الطبيعي).
	- تبين على نفس مسافة روبلوكس العادية (100 ستد) بس أوضح.
	- زر N يشغّل/يطفي، وفي الجوال زر "Aa" على الشاشة.

	التشغيل: الصقه في Delta / Krnl واضغط Execute،
	أو في Studio حطه LocalScript داخل StarterPlayer > StarterPlayerScripts
]]

-- رقم النسخة: غيّره كل ما تسوي تحديث (1.0 ثم 1.1 ثم 1.2 ...)
local VERSION = "1.1"
print("[BigNames] loading v" .. VERSION)

local ENV = (getgenv and getgenv()) or _G
if ENV.BigNamesStop then pcall(ENV.BigNamesStop) end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
while not player do task.wait() player = Players.LocalPlayer end
local playerGui = player:WaitForChild("PlayerGui")

------------------------------------------------------------------
-- الإعدادات
------------------------------------------------------------------
local TOGGLE_KEY = Enum.KeyCode.N
local NAME_DISTANCE = 100   -- نفس مسافة روبلوكس العادية
local NAME_WIDTH = 260      -- عرض الاسم بالبكسل (كبّره لو تبي خط أكبر)
local NAME_HEIGHT = 50
local SHOW_USERNAME = true  -- يكتب @اسم_المستخدم تحت الاسم الظاهر

------------------------------------------------------------------
-- ننتظر شوي بعد التشغيل عشان اللعبة تكون جاهزة
task.wait(1)

-- الواجهة في PlayerGui العادي: وضع BillboardGui داخل CoreGui أو gethui() يطيّح بعض الـ executors
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BigNames"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 998
screenGui.Parent = playerGui

local connections = {}
local function track(c) table.insert(connections, c) return c end

local enabled = true
local tags = {} -- [Player] = BillboardGui

local function makeText(parent, size, pos, textSize)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0       -- إطار أسود حول الحروف
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.Parent = t
	return t
end

local function removeTag(plr)
	if tags[plr] then
		tags[plr]:Destroy()
		tags[plr] = nil
	end
end

local function addTag(plr, character)
	removeTag(plr)
	local head = character:WaitForChild("Head", 10)
	if not head then return end

	local bb = Instance.new("BillboardGui")
	bb.Name = "BigName_" .. plr.Name
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(NAME_WIDTH, NAME_HEIGHT)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.AlwaysOnTop = false        -- الجدران تغطي الاسم
	bb.MaxDistance = NAME_DISTANCE
	bb.LightInfluence = 0
	bb.Enabled = enabled

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
	bg.BackgroundTransparency = 0.35
	bg.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	if SHOW_USERNAME then
		makeText(bg, UDim2.fromScale(1, 0.65), UDim2.fromScale(0, 0), 32).Text = plr.DisplayName
		local u = makeText(bg, UDim2.fromScale(1, 0.35), UDim2.fromScale(0, 0.65), 18)
		u.Text = "@" .. plr.Name
		u.TextColor3 = Color3.fromRGB(200, 200, 200)
	else
		makeText(bg, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 36).Text = plr.DisplayName
	end

	-- مباشرة في PlayerGui: الـ BillboardGui داخل ScreenGui ما يظهر
	bb.ResetOnSpawn = false
	bb.Parent = playerGui
	tags[plr] = bb
end

-- أي خطأ في لاعب واحد ما يوقف السكربت كله
local function safeAddTag(plr, char)
	task.spawn(function()
		local ok, err = pcall(addTag, plr, char)
		if not ok then warn("[BigNames] " .. plr.Name .. ": " .. tostring(err)) end
	end)
end

local function setupPlayer(plr)
	if plr == player then return end
	if plr.Character then safeAddTag(plr, plr.Character) end
	track(plr.CharacterAdded:Connect(function(char) safeAddTag(plr, char) end))
	track(plr.CharacterRemoving:Connect(function() removeTag(plr) end))
end

for _, plr in ipairs(Players:GetPlayers()) do setupPlayer(plr) end
track(Players.PlayerAdded:Connect(setupPlayer))
track(Players.PlayerRemoving:Connect(removeTag))

------------------------------------------------------------------
-- التشغيل/الإيقاف
------------------------------------------------------------------
local btn = Instance.new("TextButton")
btn.AnchorPoint = Vector2.new(1, 0.5)
btn.Position = UDim2.new(1, -10, 0.5, 0)
btn.Size = UDim2.fromOffset(48, 48)
btn.BackgroundColor3 = Color3.fromRGB(30, 140, 60)
btn.Text = "Aa"
btn.TextSize = 22
btn.Font = Enum.Font.GothamBlack
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Parent = screenGui
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0, 24)
bc.Parent = btn

local function setEnabled(v)
	enabled = v
	for _, bb in pairs(tags) do bb.Enabled = v end
	btn.BackgroundColor3 = v and Color3.fromRGB(30, 140, 60) or Color3.fromRGB(150, 40, 40)
end

track(btn.MouseButton1Click:Connect(function() setEnabled(not enabled) end))
track(UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == TOGGLE_KEY then setEnabled(not enabled) end
end))

-- إشعار في زاوية الشاشة يوضح رقم النسخة
pcall(function()
	game:GetService("StarterGui"):SetCore("SendNotification", {
		Title = "BigNames",
		Text = "ON - v" .. VERSION,
		Duration = 4,
	})
end)
print("[BigNames] ready, players: " .. (#Players:GetPlayers() - 1))

ENV.BigNamesStop = function()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	for _, bb in pairs(tags) do pcall(function() bb:Destroy() end) end
	screenGui:Destroy()
	ENV.BigNamesStop = nil
end
