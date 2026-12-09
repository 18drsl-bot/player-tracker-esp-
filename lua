
-- SERVICES
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- UNLOAD PREVIOUS INSTANCE
local previous = PlayerGui:FindFirstChild("PlayerTracker")

if previous then
    local unload = previous:FindFirstChild("Unload")

    if unload then
        unload:Fire()
        task.wait()
    end

    previous:Destroy()
end

-- SETTINGS
local selectedPlayer = nil
local highlight = nil
local respawnConnection = nil
local connections = {}
local changingKey = false
local unloaded = false

local savedKey = PlayerGui:GetAttribute("TrackerKeybind")
local toggleKey = Enum.KeyCode[savedKey or "K"]
    or Enum.KeyCode.K

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

-- CREATE GUI
local gui = Instance.new("ScreenGui")
gui.Name = "PlayerTracker"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(300, 445)
frame.Position = UDim2.new(0.5, -150, 0.5, -222)
frame.BackgroundColor3 = Color3.fromRGB(22, 22, 27)
frame.BorderSizePixel = 0
frame.Parent = gui

local function round(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
end

round(frame, 10)

-- TITLE
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "PLAYER TRACKER"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Active = true
title.Parent = frame

-- SELECTED PLAYER DISPLAY
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 35)
status.Position = UDim2.fromOffset(10, 40)
status.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
status.TextColor3 = Color3.fromRGB(255, 255, 255)
status.Text = "Selected: None"
status.TextSize = 13
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Font = Enum.Font.Gotham
status.Parent = frame

round(status, 6)

-- PLAYER LIST
local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 0, 210)
list.Position = UDim2.fromOffset(10, 85)
list.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame

round(list, 6)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.Name
layout.Parent = list

-- REMOVE ESP
local function removeHighlight()
    if highlight then
        highlight:Destroy()
        highlight = nil
    end
end

-- APPLY ESP
local function applyHighlight()
    removeHighlight()

    if unloaded or not selectedPlayer then
        return
    end

    local character = selectedPlayer.Character

    if not character then
        return
    end

    highlight = Instance.new("Highlight")
    highlight.Name = "SelectedPlayerHighlight"
    highlight.Adornee = character

    -- Solid red body
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0

    -- White outline
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineTransparency = 0

    -- ESP visible through walls
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

    highlight.Parent = character
end

local refreshList

-- SELECT PLAYER
local function selectPlayer(player)
    if unloaded then return end

    if respawnConnection then
        respawnConnection:Disconnect()
        respawnConnection = nil
    end

    selectedPlayer = player

    status.Text = "Selected: " .. player.DisplayName
    status.TextColor3 = Color3.fromRGB(255, 80, 80)

    applyHighlight()

    -- Reapply ESP when target respawns
    respawnConnection = player.CharacterAdded:Connect(function()
        task.wait(0.5)

        if not unloaded and selectedPlayer == player then
            applyHighlight()
        end
    end)

    refreshList()
end

-- REFRESH PLAYER LIST
refreshList = function(excludedPlayer)
    if unloaded then return end

    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player ~= excludedPlayer then
            local button = Instance.new("TextButton")

            button.Name = player.Name
            button.Size = UDim2.new(1, -6, 0, 36)

            button.Text = player.DisplayName
                .. " (@" .. player.Name .. ")"

            button.TextColor3 = Color3.fromRGB(255, 255, 255)
            button.Font = Enum.Font.Gotham
            button.TextSize = 12
            button.TextTruncate = Enum.TextTruncate.AtEnd
            button.AutoButtonColor = false

            if selectedPlayer == player then
                button.BackgroundColor3 = Color3.fromRGB(200, 35, 35)
            else
                button.BackgroundColor3 = Color3.fromRGB(48, 48, 55)
            end

            button.Parent = list
            round(button, 5)

            button.Activated:Connect(function()
                selectPlayer(player)
            end)
        end
    end
end

-- BUTTON CREATOR
local function createButton(text, y, color)
    local button = Instance.new("TextButton")

    button.Size = UDim2.new(1, -20, 0, 36)
    button.Position = UDim2.fromOffset(10, y)
    button.BackgroundColor3 = color
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.Text = text
    button.Parent = frame

    round(button, 6)

    return button
end

-- TELEPORT BUTTON
local teleportButton = createButton(
    "TELEPORT TO PLAYER",
    305,
    Color3.fromRGB(45, 110, 210)
)

-- UNHIGHLIGHT BUTTON
local unhighlightButton = createButton(
    "UNHIGHLIGHT",
    350,
    Color3.fromRGB(190, 40, 40)
)

-- KEYBIND BUTTON
local keybindButton = createButton(
    "KEYBIND: " .. toggleKey.Name,
    395,
    Color3.fromRGB(65, 65, 80)
)

-- CLEAR SELECTION
local function clearSelection()
    removeHighlight()

    if respawnConnection then
        respawnConnection:Disconnect()
        respawnConnection = nil
    end

    selectedPlayer = nil

    status.Text = "Selected: None"
    status.TextColor3 = Color3.fromRGB(255, 255, 255)

    refreshList()
end

connect(unhighlightButton.Activated, clearSelection)

-- TELEPORT
connect(teleportButton.Activated, function()
    if not selectedPlayer then
        return
    end

    local character = LocalPlayer.Character
    local target = selectedPlayer.Character

    if not character or not target then
        return
    end

    local targetRoot = target:FindFirstChild("HumanoidRootPart")
    local localRoot = character:FindFirstChild("HumanoidRootPart")

    if targetRoot and localRoot then
        character:PivotTo(
            targetRoot.CFrame * CFrame.new(0, 0, 4)
        )
    end
end)

-- CHANGE KEYBIND
connect(keybindButton.Activated, function()
    changingKey = true

    keybindButton.Text = "PRESS ANY KEY..."
    keybindButton.BackgroundColor3 = Color3.fromRGB(180, 120, 30)
end)

-- KEYBOARD INPUT
connect(UIS.InputBegan, function(input, processed)
    if unloaded then return end

    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    -- Capture new keybind
    if changingKey then
        if input.KeyCode == Enum.KeyCode.Unknown then
            return
        end

        -- Escape cancels editing
        if input.KeyCode ~= Enum.KeyCode.Escape then
            toggleKey = input.KeyCode

            PlayerGui:SetAttribute(
                "TrackerKeybind",
                toggleKey.Name
            )
        end

        changingKey = false

        keybindButton.Text = "KEYBIND: " .. toggleKey.Name
        keybindButton.BackgroundColor3 = Color3.fromRGB(65, 65, 80)

        return
    end

    -- Ignore typing in chat
    if processed or UIS:GetFocusedTextBox() then
        return
    end

    -- Open or close GUI
    if input.KeyCode == toggleKey then
        gui.Enabled = not gui.Enabled
    end
end)

-- PLAYER JOINING
connect(Players.PlayerAdded, function()
    refreshList()
end)

-- PLAYER LEAVING
connect(Players.PlayerRemoving, function(player)
    if selectedPlayer == player then
        clearSelection()
    end

    refreshList(player)
end)

-- KEEP ESP AFTER LOCAL RESPAWN
connect(LocalPlayer.CharacterAdded, function()
    task.wait(0.5)

    if not unloaded then
        applyHighlight()
    end
end)

-- DRAGGABLE GUI
local dragging = false
local dragStart
local startPosition

connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = frame.Position
    end
end)

connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
    end
end)

connect(UIS.InputChanged, function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - dragStart

        frame.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

-- AUTOMATIC UNLOAD
local unload = Instance.new("BindableEvent")
unload.Name = "Unload"
unload.Parent = gui

local function cleanup()
    if unloaded then return end

    unloaded = true
    dragging = false
    changingKey = false

    removeHighlight()

    if respawnConnection then
        respawnConnection:Disconnect()
        respawnConnection = nil
    end

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end

    table.clear(connections)

    selectedPlayer = nil
    gui:Destroy()
end

connect(unload.Event, cleanup)

-- INITIALIZE
refreshList()

print("Player Tracker loaded!")
print("Toggle keybind: " .. toggleKey.Name)
print("Through-wall ESP enabled!")
