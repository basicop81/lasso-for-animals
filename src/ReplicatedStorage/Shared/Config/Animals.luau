--!strict

local Types = require(script.Parent.Parent.Types)
local Zones = require(script.Parent.Zones)

local Animals = {}
Animals.List = {} :: { Types.AnimalConfig }
Animals.ById = {} :: { [string]: Types.AnimalConfig }
Animals.ByZone = {} :: { [string]: { Types.AnimalConfig } }

-- 4 distinct species per biome across all 18 biomes (72 animals total)
local SPECS: { [string]: { { Name: string, Rarity: Types.RarityId, Color: Color3, Accent: Color3, Scale: Vector3 } } } =
	{
		Farm = {
			{
				Name = "Cluck Chick",
				Rarity = "Common",
				Color = Color3.fromRGB(255, 240, 140),
				Accent = Color3.fromRGB(240, 120, 40),
				Scale = Vector3.new(2.2, 2.2, 2.4),
			},
			{
				Name = "Woolly Lamb",
				Rarity = "Common",
				Color = Color3.fromRGB(245, 245, 240),
				Accent = Color3.fromRGB(90, 80, 75),
				Scale = Vector3.new(2.6, 2.4, 3.2),
			},
			{
				Name = "Pink Piggy",
				Rarity = "Uncommon",
				Color = Color3.fromRGB(255, 175, 190),
				Accent = Color3.fromRGB(230, 115, 140),
				Scale = Vector3.new(2.8, 2.4, 3.5),
			},
			{
				Name = "Golden Bull",
				Rarity = "Rare",
				Color = Color3.fromRGB(165, 115, 70),
				Accent = Color3.fromRGB(255, 220, 90),
				Scale = Vector3.new(3.4, 3.1, 4.4),
			},
		},
		Forest = {
			{
				Name = "Acorn Squirrel",
				Rarity = "Common",
				Color = Color3.fromRGB(170, 105, 55),
				Accent = Color3.fromRGB(120, 70, 35),
				Scale = Vector3.new(2.1, 2.3, 2.8),
			},
			{
				Name = "Pine Fox",
				Rarity = "Uncommon",
				Color = Color3.fromRGB(230, 110, 45),
				Accent = Color3.fromRGB(250, 245, 235),
				Scale = Vector3.new(2.5, 2.5, 3.6),
			},
			{
				Name = "Moss Owl",
				Rarity = "Rare",
				Color = Color3.fromRGB(125, 110, 95),
				Accent = Color3.fromRGB(255, 220, 80),
				Scale = Vector3.new(2.4, 2.9, 2.4),
			},
			{
				Name = "Emerald Stag",
				Rarity = "Epic",
				Color = Color3.fromRGB(95, 175, 105),
				Accent = Color3.fromRGB(220, 255, 180),
				Scale = Vector3.new(3.2, 3.8, 4.2),
			},
		},
		Savanna = {
			{
				Name = "Meerkat",
				Rarity = "Common",
				Color = Color3.fromRGB(205, 175, 125),
				Accent = Color3.fromRGB(105, 80, 55),
				Scale = Vector3.new(1.9, 3.0, 1.9),
			},
			{
				Name = "Stripe Zebra",
				Rarity = "Uncommon",
				Color = Color3.fromRGB(245, 245, 245),
				Accent = Color3.fromRGB(35, 35, 35),
				Scale = Vector3.new(2.9, 3.3, 4.2),
			},
			{
				Name = "Tall Giraffe",
				Rarity = "Rare",
				Color = Color3.fromRGB(245, 200, 95),
				Accent = Color3.fromRGB(165, 95, 40),
				Scale = Vector3.new(2.8, 5.2, 3.6),
			},
			{
				Name = "Sun Lion",
				Rarity = "Epic",
				Color = Color3.fromRGB(235, 175, 65),
				Accent = Color3.fromRGB(175, 85, 25),
				Scale = Vector3.new(3.5, 3.2, 4.5),
			},
		},
		Jungle = {
			{
				Name = "Tree Frog",
				Rarity = "Uncommon",
				Color = Color3.fromRGB(95, 225, 90),
				Accent = Color3.fromRGB(255, 95, 60),
				Scale = Vector3.new(2.3, 1.8, 2.4),
			},
			{
				Name = "Toucan",
				Rarity = "Rare",
				Color = Color3.fromRGB(35, 35, 45),
				Accent = Color3.fromRGB(255, 165, 35),
				Scale = Vector3.new(2.3, 2.8, 2.8),
			},
			{
				Name = "Shadow Panther",
				Rarity = "Epic",
				Color = Color3.fromRGB(45, 40, 60),
				Accent = Color3.fromRGB(185, 255, 110),
				Scale = Vector3.new(3.1, 2.9, 4.4),
			},
			{
				Name = "Temple Gorilla",
				Rarity = "Legendary",
				Color = Color3.fromRGB(70, 75, 70),
				Accent = Color3.fromRGB(255, 215, 75),
				Scale = Vector3.new(4.0, 4.2, 3.6),
			},
		},
		Desert = {
			{
				Name = "Sand Gecko",
				Rarity = "Uncommon",
				Color = Color3.fromRGB(235, 195, 115),
				Accent = Color3.fromRGB(205, 125, 55),
				Scale = Vector3.new(2.2, 1.8, 3.2),
			},
			{
				Name = "Fennec Fox",
				Rarity = "Rare",
				Color = Color3.fromRGB(245, 215, 165),
				Accent = Color3.fromRGB(220, 145, 95),
				Scale = Vector3.new(2.4, 2.6, 3.3),
			},
			{
				Name = "Ruby Scorpion",
				Rarity = "Epic",
				Color = Color3.fromRGB(185, 45, 55),
				Accent = Color3.fromRGB(255, 185, 75),
				Scale = Vector3.new(3.2, 2.4, 4.2),
			},
			{
				Name = "Oasis Camel",
				Rarity = "Legendary",
				Color = Color3.fromRGB(220, 175, 100),
				Accent = Color3.fromRGB(60, 195, 225),
				Scale = Vector3.new(3.4, 4.2, 4.8),
			},
		},
		Snow = {
			{
				Name = "Snow Bunny",
				Rarity = "Rare",
				Color = Color3.fromRGB(245, 250, 255),
				Accent = Color3.fromRGB(190, 225, 255),
				Scale = Vector3.new(2.3, 2.7, 2.8),
			},
			{
				Name = "Ice Penguin",
				Rarity = "Rare",
				Color = Color3.fromRGB(35, 50, 75),
				Accent = Color3.fromRGB(255, 185, 55),
				Scale = Vector3.new(2.4, 3.1, 2.3),
			},
			{
				Name = "Polar Bear",
				Rarity = "Epic",
				Color = Color3.fromRGB(235, 245, 255),
				Accent = Color3.fromRGB(120, 195, 245),
				Scale = Vector3.new(3.8, 3.6, 5.0),
			},
			{
				Name = "Frost Mammoth",
				Rarity = "Legendary",
				Color = Color3.fromRGB(145, 195, 235),
				Accent = Color3.fromRGB(245, 250, 255),
				Scale = Vector3.new(4.5, 4.8, 5.6),
			},
		},
		Swamp = {
			{
				Name = "Mud Turtle",
				Rarity = "Rare",
				Color = Color3.fromRGB(85, 120, 70),
				Accent = Color3.fromRGB(165, 130, 80),
				Scale = Vector3.new(2.8, 2.0, 3.3),
			},
			{
				Name = "Glow Firefly",
				Rarity = "Epic",
				Color = Color3.fromRGB(65, 75, 55),
				Accent = Color3.fromRGB(220, 255, 95),
				Scale = Vector3.new(2.2, 2.2, 2.8),
			},
			{
				Name = "Bog Gator",
				Rarity = "Legendary",
				Color = Color3.fromRGB(65, 115, 55),
				Accent = Color3.fromRGB(195, 235, 110),
				Scale = Vector3.new(3.2, 2.2, 5.6),
			},
			{
				Name = "Swamp Hydra",
				Rarity = "Mythic",
				Color = Color3.fromRGB(70, 145, 95),
				Accent = Color3.fromRGB(185, 95, 245),
				Scale = Vector3.new(4.2, 4.6, 5.0),
			},
		},
		Ocean = {
			{
				Name = "Coral Clown",
				Rarity = "Rare",
				Color = Color3.fromRGB(255, 120, 45),
				Accent = Color3.fromRGB(250, 250, 250),
				Scale = Vector3.new(2.4, 2.4, 3.0),
			},
			{
				Name = "Sea Turtle",
				Rarity = "Epic",
				Color = Color3.fromRGB(60, 175, 145),
				Accent = Color3.fromRGB(205, 235, 155),
				Scale = Vector3.new(3.4, 2.1, 3.9),
			},
			{
				Name = "Sky Dolphin",
				Rarity = "Legendary",
				Color = Color3.fromRGB(95, 195, 245),
				Accent = Color3.fromRGB(235, 250, 255),
				Scale = Vector3.new(2.8, 2.6, 5.2),
			},
			{
				Name = "Tide Shark",
				Rarity = "Mythic",
				Color = Color3.fromRGB(55, 115, 165),
				Accent = Color3.fromRGB(220, 240, 255),
				Scale = Vector3.new(3.4, 3.1, 6.0),
			},
		},
		DeepSea = {
			{
				Name = "Lantern Angler",
				Rarity = "Epic",
				Color = Color3.fromRGB(40, 65, 120),
				Accent = Color3.fromRGB(120, 255, 245),
				Scale = Vector3.new(3.0, 2.9, 3.8),
			},
			{
				Name = "Neon Jelly",
				Rarity = "Legendary",
				Color = Color3.fromRGB(165, 95, 255),
				Accent = Color3.fromRGB(85, 245, 255),
				Scale = Vector3.new(2.8, 3.8, 2.8),
			},
			{
				Name = "Abyss Squid",
				Rarity = "Mythic",
				Color = Color3.fromRGB(85, 35, 130),
				Accent = Color3.fromRGB(255, 85, 185),
				Scale = Vector3.new(3.2, 4.2, 4.6),
			},
			{
				Name = "Void Kraken",
				Rarity = "Secret",
				Color = Color3.fromRGB(25, 35, 85),
				Accent = Color3.fromRGB(60, 255, 215),
				Scale = Vector3.new(4.8, 4.8, 5.4),
			},
		},
		Dino = {
			{
				Name = "Pebble Stego",
				Rarity = "Epic",
				Color = Color3.fromRGB(115, 155, 80),
				Accent = Color3.fromRGB(225, 115, 60),
				Scale = Vector3.new(3.4, 3.3, 5.0),
			},
			{
				Name = "Swift Raptor",
				Rarity = "Legendary",
				Color = Color3.fromRGB(185, 95, 55),
				Accent = Color3.fromRGB(255, 210, 95),
				Scale = Vector3.new(2.8, 3.5, 4.8),
			},
			{
				Name = "Amber Trike",
				Rarity = "Mythic",
				Color = Color3.fromRGB(195, 130, 65),
				Accent = Color3.fromRGB(255, 235, 165),
				Scale = Vector3.new(4.0, 3.6, 5.2),
			},
			{
				Name = "King T-Rex",
				Rarity = "Ancient",
				Color = Color3.fromRGB(130, 55, 45),
				Accent = Color3.fromRGB(255, 195, 65),
				Scale = Vector3.new(4.5, 5.4, 6.2),
			},
		},
		Circus = {
			{
				Name = "Balloondog",
				Rarity = "Legendary",
				Color = Color3.fromRGB(255, 95, 145),
				Accent = Color3.fromRGB(255, 235, 120),
				Scale = Vector3.new(2.7, 2.9, 3.6),
			},
			{
				Name = "Juggle Chimp",
				Rarity = "Mythic",
				Color = Color3.fromRGB(150, 95, 55),
				Accent = Color3.fromRGB(235, 60, 60),
				Scale = Vector3.new(2.9, 3.4, 2.9),
			},
			{
				Name = "Ringmaster Tiger",
				Rarity = "Secret",
				Color = Color3.fromRGB(255, 145, 45),
				Accent = Color3.fromRGB(45, 35, 40),
				Scale = Vector3.new(3.5, 3.3, 4.8),
			},
			{
				Name = "Starlight Elephant",
				Rarity = "Divine",
				Color = Color3.fromRGB(195, 115, 255),
				Accent = Color3.fromRGB(255, 230, 95),
				Scale = Vector3.new(4.6, 4.6, 5.6),
			},
		},
		Spooky = {
			{
				Name = "Boo Cat",
				Rarity = "Mythic",
				Color = Color3.fromRGB(45, 35, 65),
				Accent = Color3.fromRGB(255, 165, 40),
				Scale = Vector3.new(2.6, 2.9, 3.4),
			},
			{
				Name = "Pumpkin Pup",
				Rarity = "Secret",
				Color = Color3.fromRGB(245, 120, 35),
				Accent = Color3.fromRGB(95, 235, 95),
				Scale = Vector3.new(2.9, 2.9, 3.3),
			},
			{
				Name = "Ghost Bat",
				Rarity = "Ancient",
				Color = Color3.fromRGB(215, 220, 255),
				Accent = Color3.fromRGB(145, 75, 255),
				Scale = Vector3.new(3.8, 2.8, 2.8),
			},
			{
				Name = "Reaper Wolf",
				Rarity = "Divine",
				Color = Color3.fromRGB(35, 25, 45),
				Accent = Color3.fromRGB(255, 75, 125),
				Scale = Vector3.new(3.8, 4.0, 5.2),
			},
		},
		Volcano = {
			{
				Name = "Ember Lizard",
				Rarity = "Mythic",
				Color = Color3.fromRGB(235, 85, 35),
				Accent = Color3.fromRGB(255, 220, 65),
				Scale = Vector3.new(3.0, 2.4, 4.2),
			},
			{
				Name = "Magma Beetle",
				Rarity = "Secret",
				Color = Color3.fromRGB(65, 40, 35),
				Accent = Color3.fromRGB(255, 110, 25),
				Scale = Vector3.new(3.4, 2.8, 3.9),
			},
			{
				Name = "Obsidian Ram",
				Rarity = "Ancient",
				Color = Color3.fromRGB(45, 40, 50),
				Accent = Color3.fromRGB(255, 145, 30),
				Scale = Vector3.new(3.6, 3.6, 4.6),
			},
			{
				Name = "Inferno Dragon",
				Rarity = "Ethereal",
				Color = Color3.fromRGB(205, 45, 25),
				Accent = Color3.fromRGB(255, 210, 55),
				Scale = Vector3.new(4.8, 5.0, 6.2),
			},
		},
		Sakura = {
			{
				Name = "Petal Koi",
				Rarity = "Secret",
				Color = Color3.fromRGB(255, 175, 205),
				Accent = Color3.fromRGB(255, 255, 255),
				Scale = Vector3.new(2.8, 2.6, 3.8),
			},
			{
				Name = "Shrine Shiba",
				Rarity = "Ancient",
				Color = Color3.fromRGB(240, 175, 110),
				Accent = Color3.fromRGB(255, 145, 195),
				Scale = Vector3.new(2.8, 3.0, 3.7),
			},
			{
				Name = "Blossom Crane",
				Rarity = "Divine",
				Color = Color3.fromRGB(255, 240, 245),
				Accent = Color3.fromRGB(255, 95, 155),
				Scale = Vector3.new(3.2, 4.6, 3.6),
			},
			{
				Name = "Spirit Kitsune",
				Rarity = "Ethereal",
				Color = Color3.fromRGB(255, 200, 225),
				Accent = Color3.fromRGB(255, 235, 110),
				Scale = Vector3.new(3.9, 4.1, 5.0),
			},
		},
		RobotCity = {
			{
				Name = "Byte Drone",
				Rarity = "Ancient",
				Color = Color3.fromRGB(165, 185, 205),
				Accent = Color3.fromRGB(0, 245, 255),
				Scale = Vector3.new(2.8, 2.8, 2.8),
			},
			{
				Name = "Cyber Hound",
				Rarity = "Divine",
				Color = Color3.fromRGB(70, 80, 105),
				Accent = Color3.fromRGB(255, 75, 215),
				Scale = Vector3.new(3.0, 3.2, 4.2),
			},
			{
				Name = "Laser Panther",
				Rarity = "Ethereal",
				Color = Color3.fromRGB(45, 55, 80),
				Accent = Color3.fromRGB(0, 255, 195),
				Scale = Vector3.new(3.5, 3.3, 4.8),
			},
			{
				Name = "Omega Mecha",
				Rarity = "Cosmic",
				Color = Color3.fromRGB(190, 205, 225),
				Accent = Color3.fromRGB(255, 205, 45),
				Scale = Vector3.new(4.8, 5.4, 4.8),
			},
		},
		Kingdom = {
			{
				Name = "Squire Pony",
				Rarity = "Divine",
				Color = Color3.fromRGB(245, 240, 230),
				Accent = Color3.fromRGB(225, 185, 70),
				Scale = Vector3.new(3.1, 3.6, 4.3),
			},
			{
				Name = "Crown Falcon",
				Rarity = "Ethereal",
				Color = Color3.fromRGB(195, 155, 80),
				Accent = Color3.fromRGB(255, 230, 95),
				Scale = Vector3.new(3.4, 3.8, 3.4),
			},
			{
				Name = "Emerald Griffin",
				Rarity = "Cosmic",
				Color = Color3.fromRGB(65, 205, 145),
				Accent = Color3.fromRGB(255, 220, 75),
				Scale = Vector3.new(4.2, 4.4, 5.4),
			},
			{
				Name = "Solar Phoenix",
				Rarity = "Eternal",
				Color = Color3.fromRGB(255, 185, 35),
				Accent = Color3.fromRGB(255, 245, 175),
				Scale = Vector3.new(4.6, 5.2, 5.2),
			},
		},
		Myth = {
			{
				Name = "Cloud Pegasus",
				Rarity = "Ethereal",
				Color = Color3.fromRGB(240, 245, 255),
				Accent = Color3.fromRGB(185, 150, 255),
				Scale = Vector3.new(3.6, 4.2, 5.0),
			},
			{
				Name = "Runic Cerberus",
				Rarity = "Cosmic",
				Color = Color3.fromRGB(115, 75, 195),
				Accent = Color3.fromRGB(95, 245, 255),
				Scale = Vector3.new(4.0, 4.0, 5.0),
			},
			{
				Name = "Star Unicorn",
				Rarity = "Eternal",
				Color = Color3.fromRGB(235, 195, 255),
				Accent = Color3.fromRGB(255, 240, 120),
				Scale = Vector3.new(3.8, 4.6, 5.2),
			},
			{
				Name = "Titan Leviathan",
				Rarity = "Ascended",
				Color = Color3.fromRGB(85, 205, 255),
				Accent = Color3.fromRGB(255, 225, 110),
				Scale = Vector3.new(5.2, 5.2, 6.6),
			},
		},
		AlienPlanet = {
			{
				Name = "Blob Scout",
				Rarity = "Cosmic",
				Color = Color3.fromRGB(115, 255, 105),
				Accent = Color3.fromRGB(185, 95, 255),
				Scale = Vector3.new(3.0, 2.8, 3.0),
			},
			{
				Name = "Astro Hopper",
				Rarity = "Eternal",
				Color = Color3.fromRGB(95, 225, 255),
				Accent = Color3.fromRGB(255, 95, 215),
				Scale = Vector3.new(3.4, 3.8, 3.8),
			},
			{
				Name = "Nebula Manta",
				Rarity = "Ascended",
				Color = Color3.fromRGB(145, 65, 255),
				Accent = Color3.fromRGB(115, 255, 215),
				Scale = Vector3.new(4.8, 2.8, 5.2),
			},
			{
				Name = "Infinite Overlord",
				Rarity = "Infinite",
				Color = Color3.fromRGB(255, 255, 255),
				Accent = Color3.fromRGB(120, 255, 195),
				Scale = Vector3.new(5.6, 5.8, 5.6),
			},
		},
	}

local SPAWN_WEIGHTS = { 48, 30, 16, 6 }
local SLOT_INCOME_MULT = { 1, 2.4, 5.8, 15 }

for _, zone in Zones.List do
	local specs = SPECS[zone.Id]
	local zoneAnimals: { Types.AnimalConfig } = {}
	local zoneBaseIncome = math.floor(2 * (4.2 ^ (zone.Order - 1)))

	for idx, spec in specs do
		local id = zone.Id .. "_" .. string.gsub(spec.Name, "%s+", "")
		local animal: Types.AnimalConfig = {
			Id = id,
			Name = spec.Name,
			ZoneId = zone.Id,
			Rarity = spec.Rarity,
			BaseIncome = math.max(1, math.floor(zoneBaseIncome * SLOT_INCOME_MULT[idx])),
			SpawnWeight = SPAWN_WEIGHTS[idx],
			BodyColor = spec.Color,
			AccentColor = spec.Accent,
			Scale = spec.Scale,
		}
		table.insert(Animals.List, animal)
		table.insert(zoneAnimals, animal)
		Animals.ById[id] = animal
	end

	Animals.ByZone[zone.Id] = zoneAnimals
end

function Animals.RollSpeciesForZone(zoneId: string, luckMultiplier: number): Types.AnimalConfig?
	local pool = Animals.ByZone[zoneId]
	if not pool or #pool == 0 then
		return nil
	end

	-- Higher luck mildly boosts the rarer slots inside the zone
	local totalWeight = 0
	local weights = table.create(#pool)
	local luckBias = math.clamp(math.log10(math.max(1, luckMultiplier)), 0, 4)

	for i, animal in pool do
		local boost = if i == 1 then 1 else 1 + (luckBias * (i - 1) * 0.45)
		local w = animal.SpawnWeight * boost
		weights[i] = w
		totalWeight += w
	end

	local roll = math.random() * totalWeight
	local acc = 0
	for i, w in weights do
		acc += w
		if roll <= acc then
			return pool[i]
		end
	end
	return pool[#pool]
end

return Animals
