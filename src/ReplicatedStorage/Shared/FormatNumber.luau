--!strict

local FormatNumber = {}

local SUFFIXES = {
	"",
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"Dc",
}

function FormatNumber.Abbreviate(value: number): string
	if value ~= value then
		return "0"
	end
	local absVal = math.abs(value)
	local sign = if value < 0 then "-" else ""

	if absVal < 1000 then
		if absVal == math.floor(absVal) then
			return string.format("%s%d", sign, absVal)
		end
		return string.format("%s%.1f", sign, absVal)
	end

	local tier = math.min(#SUFFIXES - 1, math.floor(math.log10(absVal) / 3))
	local scaled = absVal / (10 ^ (tier * 3))
	local formatted = if scaled >= 100
		then string.format("%.0f", scaled)
		elseif scaled >= 10 then string.format("%.1f", scaled)
		else string.format("%.2f", scaled)

	-- Strip trailing .00 / .0
	formatted = string.gsub(formatted, "%.0+$", "")
	formatted = string.gsub(formatted, "(%.[1-9])0+$", "%1")

	return sign .. formatted .. SUFFIXES[tier + 1]
end

function FormatNumber.Cash(value: number): string
	return "$" .. FormatNumber.Abbreviate(value)
end

function FormatNumber.PerSec(value: number): string
	return "$" .. FormatNumber.Abbreviate(value) .. "/s"
end

return FormatNumber
