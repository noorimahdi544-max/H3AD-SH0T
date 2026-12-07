local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- SETTINGS
local SMOOTHNESS = 24
local LINE_COLOR = Color3.fromRGB(255, 25, 35)
local SKELETON_COLOR = Color3.fromRGB(255, 255, 255)
local LINE_THICKNESS = 1.6
local SKELETON_THICKNESS = 1.5

local LinesEnabled = true
local NamesEnabled = true
local SkeletonEnabled = false
local SelectedPlayer = "ALL"

local Trackers = {}

-- CONNECTIONS
local R15Connections = {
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
{"RightLowerLeg", "RightFoot"}
}

local R6Connections = {
{"Head", "Torso"},
{"Torso", "Left Arm"},
{"Torso", "Right Arm"},
{"Torso", "Left Leg"},
{"Torso", "Right Leg"}
}

-- CLEANUP
local Old = PlayerGui:FindFirstChild("H3AD_SH0T")
if Old then
Old:Destroy()
end

RunService:UnbindFromRenderStep("H3AD_SH0T_TRACKER")

-- GUI
local Gui = Instance.new("ScreenGui")
Gui.Name = "H3AD_SH0T"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 100
Gui.Parent = PlayerGui

-- MAIN PANEL
local Panel = Instance.new("Frame")
Panel.Size = UDim2.fromOffset(205, 211)
Panel.Position = UDim2.new(0, 18, 0.3, 0)
Panel.BackgroundColor3 = Color3.fromRGB(16, 16, 21)
Panel.BorderSizePixel = 0
Panel.Active = true
Panel.ClipsDescendants = false
Panel.Parent = Gui

Instance.new("UICorner", Panel).CornerRadius =
UDim.new(0, 11)

local Border = Instance.new("UIStroke", Panel)
Border.Color = Color3.fromRGB(190, 30, 42)
Border.Thickness = 1.3

-- HEADER
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = Panel

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -42, 0, 22)
Title.Position = UDim2.fromOffset(10, 3)
Title.BackgroundTransparency = 1
Title.Text = "H3AD SH0T"
Title.TextColor3 = Color3.fromRGB(255, 65, 75)
Title.TextSize = 15
Title.Font = Enum.Font.GothamBlack
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Subtitle = Instance.new("TextLabel")
Subtitle.Size = UDim2.new(1, -42, 0, 12)
Subtitle.Position = UDim2.fromOffset(10, 25)
Subtitle.BackgroundTransparency = 1
Subtitle.Text = "PLAYER TRACKING SYSTEM"
Subtitle.TextColor3 = Color3.fromRGB(130, 130, 140)
Subtitle.TextSize = 8
Subtitle.Font = Enum.Font.GothamBold
Subtitle.TextXAlignment = Enum.TextXAlignment.Left
Subtitle.Parent = Header

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(25, 25)
Close.Position = UDim2.new(1, -32, 0, 8)
Close.BackgroundColor3 = Color3.fromRGB(45, 25, 30)
Close.Text = "×"
Close.TextColor3 = Color3.fromRGB(255, 90, 90)
Close.TextSize = 19
Close.Font = Enum.Font.GothamBold
Close.Parent = Header

Instance.new("UICorner", Close).CornerRadius =
UDim.new(0, 6)

-- BUTTON CREATOR
local function MakeButton(text, y)

local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -20, 0, 29)
button.Position = UDim2.fromOffset(10, y)
button.BackgroundColor3 = Color3.fromRGB(75, 28, 35)
button.Text = text
button.TextColor3 = Color3.new(1, 1, 1)
button.TextSize = 11
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = true
button.Parent = Panel

Instance.new("UICorner", button).CornerRadius =
UDim.new(0, 6)

return button
end

local LineButton = MakeButton("LINES: ON", 47)
local NameButton = MakeButton("NAMES: ON", 81)
local SkeletonButton = MakeButton("SKELETON: OFF", 115)
local TargetButton = MakeButton("TARGET: ALL PLAYERS ▼", 149)

-- STATUS
local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -20, 0, 17)
Status.Position = UDim2.fromOffset(10, 185)
Status.BackgroundTransparency = 1
Status.Text = "SYSTEM READY"
Status.TextColor3 = Color3.fromRGB(155, 155, 165)
Status.TextSize = 9
Status.Font = Enum.Font.GothamMedium
Status.Parent = Panel

-- DROPDOWN
local Dropdown = Instance.new("ScrollingFrame")
Dropdown.Size = UDim2.new(1, -20, 0, 105)
Dropdown.Position = UDim2.fromOffset(10, 221)
Dropdown.BackgroundColor3 = Color3.fromRGB(25, 25, 31)
Dropdown.BorderSizePixel = 0
Dropdown.ScrollBarThickness = 3
Dropdown.ScrollBarImageColor3 = LINE_COLOR
Dropdown.CanvasSize = UDim2.new(0, 0, 0, 0)
Dropdown.Visible = false
Dropdown.ZIndex = 10
Dropdown.Parent = Panel

Instance.new("UICorner", Dropdown).CornerRadius =
UDim.new(0, 7)

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 3)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = Dropdown

local ListPadding = Instance.new("UIPadding")
ListPadding.PaddingTop = UDim.new(0, 4)
ListPadding.PaddingLeft = UDim.new(0, 4)
ListPadding.PaddingRight = UDim.new(0, 4)
ListPadding.Parent = Dropdown

local function UpdateCanvas()
Dropdown.CanvasSize = UDim2.new(
0, 0, 0, ListLayout.AbsoluteContentSize.Y + 10
)
end

ListLayout:GetPropertyChangedSignal(
"AbsoluteContentSize"
):Connect(UpdateCanvas)

local function RefreshDropdown()

for _, child in ipairs(Dropdown:GetChildren()) do
if child:IsA("TextButton") then
child:Destroy()
end
end

local function AddOption(name, value, order)

local option = Instance.new("TextButton")
option.Size = UDim2.new(1, -5, 0, 27)
option.BackgroundColor3 =
SelectedPlayer == value
and Color3.fromRGB(125, 30, 40)
or Color3.fromRGB(42, 42, 49)

option.Text = name
option.TextColor3 = Color3.new(1, 1, 1)
option.TextSize = 10
option.Font = Enum.Font.GothamBold
option.LayoutOrder = order
option.ZIndex = 11
option.Parent = Dropdown

Instance.new("UICorner", option).CornerRadius =
UDim.new(0, 5)

option.Activated:Connect(function()

SelectedPlayer = value

TargetButton.Text =
"TARGET: " .. name .. " ▼"

Dropdown.Visible = false
Panel.Size = UDim2.fromOffset(205, 211)

RefreshDropdown()
end)
end

AddOption("ALL PLAYERS", "ALL", 1)

local order = 2

for _, player in ipairs(Players:GetPlayers()) do
if player ~= LocalPlayer then
AddOption(player.Name, player.UserId, order)
order += 1
end
end

UpdateCanvas()
end

RefreshDropdown()

TargetButton.Activated:Connect(function()

Dropdown.Visible = not Dropdown.Visible

Panel.Size = Dropdown.Visible
and UDim2.fromOffset(205, 339)
or UDim2.fromOffset(205, 211)

TargetButton.Text = Dropdown.Visible
and "SELECT TARGET ▲"
or "TARGET: " ..
(SelectedPlayer == "ALL"
and "ALL PLAYERS"
or (
Players:GetPlayerByUserId(SelectedPlayer)
and Players:GetPlayerByUserId(SelectedPlayer).Name
or "SELECT PLAYER"
)) .. " ▼"
end)

Players.PlayerAdded:Connect(RefreshDropdown)

Players.PlayerRemoving:Connect(function(player)

if SelectedPlayer == player.UserId then
SelectedPlayer = "ALL"
TargetButton.Text = "TARGET: ALL PLAYERS ▼"
end

RefreshDropdown()
end)

-- TOGGLES
local function SetButton(button, enabled, label)

button.Text = label .. ": " ..
(enabled and "ON" or "OFF")

button.BackgroundColor3 = enabled
and Color3.fromRGB(115, 28, 38)
or Color3.fromRGB(45, 45, 50)
end

LineButton.Activated:Connect(function()
LinesEnabled = not LinesEnabled
SetButton(LineButton, LinesEnabled, "LINES")
end)

NameButton.Activated:Connect(function()
NamesEnabled = not NamesEnabled
SetButton(NameButton, NamesEnabled, "NAMES")
end)

SkeletonButton.Activated:Connect(function()
SkeletonEnabled = not SkeletonEnabled
SetButton(SkeletonButton, SkeletonEnabled, "SKELETON")
end)

-- CLOSE / REOPEN
local Reopen = Instance.new("TextButton")
Reopen.Size = UDim2.fromOffset(43, 43)
Reopen.Position = UDim2.new(0, 15, 0.5, 0)
Reopen.BackgroundColor3 = Color3.fromRGB(20, 18, 23)
Reopen.Text = "H3"
Reopen.TextColor3 = LINE_COLOR
Reopen.TextSize = 15
Reopen.Font = Enum.Font.GothamBlack
Reopen.Visible = false
Reopen.Active = true
Reopen.Parent = Gui

Instance.new("UICorner", Reopen).CornerRadius =
UDim.new(0, 11)

local ReopenStroke = Instance.new("UIStroke", Reopen)
ReopenStroke.Color = LINE_COLOR
ReopenStroke.Thickness = 1.5

Close.Activated:Connect(function()
Panel.Visible = false
Reopen.Visible = true
end)

Reopen.Activated:Connect(function()
Panel.Visible = true
Reopen.Visible = false
end)

-- DRAGGING
local function MakeDraggable(object, handle)

local dragging = false
local startPosition
local dragStart

handle.InputBegan:Connect(function(input)

if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then

dragging = true
dragStart = input.Position
startPosition = object.Position

input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then
dragging = false
end
end)
end
end)

UserInputService.InputChanged:Connect(function(input)

if dragging and (
input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch
) then

local delta = input.Position - dragStart

object.Position = UDim2.new(
startPosition.X.Scale,
startPosition.X.Offset + delta.X,
startPosition.Y.Scale,
startPosition.Y.Offset + delta.Y
)
end
end)
end

MakeDraggable(Panel, Header)
MakeDraggable(Reopen, Reopen)

-- CREATE SKELETON LINES
local function CreateSkeleton()

local bones = {}

for i = 1, #R15Connections do

local bone = Instance.new("Frame")
bone.Name = "WhiteSkeletonBone"
bone.AnchorPoint = Vector2.new(0.5, 0.5)
bone.BackgroundColor3 = SKELETON_COLOR
bone.BorderSizePixel = 0
bone.Size = UDim2.fromOffset(0, SKELETON_THICKNESS)
bone.Visible = false
bone.ZIndex = 4
bone.Parent = Gui

bones[i] = bone
end

return bones
end

-- UPDATE SKELETON
local function UpdateSkeleton(character, bones, camera)

local isR15 =
character:FindFirstChild("UpperTorso") ~= nil

local connections = isR15
and R15Connections
or R6Connections

for i, bone in ipairs(bones) do

local connection = connections[i]

if not SkeletonEnabled or not connection then
bone.Visible = false
continue
end

local partA = character:FindFirstChild(connection[1])
local partB = character:FindFirstChild(connection[2])

if not partA or not partB then
bone.Visible = false
continue
end

local posA = camera:WorldToViewportPoint(
partA.Position
)

local posB = camera:WorldToViewportPoint(
partB.Position
)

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
SKELETON_THICKNESS
)

bone.Rotation = math.deg(
math.atan2(difference.Y, difference.X)
)

bone.Visible = true
end
end

-- TRACKER CREATION
local function CreateTracker(player)

if Trackers[player] then return end

local line = Instance.new("Frame")
line.Name = "RedLine_" .. player.Name
line.AnchorPoint = Vector2.new(0.5, 0.5)
line.BackgroundColor3 = LINE_COLOR
line.BorderSizePixel = 0
line.Size = UDim2.fromOffset(0, LINE_THICKNESS)
line.Visible = false
line.ZIndex = 5
line.Parent = Gui

local name = Instance.new("TextLabel")
name.Name = "PlayerName_" .. player.Name
name.AnchorPoint = Vector2.new(0.5, 1)
name.Size = UDim2.fromOffset(105, 19)
name.BackgroundColor3 = Color3.fromRGB(18, 18, 23)
name.TextColor3 = Color3.fromRGB(255, 100, 105)
name.TextSize = 10
name.Font = Enum.Font.GothamBold
name.Text = player.Name
name.Visible = false
name.ZIndex = 6
name.Parent = Gui

Instance.new("UICorner", name).CornerRadius =
UDim.new(0, 5)

local outline = Instance.new("UIStroke", name)
outline.Color = Color3.fromRGB(130, 35, 40)
outline.Thickness = 0.8

Trackers[player] = {
Line = line,
Name = name,
Position = nil,
Skeleton = CreateSkeleton()
}
end

for _, player in ipairs(Players:GetPlayers()) do
if player ~= LocalPlayer then
CreateTracker(player)
end
end

Players.PlayerAdded:Connect(function(player)
if player ~= LocalPlayer then
CreateTracker(player)
end
end)

Players.PlayerRemoving:Connect(function(player)

local data = Trackers[player]

if data then
data.Line:Destroy()
data.Name:Destroy()

for _, bone in ipairs(data.Skeleton) do
bone:Destroy()
end

Trackers[player] = nil
end
end)

-- SMOOTH CAMERA TRACKING
RunService:BindToRenderStep(
"H3AD_SH0T_TRACKER",
Enum.RenderPriority.Camera.Value + 1,
function(dt)

local Camera = workspace.CurrentCamera
if not Camera then return end

local Character = LocalPlayer.Character
local MyRoot = Character and
Character:FindFirstChild("HumanoidRootPart")

if not MyRoot then
for _, data in pairs(Trackers) do
data.Line.Visible = false
data.Name.Visible = false
data.Position = nil

for _, bone in ipairs(data.Skeleton) do
bone.Visible = false
end
end
return
end

local Viewport = Camera.ViewportSize

local Origin3D = Camera:WorldToViewportPoint(
MyRoot.Position
)

local Origin = Vector2.new(
Origin3D.X,
Origin3D.Y
)

if Origin3D.Z <= 0 then
Origin = Vector2.new(
Viewport.X / 2,
Viewport.Y * 0.85
)
end

local Alpha = 1 - math.exp(-SMOOTHNESS * dt)
local Count = 0

for player, data in pairs(Trackers) do

local allowed =
SelectedPlayer == "ALL"
or SelectedPlayer == player.UserId

if not allowed then
data.Line.Visible = false
data.Name.Visible = false

for _, bone in ipairs(data.Skeleton) do
bone.Visible = false
end

continue
end

local character = player.Character
local root = character and
character:FindFirstChild("HumanoidRootPart")

local humanoid = character and
character:FindFirstChildOfClass("Humanoid")

if not root or not humanoid or humanoid.Health <= 0 then
data.Line.Visible = false
data.Name.Visible = false
data.Position = nil

for _, bone in ipairs(data.Skeleton) do
bone.Visible = false
end

continue
end

local point = Camera:WorldToViewportPoint(
root.Position
)

if point.Z <= 0
or point.X < 0 or point.X > Viewport.X
or point.Y < 0 or point.Y > Viewport.Y then

data.Line.Visible = false
data.Name.Visible = false

for _, bone in ipairs(data.Skeleton) do
bone.Visible = false
end

continue
end

Count += 1

local target = Vector2.new(point.X, point.Y)

if not data.Position then
data.Position = target
else
data.Position = data.Position:Lerp(
target,
Alpha
)
end

-- RED LINE
local difference = data.Position - Origin

data.Line.Position = UDim2.fromOffset(
(Origin.X + data.Position.X) / 2,
(Origin.Y + data.Position.Y) / 2
)

data.Line.Size = UDim2.fromOffset(
difference.Magnitude,
LINE_THICKNESS
)

data.Line.Rotation = math.deg(
math.atan2(difference.Y, difference.X)
)

data.Line.Visible = LinesEnabled

-- PLAYER NAME
data.Name.Position = UDim2.fromOffset(
data.Position.X,
data.Position.Y - 7
)

data.Name.Text = player.Name
data.Name.Visible = NamesEnabled

-- WHITE SKELETON
UpdateSkeleton(
character,
data.Skeleton,
Camera
)
end

Status.Text = "TRACKING • " .. Count .. " PLAYERS"
end
)

print("H3AD SH0T LOADED SUCCESSFULLY")

