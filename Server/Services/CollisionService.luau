--!strict
--[[
	CollisionService.luau
	Sprint 1 - Card 4: Server-side Hit Detection & Knockback
	
	Manages collision handling for all bumper cars.
	Tracks hits, calculates damage, and fires OnHit events.
	
	This service runs on the server to ensure authoritative hit detection.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PhysicsConfig = require(ReplicatedStorage.Shared.Car.PhysicsConfig)

local CollisionService = {}
CollisionService.__index = CollisionService

--------------------------------------------------
-- Types
--------------------------------------------------

export type HitData = {
	attacker: BasePart,
	victim: BasePart,
	attackerPlayer: Player?,
	victimPlayer: Player?,
	impactVelocity: number,
	damage: number,
	knockbackDirection: Vector3,
}

export type HitCallback = (data: HitData) -> ()

--------------------------------------------------
-- Constructor
--------------------------------------------------

function CollisionService.new(): Class
	local self = {
		-- Registered car chassis parts
		_registeredCars = {} :: { [BasePart]: Player? },
		
		-- Collision connections per car
		_connections = {} :: { [BasePart]: RBXScriptConnection },
		
		-- Hit callbacks
		_hitCallbacks = {} :: { HitCallback },
		
		-- Debounce tracking: [attacker][victim] = lastHitTime
		_recentHits = {} :: { [BasePart]: { [BasePart]: number } },
	}
	setmetatable(self, CollisionService)
	return self
end

export type Class = typeof(CollisionService.new())

--------------------------------------------------
-- Lifecycle (Loader pattern)
--------------------------------------------------

function CollisionService:Init(_services: { [string]: any })
	-- No dependencies needed
	print("[CollisionService] Initialized")
end

function CollisionService:Start()
	print("[CollisionService] Started - ready to register cars")
end

--------------------------------------------------
-- Public API: Car Registration
--------------------------------------------------

--- Register a car chassis for collision detection
function CollisionService:RegisterCar(chassis: BasePart, owner: Player?)
	if self._registeredCars[chassis] then
		warn("[CollisionService] Car already registered:", chassis.Name)
		return
	end
	
	self._registeredCars[chassis] = owner
	self._recentHits[chassis] = {}
	
	-- Apply physics properties
	chassis.CustomPhysicalProperties = PhysicsConfig.CreatePhysicalProperties("Standard")
	
	-- Connect collision detection
	local connection = chassis.Touched:Connect(function(otherPart: BasePart)
		self:_HandleCollision(chassis, otherPart)
	end)
	self._connections[chassis] = connection
	
	print("[CollisionService] Registered car:", chassis.Name, "Owner:", owner and owner.Name or "None")
end

--- Unregister a car chassis
function CollisionService:UnregisterCar(chassis: BasePart)
	if not self._registeredCars[chassis] then return end
	
	-- Disconnect collision listener
	local connection = self._connections[chassis]
	if connection then
		connection:Disconnect()
		self._connections[chassis] = nil
	end
	
	self._registeredCars[chassis] = nil
	self._recentHits[chassis] = nil
	
	print("[CollisionService] Unregistered car:", chassis.Name)
end

--------------------------------------------------
-- Public API: Event Registration
--------------------------------------------------

--- Register a callback for when any car hits another car
function CollisionService:OnHit(callback: HitCallback)
	table.insert(self._hitCallbacks, callback)
end

--------------------------------------------------
-- Public API: Queries
--------------------------------------------------

--- Get the owner of a registered car
function CollisionService:GetCarOwner(chassis: BasePart): Player?
	return self._registeredCars[chassis]
end

--- Check if a part is a registered car
function CollisionService:IsRegisteredCar(part: BasePart): boolean
	return self._registeredCars[part] ~= nil
end

--------------------------------------------------
-- Private: Collision Processing
--------------------------------------------------

local DEBOUNCE_TIME = 0.25

function CollisionService:_HandleCollision(attacker: BasePart, otherPart: BasePart)
	-- Check if the other part is a registered car
	if not self._registeredCars[otherPart] then return end
	
	-- Debounce
	if self:_IsRecentHit(attacker, otherPart) then return end
	
	-- Calculate impact
	local attackerVelocity = attacker.AssemblyLinearVelocity
	local victimVelocity = otherPart.AssemblyLinearVelocity
	local relativeVelocity = attackerVelocity - victimVelocity
	local impactMagnitude = relativeVelocity.Magnitude
	
	-- Ignore low-speed collisions
	if impactMagnitude < PhysicsConfig.MIN_IMPACT_VELOCITY then return end
	
	-- Record hit for debounce
	self:_RecordHit(attacker, otherPart)
	
	-- Calculate damage
	local attackerMass = attacker.AssemblyMass
	local impactForce = impactMagnitude * attackerMass
	local damage = impactMagnitude * PhysicsConfig.DAMAGE_PER_VELOCITY
	
	-- Calculate knockback direction
	local knockbackDirection = (otherPart.Position - attacker.Position).Unit
	if knockbackDirection.Magnitude == 0 then
		knockbackDirection = attacker.CFrame.LookVector
	end
	
	-- Apply knockback impulse
	local knockbackMagnitude = impactForce * PhysicsConfig.KNOCKBACK_MULTIPLIER
	otherPart:ApplyImpulse(knockbackDirection * knockbackMagnitude)
	
	-- Build hit data
	local hitData: HitData = {
		attacker = attacker,
		victim = otherPart,
		attackerPlayer = self._registeredCars[attacker],
		victimPlayer = self._registeredCars[otherPart],
		impactVelocity = impactMagnitude,
		damage = damage,
		knockbackDirection = knockbackDirection,
	}
	
	-- Fire callbacks
	self:_FireHitCallbacks(hitData)
	
	-- Debug log
	print(string.format(
		"[CollisionService] HIT: %s → %s | Velocity: %.1f | Damage: %.2f",
		attacker.Name,
		otherPart.Name,
		impactMagnitude,
		damage
	))
end

function CollisionService:_IsRecentHit(attacker: BasePart, victim: BasePart): boolean
	local attackerHits = self._recentHits[attacker]
	if not attackerHits then return false end
	
	local lastHitTime = attackerHits[victim]
	if not lastHitTime then return false end
	
	return (tick() - lastHitTime) < DEBOUNCE_TIME
end

function CollisionService:_RecordHit(attacker: BasePart, victim: BasePart)
	if not self._recentHits[attacker] then
		self._recentHits[attacker] = {}
	end
	self._recentHits[attacker][victim] = tick()
	
	-- Clean up after debounce period
	task.delay(DEBOUNCE_TIME + 0.1, function()
		if self._recentHits[attacker] and self._recentHits[attacker][victim] then
			local elapsed = tick() - self._recentHits[attacker][victim]
			if elapsed >= DEBOUNCE_TIME then
				self._recentHits[attacker][victim] = nil
			end
		end
	end)
end

function CollisionService:_FireHitCallbacks(data: HitData)
	for _, callback in self._hitCallbacks do
		task.spawn(function()
			callback(data)
		end)
	end
end

return CollisionService
