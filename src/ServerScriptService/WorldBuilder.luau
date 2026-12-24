--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local WorldBuilder = {}

local CORRIDOR_WIDTH = 54
local DECK_Y = 8
local CORRIDOR_Y = 0

-- Exact vibrant Snipe For Animals palette
local GRASS_LIGHT = Color3.fromRGB(78, 224, 34)
local GRASS_DARK = Color3.fromRGB(48, 188, 24)
local GRASS_SHADOW = Color3.fromRGB(32, 138, 16) -- Baked AO crease under overhangs
local DIRT_COLORS = {
	Color3.fromRGB(118, 82, 48),
	Color3.fromRGB(96, 66, 38),
	Color3.fromRGB(134, 96, 56),
}
local DIRT_AO = Color3.fromRGB(64, 44, 24) -- Baked AO strip at base of cliff & under turf lip
local TRUNK_BROWN = Color3.fromRGB(112, 68, 34)
local LEAF_BRIGHT = Color3.fromRGB(76, 224, 40)
local LEAF_DEEP = Color3.fromRGB(44, 174, 28)
local SAKURA_LIGHT = Color3.fromRGB(246, 126, 198)
local SAKURA_DEEP = Color3.fromRGB(204, 72, 152)

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.LeftSurface = Enum.SurfaceType.Smooth
	p.RightSurface = Enum.SurfaceType.Smooth
	p.FrontSurface = Enum.SurfaceType.Smooth
	p.BackSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function makeStudBlock(props: { [string]: any }): Part
	local p = makePart(props)
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.FrontSurface = Enum.SurfaceType.Studs
	p.BackSurface = Enum.SurfaceType.Studs
	p.LeftSurface = Enum.SurfaceType.Studs
	p.RightSurface = Enum.SurfaceType.Studs
	return p
end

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
	lbl.TextStrokeTransparency = 0.15
	lbl.TextStrokeColor3 = Color3.fromRGB(16, 18, 24)
	lbl.Parent = bb

	if subText then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.fromScale(1, 0.4)
		sub.Position = UDim2.fromScale(0, 0.6)
		sub.BackgroundTransparency = 1
		sub.Text = subText
		sub.TextColor3 = Color3.new(1, 1, 1)
		sub.TextScaled = true
		sub.Font = Enum.Font.GothamBlack
		sub.TextStrokeTransparency = 0.2
		sub.TextStrokeColor3 = Color3.fromRGB(16, 18, 24)
		sub.Parent = bb
	end
end

local function makeArchSurfaceText(banner: BasePart, title: string, subtitle: string, titleColor: Color3)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 32
	sg.LightInfluence = 0
	sg.Parent = banner

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	bg.BackgroundTransparency = 0.18
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = titleColor
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.96, 0.56)
	lbl.Position = UDim2.fromScale(0.02, 0.06)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(title)
	lbl.TextColor3 = titleColor
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextStrokeTransparency = 0.1
	lbl.Parent = bg

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.fromScale(0.96, 0.32)
	sub.Position = UDim2.fromScale(0.02, 0.62)
	sub.BackgroundTransparency = 1
	sub.Text = subtitle
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.TextScaled = true
	sub.Font = Enum.Font.GothamBlack
	sub.TextStrokeTransparency = 0.2
	sub.Parent = bg
end

-- High-contrast daylight, cool-vs-warm split shadows (simulated AO!), Bloom, SunRays, Atmosphere, DoF
function WorldBuilder.SetupLighting()
	Lighting.ClockTime = 11.4 -- Crisp angled sun so one canyon wall lights up while the other drops into cool blue shadow!
	Lighting.GeographicLatitude = 32
	Lighting.Brightness = 3.2
	Lighting.ExposureCompensation = 0.08
	Lighting.ShadowSoftness = 0.25
	Lighting.EnvironmentDiffuseScale = 0.75
	Lighting.EnvironmentSpecularScale = 0.65
	Lighting.Ambient = Color3.fromRGB(92, 96, 108) -- Much richer shadow contrast than washed-out 148!
	Lighting.OutdoorAmbient = Color3.fromRGB(96, 134, 182) -- Cool sky-blue ambient bounce in shadowed cliff crevices
	Lighting.GlobalShadows = true

	for _, cls in { "Atmosphere", "ColorCorrectionEffect", "BloomEffect", "SunRaysEffect", "DepthOfFieldEffect", "Sky" } do
		local old = Lighting:FindFirstChildOfClass(cls)
		if old then
			old:Destroy()
		end
	end

	-- Rich vibrant blue skybox
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 18
	sky.MoonAngularSize = 8
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting

	-- Aerial perspective fading smoothly down the 18-biome canyon
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.16
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(142, 206, 255)
	atmo.Decay = Color3.fromRGB(255, 232, 192)
	atmo.Glare = 0.22
	atmo.Haze = 0.75
	atmo.Parent = Lighting

	-- Punchy crisp candy-saturated grading
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.02
	cc.Contrast = 0.14
	cc.Saturation = 0.34
	cc.TintColor = Color3.fromRGB(255, 252, 244)
	cc.Parent = Lighting

	-- Glowing halos on throw line, fiery dummies, chest, and mutated pets
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.32
	bloom.Size = 18
	bloom.Threshold = 0.98
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.12
	sunRays.Spread = 0.45
	sunRays.Parent = Lighting

	-- Very subtle distant softness without blurring wild animals in the aiming corridor
	local dof = Instance.new("DepthOfFieldEffect")
	dof.FarIntensity = 0.08
	dof.FocusDistance = 140
	dof.InFocusRadius = 260
	dof.NearIntensity = 0
	dof.Parent = Lighting
end

-- Chunky stylized voxel tree matching the reference screenshot!
local function addVoxelTree(parent: Instance, pos: Vector3, isSakura: boolean, scale: number)
	local trunkH = 10 * scale
	makeStudBlock({
		Name = "Trunk",
		Size = Vector3.new(2.6 * scale, trunkH, 2.6 * scale),
		Position = pos + Vector3.new(0, trunkH * 0.5, 0),
		Color = TRUNK_BROWN,
		Parent = parent,
	})
	-- Subtle roots/branches for organic silhouette
	for _, side in { -1, 1 } do
		makeStudBlock({
			Name = "Branch",
			Size = Vector3.new(3.2 * scale, 1.8 * scale, 1.8 * scale),
			CFrame = CFrame.new(pos + Vector3.new(side * 2.2 * scale, trunkH * 0.68, 0))
				* CFrame.Angles(0, 0, side * math.rad(28)),
			Color = TRUNK_BROWN,
			Parent = parent,
		})
	end

	local c1 = if isSakura then SAKURA_LIGHT else LEAF_BRIGHT
	local c2 = if isSakura then SAKURA_DEEP else LEAF_DEEP

	makeStudBlock({
		Name = "LeafBase",
		Size = Vector3.new(11 * scale, 3.6 * scale, 11 * scale),
		Position = pos + Vector3.new(0, trunkH + 1.2 * scale, 0),
		Color = c2,
		Parent = parent,
	})
	makeStudBlock({
		Name = "LeafMid",
		Size = Vector3.new(8.2 * scale, 3.6 * scale, 8.2 * scale),
		Position = pos + Vector3.new(0.6 * scale, trunkH + 4.4 * scale, -0.4 * scale),
		Color = c1,
		Parent = parent,
	})
	makeStudBlock({
		Name = "LeafTop",
		Size = Vector3.new(4.8 * scale, 2.8 * scale, 4.8 * scale),
		Position = pos + Vector3.new(-0.3 * scale, trunkH + 7.2 * scale, 0.3 * scale),
		Color = c1,
		Parent = parent,
	})
end

local function addCloud(parent: Instance, pos: Vector3, scale: number)
	makePart({
		Name = "Cloud",
		Size = Vector3.new(28 * scale, 5.5 * scale, 16 * scale),
		Position = pos,
		Color = Color3.fromRGB(252, 254, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
	makePart({
		Name = "CloudPuff",
		Size = Vector3.new(18 * scale, 5.2 * scale, 13 * scale),
		Position = pos + Vector3.new(-3 * scale, 3.4 * scale, 0),
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
	makePart({
		Name = "CloudPuff2",
		Size = Vector3.new(12 * scale, 3.8 * scale, 10 * scale),
		Position = pos + Vector3.new(7 * scale, 2.2 * scale, 1 * scale),
		Color = Color3.fromRGB(246, 250, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
end

-- Build the iconic 2-tone checkerboard grass plateau where the player stands!
local function buildCheckerboardPlateau(
	parent: Folder,
	centerX: number,
	centerZ: number,
	width: number,
	depth: number,
	yTop: number,
	tileSize: number
)
	-- Deep solid base under tiles so zero seams show
	makePart({
		Name = "PlateauBase",
		Size = Vector3.new(width, 14, depth),
		Position = Vector3.new(centerX, yTop - 7.5, centerZ),
		Color = Color3.fromRGB(96, 66, 38),
		Material = Enum.Material.Plastic,
		Parent = parent,
	})
	-- Baked AO dark edge strip right underneath the grass lip along +Z cliff face
	makePart({
		Name = "CliffLipAO",
		Size = Vector3.new(width + 0.6, 1.4, 1.6),
		Position = Vector3.new(centerX, yTop - 1.35, centerZ + depth * 0.5 - 0.1),
		Color = DIRT_AO,
		Material = Enum.Material.Plastic,
		CanCollide = false,
		Parent = parent,
	})

	local cols = math.ceil(width / tileSize)
	local rows = math.ceil(depth / tileSize)
	local startX = centerX - width * 0.5 + tileSize * 0.5
	local startZ = centerZ - depth * 0.5 + tileSize * 0.5

	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local isLight = ((r + c) % 2 == 0)
			makeStudBlock({
				Name = "GrassTile",
				Size = Vector3.new(tileSize, 0.9, tileSize),
				Position = Vector3.new(startX + c * tileSize, yTop - 0.45, startZ + r * tileSize),
				Color = if isLight then GRASS_LIGHT else GRASS_DARK,
				Parent = parent,
			})
		end
	end
end

-- Iconic tall stepped voxel dirt-and-grass canyon walls climbing both sides of the corridor!
local function buildVoxelCanyonWalls(parent: Folder)
	local halfW = CORRIDOR_WIDTH * 0.5
	local segLen = 14
	local totalZ = Zones.TotalLength + 40
	local count = math.ceil(totalZ / segLen)

	for _, side in { -1, 1 } do
		-- Ground-level contact AO strip where cliff meets corridor floor
		makePart({
			Name = "FloorAO_" .. tostring(side),
			Size = Vector3.new(2.2, 0.5, totalZ),
			Position = Vector3.new(side * (halfW - 0.8), CORRIDOR_Y + 0.15, Zones.StartZ + totalZ * 0.5 - 10),
			Color = DIRT_AO,
			Transparency = 0.25,
			CanCollide = false,
			Parent = parent,
		})

		for i = 0, count - 1 do
			local z = Zones.StartZ - 14 + i * segLen + segLen * 0.5
			local seed = (i * 7 + (if side == 1 then 3 else 11)) % 5
			local dirtH = 14 + seed * 3.2 -- Tall dramatic canyon cliff!
			local jitterX = (if seed % 2 == 0 then 0 else 1.2)
			local wallX = side * (halfW + 3.8 + jitterX)

			-- Tier 1: Mottled vertical dirt/rock cliff face
			makeStudBlock({
				Name = "CliffDirt",
				Size = Vector3.new(8.5, dirtH, segLen + 0.2),
				Position = Vector3.new(wallX, CORRIDOR_Y + dirtH * 0.5 - 1, z),
				Color = DIRT_COLORS[(i % #DIRT_COLORS) + 1],
				Parent = parent,
			})

			-- Baked AO shadow band tucked right beneath the overhanging grass lip!
			makePart({
				Name = "CliffAO",
				Size = Vector3.new(9.2, 1.3, segLen + 0.2),
				Position = Vector3.new(wallX - side * 0.35, CORRIDOR_Y + dirtH - 1.5, z),
				Color = DIRT_AO,
				CanCollide = false,
				Parent = parent,
			})

			-- Overhanging 2-tone bright lime grass turf cap draping 1.1 studs past the cliff edge!
			local grassColor = if (i + (if side == 1 then 1 else 0)) % 2 == 0 then GRASS_LIGHT else GRASS_DARK
			makeStudBlock({
				Name = "CliffGrassCap",
				Size = Vector3.new(10.6, 2.8, segLen + 0.3),
				Position = Vector3.new(wallX - side * 0.85, CORRIDOR_Y + dirtH + 0.3, z),
				Color = grassColor,
				Parent = parent,
			})

			-- Subtle decorative recessed cave/arch cutout along early dirt wall (matches reference!)
			if i % 6 == 2 and i < 24 then
				makePart({
					Name = "WallAlcove",
					Size = Vector3.new(1.2, 6.2, 5.4),
					Position = Vector3.new(side * (halfW + 0.05), CORRIDOR_Y + 3.1, z),
					Color = Color3.fromRGB(48, 86, 128),
					Material = Enum.Material.SmoothPlastic,
					Parent = parent,
				})
				makePart({
					Name = "WallAlcoveFrame",
					Size = Vector3.new(1.4, 1.0, 6.4),
					Position = Vector3.new(side * (halfW + 0.1), CORRIDOR_Y + 6.4, z),
					Color = Color3.fromRGB(145, 165, 190),
					Material = Enum.Material.Plastic,
					Parent = parent,
				})
			end

			-- Tier 2: Upper stepped green voxel terrace receding outward
			local tier2H = 12 + ((i * 3) % 4) * 3.5
			local tier2X = wallX + side * 10
			makeStudBlock({
				Name = "UpperStepGrass",
				Size = Vector3.new(15, tier2H, segLen + 0.2),
				Position = Vector3.new(tier2X, CORRIDOR_Y + dirtH + tier2H * 0.5, z),
				Color = if i % 2 == 0 then GRASS_DARK else GRASS_LIGHT,
				Parent = parent,
			})

			-- Tier 3: Distant upper rim ridge for lush enclosed valley depth
			if i % 2 == 0 then
				local tier3H = 10 + (seed * 2)
				makeStudBlock({
					Name = "RimRidge",
					Size = Vector3.new(18, tier3H, segLen * 2.1),
					Position = Vector3.new(tier2X + side * 14, CORRIDOR_Y + dirtH + tier2H + tier3H * 0.45, z),
					Color = if seed % 2 == 0 then GRASS_LIGHT else GRASS_SHADOW,
					Parent = parent,
				})
			end

			-- Crown canyon rims with chunky voxel trees (mix of vibrant lime & distant sakura pink!)
			if i % 3 == 0 then
				local isSakura = (z > 240 and i % 2 == 0)
				local treeY = CORRIDOR_Y + dirtH + 1.6
				addVoxelTree(parent, Vector3.new(wallX + side * 1.4, treeY, z), isSakura, 0.85 + (seed % 3) * 0.18)
			end
			if i % 5 == 1 then
				local isSakura = (z > 180)
				local treeY = CORRIDOR_Y + dirtH + tier2H
				addVoxelTree(parent, Vector3.new(tier2X + side * 1.2, treeY, z), isSakura, 1.0 + (seed % 2) * 0.25)
			end
		end

		-- Back wall behind ranch deck to frame the world seamlessly
		if side == 1 then
			makeStudBlock({
				Name = "BackDirtWall",
				Size = Vector3.new(260, 26, 20),
				Position = Vector3.new(0, CORRIDOR_Y + 12, -88),
				Color = DIRT_COLORS[2],
				Parent = parent,
			})
			makeStudBlock({
				Name = "BackGrassCap",
				Size = Vector3.new(264, 10, 26),
				Position = Vector3.new(0, CORRIDOR_Y + 28, -88),
				Color = GRASS_LIGHT,
				Parent = parent,
			})
		end
	end
end

-- Build the iconic sleek dark-slate Firing Table with bright yellow bevel edge right in front of spawn!
local function buildForegroundFiringTable(root: Folder)
	local tbl = Instance.new("Model")
	tbl.Name = "FiringTable"
	tbl.Parent = root

	local baseZ = 15.2
	local tableY = DECK_Y + 2.8

	-- Dark slate studded tabletop
	makeStudBlock({
		Name = "TableTop",
		Size = Vector3.new(12, 0.85, 5.2),
		Position = Vector3.new(0, tableY, baseZ),
		Color = Color3.fromRGB(68, 74, 88),
		Parent = tbl,
	})
	-- Bright golden-yellow front bevel rail
	makePart({
		Name = "YellowTrim",
		Size = Vector3.new(12.2, 0.42, 0.55),
		Position = Vector3.new(0, tableY - 0.15, baseZ + 2.55),
		Color = Color3.fromRGB(255, 220, 48),
		Material = Enum.Material.Neon,
		Parent = tbl,
	})
	-- Left & right dark metal trims
	for _, side in { -1, 1 } do
		makePart({
			Name = "SideTrim",
			Size = Vector3.new(0.45, 0.42, 5.2),
			Position = Vector3.new(side * 6.0, tableY - 0.15, baseZ),
			Color = Color3.fromRGB(255, 212, 48),
			Material = Enum.Material.SmoothPlastic,
			Parent = tbl,
		})
		-- Sturdy studded steel legs
		for _, lz in { -1.8, 1.8 } do
			makeStudBlock({
				Name = "Leg",
				Size = Vector3.new(1.1, 3.0, 1.1),
				Position = Vector3.new(side * 4.9, DECK_Y + 1.3, baseZ + lz),
				Color = Color3.fromRGB(58, 64, 78),
				Parent = tbl,
			})
		end
	end
	-- U-shaped lasso rope rest cradle centered on the table
	makeStudBlock({
		Name = "RestBase",
		Size = Vector3.new(1.8, 0.45, 1.0),
		Position = Vector3.new(0, tableY + 0.65, baseZ + 0.2),
		Color = Color3.fromRGB(48, 54, 66),
		Parent = tbl,
	})
	for _, sx in { -0.7, 0.7 } do
		makeStudBlock({
			Name = "RestProng",
			Size = Vector3.new(0.4, 1.1, 0.9),
			Position = Vector3.new(sx, tableY + 1.1, baseZ + 0.2),
			Color = Color3.fromRGB(48, 54, 66),
			Parent = tbl,
		})
	end
end

function WorldBuilder.Build(forceRebuild: boolean?): {
	CorridorFolder: Folder,
	AnimalsFolder: Folder,
	PensFolder: Folder,
	DummiesFolder: Folder,
	ChestPrompt: ProximityPrompt,
	ShopPrompt: ProximityPrompt,
}
	local existing = workspace:FindFirstChild("LassoWorld")
	if existing and not forceRebuild then
		local chestPrompt = existing:FindFirstChild("ChestPrompt", true) :: ProximityPrompt?
		local shopPrompt = existing:FindFirstChild("ShopPrompt", true) :: ProximityPrompt?
		local corridor = existing:FindFirstChild("Corridor") :: Folder?
		local animals = existing:FindFirstChild("WildAnimals") :: Folder?
		local pens = existing:FindFirstChild("PlayerPens") :: Folder?
		local dummies = existing:FindFirstChild("TrainingDummies") :: Folder?
		if chestPrompt and shopPrompt and corridor and animals and pens and dummies then
			WorldBuilder.SetupLighting()
			return {
				CorridorFolder = corridor,
				AnimalsFolder = animals,
				PensFolder = pens,
				DummiesFolder = dummies,
				ChestPrompt = chestPrompt,
				ShopPrompt = shopPrompt,
			}
		end
	end

	-- Preserve any Studio-generated ProceduralModels before rebuilding the terrain/canyon around them!
	local savedHero: { [string]: Instance } = {}
	if existing then
		for _, heroName in { "LassoShop", "GoldenRewardChest", "FarmBarn" } do
			local h = existing:FindFirstChild(heroName)
			if h then
				h.Parent = nil
				savedHero[heroName] = h
			end
		end
		local savedDummyTemplate = existing:FindFirstChild("TrainingDummies")
		if savedDummyTemplate then
			local firstDummy = savedDummyTemplate:FindFirstChildWhichIsA("ProceduralModel")
			if firstDummy then
				local clone = firstDummy:Clone()
				-- Remove old billboards/prompts so we stamp fresh clean ones
				for _, x in clone:GetDescendants() do
					if x:IsA("BillboardGui") or x:IsA("ProximityPrompt") then
						x:Destroy()
					end
				end
				savedHero["DummyTemplate"] = clone
			end
		end
		existing:Destroy()
	end

	WorldBuilder.SetupLighting()

	local root = Instance.new("Folder")
	root.Name = "LassoWorld"
	root.Parent = workspace

	local plateauFolder = Instance.new("Folder")
	plateauFolder.Name = "RanchPlateau"
	plateauFolder.Parent = root

	local canyonFolder = Instance.new("Folder")
	canyonFolder.Name = "VoxelCanyon"
	canyonFolder.Parent = root

	local corridorFolder = Instance.new("Folder")
	corridorFolder.Name = "Corridor"
	corridorFolder.Parent = root

	local animalsFolder = Instance.new("Folder")
	animalsFolder.Name = "WildAnimals"
	animalsFolder.Parent = root

	local pensFolder = Instance.new("Folder")
	pensFolder.Name = "PlayerPens"
	pensFolder.Parent = root

	local dummiesFolder = Instance.new("Folder")
	dummiesFolder.Name = "TrainingDummies"
	dummiesFolder.Parent = root

	-- Distant ground plane under everything so no void ever peeks through
	makePart({
		Name = "ValleyBase",
		Size = Vector3.new(640, 4, Zones.TotalLength + 460),
		Position = Vector3.new(0, CORRIDOR_Y - 5, Zones.TotalLength * 0.5 - 40),
		Color = Color3.fromRGB(48, 178, 28),
		Material = Enum.Material.Plastic,
		Parent = root,
	})

	-- Iconic 2-tone bright neon-lime CHECKERBOARD grass Ranch Deck!
	buildCheckerboardPlateau(plateauFolder, 0, -24, 152, 86, DECK_Y, 7.6)

	-- Glowing golden-orange cliff edge Throw Line spanning across the plateau overlook!
	makePart({
		Name = "ThrowLineGlow",
		Size = Vector3.new(CORRIDOR_WIDTH + 4, 0.35, 2.2),
		Position = Vector3.new(0, DECK_Y + 0.14, 18.2),
		Color = Color3.fromRGB(255, 200, 38),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = root,
	})
	makePart({
		Name = "ThrowLineCore",
		Size = Vector3.new(CORRIDOR_WIDTH + 4, 0.42, 0.85),
		Position = Vector3.new(0, DECK_Y + 0.16, 18.2),
		Color = Color3.fromRGB(255, 250, 175),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = root,
	})

	-- Sleek dark-slate Firing Table right in front of the player spawn!
	buildForegroundFiringTable(root)

	-- Spawn facing STRAIGHT DOWN (+Z) right behind the Firing Table looking into the lush canyon!
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "RanchSpawn"
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(6, 1, 6)
	spawnLoc.CFrame = CFrame.lookAt(Vector3.new(0, DECK_Y + 0.6, 8.8), Vector3.new(0, DECK_Y + 0.6, 120))
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Parent = root

	-- Tall stepped voxel dirt-and-grass canyon cliffs + chunky trees + clouds!
	buildVoxelCanyonWalls(canyonFolder)
	for i = 1, 16 do
		local side = if i % 2 == 0 then 1 else -1
		addCloud(
			canyonFolder,
			Vector3.new(side * (34 + (i % 3) * 32), 68 + (i % 4) * 10, i * 66 - 40),
			0.95 + (i % 3) * 0.3
		)
	end

	-- 18-Biome Corridor with crisp 2-tone studded checkerboard bands & open high archways!
	for _, zone in Zones.List do
		local bandCount = 3
		local bandLen = zone.Length / bandCount
		local lighter = zone.GroundColor:Lerp(Color3.new(1, 1, 1), 0.14)
		for b = 0, bandCount - 1 do
			local bz = zone.StartZ + b * bandLen + bandLen * 0.5
			local floorPart = makeStudBlock({
				Name = "Zone_" .. zone.Id,
				Size = Vector3.new(CORRIDOR_WIDTH, 2, bandLen),
				Position = Vector3.new(0, CORRIDOR_Y - 1, bz),
				Color = if b % 2 == 0 then zone.GroundColor else lighter,
				Parent = corridorFolder,
			})
			floorPart:SetAttribute("ZoneId", zone.Id)
		end

		if zone.RangeRequired > 0 then
			makePart({
				Name = "GateLine_" .. zone.Id,
				Size = Vector3.new(CORRIDOR_WIDTH - 2, 0.22, 1.1),
				Position = Vector3.new(0, CORRIDOR_Y + 0.11, zone.StartZ + 0.5),
				Color = zone.TrailColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = corridorFolder,
			})
		end

		-- Clean slim archway framing each biome gate without blocking distant valley sightlines
		local archZ = zone.StartZ + 0.5
		local archHeight = 19
		for _, side in { -1, 1 } do
			makeStudBlock({
				Name = "ArchPillar_" .. zone.Id,
				Size = Vector3.new(2.2, archHeight, 2.2),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 - 1.2), CORRIDOR_Y + archHeight * 0.5, archZ),
				Color = zone.AccentColor,
				Parent = corridorFolder,
			})
		end
		local banner = makePart({
			Name = "ArchBanner_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH - 1.4, 4.6, 1.6),
			Position = Vector3.new(0, CORRIDOR_Y + archHeight + 1.0, archZ),
			Color = zone.GroundColor,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = corridorFolder,
		})
		local reqText = if zone.RangeRequired == 0
			then "STARTER ZONE"
			else FormatNumber.Abbreviate(zone.RangeRequired) .. " RANGE"
		makeArchSurfaceText(banner, zone.Name, reqText, Color3.fromRGB(255, 240, 110))
	end

	-- Portal end wall at Alien Planet
	makePart({
		Name = "EndWall",
		Size = Vector3.new(CORRIDOR_WIDTH + 6, 30, 4),
		Position = Vector3.new(0, 13, Zones.StartZ + Zones.TotalLength + 2),
		Color = Color3.fromRGB(72, 28, 138),
		Material = Enum.Material.Neon,
		Parent = corridorFolder,
	})

	-- Place hero LassoShop (restyled green/white awning matching reference!) on the RIGHT edge near firing line
	local shopPrompt: ProximityPrompt
	local shopHero = savedHero["LassoShop"]
	if shopHero then
		shopHero.Parent = root
		if shopHero:IsA("ProceduralModel") then
			shopHero:SetAttribute("AwningColorA", Color3.fromRGB(48, 168, 56))
			shopHero:SetAttribute("AwningColorB", Color3.fromRGB(250, 252, 248))
		end
		for _, pt in shopHero:GetDescendants() do
			if pt:IsA("BasePart") then
				pt.Anchored = true
			end
		end
		local shopModel = shopHero :: Model
		local cf, sz = shopModel:GetBoundingBox()
		local offY = shopModel:GetPivot().Position.Y - (cf.Position.Y - sz.Y * 0.5)
		shopModel:PivotTo(CFrame.new(34, DECK_Y + offY, 8) * CFrame.Angles(0, math.rad(-125), 0))
		shopPrompt = shopHero:FindFirstChild("ShopPrompt", true) :: ProximityPrompt
		if not shopPrompt then
			local anchor = shopHero:FindFirstChildWhichIsA("BasePart", true) :: BasePart
			shopPrompt = Instance.new("ProximityPrompt")
			shopPrompt.Name = "ShopPrompt"
			shopPrompt.ActionText = "Open Shop"
			shopPrompt.ObjectText = "Lasso Shop"
			shopPrompt.MaxActivationDistance = 16
			shopPrompt.HoldDuration = 0
			shopPrompt.Parent = anchor
		end
	else
		local anchor = makeStudBlock({
			Name = "ShopAnchor",
			Size = Vector3.new(12, 4, 6),
			Position = Vector3.new(34, DECK_Y + 2, 8),
			Color = Color3.fromRGB(56, 168, 62),
			Parent = root,
		})
		makeWorldLabel(anchor, "LASSO SHOP", "Gear & Codes", Color3.fromRGB(255, 240, 100), 4.5, 11, 3.0, 90)
		shopPrompt = Instance.new("ProximityPrompt")
		shopPrompt.Name = "ShopPrompt"
		shopPrompt.ActionText = "Open Shop"
		shopPrompt.ObjectText = "Lasso Shop"
		shopPrompt.MaxActivationDistance = 16
		shopPrompt.HoldDuration = 0
		shopPrompt.Parent = anchor
	end

	-- Place glowing FREE Golden Chest right beside the Lasso Shop in the player's peripheral view!
	local chestPrompt: ProximityPrompt
	local chestHero = savedHero["GoldenRewardChest"]
	if chestHero then
		chestHero.Parent = root
		for _, pt in chestHero:GetDescendants() do
			if pt:IsA("BasePart") then
				pt.Anchored = true
			end
		end
		local chestModel = chestHero :: Model
		local cf, sz = chestModel:GetBoundingBox()
		local offY = chestModel:GetPivot().Position.Y - (cf.Position.Y - sz.Y * 0.5)
		chestModel:PivotTo(CFrame.new(22, DECK_Y + offY, 13) * CFrame.Angles(0, math.rad(-145), 0))
		chestPrompt = chestHero:FindFirstChild("ChestPrompt", true) :: ProximityPrompt
		if not chestPrompt then
			local anchor = chestHero:FindFirstChildWhichIsA("BasePart", true) :: BasePart
			chestPrompt = Instance.new("ProximityPrompt")
			chestPrompt.Name = "ChestPrompt"
			chestPrompt.ActionText = "Claim Free Chest"
			chestPrompt.ObjectText = "Bonus Reward"
			chestPrompt.MaxActivationDistance = 14
			chestPrompt.HoldDuration = 0
			chestPrompt.Parent = anchor
		end
	else
		local anchor = makeStudBlock({
			Name = "ChestAnchor",
			Size = Vector3.new(5, 3.5, 3.5),
			Position = Vector3.new(22, DECK_Y + 1.8, 13),
			Color = Color3.fromRGB(255, 208, 42),
			Parent = root,
		})
		makeWorldLabel(anchor, "FREE", "Claim Rewards!", Color3.fromRGB(255, 230, 50), 4.0, 9, 2.8, 90)
		chestPrompt = Instance.new("ProximityPrompt")
		chestPrompt.Name = "ChestPrompt"
		chestPrompt.ActionText = "Claim Free Chest"
		chestPrompt.ObjectText = "Bonus Reward"
		chestPrompt.MaxActivationDistance = 14
		chestPrompt.HoldDuration = 0
		chestPrompt.Parent = anchor
	end

	-- Keep the Red FarmBarn landmark framing the left ranch pens!
	local barnHero = savedHero["FarmBarn"]
	if barnHero then
		barnHero.Parent = root
		for _, pt in barnHero:GetDescendants() do
			if pt:IsA("BasePart") then
				pt.Anchored = true
			end
		end
		local barnModel = barnHero :: Model
		local cf, sz = barnModel:GetBoundingBox()
		local offY = barnModel:GetPivot().Position.Y - (cf.Position.Y - sz.Y * 0.5)
		barnModel:PivotTo(CFrame.new(-52, DECK_Y + offY, -44) * CFrame.Angles(0, math.rad(15), 0))
	end

	-- 8 Training Dummies arranged cleanly on the left/right behind the throw line
	local dummyTemplate = savedHero["DummyTemplate"]
	for i, d in Dummies.List do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local targetPos = Vector3.new(44 + col * 13, DECK_Y, -6 - row * 14)

		if dummyTemplate then
			local clone = dummyTemplate:Clone()
			clone.Name = "Dummy_" .. d.Id
			clone:SetAttribute("DummyId", d.Id)
			if clone:IsA("ProceduralModel") then
				clone:SetAttribute("BodyColor", d.Color)
				clone:SetAttribute("RingColor", d.Color)
				clone:SetAttribute("GlowEnabled", d.Order >= 5)
			end
			clone.Parent = dummiesFolder
			for _, pt in clone:GetDescendants() do
				if pt:IsA("BasePart") then
					pt.Anchored = true
				end
			end
			local dModel = clone :: Model
			local cf, sz = dModel:GetBoundingBox()
			local offY = dModel:GetPivot().Position.Y - (cf.Position.Y - sz.Y * 0.5)
			dModel:PivotTo(CFrame.new(targetPos.X, DECK_Y + offY, targetPos.Z) * CFrame.Angles(0, math.rad(-90), 0))
			local body = clone:FindFirstChildWhichIsA("BasePart", true)
			if body then
				local sub = if d.Price == 0
					then "+" .. FormatNumber.Abbreviate(d.RangePerHit) .. " Rng"
					else "+" .. FormatNumber.Abbreviate(d.RangePerHit) .. " | " .. FormatNumber.Cash(d.Price)
				makeWorldLabel(body, d.Name, sub, d.Color, 6.2, 9.5, 2.6, 55)
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Train / Unlock"
				prompt.ObjectText = d.Name
				prompt.MaxActivationDistance = 12
				prompt.HoldDuration = 0
				prompt.Parent = body
			end
		else
			local m = Instance.new("Model")
			m.Name = "Dummy_" .. d.Id
			m:SetAttribute("DummyId", d.Id)
			m.Parent = dummiesFolder
			local body = makeStudBlock({
				Name = "Body",
				Size = Vector3.new(2.8, 4.6, 2.8),
				Position = targetPos + Vector3.new(0, 2.8, 0),
				Color = d.Color,
				Parent = m,
			})
			m.PrimaryPart = body
			local sub = if d.Price == 0
				then "+" .. FormatNumber.Abbreviate(d.RangePerHit) .. " Rng"
				else "+" .. FormatNumber.Abbreviate(d.RangePerHit) .. " | " .. FormatNumber.Cash(d.Price)
			makeWorldLabel(body, d.Name, sub, d.Color, 5.0, 9.5, 2.6, 55)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Train / Unlock"
			prompt.ObjectText = d.Name
			prompt.MaxActivationDistance = 12
			prompt.HoldDuration = 0
			prompt.Parent = body
		end
	end

	-- 6 Personal Ranch Pens along the left side of the lush checkerboard plateau
	for slot = 1, 6 do
		local col = (slot - 1) % 2
		local row = math.floor((slot - 1) / 2)
		local center = Vector3.new(-32 - col * 20, DECK_Y, -2 - row * 19)

		local penModel = Instance.new("Model")
		penModel.Name = "Pen_" .. tostring(slot)
		penModel:SetAttribute("PenIndex", slot)
		penModel:SetAttribute("OwnerUserId", 0)
		penModel.Parent = pensFolder

		local floor = makeStudBlock({
			Name = "Floor",
			Size = Vector3.new(16.5, 0.5, 15.5),
			Position = center + Vector3.new(0, 0.25, 0),
			Color = Color3.fromRGB(142, 100, 56),
			Parent = penModel,
		})
		penModel.PrimaryPart = floor

		local fColor = Color3.fromRGB(132, 82, 38)
		for _, pz in { -7.6, 7.6 } do
			makeStudBlock({
				Size = Vector3.new(16.5, 0.55, 0.55),
				Position = center + Vector3.new(0, 2.2, pz),
				Color = fColor,
				Parent = penModel,
			})
			makeStudBlock({
				Size = Vector3.new(16.5, 0.55, 0.55),
				Position = center + Vector3.new(0, 1.1, pz),
				Color = fColor,
				Parent = penModel,
			})
		end
		for _, px in { -8.1, 8.1 } do
			makeStudBlock({
				Size = Vector3.new(0.55, 0.55, 15.5),
				Position = center + Vector3.new(px, 2.2, 0),
				Color = fColor,
				Parent = penModel,
			})
			makeStudBlock({
				Size = Vector3.new(0.55, 0.55, 15.5),
				Position = center + Vector3.new(px, 1.1, 0),
				Color = fColor,
				Parent = penModel,
			})
		end
		for _, px in { -8.1, 8.1 } do
			for _, pz in { -7.6, 7.6 } do
				makeStudBlock({
					Size = Vector3.new(1.15, 3.2, 1.15),
					Position = center + Vector3.new(px, 1.6, pz),
					Color = TRUNK_BROWN,
					Parent = penModel,
				})
			end
		end

		local signPost = makeStudBlock({
			Name = "Sign",
			Size = Vector3.new(1.1, 5.4, 1.1),
			Position = center + Vector3.new(7.8, 2.7, 7.6),
			Color = TRUNK_BROWN,
			Parent = penModel,
		})
		makeWorldLabel(signPost, "", "", Color3.fromRGB(255, 232, 155), 3.8, 11.5, 3.0, 65)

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
