local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

GUIScale = 1,
PanelTransparency = 0,
Theme = "RED",
Title = "H3AD SH0T",
}

local Settings = {}

for key, value in pairs(Defaults) do
Settings[key] = value
end

local Themes = {
RED = Color3.fromRGB(255, 35, 50),
GREEN = Color3.fromRGB(65, 230, 125),
BLUE = Color3.fromRGB(65, 145, 255),
PURPLE = Color3.fromRGB(175, 90, 255),
PINK = Color3.fromRGB(255, 80, 170),
ORANGE = Color3.fromRGB(255, 145, 55),
WHITE = Color3.fromRGB(245, 245, 245),
}

local Accent = Themes.RED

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

local Running = true
local FPSValue = 0
local FrameCount = 0
local FPSTimer = 0

local DefaultWidth = 460
local DefaultHeight = 340

local MinWidth = 360
local MinHeight = 260
local MaxWidth = 800
local MaxHeight = 600

local CurrentWidth = DefaultWidth
local CurrentHeight = DefaultHeight

local PanelPosition = UDim2.new(0.5, -230, 0.5, -170)

local oldGui = PlayerGui:FindFirstChild("H3AD_SH0T")

if oldGui then
oldGui:Destroy()
end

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
return l
end

local function AddListLayout(parent, padding)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, padding or 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = parent

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
if parent:IsA("ScrollingFrame") then
parent.CanvasSize = UDim2.new(
0, 0, 0,
layout.AbsoluteContentSize.Y + 12
)
end
end)

return layout
end

local function SetStatus(message)
CurrentStatus = tostring(message)
end

local function SetError(message)
LastError = tostring(message)
CurrentStatus = "ERROR: " .. LastError
warn("[H3AD SH0T] " .. LastError)
end

local function ClearButtons(parent)
for _, child in ipairs(parent:GetChildren()) do
if child:IsA("TextButton") then
child:Destroy()
end
end
end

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

local WindowStroke = Stroke(Window, Accent, 1.2)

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

local WindowTitle = Label(
Topbar,
Settings.Title,
13,
Color3.fromRGB(245, 245, 250),
Enum.Font.GothamBold
)

WindowTitle.Position = UDim2.fromOffset(53, 5)
WindowTitle.Size = UDim2.fromOffset(190, 19)
WindowTitle.TextXAlignment = Enum.TextXAlignment.Left

local Subtitle = Label(
Topbar,
"PLAYER TRACKING CONTROL CENTER",
8,
Color3.fromRGB(135, 135, 145)
)

Subtitle.Position = UDim2.fromOffset(53, 25)
Subtitle.Size = UDim2.fromOffset(190, 14)
Subtitle.TextXAlignment = Enum.TextXAlignment.Left

local MinimizeButton = Button(Topbar, "—", 30)
MinimizeButton.Size = UDim2.fromOffset(30, 30)
MinimizeButton.Position = UDim2.new(1, -70, 0, 9)
MinimizeButton.TextColor3 = Accent
MinimizeButton.TextSize = 16
MinimizeButton.ZIndex = 15

local CloseButton = Button(Topbar, "×", 30)
CloseButton.Size = UDim2.fromOffset(30, 30)
CloseButton.Position = UDim2.new(1, -36, 0, 9)
CloseButton.TextColor3 = Color3.fromRGB(255, 100, 110)
CloseButton.TextSize = 19
CloseButton.ZIndex = 15

local Sidebar = Instance.new("Frame")
Sidebar.Position = UDim2.fromOffset(0, 48)
Sidebar.Size = UDim2.new(0, 150, 1, -48)
Sidebar.BackgroundColor3 = Color3.fromRGB(19, 19, 25)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Window

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingTop = UDim.new(0, 13)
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

local function CreatePage(name)
local page = Instance.new("ScrollingFrame")
page.Name = name
page.Size = UDim2.new(1, -22, 1, -22)
page.Position = UDim2.fromOffset(11, 11)
page.BackgroundTransparency = 1
page.BorderSizePixel = 0
page.ScrollBarThickness = 3
page.ScrollBarImageColor3 = Accent
page.CanvasSize = UDim2.new(0, 0, 0, 0)
page.Visible = false
page.Parent = PageArea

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

local DashboardPage = CreatePage("DASHBOARD")
local PlayersPage = CreatePage("PLAYERS")
local VisualsPage = CreatePage("VISUALS")
local SettingsPage = CreatePage("SETTINGS")
local DebugPage = CreatePage("DEBUG")

local function SwitchPage(name)
for pageName, page in pairs(Pages) do
page.Visible = pageName == name
end

for pageName, b in pairs(NavigationButtons) do
b.BackgroundColor3 = pageName == name
and Color3.fromRGB(90, 27, 40)
or Color3.fromRGB(27, 27, 35)
end
end

for _, item in ipairs({
{"DASHBOARD", "⌂"},
{"PLAYERS", "◎"},
{"VISUALS", "◈"},
{"SETTINGS", "⚙"},
{"DEBUG", "⌘"},
}) do
local b = CreateNavigation(item[1], item[2])

b.Activated:Connect(function()
SwitchPage(item[1])
end)
end

Section(DashboardPage, "OVERVIEW")

local Welcome = Label(
DashboardPage,
"Welcome to H3AD SH0T",
18,
Color3.fromRGB(245, 245, 250),
Enum.Font.GothamBold
)

Welcome.Size = UDim2.new(1, 0, 0, 30)
Welcome.TextXAlignment = Enum.TextXAlignment.Left

local WelcomeSubtitle = Label(
DashboardPage,
"Visual debugging and player information",
10,
Color3.fromRGB(145, 145, 155)
)

WelcomeSubtitle.Size = UDim2.new(1, 0, 0, 20)
WelcomeSubtitle.TextXAlignment = Enum.TextXAlignment.Left

local StatsContainer = Instance.new("Frame")
StatsContainer.Size = UDim2.new(1, 0, 0, 85)
StatsContainer.BackgroundTransparency = 1
StatsContainer.Parent = DashboardPage

local StatsLayout = Instance.new("UIGridLayout")
StatsLayout.CellSize = UDim2.new(0.32, -5, 1, 0)
StatsLayout.CellPadding = UDim2.fromOffset(7, 0)
StatsLayout.Parent = StatsContainer

local function CreateStat(title, initial)
local card = Instance.new("Frame")
card.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
card.Parent = StatsContainer

Corner(card, 8)
Stroke(card, Color3.fromRGB(55, 55, 65), 0.8)

local heading = Label(
card,
title,
9,
Color3.fromRGB(145, 145, 155),
Enum.Font.GothamBold
)

heading.Position = UDim2.fromOffset(9, 10)
heading.Size = UDim2.new(1, -18, 0, 18)
heading.TextXAlignment = Enum.TextXAlignment.Left

local value = Label(
card,
initial,
21,
Accent,
Enum.Font.GothamBlack
)

value.Position = UDim2.fromOffset(9, 31)
value.Size = UDim2.new(1, -18, 0, 30)
value.TextXAlignment = Enum.TextXAlignment.Left

return value
end

local PlayerStat = CreateStat("PLAYERS", "0")
local FPSStat = CreateStat("FPS", "--")
local TargetStat = CreateStat("TARGET", "ALL")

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

local StatusText = Label(
StatusCard,
"SYSTEM READY",
11,
Color3.fromRGB(230, 230, 235),
Enum.Font.GothamBold
)

StatusText.Position = UDim2.fromOffset(28, 9)
StatusText.Size = UDim2.new(1, -38, 0, 20)
StatusText.TextXAlignment = Enum.TextXAlignment.Left

local StatusDescription = Label(
StatusCard,
"Waiting for tracking updates",
9,
Color3.fromRGB(140, 140, 150)
)

StatusDescription.Position = UDim2.fromOffset(28, 31)
StatusDescription.Size = UDim2.new(1, -38, 0, 18)
StatusDescription.TextXAlignment = Enum.TextXAlignment.Left

Section(DashboardPage, "QUICK ACTIONS")

local DashboardLines = Button(DashboardPage, "TRACERS: ON")
local DashboardNames = Button(DashboardPage, "NAMES: OFF")
local DashboardSkeleton = Button(DashboardPage, "SKELETON: ON")

Section(PlayersPage, "PLAYER MANAGEMENT")

local PlayerSearch = Input(
PlayersPage,
"Search players by username...",
""
)

local TargetAllButton = Button(
PlayersPage,
"SELECT ALL PLAYERS"
)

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
PlayerListScroll.Parent = PlayerList

AddListLayout(PlayerListScroll, 4)

Section(PlayersPage, "RECENTLY SELECTED")

local RecentPlayersLabel = Label(
PlayersPage,
"No recently selected players",
10,
Color3.fromRGB(155, 155, 165)
)

RecentPlayersLabel.Size = UDim2.new(1, 0, 0, 45)
RecentPlayersLabel.TextWrapped = true
RecentPlayersLabel.TextXAlignment = Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER INFORMATION")

local PlayerInfoLabel = Label(
PlayersPage,
"Select a player to view their information.",
10,
Color3.fromRGB(160, 160, 170)
)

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

for _, player in ipairs(Players:GetPlayers()) do
if player ~= LocalPlayer then
local matches = search == ""
or string.find(string.lower(player.Name), search, 1, true)
or string.find(string.lower(player.DisplayName), search, 1, true)

if matches then
count += 1

local teamName = player.Team and player.Team.Name or "No Team"

local b = Button(
PlayerListScroll,
player.Name .. " • " .. teamName,
30
)

b.TextXAlignment = Enum.TextXAlignment.Left

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 9)
padding.Parent = b

b.BackgroundColor3 = CurrentTarget == player.UserId
and Color3.fromRGB(90, 27, 40)
or Color3.fromRGB(36, 36, 44)

b.Activated:Connect(function()
SelectPlayer(player)
RefreshPlayers()
end)
end
end
end

if count == 0 then
local empty = Label(
PlayerListScroll,
"NO PLAYERS FOUND",
10,
Color3.fromRGB(140, 140, 150)
)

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

Section(VisualsPage, "VISUAL CONTROLS")

local function VisualToggle(label, settingName)
local b = Button(
VisualsPage,
label .. ": " .. (Settings[settingName] and "ON" or "OFF")
)

b.Activated:Connect(function()
Settings[settingName] = not Settings[settingName]
b.Text = label .. ": " .. (Settings[settingName] and "ON" or "OFF")
end)

return b
end

local LinesToggle = VisualToggle("TRACERS", "Lines")
local NamesToggle = VisualToggle("PLAYER NAMES", "Names")
local SkeletonToggle = VisualToggle("SKELETON", "Skeleton")
local TeamsToggle = VisualToggle("TEAM INFORMATION", "Teams")
local AnimatedToggle = VisualToggle("ANIMATED TRACERS", "Animated")

Section(VisualsPage, "TRACER CONFIGURATION")

local TracerThicknessInput = Input(
VisualsPage,
"Tracer thickness (0.1 - 8)",
Settings.TracerThickness
)

TracerThicknessInput.FocusLost:Connect(function()
Settings.TracerThickness = ReadDecimal(
TracerThicknessInput.Text,
Defaults.TracerThickness,
0.1,
8
)

TracerThicknessInput.Text = tostring(Settings.TracerThickness)
end)

local TracerTransparencyInput = Input(
VisualsPage,
"Tracer transparency (0 - 0.95)",
Settings.TracerTransparency
)

TracerTransparencyInput.FocusLost:Connect(function()
Settings.TracerTransparency = ReadDecimal(
TracerTransparencyInput.Text,
Defaults.TracerTransparency,
0,
0.95
)

TracerTransparencyInput.Text = tostring(Settings.TracerTransparency)
end)

Section(VisualsPage, "SKELETON CONFIGURATION")

local SkeletonThicknessInput = Input(
VisualsPage,
"Skeleton thickness (0.1 - 8)",
Settings.SkeletonThickness
)

SkeletonThicknessInput.FocusLost:Connect(function()
Settings.SkeletonThickness = ReadDecimal(
SkeletonThicknessInput.Text,
Defaults.SkeletonThickness,
0.1,
8
)

SkeletonThicknessInput.Text = tostring(Settings.SkeletonThickness)
end)

local SmoothnessInput = Input(
VisualsPage,
"Tracking smoothness (1 - 60)",
Settings.Smoothness
)

SmoothnessInput.FocusLost:Connect(function()
Settings.Smoothness = ReadDecimal(
SmoothnessInput.Text,
Defaults.Smoothness,
1,
60
)

SmoothnessInput.Text = tostring(Settings.Smoothness)
end)

Section(SettingsPage, "INTERFACE SETTINGS")

local SettingsSearch = Input(SettingsPage, "Search settings...", "")
local SettingsItems = {}

local function RegisterSetting(name, object)
SettingsItems[name] = object
end

local function SettingButton(name, text, callback)
local b = Button(SettingsPage, text)
RegisterSetting(name, b)
b.Activated:Connect(callback)
return b
end

local function SettingInput(name, placeholder, defaultValue, callback)
local input = Input(SettingsPage, placeholder, defaultValue)
RegisterSetting(name, input)

input.FocusLost:Connect(function()
local success, err = pcall(callback, input.Text)

if not success then
SetError(err)
end
end)

return input
end

SettingInput(
"Title",
"Custom title (max 25 characters)",
Settings.Title,
function(value)
Settings.Title = string.sub(value, 1, 25)
WindowTitle.Text = Settings.Title
end
)

SettingInput(
"Scale",
"GUI scale (0.65 - 1.4)",
Settings.GUIScale,
function(value)
Settings.GUIScale = ReadDecimal(value, 1, 0.65, 1.4)
Scale.Scale = Settings.GUIScale
end
)

SettingInput(
"Transparency",
"Panel transparency (0 - 0.8)",
Settings.PanelTransparency,
function(value)
Settings.PanelTransparency = ReadDecimal(value, 0, 0, 0.8)
Window.BackgroundTransparency = Settings.PanelTransparency
end
)

local function ResizeWindow(width, height)
CurrentWidth = math.clamp(width, MinWidth, MaxWidth)
CurrentHeight = math.clamp(height, MinHeight, MaxHeight)

Window.Size = UDim2.fromOffset(CurrentWidth, CurrentHeight)
end

local ThemeButton
local CompactButton
local ExpandButton
local FPSToggle
local CounterToggle

ThemeButton = SettingButton("Theme", "THEME: RED", function()
local names = {
"RED",
"GREEN",
"BLUE",
"PURPLE",
"PINK",
"ORANGE",
"WHITE",
}

local current = table.find(names, Settings.Theme) or 1

Settings.Theme = names[current % #names + 1]
Accent = Themes[Settings.Theme]

ThemeButton.Text = "THEME: " .. Settings.Theme
WindowStroke.Color = Accent
Logo.TextColor3 = Accent
StatusDot.BackgroundColor3 = Accent

for _, page in pairs(Pages) do
page.ScrollBarImageColor3 = Accent
end
end)

CompactButton = SettingButton("Compact", "COMPACT MODE: OFF", function()
if CurrentWidth == DefaultWidth and CurrentHeight == DefaultHeight then
ResizeWindow(390, 290)
CompactButton.Text = "COMPACT MODE: ON"
else
ResizeWindow(DefaultWidth, DefaultHeight)
CompactButton.Text = "COMPACT MODE: OFF"
end
end)

ExpandButton = SettingButton("Expand", "EXPANDED MODE", function()
ResizeWindow(560, 420)
end)

Section(SettingsPage, "CUSTOM WINDOW SIZE")

local WidthInput = Input(
SettingsPage,
"Window width (360 - 800)",
CurrentWidth
)

local HeightInput = Input(
SettingsPage,
"Window height (260 - 600)",
CurrentHeight
)

local ApplySizeButton = Button(SettingsPage, "APPLY CUSTOM SIZE")

ApplySizeButton.Activated:Connect(function()
local width = ReadDecimal(WidthInput.Text, nil, MinWidth, MaxWidth)
local height = ReadDecimal(HeightInput.Text, nil, MinHeight, MaxHeight)

if not width or not height then
SetStatus("ENTER VALID WIDTH AND HEIGHT")
return
end

ResizeWindow(width, height)

WidthInput.Text = tostring(CurrentWidth)
HeightInput.Text = tostring(CurrentHeight)

SetStatus("CUSTOM WINDOW SIZE APPLIED")
end)

local ResetSizeButton = Button(SettingsPage, "RESET WINDOW SIZE")

ResetSizeButton.Activated:Connect(function()
ResizeWindow(DefaultWidth, DefaultHeight)

WidthInput.Text = tostring(DefaultWidth)
HeightInput.Text = tostring(DefaultHeight)

SetStatus("WINDOW SIZE RESET")
end)

SettingButton("Reset", "RESET ALL SETTINGS", function()
for key, value in pairs(Defaults) do
Settings[key] = value
end

Accent = Themes.RED

Scale.Scale = Settings.GUIScale
Window.BackgroundTransparency = Settings.PanelTransparency
WindowStroke.Color = Accent
Logo.TextColor3 = Accent
StatusDot.BackgroundColor3 = Accent
WindowTitle.Text = Settings.Title

ThemeButton.Text = "THEME: RED"

LinesToggle.Text = "TRACERS: ON"
NamesToggle.Text = "PLAYER NAMES: OFF"
SkeletonToggle.Text = "SKELETON: ON"
TeamsToggle.Text = "TEAM INFORMATION: OFF"
AnimatedToggle.Text = "ANIMATED TRACERS: OFF"

DashboardLines.Text = "TRACERS: ON"
DashboardNames.Text = "NAMES: OFF"
DashboardSkeleton.Text = "SKELETON: ON"

TracerThicknessInput.Text = tostring(Settings.TracerThickness)
TracerTransparencyInput.Text = tostring(Settings.TracerTransparency)
SkeletonThicknessInput.Text = tostring(Settings.SkeletonThickness)
SmoothnessInput.Text = tostring(Settings.Smoothness)

ResizeWindow(DefaultWidth, DefaultHeight)

WidthInput.Text = tostring(DefaultWidth)
HeightInput.Text = tostring(DefaultHeight)

CompactButton.Text = "COMPACT MODE: OFF"

CurrentTarget = "ALL"
TargetStat.Text = "ALL"

SetStatus("SETTINGS RESET")
end)

FPSToggle = SettingButton("FPS", "FPS DISPLAY: ON", function()
Settings.FPS = not Settings.FPS
FPSToggle.Text = "FPS DISPLAY: " .. (Settings.FPS and "ON" or "OFF")
end)

CounterToggle = SettingButton("PlayerCounter", "PLAYER COUNTER: ON", function()
Settings.PlayerCounter = not Settings.PlayerCounter

CounterToggle.Text =
"PLAYER COUNTER: " .. (Settings.PlayerCounter and "ON" or "OFF")
end)

SettingsSearch:GetPropertyChangedSignal("Text"):Connect(function()
local query = string.lower(SettingsSearch.Text)

for name, object in pairs(SettingsItems) do
object.Visible = query == ""
or string.find(string.lower(name), query, 1, true)
end
end)

Section(DebugPage, "SYSTEM DIAGNOSTICS")

local DebugStatus = Label(
DebugPage,
"SYSTEM: RUNNING",
11,
Color3.fromRGB(90, 235, 130),
Enum.Font.GothamBold
)

DebugStatus.Size = UDim2.new(1, 0, 0, 25)
DebugStatus.TextXAlignment = Enum.TextXAlignment.Left

local DebugFPS = Label(DebugPage, "FPS: --", 10)
DebugFPS.Size = UDim2.new(1, 0, 0, 20)
DebugFPS.TextXAlignment = Enum.TextXAlignment.Left

local DebugPlayerCount = Label(DebugPage, "PLAYERS: 0", 10)
DebugPlayerCount.Size = UDim2.new(1, 0, 0, 20)
DebugPlayerCount.TextXAlignment = Enum.TextXAlignment.Left

local DebugTrackerCount = Label(DebugPage, "TRACKERS: 0", 10)
DebugTrackerCount.Size = UDim2.new(1, 0, 0, 20)
DebugTrackerCount.TextXAlignment = Enum.TextXAlignment.Left

local DebugLastError = Label(DebugPage, "LAST ERROR: NONE", 10)
DebugLastError.Size = UDim2.new(1, 0, 0, 50)
DebugLastError.TextWrapped = true
DebugLastError.TextXAlignment = Enum.TextXAlignment.Left
DebugLastError.TextYAlignment = Enum.TextYAlignment.Top

DashboardLines.Activated:Connect(function()
Settings.Lines = not Settings.Lines

DashboardLines.Text =
"TRACERS: " .. (Settings.Lines and "ON" or "OFF")

LinesToggle.Text = DashboardLines.Text
end)

DashboardNames.Activated:Connect(function()
Settings.Names = not Settings.Names

DashboardNames.Text =
"NAMES: " .. (Settings.Names and "ON" or "OFF")

NamesToggle.Text =
"PLAYER NAMES: " .. (Settings.Names and "ON" or "OFF")
end)

DashboardSkeleton.Activated:Connect(function()
Settings.Skeleton = not Settings.Skeleton

DashboardSkeleton.Text =
"SKELETON: " .. (Settings.Skeleton and "ON" or "OFF")

SkeletonToggle.Text = DashboardSkeleton.Text
end)

local Reopen = Button(Gui, "H3", 43)

Reopen.Name = "ReopenButton"
Reopen.Size = UDim2.fromOffset(43, 43)
Reopen.Position = UDim2.new(0, 15, 0.5, 0)
Reopen.BackgroundColor3 = Color3.fromRGB(20, 18, 23)
Reopen.TextColor3 = Accent
Reopen.TextSize = 15
Reopen.Font = Enum.Font.GothamBlack
Reopen.Visible = false
Reopen.ZIndex = 50
Reopen.Active = true

Stroke(Reopen, Accent, 1.5)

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

UserInputService.InputChanged:Connect(function(input)
if not reopenDragging then
return
end

if input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch then

local delta = input.Position - reopenStart

if delta.Magnitude > 6 then
reopenMoved = true
end

if reopenMoved then
local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize

local newX = reopenStartPosition.X.Offset + delta.X
local newY = reopenStartPosition.Y.Offset + delta.Y

if viewport then
newX = math.clamp(newX, 0, viewport.X - Reopen.AbsoluteSize.X)
newY = math.clamp(newY, 0, viewport.Y - Reopen.AbsoluteSize.Y)
end

Reopen.Position = UDim2.fromOffset(newX, newY)
end
end
end)

UserInputService.InputEnded:Connect(function(input)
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

local mouseX = input.Position.X

local closeLeft = CloseButton.AbsolutePosition.X - 5
local minimizeLeft = MinimizeButton.AbsolutePosition.X - 5

if mouseX >= closeLeft or mouseX >= minimizeLeft then
return
end

dragging = true
dragStart = input.Position
dragStartPosition = Window.Position
end
end)

UserInputService.InputChanged:Connect(function(input)
if not dragging then
return
end

if input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch then

local delta = input.Position - dragStart

Window.Position = UDim2.new(
dragStartPosition.X.Scale,
dragStartPosition.X.Offset + delta.X,
dragStartPosition.Y.Scale,
dragStartPosition.Y.Offset + delta.Y
)

PanelPosition = Window.Position
end
end)

UserInputService.InputEnded:Connect(function(input)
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
ResizeHandle.TextColor3 = Accent
ResizeHandle.TextSize = 15
ResizeHandle.Font = Enum.Font.GothamBold
ResizeHandle.ZIndex = 20
ResizeHandle.Parent = Window

Corner(ResizeHandle, 5)
Stroke(ResizeHandle, Accent, 1)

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

UserInputService.InputChanged:Connect(function(input)
if not resizing then
return
end

if input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch then

local delta = input.Position - resizeStart

ResizeWindow(
startWidth + delta.X,
startHeight + delta.Y
)
end
end)

UserInputService.InputEnded:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then

resizing = false
end
end)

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
bone.Parent = Gui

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

bone.Position = UDim2.fromOffset(
(a.X + b.X) / 2,
(a.Y + b.Y) / 2
)

bone.Size = UDim2.fromOffset(
difference.Magnitude,
Settings.SkeletonThickness
)

bone.Rotation = math.deg(
math.atan2(difference.Y, difference.X)
)

bone.Visible = true
end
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
line.Parent = Gui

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
name.Parent = Gui

Corner(name, 5)
Stroke(name, Accent, 0.8)

Trackers[player] = {
Line = line,
Name = name,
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
data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)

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
data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)
end

SetStatus(player.Name .. " RESPAWNED")
end)
end

local function RemoveTracker(player)
local data = Trackers[player]

if data then
data.Line:Destroy()
data.Name:Destroy()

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

Players.PlayerAdded:Connect(function(player)
if player ~= LocalPlayer then
CreateTracker(player)
RefreshPlayers()
SetStatus(player.Name .. " JOINED")
end
end)

Players.PlayerRemoving:Connect(function(player)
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

local RenderConnection

RenderConnection = RunService.RenderStepped:Connect(function(dt)
if not Running then
return
end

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

local playerCount = math.max(0, #Players:GetPlayers() - 1)

PlayerStat.Text = Settings.PlayerCounter
and tostring(playerCount)
or "--"

FPSStat.Text = Settings.FPS
and tostring(FPSValue)
or "--"

DebugFPS.Text = "FPS: " .. FPSValue
DebugPlayerCount.Text = "PLAYERS: " .. playerCount

StatusText.Text = CurrentStatus
StatusDescription.Text = "Live player tracking status"

local recent = {}

for _, userId in ipairs(RecentlySelected) do
local player = Players:GetPlayerByUserId(userId)

if player then
table.insert(recent, player.Name)
end
end

RecentPlayersLabel.Text = #recent > 0
and table.concat(recent, " • ")
or "No recently selected players"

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
PlayerInfoLabel.Text =
"Selected player is no longer connected."
end
else
PlayerInfoLabel.Text =
"All players are currently selected."
end

local trackerCount = 0

for _ in pairs(Trackers) do
trackerCount += 1
end

DebugTrackerCount.Text = "TRACKERS: " .. trackerCount
DebugLastError.Text = "LAST ERROR: " .. LastError
DebugStatus.Text = "SYSTEM: RUNNING"

local character = LocalPlayer.Character
local myRoot = character
and character:FindFirstChild("HumanoidRootPart")

if not myRoot then
for _, data in pairs(Trackers) do
data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)
end

return
end

local viewport = camera.ViewportSize
local origin3D = camera:WorldToViewportPoint(myRoot.Position)

local origin = Vector2.new(origin3D.X, origin3D.Y)

if origin3D.Z <= 0 then
origin = Vector2.new(
viewport.X / 2,
viewport.Y * 0.85
)
end

local alpha = 1 - math.exp(-Settings.Smoothness * dt)
local visibleCount = 0

for player, data in pairs(Trackers) do
local allowed = CurrentTarget == "ALL"
or CurrentTarget == player.UserId

if not allowed then
data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)
continue
end

local targetCharacter = player.Character

local root = targetCharacter
and targetCharacter:FindFirstChild("HumanoidRootPart")

local humanoid = targetCharacter
and targetCharacter:FindFirstChildOfClass("Humanoid")

if not root or not humanoid or humanoid.Health <= 0 then
data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)
continue
end

local point = camera:WorldToViewportPoint(root.Position)

if point.Z <= 0
or point.X < 0
or point.X > viewport.X
or point.Y < 0
or point.Y > viewport.Y then

data.Line.Visible = false
data.Name.Visible = false
HideSkeleton(data.Skeleton)
continue
end

visibleCount += 1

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

data.Line.Size = UDim2.fromOffset(
difference.Magnitude,
Settings.TracerThickness
)

data.Line.Rotation = math.deg(
math.atan2(difference.Y, difference.X)
)

data.Line.BackgroundColor3 = Accent
data.Line.BackgroundTransparency = transparency
data.Line.Visible = Settings.Lines

local teamName = player.Team and player.Team.Name or "No Team"

local teamText = Settings.Teams
and (" | " .. teamName)
or ""

data.Name.Position = UDim2.fromOffset(
data.Position.X,
data.Position.Y - 7
)

data.Name.Text = player.Name .. teamText
data.Name.TextColor3 = Accent
data.Name.Visible = Settings.Names

UpdateSkeleton(targetCharacter, data.Skeleton, camera)

local state = PlayerStates[player]

if state then
state.Team = teamName
end
end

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
end)

task.spawn(function()
while Running and Gui.Parent do
task.wait(0.3)

for _, data in pairs(Trackers) do
data.Line.BackgroundColor3 = Accent
data.Name.TextColor3 = Accent

local outline = data.Name:FindFirstChildOfClass("UIStroke")

if outline then
outline.Color = Accent
end
end

Logo.TextColor3 = Accent
WindowStroke.Color = Accent
MinimizeButton.TextColor3 = Accent
Reopen.TextColor3 = Accent
ResizeHandle.TextColor3 = Accent
end
end)

Gui.Destroying:Connect(function()
Running = false

if RenderConnection then
RenderConnection:Disconnect()
end

for player in pairs(Trackers) do
RemoveTracker(player)
end
end)

RefreshPlayers()
SwitchPage("DASHBOARD")

print("H3AD SH0T LOADED SUCCESSFULLY")
