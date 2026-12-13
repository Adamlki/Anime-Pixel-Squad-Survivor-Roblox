--!strict
-- GachaSystem.luau
-- Server-authoritative Hero Summons (with PolicyService check & Mythic Pity) and Pet Egg Hatching

local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local PetConfig = require(ReplicatedStorage.Shared.Config.PetConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)

local GachaSystem = {}

local rng = Random.new()

local heroesByRarity: {[string]: {HeroConfig.HeroDef}} = {
	Rare = {},
	Epic = {},
	Legendary = {},
	Mythic = {},
}
for _, h in HeroConfig.Heroes do
	table.insert(heroesByRarity[h.rarity], h)
end

function GachaSystem.IsPaidRandomRestricted(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if ok and info and info.ArePaidRandomItemsRestricted then
		return true
	end
	return false
end

local function rollRarity(forceMythic: boolean, paidBoost: boolean): string
	if forceMythic then return "Mythic" end
	local r = rng:NextNumber(0, 100)
	local mythicRate = paidBoost and 3.0 or 1.5
	local legRate = paidBoost and 12.0 or 8.5
	local epicRate = paidBoost and 30.0 or 26.0
	if r < mythicRate then
		return "Mythic"
	elseif r < mythicRate + legRate then
		return "Legendary"
	elseif r < mythicRate + legRate + epicRate then
		return "Epic"
	end
	return "Rare"
end

function GachaSystem.PullHeroes(player: Player, profile: any, pullType: string)
	local count = 1
	local currency = "freeGems"
	local cost = ShopConfig.SummonCosts.Free1
	local paidBoost = false

	if pullType == "FreeDaily" then
		local now = os.time()
		if now - (profile.lastFreeSummon or 0) < 86400 then
			return { ok = false, err = "Free daily summon is on cooldown." }
		end
		count = 1
		cost = 0
		profile.lastFreeSummon = now
	elseif pullType == "Free1" then
		count = 1
		cost = ShopConfig.SummonCosts.Free1
	elseif pullType == "Free10" then
		count = 10
		cost = ShopConfig.SummonCosts.Free10
	elseif pullType == "Free50" then
		count = 50
		cost = ShopConfig.SummonCosts.Free50
	elseif pullType == "Paid10" then
		if GachaSystem.IsPaidRandomRestricted(player) then
			return { ok = false, err = "Paid random summons are restricted in your region." }
		end
		count = 10
		currency = "paidGems"
		cost = ShopConfig.SummonCosts.Paid10
		paidBoost = true
	else
		return { ok = false, err = "Invalid summon type." }
	end

	if profile[currency] < cost then
		return { ok = false, err = "Not enough Gems!" }
	end
	profile[currency] -= cost

	local results = {}
	for i = 1, count do
		profile.pityCounter = (profile.pityCounter or 0) + 1
		local forceMythic = profile.pityCounter >= ShopConfig.SummonCosts.PityMax
		local rarity = rollRarity(forceMythic, paidBoost)
		if rarity == "Mythic" then
			profile.pityCounter = 0
		end
		local pool = heroesByRarity[rarity]
		local hero = pool[rng:NextInteger(1, #pool)]

		local isNew = (profile.heroes[hero.id] == nil)
		if isNew then
			profile.heroes[hero.id] = {
				id = hero.id,
				level = 1,
				awakened = false,
				crest = nil,
				gear = { Weapon = nil, Armor = nil, Accessory = nil },
			}
		else
			-- Dupe grants shards & automatic bonus level progress
			profile.heroShards[hero.id] = (profile.heroShards[hero.id] or 0) + 10
			profile.xpScrolls += 1
		end

		table.insert(results, {
			heroId = hero.id,
			name = hero.name,
			rarity = hero.rarity,
			isNew = isNew,
		})
	end

	-- Update quest progress
	if profile.questProgress then
		profile.questProgress.q_summon_5 = (profile.questProgress.q_summon_5 or 0) + count
	end

	return {
		ok = true,
		results = results,
		pityCounter = profile.pityCounter,
	}
end

function GachaSystem.HatchEggs(player: Player, profile: any, count: number)
	count = math.clamp(math.floor(count), 1, 10)
	if (profile.petEggs or 0) < count then
		return { ok = false, err = "Not enough Pet Eggs!" }
	end

	local maxPets = (profile.gamepasses and profile.gamepasses.pet_storage) and 120 or 40
	if #profile.pets + count > maxPets then
		return { ok = false, err = "Pet storage full! Upgrade More Pet Storage in Shop." }
	end

	profile.petEggs -= count
	local eggDef = PetConfig.Eggs[1]
	local results = {}

	for i = 1, count do
		local roll = rng:NextNumber(0, 100)
		local acc = 0
		local chosenId = "sky_cat"
		for _, entry in eggDef.odds do
			acc += entry.weight
			if roll <= acc then
				chosenId = entry.petId
				break
			end
		end
		local shiny = rng:NextNumber() < PetConfig.ShinyChance
		local uid = "pet_" .. tostring(profile.nextPetUid or (#profile.pets + 1))
		profile.nextPetUid = (profile.nextPetUid or (#profile.pets + 1)) + 1

		local newPet = {
			uid = uid,
			id = chosenId,
			level = 1,
			shiny = shiny,
		}
		table.insert(profile.pets, newPet)
		local pDef = PetConfig.ById[chosenId]
		table.insert(results, {
			uid = uid,
			petId = chosenId,
			name = pDef and pDef.name or chosenId,
			rarity = pDef and pDef.rarity or "Rare",
			shiny = shiny,
		})
	end

	return {
		ok = true,
		results = results,
	}
end

return GachaSystem
