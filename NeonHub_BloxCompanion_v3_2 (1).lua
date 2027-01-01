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
		ThemeRegistry.titleLbl.Text = string.format("NEON HUB  |  <font color='%s'>BF v3.2</font>", colorToHex(newAccent))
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
Title.Text = string.format("NEON HUB  |  <font color='%s'>BF v3.2</font>", colorToHex(Theme.Accent))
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
	local kinds = { "ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles",
		"BloomEffect", "BlurEffect", "SunRaysEffect", "DepthOfFieldEffect" }
	local conns, run = {}, 0

	local function isEffect(o)
		for _, k in ipairs(kinds) do
			if o:IsA(k) then return true end
		end
		return false
	end
	local function mute(o)
		if GuardState.lagBoost and isEffect(o) and o.Enabled then
			o:SetAttribute("NeonOff", true)
			o.Enabled = false
		end
	end
	local function restore(o)
		if isEffect(o) and o:GetAttribute("NeonOff") then
			o:SetAttribute("NeonOff", nil)
			o.Enabled = true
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
				table.insert(conns, root.DescendantAdded:Connect(function(o) task.defer(mute, o) end))
			end
		end
		task.spawn(function()
			for _, root in ipairs(roots) do
				for i, o in ipairs(root:GetDescendants()) do
					if myRun ~= run then return end
					if on then mute(o) else restore(o) end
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

-- Man hinh loading
do
	local hidden = { Main, GuardBar, FloatHolder }
	for _, f in ipairs(hidden) do f.Visible = false end

	local box = Instance.new("Frame", ScreenGui)
	box.Name = "Loading"
	box.Size = UDim2.new(0, 260, 0, 86)
	box.Position = UDim2.new(0.5, -130, 0.5, -43)
	box.BackgroundColor3 = Theme.Bg
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 12)
	local st = Instance.new("UIStroke", box)
	st.Color = Theme.Accent
	st.Thickness = 1.3

	local function text(y, size, value)
		local l = Instance.new("TextLabel", box)
		l.Size = UDim2.new(1, 0, 0, 20)
		l.Position = UDim2.new(0, 0, 0, y)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextColor3 = Theme.Text
		l.Text = value
		return l
	end
	text(10, 15, "NEON HUB")
	local percent = text(36, 11, "Dang tai... 0%")

	local bar = Instance.new("Frame", box)
	bar.Size = UDim2.new(1, -30, 0, 8)
	bar.Position = UDim2.new(0, 15, 0, 64)
	bar.BackgroundColor3 = Theme.OffPill
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", bar)
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Theme.Accent
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	task.spawn(function()
		for i = 0, 100, 2 do
			if not box.Parent then return end
			fill.Size = UDim2.new(i / 100, 0, 1, 0)
			percent.Text = "Dang tai... " .. i .. "%"
			task.wait(0.05)
		end
		box:Destroy()
		for _, f in ipairs(hidden) do f.Visible = true end
		notify("Neon Hub", "Da tai xong!")
	end)
end

