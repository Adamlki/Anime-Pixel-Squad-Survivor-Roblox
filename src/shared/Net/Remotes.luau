--!strict
-- Remotes.luau
-- Centralized RemoteEvent and RemoteFunction registry

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local FOLDER_NAME = "GameRemotes"

local EVENTS = {
	"ProfileUpdated",
	"ServerPlayersUpdated",
	"ReportMatchProgress",
	"ClaimIdleRewards",
	"SummonPull",
	"HatchEggs",
	"EquipSquadSlot",
	"ApplyPreset",
	"UpgradeHero",
	"AwakenHero",
	"RerollCrest",
	"EquipGear",
	"UpgradeGear",
	"EquipPet",
	"UseBagItem",
	"ClaimDailyReward",
	"ClaimQuest",
	"RedeemCode",
	"ClaimIndexMilestone",
	"PurchaseShopItem",
	"GuildAction",
	"UpdateSettings",
}

local FUNCTIONS = {
	"GetInitialState",
	"PerformSummon",
	"PerformHatch",
	"PerformCrestReroll",
	"GetLeaderboards",
}

function Remotes.EnsureServer(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in EVENTS do
		local ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = folder
	end
	for _, name in FUNCTIONS do
		local fn = Instance.new("RemoteFunction")
		fn.Name = name
		fn.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	return folder
end

function Remotes.GetFolder(): Folder
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Remotes.Event(name: string): RemoteEvent
	return Remotes.GetFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.Func(name: string): RemoteFunction
	return Remotes.GetFolder():WaitForChild(name) :: RemoteFunction
end

return Remotes
