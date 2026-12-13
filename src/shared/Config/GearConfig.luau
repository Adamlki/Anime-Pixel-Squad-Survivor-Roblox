--!strict
-- GearConfig.luau
-- Equipment items for the 3 Hero Gear Slots (Weapon, Armor, Accessory) + Consumables

export type GearSlot = "Weapon" | "Armor" | "Accessory"

export type GearTemplate = {
	id: string,
	name: string,
	slot: GearSlot,
	rarity: "Rare" | "Epic" | "Legendary" | "Mythic",
	atkBonus: number,
	hpBonus: number,
	critBonus: number,
	speedBonus: number,
}

local GearConfig = {}

GearConfig.Templates = {
	{ id = "spirit_katana", name = "Spirit Blade Mk.I", slot = "Weapon", rarity = "Rare", atkBonus = 18, hpBonus = 0, critBonus = 3, speedBonus = 0 },
	{ id = "cursed_scythe", name = "Cursed Cleaver", slot = "Weapon", rarity = "Epic", atkBonus = 36, hpBonus = 20, critBonus = 6, speedBonus = 1 },
	{ id = "sun_gauntlet", name = "Sunburst Knuckle", slot = "Weapon", rarity = "Legendary", atkBonus = 62, hpBonus = 50, critBonus = 10, speedBonus = 2 },
	{ id = "shinobi_vest", name = "Shadow Vest", slot = "Armor", rarity = "Rare", atkBonus = 0, hpBonus = 140, critBonus = 0, speedBonus = 1 },
	{ id = "shogun_plate", name = "Crimson Haori", slot = "Armor", rarity = "Epic", atkBonus = 10, hpBonus = 280, critBonus = 2, speedBonus = 1 },
	{ id = "titan_cloak", name = "Celestial Cloak", slot = "Armor", rarity = "Legendary", atkBonus = 20, hpBonus = 480, critBonus = 4, speedBonus = 2 },
	{ id = "focus_charm", name = "Scope Charm", slot = "Accessory", rarity = "Rare", atkBonus = 8, hpBonus = 40, critBonus = 6, speedBonus = 2 },
	{ id = "demon_ring", name = "Demon Signet", slot = "Accessory", rarity = "Epic", atkBonus = 22, hpBonus = 80, critBonus = 10, speedBonus = 2 },
	{ id = "void_halo", name = "Infinite Halo", slot = "Accessory", rarity = "Mythic", atkBonus = 48, hpBonus = 220, critBonus = 16, speedBonus = 4 },
}

GearConfig.ById = {} :: {[string]: GearTemplate}
for _, g in GearConfig.Templates do
	GearConfig.ById[g.id] = g
end

function GearConfig.GetStats(templateId: string, enhanceLevel: number)
	local t = GearConfig.ById[templateId]
	if not t then return { atk = 0, hp = 0, crit = 0, speed = 0 } end
	local mult = 1 + math.max(0, enhanceLevel - 1) * 0.15
	return {
		atk = math.floor(t.atkBonus * mult),
		hp = math.floor(t.hpBonus * mult),
		crit = math.floor(t.critBonus + math.max(0, enhanceLevel - 1) * 0.5),
		speed = t.speedBonus,
	}
end

return GearConfig
