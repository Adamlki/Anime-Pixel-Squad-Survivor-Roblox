--!strict
-- IdleRewardService.luau
-- Calculates and awards up to 48 hours of offline idle rewards based on Best Infinite Wave

local IdleRewardService = {}

local MAX_IDLE_SECONDS = 48 * 3600

export type IdleBreakdown = {
	elapsedSeconds: number,
	cappedSeconds: number,
	gemsPerHour: number,
	freeGems: number,
	ore: number,
	crestTokens: number,
	petEggs: number,
	gold: number,
}

function IdleRewardService.Calculate(profile: any): IdleBreakdown
	local now = os.time()
	local last = profile.lastLogout or now
	local elapsed = math.max(0, now - last)
	local capped = math.min(MAX_IDLE_SECONDS, elapsed)
	local hours = capped / 3600

	local wave = math.max(1, profile.bestInfiniteWave or 1)
	local vipMult = (profile.gamepasses and profile.gamepasses.vip) and 1.25 or 1.0
	local dropsMult = (profile.gamepasses and profile.gamepasses.drops_2x) and 2.0 or 1.0

	local gemsPerHour = math.floor((35 + wave * 12) * vipMult)
	local freeGems = math.floor(gemsPerHour * hours)
	local ore = math.floor((20 + wave * 6) * hours * dropsMult)
	local crestTokens = math.floor((1.5 + wave * 0.4) * hours * dropsMult)
	local petEggs = math.floor(hours / 1.5)
	local gold = math.floor((150 + wave * 45) * hours * dropsMult)

	return {
		elapsedSeconds = elapsed,
		cappedSeconds = capped,
		gemsPerHour = gemsPerHour,
		freeGems = freeGems,
		ore = ore,
		crestTokens = crestTokens,
		petEggs = petEggs,
		gold = gold,
	}
end

function IdleRewardService.Claim(profile: any): IdleBreakdown
	local reward = IdleRewardService.Calculate(profile)
	if reward.cappedSeconds >= 60 then
		profile.freeGems += reward.freeGems
		profile.ore += reward.ore
		profile.crestTokens += reward.crestTokens
		profile.petEggs += reward.petEggs
		profile.gold += reward.gold
		profile.lastLogout = os.time()
		profile.pendingIdleCollected = true
	end
	return reward
end

return IdleRewardService
