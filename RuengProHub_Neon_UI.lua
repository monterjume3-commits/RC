--[[
    RuengProHub - Neon UI (Safe Edition)
    Platform: Roblox LocalScript (Studio / experience you own or are authorized to test)

    UI: floating pill launcher, draggable panel, slide toggles, status card.
    All toggles only control READ-ONLY on-screen readouts. Nothing here fires
    remotes, changes movement/physics, or automates gameplay.

    Fixes vs. previous Safe Edition:
      * re-running the script cleans up the old instance (gui.Destroying)
      * dragging a pill no longer toggles the menu (6px drag threshold)
      * multi-touch no longer hijacks a drag
      * pill/panel are clamped inside the screen
      * stable row order (LayoutOrder), no default black borders
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then
    warn("[RuengProHub] LocalPlayer unavailable. Use this as a LocalScript.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local GUI_NAME = "RuengProHubUI"

local oldGui = playerGui:FindFirstChild(GUI_NAME)
if oldGui then
    oldGui:Destroy() -- its Destroying handler disconnects the old run's connections
end

local THEME = {
    bg = Color3.fromRGB(10, 15, 32),
    bar = Color3.fromRGB(16, 25, 18),
    card = Color3.fromRGB(18, 26, 20),
    accent = Color3.fromRGB(0, 255, 255),
    green = Color3.fromRGB(0, 215, 105),
    off = Color3.fromRGB(38, 50, 40),
    text = Color3.fromRGB(235, 250, 255),
    sub = Color3.fromRGB(130, 240, 175),
    heading = Color3.fromRGB(255, 255, 140),
    danger = Color3.fromRGB(255, 90, 90),
}

---------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------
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
        if connection.Connected then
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

local function corner(parent, radius)
    return make("UICorner", { CornerRadius = radius }, parent)
end

local function stroke(parent, color, thickness)
    return make("UIStroke", { Color = color, Thickness = thickness }, parent)
end

---------------------------------------------------------------------
-- root gui
---------------------------------------------------------------------
local gui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 50,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

track(gui.Destroying:Connect(disconnectAll))

local function clampToScreen(obj)
    local viewport = gui.AbsoluteSize
    local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
    local dx, dy = 0, 0
    if pos.X < 0 then
        dx = -pos.X
    elseif pos.X + size.X > viewport.X then
        dx = viewport.X - (pos.X + size.X)
    end
    if pos.Y < 0 then
        dy = -pos.Y
    elseif pos.Y + size.Y > viewport.Y then
        dy = viewport.Y - (pos.Y + size.Y)
    end
    if dx ~= 0 or dy ~= 0 then
        local p = obj.Position
        obj.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
    end
end

-- Drag with a threshold; a release without movement counts as a tap.
local function makeDraggable(handle, target, onTap)
    local dragging = false
    local moved = false
    local dragInput = nil
    local startPointer = nil
    local startPosition = nil

    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragInput = input
            startPointer = input.Position
            startPosition = target.Position
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local isSameTouch = input == dragInput
        local isMouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if not (isSameTouch or isMouseMove) then return end

        local delta = input.Position - startPointer
        if not moved and delta.Magnitude < 6 then return end
        moved = true

        target.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
        clampToScreen(target)
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if not dragging then return end
        local isSameTouch = input == dragInput
        local isMouseUp = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1
        if isSameTouch or isMouseUp then
            dragging = false
            dragInput = nil
            if not moved and onTap then
                onTap()
            end
        end
    end))
end

---------------------------------------------------------------------
-- floating pill (open / close menu)
---------------------------------------------------------------------
local pill = make("TextButton", {
    Name = "FloatingPill",
    Position = UDim2.new(0.02, 0, 0.16, 0),
    Size = UDim2.fromOffset(155, 40),
    BackgroundColor3 = Color3.fromRGB(10, 20, 15),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "✨ เปิด/ปิด เมนู",
    TextColor3 = Color3.fromRGB(0, 255, 189),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    Active = true,
    ZIndex = 5,
}, gui)
corner(pill, UDim.new(0, 20))
stroke(pill, Color3.fromRGB(0, 130, 128), 2)

---------------------------------------------------------------------
-- main panel
---------------------------------------------------------------------
local PANEL_W, PANEL_H, BAR_H = 440, 520, 52

local panel = make("Frame", {
    Name = "MainFrame",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(PANEL_W, PANEL_H),
    BackgroundColor3 = THEME.bg,
    BorderSizePixel = 0,
    Active = true,
}, gui)
corner(panel, UDim.new(0, 14))
stroke(panel, THEME.accent, 2.5)

local uiScale = make("UIScale", { Scale = 1 }, panel)

-- title bar
local titleBar = make("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, BAR_H),
    BackgroundColor3 = THEME.bar,
    BorderSizePixel = 0,
    Active = true,
}, panel)
corner(titleBar, UDim.new(0, 14))
make("Frame", { -- squares off the bottom corners of the bar
    Position = UDim2.new(0, 0, 1, -12),
    Size = UDim2.new(1, 0, 0, 12),
    BackgroundColor3 = THEME.bar,
    BorderSizePixel = 0,
}, titleBar)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 6),
    Size = UDim2.new(1, -100, 0, 22),
    Font = Enum.Font.GothamBold,
    Text = "เรื่องโปร Hub | Neon UI",
    TextColor3 = Color3.fromRGB(0, 255, 128),
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 28),
    Size = UDim2.new(1, -100, 0, 18),
    Font = Enum.Font.GothamSemibold,
    Text = "Safe Edition • Read-only Diagnostics",
    TextColor3 = THEME.sub,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local minimizeButton = make("TextButton", {
    Position = UDim2.new(1, -78, 0, 0),
    Size = UDim2.new(0, 28, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "—",
    TextColor3 = Color3.fromRGB(180, 240, 195),
    TextSize = 16,
}, titleBar)

local closeButton = make("TextButton", {
    Position = UDim2.new(1, -40, 0, 0),
    Size = UDim2.new(0, 40, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "X",
    TextColor3 = THEME.danger,
    TextSize = 16,
}, titleBar)

-- status card
local infoCard = make("Frame", {
    Position = UDim2.fromOffset(14, 60),
    Size = UDim2.new(1, -28, 0, 56),
    BackgroundColor3 = Color3.fromRGB(15, 22, 20),
    BorderSizePixel = 0,
}, panel)
corner(infoCard, UDim.new(0, 10))
stroke(infoCard, Color3.fromRGB(0, 200, 100), 1.5)

local line1 = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 4),
    Size = UDim2.new(1, -20, 0, 22),
    Font = Enum.Font.GothamBold,
    Text = "…",
    TextColor3 = Color3.fromRGB(0, 255, 205),
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, infoCard)

local line2 = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 28),
    Size = UDim2.new(1, -20, 0, 22),
    Font = Enum.Font.Code,
    Text = "Status: พร้อมตรวจสอบ",
    TextColor3 = Color3.fromRGB(180, 245, 205),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, infoCard)

-- scrolling content
local scroll = make("ScrollingFrame", {
    Name = "Container",
    Position = UDim2.fromOffset(14, 124),
    Size = UDim2.new(1, -28, 1, -176),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = Color3.fromRGB(0, 230, 115),
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
}, panel)
make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

-- footer
local footer = make("Frame", {
    Position = UDim2.new(0, 14, 1, -42),
    Size = UDim2.new(1, -28, 0, 32),
    BackgroundColor3 = THEME.bar,
    BorderSizePixel = 0,
}, panel)
corner(footer, UDim.new(0, 8))

make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -110, 1, 0),
    Font = Enum.Font.GothamBold,
    Text = "เรื่องโปร Hub | Safe Edition",
    TextColor3 = Color3.fromRGB(0, 255, 192),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, footer)

local shutdownButton = make("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -6, 0.5, 0),
    Size = UDim2.fromOffset(92, 22),
    BackgroundColor3 = Color3.fromRGB(130, 58, 62),
    BorderSizePixel = 0,
    AutoButtonColor = true,
    Font = Enum.Font.GothamBold,
    Text = "ปิด Hub",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 11,
}, footer)
corner(shutdownButton, UDim.new(0, 6))

---------------------------------------------------------------------
-- row builders
---------------------------------------------------------------------
local order = 0
local function nextOrder()
    order += 1
    return order
end

local function addSection(text)
    return make("TextLabel", {
        Size = UDim2.new(1, -6, 0, 22),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = THEME.heading,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(),
    }, scroll)
end

local function addToggle(text, initial, onChange)
    local row = make("Frame", {
        Size = UDim2.new(1, -6, 0, 42),
        BackgroundColor3 = THEME.card,
        BorderSizePixel = 0,
        LayoutOrder = nextOrder(),
    }, scroll)
    corner(row, UDim.new(0, 9))

    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -78, 1, 0),
        Font = Enum.Font.GothamSemibold,
        Text = text,
        TextColor3 = THEME.text,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local trackButton = make("TextButton", {
        Position = UDim2.new(1, -60, 0.5, -11),
        Size = UDim2.fromOffset(44, 22),
        BackgroundColor3 = initial and THEME.green or THEME.off,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
    }, row)
    corner(trackButton, UDim.new(0.5, 0))

    local knob = make("Frame", {
        Position = initial and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
    }, trackButton)
    corner(knob, UDim.new(0.5, 0))

    local value = initial
    local function set(newValue, fire)
        value = newValue
        local info = TweenInfo.new(0.18)
        TweenService:Create(trackButton, info, {
            BackgroundColor3 = value and THEME.green or THEME.off,
        }):Play()
        TweenService:Create(knob, info, {
            Position = value and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
        }):Play()
        if fire and onChange then
            onChange(value)
        end
    end

    track(trackButton.Activated:Connect(function()
        set(not value, true)
    end))
    return set
end

local function addActionButton(text, onClick)
    local button = make("TextButton", {
        Size = UDim2.new(1, -6, 0, 36),
        BackgroundColor3 = Color3.fromRGB(26, 40, 30),
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Color3.fromRGB(220, 250, 230),
        TextSize = 12,
        LayoutOrder = nextOrder(),
    }, scroll)
    corner(button, UDim.new(0, 9))
    track(button.Activated:Connect(onClick))
    return button
end

---------------------------------------------------------------------
-- state + read-only diagnostics
---------------------------------------------------------------------
local state = {
    showSpeed = true,
    showPosition = false,
    showSeat = true,
    showRemotes = true,
    remotesFound = 0,
    remotesTotal = 0,
}

local remotePaths = {
    { "RBRCQuest", "Remotes", "WhirlCast" },
    { "RBRCQuest", "Remotes", "WhirlHit" },
    { "RBRCQuest", "Remotes", "WhirlClaim" },
    { "RaycityPickups", "Remotes", "PickupEat" },
    { "RaycityStreaming", "Remotes", "FocusUp" },
}

local function findPath(root, path)
    local current = root
    for _, name in ipairs(path) do
        if not current then return nil end
        current = current:FindFirstChild(name)
    end
    return current
end

local function getCharacterParts()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local seat = humanoid and humanoid.SeatPart
    return character, humanoid, rootPart, seat
end

local function updateReadout()
    if not alive then return end
    local _, _, rootPart, seat = getCharacterParts()

    local top = {}
    if state.showSpeed then
        local part = seat or rootPart
        local speed = part and part.AssemblyLinearVelocity.Magnitude or 0
        table.insert(top, string.format("ความเร็ว: %.1f studs/s", speed))
    end
    if state.showPosition then
        if rootPart then
            local p = rootPart.Position
            table.insert(top, string.format("XYZ: %d, %d, %d", p.X, p.Y, p.Z))
        else
            table.insert(top, "XYZ: -")
        end
    end
    line1.Text = #top > 0 and table.concat(top, "  |  ") or "ปิดการแสดงผลทั้งหมด"

    local bottom = {}
    if state.showSeat then
        table.insert(bottom, seat and ("ที่นั่ง: " .. seat.Parent.Name) or "ไม่ได้อยู่บนที่นั่ง")
    end
    if state.showRemotes then
        table.insert(bottom, string.format("Remote %d/%d", state.remotesFound, state.remotesTotal))
    end
    line2.Text = "Status: " .. (#bottom > 0 and table.concat(bottom, "  |  ") or "-")
end

local function addDiagLine(text, index)
    local label = make("TextLabel", {
        Name = "Diag",
        Size = UDim2.new(1, -6, 0, 30),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Color3.fromRGB(22, 32, 26),
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        Text = text,
        TextColor3 = Color3.fromRGB(225, 235, 230),
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1000 + index,
    }, scroll)
    corner(label, UDim.new(0, 8))
    make("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 6),
        PaddingBottom = UDim.new(0, 6),
    }, label)
end

local function refreshDiagnostics()
    if not alive then return end

    for _, child in ipairs(scroll:GetChildren()) do
        if child.Name == "Diag" then
            child:Destroy()
        end
    end

    local character, humanoid, rootPart, seat = getCharacterParts()
    local index = 0
    local function line(text)
        index += 1
        addDiagLine(text, index)
    end

    line("ผู้เล่น: " .. player.Name .. " (UserId: " .. tostring(player.UserId) .. ")")
    line("ตัวละคร: " .. (character and "พบ" or "ไม่พบ"))
    line("Humanoid: " .. (humanoid and "พบ" or "ไม่พบ"))
    line("HumanoidRootPart: " .. (rootPart and "พบ" or "ไม่พบ"))
    line("สถานะที่นั่ง: " .. (seat and seat:GetFullName() or "ไม่ได้อยู่บนที่นั่ง"))

    local found = 0
    for _, path in ipairs(remotePaths) do
        local instance = findPath(ReplicatedStorage, path)
        if instance then found += 1 end
        line(table.concat(path, "/") .. " : " .. (instance and instance.ClassName or "ไม่พบ"))
    end

    state.remotesFound = found
    state.remotesTotal = #remotePaths
    updateReadout()
end

---------------------------------------------------------------------
-- content
---------------------------------------------------------------------
addSection("📊 การแสดงผล (อ่านอย่างเดียว)")
addToggle("⚡ แสดงความเร็ว (studs/s)", state.showSpeed, function(v)
    state.showSpeed = v
    updateReadout()
end)
addToggle("📍 แสดงพิกัดตัวละคร (XYZ)", state.showPosition, function(v)
    state.showPosition = v
    updateReadout()
end)
addToggle("🪑 แสดงสถานะที่นั่ง", state.showSeat, function(v)
    state.showSeat = v
    updateReadout()
end)
addToggle("📡 แสดงจำนวน Remote ที่พบ", state.showRemotes, function(v)
    state.showRemotes = v
    updateReadout()
end)

addSection("🔎 ตรวจสอบระบบ")
addActionButton("🔄 ตรวจสอบอีกครั้ง", refreshDiagnostics)

---------------------------------------------------------------------
-- wiring
---------------------------------------------------------------------
local bodyParts = { infoCard, scroll, footer }

track(minimizeButton.Activated:Connect(function()
    minimized = not minimized
    for _, part in ipairs(bodyParts) do
        part.Visible = not minimized
    end
    panel.Size = UDim2.fromOffset(PANEL_W, minimized and BAR_H or PANEL_H)
    minimizeButton.Text = minimized and "+" or "—"
end))

track(closeButton.Activated:Connect(function()
    gui:Destroy()
end))
track(shutdownButton.Activated:Connect(function()
    gui:Destroy()
end))

makeDraggable(titleBar, panel, nil)
makeDraggable(pill, pill, function()
    panel.Visible = not panel.Visible
end)

local function updateScale()
    local viewport = gui.AbsoluteSize
    local minDimension = math.min(viewport.X, viewport.Y)
    uiScale.Scale = math.clamp(minDimension / 560, 0.65, 1)
    task.defer(function()
        if alive then
            clampToScreen(panel)
            clampToScreen(pill)
        end
    end)
end

track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

track(player.CharacterAdded:Connect(function()
    task.defer(refreshDiagnostics)
end))

local accumulator = 0
track(RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    if accumulator < 0.25 then return end
    accumulator = 0
    if panel.Visible and not minimized then
        updateReadout()
    end
end))

updateScale()
refreshDiagnostics()

print("[RuengProHub] Neon UI (Safe Edition) loaded.")
