--!strict

local Types = require(script.Parent.Parent.Types)

local Multipliers = {}

Multipliers.Sizes = {
	{ Id = "Normal", Multiplier = 1, Weight = 55, ScaleFactor = 1.0, Color = Color3.fromRGB(220, 220, 220) },
	{ Id = "Big", Multiplier = 2, Weight = 22, ScaleFactor = 1.15, Color = Color3.fromRGB(145, 230, 145) },
	{ Id = "Large", Multiplier = 3, Weight = 12, ScaleFactor = 1.3, Color = Color3.fromRGB(115, 195, 255) },
	{ Id = "Huge", Multiplier = 5, Weight = 6, ScaleFactor = 1.48, Color = Color3.fromRGB(185, 125, 255) },
	{ Id = "Massive", Multiplier = 10, Weight = 3, ScaleFactor = 1.65, Color = Color3.fromRGB(255, 175, 65) },
	{ Id = "Gigantic", Multiplier = 20, Weight = 1.3, ScaleFactor = 1.85, Color = Color3.fromRGB(255, 95, 120) },
	{ Id = "Colossal", Multiplier = 30, Weight = 0.5, ScaleFactor = 2.1, Color = Color3.fromRGB(255, 225, 85) },
	{ Id = "Titanic", Multiplier = 40, Weight = 0.2, ScaleFactor = 2.35, Color = Color3.fromRGB(120, 255, 245) },
}

Multipliers.SizeById = {} :: { [string]: any }
for _, s in Multipliers.Sizes do
	Multipliers.SizeById[s.Id] = s
end

Multipliers.Mutations = {
	{ Id = "None", Multiplier = 1, Weight = 68, Color = Color3.fromRGB(230, 230, 230) },
	{ Id = "Silver", Multiplier = 1.5, Weight = 16, Color = Color3.fromRGB(210, 220, 235) },
	{ Id = "Gold", Multiplier = 3, Weight = 9, Color = Color3.fromRGB(255, 215, 65) },
	{ Id = "Ruby", Multiplier = 5, Weight = 4, Color = Color3.fromRGB(255, 65, 95) },
	{ Id = "Diamond", Multiplier = 8, Weight = 1.8, Color = Color3.fromRGB(110, 235, 255) },
	{ Id = "Rainbow", Multiplier = 10, Weight = 0.9, Color = Color3.fromRGB(255, 110, 255) },
	{ Id = "Frost", Multiplier = 15, Weight = 0.3, Color = Color3.fromRGB(175, 240, 255) },
}

Multipliers.MutationById = {} :: { [string]: any }
for _, m in Multipliers.Mutations do
	Multipliers.MutationById[m.Id] = m
end

Multipliers.RarityColors = {
	Common = Color3.fromRGB(190, 195, 200),
	Uncommon = Color3.fromRGB(95, 225, 115),
	Rare = Color3.fromRGB(80, 175, 255),
	Epic = Color3.fromRGB(185, 95, 255),
	Legendary = Color3.fromRGB(255, 190, 45),
	Mythic = Color3.fromRGB(255, 75, 130),
	Secret = Color3.fromRGB(45, 255, 220),
	Ancient = Color3.fromRGB(255, 135, 55),
	Divine = Color3.fromRGB(255, 240, 120),
	Ethereal = Color3.fromRGB(255, 165, 225),
	Cosmic = Color3.fromRGB(130, 120, 255),
	Eternal = Color3.fromRGB(90, 255, 185),
	Ascended = Color3.fromRGB(255, 110, 255),
	Infinite = Color3.fromRGB(255, 255, 255),
}

-- Dice face multiplier ranges per die tier
local DICE_POWER: { [Types.DiceType]: { Min: number, Max: number } } = {
	Normal = { Min = 1.0, Max = 1.5 },
	Golden = { Min = 1.6, Max = 3.0 },
	Rainbow = { Min = 3.2, Max = 6.0 },
}

function Multipliers.RollDice(diceList: { Types.DiceType }): ({ Types.DiceRollResult }, number)
	local results: { Types.DiceRollResult } = {}
	local totalLuck = 1.0

	for _, diceType in diceList do
		local face = math.random(1, 6)
		local range = DICE_POWER[diceType]
		local t = (face - 1) / 5
		local mult = range.Min + (range.Max - range.Min) * t
		totalLuck *= mult
		table.insert(results, {
			DiceType = diceType,
			RolledValue = face,
			Multiplier = math.floor(mult * 100 + 0.5) / 100,
		})
	end

	return results, math.floor(totalLuck * 100 + 0.5) / 100
end

local function weightedRollWithLuck(entries: { any }, luckMultiplier: number): any
	local logLuck = math.clamp(math.log10(math.max(1, luckMultiplier)), 0, 5)
	local total = 0
	local weights = table.create(#entries)
	for i, entry in entries do
		local boost = if i == 1 then 1 else 1 + (logLuck * (i - 1) * 0.65)
		local w = entry.Weight * boost
		weights[i] = w
		total += w
	end

	local r = math.random() * total
	local acc = 0
	for i, w in weights do
		acc += w
		if r <= acc then
			return entries[i]
		end
	end
	return entries[#entries]
end

function Multipliers.RollSize(luckMultiplier: number): Types.SizeId
	return weightedRollWithLuck(Multipliers.Sizes, luckMultiplier).Id :: Types.SizeId
end

function Multipliers.RollMutation(luckMultiplier: number): Types.MutationId
	return weightedRollWithLuck(Multipliers.Mutations, luckMultiplier).Id :: Types.MutationId
end

function Multipliers.GetSizeMultiplier(sizeId: Types.SizeId): number
	local info = Multipliers.SizeById[sizeId]
	return if info then info.Multiplier else 1
end

function Multipliers.GetSizeScale(sizeId: Types.SizeId): number
	local info = Multipliers.SizeById[sizeId]
	return if info then info.ScaleFactor else 1
end

function Multipliers.GetMutationMultiplier(mutationId: Types.MutationId): number
	local info = Multipliers.MutationById[mutationId]
	return if info then info.Multiplier else 1
end

function Multipliers.GetMutationColor(mutationId: Types.MutationId): Color3
	local info = Multipliers.MutationById[mutationId]
	return if info then info.Color else Color3.new(1, 1, 1)
end

function Multipliers.GetRebirthMultiplier(rebirths: number): number
	return 1 + (rebirths * 0.5)
end

function Multipliers.GetNextRebirthCost(rebirths: number): number
	return math.floor(15000 * (6.5 ^ rebirths))
end

function Multipliers.GetPenUpgradeCost(currentCapacity: number): number
	local upgrades = math.max(0, currentCapacity - 4)
	return math.floor(250 * (2.35 ^ upgrades))
end

return Multipliers
