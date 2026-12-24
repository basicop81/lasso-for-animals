--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "LassoRemotes"

local REMOTE_EVENTS = {
	"StateUpdated",
	"CaptureResult",
	"Notification",
	"LassoVisual",
	"TrainFeedback",
	"OfflineEarnings",
	"EventUpdated",
	"OpenShop",
	"RareCatchAnnouncement",
}

local REMOTE_FUNCTIONS = {
	"RequestSnapshot",
	"AttemptLassoCapture",
	"TrainOnDummy",
	"BuyLasso",
	"EquipLasso",
	"BuyDummy",
	"EquipBest",
	"ToggleEquipAnimal",
	"ToggleLockAnimal",
	"ToggleAutoSellCommon",
	"SellAnimal",
	"UpgradePen",
	"PerformRebirth",
	"EquipTrail",
	"RedeemCode",
	"ClaimFreeChest",
	"ToggleAutoTrain",
}

local Remotes = {}

local function getFolder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		for _, name in REMOTE_EVENTS do
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
		end
		for _, name in REMOTE_FUNCTIONS do
			local fn = Instance.new("RemoteFunction")
			fn.Name = name
			fn.Parent = folder
		end
		return folder
	else
		return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	end
end

function Remotes.Event(name: string): RemoteEvent
	return getFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.Function(name: string): RemoteFunction
	return getFolder():WaitForChild(name) :: RemoteFunction
end

-- Ensure folder exists immediately when required on server
if RunService:IsServer() then
	getFolder()
end

return Remotes
