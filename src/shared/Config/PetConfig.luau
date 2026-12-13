--!strict
-- PetConfig.luau
-- Collectible Pets, Egg Pools, and Shiny Variant Bonuses

export type PetDef = {
	id: string,
	name: string,
	rarity: "Rare" | "Epic" | "Legendary" | "Mythic",
	buffType: "Heal" | "Shield" | "Bomb" | "Magnet" | "Crit",
	buffDesc: string,
	cooldown: number,
	powerBonus: number,
	primaryColor: Color3,
	accentColor: Color3,
	shinyColor: Color3,
}

local PetConfig = {}

PetConfig.ShinyChance = 0.08 -- 8% chance for Shiny variant

PetConfig.Pets = {
	{
		id = "sky_cat",
		name = "Sky Cat",
		rarity = "Rare",
		buffType = "Magnet",
		buffDesc = "Periodically pulls all nearby EXP gems & +12% Move Speed.",
		cooldown = 8,
		powerBonus = 180,
		primaryColor = Color3.fromHex("#38BDF8"),
		accentColor = Color3.fromHex("#FFFFFF"),
		shinyColor = Color3.fromHex("#F5C542"),
	},
	{
		id = "sage_cat",
		name = "Sage Cat",
		rarity = "Epic",
		buffType = "Heal",
		buffDesc = "Heals squad for 12% Max HP every 9s and boosts Energy gain.",
		cooldown = 9,
		powerBonus = 340,
		primaryColor = Color3.fromHex("#A855F7"),
		accentColor = Color3.fromHex("#FDE047"),
		shinyColor = Color3.fromHex("#EC4899"),
	},
	{
		id = "ember_fox",
		name = "Ember Fox",
		rarity = "Epic",
		buffType = "Bomb",
		buffDesc = "Launches a blazing spirit bomb every 7s dealing AoE burn.",
		cooldown = 7,
		powerBonus = 360,
		primaryColor = Color3.fromHex("#F97316"),
		accentColor = Color3.fromHex("#FEF08A"),
		shinyColor = Color3.fromHex("#38BDF8"),
	},
	{
		id = "boss_toad",
		name = "Boss Toad",
		rarity = "Legendary",
		buffType = "Shield",
		buffDesc = "Grants a 20% Max HP barrier & slams enemies away every 10s.",
		cooldown = 10,
		powerBonus = 620,
		primaryColor = Color3.fromHex("#EF4444"),
		accentColor = Color3.fromHex("#F5C542"),
		shinyColor = Color3.fromHex("#22D3EE"),
	},
	{
		id = "void_dragon",
		name = "Void Dragon",
		rarity = "Mythic",
		buffType = "Crit",
		buffDesc = "Grants +20% Squad Crit & fires piercing void lasers every 6s.",
		cooldown = 6,
		powerBonus = 1100,
		primaryColor = Color3.fromHex("#6D28D9"),
		accentColor = Color3.fromHex("#F472B6"),
		shinyColor = Color3.fromHex("#FACC15"),
	},
}

PetConfig.Eggs = {
	{
		id = "spirit_egg",
		name = "Spirit Pixel Egg",
		costFreeGems = 120,
		desc = "Hatches Sky Cat, Sage Cat, Ember Fox, Boss Toad, or Void Dragon.",
		odds = {
			{ petId = "sky_cat", weight = 46, pct = 46 },
			{ petId = "sage_cat", weight = 24, pct = 24 },
			{ petId = "ember_fox", weight = 20, pct = 20 },
			{ petId = "boss_toad", weight = 8, pct = 8 },
			{ petId = "void_dragon", weight = 2, pct = 2 },
		},
	},
}

PetConfig.ById = {} :: {[string]: PetDef}
for _, p in PetConfig.Pets do
	PetConfig.ById[p.id] = p
end

return PetConfig
