--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage.Shared.Types)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local RollFXController = {}

local card: Frame? = nil
local stroke: UIStroke? = nil
local titleLbl: TextLabel? = nil
local metaLbl: TextLabel? = nil
local diceRow: Frame? = nil
local incomeLbl: TextLabel? = nil
local badgeLbl: TextLabel? = nil
local currentHideToken = 0

local DICE_COLORS: { [Types.DiceType]: Color3 } = {
	Normal = Color3.fromRGB(220, 225, 235),
	Golden = Color3.fromRGB(255, 210, 55),
	Rainbow = Color3.fromRGB(225, 105, 255),
}

function RollFXController.Init(parentGui: ScreenGui)
	local f = Instance.new("Frame")
	f.Name = "CaptureCard"
	f.Size = UDim2.fromOffset(410, 170)
	f.Position = UDim2.new(0.5, -205, 0.16, 0)
	f.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	f.BackgroundTransparency = 0.06
	f.Visible = false
	f.Parent = parentGui
	card = f

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = f

	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(255, 215, 75)
	s.Parent = f
	stroke = s

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 0, 36)
	t.Position = UDim2.fromOffset(12, 12)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = f
	titleLbl = t

	local m = Instance.new("TextLabel")
	m.Size = UDim2.new(1, -24, 0, 22)
	m.Position = UDim2.fromOffset(12, 50)
	m.BackgroundTransparency = 1
	m.Font = Enum.Font.GothamBold
	m.TextScaled = true
	m.TextColor3 = Color3.fromRGB(205, 215, 235)
	m.Parent = f
	metaLbl = m

	local dRow = Instance.new("Frame")
	dRow.Size = UDim2.new(1, -24, 0, 42)
	dRow.Position = UDim2.fromOffset(12, 78)
	dRow.BackgroundTransparency = 1
	dRow.Parent = f
	diceRow = dRow

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.Parent = dRow

	local inc = Instance.new("TextLabel")
	inc.Size = UDim2.new(1, -24, 0, 28)
	inc.Position = UDim2.fromOffset(12, 128)
	inc.BackgroundTransparency = 1
	inc.Font = Enum.Font.FredokaOne
	inc.TextScaled = true
	inc.TextColor3 = Color3.fromRGB(115, 255, 130)
	inc.Parent = f
	incomeLbl = inc

	local b = Instance.new("TextLabel")
	b.Size = UDim2.fromOffset(165, 26)
	b.Position = UDim2.new(1, -172, 0, -14)
	b.BackgroundColor3 = Color3.fromRGB(255, 185, 35)
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.TextColor3 = Color3.fromRGB(25, 25, 25)
	b.Visible = false
	b.Parent = f
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 8)
	bc.Parent = b
	badgeLbl = b
end

function RollFXController.ShowCapture(result: Types.CaptureResult)
	if not card or not titleLbl or not metaLbl or not diceRow or not incomeLbl or not badgeLbl or not result.Animal then
		return
	end
	currentHideToken += 1
	local myToken = currentHideToken

	local animal = result.Animal
	local rarityColor = Multipliers.RarityColors[result.Rarity or "Common"] or Color3.new(1, 1, 1)
	local mutPrefix = if animal.Mutation ~= "None" then animal.Mutation .. " " else ""
	titleLbl.Text = string.format("%s%s (%s)", mutPrefix, result.AnimalName or "Animal", result.Rarity or "Common")
	titleLbl.TextColor3 = rarityColor
	if stroke then
		stroke.Color = if animal.Mutation ~= "None" then Multipliers.GetMutationColor(animal.Mutation) else rarityColor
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
		badgeLbl.BackgroundColor3 = Color3.fromRGB(255, 210, 55)
		badgeLbl.Visible = true
	else
		badgeLbl.Visible = false
	end

	for _, child in diceRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if result.DiceRolls then
		for _, roll in result.DiceRolls do
			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.new(0, 96, 1, 0)
			pill.BackgroundColor3 = DICE_COLORS[roll.DiceType] or Color3.new(1, 1, 1)
			pill.Font = Enum.Font.GothamBlack
			pill.TextColor3 = Color3.fromRGB(20, 22, 30)
			pill.TextScaled = true
			pill.Text = string.format("D%d  %.1fx", roll.RolledValue, roll.Multiplier)
			pill.Parent = diceRow

			local pc = Instance.new("UICorner")
			pc.CornerRadius = UDim.new(0, 8)
			pc.Parent = pill
		end
	end

	card.Visible = true
	card.Position = UDim2.new(0.5, -205, 0.1, 0)
	TweenService:Create(card, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -205, 0.16, 0),
	}):Play()

	task.delay(3.0, function()
		if currentHideToken == myToken and card then
			card.Visible = false
		end
	end)
end

return RollFXController
