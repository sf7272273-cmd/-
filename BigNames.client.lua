--[[
	نظام المشاهدة (Spectate) — للعبتك في Roblox Studio
	المكان: StarterPlayer > StarterPlayerScripts > LocalScript
	زر "مشاهدة" أسفل الشاشة يفتح شريط التحكم.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

------------------------------------------------------------
-- الألوان والخط
------------------------------------------------------------
local Theme = {
	Bg = Color3.fromRGB(16, 16, 22),
	Item = Color3.fromRGB(32, 32, 42),
	Stroke = Color3.fromRGB(50, 50, 64),
	Accent = Color3.fromRGB(88, 101, 242),
	Danger = Color3.fromRGB(170, 50, 50),
	Text = Color3.fromRGB(235, 235, 245),
	SubText = Color3.fromRGB(150, 150, 168),
}

local Fonts = {
	Medium = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
	Bold = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
}

local NextKey = Enum.KeyCode.E   -- اللاعب التالي (وقت المشاهدة)
local PrevKey = Enum.KeyCode.Q   -- اللاعب السابق (وقت المشاهدة)

------------------------------------------------------------
-- أدوات
------------------------------------------------------------
local function tween(obj, props, t)
	TweenService:Create(obj, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function create(className, props, children)
	local inst = Instance.new(className)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(r)
	return create("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function stroke()
	return create("UIStroke", {
		Color = Theme.Stroke,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

------------------------------------------------------------
-- منطق المشاهدة
------------------------------------------------------------
local target = nil
local onChanged -- تربطها الواجهة

local function getOthers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then table.insert(list, p) end
	end
	return list
end

local function getHumanoid(p)
	local char = p and p.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function findPlayer(text)
	text = string.lower(text or "")
	if text == "" then return nil end
	for _, p in ipairs(getOthers()) do -- تطابق كامل
		if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then
			return p
		end
	end
	for _, p in ipairs(getOthers()) do -- جزء من الاسم
		if string.find(string.lower(p.Name), text, 1, true)
			or string.find(string.lower(p.DisplayName), text, 1, true) then
			return p
		end
	end
	return nil
end

local function setTarget(p)
	target = p
	local camera = workspace.CurrentCamera
	local hum = getHumanoid(p or player)
	if camera and hum then
		camera.CameraSubject = hum
	end
	if onChanged then onChanged() end
end

local function cycle(dir)
	local others = getOthers()
	if #others == 0 then
		setTarget(nil)
		return
	end
	local idx = table.find(others, target)
	if idx then
		idx = (idx - 1 + dir) % #others + 1
	else
		idx = dir == 1 and 1 or #others
	end
	setTarget(others[idx])
end

-- لو اللاعب مات ورجع، الكاميرا تتبع شخصيته الجديدة
RunService.RenderStepped:Connect(function()
	if not target then return end
	local hum = getHumanoid(target)
	local camera = workspace.CurrentCamera
	if hum and camera and camera.CameraSubject ~= hum then
		camera.CameraSubject = hum
	end
end)

Players.PlayerRemoving:Connect(function(p)
	if p == target then
		setTarget(nil)
	end
end)

------------------------------------------------------------
-- الواجهة
------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "SpectateGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- زر الفتح
local openBtn = create("TextButton", {
	Text = "مشاهدة",
	FontFace = Fonts.Bold,
	TextSize = 16,
	TextColor3 = Color3.new(1, 1, 1),
	BackgroundColor3 = Theme.Accent,
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.fromOffset(120, 40),
	Parent = gui,
}, { corner(10) })

-- الشريط
local bar = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.fromOffset(460, 112),
	BackgroundColor3 = Theme.Bg,
	Visible = false,
	Parent = gui,
}, { corner(12), stroke() })

-- يحرّر الماوس (Shift Lock / منظور أول) وقت فتح الشريط
create("TextButton", {
	Text = "",
	Modal = true,
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(0, 0),
	Parent = bar,
})

-- السطر الأول: اسم اللي تشاهده
local status = create("TextLabel", {
	Text = "",
	FontFace = Fonts.Bold,
	TextSize = 17,
	TextColor3 = Theme.Text,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 26),
	Parent = bar,
})

local function makeButton(text, color, x, w)
	local base = color or Theme.Item
	local btn = create("TextButton", {
		Text = text,
		FontFace = Fonts.Bold,
		TextSize = 15,
		TextColor3 = Theme.Text,
		BackgroundColor3 = base,
		AutoButtonColor = false,
		Position = UDim2.fromOffset(x, 70),
		Size = UDim2.fromOffset(w, 32),
		Parent = bar,
	}, { corner(8) })
	btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.1) }, 0.12) end)
	btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = base }, 0.12) end)
	return btn
end

-- السطر الثاني: البحث بالاسم
local nameBox = create("TextBox", {
	Text = "",
	PlaceholderText = "اكتب اسم اللاعب واضغط Enter...",
	ClearTextOnFocus = false,
	FontFace = Fonts.Medium,
	TextSize = 15,
	TextColor3 = Theme.Text,
	PlaceholderColor3 = Theme.SubText,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundColor3 = Theme.Item,
	Position = UDim2.fromOffset(102, 34),
	Size = UDim2.new(1, -114, 0, 30),
	Parent = bar,
}, {
	corner(8),
	stroke(),
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})

local searchBtn = create("TextButton", {
	Text = "بحث",
	FontFace = Fonts.Bold,
	TextSize = 15,
	TextColor3 = Color3.new(1, 1, 1),
	BackgroundColor3 = Theme.Accent,
	AutoButtonColor = false,
	Position = UDim2.fromOffset(12, 34),
	Size = UDim2.fromOffset(84, 30),
	Parent = bar,
}, { corner(8) })

-- السطر الثالث: التحكم
local prevBtn = makeButton("◀ السابق (Q)", nil, 12, 140)
local stopBtn = makeButton("إيقاف", Theme.Danger, 160, 140)
local nextBtn = makeButton("التالي (E) ▶", nil, 308, 140)

------------------------------------------------------------
-- ربط الأزرار
------------------------------------------------------------
local function showError(msg)
	status.Text = msg
	status.TextColor3 = Color3.fromRGB(235, 90, 90)
	task.delay(2, function()
		if onChanged then onChanged() end
	end)
end

onChanged = function()
	if target then
		status.Text = "تشاهد: " .. target.DisplayName .. "  (@" .. target.Name .. ")"
		status.TextColor3 = Theme.Accent
	else
		status.Text = "ما تشاهد أحد"
		status.TextColor3 = Theme.SubText
	end
end
onChanged()

local function searchByName()
	local p = findPlayer(nameBox.Text)
	if p then
		setTarget(p)
	else
		showError("ما لقيت لاعب بهذا الاسم")
	end
end

local function openBar(open)
	bar.Visible = open
	openBtn.Visible = not open
	if not open then
		setTarget(nil)
	end
end

openBtn.MouseButton1Click:Connect(function() openBar(true) end)
stopBtn.MouseButton1Click:Connect(function() openBar(false) end)
prevBtn.MouseButton1Click:Connect(function() cycle(-1) end)
nextBtn.MouseButton1Click:Connect(function() cycle(1) end)
searchBtn.MouseButton1Click:Connect(searchByName)
nameBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then searchByName() end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not bar.Visible then return end
	if input.KeyCode == NextKey then
		cycle(1)
	elseif input.KeyCode == PrevKey then
		cycle(-1)
	end
end)

