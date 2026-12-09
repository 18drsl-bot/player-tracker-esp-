
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local selectedPlayer = nil
local highlight = nil
local respawnConnection = nil

-- Create GUI
local gui = Instance.new("ScreenGui")
gui.Name = "PlayerTracker"
gui.ResetOnSpawn = false
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(300, 400)
frame.Position = UDim2.new(0.5, -150, 0.5, -200)
frame.BackgroundColor3 = Color3.fromRGB(22, 22, 27)
frame.BorderSizePixel = 0
frame.Parent = gui

local function round(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
end

round(frame, 10)

-- Title
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundTransparency = 1
title.Text = "PLAYER TRACKER"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = frame

-- Selected player display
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

-- Scrollable player list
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

-- Remove existing highlight
local function removeHighlight()
    if highlight then
        highlight:Destroy()
        highlight = nil
    end
end

-- Apply red highlight with white outline
local function applyHighlight()
    removeHighlight()

    if not selectedPlayer then return end

    local character = selectedPlayer.Character
    if not character then return end

    highlight = Instance.new("Highlight")
    highlight.Name = "SelectedPlayerHighlight"
    highlight.Adornee = character
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = character
end

-- Update player list
local refreshList

local function selectPlayer(player)
    if respawnConnection then
        respawnConnection:Disconnect()
    end

    selectedPlayer = player
    status.Text = "Selected: " .. player.DisplayName
    status.TextColor3 = Color3.fromRGB(255, 80, 80)

    applyHighlight()

    -- Reapply after selected player respawns
    respawnConnection = player.CharacterAdded:Connect(function()
        task.wait(0.5)

        if selectedPlayer == player then
            applyHighlight()
        end
    end)

    refreshList()
end

refreshList = function()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local button = Instance.new("TextButton")
            button.Name = player.Name
            button.Size = UDim2.new(1, -6, 0, 36)
            button.Text = player.DisplayName .. " (@" .. player.Name .. ")"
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

            button.MouseButton1Click:Connect(function()
                selectPlayer(player)
            end)
        end
    end
end

-- Bottom buttons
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

local teleportButton = createButton(
    "TELEPORT TO PLAYER",
    305,
    Color3.fromRGB(45, 110, 210)
)

local unhighlightButton = createButton(
    "UNHIGHLIGHT",
    350,
    Color3.fromRGB(190, 40, 40)
)

-- Unhighlight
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

unhighlightButton.MouseButton1Click:Connect(clearSelection)

-- Teleport to selected player
teleportButton.MouseButton1Click:Connect(function()
    if not selectedPlayer then return end

    local character = LocalPlayer.Character
    local target = selectedPlayer.Character

    if character and target then
        local targetRoot = target:FindFirstChild("HumanoidRootPart")

        if targetRoot then
            character:PivotTo(
                targetRoot.CFrame * CFrame.new(0, 0, 4)
            )
        end
    end
end)

-- Update when players join or leave
Players.PlayerAdded:Connect(refreshList)

Players.PlayerRemoving:Connect(function(player)
    if selectedPlayer == player then
        clearSelection()
    end

    task.defer(refreshList)
end)

-- Keep highlight after local respawn
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    applyHighlight()
end)

-- Draggable GUI
local dragging = false
local dragStart
local startPosition

title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = frame.Position
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
    end
end)

UIS.InputChanged:Connect(function(input)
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

refreshList()
