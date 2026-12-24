--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Dummies = require(ReplicatedStorage.Shared.Config.Dummies)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)

local AudioController = require(script.Parent.AudioController)

local HUDController = {}

local ICONS = {
	Shop = "rbxassetid://118162709161521",
	Index = "rbxassetid://133305927181748",
	Pets = "rbxassetid://80842829376831",
	Rebirth = "rbxassetid://92716967907433",
	Lasso = "rbxassetid://99649109023510",
	Event = "rbxassetid://83350030292183",
	Cash = "rbxassetid://80321278820724",
}

local TAB_THEMES: { [string]: { Color: Color3, Icon: string, Title: string } } = {
	Shop = {
		Color = Color3.fromRGB(246, 72, 118),
		Icon = ICONS.Shop,
		Title = "SHOP, DUMMIES & CODES",
	},
	Index = {
		Color = Color3.fromRGB(48, 162, 255),
		Icon = ICONS.Index,
		Title = "ANIMAL INDEX & TRAILS",
	},
	Pets = {
		Color = Color3.fromRGB(28, 196, 232),
		Icon = ICONS.Pets,
		Title = "MY ANIMALS",
	},
	Rebirth = {
		Color = Color3.fromRGB(168, 82, 255),
		Icon = ICONS.Rebirth,
		Title = "REBIRTH",
	},
	Events = {
		Color = Color3.fromRGB(72, 206, 82),
		Icon = ICONS.Event,
		Title = "LIVE EVENTS",
	},
}

local INK = Color3.fromRGB(14, 16, 26)
local localPlayer = Players.LocalPlayer
local currentSnap: Types.HudSnapshot? = nil

local cashLbl: TextLabel? = nil
local rateLbl: TextLabel? = nil
local rangeLbl: TextLabel? = nil
local rebirthLbl: TextLabel? = nil
local petsCountLbl: TextLabel? = nil
local nextZoneTitleLbl: TextLabel? = nil
local progressFill: Frame? = nil
local progressLbl: TextLabel? = nil
local boostLbl: TextLabel? = nil
local eventTitleLbl: TextLabel? = nil
local eventTimerLbl: TextLabel? = nil
local eventCardStroke: UIStroke? = nil
local autoBtn: TextButton? = nil
local modalFrame: Frame? = nil
local modalHeader: Frame? = nil
local modalHeaderIcon: ImageLabel? = nil
local modalTitle: TextLabel? = nil
local modalContent: ScrollingFrame? = nil
local notifyLbl: TextLabel? = nil
local offlineFrame: Frame? = nil
local offlineAmtLbl: TextLabel? = nil
local activeTab: string? = nil
local sortMode: "Income" | "Newest" = "Income"

local shopDot: Frame? = nil
local rebirthDot: Frame? = nil
local indexDot: Frame? = nil

local function styleCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function styleStroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addGlossSheen(parent: GuiObject, alpha: number?)
	local sheen = Instance.new("Frame")
	sheen.Name = "GlossSheen"
	sheen.Size = UDim2.new(1, -6, 0.44, 0)
	sheen.Position = UDim2.fromOffset(3, 2)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = alpha or 0.72
	sheen.BorderSizePixel = 0
	sheen.Active = false
	sheen.ZIndex = parent.ZIndex + 1
	sheen.Parent = parent
	styleCorner(sheen, 8)
end

local function addBounceTween(btn: GuiButton, hoverRot: number?)
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = btn
	local baseRot = btn.Rotation

	btn.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.09,
		}):Play()
		if hoverRot then
			TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Rotation = baseRot + hoverRot,
			}):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
		if hoverRot then
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Rotation = baseRot,
			}):Play()
		end
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.91,
		}):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.06,
		}):Play()
	end)
end

local function makeButton(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	if pos then
		b.Position = pos
	end
	b.BackgroundColor3 = color
	b.Font = Enum.Font.FredokaOne
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.TextStrokeTransparency = 0.1
	b.TextStrokeColor3 = INK
	b.AutoButtonColor = true
	b.ZIndex = 17
	b.Parent = parent
	styleCorner(b, 12)
	styleStroke(b, 3, INK)

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 204, 220))
	grad.Parent = b

	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.new(1, -8, 0.36, 0)
	sheen.Position = UDim2.fromOffset(4, 2)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 0.78
	sheen.BorderSizePixel = 0
	sheen.Active = false
	sheen.ZIndex = b.ZIndex
	sheen.Parent = b
	styleCorner(sheen, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = b

	addBounceTween(b, nil)
	return b
end

-- Snipe-For-Animals-style floating glossy sticker button with overlapping label & optional red alert dot!
local function makeStickerButton(
	parent: Instance,
	label: string,
	iconId: string,
	sizePx: number,
	pos: UDim2,
	accentColor: Color3,
	hoverTilt: number
): (TextButton, Frame)
	local btn = Instance.new("TextButton")
	btn.Name = label .. "StickerBtn"
	btn.Size = UDim2.fromOffset(sizePx, sizePx + 14)
	btn.Position = pos
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = parent

	-- Soft circular glow shadow behind icon for contrast over bright lime grass
	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromOffset(sizePx * 0.88, sizePx * 0.88)
	glow.Position = UDim2.fromOffset(sizePx * 0.06, sizePx * 0.06)
	glow.BackgroundColor3 = accentColor
	glow.BackgroundTransparency = 0.78
	glow.BorderSizePixel = 0
	glow.Parent = btn
	styleCorner(glow, 999)

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromOffset(sizePx, sizePx)
	img.Position = UDim2.fromOffset(0, 0)
	img.BackgroundTransparency = 1
	img.Image = iconId
	img.ScaleType = Enum.ScaleType.Fit
	img.ZIndex = 2
	img.Parent = btn

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(sizePx + 18, 22)
	lbl.Position = UDim2.fromOffset(-9, sizePx - 10)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = label
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextScaled = true
	lbl.TextStrokeTransparency = 0
	lbl.TextStrokeColor3 = INK
	lbl.ZIndex = 3
	lbl.Parent = btn

	-- Pulsing red notification dot (hidden until player can afford / unlock something!)
	local dot = Instance.new("Frame")
	dot.Name = "AlertDot"
	dot.Size = UDim2.fromOffset(22, 22)
	dot.Position = UDim2.fromOffset(sizePx - 18, 0)
	dot.BackgroundColor3 = Color3.fromRGB(255, 52, 68)
	dot.Visible = false
	dot.ZIndex = 4
	dot.Parent = btn
	styleCorner(dot, 999)
	styleStroke(dot, 2.5, Color3.new(1, 1, 1))

	local bang = Instance.new("TextLabel")
	bang.Size = UDim2.fromScale(1, 0.9)
	bang.Position = UDim2.fromScale(0, 0.04)
	bang.BackgroundTransparency = 1
	bang.Font = Enum.Font.FredokaOne
	bang.Text = "!"
	bang.TextScaled = true
	bang.TextColor3 = Color3.new(1, 1, 1)
	bang.ZIndex = 5
	bang.Parent = dot

	addBounceTween(btn, hoverTilt)
	return btn, dot
end

-- Live 3D ViewportFrame thumbnail for any animal (with dark '?' silhouette if locked in Index!)
local function makePetViewport(
	parent: Instance,
	animalId: string,
	bodyColor: Color3,
	mutation: Types.MutationId?,
	isDiscovered: boolean,
	size: UDim2,
	pos: UDim2,
	borderColor: Color3?
)
	local vp = Instance.new("ViewportFrame")
	vp.Size = size
	vp.Position = pos
	vp.BackgroundColor3 = Color3.fromRGB(24, 30, 46)
	vp.Ambient = if isDiscovered then Color3.fromRGB(190, 200, 218) else Color3.new(0, 0, 0)
	vp.LightColor = if isDiscovered then Color3.fromRGB(255, 250, 238) else Color3.new(0, 0, 0)
	vp.ZIndex = 17
	vp.Parent = parent
	styleCorner(vp, 10)
	styleStroke(vp, 2, borderColor or Color3.fromRGB(65, 78, 108))

	local heroFolder = ReplicatedStorage:FindFirstChild("HeroAnimalMeshes")
	local heroTemplate = heroFolder and heroFolder:FindFirstChild(animalId)
	local model: Model
	if heroTemplate and heroTemplate:IsA("Model") then
		model = heroTemplate:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				if not isDiscovered then
					d.Color = Color3.new(0, 0, 0)
				elseif mutation and mutation ~= "None" then
					d.Color = Multipliers.GetMutationColor(mutation)
				end
			end
		end
	else
		model = Instance.new("Model")
		local p = Instance.new("Part")
		p.Size = Vector3.new(2.2, 1.9, 2.5)
		p.Anchored = true
		p.Color = if not isDiscovered
			then Color3.new(0, 0, 0)
			elseif mutation and mutation ~= "None" then Multipliers.GetMutationColor(mutation)
			else bodyColor
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.Parent = model
		model.PrimaryPart = p
	end

	model:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(155), 0))
	model.Parent = vp

	local cam = Instance.new("Camera")
	local _, sz = model:GetBoundingBox()
	local maxDim = math.max(sz.X, sz.Y, sz.Z, 2)
	cam.CFrame = CFrame.lookAt(Vector3.new(maxDim * 1.05, maxDim * 0.58, maxDim * 1.2), Vector3.new(0, 0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam

	if not isDiscovered then
		local q = Instance.new("TextLabel")
		q.Size = UDim2.fromScale(1, 1)
		q.BackgroundTransparency = 1
		q.Text = "?"
		q.Font = Enum.Font.FredokaOne
		q.TextScaled = true
		q.TextColor3 = Color3.fromRGB(170, 184, 210)
		q.TextStrokeTransparency = 0.2
		q.ZIndex = 18
		q.Parent = vp
	end
end

function HUDController.Notify(message: string, color: Color3?)
	if not notifyLbl then
		return
	end
	notifyLbl.Text = message
	notifyLbl.TextColor3 = color or Color3.new(1, 1, 1)
	notifyLbl.Visible = true
	notifyLbl.TextTransparency = 0
	local token = os.clock()
	notifyLbl:SetAttribute("Token", token)
	local s = notifyLbl:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = 0.85
		TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end
	task.delay(2.8, function()
		if notifyLbl and notifyLbl:GetAttribute("Token") == token then
			notifyLbl.Visible = false
		end
	end)
end

function HUDController.ShowOfflineEarnings(amount: number)
	if offlineFrame and offlineAmtLbl then
		offlineAmtLbl.Text = "+" .. FormatNumber.Cash(amount)
		offlineFrame.Visible = true
		AudioController.Play("RareCatch")
	end
end

local function clearModal()
	if not modalContent then
		return
	end
	for _, c in modalContent:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function addRow(height: number, accent: Color3?): Frame
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -10, 0, height)
	row.BackgroundColor3 = Color3.fromRGB(32, 38, 56)
	row.ZIndex = 16
	row.Parent = modalContent
	styleCorner(row, 10)
	styleStroke(row, 2, accent or Color3.fromRGB(58, 68, 96))
	return row
end

local function addHeader(text: string, color: Color3)
	local h = Instance.new("TextLabel")
	h.Size = UDim2.new(1, -12, 0, 26)
	h.BackgroundTransparency = 1
	h.Font = Enum.Font.FredokaOne
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.TextScaled = true
	h.TextColor3 = color
	h.TextStrokeTransparency = 0.15
	h.TextStrokeColor3 = INK
	h.Text = "  " .. text
	h.ZIndex = 16
	h.Parent = modalContent
end

local function renderModal()
	if
		not modalFrame
		or not modalHeader
		or not modalHeaderIcon
		or not modalTitle
		or not modalContent
		or not currentSnap
		or not activeTab
	then
		return
	end
	clearModal()
	local snap = currentSnap
	local theme = TAB_THEMES[activeTab] or TAB_THEMES.Shop
	modalHeader.BackgroundColor3 = theme.Color
	modalHeaderIcon.Image = theme.Icon
	modalTitle.Text = theme.Title
	modalFrame.Visible = true

	if activeTab == "Shop" then
		addHeader("PEN EXPANSION", Color3.fromRGB(115, 255, 130))
		local canAffordPen = snap.Cash >= snap.PenUpgradeCost
		local penRow = addRow(58, if canAffordPen then Color3.fromRGB(72, 224, 102) else nil)
		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.fromScale(0.62, 0.9)
		pLbl.Position = UDim2.new(0, 12, 0.05, 0)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.FredokaOne
		pLbl.TextColor3 = Color3.new(1, 1, 1)
		pLbl.TextXAlignment = Enum.TextXAlignment.Left
		pLbl.TextScaled = true
		pLbl.Text = string.format("Upgrade Pen Slots (%d -> %d)", snap.PenCapacity, snap.PenCapacity + 1)
		pLbl.ZIndex = 17
		pLbl.Parent = penRow
		local pBtn = makeButton(
			penRow,
			FormatNumber.Cash(snap.PenUpgradeCost),
			if canAffordPen then Color3.fromRGB(62, 212, 92) else Color3.fromRGB(88, 96, 118),
			UDim2.fromScale(0.32, 0.72),
			UDim2.fromScale(0.65, 0.14)
		)
		pBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("UpgradePen"):InvokeServer()
			AudioController.Play(if ok then "Buy" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
		end)

		addHeader("LASSOS (LUCK & DICE ROLLS)", Color3.fromRGB(255, 220, 75))
		for _, lasso in Lassos.List do
			local owned = snap.OwnedLassos[lasso.Id]
			local equipped = (snap.EquippedLassoId == lasso.Id)
			local canBuy = (not owned) and (snap.Cash >= lasso.Price)
			local rarCol = Multipliers.RarityColors[lasso.Rarity] or Color3.new(1, 1, 1)
			local row = addRow(
				58,
				if equipped then Color3.fromRGB(85, 215, 255) elseif canBuy then Color3.fromRGB(255, 212, 58) else rarCol
			)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.62, 0.9)
			lbl.Position = UDim2.new(0, 12, 0.05, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.FredokaOne
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.TextColor3 = rarCol
			lbl.Text = string.format("%s [%s]\nDice: %s", lasso.Name, lasso.Rarity, table.concat(lasso.Dice, ", "))
			lbl.ZIndex = 17
			lbl.Parent = row

			local btnText = if equipped then "EQUIPPED" elseif owned then "EQUIP" else FormatNumber.Cash(lasso.Price)
			local btnCol = if equipped
				then Color3.fromRGB(78, 86, 110)
				elseif owned then Color3.fromRGB(58, 152, 255)
				elseif canBuy then Color3.fromRGB(246, 178, 42)
				else Color3.fromRGB(88, 96, 118)
			local btn = makeButton(row, btnText, btnCol, UDim2.fromScale(0.32, 0.72), UDim2.fromScale(0.65, 0.14))
			btn.MouseButton1Click:Connect(function()
				local ok, msg = Remotes.Function(if owned then "EquipLasso" else "BuyLasso"):InvokeServer(lasso.Id)
				AudioController.Play(if ok then "Buy" else "Error")
				HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
			end)
		end

		addHeader("TRAINING DUMMIES (+RANGE)", Color3.fromRGB(105, 215, 255))
		for _, dummy in Dummies.List do
			local owned = snap.UnlockedDummies[dummy.Id]
			local canBuy = (not owned) and (snap.Cash >= dummy.Price)
			local row = addRow(54, if canBuy then Color3.fromRGB(72, 224, 102) else nil)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.62, 0.9)
			lbl.Position = UDim2.new(0, 12, 0.05, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.FredokaOne
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.TextColor3 = dummy.Color
			lbl.Text = string.format("%s  •  +%s Range/hit", dummy.Name, FormatNumber.Abbreviate(dummy.RangePerHit))
			lbl.ZIndex = 17
			lbl.Parent = row

			local btnText = if owned then "TRAIN" else FormatNumber.Cash(dummy.Price)
			local btnCol = if owned
				then Color3.fromRGB(58, 158, 248)
				elseif canBuy then Color3.fromRGB(62, 212, 92)
				else Color3.fromRGB(88, 96, 118)
			local btn = makeButton(row, btnText, btnCol, UDim2.fromScale(0.32, 0.72), UDim2.fromScale(0.65, 0.14))
			btn.MouseButton1Click:Connect(function()
				local ok, msg = Remotes.Function("TrainOnDummy"):InvokeServer(dummy.Id)
				if ok then
					AudioController.Play(if owned then "DummyHit" else "Buy")
				elseif msg ~= "Cooldown" then
					AudioController.Play("Error")
					HUDController.Notify(msg, Color3.fromRGB(255, 120, 120))
				end
			end)
		end

		addHeader("PROMO CODES", Color3.fromRGB(205, 130, 255))
		local codeRow = addRow(56, Color3.fromRGB(165, 95, 255))
		local box = Instance.new("TextBox")
		box.Size = UDim2.fromScale(0.62, 0.72)
		box.Position = UDim2.new(0, 10, 0.14, 0)
		box.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
		box.TextColor3 = Color3.new(1, 1, 1)
		box.PlaceholderText = "LASSO, RELEASE, LUCKYROPE"
		box.Font = Enum.Font.FredokaOne
		box.TextScaled = true
		box.Text = ""
		box.ZIndex = 17
		box.Parent = codeRow
		styleCorner(box, 8)
		styleStroke(box, 2, Color3.fromRGB(85, 98, 132))
		local rBtn = makeButton(
			codeRow,
			"REDEEM",
			Color3.fromRGB(168, 86, 255),
			UDim2.fromScale(0.32, 0.72),
			UDim2.fromScale(0.65, 0.14)
		)
		rBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("RedeemCode"):InvokeServer(box.Text)
			AudioController.Play(if ok then "Buy" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
			if ok then
				box.Text = ""
			end
		end)
	elseif activeTab == "Pets" then
		modalTitle.Text = string.format("MY ANIMALS (%d/%d EQUIPPED)", snap.EquippedCount, snap.PenCapacity)

		local filterRow = addRow(46, Color3.fromRGB(58, 148, 212))
		local autoSellBtn = makeButton(
			filterRow,
			if snap.AutoSellCommon then "AUTO-SELL: ON" else "AUTO-SELL: OFF",
			if snap.AutoSellCommon then Color3.fromRGB(62, 212, 92) else Color3.fromRGB(85, 95, 118),
			UDim2.fromScale(0.46, 0.74),
			UDim2.fromScale(0.02, 0.13)
		)
		autoSellBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("ToggleAutoSellCommon"):InvokeServer()
			AudioController.Play(if ok then "Click" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(255, 225, 90) else Color3.fromRGB(255, 120, 120))
		end)

		local sortBtn = makeButton(
			filterRow,
			"SORT: " .. (if sortMode == "Income" then "BEST $/s" else "NEWEST"),
			Color3.fromRGB(58, 152, 248),
			UDim2.fromScale(0.46, 0.74),
			UDim2.fromScale(0.52, 0.13)
		)
		sortBtn.MouseButton1Click:Connect(function()
			sortMode = if sortMode == "Income" then "Newest" else "Income"
			AudioController.Play("Click")
			renderModal()
		end)

		local sorted = table.clone(snap.Animals)
		table.sort(sorted, function(a, b)
			if sortMode == "Newest" then
				return a.CaughtAt > b.CaughtAt
			end
			return a.IncomePerSec > b.IncomePerSec
		end)

		if #sorted == 0 then
			local empty = addRow(72)
			local eLbl = Instance.new("TextLabel")
			eLbl.Size = UDim2.new(1, -24, 1, -16)
			eLbl.Position = UDim2.fromOffset(12, 8)
			eLbl.BackgroundTransparency = 1
			eLbl.Font = Enum.Font.FredokaOne
			eLbl.TextScaled = true
			eLbl.TextColor3 = Color3.fromRGB(175, 190, 220)
			eLbl.Text = "No animals yet! Click or hold an animal in the valley to throw your Lasso!"
			eLbl.ZIndex = 17
			eLbl.Parent = empty
		end

		for _, inst in sorted do
			local cfg = Animals.ById[inst.AnimalId]
			if cfg then
				local rarCol = Multipliers.RarityColors[cfg.Rarity] or Color3.new(1, 1, 1)
				local row = addRow(68, if inst.Equipped then Color3.fromRGB(68, 228, 118) else rarCol)
				makePetViewport(
					row,
					inst.AnimalId,
					cfg.BodyColor,
					inst.Mutation,
					true,
					UDim2.fromOffset(56, 56),
					UDim2.fromOffset(6, 6),
					rarCol
				)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(0.46, -66, 0.88, 0)
				lbl.Position = UDim2.new(0, 68, 0.06, 0)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.FredokaOne
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextScaled = true
				lbl.TextColor3 = rarCol
				local mut = if inst.Mutation ~= "None" then inst.Mutation .. " " else ""
				local lockTag = if inst.Locked then "[LOCK] " else ""
				lbl.Text = string.format(
					"%s%s%s\n%s • %s",
					lockTag,
					mut,
					cfg.Name,
					inst.Size,
					FormatNumber.PerSec(inst.IncomePerSec)
				)
				lbl.ZIndex = 17
				lbl.Parent = row

				local lockBtn = makeButton(
					row,
					if inst.Locked then "UNLOCK" else "LOCK",
					if inst.Locked then Color3.fromRGB(255, 185, 45) else Color3.fromRGB(80, 92, 118),
					UDim2.fromScale(0.16, 0.68),
					UDim2.fromScale(0.47, 0.16)
				)
				lockBtn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("ToggleLockAnimal"):InvokeServer(inst.UID)
					AudioController.Play(if ok then "Click" else "Error")
					if not ok then
						HUDController.Notify(msg, Color3.fromRGB(255, 120, 120))
					end
				end)

				local eqBtn = makeButton(
					row,
					if inst.Equipped then "UNEQUIP" else "EQUIP",
					if inst.Equipped then Color3.fromRGB(95, 105, 130) else Color3.fromRGB(62, 212, 92),
					UDim2.fromScale(0.18, 0.68),
					UDim2.fromScale(0.64, 0.16)
				)
				eqBtn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("ToggleEquipAnimal"):InvokeServer(inst.UID)
					AudioController.Play(if ok then "Click" else "Error")
					if not ok then
						HUDController.Notify(msg, Color3.fromRGB(255, 120, 120))
					end
				end)

				local sellBtn = makeButton(
					row,
					"SELL",
					if inst.Locked then Color3.fromRGB(95, 65, 68) else Color3.fromRGB(232, 68, 72),
					UDim2.fromScale(0.15, 0.68),
					UDim2.fromScale(0.83, 0.16)
				)
				sellBtn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("SellAnimal"):InvokeServer(inst.UID)
					AudioController.Play(if ok then "Buy" else "Error")
					HUDController.Notify(
						msg,
						if ok then Color3.fromRGB(255, 225, 90) else Color3.fromRGB(255, 120, 120)
					)
				end)
			end
		end
	elseif activeTab == "Index" then
		for _, zone in Zones.List do
			local zAnimals = Animals.ByZone[zone.Id] or {}
			local found = 0
			for _, a in zAnimals do
				if snap.Index[a.Id] then
					found += 1
				end
			end
			local unlocked = snap.UnlockedTrails[zone.Id]
			local row = addRow(40, zone.TrailColor)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.64, 0.86)
			lbl.Position = UDim2.new(0, 12, 0.07, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.FredokaOne
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.TextColor3 = zone.TrailColor
			lbl.Text = string.format(
				"%s: %d/%d  •  %s (+%d%% %s)",
				zone.Name,
				found,
				#zAnimals,
				zone.TrailName,
				zone.TrailBuffPercent,
				zone.TrailBuffType
			)
			lbl.ZIndex = 17
			lbl.Parent = row

			if unlocked then
				local isEq = snap.EquippedTrailZoneId == zone.Id
				local btn = makeButton(
					row,
					if isEq then "ACTIVE" else "EQUIP",
					if isEq then Color3.fromRGB(82, 92, 118) else Color3.fromRGB(58, 185, 255),
					UDim2.fromScale(0.3, 0.78),
					UDim2.fromScale(0.67, 0.11)
				)
				btn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("EquipTrail"):InvokeServer(zone.Id)
					AudioController.Play(if ok then "Buy" else "Error")
					HUDController.Notify(
						msg,
						if ok then Color3.fromRGB(115, 255, 210) else Color3.fromRGB(255, 120, 120)
					)
				end)
			else
				local req = Instance.new("TextLabel")
				req.Size = UDim2.fromScale(0.3, 0.78)
				req.Position = UDim2.fromScale(0.67, 0.11)
				req.BackgroundTransparency = 1
				req.Font = Enum.Font.FredokaOne
				req.TextScaled = true
				req.TextColor3 = Color3.fromRGB(178, 190, 215)
				req.Text = FormatNumber.Abbreviate(zone.RangeRequired) .. " Rng"
				req.ZIndex = 17
				req.Parent = row
			end

			local strip = addRow(72)
			strip.BackgroundColor3 = Color3.fromRGB(22, 26, 40)
			local sl = Instance.new("UIListLayout")
			sl.FillDirection = Enum.FillDirection.Horizontal
			sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
			sl.VerticalAlignment = Enum.VerticalAlignment.Center
			sl.Padding = UDim.new(0, 8)
			sl.Parent = strip

			for _, a in zAnimals do
				local discovered = snap.Index[a.Id] == true
				local rarCol = if discovered
					then (Multipliers.RarityColors[a.Rarity] or Color3.new(1, 1, 1))
					else Color3.fromRGB(68, 76, 98)
				local cardSlot = Instance.new("Frame")
				cardSlot.Size = UDim2.fromOffset(128, 60)
				cardSlot.BackgroundColor3 = Color3.fromRGB(34, 40, 58)
				cardSlot.ZIndex = 17
				cardSlot.Parent = strip
				styleCorner(cardSlot, 9)
				styleStroke(cardSlot, 2, rarCol)
				makePetViewport(
					cardSlot,
					a.Id,
					a.BodyColor,
					nil,
					discovered,
					UDim2.fromOffset(50, 50),
					UDim2.fromOffset(5, 5),
					rarCol
				)
				local nm = Instance.new("TextLabel")
				nm.Size = UDim2.new(1, -60, 0.86, 0)
				nm.Position = UDim2.new(0, 58, 0.07, 0)
				nm.BackgroundTransparency = 1
				nm.Font = Enum.Font.FredokaOne
				nm.TextScaled = true
				nm.TextXAlignment = Enum.TextXAlignment.Left
				nm.TextColor3 = if discovered then rarCol else Color3.fromRGB(130, 140, 162)
				nm.Text = if discovered then a.Name else "???"
				nm.ZIndex = 17
				nm.Parent = cardSlot
			end
		end
	elseif activeTab == "Rebirth" then
		local canRB = snap.Cash >= snap.NextRebirthCost
		local row = addRow(178, if canRB then Color3.fromRGB(220, 120, 255) else Color3.fromRGB(115, 82, 168))
		local info = Instance.new("TextLabel")
		info.Size = UDim2.new(1, -24, 0, 96)
		info.Position = UDim2.fromOffset(12, 14)
		info.BackgroundTransparency = 1
		info.Font = Enum.Font.FredokaOne
		info.TextColor3 = Color3.new(1, 1, 1)
		info.TextScaled = true
		info.Text = string.format(
			"Rebirths: %d  (Current: %.1fx Cash)\nNext Multiplier: %.1fx Cash\nResets Cash & Range • Keeps Animals, Lassos, Dummies & Trails\nCost: %s",
			snap.Rebirths,
			snap.RebirthMultiplier,
			snap.RebirthMultiplier + 0.5,
			FormatNumber.Cash(snap.NextRebirthCost)
		)
		info.ZIndex = 17
		info.Parent = row

		local rbBtn = makeButton(
			row,
			if canRB then "REBIRTH NOW (+0.5x)!" else "NEED " .. FormatNumber.Cash(snap.NextRebirthCost),
			if canRB then Color3.fromRGB(185, 78, 255) else Color3.fromRGB(88, 96, 118),
			UDim2.new(0.66, 0, 0, 48),
			UDim2.new(0.17, 0, 0, 118)
		)
		rbBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("PerformRebirth"):InvokeServer()
			AudioController.Play(if ok then "Rebirth" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(220, 145, 255) else Color3.fromRGB(255, 120, 120))
		end)
	elseif activeTab == "Events" then
		local ev = snap.ActiveEvent
		local now = os.time()
		if ev and ev.EndsAt > now then
			local liveRow = addRow(72, ev.AccentColor)
			local lLbl = Instance.new("TextLabel")
			lLbl.Size = UDim2.new(1, -24, 1, -16)
			lLbl.Position = UDim2.fromOffset(12, 8)
			lLbl.BackgroundTransparency = 1
			lLbl.Font = Enum.Font.FredokaOne
			lLbl.TextScaled = true
			lLbl.TextColor3 = ev.AccentColor
			lLbl.Text = string.format("ACTIVE NOW: %s\n%s", string.upper(ev.Name), ev.Description)
			lLbl.ZIndex = 17
			lLbl.Parent = liveRow
		end

		addHeader("ROTATING GLOBAL EVENTS", Color3.fromRGB(115, 255, 130))
		local eventInfo = {
			{ "Golden Hour", "2x Cash income on all ranch animals!", Color3.fromRGB(255, 215, 62) },
			{ "Lucky Stampede", "2x Luck boost on every lasso throw!", Color3.fromRGB(98, 245, 112) },
			{ "Wind Tunnel", "2x Range gain on training dummies!", Color3.fromRGB(78, 215, 255) },
			{ "Supernova Storm", "2x Luck + 2x Cash mega storm!", Color3.fromRGB(222, 115, 255) },
		}
		for _, item in eventInfo do
			local r = addRow(54, item[3])
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -24, 1, -12)
			t.Position = UDim2.fromOffset(12, 6)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.TextScaled = true
			t.TextColor3 = item[3]
			t.Text = item[1] .. "  •  " .. item[2]
			t.ZIndex = 17
			t.Parent = r
		end
	end
end

function HUDController.OpenTab(tab: string)
	if activeTab == tab and modalFrame and modalFrame.Visible then
		modalFrame.Visible = false
		activeTab = nil
	else
		AudioController.Play("Click")
		activeTab = tab
		renderModal()
	end
end

local function formatRemaining(endTime: number, now: number): string?
	local left = endTime - now
	if left <= 0 then
		return nil
	end
	return string.format("%dm%02ds", math.floor(left / 60), left % 60)
end

local function refreshBoostReadout()
	if not currentSnap then
		return
	end
	local now = os.time()

	if boostLbl then
		local parts = {}
		local cLeft = formatRemaining(currentSnap.Boosts.CashEndTime, now)
		if cLeft then
			table.insert(parts, "2x Cash " .. cLeft)
		end
		local rLeft = formatRemaining(currentSnap.Boosts.RangeEndTime, now)
		if rLeft then
			table.insert(parts, "2x Range " .. rLeft)
		end
		local lLeft = formatRemaining(currentSnap.Boosts.LuckEndTime, now)
		if lLeft then
			table.insert(parts, "2x Luck " .. lLeft)
		end
		if #parts > 0 then
			boostLbl.Text = table.concat(parts, "  •  ")
			boostLbl.Visible = true
		else
			boostLbl.Visible = false
		end
	end

	if eventTitleLbl and eventTimerLbl and eventCardStroke then
		local ev = currentSnap.ActiveEvent
		if ev and ev.EndsAt > now then
			local left = formatRemaining(ev.EndsAt, now) or ""
			eventTitleLbl.Text = string.upper(ev.Name)
			eventTitleLbl.TextColor3 = ev.AccentColor
			eventTimerLbl.Text = left
			eventCardStroke.Color = ev.AccentColor
		else
			eventTitleLbl.Text = "LIVE EVENTS"
			eventTitleLbl.TextColor3 = Color3.fromRGB(115, 255, 130)
			eventTimerLbl.Text = "ROTATING"
			eventCardStroke.Color = INK
		end
	end
end

local function refreshAlertDots(snap: Types.HudSnapshot)
	if shopDot then
		local canAffordAny = snap.Cash >= snap.PenUpgradeCost
		if not canAffordAny then
			for _, l in Lassos.List do
				if not snap.OwnedLassos[l.Id] and snap.Cash >= l.Price then
					canAffordAny = true
					break
				end
			end
		end
		if not canAffordAny then
			for _, d in Dummies.List do
				if not snap.UnlockedDummies[d.Id] and snap.Cash >= d.Price then
					canAffordAny = true
					break
				end
			end
		end
		shopDot.Visible = canAffordAny
	end

	if rebirthDot then
		rebirthDot.Visible = snap.Cash >= snap.NextRebirthCost
	end

	if indexDot then
		local hasUnclaimedTrail = false
		for zid, isUnlocked in snap.UnlockedTrails do
			if isUnlocked and snap.EquippedTrailZoneId ~= zid then
				hasUnclaimedTrail = true
				break
			end
		end
		indexDot.Visible = hasUnclaimedTrail
	end
end

function HUDController.Init(): ScreenGui
	local sg = Instance.new("ScreenGui")
	sg.Name = "LassoHUD"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = false
	sg.Parent = localPlayer:WaitForChild("PlayerGui")

	-- ============================================================
	-- TOP CENTER: Snipe-For-Animals floating RANGE + Lasso Emblem + glossy NEXT bar
	-- ============================================================
	local topCenter = Instance.new("Frame")
	topCenter.Name = "TopCenter"
	topCenter.Size = UDim2.fromOffset(420, 102)
	topCenter.Position = UDim2.new(0.5, -210, 0, 4)
	topCenter.BackgroundTransparency = 1
	topCenter.Parent = sg

	local rangeRow = Instance.new("Frame")
	rangeRow.Size = UDim2.fromOffset(380, 46)
	rangeRow.Position = UDim2.new(0.5, -190, 0, 0)
	rangeRow.BackgroundTransparency = 1
	rangeRow.Parent = topCenter

	local rLayout = Instance.new("UIListLayout")
	rLayout.FillDirection = Enum.FillDirection.Horizontal
	rLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rLayout.Padding = UDim.new(0, 6)
	rLayout.Parent = rangeRow

	local lassoEmblem = Instance.new("ImageLabel")
	lassoEmblem.Size = UDim2.fromOffset(44, 44)
	lassoEmblem.BackgroundTransparency = 1
	lassoEmblem.Image = ICONS.Lasso
	lassoEmblem.ScaleType = Enum.ScaleType.Fit
	lassoEmblem.Parent = rangeRow

	local rHeader = Instance.new("TextLabel")
	rHeader.Size = UDim2.fromOffset(270, 42)
	rHeader.BackgroundTransparency = 1
	rHeader.Font = Enum.Font.FredokaOne
	rHeader.TextScaled = true
	rHeader.TextXAlignment = Enum.TextXAlignment.Left
	rHeader.TextColor3 = Color3.new(1, 1, 1)
	rHeader.TextStrokeTransparency = 0
	rHeader.TextStrokeColor3 = INK
	rHeader.Text = "RANGE: 0"
	rHeader.Parent = rangeRow
	rangeLbl = rHeader

	local nextTitle = Instance.new("TextLabel")
	nextTitle.Size = UDim2.fromOffset(300, 22)
	nextTitle.Position = UDim2.new(0.5, -150, 0, 46)
	nextTitle.BackgroundTransparency = 1
	nextTitle.Font = Enum.Font.FredokaOne
	nextTitle.TextScaled = true
	nextTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	nextTitle.TextStrokeTransparency = 0
	nextTitle.TextStrokeColor3 = INK
	nextTitle.Text = "NEXT: FOREST"
	nextTitle.Parent = topCenter
	nextZoneTitleLbl = nextTitle

	local pBack = Instance.new("Frame")
	pBack.Size = UDim2.fromOffset(396, 28)
	pBack.Position = UDim2.new(0.5, -198, 0, 69)
	pBack.BackgroundColor3 = Color3.fromRGB(24, 26, 38)
	pBack.Parent = topCenter
	styleCorner(pBack, 14)
	styleStroke(pBack, 3.5, INK)

	local pFill = Instance.new("Frame")
	pFill.Size = UDim2.fromScale(0, 1)
	pFill.BackgroundColor3 = Color3.fromRGB(248, 66, 62)
	pFill.BorderSizePixel = 0
	pFill.Parent = pBack
	styleCorner(pFill, 14)
	local pGrad = Instance.new("UIGradient")
	pGrad.Color = ColorSequence.new(Color3.fromRGB(255, 78, 66), Color3.fromRGB(255, 206, 52))
	pGrad.Parent = pFill
	addGlossSheen(pFill, 0.72)
	progressFill = pFill

	local pText = Instance.new("TextLabel")
	pText.Size = UDim2.fromScale(1, 0.86)
	pText.Position = UDim2.fromScale(0, 0.07)
	pText.BackgroundTransparency = 1
	pText.Font = Enum.Font.FredokaOne
	pText.TextScaled = true
	pText.TextColor3 = Color3.new(1, 1, 1)
	pText.TextStrokeTransparency = 0
	pText.TextStrokeColor3 = INK
	pText.Text = "0 / 25"
	pText.ZIndex = 4
	pText.Parent = pBack
	progressLbl = pText

	-- ============================================================
	-- TOP LEFT: Clean Glossy Cash Pill + $/s + Rebirth Chip
	-- ============================================================
	local econWrap = Instance.new("Frame")
	econWrap.Name = "TopLeftEconomy"
	econWrap.Size = UDim2.fromOffset(210, 84)
	econWrap.Position = UDim2.fromOffset(14, 34)
	econWrap.BackgroundTransparency = 1
	econWrap.Parent = sg

	local cashPill = Instance.new("Frame")
	cashPill.Size = UDim2.fromOffset(196, 40)
	cashPill.Position = UDim2.fromOffset(12, 4)
	cashPill.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
	cashPill.BackgroundTransparency = 0.08
	cashPill.Parent = econWrap
	styleCorner(cashPill, 14)
	styleStroke(cashPill, 3, INK)

	local cashIcon = Instance.new("ImageLabel")
	cashIcon.Size = UDim2.fromOffset(48, 48)
	cashIcon.Position = UDim2.fromOffset(-16, -6)
	cashIcon.BackgroundTransparency = 1
	cashIcon.Image = ICONS.Cash
	cashIcon.ScaleType = Enum.ScaleType.Fit
	cashIcon.ZIndex = 3
	cashIcon.Parent = cashPill

	local cLbl = Instance.new("TextLabel")
	cLbl.Size = UDim2.new(1, -40, 0.88, 0)
	cLbl.Position = UDim2.new(0, 34, 0.06, 0)
	cLbl.BackgroundTransparency = 1
	cLbl.Font = Enum.Font.FredokaOne
	cLbl.TextScaled = true
	cLbl.TextXAlignment = Enum.TextXAlignment.Left
	cLbl.TextColor3 = Color3.fromRGB(98, 255, 118)
	cLbl.TextStrokeTransparency = 0
	cLbl.TextStrokeColor3 = INK
	cLbl.Text = "$0"
	cLbl.ZIndex = 2
	cLbl.Parent = cashPill
	cashLbl = cLbl

	local subRow = Instance.new("Frame")
	subRow.Size = UDim2.fromOffset(204, 24)
	subRow.Position = UDim2.fromOffset(12, 48)
	subRow.BackgroundTransparency = 1
	subRow.Parent = econWrap

	local rtLbl = Instance.new("TextLabel")
	rtLbl.Size = UDim2.fromOffset(96, 22)
	rtLbl.BackgroundColor3 = Color3.fromRGB(36, 42, 58)
	rtLbl.BackgroundTransparency = 0.1
	rtLbl.Font = Enum.Font.FredokaOne
	rtLbl.TextScaled = true
	rtLbl.TextColor3 = Color3.fromRGB(255, 224, 68)
	rtLbl.TextStrokeTransparency = 0.1
	rtLbl.TextStrokeColor3 = INK
	rtLbl.Text = "$0/s"
	rtLbl.Parent = subRow
	styleCorner(rtLbl, 8)
	styleStroke(rtLbl, 2, INK)
	rateLbl = rtLbl

	local rbChip = Instance.new("TextButton")
	rbChip.Size = UDim2.fromOffset(96, 22)
	rbChip.Position = UDim2.fromOffset(100, 0)
	rbChip.BackgroundColor3 = Color3.fromRGB(132, 58, 212)
	rbChip.Font = Enum.Font.FredokaOne
	rbChip.TextScaled = true
	rbChip.TextColor3 = Color3.new(1, 1, 1)
	rbChip.TextStrokeTransparency = 0.1
	rbChip.TextStrokeColor3 = INK
	rbChip.Text = "RB 0"
	rbChip.Parent = subRow
	styleCorner(rbChip, 8)
	styleStroke(rbChip, 2, INK)
	addBounceTween(rbChip, nil)
	rbChip.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Rebirth")
	end)
	rebirthLbl = rbChip

	-- ============================================================
	-- TOP RIGHT: Snipe-For-Animals Event Card + Four-Leaf Clover Sticker
	-- ============================================================
	local evCard = Instance.new("Frame")
	evCard.Name = "EventCard"
	evCard.Size = UDim2.fromOffset(186, 68)
	evCard.Position = UDim2.new(1, -200, 0, 10)
	evCard.BackgroundColor3 = Color3.fromRGB(22, 30, 44)
	evCard.BackgroundTransparency = 0.08
	evCard.Parent = sg
	styleCorner(evCard, 12)
	eventCardStroke = styleStroke(evCard, 3, INK)

	local evIcon = Instance.new("ImageLabel")
	evIcon.Size = UDim2.fromOffset(62, 62)
	evIcon.Position = UDim2.fromOffset(-28, -4)
	evIcon.BackgroundTransparency = 1
	evIcon.Image = ICONS.Event
	evIcon.ScaleType = Enum.ScaleType.Fit
	evIcon.ZIndex = 3
	evIcon.Parent = evCard

	local evT = Instance.new("TextLabel")
	evT.Size = UDim2.new(1, -40, 0, 22)
	evT.Position = UDim2.fromOffset(34, 4)
	evT.BackgroundTransparency = 1
	evT.Font = Enum.Font.FredokaOne
	evT.TextScaled = true
	evT.TextXAlignment = Enum.TextXAlignment.Left
	evT.TextColor3 = Color3.fromRGB(112, 255, 118)
	evT.TextStrokeTransparency = 0
	evT.TextStrokeColor3 = INK
	evT.Text = "LIVE EVENTS"
	evT.Parent = evCard
	eventTitleLbl = evT

	local evTm = Instance.new("TextLabel")
	evTm.Size = UDim2.fromOffset(64, 18)
	evTm.Position = UDim2.fromOffset(34, 26)
	evTm.BackgroundTransparency = 1
	evTm.Font = Enum.Font.GothamBlack
	evTm.TextScaled = true
	evTm.TextXAlignment = Enum.TextXAlignment.Left
	evTm.TextColor3 = Color3.fromRGB(255, 232, 105)
	evTm.TextStrokeTransparency = 0.2
	evTm.Text = "ROTATING"
	evTm.Parent = evCard
	eventTimerLbl = evTm

	local detBtn =
		makeButton(evCard, "DETAILS", Color3.fromRGB(58, 158, 252), UDim2.fromOffset(78, 22), UDim2.fromOffset(100, 42))
	detBtn.ZIndex = 3
	detBtn.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Events")
	end)

	-- ============================================================
	-- LEFT EDGE: Floating Glossy Sticker Buttons (SHOP, INDEX, REBIRTH)
	-- ============================================================
	local shopBtn, sDot =
		makeStickerButton(sg, "SHOP", ICONS.Shop, 70, UDim2.new(0, 18, 0.5, -138), Color3.fromRGB(255, 72, 128), -5)
	shopDot = sDot
	shopBtn.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Shop")
	end)

	local idxBtn, iDot =
		makeStickerButton(sg, "INDEX", ICONS.Index, 70, UDim2.new(0, 18, 0.5, -44), Color3.fromRGB(58, 168, 255), 5)
	indexDot = iDot
	idxBtn.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Index")
	end)

	local rbBtn, rDot =
		makeStickerButton(sg, "REBIRTH", ICONS.Rebirth, 68, UDim2.new(0, 18, 0.5, 50), Color3.fromRGB(178, 86, 255), 6)
	rebirthDot = rDot
	rbBtn.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Rebirth")
	end)

	-- ============================================================
	-- RIGHT EDGE: Floating Cyan Paw PETS Badge (with live equipped count!)
	-- ============================================================
	local petsBtn =
		makeStickerButton(sg, "PETS", ICONS.Pets, 74, UDim2.new(1, -92, 0.5, -44), Color3.fromRGB(36, 206, 255), -6)
	petsBtn.MouseButton1Click:Connect(function()
		HUDController.OpenTab("Pets")
	end)

	local countPill = Instance.new("TextLabel")
	countPill.Size = UDim2.fromOffset(48, 20)
	countPill.Position = UDim2.fromOffset(-12, 4)
	countPill.BackgroundColor3 = Color3.fromRGB(22, 28, 42)
	countPill.Font = Enum.Font.FredokaOne
	countPill.TextScaled = true
	countPill.TextColor3 = Color3.fromRGB(115, 255, 130)
	countPill.Text = "0/6"
	countPill.ZIndex = 4
	countPill.Parent = petsBtn
	styleCorner(countPill, 10)
	styleStroke(countPill, 2, INK)
	petsCountLbl = countPill

	-- Active boost timer readout
	local bLbl = Instance.new("TextLabel")
	bLbl.Size = UDim2.fromOffset(420, 22)
	bLbl.Position = UDim2.new(0.5, -210, 1, -98)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.FredokaOne
	bLbl.TextScaled = true
	bLbl.TextColor3 = Color3.fromRGB(255, 232, 92)
	bLbl.TextStrokeTransparency = 0.1
	bLbl.TextStrokeColor3 = INK
	bLbl.Visible = false
	bLbl.Parent = sg
	boostLbl = bLbl

	-- Notification toast with bounce scale
	local nLbl = Instance.new("TextLabel")
	nLbl.Size = UDim2.fromOffset(460, 34)
	nLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	nLbl.Position = UDim2.new(0.5, 0, 0, 138)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextStrokeTransparency = 0
	nLbl.TextStrokeColor3 = INK
	nLbl.Visible = false
	nLbl.ZIndex = 22
	nLbl.Parent = sg
	local nScale = Instance.new("UIScale")
	nScale.Scale = 1
	nScale.Parent = nLbl
	notifyLbl = nLbl

	-- ============================================================
	-- BOTTOM CENTER: Glossy Equip Best & Auto Train
	-- ============================================================
	local bot = Instance.new("Frame")
	bot.Size = UDim2.fromOffset(316, 54)
	bot.Position = UDim2.new(0.5, -158, 1, -66)
	bot.BackgroundTransparency = 1
	bot.Parent = sg
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 12)
	bl.Parent = bot

	local ebBtn = makeButton(bot, "EQUIP BEST", Color3.fromRGB(62, 214, 86), UDim2.fromOffset(146, 48))
	ebBtn.ZIndex = 2
	ebBtn.MouseButton1Click:Connect(function()
		local _, msg = Remotes.Function("EquipBest"):InvokeServer()
		AudioController.Play("Buy")
		HUDController.Notify(msg or "Equipped best!", Color3.fromRGB(115, 255, 130))
	end)

	local ab = makeButton(bot, "AUTO TRAIN", Color3.fromRGB(52, 152, 252), UDim2.fromOffset(146, 48))
	ab.ZIndex = 2
	ab.MouseButton1Click:Connect(function()
		local _, msg = Remotes.Function("ToggleAutoTrain"):InvokeServer()
		AudioController.Play("Click")
		HUDController.Notify(msg or "Toggled!", Color3.fromRGB(120, 215, 255))
	end)
	autoBtn = ab

	-- BOTTOM RIGHT: Compact SFX mute toggle (NO BGM!)
	local sfxBtn =
		makeButton(sg, "SFX", Color3.fromRGB(48, 58, 78), UDim2.fromOffset(72, 42), UDim2.new(1, -86, 1, -56))
	sfxBtn.ZIndex = 2
	sfxBtn.MouseButton1Click:Connect(function()
		local isMuted = AudioController.ToggleMute()
		sfxBtn.Text = if isMuted then "SFX X" else "SFX"
		sfxBtn.BackgroundColor3 = if isMuted then Color3.fromRGB(218, 62, 68) else Color3.fromRGB(48, 58, 78)
	end)

	-- Touch-friendly contextual hint chip
	local touchChip = Instance.new("TextLabel")
	touchChip.Name = "InputHint"
	touchChip.Size = UDim2.fromOffset(250, 22)
	touchChip.Position = UDim2.new(0.5, -125, 1, -122)
	touchChip.BackgroundTransparency = 1
	touchChip.Font = Enum.Font.FredokaOne
	touchChip.TextScaled = true
	touchChip.TextColor3 = Color3.fromRGB(250, 252, 255)
	touchChip.TextStrokeTransparency = 0.1
	touchChip.TextStrokeColor3 = INK
	touchChip.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch
		then "Tap / Hold an animal to Lasso!"
		else "Click / Hold an animal to Lasso!"
	touchChip.Parent = sg

	-- ============================================================
	-- UPGRADED RIBBON-HEADER MODAL WINDOW
	-- ============================================================
	local mf = Instance.new("Frame")
	mf.Size = UDim2.fromScale(0.84, 0.74)
	mf.AnchorPoint = Vector2.new(0.5, 0.5)
	mf.Position = UDim2.fromScale(0.5, 0.52)
	mf.BackgroundColor3 = Color3.fromRGB(20, 24, 38)
	mf.Visible = false
	mf.ZIndex = 15
	mf.Parent = sg
	styleCorner(mf, 16)
	styleStroke(mf, 4, INK)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(630, 456)
	constraint.MinSize = Vector2.new(300, 260)
	constraint.Parent = mf
	modalFrame = mf

	local hdr = Instance.new("Frame")
	hdr.Name = "ModalRibbon"
	hdr.Size = UDim2.new(1, 0, 0, 56)
	hdr.Position = UDim2.fromOffset(0, 0)
	hdr.BackgroundColor3 = Color3.fromRGB(246, 72, 118)
	hdr.ZIndex = 16
	hdr.Parent = mf
	styleCorner(hdr, 14)
	styleStroke(hdr, 3, INK)
	local hdrGrad = Instance.new("UIGradient")
	hdrGrad.Rotation = 90
	hdrGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 210, 225))
	hdrGrad.Parent = hdr
	addGlossSheen(hdr, 0.75)
	modalHeader = hdr

	local hIcon = Instance.new("ImageLabel")
	hIcon.Size = UDim2.fromOffset(64, 64)
	hIcon.Position = UDim2.fromOffset(-12, -10)
	hIcon.BackgroundTransparency = 1
	hIcon.Image = ICONS.Shop
	hIcon.ScaleType = Enum.ScaleType.Fit
	hIcon.ZIndex = 18
	hIcon.Parent = hdr
	modalHeaderIcon = hIcon

	local mt = Instance.new("TextLabel")
	mt.Size = UDim2.new(1, -118, 0, 40)
	mt.Position = UDim2.fromOffset(58, 8)
	mt.BackgroundTransparency = 1
	mt.Font = Enum.Font.FredokaOne
	mt.TextScaled = true
	mt.TextXAlignment = Enum.TextXAlignment.Left
	mt.TextColor3 = Color3.new(1, 1, 1)
	mt.TextStrokeTransparency = 0
	mt.TextStrokeColor3 = INK
	mt.ZIndex = 18
	mt.Parent = hdr
	modalTitle = mt

	local closeBtn =
		makeButton(hdr, "X", Color3.fromRGB(238, 62, 68), UDim2.fromOffset(38, 38), UDim2.new(1, -48, 0, 9))
	closeBtn.ZIndex = 18
	closeBtn.MouseButton1Click:Connect(function()
		AudioController.Play("Click")
		mf.Visible = false
		activeTab = nil
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -72)
	scroll.Position = UDim2.fromOffset(12, 64)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Color3.fromRGB(115, 138, 188)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.ZIndex = 16
	scroll.Parent = mf
	modalContent = scroll

	local sl = Instance.new("UIListLayout")
	sl.Padding = UDim.new(0, 8)
	sl.Parent = scroll

	-- Offline Earnings popup modal
	local of = Instance.new("Frame")
	of.Size = UDim2.fromOffset(360, 196)
	of.Position = UDim2.new(0.5, -180, 0.5, -98)
	of.BackgroundColor3 = Color3.fromRGB(22, 26, 40)
	of.Visible = false
	of.ZIndex = 20
	of.Parent = sg
	styleCorner(of, 16)
	styleStroke(of, 4, Color3.fromRGB(255, 215, 65))
	offlineFrame = of

	local oTitle = Instance.new("TextLabel")
	oTitle.Size = UDim2.new(1, -24, 0, 38)
	oTitle.Position = UDim2.fromOffset(12, 16)
	oTitle.BackgroundTransparency = 1
	oTitle.Font = Enum.Font.FredokaOne
	oTitle.TextScaled = true
	oTitle.TextColor3 = Color3.fromRGB(255, 230, 95)
	oTitle.TextStrokeTransparency = 0
	oTitle.TextStrokeColor3 = INK
	oTitle.Text = "WELCOME BACK!"
	oTitle.ZIndex = 21
	oTitle.Parent = of

	local oAmt = Instance.new("TextLabel")
	oAmt.Size = UDim2.new(1, -24, 0, 52)
	oAmt.Position = UDim2.fromOffset(12, 62)
	oAmt.BackgroundTransparency = 1
	oAmt.Font = Enum.Font.FredokaOne
	oAmt.TextScaled = true
	oAmt.TextColor3 = Color3.fromRGB(108, 255, 128)
	oAmt.TextStrokeTransparency = 0
	oAmt.TextStrokeColor3 = INK
	oAmt.Text = "+$0"
	oAmt.ZIndex = 21
	oAmt.Parent = of
	offlineAmtLbl = oAmt

	local claimBtn =
		makeButton(of, "AWESOME!", Color3.fromRGB(62, 212, 92), UDim2.fromOffset(196, 46), UDim2.new(0.5, -98, 1, -60))
	claimBtn.ZIndex = 21
	claimBtn.MouseButton1Click:Connect(function()
		AudioController.Play("Buy")
		of.Visible = false
	end)

	task.spawn(function()
		while sg.Parent do
			refreshBoostReadout()
			task.wait(1)
		end
	end)

	return sg
end

function HUDController.Update(snap: Types.HudSnapshot)
	currentSnap = snap
	if cashLbl then
		cashLbl.Text = FormatNumber.Cash(snap.Cash)
	end
	if rateLbl then
		rateLbl.Text = FormatNumber.PerSec(snap.IncomePerSec)
	end
	if rangeLbl then
		local boostTag = if snap.Boosts.RangeEndTime > os.time() then " x2" else ""
		rangeLbl.Text = "RANGE: " .. FormatNumber.Abbreviate(snap.Range) .. boostTag
	end
	if rebirthLbl then
		rebirthLbl.Text = "RB " .. tostring(snap.Rebirths)
	end
	if petsCountLbl then
		petsCountLbl.Text = string.format("%d/%d", snap.EquippedCount, snap.PenCapacity)
	end
	if autoBtn then
		autoBtn.BackgroundColor3 = if snap.AutoTrain then Color3.fromRGB(62, 218, 102) else Color3.fromRGB(52, 152, 252)
		autoBtn.Text = if snap.AutoTrain then "AUTO: ON" else "AUTO TRAIN"
	end
	if progressFill and progressLbl and nextZoneTitleLbl then
		if snap.NextZoneName and snap.NextZoneRangeRequired then
			local alpha = math.clamp(snap.EffectiveRange / math.max(1, snap.NextZoneRangeRequired), 0, 1)
			TweenService:Create(progressFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromScale(alpha, 1),
			}):Play()
			nextZoneTitleLbl.Text = "NEXT: " .. string.upper(snap.NextZoneName)
			progressLbl.Text = string.format(
				"%s / %s",
				FormatNumber.Abbreviate(snap.EffectiveRange),
				FormatNumber.Abbreviate(snap.NextZoneRangeRequired)
			)
		else
			progressFill.Size = UDim2.fromScale(1, 1)
			nextZoneTitleLbl.Text = "ALL 18 BIOMES UNLOCKED!"
			progressLbl.Text = "MAX!"
		end
	end
	refreshBoostReadout()
	refreshAlertDots(snap)
	if modalFrame and modalFrame.Visible and activeTab then
		renderModal()
	end
end

return HUDController
