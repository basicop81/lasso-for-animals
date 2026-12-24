--!strict

local Types = require(script.Parent.Parent.Types)

local ZONE_LENGTH = 55
local START_Z = 20

local rawZones = {
	{
		Id = "Farm",
		Name = "Farm",
		RangeRequired = 0,
		Ground = Color3.fromRGB(115, 185, 85),
		Accent = Color3.fromRGB(220, 180, 90),
		TrailName = "Hay Trail",
		BuffType = "Income",
		BuffPct = 2,
		TrailColor = Color3.fromRGB(235, 200, 90),
	},
	{
		Id = "Forest",
		Name = "Forest",
		RangeRequired = 25,
		Ground = Color3.fromRGB(60, 130, 65),
		Accent = Color3.fromRGB(95, 65, 40),
		TrailName = "Leaf Trail",
		BuffType = "Range",
		BuffPct = 2,
		TrailColor = Color3.fromRGB(80, 200, 90),
	},
	{
		Id = "Savanna",
		Name = "Savanna",
		RangeRequired = 750,
		Ground = Color3.fromRGB(210, 175, 90),
		Accent = Color3.fromRGB(165, 120, 55),
		TrailName = "Stampede Trail",
		BuffType = "Income",
		BuffPct = 4,
		TrailColor = Color3.fromRGB(245, 175, 70),
	},
	{
		Id = "Jungle",
		Name = "Jungle",
		RangeRequired = 3000,
		Ground = Color3.fromRGB(35, 115, 55),
		Accent = Color3.fromRGB(20, 80, 45),
		TrailName = "Vine Trail",
		BuffType = "Range",
		BuffPct = 4,
		TrailColor = Color3.fromRGB(45, 190, 95),
	},
	{
		Id = "Desert",
		Name = "Desert",
		RangeRequired = 15000,
		Ground = Color3.fromRGB(235, 205, 140),
		Accent = Color3.fromRGB(210, 155, 85),
		TrailName = "Dune Trail",
		BuffType = "Income",
		BuffPct = 6,
		TrailColor = Color3.fromRGB(250, 220, 115),
	},
	{
		Id = "Snow",
		Name = "Snow",
		RangeRequired = 50000,
		Ground = Color3.fromRGB(225, 240, 255),
		Accent = Color3.fromRGB(130, 190, 235),
		TrailName = "Frost Trail",
		BuffType = "Range",
		BuffPct = 6,
		TrailColor = Color3.fromRGB(150, 225, 255),
	},
	{
		Id = "Swamp",
		Name = "Swamp",
		RangeRequired = 200000,
		Ground = Color3.fromRGB(70, 95, 60),
		Accent = Color3.fromRGB(100, 140, 70),
		TrailName = "Moss Trail",
		BuffType = "Income",
		BuffPct = 8,
		TrailColor = Color3.fromRGB(125, 185, 80),
	},
	{
		Id = "Ocean",
		Name = "Ocean",
		RangeRequired = 600000,
		Ground = Color3.fromRGB(50, 165, 225),
		Accent = Color3.fromRGB(245, 230, 175),
		TrailName = "Wave Trail",
		BuffType = "Range",
		BuffPct = 8,
		TrailColor = Color3.fromRGB(60, 205, 255),
	},
	{
		Id = "DeepSea",
		Name = "Deep Sea",
		RangeRequired = 2000000,
		Ground = Color3.fromRGB(20, 55, 110),
		Accent = Color3.fromRGB(60, 235, 220),
		TrailName = "Abyss Trail",
		BuffType = "Income",
		BuffPct = 10,
		TrailColor = Color3.fromRGB(50, 245, 230),
	},
	{
		Id = "Dino",
		Name = "Dino",
		RangeRequired = 8000000,
		Ground = Color3.fromRGB(110, 130, 75),
		Accent = Color3.fromRGB(165, 85, 60),
		TrailName = "Fossil Trail",
		BuffType = "Range",
		BuffPct = 10,
		TrailColor = Color3.fromRGB(215, 140, 80),
	},
	{
		Id = "Circus",
		Name = "Circus",
		RangeRequired = 32000000,
		Ground = Color3.fromRGB(220, 75, 90),
		Accent = Color3.fromRGB(255, 225, 90),
		TrailName = "Confetti Trail",
		BuffType = "Income",
		BuffPct = 12,
		TrailColor = Color3.fromRGB(255, 110, 175),
	},
	{
		Id = "Spooky",
		Name = "Spooky",
		RangeRequired = 150000000,
		Ground = Color3.fromRGB(65, 45, 90),
		Accent = Color3.fromRGB(255, 135, 35),
		TrailName = "Phantom Trail",
		BuffType = "Range",
		BuffPct = 12,
		TrailColor = Color3.fromRGB(185, 95, 255),
	},
	{
		Id = "Volcano",
		Name = "Volcano",
		RangeRequired = 750000000,
		Ground = Color3.fromRGB(55, 45, 45),
		Accent = Color3.fromRGB(255, 95, 25),
		TrailName = "Magma Trail",
		BuffType = "Income",
		BuffPct = 15,
		TrailColor = Color3.fromRGB(255, 110, 25),
	},
	{
		Id = "Sakura",
		Name = "Sakura",
		RangeRequired = 2000000000,
		Ground = Color3.fromRGB(245, 195, 215),
		Accent = Color3.fromRGB(255, 130, 175),
		TrailName = "Petal Trail",
		BuffType = "Range",
		BuffPct = 15,
		TrailColor = Color3.fromRGB(255, 165, 205),
	},
	{
		Id = "RobotCity",
		Name = "Robot City",
		RangeRequired = 5000000000,
		Ground = Color3.fromRGB(55, 65, 85),
		Accent = Color3.fromRGB(0, 240, 255),
		TrailName = "Circuit Trail",
		BuffType = "Income",
		BuffPct = 18,
		TrailColor = Color3.fromRGB(0, 250, 255),
	},
	{
		Id = "Kingdom",
		Name = "Kingdom",
		RangeRequired = 75000000000,
		Ground = Color3.fromRGB(125, 185, 115),
		Accent = Color3.fromRGB(255, 215, 70),
		TrailName = "Royal Trail",
		BuffType = "Range",
		BuffPct = 18,
		TrailColor = Color3.fromRGB(255, 215, 60),
	},
	{
		Id = "Myth",
		Name = "Myth",
		RangeRequired = 300000000000,
		Ground = Color3.fromRGB(175, 145, 245),
		Accent = Color3.fromRGB(255, 235, 140),
		TrailName = "Aether Trail",
		BuffType = "Income",
		BuffPct = 22,
		TrailColor = Color3.fromRGB(220, 165, 255),
	},
	{
		Id = "AlienPlanet",
		Name = "Alien Planet",
		RangeRequired = 2000000000000,
		Ground = Color3.fromRGB(40, 25, 70),
		Accent = Color3.fromRGB(115, 255, 95),
		TrailName = "Cosmic Trail",
		BuffType = "Range",
		BuffPct = 25,
		TrailColor = Color3.fromRGB(115, 255, 110),
	},
}

local Zones = {}
Zones.List = {} :: { Types.ZoneConfig }
Zones.ById = {} :: { [string]: Types.ZoneConfig }
Zones.ZoneLength = ZONE_LENGTH
Zones.StartZ = START_Z

for i, z in rawZones do
	local config: Types.ZoneConfig = {
		Id = z.Id,
		Name = z.Name,
		Order = i,
		RangeRequired = z.RangeRequired,
		StartZ = START_Z + (i - 1) * ZONE_LENGTH,
		Length = ZONE_LENGTH,
		GroundColor = z.Ground,
		AccentColor = z.Accent,
		TrailName = z.TrailName,
		TrailBuffType = z.BuffType :: Types.TrailBuffType,
		TrailBuffPercent = z.BuffPct,
		TrailColor = z.TrailColor,
	}
	table.insert(Zones.List, config)
	Zones.ById[config.Id] = config
end

Zones.TotalLength = #Zones.List * ZONE_LENGTH

-- Returns the farthest corridor Z coordinate reachable for a given effective Range
function Zones.GetMaxReachZ(effectiveRange: number): number
	local list = Zones.List
	for i = 1, #list do
		local z = list[i]
		local nextZ = list[i + 1]
		if not nextZ then
			return z.StartZ + z.Length
		end
		if effectiveRange < nextZ.RangeRequired then
			local span = math.max(1, nextZ.RangeRequired - z.RangeRequired)
			local alpha = math.clamp((effectiveRange - z.RangeRequired) / span, 0, 1)
			return z.StartZ + alpha * z.Length
		end
	end
	return START_Z + Zones.TotalLength
end

function Zones.GetZoneForZ(zPos: number): Types.ZoneConfig?
	for _, z in Zones.List do
		if zPos >= z.StartZ and zPos < z.StartZ + z.Length then
			return z
		end
	end
	return nil
end

function Zones.CanReachZone(effectiveRange: number, zoneId: string): boolean
	local z = Zones.ById[zoneId]
	if not z then
		return false
	end
	return effectiveRange >= z.RangeRequired
end

return Zones
