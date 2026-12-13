--!strict
-- StageConfig.luau
-- 4 Themed Pixel Arenas & 4 Game Modes (Story, Infinite, Raids, Boss Rush, Elemental Rush)

export type StageDef = {
	id: string,
	order: number,
	name: string,
	subtitle: string,
	recommendedPower: number,
	floorBase: Color3,
	floorAccent: Color3,
	gridLine: Color3,
	propColor: Color3,
	ambientTint: Color3,
	mobPool: {string},
	miniBossId: string,
	bossId: string,
	gemRewardPerClear: number,
}

export type ModeDef = {
	id: string,
	name: string,
	tag: string,
	desc: string,
	accentColor: Color3,
	waveDuration: number,
	bossEveryWaves: number,
	hpScalePerWave: number,
}

local StageConfig = {}

StageConfig.Stages = {
	{
		id = "lantern_temple",
		order = 1,
		name = "Lantern Temple",
		subtitle = "Cherry shrines & spirit wisps",
		recommendedPower = 500,
		floorBase = Color3.fromHex("#24193D"),
		floorAccent = Color3.fromHex("#322254"),
		gridLine = Color3.fromHex("#18102B"),
		propColor = Color3.fromHex("#F59E0B"),
		ambientTint = Color3.fromHex("#FB7185"),
		mobPool = { "slime_goblin", "rogue_ninja" },
		miniBossId = "oni_warden",
		bossId = "shogun_boss",
		gemRewardPerClear = 150,
	},
	{
		id = "shinobi_forest",
		order = 2,
		name = "Shinobi Forest",
		subtitle = "Bamboo glades & shadow ambush",
		recommendedPower = 1400,
		floorBase = Color3.fromHex("#132A24"),
		floorAccent = Color3.fromHex("#1B3B31"),
		gridLine = Color3.fromHex("#0B1C17"),
		propColor = Color3.fromHex("#10B981"),
		ambientTint = Color3.fromHex("#34D399"),
		mobPool = { "rogue_ninja", "slime_goblin", "cursed_skull" },
		miniBossId = "oni_warden",
		bossId = "shogun_boss",
		gemRewardPerClear = 250,
	},
	{
		id = "grand_harbor",
		order = 3,
		name = "Grand Harbor",
		subtitle = "Wooden piers & sea raiders",
		recommendedPower = 2600,
		floorBase = Color3.fromHex("#162840"),
		floorAccent = Color3.fromHex("#223D5E"),
		gridLine = Color3.fromHex("#0D192B"),
		propColor = Color3.fromHex("#38BDF8"),
		ambientTint = Color3.fromHex("#0EA5E9"),
		mobPool = { "pirate_bruiser", "rogue_ninja" },
		miniBossId = "oni_warden",
		bossId = "kraken_lord",
		gemRewardPerClear = 400,
	},
	{
		id = "cursed_city",
		order = 4,
		name = "Cursed City",
		subtitle = "Neon ruins & calamity domain",
		recommendedPower = 4200,
		floorBase = Color3.fromHex("#1B102E"),
		floorAccent = Color3.fromHex("#2D184D"),
		gridLine = Color3.fromHex("#10081C"),
		propColor = Color3.fromHex("#A855F7"),
		ambientTint = Color3.fromHex("#EC4899"),
		mobPool = { "cursed_skull", "pirate_bruiser", "rogue_ninja" },
		miniBossId = "oni_warden",
		bossId = "calamity_king",
		gemRewardPerClear = 650,
	},
}

StageConfig.Modes = {
	{
		id = "STORY",
		name = "STORY",
		tag = "STAGES 1-4",
		desc = "Clear 5 waves + Final Boss to earn 3-Star clear gems & unlock next world.",
		accentColor = Color3.fromHex("#22C55E"),
		waveDuration = 22,
		bossEveryWaves = 5,
		hpScalePerWave = 0.24,
	},
	{
		id = "INFINITE",
		name = "INFINITE",
		tag = "IDLE SCALER",
		desc = "Endless waves! Your Best Infinite Wave boosts offline Gems/hr up to 48h.",
		accentColor = Color3.fromHex("#38BDF8"),
		waveDuration = 24,
		bossEveryWaves = 5,
		hpScalePerWave = 0.28,
	},
	{
		id = "RAIDS",
		name = "RAIDS",
		tag = "MEGA BOSS",
		desc = "Face colossal Raid Bosses with rich Ore, Crest Token & Egg drops.",
		accentColor = Color3.fromHex("#EC4899"),
		waveDuration = 18,
		bossEveryWaves = 2,
		hpScalePerWave = 0.35,
	},
	{
		id = "BOSS_RUSH",
		name = "BOSS RUSH",
		tag = "BACK-TO-BACK",
		desc = "Continuous Mini-Boss & Boss gauntlet for rapid Treasure Chest drops!",
		accentColor = Color3.fromHex("#F59E0B"),
		waveDuration = 16,
		bossEveryWaves = 1,
		hpScalePerWave = 0.30,
	},
	{
		id = "ELEMENTAL_RUSH",
		name = "ELEMENTAL RUSH",
		tag = "ELEMENT BONUS",
		desc = "Elemental surge! Matching-element heroes gain +60% ATK & double Crest drops.",
		accentColor = Color3.fromHex("#A855F7"),
		waveDuration = 20,
		bossEveryWaves = 3,
		hpScalePerWave = 0.26,
	},
}

StageConfig.ById = {} :: {[string]: StageDef}
for _, s in StageConfig.Stages do
	StageConfig.ById[s.id] = s
end

StageConfig.ModeById = {} :: {[string]: ModeDef}
for _, m in StageConfig.Modes do
	StageConfig.ModeById[m.id] = m
end

return StageConfig
