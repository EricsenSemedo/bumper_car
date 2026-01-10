--!strict
--[[
	CarSpawnService.luau
	Sprint 1 - Card 5: Integration
	
	Handles spawning bumper cars for players and registering them
	with the CollisionService.
	
	For Sprint 1, this creates a simple test car. Full car models
	and customization come in later sprints.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PhysicsConfig = require(ReplicatedStorage.Shared.Car.PhysicsConfig)

local CarSpawnService = {}
CarSpawnService.__index = CarSpawnService

--------------------------------------------------
-- Constants
--------------------------------------------------

local CAR_SIZE = Vector3.new(6, 3, 10)  -- Width, Height, Length
local SPAWN_HEIGHT = 5

--------------------------------------------------
-- Constructor
--------------------------------------------------

function CarSpawnService.new(): Class
	local self = {
		-- Dependencies (injected via Init)
		_collisionService = nil :: any,
		
		-- Player cars
		_playerCars = {} :: { [Player]: Model },
		
		-- Spawn points (populated in Start)
		_spawnPoints = {} :: { BasePart },
		_nextSpawnIndex = 1,
	}
	setmetatable(self, CarSpawnService)
	return self
end

export type Class = typeof(CarSpawnService.new())

--------------------------------------------------
-- Lifecycle (Loader pattern)
--------------------------------------------------

function CarSpawnService:Init(services: { [string]: any })
	self._collisionService = services.CollisionService
	print("[CarSpawnService] Initialized")
end

function CarSpawnService:Start()
	-- Find spawn points in workspace
	self:_FindSpawnPoints()
	
	-- Connect player events
	Players.PlayerAdded:Connect(function(player)
		self:_OnPlayerAdded(player)
	end)
	
	Players.PlayerRemoving:Connect(function(player)
		self:_OnPlayerRemoving(player)
	end)
	
	-- Handle existing players
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			self:_OnPlayerAdded(player)
		end)
	end
	
	print("[CarSpawnService] Started - ready to spawn cars")
end

--------------------------------------------------
-- Public API
--------------------------------------------------

--- Spawn a car for a player at the next available spawn point
function CarSpawnService:SpawnCar(player: Player): Model?
	-- Remove existing car
	self:DespawnCar(player)
	
	-- Get spawn position
	local spawnPosition = self:_GetNextSpawnPosition()
	
	-- Create the car
	local car = self:_CreateCar(player, spawnPosition)
	self._playerCars[player] = car
	
	-- Register with collision service
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if chassis and self._collisionService then
		self._collisionService:RegisterCar(chassis, player)
	end
	
	print("[CarSpawnService] Spawned car for:", player.Name)
	return car
end

--- Remove a player's car
function CarSpawnService:DespawnCar(player: Player)
	local car = self._playerCars[player]
	if not car then return end
	
	-- Unregister from collision service
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if chassis and self._collisionService then
		self._collisionService:UnregisterCar(chassis)
	end
	
	-- Destroy the car
	car:Destroy()
	self._playerCars[player] = nil
	
	print("[CarSpawnService] Despawned car for:", player.Name)
end

--- Get a player's car model
function CarSpawnService:GetCar(player: Player): Model?
	return self._playerCars[player]
end

--------------------------------------------------
-- Private: Spawn Point Management
--------------------------------------------------

function CarSpawnService:_FindSpawnPoints()
	-- Look for SpawnLocation parts or a SpawnPoints folder
	local spawnFolder = workspace:FindFirstChild("SpawnPoints")
	if spawnFolder then
		for _, child in spawnFolder:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(self._spawnPoints, child)
			end
		end
	end
	
	-- Also check for SpawnLocation parts
	for _, spawn in workspace:GetDescendants() do
		if spawn:IsA("SpawnLocation") then
			table.insert(self._spawnPoints, spawn)
		end
	end
	
	print("[CarSpawnService] Found", #self._spawnPoints, "spawn points")
end

function CarSpawnService:_GetNextSpawnPosition(): Vector3
	if #self._spawnPoints > 0 then
		local spawn = self._spawnPoints[self._nextSpawnIndex]
		self._nextSpawnIndex = (self._nextSpawnIndex % #self._spawnPoints) + 1
		return spawn.Position + Vector3.new(0, SPAWN_HEIGHT, 0)
	end
	
	-- Default spawn position if no spawn points
	return Vector3.new(0, SPAWN_HEIGHT, 0)
end

--------------------------------------------------
-- Private: Car Creation
--------------------------------------------------

function CarSpawnService:_CreateCar(player: Player, position: Vector3): Model
	-- Create car model
	local car = Instance.new("Model")
	car.Name = player.Name .. "_Car"
	
	-- Create chassis (main body)
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = CAR_SIZE
	chassis.Position = position
	chassis.Anchored = false
	chassis.CanCollide = true
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.Color = Color3.fromRGB(
		math.random(100, 255),
		math.random(100, 255),
		math.random(100, 255)
	)
	
	-- Apply physics properties
	chassis.CustomPhysicalProperties = PhysicsConfig.CreatePhysicalProperties("Standard")
	
	-- Create attachment for forces
	local attachment = Instance.new("Attachment")
	attachment.Name = "ForceAttachment"
	attachment.Parent = chassis
	
	-- Create VectorForce for thrust
	local vectorForce = Instance.new("VectorForce")
	vectorForce.Name = "ThrustForce"
	vectorForce.Attachment0 = attachment
	vectorForce.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	vectorForce.ApplyAtCenterOfMass = true
	vectorForce.Force = Vector3.zero
	vectorForce.Parent = chassis
	
	-- Create AngularVelocity for steering
	local angularVelocity = Instance.new("AngularVelocity")
	angularVelocity.Name = "SteerAngularVelocity"
	angularVelocity.Attachment0 = attachment
	angularVelocity.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	angularVelocity.MaxTorque = 10000
	angularVelocity.AngularVelocity = Vector3.zero
	angularVelocity.Parent = chassis
	
	-- Create VehicleSeat for player
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.Position = position + Vector3.new(0, 1, 0)
	seat.Anchored = false
	seat.CanCollide = false
	seat.MaxSpeed = 0  -- We handle speed via VectorForce
	seat.Torque = 0    -- We handle steering via AngularVelocity
	seat.TurnSpeed = 0
	
	-- Weld seat to chassis
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = chassis
	seatWeld.Part1 = seat
	seatWeld.Parent = seat
	
	seat.Parent = car
	chassis.Parent = car
	car.PrimaryPart = chassis
	
	car.Parent = workspace
	
	-- Seat the player
	task.defer(function()
		if player.Character then
			local humanoid = player.Character:FindFirstChildWhichIsA("Humanoid")
			if humanoid then
				seat:Sit(humanoid)
			end
		end
	end)
	
	return car
end

--------------------------------------------------
-- Private: Player Events
--------------------------------------------------

function CarSpawnService:_OnPlayerAdded(player: Player)
	-- Wait for character to load
	player.CharacterAdded:Connect(function(_character)
		-- Spawn car when character loads
		task.wait(0.5)  -- Brief delay for character setup
		self:SpawnCar(player)
	end)
	
	-- Handle existing character
	if player.Character then
		task.wait(0.5)
		self:SpawnCar(player)
	end
end

function CarSpawnService:_OnPlayerRemoving(player: Player)
	self:DespawnCar(player)
end

return CarSpawnService
