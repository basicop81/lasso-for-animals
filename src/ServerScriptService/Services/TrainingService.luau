--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local TrainingService = {}

local lastTrainTime: { [number]: number } = {}
local TRAIN_COOLDOWN = 0.25

function TrainingService.CleanupPlayer(player: Player)
	lastTrainTime[player.UserId] = nil
end

function TrainingService.GetBestUnlockedDummy(player: Player): any
	local data = DataService.Get(player)
	local best = Dummies.List[1]
	if not data then
		return best
	end
	for _, d in Dummies.List do
		if data.UnlockedDummies[d.Id] and d.RangePerHit > best.RangePerHit then
			best = d
		end
	end
	return best
end

function TrainingService.BuyOrTrainDummy(player: Player, dummyId: string): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	local dummy = if dummyId == "BEST" then TrainingService.GetBestUnlockedDummy(player) else Dummies.ById[dummyId]
	if not dummy then
		return false, "Invalid dummy"
	end
	local resolvedId = dummy.Id

	-- Unlock first if not owned
	if not data.UnlockedDummies[resolvedId] then
		if data.Cash < dummy.Price then
			return false, "Need " .. FormatNumber.Cash(dummy.Price) .. " to unlock " .. dummy.Name
		end
		data.Cash -= dummy.Price
		data.UnlockedDummies[resolvedId] = true
		DataService.MarkDirty(player)
		EconomyService.PushSnapshot(player)
		EconomyService.Notify(player, "Unlocked " .. dummy.Name .. "!", Color3.fromRGB(115, 255, 130))
		return true, "Unlocked " .. dummy.Name .. "!"
	end

	-- Otherwise train
	local now = os.clock()
	if lastTrainTime[player.UserId] and now - lastTrainTime[player.UserId] < TRAIN_COOLDOWN then
		return false, "Cooldown"
	end
	lastTrainTime[player.UserId] = now

	local _, rangePct = DataService.GetTrailBonuses(data)
	local gain =
		math.max(1, math.floor(dummy.RangePerHit * (1 + rangePct / 100) * DataService.GetRangeBoostMultiplier(data)))
	data.Range += gain
	DataService.MarkDirty(player)

	Remotes.Event("TrainFeedback"):FireClient(player, gain, resolvedId)
	EconomyService.PushSnapshot(player)
	return true, "+" .. FormatNumber.Abbreviate(gain) .. " Range"
end

function TrainingService.ToggleAutoTrain(player: Player): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	data.AutoTrain = not data.AutoTrain
	EconomyService.PushSnapshot(player)
	return true, if data.AutoTrain then "Auto-Train ON" else "Auto-Train OFF"
end

function TrainingService.Init(dummiesFolder: Folder)
	-- Connect ProximityPrompts on every dummy stand (supports ProceduralModels & plain Models)
	for _, model in dummiesFolder:GetChildren() do
		if model:IsA("Model") or model:IsA("ProceduralModel") then
			local dummyId = model:GetAttribute("DummyId")
			local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
			if typeof(dummyId) == "string" and prompt then
				prompt.Triggered:Connect(function(player: Player)
					local ok, msg = TrainingService.BuyOrTrainDummy(player, dummyId)
					if not ok and msg ~= "Cooldown" then
						EconomyService.Notify(player, msg, Color3.fromRGB(255, 120, 120))
					end
				end)
			end
		end
	end

	-- Auto-train loop
	task.spawn(function()
		while true do
			task.wait(0.85)
			for _, player in Players:GetPlayers() do
				local data = DataService.Get(player)
				if data and data.AutoTrain then
					local best = TrainingService.GetBestUnlockedDummy(player)
					if best then
						local _, rangePct = DataService.GetTrailBonuses(data)
						local gain = math.max(
							1,
							math.floor(
								best.RangePerHit * (1 + rangePct / 100) * DataService.GetRangeBoostMultiplier(data)
							)
						)
						data.Range += gain
						Remotes.Event("TrainFeedback"):FireClient(player, gain, best.Id)
						EconomyService.PushSnapshot(player)
					end
				end
			end
		end
	end)
end

return TrainingService
