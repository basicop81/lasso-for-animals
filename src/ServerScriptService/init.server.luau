--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local WorldBuilder = require(script.WorldBuilder)

local DataService = require(script.Services.DataService)
local EconomyService = require(script.Services.EconomyService)
local IndexService = require(script.Services.IndexService)
local RebirthService = require(script.Services.RebirthService)
local TrainingService = require(script.Services.TrainingService)
local CaptureService = require(script.Services.CaptureService)
local AnimalSpawnerService = require(script.Services.AnimalSpawnerService)
local EventService = require(script.Services.EventService)
local MonetizationService = require(script.Services.MonetizationService)

-- Build procedural world
local world = WorldBuilder.Build()

-- Init services
DataService.StartAutoSave()
DataService.SetGamepassMultiplierProvider(function(player: Player)
	local cashMult = if MonetizationService.HasPass(player, "DoubleCash") then 2 else 1
	local luckMult = if MonetizationService.HasPass(player, "DoubleLuck") then 2 else 1
	return cashMult, luckMult
end)
AnimalSpawnerService.Init(world.AnimalsFolder)
EconomyService.Init(world.PensFolder)
TrainingService.Init(world.DummiesFolder)
EventService.Init()
MonetizationService.Init()

-- Free Chest prompt
world.ChestPrompt.Triggered:Connect(function(player: Player)
	local ok, msg = EconomyService.ClaimFreeChest(player)
	EconomyService.Notify(player, msg, if ok then Color3.fromRGB(255, 225, 75) else Color3.fromRGB(255, 130, 130))
end)

-- 3D Lasso Shop Kiosk prompt
world.ShopPrompt.Triggered:Connect(function(player: Player)
	Remotes.Event("OpenShop"):FireClient(player)
end)

-- Wire RemoteFunctions
Remotes.Function("RequestSnapshot").OnServerInvoke = function(player: Player)
	return DataService.BuildSnapshot(player)
end

Remotes.Function("AttemptLassoCapture").OnServerInvoke = function(player: Player, spawnUID: string)
	if typeof(spawnUID) ~= "string" then
		return { Success = false, Reason = "Invalid target" }
	end
	return CaptureService.AttemptCapture(player, spawnUID)
end

Remotes.Function("TrainOnDummy").OnServerInvoke = function(player: Player, dummyId: string)
	if typeof(dummyId) ~= "string" then
		return false, "Invalid dummy"
	end
	return TrainingService.BuyOrTrainDummy(player, dummyId)
end

Remotes.Function("BuyDummy").OnServerInvoke = function(player: Player, dummyId: string)
	if typeof(dummyId) ~= "string" then
		return false, "Invalid dummy"
	end
	return TrainingService.BuyOrTrainDummy(player, dummyId)
end

Remotes.Function("BuyLasso").OnServerInvoke = function(player: Player, lassoId: string)
	if typeof(lassoId) ~= "string" then
		return false, "Invalid lasso"
	end
	return EconomyService.BuyLasso(player, lassoId)
end

Remotes.Function("EquipLasso").OnServerInvoke = function(player: Player, lassoId: string)
	if typeof(lassoId) ~= "string" then
		return false, "Invalid lasso"
	end
	return EconomyService.EquipLasso(player, lassoId)
end

Remotes.Function("EquipBest").OnServerInvoke = function(player: Player)
	EconomyService.EquipBest(player)
	return true, "Equipped your best animals!"
end

Remotes.Function("ToggleEquipAnimal").OnServerInvoke = function(player: Player, uid: string)
	if typeof(uid) ~= "string" then
		return false, "Invalid UID"
	end
	return EconomyService.ToggleEquipAnimal(player, uid)
end

Remotes.Function("ToggleLockAnimal").OnServerInvoke = function(player: Player, uid: string)
	if typeof(uid) ~= "string" then
		return false, "Invalid UID"
	end
	return EconomyService.ToggleLockAnimal(player, uid)
end

Remotes.Function("ToggleAutoSellCommon").OnServerInvoke = function(player: Player)
	return EconomyService.ToggleAutoSellCommon(player)
end

Remotes.Function("SellAnimal").OnServerInvoke = function(player: Player, uid: string)
	if typeof(uid) ~= "string" then
		return false, "Invalid UID"
	end
	return EconomyService.SellAnimal(player, uid)
end

Remotes.Function("UpgradePen").OnServerInvoke = function(player: Player)
	return EconomyService.UpgradePen(player)
end

Remotes.Function("PerformRebirth").OnServerInvoke = function(player: Player)
	return RebirthService.Perform(player)
end

Remotes.Function("EquipTrail").OnServerInvoke = function(player: Player, zoneId: string)
	if typeof(zoneId) ~= "string" then
		return false, "Invalid zone"
	end
	local ok, msg = IndexService.EquipTrail(player, zoneId)
	if ok then
		EconomyService.PushSnapshot(player)
	end
	return ok, msg
end

Remotes.Function("RedeemCode").OnServerInvoke = function(player: Player, code: string)
	if typeof(code) ~= "string" then
		return false, "Invalid code"
	end
	return EconomyService.RedeemCode(player, code)
end

Remotes.Function("ClaimFreeChest").OnServerInvoke = function(player: Player)
	return EconomyService.ClaimFreeChest(player)
end

Remotes.Function("ToggleAutoTrain").OnServerInvoke = function(player: Player)
	return TrainingService.ToggleAutoTrain(player)
end

-- Player lifecycle
local function onPlayerAdded(player: Player)
	DataService.Load(player)
	MonetizationService.LoadPlayer(player)
	EconomyService.AssignPen(player)

	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		IndexService.ApplyCharacterTrail(player)
	end)

	task.delay(0.6, function()
		if player.Parent then
			EconomyService.PushSnapshot(player)
			local offline = DataService.PopOfflineEarnings(player)
			if offline and offline > 0 then
				Remotes.Event("OfflineEarnings"):FireClient(player, offline)
			end
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	CaptureService.CleanupPlayer(player)
	TrainingService.CleanupPlayer(player)
	EconomyService.ReleasePen(player)
	DataService.Unload(player)
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		DataService.Save(player, true)
	end
end)

print("[LassoForAnimals] Server initialized cleanly.")
