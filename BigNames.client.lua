-- ESP خفيف — للعبتك في Roblox Studio (للأدمن فقط)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- ===== الأدمن =====
local Admins = {
	-- 12345678, -- حط UserId حقك هنا
}
local function isAdmin(p)
	if RunService:IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId then return true end
	return table.find(Admins, p.UserId) ~= nil
end
if not isAdmin(player) then
	warn(("[ESP] مخفي: حط UserId حقك (%d) في جدول Admins"):format(player.UserId))
	return
end

-- ===== الإعدادات =====
local ToggleKey = Enum.KeyCode.F2
local Color = Color3.fromRGB(88, 101, 242)
local MaxDistance = 1000
local Font = Font.fromName("BuilderSans", Enum.FontWeight.Bold)

local enabled = false
local esp = {} -- [Player] = { character, highlight, billboard, label }

local function clear(p)
	local d = esp[p]
	if not d then return end
	d.highlight:Destroy()
	d.billboard:Destroy()
	esp[p] = nil
end

local function build(p, char)
	local head = char:FindFirstChild("Head")
	if not head then return nil end

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = char
	highlight.Parent = char

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(180, 36)
	billboard.StudsOffset = Vector3.new(0, 2.6, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = head
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font
	label.TextSize = 14
	label.TextColor3 = Color
	label.TextStrokeTransparency = 0.4
	label.Parent = billboard

	local d = { character = char, highlight = highlight, billboard = billboard, label = label }
	esp[p] = d
	return d
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local dist = root and (camera.CFrame.Position - root.Position).Magnitude or math.huge

		if not enabled or p == player or not hum or hum.Health <= 0 or dist > MaxDistance then
			clear(p)
			continue
		end

		local d = esp[p]
		if not d or d.character ~= char or not d.highlight.Parent then
			clear(p)
			d = build(p, char)
			if not d then continue end
		end

		d.label.Text = string.format("%s  [%d m]  %d HP", p.DisplayName, dist, math.ceil(hum.Health))
	end
end)

Players.PlayerRemoving:Connect(clear)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == ToggleKey then
		enabled = not enabled
	end
end)