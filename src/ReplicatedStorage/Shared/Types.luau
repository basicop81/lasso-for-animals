--!strict

export type RarityId =
	"Common"
	| "Uncommon"
	| "Rare"
	| "Epic"
	| "Legendary"
	| "Mythic"
	| "Secret"
	| "Ancient"
	| "Divine"
	| "Ethereal"
	| "Cosmic"
	| "Eternal"
	| "Ascended"
	| "Infinite"

export type SizeId = "Normal" | "Big" | "Large" | "Huge" | "Massive" | "Gigantic" | "Colossal" | "Titanic"

export type MutationId = "None" | "Silver" | "Gold" | "Ruby" | "Diamond" | "Rainbow" | "Frost"

export type DiceType = "Normal" | "Golden" | "Rainbow"

export type TrailBuffType = "Income" | "Range"

export type ZoneConfig = {
	Id: string,
	Name: string,
	Order: number,
	RangeRequired: number,
	StartZ: number,
	Length: number,
	GroundColor: Color3,
	AccentColor: Color3,
	TrailName: string,
	TrailBuffType: TrailBuffType,
	TrailBuffPercent: number,
	TrailColor: Color3,
}

export type AnimalConfig = {
	Id: string,
	Name: string,
	ZoneId: string,
	Rarity: RarityId,
	BaseIncome: number,
	SpawnWeight: number,
	BodyColor: Color3,
	AccentColor: Color3,
	Scale: Vector3,
}

export type LassoConfig = {
	Id: string,
	Name: string,
	Rarity: RarityId,
	Price: number,
	Dice: { DiceType },
	RopeColor: Color3,
	Cooldown: number,
	Order: number,
}

export type DummyConfig = {
	Id: string,
	Name: string,
	Price: number,
	RangePerHit: number,
	Color: Color3,
	Order: number,
}

export type AnimalInstance = {
	UID: string,
	AnimalId: string,
	Size: SizeId,
	Mutation: MutationId,
	IncomePerSec: number,
	Equipped: boolean,
	Locked: boolean?,
	CaughtAt: number,
}

export type DiceRollResult = {
	DiceType: DiceType,
	RolledValue: number,
	Multiplier: number,
}

export type CaptureResult = {
	Success: boolean,
	Reason: string?,
	Animal: AnimalInstance?,
	AnimalName: string?,
	Rarity: RarityId?,
	ZoneName: string?,
	DiceRolls: { DiceRollResult }?,
	TotalLuck: number?,
	IsNewIndex: boolean?,
	CompletedZoneTrail: string?,
}

export type ActiveBoosts = {
	CashEndTime: number,
	RangeEndTime: number,
	LuckEndTime: number,
}

export type PlayerData = {
	Cash: number,
	Range: number,
	Rebirths: number,
	PenCapacity: number,
	EquippedLassoId: string,
	OwnedLassos: { [string]: boolean },
	UnlockedDummies: { [string]: boolean },
	Animals: { AnimalInstance },
	Index: { [string]: boolean },
	UnlockedTrails: { [string]: boolean },
	EquippedTrailZoneId: string?,
	RedeemedCodes: { [string]: boolean },
	LastFreeChestClaim: number,
	LastLogoutTime: number,
	AutoTrain: boolean,
	AutoSellCommon: boolean?,
	Boosts: ActiveBoosts,
}

export type GlobalEventState = {
	Id: string,
	Name: string,
	Description: string,
	CashMultiplier: number,
	RangeMultiplier: number,
	LuckMultiplier: number,
	EndsAt: number,
	AccentColor: Color3,
}

export type HudSnapshot = {
	Cash: number,
	Range: number,
	EffectiveRange: number,
	IncomePerSec: number,
	Rebirths: number,
	RebirthMultiplier: number,
	NextRebirthCost: number,
	NextZoneName: string?,
	NextZoneRangeRequired: number?,
	CurrentZoneName: string,
	PenCapacity: number,
	PenUpgradeCost: number,
	EquippedCount: number,
	EquippedLassoId: string,
	OwnedLassos: { [string]: boolean },
	UnlockedDummies: { [string]: boolean },
	Animals: { AnimalInstance },
	Index: { [string]: boolean },
	UnlockedTrails: { [string]: boolean },
	EquippedTrailZoneId: string?,
	TrailIncomeBonus: number,
	TrailRangeBonus: number,
	AutoTrain: boolean,
	AutoSellCommon: boolean,
	Boosts: ActiveBoosts,
	ActiveEvent: GlobalEventState?,
	OfflineEarnings: number?,
}

return {}
