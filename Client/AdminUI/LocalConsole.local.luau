-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

--Variables
local player = Players.LocalPlayer
local aPanel = player.PlayerGui:WaitForChild("AdministrationPanel")
local adminEvent = ReplicatedStorage.Remotes.AdminEvent
local UIModule = require(ReplicatedStorage.GeneralModules.UIModule)

local baseFrame =  aPanel.BaseFrame
local homePage = baseFrame.HomePage
local banPage = baseFrame.BanPage
local reason = banPage.ReasonHere
local length = banPage.LengthHere
local user = banPage.UserIDHere
local confirmBttn = banPage.Confirm
local gearButton = aPanel.BaseFrame.TabRound.SettingsButton
local refreshButton = homePage.RefreshButton

-- Buttons
local banBttn = baseFrame.TabRound.ButtonHold.BanButton
local homeBttn = baseFrame.TabRound.ButtonHold.HomeButton

local connection = nil

local setUI = UIModule.new(homePage.PlayerList.ScrollingFrame)



-- Pages
local pages = {"BanPage", "HomePage"}

-- functions

-- Closes and opens pages
local function pageControl(frame, object)
	for _, frame in frame:GetDescendants() do
		if frame:IsA("Frame") and frame.Name == string.find(object.Name, table.find(pages, object.Name)) then
			print(frame)
			if frame.Visible == true then
				frame.Visible = false
			end
		end
	end
end

local function createUI(frameObj, person, personID)
	local newPreset = frameObj:Clone()
	newPreset.Text = tostring(person)..":"..personID
	newPreset.Parent = homePage.PlayerList.ScrollingFrame
	newPreset.Visible = true
end

-- UI Animations
gearButton.MouseEnter:Connect(function()
	UIModule:rotateUI(gearButton)
end)

refreshButton.MouseEnter:Connect(function()
	UIModule:rotateUI(refreshButton)
end)

-- Page Control
banBttn.MouseButton1Click:Connect(function()
	--pageControl(baseFrame, banBttn)
end)

homeBttn.MouseButton1Click:Connect(function()
	--pageControl(baseFrame, homeBttn)
	setUI:hideScroll()
end)

-- Actions
confirmBttn.MouseButton1Click:Connect(function()
	local result = tonumber(length.Text)
	print(result)
end)

adminEvent.OnClientEvent:Connect(function(information)
	local preset = baseFrame.AdminPreset
	local newPreset = preset:Clone()
	
	newPreset.Text = player.Name
	newPreset.StatusLight.BackgroundColor3 = Color3.new(0, 0.666667, 0)
	newPreset.Parent = baseFrame.HomePage.AdminList.ScrollingFrame
	newPreset.Visible = true
	
	for _, getCurrent in ipairs(Players:GetChildren()) do
		if getCurrent.Name == tostring(information) then
			createUI(baseFrame.PlayerPreset, tostring(information), getCurrent.UserId)
		end
	end
	
end)