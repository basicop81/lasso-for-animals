--!strict

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local Types = require(ReplicatedStorage.Shared.Types)

local AnimalSpawnerService = {}

local ANIMALS_PER_ZONE = 5
local CORRIDOR_HALF_W = 16
local SPAWN_HEIGHT_Y = 0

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

function AnimalSpawnerService.BuildAnimalModel(
	config: Types.AnimalConfig,
	scaleFactor: number,
	mutation: Types.MutationId?
): Model
	local model = Instance.new("Model")
	model.Name = config.Name

	local bodySize = config.Scale * scaleFactor
	local bodyColor = config.BodyColor
	local accentColor = config.AccentColor
	local material = Enum.Material.SmoothPlastic

	if mutation and mutation ~= "None" then
		bodyColor = Multipliers.GetMutationColor(mutation)
		if mutation == "Gold" or mutation == "Silver" or mutation == "Diamond" then
			material = Enum.Material.Metal
		elseif mutation == "Rainbow" or mutation == "Frost" or mutation == "Ruby" then
			material = Enum.Material.Neon
		end
	end

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = bodySize
	body.Color = bodyColor
	body.Material = material
	body.Anchored = true
	body.CanCollide = false
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Parent = model
	model.PrimaryPart = body

	-- Cute head/snout accent
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(bodySize.X * 0.68, bodySize.Y * 0.62, bodySize.Z * 0.45)
	head.Color = accentColor
	head.Material = Enum.Material.SmoothPlastic
	head.Anchored = true
	head.CanCollide = false
	head.CFrame = body.CFrame * CFrame.new(0, bodySize.Y * 0.22, -bodySize.Z * 0.52)
	head.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = head
	weld.Parent = body

	-- Overhead label
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 170, 0, 46)
	bb.StudsOffset = Vector3.new(0, bodySize.Y * 0.9 + 2.2, 0)
	bb.MaxDistance = 120
	bb.Parent = body

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0.6, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = if mutation and mutation ~= "None" then mutation .. " " .. config.Name else config.Name
	nameLbl.TextColor3 = Multipliers.RarityColors[config.Rarity] or Color3.new(1, 1, 1)
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextStrokeTransparency = 0.25
	nameLbl.Parent = bb

	local rarityLbl = Instance.new("TextLabel")
	rarityLbl.Size = UDim2.new(1, 0, 0.4, 0)
	rarityLbl.Position = UDim2.new(0, 0, 0.6, 0)
	rarityLbl.BackgroundTransparency = 1
	rarityLbl.Text = config.Rarity
	rarityLbl.TextColor3 = Color3.new(1, 1, 1)
	rarityLbl.TextScaled = true
	rarityLbl.Font = Enum.Font.GothamBold
	rarityLbl.TextStrokeTransparency = 0.35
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
	local model = AnimalSpawnerService.BuildAnimalModel(config, 1.0, nil)
	model:SetAttribute("SpawnUID", uid)
	model:SetAttribute("AnimalId", config.Id)
	model:SetAttribute("ZoneId", zone.Id)

	local x = math.random(-CORRIDOR_HALF_W, CORRIDOR_HALF_W)
	local z = zone.StartZ + 6 + math.random() * (zone.Length - 12)
	local basePos = Vector3.new(x, SPAWN_HEIGHT_Y + config.Scale.Y * 0.5, z)

	model:PivotTo(CFrame.new(basePos))
	model.Parent = animalsFolder

	local rec: SpawnRecord = {
		UID = uid,
		Model = model,
		Zone = zone,
		Config = config,
		BasePos = basePos,
		Phase = math.random() * math.pi * 2,
		Speed = 0.7 + math.random() * 0.9,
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

	-- Gentle server-side wandering/bob loop
	task.spawn(function()
		local elapsed = 0
		while true do
			local dt = task.wait(0.15)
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
					local hop = math.abs(math.sin(elapsed * rec.Speed * 2.1 + rec.Phase)) * 0.6
					local pos = Vector3.new(x, rec.BasePos.Y + hop, z)
					local lookDir = math.cos(elapsed * rec.Speed + rec.Phase)
					local yaw = if lookDir >= 0 then -math.pi * 0.5 else math.pi * 0.5
					rec.Model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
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
