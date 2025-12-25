-- Services

local replicatedstorage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local runservice = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

-- Variables

local viewmodel = replicatedstorage.ClientModels.ViewModel
local connection = nil
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()
local startSway = CFrame.new()

-- Camera Setup
player.CameraMode = Enum.CameraMode.LockFirstPerson

local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable

local function startView()
	viewmodel:Clone().Parent = camera
	print(camera:GetChildren())
	connection = runservice.RenderStepped:Connect(function()
		camera.ViewModel:SetPrimaryPartCFrame(camera.CFrame)
		local mouseDelta = UIS:GetMouseDelta() / 10
		print(mouseDelta)
		viewmodel.PrimaryPart.CFrame =
			CFrame.new(viewmodel.PrimaryPart.CFrame:Lerp(CFrame.new(mouseDelta.X * 0.1, mouseDelta.Y * 0.2, 0), 0.3))
	end)
end

startView()
