--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local WorldBuilder = {}

local CORRIDOR_WIDTH = 44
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
	size: UDim2?
)
	local bb = Instance.new("BillboardGui")
	bb.Size = size or UDim2.new(0, 220, 0, 56)
	bb.StudsOffset = Vector3.new(0, offsetY or 4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 140
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = if subText then UDim2.new(1, 0, 0.58, 0) else UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextStrokeTransparency = 0.25
	lbl.Parent = bb

	if subText then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0.42, 0)
		sub.Position = UDim2.new(0, 0, 0.58, 0)
		sub.BackgroundTransparency = 1
		sub.Text = subText
		sub.TextColor3 = Color3.fromRGB(255, 255, 255)
		sub.TextScaled = true
		sub.Font = Enum.Font.GothamBold
		sub.TextStrokeTransparency = 0.35
		sub.Parent = bb
	end
end

function WorldBuilder.Build(): {
	CorridorFolder: Folder,
	AnimalsFolder: Folder,
	PensFolder: Folder,
	DummiesFolder: Folder,
	ChestPrompt: ProximityPrompt,
}
	local existing = workspace:FindFirstChild("LassoWorld")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "LassoWorld"
	root.Parent = workspace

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

	-- 1) Elevated Cliff / Ranch Deck where players throw lassos from
	makePart({
		Name = "RanchDeck",
		Size = Vector3.new(96, 12, 86),
		Position = Vector3.new(0, DECK_Y - 6, -24),
		Color = Color3.fromRGB(130, 180, 95),
		Material = Enum.Material.Grass,
		Parent = root,
	})

	-- Wooden firing line platform overlooking the corridor
	makePart({
		Name = "FiringLineDeck",
		Size = Vector3.new(48, 0.6, 12),
		Position = Vector3.new(0, DECK_Y + 0.3, 12),
		Color = Color3.fromRGB(165, 115, 65),
		Material = Enum.Material.WoodPlanks,
		Parent = root,
	})

	-- Glowing ledge line
	makePart({
		Name = "ThrowLine",
		Size = Vector3.new(46, 0.25, 0.8),
		Position = Vector3.new(0, DECK_Y + 0.72, 17.4),
		Color = Color3.fromRGB(255, 220, 90),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = root,
	})

	-- Spawn location right behind the firing line
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "RanchSpawn"
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(10, 1, 10)
	spawnLoc.Position = Vector3.new(0, DECK_Y + 0.5, 0)
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Neutral = true
	spawnLoc.Parent = root

	-- 2) 18-Biome Corridor
	for _, zone in Zones.List do
		local centerZ = zone.StartZ + zone.Length * 0.5
		local floorPart = makePart({
			Name = "Zone_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH, 2, zone.Length),
			Position = Vector3.new(0, CORRIDOR_Y - 1, centerZ),
			Color = zone.GroundColor,
			Material = Enum.Material.SmoothPlastic,
			Parent = corridorFolder,
		})
		floorPart:SetAttribute("ZoneId", zone.Id)

		-- Side walls framing the corridor
		for _, side in { -1, 1 } do
			makePart({
				Name = "Wall_" .. zone.Id .. "_" .. tostring(side),
				Size = Vector3.new(3, 14, zone.Length),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 + 1.5), CORRIDOR_Y + 6, centerZ),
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
				Size = Vector3.new(2, 16, 2),
				Position = Vector3.new(side * (CORRIDOR_WIDTH * 0.5 - 1), CORRIDOR_Y + 8, archZ),
				Color = zone.AccentColor,
				Material = Enum.Material.Wood,
				Parent = corridorFolder,
			})
		end
		local banner = makePart({
			Name = "ArchBanner_" .. zone.Id,
			Size = Vector3.new(CORRIDOR_WIDTH, 3.2, 1.6),
			Position = Vector3.new(0, CORRIDOR_Y + 15.5, archZ),
			Color = zone.GroundColor,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = corridorFolder,
		})
		local reqText = if zone.RangeRequired == 0
			then "Starter Zone"
			else FormatNumber.Abbreviate(zone.RangeRequired) .. " Range"
		makeBillboard(banner, zone.Name, reqText, Color3.fromRGB(255, 240, 160), 0, UDim2.new(0, 260, 0, 70))
	end

	-- Back wall at the end of Alien Planet
	makePart({
		Name = "EndWall",
		Size = Vector3.new(CORRIDOR_WIDTH + 6, 22, 4),
		Position = Vector3.new(0, 10, Zones.StartZ + Zones.TotalLength + 2),
		Color = Color3.fromRGB(40, 25, 70),
		Material = Enum.Material.Neon,
		Parent = corridorFolder,
	})

	-- 3) Training Dummy Stands along the right side of the deck
	local startDummyX = 30
	local startDummyZ = 2
	for i, dummy in Dummies.List do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local pos = Vector3.new(startDummyX + col * 11, DECK_Y, startDummyZ - row * 12)

		local model = Instance.new("Model")
		model.Name = "Dummy_" .. dummy.Id
		model:SetAttribute("DummyId", dummy.Id)
		model.Parent = dummiesFolder

		-- Base pedestal
		makePart({
			Name = "Base",
			Size = Vector3.new(5.5, 1, 5.5),
			Position = pos + Vector3.new(0, 0.5, 0),
			Color = Color3.fromRGB(85, 70, 55),
			Material = Enum.Material.Wood,
			Parent = model,
		})

		-- Post
		local body = makePart({
			Name = "Body",
			Size = Vector3.new(2.8, 4.4, 2.8),
			Position = pos + Vector3.new(0, 3.2, 0),
			Color = dummy.Color,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		model.PrimaryPart = body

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
			else "+" .. FormatNumber.Abbreviate(dummy.RangePerHit) .. " Range | " .. FormatNumber.Cash(dummy.Price)
		makeBillboard(body, dummy.Name, subLabel, dummy.Color, 5.2, UDim2.new(0, 200, 0, 52))

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Train / Unlock"
		prompt.ObjectText = dummy.Name
		prompt.MaxActivationDistance = 12
		prompt.HoldDuration = 0
		prompt.Parent = body
	end

	-- 4) Personal Ranch Pens along the left side of the deck
	local penStartX = -32
	local penStartZ = 0
	for slot = 1, 6 do
		local col = (slot - 1) % 2
		local row = math.floor((slot - 1) / 2)
		local center = Vector3.new(penStartX - col * 20, DECK_Y, penStartZ - row * 19)

		local penModel = Instance.new("Model")
		penModel.Name = "Pen_" .. tostring(slot)
		penModel:SetAttribute("PenIndex", slot)
		penModel:SetAttribute("OwnerUserId", 0)
		penModel.Parent = pensFolder

		local floor = makePart({
			Name = "Floor",
			Size = Vector3.new(16, 0.4, 15),
			Position = center + Vector3.new(0, 0.2, 0),
			Color = Color3.fromRGB(165, 130, 85),
			Material = Enum.Material.Ground,
			Parent = penModel,
		})
		penModel.PrimaryPart = floor

		-- Low ranch fences
		local fColor = Color3.fromRGB(145, 95, 50)
		makePart({
			Size = Vector3.new(16, 2.2, 0.6),
			Position = center + Vector3.new(0, 1.3, 7.5),
			Color = fColor,
			Material = Enum.Material.Wood,
			Parent = penModel,
		})
		makePart({
			Size = Vector3.new(16, 2.2, 0.6),
			Position = center + Vector3.new(0, 1.3, -7.5),
			Color = fColor,
			Material = Enum.Material.Wood,
			Parent = penModel,
		})
		makePart({
			Size = Vector3.new(0.6, 2.2, 15),
			Position = center + Vector3.new(8, 1.3, 0),
			Color = fColor,
			Material = Enum.Material.Wood,
			Parent = penModel,
		})
		makePart({
			Size = Vector3.new(0.6, 2.2, 15),
			Position = center + Vector3.new(-8, 1.3, 0),
			Color = fColor,
			Material = Enum.Material.Wood,
			Parent = penModel,
		})

		local signPost = makePart({
			Name = "Sign",
			Size = Vector3.new(1, 5, 1),
			Position = center + Vector3.new(7.5, 2.5, 7.5),
			Color = Color3.fromRGB(110, 75, 40),
			Material = Enum.Material.Wood,
			Parent = penModel,
		})
		makeBillboard(
			signPost,
			"Empty Pen",
			"Auto-assigned on join",
			Color3.fromRGB(255, 230, 160),
			3.6,
			UDim2.new(0, 180, 0, 46)
		)

		local displayFolder = Instance.new("Folder")
		displayFolder.Name = "DisplayAnimals"
		displayFolder.Parent = penModel
	end

	-- 5) Free Daily/Group Chest near the center back
	local chest = makePart({
		Name = "FreeChest",
		Size = Vector3.new(4.5, 3, 3.2),
		Position = Vector3.new(0, DECK_Y + 1.5, -24),
		Color = Color3.fromRGB(240, 185, 45),
		Material = Enum.Material.Metal,
		Parent = root,
	})
	makeBillboard(
		chest,
		"FREE CHEST",
		"Claim 2x Boosts & Cash!",
		Color3.fromRGB(255, 235, 95),
		3.8,
		UDim2.new(0, 210, 0, 50)
	)
	local chestPrompt = Instance.new("ProximityPrompt")
	chestPrompt.ActionText = "Claim Free Chest"
	chestPrompt.ObjectText = "Bonus Reward"
	chestPrompt.MaxActivationDistance = 12
	chestPrompt.HoldDuration = 0
	chestPrompt.Parent = chest

	-- Warm sunny atmosphere
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 14
	lighting.Brightness = 2.2
	lighting.Ambient = Color3.fromRGB(115, 120, 130)

	return {
		CorridorFolder = corridorFolder,
		AnimalsFolder = animalsFolder,
		PensFolder = pensFolder,
		DummiesFolder = dummiesFolder,
		ChestPrompt = chestPrompt,
	}
end

return WorldBuilder
