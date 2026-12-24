--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Types = require(ReplicatedStorage.Shared.Types)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local RollFXController = {}

local gui: ScreenGui? = nil
local card: Frame? = nil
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
	gui = parentGui

	local f = Instance.new("Frame")
	f.Name = "CaptureCard"
	f.Size = UDim2.new(0, 390, 0, 165)
	f.Position = UDim2.new(0.5, -195, 0.14, 0)
	f.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	f.BackgroundTransparency = 0.08
	f.Visible = false
	f.Parent = parentGui
	card = f

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = f

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(255, 215, 75)
	stroke.Parent = f

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 0, 36)
	t.Position = UDim2.new(0, 12, 0, 10)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = f
	titleLbl = t

	local m = Instance.new("TextLabel")
	m.Size = UDim2.new(1, -24, 0, 24)
	m.Position = UDim2.new(0, 12, 0, 46)
	m.BackgroundTransparency = 1
	m.Font = Enum.Font.GothamBold
	m.TextScaled = true
	m.TextColor3 = Color3.fromRGB(205, 215, 235)
	m.Parent = f
	metaLbl = m

	local dRow = Instance.new("Frame")
	dRow.Size = UDim2.new(1, -24, 0, 42)
	dRow.Position = UDim2.new(0, 12, 0, 76)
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
	inc.Position = UDim2.new(0, 12, 0, 124)
	inc.BackgroundTransparency = 1
	inc.Font = Enum.Font.FredokaOne
	inc.TextScaled = true
	inc.TextColor3 = Color3.fromRGB(115, 255, 130)
	inc.Parent = f
	incomeLbl = inc

	local b = Instance.new("TextLabel")
	b.Size = UDim2.new(0, 140, 0, 24)
	b.Position = UDim2.new(1, -148, 0, -14)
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
	local mutPrefix = if animal.Mutation ~= "None" then animal.Mutation .. " " else ""
	titleLbl.Text = string.format("%s%s (%s)", mutPrefix, result.AnimalName or "Animal", result.Rarity or "Common")
	titleLbl.TextColor3 = Multipliers.RarityColors[result.Rarity or "Common"] or Color3.new(1, 1, 1)

	metaLbl.Text = string.format("Size: %s (%dx)  •  Luck: %.2fx  •  %s", animal.Size, Multipliers.GetSizeMultiplier(animal.Size), result.TotalLuck or 1, result.ZoneName or "")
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

	-- Clear & render dice pills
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
			pill.Text = string.format("🎲%d  %.1fx", roll.RolledValue, roll.Multiplier)
			pill.Parent = diceRow

			local pc = Instance.new("UICorner")
			pc.CornerRadius = UDim.new(0, 8)
			pc.Parent = pill
		end
	end

	card.Visible = true
	card.Position = UDim2.new(0.5, -195, 0.08, 0)
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -195, 0.14, 0),
	}):Play()

	task.delay(3.0, function()
		if currentHideToken == myToken and card then
			card.Visible = false
		end
	end)
end

return RollFXController
