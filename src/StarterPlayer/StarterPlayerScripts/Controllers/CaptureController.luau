--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Types = require(ReplicatedStorage.Shared.Types)

local AudioController = require(script.Parent.AudioController)
local LassoToolController = require(script.Parent.LassoToolController)

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()

local CaptureController = {}

local currentEffectiveRange = 0
local currentLassoColor = Color3.fromRGB(210, 175, 115)
local hoverHighlight: Highlight? = nil
local hoveredModel: Model? = nil
local rangeBar: Part? = nil
local rangeBillboardLabel: TextLabel? = nil
local busy = false
local isPointerDown = false
local fireDummyBasePos: Vector3? = nil

local AIM_ASSIST_RADIUS = 7.5 -- Generous magnetic snap when throwing near a pet!

function CaptureController.SetSnapshot(snap: Types.HudSnapshot)
	currentEffectiveRange = snap.EffectiveRange or (snap.Range * (1 + (snap.TrailRangeBonus or 0) / 100))
	local lasso = Lassos.ById[snap.EquippedLassoId]
	if lasso then
		currentLassoColor = lasso.RopeColor
	end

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

function CaptureController.SpawnFloatingText(worldPos: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	local jitter = Vector3.new((math.random() - 0.5) * 2.4, 0, (math.random() - 0.5) * 1.4)
	anchor.Position = worldPos + jitter
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7.5, 2.4)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.08
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 14, 18)
	lbl.Parent = bb

	TweenService:Create(anchor, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 5.2, 0),
	}):Play()
	task.delay(0.35, function()
		TweenService:Create(lbl, TweenInfo.new(0.4, Enum.EasingStyle.Linear), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end)
	task.delay(0.8, function()
		anchor:Destroy()
	end)
end

-- Walk UP the entire ancestor chain so nested MeshPart models (e.g. body -> body_geom) ALWAYS resolve!
local function findWildAnimalModel(inst: Instance?): Model?
	local curr = inst
	while curr and curr ~= workspace do
		if curr:IsA("Model") and curr:GetAttribute("SpawnUID") ~= nil then
			return curr
		end
		curr = curr.Parent
	end
	return nil
end

local function findNearestAnimalToPoint(point: Vector3, maxRadius: number): Model?
	local lw = workspace:FindFirstChild("LassoWorld")
	local folder = lw and lw:FindFirstChild("WildAnimals")
	if not folder then
		return nil
	end
	local best: Model? = nil
	local bestDist = maxRadius
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("SpawnUID") ~= nil then
			local dist = (child:GetPivot().Position - point).Magnitude
			if dist < bestDist then
				bestDist = dist
				best = child
			end
		end
	end
	return best
end

local function findDummyModel(inst: Instance?): Model?
	local curr = inst
	while curr and curr ~= workspace do
		if
			(curr:IsA("Model") or curr:IsA("ProceduralModel"))
			and (curr:GetAttribute("DummyId") ~= nil or curr.Name == "HeroFireDummy")
		then
			return curr :: Model
		end
		curr = curr.Parent
	end
	return nil
end

local function raycastMouseIgnoreFX(): (BasePart?, Vector3?)
	local cam = workspace.CurrentCamera
	if not cam then
		return nil, nil
	end
	local loc = UserInputService:GetMouseLocation()
	local unitRay = cam:ViewportPointToRay(loc.X, loc.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excludes: { Instance } = {}
	if localPlayer.Character then
		table.insert(excludes, localPlayer.Character)
	end
	for _, name in { "HeldLassoFX", "LassoFX", "MaxReachBar" } do
		local fx = workspace:FindFirstChild(name)
		if fx then
			table.insert(excludes, fx)
		end
	end
	local lw = workspace:FindFirstChild("LassoWorld")
	if lw then
		for _, name in { "ThrowLineGlow", "ThrowLineCore" } do
			local tl = lw:FindFirstChild(name)
			if tl then
				table.insert(excludes, tl)
			end
		end
	end
	params.FilterDescendantsInstances = excludes

	local res = workspace:Raycast(unitRay.Origin, unitRay.Direction * 1200, params)
	if res then
		return res.Instance, res.Position
	end
	return nil, unitRay.Origin + unitRay.Direction * 90
end

local function punchCameraFOV()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local base = 70
	TweenService:Create(cam, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = base + 3,
	}):Play()
	task.delay(0.12, function()
		if workspace.CurrentCamera then
			TweenService
				:Create(workspace.CurrentCamera, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					FieldOfView = base,
				})
				:Play()
		end
	end)
end

local function spawnImpactBurst(pos: Vector3, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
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
	ghostScale: Vector3?,
	animalId: string?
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
		seg.CanQuery = false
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
	loop.CanQuery = false
	loop.Material = Enum.Material.Neon
	loop.Color = color
	loop.Transparency = 0.2
	loop.Size = Vector3.new(0.38, 5.2, 5.2)
	loop.Parent = folder

	-- Reel back the REAL sculpted 3D animal mesh when available!
	local ghostModel: Model? = nil
	local ghostPart: Part? = nil
	local heroFolder = ReplicatedStorage:FindFirstChild("HeroAnimalMeshes")
	local heroTemplate = heroFolder and animalId and heroFolder:FindFirstChild(animalId)
	if heroTemplate and heroTemplate:IsA("Model") then
		local cloned = heroTemplate:Clone()
		for _, d in cloned:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		cloned:ScaleTo(0.85)
		cloned:PivotTo(CFrame.new(endPos))
		cloned.Parent = folder
		ghostModel = cloned
	elseif ghostColor and ghostScale then
		local g = Instance.new("Part")
		g.Anchored = true
		g.CanCollide = false
		g.CanQuery = false
		g.Material = Enum.Material.SmoothPlastic
		g.Color = ghostColor
		g.Size = ghostScale * 0.85
		g.Position = endPos
		g.Transparency = 1
		g.Parent = folder
		ghostPart = g
	end

	local arcHeight = math.clamp((endPos - startPos).Magnitude * 0.22, 8, 30)
	local outDuration = 0.24
	local reelDuration = 0.24

	local function updateRope(progress: number, isReeling: boolean)
		local tip = startPos:Lerp(endPos, progress)
		local hScale = if isReeling then 0.55 else 1.0
		tip += Vector3.new(0, math.sin(progress * math.pi) * arcHeight * hScale, 0)
		loop.CFrame = CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 7, math.pi * 0.5)

		if ghostModel then
			if isReeling then
				ghostModel:PivotTo(CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 6, 0))
			end
		elseif ghostPart then
			if isReeling then
				ghostPart.Transparency = 0.08
				ghostPart.CFrame = CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 5, 0)
			else
				ghostPart.Transparency = 1
			end
		end

		local prev = startPos
		for i = 1, segCount do
			local f = i / segCount
			local p = startPos:Lerp(tip, f)
			p += Vector3.new(0, math.sin(f * math.pi) * (arcHeight * 0.55 * progress * hScale), 0)
			local dist = (p - prev).Magnitude
			local thickness = 0.36 - (f * 0.14)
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
	bar.CanQuery = false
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

	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.55
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = false
	hl.Parent = localPlayer:WaitForChild("PlayerGui")
	hoverHighlight = hl

	Remotes.Event("LassoVisual").OnClientEvent:Connect(
		function(
			userId: number,
			startPos: Vector3,
			targetPos: Vector3,
			color: Color3,
			ghostColor: Color3?,
			ghostScale: Vector3?,
			animalId: string?
		)
			playLassoArc(startPos, targetPos, color, ghostColor, ghostScale, animalId)
			if userId == localPlayer.UserId then
				AudioController.Play("Throw")
				LassoToolController.TriggerWhip()
				punchCameraFOV()
			end
		end
	)

	local pulseT = 0
	RunService.RenderStepped:Connect(function(dt: number)
		pulseT += dt
		if rangeBar then
			rangeBar.Transparency = 0.2 + math.sin(pulseT * 4) * 0.14
		end
		local lw = workspace:FindFirstChild("LassoWorld")
		local fireDummy = lw and lw:FindFirstChild("HeroFireDummy")
		if fireDummy and fireDummy:IsA("Model") then
			if not fireDummyBasePos then
				fireDummyBasePos = fireDummy:GetPivot().Position
			end
			local bobY = math.sin(pulseT * 3.1) * 0.55
			fireDummy:PivotTo(
				CFrame.new(fireDummyBasePos + Vector3.new(0, bobY, 0))
					* CFrame.Angles(0, math.sin(pulseT * 1.4) * 0.18, 0)
			)
		end

		if not hoverHighlight then
			return
		end
		local hitPart, hitPos = raycastMouseIgnoreFX()
		local animalModel = findWildAnimalModel(hitPart)
			or (hitPos and findNearestAnimalToPoint(hitPos, AIM_ASSIST_RADIUS))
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

	local function executePrimaryAction()
		if busy then
			return
		end

		local hitPart, hitPos = raycastMouseIgnoreFX()
		local animalModel = hoveredModel
			or findWildAnimalModel(hitPart)
			or (hitPos and findNearestAnimalToPoint(hitPos, AIM_ASSIST_RADIUS))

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

		local dummyModel = findDummyModel(hitPart or mouse.Target)
		if dummyModel then
			local dummyId = dummyModel:GetAttribute("DummyId")
			if dummyModel.Name == "HeroFireDummy" and typeof(dummyId) ~= "string" then
				dummyId = "BEST"
			end
			if typeof(dummyId) == "string" then
				LassoToolController.TriggerWhip()
				task.spawn(function()
					local ok, msg = Remotes.Function("TrainOnDummy"):InvokeServer(dummyId)
					if ok then
						AudioController.Play("DummyHit")
						local hp = dummyModel:GetPivot().Position + Vector3.new(0, 3.2, 0)
						spawnImpactBurst(hp, Color3.fromRGB(255, 165, 45))
						CaptureController.SpawnFloatingText(hp, msg or "+Range!", Color3.fromRGB(255, 224, 65))
					elseif msg and msg ~= "Cooldown" then
						AudioController.Play("Error")
						onNotify(msg, Color3.fromRGB(255, 120, 115))
					end
				end)
			end
			return
		end

		if hitPos and hitPos.Z > 18 then
			local char = localPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				busy = true
				local startPos = hrp.Position + Vector3.new(0, 1.5, 0)
				local clampedDist = math.min((hitPos - startPos).Magnitude, 110)
				local target = startPos + (hitPos - startPos).Unit * clampedDist
				AudioController.Play("Throw")
				LassoToolController.TriggerWhip()
				playLassoArc(startPos, target, currentLassoColor, nil, nil, nil)
				task.delay(0.5, function()
					busy = false
				end)
			end
		end
	end

	-- Left-click / tap + HOLD-TO-THROW / AUTO-TRAIN loop!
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
		isPointerDown = true
		executePrimaryAction()
		task.spawn(function()
			while isPointerDown do
				task.wait(0.28)
				if isPointerDown then
					executePrimaryAction()
				end
			end
		end)
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			isPointerDown = false
		end
	end)
end

return CaptureController
