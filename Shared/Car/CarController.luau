--!strict
--[[
	CarController.luau
	Sprint 1 - Card 1: Bumper Car Chassis Controller
	
	Manages physics-based car movement using VectorForce and AngularVelocity.
	Does NOT handle input directly - exposes API methods for external control.
	
	Usage:
		local car = CarController.new(chassisModel)
		car:Accelerate(1)   -- Full forward
		car:Steer(-1)       -- Turn left
		car:Brake()         -- Stop
]]

local PhysicsConfig = require(script.Parent.PhysicsConfig)

local CarController = {}
CarController.__index = CarController

--------------------------------------------------
-- Types
--------------------------------------------------

export type CarState = {
	throttle: number,      -- -1 to 1 (reverse to forward)
	steer: number,         -- -1 to 1 (left to right)
	isBoosting: boolean,
	velocity: Vector3,
}

--------------------------------------------------
-- Constructor
--------------------------------------------------

function CarController.new(chassis: BasePart): Class
	local self = {
		-- References
		Chassis = chassis,
		_attachment = nil :: Attachment?,
		_vectorForce = nil :: VectorForce?,
		_angularVelocity = nil :: AngularVelocity?,
		
		-- State
		_throttle = 0,
		_steer = 0,
		_isBoosting = false,
		_isInitialized = false,
	}
	setmetatable(self, CarController)
	
	self:_SetupPhysics()
	
	return self
end

export type Class = typeof(CarController.new(Instance.new("Part")))

--------------------------------------------------
-- Public API: Movement Controls
--------------------------------------------------

--- Set throttle power (-1 = full reverse, 0 = neutral, 1 = full forward)
function CarController:Accelerate(power: number)
	self._throttle = math.clamp(power, -1, 1)
	self:_UpdateForces()
end

--- Set steering direction (-1 = full left, 0 = straight, 1 = full right)
function CarController:Steer(direction: number)
	self._steer = math.clamp(direction, -1, 1)
	self:_UpdateForces()
end

--- Apply brakes (sets throttle to 0 and applies counter-force)
function CarController:Brake()
	self._throttle = 0
	self:_ApplyBrake()
end

--- Enable/disable boost mode
function CarController:SetBoosting(enabled: boolean)
	self._isBoosting = enabled
	self:_UpdateForces()
end

--------------------------------------------------
-- Public API: State Queries
--------------------------------------------------

--- Get current velocity magnitude (speed)
function CarController:GetSpeed(): number
	return self.Chassis.AssemblyLinearVelocity.Magnitude
end

--- Get current velocity vector
function CarController:GetVelocity(): Vector3
	return self.Chassis.AssemblyLinearVelocity
end

--- Get full state snapshot
function CarController:GetState(): CarState
	return {
		throttle = self._throttle,
		steer = self._steer,
		isBoosting = self._isBoosting,
		velocity = self:GetVelocity(),
	}
end

--- Get the chassis part
function CarController:GetChassis(): BasePart
	return self.Chassis
end

--------------------------------------------------
-- Private: Physics Setup
--------------------------------------------------

function CarController:_SetupPhysics()
	local chassis = self.Chassis
	
	-- Apply custom physical properties for bouncy collisions
	chassis.CustomPhysicalProperties = PhysicsConfig.CreatePhysicalProperties("Standard")
	
	-- Create center attachment for force application
	local attachment = chassis:FindFirstChild("ForceAttachment") :: Attachment?
	if not attachment then
		attachment = Instance.new("Attachment")
		attachment.Name = "ForceAttachment"
		attachment.Parent = chassis
	end
	self._attachment = attachment
	
	-- Create VectorForce for thrust (forward/backward movement)
	local vectorForce = chassis:FindFirstChild("ThrustForce") :: VectorForce?
	if not vectorForce then
		vectorForce = Instance.new("VectorForce")
		vectorForce.Name = "ThrustForce"
		vectorForce.Attachment0 = attachment
		vectorForce.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
		vectorForce.ApplyAtCenterOfMass = true
		vectorForce.Force = Vector3.zero
		vectorForce.Parent = chassis
	end
	self._vectorForce = vectorForce
	
	-- Create AngularVelocity for steering (rotation)
	local angularVelocity = chassis:FindFirstChild("SteerAngularVelocity") :: AngularVelocity?
	if not angularVelocity then
		angularVelocity = Instance.new("AngularVelocity")
		angularVelocity.Name = "SteerAngularVelocity"
		angularVelocity.Attachment0 = attachment
		angularVelocity.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
		angularVelocity.MaxTorque = 10000
		angularVelocity.AngularVelocity = Vector3.zero
		angularVelocity.Parent = chassis
	end
	self._angularVelocity = angularVelocity
	
	self._isInitialized = true
	print("[CarController] Physics setup complete for:", chassis.Name)
end

--------------------------------------------------
-- Private: Force Updates
--------------------------------------------------

function CarController:_UpdateForces()
	if not self._isInitialized then return end
	
	local vectorForce = self._vectorForce
	local angularVelocity = self._angularVelocity
	
	if not vectorForce or not angularVelocity then return end
	
	-- Calculate thrust force
	local thrustPower = self._throttle
	if thrustPower < 0 then
		thrustPower = thrustPower * PhysicsConfig.REVERSE_MULTIPLIER
	end
	
	local boostMultiplier = self._isBoosting and PhysicsConfig.BOOST_MULTIPLIER or 1.0
	local thrustMagnitude = thrustPower * PhysicsConfig.MAX_THRUST_FORCE * boostMultiplier
	
	-- Apply thrust in local forward direction (Z axis)
	vectorForce.Force = Vector3.new(0, 0, thrustMagnitude)
	
	-- Calculate steering angular velocity
	local steerSpeed = self._steer * PhysicsConfig.MAX_STEER_SPEED * PhysicsConfig.STEER_RESPONSIVENESS
	
	-- Apply steering around Y axis (up)
	angularVelocity.AngularVelocity = Vector3.new(0, -steerSpeed, 0)
end

function CarController:_ApplyBrake()
	if not self._isInitialized then return end
	
	local vectorForce = self._vectorForce
	if not vectorForce then return end
	
	-- Get current velocity in local space
	local velocity = self.Chassis.AssemblyLinearVelocity
	local localVelocity = self.Chassis.CFrame:VectorToObjectSpace(velocity)
	
	-- Apply counter-force opposite to movement direction
	local brakeDirection = -localVelocity.Unit
	if localVelocity.Magnitude > 0.1 then
		vectorForce.Force = brakeDirection * PhysicsConfig.BRAKE_FORCE
	else
		vectorForce.Force = Vector3.zero
	end
	
	-- Stop steering when braking
	if self._angularVelocity then
		self._angularVelocity.AngularVelocity = Vector3.zero
	end
end

--------------------------------------------------
-- Cleanup
--------------------------------------------------

function CarController:Destroy()
	if self._vectorForce then
		self._vectorForce:Destroy()
		self._vectorForce = nil
	end
	if self._angularVelocity then
		self._angularVelocity:Destroy()
		self._angularVelocity = nil
	end
	if self._attachment then
		self._attachment:Destroy()
		self._attachment = nil
	end
	self._isInitialized = false
end

return CarController
