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
local currentTab = "Players"
local friendCache = {} -- [UserId] = true / false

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
frame.Size = UDim2.fromOffset(300, 455)
frame.Position = UDim2.new(0.5, -150, 0.5, -227)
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

-- TABS
local TAB_ACTIVE = Color3.fromRGB(45, 110, 210)
local TAB_INACTIVE = Color3.fromRGB(48, 48, 55)

local function createTab(text, xScale, xOffset)
    local tab = Instance.new("TextButton")
    tab.Size = UDim2.new(0.5, -13, 0, 28)
    tab.Position = UDim2.new(xScale, xOffset, 0, 40)
    tab.BackgroundColor3 = TAB_INACTIVE
    tab.TextColor3 = Color3.fromRGB(255, 255, 255)
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 13
    tab.Text = text
    tab.AutoButtonColor = false
    tab.Parent = frame

    round(tab, 6)

    return tab
end

local playersTab = createTab("PLAYERS", 0, 10)
local friendsTab = createTab("FRIENDS", 0.5, 3)
playersTab.BackgroundColor3 = TAB_ACTIVE

-- SELECTED PLAYER DISPLAY
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 30)
status.Position = UDim2.fromOffset(10, 75)
status.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
status.TextColor3 = Color3.fromRGB(255, 255, 255)
status.Text = "Selected: None"
status.TextSize = 13
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Font = Enum.Font.Gotham
status.Parent = frame

round(status, 6)

-- SEARCH BOX (filters the list below)
local userBox = Instance.new("TextBox")
userBox.Size = UDim2.new(1, -20, 0, 32)
userBox.Position = UDim2.fromOffset(10, 112)
userBox.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
userBox.BorderSizePixel = 0
userBox.TextColor3 = Color3.fromRGB(255, 255, 255)
userBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
userBox.PlaceholderText = "Search a player..."
userBox.Text = ""
userBox.TextSize = 13
userBox.TextTruncate = Enum.TextTruncate.AtEnd
userBox.Font = Enum.Font.Gotham
userBox.ClearTextOnFocus = false
userBox.Parent = frame

round(userBox, 6)

-- PLAYER LIST
local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 0, 165)
list.Position = UDim2.fromOffset(10, 151)
list.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame

round(list, 6)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder -- best search match first
layout.Parent = list

-- Shown when the Friends tab has nobody to list
local emptyLabel = Instance.new("TextLabel")
emptyLabel.Name = "EmptyLabel"
emptyLabel.Size = UDim2.new(1, -6, 0, 36)
emptyLabel.BackgroundTransparency = 1
emptyLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
emptyLabel.Font = Enum.Font.Gotham
emptyLabel.TextSize = 12
emptyLabel.Text = "No friends in this server"
emptyLabel.Visible = false
emptyLabel.Parent = list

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

-- WHAT IS TYPED IN THE SEARCH BOX (lowercase, no spaces around it, no leading @)
local function searchText()
    local text = userBox.Text:lower()
    text = text:gsub("%s+$", "")
    text = text:gsub("^%s*@?", "")
    return text
end

-- PLAYERS TO SHOW, BEST MATCH FIRST
-- Exact username, then exact display name, then names that start with
-- the text, then names that contain it anywhere
local function searchResults(excludedPlayer)
    local text = searchText()
    local results, rank = {}, {}

    for _, player in ipairs(Players:GetPlayers()) do
        local inTab = currentTab == "Players"
            or friendCache[player.UserId] == true

        if player ~= LocalPlayer and player ~= excludedPlayer and inTab then
            local name = player.Name:lower()
            local display = player.DisplayName:lower()

            if text == "" then
                rank[player] = 5
            elseif name == text then
                rank[player] = 1
            elseif display == text then
                rank[player] = 2
            elseif name:sub(1, #text) == text or display:sub(1, #text) == text then
                rank[player] = 3
            elseif name:find(text, 1, true) or display:find(text, 1, true) then
                rank[player] = 4
            end

            if rank[player] then
                table.insert(results, player)
            end
        end
    end

    table.sort(results, function(a, b)
        if rank[a] ~= rank[b] then
            return rank[a] < rank[b]
        end
        return a.Name:lower() < b.Name:lower()
    end)

    return results, text
end

-- WHO IS IN THE SERVER RIGHT NOW (to notice when someone leaves or joins)
local lastDrawn = ""
local function whoIsHere()
    local ids = {}
    for _, player in ipairs(Players:GetPlayers()) do
        table.insert(ids, player.UserId)
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- REFRESH PLAYER LIST
refreshList = function(excludedPlayer)
    if unloaded then return end

    lastDrawn = excludedPlayer and "" or whoIsHere() -- someone still leaving: check again soon

    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local results, text = searchResults(excludedPlayer)

    for order, player in ipairs(results) do
        -- While searching, the best match is at the top and shown in blue
        local top = text ~= "" and order == 1

        local button = Instance.new("TextButton")

        button.Name = player.Name
        button.LayoutOrder = order
        button.Size = UDim2.new(1, -6, 0, 36)

        button.Text = player.DisplayName
            .. " (@" .. player.Name .. ")"

        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.Font = top and Enum.Font.GothamBold or Enum.Font.Gotham
        button.TextSize = 12
        button.TextTruncate = Enum.TextTruncate.AtEnd
        button.AutoButtonColor = false

        if selectedPlayer == player then
            button.BackgroundColor3 = Color3.fromRGB(200, 35, 35)
        elseif top then
            button.BackgroundColor3 = TAB_ACTIVE
        else
            button.BackgroundColor3 = Color3.fromRGB(48, 48, 55)
        end

        button.Parent = list
        round(button, 5)

        button.Activated:Connect(function()
            selectPlayer(player)
        end)
    end

    emptyLabel.Visible = #results == 0
    if text ~= "" then
        emptyLabel.Text = "No player found"
    elseif currentTab == "Friends" then
        emptyLabel.Text = "No friends in this server"
    else
        emptyLabel.Text = "Nobody else is here"
    end
end

-- CHECK IF A PLAYER IS YOUR FRIEND
local function checkFriend(player)
    if player == LocalPlayer or friendCache[player.UserId] ~= nil then
        return
    end

    -- Runs separately because this request has to wait for Roblox
    task.spawn(function()
        local success, isFriend = pcall(function()
            return LocalPlayer:IsFriendsWith(player.UserId)
        end)

        -- A failed check stays empty, so opening the tab tries again
        if not success or unloaded or player.Parent ~= Players then
            return
        end

        friendCache[player.UserId] = isFriend

        if isFriend and currentTab == "Friends" then
            refreshList()
        end
    end)
end

-- SWITCH TAB
local function setTab(name)
    currentTab = name

    playersTab.BackgroundColor3 = name == "Players" and TAB_ACTIVE or TAB_INACTIVE
    friendsTab.BackgroundColor3 = name == "Friends" and TAB_ACTIVE or TAB_INACTIVE

    if name == "Friends" then
        for _, player in ipairs(Players:GetPlayers()) do
            checkFriend(player)
        end
    end

    list.CanvasPosition = Vector2.zero
    refreshList()
end

connect(playersTab.Activated, function()
    setTab("Players")
end)

connect(friendsTab.Activated, function()
    setTab("Friends")
end)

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
    325,
    Color3.fromRGB(45, 110, 210)
)

-- UNHIGHLIGHT BUTTON
local unhighlightButton = createButton(
    "UNHIGHLIGHT",
    367,
    Color3.fromRGB(190, 40, 40)
)

-- KEYBIND BUTTON
local keybindButton = createButton(
    "KEYBIND: " .. toggleKey.Name,
    409,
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
-- Returns true if it worked
local function teleportTo(player)
    local character = LocalPlayer.Character
    local target = player.Character

    if not character or not target then
        return false
    end

    local targetRoot = target:FindFirstChild("HumanoidRootPart")
    local localRoot = character:FindFirstChild("HumanoidRootPart")

    if not targetRoot or not localRoot then
        return false
    end

    character:PivotTo(
        targetRoot.CFrame * CFrame.new(0, 0, 4)
    )

    return true
end

connect(teleportButton.Activated, function()
    if selectedPlayer then
        teleportTo(selectedPlayer)
    end
end)

-- Update the list as you type
connect(userBox:GetPropertyChangedSignal("Text"), function()
    list.CanvasPosition = Vector2.zero
    refreshList()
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
connect(Players.PlayerAdded, function(player)
    checkFriend(player)
    refreshList()
end)

-- PLAYER LEAVING
connect(Players.PlayerRemoving, function(player)
    if selectedPlayer == player then
        clearSelection()
    end

    friendCache[player.UserId] = nil
    refreshList(player)
end)

-- SAFETY NET: CHECK EVERY SECOND
-- Redraws the list when someone left or joined without the events above catching it
task.spawn(function()
    while not unloaded do
        task.wait(1)
        if unloaded then break end

        if selectedPlayer and selectedPlayer.Parent ~= Players then
            clearSelection()
        end

        if whoIsHere() ~= lastDrawn then
            refreshList()
        end
    end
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
for _, player in ipairs(Players:GetPlayers()) do
    checkFriend(player)
end

refreshList()

print("Player Tracker loaded!")
print("Toggle keybind: " .. toggleKey.Name)
print("Through-wall ESP enabled!")
