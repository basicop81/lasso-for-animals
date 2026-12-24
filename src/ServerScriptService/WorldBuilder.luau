--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local WorldBuilder = {}

local CORRIDOR_WIDTH = 48
local DECK_Y = 8
local CORRIDOR_Y = 0

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function makeBillboard(
	parent: Instance,
	text: string,
	subText: string?,
	color: Color3,
	offsetY: number?,
	size: UDim2?,
	maxDistance: number?
)
	local bb = Instance.new("BillboardGui")
	bb.Size = size or UDim2.fromOffset(220, 56)
	bb.StudsOffset = Vector3.new(0, offsetY or 4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = maxDistance or 180
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = if subText then UDim2.fromScale(1, 0.58) else UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextStrokeTransparency = 0.2
	lbl.Parent = bb

	if subText then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.fromScale(1, 0.42)
		sub.Position = UDim2.fromScale(0, 0.58)
		sub.BackgroundTransparency = 1
		sub.Text = subText
		sub.TextColor3 = Color3.fromRGB(255, 255, 255)
		sub.TextScaled = true
		sub.Font = Enum.Font.GothamBold
		sub.TextStrokeTransparency = 0.3
		sub.Parent = bb
	end
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.4
	Lighting.ExposureCompensation = 0.1
	Lighting.Ambient = Color3.fromRGB(120, 128, 145)
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 145, 160)
	Lighting.GlobalShadows = true

	-- Remove old post-processing so rebuilds stay clean
	for _, cls in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "SunRaysEffect" } do
		local old = Lighting:FindFirstChildOfClass(cls)
		if old then
			old:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.24
	atmo.Offset = 0.15
	atmo.Color = Color3.fromRGB(195, 220, 255)
	atmo.Decay = Color3.fromRGB(255, 225, 175)
	atmo.Glare = 0.25
	atmo.Haze = 1.1
	atmo.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.03
	cc.Contrast = 0.08
	cc.Saturation = 0.18
	cc.TintColor = Color3.fromRGB(255, 252, 245)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.05
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.55
	sunRays.Parent = Lighting
end

local function addTree(
	parent: Instance,
	pos: Vector3,
	trunkColor: Color3,
	leafColor: Color3,
	height: number,
	wideTop: boolean?
)
	makePart({
		Name = "Trunk",
		Size = Vector3.new(1.8, height, 1.8),
		Position = pos + Vector3.new(0, height * 0.5, 0),
		Color = trunkColor,
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	if wideTop then
		makePart({
			Name = "Canopy",
			Size = Vector3.new(9, 2.2, 9),
			Position = pos + Vector3.new(0, height + 0.8, 0),
			Color = leafColor,
			Material = Enum.Material.Grass,
			Parent = parent,
		})
	else
		makePart({
			Name = "Canopy1",
			Size = Vector3.new(6.8, 4.2, 6.8),
			Position = pos + Vector3.new(0, height + 1.5, 0),
			Color = leafColor,
			Material = Enum.Material.Grass,
			Parent = parent,
		})
		makePart({
			Name = "Canopy2",
			Size = Vector3.new(4.4, 3.2, 4.4),
			Position = pos + Vector3.new(0, height + 4.4, 0),
			Color = leafColor,
			Material = Enum.Material.Grass,
			Parent = parent,
		})
	end
end

local function addCrystal(parent: Instance, pos: Vector3, color: Color3, height: number, neon: boolean?)
	makePart({
		Name = "Crystal",
		Size = Vector3.new(2.2, height, 2.2),
		CFrame = CFrame.new(pos + Vector3.new(0, height * 0.45, 0)) * CFrame.Angles(
			math.rad(math.random(-12, 12)),
			math.rad(math.random(0, 90)),
			math.rad(math.random(-12, 12))
		),
		Color = color,
		Material = if neon then Enum.Material.Neon else Enum.Material.Glass,
		Transparency = if neon then 0.05 else 0.25,
		Parent = parent,
	})
end

local function addBiomeProps(parent: Instance, zone: any)
	local halfW = CORRIDOR_WIDTH * 0.5
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			local z = zone.StartZ + 11 + i * 16
			local x = side * (halfW - 4.2)
			local basePos = Vector3.new(x, CORRIDOR_Y, z)

			if zone.Id == "Farm" then
				makePart({
					Name = "HayBale",
					Size = Vector3.new(4.2, 2.6, 3.2),
					Position = basePos + Vector3.new(0, 1.3, 0),
					Color = Color3.fromRGB(235, 195, 85),
					Material = Enum.Material.Grass,
					Parent = parent,
				})
				if i == 1 and side == 1 then
					makePart({
						Name = "FenceRail",
						Size = Vector3.new(1, 2.4, 18),
						Position = Vector3.new(halfW - 1.4, CORRIDOR_Y + 1.2, z),
						Color = Color3.fromRGB(190, 65, 55),
						Material = Enum.Material.Wood,
						Parent = parent,
					})
				end
			elseif zone.Id == "Forest" or zone.Id == "Jungle" then
				local leaf = if zone.Id == "Jungle" then Color3.fromRGB(35, 145, 55) else Color3.fromRGB(55, 130, 60)
				addTree(parent, basePos, Color3.fromRGB(100, 68, 42), leaf, 6.5 + i * 1.1, false)
			elseif zone.Id == "Savanna" then
				addTree(parent, basePos, Color3.fromRGB(115, 82, 48), Color3.fromRGB(130, 160, 60), 7.5, true)
			elseif zone.Id == "Desert" then
				makePart({
					Name = "CactusStem",
					Size = Vector3.new(1.8, 6.5, 1.8),
					Position = basePos + Vector3.new(0, 3.25, 0),
					Color = Color3.fromRGB(85, 165, 75),
					Material = Enum.Material.SmoothPlastic,
					Parent = parent,
				})
				makePart({
					Name = "CactusArm",
					Size = Vector3.new(3.6, 1.3, 1.3),
					Position = basePos + Vector3.new(0, 4.2, 0),
					Color = Color3.fromRGB(85, 165, 75),
					Material = Enum.Material.SmoothPlastic,
					Parent = parent,
				})
			elseif zone.Id == "Snow" then
				addTree(parent, basePos, Color3.fromRGB(95, 75, 65), Color3.fromRGB(235, 248, 255), 6.2, false)
				addCrystal(parent, basePos + Vector3.new(-side * 2, 0, 5), Color3.fromRGB(135, 225, 255), 5.5, false)
			elseif zone.Id == "Swamp" then
				addTree(parent, basePos, Color3.fromRGB(68, 72, 48), Color3.fromRGB(85, 120, 60), 5.5, true)
				makePart({
					Name = "FireflyOrb",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(1.1, 1.1, 1.1),
					Position = basePos + Vector3.new(-side * 2, 4.5 + i, 0),
					Color = Color3.fromRGB(220, 255, 95),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
			elseif zone.Id == "Ocean" or zone.Id == "DeepSea" then
				local col = if zone.Id == "DeepSea" then Color3.fromRGB(50, 245, 230) else Color3.fromRGB(255, 125, 155)
				addCrystal(parent, basePos, col, 6.2, zone.Id == "DeepSea")
				makePart({
					Name = "Bubble",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(1.8, 1.8, 1.8),
					Position = basePos + Vector3.new(0, 7 + i * 1.4, 0),
					Color = Color3.fromRGB(165, 235, 255),
					Material = Enum.Material.Glass,
					Transparency = 0.4,
					CanCollide = false,
					Parent = parent,
				})
			elseif zone.Id == "Dino" then
				addCrystal(parent, basePos, Color3.fromRGB(245, 175, 55), 5.8, false)
				addTree(
					parent,
					basePos + Vector3.new(0, 0, 5),
					Color3.fromRGB(115, 78, 52),
					Color3.fromRGB(85, 165, 70),
					8.2,
					true
				)
			elseif zone.Id == "Circus" then
				makePart({
					Name = "CircusPole",
					Size = Vector3.new(1.6, 10, 1.6),
					Position = basePos + Vector3.new(0, 5, 0),
					Color = if i % 2 == 0 then Color3.fromRGB(255, 75, 95) else Color3.fromRGB(255, 235, 95),
					Material = Enum.Material.SmoothPlastic,
					Parent = parent,
				})
				makePart({
					Name = "Lamp",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(2, 2, 2),
					Position = basePos + Vector3.new(0, 10.6, 0),
					Color = Color3.fromRGB(255, 240, 150),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
			elseif zone.Id == "Spooky" then
				makePart({
					Name = "Pumpkin",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(2.8, 2.4, 2.8),
					Position = basePos + Vector3.new(0, 1.2, 0),
					Color = Color3.fromRGB(245, 125, 30),
					Material = Enum.Material.Neon,
					Parent = parent,
				})
				addCrystal(parent, basePos + Vector3.new(0, 0, 4), Color3.fromRGB(185, 95, 255), 6.2, true)
			elseif zone.Id == "Volcano" then
				addCrystal(parent, basePos, Color3.fromRGB(255, 90, 25), 7.4, true)
				makePart({
					Name = "BasaltRock",
					Size = Vector3.new(4, 3.5, 4),
					Position = basePos + Vector3.new(0, 1.75, 4),
					Color = Color3.fromRGB(45, 38, 38),
					Material = Enum.Material.Basalt,
					Parent = parent,
				})
			elseif zone.Id == "Sakura" then
				addTree(parent, basePos, Color3.fromRGB(95, 65, 55), Color3.fromRGB(255, 175, 210), 6.8, false)
			elseif zone.Id == "RobotCity" then
				makePart({
					Name = "NeonTower",
					Size = Vector3.new(3.4, 11 + i * 2, 3.4),
					Position = basePos + Vector3.new(0, (11 + i * 2) * 0.5, 0),
					Color = Color3.fromRGB(45, 55, 78),
					Material = Enum.Material.Metal,
					Parent = parent,
				})
				makePart({
					Name = "TowerTrim",
					Size = Vector3.new(3.7, 0.7, 3.7),
					Position = basePos + Vector3.new(0, 10 + i * 2, 0),
					Color = Color3.fromRGB(0, 245, 255),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
			elseif zone.Id == "Kingdom" then
				makePart({
					Name = "CastleTurret",
					Size = Vector3.new(4, 10, 4),
					Position = basePos + Vector3.new(0, 5, 0),
					Color = Color3.fromRGB(235, 232, 222),
					Material = Enum.Material.Marble,
					Parent = parent,
				})
				makePart({
					Name = "GoldCrown",
					Size = Vector3.new(4.4, 1.2, 4.4),
					Position = basePos + Vector3.new(0, 10.5, 0),
					Color = Color3.fromRGB(255, 215, 65),
					Material = Enum.Material.Metal,
					Parent = parent,
				})
			elseif zone.Id == "Myth" then
				makePart({
					Name = "MarbleColumn",
					Size = Vector3.new(2.2, 11.5, 2.2),
					Position = basePos + Vector3.new(0, 5.75, 0),
					Color = Color3.fromRGB(245, 240, 255),
					Material = Enum.Material.Marble,
					Parent = parent,
				})
				makePart({
					Name = "HaloOrb",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(2, 2, 2),
					Position = basePos + Vector3.new(0, 12.6, 0),
					Color = Color3.fromRGB(255, 235, 120),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
			elseif zone.Id == "AlienPlanet" then
				addCrystal(parent, basePos, Color3.fromRGB(115, 255, 95), 8.2, true)
				makePart({
					Name = "AlienRing",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.6, 5.4, 5.4),
					CFrame = CFrame.new(basePos + Vector3.new(0, 9.5, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
					Color = Color3.fromRGB(185, 95, 255),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = parent,
				})
			end
		end
	end
end

local function buildRanchDeckProps(root: Folder): (ProximityPrompt, ProximityPrompt)
	-- Outer horizon ground plane so there is NEVER an empty void
	makePart({
		Name = "ValleyFloor",
		Size = Vector3.new(420, 4, Zones.TotalLength + 340),
		Position = Vector3.new(0, CORRIDOR_Y - 5.5, Zones.TotalLength * 0.5 - 40),
		Color = Color3.fromRGB(92, 148, 72),
		Material = Enum.Material.Grass,
		Parent = root,
	})

	-- Distant canyon ridges flanking the whole valley
	for _, side in { -1, 1 } do
		makePart({
			Name = "OuterRidge_" .. tostring(side),
			Size = Vector3.new(65, 42, Zones.TotalLength + 260),
			Position = Vector3.new(side * 95, CORRIDOR_Y + 14, Zones.TotalLength * 0.5),
			Color = Color3.fromRGB(130, 122, 108),
			Material = Enum.Material.Rock,
			Parent = root,
		})
	end

	-- Back hill behind ranch deck
	makePart({
		Name = "BackMountain",
		Size = Vector3.new(260, 48, 55),
		Position = Vector3.new(0, CORRIDOR_Y + 18, -98),
		Color = Color3.fromRGB(115, 140, 88),
		Material = Enum.Material.Grass,
		Parent = root,
	})

	-- Main elevated Ranch Deck (grass plaza + stone cliff skirt)
	makePart({
		Name = "RanchCliff",
		Size = Vector3.new(118, 12, 92),
		Position = Vector3.new(0, DECK_Y - 6.2, -26),
		Color = Color3.fromRGB(132, 120, 104),
		Material = Enum.Material.Cobblestone,
		Parent = root,
	})
	makePart({
		Name = "RanchDeck",
		Size = Vector3.new(118, 0.8, 92),
		Position = Vector3.new(0, DECK_Y - 0.1, -26),
		Color = Color3.fromRGB(122, 185, 92),
		Material = Enum.Material.Grass,
		Parent = root,
	})

	-- Wooden walkway connecting plaza to firing line
	makePart({
		Name = "CenterWalkway",
		Size = Vector3.new(18, 0.25, 42),
		Position = Vector3.new(0, DECK_Y + 0.35, -8),
		Color = Color3.fromRGB(168, 118, 68),
		Material = Enum.Material.WoodPlanks,
		Parent = root,
	})

	-- Wooden firing line platform overlooking the corridor
	makePart({
		Name = "FiringLineDeck",
		Size = Vector3.new(54, 0.8, 13),
		Position = Vector3.new(0, DECK_Y + 0.35, 13),
		Color = Color3.fromRGB(168, 118, 68),
		Material = Enum.Material.WoodPlanks,
		Parent = root,
	})
	-- Timber cliff supports under firing line
	for _, x in { -22, -8, 8, 22 } do
		makePart({
			Name = "DeckSupport",
			Size = Vector3.new(2, 10, 2),
			Position = Vector3.new(x, DECK_Y - 4.5, 18.2),
			Color = Color3.fromRGB(110, 74, 44),
			Material = Enum.Material.Wood,
			Parent = root,
		})
	end
	-- Side guardrails (leave center open so throwing sightline is spotless)
	for _, side in { -1, 1 } do
		makePart({
			Name = "DeckRail",
			Size = Vector3.new(0.8, 3, 12.5),
			Position = Vector3.new(side * 26.6, DECK_Y + 2, 13),
			Color = Color3.fromRGB(130, 88, 52),
			Material = Enum.Material.Wood,
			Parent = root,
		})
	end

	-- Glowing ledge line
	makePart({
		Name = "ThrowLine",
		Size = Vector3.new(52, 0.28, 0.9),
		Position = Vector3.new(0, DECK_Y + 0.82, 19.1),
		Color = Color3.fromRGB(255, 220, 85),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = root,
	})

	-- Spawn location right behind firing line
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "RanchSpawn"
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(10, 1, 10)
	spawnLoc.Position = Vector3.new(0, DECK_Y + 0.6, 2)
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Neutral = true
	spawnLoc.Parent = root

	-- Lasso Shop Kiosk (center-left back plaza)
	local shopBase = Vector3.new(-14, DECK_Y, -34)
	makePart({
		Name = "ShopCounter",
		Size = Vector3.new(12, 3.4, 5),
		Position = shopBase + Vector3.new(0, 1.7, 0),
		Color = Color3.fromRGB(155, 102, 58),
		Material = Enum.Material.WoodPlanks,
		Parent = root,
	})
	for _, px in { -5.4, 5.4 } do
		makePart({
			Name = "ShopPost",
			Size = Vector3.new(0.9, 8.5, 0.9),
			Position = shopBase + Vector3.new(px, 4.25, -1.8),
			Color = Color3.fromRGB(115, 76, 44),
			Material = Enum.Material.Wood,
			Parent = root,
		})
	end
	local awning = makePart({
		Name = "ShopAwning",
		Size = Vector3.new(13.5, 1.2, 6.8),
		CFrame = CFrame.new(shopBase + Vector3.new(0, 8.4, -0.3)) * CFrame.Angles(math.rad(10), 0, 0),
		Color = Color3.fromRGB(220, 72, 65),
		Material = Enum.Material.Fabric,
		Parent = root,
	})
	makeBillboard(
		awning,
		"LASSO SHOP",
		"Upgrades, Pens & Codes!",
		Color3.fromRGB(255, 240, 120),
		3.6,
		UDim2.fromOffset(220, 52),
		140
	)
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.ActionText = "Open Shop"
	shopPrompt.ObjectText = "Lasso Shop"
	shopPrompt.MaxActivationDistance = 14
	shopPrompt.HoldDuration = 0
	shopPrompt.Parent = awning

	-- Free Daily/Group Chest (center-right back plaza) on stone pedestal
	local chestPos = Vector3.new(12, DECK_Y, -34)
	makePart({
		Name = "ChestPedestal",
		Size = Vector3.new(8, 1, 7),
		Position = chestPos + Vector3.new(0, 0.5, 0),
		Color = Color3.fromRGB(145, 145, 155),
		Material = Enum.Material.Marble,
		Parent = root,
	})
	local chest = makePart({
		Name = "FreeChest",
		Size = Vector3.new(4.8, 2.8, 3.2),
		Position = chestPos + Vector3.new(0, 2.4, 0),
		Color = Color3.fromRGB(165, 95, 40),
		Material = Enum.Material.Wood,
		Parent = root,
	})
	makePart({
		Name = "ChestTrim",
		Size = Vector3.new(5.0, 0.6, 3.4),
		Position = chestPos + Vector3.new(0, 3.5, 0),
		Color = Color3.fromRGB(255, 205, 55),
		Material = Enum.Material.Metal,
		Parent = root,
	})
	makePart({
		Name = "ChestClasp",
		Size = Vector3.new(0.9, 1.0, 0.4),
		Position = chestPos + Vector3.new(0, 2.8, 1.65),
		Color = Color3.fromRGB(255, 230, 95),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = root,
	})
	makeBillboard(
		chest,
		"FREE CHEST",
		"Bonus Cash + 2x Boosts!",
		Color3.fromRGB(255, 235, 95),
		4.0,
		UDim2.fromOffset(220, 52),
		140
	)
	local chestPrompt = Instance.new("ProximityPrompt")
	chestPrompt.ActionText = "Claim Free Chest"
	chestPrompt.ObjectText = "Bonus Reward"
	chestPrompt.MaxActivationDistance = 12
	chestPrompt.HoldDuration = 0
	chestPrompt.Parent = chest

	-- Warm decorative ranch trees framing the deck corners
	addTree(root, Vector3.new(-52, DECK_Y, -62), Color3.fromRGB(108, 72, 44), Color3.fromRGB(78, 155, 65), 8, false)
	addTree(root, Vector3.new(52, DECK_Y, -62), Color3.fromRGB(108, 72, 44), Color3.fromRGB(78, 155, 65), 9, false)
	addTree(root, Vector3.new(50, DECK_Y, 12), Color3.fromRGB(108, 72, 44), Color3.fromRGB(95, 170, 72), 7.5, false)

	return chestPrompt, shopPrompt
end

function WorldBuilder.Build(): {
	CorridorFolder: Folder,
	AnimalsFolder: Folder,
	PensFolder: Folder,
	DummiesFolder: Folder,
	ChestPrompt: ProximityPrompt,
	ShopPrompt: ProximityPrompt,
}
	local existing = workspace:FindFirstChild("LassoWorld")
	if existing then
		existing:Destroy()
	end

	setupLighting()

	local root = Instance.new("Folder")
	root.Name = "LassoWorld"
	root.Parent = workspace

	local corridorFolder = Instance.new("Folder")
	corridorFolder.Name = "Corridor"
	corridorFolder.Parent = root

	local propsFolder = Instance.new("Folder")
	propsFolder.Name = "BiomeProps"
	propsFolder.Parent = root

	local animalsFolder = Instance.new("Folder")
	animalsFolder.Name = "WildAnimals"
	animalsFolder.Parent = root

	local pensFolder = Instance.new("Folder")
	pensFolder.Name = "PlayerPens"
	pensFolder.Parent = root

	local dummiesFolder = Instance.new("Folder")
	dummiesFolder.Name = "TrainingDummies"
	dummiesFolder.Parent = root

	local chestPrompt, shopPrompt = buildRanchDeckProps(root)

	-- 18-Biome Corridor + Props + Range Gate Thresholds
	for _, zone in Zones.List do
		local centerZ = zone.StartZ + zone.Length * 0.5
		local floorPart = makePart({
			Name = "Zone_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH, 2, zone.Length),
			Position = Vector3.new(0, CORRIDOR_Y - 1, centerZ),
			Color = zone.GroundColor,
			Material = if zone.Id == "Snow"
					or zone.Id == "Ocean"
					or zone.Id == "DeepSea"
				then Enum.Material.SmoothPlastic
				else Enum.Material.Grass,
			Parent = corridorFolder,
		})
		floorPart:SetAttribute("ZoneId", zone.Id)

		-- Subtle glowing floor border strip marking the biome gate
		if zone.RangeRequired > 0 then
			makePart({
				Name = "GateLine_" .. zone.Id,
				Size = Vector3.new(CORRIDOR_WIDTH - 2, 0.16, 0.9),
				Position = Vector3.new(0, CORRIDOR_Y + 0.08, zone.StartZ + 0.5),
				Color = zone.TrailColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = corridorFolder,
			})
		end

		-- Side canyon walls framing the corridor
		for _, side in { -1, 1 } do
			makePart({
				Name = "Wall_" .. zone.Id .. "_" .. tostring(side),
				Size = Vector3.new(3.5, 16, zone.Length),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 + 1.75), CORRIDOR_Y + 6.5, centerZ),
				Color = zone.AccentColor,
				Material = Enum.Material.SmoothPlastic,
				Parent = corridorFolder,
			})
		end

		-- Biome entrance arch / sign
		local archZ = zone.StartZ + 0.5
		for _, side in { -1, 1 } do
			makePart({
				Name = "ArchPillar_" .. zone.Id,
				Size = Vector3.new(2.2, 17, 2.2),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 - 0.8), CORRIDOR_Y + 8.5, archZ),
				Color = zone.AccentColor,
				Material = Enum.Material.Wood,
				Parent = corridorFolder,
			})
		end
		local banner = makePart({
			Name = "ArchBanner_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH, 3.4, 1.8),
			Position = Vector3.new(0, CORRIDOR_Y + 16.5, archZ),
			Color = zone.GroundColor,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = corridorFolder,
		})
		local reqText = if zone.RangeRequired == 0
			then "Starter Zone"
			else FormatNumber.Abbreviate(zone.RangeRequired) .. " Range"
		makeBillboard(banner, zone.Name, reqText, Color3.fromRGB(255, 245, 175), 0, UDim2.fromOffset(270, 74), 260)

		-- Themed biome edge props (center lane left open for clean lasso aiming)
		addBiomeProps(propsFolder, zone)
	end

	-- Portal-like end wall at Alien Planet
	makePart({
		Name = "EndWall",
		Size = Vector3.new(CORRIDOR_WIDTH + 6, 26, 4),
		Position = Vector3.new(0, 11, Zones.StartZ + Zones.TotalLength + 2),
		Color = Color3.fromRGB(45, 25, 85),
		Material = Enum.Material.Neon,
		Parent = corridorFolder,
	})

	-- Training Dummy Stands along right side of deck on a sparring pad
	makePart({
		Name = "TrainingPad",
		Size = Vector3.new(26, 0.35, 52),
		Position = Vector3.new(36, DECK_Y + 0.3, -16),
		Color = Color3.fromRGB(205, 172, 120),
		Material = Enum.Material.Sand,
		Parent = root,
	})

	local startDummyX = 30
	local startDummyZ = 2
	for i, dummy in Dummies.List do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local pos = Vector3.new(startDummyX + col * 11.5, DECK_Y + 0.45, startDummyZ - row * 12)

		local model = Instance.new("Model")
		model.Name = "Dummy_" .. dummy.Id
		model:SetAttribute("DummyId", dummy.Id)
		model.Parent = dummiesFolder

		makePart({
			Name = "Base",
			Size = Vector3.new(5.8, 0.9, 5.8),
			Position = pos + Vector3.new(0, 0.45, 0),
			Color = Color3.fromRGB(85, 70, 55),
			Material = Enum.Material.Wood,
			Parent = model,
		})

		local body = makePart({
			Name = "Body",
			Size = Vector3.new(2.8, 4.4, 2.8),
			Position = pos + Vector3.new(0, 3.1, 0),
			Color = dummy.Color,
			Material = if dummy.Order >= 6 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			Parent = model,
		})
		model.PrimaryPart = body

		-- Arms crossbar
		makePart({
			Name = "Arms",
			Size = Vector3.new(5.0, 0.9, 0.9),
			Position = pos + Vector3.new(0, 4.1, 0),
			Color = Color3.fromRGB(115, 80, 48),
			Material = Enum.Material.Wood,
			Parent = model,
		})

		-- Bullseye head
		makePart({
			Name = "Head",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.4, 2.4, 2.4),
			Position = pos + Vector3.new(0, 6.4, 0),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})

		local subLabel = if dummy.Price == 0
			then "+" .. FormatNumber.Abbreviate(dummy.RangePerHit) .. " Range"
			else "+" .. FormatNumber.Abbreviate(dummy.RangePerHit) .. " Rng | " .. FormatNumber.Cash(dummy.Price)
		makeBillboard(body, dummy.Name, subLabel, dummy.Color, 5.3, UDim2.fromOffset(210, 52), 110)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Train / Unlock"
		prompt.ObjectText = dummy.Name
		prompt.MaxActivationDistance = 12
		prompt.HoldDuration = 0
		prompt.Parent = body
	end

	-- 6 Personal Ranch Pens along the left side of the deck
	local penStartX = -32
	local penStartZ = 0
	for slot = 1, 6 do
		local col = (slot - 1) % 2
		local row = math.floor((slot - 1) / 2)
		local center = Vector3.new(penStartX - col * 20, DECK_Y + 0.3, penStartZ - row * 19)

		local penModel = Instance.new("Model")
		penModel.Name = "Pen_" .. tostring(slot)
		penModel:SetAttribute("PenIndex", slot)
		penModel:SetAttribute("OwnerUserId", 0)
		penModel.Parent = pensFolder

		local floor = makePart({
			Name = "Floor",
			Size = Vector3.new(16.5, 0.45, 15.5),
			Position = center + Vector3.new(0, 0.22, 0),
			Color = Color3.fromRGB(165, 130, 82),
			Material = Enum.Material.Ground,
			Parent = penModel,
		})
		penModel.PrimaryPart = floor

		local fColor = Color3.fromRGB(145, 95, 50)
		for _, pz in { -7.6, 7.6 } do
			makePart({
				Size = Vector3.new(16.5, 0.5, 0.5),
				Position = center + Vector3.new(0, 2.2, pz),
				Color = fColor,
				Material = Enum.Material.Wood,
				Parent = penModel,
			})
			makePart({
				Size = Vector3.new(16.5, 0.5, 0.5),
				Position = center + Vector3.new(0, 1.1, pz),
				Color = fColor,
				Material = Enum.Material.Wood,
				Parent = penModel,
			})
		end
		for _, px in { -8.1, 8.1 } do
			makePart({
				Size = Vector3.new(0.5, 0.5, 15.5),
				Position = center + Vector3.new(px, 2.2, 0),
				Color = fColor,
				Material = Enum.Material.Wood,
				Parent = penModel,
			})
			makePart({
				Size = Vector3.new(0.5, 0.5, 15.5),
				Position = center + Vector3.new(px, 1.1, 0),
				Color = fColor,
				Material = Enum.Material.Wood,
				Parent = penModel,
			})
		end
		-- Corner fence posts
		for _, px in { -8.1, 8.1 } do
			for _, pz in { -7.6, 7.6 } do
				makePart({
					Size = Vector3.new(1.1, 3.2, 1.1),
					Position = center + Vector3.new(px, 1.6, pz),
					Color = Color3.fromRGB(115, 75, 40),
					Material = Enum.Material.Wood,
					Parent = penModel,
				})
			end
		end

		local signPost = makePart({
			Name = "Sign",
			Size = Vector3.new(1.1, 5.6, 1.1),
			Position = center + Vector3.new(7.8, 2.8, 7.6),
			Color = Color3.fromRGB(110, 72, 40),
			Material = Enum.Material.Wood,
			Parent = penModel,
		})
		makeBillboard(
			signPost,
			"Empty Pen",
			"Auto-assigned on join",
			Color3.fromRGB(255, 232, 155),
			3.9,
			UDim2.fromOffset(195, 48),
			110
		)

		local displayFolder = Instance.new("Folder")
		displayFolder.Name = "DisplayAnimals"
		displayFolder.Parent = penModel
	end

	return {
		CorridorFolder = corridorFolder,
		AnimalsFolder = animalsFolder,
		PensFolder = pensFolder,
		DummiesFolder = dummiesFolder,
		ChestPrompt = chestPrompt,
		ShopPrompt = shopPrompt,
	}
end

return WorldBuilder
