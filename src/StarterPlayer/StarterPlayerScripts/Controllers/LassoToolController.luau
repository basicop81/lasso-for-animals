--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local Types = require(ReplicatedStorage.Shared.Types)

local localPlayer = Players.LocalPlayer

local LassoToolController = {}

local currentLassoId = "Twine"
local lassoFolder: Folder? = nil
local ringParts: { Part } = {}
local handlePart: Part? = nil
local whipBoostUntil = 0
local spinAngle = 0
local auraEmitter: ParticleEmitter? = nil
local auraLight: PointLight? = nil

local RING_SEGMENTS = 12

local function getHandPart(char: Model): BasePart?
	return (
		char:FindFirstChild("RightHand")
		or char:FindFirstChild("Right Arm")
		or char:FindFirstChild("HumanoidRootPart")
	) :: BasePart?
end

local function applyLassoVisuals()
	local cfg = Lassos.ById[currentLassoId] or Lassos.List[1]
	local color = cfg.RopeColor
	local rarityColor = Multipliers.RarityColors[cfg.Rarity] or color
	local isHighTier = cfg.Order >= 4
	local mat = if cfg.Order >= 3 then Enum.Material.Neon else Enum.Material.Fabric

	if handlePart then
		handlePart.Color = color
	end
	for _, seg in ringParts do
		seg.Color = color
		seg.Material = mat
	end
	if auraEmitter then
		auraEmitter.Enabled = isHighTier
		auraEmitter.Color = ColorSequence.new(rarityColor, Color3.new(1, 1, 1))
	end
	if auraLight then
		auraLight.Enabled = cfg.Order >= 5
		auraLight.Color = rarityColor
	end
end

local function rebuildLassoModel()
	if lassoFolder then
		lassoFolder:Destroy()
	end
	table.clear(ringParts)

	local folder = Instance.new("Folder")
	folder.Name = "HeldLassoFX"
	folder.Parent = workspace
	lassoFolder = folder

	local handle = Instance.new("Part")
	handle.Name = "LassoGrip"
	handle.Anchored = true
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.CastShadow = false
	handle.Material = Enum.Material.Fabric
	handle.Size = Vector3.new(0.45, 0.9, 0.45)
	handle.Parent = folder
	handlePart = handle

	local radius = 1.65
	local segLen = (2 * math.pi * radius) / RING_SEGMENTS + 0.14
	for i = 1, RING_SEGMENTS do
		local seg = Instance.new("Part")
		seg.Name = "LoopSeg_" .. tostring(i)
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.CastShadow = false
		seg.Size = Vector3.new(0.22, 0.22, segLen)
		seg.Parent = folder
		table.insert(ringParts, seg)
	end

	-- Optional glowing aura emitter & light on loop center
	local centerSeg = ringParts[1]
	if centerSeg then
		local em = Instance.new("ParticleEmitter")
		em.LightEmission = 0.9
		em.Rate = 10
		em.Lifetime = NumberRange.new(0.35, 0.65)
		em.Speed = NumberRange.new(0.8, 2.2)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 0),
		})
		em.Enabled = false
		em.Parent = centerSeg
		auraEmitter = em

		local light = Instance.new("PointLight")
		light.Brightness = 1.5
		light.Range = 7
		light.Enabled = false
		light.Parent = centerSeg
		auraLight = light
	end

	applyLassoVisuals()
end

function LassoToolController.SetSnapshot(snap: Types.HudSnapshot)
	if snap.EquippedLassoId and snap.EquippedLassoId ~= currentLassoId then
		currentLassoId = snap.EquippedLassoId
		applyLassoVisuals()
	end
end

function LassoToolController.TriggerWhip()
	whipBoostUntil = os.clock() + 0.42
end

function LassoToolController.Init()
	rebuildLassoModel()

	RunService.RenderStepped:Connect(function(dt: number)
		local char = localPlayer.Character
		local hand = char and getHandPart(char)
		if not hand or not handlePart then
			return
		end

		local isWhipping = os.clock() < whipBoostUntil
		local speed = if isWhipping then 19 else 5.5
		spinAngle += dt * speed

		-- Keep lasso grip snug in right hand
		local gripCF = hand.CFrame * CFrame.new(0, -0.35, -0.45)
		handlePart.CFrame = gripCF

		-- Hovering spinning loop beside/above shoulder (tilts forward on whip throw!)
		local loopTilt = if isWhipping then math.rad(-42) else math.rad(16)
		local loopCenterCF = hand.CFrame
			* CFrame.new(0.55, if isWhipping then 2.4 else 1.75, if isWhipping then -1.2 else -0.5)
			* CFrame.Angles(loopTilt, spinAngle, math.sin(spinAngle * 0.5) * 0.14)

		local radius = if isWhipping then 2.05 else 1.65
		for i, seg in ringParts do
			local a = ((i - 1) / RING_SEGMENTS) * math.pi * 2
			local x = math.cos(a) * radius
			local z = math.sin(a) * radius
			local pos = (loopCenterCF * CFrame.new(x, 0, z)).Position
			local nextA = (i / RING_SEGMENTS) * math.pi * 2
			local nextPos = (loopCenterCF * CFrame.new(math.cos(nextA) * radius, 0, math.sin(nextA) * radius)).Position
			seg.CFrame = CFrame.lookAt(pos, nextPos)
		end
	end)
end

return LassoToolController
