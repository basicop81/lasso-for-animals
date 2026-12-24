--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Types = require(ReplicatedStorage.Shared.Types)

local AudioController = require(script.Parent.AudioController)

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()

local CaptureController = {}

local currentEffectiveRange = 0
local hoverHighlight: Highlight? = nil
local hoveredModel: Model? = nil
local rangeBar: Part? = nil
local rangeBillboardLabel: TextLabel? = nil
local busy = false

function CaptureController.SetSnapshot(snap: Types.HudSnapshot)
	currentEffectiveRange = snap.EffectiveRange or (snap.Range * (1 + (snap.TrailRangeBonus or 0) / 100))

	if rangeBar then
		local maxZ = Zones.GetMaxReachZ(currentEffectiveRange)
		rangeBar.CFrame = CFrame.new(0, 0.22, maxZ)
		if rangeBillboardLabel then
			rangeBillboardLabel.Text = if snap.NextZoneName
				then "MAX REACH  •  Next: " .. snap.NextZoneName
				else "MAX REACH  •  ALL ZONES UNLOCKED!"
		end
	end
end

local function findWildAnimalModel(part: BasePart?): Model?
	if not part then
		return nil
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute("SpawnUID") ~= nil then
		return model
	end
	return nil
end

local function findDummyModel(part: BasePart?): Model?
	if not part then
		return nil
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute("DummyId") ~= nil then
		return model
	end
	return nil
end

local function punchCameraFOV()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local base = 70
	TweenService
		:Create(cam, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base + 3 })
		:Play()
	task.delay(0.12, function()
		if workspace.CurrentCamera then
			TweenService:Create(
				workspace.CurrentCamera,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ FieldOfView = base }
			):Play()
		end
	end)
end

local function spawnImpactBurst(pos: Vector3, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Speed = NumberRange.new(8, 16)
	emitter.Lifetime = NumberRange.new(0.25, 0.48)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.65),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Parent = anchor
	emitter:Emit(14)

	task.delay(0.7, function()
		anchor:Destroy()
	end)
end

local function playLassoArc(
	startPos: Vector3,
	endPos: Vector3,
	color: Color3,
	ghostColor: Color3?,
	ghostScale: Vector3?
)
	local folder = Instance.new("Folder")
	folder.Name = "LassoFX"
	folder.Parent = workspace

	local segCount = 14
	local segments = table.create(segCount)
	for i = 1, segCount do
		local seg = Instance.new("Part")
		seg.Anchored = true
		seg.CanCollide = false
		seg.Material = Enum.Material.Neon
		seg.Color = color
		seg.Size = Vector3.new(0.28, 0.28, 1)
		seg.Parent = folder
		segments[i] = seg
	end

	local loop = Instance.new("Part")
	loop.Shape = Enum.PartType.Cylinder
	loop.Anchored = true
	loop.CanCollide = false
	loop.Material = Enum.Material.Neon
	loop.Color = color
	loop.Transparency = 0.2
	loop.Size = Vector3.new(0.38, 5.0, 5.0)
	loop.Parent = folder

	local ghost: Part? = nil
	if ghostColor and ghostScale then
		local g = Instance.new("Part")
		g.Anchored = true
		g.CanCollide = false
		g.Material = Enum.Material.SmoothPlastic
		g.Color = ghostColor
		g.Size = ghostScale * 0.85
		g.Position = endPos
		g.Transparency = 1
		g.Parent = folder
		ghost = g
	end

	local arcHeight = math.clamp((endPos - startPos).Magnitude * 0.22, 8, 30)
	local outDuration = 0.26
	local reelDuration = 0.26

	local function updateRope(progress: number, isReeling: boolean)
		local tip = startPos:Lerp(endPos, progress)
		local hScale = if isReeling then 0.55 else 1.0
		tip += Vector3.new(0, math.sin(progress * math.pi) * arcHeight * hScale, 0)
		loop.CFrame = CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 7, math.pi * 0.5)

		if ghost then
			if isReeling then
				ghost.Transparency = 0.08
				ghost.CFrame = CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 5, 0)
			else
				ghost.Transparency = 1
			end
		end

		local prev = startPos
		for i = 1, segCount do
			local f = i / segCount
			local p = startPos:Lerp(tip, f)
			p += Vector3.new(0, math.sin(f * math.pi) * (arcHeight * 0.55 * progress * hScale), 0)
			local dist = (p - prev).Magnitude
			local thickness = 0.34 - (f * 0.14)
			local seg = segments[i]
			seg.Size = Vector3.new(thickness, thickness, math.max(0.1, dist))
			seg.CFrame = CFrame.lookAt((prev + p) * 0.5, p)
			prev = p
		end
	end

	task.spawn(function()
		local t0 = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - t0) / outDuration, 0, 1)
			updateRope(alpha, false)
			if alpha >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		spawnImpactBurst(endPos, color)

		t0 = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - t0) / reelDuration, 0, 1)
			updateRope(1 - alpha, true)
			if alpha >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		spawnImpactBurst(startPos, color)
		folder:Destroy()
	end)
end

function CaptureController.Init(onNotify: (string, Color3?) -> ())
	-- Live Max Reach indicator line across the corridor floor
	local bar = Instance.new("Part")
	bar.Name = "MaxReachBar"
	bar.Anchored = true
	bar.CanCollide = false
	bar.Material = Enum.Material.Neon
	bar.Color = Color3.fromRGB(90, 255, 145)
	bar.Transparency = 0.25
	bar.Size = Vector3.new(46, 0.35, 1.1)
	bar.CFrame = CFrame.new(0, 0.22, Zones.GetMaxReachZ(0))
	bar.Parent = workspace
	rangeBar = bar

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(18, 2.2)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 160
	bb.Parent = bar

	local rLbl = Instance.new("TextLabel")
	rLbl.Size = UDim2.fromScale(1, 1)
	rLbl.BackgroundTransparency = 1
	rLbl.Font = Enum.Font.FredokaOne
	rLbl.TextScaled = true
	rLbl.TextColor3 = Color3.fromRGB(115, 255, 160)
	rLbl.TextStrokeTransparency = 0.2
	rLbl.Text = "MAX REACH"
	rLbl.Parent = bb
	rangeBillboardLabel = rLbl

	-- Create hover highlight
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.6
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = false
	hl.Parent = localPlayer:WaitForChild("PlayerGui")
	hoverHighlight = hl

	-- Listen for lasso visuals from all players
	Remotes.Event("LassoVisual").OnClientEvent:Connect(
		function(
			userId: number,
			startPos: Vector3,
			targetPos: Vector3,
			color: Color3,
			ghostColor: Color3?,
			ghostScale: Vector3?
		)
			playLassoArc(startPos, targetPos, color, ghostColor, ghostScale)
			if userId == localPlayer.UserId then
				AudioController.Play("Throw")
				punchCameraFOV()
			end
		end
	)

	-- Update hover highlight & subtle reach-bar pulse every frame
	local pulseT = 0
	RunService.RenderStepped:Connect(function(dt: number)
		pulseT += dt
		if rangeBar then
			rangeBar.Transparency = 0.2 + math.sin(pulseT * 4) * 0.14
		end
		if not hoverHighlight then
			return
		end
		local target = mouse.Target
		local animalModel = findWildAnimalModel(target)
		if animalModel then
			hoveredModel = animalModel
			hoverHighlight.Adornee = animalModel
			hoverHighlight.Enabled = true
			local zoneId = animalModel:GetAttribute("ZoneId")
			local inRange = typeof(zoneId) == "string" and Zones.CanReachZone(currentEffectiveRange, zoneId)
			local col = if inRange then Color3.fromRGB(85, 255, 115) else Color3.fromRGB(255, 85, 85)
			hoverHighlight.FillColor = col
			hoverHighlight.OutlineColor = col
		else
			hoveredModel = nil
			hoverHighlight.Enabled = false
		end
	end)

	-- Left-click / tap to throw lasso or train dummy
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		if busy then
			return
		end

		local target = mouse.Target
		local animalModel = hoveredModel or findWildAnimalModel(target)
		if animalModel then
			local uid = animalModel:GetAttribute("SpawnUID")
			if typeof(uid) == "string" then
				busy = true
				task.spawn(function()
					local result = Remotes.Function("AttemptLassoCapture"):InvokeServer(uid)
					if result and not result.Success and result.Reason then
						AudioController.Play("Error")
						onNotify(result.Reason, Color3.fromRGB(255, 130, 115))
					end
					busy = false
				end)
			end
			return
		end

		local dummyModel = findDummyModel(target)
		if dummyModel then
			local dummyId = dummyModel:GetAttribute("DummyId")
			if typeof(dummyId) == "string" then
				task.spawn(function()
					local ok, msg = Remotes.Function("TrainOnDummy"):InvokeServer(dummyId)
					if ok then
						AudioController.Play("DummyHit")
						spawnImpactBurst(
							dummyModel:GetPivot().Position + Vector3.new(0, 2, 0),
							Color3.fromRGB(115, 225, 255)
						)
					elseif msg and msg ~= "Cooldown" then
						AudioController.Play("Error")
						onNotify(msg, Color3.fromRGB(255, 130, 115))
					end
				end)
			end
		end
	end)
end

return CaptureController
