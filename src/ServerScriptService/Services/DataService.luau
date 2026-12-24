--!strict

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)

local DataService = {}

local DATASTORE_NAME = "LassoForAnimals_v1"
local MAX_OFFLINE_SECONDS = 8 * 3600
local OFFLINE_RATE = 0.5

local profiles: { [number]: Types.PlayerData } = {}
local pendingOffline: { [number]: number } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		store = result
	end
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
		Boosts = {
			CashEndTime = 0,
			RangeEndTime = 0,
			LuckEndTime = 0,
		},
	}
end

local function reconcile(raw: any): Types.PlayerData
	local base = defaultData()
	if typeof(raw) ~= "table" then
		return base
	end
	for k, v in base do
		if raw[k] ~= nil then
			(base :: any)[k] = raw[k]
		end
	end
	if typeof(base.OwnedLassos) ~= "table" then
		base.OwnedLassos = { Twine = true }
	end
	base.OwnedLassos.Twine = true
	if typeof(base.UnlockedDummies) ~= "table" then
		base.UnlockedDummies = { HayPost = true }
	end
	base.UnlockedDummies.HayPost = true
	if typeof(base.Boosts) ~= "table" then
		base.Boosts = { CashEndTime = 0, RangeEndTime = 0, LuckEndTime = 0 }
	end
	return base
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

function DataService.GetCashBoostMultiplier(data: Types.PlayerData): number
	local now = os.time()
	return if data.Boosts.CashEndTime > now then 2 else 1
end

function DataService.GetRangeBoostMultiplier(data: Types.PlayerData): number
	local now = os.time()
	return if data.Boosts.RangeEndTime > now then 2 else 1
end

function DataService.GetLuckBoostMultiplier(data: Types.PlayerData): number
	local now = os.time()
	return if data.Boosts.LuckEndTime > now then 2 else 1
end

function DataService.ComputeIncomePerSec(data: Types.PlayerData): number
	local baseSum = 0
	for _, animal in data.Animals do
		if animal.Equipped then
			baseSum += animal.IncomePerSec
		end
	end
	local incomePct, _ = DataService.GetTrailBonuses(data)
	local rebirthMult = Multipliers.GetRebirthMultiplier(data.Rebirths)
	local boostMult = DataService.GetCashBoostMultiplier(data)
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
	if store and not RunService:IsStudio() then
		local ok, result = pcall(function()
			return store:GetAsync("u_" .. tostring(player.UserId))
		end)
		if ok then
			raw = result
		end
	elseif store then
		-- Best-effort load in Studio when API access is enabled
		local ok, result = pcall(function()
			return store:GetAsync("u_" .. tostring(player.UserId))
		end)
		if ok then
			raw = result
		end
	end

	local data = reconcile(raw)
	profiles[player.UserId] = data

	-- Offline earnings
	if data.LastLogoutTime and data.LastLogoutTime > 0 then
		local elapsed = math.clamp(os.time() - data.LastLogoutTime, 0, MAX_OFFLINE_SECONDS)
		if elapsed >= 60 then
			local rate = DataService.ComputeIncomePerSec(data)
			local earned = math.floor(rate * elapsed * OFFLINE_RATE)
			if earned > 0 then
				data.Cash += earned
				pendingOffline[player.UserId] = earned
			end
		end
	end

	return data
end

function DataService.Get(player: Player): Types.PlayerData?
	return profiles[player.UserId]
end

function DataService.PopOfflineEarnings(player: Player): number?
	local val = pendingOffline[player.UserId]
	pendingOffline[player.UserId] = nil
	return val
end

function DataService.Save(player: Player)
	local data = profiles[player.UserId]
	if not data then
		return
	end
	data.LastLogoutTime = os.time()
	if store then
		pcall(function()
			store:SetAsync("u_" .. tostring(player.UserId), data)
		end)
	end
end

function DataService.Unload(player: Player)
	DataService.Save(player)
	profiles[player.UserId] = nil
	pendingOffline[player.UserId] = nil
end

function DataService.BuildSnapshot(player: Player): Types.HudSnapshot?
	local data = profiles[player.UserId]
	if not data then
		return nil
	end
	local incomePct, rangePct = DataService.GetTrailBonuses(data)
	return {
		Cash = data.Cash,
		Range = data.Range,
		IncomePerSec = DataService.ComputeIncomePerSec(data),
		Rebirths = data.Rebirths,
		RebirthMultiplier = Multipliers.GetRebirthMultiplier(data.Rebirths),
		NextRebirthCost = Multipliers.GetNextRebirthCost(data.Rebirths),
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
		Boosts = data.Boosts,
	}
end

return DataService
