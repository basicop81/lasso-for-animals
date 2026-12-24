--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local RebirthService = {}

function RebirthService.Perform(player: Player): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	local cost = Multipliers.GetNextRebirthCost(data.Rebirths)
	if data.Cash < cost then
		return false, "Need " .. FormatNumber.Cash(cost) .. " to Rebirth"
	end
	data.Cash = 0
	data.Range = 0
	data.Rebirths += 1
	DataService.MarkDirty(player)
	EconomyService.RefreshPenDisplay(player)
	EconomyService.PushSnapshot(player)
	return true,
		string.format(
			"Rebirth #%d! Multiplier is now %.1fx",
			data.Rebirths,
			Multipliers.GetRebirthMultiplier(data.Rebirths)
		)
end

return RebirthService
