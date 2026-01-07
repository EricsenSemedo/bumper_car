--!strict
local UserInputService = game:GetService("UserInputService")

local InputController = {}
InputController.__index = InputController

-- Key mappings: KeyCode → direction component
local MOVE_KEYS: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.W] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.Up] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.S] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.Down] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.Left] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
	[Enum.KeyCode.Right] = Vector3.new(1, 0, 0),
}

local BOOST_KEY = Enum.KeyCode.LeftShift

function InputController.new(): Class
	local self = {
		_heldKeys = {} :: { [Enum.KeyCode]: boolean },
		
		-- Event callbacks (simple pattern for now, can use Signal library later)
		_boostCallbacks = {} :: { (isPressed: boolean) -> () },
	}
	setmetatable(self, InputController)
	return self
end

export type Class = typeof(InputController.new())

--------------------------------------------------
-- Lifecycle (Loader pattern)
--------------------------------------------------

function InputController:Init(_controllers: { [string]: any })
	-- No dependencies needed for input
end

function InputController:Start()
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then return end
		self:_OnInputBegan(input)
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject, _gameProcessed: boolean)
		self:_OnInputEnded(input)
	end)

	print("[InputController] Started - listening for WASD/Arrow keys")
end

--------------------------------------------------
-- Public API: Polling
--------------------------------------------------

--- Returns normalized direction vector from currently held keys.
--- Call this every frame from your physics loop.
function InputController:GetDirection(): Vector3
	local dir = Vector3.zero

	for keyCode, isHeld in self._heldKeys do
		if isHeld then
			local component = MOVE_KEYS[keyCode]
			if component then
				dir += component
			end
		end
	end

	return if dir.Magnitude > 0 then dir.Unit else Vector3.zero
end

--------------------------------------------------
-- Public API: Events (for discrete actions)
--------------------------------------------------

--- Register a callback for boost press/release.
--- Callback receives `true` when pressed, `false` when released.
function InputController:OnBoost(callback: (isPressed: boolean) -> ())
	table.insert(self._boostCallbacks, callback)
end

--------------------------------------------------
-- Private: Input handlers
--------------------------------------------------

function InputController:_OnInputBegan(input: InputObject)
	local keyCode = input.KeyCode

	-- Movement keys
	if MOVE_KEYS[keyCode] then
		self._heldKeys[keyCode] = true
		local dir = self:GetDirection()
		print(string.format("[InputController] Key DOWN: %s → Direction: (%.1f, %.1f, %.1f)", 
			keyCode.Name, dir.X, dir.Y, dir.Z))
	end

	-- Boost key
	if keyCode == BOOST_KEY then
		print("[InputController] BOOST pressed")
		for _, callback in self._boostCallbacks do
			callback(true)
		end
	end
end

function InputController:_OnInputEnded(input: InputObject)
	local keyCode = input.KeyCode

	-- Movement keys
	if MOVE_KEYS[keyCode] then
		self._heldKeys[keyCode] = nil
		local dir = self:GetDirection()
		print(string.format("[InputController] Key UP: %s → Direction: (%.1f, %.1f, %.1f)", 
			keyCode.Name, dir.X, dir.Y, dir.Z))
	end

	-- Boost key
	if keyCode == BOOST_KEY then
		print("[InputController] BOOST released")
		for _, callback in self._boostCallbacks do
			callback(false)
		end
	end
end

return InputController


