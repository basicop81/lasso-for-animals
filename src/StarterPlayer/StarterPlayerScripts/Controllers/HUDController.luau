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
	b.AutoButtonColor = true
	b.Parent = parent
	styleCorner(b, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 24, 34)
	stroke.Parent = b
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
		local sorted = table.clone(snap.Animals)
		table.sort(sorted, function(a, b)
			return a.IncomePerSec > b.IncomePerSec
		end)
		for _, inst in sorted do
			local cfg = Animals.ById[inst.AnimalId]
			if cfg then
				local row = addRow(54)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.54, 0.9)
				lbl.Position = UDim2.new(0, 10, 0.05, 0)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextScaled = true
				lbl.TextColor3 = Multipliers.RarityColors[cfg.Rarity] or Color3.new(1, 1, 1)
				local mut = if inst.Mutation ~= "None" then inst.Mutation .. " " else ""
				lbl.Text =
					string.format("%s%s (%s) • %s", mut, cfg.Name, inst.Size, FormatNumber.PerSec(inst.IncomePerSec))
				lbl.Parent = row

				local eqBtn = makeButton(
					row,
					if inst.Equipped then "UNEQUIP" else "EQUIP",
					if inst.Equipped then Color3.fromRGB(95, 105, 130) else Color3.fromRGB(70, 195, 95),
					UDim2.fromScale(0.21, 0.72),
					UDim2.fromScale(0.55, 0.14)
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
					Color3.fromRGB(220, 75, 75),
					UDim2.fromScale(0.2, 0.72),
					UDim2.fromScale(0.78, 0.14)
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

	-- Top stats bar
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.fromOffset(580, 54)
	topBar.Position = UDim2.new(0.5, -290, 0, 10)
	topBar.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	topBar.BackgroundTransparency = 0.1
	topBar.Parent = sg
	styleCorner(topBar, 14)

	local function makeStat(name: string, xScale: number, col: Color3): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.Size = UDim2.new(0.24, -4, 0.8, 0)
		lbl.Position = UDim2.new(xScale, 6, 0.1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.FredokaOne
		lbl.TextScaled = true
		lbl.TextColor3 = col
		lbl.Text = "0"
		lbl.Parent = topBar
		return lbl
	end

	cashLbl = makeStat("Cash", 0.0, Color3.fromRGB(115, 255, 130))
	rateLbl = makeStat("Rate", 0.25, Color3.fromRGB(255, 225, 90))
	rangeLbl = makeStat("Range", 0.50, Color3.fromRGB(100, 210, 255))
	rebirthLbl = makeStat("Rebirth", 0.75, Color3.fromRGB(215, 130, 255))

	-- Audio mute toggle beside top bar
	local mBtn = makeButton(sg, "SFX", Color3.fromRGB(60, 72, 98), UDim2.fromOffset(56, 40), UDim2.new(0.5, 300, 0, 17))
	mBtn.MouseButton1Click:Connect(function()
		local isMuted = AudioController.ToggleMute()
		mBtn.Text = if isMuted then "MUTE" else "SFX"
		mBtn.BackgroundColor3 = if isMuted then Color3.fromRGB(175, 65, 70) else Color3.fromRGB(60, 72, 98)
	end)
	muteBtn = mBtn

	-- Next-biome range progress bar
	local pBack = Instance.new("Frame")
	pBack.Size = UDim2.fromOffset(390, 20)
	pBack.Position = UDim2.new(0.5, -195, 0, 69)
	pBack.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	pBack.BackgroundTransparency = 0.15
	pBack.Parent = sg
	styleCorner(pBack, 10)

	local pFill = Instance.new("Frame")
	pFill.Size = UDim2.fromScale(0, 1)
	pFill.BackgroundColor3 = Color3.fromRGB(70, 225, 145)
	pFill.Parent = pBack
	styleCorner(pFill, 10)
	progressFill = pFill

	local pText = Instance.new("TextLabel")
	pText.Size = UDim2.fromScale(1, 1)
	pText.BackgroundTransparency = 1
	pText.Font = Enum.Font.GothamBlack
	pText.TextScaled = true
	pText.TextColor3 = Color3.new(1, 1, 1)
	pText.TextStrokeTransparency = 0.35
	pText.Text = "Farm"
	pText.Parent = pBack
	progressLbl = pText

	-- Active global event banner
	local evLbl = Instance.new("TextLabel")
	evLbl.Size = UDim2.fromOffset(420, 26)
	evLbl.Position = UDim2.new(0.5, -210, 0, 94)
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
	nLbl.Position = UDim2.new(0.5, -220, 0, 124)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextStrokeTransparency = 0.2
	nLbl.Visible = false
	nLbl.Parent = sg
	notifyLbl = nLbl

	-- Bottom action bar
	local bot = Instance.new("Frame")
	bot.Size = UDim2.fromOffset(690, 56)
	bot.Position = UDim2.new(0.5, -345, 1, -70)
	bot.BackgroundTransparency = 1
	bot.Parent = sg
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 8)
	bl.Parent = bot

	makeButton(bot, "EQUIP BEST", Color3.fromRGB(70, 195, 95), UDim2.fromOffset(118, 46)).MouseButton1Click:Connect(
		function()
			local _, msg = Remotes.Function("EquipBest"):InvokeServer()
			AudioController.Play("Buy")
			HUDController.Notify(msg or "Equipped best!", Color3.fromRGB(115, 255, 130))
		end
	)

	local ab = makeButton(bot, "AUTO TRAIN", Color3.fromRGB(65, 145, 240), UDim2.fromOffset(118, 46))
	ab.MouseButton1Click:Connect(function()
		local _, msg = Remotes.Function("ToggleAutoTrain"):InvokeServer()
		AudioController.Play("Click")
		HUDController.Notify(msg or "Toggled!", Color3.fromRGB(120, 215, 255))
	end)
	autoBtn = ab

	makeButton(bot, "SHOP", Color3.fromRGB(240, 165, 45), UDim2.fromOffset(96, 46)).MouseButton1Click:Connect(function()
		HUDController.OpenTab("Shop")
	end)
	makeButton(bot, "PETS", Color3.fromRGB(255, 110, 155), UDim2.fromOffset(96, 46)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Pets")
		end
	)
	makeButton(bot, "INDEX", Color3.fromRGB(55, 200, 195), UDim2.fromOffset(96, 46)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Index")
		end
	)
	makeButton(bot, "REBIRTH", Color3.fromRGB(175, 85, 255), UDim2.fromOffset(108, 46)).MouseButton1Click:Connect(
		function()
			HUDController.OpenTab("Rebirth")
		end
	)

	-- Modal window
	local mf = Instance.new("Frame")
	mf.Size = UDim2.fromOffset(580, 410)
	mf.Position = UDim2.new(0.5, -290, 0.5, -205)
	mf.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	mf.Visible = false
	mf.Parent = sg
	styleCorner(mf, 14)
	local ms = Instance.new("UIStroke")
	ms.Thickness = 2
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

	-- Live 1-second timer for boost & event countdowns
	task.spawn(function()
		while sg.Parent do
			refreshBoostReadout()
			task.wait(1)
		end
	end)

	-- Keep mute button reference live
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
		rangeLbl.Text = FormatNumber.Abbreviate(snap.Range) .. " Rng"
	end
	if rebirthLbl then
		rebirthLbl.Text = "RB " .. tostring(snap.Rebirths)
	end
	if autoBtn then
		autoBtn.BackgroundColor3 = if snap.AutoTrain then Color3.fromRGB(70, 215, 115) else Color3.fromRGB(65, 145, 240)
		autoBtn.Text = if snap.AutoTrain then "AUTO: ON" else "AUTO TRAIN"
	end
	if progressFill and progressLbl then
		if snap.NextZoneName and snap.NextZoneRangeRequired then
			local alpha = math.clamp(snap.EffectiveRange / math.max(1, snap.NextZoneRangeRequired), 0, 1)
			TweenService:Create(progressFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromScale(alpha, 1),
			}):Play()
			progressLbl.Text = string.format(
				"%s  ->  %s (%s / %s)",
				snap.CurrentZoneName,
				snap.NextZoneName,
				FormatNumber.Abbreviate(snap.EffectiveRange),
				FormatNumber.Abbreviate(snap.NextZoneRangeRequired)
			)
		else
			progressFill.Size = UDim2.fromScale(1, 1)
			progressLbl.Text = "ALL 18 BIOMES UNLOCKED!"
		end
	end
	refreshBoostReadout()
	if modalFrame and modalFrame.Visible and activeTab then
		renderModal()
	end
end

return HUDController
