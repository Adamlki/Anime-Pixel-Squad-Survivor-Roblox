--!strict
-- GameServer.server.luau
-- Server bootstrap: Remotes, Player lifecycle, Gacha, Idle Rewards, Friends Boost, & Leaderboard broadcast

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local DataService = require(script.Parent.Services.DataService)
local IdleRewardService = require(script.Parent.Services.IdleRewardService)
local GachaSystem = require(script.Parent.Services.GachaSystem)
local MetaService = require(script.Parent.Services.MetaService)

Remotes.EnsureServer()

local function buildSnapshot(player: Player, profile: any)
	local friendCount = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			if ok and isFriend then
				friendCount += 1
			end
		end
	end

	return {
		profile = profile,
		teamPower = DataService.ComputeTeamPower(profile),
		idlePreview = IdleRewardService.Calculate(profile),
		friendBoostPct = friendCount * 10,
		paidRandomRestricted = GachaSystem.IsPaidRandomRestricted(player),
	}
end

local function broadcastServerPlayers()
	local list = {}
	for _, p in Players:GetPlayers() do
		local prof = DataService.GetProfile(p)
		if prof then
			table.insert(list, {
				userId = p.UserId,
				name = p.DisplayName,
				level = prof.playerLevel,
				power = DataService.ComputeTeamPower(prof),
				vip = prof.gamepasses and prof.gamepasses.vip or false,
			})
		end
	end
	table.sort(list, function(a, b) return a.power > b.power end)
	Remotes.Event("ServerPlayersUpdated"):FireAllClients(list)
end

local function pushProfile(player: Player)
	local prof = DataService.GetProfile(player)
	if prof then
		Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof))
	end
end

Players.PlayerAdded:Connect(function(player: Player)
	DataService.LoadPlayer(player)
	broadcastServerPlayers()
end)

Players.PlayerRemoving:Connect(function(player: Player)
	DataService.UnloadPlayer(player)
	broadcastServerPlayers()
end)

game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		DataService.SavePlayer(p)
	end
end)

-- Handle existing players if server booted after join
for _, p in Players:GetPlayers() do
	if not DataService.GetProfile(p) then
		DataService.LoadPlayer(p)
	end
end

-- RemoteFunctions
Remotes.Func("GetInitialState").OnServerInvoke = function(player: Player)
	local prof = DataService.GetProfile(player) or DataService.LoadPlayer(player)
	broadcastServerPlayers()
	return buildSnapshot(player, prof)
end

Remotes.Func("PerformSummon").OnServerInvoke = function(player: Player, pullType: string)
	local prof = DataService.GetProfile(player)
	if not prof then return { ok = false, err = "Profile loading" } end
	local res = GachaSystem.PullHeroes(player, prof, pullType)
	if res.ok then
		pushProfile(player)
		broadcastServerPlayers()
	end
	return res
end

Remotes.Func("PerformHatch").OnServerInvoke = function(player: Player, count: number)
	local prof = DataService.GetProfile(player)
	if not prof then return { ok = false, err = "Profile loading" } end
	local res = GachaSystem.HatchEggs(player, prof, count)
	if res.ok then
		pushProfile(player)
		broadcastServerPlayers()
	end
	return res
end

Remotes.Func("PerformCrestReroll").OnServerInvoke = function(player: Player, heroId: string)
	local prof = DataService.GetProfile(player)
	if not prof then return { ok = false, err = "Profile loading" } end
	local ok, msg, rolled = MetaService.RerollCrest(prof, heroId)
	if ok then
		pushProfile(player)
		broadcastServerPlayers()
	end
	return { ok = ok, msg = msg, crest = rolled }
end

Remotes.Func("GetLeaderboards").OnServerInvoke = function(_player: Player, kind: string)
	return DataService.GetLeaderboardEntries(kind)
end

-- RemoteEvents
Remotes.Event("ClaimIdleRewards").OnServerEvent:Connect(function(player: Player)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	IdleRewardService.Claim(prof)
	pushProfile(player)
end)

Remotes.Event("ReportMatchProgress").OnServerEvent:Connect(function(player: Player, payload: any)
	local prof = DataService.GetProfile(player)
	if not prof or type(payload) ~= "table" then return end
	MetaService.ReportMatchProgress(prof, payload)
	pushProfile(player)
	broadcastServerPlayers()
end)

Remotes.Event("EquipSquadSlot").OnServerEvent:Connect(function(player: Player, slotIndex: number, heroId: string)
	local prof = DataService.GetProfile(player)
	if prof and MetaService.EquipSquadSlot(prof, slotIndex, heroId) then
		pushProfile(player)
		broadcastServerPlayers()
	end
end)

Remotes.Event("ApplyPreset").OnServerEvent:Connect(function(player: Player, presetIdx: number, saveCurrent: boolean)
	local prof = DataService.GetProfile(player)
	if prof and MetaService.ApplyPreset(prof, presetIdx, saveCurrent) then
		pushProfile(player)
		broadcastServerPlayers()
	end
end)

Remotes.Event("UpgradeHero").OnServerEvent:Connect(function(player: Player, heroId: string, useScroll: boolean)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.UpgradeHero(prof, heroId, useScroll)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("AwakenHero").OnServerEvent:Connect(function(player: Player, heroId: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.AwakenHero(prof, heroId)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("EquipGear").OnServerEvent:Connect(function(player: Player, heroId: string, gearUid: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.EquipGear(prof, heroId, gearUid)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("UpgradeGear").OnServerEvent:Connect(function(player: Player, gearUid: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.UpgradeGear(prof, gearUid)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("EquipPet").OnServerEvent:Connect(function(player: Player, petUid: string)
	local prof = DataService.GetProfile(player)
	if prof and MetaService.EquipPet(prof, petUid) then
		pushProfile(player)
		broadcastServerPlayers()
	end
end)

Remotes.Event("ClaimDailyReward").OnServerEvent:Connect(function(player: Player)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.ClaimDailyReward(prof)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
end)

Remotes.Event("ClaimQuest").OnServerEvent:Connect(function(player: Player, questId: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.ClaimQuest(prof, questId)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
end)

Remotes.Event("RedeemCode").OnServerEvent:Connect(function(player: Player, codeStr: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.RedeemCode(prof, tostring(codeStr))
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
end)

Remotes.Event("ClaimIndexMilestone").OnServerEvent:Connect(function(player: Player, count: number)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.ClaimIndexMilestone(prof, count)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
end)

Remotes.Event("PurchaseShopItem").OnServerEvent:Connect(function(player: Player, category: string, itemId: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.PurchaseShopItem(prof, category, itemId)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("GuildAction").OnServerEvent:Connect(function(player: Player, action: string)
	local prof = DataService.GetProfile(player)
	if not prof then return end
	local ok, msg = MetaService.GuildAction(prof, action)
	Remotes.Event("ProfileUpdated"):FireClient(player, buildSnapshot(player, prof), { toast = msg, ok = ok })
	if ok then broadcastServerPlayers() end
end)

Remotes.Event("UpdateSettings").OnServerEvent:Connect(function(player: Player, key: string, value: any)
	local prof = DataService.GetProfile(player)
	if not prof or not prof.settings then return end
	if prof.settings[key] ~= nil then
		prof.settings[key] = value
		pushProfile(player)
	end
end)
