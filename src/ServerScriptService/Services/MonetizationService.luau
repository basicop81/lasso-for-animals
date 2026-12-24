--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gamepasses = require(ReplicatedStorage.Shared.Config.Gamepasses)

local EconomyService = require(script.Parent.EconomyService)

local MonetizationService = {}

local ownedPasses: { [number]: { [string]: boolean } } = {}

local function keyByPassId(passId: number): string?
	for _, gp in Gamepasses do
		if gp.GamepassId ~= 0 and gp.GamepassId == passId then
			return gp.Key
		end
	end
	return nil
end

function MonetizationService.LoadPlayer(player: Player)
	local map: { [string]: boolean } = {}
	for _, gp in Gamepasses do
		if gp.GamepassId ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.GamepassId)
			end)
			if ok and owns then
				map[gp.Key] = true
			end
		end
	end
	ownedPasses[player.UserId] = map
end

function MonetizationService.HasPass(player: Player, key: string): boolean
	local map = ownedPasses[player.UserId]
	return map ~= nil and map[key] == true
end

function MonetizationService.CleanupPlayer(player: Player)
	ownedPasses[player.UserId] = nil
end

function MonetizationService.Init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			if not purchased then
				return
			end
			local key = keyByPassId(passId)
			if key then
				ownedPasses[player.UserId] = ownedPasses[player.UserId] or {}
				ownedPasses[player.UserId][key] = true
				EconomyService.Notify(player, "Gamepass activated! Thank you!", Color3.fromRGB(255, 225, 75))
				EconomyService.PushSnapshot(player)
			end
		end
	)

	Players.PlayerRemoving:Connect(MonetizationService.CleanupPlayer)
end

return MonetizationService
