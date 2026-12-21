--[[
	نظام المشاهدة (Spectate) v2 — للعبتك في Roblox Studio
	المكان: StarterPlayer > StarterPlayerScripts > LocalScript
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

------------------------------------------------------------
-- الإعدادات
------------------------------------------------------------
local Config = {
	NextKey = Enum.KeyCode.X,       -- اللاعب التالي
	PrevKey = Enum.KeyCode.Z,       -- اللاعب السابق
	AutoSpectateOnDeath = false,    -- يفتح المشاهدة تلقائياً لما تموت
	SkipDeadPlayers = true,         -- التالي/السابق يتخطى الميتين

	-- ESP (يشتغل بس وقت ما شريط المشاهدة مفتوح)
	ESPEnabled = true,                            -- مفعّل من البداية؟
	ESPColor = Color3.fromRGB(88, 101, 242),      -- لون باقي اللاعبين
	ESPTargetColor = Color3.fromRGB(255, 200, 0), -- لون اللي تشاهده
	ESPMaxDistance = 1000,                        -- أبعد مسافة يظهر فيها
}

local Theme = {
	Bg = Color3.fromRGB(16, 16, 22),
	Panel = Color3.fromRGB(24, 24, 32),
	Item = Color3.fromRGB(32, 32, 42),
	ItemHover = Color3.fromRGB(42, 42, 56),
	Stroke = Color3.fromRGB(50, 50, 64),
	Accent = Color3.fromRGB(88, 101, 242),
	Danger = Color3.fromRGB(170, 50, 50),
	Text = Color3.fromRGB(235, 235, 245),
	SubText = Color3.fromRGB(150, 150, 168),
	Error = Color3.fromRGB(235, 90, 90),
}

local Fonts = {
	Regular = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
	Medium = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
	Bold = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
}

local BAR_W, BAR_H = 480, 150

------------------------------------------------------------
-- أدوات
------------------------------------------------------------
local function tween(obj, props, t, style)
	local info = TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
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

local function stroke(color)
	return create("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function hover(btn, base)
	btn.MouseEnter:Connect(function()
		tween(btn, { BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.1) }, 0.12)
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, { BackgroundColor3 = base }, 0.12)
	end)
end

-- صور اللاعبين (مع كاش)
local thumbCache = {}
local function setThumbnail(imageLabel, userId)
	if thumbCache[userId] then
		imageLabel.Image = thumbCache[userId]
		return
	end
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and url then
			thumbCache[userId] = url
			if imageLabel.Parent then imageLabel.Image = url end
		end
	end)
end

------------------------------------------------------------
-- منطق المشاهدة
------------------------------------------------------------
local target = nil
local onChanged -- تربطها الواجهة

local function getHumanoid(p)
	local char = p and p.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function isAlive(p)
	local hum = getHumanoid(p)
	return hum ~= nil and hum.Health > 0
end

local leaving = {} -- لاعبين قاعدين يطلعون من السيرفر

local function getOthers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and not leaving[p] then table.insert(list, p) end
	end
	table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
	return list
end

local function matches(p, text)
	if text == "" then return true end
	return string.find(p.Name:lower(), text, 1, true) ~= nil
		or string.find(p.DisplayName:lower(), text, 1, true) ~= nil
end

local function findPlayer(text)
	text = (text or ""):lower()
	if text == "" then return nil end
	for _, p in ipairs(getOthers()) do
		if p.Name:lower() == text or p.DisplayName:lower() == text then return p end
	end
	for _, p in ipairs(getOthers()) do
		if matches(p, text) then return p end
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
		return false
	end
	local idx = table.find(others, target) or (dir == 1 and 0 or #others + 1)
	for _ = 1, #others do
		idx = (idx - 1 + dir) % #others + 1
		local p = others[idx]
		if not Config.SkipDeadPlayers or isAlive(p) then
			setTarget(p)
			return true
		end
	end
	setTarget(others[idx]) -- الكل ميت، نشاهد أي واحد
	return true
end

Players.PlayerRemoving:Connect(function(p)
	leaving[p] = true
	if p == target then
		-- ننتقل للاعب اللي بعده، أو نرجع لك لو ما فيه أحد
		if not cycle(1) then setTarget(nil) end
	end
	task.delay(1, function() leaving[p] = nil end)
end)

------------------------------------------------------------
-- ESP
------------------------------------------------------------
local espEnabled = Config.ESPEnabled
local espActive = false -- يصير true وقت ما الشريط مفتوح
local espObjects = {}

local function clearEsp(p)
	local d = espObjects[p]
	if not d then return end
	d.highlight:Destroy()
	d.billboard:Destroy()
	espObjects[p] = nil
end

local function clearAllEsp()
	for p in pairs(espObjects) do clearEsp(p) end
end

local function createEsp(p, char)
	local head = char:FindFirstChild("Head")
	if not head then return nil end

	local highlight = create("Highlight", {
		OutlineColor = Color3.new(1, 1, 1),
		FillTransparency = 0.6,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee = char,
		Parent = char,
	})

	local billboard = create("BillboardGui", {
		Size = UDim2.fromOffset(160, 34),
		StudsOffset = Vector3.new(0, 2.6, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = head,
		Parent = head,
	})

	local label = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		RichText = true,
		FontFace = Fonts.Bold,
		TextSize = 14,
		TextStrokeTransparency = 0.4,
		Parent = billboard,
	})

	local d = { character = char, highlight = highlight, billboard = billboard, label = label }
	espObjects[p] = d
	return d
end

local function updateEsp()
	if not (espActive and espEnabled) then
		if next(espObjects) then clearAllEsp() end
		return
	end

	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero

	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local dist = root and (camPos - root.Position).Magnitude or math.huge

		if p == player or leaving[p] or not root or not isAlive(p) or dist > Config.ESPMaxDistance then
			clearEsp(p)
			continue
		end

		local d = espObjects[p]
		if not d or d.character ~= char or not d.highlight.Parent then
			clearEsp(p)
			d = createEsp(p, char)
			if not d then continue end
		end

		local isTarget = p == target
		local color = isTarget and Config.ESPTargetColor or Config.ESPColor
		d.highlight.FillColor = color
		d.highlight.OutlineTransparency = isTarget and 0 or 0.5
		d.label.TextColor3 = color
		d.label.Text = string.format('%s  <font color="#DDDDDD">[%d m]</font>', p.DisplayName, math.floor(dist))
	end
end

Players.PlayerRemoving:Connect(clearEsp)
RunService.RenderStepped:Connect(updateEsp)

------------------------------------------------------------
-- الواجهة
------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "SpectateGui",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local SHOWN_POS = UDim2.new(0.5, 0, 1, -20)
local HIDDEN_POS = UDim2.new(0.5, 0, 1, BAR_H + 40)

-- زر الفتح
local openBtn = create("TextButton", {
	Text = "👁  مشاهدة",
	FontFace = Fonts.Bold,
	TextSize = 16,
	TextColor3 = Color3.new(1, 1, 1),
	BackgroundColor3 = Theme.Accent,
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = SHOWN_POS,
	Size = UDim2.fromOffset(130, 42),
	Parent = gui,
}, { corner(10) })
hover(openBtn, Theme.Accent)

-- الشريط الرئيسي
local bar = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = HIDDEN_POS,
	Size = UDim2.fromOffset(BAR_W, BAR_H),
	BackgroundColor3 = Theme.Bg,
	Visible = false,
	Parent = gui,
}, { corner(14), stroke() })

-- يحرّر الماوس (Shift Lock / منظور أول) وقت فتح الشريط
create("TextButton", {
	Text = "",
	Modal = true,
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(0, 0),
	Parent = bar,
})

-- === السطر الأول: معلومات اللاعب ===
local avatar = create("ImageLabel", {
	BackgroundColor3 = Theme.Item,
	Position = UDim2.new(1, -62, 0, 10),
	Size = UDim2.fromOffset(50, 50),
	Image = "",
	Parent = bar,
}, { corner(25), stroke(Theme.Accent) })

local nameLabel = create("TextLabel", {
	FontFace = Fonts.Bold,
	TextSize = 18,
	TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTruncate = Enum.TextTruncate.AtEnd,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(152, 10),
	Size = UDim2.new(1, -224, 0, 22),
	Parent = bar,
})

local userLabel = create("TextLabel", {
	FontFace = Fonts.Regular,
	TextSize = 13,
	TextColor3 = Theme.SubText,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(152, 31),
	Size = UDim2.new(1, -224, 0, 16),
	Parent = bar,
})

local healthBg = create("Frame", {
	BackgroundColor3 = Theme.Item,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(152, 51),
	Size = UDim2.new(1, -224, 0, 6),
	Parent = bar,
}, { corner(3) })

local healthFill = create("Frame", {
	AnchorPoint = Vector2.new(1, 0), -- يتعبّى من اليمين
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromScale(1, 1),
	BorderSizePixel = 0,
	BackgroundColor3 = Color3.fromRGB(70, 220, 110),
	Parent = healthBg,
}, { corner(3) })

local counter = create("TextLabel", {
	FontFace = Fonts.Bold,
	TextSize = 15,
	TextColor3 = Theme.Accent,
	BackgroundColor3 = Theme.Panel,
	Position = UDim2.fromOffset(12, 14),
	Size = UDim2.fromOffset(58, 30),
	Parent = bar,
}, { corner(8) })

-- زر ESP
local espBtn = create("TextButton", {
	FontFace = Fonts.Bold,
	TextSize = 14,
	TextColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
	Position = UDim2.fromOffset(76, 14),
	Size = UDim2.fromOffset(66, 30),
	Parent = bar,
}, { corner(8) })

local function renderEspBtn()
	espBtn.Text = espEnabled and "ESP ✓" or "ESP ✕"
	tween(espBtn, { BackgroundColor3 = espEnabled and Theme.Accent or Theme.Item }, 0.15)
end
renderEspBtn()

espBtn.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	renderEspBtn()
end)

-- === السطر الثاني: البحث وقائمة اللاعبين ===
local listBtn = create("TextButton", {
	Text = "اللاعبين ▲",
	FontFace = Fonts.Bold,
	TextSize = 14,
	TextColor3 = Theme.Text,
	BackgroundColor3 = Theme.Item,
	AutoButtonColor = false,
	Position = UDim2.fromOffset(12, 70),
	Size = UDim2.fromOffset(100, 32),
	Parent = bar,
}, { corner(8) })
hover(listBtn, Theme.Item)

local nameBox = create("TextBox", {
	Text = "",
	PlaceholderText = "🔍  ابحث عن لاعب...",
	ClearTextOnFocus = false,
	FontFace = Fonts.Medium,
	TextSize = 15,
	TextColor3 = Theme.Text,
	PlaceholderColor3 = Theme.SubText,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundColor3 = Theme.Item,
	Position = UDim2.fromOffset(118, 70),
	Size = UDim2.new(1, -130, 0, 32),
	Parent = bar,
}, {
	corner(8),
	stroke(),
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})

-- === السطر الثالث: التحكم ===
local function makeButton(text, color, x, w)
	local base = color or Theme.Item
	local btn = create("TextButton", {
		Text = text,
		FontFace = Fonts.Bold,
		TextSize = 14,
		TextColor3 = Theme.Text,
		BackgroundColor3 = base,
		AutoButtonColor = false,
		Position = UDim2.fromOffset(x, 108),
		Size = UDim2.fromOffset(w, 32),
		Parent = bar,
	}, { corner(8) })
	hover(btn, base)
	return btn
end

local keyName = function(k) return k.Name end
local prevBtn = makeButton("◀  السابق (" .. keyName(Config.PrevKey) .. ")", nil, 12, 146)
local stopBtn = makeButton("✕  إيقاف", Theme.Danger, 167, 146)
local nextBtn = makeButton("التالي (" .. keyName(Config.NextKey) .. ")  ▶", nil, 322, 146)

-- === قائمة اللاعبين (فوق الشريط) ===
local LIST_MAX_H = 230

local listPanel = create("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 0, -8),
	Size = UDim2.new(1, 0, 0, 0),
	BackgroundColor3 = Theme.Bg,
	ClipsDescendants = true,
	Visible = false,
	Parent = bar,
}, { corner(12), stroke() })

local listScroll = create("ScrollingFrame", {
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(1, -12, 1, -12),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Theme.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = listPanel,
}, {
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	create("UIPadding", { PaddingRight = UDim.new(0, 4) }),
})

local emptyLabel = create("TextLabel", {
	Text = "ما فيه لاعبين",
	FontFace = Fonts.Medium,
	TextSize = 14,
	TextColor3 = Theme.SubText,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 40),
	Visible = false,
	Parent = listScroll,
})

local listOpen = false
local rows = {}

local function rebuildList()
	for _, r in ipairs(rows) do r:Destroy() end
	table.clear(rows)

	local text = nameBox.Text:lower()
	local count = 0
	for i, p in ipairs(getOthers()) do
		if matches(p, text) then
			count += 1
			local selected = p == target
			local base = selected and Theme.Accent or Theme.Item
			local row = create("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = base,
				Size = UDim2.new(1, 0, 0, 42),
				LayoutOrder = i,
				Parent = listScroll,
			}, { corner(8) })
			hover(row, base)

			local img = create("ImageLabel", {
				BackgroundColor3 = Theme.Panel,
				Position = UDim2.new(1, -40, 0.5, -16),
				Size = UDim2.fromOffset(32, 32),
				Parent = row,
			}, { corner(16) })
			setThumbnail(img, p.UserId)

			create("TextLabel", {
				Text = p.DisplayName .. "  <font color=\"#9696A8\">@" .. p.Name .. "</font>",
				RichText = true,
				FontFace = Fonts.Medium,
				TextSize = 15,
				TextColor3 = Theme.Text,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(60, 0),
				Size = UDim2.new(1, -108, 1, 0),
				Parent = row,
			})

			-- نقطة: أخضر = عايش، رمادي = ميت
			create("Frame", {
				Position = UDim2.new(0, 14, 0.5, -5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = isAlive(p) and Color3.fromRGB(70, 220, 110) or Theme.SubText,
				Parent = row,
			}, { corner(5) })

			row.MouseButton1Click:Connect(function()
				setTarget(p)
			end)
			table.insert(rows, row)
		end
	end

	emptyLabel.Visible = count == 0
	if listOpen then
		local h = math.min(math.max(count, 1) * 46 + 12, LIST_MAX_H)
		tween(listPanel, { Size = UDim2.new(1, 0, 0, h) }, 0.2)
	end
end

local function setListOpen(open)
	listOpen = open
	listBtn.Text = open and "اللاعبين ▼" or "اللاعبين ▲"
	if open then
		listPanel.Visible = true
		rebuildList()
	else
		local tw = tween(listPanel, { Size = UDim2.new(1, 0, 0, 0) }, 0.18)
		tw.Completed:Once(function()
			if not listOpen then listPanel.Visible = false end
		end)
	end
end

------------------------------------------------------------
-- تحديث المعلومات
------------------------------------------------------------
local errorUntil = 0

local function showError(msg)
	nameLabel.Text = msg
	nameLabel.TextColor3 = Theme.Error
	userLabel.Text = ""
	errorUntil = os.clock() + 2
	task.delay(2, function()
		if os.clock() >= errorUntil and onChanged then onChanged() end
	end)
end

onChanged = function()
	local others = getOthers()
	local idx = target and table.find(others, target)
	counter.Text = (idx or 0) .. "/" .. #others

	if target then
		nameLabel.Text = target.DisplayName
		nameLabel.TextColor3 = Theme.Text
		userLabel.Text = "@" .. target.Name .. (target.Team and ("  •  " .. target.Team.Name) or "")
		setThumbnail(avatar, target.UserId)
		healthBg.Visible = true
	else
		nameLabel.Text = "ما تشاهد أحد"
		nameLabel.TextColor3 = Theme.SubText
		userLabel.Text = "اختر لاعب من القائمة أو اضغط التالي"
		avatar.Image = ""
		healthBg.Visible = false
	end

	if listOpen then rebuildList() end
end

RunService.RenderStepped:Connect(function()
	if not target then return end

	-- لو اللاعب مات ورجع، الكاميرا تتبع شخصيته الجديدة
	local hum = getHumanoid(target)
	local camera = workspace.CurrentCamera
	if hum and camera and camera.CameraSubject ~= hum then
		camera.CameraSubject = hum
	end

	-- شريط الصحة
	if hum then
		local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		healthFill.Size = UDim2.fromScale(hp, 1)
		healthFill.BackgroundColor3 = Color3.fromRGB(230, 60, 60):Lerp(Color3.fromRGB(70, 220, 110), hp)
	end
end)

Players.PlayerAdded:Connect(function() if onChanged then onChanged() end end)
Players.PlayerRemoving:Connect(function() task.defer(function() if onChanged then onChanged() end end) end)

------------------------------------------------------------
-- فتح وإغلاق
------------------------------------------------------------
local barOpen = false

local function openBar(open)
	if barOpen == open then return end
	barOpen = open
	espActive = open
	if open then
		openBtn.Visible = false
		bar.Visible = true
		tween(bar, { Position = SHOWN_POS }, 0.3, Enum.EasingStyle.Back)
		if not target then cycle(1) end
		onChanged()
	else
		setListOpen(false)
		setTarget(nil)
		local tw = tween(bar, { Position = HIDDEN_POS }, 0.22)
		tw.Completed:Once(function()
			if not barOpen then
				bar.Visible = false
				openBtn.Visible = true
			end
		end)
	end
end

------------------------------------------------------------
-- ربط الأزرار
------------------------------------------------------------
local function searchByName()
	local p = findPlayer(nameBox.Text)
	if p then
		setTarget(p)
	else
		showError("ما لقيت لاعب بهذا الاسم")
	end
end

openBtn.MouseButton1Click:Connect(function() openBar(true) end)
stopBtn.MouseButton1Click:Connect(function() openBar(false) end)
prevBtn.MouseButton1Click:Connect(function() cycle(-1) end)
nextBtn.MouseButton1Click:Connect(function() cycle(1) end)
listBtn.MouseButton1Click:Connect(function() setListOpen(not listOpen) end)

nameBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then searchByName() end
end)

-- بحث مباشر: القائمة تتفلتر وأنت تكتب
nameBox:GetPropertyChangedSignal("Text"):Connect(function()
	if nameBox.Text ~= "" and not listOpen then
		setListOpen(true)
	elseif listOpen then
		rebuildList()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not barOpen then return end
	if input.KeyCode == Config.NextKey then
		cycle(1)
	elseif input.KeyCode == Config.PrevKey then
		cycle(-1)
	end
end)

-- مشاهدة تلقائية عند الموت
if Config.AutoSpectateOnDeath then
	local function hookCharacter(char)
		local hum = char:WaitForChild("Humanoid")
		hum.Died:Connect(function()
			openBar(true)
		end)
	end
	if player.Character then task.spawn(hookCharacter, player.Character) end
	player.CharacterAdded:Connect(function(char)
		openBar(false) -- لما ترجع تنقفل المشاهدة
		hookCharacter(char)
	end)
end
