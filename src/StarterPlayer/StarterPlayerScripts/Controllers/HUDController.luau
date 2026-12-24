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

local localPlayer = Players.LocalPlayer
local currentSnap: Types.HudSnapshot? = nil

local cashLbl: TextLabel? = nil
local rateLbl: TextLabel? = nil
local rangeLbl: TextLabel? = nil
local rebirthLbl: TextLabel? = nil
local nextZoneTitleLbl: TextLabel? = nil
local progressFill: Frame? = nil
local progressLbl: TextLabel? = nil
local boostLbl: TextLabel? = nil
local eventBanner: TextLabel? = nil
local autoBtn: TextButton? = nil
local modalFrame: Frame? = nil
local modalTitle: TextLabel? = nil
local modalContent: ScrollingFrame? = nil
local notifyLbl: TextLabel? = nil
local offlineFrame: Frame? = nil
local offlineAmtLbl: TextLabel? = nil
local activeTab: string? = nil
local sortMode: "Income" | "Newest" = "Income"

local function styleCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addBounceTween(btn: TextButton)
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = btn

	btn.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.06,
		}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.93,
		}):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.04,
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
	b.TextStrokeTransparency = 0.2
	b.TextStrokeColor3 = Color3.fromRGB(16, 18, 26)
	b.AutoButtonColor = true
	b.Parent = parent
	styleCorner(b, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(16, 18, 26)
	stroke.Parent = b
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 215))
	grad.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = b
	addBounceTween(b)
	return b
end

-- Crisp procedural vector icon badges on left-edge buttons (zero font/emoji dependency!)
local function makeIconMenuButton(parent: Instance, label: string, color: Color3, iconKind: string): TextButton
	local btn = makeButton(parent, "", color, UDim2.fromOffset(122, 48))

	local iconBox = Instance.new("Frame")
	iconBox.Size = UDim2.fromOffset(28, 28)
	iconBox.Position = UDim2.new(0, 4, 0.5, -14)
	iconBox.BackgroundTransparency = 1
	iconBox.Parent = btn

	if iconKind == "Shop" then
		-- Stylized basket icon
		local body = Instance.new("Frame")
		body.Size = UDim2.fromOffset(22, 14)
		body.Position = UDim2.fromOffset(3, 11)
		body.BackgroundColor3 = Color3.new(1, 1, 1)
		body.Parent = iconBox
		styleCorner(body, 4)
		local handle = Instance.new("Frame")
		handle.Size = UDim2.fromOffset(14, 10)
		handle.Position = UDim2.fromOffset(7, 3)
		handle.BackgroundTransparency = 1
		handle.Parent = iconBox
		local hs = Instance.new("UIStroke")
		hs.Thickness = 3
		hs.Color = Color3.new(1, 1, 1)
		hs.Parent = handle
		styleCorner(handle, 5)
	elseif iconKind == "Index" then
		-- Open book icon
		for _, ox in { 2, 15 } do
			local page = Instance.new("Frame")
			page.Size = UDim2.fromOffset(11, 20)
			page.Position = UDim2.fromOffset(ox, 4)
			page.BackgroundColor3 = Color3.new(1, 1, 1)
			page.Parent = iconBox
			styleCorner(page, 2)
		end
	elseif iconKind == "Pets" then
		-- Cute paw print icon
		local pad = Instance.new("Frame")
		pad.Size = UDim2.fromOffset(14, 11)
		pad.Position = UDim2.fromOffset(7, 13)
		pad.BackgroundColor3 = Color3.new(1, 1, 1)
		pad.Parent = iconBox
		styleCorner(pad, 6)
		for _, toe in { { 3, 7 }, { 10, 3 }, { 17, 7 } } do
			local dot = Instance.new("Frame")
			dot.Size = UDim2.fromOffset(7, 7)
			dot.Position = UDim2.fromOffset(toe[1], toe[2])
			dot.BackgroundColor3 = Color3.new(1, 1, 1)
			dot.Parent = iconBox
			styleCorner(dot, 4)
		end
	elseif iconKind == "Rebirth" then
		-- Star/portal ring icon
		local ring = Instance.new("Frame")
		ring.Size = UDim2.fromOffset(22, 22)
		ring.Position = UDim2.fromOffset(3, 3)
		ring.BackgroundTransparency = 1
		ring.Parent = iconBox
		styleCorner(ring, 11)
		local rs = Instance.new("UIStroke")
		rs.Thickness = 4
		rs.Color = Color3.fromRGB(255, 240, 120)
		rs.Parent = ring
		local core = Instance.new("Frame")
		core.Size = UDim2.fromOffset(8, 8)
		core.Position = UDim2.fromOffset(10, 10)
		core.BackgroundColor3 = Color3.new(1, 1, 1)
		core.Parent = iconBox
		styleCorner(core, 4)
	end

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -38, 0.86, 0)
	txt.Position = UDim2.new(0, 34, 0.07, 0)
	txt.BackgroundTransparency = 1
	txt.Font = Enum.Font.FredokaOne
	txt.Text = label
	txt.TextColor3 = Color3.new(1, 1, 1)
	txt.TextScaled = true
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.TextStrokeTransparency = 0.2
	txt.TextStrokeColor3 = Color3.fromRGB(16, 18, 26)
	txt.Parent = btn

	return btn
end

-- Live 3D ViewportFrame thumbnail for any animal (with dark '?' silhouette if locked in Index!)
local function makePetViewport(
	parent: Instance,
	animalId: string,
	bodyColor: Color3,
	mutation: Types.MutationId?,
	isDiscovered: boolean,
	size: UDim2,
	pos: UDim2
)
	local vp = Instance.new("ViewportFrame")
	vp.Size = size
	vp.Position = pos
	vp.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	vp.Ambient = if isDiscovered then Color3.fromRGB(185, 195, 210) else Color3.new(0, 0, 0)
	vp.LightColor = if isDiscovered then Color3.fromRGB(255, 250, 235) else Color3.new(0, 0, 0)
	vp.Parent = parent
	styleCorner(vp, 8)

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
	cam.CFrame = CFrame.lookAt(Vector3.new(maxDim * 1.1, maxDim * 0.65, maxDim * 1.25), Vector3.new(0, 0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam

	if not isDiscovered then
		local q = Instance.new("TextLabel")
		q.Size = UDim2.fromScale(1, 1)
		q.BackgroundTransparency = 1
		q.Text = "?"
		q.Font = Enum.Font.FredokaOne
		q.TextScaled = true
		q.TextColor3 = Color3.fromRGB(160, 172, 195)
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
	local token = os.clock()
	notifyLbl:SetAttribute("Token", token)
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

local function addRow(height: number): Frame
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -12, 0, height)
	row.BackgroundColor3 = Color3.fromRGB(34, 40, 56)
	row.Parent = modalContent
	styleCorner(row, 8)
	return row
end

local function addHeader(text: string, color: Color3)
	local h = Instance.new("TextLabel")
	h.Size = UDim2.new(1, -12, 0, 26)
	h.BackgroundTransparency = 1
	h.Font = Enum.Font.GothamBlack
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.TextScaled = true
	h.TextColor3 = color
	h.Text = "  " .. text
	h.Parent = modalContent
end

local function renderModal()
	if not modalFrame or not modalTitle or not modalContent or not currentSnap or not activeTab then
		return
	end
	clearModal()
	local snap = currentSnap
	modalFrame.Visible = true

	if activeTab == "Shop" then
		modalTitle.Text = "Shop, Dummies & Codes"

		addHeader("PEN EXPANSION", Color3.fromRGB(115, 255, 130))
		local penRow = addRow(54)
		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.fromScale(0.62, 1)
		pLbl.Position = UDim2.fromOffset(12, 0)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.GothamBold
		pLbl.TextColor3 = Color3.new(1, 1, 1)
		pLbl.TextXAlignment = Enum.TextXAlignment.Left
		pLbl.TextScaled = true
		pLbl.Text = string.format("Upgrade Pen Slots (%d -> %d)", snap.PenCapacity, snap.PenCapacity + 1)
		pLbl.Parent = penRow
		local pBtn = makeButton(
			penRow,
			FormatNumber.Cash(snap.PenUpgradeCost),
			Color3.fromRGB(70, 195, 95),
			UDim2.fromScale(0.32, 0.72),
			UDim2.fromScale(0.65, 0.14)
		)
		pBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("UpgradePen"):InvokeServer()
			AudioController.Play(if ok then "Buy" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
		end)

		addHeader("LASSOS (LUCK & DICE ROLLS)", Color3.fromRGB(255, 215, 75))
		for _, lasso in Lassos.List do
			local row = addRow(54)
			local owned = snap.OwnedLassos[lasso.Id]
			local equipped = (snap.EquippedLassoId == lasso.Id)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.62, 0.9)
			lbl.Position = UDim2.new(0, 12, 0.05, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.TextColor3 = Multipliers.RarityColors[lasso.Rarity] or Color3.new(1, 1, 1)
			lbl.Text = string.format("%s [%s]  •  %s", lasso.Name, lasso.Rarity, table.concat(lasso.Dice, ", "))
			lbl.Parent = row

			local btnText = if equipped then "EQUIPPED" elseif owned then "EQUIP" else FormatNumber.Cash(lasso.Price)
			local btnCol = if equipped
				then Color3.fromRGB(90, 95, 115)
				elseif owned then Color3.fromRGB(70, 150, 245)
				else Color3.fromRGB(240, 165, 45)
			local btn = makeButton(row, btnText, btnCol, UDim2.fromScale(0.32, 0.72), UDim2.fromScale(0.65, 0.14))
			btn.MouseButton1Click:Connect(function()
				local ok, msg = Remotes.Function(if owned then "EquipLasso" else "BuyLasso"):InvokeServer(lasso.Id)
				AudioController.Play(if ok then "Buy" else "Error")
				HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
			end)
		end

		addHeader("TRAINING DUMMIES (+RANGE)", Color3.fromRGB(105, 215, 255))
		for _, dummy in Dummies.List do
			local row = addRow(50)
			local owned = snap.UnlockedDummies[dummy.Id]
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.62, 0.9)
			lbl.Position = UDim2.new(0, 12, 0.05, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextScaled = true
			lbl.TextColor3 = dummy.Color
			lbl.Text = string.format("%s  •  +%s Range/hit", dummy.Name, FormatNumber.Abbreviate(dummy.RangePerHit))
			lbl.Parent = row

			local btnText = if owned then "TRAIN" else FormatNumber.Cash(dummy.Price)
			local btnCol = if owned then Color3.fromRGB(65, 155, 240) else Color3.fromRGB(240, 165, 45)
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
		local codeRow = addRow(54)
		local box = Instance.new("TextBox")
		box.Size = UDim2.fromScale(0.62, 0.72)
		box.Position = UDim2.new(0, 10, 0.14, 0)
		box.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
		box.TextColor3 = Color3.new(1, 1, 1)
		box.PlaceholderText = "LASSO, RELEASE, LUCKYROPE"
		box.Font = Enum.Font.GothamBold
		box.TextScaled = true
		box.Text = ""
		box.Parent = codeRow
		styleCorner(box, 8)
		local rBtn = makeButton(
			codeRow,
			"REDEEM",
			Color3.fromRGB(165, 95, 255),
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
		modalTitle.Text = string.format("My Animals (%d/%d Equipped)", snap.EquippedCount, snap.PenCapacity)

		local filterRow = addRow(42)
		local autoSellBtn = makeButton(
			filterRow,
			if snap.AutoSellCommon then "AUTO-SELL: ON" else "AUTO-SELL: OFF",
			if snap.AutoSellCommon then Color3.fromRGB(64, 212, 95) else Color3.fromRGB(85, 95, 118),
			UDim2.fromScale(0.46, 0.76),
			UDim2.fromScale(0.02, 0.12)
		)
		autoSellBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("ToggleAutoSellCommon"):InvokeServer()
			AudioController.Play(if ok then "Click" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(255, 225, 90) else Color3.fromRGB(255, 120, 120))
		end)

		local sortBtn = makeButton(
			filterRow,
			"SORT: " .. (if sortMode == "Income" then "BEST $/s" else "NEWEST"),
			Color3.fromRGB(65, 145, 240),
			UDim2.fromScale(0.46, 0.76),
			UDim2.fromScale(0.52, 0.12)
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

		for _, inst in sorted do
			local cfg = Animals.ById[inst.AnimalId]
			if cfg then
				local row = addRow(64)
				makePetViewport(
					row,
					inst.AnimalId,
					cfg.BodyColor,
					inst.Mutation,
					true,
					UDim2.fromOffset(52, 52),
					UDim2.fromOffset(6, 6)
				)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(0.46, -62, 0.88, 0)
				lbl.Position = UDim2.new(0, 64, 0.06, 0)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextScaled = true
				lbl.TextColor3 = Multipliers.RarityColors[cfg.Rarity] or Color3.new(1, 1, 1)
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
					if inst.Equipped then Color3.fromRGB(95, 105, 130) else Color3.fromRGB(70, 195, 95),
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
					if inst.Locked then Color3.fromRGB(95, 65, 68) else Color3.fromRGB(220, 75, 75),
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
		modalTitle.Text = "Animal Index & Trails"
		for _, zone in Zones.List do
			local zAnimals = Animals.ByZone[zone.Id] or {}
			local found = 0
			for _, a in zAnimals do
				if snap.Index[a.Id] then
					found += 1
				end
			end
			local unlocked = snap.UnlockedTrails[zone.Id]
			local row = addRow(38)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.64, 0.88)
			lbl.Position = UDim2.new(0, 12, 0.06, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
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
			lbl.Parent = row

			if unlocked then
				local isEq = snap.EquippedTrailZoneId == zone.Id
				local btn = makeButton(
					row,
					if isEq then "ACTIVE" else "EQUIP",
					if isEq then Color3.fromRGB(85, 95, 120) else Color3.fromRGB(70, 185, 245),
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
				req.Font = Enum.Font.GothamBold
				req.TextScaled = true
				req.TextColor3 = Color3.fromRGB(170, 180, 200)
				req.Text = FormatNumber.Abbreviate(zone.RangeRequired) .. " Rng"
				req.Parent = row
			end

			-- Compact 4-card 3D preview strip showing caught pets vs darkened '?' silhouettes!
			local strip = addRow(68)
			strip.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
			local sl = Instance.new("UIListLayout")
			sl.FillDirection = Enum.FillDirection.Horizontal
			sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
			sl.VerticalAlignment = Enum.VerticalAlignment.Center
			sl.Padding = UDim.new(0, 8)
			sl.Parent = strip

			for _, a in zAnimals do
				local discovered = snap.Index[a.Id] == true
				local cardSlot = Instance.new("Frame")
				cardSlot.Size = UDim2.fromOffset(122, 58)
				cardSlot.BackgroundColor3 = Color3.fromRGB(36, 42, 58)
				cardSlot.Parent = strip
				styleCorner(cardSlot, 8)
				makePetViewport(
					cardSlot,
					a.Id,
					a.BodyColor,
					nil,
					discovered,
					UDim2.fromOffset(48, 48),
					UDim2.fromOffset(5, 5)
				)
				local nm = Instance.new("TextLabel")
				nm.Size = UDim2.new(1, -58, 0.86, 0)
				nm.Position = UDim2.new(0, 56, 0.07, 0)
				nm.BackgroundTransparency = 1
				nm.Font = Enum.Font.GothamBold
				nm.TextScaled = true
				nm.TextXAlignment = Enum.TextXAlignment.Left
				nm.TextColor3 = if discovered
					then (Multipliers.RarityColors[a.Rarity] or Color3.new(1, 1, 1))
					else Color3.fromRGB(125, 134, 154)
				nm.Text = if discovered then a.Name else "???"
				nm.Parent = cardSlot
			end
		end
	elseif activeTab == "Rebirth" then
		modalTitle.Text = "Rebirth"
		local row = addRow(148)
		local info = Instance.new("TextLabel")
		info.Size = UDim2.new(1, -24, 0, 76)
		info.Position = UDim2.fromOffset(12, 10)
		info.BackgroundTransparency = 1
		info.Font = Enum.Font.GothamBold
		info.TextColor3 = Color3.new(1, 1, 1)
		info.TextScaled = true
		info.Text = string.format(
			"Rebirths: %d  (Current: %.1fx Cash)\nResets Cash & Range • Keeps Animals, Lassos, Dummies & Trails\nCost: %s",
			snap.Rebirths,
			snap.RebirthMultiplier,
			FormatNumber.Cash(snap.NextRebirthCost)
		)
		info.Parent = row

		local rbBtn = makeButton(
			row,
			"REBIRTH (+0.5x)",
			Color3.fromRGB(185, 85, 255),
			UDim2.new(0.6, 0, 0, 42),
			UDim2.new(0.2, 0, 0, 92)
		)
		rbBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("PerformRebirth"):InvokeServer()
			AudioController.Play(if ok then "Rebirth" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(220, 145, 255) else Color3.fromRGB(255, 120, 120))
		end)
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
	if not boostLbl or not currentSnap then
		return
	end
	local now = os.time()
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

	if eventBanner then
		local ev = currentSnap.ActiveEvent
		if ev and ev.EndsAt > now then
			local left = formatRemaining(ev.EndsAt, now) or ""
			eventBanner.Text = string.format("EVENT: %s (%s)  •  %s", ev.Name, ev.Description, left)
			eventBanner.BackgroundColor3 = ev.AccentColor
			eventBanner.Visible = true
		else
			eventBanner.Visible = false
		end
	end
end

function HUDController.Init(): ScreenGui
	local sg = Instance.new("ScreenGui")
	sg.Name = "LassoHUD"
	sg.ResetOnSpawn = false
	sg.Parent = localPlayer:WaitForChild("PlayerGui")

	-- TOP CENTER: Bold RANGE header + sleek dark-bordered NEXT: <BIOME> progress bar
	local rHeader = Instance.new("TextLabel")
	rHeader.Size = UDim2.fromOffset(380, 42)
	rHeader.Position = UDim2.new(0.5, -190, 0, 8)
	rHeader.BackgroundTransparency = 1
	rHeader.Font = Enum.Font.FredokaOne
	rHeader.TextScaled = true
	rHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	rHeader.TextStrokeTransparency = 0.05
	rHeader.TextStrokeColor3 = Color3.fromRGB(16, 18, 26)
	rHeader.Text = "RANGE: 0"
	rHeader.Parent = sg
	rangeLbl = rHeader

	local nextTitle = Instance.new("TextLabel")
	nextTitle.Size = UDim2.fromOffset(260, 22)
	nextTitle.Position = UDim2.new(0.5, -130, 0, 50)
	nextTitle.BackgroundTransparency = 1
	nextTitle.Font = Enum.Font.FredokaOne
	nextTitle.TextScaled = true
	nextTitle.TextColor3 = Color3.fromRGB(255, 105, 95)
	nextTitle.TextStrokeTransparency = 0.1
	nextTitle.TextStrokeColor3 = Color3.fromRGB(16, 18, 26)
	nextTitle.Text = "NEXT: FOREST"
	nextTitle.Parent = sg
	nextZoneTitleLbl = nextTitle

	local pBack = Instance.new("Frame")
	pBack.Size = UDim2.fromOffset(390, 26)
	pBack.Position = UDim2.new(0.5, -195, 0, 74)
	pBack.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
	pBack.Parent = sg
	styleCorner(pBack, 13)
	local pStroke = Instance.new("UIStroke")
	pStroke.Thickness = 3
	pStroke.Color = Color3.fromRGB(16, 18, 26)
	pStroke.Parent = pBack

	local pFill = Instance.new("Frame")
	pFill.Size = UDim2.fromScale(0, 1)
	pFill.BackgroundColor3 = Color3.fromRGB(245, 72, 66)
	pFill.Parent = pBack
	styleCorner(pFill, 13)
	local pGrad = Instance.new("UIGradient")
	pGrad.Color = ColorSequence.new(Color3.fromRGB(255, 88, 68), Color3.fromRGB(255, 195, 48))
	pGrad.Parent = pFill
	progressFill = pFill

	local pText = Instance.new("TextLabel")
	pText.Size = UDim2.fromScale(1, 0.85)
	pText.Position = UDim2.fromScale(0, 0.08)
	pText.BackgroundTransparency = 1
	pText.Font = Enum.Font.FredokaOne
	pText.TextScaled = true
	pText.TextColor3 = Color3.new(1, 1, 1)
	pText.TextStrokeTransparency = 0.15
	pText.TextStrokeColor3 = Color3.fromRGB(16, 18, 26)
	pText.Text = "0 / 25"
	pText.Parent = pBack
	progressLbl = pText

	-- TOP RIGHT: Sleek Cash / $/s / Rebirth pills
	local statsBox = Instance.new("Frame")
	statsBox.Size = UDim2.fromOffset(220, 74)
	statsBox.Position = UDim2.new(1, -234, 0, 12)
	statsBox.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	statsBox.BackgroundTransparency = 0.14
	statsBox.Parent = sg
	styleCorner(statsBox, 12)
	local sbStroke = Instance.new("UIStroke")
	sbStroke.Thickness = 2.5
	sbStroke.Color = Color3.fromRGB(16, 18, 26)
	sbStroke.Parent = statsBox

	local cLbl = Instance.new("TextLabel")
	cLbl.Size = UDim2.new(1, -16, 0, 26)
	cLbl.Position = UDim2.fromOffset(8, 4)
	cLbl.BackgroundTransparency = 1
	cLbl.Font = Enum.Font.FredokaOne
	cLbl.TextScaled = true
	cLbl.TextXAlignment = Enum.TextXAlignment.Right
	cLbl.TextColor3 = Color3.fromRGB(95, 255, 115)
	cLbl.TextStrokeTransparency = 0.2
	cLbl.Text = "$0"
	cLbl.Parent = statsBox
	cashLbl = cLbl

	local rtLbl = Instance.new("TextLabel")
	rtLbl.Size = UDim2.new(1, -16, 0, 20)
	rtLbl.Position = UDim2.fromOffset(8, 30)
	rtLbl.BackgroundTransparency = 1
	rtLbl.Font = Enum.Font.FredokaOne
	rtLbl.TextScaled = true
	rtLbl.TextXAlignment = Enum.TextXAlignment.Right
	rtLbl.TextColor3 = Color3.fromRGB(255, 224, 72)
	rtLbl.TextStrokeTransparency = 0.2
	rtLbl.Text = "$0/s"
	rtLbl.Parent = statsBox
	rateLbl = rtLbl

	local rbLbl = Instance.new("TextLabel")
	rbLbl.Size = UDim2.new(1, -16, 0, 18)
	rbLbl.Position = UDim2.fromOffset(8, 51)
	rbLbl.BackgroundTransparency = 1
	rbLbl.Font = Enum.Font.GothamBlack
	rbLbl.TextScaled = true
	rbLbl.TextXAlignment = Enum.TextXAlignment.Right
	rbLbl.TextColor3 = Color3.fromRGB(220, 130, 255)
	rbLbl.Text = "REBIRTH 0"
	rbLbl.Parent = statsBox
	rebirthLbl = rbLbl

	-- LEFT SIDE: Glossy procedural vector-icon vertical menu buttons
	local sideCol = Instance.new("Frame")
	sideCol.Name = "LeftMenu"
	sideCol.Size = UDim2.fromOffset(126, 236)
	sideCol.Position = UDim2.new(0, 14, 0.5, -118)
	sideCol.BackgroundTransparency = 1
	sideCol.Parent = sg
	local sideLayout = Instance.new("UIListLayout")
	sideLayout.Padding = UDim.new(0, 10)
	sideLayout.Parent = sideCol

	makeIconMenuButton(sideCol, "SHOP", Color3.fromRGB(245, 72, 92), "Shop").MouseButton1Click:Connect(function()
		HUDController.OpenTab("Shop")
	end)
	makeIconMenuButton(sideCol, "INDEX", Color3.fromRGB(58, 168, 252), "Index").MouseButton1Click:Connect(function()
		HUDController.OpenTab("Index")
	end)
	makeIconMenuButton(sideCol, "PETS", Color3.fromRGB(255, 118, 168), "Pets").MouseButton1Click:Connect(function()
		HUDController.OpenTab("Pets")
	end)
	makeIconMenuButton(sideCol, "REBIRTH", Color3.fromRGB(178, 92, 255), "Rebirth").MouseButton1Click:Connect(function()
		HUDController.OpenTab("Rebirth")
	end)

	-- Active global event banner
	local evLbl = Instance.new("TextLabel")
	evLbl.Size = UDim2.fromOffset(420, 26)
	evLbl.Position = UDim2.new(0.5, -210, 0, 106)
	evLbl.BackgroundColor3 = Color3.fromRGB(255, 185, 45)
	evLbl.Font = Enum.Font.GothamBlack
	evLbl.TextScaled = true
	evLbl.TextColor3 = Color3.fromRGB(20, 22, 30)
	evLbl.Visible = false
	evLbl.Parent = sg
	styleCorner(evLbl, 8)
	eventBanner = evLbl

	-- Active boost timer readout
	local bLbl = Instance.new("TextLabel")
	bLbl.Size = UDim2.fromOffset(400, 22)
	bLbl.Position = UDim2.new(0.5, -200, 1, -98)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.GothamBlack
	bLbl.TextScaled = true
	bLbl.TextColor3 = Color3.fromRGB(255, 230, 95)
	bLbl.TextStrokeTransparency = 0.25
	bLbl.Visible = false
	bLbl.Parent = sg
	boostLbl = bLbl

	-- Notification toast
	local nLbl = Instance.new("TextLabel")
	nLbl.Size = UDim2.fromOffset(440, 30)
	nLbl.Position = UDim2.new(0.5, -220, 0, 188)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextStrokeTransparency = 0.15
	nLbl.Visible = false
	nLbl.Parent = sg
	notifyLbl = nLbl

	-- BOTTOM CENTER: Compact Equip Best & Auto Train
	local bot = Instance.new("Frame")
	bot.Size = UDim2.fromOffset(300, 52)
	bot.Position = UDim2.new(0.5, -150, 1, -66)
	bot.BackgroundTransparency = 1
	bot.Parent = sg
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 10)
	bl.Parent = bot

	makeButton(bot, "EQUIP BEST", Color3.fromRGB(64, 212, 82), UDim2.fromOffset(138, 46)).MouseButton1Click:Connect(
		function()
			local _, msg = Remotes.Function("EquipBest"):InvokeServer()
			AudioController.Play("Buy")
			HUDController.Notify(msg or "Equipped best!", Color3.fromRGB(115, 255, 130))
		end
	)

	local ab = makeButton(bot, "AUTO TRAIN", Color3.fromRGB(58, 152, 248), UDim2.fromOffset(138, 46))
	ab.MouseButton1Click:Connect(function()
		local _, msg = Remotes.Function("ToggleAutoTrain"):InvokeServer()
		AudioController.Play("Click")
		HUDController.Notify(msg or "Toggled!", Color3.fromRGB(120, 215, 255))
	end)
	autoBtn = ab

	-- BOTTOM RIGHT: Separate SFX & BGM mute toggles
	local audioBar = Instance.new("Frame")
	audioBar.Size = UDim2.fromOffset(136, 40)
	audioBar.Position = UDim2.new(1, -150, 1, -54)
	audioBar.BackgroundTransparency = 1
	audioBar.Parent = sg
	local al = Instance.new("UIListLayout")
	al.FillDirection = Enum.FillDirection.Horizontal
	al.Padding = UDim.new(0, 6)
	al.Parent = audioBar

	local sfxBtn = makeButton(audioBar, "SFX", Color3.fromRGB(52, 62, 82), UDim2.fromOffset(64, 38))
	sfxBtn.MouseButton1Click:Connect(function()
		local isMuted = AudioController.ToggleMute()
		sfxBtn.Text = if isMuted then "SFX X" else "SFX"
		sfxBtn.BackgroundColor3 = if isMuted then Color3.fromRGB(205, 62, 68) else Color3.fromRGB(52, 62, 82)
	end)

	local bgmBtn = makeButton(audioBar, "BGM", Color3.fromRGB(52, 62, 82), UDim2.fromOffset(64, 38))
	bgmBtn.MouseButton1Click:Connect(function()
		local isMuted = AudioController.ToggleMusic()
		bgmBtn.Text = if isMuted then "BGM X" else "BGM"
		bgmBtn.BackgroundColor3 = if isMuted then Color3.fromRGB(205, 62, 68) else Color3.fromRGB(52, 62, 82)
	end)

	-- Touch-friendly hint chip adapted via modern PreferredInput API (no TouchEnabled hack!)
	local touchChip = Instance.new("TextLabel")
	touchChip.Name = "InputHint"
	touchChip.Size = UDim2.fromOffset(220, 24)
	touchChip.Position = UDim2.new(0.5, -110, 1, -124)
	touchChip.BackgroundTransparency = 1
	touchChip.Font = Enum.Font.GothamBold
	touchChip.TextScaled = true
	touchChip.TextColor3 = Color3.fromRGB(240, 248, 255)
	touchChip.TextStrokeTransparency = 0.25
	touchChip.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch
		then "Tap / Hold an animal to Lasso!"
		else "Click / Hold an animal to Lasso!"
	touchChip.Parent = sg

	-- Modal window (responsive UISizeConstraint for mobile/tablet/desktop)
	local mf = Instance.new("Frame")
	mf.Size = UDim2.fromScale(0.82, 0.72)
	mf.AnchorPoint = Vector2.new(0.5, 0.5)
	mf.Position = UDim2.fromScale(0.5, 0.5)
	mf.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	mf.Visible = false
	mf.ZIndex = 15
	mf.Parent = sg
	styleCorner(mf, 14)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(610, 440)
	constraint.MinSize = Vector2.new(300, 260)
	constraint.Parent = mf
	local ms = Instance.new("UIStroke")
	ms.Thickness = 3
	ms.Color = Color3.fromRGB(90, 105, 140)
	ms.Parent = mf
	modalFrame = mf

	local mt = Instance.new("TextLabel")
	mt.Size = UDim2.new(1, -60, 0, 40)
	mt.Position = UDim2.fromOffset(16, 8)
	mt.BackgroundTransparency = 1
	mt.Font = Enum.Font.FredokaOne
	mt.TextScaled = true
	mt.TextXAlignment = Enum.TextXAlignment.Left
	mt.TextColor3 = Color3.new(1, 1, 1)
	mt.ZIndex = 16
	mt.Parent = mf
	modalTitle = mt

	local closeBtn =
		makeButton(mf, "X", Color3.fromRGB(220, 75, 75), UDim2.fromOffset(34, 34), UDim2.new(1, -44, 0, 10))
	closeBtn.ZIndex = 16
	closeBtn.MouseButton1Click:Connect(function()
		AudioController.Play("Click")
		mf.Visible = false
		activeTab = nil
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -64)
	scroll.Position = UDim2.fromOffset(12, 52)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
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
	of.Size = UDim2.fromOffset(340, 180)
	of.Position = UDim2.new(0.5, -170, 0.5, -90)
	of.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	of.Visible = false
	of.ZIndex = 20
	of.Parent = sg
	styleCorner(of, 14)
	local osStroke = Instance.new("UIStroke")
	osStroke.Thickness = 3
	osStroke.Color = Color3.fromRGB(255, 215, 75)
	osStroke.Parent = of
	offlineFrame = of

	local oTitle = Instance.new("TextLabel")
	oTitle.Size = UDim2.new(1, -24, 0, 36)
	oTitle.Position = UDim2.fromOffset(12, 14)
	oTitle.BackgroundTransparency = 1
	oTitle.Font = Enum.Font.FredokaOne
	oTitle.TextScaled = true
	oTitle.TextColor3 = Color3.fromRGB(255, 230, 95)
	oTitle.Text = "WELCOME BACK!"
	oTitle.ZIndex = 21
	oTitle.Parent = of

	local oAmt = Instance.new("TextLabel")
	oAmt.Size = UDim2.new(1, -24, 0, 48)
	oAmt.Position = UDim2.fromOffset(12, 58)
	oAmt.BackgroundTransparency = 1
	oAmt.Font = Enum.Font.FredokaOne
	oAmt.TextScaled = true
	oAmt.TextColor3 = Color3.fromRGB(115, 255, 130)
	oAmt.Text = "+$0"
	oAmt.ZIndex = 21
	oAmt.Parent = of
	offlineAmtLbl = oAmt

	local claimBtn =
		makeButton(of, "AWESOME!", Color3.fromRGB(70, 195, 95), UDim2.fromOffset(180, 42), UDim2.new(0.5, -90, 1, -56))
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
		rebirthLbl.Text = "REBIRTH " .. tostring(snap.Rebirths)
	end
	if autoBtn then
		autoBtn.BackgroundColor3 = if snap.AutoTrain then Color3.fromRGB(64, 218, 108) else Color3.fromRGB(58, 152, 248)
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
	if modalFrame and modalFrame.Visible and activeTab then
		renderModal()
	end
end

return HUDController
