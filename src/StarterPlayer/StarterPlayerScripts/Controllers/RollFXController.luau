--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage.Shared.Types)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local AudioController = require(script.Parent.AudioController)

local RollFXController = {}

local rootGui: ScreenGui? = nil
local card: Frame? = nil
local stroke: UIStroke? = nil
local titleLbl: TextLabel? = nil
local metaLbl: TextLabel? = nil
local diceRow: Frame? = nil
local incomeLbl: TextLabel? = nil
local badgeLbl: TextLabel? = nil
local announceBanner: Frame? = nil
local announceLbl: TextLabel? = nil
local announceStroke: UIStroke? = nil
local currentHideToken = 0
local currentAnnounceToken = 0

local DICE_COLORS: { [Types.DiceType]: Color3 } = {
	Normal = Color3.fromRGB(224, 228, 238),
	Golden = Color3.fromRGB(255, 212, 52),
	Rainbow = Color3.fromRGB(228, 108, 255),
}

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 92, 118),
	Color3.fromRGB(255, 222, 62),
	Color3.fromRGB(92, 248, 138),
	Color3.fromRGB(82, 198, 255),
	Color3.fromRGB(218, 112, 255),
}

local function spawnUIConfetti(centerFrame: Frame, count: number)
	if not rootGui then
		return
	end
	local cx = centerFrame.AbsolutePosition.X + centerFrame.AbsoluteSize.X * 0.5
	local cy = centerFrame.AbsolutePosition.Y + centerFrame.AbsoluteSize.Y * 0.45

	for i = 1, count do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.fromOffset(math.random(8, 13), math.random(8, 13))
		piece.Position = UDim2.fromOffset(cx, cy)
		piece.BackgroundColor3 = CONFETTI_COLORS[(i % #CONFETTI_COLORS) + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 20
		piece.Parent = rootGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = piece

		local angle = math.random() * math.pi * 2
		local dist = math.random(95, 230)
		local targetPos = UDim2.fromOffset(cx + math.cos(angle) * dist, cy + math.sin(angle) * dist + 55)
		TweenService:Create(piece, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = targetPos,
			Rotation = piece.Rotation + math.random(-220, 220),
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.75, function()
			piece:Destroy()
		end)
	end
end

function RollFXController.Init(parentGui: ScreenGui)
	rootGui = parentGui

	-- Animated Dice Roll Catch Card
	local f = Instance.new("Frame")
	f.Name = "CaptureCard"
	f.Size = UDim2.fromOffset(420, 178)
	f.Position = UDim2.new(0.5, -210, 0.16, 0)
	f.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	f.BackgroundTransparency = 0.05
	f.Visible = false
	f.ZIndex = 10
	f.Parent = parentGui
	card = f

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = f

	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = Color3.fromRGB(255, 215, 75)
	s.Parent = f
	stroke = s

	local fGrad = Instance.new("UIGradient")
	fGrad.Rotation = 90
	fGrad.Color = ColorSequence.new(Color3.fromRGB(40, 48, 72), Color3.fromRGB(16, 20, 32))
	fGrad.Parent = f

	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.new(1, -12, 0.34, 0)
	sheen.Position = UDim2.fromOffset(6, 4)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 0.88
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 10
	sheen.Parent = f
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 14)
	sc.Parent = sheen

	local cScale = Instance.new("UIScale")
	cScale.Scale = 1
	cScale.Parent = f

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 0, 38)
	t.Position = UDim2.fromOffset(12, 12)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.ZIndex = 11
	t.Parent = f
	titleLbl = t

	local m = Instance.new("TextLabel")
	m.Size = UDim2.new(1, -24, 0, 24)
	m.Position = UDim2.fromOffset(12, 52)
	m.BackgroundTransparency = 1
	m.Font = Enum.Font.GothamBold
	m.TextScaled = true
	m.TextColor3 = Color3.fromRGB(205, 215, 235)
	m.ZIndex = 11
	m.Parent = f
	metaLbl = m

	local dRow = Instance.new("Frame")
	dRow.Size = UDim2.new(1, -24, 0, 44)
	dRow.Position = UDim2.fromOffset(12, 82)
	dRow.BackgroundTransparency = 1
	dRow.ZIndex = 11
	dRow.Parent = f
	diceRow = dRow

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 10)
	list.Parent = dRow

	local inc = Instance.new("TextLabel")
	inc.Size = UDim2.new(1, -24, 0, 28)
	inc.Position = UDim2.fromOffset(12, 134)
	inc.BackgroundTransparency = 1
	inc.Font = Enum.Font.FredokaOne
	inc.TextScaled = true
	inc.TextColor3 = Color3.fromRGB(105, 255, 125)
	inc.TextStrokeTransparency = 0.2
	inc.ZIndex = 11
	inc.Parent = f
	incomeLbl = inc

	local b = Instance.new("TextLabel")
	b.Size = UDim2.fromOffset(172, 26)
	b.Position = UDim2.new(1, -178, 0, -14)
	b.BackgroundColor3 = Color3.fromRGB(255, 185, 35)
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.TextColor3 = Color3.fromRGB(25, 25, 25)
	b.Visible = false
	b.ZIndex = 12
	b.Parent = f
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 8)
	bc.Parent = b
	badgeLbl = b

	-- Rare Catch Server-Wide Announcement Banner
	local ab = Instance.new("Frame")
	ab.Name = "RareAnnouncement"
	ab.Size = UDim2.fromOffset(520, 42)
	ab.Position = UDim2.new(0.5, -260, 0, -60)
	ab.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
	ab.Visible = false
	ab.ZIndex = 25
	ab.Parent = parentGui
	local abc = Instance.new("UICorner")
	abc.CornerRadius = UDim.new(0, 12)
	abc.Parent = ab
	local abs = Instance.new("UIStroke")
	abs.Thickness = 3
	abs.Color = Color3.fromRGB(255, 215, 65)
	abs.Parent = ab
	announceBanner = ab
	announceStroke = abs

	local al = Instance.new("TextLabel")
	al.Size = UDim2.new(1, -24, 1, -8)
	al.Position = UDim2.fromOffset(12, 4)
	al.BackgroundTransparency = 1
	al.Font = Enum.Font.FredokaOne
	al.TextScaled = true
	al.TextColor3 = Color3.fromRGB(255, 232, 95)
	al.TextStrokeTransparency = 0.15
	al.ZIndex = 26
	al.Parent = ab
	announceLbl = al
end

function RollFXController.ShowAnnouncement(message: string, color: Color3?)
	if not announceBanner or not announceLbl or not announceStroke then
		return
	end
	currentAnnounceToken += 1
	local myToken = currentAnnounceToken

	local accent = color or Color3.fromRGB(255, 215, 65)
	announceLbl.Text = message
	announceLbl.TextColor3 = accent
	announceStroke.Color = accent
	announceBanner.Visible = true
	announceBanner.Position = UDim2.new(0.5, -260, 0, -60)

	AudioController.Play("Announcement")
	TweenService:Create(announceBanner, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -260, 0, 138),
	}):Play()

	task.delay(4.2, function()
		if currentAnnounceToken == myToken and announceBanner then
			TweenService:Create(announceBanner, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, -260, 0, -60),
			}):Play()
			task.delay(0.3, function()
				if currentAnnounceToken == myToken and announceBanner then
					announceBanner.Visible = false
				end
			end)
		end
	end)
end

function RollFXController.ShowCapture(result: Types.CaptureResult)
	if not card or not titleLbl or not metaLbl or not diceRow or not incomeLbl or not badgeLbl or not result.Animal then
		return
	end
	currentHideToken += 1
	local myToken = currentHideToken

	local animal = result.Animal
	local rarityColor = Multipliers.RarityColors[result.Rarity or "Common"] or Color3.new(1, 1, 1)
	local mutColor = if animal.Mutation ~= "None" then Multipliers.GetMutationColor(animal.Mutation) else rarityColor

	-- Reset card for exciting tumbling dice reveal!
	titleLbl.Text = "ROLLING LUCK..."
	titleLbl.TextColor3 = Color3.fromRGB(255, 232, 95)
	metaLbl.Text = result.ZoneName or ""
	incomeLbl.Text = ""
	badgeLbl.Visible = false
	if stroke then
		stroke.Color = Color3.fromRGB(255, 215, 75)
	end

	for _, child in diceRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local pills: { { Label: TextLabel, Roll: Types.DiceRollResult } } = {}
	if result.DiceRolls then
		for _, roll in result.DiceRolls do
			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.new(0, 102, 1, 0)
			pill.BackgroundColor3 = DICE_COLORS[roll.DiceType] or Color3.new(1, 1, 1)
			pill.Font = Enum.Font.GothamBlack
			pill.TextColor3 = Color3.fromRGB(18, 20, 28)
			pill.TextScaled = true
			pill.Text = "D?"
			pill.ZIndex = 12
			pill.Parent = diceRow

			local pc = Instance.new("UICorner")
			pc.CornerRadius = UDim.new(0, 10)
			pc.Parent = pill

			local ps = Instance.new("UIStroke")
			ps.Thickness = 3
			ps.Color = Color3.fromRGB(14, 16, 26)
			ps.Parent = pill

			table.insert(pills, { Label = pill, Roll = roll })
		end
	end

	card.Visible = true
	card.Position = UDim2.new(0.5, -210, 0.09, 0)
	TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -210, 0.16, 0),
	}):Play()

	-- Tumbling dice animation!
	task.spawn(function()
		local ticks = 5
		for _ = 1, ticks do
			if currentHideToken ~= myToken then
				return
			end
			for _, item in pills do
				item.Label.Text = "D" .. tostring(math.random(1, 6))
			end
			AudioController.Play("DiceTick")
			task.wait(0.065)
		end

		if currentHideToken ~= myToken then
			return
		end

		-- Lock each die sequentially with a punch pop!
		for _, item in pills do
			if currentHideToken ~= myToken then
				return
			end
			item.Label.Text = string.format("D%d  %.1fx", item.Roll.RolledValue, item.Roll.Multiplier)
			item.Label.Size = UDim2.new(0, 114, 1.16, 0)
			TweenService:Create(item.Label, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, 102, 1, 0),
			}):Play()
			AudioController.Play("DiceLock")
			task.wait(0.09)
		end

		if currentHideToken ~= myToken then
			return
		end

		-- Final reveal!
		local mutPrefix = if animal.Mutation ~= "None" then animal.Mutation .. " " else ""
		titleLbl.Text = string.format("%s%s (%s)", mutPrefix, result.AnimalName or "Animal", result.Rarity or "Common")
		titleLbl.TextColor3 = rarityColor
		if stroke then
			stroke.Color = mutColor
		end
		metaLbl.Text = string.format(
			"Size: %s (%dx)  •  Luck: %.2fx  •  %s",
			animal.Size,
			Multipliers.GetSizeMultiplier(animal.Size),
			result.TotalLuck or 1,
			result.ZoneName or ""
		)
		incomeLbl.Text = "Earns " .. FormatNumber.PerSec(animal.IncomePerSec)

		if result.CompletedZoneTrail then
			badgeLbl.Text = "TRAIL: " .. result.CompletedZoneTrail
			badgeLbl.BackgroundColor3 = Color3.fromRGB(85, 255, 200)
			badgeLbl.Visible = true
		elseif result.IsNewIndex then
			badgeLbl.Text = "NEW INDEX!"
			badgeLbl.BackgroundColor3 = Color3.fromRGB(255, 212, 52)
			badgeLbl.Visible = true
		end

		local isExciting = animal.Mutation ~= "None"
			or animal.Size ~= "Normal"
			or result.Rarity == "Rare"
			or result.Rarity == "Epic"
			or result.Rarity == "Legendary"
			or result.Rarity == "Mythic"
			or result.Rarity == "Secret"
			or result.Rarity == "Divine"
			or result.Rarity == "Cosmic"
			or result.Rarity == "Infinite"
			or result.CompletedZoneTrail ~= nil
		if isExciting then
			spawnUIConfetti(card, 28)
			local cs = card:FindFirstChildOfClass("UIScale")
			if cs then
				cs.Scale = 1.09
				TweenService:Create(cs, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Scale = 1,
				}):Play()
			end
		end

		task.delay(2.7, function()
			if currentHideToken == myToken and card then
				card.Visible = false
			end
		end)
	end)
end

return RollFXController
