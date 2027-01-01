-- Doi game tai xong, roi cho 1.5 giay moi chay script
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1.5)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local GUI_NAME = "Quyenhub_BloxCompanion_v3_2"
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

-- Xu ly vat moi xuat hien theo tung dot nho de khong bi khung hinh
local function batched(fn)
	local items, head, busy = {}, 1, false
	return function(o)
		table.insert(items, o)
		if busy then return end
		busy = true
		task.spawn(function()
			while head <= #items do
				task.wait()
				local last = math.min(#items, head + 199)
				for i = head, last do
					pcall(fn, items[i])
					items[i] = false
				end
				head = last + 1
			end
			items, head, busy = {}, 1, false
		end)
	end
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
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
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
		ThemeRegistry.titleLbl.Text = string.format("Quyếnhub  <font color='%s'>v2.4</font>", colorToHex(newAccent))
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
	gfxLevel    = 0,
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
Title.Text = string.format("Quyếnhub  <font color='%s'>v2.4</font>", colorToHex(Theme.Accent))
Title.TextColor3 = Theme.Text
Title.Font = Enum.Font.GothamBlack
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

local setOpen -- dinh nghia o phan hieu ung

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
		if avDrag and not avMoved then setOpen(not Main.Visible) end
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

track(MinBtn.MouseButton1Click:Connect(function() setOpen(false) end))
track(GuardToggleHubBtn.MouseButton1Click:Connect(function() setOpen(not Main.Visible) end))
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

	local function setState(v)
		state = v
		tween(pill, { BackgroundColor3 = state and Theme.Accent or Theme.OffPill })
		tween(knob, { Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7) })
		pcall(cb, state)
	end
	track(pill.MouseButton1Click:Connect(function() setState(not state) end))
	return setState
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

	set(GuardState.noShadows or GuardState.lagBoost or GuardState.gfxLevel >= 40, Lighting, "GlobalShadows", false)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		set(GuardState.lagBoost or GuardState.gfxLevel >= 40, terrain, "WaterWaveSize", 0)
		set(GuardState.lagBoost or GuardState.gfxLevel >= 40, terrain, "WaterWaveSpeed", 0)
		set(GuardState.lagBoost or GuardState.gfxLevel >= 40, terrain, "WaterReflectance", 0)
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

local setBoost, runStrip -- dung cho nut MAX FPS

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

	setBoost = addToggle(visualTab, "Giam lag (FPS Boost)", false, function(v)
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
		elseif o:IsA("SurfaceAppearance") then
			o:Destroy()
		end
	end

	runStrip = function()
		if active then return end
		active = true
		track(workspace.DescendantAdded:Connect(batched(strip)))
		task.spawn(function()
			for i, o in ipairs(workspace:GetDescendants()) do
				pcall(strip, o)
				if i % 1000 == 0 then task.wait() end
			end
			notify("Sieu muot", "Da xong, xem FPS o tab Home")
		end)
	end
	addButton(visualTab, "Sieu muot (tat: vao lai game)", runStrip)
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

-- ===== TIEN ICH VE =====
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

-- ===== SEN PHA LE =====
local lightPink, magenta = Color3.fromRGB(255, 225, 255), Color3.fromRGB(228, 95, 240)

-- Ve mot vien pha le bang nhieu lat mong. Tra ve danh sach lat
local function crystal(parent, cx, cy, deg, len, width, alpha, z)
	local list, n = {}, 26 -- nhieu lat hon cho canh min
	local a = math.rad(deg)
	local dx, dy = math.cos(a), math.sin(a)
	for i = 1, n do
		local u = (i - 0.5) / n -- 0 = goc, 1 = ngon
		local w = width * (u < 0.6 and u / 0.6 or (1 - u) / 0.4)
		local t = (u - 0.5) * len
		local x, y, sx, sy = cx + dx * t, cy + dy * t, len / n + 1.5, math.max(1, w)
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
		local holder = make("Frame", {
			Position = UDim2.new(0.5, x * k, 0.5, y * k), Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 1, ZIndex = z,
		}, parent)
		table.insert(groups, {
			holder = holder, scale = make("UIScale", {}, holder),
			pieces = crystal(holder, 0, 0, deg, len * k, width * k, alpha, z),
			x = x * k, y = y * k, fromX = fromX * k, fromY = fromY * k, delay = delay,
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

-- ===== XOA HIEU UNG BIEN =====
do
	local on, wasBoost = false, false
	local saved = {}
	local function set(obj, prop, value)
		local old = saved[obj] or {}
		saved[obj] = old
		if old[prop] == nil then old[prop] = obj[prop] end
		if obj[prop] ~= value then obj[prop] = value end
	end
	-- Game doi thoi tiet khi ra bien nen phai xoa lai moi giay
	local function clean()
		for _, root in ipairs({ Lighting, workspace:FindFirstChildOfClass("Terrain") }) do
			for _, o in ipairs(root:GetChildren()) do
				if o:IsA("Clouds") then
					set(o, "Enabled", false)
				elseif o:IsA("Atmosphere") then
					set(o, "Density", 0)
					set(o, "Haze", 0)
					set(o, "Glare", 0)
				end
			end
		end
	end
	local function restore()
		for obj, props in pairs(saved) do
			for prop, value in pairs(props) do pcall(function() obj[prop] = value end) end
		end
		table.clear(saved)
	end

	addToggle(visualTab, "Xoa hieu ung bien (san sea)", false, function(v)
		on = v
		if v then
			wasBoost = GuardState.lagBoost
			if not wasBoost then setBoost(true) end
			pcall(clean)
		else
			restore()
			if not wasBoost then setBoost(false) end
		end
	end)
	task.spawn(function()
		while ScreenGui.Parent do
			if on then pcall(clean) end
			task.wait(1)
		end
	end)
	ScreenGui.Destroying:Connect(function()
		on = false
		restore()
	end)
end

-- ===== MAX FPS =====
addButton(visualTab, "MAX FPS (tat: vao lai game)", function()
	setBoost(true)
	runStrip()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	pcall(function() setfpscap(60) end)
	pcall(function() sethiddenproperty(workspace.Terrain, "Decoration", false) end)
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("PostEffect") and effect.Name ~= "QuyenhubColor" then effect.Enabled = false end
	end
	notify("MAX FPS", "Dang ha do hoa, cho vai giay")
end)

-- ===== XOA DO HOA THEO % (giu nguyen quai va dao) =====
do
	local saved, conns, run = {}, {}, 0
	local SAFE = { Enemies = true, Characters = true, NPCs = true, SeaBeasts = true, Boats = true }
	local DECOR = { "tree", "leaf", "leaves", "bush", "grass", "flower", "plant", "vine" }

	-- Quai, nguoi choi, thuyen, trai, ruong, vat tuong tac: khong dung vao
	local function protected(o)
		local p = o
		while p and p ~= workspace and p ~= game do
			local n = p.Name:lower()
			if SAFE[p.Name] or p:IsA("Tool") or p:IsA("Accessory") or n:find("fruit") or n:find("chest") then
				return true
			end
			if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then return true end
			if p:FindFirstChildOfClass("ProximityPrompt") or p:FindFirstChildOfClass("ClickDetector")
				or p:FindFirstChild("TouchInterest") then
				return true
			end
			p = p.Parent
		end
		return false
	end

	local function isDecor(o)
		local names = o.Name:lower() .. " " .. (o.Parent and o.Parent.Name:lower() or "")
		for _, word in ipairs(DECOR) do
			if names:find(word) then return true end
		end
		return false
	end

	local function set(o, prop, value)
		local old = saved[o] or {}
		saved[o] = old
		if old[prop] == nil then
			old[prop] = o[prop]
			-- dang bi FPS Boost tat thi gia tri goc la bat
			if prop == "Enabled" and o:GetAttribute("NeonOff") then old[prop] = true end
		end
		o[prop] = value
	end

	local function apply(o)
		local level = GuardState.gfxLevel
		if level <= 0 or protected(o) then return end

		-- 20%: hat, khoi, lua, vet, hieu ung man hinh
		if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
			set(o, "Enabled", false)
		elseif o:IsA("PostEffect") then
			if o.Name ~= "QuyenhubColor" then set(o, "Enabled", false) end
		-- 40%: tia sang, den, bong
		elseif level >= 40 and (o:IsA("Beam") or o:IsA("Light")) then
			set(o, "Enabled", false)
		-- 60%: hinh dan va hoa tiet phu
		elseif level >= 60 and o:IsA("Decal") then
			set(o, "Transparency", 1)
		elseif level >= 80 and o:IsA("Clouds") then
			set(o, "Enabled", false)
		elseif o:IsA("BasePart") and not o:IsA("Terrain") then
			if level >= 40 then set(o, "CastShadow", false) end
			if o:GetAttribute("NeonHidden") then return end
			local size = o.Size.Magnitude
			-- 80%: cay, co, hoa. 100%: them moi vat trang tri nho di xuyen qua duoc
			if (level >= 80 and size < 80 and isDecor(o)) or (level >= 100 and size < 60 and not o.CanCollide) then
				set(o, "LocalTransparencyModifier", 1)
			end
		end
	end

	local function change(level, closing)
		GuardState.gfxLevel = level
		run = run + 1
		local mine = run
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)

		task.spawn(function()
			-- tra lai nhu cu truoc, roi moi ap muc moi
			local list = {}
			for o in pairs(saved) do table.insert(list, o) end
			for i, o in ipairs(list) do
				if mine ~= run then return end
				for prop, value in pairs(saved[o] or {}) do
					if not (prop == "Enabled" and GuardState.lagBoost and o:GetAttribute("NeonOff")) then
						pcall(function() o[prop] = value end)
					end
				end
				saved[o] = nil
				if i % 2000 == 0 then task.wait() end
			end
			if not closing then pcall(applyVisuals) end
			pcall(function()
				sethiddenproperty(workspace.Terrain, "Decoration", level < 80)
			end)
			if level <= 0 then return end

			for _, root in ipairs({ workspace, Lighting }) do
				table.insert(conns, root.DescendantAdded:Connect(batched(apply)))
			end
			for _, root in ipairs({ workspace, Lighting }) do
				for i, o in ipairs(root:GetDescendants()) do
					if mine ~= run then return end
					pcall(apply, o)
					if i % 1000 == 0 then task.wait() end
				end
			end
			notify("Xoa do hoa", "Da xong muc " .. level .. "%")
		end)
	end

	-- Hang nut chon muc
	local row = Instance.new("Frame", visualTab)
	row.Size = UDim2.new(1, -8, 0, 54)
	row.BackgroundColor3 = Theme.Card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

	local title = Instance.new("TextLabel", row)
	title.Size = UDim2.new(1, -20, 0, 20)
	title.Position = UDim2.new(0, 10, 0, 4)
	title.BackgroundTransparency = 1
	title.Text = "Xoa do hoa (giu quai va dao)"
	title.TextColor3 = Theme.Text
	title.Font = Enum.Font.GothamMedium
	title.TextSize = 11.5
	title.TextXAlignment = Enum.TextXAlignment.Left

	local buttons = {}
	for i, level in ipairs({ 0, 20, 40, 60, 80, 100 }) do
		local b = Instance.new("TextButton", row)
		b.Size = UDim2.new(1 / 6, -6, 0, 22)
		b.Position = UDim2.new((i - 1) / 6, 3, 0, 26)
		b.BackgroundColor3 = level == 0 and Theme.Accent or Theme.OffPill
		b.Text = level == 0 and "Tat" or (level .. "%")
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		buttons[level] = b
		table.insert(ThemeRegistry.toggles, { pill = b, isOn = function() return GuardState.gfxLevel == level end })
		track(b.MouseButton1Click:Connect(function()
			for key, other in pairs(buttons) do
				other.BackgroundColor3 = key == level and Theme.Accent or Theme.OffPill
			end
			change(level)
		end))
	end

	GuardState.setGfx = function(level)
		for key, other in pairs(buttons) do
			other.BackgroundColor3 = key == level and Theme.Accent or Theme.OffPill
		end
		change(level)
	end

	-- don cac doi tuong da bien mat khoi game
	task.spawn(function()
		while ScreenGui.Parent do
			task.wait(30)
			local list = {}
			for o in pairs(saved) do table.insert(list, o) end
			for i, o in ipairs(list) do
				if not o.Parent then saved[o] = nil end
				if i % 500 == 0 then task.wait() end
			end
		end
	end)

	ScreenGui.Destroying:Connect(function() change(0, true) end)
end

-- ===== FIX LAG CUC MANH (nho trang thai qua cac server) =====
do
	local SAVE = "Quyenhub_fixlag.txt"

	local setUltra = addToggle(visualTab, "FIX LAG CUC MANH", false, function(v)
		pcall(function() writefile(SAVE, v and "1" or "0") end)
		setBoost(v)
		GuardState.setGfx(v and 100 or 0)
		if v then
			runStrip()
			pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
			pcall(function() Lighting.GlobalShadows = false end)
		else
			notify("Fix lag", "Vao lai game de khoi phuc vat lieu")
		end
	end)

	addToggle(visualTab, "Tat hinh 3D khi treo may", false, function(v)
		pcall(function() RunService:Set3dRenderingEnabled(not v) end)
	end)
	ScreenGui.Destroying:Connect(function()
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end)

	local was = false
	pcall(function() was = isfile(SAVE) and readfile(SAVE) == "1" end)
	if was then setUltra(true) end
end

-- ===== TU DOI SERVER MOI 30 PHUT =====
do
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")
	local on, nextHop = true, os.time() + 1800

	local function hop()
		local ok = pcall(function()
			local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=100"
			local list = {}
			for _, sv in ipairs(HttpService:JSONDecode(game:HttpGet(url)).data) do
				if sv.id ~= game.JobId and sv.playing and sv.playing < sv.maxPlayers - 1 then
					table.insert(list, sv.id)
				end
			end
			assert(#list > 0)
			TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(#list)], LP)
		end)
		if not ok then pcall(function() TeleportService:Teleport(game.PlaceId, LP) end) end
	end

	addToggle(settingsTab, "Doi server moi 30 phut", true, function(v)
		on = v
		nextHop = os.time() + 1800
	end)

	task.spawn(function()
		while ScreenGui.Parent do
			if on and os.time() >= nextHop then
				notify("Doi server", "10 giay nua se doi server")
				task.wait(10)
				if on and ScreenGui.Parent and os.time() >= nextHop then
					nextHop = os.time() + 60 -- neu that bai thi 1 phut sau thu lai
					hop()
				end
			end
			task.wait(1)
		end
	end)
end

-- ===== GIAO DIEN + INTRO ANIME =====
do
	local function paint(frame, c1, c2, rot)
		frame.BackgroundColor3 = white
		make("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot }, frame)
	end
	-- Vien neon
	ms.Color = Theme.Accent
	ms.Thickness = 1.8
	table.insert(ThemeRegistry.strokes, ms)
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
			end
		end
	end

	-- ----- THANH TAB -----
	local header = make("TextLabel", {
		Position = UDim2.new(0, 150, 0, 44), Size = UDim2.new(1, -160, 0, 28),
		BackgroundTransparency = 1, TextColor3 = Theme.Text, Font = Enum.Font.Michroma,
		TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, Main)
	Content.Position = UDim2.new(0, 146, 0, 76)
	Content.Size = UDim2.new(1, -152, 1, -82)

	local info = {
		["Home"] = { "🏠", "Trang chu", 1 },
		["Blox Fruits"] = { "🍎", "Blox Fruits", 2 },
		["Visual"] = { "👁", "Hien thi", 3 },
		["Settings"] = { "⚙", "Cai dat", 4 },
	}
	for name, data in pairs(info) do
		local btn, page = TabBtns[name], Tabs[name]
		btn.Text = ""
		btn.LayoutOrder = data[3]
		btn.Size = UDim2.new(1, -12, 0, 36)
		local bar = corner(make("Frame", {
			Position = UDim2.new(0, 2, 0.5, -10), Size = UDim2.new(0, 3, 0, 20),
			BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, btn))
		table.insert(ThemeRegistry.fills, bar)
		local badge = make("TextLabel", {
			Position = UDim2.new(0, 10, 0.5, -13), Size = UDim2.new(0, 26, 0, 26),
			Text = data[1], TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = white,
		}, btn)
		corner(badge, UDim.new(0, 8))
		local label = make("TextLabel", {
			Position = UDim2.new(0, 43, 0, 0), Size = UDim2.new(1, -45, 1, 0),
			BackgroundTransparency = 1, Text = data[2], TextSize = 11.5,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, btn)
		local function refresh()
			local on = page.Visible
			bar.Visible = on
			badge.BackgroundColor3 = on and Theme.Accent or Theme.OffPill
			label.TextColor3 = on and Theme.Text or Theme.SubText
			label.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
			if on then header.Text = data[1] .. "  " .. data[2] end
		end
		table.insert(ThemeRegistry.toggles, { pill = badge, isOn = function() return page.Visible end })
		track(page:GetPropertyChangedSignal("Visible"):Connect(refresh))
		refresh()
	end

	-- ----- TRANG TRI -----
	Main:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)
	local tints = {} -- cac nen gradient doi theo mau giao dien
	local function tint(frame, sat1, val1, sat2, val2, rot)
		frame.BackgroundColor3 = white
		local g = make("UIGradient", { Rotation = rot }, frame)
		table.insert(tints, { g, sat1, val1, sat2, val2 })
	end
	tint(Main, 0.65, 0.16, 0.5, 0.04, 55)
	tint(TopBar, 0.7, 0.3, 0.6, 0.1, 0)
	tint(Sidebar, 0.65, 0.17, 0.5, 0.06, 90)
	tint(GuardBar, 0.7, 0.28, 0.6, 0.1, 0)
	tint(FloatHolder, 0.7, 0.3, 0.6, 0.1, 45)
	TopBar.BackgroundTransparency = 0.05
	Sidebar.BackgroundTransparency = 0.25

	local topLine = make("Frame", {
		Position = UDim2.new(0, 0, 0, 39), Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
	}, Main)
	make("UIGradient", { Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1) }) }, topLine)

	-- Bo goc va do bong nhe cho cac the
	for _, page in pairs(Tabs) do
		for _, item in ipairs(page:GetChildren()) do
			if item:IsA("GuiObject") then
				local c = item:FindFirstChildOfClass("UICorner") or make("UICorner", {}, item)
				c.CornerRadius = UDim.new(0, 10)
				make("UIGradient", { Rotation = 90,
					Color = ColorSequence.new(white, Color3.fromRGB(200, 196, 214)) }, item)
			end
		end
	end

	-- Doi mau: ap dung cho toan bo giao dien
	local function palette(accent)
		local h, s = accent:ToHSV()
		return h, s, {
			Accent = accent,
			Card = Color3.fromHSV(h, s * 0.55, 0.19),
			Sidebar = Color3.fromHSV(h, s * 0.6, 0.11),
			OffPill = Color3.fromHSV(h, s * 0.45, 0.3),
			Stroke = Color3.fromHSV(h, s * 0.45, 0.32),
		}
	end
	local baseApply = applyTheme
	applyTheme = function(accent)
		local old = {}
		for key, value in pairs(Theme) do old[key] = value end
		local h, s, new = palette(accent)
		baseApply(accent)
		for key, value in pairs(new) do Theme[key] = value end
		for _, o in ipairs(ScreenGui:GetDescendants()) do
			local prop = o:IsA("UIStroke") and "Color" or (o:IsA("GuiObject") and "BackgroundColor3")
			if prop and not o:GetAttribute("KeepColor") then
				for key in pairs(new) do
					if o[prop] == old[key] then o[prop] = new[key]; break end
				end
			end
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.TextColor3 == old.Accent then
				o.TextColor3 = accent
			end
		end
		for _, t in ipairs(tints) do
			t[1].Color = ColorSequence.new(
				Color3.fromHSV(h, s * t[2], t[3]), Color3.fromHSV(h, s * t[4], t[5]))
		end
		for name, page in pairs(Tabs) do
			local btn = TabBtns[name]
			btn.BackgroundColor3 = Theme.Card
			for _, child in ipairs(btn:GetChildren()) do
				if child:IsA("TextLabel") and child.Size.X.Offset == 26 then
					child.BackgroundColor3 = page.Visible and accent or Theme.OffPill
				end
			end
		end
	end

	-- Bang chon mau
	local swatches = make("Frame", { Size = UDim2.new(1, -8, 0, 82), BackgroundColor3 = Theme.Card }, settingsTab)
	corner(swatches, UDim.new(0, 10))
	make("UIGridLayout", {
		CellSize = UDim2.new(0, 30, 0, 30), CellPadding = UDim2.new(0, 12, 0, 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
	}, swatches)
	local colors = {
		Color3.fromRGB(255, 120, 180), Color3.fromRGB(240, 130, 245), Color3.fromRGB(150, 120, 255),
		Color3.fromRGB(80, 140, 255), Color3.fromRGB(0, 212, 255), Color3.fromRGB(0, 230, 130),
		Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 145, 50), Color3.fromRGB(255, 80, 90),
		Color3.fromRGB(200, 210, 235),
	}
	local rings = {}
	local function choose(i)
		applyTheme(colors[i])
		for j, ring in ipairs(rings) do ring.Transparency = (i == j) and 0 or 1 end
		pcall(function() writefile("Quyenhub_color.txt", tostring(i)) end)
	end
	for i, color in ipairs(colors) do
		local dot = make("TextButton", { Text = "", BackgroundColor3 = color, LayoutOrder = i }, swatches)
		dot:SetAttribute("KeepColor", true)
		corner(dot)
		rings[i] = make("UIStroke", { Color = white, Thickness = 2.5, Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, dot)
		rings[i]:SetAttribute("KeepColor", true)
		track(dot.MouseButton1Click:Connect(function() choose(i) end))
	end

	-- Hat neon bay len trong cua so
	local layer = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 5 }, Main)
	local sparks, random = {}, Random.new()
	for i = 1, 22 do
		local f = make("Frame", {
			Size = UDim2.new(0, 2, 0, random:NextInteger(5, 14)), BorderSizePixel = 0,
			BackgroundColor3 = Theme.Accent,
		}, layer)
		sparks[i] = { f = f, x = random:NextNumber(0.02, 0.98), y = random:NextNumber(0, 1),
			speed = random:NextNumber(0.08, 0.25) }
	end
	track(RunService.RenderStepped:Connect(function(dt)
		if not (Main.Visible and layer.Visible) then return end
		for _, p in ipairs(sparks) do
			p.y = p.y - p.speed * dt
			if p.y < 0.1 then p.y = 1; p.x = random:NextNumber(0.02, 0.98) end
			p.f.Position = UDim2.new(p.x, 0, p.y, 0)
			p.f.BackgroundTransparency = 1 - 0.6 * math.clamp((p.y - 0.1) * 2, 0, 1)
		end
	end))
	addToggle(settingsTab, "Hat neon bay", true, function(v) layer.Visible = v end)

	local first = 5
	pcall(function()
		if isfile("Quyenhub_color.txt") then first = tonumber(readfile("Quyenhub_color.txt")) or 5 end
	end)
	choose(colors[first] and first or 5)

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
			Size = UDim2.new(0, 540, 0, 400), BackgroundTransparency = 1,
		}, root)
		local cam = workspace.CurrentCamera
		local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
		make("UIScale", { Scale = math.clamp(math.min(view.X / 560, view.Y / 500), 0.4, 1.8) }, center)

		local stage = make("Frame", {
			AnchorPoint = mid, Position = UDim2.new(0.5, 0, 0, 200),
			Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1,
		}, center)

		-- Dong chu phia tren hoa sen
		local msg = make("TextLabel", {
			Text = "Anh nhớ em, được quay lại với em", Font = Enum.Font.GothamBold, TextSize = 22,
			TextColor3 = lightPink, TextTransparency = 1, BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 0, -40), Size = UDim2.new(1, 0, 0, 30), ZIndex = 3,
		}, center)
		play(msg, TweenInfo.new(1, sine, out, 0, false, 0.6), { TextTransparency = 0 })

		local done = false
		local function finish()
			if done then return end
			done = true
			running = false
			if not ScreenGui.Parent then return end
			root:Destroy()
			for i, f in ipairs(hidden) do f.Visible = was[i] end
			notify("Quyếnhub", "Da tai xong!")
		end

		-- Thanh loading: chay cung thoi gian voi intro
		local DURATION = 4.35
		local track_ = corner(make("Frame", {
			Position = UDim2.new(0.5, -80, 0, 368), Size = UDim2.new(0, 160, 0, 4),
			BackgroundColor3 = Color3.fromRGB(40, 30, 55), BorderSizePixel = 0,
		}, center))
		local fill = corner(make("Frame", {
			Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = white, BorderSizePixel = 0,
		}, track_))
		make("UIGradient", { Color = ColorSequence.new(magenta, lightPink) }, fill)
		local loadLbl = make("TextLabel", {
			Position = UDim2.new(0, 0, 0, 378), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
			Text = "Dang tai... 0%", TextColor3 = lightPink, Font = Enum.Font.GothamMedium, TextSize = 10,
		}, center)
		play(fill, TweenInfo.new(DURATION, linear), { Size = UDim2.new(1, 0, 1, 0) })
		task.spawn(function()
			local from = os.clock()
			while not done and ScreenGui.Parent do
				local pct = math.min(100, math.floor((os.clock() - from) / DURATION * 100))
				local step = pct < 35 and "Dang tai giao dien" or (pct < 70 and "Dang tai chuc nang" or "Sap xong")
				loadLbl.Text = step .. "... " .. pct .. "%"
				task.wait(0.05)
			end
		end)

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
				play(img, TweenInfo.new(0.8, back, out), { Size = UDim2.new(0, 340, 0, 340) })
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
				groups = lotus(stage, 1.6, 0, 1)
				local quint = Enum.EasingStyle.Quint
				for _, g in ipairs(groups) do
					-- bay vao tu gan hon va no dan ra
					local info = TweenInfo.new(1.25, quint, out, 0, false, g.delay)
					g.holder.Position = UDim2.new(0.5, g.x + g.fromX * 0.45, 0.5, g.y + g.fromY * 0.45)
					g.scale.Scale = 0.2
					play(g.holder, info, { Position = UDim2.new(0.5, g.x, 0.5, g.y) })
					play(g.scale, info, { Scale = 1 })
					for _, p in ipairs(g.pieces) do
						p.f.BackgroundTransparency = 1
						play(p.f, TweenInfo.new(0.9, sine, out, 0, false, g.delay), { BackgroundTransparency = 0 })
					end
				end
				-- ca doa sen "tho" nhe trong luc cho
				local breathe = make("UIScale", {}, stage)
				play(breathe, TweenInfo.new(1.1, sine, inOut, -1, true, 1.6), { Scale = 1.045 })
			end
			task.wait(1.8)
			if done then return end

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
			local t1 = word("Quyếnhub", 28, 306, Enum.Font.GothamBlack)
			local t2 = word("BloxCompanion v2.4", 11, 340, Enum.Font.GothamMedium)
			task.wait(1.4)
			if done then return end

			-- 4. Thu lai va bien mat
			local fold = TweenInfo.new(0.65, Enum.EasingStyle.Cubic, inOut)
			for _, g in ipairs(groups) do
				play(g.holder, fold, { Position = UDim2.new(0.5, g.x * 0.1, 0.5, g.y * 0.4) })
				play(g.scale, fold, { Scale = 0.1 })
				for _, p in ipairs(g.pieces) do
					play(p.f, fold, { BackgroundTransparency = 1 })
				end
			end
			if img then play(img, fold, { Size = UDim2.new(0, 0, 0, 0), ImageTransparency = 1 }) end
			play(msg, fold, { TextTransparency = 1 })
			play(t1, fold, { TextTransparency = 1 })
			play(t2, fold, { TextTransparency = 1 })
			task.wait(0.7)
			if done then return end

			finish()
		end)
	end

	playIntro()
end

-- ===== HIEU UNG GAMING =====
do
	local quint, back = Enum.EasingStyle.Quint, Enum.EasingStyle.Back
	local function anim(o, t, goal, style, dir)
		local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
		tw:Play()
		return tw
	end

	-- Mo / dong cua so: phong to, thu nho tu giua
	local busy = false
	local function shrunk(pos, fit, k)
		return UDim2.new(pos.X.Scale, pos.X.Offset + 260 * fit * (1 - k), pos.Y.Scale, pos.Y.Offset + 170 * fit * (1 - k))
	end
	setOpen = function(open)
		if busy or open == Main.Visible then return end
		busy = true
		local fit, pos = mainScale:GetAttribute("Fit") or 1, Main.Position
		if open then
			mainScale.Scale, Main.Position = fit * 0.75, shrunk(pos, fit, 0.75)
			Main.Visible = true
			anim(Main, 0.35, { Position = pos }, back)
			anim(mainScale, 0.35, { Scale = fit }, back).Completed:Wait()
		else
			anim(Main, 0.2, { Position = shrunk(pos, fit, 0.75) }, quint, Enum.EasingDirection.In)
			anim(mainScale, 0.2, { Scale = fit * 0.75 }, quint, Enum.EasingDirection.In).Completed:Wait()
			Main.Visible = false
			Main.Position, mainScale.Scale = pos, fit
		end
		busy = false
	end

	-- Chuyen tab: truot vao
	for _, page in pairs(Tabs) do
		track(page:GetPropertyChangedSignal("Visible"):Connect(function()
			if page.Visible then
				page.Position = UDim2.new(0, 40, 0, 0)
				anim(page, 0.35, { Position = UDim2.new(0, 0, 0, 0) })
			end
		end))
	end

	-- Re chuot / bam nut: phong nhe, nhun xuong
	for _, b in ipairs(Main:GetDescendants()) do
		if b:IsA("TextButton") then
			local sc = Instance.new("UIScale", b)
			local function to(v) anim(sc, 0.18, { Scale = v }) end
			track(b.MouseEnter:Connect(function() to(1.04) end))
			track(b.MouseLeave:Connect(function() to(1) end))
			track(b.MouseButton1Down:Connect(function() to(0.93) end))
			track(b.MouseButton1Up:Connect(function() to(1) end))
		end
	end

	-- Thong bao bat ra
	track(NotifHolder.ChildAdded:Connect(function(box)
		if box:IsA("GuiObject") then
			local sc = Instance.new("UIScale", box)
			sc.Scale = 0.3
			anim(sc, 0.35, { Scale = 1 }, back)
		end
	end))

	-- Vien neon chay vong quanh
	local spins = {}
	local dim = Color3.fromRGB(40, 40, 40)
	for _, st in ipairs({ ms, guardStroke, fStroke }) do
		st.Thickness = 2.2
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local g = Instance.new("UIGradient", st)
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, dim),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		})
		table.insert(spins, g)
	end
	track(RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, g in ipairs(spins) do g.Rotation = (now * 120) % 360 end
		GuardDot.BackgroundTransparency = 0.4 * (0.5 + 0.5 * math.sin(now * 4))
	end))
end

-- ===== TU CHAY LAI SCRIPT KHI DOI SERVER =====
do
	-- File script phai nam trong thu muc workspace cua executor voi dung ten nay
	local FILE = "Quyenhub.lua"
	local queue = queue_on_teleport or queueonteleport
		or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	local on, queued = true, false
	local status

	local function check()
		local hasFile = false
		pcall(function() hasFile = isfile(FILE) end)
		if not queue then
			status.Text = "  Auto nhap: executor khong ho tro"
		elseif not hasFile then
			status.Text = "  Auto nhap: thieu file trong workspace"
		else
			status.Text = on and "  Auto nhap: san sang" or "  Auto nhap: dang tat"
		end
		return queue ~= nil and hasFile
	end

	addToggle(settingsTab, "Tu nhap script khi doi server", true, function(v)
		on = v
		check()
	end)
	status = addLabel(settingsTab, "Auto nhap: ...")
	check()

	track(LP.OnTeleport:Connect(function()
		if on and not queued and check() then
			queued = pcall(queue, string.format("loadstring(readfile(%q))()", FILE))
		end
	end))
end
