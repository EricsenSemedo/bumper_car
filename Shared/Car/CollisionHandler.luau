--!strict
--[[
	CollisionHandler.luau
	Sprint 1 - Card 4: Hit Detection & Knockback
	
	Handles collision detection between bumper cars.
	Calculates impact force and applies knockback impulse.
	
	Usage:
		local handler = CollisionHandler.new(chassis)
		handler:OnHit(function(attackerCar, victimCar, damage)
			print("Hit!", damage)
		end)
]]

local PhysicsConfig = require(script.Parent.PhysicsConfig)

local CollisionHandler = {}
CollisionHandler.__index = CollisionHandler

--------------------------------------------------
-- Types
--------------------------------------------------

export type HitData = {
	attacker: BasePart,
	victim: BasePart,
	impactVelocity: number,
	damage: number,
	knockbackDirection: Vector3,
}

export type HitCallback = (data: HitData) -> ()

--------------------------------------------------
-- Constructor
--------------------------------------------------

function CollisionHandler.new(chassis: BasePart): Class
	local self = {
		Chassis = chassis,
		_hitCallbacks = {} :: { HitCallback },
		_touchConnection = nil :: RBXScriptConnection?,
		_recentHits = {} :: { [BasePart]: number }, -- Debounce tracking
		_isEnabled = false,
	}
	setmetatable(self, CollisionHandler)
	
	self:Enable()
	
	return self
end

export type Class = typeof(CollisionHandler.new(Instance.new("Part")))

--------------------------------------------------
-- Public API: Event Registration
--------------------------------------------------

--- Register a callback for when this car hits another car.
--- Callback receives HitData with attacker, victim, damage, etc.
function CollisionHandler:OnHit(callback: HitCallback)
	table.insert(self._hitCallbacks, callback)
end

--------------------------------------------------
-- Public API: Enable/Disable
--------------------------------------------------

function CollisionHandler:Enable()
	if self._isEnabled then return end
	
	self._touchConnection = self.Chassis.Touched:Connect(function(otherPart: BasePart)
		self:_HandleTouch(otherPart)
	end)
	
	self._isEnabled = true
	print("[CollisionHandler] Enabled for:", self.Chassis.Name)
end

function CollisionHandler:Disable()
	if not self._isEnabled then return end
	
	if self._touchConnection then
		self._touchConnection:Disconnect()
		self._touchConnection = nil
	end
	
	self._isEnabled = false
end

--------------------------------------------------
-- Private: Collision Processing
--------------------------------------------------

function CollisionHandler:_HandleTouch(otherPart: BasePart)
	-- Check if the other part is a car chassis (has our tag or specific name)
	if not self:_IsCarChassis(otherPart) then return end
	
	-- Debounce: prevent rapid-fire hits on same target
	if self:_IsRecentHit(otherPart) then return end
	
	-- Calculate relative velocity (impact force)
	local myVelocity = self.Chassis.AssemblyLinearVelocity
	local otherVelocity = otherPart.AssemblyLinearVelocity
	local relativeVelocity = myVelocity - otherVelocity
	local impactMagnitude = relativeVelocity.Magnitude
	
	-- Ignore low-speed touches
	if impactMagnitude < PhysicsConfig.MIN_IMPACT_VELOCITY then return end
	
	-- Mark as recent hit (debounce)
	self:_RecordHit(otherPart)
	
	-- Calculate damage based on impact force
	-- Formula: damage = (relativeVelocity * mass) * damageMultiplier
	local myMass = self.Chassis.AssemblyMass
	local impactForce = impactMagnitude * myMass
	local damage = impactMagnitude * PhysicsConfig.DAMAGE_PER_VELOCITY
	
	-- Calculate knockback direction (away from attacker)
	local knockbackDirection = (otherPart.Position - self.Chassis.Position).Unit
	if knockbackDirection.Magnitude == 0 then
		knockbackDirection = self.Chassis.CFrame.LookVector
	end
	
	-- Apply knockback impulse to victim
	local knockbackMagnitude = impactForce * PhysicsConfig.KNOCKBACK_MULTIPLIER
	self:_ApplyKnockback(otherPart, knockbackDirection, knockbackMagnitude)
	
	-- Build hit data
	local hitData: HitData = {
		attacker = self.Chassis,
		victim = otherPart,
		impactVelocity = impactMagnitude,
		damage = damage,
		knockbackDirection = knockbackDirection,
	}
	
	-- Fire callbacks
	self:_FireHitCallbacks(hitData)
	
	-- Debug logging
	print(string.format(
		"[CollisionHandler] HIT! %s → %s | Velocity: %.1f | Damage: %.2f",
		self.Chassis.Name,
		otherPart.Name,
		impactMagnitude,
		damage
	))
end

function CollisionHandler:_IsCarChassis(part: BasePart): boolean
	-- Check for CollisionGroup or tag that identifies car chassis
	-- For now, check if it has our physics components
	if part:FindFirstChild("ThrustForce") then
		return true
	end
	
	-- Check for "Car" in name or parent name
	if string.find(part.Name, "Chassis") or string.find(part.Name, "Car") then
		return true
	end
	
	-- Check parent model
	local parent = part.Parent
	if parent and parent:IsA("Model") then
		if string.find(parent.Name, "Car") or string.find(parent.Name, "Bumper") then
			return true
		end
	end
	
	return false
end

function CollisionHandler:_ApplyKnockback(target: BasePart, direction: Vector3, magnitude: number)
	-- Use Impulse for instant force application (feels more "bumper car" like)
	local impulse = direction * magnitude
	target:ApplyImpulse(impulse)
end

--------------------------------------------------
-- Private: Debounce System
--------------------------------------------------

local DEBOUNCE_TIME = 0.25 -- Seconds between hits on same target

function CollisionHandler:_IsRecentHit(part: BasePart): boolean
	local lastHitTime = self._recentHits[part]
	if not lastHitTime then return false end
	
	return (tick() - lastHitTime) < DEBOUNCE_TIME
end

function CollisionHandler:_RecordHit(part: BasePart)
	self._recentHits[part] = tick()
	
	-- Clean up old entries periodically
	task.delay(DEBOUNCE_TIME + 0.1, function()
		if self._recentHits[part] then
			local elapsed = tick() - self._recentHits[part]
			if elapsed >= DEBOUNCE_TIME then
				self._recentHits[part] = nil
			end
		end
	end)
end

--------------------------------------------------
-- Private: Callback Firing
--------------------------------------------------

function CollisionHandler:_FireHitCallbacks(data: HitData)
	for _, callback in self._hitCallbacks do
		task.spawn(function()
			callback(data)
		end)
	end
end

--------------------------------------------------
-- Cleanup
--------------------------------------------------

function CollisionHandler:Destroy()
	self:Disable()
	self._hitCallbacks = {}
	self._recentHits = {}
end

return CollisionHandler
