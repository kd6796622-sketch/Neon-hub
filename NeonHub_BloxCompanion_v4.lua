local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local GUI_NAME = "NeonHub_BloxCompanion_v3_2"
local INTRO_IMAGE = "" -- (tuy chon) ID anh cua ban, vd "rbxassetid://123456". De trong = intro ve san
-- Neu anh la sprite sheet (nhieu khung hinh ghep lai) thi chinh 4 so duoi, anh thuong de 1, 1
local SHEET_COLS, SHEET_ROWS, SHEET_FPS, SHEET_PIXELS = 1, 1, 12, 1024
local oldGui = PlayerGui:FindFirstChild(GUI_NAME)
if oldGui then oldGui:Destroy() end

local Connections = {}
local function track(conn)
	table.insert(Connections, conn)
	return conn
end

local Theme = {
	Bg      = Color3.fromRGB(14, 15, 22),
	Sidebar = Color3.fromRGB(20, 22, 31),
	Card    = Color3.fromRGB(27, 29, 40),
	Accent  = Color3.fromRGB(0, 212, 255),
	Text    = Color3.fromRGB(240, 244, 255),
	SubText = Color3.fromRGB(150, 160, 180),
	OffPill = Color3.fromRGB(55, 58, 75),
	Stroke  = Color3.fromRGB(46, 50, 68),
}

local ThemeRegistry = {
	strokes  = {},
	scrolls  = {},
	texts    = {},
	fills    = {},
	toggles  = {},
	tabBtns  = {},
	titleLbl = nil,
}

local function tween(obj, props, t)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function colorToHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

local function applyTheme(newAccent)
	Theme.Accent = newAccent
	for _, st in ipairs(ThemeRegistry.strokes) do
		if st and st.Parent then st.Color = newAccent end
	end
	for _, sc in ipairs(ThemeRegistry.scrolls) do
		if sc and sc.Parent then sc.ScrollBarImageColor3 = newAccent end
	end
	for _, tx in ipairs(ThemeRegistry.texts) do
		if tx and tx.Parent then tx.TextColor3 = newAccent end
	end
	for _, fl in ipairs(ThemeRegistry.fills) do
		if fl and fl.Parent then fl.BackgroundColor3 = newAccent end
	end
	for _, tg in ipairs(ThemeRegistry.toggles) do
		if tg.pill and tg.pill.Parent and tg.isOn() then
			tween(tg.pill, { BackgroundColor3 = newAccent }, 0.15)
		end
	end
	for _, tb in ipairs(ThemeRegistry.tabBtns) do
		if tb.btn and tb.btn.Parent and tb.isActive() then
			tween(tb.btn, { TextColor3 = newAccent }, 0.15)
		end
	end
	if ThemeRegistry.titleLbl and ThemeRegistry.titleLbl.Parent then
		ThemeRegistry.titleLbl.Text = string.format("NEON HUB  |  <font color='%s'>BF v4</font>", colorToHex(newAccent))
	end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

ScreenGui.Destroying:Connect(function()
	for _, c in ipairs(Connections) do
		if c and c.Connected then c:Disconnect() end
	end
	table.clear(Connections)
end)

-- Notification System
local NotifHolder = Instance.new("Frame")
NotifHolder.Size = UDim2.new(0, 240, 1, -20)
NotifHolder.Position = UDim2.new(1, -252, 0, 10)
NotifHolder.BackgroundTransparency = 1
NotifHolder.Parent = ScreenGui

local NotifLayout = Instance.new("UIListLayout", NotifHolder)
NotifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
NotifLayout.Padding = UDim.new(0, 6)

local function notify(title, msg)
	if not ScreenGui.Parent then return end
	local box = Instance.new("Frame", NotifHolder)
	box.Size = UDim2.new(1, 0, 0, 54)
	box.BackgroundColor3 = Theme.Sidebar
	box.BackgroundTransparency = 0.06
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", box)
	st.Color = Theme.Accent
	st.Thickness = 1
	table.insert(ThemeRegistry.strokes, st)

	local t = Instance.new("TextLabel", box)
	t.Size = UDim2.new(1, -16, 0, 18)
	t.Position = UDim2.new(0, 10, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = title
	t.TextColor3 = Theme.Accent
	t.Font = Enum.Font.GothamBold
	t.TextSize = 12
	t.TextXAlignment = Enum.TextXAlignment.Left
	table.insert(ThemeRegistry.texts, t)

	local m = Instance.new("TextLabel", box)
	m.Size = UDim2.new(1, -16, 0, 24)
	m.Position = UDim2.new(0, 10, 0, 24)
	m.BackgroundTransparency = 1
	m.Text = msg
	m.TextColor3 = Theme.Text
	m.Font = Enum.Font.Gotham
	m.TextSize = 11
	m.TextXAlignment = Enum.TextXAlignment.Left
	m.TextWrapped = true

	task.delay(2.8, function()
		if box and box.Parent then
			tween(box, { BackgroundTransparency = 1 }, 0.25)
			tween(t, { TextTransparency = 1 }, 0.25)
			tween(m, { TextTransparency = 1 }, 0.25)
			task.wait(0.28)
			if box and box.Parent then box:Destroy() end
		end
	end)
end

-- State flags de AI Guard tu dong giu on dinh
local GuardState = {
	autoHeal    = true,
	noShadows   = false,
	noFog       = false,
	fullbright  = false,
	targetFov   = math.floor(Camera.FieldOfView),
	fovLock     = false,
	healedCount = 0,
}

-- AI Guard Bar: dat ngay o giua tren man hinh
local GuardBar = Instance.new("Frame", ScreenGui)
GuardBar.Name = "SmartAIGuardBar"
GuardBar.Size = UDim2.new(0, 330, 0, 32)
GuardBar.Position = UDim2.new(0.5, -165, 0, 8)
GuardBar.BackgroundColor3 = Theme.Sidebar
GuardBar.BackgroundTransparency = 0.05
Instance.new("UICorner", GuardBar).CornerRadius = UDim.new(0, 10)
local guardStroke = Instance.new("UIStroke", GuardBar)
guardStroke.Color = Theme.Accent
guardStroke.Thickness = 1.3
table.insert(ThemeRegistry.strokes, guardStroke)

local GuardDot = Instance.new("Frame", GuardBar)
GuardDot.Size = UDim2.new(0, 8, 0, 8)
GuardDot.Position = UDim2.new(0, 10, 0.5, -4)
GuardDot.BackgroundColor3 = Color3.fromRGB(0, 230, 130)
Instance.new("UICorner", GuardDot).CornerRadius = UDim.new(1, 0)

local GuardStatus = Instance.new("TextLabel", GuardBar)
GuardStatus.Size = UDim2.new(1, -118, 1, 0)
GuardStatus.Position = UDim2.new(0, 24, 0, 0)
GuardStatus.BackgroundTransparency = 1
GuardStatus.Text = "AI GUARD: OK | Auto-Fix ON"
GuardStatus.TextColor3 = Theme.Text
GuardStatus.Font = Enum.Font.GothamBold
GuardStatus.TextSize = 11
GuardStatus.TextXAlignment = Enum.TextXAlignment.Left

local GuardFixBtn = Instance.new("TextButton", GuardBar)
GuardFixBtn.Size = UDim2.new(0, 56, 0, 22)
GuardFixBtn.Position = UDim2.new(1, -92, 0.5, -11)
GuardFixBtn.BackgroundColor3 = Theme.Card
GuardFixBtn.Text = "Fix"
GuardFixBtn.TextColor3 = Theme.Accent
GuardFixBtn.Font = Enum.Font.GothamBold
GuardFixBtn.TextSize = 11
Instance.new("UICorner", GuardFixBtn).CornerRadius = UDim.new(0, 6)
table.insert(ThemeRegistry.texts, GuardFixBtn)

local GuardToggleHubBtn = Instance.new("TextButton", GuardBar)
GuardToggleHubBtn.Size = UDim2.new(0, 28, 0, 22)
GuardToggleHubBtn.Position = UDim2.new(1, -32, 0.5, -11)
GuardToggleHubBtn.BackgroundColor3 = Theme.Card
GuardToggleHubBtn.Text = "UI"
GuardToggleHubBtn.TextColor3 = Theme.SubText
GuardToggleHubBtn.Font = Enum.Font.GothamBold
GuardToggleHubBtn.TextSize = 10
Instance.new("UICorner", GuardToggleHubBtn).CornerRadius = UDim.new(0, 6)

-- Keo tha GuardBar
local gbDrag, gbStart, gbOrigin
track(GuardBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		gbDrag, gbStart, gbOrigin = true, input.Position, GuardBar.Position
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if gbDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - gbStart
		GuardBar.Position = UDim2.new(gbOrigin.X.Scale, gbOrigin.X.Offset + d.X, gbOrigin.Y.Scale, gbOrigin.Y.Offset + d.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		gbDrag = false
	end
end))

-- Floating TikTok-style Avatar
local FloatHolder = Instance.new("Frame", ScreenGui)
FloatHolder.Size = UDim2.new(0, 50, 0, 50)
FloatHolder.Position = UDim2.new(0, 14, 0.22, 0)
FloatHolder.BackgroundColor3 = Theme.Sidebar
Instance.new("UICorner", FloatHolder).CornerRadius = UDim.new(0, 12)

local fStroke = Instance.new("UIStroke", FloatHolder)
fStroke.Color = Theme.Accent
fStroke.Thickness = 1.6
table.insert(ThemeRegistry.strokes, fStroke)

local AvatarImg = Instance.new("ImageLabel", FloatHolder)
AvatarImg.Size = UDim2.new(1, -4, 1, -4)
AvatarImg.Position = UDim2.new(0, 2, 0, 2)
AvatarImg.BackgroundTransparency = 1
AvatarImg.ScaleType = Enum.ScaleType.Crop
Instance.new("UICorner", AvatarImg).CornerRadius = UDim.new(0, 10)

local FallbackBadge = Instance.new("TextLabel", FloatHolder)
FallbackBadge.Size = UDim2.new(1, 0, 1, 0)
FallbackBadge.BackgroundTransparency = 1
FallbackBadge.Text = "BF"
FallbackBadge.TextColor3 = Theme.Accent
FallbackBadge.Font = Enum.Font.GothamBlack
FallbackBadge.TextSize = 16
FallbackBadge.Visible = false
table.insert(ThemeRegistry.texts, FallbackBadge)

local FloatBtn = Instance.new("TextButton", FloatHolder)
FloatBtn.Size = UDim2.new(1, 0, 1, 0)
FloatBtn.BackgroundTransparency = 1
FloatBtn.Text = ""

local function setAvatarImage(url)
	local ok = pcall(function() AvatarImg.Image = url end)
	if ok and url and url ~= "" then
		AvatarImg.Visible = true
		FallbackBadge.Visible = false
	else
		AvatarImg.Visible = false
		FallbackBadge.Visible = true
	end
end

local function loadHeadShot(silent)
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and content and content ~= "" and ScreenGui.Parent then
			setAvatarImage(content)
			if not silent then notify("Avatar", "Da khoi phuc anh HeadShot") end
		else
			AvatarImg.Visible = false
			FallbackBadge.Visible = true
			if not silent then notify("Avatar", "Khong tai duoc anh, dung huy hieu") end
		end
	end)
end
loadHeadShot(true)

-- Main Window
local Main = Instance.new("Frame", ScreenGui)
Main.Size = UDim2.new(0, 520, 0, 340)
Main.Position = UDim2.new(0.5, -260, 0.5, -170)
Main.BackgroundColor3 = Theme.Bg
Main.ClipsDescendants = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local ms = Instance.new("UIStroke", Main)
ms.Color = Theme.Stroke
ms.Thickness = 1.3

local TopBar = Instance.new("Frame", Main)
TopBar.Size = UDim2.new(1, 0, 0, 40)
TopBar.BackgroundColor3 = Theme.Sidebar
TopBar.BorderSizePixel = 0

local Title = Instance.new("TextLabel", TopBar)
Title.Size = UDim2.new(0, 320, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.RichText = true
Title.Text = string.format("NEON HUB  |  <font color='%s'>BF v4</font>", colorToHex(Theme.Accent))
Title.TextColor3 = Theme.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
ThemeRegistry.titleLbl = Title

local MinBtn = Instance.new("TextButton", TopBar)
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -66, 0, 6)
MinBtn.BackgroundColor3 = Theme.Card
MinBtn.Text = "-"
MinBtn.TextColor3 = Theme.SubText
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local DestroyBtn = Instance.new("TextButton", TopBar)
DestroyBtn.Size = UDim2.new(0, 28, 0, 28)
DestroyBtn.Position = UDim2.new(1, -34, 0, 6)
DestroyBtn.BackgroundColor3 = Color3.fromRGB(65, 30, 38)
DestroyBtn.Text = "X"
DestroyBtn.TextColor3 = Color3.fromRGB(255, 110, 125)
DestroyBtn.Font = Enum.Font.GothamBold
DestroyBtn.TextSize = 12
Instance.new("UICorner", DestroyBtn).CornerRadius = UDim.new(0, 6)

-- Dragging Avatar & Main
local avDrag, avMoved, avStart, avOrigin
track(FloatBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		avDrag, avMoved, avStart, avOrigin = true, false, input.Position, FloatHolder.Position
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if avDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - avStart
		if d.Magnitude > 6 then avMoved = true end
		FloatHolder.Position = UDim2.new(avOrigin.X.Scale, avOrigin.X.Offset + d.X, avOrigin.Y.Scale, avOrigin.Y.Offset + d.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if avDrag and not avMoved then Main.Visible = not Main.Visible end
		avDrag = false
	end
end))

local dragging, dragStart, startPos
track(TopBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, input.Position, Main.Position
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

track(MinBtn.MouseButton1Click:Connect(function() Main.Visible = false end))
track(GuardToggleHubBtn.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end))
track(DestroyBtn.MouseButton1Click:Connect(function() ScreenGui:Destroy() end))

-- Sidebar & Pages
local Sidebar = Instance.new("Frame", Main)
Sidebar.Size = UDim2.new(0, 140, 1, -40)
Sidebar.Position = UDim2.new(0, 0, 0, 40)
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.BorderSizePixel = 0

local SideLayout = Instance.new("UIListLayout", Sidebar)
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
SideLayout.Padding = UDim.new(0, 5)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
local SidePad = Instance.new("UIPadding", Sidebar)
SidePad.PaddingTop = UDim.new(0, 8)

local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -152, 1, -52)
Content.Position = UDim2.new(0, 146, 0, 46)
Content.BackgroundTransparency = 1

local Tabs, TabBtns = {}, {}
local ActiveTabName = nil

local function createTab(name, icon)
	local btn = Instance.new("TextButton", Sidebar)
	btn.Size = UDim2.new(1, -16, 0, 31)
	btn.BackgroundColor3 = Theme.Card
	btn.BackgroundTransparency = 1
	btn.Text = "  " .. icon .. "  " .. name
	btn.TextColor3 = Theme.SubText
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 11.5
	btn.TextXAlignment = Enum.TextXAlignment.Left
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	local page = Instance.new("ScrollingFrame", Content)
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = Theme.Accent
	page.Visible = false
	table.insert(ThemeRegistry.scrolls, page)

	local list = Instance.new("UIListLayout", page)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 7)
	track(list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 12)
	end))

	Tabs[name] = page
	TabBtns[name] = btn
	table.insert(ThemeRegistry.tabBtns, { btn = btn, isActive = function() return ActiveTabName == name end })

	track(btn.MouseButton1Click:Connect(function()
		ActiveTabName = name
		for k, p in pairs(Tabs) do p.Visible = (k == name) end
		for k, b in pairs(TabBtns) do
			tween(b, {
				BackgroundTransparency = (k == name) and 0 or 1,
				TextColor3 = (k == name) and Theme.Accent or Theme.SubText
			})
		end
	end))
	return page
end

local function addLabel(parent, text)
	local lbl = Instance.new("TextLabel", parent)
	lbl.Size = UDim2.new(1, -8, 0, 28)
	lbl.BackgroundColor3 = Theme.Card
	lbl.Text = "  " .. text
	lbl.TextColor3 = Theme.Text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 7)
	return lbl
end

local function addButton(parent, text, cb)
	local btn = Instance.new("TextButton", parent)
	btn.Size = UDim2.new(1, -8, 0, 32)
	btn.BackgroundColor3 = Theme.Card
	btn.Text = text
	btn.TextColor3 = Theme.Text
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11.5
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	local st = Instance.new("UIStroke", btn)
	st.Color = Theme.Stroke
	track(btn.MouseButton1Click:Connect(function()
		tween(btn, { BackgroundColor3 = Theme.Accent, TextColor3 = Theme.Bg }, 0.1)
		task.delay(0.12, function()
			if btn and btn.Parent then
				tween(btn, { BackgroundColor3 = Theme.Card, TextColor3 = Theme.Text }, 0.14)
			end
		end)
		pcall(cb)
	end))
	return btn
end

local function addToggle(parent, text, default, cb)
	local state = default or false
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Theme.Card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -56, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Theme.Text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local pill = Instance.new("TextButton", row)
	pill.Size = UDim2.new(0, 38, 0, 20)
	pill.Position = UDim2.new(1, -46, 0.5, -10)
	pill.Text = ""
	pill.BackgroundColor3 = state and Theme.Accent or Theme.OffPill
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame", pill)
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	table.insert(ThemeRegistry.toggles, { pill = pill, isOn = function() return state end })

	track(pill.MouseButton1Click:Connect(function()
		state = not state
		tween(pill, { BackgroundColor3 = state and Theme.Accent or Theme.OffPill })
		tween(knob, { Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7) })
		pcall(cb, state)
	end))
end

local function addSlider(parent, text, minVal, maxVal, defaultVal, cb)
	local val = defaultVal
	local box = Instance.new("Frame", parent)
	box.Size = UDim2.new(1, -8, 0, 46)
	box.BackgroundColor3 = Theme.Card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel", box)
	lbl.Size = UDim2.new(1, -20, 0, 20)
	lbl.Position = UDim2.new(0, 10, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = text .. ": " .. tostring(val)
	lbl.TextColor3 = Theme.Text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11.5
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local bar = Instance.new("Frame", box)
	bar.Size = UDim2.new(1, -20, 0, 6)
	bar.Position = UDim2.new(0, 10, 0, 30)
	bar.BackgroundColor3 = Theme.OffPill
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local pct = math.clamp((val - minVal) / (maxVal - minVal), 0, 1)
	local fill = Instance.new("Frame", bar)
	fill.Size = UDim2.new(pct, 0, 1, 0)
	fill.BackgroundColor3 = Theme.Accent
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	table.insert(ThemeRegistry.fills, fill)

	local sliding = false
	local function updateFromX(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
		val = math.floor(minVal + (maxVal - minVal) * rel + 0.5)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = text .. ": " .. tostring(val)
		pcall(cb, val)
	end

	track(bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			updateFromX(input.Position.X)
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			parent.ScrollingEnabled = false
			updateFromX(input.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = false
			parent.ScrollingEnabled = true
		end
	end))
end

-- Visual settings (luu gia tri goc de khoi phuc)
local saved = {}
local originalFov = Camera.FieldOfView
local fovTouched = false

local function applyVisuals()
	local fixed = 0
	local function set(on, obj, prop, value)
		local s = saved[obj]
		if on then
			if not s then s = {}; saved[obj] = s end
			if s[prop] == nil then s[prop] = obj[prop] end
			if obj[prop] ~= value then
				obj[prop] = value
				fixed = fixed + 1
			end
		elseif s and s[prop] ~= nil then
			obj[prop] = s[prop]
			s[prop] = nil
		end
	end

	set(GuardState.noShadows or GuardState.lagBoost, Lighting, "GlobalShadows", false)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		set(GuardState.lagBoost, terrain, "WaterWaveSize", 0)
		set(GuardState.lagBoost, terrain, "WaterWaveSpeed", 0)
		set(GuardState.lagBoost, terrain, "WaterReflectance", 0)
	end
	set(GuardState.noFog, Lighting, "FogEnd", 1000000)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then set(GuardState.noFog, atm, "Density", 0) end
	local bright = Color3.fromRGB(178, 178, 178)
	set(GuardState.fullbright, Lighting, "Brightness", 2)
	set(GuardState.fullbright, Lighting, "Ambient", bright)
	set(GuardState.fullbright, Lighting, "OutdoorAmbient", bright)
	set(GuardState.fullbright, Lighting, "ClockTime", 14)
	local cam = workspace.CurrentCamera
	if cam then set(GuardState.fovLock, cam, "FieldOfView", GuardState.targetFov) end
	return fixed
end

ScreenGui.Destroying:Connect(function()
	for obj, props in pairs(saved) do
		for prop, value in pairs(props) do
			pcall(function() obj[prop] = value end)
		end
	end
	if fovTouched and workspace.CurrentCamera then
		workspace.CurrentCamera.FieldOfView = originalFov
	end
end)

-- Tabs
local homeTab = createTab("Home", "🏠")
local visualTab = createTab("Visual", "👁")
local settingsTab = createTab("Settings", "⚙")

addLabel(homeTab, "Xin chao, " .. LP.DisplayName)
local fpsLbl = addLabel(homeTab, "FPS: ...")
local pingLbl = addLabel(homeTab, "Ping: ...")
local fixLbl = addLabel(homeTab, "Da tu sua: 0")

addToggle(visualTab, "Tat bong (No Shadows)", false, function(v)
	GuardState.noShadows = v
	applyVisuals()
end)
addToggle(visualTab, "Xoa suong mu (No Fog)", false, function(v)
	GuardState.noFog = v
	applyVisuals()
end)
addToggle(visualTab, "Fullbright", false, function(v)
	GuardState.fullbright = v
	applyVisuals()
end)
addSlider(visualTab, "FOV", 40, 120, math.clamp(GuardState.targetFov, 40, 120), function(v)
	GuardState.targetFov = v
	fovTouched = true
	if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = v end
end)
addToggle(visualTab, "Khoa FOV", false, function(v)
	GuardState.fovLock = v
	applyVisuals()
end)

local function updateGuard()
	GuardStatus.Text = "AI GUARD: OK | Auto-Fix " .. (GuardState.autoHeal and "ON" or "OFF")
	GuardDot.BackgroundColor3 = GuardState.autoHeal and Color3.fromRGB(0, 230, 130) or Color3.fromRGB(255, 180, 60)
end

addToggle(settingsTab, "Auto-Fix (AI Guard)", true, function(v)
	GuardState.autoHeal = v
	updateGuard()
end)
local colors = {
	{ "Cyan",  Color3.fromRGB(0, 212, 255) },
	{ "Hong",  Color3.fromRGB(255, 90, 180) },
	{ "Xanh la", Color3.fromRGB(0, 230, 130) },
	{ "Vang",  Color3.fromRGB(255, 196, 60) },
}
for _, c in ipairs(colors) do
	addButton(settingsTab, "Mau: " .. c[1], function() applyTheme(c[2]) end)
end
addButton(settingsTab, "Tai lai avatar", function() loadHeadShot(false) end)

ActiveTabName = "Home"
Tabs.Home.Visible = true
TabBtns.Home.BackgroundTransparency = 0
TabBtns.Home.TextColor3 = Theme.Accent

-- Tu thu nho cua so tren man hinh be
local mainScale = Instance.new("UIScale", Main)
local function fitMain()
	local cam = workspace.CurrentCamera
	local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = 1
	if view.X > 100 then
		s = math.min(1, (view.X - 20) / 520, (view.Y - 60) / 340)
	end
	mainScale.Scale = s
	mainScale:SetAttribute("Fit", s)
	Main.Position = UDim2.new(0.5, -260 * s, 0.5, -170 * s)
end
fitMain()

track(GuardFixBtn.MouseButton1Click:Connect(function()
	pcall(applyVisuals)
	GuardBar.Position = UDim2.new(0.5, -165, 0, 8)
	FloatHolder.Position = UDim2.new(0, 14, 0.22, 0)
	fitMain()
	Main.Visible = true
	loadHeadShot(true)
	notify("AI Guard", "Da ap dung lai cai dat va dat lai vi tri UI")
end))

-- Vong lap cap nhat
local frames = 0
track(RunService.RenderStepped:Connect(function() frames = frames + 1 end))

task.spawn(function()
	while ScreenGui.Parent do
		local dt = task.wait(1)
		if not ScreenGui.Parent then break end

		if GuardState.autoHeal then
			local ok, n = pcall(applyVisuals)
			if ok then GuardState.healedCount = GuardState.healedCount + n end
		end

		fpsLbl.Text = "  FPS: " .. math.floor(frames / dt + 0.5)
		frames = 0
		local ok, ping = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		pingLbl.Text = "  Ping: " .. (ok and (math.floor(ping + 0.5) .. " ms") or "N/A")
		fixLbl.Text = "  Da tu sua: " .. GuardState.healedCount

		-- Don cac phan tu thong bao da xoa
		for _, key in ipairs({ "strokes", "texts" }) do
			local list = ThemeRegistry[key]
			for i = #list, 1, -1 do
				if not list[i].Parent then table.remove(list, i) end
			end
		end
	end
end)

-- Tab Blox Fruits: chi doc chi so cua chinh ban
local bfTab = createTab("Blox Fruits", "🍎")
local lvLbl = addLabel(bfTab, "Level: N/A")
local beliLbl = addLabel(bfTab, "Beli: N/A")
local fragLbl = addLabel(bfTab, "Fragments: N/A")
local fruitLbl = addLabel(bfTab, "Trai ac quy: N/A")
local timeLbl = addLabel(bfTab, "Thoi gian choi: 00:00:00")
local lvGainLbl = addLabel(bfTab, "Level tang: N/A")
local beliGainLbl = addLabel(bfTab, "Beli thay doi: N/A")

local function readData(name)
	local data = LP:FindFirstChild("Data")
	local v = data and data:FindFirstChild(name)
	if v and v:IsA("ValueBase") then return v.Value end
	return nil
end

local function comma(n)
	local sign = n < 0 and "-" or ""
	local str = tostring(math.floor(math.abs(n)))
	str = str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. str
end

local startTime, startLv, startBeli = os.time(), nil, nil

local function refreshBF()
	local lv, beli, frag = readData("Level"), readData("Beli"), readData("Fragments")
	local fruit = readData("DevilFruit")
	local elapsed = os.time() - startTime
	startLv = startLv or lv
	startBeli = startBeli or beli

	lvLbl.Text = "  Level: " .. (lv and comma(lv) or "N/A")
	beliLbl.Text = "  Beli: " .. (beli and comma(beli) or "N/A")
	fragLbl.Text = "  Fragments: " .. (frag and comma(frag) or "N/A")
	fruitLbl.Text = "  Trai ac quy: " .. (fruit == nil and "N/A" or (fruit == "" and "Chua co" or tostring(fruit)))
	timeLbl.Text = string.format("  Thoi gian choi: %02d:%02d:%02d",
		math.floor(elapsed / 3600), math.floor(elapsed / 60) % 60, elapsed % 60)

	local hours = math.max(elapsed, 60) / 3600
	if lv then
		local gain = lv - startLv
		lvGainLbl.Text = "  Level tang: " .. comma(gain) .. " (" .. comma(gain / hours) .. "/gio)"
	end
	if beli then
		local gain = beli - startBeli
		beliGainLbl.Text = "  Beli thay doi: " .. comma(gain) .. " (" .. comma(gain / hours) .. "/gio)"
	end
end

addButton(bfTab, "Dat lai phien", function()
	startTime, startLv, startBeli = os.time(), nil, nil
	refreshBF()
end)

task.spawn(function()
	while ScreenGui.Parent do
		pcall(refreshBF)
		task.wait(1)
	end
end)

-- Muc tieu level (uoc tinh thoi gian)
do
	local goalBox = Instance.new("TextBox", bfTab)
	goalBox.Size = UDim2.new(1, -8, 0, 32)
	goalBox.BackgroundColor3 = Theme.Card
	goalBox.Text = ""
	goalBox.PlaceholderText = "Bam de nhap level muc tieu"
	goalBox.PlaceholderColor3 = Theme.SubText
	goalBox.TextColor3 = Theme.Text
	goalBox.Font = Enum.Font.GothamMedium
	goalBox.TextSize = 11.5
	goalBox.ClearTextOnFocus = false
	Instance.new("UICorner", goalBox).CornerRadius = UDim.new(0, 7)
	local goalLbl = addLabel(bfTab, "Muc tieu: chua dat")
	local reached = false

	track(goalBox:GetPropertyChangedSignal("Text"):Connect(function()
		reached = false
	end))

	task.spawn(function()
		while ScreenGui.Parent do
			local goal, lv = tonumber(goalBox.Text), readData("Level")
			if not goal then
				goalLbl.Text = "  Muc tieu: chua dat"
			elseif not lv then
				goalLbl.Text = "  Muc tieu: N/A"
			elseif lv >= goal then
				goalLbl.Text = "  Da dat muc tieu!"
				if not reached and not goalBox:IsFocused() then
					reached = true
					notify("Muc tieu", "Ban da dat level " .. comma(lv))
				end
			else
				local gained = startLv and (lv - startLv) or 0
				local text = "dang tinh..."
				if gained > 0 then
					local secs = (goal - lv) * (os.time() - startTime) / gained
					text = string.format("~%d gio %d phut", math.floor(secs / 3600), math.floor(secs / 60) % 60)
				end
				goalLbl.Text = "  Con " .. comma(goal - lv) .. " level: " .. text
			end
			task.wait(1)
		end
	end)
end

-- Giam lag: tat hieu ung hat, khoi, lua, blur, bloom
do
	local kinds = { "ParticleEmitter", "Trail", "Beam", "Smoke", "Fire", "Sparkles",
		"PointLight", "SpotLight", "SurfaceLight",
		"BloomEffect", "BlurEffect", "SunRaysEffect", "DepthOfFieldEffect" }
	local conns, run = {}, 0

	local function isEffect(o)
		for _, k in ipairs(kinds) do
			if o:IsA(k) then return true end
		end
		return false
	end
	local function inCharacter(o)
		local m = o:FindFirstAncestorWhichIsA("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then return true end
			m = m:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end

	local function mute(o)
		if not GuardState.lagBoost then return end
		if o:IsA("Explosion") then
			o.Visible = false
		elseif o:IsA("BasePart") then
			-- khoi phat sang cua chieu: Neon/ForceField, khong va cham, khong thuoc nhan vat
			if not o.CanCollide and (o.Material == Enum.Material.Neon or o.Material == Enum.Material.ForceField)
				and not inCharacter(o) then
				o:SetAttribute("NeonHidden", true)
				o.LocalTransparencyModifier = 1
			end
		elseif isEffect(o) then
			if o:IsA("ParticleEmitter") then
				-- Lifetime = 0 chan duoc ca hat ban ra bang Emit()
				if o:GetAttribute("NeonLife") == nil then o:SetAttribute("NeonLife", o.Lifetime) end
				o.Lifetime = NumberRange.new(0)
			elseif o:IsA("Trail") or o:IsA("Beam") then
				if o:GetAttribute("NeonAlpha") == nil then o:SetAttribute("NeonAlpha", o.Transparency) end
				o.Transparency = NumberSequence.new(1)
			end
			if o.Enabled then
				o:SetAttribute("NeonOff", true)
				o.Enabled = false
			end
		end
	end

	local function restore(o)
		if o:IsA("BasePart") then
			if o:GetAttribute("NeonHidden") then
				o:SetAttribute("NeonHidden", nil)
				o.LocalTransparencyModifier = 0
			end
		elseif isEffect(o) then
			local life, alpha = o:GetAttribute("NeonLife"), o:GetAttribute("NeonAlpha")
			if life then o.Lifetime = life; o:SetAttribute("NeonLife", nil) end
			if alpha then o.Transparency = alpha; o:SetAttribute("NeonAlpha", nil) end
			if o:GetAttribute("NeonOff") then
				o:SetAttribute("NeonOff", nil)
				o.Enabled = true
			end
		end
	end

	local function switch(on)
		GuardState.lagBoost = on
		run = run + 1
		local myRun = run
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		local roots = { workspace, Lighting }
		if on then
			for _, root in ipairs(roots) do
				table.insert(conns, root.DescendantAdded:Connect(function(o)
					pcall(mute, o)
					task.defer(pcall, mute, o)
				end))
			end
		end
		task.spawn(function()
			for _, root in ipairs(roots) do
				for i, o in ipairs(root:GetDescendants()) do
					if myRun ~= run then return end
					pcall(on and mute or restore, o)
					if i % 2000 == 0 then task.wait() end
				end
			end
		end)
	end

	addToggle(visualTab, "Giam lag (FPS Boost)", false, function(v)
		switch(v)
		applyVisuals()
	end)

	ScreenGui.Destroying:Connect(function()
		if GuardState.lagBoost then switch(false) end
	end)
end

-- Sieu muot: bo vat lieu va anh dan, khong xoa doi tuong, khong dung vao nhan vat/quai
do
	local active = false

	local function inCharacter(o)
		local m = o:FindFirstAncestorWhichIsA("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then return true end
			m = m:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end

	local function strip(o)
		if o:IsA("Terrain") or inCharacter(o) then return end
		if o:IsA("BasePart") then
			o.Material = Enum.Material.SmoothPlastic
			o.Reflectance = 0
			o.CastShadow = false
			if o:IsA("MeshPart") then o.TextureID = "" end
		elseif o:IsA("SpecialMesh") then
			o.TextureId = ""
		elseif o:IsA("Decal") then
			o.Transparency = 1
		end
	end

	addButton(visualTab, "Sieu muot (tat: vao lai game)", function()
		if active then return end
		active = true
		track(workspace.DescendantAdded:Connect(function(o) task.defer(pcall, strip, o) end))
		task.spawn(function()
			for i, o in ipairs(workspace:GetDescendants()) do
				pcall(strip, o)
				if i % 1000 == 0 then task.wait() end
			end
			notify("Sieu muot", "Da xong, xem FPS o tab Home")
		end)
	end)
end

-- Tien ich: FPS tren thanh, dong ho, nhac nghi, vao lai game
do
	local showBar, remind, lastBreak, armed = true, false, os.time(), 0
	local clockLbl = addLabel(homeTab, "Gio: --:--")

	addToggle(settingsTab, "Hien FPS/Ping tren thanh", true, function(v)
		showBar = v
		if not v then updateGuard() end
	end)
	addToggle(settingsTab, "Nhac nghi moi 30 phut", false, function(v)
		remind = v
		lastBreak = os.time()
	end)
	addButton(settingsTab, "Vao lai game (bam 2 lan)", function()
		if os.time() - armed <= 3 then
			game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
		else
			armed = os.time()
			notify("Vao lai game", "Bam lan nua de xac nhan")
		end
	end)

	task.spawn(function()
		while ScreenGui.Parent do
			clockLbl.Text = "  Gio: " .. os.date("%H:%M")
			if showBar then
				GuardStatus.Text = fpsLbl.Text:match("FPS.*") .. " | " .. pingLbl.Text:match("Ping.*")
			end
			if remind and os.time() - lastBreak >= 1800 then
				lastBreak = os.time()
				notify("Nghi mot chut", "Ban choi 30 phut roi, cho mat va may nghi nhe")
			end
			task.wait(1)
		end
	end)
end

-- ===== HIEU UNG MOI =====
local playIntro -- dinh nghia o phan duoi

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function play(obj, info, goal)
	local tw = TweenService:Create(obj, info, goal)
	tw:Play()
	return tw
end

local white = Color3.new(1, 1, 1)
local black = Color3.new(0, 0, 0)
local purple = Color3.fromRGB(200, 90, 255)
local pink = Color3.fromRGB(255, 150, 200)
local linear, quad, sine = Enum.EasingStyle.Linear, Enum.EasingStyle.Quad, Enum.EasingStyle.Sine
local back = Enum.EasingStyle.Back
local out, inOut = Enum.EasingDirection.Out, Enum.EasingDirection.InOut
local mid = Vector2.new(0.5, 0.5)
local rng = Random.new()

local function corner(o, r)
	make("UICorner", { CornerRadius = r or UDim.new(1, 0) }, o)
	return o
end

-- Canh hoa anh dao roi
local function petals(parent, count, z)
	for _ = 1, count do
		local x = rng:NextNumber(0, 1)
		local p = corner(make("Frame", {
			Size = UDim2.new(0, rng:NextInteger(6, 11), 0, rng:NextInteger(4, 7)),
			Position = UDim2.new(x, 0, -0.08, 0), Rotation = rng:NextInteger(0, 360),
			BackgroundColor3 = pink, BackgroundTransparency = rng:NextNumber(0.2, 0.6),
			BorderSizePixel = 0, ZIndex = z,
		}, parent))
		play(p, TweenInfo.new(rng:NextNumber(2.5, 6), linear, out, -1, false, rng:NextNumber(0, 2)),
			{ Position = UDim2.new(x - rng:NextNumber(0.1, 0.35), 0, 1.08, 0), Rotation = p.Rotation + 360 })
	end
end

do
	local fxTab = createTab("Effects", "✨")

	-- 1. Hoa anh dao trong cua so
	local layer = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 0,
	}, Main)
	petals(layer, 16, 0)
	addToggle(fxTab, "Hoa anh dao roi", true, function(v) layer.Visible = v end)

	-- 2. Theme cau vong
	local rainbow, before = false, Theme.Accent
	addToggle(fxTab, "Theme cau vong (RGB)", false, function(v)
		rainbow = v
		if v then
			before = Theme.Accent
		else
			applyTheme(before)
		end
	end)

	-- 3. Aura quanh nhan vat (chi minh ban thay)
	local auraOn, aura = false, nil
	local function setAura()
		if aura then aura:Destroy(); aura = nil end
		if auraOn and LP.Character then
			aura = make("Highlight", {
				FillColor = Theme.Accent, OutlineColor = Theme.Accent,
				FillTransparency = 0.85, DepthMode = Enum.HighlightDepthMode.Occluded,
			}, LP.Character)
			play(aura, TweenInfo.new(1, sine, inOut, -1, true), { FillTransparency = 0.5 })
		end
	end
	addToggle(fxTab, "Aura neon nhan vat", false, function(v)
		auraOn = v
		setAura()
	end)
	track(LP.CharacterAdded:Connect(function() task.defer(setAura) end))

	-- 4. Tam ngam neon xoay
	local inset = game:GetService("GuiService"):GetGuiInset()
	local cross = make("Frame", {
		AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, -inset.Y / 2),
		Size = UDim2.new(0, 30, 0, 30), BackgroundTransparency = 1, Visible = false,
	}, ScreenGui)
	for i = 0, 3 do
		local a = math.rad(i * 90)
		local arm = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, math.cos(a) * 10, 0.5, math.sin(a) * 10),
			Size = UDim2.new(0, 8, 0, 2), Rotation = i * 90,
			BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, cross)
		table.insert(ThemeRegistry.fills, arm)
	end
	play(cross, TweenInfo.new(3, linear, out, -1), { Rotation = 360 })
	addToggle(fxTab, "Tam ngam neon", false, function(v) cross.Visible = v end)

	addButton(fxTab, "Xem lai intro anime", function()
		if playIntro then playIntro() end
	end)

	task.spawn(function()
		while ScreenGui.Parent do
			if rainbow then applyTheme(Color3.fromHSV((os.clock() * 0.12) % 1, 0.75, 1)) end
			if aura and aura.Parent then
				aura.FillColor, aura.OutlineColor = Theme.Accent, Theme.Accent
			end
			task.wait(0.1)
		end
	end)
	ScreenGui.Destroying:Connect(function()
		rainbow, auraOn = false, false
		if aura then aura:Destroy() end
	end)
end

-- The chao mung co avatar o tab Home
do
	local card = make("Frame", {
		Size = UDim2.new(1, -8, 0, 62), BackgroundColor3 = Theme.Card, LayoutOrder = -1,
	}, homeTab)
	corner(card, UDim.new(0, 10))
	local pic = corner(make("ImageLabel", {
		Size = UDim2.new(0, 46, 0, 46), Position = UDim2.new(0, 8, 0, 8),
		BackgroundColor3 = Theme.Sidebar,
	}, card))
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and pic.Parent then pic.Image = url end
	end)
	local function line(text, y, size, color, font)
		return make("TextLabel", {
			Text = text, Position = UDim2.new(0, 64, 0, y), Size = UDim2.new(1, -72, 0, 18),
			BackgroundTransparency = 1, TextColor3 = color, Font = font, TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card)
	end
	line(LP.DisplayName, 13, 15, Theme.Text, Enum.Font.GothamBlack)
	line("@" .. LP.Name, 32, 11, Theme.SubText, Enum.Font.Gotham)
end

-- ===== GIAO DIEN + INTRO ANIME =====
do
	local function paint(frame, c1, c2, rot)
		frame.BackgroundColor3 = white
		make("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot }, frame)
	end
	local violet, navy = Color3.fromRGB(46, 24, 76), Color3.fromRGB(12, 30, 52)
	paint(Main, Color3.fromRGB(26, 16, 48), Color3.fromRGB(8, 10, 18), 45)
	paint(TopBar, violet, navy, 0)
	paint(Sidebar, Color3.fromRGB(28, 20, 50), Color3.fromRGB(12, 18, 30), 90)
	paint(GuardBar, violet, navy, 0)
	paint(FloatHolder, violet, navy, 45)
	TopBar.BackgroundTransparency = 0.1
	Sidebar.BackgroundTransparency = 0.25

	-- Vien neon chay vong
	ms.Color = Theme.Accent
	ms.Thickness = 1.8
	table.insert(ThemeRegistry.strokes, ms)
	for _, stroke in ipairs({ ms, guardStroke, fStroke }) do
		local g = make("UIGradient", { Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, white),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 40, 130)),
			ColorSequenceKeypoint.new(1, white) }) }, stroke)
		play(g, TweenInfo.new(2.5, linear, out, -1), { Rotation = 360 })
	end
	play(fStroke, TweenInfo.new(0.9, sine, inOut, -1, true), { Thickness = 3.5 })

	-- Hieu ung gon song khi bam nut
	local function ripple(btn)
		btn.ClipsDescendants = true
		track(btn.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local scale = math.max(mainScale.Scale, 0.1)
			local x = (input.Position.X - btn.AbsolutePosition.X) / scale
			local y = (input.Position.Y - btn.AbsolutePosition.Y) / scale
			local dot = corner(make("Frame", {
				AnchorPoint = mid, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 0, 0, 0),
				BackgroundColor3 = white, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			}, btn))
			play(dot, TweenInfo.new(0.45, quad, out), { Size = UDim2.new(0, 260, 0, 260), BackgroundTransparency = 1 })
			task.delay(0.5, function() dot:Destroy() end)
		end))
	end

	for _, page in pairs(Tabs) do
		make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, page)
		for _, card in ipairs(page:GetChildren()) do
			if card:IsA("GuiObject") then
				local st = card:FindFirstChildOfClass("UIStroke") or make("UIStroke", {}, card)
				st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				st.Color = Theme.Accent
				st.Transparency = 0.65
				table.insert(ThemeRegistry.strokes, st)
				card.BackgroundTransparency = 0.15
				if card:IsA("TextButton") then ripple(card) end
			end
		end
		-- Trang truot vao khi doi tab
		track(page:GetPropertyChangedSignal("Visible"):Connect(function()
			if page.Visible then
				page.Position = UDim2.new(0, 30, 0, 0)
				play(page, TweenInfo.new(0.25, quad, out), { Position = UDim2.new(0, 0, 0, 0) })
			end
		end))
	end

	-- Mo cua so co hieu ung bat ra
	track(Main:GetPropertyChangedSignal("Visible"):Connect(function()
		if Main.Visible then
			local fit = mainScale:GetAttribute("Fit") or 1
			mainScale.Scale = fit * 0.85
			play(mainScale, TweenInfo.new(0.3, back, out), { Scale = fit })
		end
	end))

	-- ----- INTRO -----
	local running = false

	playIntro = function()
		if running then return end
		running = true

		local hidden = { Main, GuardBar, FloatHolder }
		local was = {}
		for i, f in ipairs(hidden) do was[i] = f.Visible; f.Visible = false end

		local root = make("TextButton", {
			Size = UDim2.new(1, 0, 1, 120), Position = UDim2.new(0, 0, 0, -60),
			BackgroundColor3 = white, Text = "", AutoButtonColor = false,
			ClipsDescendants = true, ZIndex = 50,
		}, ScreenGui)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 2, 20)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(52, 10, 58)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 3, 18)) }) }, root)

		-- Duong toc do
		for i = 1, 30 do
			local a = math.rad(i * 12 + rng:NextNumber(-4, 4))
			local function at(r) return UDim2.new(0.5, math.cos(a) * r, 0.45, math.sin(a) * r) end
			local l = make("Frame", {
				AnchorPoint = mid, Position = at(150), Rotation = math.deg(a), BorderSizePixel = 0,
				Size = UDim2.new(0, rng:NextInteger(60, 150), 0, rng:NextInteger(1, 3)),
				BackgroundColor3 = (i % 3 == 0) and purple or Theme.Accent,
			}, root)
			make("UIGradient", { Transparency = NumberSequence.new(1, 0.2) }, l)
			play(l, TweenInfo.new(rng:NextNumber(0.35, 0.7), quad, Enum.EasingDirection.In, -1, false,
				rng:NextNumber(0, 0.4)), { Position = at(650) })
		end

		local center = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 360, 0, 350), BackgroundTransparency = 1,
		}, root)
		local cam = workspace.CurrentCamera
		local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
		make("UIScale", { Scale = math.clamp(math.min(view.X / 380, view.Y / 380), 0.5, 1.4) }, center)

		local stage = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0, 120),
			Size = UDim2.new(0, 240, 0, 240), BackgroundTransparency = 1,
		}, center)
		local pop = make("UIScale", { Scale = 2.4 }, stage)
		play(pop, TweenInfo.new(0.7, back, out), { Scale = 1 })

		local function shape(x, y, w, h, color, rot, round, parent)
			local f = make("Frame", {
				AnchorPoint = mid, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, h),
				BackgroundColor3 = color, Rotation = rot or 0, BorderSizePixel = 0,
			}, parent or stage)
			if round then corner(f, UDim.new(0, round)) end
			return f
		end

		if INTRO_IMAGE ~= "" then
			local img = make("ImageLabel", {
				Image = INTRO_IMAGE, Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			}, stage)
			local total = SHEET_COLS * SHEET_ROWS
			if total > 1 then
				local w, h = SHEET_PIXELS / SHEET_COLS, SHEET_PIXELS / SHEET_ROWS
				img.ImageRectSize = Vector2.new(w, h)
				task.spawn(function()
					local n = 0
					while img.Parent do
						img.ImageRectOffset = Vector2.new((n % SHEET_COLS) * w, math.floor(n / SHEET_COLS) * h)
						n = (n + 1) % total
						task.wait(1 / SHEET_FPS)
					end
				end)
			end
		else
			-- Trang do + quang sang
			for i = 3, 1, -1 do
				local glow = shape(120, 105, 150 + i * 28, 150 + i * 28, Color3.fromRGB(255, 50, 90), 0, 999)
				glow.BackgroundTransparency = 0.78 + i * 0.05
				play(glow, TweenInfo.new(0.8, sine, inOut, -1, true, i * 0.15),
					{ Size = UDim2.new(0, 165 + i * 32, 0, 165 + i * 32) })
			end
			paint(shape(120, 105, 150, 150, white, 0, 999), Color3.fromRGB(255, 190, 170), Color3.fromRGB(230, 40, 80), 90)

			-- Kiem si bong dem (nhan vat tu thiet ke)
			local ink = Color3.fromRGB(10, 5, 18)
			local scarf = Color3.fromRGB(235, 30, 70)
			for i = 1, 5 do -- khan bay
				local s = shape(132 + i * 17, 98 - i * 2, 24, 13 - i * 1.5, scarf, -8, 5)
				play(s, TweenInfo.new(0.28, sine, inOut, -1, true, i * 0.07),
					{ Position = UDim2.new(0, 132 + i * 17, 0, 98 - i * 2 + i * 4), Rotation = 14 })
			end
			shape(120, 68, 36, 38, ink, 0, 18) -- dau
			for i, v in ipairs({ { 102, 56, -30 }, { 110, 47, 15 }, { 123, 45, 40 }, { 136, 51, 10 }, { 143, 64, 35 } }) do
				shape(v[1], v[2], 17 - i % 2 * 3, 17 - i % 2 * 3, ink, v[3]) -- toc
			end
			shape(120, 122, 46, 70, ink, 4, 12) -- than
			shape(98, 142, 24, 86, ink, 22, 8) -- ao choang
			shape(144, 142, 28, 86, ink, -24, 8)
			shape(121, 148, 36, 76, ink, -3, 6)
			shape(105, 192, 17, 58, ink, 16, 5) -- chan
			shape(139, 192, 17, 58, ink, -18, 5)
			shape(120, 97, 40, 11, scarf, 5, 5)
			shape(112, 69, 11, 3, Color3.fromRGB(0, 240, 255), 12, 2) -- mat sang
			shape(95, 122, 15, 52, ink, 40, 6) -- tay cam kiem

			local glowBlade = shape(47, 164, 118, 9, Theme.Accent, -32, 5) -- luoi kiem
			glowBlade.BackgroundTransparency = 0.55
			play(glowBlade, TweenInfo.new(0.35, sine, inOut, -1, true), { BackgroundTransparency = 0.85 })
			shape(47, 164, 118, 3, white, -32, 2)
			shape(94, 135, 5, 20, Color3.fromRGB(255, 200, 70), -32, 2)
		end

		petals(root, 28, 1)

		local function word(value, size, y, fromX, delay)
			local l = make("TextLabel", {
				Text = value, Font = Enum.Font.GothamBlack, TextSize = size, TextColor3 = white,
				BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6),
				Position = UDim2.new(fromX, 0, 0, y), ZIndex = 2,
			}, center)
			make("UIStroke", { Color = Color3.fromRGB(40, 5, 60), Thickness = 2 }, l)
			make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(0, 230, 255), pink) }, l)
			task.delay(delay, function()
				play(l, TweenInfo.new(0.45, back, out), { Position = UDim2.new(0, 0, 0, y) })
			end)
		end
		word("NEON HUB", 40, 255, -3, 0.6)
		word("BLOX COMPANION v4", 14, 300, 3, 0.75)

		local bar = corner(make("Frame", {
			Position = UDim2.new(0.5, -130, 0, 334), Size = UDim2.new(0, 260, 0, 5),
			BackgroundColor3 = Theme.OffPill, BorderSizePixel = 0,
		}, center))
		local fill = corner(make("Frame", { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0 }, bar))
		paint(fill, Color3.fromRGB(0, 230, 255), pink, 0)
		play(fill, TweenInfo.new(3.8, linear), { Size = UDim2.new(1, 0, 1, 0) })

		local function slash(y, rot)
			local cut = make("Frame", {
				AnchorPoint = mid, Position = UDim2.new(-0.6, 0, y, 0), Size = UDim2.new(0.9, 0, 0, 8),
				Rotation = rot, BackgroundColor3 = white, BorderSizePixel = 0, ZIndex = 3,
			}, root)
			make("UIGradient", { Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1) }) }, cut)
			play(cut, TweenInfo.new(0.28, linear), { Position = UDim2.new(1.6, 0, y, 0) })
		end

		-- Tia set ngoan ngoeo
		local function bolt(xScale)
			local holder = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, root)
			local size = root.AbsoluteSize
			local a = Vector2.new(size.X * xScale, 0)
			while a.Y < size.Y * 0.7 do
				local b = a + Vector2.new(rng:NextInteger(-40, 40), rng:NextInteger(35, 70))
				local d, m = b - a, (a + b) / 2
				make("Frame", {
					AnchorPoint = mid, Position = UDim2.new(0, m.X, 0, m.Y),
					Size = UDim2.new(0, d.Magnitude + 3, 0, 3), Rotation = math.deg(math.atan2(d.Y, d.X)),
					BackgroundColor3 = Color3.fromRGB(190, 240, 255), BorderSizePixel = 0,
				}, holder)
				a = b
			end
			task.delay(0.12, function() holder:Destroy() end)
		end

		local done = false
		local function finish()
			if done then return end
			done = true
			running = false
			if not ScreenGui.Parent then return end
			root:Destroy()
			local flash = make("Frame", {
				Size = UDim2.new(1, 0, 1, 120), Position = UDim2.new(0, 0, 0, -60),
				BackgroundColor3 = white, BackgroundTransparency = 0.3, ZIndex = 50,
			}, ScreenGui)
			tween(flash, { BackgroundTransparency = 1 }, 0.4)
			task.delay(0.45, function() flash:Destroy() end)
			for i, f in ipairs(hidden) do f.Visible = was[i] end
			notify("Neon Hub v4", "Da tai xong!")
		end
		root.MouseButton1Click:Connect(finish) -- cham de bo qua

		local function shake()
			for _ = 1, 8 do
				if done then return end
				center.Position = UDim2.new(0.5, rng:NextInteger(-9, 9), 0.5, rng:NextInteger(-9, 9))
				task.wait(0.03)
			end
			center.Position = UDim2.new(0.5, 0, 0.5, 0)
		end

		task.spawn(function()
			task.wait(0.9)
			if done then return end
			bolt(0.2); bolt(0.8)
			shake()
			task.wait(0.4)
			if done then return end
			slash(0.4, -18)
			task.wait(0.12)
			slash(0.52, 16)
			shake()
			task.wait(0.7)
			if done then return end
			bolt(0.33); bolt(0.68)
			task.wait(1.4)
			finish()
		end)
	end

	playIntro()
end
