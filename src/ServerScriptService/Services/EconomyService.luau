--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Animals = require(ReplicatedStorage.Shared.Config.Animals)
local Lassos = require(ReplicatedStorage.Shared.Config.Lassos)
local Multipliers = require(ReplicatedStorage.Shared.Config.Multipliers)
local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local FormatNumber = require(ReplicatedStorage.Shared.FormatNumber)

local DataService = require(script.Parent.DataService)
local AnimalSpawnerService = require(script.Parent.AnimalSpawnerService)

local EconomyService = {}

local pensFolder: Folder? = nil
local playerPenMap: { [number]: Model } = {}

local FREE_CHEST_COOLDOWN = 1800 -- 30 minutes

function EconomyService.PushSnapshot(player: Player)
	local snap = DataService.BuildSnapshot(player)
	if snap then
		Remotes.Event("StateUpdated"):FireClient(player, snap)
	end
end

function EconomyService.Notify(player: Player, message: string, color: Color3?)
	Remotes.Event("Notification"):FireClient(player, message, color or Color3.fromRGB(255, 255, 255))
end

local function updatePenSign(pen: Model, text: string, subText: string)
	local sign = pen:FindFirstChild("Sign")
	if not sign then
		return
	end
	local bb = sign:FindFirstChildWhichIsA("BillboardGui")
	if not bb then
		return
	end
	local labels = {}
	for _, c in bb:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if labels[1] then
		labels[1].Text = text
	end
	if labels[2] then
		labels[2].Text = subText
	end
end

function EconomyService.RefreshPenDisplay(player: Player)
	local pen = playerPenMap[player.UserId]
	local data = DataService.Get(player)
	if not pen or not data then
		return
	end

	local displayFolder = pen:FindFirstChild("DisplayAnimals")
	if not displayFolder then
		return
	end
	displayFolder:ClearAllChildren()

	local floor = pen.PrimaryPart
	if not floor then
		return
	end

	local equipped = {}
	for _, inst in data.Animals do
		if inst.Equipped then
			table.insert(equipped, inst)
		end
	end

	local count = #equipped
	local cols = math.max(1, math.ceil(math.sqrt(math.max(1, count))))
	local spacingX = 11 / math.max(1, cols - 1)
	local rows = math.max(1, math.ceil(count / cols))
	local spacingZ = 10 / math.max(1, rows - 1)

	for i, inst in equipped do
		local cfg = Animals.ById[inst.AnimalId]
		if cfg then
			local scaleFactor = math.min(1.15, Multipliers.GetSizeScale(inst.Size) * 0.65)
			local model = AnimalSpawnerService.BuildAnimalModel(cfg, scaleFactor, inst.Mutation)
			local col = (i - 1) % cols
			local row = math.floor((i - 1) / cols)
			local offsetX = if cols == 1 then 0 else -5.5 + col * spacingX
			local offsetZ = if rows == 1 then 0 else -5 + row * spacingZ
			local y = floor.Position.Y + floor.Size.Y * 0.5 + (cfg.Scale.Y * scaleFactor) * 0.5
			model:PivotTo(CFrame.new(floor.Position.X + offsetX, y, floor.Position.Z + offsetZ))
			model.Parent = displayFolder
		end
	end

	updatePenSign(
		pen,
		player.DisplayName .. "'s Ranch",
		string.format(
			"%d/%d | %s",
			count,
			data.PenCapacity,
			FormatNumber.PerSec(DataService.ComputeIncomePerSec(data, player))
		)
	)
end

function EconomyService.AssignPen(player: Player)
	if not pensFolder then
		return
	end
	for _, child in pensFolder:GetChildren() do
		if
			child:IsA("Model") and (child:GetAttribute("OwnerUserId") == 0 or child:GetAttribute("OwnerUserId") == nil)
		then
			child:SetAttribute("OwnerUserId", player.UserId)
			playerPenMap[player.UserId] = child
			local floor = child.PrimaryPart
			if floor and not child:FindFirstChild("YourRanchBeacon") then
				local beacon = Instance.new("Part")
				beacon.Name = "YourRanchBeacon"
				beacon.Anchored = true
				beacon.CanCollide = false
				beacon.CanQuery = false
				beacon.Material = Enum.Material.Neon
				beacon.Color = Color3.fromRGB(95, 255, 130)
				beacon.Transparency = 0.72
				beacon.Size = Vector3.new(1.1, 22, 1.1)
				beacon.Position = floor.Position + Vector3.new(7.8, 12, 7.6)
				beacon.Parent = child
			end
			EconomyService.RefreshPenDisplay(player)
			return
		end
	end
end

function EconomyService.ReleasePen(player: Player)
	local pen = playerPenMap[player.UserId]
	if pen then
		pen:SetAttribute("OwnerUserId", 0)
		local displayFolder = pen:FindFirstChild("DisplayAnimals")
		if displayFolder then
			displayFolder:ClearAllChildren()
		end
		local beacon = pen:FindFirstChild("YourRanchBeacon")
		if beacon then
			beacon:Destroy()
		end
		updatePenSign(pen, "", "")
		playerPenMap[player.UserId] = nil
	end
end

function EconomyService.EquipBest(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	table.sort(data.Animals, function(a, b)
		return a.IncomePerSec > b.IncomePerSec
	end)
	for i, inst in data.Animals do
		inst.Equipped = (i <= data.PenCapacity)
	end
	DataService.MarkDirty(player)
	EconomyService.RefreshPenDisplay(player)
	EconomyService.PushSnapshot(player)
end

function EconomyService.ToggleEquipAnimal(player: Player, uid: string): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	for _, inst in data.Animals do
		if inst.UID == uid then
			if inst.Equipped then
				inst.Equipped = false
			else
				if DataService.CountEquipped(data) >= data.PenCapacity then
					return false, "Pen is full! Upgrade your pen or unequip one."
				end
				inst.Equipped = true
			end
			DataService.MarkDirty(player)
			EconomyService.RefreshPenDisplay(player)
			EconomyService.PushSnapshot(player)
			return true, "Updated!"
		end
	end
	return false, "Animal not found"
end

function EconomyService.SellAnimal(player: Player, uid: string): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	for i, inst in data.Animals do
		if inst.UID == uid then
			if inst.Locked then
				return false, "Animal is locked! Unlock it first to sell."
			end
			local value = math.max(5, math.floor(inst.IncomePerSec * 12))
			data.Cash += value
			table.remove(data.Animals, i)
			DataService.MarkDirty(player)
			EconomyService.RefreshPenDisplay(player)
			EconomyService.PushSnapshot(player)
			return true, "Sold for " .. FormatNumber.Cash(value)
		end
	end
	return false, "Animal not found"
end

function EconomyService.ToggleLockAnimal(player: Player, uid: string): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	for _, inst in data.Animals do
		if inst.UID == uid then
			inst.Locked = not (inst.Locked == true)
			DataService.MarkDirty(player)
			EconomyService.PushSnapshot(player)
			return true, if inst.Locked then "Animal locked!" else "Animal unlocked!"
		end
	end
	return false, "Animal not found"
end

function EconomyService.ToggleAutoSellCommon(player: Player): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	data.AutoSellCommon = not (data.AutoSellCommon == true)
	DataService.MarkDirty(player)
	EconomyService.PushSnapshot(player)
	return true, if data.AutoSellCommon then "Auto-Sell Common ON" else "Auto-Sell Common OFF"
end

function EconomyService.BuyLasso(player: Player, lassoId: string): (boolean, string)
	local data = DataService.Get(player)
	local lasso = Lassos.ById[lassoId]
	if not data or not lasso then
		return false, "Invalid lasso"
	end
	if data.OwnedLassos[lassoId] then
		data.EquippedLassoId = lassoId
		DataService.MarkDirty(player)
		EconomyService.PushSnapshot(player)
		return true, "Equipped " .. lasso.Name
	end
	if data.Cash < lasso.Price then
		return false, "Need " .. FormatNumber.Cash(lasso.Price)
	end
	data.Cash -= lasso.Price
	data.OwnedLassos[lassoId] = true
	data.EquippedLassoId = lassoId
	DataService.MarkDirty(player)
	EconomyService.PushSnapshot(player)
	return true, "Purchased " .. lasso.Name .. "!"
end

function EconomyService.EquipLasso(player: Player, lassoId: string): (boolean, string)
	local data = DataService.Get(player)
	local lasso = Lassos.ById[lassoId]
	if not data or not lasso or not data.OwnedLassos[lassoId] then
		return false, "Lasso not owned"
	end
	data.EquippedLassoId = lassoId
	DataService.MarkDirty(player)
	EconomyService.PushSnapshot(player)
	return true, "Equipped " .. lasso.Name
end

function EconomyService.UpgradePen(player: Player): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	local cost = Multipliers.GetPenUpgradeCost(data.PenCapacity)
	if data.Cash < cost then
		return false, "Need " .. FormatNumber.Cash(cost)
	end
	data.Cash -= cost
	data.PenCapacity += 1
	DataService.MarkDirty(player)
	EconomyService.RefreshPenDisplay(player)
	EconomyService.PushSnapshot(player)
	return true, "Pen upgraded to " .. tostring(data.PenCapacity) .. " slots!"
end

function EconomyService.RedeemCode(player: Player, rawCode: string): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	local code = string.upper(string.gsub(rawCode, "%s+", ""))
	local reward = Codes[code]
	if not reward then
		return false, "Invalid code"
	end
	if data.RedeemedCodes[code] then
		return false, "Code already redeemed"
	end
	data.RedeemedCodes[code] = true
	local now = os.time()
	if reward.Cash then
		data.Cash += reward.Cash
	end
	if reward.Range then
		data.Range += reward.Range
	end
	if reward.CashBoostSeconds then
		data.Boosts.CashEndTime = math.max(data.Boosts.CashEndTime, now) + reward.CashBoostSeconds
	end
	if reward.RangeBoostSeconds then
		data.Boosts.RangeEndTime = math.max(data.Boosts.RangeEndTime, now) + reward.RangeBoostSeconds
	end
	if reward.LuckBoostSeconds then
		data.Boosts.LuckEndTime = math.max(data.Boosts.LuckEndTime, now) + reward.LuckBoostSeconds
	end
	DataService.MarkDirty(player)
	EconomyService.PushSnapshot(player)
	return true, "Redeemed! " .. reward.Description
end

function EconomyService.ClaimFreeChest(player: Player): (boolean, string)
	local data = DataService.Get(player)
	if not data then
		return false, "Data not loaded"
	end
	local now = os.time()
	local remaining = FREE_CHEST_COOLDOWN - (now - data.LastFreeChestClaim)
	if remaining > 0 then
		return false, string.format("Chest ready in %dm %ds", math.floor(remaining / 60), remaining % 60)
	end
	data.LastFreeChestClaim = now
	local bonusCash = math.max(150, math.floor(DataService.ComputeIncomePerSec(data, player) * 60))
	data.Cash += bonusCash
	data.Boosts.CashEndTime = math.max(data.Boosts.CashEndTime, now) + 180
	data.Boosts.LuckEndTime = math.max(data.Boosts.LuckEndTime, now) + 180
	DataService.MarkDirty(player)
	EconomyService.PushSnapshot(player)
	return true, "Chest claimed! +" .. FormatNumber.Cash(bonusCash) .. " & 3m 2x Cash/Luck!"
end

function EconomyService.Init(folder: Folder)
	pensFolder = folder
	-- Passive income tick every 1 second
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local data = DataService.Get(player)
				if data then
					local income = DataService.ComputeIncomePerSec(data, player)
					if income > 0 then
						data.Cash += income
						DataService.MarkDirty(player)
						EconomyService.PushSnapshot(player)
					end
				end
			end
		end
	end)
end

return EconomyService
