local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Defaults = {
	Lines = true,
	Names = false,
	Skeleton = true,
	Teams = false,
	Animated = false,
	FPS = true,
	PlayerCounter = true,

	TracerThickness = 1.6,
	TracerTransparency = 0,
	SkeletonThickness = 1.5,
	Smoothness = 24,

	Boxes = false,
	BoxThickness = 1.5,
	BoxColorMode = "ACCENT",

	HealthBar = false,
	HealthText = false,
	HealthBarWidth = 4,

	Distance = false,
	DistanceUnit = "STUDS",
	DistanceTextSize = 10,

	MaxDistance = 0,
	HideTeammates = false,

	Radar = false,
	RadarSize = 140,
	RadarRange = 150,

	GUIScale = 1,
	PanelTransparency = 0,
	Theme = "RED",
	Title = "H3AD SH0T",
}

local Settings = {}

for key, value in pairs(Defaults) do
	Settings[key] = value
end

local Limits = {}

local Themes = {
	RED = Color3.fromRGB(255, 35, 50),
	GREEN = Color3.fromRGB(65, 230, 125),
	BLUE = Color3.fromRGB(65, 145, 255),
	PURPLE = Color3.fromRGB(175, 90, 255),
	PINK = Color3.fromRGB(255, 80, 170),
	ORANGE = Color3.fromRGB(255, 145, 55),
	WHITE = Color3.fromRGB(245, 245, 245),
}

local ThemeNames = {"RED", "GREEN", "BLUE", "PURPLE", "PINK", "ORANGE", "WHITE"}
local BoxColorModes = {"ACCENT", "TEAM", "WHITE"}
local DistanceUnits = {"STUDS", "METERS"}

local Accent = Themes.RED

local KeybindActions = {
	{id = "ToggleMenu", label = "TOGGLE MENU"},
	{id = "Lines", label = "TRACERS"},
	{id = "Names", label = "NAMES"},
	{id = "Skeleton", label = "SKELETON"},
	{id = "Boxes", label = "BOXES"},
	{id = "Radar", label = "RADAR"},
}

local DefaultKeybinds = {
	ToggleMenu = Enum.KeyCode.RightShift,
	Lines = Enum.KeyCode.F1,
	Names = Enum.KeyCode.F2,
	Skeleton = Enum.KeyCode.F3,
	Boxes = Enum.KeyCode.F4,
	Radar = Enum.KeyCode.F6,
}

local Keybinds = {}

for action, key in pairs(DefaultKeybinds) do
	Keybinds[action] = key
end

local ListeningFor = nil

local R15Bones = {
	{"Head", "UpperTorso"},
	{"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"},
	{"LeftUpperArm", "LeftLowerArm"},
	{"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"},
	{"RightUpperArm", "RightLowerArm"},
	{"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"},
	{"LeftUpperLeg", "LeftLowerLeg"},
	{"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"},
	{"RightUpperLeg", "RightLowerLeg"},
	{"RightLowerLeg", "RightFoot"},
}

local R6Bones = {
	{"Head", "Torso"},
	{"Torso", "Left Arm"},
	{"Torso", "Right Arm"},
	{"Torso", "Left Leg"},
	{"Torso", "Right Leg"},
}

local function ReadDecimal(value, fallback, minimum, maximum)
	value = tostring(value or "")
	value = value:gsub(",", ".")
	value = value:gsub("%s+", "")

	local number = tonumber(value)

	if not number or number ~= number then
		return fallback
	end

	return math.clamp(number, minimum, maximum)
end

local Trackers = {}
local PlayerStates = {}
local RecentlySelected = {}

local CurrentTarget = "ALL"
local CurrentStatus = "SYSTEM READY"
local LastError = "NONE"
local LastErrorTime = 0
local StatusExpires = 0

local Running = true
local FPSValue = 0
local FrameCount = 0
local FPSTimer = 0
local FrameCost = 0

local LogLines = {}
local LogDirty = true

local DefaultWidth = 460
local DefaultHeight = 340

local MinWidth = 360
local MinHeight = 260
local MaxWidth = 800
local MaxHeight = 600

local CurrentWidth = DefaultWidth
local CurrentHeight = DefaultHeight

local PanelPosition = UDim2.new(0.5, -230, 0.5, -170)

local Connections = {}

local function Connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(Connections, connection)
	return connection
end

-- ===== logging / status =====

local function Log(message)
	table.insert(LogLines, os.date("%H:%M:%S") .. "  " .. tostring(message))

	if #LogLines > 80 then
		table.remove(LogLines, 1)
	end

	LogDirty = true
end

local function SetStatus(message)
	CurrentStatus = tostring(message)
	StatusExpires = os.clock() + 4
	Log(message)
end

local function SetError(message)
	message = tostring(message)

	CurrentStatus = "ERROR: " .. message
	StatusExpires = os.clock() + 6

	if message ~= LastError or os.clock() - LastErrorTime > 5 then
		Log("ERROR: " .. message)
		warn("[H3AD SH0T] " .. message)
		LastErrorTime = os.clock()
	end

	LastError = message
end

-- ===== GUI roots =====

for _, name in ipairs({"H3AD_SH0T", "H3AD_SH0T_OVERLAY"}) do
	local old = PlayerGui:FindFirstChild(name)

	if old then
		old:Destroy()
	end
end

-- Overlay (tracers, boxes, radar) is separate so GUI scale and menu layering never affect it
local Overlay = Instance.new("ScreenGui")
Overlay.Name = "H3AD_SH0T_OVERLAY"
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder = 99
Overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Overlay.Parent = PlayerGui

local Gui = Instance.new("ScreenGui")
Gui.Name = "H3AD_SH0T"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 100
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Scale = Instance.new("UIScale")
Scale.Scale = Settings.GUIScale
Scale.Parent = Gui

-- ===== helpers =====

local AccentBound = {}

local function Bind(object, property)
	object[property] = Accent
	table.insert(AccentBound, {Object = object, Property = property})
	return object
end

local Refreshers = {}

local function AddRefresher(callback)
	table.insert(Refreshers, callback)
end

local function RefreshAll()
	for _, callback in ipairs(Refreshers) do
		local ok, err = pcall(callback)

		if not ok then
			warn("[H3AD SH0T] refresh failed: " .. tostring(err))
		end
	end
end

local function OnOff(value)
	return value and "ON" or "OFF"
end

local function SelectedColor()
	return Accent:Lerp(Color3.fromRGB(15, 15, 20), 0.72)
end

local function Corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 7)
	c.Parent = object
	return c
end

local function Stroke(object, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Accent
	s.Thickness = thickness or 1
	s.Parent = object
	return s
end

local function Label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size or 11
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Font = font or Enum.Font.Gotham
	l.Parent = parent
	return l
end

local function Button(parent, text, height)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, height or 32)
	b.BackgroundColor3 = Color3.fromRGB(34, 34, 43)
	b.Text = text
	b.TextColor3 = Color3.fromRGB(235, 235, 240)
	b.TextSize = 10
	b.Font = Enum.Font.GothamSemibold
	b.AutoButtonColor = true
	b.Parent = parent
	Corner(b, 6)
	return b
end

local function Input(parent, placeholder, defaultValue)
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, 0, 0, 32)
	box.BackgroundColor3 = Color3.fromRGB(29, 29, 37)
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(135, 135, 145)
	box.Text = tostring(defaultValue or "")
	box.TextColor3 = Color3.new(1, 1, 1)
	box.TextSize = 10
	box.Font = Enum.Font.Gotham
	box.ClearTextOnFocus = false
	box.Parent = parent
	Corner(box, 6)
	return box
end

local function Section(parent, text)
	local l = Label(parent, text, 10, Accent, Enum.Font.GothamBold)
	l.Size = UDim2.new(1, 0, 0, 23)
	l.TextXAlignment = Enum.TextXAlignment.Left
	Bind(l, "TextColor3")
	return l
end

local function Note(parent, text, height)
	local l = Label(parent, text, 9, Color3.fromRGB(145, 145, 155))
	l.Size = UDim2.new(1, 0, 0, height or 30)
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	return l
end

local function AddListLayout(parent, padding)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding or 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent

	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if parent:IsA("ScrollingFrame") then
			parent.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
		end
	end)

	return layout
end

local function ClearButtons(parent)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
end

local function ButtonRow(parent)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 32)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -3, 1, 0)
	grid.CellPadding = UDim2.fromOffset(6, 0)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = row

	return row
end

-- Toggle button bound to a Settings key (all copies stay in sync through RefreshAll)
local function Toggle(parent, label, key, onChange)
	local b = Button(parent, "")

	local function refresh()
		b.Text = label .. ": " .. OnOff(Settings[key])
	end

	refresh()
	AddRefresher(refresh)

	b.Activated:Connect(function()
		Settings[key] = not Settings[key]
		RefreshAll()

		if onChange then
			onChange(Settings[key])
		end
	end)

	return b
end

-- Number input bound to a Settings key
local function NumberInput(parent, placeholder, key, minimum, maximum, onChange)
	Limits[key] = {minimum, maximum}

	local box = Input(parent, placeholder, Settings[key])

	AddRefresher(function()
		box.Text = tostring(Settings[key])
	end)

	box.FocusLost:Connect(function()
		Settings[key] = ReadDecimal(box.Text, Defaults[key], minimum, maximum)
		box.Text = tostring(Settings[key])
		RefreshAll()

		if onChange then
			onChange(Settings[key])
		end
	end)

	return box
end

-- Button that cycles through a list of string options for a Settings key
local function CycleButton(parent, label, key, options)
	local b = Button(parent, "")

	AddRefresher(function()
		b.Text = label .. ": " .. tostring(Settings[key])
	end)

	b.Activated:Connect(function()
		local index = table.find(options, Settings[key]) or 0
		Settings[key] = options[index % #options + 1]
		RefreshAll()
	end)

	return b
end

-- ===== radar (lives in the overlay) =====

local Radar = Instance.new("Frame")
Radar.Name = "Radar"
Radar.AnchorPoint = Vector2.new(1, 0)
Radar.Position = UDim2.new(1, -16, 0, 64)
Radar.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)
Radar.BackgroundColor3 = Color3.fromRGB(12, 12, 17)
Radar.BackgroundTransparency = 0.3
Radar.BorderSizePixel = 0
Radar.Visible = Settings.Radar
Radar.Parent = Overlay

do
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0.5, 0)
	rc.Parent = Radar

	Bind(Stroke(Radar, Accent, 1.4), "Color")

	local horizontal = Instance.new("Frame")
	horizontal.Size = UDim2.new(1, 0, 0, 1)
	horizontal.Position = UDim2.new(0, 0, 0.5, 0)
	horizontal.BackgroundColor3 = Color3.new(1, 1, 1)
	horizontal.BackgroundTransparency = 0.82
	horizontal.BorderSizePixel = 0
	horizontal.Parent = Radar

	local vertical = Instance.new("Frame")
	vertical.Size = UDim2.new(0, 1, 1, 0)
	vertical.Position = UDim2.new(0.5, 0, 0, 0)
	vertical.BackgroundColor3 = Color3.new(1, 1, 1)
	vertical.BackgroundTransparency = 0.82
	vertical.BorderSizePixel = 0
	vertical.Parent = Radar

	local me = Instance.new("Frame")
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Size = UDim2.fromOffset(6, 6)
	me.Position = UDim2.new(0.5, 0, 0.5, 0)
	me.BackgroundColor3 = Color3.new(1, 1, 1)
	me.BorderSizePixel = 0
	me.ZIndex = 3
	me.Parent = Radar

	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(1, 0)
	mc.Parent = me
end

-- ===== main window =====

local Window = Instance.new("Frame")
Window.Name = "MainWindow"
Window.Size = UDim2.fromOffset(CurrentWidth, CurrentHeight)
Window.Position = PanelPosition
Window.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Window.BackgroundTransparency = Settings.PanelTransparency
Window.BorderSizePixel = 0
Window.Active = true
Window.Parent = Gui

Corner(Window, 12)

local WindowStroke = Bind(Stroke(Window, Accent, 1.2), "Color")

local Topbar = Instance.new("Frame")
Topbar.Name = "DragBar"
Topbar.Size = UDim2.new(1, 0, 0, 48)
Topbar.BackgroundColor3 = Color3.fromRGB(22, 22, 29)
Topbar.BorderSizePixel = 0
Topbar.Active = true
Topbar.Parent = Window

Corner(Topbar, 12)

local TopbarCover = Instance.new("Frame")
TopbarCover.Size = UDim2.new(1, 0, 0, 12)
TopbarCover.Position = UDim2.new(0, 0, 1, -12)
TopbarCover.BackgroundColor3 = Topbar.BackgroundColor3
TopbarCover.BorderSizePixel = 0
TopbarCover.Parent = Topbar

local Logo = Label(Topbar, "H3", 19, Accent, Enum.Font.GothamBlack)
Logo.Size = UDim2.fromOffset(35, 35)
Logo.Position = UDim2.fromOffset(12, 6)
Bind(Logo, "TextColor3")

local WindowTitle = Label(Topbar, Settings.Title, 13, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
WindowTitle.Position = UDim2.fromOffset(53, 5)
WindowTitle.Size = UDim2.fromOffset(190, 19)
WindowTitle.TextXAlignment = Enum.TextXAlignment.Left

local Subtitle = Label(Topbar, "PLAYER TRACKING CONTROL CENTER", 8, Color3.fromRGB(135, 135, 145))
Subtitle.Position = UDim2.fromOffset(53, 25)
Subtitle.Size = UDim2.fromOffset(190, 14)
Subtitle.TextXAlignment = Enum.TextXAlignment.Left

local MinimizeButton = Button(Topbar, "—", 30)
MinimizeButton.Size = UDim2.fromOffset(30, 30)
MinimizeButton.Position = UDim2.new(1, -70, 0, 9)
MinimizeButton.TextSize = 16
MinimizeButton.ZIndex = 15
Bind(MinimizeButton, "TextColor3")

local CloseButton = Button(Topbar, "×", 30)
CloseButton.Size = UDim2.fromOffset(30, 30)
CloseButton.Position = UDim2.new(1, -36, 0, 9)
CloseButton.TextColor3 = Color3.fromRGB(255, 100, 110)
CloseButton.TextSize = 19
CloseButton.ZIndex = 15

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Position = UDim2.fromOffset(0, 48)
Sidebar.Size = UDim2.new(0, 150, 1, -48)
Sidebar.BackgroundColor3 = Color3.fromRGB(19, 19, 25)
Sidebar.BorderSizePixel = 0
Sidebar.ScrollBarThickness = 2
Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
Sidebar.Parent = Window
Bind(Sidebar, "ScrollBarImageColor3")

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingTop = UDim.new(0, 10)
SidebarPadding.PaddingLeft = UDim.new(0, 10)
SidebarPadding.PaddingRight = UDim.new(0, 10)
SidebarPadding.Parent = Sidebar

AddListLayout(Sidebar, 6)

local PageArea = Instance.new("Frame")
PageArea.Position = UDim2.fromOffset(150, 48)
PageArea.Size = UDim2.new(1, -150, 1, -48)
PageArea.BackgroundTransparency = 1
PageArea.ClipsDescendants = true
PageArea.Parent = Window

local Pages = {}
local NavigationButtons = {}
local CurrentPage = "DASHBOARD"

local function CreatePage(name)
	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Size = UDim2.new(1, -22, 1, -22)
	page.Position = UDim2.fromOffset(11, 11)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 3
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.Parent = PageArea
	Bind(page, "ScrollBarImageColor3")

	AddListLayout(page, 7)

	Pages[name] = page
	return page
end

local function CreateNavigation(name, symbol)
	local b = Button(Sidebar, symbol .. " " .. name, 34)
	b.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
	b.TextXAlignment = Enum.TextXAlignment.Left

	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, 10)
	p.Parent = b

	NavigationButtons[name] = b
	return b
end

local function UpdateNavigationColors()
	for pageName, b in pairs(NavigationButtons) do
		b.BackgroundColor3 = pageName == CurrentPage and SelectedColor() or Color3.fromRGB(27, 27, 35)
	end
end

local function SwitchPage(name)
	CurrentPage = name

	for pageName, page in pairs(Pages) do
		page.Visible = pageName == name
	end

	UpdateNavigationColors()
end

local DashboardPage = CreatePage("DASHBOARD")
local PlayersPage = CreatePage("PLAYERS")
local VisualsPage = CreatePage("VISUALS")
local BoxesPage = CreatePage("BOXES")
local HealthPage = CreatePage("HEALTH")
local DistancePage = CreatePage("DISTANCE")
local FiltersPage = CreatePage("FILTERS")
local RadarPage = CreatePage("RADAR")
local KeybindsPage = CreatePage("KEYBINDS")
local ConfigPage = CreatePage("CONFIG")
local LogPage = CreatePage("LOG")
local SettingsPage = CreatePage("SETTINGS")
local DebugPage = CreatePage("DEBUG")

for _, item in ipairs({
	{"DASHBOARD", "⌂"},
	{"PLAYERS", "◎"},
	{"VISUALS", "◈"},
	{"BOXES", "▣"},
	{"HEALTH", "♥"},
	{"DISTANCE", "↔"},
	{"FILTERS", "▽"},
	{"RADAR", "◉"},
	{"KEYBINDS", "◇"},
	{"CONFIG", "≡"},
	{"LOG", "▤"},
	{"SETTINGS", "⚙"},
	{"DEBUG", "⌘"},
}) do
	local b = CreateNavigation(item[1], item[2])

	b.Activated:Connect(function()
		SwitchPage(item[1])
	end)
end

-- ===== DASHBOARD =====

Section(DashboardPage, "OVERVIEW")

local Welcome = Label(DashboardPage, "Welcome to H3AD SH0T", 18, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
Welcome.Size = UDim2.new(1, 0, 0, 30)
Welcome.TextXAlignment = Enum.TextXAlignment.Left

local WelcomeSubtitle = Label(DashboardPage, "Visual debugging and player information", 10, Color3.fromRGB(145, 145, 155))
WelcomeSubtitle.Size = UDim2.new(1, 0, 0, 20)
WelcomeSubtitle.TextXAlignment = Enum.TextXAlignment.Left

local StatsContainer = Instance.new("Frame")
StatsContainer.Size = UDim2.new(1, 0, 0, 85)
StatsContainer.BackgroundTransparency = 1
StatsContainer.Parent = DashboardPage

local StatsLayout = Instance.new("UIGridLayout")
StatsLayout.CellSize = UDim2.new(0.32, -5, 1, 0)
StatsLayout.CellPadding = UDim2.fromOffset(7, 0)
StatsLayout.SortOrder = Enum.SortOrder.LayoutOrder
StatsLayout.Parent = StatsContainer

local function CreateStat(title, initial, order)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
	card.LayoutOrder = order
	card.Parent = StatsContainer

	Corner(card, 8)
	Stroke(card, Color3.fromRGB(55, 55, 65), 0.8)

	local heading = Label(card, title, 9, Color3.fromRGB(145, 145, 155), Enum.Font.GothamBold)
	heading.Position = UDim2.fromOffset(9, 10)
	heading.Size = UDim2.new(1, -18, 0, 18)
	heading.TextXAlignment = Enum.TextXAlignment.Left

	local value = Label(card, initial, 21, Accent, Enum.Font.GothamBlack)
	value.Position = UDim2.fromOffset(9, 31)
	value.Size = UDim2.new(1, -18, 0, 30)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.TextTruncate = Enum.TextTruncate.AtEnd
	Bind(value, "TextColor3")

	return value
end

local PlayerStat = CreateStat("PLAYERS", "0", 1)
local FPSStat = CreateStat("FPS", "--", 2)
local TargetStat = CreateStat("TARGET", "ALL", 3)

Section(DashboardPage, "SYSTEM STATUS")

local StatusCard = Instance.new("Frame")
StatusCard.Size = UDim2.new(1, 0, 0, 65)
StatusCard.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
StatusCard.Parent = DashboardPage

Corner(StatusCard, 8)

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.fromOffset(8, 8)
StatusDot.Position = UDim2.fromOffset(12, 16)
StatusDot.BackgroundColor3 = Color3.fromRGB(75, 230, 125)
StatusDot.Parent = StatusCard

Corner(StatusDot, 10)

local StatusText = Label(StatusCard, "SYSTEM READY", 11, Color3.fromRGB(230, 230, 235), Enum.Font.GothamBold)
StatusText.Position = UDim2.fromOffset(28, 9)
StatusText.Size = UDim2.new(1, -38, 0, 20)
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.TextTruncate = Enum.TextTruncate.AtEnd

local StatusDescription = Label(StatusCard, "Waiting for tracking updates", 9, Color3.fromRGB(140, 140, 150))
StatusDescription.Position = UDim2.fromOffset(28, 31)
StatusDescription.Size = UDim2.new(1, -38, 0, 18)
StatusDescription.TextXAlignment = Enum.TextXAlignment.Left

Section(DashboardPage, "QUICK ACTIONS")

Toggle(DashboardPage, "TRACERS", "Lines")
Toggle(DashboardPage, "NAMES", "Names")
Toggle(DashboardPage, "SKELETON", "Skeleton")
Toggle(DashboardPage, "BOXES", "Boxes")
Toggle(DashboardPage, "RADAR", "Radar")

-- ===== PLAYERS =====

Section(PlayersPage, "PLAYER MANAGEMENT")

local PlayerSearch = Input(PlayersPage, "Search players by username...", "")
local TargetAllButton = Button(PlayersPage, "SELECT ALL PLAYERS")

local PlayerList = Instance.new("Frame")
PlayerList.Size = UDim2.new(1, 0, 0, 180)
PlayerList.BackgroundColor3 = Color3.fromRGB(24, 24, 31)
PlayerList.Parent = PlayersPage

Corner(PlayerList, 8)

local PlayerListScroll = Instance.new("ScrollingFrame")
PlayerListScroll.Size = UDim2.new(1, -8, 1, -8)
PlayerListScroll.Position = UDim2.fromOffset(4, 4)
PlayerListScroll.BackgroundTransparency = 1
PlayerListScroll.BorderSizePixel = 0
PlayerListScroll.ScrollBarThickness = 3
PlayerListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerListScroll.Parent = PlayerList

AddListLayout(PlayerListScroll, 4)

Section(PlayersPage, "RECENTLY SELECTED")

local RecentPlayersLabel = Label(PlayersPage, "No recently selected players", 10, Color3.fromRGB(155, 155, 165))
RecentPlayersLabel.Size = UDim2.new(1, 0, 0, 45)
RecentPlayersLabel.TextWrapped = true
RecentPlayersLabel.TextXAlignment = Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER INFORMATION")

local PlayerInfoLabel = Label(PlayersPage, "Select a player to view their information.", 10, Color3.fromRGB(160, 160, 170))
PlayerInfoLabel.Size = UDim2.new(1, 0, 0, 65)
PlayerInfoLabel.TextWrapped = true
PlayerInfoLabel.TextXAlignment = Enum.TextXAlignment.Left

local function AddRecentlySelected(player)
	for i = #RecentlySelected, 1, -1 do
		if RecentlySelected[i] == player.UserId then
			table.remove(RecentlySelected, i)
		end
	end

	table.insert(RecentlySelected, 1, player.UserId)

	while #RecentlySelected > 6 do
		table.remove(RecentlySelected)
	end
end

local function SelectPlayer(player)
	CurrentTarget = player.UserId
	AddRecentlySelected(player)
	TargetStat.Text = player.Name
	SetStatus("SELECTED " .. player.Name)
end

local function RefreshPlayers()
	ClearButtons(PlayerListScroll)

	local search = string.lower(PlayerSearch.Text)
	local count = 0

	for _, child in ipairs(PlayerListScroll:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local matches = search == ""
				or string.find(string.lower(player.Name), search, 1, true)
				or string.find(string.lower(player.DisplayName), search, 1, true)

			if matches then
				count += 1

				local teamName = player.Team and player.Team.Name or "No Team"
				local b = Button(PlayerListScroll, player.Name .. " • " .. teamName, 30)

				b.TextXAlignment = Enum.TextXAlignment.Left

				local padding = Instance.new("UIPadding")
				padding.PaddingLeft = UDim.new(0, 9)
				padding.Parent = b

				b.BackgroundColor3 = CurrentTarget == player.UserId and SelectedColor() or Color3.fromRGB(36, 36, 44)

				b.Activated:Connect(function()
					SelectPlayer(player)
					RefreshPlayers()
				end)
			end
		end
	end

	if count == 0 then
		local empty = Label(PlayerListScroll, "NO PLAYERS FOUND", 10, Color3.fromRGB(140, 140, 150))
		empty.Size = UDim2.new(1, 0, 0, 30)
	end
end

PlayerSearch:GetPropertyChangedSignal("Text"):Connect(RefreshPlayers)

TargetAllButton.Activated:Connect(function()
	CurrentTarget = "ALL"
	TargetStat.Text = "ALL"
	SetStatus("ALL PLAYERS SELECTED")
	RefreshPlayers()
end)

-- ===== VISUALS =====

Section(VisualsPage, "VISUAL CONTROLS")

Toggle(VisualsPage, "TRACERS", "Lines")
Toggle(VisualsPage, "PLAYER NAMES", "Names")
Toggle(VisualsPage, "SKELETON", "Skeleton")
Toggle(VisualsPage, "TEAM INFORMATION", "Teams")
Toggle(VisualsPage, "ANIMATED TRACERS", "Animated")

Section(VisualsPage, "TRACER CONFIGURATION")

NumberInput(VisualsPage, "Tracer thickness (0.1 - 8)", "TracerThickness", 0.1, 8)
NumberInput(VisualsPage, "Tracer transparency (0 - 0.95)", "TracerTransparency", 0, 0.95)

Section(VisualsPage, "SKELETON CONFIGURATION")

NumberInput(VisualsPage, "Skeleton thickness (0.1 - 8)", "SkeletonThickness", 0.1, 8)
NumberInput(VisualsPage, "Tracking smoothness (1 - 60)", "Smoothness", 1, 60)

-- ===== BOXES =====

Section(BoxesPage, "BOX ESP")
Note(BoxesPage, "Draws a 2D box around each tracked player. Color can follow your theme, the player's team, or plain white.", 38)

Toggle(BoxesPage, "BOXES", "Boxes")
NumberInput(BoxesPage, "Box thickness (0.5 - 6)", "BoxThickness", 0.5, 6)
CycleButton(BoxesPage, "BOX COLOR", "BoxColorMode", BoxColorModes)

-- ===== HEALTH =====

Section(HealthPage, "HEALTH DISPLAY")
Note(HealthPage, "Shows a health bar beside each player. The bar fades from green to red as health drops.", 38)

Toggle(HealthPage, "HEALTH BAR", "HealthBar")
Toggle(HealthPage, "HEALTH NUMBER", "HealthText")
NumberInput(HealthPage, "Bar width (2 - 10)", "HealthBarWidth", 2, 10)

-- ===== DISTANCE =====

Section(DistancePage, "DISTANCE DISPLAY")
Note(DistancePage, "Shows how far each player is from you, under their box. Meters use 1 stud = 0.28 m.", 38)

Toggle(DistancePage, "DISTANCE LABEL", "Distance")
CycleButton(DistancePage, "UNITS", "DistanceUnit", DistanceUnits)
NumberInput(DistancePage, "Label text size (8 - 18)", "DistanceTextSize", 8, 18)

-- ===== FILTERS =====

Section(FiltersPage, "FILTERS")
Note(FiltersPage, "Limit who is drawn. Filters apply to tracers, boxes, names, health, distance and the skeleton.", 38)

NumberInput(FiltersPage, "Max distance in studs (0 = unlimited)", "MaxDistance", 0, 10000)
Toggle(FiltersPage, "HIDE TEAMMATES", "HideTeammates")

-- ===== RADAR =====

Section(RadarPage, "RADAR")
Note(RadarPage, "A circular minimap in the top-right corner. Up is the direction your camera faces. The selected player shows as a larger white dot.", 50)

Toggle(RadarPage, "RADAR", "Radar")
NumberInput(RadarPage, "Radar size in pixels (80 - 300)", "RadarSize", 80, 300)
NumberInput(RadarPage, "Radar range in studs (30 - 1000)", "RadarRange", 30, 1000)

-- ===== KEYBINDS =====

Section(KeybindsPage, "HOTKEYS")
Note(KeybindsPage, "Click a button, then press a key. ESC clears the binding. Hotkeys are ignored while typing in a text box.", 38)

for _, action in ipairs(KeybindActions) do
	local b = Button(KeybindsPage, "")

	AddRefresher(function()
		if ListeningFor == action.id then
			b.Text = action.label .. ": PRESS A KEY... (ESC = CLEAR)"
		else
			local key = Keybinds[action.id]
			b.Text = action.label .. ": " .. (key and key.Name or "NONE")
		end
	end)

	b.Activated:Connect(function()
		ListeningFor = action.id
		RefreshAll()
	end)
end

local ResetKeybindsButton = Button(KeybindsPage, "RESET HOTKEYS")

ResetKeybindsButton.Activated:Connect(function()
	ListeningFor = nil

	for _, action in ipairs(KeybindActions) do
		Keybinds[action.id] = DefaultKeybinds[action.id] or false
	end

	RefreshAll()
	SetStatus("HOTKEYS RESET")
end)

-- ===== CONFIG =====

Section(ConfigPage, "PROFILE SLOTS (THIS SESSION)")

local Slots = {}

local function Snapshot()
	local copy = {}

	for key, value in pairs(Settings) do
		copy[key] = value
	end

	return copy
end

local function ApplySettingsTable(data)
	local applied = 0

	for key, default in pairs(Defaults) do
		local value = data[key]

		if value ~= nil and type(value) == type(default) then
			if type(value) == "number" then
				if value ~= value then
					value = nil
				elseif Limits[key] then
					value = math.clamp(value, Limits[key][1], Limits[key][2])
				end
			elseif key == "Theme" and not Themes[value] then
				value = nil
			elseif key == "BoxColorMode" and not table.find(BoxColorModes, value) then
				value = nil
			elseif key == "DistanceUnit" and not table.find(DistanceUnits, value) then
				value = nil
			elseif key == "Title" then
				value = string.sub(value, 1, 25)
			end

			if value ~= nil then
				Settings[key] = value
				applied += 1
			end
		end
	end

	RefreshAll()
	return applied
end

for i = 1, 3 do
	local row = ButtonRow(ConfigPage)

	local saveButton = Button(row, "SAVE SLOT " .. i)
	saveButton.LayoutOrder = 1

	local loadButton = Button(row, "LOAD SLOT " .. i)
	loadButton.LayoutOrder = 2

	saveButton.Activated:Connect(function()
		Slots[i] = Snapshot()
		SetStatus("SAVED SLOT " .. i)
	end)

	loadButton.Activated:Connect(function()
		if Slots[i] then
			ApplySettingsTable(Slots[i])
			SetStatus("LOADED SLOT " .. i)
		else
			SetStatus("SLOT " .. i .. " IS EMPTY")
		end
	end)
end

Section(ConfigPage, "EXPORT / IMPORT")
Note(ConfigPage, "Export your settings as text to keep or share. Paste text into the box and press Import to load it.", 38)

local ConfigBox = Instance.new("TextBox")
ConfigBox.Size = UDim2.new(1, 0, 0, 100)
ConfigBox.BackgroundColor3 = Color3.fromRGB(29, 29, 37)
ConfigBox.PlaceholderText = "Exported settings appear here. Paste settings here to import."
ConfigBox.PlaceholderColor3 = Color3.fromRGB(135, 135, 145)
ConfigBox.Text = ""
ConfigBox.TextColor3 = Color3.new(1, 1, 1)
ConfigBox.TextSize = 9
ConfigBox.Font = Enum.Font.Code
ConfigBox.TextWrapped = true
ConfigBox.MultiLine = true
ConfigBox.ClearTextOnFocus = false
ConfigBox.TextXAlignment = Enum.TextXAlignment.Left
ConfigBox.TextYAlignment = Enum.TextYAlignment.Top
ConfigBox.Parent = ConfigPage

Corner(ConfigBox, 6)

local ConfigRow = ButtonRow(ConfigPage)

local ExportButton = Button(ConfigRow, "EXPORT SETTINGS")
ExportButton.LayoutOrder = 1

local ImportButton = Button(ConfigRow, "IMPORT SETTINGS")
ImportButton.LayoutOrder = 2

ExportButton.Activated:Connect(function()
	local ok, result = pcall(function()
		return HttpService:JSONEncode(Snapshot())
	end)

	if ok then
		ConfigBox.Text = result
		SetStatus("SETTINGS EXPORTED")
	else
		SetError(result)
	end
end)

ImportButton.Activated:Connect(function()
	local ok, result = pcall(function()
		return HttpService:JSONDecode(ConfigBox.Text)
	end)

	if ok and type(result) == "table" then
		local applied = ApplySettingsTable(result)
		SetStatus("IMPORTED " .. applied .. " SETTINGS")
	else
		SetStatus("IMPORT FAILED: INVALID SETTINGS TEXT")
	end
end)

-- ===== LOG =====

Section(LogPage, "EVENT LOG")
Note(LogPage, "Newest events first. You can select and copy text from the box.", 24)

local LogBox = Instance.new("TextBox")
LogBox.Size = UDim2.new(1, 0, 0, 190)
LogBox.BackgroundColor3 = Color3.fromRGB(24, 24, 31)
LogBox.Text = ""
LogBox.TextColor3 = Color3.fromRGB(215, 215, 225)
LogBox.TextSize = 9
LogBox.Font = Enum.Font.Code
LogBox.TextWrapped = true
LogBox.MultiLine = true
LogBox.TextEditable = false
LogBox.ClearTextOnFocus = false
LogBox.TextXAlignment = Enum.TextXAlignment.Left
LogBox.TextYAlignment = Enum.TextYAlignment.Top
LogBox.Parent = LogPage

Corner(LogBox, 6)

local ClearLogButton = Button(LogPage, "CLEAR LOG")

ClearLogButton.Activated:Connect(function()
	LogLines = {}
	LogDirty = true
end)

-- ===== SETTINGS =====

Section(SettingsPage, "INTERFACE SETTINGS")

local SettingsSearch = Input(SettingsPage, "Search settings...", "")
local SettingsItems = {}

local function RegisterSetting(name, object)
	SettingsItems[name] = object
	return object
end

local WidthInput
local HeightInput
local CompactButton

local function ResizeWindow(width, height)
	CurrentWidth = math.clamp(width, MinWidth, MaxWidth)
	CurrentHeight = math.clamp(height, MinHeight, MaxHeight)

	Window.Size = UDim2.fromOffset(CurrentWidth, CurrentHeight)

	if WidthInput then
		WidthInput.Text = tostring(math.floor(CurrentWidth))
	end

	if HeightInput then
		HeightInput.Text = tostring(math.floor(CurrentHeight))
	end

	if CompactButton then
		CompactButton.Text = (CurrentWidth == 390 and CurrentHeight == 290)
			and "COMPACT MODE: ON" or "COMPACT MODE: OFF"
	end
end

local function ApplyTheme()
	Accent = Themes[Settings.Theme] or Themes.RED

	for _, entry in ipairs(AccentBound) do
		if entry.Object and entry.Object.Parent then
			entry.Object[entry.Property] = Accent
		end
	end

	UpdateNavigationColors()
	RefreshPlayers()
end

local function ApplyInterface()
	Scale.Scale = Settings.GUIScale
	Window.BackgroundTransparency = Settings.PanelTransparency
	WindowTitle.Text = Settings.Title
	ApplyTheme()
end

AddRefresher(ApplyInterface)

local TitleBox = RegisterSetting("Title", Input(SettingsPage, "Custom title (max 25 characters)", Settings.Title))

AddRefresher(function()
	TitleBox.Text = Settings.Title
end)

TitleBox.FocusLost:Connect(function()
	local text = string.sub(TitleBox.Text, 1, 25)

	if text == "" then
		text = Defaults.Title
	end

	Settings.Title = text
	RefreshAll()
end)

RegisterSetting("Scale", NumberInput(SettingsPage, "GUI scale (0.65 - 1.4)", "GUIScale", 0.65, 1.4))
RegisterSetting("Transparency", NumberInput(SettingsPage, "Panel transparency (0 - 0.8)", "PanelTransparency", 0, 0.8))

local ThemeButton = RegisterSetting("Theme", Button(SettingsPage, "THEME: RED"))

AddRefresher(function()
	ThemeButton.Text = "THEME: " .. Settings.Theme
end)

ThemeButton.Activated:Connect(function()
	local index = table.find(ThemeNames, Settings.Theme) or 0
	Settings.Theme = ThemeNames[index % #ThemeNames + 1]
	RefreshAll()
end)

CompactButton = RegisterSetting("Compact", Button(SettingsPage, "COMPACT MODE: OFF"))

CompactButton.Activated:Connect(function()
	if CurrentWidth == 390 and CurrentHeight == 290 then
		ResizeWindow(DefaultWidth, DefaultHeight)
	else
		ResizeWindow(390, 290)
	end
end)

RegisterSetting("Expand", Button(SettingsPage, "EXPANDED MODE")).Activated:Connect(function()
	ResizeWindow(560, 420)
end)

RegisterSetting("FPS", Toggle(SettingsPage, "FPS DISPLAY", "FPS"))
RegisterSetting("PlayerCounter", Toggle(SettingsPage, "PLAYER COUNTER", "PlayerCounter"))

Section(SettingsPage, "CUSTOM WINDOW SIZE")

WidthInput = Input(SettingsPage, "Window width (360 - 800)", CurrentWidth)
HeightInput = Input(SettingsPage, "Window height (260 - 600)", CurrentHeight)

local ApplySizeButton = Button(SettingsPage, "APPLY CUSTOM SIZE")

ApplySizeButton.Activated:Connect(function()
	local width = ReadDecimal(WidthInput.Text, nil, MinWidth, MaxWidth)
	local height = ReadDecimal(HeightInput.Text, nil, MinHeight, MaxHeight)

	if not width or not height then
		SetStatus("ENTER VALID WIDTH AND HEIGHT")
		return
	end

	ResizeWindow(width, height)
	SetStatus("CUSTOM WINDOW SIZE APPLIED")
end)

local ResetSizeButton = Button(SettingsPage, "RESET WINDOW SIZE")

ResetSizeButton.Activated:Connect(function()
	ResizeWindow(DefaultWidth, DefaultHeight)
	SetStatus("WINDOW SIZE RESET")
end)

RegisterSetting("Reset", Button(SettingsPage, "RESET ALL SETTINGS")).Activated:Connect(function()
	for key, value in pairs(Defaults) do
		Settings[key] = value
	end

	for _, action in ipairs(KeybindActions) do
		Keybinds[action.id] = DefaultKeybinds[action.id] or false
	end

	ListeningFor = nil
	CurrentTarget = "ALL"
	TargetStat.Text = "ALL"

	ResizeWindow(DefaultWidth, DefaultHeight)
	RefreshAll()
	SetStatus("SETTINGS RESET")
end)

SettingsSearch:GetPropertyChangedSignal("Text"):Connect(function()
	local query = string.lower(SettingsSearch.Text)

	for name, object in pairs(SettingsItems) do
		object.Visible = query == "" or string.find(string.lower(name), query, 1, true) ~= nil
	end
end)

-- ===== DEBUG =====

Section(DebugPage, "SYSTEM DIAGNOSTICS")

local function DebugLabel(text, height)
	local l = Label(DebugPage, text, 10)
	l.Size = UDim2.new(1, 0, 0, height or 20)
	l.TextXAlignment = Enum.TextXAlignment.Left
	return l
end

local DebugStatus = Label(DebugPage, "SYSTEM: RUNNING", 11, Color3.fromRGB(90, 235, 130), Enum.Font.GothamBold)
DebugStatus.Size = UDim2.new(1, 0, 0, 25)
DebugStatus.TextXAlignment = Enum.TextXAlignment.Left

local DebugFPS = DebugLabel("FPS: --")
local DebugPlayerCount = DebugLabel("PLAYERS: 0")
local DebugTrackerCount = DebugLabel("TRACKERS: 0")
local DebugVisible = DebugLabel("DRAWN PLAYERS: 0")
local DebugFrameCost = DebugLabel("FRAME COST: -- ms")

local DebugLastError = DebugLabel("LAST ERROR: NONE", 50)
DebugLastError.TextWrapped = true
DebugLastError.TextYAlignment = Enum.TextYAlignment.Top

-- ===== window controls =====

local Reopen = Button(Gui, "H3", 43)

Reopen.Name = "ReopenButton"
Reopen.Size = UDim2.fromOffset(43, 43)
Reopen.Position = UDim2.new(0, 15, 0.5, 0)
Reopen.BackgroundColor3 = Color3.fromRGB(20, 18, 23)
Reopen.TextSize = 15
Reopen.Font = Enum.Font.GothamBlack
Reopen.Visible = false
Reopen.ZIndex = 50
Reopen.Active = true
Bind(Reopen, "TextColor3")
Bind(Stroke(Reopen, Accent, 1.5), "Color")

local function CloseGUI()
	PanelPosition = Window.Position
	Window.Visible = false
	Reopen.Visible = true
end

local function ReopenGUI()
	Window.Position = PanelPosition
	Window.Visible = true
	Reopen.Visible = false
end

local function ToggleMenu()
	if Window.Visible then
		CloseGUI()
	else
		ReopenGUI()
	end
end

CloseButton.Activated:Connect(CloseGUI)
MinimizeButton.Activated:Connect(CloseGUI)

local reopenDragging = false
local reopenMoved = false
local reopenStart = nil
local reopenStartPosition = nil

Reopen.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		reopenDragging = true
		reopenMoved = false
		reopenStart = input.Position
		reopenStartPosition = Reopen.Position
	end
end)

Connect(UserInputService.InputChanged, function(input)
	if not reopenDragging then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		local delta = (input.Position - reopenStart) / Settings.GUIScale

		if delta.Magnitude > 6 then
			reopenMoved = true
		end

		if reopenMoved then
			local camera = workspace.CurrentCamera
			local viewport = camera and camera.ViewportSize

			local newX = reopenStartPosition.X.Offset + delta.X
			local newY = reopenStartPosition.Y.Offset + delta.Y

			if viewport then
				newX = math.clamp(newX, 0, viewport.X / Settings.GUIScale - Reopen.Size.X.Offset)
				newY = math.clamp(newY, 0, viewport.Y / Settings.GUIScale - Reopen.Size.Y.Offset)
			end

			Reopen.Position = UDim2.fromOffset(newX, newY)
		end
	end
end)

Connect(UserInputService.InputEnded, function(input)
	if not reopenDragging then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		local wasMoved = reopenMoved
		reopenDragging = false

		if not wasMoved then
			ReopenGUI()
		end
	end
end)

local dragging = false
local dragStart = nil
local dragStartPosition = nil

Topbar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		local buttonsLeft = MinimizeButton.AbsolutePosition.X - 5

		if input.Position.X >= buttonsLeft then
			return
		end

		dragging = true
		dragStart = input.Position
		dragStartPosition = Window.Position
	end
end)

Connect(UserInputService.InputChanged, function(input)
	if not dragging then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		local delta = (input.Position - dragStart) / Settings.GUIScale

		Window.Position = UDim2.new(
			dragStartPosition.X.Scale,
			dragStartPosition.X.Offset + delta.X,
			dragStartPosition.Y.Scale,
			dragStartPosition.Y.Offset + delta.Y
		)

		PanelPosition = Window.Position
	end
end)

Connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		dragging = false
		PanelPosition = Window.Position
	end
end)

local ResizeHandle = Instance.new("TextButton")

ResizeHandle.Name = "ResizeHandle"
ResizeHandle.Size = UDim2.fromOffset(27, 27)
ResizeHandle.AnchorPoint = Vector2.new(1, 1)
ResizeHandle.Position = UDim2.new(1, -5, 1, -5)
ResizeHandle.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
ResizeHandle.Text = "◢"
ResizeHandle.TextSize = 15
ResizeHandle.Font = Enum.Font.GothamBold
ResizeHandle.ZIndex = 20
ResizeHandle.Parent = Window
Bind(ResizeHandle, "TextColor3")

Corner(ResizeHandle, 5)
Bind(Stroke(ResizeHandle, Accent, 1), "Color")

local resizing = false
local resizeStart = nil
local startWidth = nil
local startHeight = nil

ResizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		resizing = true
		resizeStart = input.Position
		startWidth = CurrentWidth
		startHeight = CurrentHeight
	end
end)

Connect(UserInputService.InputChanged, function(input)
	if not resizing then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then

		local delta = (input.Position - resizeStart) / Settings.GUIScale
		ResizeWindow(startWidth + delta.X, startHeight + delta.Y)
	end
end)

Connect(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then

		resizing = false
	end
end)

-- ===== hotkeys =====

Connect(UserInputService.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	if ListeningFor then
		local id = ListeningFor
		ListeningFor = nil

		if input.KeyCode == Enum.KeyCode.Escape then
			Keybinds[id] = false
		else
			Keybinds[id] = input.KeyCode
		end

		RefreshAll()
		return
	end

	if UserInputService:GetFocusedTextBox() then
		return
	end

	for _, action in ipairs(KeybindActions) do
		local key = Keybinds[action.id]

		if key and input.KeyCode == key then
			if action.id == "ToggleMenu" then
				ToggleMenu()
			else
				Settings[action.id] = not Settings[action.id]
				RefreshAll()
				Log(action.label .. " " .. OnOff(Settings[action.id]) .. " (hotkey)")
			end
		end
	end
end)

-- ===== skeleton =====

local function CreateSkeleton()
	local bones = {}

	for i = 1, #R15Bones do
		local bone = Instance.new("Frame")

		bone.Name = "SkeletonBone"
		bone.AnchorPoint = Vector2.new(0.5, 0.5)
		bone.BackgroundColor3 = Color3.new(1, 1, 1)
		bone.BorderSizePixel = 0
		bone.Size = UDim2.fromOffset(0, Settings.SkeletonThickness)
		bone.Visible = false
		bone.ZIndex = 4
		bone.Parent = Overlay

		bones[i] = bone
	end

	return bones
end

local function HideSkeleton(bones)
	for _, bone in ipairs(bones) do
		bone.Visible = false
	end
end

local function UpdateSkeleton(character, bones, camera)
	if not Settings.Skeleton then
		HideSkeleton(bones)
		return
	end

	local isR15 = character:FindFirstChild("UpperTorso") ~= nil
	local connections = isR15 and R15Bones or R6Bones

	for i, bone in ipairs(bones) do
		local connection = connections[i]

		if not connection then
			bone.Visible = false
			continue
		end

		local partA = character:FindFirstChild(connection[1])
		local partB = character:FindFirstChild(connection[2])

		if not partA or not partB then
			bone.Visible = false
			continue
		end

		local posA = camera:WorldToViewportPoint(partA.Position)
		local posB = camera:WorldToViewportPoint(partB.Position)

		if posA.Z <= 0 or posB.Z <= 0 then
			bone.Visible = false
			continue
		end

		local a = Vector2.new(posA.X, posA.Y)
		local b = Vector2.new(posB.X, posB.Y)
		local difference = b - a

		bone.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		bone.Size = UDim2.fromOffset(difference.Magnitude, Settings.SkeletonThickness)
		bone.Rotation = math.deg(math.atan2(difference.Y, difference.X))
		bone.Visible = true
	end
end

-- ===== screen box (used by boxes, health, distance, names) =====

local function GetScreenBox(character, root, humanoid, camera)
	local head = character:FindFirstChild("Head")
	local isR15 = character:FindFirstChild("UpperTorso") ~= nil

	local topWorld
	if head then
		topWorld = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.15, 0)
	else
		topWorld = root.Position + Vector3.new(0, 2.6, 0)
	end

	local legOffset = isR15 and (humanoid.HipHeight + root.Size.Y / 2) or 3
	local bottomWorld = root.Position - Vector3.new(0, legOffset + 0.1, 0)

	local top = camera:WorldToViewportPoint(topWorld)
	local bottom = camera:WorldToViewportPoint(bottomWorld)

	if top.Z <= 0 or bottom.Z <= 0 then
		return nil
	end

	local height = math.abs(bottom.Y - top.Y)

	if height < 4 then
		return nil
	end

	local width = height * 0.55
	local centerX = (top.X + bottom.X) / 2

	return centerX - width / 2, math.min(top.Y, bottom.Y), width, height, centerX
end

local function ColorFor(player)
	local mode = Settings.BoxColorMode

	if mode == "TEAM" then
		if player.Team then
			return player.TeamColor.Color
		end

		return Color3.new(1, 1, 1)
	elseif mode == "WHITE" then
		return Color3.new(1, 1, 1)
	end

	return Accent
end

-- ===== trackers =====

local function HideOverlay(data)
	data.Line.Visible = false
	data.Name.Visible = false
	data.Box.Visible = false
	data.HealthBack.Visible = false
	data.HealthText.Visible = false
	data.Distance.Visible = false
	HideSkeleton(data.Skeleton)
end

local function HideAll(data)
	HideOverlay(data)
	data.Dot.Visible = false
end

local function CreateTracker(player)
	if Trackers[player] then
		return
	end

	local line = Instance.new("Frame")
	line.Name = "Tracer_" .. player.Name
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = Accent
	line.BorderSizePixel = 0
	line.Size = UDim2.fromOffset(0, Settings.TracerThickness)
	line.Visible = false
	line.ZIndex = 5
	line.Parent = Overlay

	local name = Instance.new("TextLabel")
	name.Name = "PlayerName_" .. player.Name
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Size = UDim2.fromOffset(150, 25)
	name.BackgroundColor3 = Color3.fromRGB(18, 18, 23)
	name.BackgroundTransparency = 0.1
	name.TextColor3 = Accent
	name.TextSize = 10
	name.Font = Enum.Font.GothamBold
	name.Text = player.Name
	name.Visible = false
	name.ZIndex = 6
	name.Parent = Overlay

	Corner(name, 5)
	Stroke(name, Accent, 0.8)

	local box = Instance.new("Frame")
	box.Name = "Box_" .. player.Name
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Visible = false
	box.ZIndex = 3
	box.Parent = Overlay

	local boxStroke = Instance.new("UIStroke")
	boxStroke.Thickness = Settings.BoxThickness
	boxStroke.Color = Accent
	boxStroke.Parent = box

	local healthBack = Instance.new("Frame")
	healthBack.Name = "HealthBar_" .. player.Name
	healthBack.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	healthBack.BackgroundTransparency = 0.2
	healthBack.BorderSizePixel = 0
	healthBack.Visible = false
	healthBack.ZIndex = 3
	healthBack.Parent = Overlay

	local healthFill = Instance.new("Frame")
	healthFill.AnchorPoint = Vector2.new(0, 1)
	healthFill.Position = UDim2.new(0, 1, 1, -1)
	healthFill.Size = UDim2.new(1, -2, 1, -2)
	healthFill.BackgroundColor3 = Color3.fromRGB(80, 230, 110)
	healthFill.BorderSizePixel = 0
	healthFill.ZIndex = 4
	healthFill.Parent = healthBack

	local healthText = Instance.new("TextLabel")
	healthText.Name = "HealthText_" .. player.Name
	healthText.AnchorPoint = Vector2.new(1, 0.5)
	healthText.Size = UDim2.fromOffset(30, 12)
	healthText.BackgroundTransparency = 1
	healthText.TextColor3 = Color3.new(1, 1, 1)
	healthText.TextStrokeTransparency = 0.4
	healthText.TextSize = 9
	healthText.Font = Enum.Font.GothamBold
	healthText.TextXAlignment = Enum.TextXAlignment.Right
	healthText.Visible = false
	healthText.ZIndex = 6
	healthText.Parent = Overlay

	local distanceLabel = Instance.new("TextLabel")
	distanceLabel.Name = "Distance_" .. player.Name
	distanceLabel.AnchorPoint = Vector2.new(0.5, 0)
	distanceLabel.Size = UDim2.fromOffset(120, 14)
	distanceLabel.BackgroundTransparency = 1
	distanceLabel.TextColor3 = Color3.new(1, 1, 1)
	distanceLabel.TextStrokeTransparency = 0.3
	distanceLabel.TextSize = Settings.DistanceTextSize
	distanceLabel.Font = Enum.Font.GothamBold
	distanceLabel.Visible = false
	distanceLabel.ZIndex = 6
	distanceLabel.Parent = Overlay

	local dot = Instance.new("Frame")
	dot.Name = "Dot_" .. player.Name
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = Accent
	dot.BorderSizePixel = 0
	dot.Visible = false
	dot.ZIndex = 2
	dot.Parent = Radar

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = dot

	Trackers[player] = {
		Line = line,
		Name = name,
		Box = box,
		BoxStroke = boxStroke,
		HealthBack = healthBack,
		HealthFill = healthFill,
		HealthText = healthText,
		Distance = distanceLabel,
		Dot = dot,
		Position = nil,
		Skeleton = CreateSkeleton(),
	}

	PlayerStates[player] = {
		Respawns = 0,
		Team = player.Team and player.Team.Name or "No Team",
	}

	player.CharacterRemoving:Connect(function()
		local data = Trackers[player]

		if data then
			data.Position = nil
			HideAll(data)
			SetStatus(player.Name .. " RESPAWNING")
		end
	end)

	player.CharacterAdded:Connect(function()
		local state = PlayerStates[player]

		if state then
			state.Respawns += 1
		end

		local data = Trackers[player]

		if data then
			data.Position = nil
			HideAll(data)
		end

		SetStatus(player.Name .. " RESPAWNED")
	end)
end

local function RemoveTracker(player)
	local data = Trackers[player]

	if data then
		for _, key in ipairs({"Line", "Name", "Box", "HealthBack", "HealthText", "Distance", "Dot"}) do
			data[key]:Destroy()
		end

		for _, bone in ipairs(data.Skeleton) do
			bone:Destroy()
		end

		Trackers[player] = nil
	end

	PlayerStates[player] = nil

	for i = #RecentlySelected, 1, -1 do
		if RecentlySelected[i] == player.UserId then
			table.remove(RecentlySelected, i)
		end
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	if player ~= LocalPlayer then
		CreateTracker(player)
	end
end

Connect(Players.PlayerAdded, function(player)
	if player ~= LocalPlayer then
		CreateTracker(player)
		RefreshPlayers()
		SetStatus(player.Name .. " JOINED")
	end
end)

Connect(Players.PlayerRemoving, function(player)
	if player == LocalPlayer then
		return
	end

	if CurrentTarget == player.UserId then
		CurrentTarget = "ALL"
		TargetStat.Text = "ALL"
	end

	RemoveTracker(player)
	RefreshPlayers()
	SetStatus(player.Name .. " LEFT")
end)

-- ===== render loop =====

Connect(RunService.RenderStepped, function(dt)
	if not Running then
		return
	end

	local started = os.clock()

	local success, err = pcall(function()
		local camera = workspace.CurrentCamera

		if not camera then
			return
		end

		FrameCount += 1
		FPSTimer += dt

		if FPSTimer >= 1 then
			FPSValue = math.floor(FrameCount / FPSTimer)
			FrameCount = 0
			FPSTimer = 0
		end

		if CurrentStatus ~= "SYSTEM READY" and os.clock() > StatusExpires then
			CurrentStatus = "SYSTEM READY"
		end

		local playerCount = math.max(0, #Players:GetPlayers() - 1)

		PlayerStat.Text = Settings.PlayerCounter and tostring(playerCount) or "--"
		FPSStat.Text = Settings.FPS and tostring(FPSValue) or "--"

		DebugFPS.Text = "FPS: " .. FPSValue
		DebugPlayerCount.Text = "PLAYERS: " .. playerCount
		DebugFrameCost.Text = string.format("FRAME COST: %.2f ms", FrameCost)

		StatusText.Text = CurrentStatus
		StatusDescription.Text = "Live player tracking status"

		if LogDirty then
			LogDirty = false

			local lines = {}

			for i = #LogLines, math.max(1, #LogLines - 15), -1 do
				table.insert(lines, LogLines[i])
			end

			LogBox.Text = table.concat(lines, "\n")
		end

		local recent = {}

		for _, userId in ipairs(RecentlySelected) do
			local player = Players:GetPlayerByUserId(userId)

			if player then
				table.insert(recent, player.Name)
			end
		end

		RecentPlayersLabel.Text = #recent > 0 and table.concat(recent, " • ") or "No recently selected players"

		if CurrentTarget ~= "ALL" then
			local selected = Players:GetPlayerByUserId(CurrentTarget)

			if selected then
				local state = PlayerStates[selected]
				local teamName = selected.Team and selected.Team.Name or "No Team"
				local respawns = state and state.Respawns or 0

				PlayerInfoLabel.Text =
					"Username: " .. selected.Name
					.. "\nDisplay name: " .. selected.DisplayName
					.. "\nTeam: " .. teamName
					.. "\nRespawns this session: " .. respawns
			else
				PlayerInfoLabel.Text = "Selected player is no longer connected."
			end
		else
			PlayerInfoLabel.Text = "All players are currently selected."
		end

		local trackerCount = 0

		for _ in pairs(Trackers) do
			trackerCount += 1
		end

		DebugTrackerCount.Text = "TRACKERS: " .. trackerCount
		DebugLastError.Text = "LAST ERROR: " .. LastError
		DebugStatus.Text = "SYSTEM: RUNNING"

		-- radar frame
		Radar.Visible = Settings.Radar
		Radar.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)

		local character = LocalPlayer.Character
		local myRoot = character and character:FindFirstChild("HumanoidRootPart")

		if not myRoot then
			for _, data in pairs(Trackers) do
				HideAll(data)
			end

			DebugVisible.Text = "DRAWN PLAYERS: 0"
			return
		end

		local viewport = camera.ViewportSize
		local origin3D = camera:WorldToViewportPoint(myRoot.Position)
		local origin = Vector2.new(origin3D.X, origin3D.Y)

		if origin3D.Z <= 0 then
			origin = Vector2.new(viewport.X / 2, viewport.Y * 0.85)
		end

		-- radar orientation (up = camera forward)
		local look = camera.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)

		if forward.Magnitude > 0.01 then
			forward = forward.Unit
		else
			forward = Vector3.new(0, 0, -1)
		end

		local right = Vector3.new(-forward.Z, 0, forward.X)
		local radarRadius = Settings.RadarSize / 2 - 5
		local radarRange = Settings.RadarRange

		local alpha = 1 - math.exp(-Settings.Smoothness * dt)
		local visibleCount = 0
		local maxDistance = Settings.MaxDistance
		local myTeam = LocalPlayer.Team

		for player, data in pairs(Trackers) do
			local targetCharacter = player.Character
			local root = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
			local humanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")

			if not root or not humanoid or humanoid.Health <= 0 then
				HideAll(data)
				continue
			end

			local isSelected = CurrentTarget == player.UserId
			local isTeammate = myTeam ~= nil and player.Team == myTeam
			local hiddenByTeam = Settings.HideTeammates and isTeammate
			local distance = (root.Position - myRoot.Position).Magnitude

			-- radar dot
			if Settings.Radar and not hiddenByTeam then
				local rel = root.Position - myRoot.Position
				local px = rel:Dot(right) / radarRange * radarRadius
				local py = -rel:Dot(forward) / radarRange * radarRadius
				local magnitude = math.sqrt(px * px + py * py)

				if magnitude > radarRadius then
					px = px / magnitude * radarRadius
					py = py / magnitude * radarRadius
				end

				local dotSize = isSelected and 9 or 6

				data.Dot.Size = UDim2.fromOffset(dotSize, dotSize)
				data.Dot.Position = UDim2.new(0.5, px, 0.5, py)
				data.Dot.BackgroundColor3 = isSelected and Color3.new(1, 1, 1) or ColorFor(player)
				data.Dot.Visible = true
			else
				data.Dot.Visible = false
			end

			local allowed = (CurrentTarget == "ALL" or isSelected)
				and not hiddenByTeam
				and (maxDistance <= 0 or distance <= maxDistance)

			if not allowed then
				HideOverlay(data)
				continue
			end

			local point = camera:WorldToViewportPoint(root.Position)

			if point.Z <= 0
				or point.X < 0
				or point.X > viewport.X
				or point.Y < 0
				or point.Y > viewport.Y then

				HideOverlay(data)
				continue
			end

			visibleCount += 1

			-- tracer
			local target = Vector2.new(point.X, point.Y)

			if not data.Position then
				data.Position = target
			else
				data.Position = data.Position:Lerp(target, alpha)
			end

			local difference = data.Position - origin
			local transparency = Settings.TracerTransparency

			if Settings.Animated then
				transparency = math.clamp(
					transparency + math.sin(os.clock() * 4) * 0.18 + 0.18,
					0,
					0.95
				)
			end

			data.Line.Position = UDim2.fromOffset(
				(origin.X + data.Position.X) / 2,
				(origin.Y + data.Position.Y) / 2
			)

			data.Line.Size = UDim2.fromOffset(difference.Magnitude, Settings.TracerThickness)
			data.Line.Rotation = math.deg(math.atan2(difference.Y, difference.X))
			data.Line.BackgroundColor3 = Accent
			data.Line.BackgroundTransparency = transparency
			data.Line.Visible = Settings.Lines

			-- box geometry shared by boxes / health / distance / names
			local left, top, width, height, centerX = GetScreenBox(targetCharacter, root, humanoid, camera)

			-- box
			if Settings.Boxes and left then
				data.Box.Position = UDim2.fromOffset(left, top)
				data.Box.Size = UDim2.fromOffset(width, height)
				data.BoxStroke.Thickness = Settings.BoxThickness
				data.BoxStroke.Color = ColorFor(player)
				data.Box.Visible = true
			else
				data.Box.Visible = false
			end

			-- health
			if (Settings.HealthBar or Settings.HealthText) and left then
				local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
				local barWidth = Settings.HealthBarWidth

				if Settings.HealthBar then
					data.HealthBack.Position = UDim2.fromOffset(left - barWidth - 3, top)
					data.HealthBack.Size = UDim2.fromOffset(barWidth, height)
					data.HealthFill.Size = UDim2.new(1, -2, ratio, -2 * ratio)
					data.HealthFill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 0.85, 1)
					data.HealthBack.Visible = true
				else
					data.HealthBack.Visible = false
				end

				if Settings.HealthText then
					data.HealthText.Position = UDim2.fromOffset(
						left - barWidth - 6,
						top + height * (1 - ratio)
					)

					data.HealthText.Text = tostring(math.floor(humanoid.Health + 0.5))
					data.HealthText.Visible = true
				else
					data.HealthText.Visible = false
				end
			else
				data.HealthBack.Visible = false
				data.HealthText.Visible = false
			end

			-- distance
			if Settings.Distance and left then
				local useMeters = Settings.DistanceUnit == "METERS"
				local shown = useMeters and distance * 0.28 or distance

				data.Distance.Position = UDim2.fromOffset(centerX, top + height + 2)
				data.Distance.TextSize = Settings.DistanceTextSize
				data.Distance.Text = string.format("%d %s", math.floor(shown + 0.5), useMeters and "m" or "studs")
				data.Distance.Visible = true
			else
				data.Distance.Visible = false
			end

			-- name
			local teamName = player.Team and player.Team.Name or "No Team"
			local teamText = Settings.Teams and (" | " .. teamName) or ""

			if left then
				data.Name.Position = UDim2.fromOffset(centerX, top - 4)
			else
				data.Name.Position = UDim2.fromOffset(data.Position.X, data.Position.Y - 7)
			end

			data.Name.Text = player.Name .. teamText
			data.Name.TextColor3 = Accent
			data.Name.Visible = Settings.Names

			local outline = data.Name:FindFirstChildOfClass("UIStroke")

			if outline then
				outline.Color = Accent
			end

			UpdateSkeleton(targetCharacter, data.Skeleton, camera)

			local state = PlayerStates[player]

			if state then
				state.Team = teamName
			end
		end

		DebugVisible.Text = "DRAWN PLAYERS: " .. visibleCount

		if CurrentStatus == "SYSTEM READY" then
			StatusText.Text = "TRACKING • " .. visibleCount .. " PLAYERS"
		end

		for player in pairs(Trackers) do
			if player.Parent ~= Players then
				RemoveTracker(player)
			end
		end
	end)

	if not success then
		SetError(err)
	end

	FrameCost = (os.clock() - started) * 1000
end)

Gui.Destroying:Connect(function()
	Running = false

	for _, connection in ipairs(Connections) do
		connection:Disconnect()
	end

	Overlay:Destroy()
end)

RefreshAll()
RefreshPlayers()
SwitchPage("DASHBOARD")
Log("H3AD SH0T loaded")

print("H3AD SH0T LOADED SUCCESSFULLY")
