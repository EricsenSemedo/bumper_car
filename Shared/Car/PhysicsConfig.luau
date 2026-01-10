--!strict
--[[
	PhysicsConfig.luau
	Sprint 1 - Card 3: Physics Tuning Configuration
	
	Central configuration for bumper car physics properties.
	Tuned for "bouncy" bumper car feel, not "sticky" collisions.
]]

local PhysicsConfig = {}

--------------------------------------------------
-- CustomPhysicalProperties (applied to chassis)
--------------------------------------------------

-- Standard car physics (default weight class)
PhysicsConfig.CHASSIS_PROPERTIES = {
	Density = 2.0,        -- Mass density (heavier = more momentum)
	Friction = 0.3,       -- Low friction for sliding feel
	Elasticity = 0.8,     -- High elasticity for bouncy collisions
	FrictionWeight = 1.0,
	ElasticityWeight = 1.0,
}

--------------------------------------------------
-- Force Tuning
--------------------------------------------------

-- VectorForce (forward/backward thrust)
PhysicsConfig.MAX_THRUST_FORCE = 5000      -- Maximum forward force (Newtons)
PhysicsConfig.BRAKE_FORCE = 8000           -- Braking force (stronger than thrust)
PhysicsConfig.REVERSE_MULTIPLIER = 0.6     -- Reverse is slower than forward

-- AngularVelocity (steering)
PhysicsConfig.MAX_STEER_SPEED = 3.0        -- Radians per second
PhysicsConfig.STEER_RESPONSIVENESS = 0.8   -- How quickly steering responds (0-1)

-- Boost
PhysicsConfig.BOOST_MULTIPLIER = 2.0       -- Thrust multiplier when boosting
PhysicsConfig.BOOST_DURATION = 0.5         -- Seconds of boost effect

--------------------------------------------------
-- Mass Variants (for future car types)
--------------------------------------------------

PhysicsConfig.MASS_VARIANTS = {
	Light = {
		Density = 1.2,
		Friction = 0.25,
		Elasticity = 0.9,    -- Very bouncy
		FrictionWeight = 1.0,
		ElasticityWeight = 1.0,
	},
	Standard = PhysicsConfig.CHASSIS_PROPERTIES,
	Heavy = {
		Density = 3.5,
		Friction = 0.4,
		Elasticity = 0.6,    -- Less bouncy, more momentum
		FrictionWeight = 1.0,
		ElasticityWeight = 1.0,
	},
}

--------------------------------------------------
-- Collision / Knockback
--------------------------------------------------

PhysicsConfig.KNOCKBACK_MULTIPLIER = 1.5   -- Scale factor for impulse
PhysicsConfig.MIN_IMPACT_VELOCITY = 5      -- Minimum velocity to register hit
PhysicsConfig.DAMAGE_PER_VELOCITY = 0.1    -- Damage = velocity * this value

--------------------------------------------------
-- Helper: Create PhysicalProperties instance
--------------------------------------------------

function PhysicsConfig.CreatePhysicalProperties(variant: string?): PhysicalProperties
	local config = PhysicsConfig.MASS_VARIANTS[variant or "Standard"] 
		or PhysicsConfig.CHASSIS_PROPERTIES
	
	return PhysicalProperties.new(
		config.Density,
		config.Friction,
		config.Elasticity,
		config.FrictionWeight,
		config.ElasticityWeight
	)
end

return PhysicsConfig
