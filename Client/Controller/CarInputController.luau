--!strict
--[[
	CarInputController.luau
	Sprint 1 - Card 5: Integration & Test Drive
	
	Wires InputController → CarController on the local player's car.
	Polls input every frame and updates car movement.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarController = require(ReplicatedStorage.Shared.Car.CarController)
local CollisionHandler = require(ReplicatedStorage.Shared.Car.CollisionHandler)

local CarInputController = {}
CarInputController.__index = CarInputController

--------------------------------------------------
-- Constructor
--------------------------------------------------

function CarInputController.new(): Class
	local self = {
		-- Dependencies (injected via Init)
		_inputController = nil :: any,
		
		-- Car instances
		_carController = nil :: CarController.Class?,
		_collisionHandler = nil :: CollisionHandler.Class?,
		
		-- State
		_isActive = false,
		_renderConnection = nil :: RBXScriptConnection?,
	}
	setmetatable(self, CarInputController)
	return self
end

export type Class = typeof(CarInputController.new())

--------------------------------------------------
-- Lifecycle (Loader pattern)
--------------------------------------------------

function CarInputController:Init(controllers: { [string]: any })
	self._inputController = controllers.InputController
	print("[CarInputController] Initialized - waiting for car spawn")
end

function CarInputController:Start()
	local player = Players.LocalPlayer
	
	-- Listen for character spawning (car will be the character or attached to it)
	player.CharacterAdded:Connect(function(character)
		self:_OnCharacterAdded(character)
	end)
	
	-- Handle existing character
	if player.Character then
		self:_OnCharacterAdded(player.Character)
	end
	
	-- Register boost callback
	if self._inputController then
		self._inputController:OnBoost(function(isPressed: boolean)
			self:_OnBoostInput(isPressed)
		end)
	end
	
	print("[CarInputController] Started - listening for character spawn")
end

--------------------------------------------------
-- Public API
--------------------------------------------------

--- Manually assign a car chassis to control
function CarInputController:AssignCar(chassis: BasePart)
	self:_CleanupCar()
	
	-- Create controllers for this car
	self._carController = CarController.new(chassis)
	self._collisionHandler = CollisionHandler.new(chassis)
	
	-- Register collision callback
	self._collisionHandler:OnHit(function(data)
		self:_OnCarHit(data)
	end)
	
	-- Start input polling
	self:_StartInputPolling()
	
	self._isActive = true
	print("[CarInputController] Car assigned:", chassis.Name)
end

--- Get the current car controller (for external queries)
function CarInputController:GetCarController(): CarController.Class?
	return self._carController
end

--------------------------------------------------
-- Private: Character/Car Setup
--------------------------------------------------

function CarInputController:_OnCharacterAdded(character: Model)
	-- Wait for character to load
	task.wait(0.1)
	
	-- Find the chassis in the character
	-- Could be: the PrimaryPart, a child named "Chassis", or the character itself if it's a car
	local chassis = self:_FindChassis(character)
	
	if chassis then
		self:AssignCar(chassis)
	else
		-- No chassis found yet - might need to wait for car spawn system
		print("[CarInputController] No chassis found in character, waiting...")
		
		-- Watch for chassis to be added
		character.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("BasePart") and self:_IsChassis(descendant) then
				if not self._isActive then
					self:AssignCar(descendant)
				end
			end
		end)
	end
end

function CarInputController:_FindChassis(character: Model): BasePart?
	-- Check PrimaryPart first
	if character.PrimaryPart and self:_IsChassis(character.PrimaryPart) then
		return character.PrimaryPart
	end
	
	-- Look for a part named "Chassis"
	local chassis = character:FindFirstChild("Chassis")
	if chassis and chassis:IsA("BasePart") then
		return chassis
	end
	
	-- Look for VehicleSeat's parent chassis
	local seat = character:FindFirstChildWhichIsA("VehicleSeat", true)
	if seat and seat.Parent and seat.Parent:IsA("BasePart") then
		return seat.Parent
	end
	
	-- Check if any descendant has our force components
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:FindFirstChild("ThrustForce") then
			return descendant
		end
	end
	
	return nil
end

function CarInputController:_IsChassis(part: BasePart): boolean
	-- Check name patterns
	if string.find(part.Name:lower(), "chassis") then return true end
	if string.find(part.Name:lower(), "body") then return true end
	
	-- Check if it has our physics components
	if part:FindFirstChild("ThrustForce") then return true end
	
	return false
end

--------------------------------------------------
-- Private: Input Polling
--------------------------------------------------

function CarInputController:_StartInputPolling()
	-- Disconnect existing connection
	if self._renderConnection then
		self._renderConnection:Disconnect()
	end
	
	-- Poll input every frame and update car
	self._renderConnection = RunService.RenderStepped:Connect(function(_deltaTime: number)
		self:_UpdateCarFromInput()
	end)
end

function CarInputController:_UpdateCarFromInput()
	if not self._carController or not self._inputController then return end
	
	-- Get direction vector from input controller
	-- InputController returns: X = left/right, Z = forward/backward
	local direction = self._inputController:GetDirection()
	
	-- Map to car controls
	-- Z > 0 = forward, Z < 0 = backward
	local throttle = direction.Z
	-- X > 0 = right, X < 0 = left
	local steer = direction.X
	
	-- Apply to car
	self._carController:Accelerate(throttle)
	self._carController:Steer(steer)
end

function CarInputController:_OnBoostInput(isPressed: boolean)
	if not self._carController then return end
	self._carController:SetBoosting(isPressed)
end

--------------------------------------------------
-- Private: Collision Handling
--------------------------------------------------

function CarInputController:_OnCarHit(data: CollisionHandler.HitData)
	-- Log the hit for now (UI integration comes in Sprint 2)
	print(string.format(
		"[CarInputController] COLLISION! Damage: %.2f, Impact: %.1f",
		data.damage,
		data.impactVelocity
	))
	
	-- TODO Sprint 2: Update health bar, play hit sound/VFX
end

--------------------------------------------------
-- Cleanup
--------------------------------------------------

function CarInputController:_CleanupCar()
	if self._renderConnection then
		self._renderConnection:Disconnect()
		self._renderConnection = nil
	end
	
	if self._carController then
		self._carController:Destroy()
		self._carController = nil
	end
	
	if self._collisionHandler then
		self._collisionHandler:Destroy()
		self._collisionHandler = nil
	end
	
	self._isActive = false
end

function CarInputController:Destroy()
	self:_CleanupCar()
end

return CarInputController
