--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)
local Zones = require(ReplicatedStorage.Shared.Config.Zones)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)

local HUDController = {}

local localPlayer = Players.LocalPlayer
local currentSnap: Types.HudSnapshot? = nil

local cashLbl: TextLabel? = nil
local rateLbl: TextLabel? = nil
local rangeLbl: TextLabel? = nil
local rebirthLbl: TextLabel? = nil
local autoBtn: TextButton? = nil
local modalFrame: Frame? = nil
local modalTitle: TextLabel? = nil
local modalContent: ScrollingFrame? = nil
local notifyLbl: TextLabel? = nil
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
	row.BackgroundColor3 = Color3.fromRGB(36, 42, 58)
	row.Parent = modalContent
	styleCorner(row, 8)
	return row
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

		-- Pen Upgrade Card
		local penRow = addRow(54)
		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.new(0.62, 0, 1, 0)
		pLbl.Position = UDim2.new(0, 12, 0, 0)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.GothamBold
		pLbl.TextColor3 = Color3.new(1, 1, 1)
		pLbl.TextXAlignment = Enum.TextXAlignment.Left
		pLbl.TextScaled = true
		pLbl.Text = string.format("Upgrade Pen Slots (%d → %d)", snap.PenCapacity, snap.PenCapacity + 1)
		pLbl.Parent = penRow
		local pBtn = makeButton(
			penRow,
			FormatNumber.Cash(snap.PenUpgradeCost),
			Color3.fromRGB(70, 195, 95),
			UDim2.new(0.32, 0, 0.72, 0),
			UDim2.new(0.65, 0, 0.14, 0)
		)
		pBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("UpgradePen"):InvokeServer()
			HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
		end)

		-- Lassos
		for _, lasso in Lassos.List do
			local row = addRow(56)
			local owned = snap.OwnedLassos[lasso.Id]
			local equipped = (snap.EquippedLassoId == lasso.Id)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.62, 0, 0.9, 0)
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
			local btn = makeButton(row, btnText, btnCol, UDim2.new(0.32, 0, 0.72, 0), UDim2.new(0.65, 0, 0.14, 0))
			btn.MouseButton1Click:Connect(function()
				local ok, msg = Remotes.Function(if owned then "EquipLasso" else "BuyLasso"):InvokeServer(lasso.Id)
				HUDController.Notify(msg, if ok then Color3.fromRGB(115, 255, 130) else Color3.fromRGB(255, 120, 120))
			end)
		end

		-- Promo Codes Box
		local codeRow = addRow(56)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.62, 0, 0.72, 0)
		box.Position = UDim2.new(0, 10, 0.14, 0)
		box.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
		box.TextColor3 = Color3.new(1, 1, 1)
		box.PlaceholderText = "Enter code (LASSO, RELEASE, LUCKYROPE)"
		box.Font = Enum.Font.GothamBold
		box.TextScaled = true
		box.Text = ""
		box.Parent = codeRow
		styleCorner(box, 8)
		local rBtn = makeButton(
			codeRow,
			"REDEEM",
			Color3.fromRGB(165, 95, 255),
			UDim2.new(0.32, 0, 0.72, 0),
			UDim2.new(0.65, 0, 0.14, 0)
		)
		rBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("RedeemCode"):InvokeServer(box.Text)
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
				lbl.Size = UDim2.new(0.54, 0, 0.9, 0)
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
					UDim2.new(0.21, 0, 0.72, 0),
					UDim2.new(0.55, 0, 0.14, 0)
				)
				eqBtn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("ToggleEquipAnimal"):InvokeServer(inst.UID)
					if not ok then
						HUDController.Notify(msg, Color3.fromRGB(255, 120, 120))
					end
				end)

				local sellBtn = makeButton(
					row,
					"SELL",
					Color3.fromRGB(220, 75, 75),
					UDim2.new(0.2, 0, 0.72, 0),
					UDim2.new(0.78, 0, 0.14, 0)
				)
				sellBtn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("SellAnimal"):InvokeServer(inst.UID)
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
			lbl.Size = UDim2.new(0.62, 0, 0.9, 0)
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
					UDim2.new(0.32, 0, 0.72, 0),
					UDim2.new(0.65, 0, 0.14, 0)
				)
				btn.MouseButton1Click:Connect(function()
					local ok, msg = Remotes.Function("EquipTrail"):InvokeServer(zone.Id)
					HUDController.Notify(
						msg,
						if ok then Color3.fromRGB(115, 255, 210) else Color3.fromRGB(255, 120, 120)
					)
				end)
			else
				local req = Instance.new("TextLabel")
				req.Size = UDim2.new(0.32, 0, 0.72, 0)
				req.Position = UDim2.new(0.65, 0, 0.14, 0)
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
		local row = addRow(140)
		local info = Instance.new("TextLabel")
		info.Size = UDim2.new(1, -24, 0, 74)
		info.Position = UDim2.new(0, 12, 0, 10)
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
			UDim2.new(0.2, 0, 0, 88)
		)
		rbBtn.MouseButton1Click:Connect(function()
			local ok, msg = Remotes.Function("PerformRebirth"):InvokeServer()
			HUDController.Notify(msg, if ok then Color3.fromRGB(220, 145, 255) else Color3.fromRGB(255, 120, 120))
		end)
	end
end

function HUDController.Init(): ScreenGui
	local sg = Instance.new("ScreenGui")
	sg.Name = "LassoHUD"
	sg.ResetOnSpawn = false
	sg.Parent = localPlayer:WaitForChild("PlayerGui")

	-- Top stats bar
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(0, 560, 0, 54)
	topBar.Position = UDim2.new(0.5, -280, 0, 12)
	topBar.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	topBar.BackgroundTransparency = 0.12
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

	-- Notification toast
	local nLbl = Instance.new("TextLabel")
	nLbl.Size = UDim2.new(0, 440, 0, 32)
	nLbl.Position = UDim2.new(0.5, -220, 0, 74)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextStrokeTransparency = 0.2
	nLbl.Visible = false
	nLbl.Parent = sg
	notifyLbl = nLbl

	-- Bottom action bar
	local bot = Instance.new("Frame")
	bot.Size = UDim2.new(0, 680, 0, 56)
	bot.Position = UDim2.new(0.5, -340, 1, -70)
	bot.BackgroundTransparency = 1
	bot.Parent = sg
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bl.Padding = UDim.new(0, 8)
	bl.Parent = bot

	local function openTab(tab: string)
		if activeTab == tab and modalFrame and modalFrame.Visible then
			modalFrame.Visible = false
			activeTab = nil
		else
			activeTab = tab
			renderModal()
		end
	end

	makeButton(bot, "EQUIP BEST", Color3.fromRGB(70, 195, 95), UDim2.new(0, 118, 0, 46)).MouseButton1Click:Connect(
		function()
			local _, msg = Remotes.Function("EquipBest"):InvokeServer()
			HUDController.Notify(msg or "Equipped best!", Color3.fromRGB(115, 255, 130))
		end
	)

	local ab = makeButton(bot, "AUTO TRAIN", Color3.fromRGB(65, 145, 240), UDim2.new(0, 118, 0, 46))
	ab.MouseButton1Click:Connect(function()
		local _, msg = Remotes.Function("ToggleAutoTrain"):InvokeServer()
		HUDController.Notify(msg or "Toggled!", Color3.fromRGB(120, 215, 255))
	end)
	autoBtn = ab

	makeButton(bot, "SHOP", Color3.fromRGB(240, 165, 45), UDim2.new(0, 96, 0, 46)).MouseButton1Click:Connect(function()
		openTab("Shop")
	end)
	makeButton(bot, "PETS", Color3.fromRGB(255, 110, 155), UDim2.new(0, 96, 0, 46)).MouseButton1Click:Connect(function()
		openTab("Pets")
	end)
	makeButton(bot, "INDEX", Color3.fromRGB(55, 200, 195), UDim2.new(0, 96, 0, 46)).MouseButton1Click:Connect(function()
		openTab("Index")
	end)
	makeButton(bot, "REBIRTH", Color3.fromRGB(175, 85, 255), UDim2.new(0, 108, 0, 46)).MouseButton1Click:Connect(
		function()
			openTab("Rebirth")
		end
	)

	-- Modal window
	local mf = Instance.new("Frame")
	mf.Size = UDim2.new(0, 560, 0, 390)
	mf.Position = UDim2.new(0.5, -280, 0.5, -195)
	mf.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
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
	mt.Position = UDim2.new(0, 16, 0, 8)
	mt.BackgroundTransparency = 1
	mt.Font = Enum.Font.FredokaOne
	mt.TextScaled = true
	mt.TextXAlignment = Enum.TextXAlignment.Left
	mt.TextColor3 = Color3.new(1, 1, 1)
	mt.Parent = mf
	modalTitle = mt

	local closeBtn = makeButton(mf, "X", Color3.fromRGB(220, 75, 75), UDim2.new(0, 34, 0, 34), UDim2.new(1, -44, 0, 10))
	closeBtn.MouseButton1Click:Connect(function()
		mf.Visible = false
		activeTab = nil
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -64)
	scroll.Position = UDim2.new(0, 12, 0, 52)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = mf
	modalContent = scroll

	local sl = Instance.new("UIListLayout")
	sl.Padding = UDim.new(0, 8)
	sl.Parent = scroll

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
	if modalFrame and modalFrame.Visible and activeTab then
		renderModal()
	end
end

return HUDController
