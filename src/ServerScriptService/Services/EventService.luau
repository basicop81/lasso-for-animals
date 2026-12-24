--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local EventService = {}

type EventDef = {
	Id: string,
	Name: string,
	Description: string,
	CashMultiplier: number,
	RangeMultiplier: number,
	LuckMultiplier: number,
	DurationSeconds: number,
	Weight: number,
	AccentColor: Color3,
	TintColor: Color3,
}

local EVENTS: { EventDef } = {
	{
		Id = "GoldenHour",
		Name = "Golden Hour",
		Description = "2x Cash",
		CashMultiplier = 2,
		RangeMultiplier = 1,
		LuckMultiplier = 1,
		DurationSeconds = 90,
		Weight = 35,
		AccentColor = Color3.fromRGB(255, 210, 65),
		TintColor = Color3.fromRGB(255, 240, 195),
	},
	{
		Id = "LuckyStampede",
		Name = "Lucky Stampede",
		Description = "2x Luck",
		CashMultiplier = 1,
		RangeMultiplier = 1,
		LuckMultiplier = 2,
		DurationSeconds = 90,
		Weight = 30,
		AccentColor = Color3.fromRGB(220, 120, 255),
		TintColor = Color3.fromRGB(248, 228, 255),
	},
	{
		Id = "WindTunnel",
		Name = "Wind Tunnel",
		Description = "2x Range",
		CashMultiplier = 1,
		RangeMultiplier = 2,
		LuckMultiplier = 1,
		DurationSeconds = 90,
		Weight = 25,
		AccentColor = Color3.fromRGB(100, 220, 255),
		TintColor = Color3.fromRGB(225, 246, 255),
	},
	{
		Id = "SupernovaStorm",
		Name = "Supernova Storm",
		Description = "2x Cash, Range & Luck!",
		CashMultiplier = 2,
		RangeMultiplier = 2,
		LuckMultiplier = 2,
		DurationSeconds = 75,
		Weight = 10,
		AccentColor = Color3.fromRGB(255, 95, 165),
		TintColor = Color3.fromRGB(255, 225, 240),
	},
}

local EVENT_COOLDOWN_MIN = 110
local EVENT_COOLDOWN_MAX = 150
local DEFAULT_TINT = Color3.fromRGB(255, 252, 245)

local activeEvent: Types.GlobalEventState? = nil

local function setLightingTint(tint: Color3)
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		cc.TintColor = tint
	end
end

local function pickRandomEvent(): EventDef
	local total = 0
	for _, ev in EVENTS do
		total += ev.Weight
	end
	local roll = math.random() * total
	local acc = 0
	for _, ev in EVENTS do
		acc += ev.Weight
		if roll <= acc then
			return ev
		end
	end
	return EVENTS[1]
end

local function pushAllSnapshots()
	for _, player in Players:GetPlayers() do
		EconomyService.PushSnapshot(player)
	end
end

function EventService.GetActive(): Types.GlobalEventState?
	if activeEvent and os.time() >= activeEvent.EndsAt then
		activeEvent = nil
		setLightingTint(DEFAULT_TINT)
	end
	return activeEvent
end

function EventService.TriggerEvent(def: EventDef)
	local now = os.time()
	activeEvent = {
		Id = def.Id,
		Name = def.Name,
		Description = def.Description,
		CashMultiplier = def.CashMultiplier,
		RangeMultiplier = def.RangeMultiplier,
		LuckMultiplier = def.LuckMultiplier,
		EndsAt = now + def.DurationSeconds,
		AccentColor = def.AccentColor,
	}
	setLightingTint(def.TintColor)
	Remotes.Event("EventUpdated"):FireAllClients(activeEvent)
	for _, player in Players:GetPlayers() do
		EconomyService.Notify(
			player,
			string.format("EVENT STARTED: %s (%s)!", def.Name, def.Description),
			def.AccentColor
		)
	end
	pushAllSnapshots()
end

function EventService.Init()
	DataService.SetEventMultiplierProvider(function()
		local ev = EventService.GetActive()
		if ev then
			return ev.CashMultiplier, ev.RangeMultiplier, ev.LuckMultiplier, ev
		end
		return 1, 1, 1, nil
	end)

	task.spawn(function()
		-- First event arrives shortly after launch so players immediately feel the energy
		task.wait(25)
		while true do
			local def = pickRandomEvent()
			EventService.TriggerEvent(def)
			task.wait(def.DurationSeconds)
			activeEvent = nil
			setLightingTint(DEFAULT_TINT)
			Remotes.Event("EventUpdated"):FireAllClients(nil)
			pushAllSnapshots()
			task.wait(math.random(EVENT_COOLDOWN_MIN, EVENT_COOLDOWN_MAX))
		end
	end)
end

return EventService
