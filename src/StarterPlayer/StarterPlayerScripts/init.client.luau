--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local HUDController = require(script.Controllers.HUDController)
local RollFXController = require(script.Controllers.RollFXController)
local CaptureController = require(script.Controllers.CaptureController)

local sg = HUDController.Init()
RollFXController.Init(sg)
CaptureController.Init(function(msg, col)
	HUDController.Notify(msg, col)
end)

Remotes.Event("StateUpdated").OnClientEvent:Connect(function(snap)
	HUDController.Update(snap)
	CaptureController.SetSnapshot(snap)
end)

Remotes.Event("CaptureResult").OnClientEvent:Connect(function(result)
	RollFXController.ShowCapture(result)
end)

Remotes.Event("Notification").OnClientEvent:Connect(function(msg, col)
	HUDController.Notify(msg, col)
end)

Remotes.Event("TrainFeedback").OnClientEvent:Connect(function(gain: number)
	HUDController.Notify("+" .. FormatNumber.Abbreviate(gain) .. " Range!", Color3.fromRGB(115, 215, 255))
end)

Remotes.Event("OfflineEarnings").OnClientEvent:Connect(function(earned: number)
	HUDController.Notify("Welcome back! Offline earnings: " .. FormatNumber.Cash(earned), Color3.fromRGB(255, 225, 85))
end)

-- Initial snapshot pull
task.spawn(function()
	local snap = Remotes.Function("RequestSnapshot"):InvokeServer()
	if snap then
		HUDController.Update(snap)
		CaptureController.SetSnapshot(snap)
	end
end)

print("[LassoForAnimals] Client initialized cleanly.")
