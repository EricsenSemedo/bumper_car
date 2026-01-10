--!strict
--[[
	Main.server.luau
	Server bootstrap script - initializes all services using Loader pattern
]]

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loader = require(ReplicatedStorage.Packages.loader)

print("[Server] Starting...")

-- Load all service modules (must end with "Service")
local servicesFolder = ServerScriptService.Server:FindFirstChild("Services")
if not servicesFolder then
	warn("[Server] No Services folder found - creating empty services table")
end

local serviceModules = servicesFolder 
	and Loader.LoadDescendants(servicesFolder, Loader.MatchesName("Service$"))
	or {}

-- Instantiate all services
local services = {}
for name, serviceModule in pairs(serviceModules) do
	services[name] = serviceModule.new()
	print("[Server] Loaded service:", name)
end

-- Initialize all services with dependency injection (pass services table to each)
for name, service in pairs(services) do
	if service.Init then
		task.spawn(function()
			debug.setmemorycategory(name)
			service:Init(services)
		end)
	end
end

-- Wait a frame for Init to complete
task.wait()

-- Start all services (begin operations)
Loader.SpawnAll(services, "Start")

print("[Server] ✅ All services initialized and started")
