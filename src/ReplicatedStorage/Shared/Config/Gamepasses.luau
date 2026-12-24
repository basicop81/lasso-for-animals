--!strict

export type GamepassConfig = {
	Key: string,
	Name: string,
	Description: string,
	GamepassId: number, -- Paste real ID from Creator Dashboard when publishing
}

local Gamepasses: { GamepassConfig } = {
	{
		Key = "DoubleCash",
		Name = "2x Cash Forever",
		Description = "Permanently doubles all animal income.",
		GamepassId = 0,
	},
	{
		Key = "DoubleLuck",
		Name = "Lucky Lasso",
		Description = "Permanently 2x luck on every dice roll.",
		GamepassId = 0,
	},
	{
		Key = "ExtraPenSlots",
		Name = "+4 Pen Slots",
		Description = "Immediately display 4 more animals in your ranch.",
		GamepassId = 0,
	},
}

return Gamepasses
