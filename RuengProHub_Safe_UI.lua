--[[
    RuengProHub - Safe UI & Diagnostics Edition
    Platform: Roblox LocalScript (Studio / experience you own or are authorized to test)

    This edition intentionally does NOT:
      * fire or spoof RemoteEvents / RemoteFunctions
      * modify vehicle physics, speed, collision, or player movement
      * automate pickups, quests, rewards, or AFK input
      * install metamethod hooks or inspect executor-only memory

    Features:
      * responsive mobile/desktop UI
      * draggable header and floating launcher
      * single activation path per button
      * tracked connections and complete cleanup
      * read-only diagnostics for player, character, seat, and known remotes
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then
    warn("[RuengProHub] LocalPlayer unavailable. Use this as a LocalScript.")
    return
end

local GUI_NAME = "RuengProHubUI"
local oldGui = player:WaitForChild("PlayerGui"):FindFirstChild(GUI_NAME)
if oldGui then
    oldGui:Destroy()
end

local connections = {}
local alive = true
local minimized = false

local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function disconnectAll()
    if not alive then return end
    alive = false

    for _, connection in ipairs(connections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    table.clear(connections)
end

local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local playerGui = player:WaitForChild("PlayerGui")

local gui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    DisplayOrder = 50,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local scale = make("UIScale", { Scale = 1 }, nil)
scale.Parent = nil -- assigned after the main frame is created

local launcher = make("TextButton", {
    Name = "Launcher",
    AnchorPoint = Vector2.new(0, 0),
    Position = UDim2.new(0, 12, 0.18, 0),
    Size = UDim2.fromOffset(148, 42),
    BackgroundColor3 = Color3.fromRGB(25, 115, 92),
    Text = "เปิด / ปิด เมนู",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = true,
    Active = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, launcher)

local panel = make("Frame", {
    Name = "MainFrame",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(430, 440),
    BackgroundColor3 = Color3.fromRGB(18, 24, 29),
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
make("UIStroke", {
    Color = Color3.fromRGB(55, 170, 135),
    Thickness = 1.5,
    Transparency = 0.1,
}, panel)

scale.Parent = panel

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundColor3 = Color3.fromRGB(25, 45, 43),
    BorderSizePixel = 0,
    Active = true,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, header)

make("TextLabel", {
    Name = "Title",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 6),
    Size = UDim2.new(1, -105, 0, 25),
    Font = Enum.Font.GothamBold,
    Text = "เรื่องโปร Hub | Safe Edition",
    TextColor3 = Color3.fromRGB(230, 255, 245),
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

make("TextLabel", {
    Name = "Subtitle",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 31),
    Size = UDim2.new(1, -105, 0, 18),
    Font = Enum.Font.Gotham,
    Text = "UI + Read-only Diagnostics",
    TextColor3 = Color3.fromRGB(160, 205, 190),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local minimizeButton = make("TextButton", {
    Name = "Minimize",
    Position = UDim2.new(1, -82, 0, 10),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = Color3.fromRGB(55, 75, 70),
    Text = "—",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 18,
    Font = Enum.Font.GothamBold,
}, header)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, minimizeButton)

local closeButton = make("TextButton", {
    Name = "Close",
    Position = UDim2.new(1, -44, 0, 10),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = Color3.fromRGB(145, 55, 60),
    Text = "×",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 20,
    Font = Enum.Font.GothamBold,
}, header)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, closeButton)

local body = make("Frame", {
    Name = "Body",
    Position = UDim2.fromOffset(12, 70),
    Size = UDim2.new(1, -24, 1, -82),
    BackgroundTransparency = 1,
}, panel)

local status = make("TextLabel", {
    Name = "Status",
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = Color3.fromRGB(27, 39, 43),
    Text = "สถานะ: พร้อมตรวจสอบ",
    TextColor3 = Color3.fromRGB(190, 245, 215),
    TextSize = 13,
    Font = Enum.Font.GothamSemibold,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
}, body)
make("UICorner", { CornerRadius = UDim.new(0, 9) }, status)
make("UIPadding", {
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
}, status)

local scroll = make("ScrollingFrame", {
    Name = "Diagnostics",
    Position = UDim2.fromOffset(0, 64),
    Size = UDim2.new(1, 0, 1, -112),
    BackgroundColor3 = Color3.fromRGB(23, 31, 36),
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    ScrollBarImageColor3 = Color3.fromRGB(80, 175, 145),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, body)
make("UICorner", { CornerRadius = UDim.new(0, 9) }, scroll)
make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 10),
    PaddingRight = UDim.new(0, 10),
}, scroll)

local list = make("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

local function addLine(text)
    return make("TextLabel", {
        BackgroundColor3 = Color3.fromRGB(32, 44, 48),
        Size = UDim2.new(1, -2, 0, 34),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = text,
        TextColor3 = Color3.fromRGB(225, 235, 230),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, scroll)
end

local function addButton(text, position, size, parent)
    local button = make("TextButton", {
        Position = position,
        Size = size,
        BackgroundColor3 = Color3.fromRGB(35, 115, 91),
        Text = text,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
    }, parent)
    make("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
    return button
end

local refreshButton = addButton(
    "ตรวจสอบอีกครั้ง",
    UDim2.new(0, 0, 1, -40),
    UDim2.new(0.58, -4, 0, 34),
    body
)

local cleanupButton = addButton(
    "ปิด Hub",
    UDim2.new(0.58, 4, 1, -40),
    UDim2.new(0.42, -4, 0, 34),
    body
)
cleanupButton.BackgroundColor3 = Color3.fromRGB(130, 58, 62)

local function findPath(root, path)
    local current = root
    for _, name in ipairs(path) do
        if not current then return nil end
        current = current:FindFirstChild(name)
    end
    return current
end

local remotePaths = {
    { "RBRCQuest", "Remotes", "WhirlCast" },
    { "RBRCQuest", "Remotes", "WhirlHit" },
    { "RBRCQuest", "Remotes", "WhirlClaim" },
    { "RaycityPickups", "Remotes", "PickupEat" },
    { "RaycityStreaming", "Remotes", "FocusUp" },
}

local function refreshDiagnostics()
    if not alive then return end

    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local seat = humanoid and humanoid.SeatPart

    addLine("ผู้เล่น: " .. player.Name .. " (UserId: " .. tostring(player.UserId) .. ")")
    addLine("ตัวละคร: " .. (character and "พบ" or "ไม่พบ"))
    addLine("Humanoid: " .. (humanoid and "พบ" or "ไม่พบ"))
    addLine("HumanoidRootPart: " .. (rootPart and "พบ" or "ไม่พบ"))
    addLine("สถานะที่นั่ง: " .. (seat and seat:GetFullName() or "ไม่ได้อยู่บนที่นั่ง"))

    local foundCount = 0
    for _, path in ipairs(remotePaths) do
        local instance = findPath(ReplicatedStorage, path)
        local pathText = table.concat(path, "/")
        local kind = instance and instance.ClassName or "ไม่พบ"
        if instance then foundCount += 1 end
        addLine(pathText .. " : " .. kind)
    end

    status.Text = string.format(
        "สถานะ: ตรวจสอบเสร็จ | พบ Remote object %d/%d (อ่านอย่างเดียว)",
        foundCount,
        #remotePaths
    )
end

track(refreshButton.Activated:Connect(refreshDiagnostics))

track(cleanupButton.Activated:Connect(function()
    disconnectAll()
    gui:Destroy()
end))

track(minimizeButton.Activated:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    panel.Size = minimized and UDim2.fromOffset(430, 58) or UDim2.fromOffset(430, 440)
    minimizeButton.Text = minimized and "+" or "—"
end))

track(closeButton.Activated:Connect(function()
    disconnectAll()
    gui:Destroy()
end))

track(launcher.Activated:Connect(function()
    panel.Visible = not panel.Visible
end))

-- Drag support: track only the active drag input; all long-lived connections
-- are registered for cleanup. Input objects are not connected to Changed.
local function makeDraggable(handle, target)
    local dragging = false
    local dragInput = nil
    local startPointer = nil
    local startPosition = nil

    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            startPointer = input.Position
            startPosition = target.Position
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouchMove = input.UserInputType == Enum.UserInputType.Touch
        if input == dragInput or isMouseMove or isTouchMove then
            local delta = input.Position - startPointer
            target.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            dragInput = nil
        end
    end))
end

makeDraggable(header, panel)
makeDraggable(launcher, launcher)

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local minDimension = math.min(viewport.X, viewport.Y)
    scale.Scale = math.clamp(minDimension / 520, 0.68, 1)
end

if workspace.CurrentCamera then
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
        updateScale()
    end
end))

track(player.CharacterAdded:Connect(function()
    task.defer(refreshDiagnostics)
end))

updateScale()
refreshDiagnostics()

print("[RuengProHub] Safe UI & Diagnostics Edition loaded.")
