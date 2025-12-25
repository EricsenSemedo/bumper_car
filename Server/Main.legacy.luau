--!strict

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loader = require(ReplicatedStorage.Packages.loader)

print("Server starting...")

-- Load all service modules (must end with "Service")
local serviceModules = Loader.LoadDescendants(ServerScriptService.Server.Services, Loader.MatchesName("Service$"))

-- Instantiate all services
local services = {}
for name, serviceModule in pairs(serviceModules) do
	services[name] = serviceModule.new()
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
