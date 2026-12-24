--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Types = require(ReplicatedStorage.Shared.Types)

local DataService = require(script.Parent.DataService)

local IndexService = {}

function IndexService.RecordDiscovery(data: Types.PlayerData, animalId: string, zoneId: string): (boolean, string?)
	local isNewIndex = not data.Index[animalId]
	data.Index[animalId] = true

	if data.UnlockedTrails[zoneId] then
		return isNewIndex, nil
	end

	local zoneAnimals = Animals.ByZone[zoneId]
	if not zoneAnimals or #zoneAnimals == 0 then
		return isNewIndex, nil
	end

	for _, a in zoneAnimals do
		if not data.Index[a.Id] then
			return isNewIndex, nil
		end
	end

	data.UnlockedTrails[zoneId] = true
	data.EquippedTrailZoneId = zoneId
	local z = Zones.ById[zoneId]
	return isNewIndex, if z then z.TrailName else nil
end

function IndexService.ApplyCharacterTrail(player: Player)
	local data = DataService.Get(player)
	local character = player.Character
	if not data or not character or not data.EquippedTrailZoneId then
		return
	end
	local zone = Zones.ById[data.EquippedTrailZoneId]
	if not zone then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local existing = hrp:FindFirstChild("IndexTrail")
	if existing then
		existing:Destroy()
	end
	local a0 = hrp:FindFirstChild("TrailA0") or Instance.new("Attachment")
	a0.Name = "TrailA0"
	(a0 :: Attachment).Position = Vector3.new(0, 1.2, 0)
	a0.Parent = hrp

	local a1 = hrp:FindFirstChild("TrailA1") or Instance.new("Attachment")
	a1.Name = "TrailA1"
	(a1 :: Attachment).Position = Vector3.new(0, -1.2, 0)
	a1.Parent = hrp

	local trail = Instance.new("Trail")
	trail.Name = "IndexTrail"
	trail.Attachment0 = a0 :: Attachment
	trail.Attachment1 = a1 :: Attachment
	trail.Color = ColorSequence.new(zone.TrailColor, Color3.new(1, 1, 1))
	trail.LightEmission = 0.6
	trail.Lifetime = 0.55
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Parent = hrp
end

function IndexService.EquipTrail(player: Player, zoneId: string): (boolean, string)
	local data = DataService.Get(player)
	local zone = Zones.ById[zoneId]
	if not data or not zone or not data.UnlockedTrails[zoneId] then
		return false, "Trail not unlocked yet"
	end
	data.EquippedTrailZoneId = zoneId
	DataService.MarkDirty(player)
	IndexService.ApplyCharacterTrail(player)
	return true, "Equipped " .. zone.TrailName .. "!"
end

return IndexService
