--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Types = require(ReplicatedStorage.Shared.Types)

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()

local CaptureController = {}

local currentEffectiveRange = 0
local hoverHighlight: Highlight? = nil
local hoveredModel: Model? = nil
local busy = false

function CaptureController.SetSnapshot(snap: Types.HudSnapshot)
	currentEffectiveRange = snap.Range * (1 + (snap.TrailRangeBonus or 0) / 100)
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

local function playLassoArc(startPos: Vector3, endPos: Vector3, color: Color3)
	-- Animated parabolic rope + spinning lasso loop
	local folder = Instance.new("Folder")
	folder.Name = "LassoFX"
	folder.Parent = workspace

	local segCount = 12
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
	loop.Transparency = 0.25
	loop.Size = Vector3.new(0.35, 4.6, 4.6)
	loop.Parent = folder

	local arcHeight = math.clamp((endPos - startPos).Magnitude * 0.22, 8, 28)
	local outDuration = 0.28
	local reelDuration = 0.24

	local function updateRope(progress: number)
		local tip = startPos:Lerp(endPos, progress)
		tip += Vector3.new(0, math.sin(progress * math.pi) * arcHeight, 0)
		loop.CFrame = CFrame.new(tip) * CFrame.Angles(0, progress * math.pi * 6, math.pi * 0.5)

		local prev = startPos
		for i = 1, segCount do
			local f = i / segCount
			local p = startPos:Lerp(tip, f)
			p += Vector3.new(0, math.sin(f * math.pi) * (arcHeight * 0.55 * progress), 0)
			local dist = (p - prev).Magnitude
			local seg = segments[i]
			seg.Size = Vector3.new(0.26, 0.26, math.max(0.1, dist))
			seg.CFrame = CFrame.lookAt((prev + p) * 0.5, p)
			prev = p
		end
	end

	task.spawn(function()
		local t0 = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - t0) / outDuration, 0, 1)
			updateRope(alpha)
			if alpha >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		t0 = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - t0) / reelDuration, 0, 1)
			updateRope(1 - alpha)
			if alpha >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		folder:Destroy()
	end)
end

function CaptureController.Init(onNotify: (string, Color3?) -> ())
	-- Create hover highlight
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.65
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = false
	hl.Parent = localPlayer:WaitForChild("PlayerGui")
	hoverHighlight = hl

	-- Listen for lasso visuals from all players
	Remotes.Event("LassoVisual").OnClientEvent
		:Connect(function(_userId: number, startPos: Vector3, targetPos: Vector3, color: Color3)
			playLassoArc(startPos, targetPos, color)
		end)

	-- Update hover highlight every frame
	RunService.RenderStepped:Connect(function()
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

	-- Left-click to throw lasso or train dummy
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
					if not ok and msg and msg ~= "Cooldown" then
						onNotify(msg, Color3.fromRGB(255, 130, 115))
					end
				end)
			end
		end
	end)
end

return CaptureController
