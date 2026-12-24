--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local AudioController = require(script.Controllers.AudioController)
local HUDController = require(script.Controllers.HUDController)
local RollFXController = require(script.Controllers.RollFXController)
local CaptureController = require(script.Controllers.CaptureController)

AudioController.Init()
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
	local isRare = result
		and result.Animal
		and (
			result.Animal.Mutation ~= "None"
			or result.Rarity == "Legendary"
			or result.Rarity == "Mythic"
			or result.Rarity == "Secret"
			or result.Rarity == "Divine"
			or result.Rarity == "Cosmic"
			or result.Rarity == "Infinite"
		)
	AudioController.Play(if isRare then "RareCatch" else "Catch")
	RollFXController.ShowCapture(result)
end)

Remotes.Event("Notification").OnClientEvent:Connect(function(msg, col)
	HUDController.Notify(msg, col)
end)

Remotes.Event("TrainFeedback").OnClientEvent:Connect(function(gain: number)
	AudioController.Play("DummyHit")
	HUDController.Notify("+" .. FormatNumber.Abbreviate(gain) .. " Range!", Color3.fromRGB(115, 215, 255))
end)

Remotes.Event("OfflineEarnings").OnClientEvent:Connect(function(earned: number)
	HUDController.ShowOfflineEarnings(earned)
end)

Remotes.Event("EventUpdated").OnClientEvent:Connect(function()
	-- Refreshed through regular StateUpdated snapshot
end)

Remotes.Event("OpenShop").OnClientEvent:Connect(function()
	HUDController.OpenTab("Shop")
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
