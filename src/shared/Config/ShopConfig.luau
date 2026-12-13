--!strict
-- ShopConfig.luau
-- Gacha Rates, Bundles, Gamepasses, Daily Streak, Quests, and Promo Codes

local ShopConfig = {}

-- Transparent numeric odds summing strictly to 100%
ShopConfig.SummonRates = {
	{ rarity = "Rare", pct = 64.0, color = Color3.fromHex("#38BDF8") },
	{ rarity = "Epic", pct = 26.0, color = Color3.fromHex("#A855F7") },
	{ rarity = "Legendary", pct = 8.5, color = Color3.fromHex("#F5C542") },
	{ rarity = "Mythic", pct = 1.5, color = Color3.fromHex("#FB7185") },
}

ShopConfig.SummonCosts = {
	Free1 = 60,
	Free10 = 540,
	Free50 = 2500,
	Paid10 = 150, -- Paid Gems (Pink) with boosted Mythic pity progress
	PityMax = 80,
}

ShopConfig.PaidGemBundles = {
	{ id = "gems_100", name = "Handful of Paid Gems", amount = 100, robux = 99, bonus = "+10% Bonus", passId = 0 },
	{ id = "gems_500", name = "Sack of Paid Gems", amount = 550, robux = 399, bonus = "BEST VALUE", passId = 0 },
	{ id = "gems_1500", name = "Chest of Paid Gems", amount = 1800, robux = 999, bonus = "+20% Extra", passId = 0 },
}

ShopConfig.Gamepasses = {
	{ id = "vip", name = "VIP", desc = "VIP Crown tag, +25% Gems, +20% Player XP, +15% Idle cap speed.", robux = 299, color = Color3.fromHex("#F5C542"), passId = 0 },
	{ id = "speed_3x", name = "3x Speed", desc = "Unlocks 3x Battle Speed toggle in combat.", robux = 199, color = Color3.fromHex("#38BDF8"), passId = 0 },
	{ id = "bigger_bag", name = "Bigger Bag", desc = "+100 Bag Inventory & Gear capacity.", robux = 149, color = Color3.fromHex("#22C55E"), passId = 0 },
	{ id = "pet_storage", name = "More Pet Storage", desc = "+80 Pet storage slots & faster egg crack.", robux = 149, color = Color3.fromHex("#A855F7"), passId = 0 },
	{ id = "skip_summon", name = "Skip Summon", desc = "Instant multi-pull skip & Auto-Summon lock.", robux = 129, color = Color3.fromHex("#EC4899"), passId = 0 },
	{ id = "drops_2x", name = "2x Drops", desc = "Doubles Gold, Ore, Crest Tokens & Egg drops!", robux = 399, color = Color3.fromHex("#F97316"), passId = 0 },
}

ShopConfig.SpecialBundles = {
	{ id = "starter_pack", name = "Shinobi Starter Pack", desc = "Straw Brawler + 600 Blue Gems + 3 Pet Eggs + 200 Ore", costPaidGems = 80 },
	{ id = "awaken_pack", name = "Awakening Crate", desc = "25 Crest Tokens + 500 Ore + 10 XP Scrolls", costPaidGems = 120 },
}

ShopConfig.Skins = {
	{ id = "skin_cyber_reaper", name = "Cyber Neon Reaper", target = "orange_reaper", desc = "Neon cyan spirit aura for Orange Reaper", costFreeGems = 400 },
	{ id = "skin_golden_cat", name = "Imperial Sky Cat", target = "sky_cat", desc = "Royal gold armor for Sky Cat", costFreeGems = 350 },
}

ShopConfig.DailyStreak = {
	{ day = 1, label = "Day 1", rewardType = "FreeGems", amount = 250, text = "250 Blue Gems" },
	{ day = 2, label = "Day 2", rewardType = "PetEgg", amount = 2, text = "2x Pet Eggs" },
	{ day = 3, label = "Day 3", rewardType = "CrestTokens", amount = 15, text = "15 Crest Tokens" },
	{ day = 4, label = "Day 4", rewardType = "Ore", amount = 300, text = "300 Star Ore" },
	{ day = 5, label = "Day 5", rewardType = "FreeGems", amount = 1000, text = "1000 Blue Gems + Epic Hero!" },
}

ShopConfig.Quests = {
	{ id = "q_kills_100", title = "Wave Sweeper", desc = "Defeat 100 pixel enemies", target = 100, rewardType = "FreeGems", rewardAmt = 150 },
	{ id = "q_summon_5", title = "Squad Recruiter", desc = "Summon 5 heroes", target = 5, rewardType = "CrestTokens", rewardAmt = 8 },
	{ id = "q_boss_2", title = "Boss Slayer", desc = "Defeat 2 Mini-Bosses or Bosses", target = 2, rewardType = "PetEgg", rewardAmt = 2 },
	{ id = "q_upgrade_3", title = "Power Training", desc = "Level up any hero 3 times", target = 3, rewardType = "Ore", rewardAmt = 120 },
}

ShopConfig.Codes = {
	PIXEL2026 = { FreeGems = 500, PetEgg = 2, text = "500 Blue Gems + 2 Pet Eggs" },
	SQUAD100 = { FreeGems = 300, CrestTokens = 10, text = "300 Blue Gems + 10 Crest Tokens" },
	ANIMEVIP = { PaidGems = 50, Ore = 250, text = "50 Paid Gems + 250 Ore" },
}

ShopConfig.IndexMilestones = {
	{ count = 3, rewardGems = 200 },
	{ count = 5, rewardGems = 450 },
	{ count = 8, rewardGems = 900 },
	{ count = 10, rewardGems = 2000 },
}

return ShopConfig
