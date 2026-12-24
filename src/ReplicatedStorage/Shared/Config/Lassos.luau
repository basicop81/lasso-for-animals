--!strict

local Types = require(script.Parent.Parent.Types)

local Lassos = {}

Lassos.List = {
	{
		Id = "Twine",
		Name = "Twine Lasso",
		Rarity = "Common",
		Price = 0,
		Dice = { "Normal" },
		RopeColor = Color3.fromRGB(210, 175, 115),
		Cooldown = 1.0,
		Order = 1,
	},
	{
		Id = "Hemp",
		Name = "Ranch Hemp",
		Rarity = "Common",
		Price = 30,
		Dice = { "Golden" },
		RopeColor = Color3.fromRGB(235, 195, 80),
		Cooldown = 0.95,
		Order = 2,
	},
	{
		Id = "Braided",
		Name = "Braided Cord",
		Rarity = "Common",
		Price = 2000,
		Dice = { "Golden", "Normal" },
		RopeColor = Color3.fromRGB(190, 125, 65),
		Cooldown = 0.9,
		Order = 3,
	},
	{
		Id = "PrairieSilk",
		Name = "Prairie Silk",
		Rarity = "Common",
		Price = 25000,
		Dice = { "Golden", "Golden" },
		RopeColor = Color3.fromRGB(255, 220, 110),
		Cooldown = 0.85,
		Order = 4,
	},
	{
		Id = "TalonWhip",
		Name = "Talon Whip",
		Rarity = "Uncommon",
		Price = 300000,
		Dice = { "Golden", "Golden", "Normal" },
		RopeColor = Color3.fromRGB(100, 220, 130),
		Cooldown = 0.8,
		Order = 5,
	},
	{
		Id = "Frostline",
		Name = "Frostline Rope",
		Rarity = "Rare",
		Price = 4500000,
		Dice = { "Golden", "Golden", "Golden" },
		RopeColor = Color3.fromRGB(130, 225, 255),
		Cooldown = 0.78,
		Order = 6,
	},
	{
		Id = "CoralCoil",
		Name = "Coral Coil",
		Rarity = "Epic",
		Price = 65000000,
		Dice = { "Rainbow", "Normal" },
		RopeColor = Color3.fromRGB(255, 120, 185),
		Cooldown = 0.75,
		Order = 7,
	},
	{
		Id = "AbyssLine",
		Name = "Abyss Tether",
		Rarity = "Legendary",
		Price = 950000000,
		Dice = { "Rainbow", "Golden" },
		RopeColor = Color3.fromRGB(70, 255, 230),
		Cooldown = 0.72,
		Order = 8,
	},
	{
		Id = "MagmaWhip",
		Name = "Magma Whip",
		Rarity = "Mythic",
		Price = 15000000000,
		Dice = { "Rainbow", "Golden", "Golden" },
		RopeColor = Color3.fromRGB(255, 105, 35),
		Cooldown = 0.68,
		Order = 9,
	},
	{
		Id = "SakuraRibbon",
		Name = "Sakura Ribbon",
		Rarity = "Secret",
		Price = 320000000000,
		Dice = { "Rainbow", "Rainbow" },
		RopeColor = Color3.fromRGB(255, 165, 215),
		Cooldown = 0.65,
		Order = 10,
	},
	{
		Id = "CyberCable",
		Name = "Cyber Cable",
		Rarity = "Divine",
		Price = 9000000000000,
		Dice = { "Rainbow", "Rainbow", "Golden" },
		RopeColor = Color3.fromRGB(0, 245, 255),
		Cooldown = 0.6,
		Order = 11,
	},
	{
		Id = "CosmicLasso",
		Name = "Cosmic Lasso",
		Rarity = "Cosmic",
		Price = 500000000000000,
		Dice = { "Rainbow", "Rainbow", "Rainbow" },
		RopeColor = Color3.fromRGB(165, 110, 255),
		Cooldown = 0.55,
		Order = 12,
	},
} :: { Types.LassoConfig }

Lassos.ById = {} :: { [string]: Types.LassoConfig }
for _, lasso in Lassos.List do
	Lassos.ById[lasso.Id] = lasso
end

return Lassos
