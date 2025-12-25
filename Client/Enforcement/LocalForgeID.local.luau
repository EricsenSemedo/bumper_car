-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

--Variables
local player = Players.LocalPlayer
local forgeID = player.PlayerGui:WaitForChild("ForgeID")
local forgeEvent = ReplicatedStorage.Remotes.ForgeEvent
local UIModule = require(ReplicatedStorage.GeneralModules.UIModule)
local loginPage = forgeID.ForgeLogin
local loginButton = loginPage.LoginButton
local forgeWeb = forgeID.ForgeWeb
local loginExit = loginPage.ExitButton
local forgeExit = forgeWeb.ExitButton

local loginPage = UIModule.new(loginPage)
local webPage = UIModule.new(forgeWeb)

local loggedIn = false

--local function getChoice()
--	for _,v in forgeWeb.SideMenu.Apps:GetChildren() do
--		if v:IsA("TextButton") then
--			local boldText = UIModule.new()
--			boldText:hightlight(v)
--		end
--	end
--end

-- Login Page
loginButton.MouseButton1Click:Connect(function()
	loginPage:exit()
	webPage:enter()
	if loggedIn == false then
		webPage:setPage(forgeWeb.Pages)
		loggedIn = true
	else
		loggedIn = true
	end

end)

loginExit.MouseButton1Click:Connect(function()
	loginPage:exit()
end)

-- Main Page
forgeExit.MouseButton1Click:Connect(function()
	webPage:exit()
end)

forgeEvent.OnClientEvent:Connect(function(name)
	loginPage:enter()
end)

--local function buttonAcquire()
--	for _, v in forgeWeb:GetDescendants() do
--		if v:IsA("TextButton") and v.Parent.Name == "Apps" then
--			v.MouseButton1Click:Connect(function()
--				webPage:setPage()
--			end)
--		end
--	end
--end

--local connection = buttonAcquire()

--while forgeWeb.Visible == true do
--	task.wait(.5)
--	buttonAcquire()
--end
