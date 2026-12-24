--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local WorldBuilder = {}

local CORRIDOR_WIDTH = 50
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

-- World-space stud-sized BillboardGui so labels scale naturally with distance and NEVER overlap!
local function makeWorldLabel(
	parent: Instance,
	text: string,
	subText: string?,
	color: Color3,
	offsetY: number,
	studW: number,
	studH: number,
	maxDistance: number
)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(studW, studH)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = maxDistance
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = if subText then UDim2.fromScale(1, 0.6) else UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextStrokeTransparency = 0.25
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 22, 30)
	lbl.Parent = bb

	if subText then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.fromScale(1, 0.4)
		sub.Position = UDim2.fromScale(0, 0.6)
		sub.BackgroundTransparency = 1
		sub.Text = subText
		sub.TextColor3 = Color3.fromRGB(255, 255, 255)
		sub.TextScaled = true
		sub.Font = Enum.Font.GothamBold
		sub.TextStrokeTransparency = 0.3
		sub.TextStrokeColor3 = Color3.fromRGB(20, 22, 30)
		sub.Parent = bb
	end
end

-- Crisp SurfaceGui painted directly onto the -Z (player-facing) side of each Biome Arch Banner
local function makeArchSurfaceText(banner: BasePart, title: string, subtitle: string, titleColor: Color3)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front -- -Z faces toward the firing line deck!
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 32
	sg.LightInfluence = 0
	sg.Parent = banner

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.96, 0.58)
	lbl.Position = UDim2.fromScale(0.02, 0.04)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(title)
	lbl.TextColor3 = titleColor
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextStrokeTransparency = 0.15
	lbl.Parent = bg

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.fromScale(0.96, 0.34)
	sub.Position = UDim2.fromScale(0.02, 0.62)
	sub.BackgroundTransparency = 1
	sub.Text = subtitle
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.TextScaled = true
	sub.Font = Enum.Font.GothamBlack
	sub.TextStrokeTransparency = 0.25
	sub.Parent = bg
end

local function setupLighting()
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 2.85
	Lighting.ExposureCompensation = 0.08
	Lighting.Ambient = Color3.fromRGB(148, 144, 134)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 178, 212)
	Lighting.GlobalShadows = true

	for _, cls in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "SunRaysEffect" } do
		local old = Lighting:FindFirstChildOfClass(cls)
		if old then
			old:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.14
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(182, 224, 255)
	atmo.Decay = Color3.fromRGB(255, 232, 195)
	atmo.Glare = 0.15
	atmo.Haze = 0.55
	atmo.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.04
	cc.Contrast = 0.1
	cc.Saturation = 0.28
	cc.TintColor = Color3.fromRGB(255, 253, 246)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.22
	bloom.Size = 14
	bloom.Threshold = 1.15
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.5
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

local function addCloud(parent: Instance, pos: Vector3, scale: number)
	makePart({
		Name = "Cloud",
		Size = Vector3.new(26 * scale, 5 * scale, 16 * scale),
		Position = pos,
		Color = Color3.fromRGB(252, 253, 255),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.12,
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
	makePart({
		Name = "CloudPuff",
		Size = Vector3.new(16 * scale, 4.5 * scale, 12 * scale),
		Position = pos + Vector3.new(2 * scale, 3 * scale, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.12,
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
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
			local x = side * (halfW - 4.4)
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
	-- Bright expansive valley grass floor (NO empty void anywhere!)
	makePart({
		Name = "ValleyFloor",
		Size = Vector3.new(640, 4, Zones.TotalLength + 460),
		Position = Vector3.new(0, CORRIDOR_Y - 5.2, Zones.TotalLength * 0.5 - 40),
		Color = Color3.fromRGB(98, 165, 76),
		Material = Enum.Material.Grass,
		Parent = root,
	})

	-- Layered rolling green hillsides instead of harsh concrete bunker walls!
	local hillsFolder = Instance.new("Folder")
	hillsFolder.Name = "RollingHills"
	hillsFolder.Parent = root

	for _, side in { -1, 1 } do
		for i = 0, 9 do
			local z = -40 + i * 115
			local h = 16 + (i % 3) * 8 + math.abs((side + i) % 2) * 6
			makePart({
				Name = "HillBase",
				Size = Vector3.new(70, h, 108),
				Position = Vector3.new(side * (92 + (i % 2) * 14), CORRIDOR_Y + h * 0.5 - 3, z),
				Color = Color3.fromRGB(94, 152, 74),
				Material = Enum.Material.Grass,
				Parent = hillsFolder,
			})
			makePart({
				Name = "HillTop",
				Size = Vector3.new(44, h * 0.55, 76),
				Position = Vector3.new(side * (112 + (i % 2) * 10), CORRIDOR_Y + h + h * 0.2 - 4, z + 6),
				Color = Color3.fromRGB(116, 178, 86),
				Material = Enum.Material.Grass,
				Parent = hillsFolder,
			})
		end
	end

	-- Soft sky clouds scattered down the valley horizon
	for i = 1, 14 do
		local side = if i % 2 == 0 then 1 else -1
		addCloud(
			hillsFolder,
			Vector3.new(side * (42 + (i % 3) * 30), 68 + (i % 4) * 8, i * 75 - 40),
			0.9 + (i % 3) * 0.35
		)
	end

	-- Scenic sloped hill behind the ranch deck
	makePart({
		Name = "BackHillLow",
		Size = Vector3.new(300, 18, 52),
		Position = Vector3.new(0, CORRIDOR_Y + 6, -96),
		Color = Color3.fromRGB(96, 156, 74),
		Material = Enum.Material.Grass,
		Parent = hillsFolder,
	})
	makePart({
		Name = "BackHillHigh",
		Size = Vector3.new(220, 26, 40),
		Position = Vector3.new(-15, CORRIDOR_Y + 18, -118),
		Color = Color3.fromRGB(114, 175, 84),
		Material = Enum.Material.Grass,
		Parent = hillsFolder,
	})

	-- Main elevated Ranch Deck (grass plaza + stone cliff skirt)
	makePart({
		Name = "RanchCliff",
		Size = Vector3.new(136, 12, 92),
		Position = Vector3.new(0, DECK_Y - 6.2, -26),
		Color = Color3.fromRGB(142, 126, 106),
		Material = Enum.Material.Cobblestone,
		Parent = root,
	})
	makePart({
		Name = "RanchDeck",
		Size = Vector3.new(136, 0.8, 92),
		Position = Vector3.new(0, DECK_Y - 0.1, -26),
		Color = Color3.fromRGB(122, 188, 92),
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

	-- Spawn location facing STRAIGHT DOWN (+Z) the biome corridor!
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "RanchSpawn"
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(8, 1, 8)
	spawnLoc.CFrame = CFrame.lookAt(Vector3.new(0, DECK_Y + 0.6, 11), Vector3.new(0, DECK_Y + 0.6, 120))
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0 -- No distracting blue bubble forcefield on spawn!
	spawnLoc.Parent = root

	-- Lasso Shop Kiosk (center-left back plaza)
	local shopBase = Vector3.new(-15, DECK_Y, -34)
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
	makeWorldLabel(awning, "LASSO SHOP", "Gear & Codes", Color3.fromRGB(255, 240, 120), 2.8, 12, 3.4, 90)
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.ActionText = "Open Shop"
	shopPrompt.ObjectText = "Lasso Shop"
	shopPrompt.MaxActivationDistance = 14
	shopPrompt.HoldDuration = 0
	shopPrompt.Parent = awning

	-- Free Chest (center-right back plaza) on marble pedestal
	local chestPos = Vector3.new(14, DECK_Y, -34)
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
	makeWorldLabel(chest, "FREE CHEST", "Cash + 2x Boosts", Color3.fromRGB(255, 235, 95), 3.4, 11, 3.2, 90)
	local chestPrompt = Instance.new("ProximityPrompt")
	chestPrompt.ActionText = "Claim Free Chest"
	chestPrompt.ObjectText = "Bonus Reward"
	chestPrompt.MaxActivationDistance = 12
	chestPrompt.HoldDuration = 0
	chestPrompt.Parent = chest

	-- Warm decorative ranch trees framing the deck corners
	addTree(root, Vector3.new(-60, DECK_Y, -60), Color3.fromRGB(108, 72, 44), Color3.fromRGB(78, 155, 65), 8.5, false)
	addTree(root, Vector3.new(60, DECK_Y, -60), Color3.fromRGB(108, 72, 44), Color3.fromRGB(78, 155, 65), 9.5, false)
	addTree(root, Vector3.new(58, DECK_Y, 10), Color3.fromRGB(108, 72, 44), Color3.fromRGB(95, 170, 72), 7.5, false)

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
		local chestPrompt = existing:FindFirstChild("ChestPrompt", true) :: ProximityPrompt?
		local shopPrompt = existing:FindFirstChild("ShopPrompt", true) :: ProximityPrompt?
		if not chestPrompt then
			local chest = existing:FindFirstChild("FreeChest", true)
			chestPrompt = chest and chest:FindFirstChildWhichIsA("ProximityPrompt")
		end
		if not shopPrompt then
			local awning = existing:FindFirstChild("ShopAwning", true)
			shopPrompt = awning and awning:FindFirstChildWhichIsA("ProximityPrompt")
		end
		local corridor = existing:FindFirstChild("Corridor") :: Folder?
		local animals = existing:FindFirstChild("WildAnimals") :: Folder?
		local pens = existing:FindFirstChild("PlayerPens") :: Folder?
		local dummies = existing:FindFirstChild("TrainingDummies") :: Folder?
		if chestPrompt and shopPrompt and corridor and animals and pens and dummies then
			setupLighting()
			return {
				CorridorFolder = corridor,
				AnimalsFolder = animals,
				PensFolder = pens,
				DummiesFolder = dummies,
				ChestPrompt = chestPrompt,
				ShopPrompt = shopPrompt,
			}
		end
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

	-- 18-Biome Corridor + Props + Crisp SurfaceGui Archways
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

		for _, side in { -1, 1 } do
			makePart({
				Name = "Wall_" .. zone.Id .. "_" .. tostring(side),
				Size = Vector3.new(3.2, 12, zone.Length),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 + 1.6), CORRIDOR_Y + 5, centerZ),
				Color = zone.AccentColor,
				Material = Enum.Material.SmoothPlastic,
				Parent = corridorFolder,
			})
		end

		-- High clean biome archway so the corridor sightline stays wide open!
		local archZ = zone.StartZ + 0.5
		local archHeight = 20
		for _, side in { -1, 1 } do
			makePart({
				Name = "ArchPillar_" .. zone.Id,
				Size = Vector3.new(2.4, archHeight, 2.4),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 - 0.8), CORRIDOR_Y + archHeight * 0.5, archZ),
				Color = zone.AccentColor,
				Material = Enum.Material.Wood,
				Parent = corridorFolder,
			})
		end
		local banner = makePart({
			Name = "ArchBanner_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH - 1, 5.2, 1.8),
			Position = Vector3.new(0, CORRIDOR_Y + archHeight + 1.2, archZ),
			Color = zone.GroundColor,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = corridorFolder,
		})
		local reqText = if zone.RangeRequired == 0
			then "STARTER ZONE"
			else FormatNumber.Abbreviate(zone.RangeRequired) .. " RANGE"
		makeArchSurfaceText(banner, zone.Name, reqText, Color3.fromRGB(255, 240, 125))

		addBiomeProps(propsFolder, zone)
	end

	-- Portal end wall at Alien Planet
	makePart({
		Name = "EndWall",
		Size = Vector3.new(CORRIDOR_WIDTH + 6, 26, 4),
		Position = Vector3.new(0, 11, Zones.StartZ + Zones.TotalLength + 2),
		Color = Color3.fromRGB(45, 25, 85),
		Material = Enum.Material.Neon,
		Parent = corridorFolder,
	})

	-- Training Dummy Stands along right side of deck on a spacious sparring pad
	makePart({
		Name = "TrainingPad",
		Size = Vector3.new(30, 0.35, 58),
		Position = Vector3.new(44, DECK_Y + 0.3, -16),
		Color = Color3.fromRGB(210, 178, 124),
		Material = Enum.Material.Sand,
		Parent = root,
	})

	local startDummyX = 37
	local startDummyZ = 4
	for i, dummy in Dummies.List do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local pos = Vector3.new(startDummyX + col * 14, DECK_Y + 0.45, startDummyZ - row * 14)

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

		makePart({
			Name = "Arms",
			Size = Vector3.new(5.0, 0.9, 0.9),
			Position = pos + Vector3.new(0, 4.1, 0),
			Color = Color3.fromRGB(115, 80, 48),
			Material = Enum.Material.Wood,
			Parent = model,
		})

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
			then "+" .. FormatNumber.Abbreviate(dummy.RangePerHit) .. " Rng"
			else "+" .. FormatNumber.Abbreviate(dummy.RangePerHit) .. " | " .. FormatNumber.Cash(dummy.Price)
		makeWorldLabel(body, dummy.Name, subLabel, dummy.Color, 5.4, 9.5, 2.6, 55)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Train / Unlock"
		prompt.ObjectText = dummy.Name
		prompt.MaxActivationDistance = 12
		prompt.HoldDuration = 0
		prompt.Parent = body
	end

	-- 6 Personal Ranch Pens along left side of deck (blank signs until owned!)
	local penStartX = -38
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
		makeWorldLabel(signPost, "", "", Color3.fromRGB(255, 232, 155), 4.0, 11.5, 3.0, 65)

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
