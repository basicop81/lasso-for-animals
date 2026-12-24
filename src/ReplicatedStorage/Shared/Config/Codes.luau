--!strict

export type CodeReward = {
	Cash: number?,
	Range: number?,
	CashBoostSeconds: number?,
	RangeBoostSeconds: number?,
	LuckBoostSeconds: number?,
	Description: string,
}

local Codes: { [string]: CodeReward } = {
	["LASSO"] = {
		Cash = 500,
		CashBoostSeconds = 300,
		Description = "+$500 & 5m 2x Cash!",
	},
	["RELEASE"] = {
		Range = 100,
		RangeBoostSeconds = 300,
		Description = "+100 Range & 5m 2x Range!",
	},
	["LUCKYROPE"] = {
		LuckBoostSeconds = 300,
		Description = "5m 2x Luck!",
	},
}

return Codes
