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
	Bg      = Color3.fromRGB(4, 3, 8),
	Sidebar = Color3.fromRGB(15, 10, 22),
	Card    = Color3.fromRGB(28, 18, 40),
	Accent  = Color3.fromRGB(240, 130, 245),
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
	{ "Pha le", Color3.fromRGB(240, 130, 245) },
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

-- ===== SEN PHA LE + HOA XANH =====
local lightPink, magenta = Color3.fromRGB(255, 225, 255), Color3.fromRGB(228, 95, 240)

-- Ve mot vien pha le bang nhieu lat mong. Tra ve danh sach lat
local function crystal(parent, cx, cy, deg, len, width, alpha, z)
	local list, n = {}, 16
	local a = math.rad(deg)
	local dx, dy = math.cos(a), math.sin(a)
	for i = 1, n do
		local u = (i - 0.5) / n -- 0 = goc, 1 = ngon
		local w = width * (u < 0.6 and u / 0.6 or (1 - u) / 0.4)
		local t = (u - 0.5) * len
		local x, y, sx, sy = cx + dx * t, cy + dy * t, len / n + 1, math.max(1, w)
		local f = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.new(0, sx, 0, sy),
			Rotation = deg, BorderSizePixel = 0, BackgroundColor3 = magenta:Lerp(lightPink, u),
			BackgroundTransparency = alpha, ZIndex = z,
		}, parent)
		table.insert(list, { f = f, x = x, y = y, w = sx, h = sy })
	end
	return list
end

-- Doa sen: moi phan tu la mot nhom lat { pieces, fromX, fromY, delay }
local function lotus(parent, k, alpha, z)
	local groups = {}
	local function add(x, y, deg, len, width, fromX, fromY, delay)
		table.insert(groups, {
			pieces = crystal(parent, x * k, y * k, deg, len * k, width * k, alpha, z),
			fromX = fromX * k, fromY = fromY * k, delay = delay,
		})
	end
	local function polar(off, r, len, width, delay)
		local a = math.rad(-90 + off)
		add(math.cos(a) * r, math.sin(a) * r, -90 + off, len, width, off < 0 and -260 or 260, -30, delay)
	end
	add(0, -74, -90, 112, 30, 0, -220, 0.3)
	for _, s in ipairs({ -1, 1 }) do
		polar(28 * s, 66, 92, 23, 0.2)
		polar(54 * s, 70, 92, 23, 0.1)
		polar(76 * s, 66, 78, 19, 0)
		polar(38 * s, 130, 24, 10, 0.4)
		polar(62 * s, 128, 26, 10, 0.5)
		-- day leo hai ben
		local pts = { { 4, 8 }, { 40, 4 }, { 78, 8 }, { 112, 15 }, { 138, 14 }, { 158, 6 } }
		for i = 1, #pts - 1 do
			local x1, y1, x2, y2 = pts[i][1] * s, pts[i][2], pts[i + 1][1] * s, pts[i + 1][2]
			local mx, my = (x1 + x2) / 2, (y1 + y2) / 2
			add(mx, my, math.deg(math.atan2(y2 - y1, x2 - x1)), math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 12, 6, 200 * s, 0, 0.35)
			if i > 1 then -- gai
				local up = (i % 2 == 0) and -1 or 1
				local deg = (s == 1) and 40 * up or 180 - 40 * up
				add(x1 + 8 * s, y1 + 8 * up, deg, 24, 6, 200 * s, 0, 0.45)
			end
		end
	end
	add(0, 38, 90, 46, 15, 0, 180, 0.4)
	return groups
end

-- Hoa 5 canh phat sang; tra ve khung va ham xoay(goc)
local function flower(parent, size, alpha, z)
	local holder = make("Frame", {
		AnchorPoint = mid, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1, ZIndex = z,
	}, parent)
	local blue = Color3.fromRGB(120, 180, 255)
	for i = 1, 4 do
		corner(make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0.5 + i * 0.3, 0, 0.5 + i * 0.3, 0), BorderSizePixel = 0,
			BackgroundColor3 = blue, BackgroundTransparency = math.min(1, 0.86 + i * 0.025 + alpha * 0.1),
		}, holder))
	end
	local leaves = {}
	for i = 1, 5 do
		leaves[i] = corner(make("Frame", {
			AnchorPoint = mid, Size = UDim2.new(0, size * 0.42, 0, size * 0.26), BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromRGB(215, 238, 255), BackgroundTransparency = alpha, ZIndex = 2,
		}, holder))
	end
	local function spin(offset)
		for i, leaf in ipairs(leaves) do
			local deg = offset + i * 72
			local a = math.rad(deg)
			leaf.Position = UDim2.new(0.5, math.cos(a) * size * 0.27, 0.5, math.sin(a) * size * 0.27)
			leaf.Rotation = deg
		end
	end
	spin(0)
	return holder, spin
end

-- Hat sang hong va hoa xanh nho troi len
local function petals(parent, count, z)
	for i = 1, count do
		local x = rng:NextNumber(0.02, 0.98)
		local p
		if i % 5 == 0 then
			p = flower(parent, rng:NextInteger(9, 15), 0.3, z)
		else
			local d = rng:NextInteger(2, 5)
			p = corner(make("Frame", {
				Size = UDim2.new(0, d, 0, d), BackgroundColor3 = magenta:Lerp(lightPink, rng:NextNumber()),
				BackgroundTransparency = rng:NextNumber(0.1, 0.6), BorderSizePixel = 0, ZIndex = z,
			}, parent))
		end
		p.Position = UDim2.new(x, 0, 1.08, 0)
		play(p, TweenInfo.new(rng:NextNumber(3, 7), linear, out, -1, false, rng:NextNumber(0, 3)),
			{ Position = UDim2.new(x + rng:NextNumber(-0.1, 0.1), 0, -0.08, 0) })
	end
end

do
	local fxTab = createTab("Effects", "✨")

	-- 1. Hoa anh dao trong cua so
	local layer = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 0,
	}, Main)
	lotus(layer, 0.8, 0.9, 0) -- hinh chim mo phia sau
	petals(layer, 20, 0)
	addToggle(fxTab, "Hat sang + hoa pha le", true, function(v) layer.Visible = v end)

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

-- Hoa xanh xoay tren thanh tieu de
do
	local holder, spin = flower(TopBar, 18, 0, 2)
	holder.Position = UDim2.new(1, -90, 0.5, 0)
	track(RunService.RenderStepped:Connect(function()
		if Main.Visible then spin(os.clock() * 70) end
	end))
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
	local violet, navy = Color3.fromRGB(48, 16, 58), Color3.fromRGB(8, 10, 24)
	paint(Main, Color3.fromRGB(16, 7, 24), Color3.fromRGB(0, 0, 0), 60)
	paint(TopBar, violet, navy, 0)
	paint(Sidebar, Color3.fromRGB(28, 12, 38), Color3.fromRGB(4, 3, 10), 90)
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
			BackgroundColor3 = black, Text = "", AutoButtonColor = false,
			ClipsDescendants = true, ZIndex = 50,
		}, ScreenGui)

		local center = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 360, 0, 300), BackgroundTransparency = 1,
		}, root)
		local cam = workspace.CurrentCamera
		local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
		make("UIScale", { Scale = math.clamp(math.min(view.X / 400, view.Y / 340), 0.5, 1.5) }, center)

		local stage = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1,
		}, center)

		local done = false
		local spinConn
		local function finish()
			if done then return end
			done = true
			running = false
			if spinConn then spinConn:Disconnect() end
			if not ScreenGui.Parent then return end
			root:Destroy()
			for i, f in ipairs(hidden) do f.Visible = was[i] end
			notify("Neon Hub v4", "Da tai xong!")
		end
		root.MouseButton1Click:Connect(finish) -- cham de bo qua

		-- Tia sang bung ra
		local function burst(count)
			for _ = 1, count do
				local a = rng:NextNumber(0, math.pi * 2)
				local r1, r2 = rng:NextNumber(20, 80), rng:NextNumber(90, 190)
				local d = rng:NextInteger(2, 5)
				local dot = corner(make("Frame", {
					AnchorPoint = mid, Position = UDim2.new(0.5, math.cos(a) * r1, 0.5, math.sin(a) * r1 * 0.6 - 30),
					Size = UDim2.new(0, d, 0, d), BackgroundColor3 = magenta:Lerp(lightPink, rng:NextNumber()),
					BorderSizePixel = 0, ZIndex = 2,
				}, stage))
				play(dot, TweenInfo.new(rng:NextNumber(0.6, 1.4), quad, out), {
					Position = UDim2.new(0.5, math.cos(a) * r2, 0.5, math.sin(a) * r2 * 0.6 - 50),
					BackgroundTransparency = 1,
				})
			end
		end

		task.spawn(function()
			-- 1. Hai dom sang quet vao giua
			for _, s in ipairs({ -1, 1 }) do
				local dot = corner(make("Frame", {
					AnchorPoint = mid, Position = UDim2.new(0.5, 170 * s, 0.5, -60), Size = UDim2.new(0, 14, 0, 9),
					BackgroundColor3 = magenta, BorderSizePixel = 0,
				}, stage))
				play(dot, TweenInfo.new(0.5, quad, Enum.EasingDirection.In),
					{ Position = UDim2.new(0.5, 8 * s, 0.5, -20), BackgroundTransparency = 0.8 })
				task.delay(0.5, function() dot:Destroy() end)
			end
			task.wait(0.45)
			if done then return end

			-- 2. Sen pha le ghep lai (hoac anh rieng cua ban)
			local groups, img = {}, nil
			if INTRO_IMAGE ~= "" then
				img = make("ImageLabel", {
					Image = INTRO_IMAGE, AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0.5, -30),
					Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
				}, stage)
				play(img, TweenInfo.new(0.8, back, out), { Size = UDim2.new(0, 220, 0, 220) })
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
				groups = lotus(stage, 1, 0, 1)
				for _, g in ipairs(groups) do
					for _, p in ipairs(g.pieces) do
						p.f.Position = UDim2.new(0.5, p.x + g.fromX, 0.5, p.y + g.fromY)
						p.f.BackgroundTransparency = 1
						play(p.f, TweenInfo.new(0.7, back, out, 0, false, g.delay),
							{ Position = UDim2.new(0.5, p.x, 0.5, p.y), BackgroundTransparency = 0 })
					end
				end
			end
			task.wait(1.1)
			if done then return end
			burst(50)

			-- 3. Ten hub hien ra
			local function word(value, size, y, font)
				local l = make("TextLabel", {
					Text = value, Font = font, TextSize = size, TextColor3 = lightPink, TextTransparency = 1,
					BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6),
					Position = UDim2.new(0, 0, 0, y + 12),
				}, center)
				play(l, TweenInfo.new(0.5, quad, out), { TextTransparency = 0, Position = UDim2.new(0, 0, 0, y) })
				return l
			end
			local t1 = word("NEON HUB", 32, 222, Enum.Font.GothamBlack)
			local t2 = word("BLOX COMPANION v4", 12, 260, Enum.Font.GothamMedium)
			task.wait(0.7)
			if done then return end
			burst(30)
			task.wait(1.1)
			if done then return end

			-- 4. Thu lai va bien mat
			local fold = TweenInfo.new(0.4, quad, Enum.EasingDirection.In)
			for _, g in ipairs(groups) do
				for _, p in ipairs(g.pieces) do
					play(p.f, fold, {
						Position = UDim2.new(0.5, p.x * 0.08, 0.5, p.y * 0.5),
						Size = UDim2.new(0, p.w * 0.2, 0, p.h * 0.2), BackgroundTransparency = 1,
					})
				end
			end
			if img then play(img, fold, { Size = UDim2.new(0, 0, 0, 0), ImageTransparency = 1 }) end
			play(t1, fold, { TextTransparency = 1 })
			play(t2, fold, { TextTransparency = 1 })
			task.wait(0.55)
			if done then return end

			-- 5. Hoa xanh xoay, co bong phan chieu
			local big, spinBig = flower(stage, 74, 0, 2)
			local mirror, spinMirror = flower(stage, 52, 0.75, 2)
			big.Position = UDim2.new(0.5, 0, 0.5, -30)
			mirror.Position = UDim2.new(0.5, 0, 0.5, 60)
			local from = os.clock()
			spinConn = RunService.RenderStepped:Connect(function()
				local deg = (os.clock() - from) * 150
				spinBig(deg)
				spinMirror(-deg)
			end)
			local pop = make("UIScale", { Scale = 1.8 }, big)
			play(pop, TweenInfo.new(1.4, quad, out), { Scale = 0.75 })
			task.wait(1.5)
			finish()
		end)
	end

	playIntro()
end
