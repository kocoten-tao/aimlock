if not game:IsLoaded() then
    game.Loaded:Wait()
end

local LayerLib = loadstring(game:HttpGet("https://loadstring.net/raw/T5boNFYrO6"))()

local AutofarmData = {
    Enabled = false,
    AutoX2 = true,
    ThrowAmt = 5,
    PowerTime = 10
}

local ConfigFile = "ThrowFoodForAnimalsVaehzFarm.json"
if isfile(ConfigFile) then
    local ok, decoded = pcall(function()
        return game:GetService("HttpService"):JSONDecode(readfile(ConfigFile))
    end)
    if ok and type(decoded) == "table" then
        AutofarmData.ThrowAmt = tonumber(decoded.ThrowAmt) or AutofarmData.ThrowAmt
        AutofarmData.PowerTime = tonumber(decoded.PowerTime) or AutofarmData.PowerTime
        if decoded.AutoX2 ~= nil then
            AutofarmData.AutoX2 = decoded.AutoX2
        end
    end
end
AutofarmData.Enabled = false

--[[
SERVICES
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")

local Plr = Players.LocalPlayer
local PlayerGui = Plr:WaitForChild("PlayerGui")

local function getGuiContainers()
    local list = {CoreGui, PlayerGui}
    if typeof(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            table.insert(list, hui)
        end
    end
    return list
end

-- Ghi lại toàn bộ ScreenGui có sẵn trước khi khởi tạo LayerLib
local existingGuis = {}
for _, container in ipairs(getGuiContainers()) do
    for _, gui in ipairs(container:GetChildren()) do
        existingGuis[gui] = true
    end
end

local Window = LayerLib.new({Accent = Color3.fromRGB(255, 0, 0)})

local AutofarmSect = Window:Section("Autofarm", "")
local BonusSect = Window:Section("Auto Bonus", "")

local ToggleGroup = AutofarmSect:Group("Toggle")
local ConfigGroup = AutofarmSect:Group("Configurations")
local BonusGroup = BonusSect:Group("x2 Bonus")

-- Bắt tất cả GUI do LayerLib tạo ra
local LibGuis = {}
local LibVisibleStates = {}

local function captureLibGuis(ignoreGui)
    for _, container in ipairs(getGuiContainers()) do
        for _, gui in ipairs(container:GetChildren()) do
            if gui:IsA("ScreenGui") and gui ~= ignoreGui and not existingGuis[gui] then
                if not table.find(LibGuis, gui) then
                    table.insert(LibGuis, gui)
                end
            end
        end
    end
end

-- Tạo nút tròn nhỏ "veahz" ở giữa, không biến mất khi bấm
local ToggleGui = Instance.new("ScreenGui")
ToggleGui.Name = "VeahzMinimizeGui"
ToggleGui.ResetOnSpawn = false
ToggleGui.DisplayOrder = 999999
ToggleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parentSet = false
if typeof(gethui) == "function" then
    parentSet = pcall(function()
        ToggleGui.Parent = gethui()
    end)
end
if not parentSet then
    parentSet = pcall(function()
        ToggleGui.Parent = CoreGui
    end)
end
if not parentSet or not ToggleGui.Parent then
    ToggleGui.Parent = PlayerGui
end

task.defer(function()
    captureLibGuis(ToggleGui)
end)

local CircleBtn = Instance.new("TextButton")
CircleBtn.Name = "VeahzToggle"
CircleBtn.Size = UDim2.new(0, 42, 0, 42)
CircleBtn.Position = UDim2.new(0, 16, 0.5, -21)
CircleBtn.BackgroundColor3 = Color3.fromRGB(220, 20, 20)
CircleBtn.BorderSizePixel = 0
CircleBtn.Text = "veahz"
CircleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CircleBtn.TextSize = 11
CircleBtn.Font = Enum.Font.GothamBold
CircleBtn.TextXAlignment = Enum.TextXAlignment.Center
CircleBtn.TextYAlignment = Enum.TextYAlignment.Center
CircleBtn.AutoButtonColor = true
CircleBtn.Active = true
CircleBtn.Parent = ToggleGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = CircleBtn

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(255, 255, 255)
Stroke.Thickness = 1.5
Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
Stroke.Parent = CircleBtn

local MenuVisible = true
local function setMenuVisible(state)
    captureLibGuis(ToggleGui)
    MenuVisible = state

    for _, gui in ipairs(LibGuis) do
        if gui and gui.Parent then
            gui.Enabled = state
            for _, child in ipairs(gui:GetChildren()) do
                if child:IsA("GuiObject") then
                    if not state then
                        if LibVisibleStates[child] == nil then
                            LibVisibleStates[child] = child.Visible
                        end
                        child.Visible = false
                    else
                        child.Visible = (LibVisibleStates[child] ~= false)
                        LibVisibleStates[child] = nil
                    end
                end
            end
        end
    end
end

-- Hỗ trợ cả kéo thả lẫn chạm mở/tắt mượt trên điện thoại
local dragging = false
local dragStart = nil
local startPos = nil
local movedDistance = 0

CircleBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = CircleBtn.Position
        movedDistance = 0
    end
end)

CircleBtn.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        movedDistance = delta.Magnitude
        if movedDistance > 6 then
            CircleBtn.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end
end)

CircleBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if dragging then
            dragging = false
            if movedDistance <= 8 then
                setMenuVisible(not MenuVisible)
            end
        end
    end
end)

local DataController = require(Plr:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Controllers"):WaitForChild("DataController"))
local StandsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("StandsConfig"))
local FoodsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("FoodsConfig"))
local BalanceCurve = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BalanceCurve"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local StartThrowPos = Vector3.new(0, 5, -39)
local FallbackTrainPos = Vector3.new(-19.9, 5.5, -9.4)

-- Hàm lấy vị trí máy tập thuộc đúng Plot của người chơi (cột 2 / plot hiện tại)
local function getMyTrainPosition()
    local plotsFolder = workspace:FindFirstChild("Plots")
    if plotsFolder then
        local plotIdx = Plr:GetAttribute("PlotIndex")
        local myPlot = plotIdx and plotsFolder:FindFirstChild(tostring(plotIdx))
        if myPlot then
            local serverFolder = myPlot:FindFirstChild("Server")
            local pullUpStand = serverFolder and serverFolder:FindFirstChild("PullUpStand")
            if pullUpStand then
                return pullUpStand:GetPivot().Position + Vector3.new(0, 2, 0)
            end
        end
    end
    return FallbackTrainPos
end

-- Tự kích hoạt ProximityPrompt trên máy tập nếu game yêu cầu tương tác
local function triggerTrainPrompt()
    local plotsFolder = workspace:FindFirstChild("Plots")
    if not plotsFolder then return end
    local plotIdx = Plr:GetAttribute("PlotIndex")
    local myPlot = plotIdx and plotsFolder:FindFirstChild(tostring(plotIdx))
    local serverFolder = myPlot and myPlot:FindFirstChild("Server")
    local pullUpStand = serverFolder and serverFolder:FindFirstChild("PullUpStand")
    if pullUpStand and typeof(fireproximityprompt) == "function" then
        for _, desc in ipairs(pullUpStand:GetDescendants()) do
            if desc:IsA("ProximityPrompt") and desc.Enabled then
                pcall(function()
                    fireproximityprompt(desc)
                end)
            end
        end
    end
end

local RunId = 0

local function isActive(id)
    return AutofarmData.Enabled and id == RunId
end

local function interruptibleWait(duration, id)
    local elapsed = 0
    while elapsed < duration do
        if not isActive(id) then
            return false
        end
        local step = math.min(0.1, duration - elapsed)
        task.wait(step)
        elapsed += step
    end
    return isActive(id)
end

local function moveCharacterTo(pos, id)
    if not isActive(id) then return false end
    local char = Plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hrp then return false end

    local currentLook = hrp.CFrame.LookVector
    char:PivotTo(CFrame.lookAt(pos, pos + currentLook))

    return interruptibleWait(0.15, id)
end

local function clickGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") then return end

    if typeof(firesignal) == "function" then
        pcall(function() firesignal(btn.Activated) end)
        pcall(function() firesignal(btn.MouseButton1Click) end)
        pcall(function() firesignal(btn.MouseButton1Down) end)
        pcall(function() firesignal(btn.TouchTap) end)
    end

    pcall(function()
        local inset = GuiService:GetGuiInset()
        local pos = btn.AbsolutePosition + (btn.AbsoluteSize / 2) + inset
        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
        task.wait(0.02)
        VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
    end)
end

local function scanAndClickX2()
    for _, obj in ipairs(PlayerGui:GetDescendants()) do
        if obj:IsA("TextLabel") and obj.Visible then
            local txt = string.lower(obj.Text or "")
            if txt == "x2" or txt == "×2" or txt == "2x" then
                local parent = obj.Parent
                while parent and parent ~= PlayerGui do
                    if parent:IsA("GuiButton") and parent.Visible then
                        clickGuiButton(parent)
                        return
                    end
                    parent = parent.Parent
                end
            end
        end
    end
end

task.spawn(function()
    while task.wait(0.15) do
        if AutofarmData.AutoX2 then
            pcall(scanAndClickX2)
        end
    end
end)

local function runAutofarm(id)
    while isActive(id) do
        -- 1. Purchase
        local bestowned = 0
        for i = 1, FoodsConfig.Count() do
            if DataController:GetPath("OwnedFoods." .. i) == true then
                bestowned = i
            end
        end

        local food, foodprice
        for i = FoodsConfig.Count(), bestowned + 1, -1 do
            if not isActive(id) then return end
            local f = FoodsConfig.Get(i)
            local p = BalanceCurve.GetItemPrice(Plr, f)
            if p > 0 and p <= DataController:Get("Money") then
                food, foodprice = f, p
                break
            end
        end

        if not isActive(id) then return end

        local nextStand = StandsConfig.Get(DataController:Get("Stand") + 1)
        local standprice = BalanceCurve.GetItemPrice(Plr, nextStand)
        if foodprice then
            if standprice >= foodprice then
                if standprice <= DataController:Get("Money") then
                    Remotes:WaitForChild("Stand_Upgrade"):InvokeServer()
                else
                    Remotes:WaitForChild("Shop_Buy"):InvokeServer(food.Index)
                end
            else
                Remotes:WaitForChild("Shop_Buy"):InvokeServer(food.Index)
            end
        else
            if standprice <= DataController:Get("Money") then
                Remotes:WaitForChild("Stand_Upgrade"):InvokeServer()
            end
        end

        if not isActive(id) then return end

        -- 2. Throw
        local TimesThrown = 0
        while isActive(id) and TimesThrown < AutofarmData.ThrowAmt do
            if not moveCharacterTo(StartThrowPos, id) then return end

            local startthrow = Remotes:WaitForChild("Throw_Start"):InvokeServer()
            if not isActive(id) then return end
            if not startthrow or not startthrow.Ok then
                if not interruptibleWait(0.1, id) then return end
                continue
            end

            if not interruptibleWait(0.05, id) then return end
            Remotes:WaitForChild("Throw_MeterStarted"):FireServer()
            if not interruptibleWait(0.05, id) then return end
            Remotes:WaitForChild("Throw_Resolve"):InvokeServer(1)
            if not interruptibleWait(0.05, id) then return end
            Remotes:WaitForChild("Throw_Complete"):InvokeServer()

            TimesThrown += 1
            if not interruptibleWait(0.05, id) then return end
        end

        if not isActive(id) then return end

        -- 3. Equip Best
        Remotes:WaitForChild("Plot_EquipBest"):InvokeServer()
        if not interruptibleWait(0.2, id) then return end

        -- 4. Train (dịch chuyển đến máy tập của Plot và kích hoạt)
        if not moveCharacterTo(getMyTrainPosition(), id) then return end
        triggerTrainPrompt()

        interruptibleWait(AutofarmData.PowerTime, id)

        pcall(function()
            Remotes:WaitForChild("Training_Stop"):InvokeServer()
        end)

        if not interruptibleWait(0.5, id) then return end
    end
end

ToggleGroup:Toggle({
    Name = "Enabled",
    Default = false,
    Callback = function(bool)
        AutofarmData.Enabled = bool
        RunId += 1

        if bool then
            local currentId = RunId
            task.spawn(function()
                runAutofarm(currentId)
            end)
        else
            pcall(function()
                Remotes:WaitForChild("Training_Stop"):InvokeServer()
            end)
        end
    end
})

BonusGroup:Toggle({
    Name = "Auto Click x2",
    Default = AutofarmData.AutoX2,
    Callback = function(bool)
        AutofarmData.AutoX2 = bool
    end
})

ConfigGroup:Slider({
    Name = "Times to throw",
    Min = 1,
    Max = 100,
    Default = AutofarmData.ThrowAmt,
    Callback = function(amt)
        AutofarmData.ThrowAmt = amt
    end
})

ConfigGroup:Slider({
    Name = "Seconds to train",
    Min = 5,
    Max = 1800,
    Default = AutofarmData.PowerTime,
    Callback = function(amt)
        AutofarmData.PowerTime = amt
    end
})

Remotes:WaitForChild("Training_Bonus").OnClientEvent:Connect(function(this, that)
    if AutofarmData.AutoX2 then
        pcall(function()
            Remotes:WaitForChild("Training_TapBonus"):InvokeServer(this, that)
        end)
        task.defer(scanAndClickX2)
    end
end)

task.spawn(function()
    while task.wait(2) do
        pcall(function()
            writefile(ConfigFile, game:GetService("HttpService"):JSONEncode({
                ThrowAmt = AutofarmData.ThrowAmt,
                PowerTime = AutofarmData.PowerTime,
                AutoX2 = AutofarmData.AutoX2
            }))
        end)
    end
end)
