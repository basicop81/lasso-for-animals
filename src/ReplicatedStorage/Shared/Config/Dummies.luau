--!strict

local Types = require(script.Parent.Parent.Types)

local Dummies = {}

Dummies.List = {
	{ Id = "HayPost", Name = "Hay Post", Price = 0, RangePerHit = 2, Color = Color3.fromRGB(220, 185, 95), Order = 1 },
	{
		Id = "WoodCalf",
		Name = "Wood Calf",
		Price = 250,
		RangePerHit = 12,
		Color = Color3.fromRGB(155, 105, 60),
		Order = 2,
	},
	{
		Id = "IronBull",
		Name = "Iron Bull",
		Price = 5000,
		RangePerHit = 85,
		Color = Color3.fromRGB(135, 145, 160),
		Order = 3,
	},
	{
		Id = "GoldStag",
		Name = "Gold Stag",
		Price = 120000,
		RangePerHit = 650,
		Color = Color3.fromRGB(255, 210, 65),
		Order = 4,
	},
	{
		Id = "RubyBeast",
		Name = "Ruby Beast",
		Price = 4000000,
		RangePerHit = 5500,
		Color = Color3.fromRGB(235, 65, 85),
		Order = 5,
	},
	{
		Id = "DiamondTitan",
		Name = "Diamond Titan",
		Price = 150000000,
		RangePerHit = 55000,
		Color = Color3.fromRGB(120, 235, 255),
		Order = 6,
	},
	{
		Id = "CosmicDummy",
		Name = "Cosmic Dummy",
		Price = 6000000000,
		RangePerHit = 650000,
		Color = Color3.fromRGB(175, 95, 255),
		Order = 7,
	},
	{
		Id = "InfiniteTotem",
		Name = "Infinite Totem",
		Price = 250000000000,
		RangePerHit = 12000000,
		Color = Color3.fromRGB(115, 255, 155),
		Order = 8,
	},
} :: { Types.DummyConfig }

Dummies.ById = {} :: { [string]: Types.DummyConfig }
for _, d in Dummies.List do
	Dummies.ById[d.Id] = d
end

return Dummies
