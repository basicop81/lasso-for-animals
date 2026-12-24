--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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
local muteBtn: TextButton? = nil
local modalFrame: Frame? = nil
local modalTitle: TextLabel? = nil
local modalContent: ScrollingFrame? = nil
local notifyLbl: TextLabel? = nil
local offlineFrame: Frame? = nil
local offlineAmtLbl: TextLabel? = nil
local activeTab: string? = nil

local function styleCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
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
	return b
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
		local fLbl = Instance.new("TextLabel")
		fLbl.Size = UDim2.fromScale(0.6, 0.85)
		fLbl.Position = UDim2.new(0, 12, 0.08, 0)
		fLbl.BackgroundTransparency = 1
		fLbl.Font = Enum.Font.GothamBold
		fLbl.TextXAlignment = Enum.TextXAlignment.Left
		fLbl.TextScaled = true
		fLbl.TextColor3 = Color3.fromRGB(220, 228, 242)
		fLbl.Text = "Auto-Sell Plain Common Dupes"
		fLbl.Parent = filterRow

		local autoSellBtn = makeButton(
			filterRow,
			if snap.AutoSellCommon then "ON" else "OFF",
			if snap.AutoSellCommon then Color3.fromRGB(64, 212, 95) else Color3.fromRGB(85, 95, 118),
			UDim2.fromScale(0.32, 0.74),
			UDim2.fromScale(0.65, 0.13)
		)
		autoSellBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("ToggleAutoSellCommon"):InvokeServer()
			AudioController.Play(if ok then "Click" else "Error")
			HUDController.Notify(msg, if ok then Color3.fromRGB(255, 225, 90) else Color3.fromRGB(255, 120, 120))
		end)

		local sorted = table.clone(snap.Animals)
		table.sort(sorted, function(a, b)
			return a.IncomePerSec > b.IncomePerSec
		end)
		for _, inst in sorted do
			local cfg = Animals.ById[inst.AnimalId]
			if cfg then
				local row = addRow(54)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.45, 0.9)
				lbl.Position = UDim2.new(0, 10, 0.05, 0)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextScaled = true
				lbl.TextColor3 = Multipliers.RarityColors[cfg.Rarity] or Color3.new(1, 1, 1)
				local mut = if inst.Mutation ~= "None" then inst.Mutation .. " " else ""
				local lockTag = if inst.Locked then "[LOCK] " else ""
				lbl.Text = string.format(
					"%s%s%s (%s) • %s",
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
					UDim2.fromScale(0.16, 0.72),
					UDim2.fromScale(0.46, 0.14)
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
					UDim2.fromScale(0.18, 0.72),
					UDim2.fromScale(0.63, 0.14)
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
					UDim2.fromScale(0.15, 0.72),
					UDim2.fromScale(0.82, 0.14)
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
			local row = addRow(54)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.62, 0.9)
			lbl.Position = UDim2.new(0, 12, 0.05, 0)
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
					UDim2.fromScale(0.32, 0.72),
					UDim2.fromScale(0.65, 0.14)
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
				req.Size = UDim2.fromScale(0.32, 0.72)
				req.Position = UDim2.fromScale(0.65, 0.14)
				req.BackgroundTransparency = 1
				req.Font = Enum.Font.GothamBold
				req.TextScaled = true
				req.TextColor3 = Color3.fromRGB(170, 180, 200)
				req.Text = FormatNumber.Abbreviate(zone.RangeRequired) .. " Rng"
				req.Parent = row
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

	-- TOP CENTER: Iconic bold RANGE header + sleek dark-bordered NEXT: <BIOME> progress bar!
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
	statsBox.Size = UDim2.fromOffset(230, 74)
	statsBox.Position = UDim2.new(1, -244, 0, 12)
	statsBox.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	statsBox.BackgroundTransparency = 0.16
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

	-- LEFT SIDE: Chunky floating icon buttons matching reference style!
	local sideCol = Instance.new("Frame")
	sideCol.Size = UDim2.fromOffset(92, 230)
	sideCol.Position = UDim2.new(0, 14, 0.5, -115)
	sideCol.BackgroundTransparency = 1
	sideCol.Parent = sg
	local sideLayout = Instance.new("UIListLayout")
	sideLayout.Padding = UDim.new(0, 10)
	sideLayout.Parent = sideCol

	makeButton(sideCol, "SHOP", Color3.fromRGB(245, 72, 92), UDim2.fromOffset(88, 48)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Shop")
		end
	)
	makeButton(sideCol, "INDEX", Color3.fromRGB(58, 168, 252), UDim2.fromOffset(88, 48)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Index")
		end
	)
	makeButton(sideCol, "PETS", Color3.fromRGB(255, 132, 180), UDim2.fromOffset(88, 48)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Pets")
		end
	)
	makeButton(sideCol, "REBIRTH", Color3.fromRGB(178, 92, 255), UDim2.fromOffset(88, 48)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Rebirth")
		end
	)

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
	nLbl.Position = UDim2.new(0.5, -220, 0, 136)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextStrokeTransparency = 0.15
	nLbl.Visible = false
	nLbl.Parent = sg
	notifyLbl = nLbl

	-- BOTTOM CENTER: Crisp action buttons (Equip Best & Auto Train)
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

	-- BOTTOM RIGHT: Audio mute toggle
	local mBtn = makeButton(sg, "SFX", Color3.fromRGB(52, 62, 82), UDim2.fromOffset(64, 40), UDim2.new(1, -78, 1, -54))
	mBtn.MouseButton1Click:Connect(function()
		local isMuted = AudioController.ToggleMute()
		mBtn.Text = if isMuted then "MUTE" else "SFX"
		mBtn.BackgroundColor3 = if isMuted then Color3.fromRGB(205, 62, 68) else Color3.fromRGB(52, 62, 82)
	end)
	muteBtn = mBtn

	-- Modal window
	local mf = Instance.new("Frame")
	mf.Size = UDim2.fromOffset(580, 410)
	mf.Position = UDim2.new(0.5, -290, 0.5, -205)
	mf.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	mf.Visible = false
	mf.Parent = sg
	styleCorner(mf, 14)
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
	mt.Parent = mf
	modalTitle = mt

	local closeBtn =
		makeButton(mf, "X", Color3.fromRGB(220, 75, 75), UDim2.fromOffset(34, 34), UDim2.new(1, -44, 0, 10))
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
	oTitle.Parent = of

	local oAmt = Instance.new("TextLabel")
	oAmt.Size = UDim2.new(1, -24, 0, 48)
	oAmt.Position = UDim2.fromOffset(12, 58)
	oAmt.BackgroundTransparency = 1
	oAmt.Font = Enum.Font.FredokaOne
	oAmt.TextScaled = true
	oAmt.TextColor3 = Color3.fromRGB(115, 255, 130)
	oAmt.Text = "+$0"
	oAmt.Parent = of
	offlineAmtLbl = oAmt

	local claimBtn =
		makeButton(of, "AWESOME!", Color3.fromRGB(70, 195, 95), UDim2.fromOffset(180, 42), UDim2.new(0.5, -90, 1, -56))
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

	if muteBtn then
		muteBtn.Visible = true
	end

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
