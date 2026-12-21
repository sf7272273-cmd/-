--[[
	ESP Menu v2 — للعبتك في Roblox Studio
	المكان: StarterPlayer > StarterPlayerScripts > LocalScript
	الاستخدام: رؤية زملاء الفريق / أداة أدمن أو مشاهدة (Spectator)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

------------------------------------------------------------
-- من يقدر يستخدم القائمة (عشان اللاعبين العاديين ما يشوفونها)
------------------------------------------------------------
local Admins = {
	-- حط الـ UserId حقك وحق الأدمن هنا، مثال:
	-- 12345678,
}

local function isAdmin(p)
	if RunService:IsStudio() then return true end -- داخل Studio تشتغل دائماً للتجربة
	if game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId then return true end
	return table.find(Admins, p.UserId) ~= nil
end

if not isAdmin(player) then
	warn(("[ESP Menu] القائمة مخفية: UserId حقك (%d) مو في جدول Admins"):format(player.UserId))
	return
end

------------------------------------------------------------
-- الإعدادات
------------------------------------------------------------
local Settings = {
	Enabled = false,
	Highlight = true,
	Names = true,
	Distance = true,
	Health = true,
	Tracers = false,
	TeamOnly = false,
	UseTeamColor = false,
	MaxDistance = 500,
	FillTransparency = 0.6,
	Color = Color3.fromRGB(88, 101, 242),
	ToggleKey = Enum.KeyCode.RightShift,
}

local Theme = {
	Bg = Color3.fromRGB(16, 16, 22),
	Panel = Color3.fromRGB(24, 24, 32),
	Item = Color3.fromRGB(32, 32, 42),
	ItemHover = Color3.fromRGB(40, 40, 52),
	Stroke = Color3.fromRGB(50, 50, 64),
	Accent = Color3.fromRGB(88, 101, 242),
	Text = Color3.fromRGB(235, 235, 245),
	SubText = Color3.fromRGB(150, 150, 168),
	Off = Color3.fromRGB(64, 64, 80),
}

-- Builder Sans: الخط الرسمي الحالي لواجهات روبلوكس (بديل Gotham)
local Fonts = {
	Regular = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
	Medium = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
	Bold = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
}

local Palette = {
	Color3.fromRGB(88, 101, 242), -- بنفسجي
	Color3.fromRGB(0, 170, 255),  -- أزرق
	Color3.fromRGB(70, 220, 110), -- أخضر
	Color3.fromRGB(255, 200, 0),  -- أصفر
	Color3.fromRGB(255, 120, 40), -- برتقالي
	Color3.fromRGB(235, 60, 60),  -- أحمر
	Color3.fromRGB(255, 255, 255),-- أبيض
}

------------------------------------------------------------
-- أدوات مساعدة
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

local function stroke(color, thickness)
	return create("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local orderCounter = 0
local function nextOrder()
	orderCounter += 1
	return orderCounter
end

------------------------------------------------------------
-- الواجهة الأساسية
------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "ESPMenu",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local tracerLayer = create("Frame", {
	Name = "Tracers",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = gui,
})

------------------------------------------------------------
-- نظام ESP
------------------------------------------------------------
local espObjects = {}

local function getColor(target)
	if Settings.UseTeamColor and target.Team then
		return target.TeamColor.Color
	end
	return Settings.Color
end

local function clearEsp(target)
	local d = espObjects[target]
	if not d then return end
	for _, obj in ipairs({ d.highlight, d.billboard, d.tracer }) do
		if obj then obj:Destroy() end
	end
	espObjects[target] = nil
end

local function clearAll()
	for target in pairs(espObjects) do
		clearEsp(target)
	end
end

local function createEsp(target, character)
	local head = character:FindFirstChild("Head")
	if not head then return nil end

	local highlight = create("Highlight", {
		OutlineColor = Color3.new(1, 1, 1),
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee = character,
		Parent = character,
	})

	local billboard = create("BillboardGui", {
		Size = UDim2.fromOffset(160, 46),
		StudsOffset = Vector3.new(0, 2.6, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = head,
		Parent = head,
	})

	local nameLabel = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		FontFace = Fonts.Bold,
		TextSize = 15,
		TextStrokeTransparency = 0.4,
		Parent = billboard,
	})

	local infoLabel = create("TextLabel", {
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		FontFace = Fonts.Medium,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextStrokeTransparency = 0.4,
		Parent = billboard,
	})

	local healthBg = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 38),
		Size = UDim2.fromOffset(70, 5),
		BackgroundColor3 = Color3.fromRGB(20, 20, 20),
		BorderSizePixel = 0,
		Parent = billboard,
	}, { corner(3) })

	local healthFill = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		Parent = healthBg,
	}, { corner(3) })

	local tracer = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
		Visible = false,
		Parent = tracerLayer,
	})

	local d = {
		character = character,
		highlight = highlight,
		billboard = billboard,
		nameLabel = nameLabel,
		infoLabel = infoLabel,
		healthBg = healthBg,
		healthFill = healthFill,
		tracer = tracer,
	}
	espObjects[target] = d
	return d
end

local visibleCount = 0

local function updateEsp()
	local camera = workspace.CurrentCamera
	if not camera then return end

	local camPos = camera.CFrame.Position
	local viewport = camera.ViewportSize
	local origin = Vector2.new(viewport.X / 2, viewport.Y - 4)
	visibleCount = 0

	for _, target in ipairs(Players:GetPlayers()) do
		local character = target.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local dist = root and (camPos - root.Position).Magnitude or math.huge

		local show = Settings.Enabled
			and target ~= player
			and root ~= nil
			and humanoid ~= nil
			and humanoid.Health > 0
			and dist <= Settings.MaxDistance
			and (not Settings.TeamOnly or (player.Team ~= nil and target.Team == player.Team))

		if not show then
			clearEsp(target)
			continue
		end

		local d = espObjects[target]
		if not d or d.character ~= character or not d.highlight.Parent then
			clearEsp(target)
			d = createEsp(target, character)
			if not d then continue end
		end

		visibleCount += 1
		local color = getColor(target)

		-- التحديد
		d.highlight.Enabled = Settings.Highlight
		d.highlight.FillColor = color
		d.highlight.FillTransparency = Settings.FillTransparency

		-- الاسم والمسافة
		d.nameLabel.Visible = Settings.Names
		d.nameLabel.Text = target.DisplayName
		d.nameLabel.TextColor3 = color
		d.infoLabel.Visible = Settings.Distance
		d.infoLabel.Text = string.format("%d m", math.floor(dist))

		-- الصحة
		local hp = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		d.healthBg.Visible = Settings.Health
		d.healthFill.Size = UDim2.fromScale(hp, 1)
		d.healthFill.BackgroundColor3 = Color3.fromRGB(230, 60, 60):Lerp(Color3.fromRGB(70, 220, 110), hp)
		d.billboard.Enabled = Settings.Names or Settings.Distance or Settings.Health

		-- الخطوط (Tracers)
		local screenPos, onScreen = camera:WorldToViewportPoint(root.Position)
		if Settings.Tracers and onScreen then
			local to = Vector2.new(screenPos.X, screenPos.Y)
			local delta = to - origin
			d.tracer.Visible = true
			d.tracer.BackgroundColor3 = color
			d.tracer.Position = UDim2.fromOffset((origin.X + to.X) / 2, (origin.Y + to.Y) / 2)
			d.tracer.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
			d.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		else
			d.tracer.Visible = false
		end
	end
end

------------------------------------------------------------
-- نظام المشاهدة (Spectate)
------------------------------------------------------------
local Spectate = { target = nil }
local onSpectateChanged -- تربطها الواجهة لاحقاً

local function getOthers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then table.insert(list, p) end
	end
	return list
end

local function findPlayer(text)
	text = string.lower(text or "")
	if text == "" then return nil end
	-- تطابق كامل أولاً
	for _, p in ipairs(getOthers()) do
		if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then
			return p
		end
	end
	-- بعدين جزء من الاسم
	for _, p in ipairs(getOthers()) do
		if string.find(string.lower(p.Name), text, 1, true)
			or string.find(string.lower(p.DisplayName), text, 1, true) then
			return p
		end
	end
	return nil
end

local function getHumanoid(p)
	local char = p and p.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function startSpectate(p)
	Spectate.target = p
	local camera = workspace.CurrentCamera
	local hum = getHumanoid(p or player)
	if camera and hum then
		camera.CameraSubject = hum
	end
	if onSpectateChanged then onSpectateChanged() end
end

local function cycleSpectate(dir)
	local others = getOthers()
	if #others == 0 then
		startSpectate(nil)
		return
	end
	local idx = table.find(others, Spectate.target)
	if not idx then
		idx = dir == 1 and 1 or #others
	else
		idx = (idx - 1 + dir) % #others + 1
	end
	startSpectate(others[idx])
end

local function updateSpectate()
	local t = Spectate.target
	if not t then return end
	-- لو اللاعب مات ورجع، نتابع الشخصية الجديدة
	local hum = getHumanoid(t)
	local camera = workspace.CurrentCamera
	if hum and camera and camera.CameraSubject ~= hum then
		camera.CameraSubject = hum
	end
end

Players.PlayerRemoving:Connect(function(p)
	clearEsp(p)
	if p == Spectate.target then
		startSpectate(nil)
	end
end)

------------------------------------------------------------
-- النافذة
------------------------------------------------------------
local WIN_W, WIN_H, HEADER_H = 320, 430, 48

local main = create("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(WIN_W, WIN_H),
	Position = UDim2.fromOffset(20, 80),
	BackgroundColor3 = Theme.Bg,
	ClipsDescendants = true,
	Parent = gui,
}, { corner(12), stroke(Theme.Stroke, 1) })

-- زر Modal مخفي: يحرّر الماوس من القفل (Shift Lock / منظور أول) طول ما القائمة ظاهرة
create("TextButton", {
	Name = "MouseUnlock",
	Text = "",
	Modal = true,
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(0, 0),
	Parent = main,
})

-- الرأس
local header = create("Frame", {
	Size = UDim2.new(1, 0, 0, HEADER_H),
	BackgroundColor3 = Theme.Panel,
	BorderSizePixel = 0,
	Parent = main,
}, { corner(12) })

create("Frame", { -- يغطي الزوايا السفلية للرأس
	Size = UDim2.new(1, 0, 0, 12),
	Position = UDim2.new(0, 0, 1, -12),
	BackgroundColor3 = Theme.Panel,
	BorderSizePixel = 0,
	Parent = header,
})

create("Frame", { -- خط الـ Accent تحت الرأس
	Size = UDim2.new(1, 0, 0, 2),
	Position = UDim2.new(0, 0, 1, -2),
	BackgroundColor3 = Theme.Accent,
	BorderSizePixel = 0,
	Parent = header,
}, {
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}),
})

create("TextLabel", {
	Text = "ESP Menu",
	FontFace = Fonts.Bold,
	TextSize = 19,
	TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -66, 0, 22),
	Position = UDim2.fromOffset(52, 6),
	Parent = header,
})

create("TextLabel", {
	Text = "v2.0",
	FontFace = Fonts.Regular,
	TextSize = 12,
	TextColor3 = Theme.SubText,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -66, 0, 14),
	Position = UDim2.fromOffset(52, 27),
	Parent = header,
})

local minimizeBtn = create("TextButton", {
	Text = "–",
	FontFace = Fonts.Bold,
	TextSize = 20,
	TextColor3 = Theme.SubText,
	BackgroundColor3 = Theme.Item,
	AutoButtonColor = false,
	Size = UDim2.fromOffset(30, 30),
	Position = UDim2.fromOffset(12, 9),
	Parent = header,
}, { corner(8) })

-- شريط التبويبات
local tabBar = create("Frame", {
	Size = UDim2.new(1, -24, 0, 34),
	Position = UDim2.fromOffset(12, HEADER_H + 10),
	BackgroundColor3 = Theme.Panel,
	Parent = main,
}, {
	corner(8),
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	create("UIPadding", {
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
		PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3),
	}),
})

local pages = create("Frame", {
	Size = UDim2.new(1, -24, 1, -(HEADER_H + 10 + 34 + 10 + 34)),
	Position = UDim2.fromOffset(12, HEADER_H + 10 + 34 + 10),
	BackgroundTransparency = 1,
	Parent = main,
})

local footer = create("TextLabel", {
	Text = "",
	FontFace = Fonts.Regular,
	TextSize = 12,
	TextColor3 = Theme.SubText,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -24, 0, 26),
	Position = UDim2.new(0, 12, 1, -30),
	Parent = main,
})

------------------------------------------------------------
-- مكونات القائمة
------------------------------------------------------------
local tabs = {}

local function selectTab(tab)
	for _, t in ipairs(tabs) do
		local on = t == tab
		t.page.Visible = on
		tween(t.btn, {
			BackgroundColor3 = on and Theme.Accent or Theme.Panel,
			TextColor3 = on and Color3.new(1, 1, 1) or Theme.SubText,
		})
	end
end

local function addTab(title, count)
	local page = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = pages,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", { PaddingRight = UDim.new(0, 6) }),
	})

	local btn = create("TextButton", {
		Text = title,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.SubText,
		BackgroundColor3 = Theme.Panel,
		AutoButtonColor = false,
		Size = UDim2.new(1 / count, -4, 1, 0),
		LayoutOrder = nextOrder(),
		Parent = tabBar,
	}, { corner(6) })

	local tab = { btn = btn, page = page }
	table.insert(tabs, tab)
	btn.MouseButton1Click:Connect(function() selectTab(tab) end)
	return page
end

local function hoverEffect(obj)
	obj.MouseEnter:Connect(function() tween(obj, { BackgroundColor3 = Theme.ItemHover }, 0.12) end)
	obj.MouseLeave:Connect(function() tween(obj, { BackgroundColor3 = Theme.Item }, 0.12) end)
end

local function makeSection(page, text)
	create("TextLabel", {
		Text = text,
		FontFace = Fonts.Bold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		LayoutOrder = nextOrder(),
		Parent = page,
	})
end

local function makeToggle(page, text, key, onChange)
	local row = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Theme.Item,
		LayoutOrder = nextOrder(),
		Parent = page,
	}, { corner(8) })
	hoverEffect(row)

	create("TextLabel", {
		Text = text,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -72, 1, 0),
		Position = UDim2.fromOffset(60, 0),
		Parent = row,
	})

	local switch = create("Frame", {
		Size = UDim2.fromOffset(40, 22),
		Position = UDim2.new(0, 12, 0.5, -11),
		BackgroundColor3 = Theme.Off,
		Parent = row,
	}, { corner(11) })

	local knob = create("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = switch,
	}, { corner(8) })

	local function render(instant)
		local on = Settings[key]
		local t = instant and 0 or 0.18
		tween(switch, { BackgroundColor3 = on and Theme.Accent or Theme.Off }, t)
		tween(knob, { Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) }, t)
	end

	row.MouseButton1Click:Connect(function()
		Settings[key] = not Settings[key]
		render()
		if onChange then onChange(Settings[key]) end
	end)
	render(true)
end

local function makeSlider(page, text, key, min, max, step, fmt)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = Theme.Item,
		LayoutOrder = nextOrder(),
		Parent = page,
	}, { corner(8) })

	create("TextLabel", {
		Text = text,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -90, 0, 26),
		Position = UDim2.fromOffset(78, 5),
		Parent = row,
	})

	local valueLabel = create("TextLabel", {
		FontFace = Fonts.Bold,
		TextSize = 14,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(64, 26),
		Position = UDim2.fromOffset(12, 5),
		Parent = row,
	})

	local bar = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.fromOffset(12, 40),
		BackgroundColor3 = Theme.Off,
		Parent = row,
	}, { corner(3) })

	local fill = create("Frame", {
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = bar,
	}, { corner(3) })

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = bar,
	}, { corner(7) })

	local function render()
		local a = (Settings[key] - min) / (max - min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		valueLabel.Text = string.format(fmt or "%d", Settings[key])
	end

	local function setFromX(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = min + a * (max - min)
		Settings[key] = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		render()
	end

	local dragging = false
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	render()
end

local function makeColorPicker(page, text, key, palette)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundColor3 = Theme.Item,
		LayoutOrder = nextOrder(),
		Parent = page,
	}, { corner(8) })

	create("TextLabel", {
		Text = text,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 5),
		Parent = row,
	})

	local holder = create("Frame", {
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 36),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local swatches = {}
	local function refresh()
		for _, s in ipairs(swatches) do
			local selected = s.color == Settings[key]
			tween(s.stroke, { Thickness = selected and 2.5 or 0 }, 0.12)
		end
	end

	for i, color in ipairs(palette) do
		local strokeObj = stroke(Color3.new(1, 1, 1), 0)
		local sw = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = color,
			LayoutOrder = i,
			Parent = holder,
		}, { corner(14), strokeObj })
		table.insert(swatches, { color = color, stroke = strokeObj })
		sw.MouseButton1Click:Connect(function()
			Settings[key] = color
			refresh()
		end)
	end
	refresh()
end

local waitingForKey = false
local function makeKeybind(page, text, key)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Theme.Item,
		LayoutOrder = nextOrder(),
		Parent = page,
	}, { corner(8) })

	create("TextLabel", {
		Text = text,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -130, 1, 0),
		Position = UDim2.fromOffset(118, 0),
		Parent = row,
	})

	local btn = create("TextButton", {
		Text = Settings[key].Name,
		FontFace = Fonts.Bold,
		TextSize = 13,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Panel,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(100, 26),
		Position = UDim2.new(0, 10, 0.5, -13),
		Parent = row,
	}, { corner(6), stroke(Theme.Stroke, 1) })

	btn.MouseButton1Click:Connect(function()
		waitingForKey = true
		btn.Text = "..."
		btn.TextColor3 = Theme.Accent
	end)

	UserInputService.InputBegan:Connect(function(input)
		if waitingForKey and input.UserInputType == Enum.UserInputType.Keyboard then
			Settings[key] = input.KeyCode
			btn.Text = input.KeyCode.Name
			btn.TextColor3 = Theme.Text
			task.defer(function() waitingForKey = false end)
		end
	end)
end

local function makeInput(page, placeholder)
	return create("TextBox", {
		Text = "",
		PlaceholderText = placeholder,
		ClearTextOnFocus = false,
		FontFace = Fonts.Medium,
		TextSize = 15,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundColor3 = Theme.Item,
		Size = UDim2.new(1, 0, 0, 40),
		LayoutOrder = nextOrder(),
		Parent = page,
	}, {
		corner(8),
		stroke(Theme.Stroke, 1),
		create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
	})
end

local function makeInfo(page)
	return create("TextLabel", {
		Text = "",
		FontFace = Fonts.Medium,
		TextSize = 14,
		TextColor3 = Theme.SubText,
		TextWrapped = true,
		BackgroundColor3 = Theme.Panel,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = nextOrder(),
		Parent = page,
	}, { corner(8) })
end

local function makeButtonRow(page, defs)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = page,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local n = #defs
	for i, def in ipairs(defs) do
		local base = def.color or Theme.Item
		local btn = create("TextButton", {
			Text = def.text,
			FontFace = Fonts.Bold,
			TextSize = 14,
			TextColor3 = Theme.Text,
			BackgroundColor3 = base,
			AutoButtonColor = false,
			Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0),
			LayoutOrder = i,
			Parent = row,
		}, { corner(8) })
		btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.1) }, 0.12) end)
		btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = base }, 0.12) end)
		btn.MouseButton1Click:Connect(def.callback)
	end
end

------------------------------------------------------------
-- بناء الصفحات
------------------------------------------------------------
local visualsPage = addTab("المرئيات", 3)
local spectatePage = addTab("المشاهدة", 3)
local settingsPage = addTab("الإعدادات", 3)

-- صفحة المشاهدة
makeSection(spectatePage, "مشاهدة لاعب")
local nameBox = makeInput(spectatePage, "اكتب اسم اللاعب...")
local spectateStatus = makeInfo(spectatePage)

local function spectateByName()
	local p = findPlayer(nameBox.Text)
	if p then
		startSpectate(p)
	else
		spectateStatus.Text = "ما لقيت لاعب بهذا الاسم"
		spectateStatus.TextColor3 = Color3.fromRGB(235, 90, 90)
	end
end

makeButtonRow(spectatePage, {
	{ text = "مشاهدة", color = Theme.Accent, callback = spectateByName },
	{ text = "إيقاف", color = Color3.fromRGB(150, 45, 45), callback = function() startSpectate(nil) end },
})
makeButtonRow(spectatePage, {
	{ text = "التالي", callback = function() cycleSpectate(1) end },
	{ text = "السابق", callback = function() cycleSpectate(-1) end },
})

nameBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then spectateByName() end
end)

onSpectateChanged = function()
	local t = Spectate.target
	if t then
		spectateStatus.Text = "تشاهد: " .. t.DisplayName .. " (@" .. t.Name .. ")"
		spectateStatus.TextColor3 = Theme.Accent
	else
		spectateStatus.Text = "ما تشاهد أحد حالياً"
		spectateStatus.TextColor3 = Theme.SubText
	end
end
onSpectateChanged()

makeSection(visualsPage, "عام")
makeToggle(visualsPage, "تفعيل ESP", "Enabled", function(on)
	if not on then clearAll() end
end)

makeSection(visualsPage, "العناصر")
makeToggle(visualsPage, "تحديد الجسم", "Highlight")
makeToggle(visualsPage, "الأسماء", "Names")
makeToggle(visualsPage, "المسافة", "Distance")
makeToggle(visualsPage, "شريط الصحة", "Health")
makeToggle(visualsPage, "الخطوط (Tracers)", "Tracers")

makeSection(settingsPage, "الفلترة")
makeToggle(settingsPage, "الفريق فقط", "TeamOnly")
makeSlider(settingsPage, "أقصى مسافة", "MaxDistance", 50, 2000, 50, "%d m")

makeSection(settingsPage, "المظهر")
makeToggle(settingsPage, "استخدام لون الفريق", "UseTeamColor")
makeColorPicker(settingsPage, "لون ESP", "Color", Palette)
makeSlider(settingsPage, "شفافية التعبئة", "FillTransparency", 0, 1, 0.05, "%.2f")

makeSection(settingsPage, "التحكم")
makeKeybind(settingsPage, "زر إظهار القائمة", "ToggleKey")

selectTab(tabs[1])

------------------------------------------------------------
-- السحب، التصغير، والإخفاء
------------------------------------------------------------
local draggingWin, dragStart, startPos = false, nil, nil

header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		draggingWin = true
		dragStart = input.Position
		startPos = main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				draggingWin = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if draggingWin and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

local minimized = false
minimizeBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	minimizeBtn.Text = minimized and "+" or "–"
	tween(main, { Size = UDim2.fromOffset(WIN_W, minimized and HEADER_H or WIN_H) }, 0.25)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or waitingForKey then return end
	if input.KeyCode == Settings.ToggleKey then
		main.Visible = not main.Visible
	end
end)

------------------------------------------------------------
-- حلقة التحديث
------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	updateEsp()
	updateSpectate()
	footer.Text = string.format("ظاهرين: %d  •  إخفاء: %s", visibleCount, Settings.ToggleKey.Name)
end)

-- احتياط: لو سكربت ثاني في لعبتك يقفل الماوس كل فريم، نفكّه بعده طول ما القائمة ظاهرة
RunService:BindToRenderStep("ESPMenuMouse", Enum.RenderPriority.Camera.Value + 1, function()
	if main.Visible then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end)
