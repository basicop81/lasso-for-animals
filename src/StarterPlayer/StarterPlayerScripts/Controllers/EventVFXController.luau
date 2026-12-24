--!strict

local RunService = game:GetService("RunService")

local EventVFXController = {}

local rigPart: Part? = nil
local emitter: ParticleEmitter? = nil
local currentEventId: string? = nil

local EVENT_VFX: {
	[string]: {
		ColorA: Color3,
		ColorB: Color3,
		Rate: number,
		SpeedMin: number,
		SpeedMax: number,
		SizeStart: number,
		Accel: Vector3,
		Lifetime: number,
	},
} =
	{
		GoldenHour = {
			ColorA = Color3.fromRGB(255, 224, 58),
			ColorB = Color3.fromRGB(255, 248, 180),
			Rate = 26,
			SpeedMin = 4,
			SpeedMax = 9,
			SizeStart = 0.72,
			Accel = Vector3.new(0, -14, 0),
			Lifetime = 2.4,
		},
		LuckyStampede = {
			ColorA = Color3.fromRGB(218, 98, 255),
			ColorB = Color3.fromRGB(115, 255, 165),
			Rate = 28,
			SpeedMin = 4,
			SpeedMax = 10,
			SizeStart = 0.78,
			Accel = Vector3.new(0, -10, 0),
			Lifetime = 2.6,
		},
		WindTunnel = {
			ColorA = Color3.fromRGB(120, 232, 255),
			ColorB = Color3.new(1, 1, 1),
			Rate = 34,
			SpeedMin = 12,
			SpeedMax = 24,
			SizeStart = 0.55,
			Accel = Vector3.new(0, -2, -26),
			Lifetime = 1.6,
		},
		SupernovaStorm = {
			ColorA = Color3.fromRGB(255, 92, 182),
			ColorB = Color3.fromRGB(110, 248, 255),
			Rate = 42,
			SpeedMin = 10,
			SpeedMax = 22,
			SizeStart = 0.95,
			Accel = Vector3.new(4, -22, -8),
			Lifetime = 2.0,
		},
	}

function EventVFXController.Init()
	local part = Instance.new("Part")
	part.Name = "EventVFXRig"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(110, 1, 110)
	part.Position = Vector3.new(0, 48, 20)
	part.Parent = workspace
	rigPart = part

	local em = Instance.new("ParticleEmitter")
	em.LightEmission = 1
	em.Rate = 0
	em.Enabled = false
	em.EmissionDirection = Enum.NormalId.Bottom
	em.SpreadAngle = Vector2.new(25, 25)
	em.Parent = part
	emitter = em

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam and rigPart and currentEventId then
			rigPart.Position = cam.CFrame.Position + Vector3.new(0, 32, 26)
		end
	end)
end

function EventVFXController.SetEvent(eventId: string?)
	if currentEventId == eventId then
		return
	end
	currentEventId = eventId
	if not emitter then
		return
	end
	local cfg = eventId and EVENT_VFX[eventId]
	if not cfg then
		emitter.Enabled = false
		return
	end
	emitter.Color = ColorSequence.new(cfg.ColorA, cfg.ColorB)
	emitter.Rate = cfg.Rate
	emitter.Speed = NumberRange.new(cfg.SpeedMin, cfg.SpeedMax)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, cfg.SizeStart),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Acceleration = cfg.Accel
	emitter.Lifetime = NumberRange.new(cfg.Lifetime * 0.7, cfg.Lifetime)
	emitter.Enabled = true
end

return EventVFXController
