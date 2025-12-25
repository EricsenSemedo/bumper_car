local Players = game:GetService("Players")
local ReplicatedService = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local charEvent = game:GetService("ReplicatedStorage").Remotes.CharacterEvent
local player = Players.LocalPlayer
local scrollFrame = player.PlayerGui:WaitForChild("CharacterCreation").Frame.Frame.Frame.HeadScroll
local scrollButton = scrollFrame.ImageButton
local mouseBegan = false

local characterCreator = player.PlayerGui:WaitForChild("CharacterCreation").Frame

local hairs = {}
local shirts = {}
local pants = {}

local function alignValue(value, enable)
	if enable == false then
		return value
	else
		local convertValue = value * 10
		return math.floor(convertValue)/10
	end
end

local function activateUI()
	if characterCreator.Visible == true then
		local newBlur = Instance.new("BlurEffect")
		newBlur.Parent = game.Lighting
		scrollButton.MouseButton1Down:Connect(function()
			mouseBegan = true
		end)

		UIS.InputChanged:Connect(function(input)
			if mouseBegan then
				local mouse = player:GetMouse()
				-- Get delta between mouse current X axis position & scrollBar parent frame X axis position
				local deltaMouseX = mouse.X - scrollFrame.AbsolutePosition.X
				-- Clamp so the slider does not go out of bounds while also getting a percentage by dividing delta but size
				local clampPos = math.clamp(deltaMouseX/scrollFrame.AbsoluteSize.X,0,1)
				-- Update the position relative to scale, align if needed
				scrollButton.Position = UDim2.new(alignValue(clampPos, false),0,scrollButton.Position.Y.Scale,0)
			end
		end)

		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				mouseBegan = false
			end
		end)
	else
		return
	end
end

charEvent.OnClientEvent:Connect(function()
	characterCreator.Visible = true
	activateUI()
end)


