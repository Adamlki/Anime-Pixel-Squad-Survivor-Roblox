--!strict
-- MetaService.luau
-- Server handlers for Heroes, Gear, Bag, Quests, Daily Streak, Codes, Shop, Guild, and Match Progress

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local GearConfig = require(ReplicatedStorage.Shared.Config.GearConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local StageConfig = require(ReplicatedStorage.Shared.Config.StageConfig)

local DataService = require(script.Parent.DataService)

local MetaService = {}
local rng = Random.new()

function MetaService.EquipSquadSlot(profile: any, slotIndex: number, heroId: string): boolean
	if slotIndex < 1 or slotIndex > 5 then return false end
	if not profile.heroes[heroId] then return false end

	-- Swap if already equipped in another slot
	for i = 1, 5 do
		if profile.equippedSquad[i] == heroId and i ~= slotIndex then
			profile.equippedSquad[i] = profile.equippedSquad[slotIndex]
			break
		end
	end
	profile.equippedSquad[slotIndex] = heroId
	return true
end

function MetaService.ApplyPreset(profile: any, presetIdx: number, saveCurrent: boolean): boolean
	if presetIdx < 1 or presetIdx > 3 then return false end
	if saveCurrent then
		local copy = {}
		for i = 1, 5 do copy[i] = profile.equippedSquad[i] end
		profile.presets[presetIdx] = copy
		return true
	else
		local p = profile.presets[presetIdx]
		if type(p) == "table" and #p == 5 then
			for i = 1, 5 do
				if profile.heroes[p[i]] then
					profile.equippedSquad[i] = p[i]
				end
			end
			return true
		end
	end
	return false
end

function MetaService.UpgradeHero(profile: any, heroId: string, useScroll: boolean): (boolean, string)
	local hData = profile.heroes[heroId]
	if not hData then return false, "Hero not owned." end
	if hData.level >= 100 then return false, "Max level reached." end

	if useScroll then
		if (profile.xpScrolls or 0) < 1 then
			return false, "No XP Scrolls left!"
		end
		profile.xpScrolls -= 1
		hData.level = math.min(100, hData.level + 3)
	else
		local goldCost = 80 + hData.level * 25
		if profile.gold < goldCost then
			return false, "Need " .. tostring(goldCost) .. " Gold!"
		end
		profile.gold -= goldCost
		hData.level += 1
	end

	if profile.questProgress then
		profile.questProgress.q_upgrade_3 = (profile.questProgress.q_upgrade_3 or 0) + 1
	end
	return true, "Hero upgraded to Lv " .. tostring(hData.level)
end

function MetaService.AwakenHero(profile: any, heroId: string): (boolean, string)
	local hData = profile.heroes[heroId]
	if not hData then return false, "Hero not owned." end
	if hData.awakened then return false, "Already Awakened!" end
	if hData.level < 60 then
		return false, "Requires Hero Lv 60 to Awaken!"
	end
	if profile.ore < 100 or profile.crestTokens < 5 then
		return false, "Need 100 Ore & 5 Crest Tokens!"
	end
	profile.ore -= 100
	profile.crestTokens -= 5
	hData.awakened = true
	return true, "Awakened!"
end

function MetaService.RerollCrest(profile: any, heroId: string): (boolean, string, any?)
	local hData = profile.heroes[heroId]
	if not hData then return false, "Hero not owned.", nil end
	if (profile.crestTokens or 0) < 1 then
		return false, "Need 1 Crest Token!", nil
	end
	profile.crestTokens -= 1
	local rolled = HeroConfig.Crests[rng:NextInteger(1, #HeroConfig.Crests)]
	hData.crest = rolled.id
	return true, "Rolled Crest: " .. rolled.name, rolled
end

function MetaService.EquipGear(profile: any, heroId: string, gearUid: string?): (boolean, string)
	local hData = profile.heroes[heroId]
	if not hData then return false, "Hero not owned." end
	if not gearUid then return false, "Invalid gear." end
	local gItem = profile.gearBag[gearUid]
	if not gItem then return false, "Gear not found." end
	local template = GearConfig.ById[gItem.templateId]
	if not template then return false, "Invalid gear template." end

	-- Unequip from any other hero first
	for _, otherHero in profile.heroes do
		for slotName, uid in otherHero.gear do
			if uid == gearUid then
				otherHero.gear[slotName] = nil
			end
		end
	end
	hData.gear[template.slot] = gearUid
	return true, "Equipped " .. template.name
end

function MetaService.UpgradeGear(profile: any, gearUid: string): (boolean, string)
	local gItem = profile.gearBag[gearUid]
	if not gItem then return false, "Gear not found." end
	local cost = 30 + gItem.level * 20
	if profile.ore < cost then
		return false, "Need " .. tostring(cost) .. " Ore!"
	end
	profile.ore -= cost
	gItem.level += 1
	return true, "Enhanced to +" .. tostring(gItem.level)
end

function MetaService.EquipPet(profile: any, petUid: string): boolean
	for _, p in profile.pets do
		if p.uid == petUid then
			profile.equippedPetUid = petUid
			return true
		end
	end
	return false
end

function MetaService.ClaimDailyReward(profile: any): (boolean, string)
	local now = os.time()
	if now - (profile.lastDailyClaim or 0) < 79200 then
		return false, "Today's daily reward already claimed!"
	end
	local nextDay = ((profile.dailyStreakDay or 0) % 5) + 1
	local def = ShopConfig.DailyStreak[nextDay]
	profile.dailyStreakDay = nextDay
	profile.lastDailyClaim = now

	if def.rewardType == "FreeGems" then
		profile.freeGems += def.amount
	elseif def.rewardType == "PetEgg" then
		profile.petEggs += def.amount
	elseif def.rewardType == "CrestTokens" then
		profile.crestTokens += def.amount
	elseif def.rewardType == "Ore" then
		profile.ore += def.amount
	end
	if nextDay == 5 and not profile.heroes.cherry_healer then
		profile.heroes.cherry_healer = { id = "cherry_healer", level = 1, awakened = false, crest = nil, gear = { Weapon = nil, Armor = nil, Accessory = nil } }
	end
	return true, "Claimed " .. def.text
end

function MetaService.ClaimQuest(profile: any, questId: string): (boolean, string)
	if profile.claimedQuests[questId] then
		return false, "Already claimed!"
	end
	local qDef = nil
	for _, q in ShopConfig.Quests do
		if q.id == questId then qDef = q break end
	end
	if not qDef then return false, "Invalid quest." end
	local prog = profile.questProgress[questId] or 0
	if prog < qDef.target then
		return false, "Quest not finished yet!"
	end
	profile.claimedQuests[questId] = true
	if qDef.rewardType == "FreeGems" then profile.freeGems += qDef.rewardAmt
	elseif qDef.rewardType == "CrestTokens" then profile.crestTokens += qDef.rewardAmt
	elseif qDef.rewardType == "PetEgg" then profile.petEggs += qDef.rewardAmt
	elseif qDef.rewardType == "Ore" then profile.ore += qDef.rewardAmt
	end
	return true, "Quest reward claimed!"
end

function MetaService.RedeemCode(profile: any, codeRaw: string): (boolean, string)
	local code = string.upper((codeRaw:gsub("%s+", "")))
	if profile.redeemedCodes[code] then
		return false, "Code already redeemed!"
	end
	local reward = ShopConfig.Codes[code]
	if not reward then
		return false, "Invalid promo code!"
	end
	profile.redeemedCodes[code] = true
	if reward.FreeGems then profile.freeGems += reward.FreeGems end
	if reward.PaidGems then profile.paidGems += reward.PaidGems end
	if reward.PetEgg then profile.petEggs += reward.PetEgg end
	if reward.CrestTokens then profile.crestTokens += reward.CrestTokens end
	if reward.Ore then profile.ore += reward.Ore end
	return true, "Redeemed: " .. reward.text
end

function MetaService.ClaimIndexMilestone(profile: any, count: number): (boolean, string)
	local key = tostring(count)
	if profile.claimedMilestones[key] then
		return false, "Milestone already claimed."
	end
	local ownedCount = 0
	for _ in profile.heroes do ownedCount += 1 end
	if ownedCount < count then
		return false, "Collect " .. key .. " heroes first!"
	end
	for _, m in ShopConfig.IndexMilestones do
		if m.count == count then
			profile.claimedMilestones[key] = true
			profile.freeGems += m.rewardGems
			return true, "Claimed +" .. tostring(m.rewardGems) .. " Blue Gems!"
		end
	end
	return false, "Invalid milestone."
end

function MetaService.PurchaseShopItem(profile: any, category: string, itemId: string): (boolean, string)
	if category == "PaidGems" then
		for _, b in ShopConfig.PaidGemBundles do
			if b.id == itemId then
				profile.paidGems += b.amount
				return true, "Purchased " .. b.name .. " (+" .. tostring(b.amount) .. " Paid Gems)"
			end
		end
	elseif category == "Gamepass" then
		for _, gp in ShopConfig.Gamepasses do
			if gp.id == itemId then
				profile.gamepasses[gp.id] = true
				return true, "Unlocked Gamepass: " .. gp.name
			end
		end
	elseif category == "Bundle" then
		for _, b in ShopConfig.SpecialBundles do
			if b.id == itemId then
				if profile.paidGems < b.costPaidGems then
					return false, "Need " .. tostring(b.costPaidGems) .. " Paid Gems!"
				end
				profile.paidGems -= b.costPaidGems
				if b.id == "starter_pack" then
					profile.freeGems += 600
					profile.petEggs += 3
					profile.ore += 200
					if not profile.heroes.straw_brawler then
						profile.heroes.straw_brawler = { id = "straw_brawler", level = 1, awakened = false, crest = nil, gear = { Weapon = nil, Armor = nil, Accessory = nil } }
					else
						profile.xpScrolls += 4
					end
				elseif b.id == "awaken_pack" then
					profile.crestTokens += 25
					profile.ore += 500
					profile.xpScrolls += 10
				end
				return true, "Purchased " .. b.name
			end
		end
	elseif category == "Skin" then
		for _, sk in ShopConfig.Skins do
			if sk.id == itemId then
				if profile.skinsOwned[sk.id] then return false, "Already owned!" end
				if profile.freeGems < sk.costFreeGems then
					return false, "Need " .. tostring(sk.costFreeGems) .. " Blue Gems!"
				end
				profile.freeGems -= sk.costFreeGems
				profile.skinsOwned[sk.id] = true
				return true, "Unlocked Skin: " .. sk.name
			end
		end
	elseif category == "BuyEgg" then
		local qty = (itemId == "10") and 10 or 1
		local cost = qty * 120
		if profile.freeGems < cost then
			return false, "Need " .. tostring(cost) .. " Blue Gems!"
		end
		profile.freeGems -= cost
		profile.petEggs += qty
		return true, "Bought " .. tostring(qty) .. "x Pet Egg!"
	end
	return false, "Unknown shop item."
end

function MetaService.GuildAction(profile: any, action: string): (boolean, string)
	if action == "DonateGold" then
		if profile.gold < 250 then return false, "Need 250 Gold!" end
		profile.gold -= 250
		profile.guild.xp += 45
		profile.guild.donated += 250
		if profile.guild.xp >= profile.guild.xpMax then
			profile.guild.xp -= profile.guild.xpMax
			profile.guild.level += 1
			profile.guild.xpMax = math.floor(profile.guild.xpMax * 1.4)
			profile.guild.atkBonusPct += 3
			profile.guild.expBonusPct += 3
		end
		profile.freeGems += 25
		return true, "Donated 250 Gold! (+45 Guild XP, +25 Blue Gems)"
	elseif action == "GuildRaidClaim" then
		profile.ore += 45
		profile.crestTokens += 2
		return true, "Claimed Guild Raid Bounty (+45 Ore, +2 Crest Tokens)!"
	end
	return false, "Unknown guild action."
end

function MetaService.ReportMatchProgress(profile: any, payload: any)
	local dropsMult = (profile.gamepasses and profile.gamepasses.drops_2x) and 2 or 1
	local vipGemMult = (profile.gamepasses and profile.gamepasses.vip) and 1.25 or 1.0
	local kills = math.clamp(math.floor(payload.kills or 0), 0, 500)
	local bosses = math.clamp(math.floor(payload.bosses or 0), 0, 20)
	local wave = math.clamp(math.floor(payload.wave or 1), 1, 999)
	local survivalSec = math.clamp(math.floor(payload.survivalSeconds or 0), 0, 86400)
	local stageId = tostring(payload.stageId or profile.activeStageId)
	local modeId = tostring(payload.modeId or profile.activeModeId)
	local cleared = (payload.stageCleared == true)

	profile.activeStageId = stageId
	profile.activeModeId = modeId
	profile.gold += math.floor((payload.goldEarned or 0) * dropsMult)
	profile.ore += math.floor((payload.oreEarned or 0) * dropsMult)
	profile.crestTokens += math.floor((payload.crestsEarned or 0) * dropsMult)
	profile.petEggs += math.floor((payload.eggsEarned or 0) * dropsMult)
	profile.freeGems += math.floor((payload.gemsEarned or 0) * vipGemMult)

	if cleared then
		local sDef = StageConfig.ById[stageId]
		if sDef then
			profile.freeGems += math.floor(sDef.gemRewardPerClear * vipGemMult)
			profile.stageStars[stageId] = 3
			profile.bestStage = math.max(profile.bestStage or 1, math.min(4, sDef.order + 1))
		end
	end

	if modeId == "INFINITE" then
		profile.bestInfiniteWave = math.max(profile.bestInfiniteWave or 1, wave)
	else
		profile.bestInfiniteWave = math.max(profile.bestInfiniteWave or 1, wave)
	end
	profile.bestSurvivalSeconds = math.max(profile.bestSurvivalSeconds or 0, survivalSec)

	-- Grant Player XP
	local xpGain = math.floor((kills * 2 + bosses * 25 + 15) * ((profile.gamepasses and profile.gamepasses.vip) and 1.2 or 1.0))
	DataService.AddPlayerXP(profile, xpGain)

	-- Update Quest trackers
	if profile.questProgress then
		profile.questProgress.q_kills_100 = (profile.questProgress.q_kills_100 or 0) + kills
		profile.questProgress.q_boss_2 = (profile.questProgress.q_boss_2 or 0) + bosses
	end
end

return MetaService
