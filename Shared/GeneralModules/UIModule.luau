-- Forge's UIModule v0.3.1

--[[ Rules

Important:

Set your 'screenMain' appropiately, make seperate objects if you need to.
Some functions may only use 'GetChildren' and other 'GetDescendants' which
is why this is important.

setPage:

1. Buttons must end in "Button"
2. Pages must end in "Pages"
3. The beginning of your pages and buttons must match
4. Put all pages inside a container, preferably a folder. Other objects
   are allowed, so long as they are ALL placed in that one frame. Ex: Placing all
   pages inside a single frame.

Ex:

KillButton
KillPage

4. Buttons are set as "TextButton" but can be changed to another 
   type of button; "if v:IsA("ImageButton")" located within the setPage function

--]]

local UISettings = {}

UISettings.__index = UISettings

-- services 
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

function UISettings.new(screenMain)
	local self = setmetatable({},UISettings)
	self.__index = self
	self.screenMain = screenMain
	return self
end

-- Assign button to enter GUI
function UISettings:enter()
	self.screenMain.Visible = true
end

-- Assign button to exit GUI
function UISettings:exit()
	self.screenMain.Visible = false
end

-- Animates selected UI for rotation
function UISettings:rotateUI(object)
	local tweenInfo = TweenInfo.new(1, Enum.EasingStyle.Exponential)
	local foward = TweenService:Create(object, tweenInfo, {["Rotation"] = 180})
	local reverse = TweenService:Create(object, tweenInfo, {["Rotation"] = 0})

	foward:Play()

	foward.Completed:Connect(function()
		reverse:Play()
	end)
end

-- Hides scroll when empty
function UISettings:hideScroll()
	for _,v in self.screenMain:GetChildren() do
		if not v:IsA("TextButton") or v:IsA("Frame")then
			v.Parent.ScrollBarImageTransparency = 1
			v.Parent.ScrollingEnabled = false
		else
			v.Parent.ScrollBarImageTransparency = 0
			v.Parent.ScrollingEnabled = true
		end
	end
end

-- Sets page based on buttons text | Page must contain label text
function UISettings:setPage(pageFolder)
	local onLast = nil
	for _, v in self.screenMain:GetDescendants() do
		if v:IsA("TextButton") and v.Parent.Name == "ButtonContainer" then
			-- Edit text and compare
			v.MouseButton1Click:Connect(function()
				local buttonText = v.Name
				local newText = buttonText:gsub("Button$", "")
				for _, page in pageFolder:GetChildren() do
					if page.Visible == true then
						onLast = page
					end
					if newText == page.Name:gsub("Page$", "") then
						if page.Name ~= onLast then
							onLast.Visible = false
							onLast = page
						end
						page.Visible = true
						print("Page found")
						break
					end
				end
			end)
		end
	end
end

-- Gives a selected bold "highlight" effect to selected frame. More modularity soon.
function UISettings:hightlight(buttonChoice)
	if buttonChoice.RichText ~= true then
		buttonChoice.RichText = true
		buttonChoice.Text = "<b>".. buttonChoice.Text .."</b>"
		print(buttonChoice.Text)
	elseif buttonChoice.RichText == true then
		buttonChoice.RichText = false
		buttonChoice.Text = string.gsub(buttonChoice.Text, "<b>", "")
		buttonChoice.Text = string.gsub(buttonChoice.Text, "</b>", "")
	end
end


function UISettings:cloneTo(frame, iteration, target)
	for start = 1, iteration do
		frame:clone(target)
	end
end

return UISettings