--!strict
-- DataService.luau
-- Server-authoritative player profile persistence with User_<UserId> DataStore & OrderedDataStore

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local PetConfig = require(ReplicatedStorage.Shared.Config.PetConfig)
local GearConfig = require(ReplicatedStorage.Shared.Config.GearConfig)

local DataService = {}

local PROFILE_STORE_NAME = "AnimePixelSquad_v1"
local WAVE_LB_NAME = "AnimePixelSquad_BestWave_v1"
local POWER_LB_NAME = "AnimePixelSquad_TeamPower_v1"

local profiles: {[number]: any} = {}
local profileStore: GlobalDataStore? = nil
local waveLeaderboard: OrderedDataStore? = nil
local powerLeaderboard: OrderedDataStore? = nil

pcall(function()
	profileStore = DataStoreService:GetDataStore(PROFILE_STORE_NAME)
	waveLeaderboard = DataStoreService:GetOrderedDataStore(WAVE_LB_NAME)
	powerLeaderboard = DataStoreService:GetOrderedDataStore(POWER_LB_NAME)
end)

local function makeDefaultProfile(userId: number)
	local now = os.time()
	return {
		userId = userId,
		playerLevel = 1,
		playerXP = 0,
		playerXPMax = 100,
		freeGems = 750,
		paidGems = 180,
		gold = 1200,
		ore = 150,
		crestTokens = 12,
		petEggs = 4,
		xpScrolls = 8,
		heroShards = {},

		bestStage = 1,
		stageStars = { lantern_temple = 1 },
		bestInfiniteWave = 4,
		bestSurvivalSeconds = 95,
		activeStageId = "lantern_temple",
		activeModeId = "INFINITE",

		pityCounter = 0,
		lastFreeSummon = 0,
		lastLogout = now - 7200, -- 2h initial welcome bonus
		pendingIdleCollected = false,

		dailyStreakDay = 0,
		lastDailyClaim = 0,
		redeemedCodes = {},
		claimedMilestones = {},
		questProgress = {
			q_kills_100 = 0,
			q_summon_5 = 0,
			q_boss_2 = 0,
			q_upgrade_3 = 0,
		},
		claimedQuests = {},

		gamepasses = {
			vip = false,
			speed_3x = false,
			bigger_bag = false,
			pet_storage = false,
			skip_summon = false,
			drops_2x = false,
		},
		skinsOwned = {},

		settings = {
			music = true,
			sfx = true,
			vfx = true,
			damageNumbers = true,
			skipSummonAnim = false,
			autoSummon = false,
		},

		guild = {
			name = "Pixel Vanguard",
			level = 1,
			xp = 40,
			xpMax = 200,
			atkBonusPct = 5,
			expBonusPct = 5,
			donated = 0,
		},

		-- Owned heroes dictionary by heroId
		heroes = {
			orange_reaper = { id = "orange_reaper", level = 12, awakened = false, crest = "Brawler", gear = { Weapon = "gear_1", Armor = nil, Accessory = nil } },
			boar_swordsman = { id = "boar_swordsman", level = 10, awakened = false, crest = "Swift", gear = { Weapon = nil, Armor = "gear_2", Accessory = nil } },
			straw_brawler = { id = "straw_brawler", level = 11, awakened = false, crest = "Titan", gear = { Weapon = nil, Armor = nil, Accessory = nil } },
			flame_chef = { id = "flame_chef", level = 9, awakened = false, crest = nil, gear = { Weapon = nil, Armor = nil, Accessory = nil } },
			goggle_slinger = { id = "goggle_slinger", level = 9, awakened = false, crest = nil, gear = { Weapon = nil, Armor = nil, Accessory = "gear_3" } },
		},
		equippedSquad = { "orange_reaper", "boar_swordsman", "straw_brawler", "flame_chef", "goggle_slinger" },
		presets = {
			{ "orange_reaper", "boar_swordsman", "straw_brawler", "flame_chef", "goggle_slinger" },
			{ "orange_reaper", "boar_swordsman", "straw_brawler", "flame_chef", "goggle_slinger" },
			{ "orange_reaper", "boar_swordsman", "straw_brawler", "flame_chef", "goggle_slinger" },
		},

		-- Owned pets array
		pets = {
			{ uid = "pet_1", id = "sky_cat", level = 5, shiny = false },
		},
		equippedPetUid = "pet_1",
		nextPetUid = 2,

		-- Gear inventory dictionary by uid
		gearBag = {
			gear_1 = { uid = "gear_1", templateId = "spirit_katana", level = 2 },
			gear_2 = { uid = "gear_2", templateId = "shinobi_vest", level = 1 },
			gear_3 = { uid = "gear_3", templateId = "focus_charm", level = 1 },
			gear_4 = { uid = "gear_4", templateId = "cursed_scythe", level = 1 },
		},
		nextGearUid = 5,
	}
end

local function reconcile(target: {[string]: any}, template: {[string]: any})
	for k, v in template do
		if target[k] == nil then
			if type(v) == "table" then
				local copy = {}
				for tk, tv in v do copy[tk] = tv end
				target[k] = copy
			else
				target[k] = v
			end
		elseif type(v) == "table" and type(target[k]) == "table" and k ~= "heroes" and k ~= "pets" and k ~= "gearBag" and k ~= "redeemedCodes" and k ~= "claimedMilestones" and k ~= "claimedQuests" and k ~= "skinsOwned" and k ~= "heroShards" and k ~= "stageStars" then
			reconcile(target[k], v)
		end
	end
end

function DataService.ComputeTeamPower(profile: any): number
	local total = 0
	for _, heroId in profile.equippedSquad do
		local hData = profile.heroes[heroId]
		if hData then
			local stats = HeroConfig.GetStats(heroId, hData.level, hData.awakened, hData.crest)
			if stats then
				local gearBonus = 0
				for _, gearUid in hData.gear do
					local gItem = profile.gearBag[gearUid]
					if gItem then
						local gs = GearConfig.GetStats(gItem.templateId, gItem.level)
						gearBonus += gs.atk * 4 + gs.hp * 0.35 + gs.crit * 5
					end
				end
				total += stats.power + math.floor(gearBonus)
			end
		end
	end

	-- Equipped pet bonus
	if profile.equippedPetUid then
		for _, pet in profile.pets do
			if pet.uid == profile.equippedPetUid then
				local pDef = PetConfig.ById[pet.id]
				if pDef then
					local shinyMult = pet.shiny and 1.5 or 1.0
					total += math.floor(pDef.powerBonus * shinyMult * (1 + (pet.level - 1) * 0.1))
				end
				break
			end
		end
	end

	-- Guild bonus
	local guildMult = 1 + ((profile.guild and profile.guild.atkBonusPct or 0) / 100)
	return math.floor(total * guildMult)
end

function DataService.AddPlayerXP(profile: any, amount: number)
	profile.playerXP += amount
	while profile.playerXP >= profile.playerXPMax do
		profile.playerXP -= profile.playerXPMax
		profile.playerLevel += 1
		profile.playerXPMax = math.floor(profile.playerXPMax * 1.25 + 40)
		profile.freeGems += 50
	end
end

function DataService.LoadPlayer(player: Player): any
	local userId = player.UserId
	local key = "User_" .. tostring(userId)
	local loaded = nil

	if profileStore then
		local ok, res = pcall(function()
			return profileStore:GetAsync(key)
		end)
		if ok and type(res) == "table" then
			loaded = res
		end
	end

	local profile = loaded or makeDefaultProfile(userId)
	reconcile(profile, makeDefaultProfile(userId))
	profile.userId = userId
	profiles[userId] = profile
	return profile
end

function DataService.GetProfile(player: Player): any?
	return profiles[player.UserId]
end

function DataService.SavePlayer(player: Player)
	local profile = profiles[player.UserId]
	if not profile then return end
	profile.lastLogout = os.time()
	local key = "User_" .. tostring(player.UserId)
	local userIds = { player.UserId }

	if profileStore then
		pcall(function()
			profileStore:SetAsync(key, profile, userIds)
		end)
	end

	local power = DataService.ComputeTeamPower(profile)
	if waveLeaderboard then
		pcall(function()
			waveLeaderboard:SetAsync(key, math.floor(profile.bestInfiniteWave or 1))
		end)
	end
	if powerLeaderboard then
		pcall(function()
			powerLeaderboard:SetAsync(key, math.floor(power))
		end)
	end
end

function DataService.UnloadPlayer(player: Player)
	DataService.SavePlayer(player)
	profiles[player.UserId] = nil
end

function DataService.GetLeaderboardEntries(kind: string): {{ name: string, value: number, userId: number }}
	local entries = {}
	local store = (kind == "Power") and powerLeaderboard or waveLeaderboard
	if store then
		local ok, pages = pcall(function()
			return store:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local page = pages:GetCurrentPage()
			for _, item in page do
				local uid = tonumber((tostring(item.key):gsub("User_", ""))) or 0
				local name = "Player " .. tostring(uid)
				pcall(function()
					name = Players:GetNameFromUserIdAsync(uid)
				end)
				table.insert(entries, { name = name, value = item.value, userId = uid })
			end
		end
	end

	-- Merge live players in current server so leaderboard always looks lively even in Studio
	for _, p in Players:GetPlayers() do
		local prof = profiles[p.UserId]
		if prof then
			local val = (kind == "Power") and DataService.ComputeTeamPower(prof) or (prof.bestInfiniteWave or 1)
			local found = false
			for _, e in entries do
				if e.userId == p.UserId then
					e.value = math.max(e.value, val)
					found = true
					break
				end
			end
			if not found then
				table.insert(entries, { name = p.DisplayName, value = val, userId = p.UserId })
			end
		end
	end

	table.sort(entries, function(a, b) return a.value > b.value end)
	return entries
end

return DataService
