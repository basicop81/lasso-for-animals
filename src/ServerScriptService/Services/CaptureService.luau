--!strict

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local AnimalSpawnerService = require(script.Parent.AnimalSpawnerService)

local CaptureService = {}

local lastThrowTime: { [number]: number } = {}

local function checkZoneCompletion(data: Types.PlayerData, zoneId: string): string?
	if data.UnlockedTrails[zoneId] then
		return nil
	end
	local zoneAnimals = Animals.ByZone[zoneId]
	if not zoneAnimals or #zoneAnimals == 0 then
		return nil
	end
	for _, a in zoneAnimals do
		if not data.Index[a.Id] then
			return nil
		end
	end
	data.UnlockedTrails[zoneId] = true
	data.EquippedTrailZoneId = zoneId
	local z = Zones.ById[zoneId]
	return if z then z.TrailName else nil
end

function CaptureService.AttemptCapture(player: Player, spawnUID: string): Types.CaptureResult
	local data = DataService.Get(player)
	if not data then
		return { Success = false, Reason = "Data not loaded" }
	end

	local lasso = Lassos.ById[data.EquippedLassoId] or Lassos.List[1]
	local now = os.clock()
	if lastThrowTime[player.UserId] and now - lastThrowTime[player.UserId] < lasso.Cooldown then
		return { Success = false, Reason = "Lasso cooling down!" }
	end

	local rec = AnimalSpawnerService.GetRecord(spawnUID)
	if not rec or not rec.Model.Parent then
		return { Success = false, Reason = "Target already caught!" }
	end

	local effectiveRange = DataService.GetEffectiveRange(data)
	if not Zones.CanReachZone(effectiveRange, rec.Zone.Id) then
		return {
			Success = false,
			Reason = string.format("Need %s Range for %s!", tostring(rec.Zone.RangeRequired), rec.Zone.Name),
		}
	end

	lastThrowTime[player.UserId] = now

	local targetPos = rec.Model:GetPivot().Position
	local character = player.Character
	local startPos = if character and character.PrimaryPart
		then character.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
		else Vector3.new(0, 11, 14)

	-- Broadcast lasso arc visual to all players
	Remotes.Event("LassoVisual"):FireAllClients(player.UserId, startPos, targetPos, lasso.RopeColor)

	-- Server-authoritative Dice Rolls & RNG
	local diceRolls, baseLuck = Multipliers.RollDice(lasso.Dice)
	local totalLuck = baseLuck * DataService.GetLuckBoostMultiplier(data)

	local sizeId = Multipliers.RollSize(totalLuck)
	local mutationId = Multipliers.RollMutation(totalLuck)

	local sizeMult = Multipliers.GetSizeMultiplier(sizeId)
	local mutMult = Multipliers.GetMutationMultiplier(mutationId)
	local incomePerSec = math.max(1, math.floor(rec.Config.BaseIncome * sizeMult * mutMult))

	local instance: Types.AnimalInstance = {
		UID = HttpService:GenerateGUID(false),
		AnimalId = rec.Config.Id,
		Size = sizeId,
		Mutation = mutationId,
		IncomePerSec = incomePerSec,
		Equipped = DataService.CountEquipped(data) < data.PenCapacity,
		CaughtAt = os.time(),
	}

	table.insert(data.Animals, instance)

	local isNewIndex = not data.Index[rec.Config.Id]
	data.Index[rec.Config.Id] = true

	local completedTrail = checkZoneCompletion(data, rec.Zone.Id)
	if completedTrail then
		EconomyService.ApplyCharacterTrail(player)
	end

	-- Remove & schedule respawn of wild animal
	AnimalSpawnerService.ConsumeAndRespawn(spawnUID)

	EconomyService.RefreshPenDisplay(player)
	EconomyService.PushSnapshot(player)

	local result: Types.CaptureResult = {
		Success = true,
		Animal = instance,
		AnimalName = rec.Config.Name,
		Rarity = rec.Config.Rarity,
		ZoneName = rec.Zone.Name,
		DiceRolls = diceRolls,
		TotalLuck = math.floor(totalLuck * 100 + 0.5) / 100,
		IsNewIndex = isNewIndex,
		CompletedZoneTrail = completedTrail,
	}

	Remotes.Event("CaptureResult"):FireClient(player, result)
	return result
end

return CaptureService
