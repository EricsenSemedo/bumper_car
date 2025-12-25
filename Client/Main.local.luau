--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Loader = require(ReplicatedStorage.Packages.loader)

-- Disable reset button (wait for CoreGUI to load)
repeat
	local success = pcall(function()
		StarterGui:SetCore("ResetButtonCallback", false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	if not success then
		task.wait(0.1) -- Cooldown to avoid freezing
	end
until success

-- Load all controllers (must end with "Controller")
local controllerFolder = script.Parent:FindFirstChild("Controller")
if not controllerFolder then
	error(
		"[Client] Controller folder not found! This is a critical failure - client cannot function without controllers."
	)
end

local controllerModules = Loader.LoadDescendants(controllerFolder, Loader.MatchesName("Controller$"))

-- Instantiate all controllers
local controllers = {}
for name, controllerModule in pairs(controllerModules) do
	controllers[name] = controllerModule.new()
end

-- Initialize all controllers with dependency injection (pass controllers table to each)
for name, controller in pairs(controllers) do
	if controller.Init then
		task.spawn(function()
			debug.setmemorycategory(name)
			controller:Init(controllers)
		end)
	end
end

-- Wait a frame for Init to complete
task.wait()

-- Start all controllers (begin operations)
Loader.SpawnAll(controllers, "Start")

-- Request snapshot after controllers are ready (in case server sent it before we were ready)
task.wait(0.1)
local packets = require(ReplicatedStorage.Shared.Network.Packets)
packets.RequestSnapshot.send({})
