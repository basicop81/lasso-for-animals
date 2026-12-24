--!strict

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local Types = require(ReplicatedStorage.Shared.Types)

local AnimalSpawnerService = {}

local ANIMALS_PER_ZONE = 5
local CORRIDOR_HALF_W = 15
local SPAWN_HEIGHT_Y = 0
local WILD_SCALE = 1.28

type SpawnRecord = {
	UID: string,
	Model: Model,
	Zone: Types.ZoneConfig,
	Config: Types.AnimalConfig,
	BasePos: Vector3,
	Phase: number,
	Speed: number,
	WanderRadius: number,
}

local records: { [string]: SpawnRecord } = {}
local animalsFolder: Folder? = nil

local function attachPart(
	model: Model,
	primary: BasePart,
	name: string,
	size: Vector3,
	localOffset: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = primary.CFrame * localOffset
	p.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = primary
	weld.Part1 = p
	weld.Parent = primary
	return p
end

local function isAquatic(zoneId: string): boolean
	return zoneId == "Ocean" or zoneId == "DeepSea"
end

local function isSciFiOrAlien(zoneId: string): boolean
	return zoneId == "RobotCity" or zoneId == "AlienPlanet"
end

local function isMythOrRoyal(zoneId: string): boolean
	return zoneId == "Kingdom" or zoneId == "Myth" or zoneId == "Circus"
end

function AnimalSpawnerService.BuildAnimalModel(
	config: Types.AnimalConfig,
	scaleFactor: number,
	mutation: Types.MutationId?
): Model
	local model = Instance.new("Model")
	model.Name = config.Name

	local s = config.Scale * scaleFactor
	local bodyColor = config.BodyColor
	local accentColor = config.AccentColor
	local material = Enum.Material.SmoothPlastic
	local trimMaterial = Enum.Material.SmoothPlastic

	if mutation and mutation ~= "None" then
		bodyColor = Multipliers.GetMutationColor(mutation)
		if mutation == "Gold" or mutation == "Silver" or mutation == "Diamond" then
			material = Enum.Material.Metal
			trimMaterial = Enum.Material.Neon
		elseif mutation == "Rainbow" or mutation == "Frost" or mutation == "Ruby" then
			material = Enum.Material.Neon
			trimMaterial = Enum.Material.Neon
		end
	end

	local heroFolder = ReplicatedStorage:FindFirstChild("HeroAnimalMeshes")
	local heroTemplate = heroFolder and heroFolder:FindFirstChild(config.Id)

	local body: BasePart? = nil
	if heroTemplate and heroTemplate:IsA("Model") then
		local cloned = heroTemplate:Clone()
		cloned.Name = config.Name
		local parts = {}
		for _, d in cloned:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				if mutation and mutation ~= "None" then
					d.Color = bodyColor
					d.Material = material
				end
				table.insert(parts, d)
			end
		end
		if #parts > 0 then
			body = parts[1]
			cloned.PrimaryPart = body
			cloned:ScaleTo(math.max(0.25, scaleFactor))
			model = cloned
		end
	end

	if not body then
		-- Core chunky toy-style studded body (fallback for biomes without a custom mesh yet)
		local p = Instance.new("Part")
		p.Name = "Body"
		p.Size = Vector3.new(s.X * 1.05, s.Y * 0.76, s.Z * 1.02)
		p.Color = bodyColor
		p.Material = material
		p.Anchored = true
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		model.PrimaryPart = p
		body = p

		local bY = body.Size.Y * 0.5
		local headSize = Vector3.new(s.X * 0.86, s.Y * 0.7, s.Z * 0.5)
		local headOffset = CFrame.new(0, bY * 0.5, -body.Size.Z * 0.54)
		local headPart = attachPart(model, body, "Head", headSize, headOffset, bodyColor, material)
		headPart.TopSurface = Enum.SurfaceType.Studs

		local snoutOffset = headOffset * CFrame.new(0, -headSize.Y * 0.14, -headSize.Z * 0.54)
		attachPart(
			model,
			body,
			"Snout",
			Vector3.new(headSize.X * 0.48, headSize.Y * 0.34, headSize.Z * 0.3),
			snoutOffset,
			accentColor,
			trimMaterial
		)

		for _, side in { -1, 1 } do
			local eyeOffset = headOffset * CFrame.new(side * headSize.X * 0.25, headSize.Y * 0.15, -headSize.Z * 0.5)
			attachPart(
				model,
				body,
				"Eye",
				Vector3.new(headSize.X * 0.21, headSize.Y * 0.24, 0.2 * scaleFactor),
				eyeOffset,
				Color3.fromRGB(16, 18, 24),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
			local glintOffset = eyeOffset
				* CFrame.new(side * 0.05 * scaleFactor, 0.08 * scaleFactor, -0.1 * scaleFactor)
			attachPart(
				model,
				body,
				"EyeGlint",
				Vector3.new(0.14 * scaleFactor, 0.14 * scaleFactor, 0.12 * scaleFactor),
				glintOffset,
				Color3.new(1, 1, 1),
				Enum.Material.Neon,
				Enum.PartType.Ball
			)
			local cheekOffset = headOffset * CFrame.new(side * headSize.X * 0.34, -headSize.Y * 0.1, -headSize.Z * 0.48)
			attachPart(
				model,
				body,
				"Cheek",
				Vector3.new(headSize.X * 0.16, headSize.Y * 0.11, 0.12 * scaleFactor),
				cheekOffset,
				Color3.fromRGB(255, 130, 155),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end

		if isAquatic(config.ZoneId) then
			for _, side in { -1, 1 } do
				attachPart(
					model,
					body,
					"Fin",
					Vector3.new(s.X * 0.42, s.Y * 0.16, s.Z * 0.35),
					CFrame.new(side * (body.Size.X * 0.58), -bY * 0.2, 0) * CFrame.Angles(0, 0, side * math.rad(-22)),
					accentColor,
					trimMaterial
				)
			end
			attachPart(
				model,
				body,
				"DorsalFin",
				Vector3.new(s.X * 0.14, s.Y * 0.44, s.Z * 0.38),
				CFrame.new(0, bY + s.Y * 0.18, 0) * CFrame.Angles(math.rad(-18), 0, 0),
				accentColor,
				trimMaterial
			)
		else
			local legSize = Vector3.new(s.X * 0.24, s.Y * 0.36, s.Z * 0.2)
			local legY = -bY - legSize.Y * 0.36
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					attachPart(
						model,
						body,
						"Leg",
						legSize,
						CFrame.new(sx * body.Size.X * 0.3, legY, sz * body.Size.Z * 0.3),
						accentColor,
						material
					)
				end
			end
		end

		if isSciFiOrAlien(config.ZoneId) then
			for _, side in { -1, 1 } do
				local stem = headOffset * CFrame.new(side * headSize.X * 0.28, headSize.Y * 0.65, 0)
				attachPart(
					model,
					body,
					"Antenna",
					Vector3.new(0.18 * scaleFactor, headSize.Y * 0.55, 0.18 * scaleFactor),
					stem,
					accentColor,
					Enum.Material.Neon
				)
				attachPart(
					model,
					body,
					"AntennaTip",
					Vector3.new(0.38 * scaleFactor, 0.38 * scaleFactor, 0.38 * scaleFactor),
					stem * CFrame.new(0, headSize.Y * 0.32, 0),
					accentColor,
					Enum.Material.Neon,
					Enum.PartType.Ball
				)
			end
		elseif isMythOrRoyal(config.ZoneId) then
			attachPart(
				model,
				body,
				"Crown",
				Vector3.new(headSize.X * 0.58, headSize.Y * 0.3, headSize.Z * 0.48),
				headOffset * CFrame.new(0, headSize.Y * 0.56, 0),
				Color3.fromRGB(255, 220, 65),
				Enum.Material.Neon
			)
		else
			for _, side in { -1, 1 } do
				attachPart(
					model,
					body,
					"Ear",
					Vector3.new(headSize.X * 0.24, headSize.Y * 0.42, headSize.Z * 0.22),
					headOffset
						* CFrame.new(side * headSize.X * 0.34, headSize.Y * 0.54, headSize.Z * 0.08)
						* CFrame.Angles(0, 0, side * math.rad(-14)),
					accentColor,
					trimMaterial
				)
			end
		end

		attachPart(
			model,
			body,
			"Tail",
			Vector3.new(s.X * 0.22, s.Y * 0.22, s.Z * 0.34),
			CFrame.new(0, bY * 0.25, body.Size.Z * 0.55) * CFrame.Angles(math.rad(28), 0, 0),
			accentColor,
			trimMaterial
		)
	end

	local finalBody = body :: BasePart

	-- Sparkle aura for mutations or high-tier rarities
	local rarityColor = Multipliers.RarityColors[config.Rarity] or Color3.new(1, 1, 1)
	local hasAura = (mutation ~= nil and mutation ~= "None")
		or config.Rarity == "Mythic"
		or config.Rarity == "Secret"
		or config.Rarity == "Divine"
		or config.Rarity == "Cosmic"
		or config.Rarity == "Infinite"

	if hasAura then
		local auraColor = if mutation and mutation ~= "None"
			then Multipliers.GetMutationColor(mutation)
			else rarityColor
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(auraColor, Color3.new(1, 1, 1))
		emitter.LightEmission = 0.9
		emitter.Rate = 7
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Speed = NumberRange.new(1.5, 3)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.38 * scaleFactor),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Parent = finalBody

		local light = Instance.new("PointLight")
		light.Color = auraColor
		light.Brightness = 1.6
		light.Range = 9
		light.Parent = finalBody
	end

	-- Overhead stud-sized label (positioned from actual model height so tall pets never overlap text!)
	local _, extSize = model:GetBoundingBox()
	local labelOffsetY = math.max(s.Y * 0.85, extSize.Y * 0.55) + 1.8
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7.5, 2.2)
	bb.StudsOffset = Vector3.new(0, labelOffsetY, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 85
	bb.Parent = finalBody

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.fromScale(1, 0.58)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = if mutation and mutation ~= "None" then mutation .. " " .. config.Name else config.Name
	nameLbl.TextColor3 = rarityColor
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextStrokeTransparency = 0.2
	nameLbl.Parent = bb

	local rarityLbl = Instance.new("TextLabel")
	rarityLbl.Size = UDim2.fromScale(1, 0.42)
	rarityLbl.Position = UDim2.fromScale(0, 0.58)
	rarityLbl.BackgroundTransparency = 1
	rarityLbl.Text = config.Rarity
	rarityLbl.TextColor3 = Color3.new(1, 1, 1)
	rarityLbl.TextScaled = true
	rarityLbl.Font = Enum.Font.GothamBold
	rarityLbl.TextStrokeTransparency = 0.3
	rarityLbl.Parent = bb

	return model
end

local function spawnOne(zone: Types.ZoneConfig): SpawnRecord?
	if not animalsFolder then
		return nil
	end
	local config = Animals.RollSpeciesForZone(zone.Id, 1.0)
	if not config then
		return nil
	end

	local uid = HttpService:GenerateGUID(false)
	local model = AnimalSpawnerService.BuildAnimalModel(config, WILD_SCALE, nil)
	model:SetAttribute("SpawnUID", uid)
	model:SetAttribute("AnimalId", config.Id)
	model:SetAttribute("ZoneId", zone.Id)

	local x = math.random(-CORRIDOR_HALF_W, CORRIDOR_HALF_W)
	local z = zone.StartZ + 6 + math.random() * (zone.Length - 12)
	local bbCF, bbSz = model:GetBoundingBox()
	local pivotToBottom = model:GetPivot().Position.Y - (bbCF.Position.Y - bbSz.Y * 0.5)
	local basePos = Vector3.new(x, SPAWN_HEIGHT_Y + math.max(0.4, pivotToBottom), z)

	model:PivotTo(CFrame.new(basePos))
	model.Parent = animalsFolder

	local rec: SpawnRecord = {
		UID = uid,
		Model = model,
		Zone = zone,
		Config = config,
		BasePos = basePos,
		Phase = math.random() * math.pi * 2,
		Speed = 0.75 + math.random() * 0.9,
		WanderRadius = 3.5 + math.random() * 4.5,
	}
	records[uid] = rec
	return rec
end

function AnimalSpawnerService.Init(folder: Folder)
	animalsFolder = folder
	for _, zone in Zones.List do
		for _ = 1, ANIMALS_PER_ZONE do
			spawnOne(zone)
		end
	end

	-- Smooth server-side wandering/hop loop
	task.spawn(function()
		local elapsed = 0
		while true do
			local dt = task.wait(0.1)
			elapsed += dt
			for _, rec in records do
				if rec.Model.Parent then
					local x = math.clamp(
						rec.BasePos.X + math.sin(elapsed * rec.Speed + rec.Phase) * rec.WanderRadius,
						-CORRIDOR_HALF_W,
						CORRIDOR_HALF_W
					)
					local z = rec.BasePos.Z
						+ math.cos(elapsed * rec.Speed * 0.65 + rec.Phase) * (rec.WanderRadius * 0.45)
					local hopAmp = if isAquatic(rec.Zone.Id) then 0.9 else 0.65
					local hop = math.abs(math.sin(elapsed * rec.Speed * 2.2 + rec.Phase)) * hopAmp
					local pos = Vector3.new(x, rec.BasePos.Y + hop, z)
					local lookDir = math.cos(elapsed * rec.Speed + rec.Phase)
					local yaw = if lookDir >= 0 then -math.pi * 0.5 else math.pi * 0.5
					local tilt = math.sin(elapsed * rec.Speed * 4.4 + rec.Phase) * math.rad(4)
					rec.Model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, tilt))
				end
			end
		end
	end)
end

function AnimalSpawnerService.GetRecord(uid: string): SpawnRecord?
	return records[uid]
end

function AnimalSpawnerService.ConsumeAndRespawn(uid: string)
	local rec = records[uid]
	if not rec then
		return
	end
	records[uid] = nil
	if rec.Model.Parent then
		rec.Model:Destroy()
	end
	local zone = rec.Zone
	task.delay(2.5, function()
		spawnOne(zone)
	end)
end

return AnimalSpawnerService
