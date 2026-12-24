--!strict

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local IndexService = require(script.Parent.IndexService)
local AnimalSpawnerService = require(script.Parent.AnimalSpawnerService)

local CaptureService = {}

local lastThrowTime: { [number]: number } = {}

function CaptureService.CleanupPlayer(player: Player)
	lastThrowTime[player.UserId] = nil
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
			Reason = string.format(
				"Need %s Range for %s!",
				FormatNumber.Abbreviate(rec.Zone.RangeRequired),
				rec.Zone.Name
			),
		}
	end

	lastThrowTime[player.UserId] = now

	local targetPos = rec.Model:GetPivot().Position
	local character = player.Character
	local startPos = if character and character.PrimaryPart
		then character.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
		else Vector3.new(0, 11, 14)

	-- Broadcast lasso arc visual to all players (include real animalId for sculpted mesh reel-in!)
	Remotes.Event("LassoVisual"):FireAllClients(
		player.UserId,
		startPos,
		targetPos,
		lasso.RopeColor,
		rec.Config.BodyColor,
		rec.Config.Scale,
		rec.Config.Id
	)

	-- Server-authoritative Dice Rolls & RNG
	local diceRolls, baseLuck = Multipliers.RollDice(lasso.Dice)
	local totalLuck = baseLuck * DataService.GetLuckBoostMultiplier(data, player)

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
		Locked = false,
		CaughtAt = os.time(),
	}

	local isNewIndex, completedTrail = IndexService.RecordDiscovery(data, rec.Config.Id, rec.Zone.Id)
	if completedTrail then
		IndexService.ApplyCharacterTrail(player)
	end

	-- Auto-sell plain Common duplicates if enabled (never auto-sells new Index entries!)
	local shouldAutoSell = data.AutoSellCommon == true
		and not isNewIndex
		and rec.Config.Rarity == "Common"
		and mutationId == "None"
		and sizeId == "Normal"
	if shouldAutoSell then
		local value = math.max(5, math.floor(incomePerSec * 12))
		data.Cash += value
		EconomyService.Notify(
			player,
			"Auto-sold " .. rec.Config.Name .. " for $" .. tostring(value),
			Color3.fromRGB(255, 224, 90)
		)
	else
		table.insert(data.Animals, instance)
	end

	DataService.MarkDirty(player)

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

	-- Broadcast hype server-wide announcement on rare catches!
	local isMegaRare = mutationId == "Rainbow"
		or mutationId == "Frost"
		or mutationId == "Diamond"
		or sizeId == "Colossal"
		or sizeId == "Titanic"
		or rec.Config.Rarity == "Mythic"
		or rec.Config.Rarity == "Secret"
		or rec.Config.Rarity == "Ancient"
		or rec.Config.Rarity == "Divine"
		or rec.Config.Rarity == "Ethereal"
		or rec.Config.Rarity == "Cosmic"
		or rec.Config.Rarity == "Eternal"
		or rec.Config.Rarity == "Ascended"
		or rec.Config.Rarity == "Infinite"
	if isMegaRare then
		local mutStr = if mutationId ~= "None" then string.upper(mutationId) .. " " else ""
		local sizeStr = if sizeId ~= "Normal" then string.upper(sizeId) .. " " else ""
		Remotes.Event("RareCatchAnnouncement"):FireAllClients(
			string.format(
				"%s caught a %s%s%s (%s/s)!",
				player.DisplayName,
				mutStr,
				sizeStr,
				rec.Config.Name,
				FormatNumber.Cash(incomePerSec)
			),
			Multipliers.RarityColors[rec.Config.Rarity] or Color3.fromRGB(255, 215, 65)
		)
	end

	return result
end

return CaptureService
