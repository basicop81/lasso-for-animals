--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)

local DataService = {}

local DATASTORE_NAME = "LassoForAnimals_v1"
local MAX_OFFLINE_SECONDS = 8 * 3600
local OFFLINE_RATE = 0.5
local AUTOSAVE_INTERVAL = 60

local profiles: { [number]: Types.PlayerData } = {}
local dirtyFlags: { [number]: boolean } = {}
local pendingOffline: { [number]: number } = {}

-- Optional hooks injected by EventService / MonetizationService
local eventMultiplierProvider: (() -> (number, number, number, Types.GlobalEventState?))? = nil
local gamepassMultiplierProvider: ((Player) -> (number, number))? = nil

local store: DataStore? = nil
local studioDataStoreWarned = false
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		store = result
	end
end

local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[deepCopy(k)] = deepCopy(v)
	end
	return copy
end

local function defaultData(): Types.PlayerData
	return {
		Cash = 0,
		Range = 0,
		Rebirths = 0,
		PenCapacity = 4,
		EquippedLassoId = "Twine",
		OwnedLassos = { Twine = true },
		UnlockedDummies = { HayPost = true },
		Animals = {},
		Index = {},
		UnlockedTrails = {},
		EquippedTrailZoneId = nil,
		RedeemedCodes = {},
		LastFreeChestClaim = 0,
		LastLogoutTime = os.time(),
		AutoTrain = false,
		AutoSellCommon = false,
		Boosts = {
			CashEndTime = 0,
			RangeEndTime = 0,
			LuckEndTime = 0,
		},
	}
end

local function reconcileTable(template: { [any]: any }, target: { [any]: any })
	for k, defaultVal in template do
		if target[k] == nil then
			target[k] = deepCopy(defaultVal)
		elseif typeof(defaultVal) == "table" and typeof(target[k]) == "table" then
			-- Only recurse into dictionary templates (skip array templates like Animals)
			if #defaultVal == 0 then
				reconcileTable(defaultVal, target[k])
			end
		end
	end
end

local function reconcile(raw: any): Types.PlayerData
	local base = defaultData()
	if typeof(raw) ~= "table" then
		return base
	end
	local merged = deepCopy(raw)
	reconcileTable(base :: any, merged)

	-- Guarantee starter unlocks always exist
	merged.OwnedLassos.Twine = true
	merged.UnlockedDummies.HayPost = true
	if typeof(merged.Animals) ~= "table" then
		merged.Animals = {}
	end
	return merged :: Types.PlayerData
end

function DataService.SetEventMultiplierProvider(provider: () -> (number, number, number, Types.GlobalEventState?))
	eventMultiplierProvider = provider
end

function DataService.SetGamepassMultiplierProvider(provider: (Player) -> (number, number))
	gamepassMultiplierProvider = provider
end

function DataService.MarkDirty(player: Player)
	dirtyFlags[player.UserId] = true
end

function DataService.GetEventMultipliers(): (number, number, number, Types.GlobalEventState?)
	if eventMultiplierProvider then
		return eventMultiplierProvider()
	end
	return 1, 1, 1, nil
end

function DataService.GetTrailBonuses(data: Types.PlayerData): (number, number)
	local incomePct = 0
	local rangePct = 0
	for zoneId, unlocked in data.UnlockedTrails do
		if unlocked then
			local z = Zones.ById[zoneId]
			if z then
				if z.TrailBuffType == "Income" then
					incomePct += z.TrailBuffPercent
				elseif z.TrailBuffType == "Range" then
					rangePct += z.TrailBuffPercent
				end
			end
		end
	end
	return incomePct, rangePct
end

function DataService.GetEffectiveRange(data: Types.PlayerData): number
	local _, rangePct = DataService.GetTrailBonuses(data)
	return data.Range * (1 + rangePct / 100)
end

function DataService.GetZoneProgress(effectiveRange: number): (string, string?, number?)
	local current = Zones.List[1]
	local nextZone: Types.ZoneConfig? = nil
	for i, z in Zones.List do
		if effectiveRange >= z.RangeRequired then
			current = z
			nextZone = Zones.List[i + 1]
		else
			nextZone = z
			break
		end
	end
	return current.Name, if nextZone then nextZone.Name else nil, if nextZone then nextZone.RangeRequired else nil
end

function DataService.GetCashBoostMultiplier(data: Types.PlayerData, player: Player?): number
	local now = os.time()
	local eventCash, _, _, _ = DataService.GetEventMultipliers()
	local passCash = 1
	if player and gamepassMultiplierProvider then
		passCash, _ = gamepassMultiplierProvider(player)
	end
	return (if data.Boosts.CashEndTime > now then 2 else 1) * eventCash * passCash
end

function DataService.GetRangeBoostMultiplier(data: Types.PlayerData): number
	local now = os.time()
	local _, eventRange, _, _ = DataService.GetEventMultipliers()
	return (if data.Boosts.RangeEndTime > now then 2 else 1) * eventRange
end

function DataService.GetLuckBoostMultiplier(data: Types.PlayerData, player: Player?): number
	local now = os.time()
	local _, _, eventLuck, _ = DataService.GetEventMultipliers()
	local passLuck = 1
	if player and gamepassMultiplierProvider then
		_, passLuck = gamepassMultiplierProvider(player)
	end
	return (if data.Boosts.LuckEndTime > now then 2 else 1) * eventLuck * passLuck
end

function DataService.ComputeIncomePerSec(data: Types.PlayerData, player: Player?): number
	local baseSum = 0
	for _, animal in data.Animals do
		if animal.Equipped then
			baseSum += animal.IncomePerSec
		end
	end
	local incomePct, _ = DataService.GetTrailBonuses(data)
	local rebirthMult = Multipliers.GetRebirthMultiplier(data.Rebirths)
	local boostMult = DataService.GetCashBoostMultiplier(data, player)
	return baseSum * (1 + incomePct / 100) * rebirthMult * boostMult
end

function DataService.CountEquipped(data: Types.PlayerData): number
	local n = 0
	for _, animal in data.Animals do
		if animal.Equipped then
			n += 1
		end
	end
	return n
end

function DataService.Load(player: Player): Types.PlayerData
	local raw: any = nil
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("u_" .. tostring(player.UserId))
		end)
		if ok then
			raw = result
		elseif not studioDataStoreWarned then
			studioDataStoreWarned = true
			warn("[DataService] DataStore unavailable (Studio API access may be off); running session in memory.")
		end
	end

	local data = reconcile(raw)
	profiles[player.UserId] = data
	dirtyFlags[player.UserId] = false

	-- Offline earnings
	if data.LastLogoutTime and data.LastLogoutTime > 0 then
		local elapsed = math.clamp(os.time() - data.LastLogoutTime, 0, MAX_OFFLINE_SECONDS)
		if elapsed >= 60 then
			local rate = DataService.ComputeIncomePerSec(data)
			local earned = math.floor(rate * elapsed * OFFLINE_RATE)
			if earned > 0 then
				data.Cash += earned
				pendingOffline[player.UserId] = earned
				dirtyFlags[player.UserId] = true
			end
		end
	end

	return data
end

function DataService.Get(player: Player): Types.PlayerData?
	return profiles[player.UserId]
end

function DataService.PeekOfflineEarnings(player: Player): number?
	return pendingOffline[player.UserId]
end

function DataService.PopOfflineEarnings(player: Player): number?
	local val = pendingOffline[player.UserId]
	pendingOffline[player.UserId] = nil
	return val
end

function DataService.Save(player: Player, force: boolean?)
	local data = profiles[player.UserId]
	if not data then
		return
	end
	if not force and not dirtyFlags[player.UserId] then
		return
	end
	data.LastLogoutTime = os.time()
	dirtyFlags[player.UserId] = false
	if store then
		local snapshot = deepCopy(data)
		pcall(function()
			store:UpdateAsync("u_" .. tostring(player.UserId), function(_old)
				return snapshot
			end)
		end)
	end
end

function DataService.Unload(player: Player)
	DataService.Save(player, true)
	profiles[player.UserId] = nil
	dirtyFlags[player.UserId] = nil
	pendingOffline[player.UserId] = nil
end

function DataService.BuildSnapshot(player: Player): Types.HudSnapshot?
	local data = profiles[player.UserId]
	if not data then
		return nil
	end
	local incomePct, rangePct = DataService.GetTrailBonuses(data)
	local effectiveRange = DataService.GetEffectiveRange(data)
	local currentZoneName, nextZoneName, nextZoneReq = DataService.GetZoneProgress(effectiveRange)
	local _, _, _, activeEvent = DataService.GetEventMultipliers()
	return {
		Cash = data.Cash,
		Range = data.Range,
		EffectiveRange = effectiveRange,
		IncomePerSec = DataService.ComputeIncomePerSec(data, player),
		Rebirths = data.Rebirths,
		RebirthMultiplier = Multipliers.GetRebirthMultiplier(data.Rebirths),
		NextRebirthCost = Multipliers.GetNextRebirthCost(data.Rebirths),
		CurrentZoneName = currentZoneName,
		NextZoneName = nextZoneName,
		NextZoneRangeRequired = nextZoneReq,
		PenCapacity = data.PenCapacity,
		PenUpgradeCost = Multipliers.GetPenUpgradeCost(data.PenCapacity),
		EquippedCount = DataService.CountEquipped(data),
		EquippedLassoId = data.EquippedLassoId,
		OwnedLassos = data.OwnedLassos,
		UnlockedDummies = data.UnlockedDummies,
		Animals = data.Animals,
		Index = data.Index,
		UnlockedTrails = data.UnlockedTrails,
		EquippedTrailZoneId = data.EquippedTrailZoneId,
		TrailIncomeBonus = incomePct,
		TrailRangeBonus = rangePct,
		AutoTrain = data.AutoTrain,
		AutoSellCommon = data.AutoSellCommon == true,
		Boosts = data.Boosts,
		ActiveEvent = activeEvent,
		OfflineEarnings = pendingOffline[player.UserId],
	}
end

function DataService.StartAutoSave()
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for _, player in Players:GetPlayers() do
				DataService.Save(player, false)
			end
		end
	end)
end

return DataService
