local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Cấu hình mặc định
local AimbotEnabled = false
local TeamCheck = true
local WallCheck = true
local AliveCheck = true
local TargetPart = "Head"
local Smoothness = 0.7 -- Tăng lên để giảm độ trễ và độ lệch khi di chuyển (0.1 - 1)
local HeadOffsetY = 0 -- Tinh chỉnh độ cao (studs), ví dụ 0.15 hoặc -0.15 nếu cần
local FOVRadius = 120 -- Bán kính vòng FOV mặc định (pixel)

-- Tạo giao diện (UI)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AimAssistUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- 1. Vòng tròn FOV ở giữa màn hình
local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "FOVCircle"
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.Size = UDim2.new(0, FOVRadius * 2, 0, FOVRadius * 2)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Visible = false
FOVCircle.Parent = ScreenGui

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Color = Color3.fromRGB(255, 255, 255)
FOVStroke.Thickness = 1.5
FOVStroke.Transparency = 0.2
FOVStroke.Parent = FOVCircle

-- 2. Khung điều khiển kéo thả được
local ControlFrame = Instance.new("Frame")
ControlFrame.Size = UDim2.new(0, 175, 0, 40)
ControlFrame.Position = UDim2.new(0.05, 0, 0.2, 0)
ControlFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
ControlFrame.BackgroundTransparency = 0.2
ControlFrame.Parent = ScreenGui

local FrameCorner = Instance.new("UICorner")
FrameCorner.CornerRadius = UDim.new(0, 8)
FrameCorner.Parent = ControlFrame

local ToggleButton = Instance.new("TextButton")
ToggleButton.Size = UDim2.new(0, 100, 0, 32)
ToggleButton.Position = UDim2.new(0, 4, 0, 4)
ToggleButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleButton.Font = Enum.Font.GothamBold
ToggleButton.TextSize = 14
ToggleButton.Text = "Aim: OFF"
ToggleButton.Parent = ControlFrame

local BtnCorner = Instance.new("UICorner")
BtnCorner.CornerRadius = UDim.new(0, 6)
BtnCorner.Parent = ToggleButton

local FOVInput = Instance.new("TextBox")
FOVInput.Size = UDim2.new(0, 62, 0, 32)
FOVInput.Position = UDim2.new(0, 109, 0, 4)
FOVInput.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
FOVInput.TextColor3 = Color3.fromRGB(255, 255, 255)
FOVInput.PlaceholderColor3 = Color3.fromRGB(160, 160, 160)
FOVInput.Font = Enum.Font.GothamBold
FOVInput.TextSize = 14
FOVInput.PlaceholderText = "FOV"
FOVInput.Text = tostring(FOVRadius)
FOVInput.ClearTextOnFocus = false
FOVInput.Parent = ControlFrame

local InputCorner = Instance.new("UICorner")
InputCorner.CornerRadius = UDim.new(0, 6)
InputCorner.Parent = FOVInput

-- Kéo thả khung điều khiển
local dragging, dragInput, dragStart, startPos
ControlFrame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = ControlFrame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

ControlFrame.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		ControlFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

-- Bật/tắt Aim
ToggleButton.MouseButton1Click:Connect(function()
	AimbotEnabled = not AimbotEnabled
	FOVCircle.Visible = AimbotEnabled
	if AimbotEnabled then
		ToggleButton.Text = "Aim: ON"
		ToggleButton.BackgroundColor3 = Color3.fromRGB(50, 200, 80)
	else
		ToggleButton.Text = "Aim: OFF"
		ToggleButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	end
end)

-- Cập nhật kích thước vòng FOV
FOVInput.FocusLost:Connect(function()
	local newRadius = tonumber(FOVInput.Text)
	if newRadius and newRadius > 0 then
		FOVRadius = math.clamp(newRadius, 10, 1000)
	end
	FOVInput.Text = tostring(FOVRadius)
	FOVCircle.Size = UDim2.new(0, FOVRadius * 2, 0, FOVRadius * 2)
end)

local function GetAimPosition(part)
	return part.Position + Vector3.new(0, HeadOffsetY, 0)
end

-- Kiểm tra vật cản
local function IsVisible(targetPart, targetCharacter)
	if not WallCheck then return true end

	Camera = Workspace.CurrentCamera
	if not Camera then return false end

	local origin = Camera.CFrame.Position
	local aimPos = GetAimPosition(targetPart)
	local direction = aimPos - origin

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
	raycastParams.IgnoreWater = true

	local result = Workspace:Raycast(origin, direction, raycastParams)

	if result then
		return result.Instance:IsDescendantOf(targetCharacter)
	end
	return true
end

-- Tìm mục tiêu gần tâm nhất trong FOV
local function GetClosestTarget()
	Camera = Workspace.CurrentCamera
	if not Camera then return nil end

	local closestTarget = nil
	local shortestDistance = FOVRadius
	local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			if TeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team then
				continue
			end

			local character = player.Character
			if character then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local part = character:FindFirstChild(TargetPart)

				if AliveCheck and (not humanoid or humanoid.Health <= 0) then
					continue
				end

				if part then
					local aimPos = GetAimPosition(part)
					local screenPos, onScreen = Camera:WorldToViewportPoint(aimPos)
					if onScreen then
						local distance = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
						if distance <= shortestDistance then
							if IsVisible(part, character) then
								shortestDistance = distance
								closestTarget = part
							end
						end
					end
				end
			end
		end
	end

	return closestTarget
end

-- Chạy sau bước cập nhật camera mặc định để giảm lệch khung hình
RunService:BindToRenderStep("AimAssistUpdate", Enum.RenderPriority.Camera.Value + 1, function()
	if AimbotEnabled then
		Camera = Workspace.CurrentCamera
		if not Camera then return end

		local target = GetClosestTarget()
		if target then
			local aimPos = GetAimPosition(target)
			local targetCFrame = CFrame.new(Camera.CFrame.Position, aimPos)
			Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, math.clamp(Smoothness, 0.01, 1))
		end
	end
end)
