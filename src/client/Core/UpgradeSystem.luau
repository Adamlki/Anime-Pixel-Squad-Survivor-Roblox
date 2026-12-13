--!strict
-- UpgradeSystem.luau
-- Roguelike Match Upgrade Cards: Hero Skills Lv 1-5, Squad Passives, and Awakened Evolutions

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)

local UpgradeSystem = {}

export type UpgradeCard = {
	kind: "Skill" | "Passive" | "Awaken" | "SquadBuff",
	id: string,
	heroId: string?,
	title: string,
	subtitle: string,
	desc: string,
	levelAfter: number,
	accentColor: Color3,
}

local rng = Random.new()

function UpgradeSystem.NewMatchState(equippedSquad: {string})
	local skillLevels = {}
	local awakenedSkills = {}
	for _, hId in equippedSquad do
		skillLevels[hId] = 1
		awakenedSkills[hId] = false
	end
	return {
		skillLevels = skillLevels,
		passives = {} :: {[string]: number},
		awakenedSkills = awakenedSkills,
		squadBuffs = {
			atkBonus = 0,
			hasteBonus = 0,
			magnetBonus = 0,
			speedBonus = 0,
		},
	}
end

function UpgradeSystem.GenerateChoices(state: any, equippedSquad: {string}, count: number?): {UpgradeCard}
	local pool: {UpgradeCard} = {}

	-- 1. Check for Awakened Skill Evolution cards first!
	for _, heroId in equippedSquad do
		local def = HeroConfig.ById[heroId]
		if def then
			local skLv = state.skillLevels[heroId] or 1
			local hasPassive = (state.passives[def.passiveId] or 0) >= 1
			if skLv >= 5 and hasPassive and not state.awakenedSkills[heroId] then
				table.insert(pool, {
					kind = "Awaken",
					id = "awaken_" .. heroId,
					heroId = heroId,
					title = def.awakenedSkillName,
					subtitle = "AWAKENED EVOLUTION • " .. def.name,
					desc = def.awakenedSkillDesc,
					levelAfter = 6,
					accentColor = Color3.fromHex("#F5C542"),
				})
			end
		end
	end

	-- 2. Hero Active Skill Lv 1-5
	for _, heroId in equippedSquad do
		local def = HeroConfig.ById[heroId]
		if def then
			local cur = state.skillLevels[heroId] or 1
			if cur < 5 then
				table.insert(pool, {
					kind = "Skill",
					id = "skill_" .. heroId,
					heroId = heroId,
					title = def.skillName,
					subtitle = string.format("%s • LV %d -> %d", def.name, cur, cur + 1),
					desc = def.skillDesc .. " (+25% DMG, faster cooldown)",
					levelAfter = cur + 1,
					accentColor = HeroConfig.RarityColors[def.rarity] or Color3.fromHex("#38BDF8"),
				})
			end
		end
	end

	-- 3. Matching Passives for equipped squad (plus all passives)
	for _, heroId in equippedSquad do
		local def = HeroConfig.ById[heroId]
		if def then
			local pDef = (HeroConfig.Passives :: any)[def.passiveId]
			if pDef then
				local cur = state.passives[def.passiveId] or 0
				if cur < 5 then
					table.insert(pool, {
						kind = "Passive",
						id = def.passiveId,
						heroId = heroId,
						title = pDef.name,
						subtitle = string.format("PASSIVE (%s) • LV %d -> %d", def.name, cur, cur + 1),
						desc = pDef.desc,
						levelAfter = cur + 1,
						accentColor = Color3.fromHex("#22C55E"),
					})
				end
			end
		end
	end

	-- 4. Fallback Squad Buffs if skills/passives maxed
	table.insert(pool, {
		kind = "SquadBuff",
		id = "buff_atk",
		heroId = nil,
		title = "Overdrive Core",
		subtitle = "SQUAD BUFF",
		desc = "+15% All Hero Attack Damage for this run.",
		levelAfter = 1,
		accentColor = Color3.fromHex("#FB7185"),
	})
	table.insert(pool, {
		kind = "SquadBuff",
		id = "buff_magnet",
		heroId = nil,
		title = "Hyper Magnet",
		subtitle = "SQUAD BUFF",
		desc = "+35% EXP Gem Magnet Radius & +10% Move Speed.",
		levelAfter = 1,
		accentColor = Color3.fromHex("#38BDF8"),
	})

	-- Shuffle & pick top `count` (prioritizing Awaken cards)
	local chosen: {UpgradeCard} = {}
	for i = #pool, 1, -1 do
		if pool[i].kind == "Awaken" and #chosen < (count or 3) then
			table.insert(chosen, pool[i])
			table.remove(pool, i)
		end
	end

	while #chosen < (count or 3) and #pool > 0 do
		local idx = rng:NextInteger(1, #pool)
		table.insert(chosen, pool[idx])
		table.remove(pool, idx)
	end

	return chosen
end

function UpgradeSystem.ApplyCard(state: any, card: UpgradeCard)
	if card.kind == "Awaken" and card.heroId then
		state.awakenedSkills[card.heroId] = true
	elseif card.kind == "Skill" and card.heroId then
		state.skillLevels[card.heroId] = math.min(5, (state.skillLevels[card.heroId] or 1) + 1)
	elseif card.kind == "Passive" then
		state.passives[card.id] = math.min(5, (state.passives[card.id] or 0) + 1)
	elseif card.kind == "SquadBuff" then
		if card.id == "buff_atk" then
			state.squadBuffs.atkBonus += 0.15
		elseif card.id == "buff_magnet" then
			state.squadBuffs.magnetBonus += 0.35
			state.squadBuffs.speedBonus += 0.10
		end
	end
end

function UpgradeSystem.PickBestAutoCard(cards: {UpgradeCard}): UpgradeCard?
	for _, c in cards do
		if c.kind == "Awaken" then return c end
	end
	for _, c in cards do
		if c.kind == "Skill" then return c end
	end
	for _, c in cards do
		if c.kind == "Passive" then return c end
	end
	return cards[1]
end

return UpgradeSystem
