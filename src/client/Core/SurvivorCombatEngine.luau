--!strict
-- SurvivorCombatEngine.luau
-- 60 FPS Pure-2D ScreenGui Top-Down Survivor Engine with Object Pooling & Spatial Hash Grid

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HeroConfig = require(ReplicatedStorage.Shared.Config.HeroConfig)
local PetConfig = require(ReplicatedStorage.Shared.Config.PetConfig)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.EnemyConfig)
local StageConfig = require(ReplicatedStorage.Shared.Config.StageConfig)
local GearConfig = require(ReplicatedStorage.Shared.Config.GearConfig)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)

local PoolManager = require(script.Parent.PoolManager)
local SpatialHash = require(script.Parent.SpatialHash)
local UpgradeSystem = require(script.Parent.UpgradeSystem)

local SurvivorCombatEngine = {}

export type Callbacks = {
	onCutIn: (title: string, heroId: string?, isBoss: boolean, accent: Color3) -> (),
	onLevelUpChoices: (cards: {UpgradeSystem.UpgradeCard}, isChest: boolean?) -> (),
	onMatchReport: (payload: any) -> (),
	onToast: (msg: string, color: Color3?) -> (),
}

local FORMATION_OFFSETS = {
	Vector2.new(0, 0),
	Vector2.new(-42, -24),
	Vector2.new(42, -24),
	Vector2.new(-36, 30),
	Vector2.new(36, 30),
}

local function makePixelSprite(parent: Instance, sizePx: number, zIndex: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromOffset(sizePx, sizePx)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.ZIndex = zIndex
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.Parent = parent
	return img
end

function SurvivorCombatEngine.new(rootGui: ScreenGui, moveAction: InputAction, dashAction: InputAction, callbacks: Callbacks)
	PixelArtEngine.Init()

	local self = {
		rootGui = rootGui,
		moveAction = moveAction,
		dashAction = dashAction,
		callbacks = callbacks,

		started = false,
		paused = false,
		upgradePaused = false,
		autoMode = true,
		speedMult = 1,
		vfxEnabled = true,
		dmgNumbersEnabled = true,

		profile = nil :: any,
		stageId = "lantern_temple",
		modeId = "INFINITE",

		-- World camera & squad position
		squadPos = Vector2.new(0, 0),
		squadFacing = 1,
		dashTimer = 0,
		dashCooldown = 0,
		dashDir = Vector2.new(1, 0),
		invulnTimer = 0,
		shieldHP = 0,
		shakeTimer = 0,
		shakeIntensity = 0,

		-- Match progression
		wave = 1,
		waveTimer = 0,
		survivalTime = 0,
		matchLevel = 1,
		matchEXP = 0,
		matchEXPMax = 60,
		kills = 0,
		bossesDefeated = 0,
		goldEarned = 0,
		oreEarned = 0,
		crestsEarned = 0,
		eggsEarned = 0,
		gemsEarned = 0,
		reportAccum = 0,
		spawnAccum = 0,
		miniBossSpawnedForWave = 0,
		bossSpawnedForWave = 0,
		upgradeState = nil :: any,

		-- Entities
		heroes = {} :: {any},
		petState = {
			id = "sky_cat",
			shiny = false,
			pos = Vector2.new(-58, 10),
			cooldown = 3,
			sprite = nil :: ImageLabel?,
		},
		enemies = {} :: {[number]: any},
		nextEnemyId = 1,
		projectiles = {} :: {[number]: any},
		nextProjId = 1,
		pickups = {} :: {[number]: any},
		nextPickupId = 1,
		telegraphs = {} :: {any},
		vfxList = {} :: {any},
		dmgList = {} :: {any},

		-- Spatial hash & reusable query array
		enemyHash = SpatialHash.new(96),
		queryResult = {} :: {number},
		animClock = 0,
		dpsWindow = {} :: {[number]: {number}}, -- slot -> recent damage ticks
		dpsTimer = 0,
		lastDPSReport = { perSlot = {0, 0, 0, 0, 0}, total = 0 },
	}

	-- 1. Create Battlefield Container behind all HUD (ZIndex 1)
	local arena = Instance.new("Frame")
	arena.Name = "BattlefieldLayer"
	arena.Size = UDim2.fromScale(1, 1)
	arena.BackgroundColor3 = Color3.fromHex("#18102B")
	arena.BorderSizePixel = 0
	arena.ClipsDescendants = true
	arena.ZIndex = 1
	arena.Parent = rootGui
	self.arena = arena

	-- Tiled Ground Layer
	local tileLayer = Instance.new("Frame")
	tileLayer.Name = "TileLayer"
	tileLayer.Size = UDim2.fromScale(1, 1)
	tileLayer.BackgroundTransparency = 1
	tileLayer.ZIndex = 2
	tileLayer.Parent = arena
	self.tileLayer = tileLayer

	local TILE_SIZE = 96
	local COLS = 18
	local ROWS = 12
	self.tiles = {} :: {ImageLabel}
	for r = 0, ROWS - 1 do
		for c = 0, COLS - 1 do
			local t = Instance.new("ImageLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromOffset(TILE_SIZE, TILE_SIZE)
			t.Position = UDim2.fromOffset(c * TILE_SIZE, r * TILE_SIZE)
			t.ResampleMode = Enum.ResamplerMode.Pixelated
			t.ZIndex = 2
			t.Parent = tileLayer
			table.insert(self.tiles, t)
		end
	end

	-- Layers inside Arena
	local groundVfxLayer = Instance.new("Frame")
	groundVfxLayer.Name = "GroundVFXLayer"
	groundVfxLayer.Size = UDim2.fromScale(1, 1)
	groundVfxLayer.BackgroundTransparency = 1
	groundVfxLayer.ZIndex = 4
	groundVfxLayer.Parent = arena
	self.groundVfxLayer = groundVfxLayer

	local entityLayer = Instance.new("Frame")
	entityLayer.Name = "EntityLayer"
	entityLayer.Size = UDim2.fromScale(1, 1)
	entityLayer.BackgroundTransparency = 1
	entityLayer.ZIndex = 6
	entityLayer.Parent = arena
	self.entityLayer = entityLayer

	local vfxLayer = Instance.new("Frame")
	vfxLayer.Name = "VFXLayer"
	vfxLayer.Size = UDim2.fromScale(1, 1)
	vfxLayer.BackgroundTransparency = 1
	vfxLayer.ZIndex = 10
	vfxLayer.Parent = arena
	self.vfxLayer = vfxLayer

	-- 2. Strict Object Pools
	self.enemyPool = PoolManager.new(80, function()
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(48, 48)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = 7
		f.Visible = false
		f.Parent = entityLayer

		local img = Instance.new("ImageLabel")
		img.Name = "Sprite"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ZIndex = 7
		img.Parent = f

		local hpBg = Instance.new("Frame")
		hpBg.Name = "HPBg"
		hpBg.Size = UDim2.new(0.85, 0, 0, 4)
		hpBg.Position = UDim2.new(0.075, 0, 0, -6)
		hpBg.BackgroundColor3 = Color3.fromHex("#120B22")
		hpBg.BorderSizePixel = 0
		hpBg.ZIndex = 8
		hpBg.Visible = false
		hpBg.Parent = f

		local hpFill = Instance.new("Frame")
		hpFill.Name = "Fill"
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = Color3.fromHex("#EF4444")
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 8
		hpFill.Parent = hpBg

		return f
	end, function(f)
		f.Visible = false
	end)

	self.projPool = PoolManager.new(80, function()
		local img = makePixelSprite(entityLayer, 28, 9)
		img.Visible = false
		return img
	end, function(img)
		img.Visible = false
		img.Rotation = 0
		img.ImageTransparency = 0
	end)

	self.pickupPool = PoolManager.new(90, function()
		local img = makePixelSprite(entityLayer, 22, 6)
		img.Visible = false
		return img
	end, function(img)
		img.Visible = false
	end)

	self.vfxPool = PoolManager.new(50, function()
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BackgroundTransparency = 0.35
		f.BorderSizePixel = 0
		f.ZIndex = 10
		f.Visible = false
		f.Parent = vfxLayer

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f

		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.new(1, 1, 1)
		s.Parent = f
		return f
	end, function(f)
		f.Visible = false
	end)

	self.dmgPool = PoolManager.new(60, function()
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromOffset(90, 24)
		lbl.AnchorPoint = Vector2.new(0.5, 0.5)
		lbl.Font = Enum.Font.Arcade
		lbl.TextSize = 15
		lbl.TextStrokeTransparency = 0
		lbl.TextStrokeColor3 = Color3.fromHex("#120B22")
		lbl.ZIndex = 12
		lbl.Visible = false
		lbl.Parent = vfxLayer
		return lbl
	end, function(lbl)
		lbl.Visible = false
	end)

	self.telegraphPool = PoolManager.new(12, function()
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = Color3.fromHex("#EF4444")
		f.BackgroundTransparency = 0.72
		f.BorderSizePixel = 0
		f.ZIndex = 4
		f.Visible = false
		f.Parent = groundVfxLayer

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f

		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = Color3.fromHex("#FCA5A5")
		st.Parent = f
		return f
	end, function(f)
		f.Visible = false
	end)

	-- 3. Create 5 Squad Hero Sprites + 1 Pet Sprite
	for i = 1, 5 do
		local container = Instance.new("Frame")
		container.Name = "HeroUnit_" .. tostring(i)
		container.BackgroundTransparency = 1
		container.Size = UDim2.fromOffset(50, 50)
		container.AnchorPoint = Vector2.new(0.5, 0.5)
		container.ZIndex = 8
		container.Parent = entityLayer

		-- Pixel shadow
		local shadow = Instance.new("Frame")
		shadow.Size = UDim2.fromOffset(30, 8)
		shadow.Position = UDim2.new(0.5, 0, 1, -2)
		shadow.AnchorPoint = Vector2.new(0.5, 0.5)
		shadow.BackgroundColor3 = Color3.fromHex("#0A0614")
		shadow.BackgroundTransparency = 0.45
		shadow.BorderSizePixel = 0
		shadow.ZIndex = 7
		shadow.Parent = container

		local img = Instance.new("ImageLabel")
		img.Name = "Sprite"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		img.ZIndex = 8
		img.Parent = container

		table.insert(self.heroes, {
			slot = i,
			heroId = "orange_reaper",
			pos = FORMATION_OFFSETS[i],
			hp = 400,
			maxHP = 400,
			atk = 40,
			crit = 10,
			lifesteal = 2,
			speed = 16,
			energy = 0,
			atkTimer = i * 0.15,
			orbitAngle = 0,
			awakened = false,
			container = container,
			sprite = img,
		})
	end

	local petSprite = makePixelSprite(entityLayer, 36, 8)
	self.petState.sprite = petSprite

	-- Bind Dash Action
	dashAction.Pressed:Connect(function()
		if not self.paused and not self.upgradePaused and self.dashCooldown <= 0 then
			self.dashTimer = 0.25
			self.dashCooldown = 2.6
			self.invulnTimer = 0.48
			local mv = moveAction:GetState() :: Vector2?
			if mv and mv.Magnitude > 0.1 then
				self.dashDir = mv.Unit
			else
				self.dashDir = Vector2.new(self.squadFacing, 0)
			end
			self:spawnVFX(self.squadPos, 70, Color3.fromHex("#38BDF8"), 0.25, true)
		end
	end)

	function self:applyStageTheme(stageId: string, modeId: string)
		self.stageId = stageId
		self.modeId = modeId
		local stage = StageConfig.ById[stageId] or StageConfig.Stages[1]
		self.arena.BackgroundColor3 = stage.floorBase
		local tileSheet = PixelArtEngine.GetSheet("tile_" .. stage.id)
		if tileSheet then
			for _, t in self.tiles do
				PixelArtEngine.ApplyToImageLabel(t, tileSheet, 0)
			end
		end
	end

	function self:syncProfile(profile: any)
		self.profile = profile
		if not profile then return end
		if profile.settings then
			self.vfxEnabled = profile.settings.vfx ~= false
			self.dmgNumbersEnabled = profile.settings.damageNumbers ~= false
		end
		if profile.activeStageId and profile.activeStageId ~= self.stageId then
			self:applyStageTheme(profile.activeStageId, profile.activeModeId or "INFINITE")
		end

		local guildMult = 1 + ((profile.guild and profile.guild.atkBonusPct or 0) / 100)
		for i = 1, 5 do
			local hId = profile.equippedSquad[i] or "orange_reaper"
			local hData = profile.heroes[hId]
			local unit = self.heroes[i]
			unit.heroId = hId
			local lv = hData and hData.level or 1
			local awak = hData and hData.awakened or false
			local crest = hData and hData.crest or nil
			local stats = HeroConfig.GetStats(hId, lv, awak, crest)
			local gAtk, gHp, gCrit, gSpd = 0, 0, 0, 0
			if hData and hData.gear then
				for _, gUid in hData.gear do
					local gItem = profile.gearBag[gUid]
					if gItem then
						local gs = GearConfig.GetStats(gItem.templateId, gItem.level)
						gAtk += gs.atk
						gHp += gs.hp
						gCrit += gs.crit
						gSpd += gs.speed
					end
				end
			end
			if stats then
				local oldRatio = unit.maxHP > 0 and (unit.hp / unit.maxHP) or 1
				unit.maxHP = stats.hp + gHp
				unit.hp = math.clamp(math.floor(unit.maxHP * oldRatio), 1, unit.maxHP)
				unit.atk = math.floor((stats.atk + gAtk) * guildMult)
				unit.crit = math.min(95, stats.crit + gCrit)
				unit.lifesteal = stats.lifesteal
				unit.speed = stats.speed + gSpd
				unit.awakened = awak
			end
			local sheet = PixelArtEngine.GetHeroSheet(hId, awak or (self.upgradeState and self.upgradeState.awakenedSkills[hId]))
			PixelArtEngine.ApplyToImageLabel(unit.sprite, sheet, 0)
		end

		-- Sync Pet
		local pId = "sky_cat"
		local shiny = false
		if profile.equippedPetUid and profile.pets then
			for _, p in profile.pets do
				if p.uid == profile.equippedPetUid then
					pId = p.id
					shiny = p.shiny == true
					break
				end
			end
		end
		self.petState.id = pId
		self.petState.shiny = shiny
		if self.petState.sprite then
			PixelArtEngine.ApplyToImageLabel(self.petState.sprite, PixelArtEngine.GetPetSheet(pId, shiny), 0)
		end

		if not self.upgradeState then
			self.upgradeState = UpgradeSystem.NewMatchState(profile.equippedSquad)
		end
	end

	function self:startRun(stageId: string, modeId: string)
		self.started = true
		self:applyStageTheme(stageId, modeId)
		self.wave = 1
		self.waveTimer = 0
		self.survivalTime = 0
		self.matchLevel = 1
		self.matchEXP = 0
		self.matchEXPMax = 60
		self.kills = 0
		self.bossesDefeated = 0
		self.goldEarned = 0
		self.oreEarned = 0
		self.crestsEarned = 0
		self.eggsEarned = 0
		self.gemsEarned = 0
		self.miniBossSpawnedForWave = 0
		self.bossSpawnedForWave = 0
		self.upgradePaused = false
		self.shieldHP = 0
		self.squadPos = Vector2.zero

		for _, u in self.heroes do
			u.hp = u.maxHP
			u.energy = 25
			u.pos = FORMATION_OFFSETS[u.slot]
		end

		-- Release active pools
		for id, e in self.enemies do
			self.enemyPool:release(e.frame)
			self.enemies[id] = nil
		end
		for id, p in self.projectiles do
			self.projPool:release(p.sprite)
			self.projectiles[id] = nil
		end
		for id, pk in self.pickups do
			self.pickupPool:release(pk.sprite)
			self.pickups[id] = nil
		end
		for i = #self.telegraphs, 1, -1 do
			self.telegraphPool:release(self.telegraphs[i].frame)
			table.remove(self.telegraphs, i)
		end

		if self.profile then
			self.upgradeState = UpgradeSystem.NewMatchState(self.profile.equippedSquad)
		end
		self.callbacks.onToast("ENTERED " .. (StageConfig.ById[stageId].name:upper()) .. " • " .. modeId, Color3.fromHex("#F5C542"))
	end

	function self:spawnVFX(worldPos: Vector2, sizePx: number, color: Color3, duration: number, isRing: boolean?)
		if not self.vfxEnabled or #self.vfxList >= 45 then return end
		local f = self.vfxPool:acquire()
		f.Size = UDim2.fromOffset(sizePx, sizePx)
		f.BackgroundColor3 = color
		f.BackgroundTransparency = isRing and 0.85 or 0.4
		local st = f:FindFirstChildOfClass("UIStroke")
		if st then st.Color = color end
		f.Visible = true
		table.insert(self.vfxList, {
			frame = f,
			pos = worldPos,
			baseSize = sizePx,
			t = 0,
			dur = duration,
			isRing = isRing == true,
		})
	end

	function self:spawnDmgNumber(worldPos: Vector2, amount: number, isCrit: boolean, customText: string?, customColor: Color3?)
		if not self.dmgNumbersEnabled or #self.dmgList >= 45 then return end
		local lbl = self.dmgPool:acquire()
		lbl.Text = customText or (isCrit and (tostring(amount) .. "!") or tostring(amount))
		lbl.TextColor3 = customColor or (isCrit and Color3.fromHex("#FACC15") or Color3.fromHex("#FFFFFF"))
		lbl.TextSize = isCrit and 18 or 14
		lbl.TextTransparency = 0
		lbl.TextStrokeTransparency = 0
		lbl.Visible = true
		table.insert(self.dmgList, {
			label = lbl,
			pos = worldPos + Vector2.new(math.random(-12, 12), -14),
			t = 0,
			dur = 0.55,
		})
	end

	function self:spawnPickup(worldPos: Vector2, kind: string, value: number)
		if #self.pickups >= 110 then return end
		local id = self.nextPickupId
		self.nextPickupId += 1
		local sprite = self.pickupPool:acquire()
		local sheetKey = "pickup_exp_blue"
		if kind == "ExpGreen" then sheetKey = "pickup_exp_green"
		elseif kind == "ExpGold" then sheetKey = "pickup_exp_gold"
		elseif kind == "Gold" then sheetKey = "pickup_gold"
		elseif kind == "Ore" then sheetKey = "pickup_ore"
		elseif kind == "Chest" then sheetKey = "pickup_chest"
		elseif kind == "Egg" then sheetKey = "pickup_egg"
		end
		local sh = PixelArtEngine.GetSheet(sheetKey)
		if sh then PixelArtEngine.ApplyToImageLabel(sprite, sh, 0) end
		sprite.Size = UDim2.fromOffset(kind == "Chest" and 34 or 22, kind == "Chest" and 34 or 22)
		sprite.Visible = true
		self.pickups[id] = {
			id = id,
			kind = kind,
			value = value,
			pos = worldPos,
			sprite = sprite,
			magnetized = false,
		}
	end

	function self:spawnEnemy(enemyId: string, worldPos: Vector2, hpScale: number)
		local def = EnemyConfig.ById[enemyId] or EnemyConfig.Enemies[1]
		-- Cap simultaneous mobs at 110 for mobile smoothness
		local count = 0
		for _ in self.enemies do count += 1 end
		if count >= 110 and def.tier == "Mob" then return end

		local id = self.nextEnemyId
		self.nextEnemyId += 1
		local f = self.enemyPool:acquire()
		local sizePx = (def.tier == "Boss") and 78 or ((def.tier == "MiniBoss") and 62 or ((def.tier == "Elite") and 48 or 40))
		f.Size = UDim2.fromOffset(sizePx, sizePx)
		local spr = f:FindFirstChild("Sprite") :: ImageLabel
		PixelArtEngine.ApplyToImageLabel(spr, PixelArtEngine.GetEnemySheet(def.id), 0)

		local hpBg = f:FindFirstChild("HPBg") :: Frame
		hpBg.Visible = (def.tier == "Boss" or def.tier == "MiniBoss" or def.tier == "Elite")
		local fill = hpBg:FindFirstChild("Fill") :: Frame
		fill.Size = UDim2.fromScale(1, 1)
		f.Visible = true

		local maxHP = math.floor(def.hp * hpScale)
		self.enemies[id] = {
			id = id,
			def = def,
			pos = worldPos,
			hp = maxHP,
			maxHP = maxHP,
			slowTimer = 0,
			hitFlash = 0,
			telegraphTimer = (def.tier == "Boss" or def.tier == "MiniBoss") and 3.5 or 999,
			frame = f,
			sprite = spr,
			hpBg = hpBg,
			hpFill = fill,
		}

		if def.tier == "Boss" and def.bossTitle then
			self.shakeTimer = 0.35
			self.shakeIntensity = 9
			self.callbacks.onCutIn(def.bossTitle, nil, true, Color3.fromHex("#EF4444"))
		end
	end

	function self:spawnProjectile(slot: number, heroId: string, pos: Vector2, vel: Vector2, dmg: number, isCrit: boolean, pierce: number, radius: number, sheetKey: string, ttl: number, extra: any?)
		local id = self.nextProjId
		self.nextProjId += 1
		local spr = self.projPool:acquire()
		local sh = PixelArtEngine.GetSheet(sheetKey)
		if sh then PixelArtEngine.ApplyToImageLabel(spr, sh, 0) end
		spr.Size = UDim2.fromOffset(radius * 2, radius * 2)
		spr.Visible = true
		self.projectiles[id] = {
			id = id,
			slot = slot,
			heroId = heroId,
			pos = pos,
			vel = vel,
			dmg = dmg,
			isCrit = isCrit,
			pierce = pierce,
			radius = radius,
			ttl = ttl,
			hitSet = {} :: {[number]: boolean},
			extra = extra,
			sprite = spr,
		}
	end

	function self:damageEnemy(enemy: any, dmg: number, isCrit: boolean, slot: number, knockbackDir: Vector2?)
		if not enemy or enemy.hp <= 0 then return end
		enemy.hp -= dmg
		enemy.hitFlash = 0.08
		if knockbackDir and enemy.def.tier ~= "Boss" then
			enemy.pos += knockbackDir * 10
		end
		if slot >= 1 and slot <= 5 then
			self.dpsWindow[slot] = self.dpsWindow[slot] or {}
			table.insert(self.dpsWindow[slot], dmg)
		end
		self:spawnDmgNumber(enemy.pos, math.floor(dmg), isCrit)

		-- Lifesteal
		local unit = self.heroes[slot]
		if unit and unit.lifesteal > 0 and math.random() < 0.25 then
			unit.hp = math.min(unit.maxHP, unit.hp + math.max(1, math.floor(dmg * unit.lifesteal * 0.01)))
		end

		if enemy.hp <= 0 then
			self.kills += 1
			local tier = enemy.def.tier
			if tier == "Boss" or tier == "MiniBoss" then
				self.bossesDefeated += 1
				self:spawnPickup(enemy.pos, "Chest", 1)
				self.gemsEarned += (tier == "Boss") and 25 or 10
				self.crestsEarned += (tier == "Boss") and 2 or 1
				if math.random() < 0.45 then
					self:spawnPickup(enemy.pos + Vector2.new(20, 10), "Egg", 1)
				end
				if tier == "Boss" and self.modeId == "STORY" then
					local st = StageConfig.ById[self.stageId]
					if self.wave >= 5 then
						self.callbacks.onToast("STAGE CLEARED! +" .. tostring(st.gemRewardPerClear) .. " GEMS!", Color3.fromHex("#22C55E"))
						self:sendReport(true)
						self.wave += 1
					end
				end
			else
				local gemKind = (tier == "Elite") and "ExpGold" or (math.random() < 0.25 and "ExpGreen" or "ExpBlue")
				self:spawnPickup(enemy.pos, gemKind, enemy.def.xpValue)
				if math.random() < 0.28 then
					self:spawnPickup(enemy.pos + Vector2.new(-10, 8), "Gold", enemy.def.goldValue)
				end
				if math.random() < 0.09 then
					self:spawnPickup(enemy.pos + Vector2.new(10, -8), "Ore", 3)
				end
			end
			self:spawnVFX(enemy.pos, 34, enemy.def.bodyColor, 0.2, false)
			self.enemyPool:release(enemy.frame)
			self.enemies[enemy.id] = nil
		else
			if enemy.hpBg.Visible then
				enemy.hpFill.Size = UDim2.fromScale(math.clamp(enemy.hp / enemy.maxHP, 0, 1), 1)
			end
		end
	end

	function self:findTarget(fromPos: Vector2, preferHighestHP: boolean): any?
		self.enemyHash:queryRadius(fromPos.X, fromPos.Y, 440, self.queryResult)
		local best: any = nil
		local bestScore = preferHighestHP and -1 or math.huge
		for _, eid in self.queryResult do
			local e = self.enemies[eid]
			if e and e.hp > 0 then
				if preferHighestHP then
					if e.hp > bestScore then
						bestScore = e.hp
						best = e
					end
				else
					local d = (e.pos - fromPos).Magnitude
					if d < bestScore then
						bestScore = d
						best = e
					end
				end
			end
		end
		if not best then
			for _, e in self.enemies do
				best = e
				break
			end
		end
		return best
	end

	function self:triggerUltimate(slot: number)
		local unit = self.heroes[slot]
		if not unit or unit.energy < 100 then return end
		unit.energy = 0
		local def = HeroConfig.ById[unit.heroId]
		if not def then return end

		self.shakeTimer = 0.28
		self.shakeIntensity = 7
		self.callbacks.onCutIn(def.ultimateTitle, def.id, false, def.awakenedAccent)

		local ultDmg = unit.atk * 5.2 * (1 + (self.upgradeState.squadBuffs.atkBonus or 0))
		self:spawnVFX(unit.pos, 260, def.awakenedAccent, 0.45, true)

		-- Massive AoE burst + hero-flavored visual sweep
		self.enemyHash:queryRadius(self.squadPos.X, self.squadPos.Y, 340, self.queryResult)
		for _, eid in self.queryResult do
			local e = self.enemies[eid]
			if e then
				local dir = (e.pos - self.squadPos)
				local kb = dir.Magnitude > 0.1 and dir.Unit or Vector2.new(1, 0)
				self:damageEnemy(e, ultDmg, true, slot, kb * 2.5)
				if unit.heroId == "tide_witch" or unit.heroId == "cursed_sorcerer" then
					e.slowTimer = 3.0
				end
			end
		end

		if unit.heroId == "cherry_healer" then
			for _, u in self.heroes do
				u.hp = math.min(u.maxHP, u.hp + math.floor(u.maxHP * 0.35))
			end
			self.shieldHP += math.floor(unit.maxHP * 0.4)
			self:spawnDmgNumber(self.squadPos, 0, false, "IMMORTAL BLOOM!", Color3.fromHex("#34D399"))
		end
	end

	function self:fireHeroSkill(unit: any)
		local def = HeroConfig.ById[unit.heroId]
		if not def then return end
		local skLv = self.upgradeState.skillLevels[unit.heroId] or 1
		local awak = self.upgradeState.awakenedSkills[unit.heroId] or unit.awakened
		local passiveLv = self.upgradeState.passives[def.passiveId] or 0

		local dmgMult = (1 + (skLv - 1) * 0.25) * (awak and 1.85 or 1.0) * (1 + (self.upgradeState.squadBuffs.atkBonus or 0))
		if self.modeId == "ELEMENTAL_RUSH" and (def.element == "Spirit" or def.element == "Thunder" or def.element == "Cursed") then
			dmgMult *= 1.6
		end
		local isCrit = math.random(1, 100) <= (unit.crit + (def.passiveId == "StormKunai" and passiveLv * 4 or 0))
		local dmg = unit.atk * dmgMult * (isCrit and 1.85 or 1.0)

		local target = self:findTarget(unit.pos, def.role == "Boss Killer")
		local aimDir = target and (target.pos - unit.pos) or Vector2.new(self.squadFacing, 0)
		if aimDir.Magnitude < 0.1 then aimDir = Vector2.new(self.squadFacing, 0) else aimDir = aimDir.Unit end

		local countBonus = (def.passiveId == "FeatherQuiver") and math.floor(passiveLv / 2) or 0
		local areaBonus = (def.passiveId == "EmberCore") and (1 + passiveLv * 0.12) or 1

		if unit.heroId == "orange_reaper" then
			-- Crescent Slash -> Bankai Storm (360° slashes)
			local bolts = awak and 6 or 2
			for k = 1, bolts do
				local ang = math.atan2(aimDir.Y, aimDir.X) + (k - 1) * (math.pi * 2 / bolts)
				local dir = Vector2.new(math.cos(ang), math.sin(ang))
				self:spawnProjectile(unit.slot, unit.heroId, unit.pos, dir * 270, dmg, isCrit, 4, awak and 24 or 18, "proj_slash", 0.55)
			end
		elseif unit.heroId == "boar_swordsman" then
			-- Twin Fang Spin -> Feral Tempest
			local blades = awak and 6 or 3
			for k = 1, blades do
				local ang = unit.orbitAngle + k * (math.pi * 2 / blades)
				local bPos = unit.pos + Vector2.new(math.cos(ang), math.sin(ang)) * (awak and 86 or 64)
				self:spawnProjectile(unit.slot, unit.heroId, bPos, Vector2.new(-math.sin(ang), math.cos(ang)) * 120, dmg * 0.85, isCrit, 3, 15, "proj_slash", 0.35)
			end
		elseif unit.heroId == "straw_brawler" then
			-- Elastic Barrage -> Sun God Slam
			if awak then
				self:spawnVFX(unit.pos, 180 * areaBonus, Color3.fromHex("#F8FAFC"), 0.35, true)
				self.enemyHash:queryRadius(unit.pos.X, unit.pos.Y, 130 * areaBonus, self.queryResult)
				for _, eid in self.queryResult do
					local e = self.enemies[eid]
					if e then self:damageEnemy(e, dmg * 1.4, isCrit, unit.slot, aimDir * 2) end
				end
			else
				for k = -1, 1 do
					local dir = (aimDir + Vector2.new(-aimDir.Y, aimDir.X) * (k * 0.18)).Unit
					self:spawnProjectile(unit.slot, unit.heroId, unit.pos, dir * 340, dmg * 0.75, isCrit, 2, 14, "proj_pellet", 0.45)
				end
			end
		elseif unit.heroId == "flame_chef" then
			-- Inferno Kick -> Meteor Kitchen
			local shots = awak and 3 or 1
			for k = 1, shots do
				local dir = (aimDir + Vector2.new(math.random() - 0.5, math.random() - 0.5) * 0.35).Unit
				self:spawnProjectile(unit.slot, unit.heroId, unit.pos, dir * 240, dmg * 1.2, isCrit, 1, 18 * areaBonus, "proj_fire", 1.1, { explodeRadius = (awak and 105 or 72) * areaBonus })
			end
		elseif unit.heroId == "tide_witch" then
			-- Tidal Wave -> Abyssal Maelstrom
			self:spawnProjectile(unit.slot, unit.heroId, unit.pos, aimDir * 220, dmg, isCrit, 6, awak and 26 or 18, "proj_water", 1.2, { slow = 2.0, pull = awak })
		elseif unit.heroId == "thunder_ninja" then
			-- Lightning Dash -> Dragon Wrath (instant high-crit strike on target)
			if target then
				self:spawnVFX(target.pos, awak and 110 or 68, Color3.fromHex("#FACC15"), 0.25, true)
				self:damageEnemy(target, dmg * (awak and 2.1 or 1.5), true, unit.slot, aimDir)
			end
		elseif unit.heroId == "cursed_sorcerer" then
			-- Void Orb -> Infinite Collapse
			self:spawnProjectile(unit.slot, unit.heroId, unit.pos, aimDir * 195, dmg * 1.35, isCrit, 12, awak and 30 or 20, "proj_void", 1.6, { slow = awak and 2.5 or 0 })
		elseif unit.heroId == "goggle_slinger" then
			-- Homing Pellets -> Starlight Volley
			local pellets = 2 + countBonus + (awak and 2 or 0)
			for k = 1, pellets do
				local spread = (k - (pellets + 1) / 2) * 0.14
				local c, s = math.cos(spread), math.sin(spread)
				local dir = Vector2.new(aimDir.X * c - aimDir.Y * s, aimDir.X * s + aimDir.Y * c)
				self:spawnProjectile(unit.slot, unit.heroId, unit.pos, dir * 360, dmg * 0.85, isCrit, 1, 12, "proj_pellet", 1.1, { split = awak })
			end
		elseif unit.heroId == "spirit_archer" then
			-- Azure Arrow -> Arrow Rain
			local arrows = (awak and 5 or 2) + countBonus
			for k = 1, arrows do
				local spread = (k - (arrows + 1) / 2) * 0.16
				local c, s = math.cos(spread), math.sin(spread)
				local dir = Vector2.new(aimDir.X * c - aimDir.Y * s, aimDir.X * s + aimDir.Y * c)
				self:spawnProjectile(unit.slot, unit.heroId, unit.pos, dir * 410, dmg, isCrit, 5, 14, "proj_arrow", 1.2)
			end
		elseif unit.heroId == "cherry_healer" then
			-- Blossom Pulse -> Immortal Bloom
			for _, u in self.heroes do
				u.hp = math.min(u.maxHP, u.hp + math.floor(u.maxHP * (awak and 0.08 or 0.04)))
			end
			if awak then
				self.shieldHP = math.min(unit.maxHP, self.shieldHP + math.floor(unit.maxHP * 0.05))
			end
			self:spawnVFX(self.squadPos, awak and 150 or 100, Color3.fromHex("#F472B6"), 0.3, true)
			self.enemyHash:queryRadius(self.squadPos.X, self.squadPos.Y, awak and 140 or 90, self.queryResult)
			for _, eid in self.queryResult do
				local e = self.enemies[eid]
				if e then self:damageEnemy(e, dmg * 0.9, isCrit, unit.slot, nil) end
			end
		end

		local energyGain = 14 + ((def.passiveId == "CursedRing") and passiveLv * 3 or 0)
		unit.energy = math.min(100, unit.energy + energyGain)
		if self.autoMode and unit.energy >= 100 then
			self:triggerUltimate(unit.slot)
		end
	end

	function self:applyUpgradeCard(card: UpgradeSystem.UpgradeCard)
		if self.upgradeState then
			UpgradeSystem.ApplyCard(self.upgradeState, card)
		end
		if card.kind == "Awaken" and card.heroId then
			local def = HeroConfig.ById[card.heroId]
			if def then
				self.callbacks.onCutIn(def.ultimateTitle, def.id, false, Color3.fromHex("#F5C542"))
				for _, u in self.heroes do
					if u.heroId == card.heroId then
						PixelArtEngine.ApplyToImageLabel(u.sprite, PixelArtEngine.GetHeroSheet(u.heroId, true), 0)
					end
				end
			end
		end
		self.upgradePaused = false
	end

	function self:sendReport(stageCleared: boolean?)
		if self.kills == 0 and self.goldEarned == 0 and not stageCleared then return end
		self.callbacks.onMatchReport({
			kills = self.kills,
			bosses = self.bossesDefeated,
			wave = self.wave,
			survivalSeconds = math.floor(self.survivalTime),
			goldEarned = self.goldEarned,
			oreEarned = self.oreEarned,
			crestsEarned = self.crestsEarned,
			eggsEarned = self.eggsEarned,
			gemsEarned = self.gemsEarned,
			stageId = self.stageId,
			modeId = self.modeId,
			stageCleared = stageCleared == true,
		})
		self.kills = 0
		self.bossesDefeated = 0
		self.goldEarned = 0
		self.oreEarned = 0
		self.crestsEarned = 0
		self.eggsEarned = 0
		self.gemsEarned = 0
	end

	function self:step(rawDt: number)
		if not self.started or not self.upgradeState or self.paused or self.upgradePaused then return end
		local dt = math.min(0.05, rawDt) * self.speedMult
		self.animClock += dt

		local stage = StageConfig.ById[self.stageId] or StageConfig.Stages[1]
		local mode = StageConfig.ModeById[self.modeId] or StageConfig.Modes[2]

		-- Wave & Survival Timers
		self.survivalTime += dt
		self.waveTimer += dt
		if self.waveTimer >= mode.waveDuration then
			self.waveTimer -= mode.waveDuration
			self.wave += 1
		end

		-- Periodic server sync
		self.reportAccum += rawDt
		if self.reportAccum >= 12 then
			self.reportAccum = 0
			self:sendReport(false)
		end

		-- 1. Movement Vector (Manual IAS or Smart Auto AI)
		if self.dashCooldown > 0 then self.dashCooldown -= dt end
		if self.invulnTimer > 0 then self.invulnTimer -= dt end

		local moveVec = Vector2.zero
		if self.dashTimer > 0 then
			self.dashTimer -= dt
			moveVec = self.dashDir * 2.9
		elseif not self.autoMode then
			local raw = self.moveAction:GetState() :: Vector2?
			if raw and raw.Magnitude > 0.05 then
				moveVec = Vector2.new(raw.X, -raw.Y) -- IAS Up=+Y, screen Y is down
				if moveVec.Magnitude > 1 then moveVec = moveVec.Unit end
			end
		else
			-- Smart Auto AI: kite away from close mobs, avoid red telegraphs, vacuum EXP gems
			local steer = Vector2.zero
			self.enemyHash:queryRadius(self.squadPos.X, self.squadPos.Y, 190, self.queryResult)
			for _, eid in self.queryResult do
				local e = self.enemies[eid]
				if e then
					local away = self.squadPos - e.pos
					local d = math.max(12, away.Magnitude)
					steer += away.Unit * (160 / d)
				end
			end
			for _, tg in self.telegraphs do
				local away = self.squadPos - tg.pos
				if away.Magnitude < tg.radius + 45 then
					local dir = away.Magnitude > 1 and away.Unit or Vector2.new(1, 0)
					steer += dir * 4.5
				end
			end
			-- Seek nearest EXP/Chest if safe
			local bestGem: any = nil
			local bestGemDist = 340
			for _, pk in self.pickups do
				local d = (pk.pos - self.squadPos).Magnitude
				if d < bestGemDist then
					bestGemDist = d
					bestGem = pk
				end
			end
			if bestGem and steer.Magnitude < 2.2 then
				steer += (bestGem.pos - self.squadPos).Unit * 1.4
			end
			if steer.Magnitude > 0.1 then
				moveVec = steer.Unit * 0.88
			else
				moveVec = Vector2.new(math.cos(self.animClock * 0.7), math.sin(self.animClock * 0.7)) * 0.45
			end
		end

		if math.abs(moveVec.X) > 0.08 then
			self.squadFacing = (moveVec.X >= 0) and 1 or -1
		end
		local squadSpd = 175 * (1 + ((self.upgradeState and self.upgradeState.squadBuffs.speedBonus) or 0))
		self.squadPos += moveVec * squadSpd * dt

		-- 2. Spawn Waves, Mini-Bosses & Final Bosses
		local hpScale = 1 + (self.wave - 1) * mode.hpScalePerWave
		local spawnRate = math.max(0.16, 0.72 - self.wave * 0.04)
		self.spawnAccum += dt
		local viewSize = self.arena.AbsoluteSize
		local halfW = math.max(480, viewSize.X * 0.56)
		local halfH = math.max(300, viewSize.Y * 0.56)

		while self.spawnAccum >= spawnRate do
			self.spawnAccum -= spawnRate
			local edge = math.random(1, 4)
			local ox, oy = 0, 0
			if edge == 1 then ox = math.random(-halfW, halfW); oy = -halfH
			elseif edge == 2 then ox = math.random(-halfW, halfW); oy = halfH
			elseif edge == 3 then ox = -halfW; oy = math.random(-halfH, halfH)
			else ox = halfW; oy = math.random(-halfH, halfH) end
			local eId = stage.mobPool[math.random(1, #stage.mobPool)]
			if self.wave >= 3 and math.random() < 0.15 then eId = "pirate_bruiser" end
			self:spawnEnemy(eId, self.squadPos + Vector2.new(ox, oy), hpScale)
		end

		if self.wave % 2 == 0 and self.miniBossSpawnedForWave ~= self.wave then
			self.miniBossSpawnedForWave = self.wave
			self:spawnEnemy(stage.miniBossId, self.squadPos + Vector2.new(halfW * 0.85, 0), hpScale * 1.1)
		end
		if self.wave % mode.bossEveryWaves == 0 and self.bossSpawnedForWave ~= self.wave then
			self.bossSpawnedForWave = self.wave
			self:spawnEnemy(stage.bossId, self.squadPos + Vector2.new(0, -halfH * 0.85), hpScale * 1.2)
		end

		-- 3. Update 5-Hero Formation & Auto-Attacks + Pet
		local heroFrame = math.floor(self.animClock * 8) % 4
		for i = 1, 5 do
			local u = self.heroes[i]
			local targetPos = self.squadPos + FORMATION_OFFSETS[i]
			u.pos = u.pos:Lerp(targetPos, math.clamp(dt * 12, 0, 1))
			u.orbitAngle += dt * 4.5
			u.atkTimer -= dt
			if u.atkTimer <= 0 then
				local cooldown = math.max(0.28, (0.95 - (u.speed - 15) * 0.02))
				u.atkTimer = cooldown
				self:fireHeroSkill(u)
			end
			local sheet = PixelArtEngine.GetHeroSheet(u.heroId, u.awakened or (self.upgradeState and self.upgradeState.awakenedSkills[u.heroId]))
			PixelArtEngine.ApplyToImageLabel(u.sprite, sheet, heroFrame)
		end

		-- Pet Orbit & Buffs
		local petTarget = self.squadPos + Vector2.new(-58 * self.squadFacing, -32 + math.sin(self.animClock * 4) * 6)
		self.petState.pos = self.petState.pos:Lerp(petTarget, math.clamp(dt * 8, 0, 1))
		if self.petState.sprite then
			PixelArtEngine.ApplyToImageLabel(self.petState.sprite, PixelArtEngine.GetPetSheet(self.petState.id, self.petState.shiny), math.floor(self.animClock * 5) % 2)
		end
		self.petState.cooldown -= dt
		if self.petState.cooldown <= 0 then
			local pDef = PetConfig.ById[self.petState.id] or PetConfig.Pets[1]
			self.petState.cooldown = pDef.cooldown
			if pDef.buffType == "Heal" then
				for _, u in self.heroes do u.hp = math.min(u.maxHP, u.hp + math.floor(u.maxHP * 0.12)) end
				self:spawnDmgNumber(self.petState.pos, 0, false, "PET HEAL!", Color3.fromHex("#34D399"))
			elseif pDef.buffType == "Shield" then
				self.shieldHP += 120
				self:spawnDmgNumber(self.petState.pos, 0, false, "TOAD SHIELD!", Color3.fromHex("#38BDF8"))
			elseif pDef.buffType == "Magnet" then
				for _, pk in self.pickups do pk.magnetized = true end
				self:spawnDmgNumber(self.petState.pos, 0, false, "GEM MAGNET!", Color3.fromHex("#38BDF8"))
			elseif pDef.buffType == "Bomb" or pDef.buffType == "Crit" then
				local t = self:findTarget(self.squadPos, true)
				if t then
					self:spawnVFX(t.pos, 96, Color3.fromHex("#F97316"), 0.3, true)
					self:damageEnemy(t, 180 + self.wave * 35, true, 1, nil)
				end
			end
		end

		-- 4. Rebuild Spatial Hash & Update Enemies + Boss Telegraphs
		self.enemyHash:clear()
		local enemyFrame = math.floor(self.animClock * 5) % 2
		for id, e in self.enemies do
			local spd = e.def.speed * 13 * (e.slowTimer > 0 and 0.45 or 1.0)
			if e.slowTimer > 0 then e.slowTimer -= dt end
			local toSquad = self.squadPos - e.pos
			local dist = toSquad.Magnitude
			if dist > 4 then
				e.pos += (toSquad / dist) * spd * dt
			end

			-- Boss/Mini-Boss red telegraph attack
			if e.def.tier == "Boss" or e.def.tier == "MiniBoss" then
				e.telegraphTimer -= dt
				if e.telegraphTimer <= 0 then
					e.telegraphTimer = 5.2
					local tgFrame = self.telegraphPool:acquire()
					local rad = (e.def.tier == "Boss") and 115 or 85
					tgFrame.Size = UDim2.fromOffset(rad * 2, rad * 2)
					tgFrame.Visible = true
					table.insert(self.telegraphs, {
						frame = tgFrame,
						pos = self.squadPos,
						radius = rad,
						timer = 1.1,
						damage = e.def.damage * 1.8,
					})
				end
			end

			-- Contact damage against squad
			if dist < (e.def.radius + 26) and self.invulnTimer <= 0 then
				self.invulnTimer = 0.45
				local incoming = e.def.damage
				if self.shieldHP > 0 then
					local absorbed = math.min(self.shieldHP, incoming)
					self.shieldHP -= absorbed
					incoming -= absorbed
				end
				if incoming > 0 then
					local aliveCount = 0
					for _, u in self.heroes do
						u.hp = math.max(0, u.hp - incoming)
						if u.hp > 0 then aliveCount += 1 end
					end
					if aliveCount == 0 then
						-- Revive squad on wave reset (no hard game-over lock in persistent Roblox loop)
						self.callbacks.onToast("SQUAD REVIVED! Wave stabilized at W:" .. tostring(self.wave), Color3.fromHex("#F5C542"))
						for _, u in self.heroes do u.hp = u.maxHP end
						self.invulnTimer = 2.0
					end
				end
			end

			PixelArtEngine.ApplyToImageLabel(e.sprite, PixelArtEngine.GetEnemySheet(e.def.id), enemyFrame)
			self.enemyHash:insert(id, e.pos.X, e.pos.Y)
		end

		-- Update Boss Red Telegraphs
		for i = #self.telegraphs, 1, -1 do
			local tg = self.telegraphs[i]
			tg.timer -= dt
			if tg.timer <= 0 then
				self:spawnVFX(tg.pos, tg.radius * 2, Color3.fromHex("#EF4444"), 0.35, true)
				if (self.squadPos - tg.pos).Magnitude <= tg.radius and self.invulnTimer <= 0 then
					for _, u in self.heroes do u.hp = math.max(1, u.hp - tg.damage) end
					self.shakeTimer = 0.25
					self.shakeIntensity = 8
				end
				self.telegraphPool:release(tg.frame)
				table.remove(self.telegraphs, i)
			end
		end

		-- 5. Update Projectiles & Fast Spatial Hash Collisions
		for id, p in self.projectiles do
			p.ttl -= dt
			p.pos += p.vel * dt
			if p.ttl <= 0 then
				self.projPool:release(p.sprite)
				self.projectiles[id] = nil
				continue
			end

			self.enemyHash:queryRadius(p.pos.X, p.pos.Y, p.radius + 28, self.queryResult)
			for _, eid in self.queryResult do
				if not p.hitSet[eid] then
					local e = self.enemies[eid]
					if e and (e.pos - p.pos).Magnitude <= (p.radius + e.def.radius) then
						p.hitSet[eid] = true
						p.pierce -= 1
						local kb = p.vel.Magnitude > 1 and p.vel.Unit or Vector2.new(1, 0)
						self:damageEnemy(e, p.dmg, p.isCrit, p.slot, kb)
						if p.extra and p.extra.slow then e.slowTimer = p.extra.slow end
						if p.extra and p.extra.pull then e.pos = e.pos:Lerp(p.pos, 0.35) end
						if p.extra and p.extra.explodeRadius then
							self:spawnVFX(p.pos, p.extra.explodeRadius * 2, Color3.fromHex("#F97316"), 0.25, true)
						end
						if p.pierce <= 0 then
							self.projPool:release(p.sprite)
							self.projectiles[id] = nil
							break
						end
					end
				end
			end
		end

		-- 6. Update EXP Gems, Gold, Chests & Magnet Pickup
		local magnetRadius = 115 * (1 + ((self.upgradeState and self.upgradeState.squadBuffs.magnetBonus) or 0))
		local cherryPassive = (self.upgradeState and self.upgradeState.passives.SacredCharm) or 0
		magnetRadius *= (1 + cherryPassive * 0.2)

		for id, pk in self.pickups do
			local toSquad = self.squadPos - pk.pos
			local dist = toSquad.Magnitude
			if dist < magnetRadius and pk.kind ~= "Chest" then
				pk.magnetized = true
			end
			if pk.magnetized and dist > 6 then
				pk.pos += (toSquad / dist) * 420 * dt
			end
			if dist <= 26 then
				if pk.kind == "Gold" then
					self.goldEarned += pk.value
				elseif pk.kind == "Ore" then
					self.oreEarned += pk.value
				elseif pk.kind == "Egg" then
					self.eggsEarned += 1
					self:spawnDmgNumber(self.squadPos, 0, false, "+1 PET EGG!", Color3.fromHex("#A855F7"))
				elseif pk.kind == "Chest" then
					local cards = UpgradeSystem.GenerateChoices(self.upgradeState, self.profile and self.profile.equippedSquad or {}, 3)
					if #cards > 0 then
						if self.autoMode then
							local best = UpgradeSystem.PickBestAutoCard(cards)
							if best then self:applyUpgradeCard(best) end
							self:spawnDmgNumber(self.squadPos, 0, false, "CHEST: " .. best.title, Color3.fromHex("#F5C542"))
						else
							self.upgradePaused = true
							self.callbacks.onLevelUpChoices(cards, true)
						end
					end
				else
					self.matchEXP += pk.value
					if self.matchEXP >= self.matchEXPMax then
						self.matchEXP -= self.matchEXPMax
						self.matchLevel += 1
						self.matchEXPMax = math.floor(self.matchEXPMax * 1.28 + 25)
						local cards = UpgradeSystem.GenerateChoices(self.upgradeState, self.profile and self.profile.equippedSquad or {}, 3)
						if #cards > 0 then
							self.upgradePaused = true
							self.callbacks.onLevelUpChoices(cards, false)
						end
					end
				end
				self.pickupPool:release(pk.sprite)
				self.pickups[id] = nil
			end
		end

		-- 7. Update VFX, Damage Numbers & DPS Meter
		for i = #self.vfxList, 1, -1 do
			local v = self.vfxList[i]
			v.t += dt
			if v.t >= v.dur then
				self.vfxPool:release(v.frame)
				table.remove(self.vfxList, i)
			else
				local alpha = v.t / v.dur
				local sz = v.baseSize * (0.4 + alpha * 0.7)
				v.frame.Size = UDim2.fromOffset(sz, sz)
				v.frame.BackgroundTransparency = 0.45 + alpha * 0.55
			end
		end

		for i = #self.dmgList, 1, -1 do
			local d = self.dmgList[i]
			d.t += dt
			if d.t >= d.dur then
				self.dmgPool:release(d.label)
				table.remove(self.dmgList, i)
			else
				d.pos += Vector2.new(0, -34 * dt)
				local a = d.t / d.dur
				d.label.TextTransparency = a
				d.label.TextStrokeTransparency = a
			end
		end

		self.dpsTimer += rawDt
		if self.dpsTimer >= 0.5 then
			local total = 0
			local perSlot = {0, 0, 0, 0, 0}
			for s = 1, 5 do
				local sum = 0
				local arr = self.dpsWindow[s]
				if arr then
					for _, val in arr do sum += val end
					table.clear(arr)
				end
				perSlot[s] = math.floor(sum / self.dpsTimer)
				total += perSlot[s]
			end
			self.lastDPSReport = { perSlot = perSlot, total = total }
			self.dpsTimer = 0
		end

		-- 8. Render Screen Positions (World -> Screen Space around Arena Center + Shake)
		local shakeOffset = Vector2.zero
		if self.shakeTimer > 0 then
			self.shakeTimer -= rawDt
			shakeOffset = Vector2.new((math.random() - 0.5) * 2 * self.shakeIntensity, (math.random() - 0.5) * 2 * self.shakeIntensity)
		end

		local center = viewSize * 0.5 + shakeOffset
		local camOffset = self.squadPos

		-- Seamless Tile Scroll
		local tileOffX = -(camOffset.X % TILE_SIZE) - TILE_SIZE
		local tileOffY = -(camOffset.Y % TILE_SIZE) - TILE_SIZE
		local idx = 1
		for r = 0, ROWS - 1 do
			for c = 0, COLS - 1 do
				local t = self.tiles[idx]
				if t then
					t.Position = UDim2.fromOffset(tileOffX + c * TILE_SIZE, tileOffY + r * TILE_SIZE)
				end
				idx += 1
			end
		end

		local function worldToScreen(wp: Vector2): Vector2
			return center + (wp - camOffset)
		end

		for _, u in self.heroes do
			local sp = worldToScreen(u.pos)
			u.container.Position = UDim2.fromOffset(sp.X, sp.Y)
		end
		if self.petState.sprite then
			local pp = worldToScreen(self.petState.pos)
			self.petState.sprite.Position = UDim2.fromOffset(pp.X, pp.Y)
		end
		for _, e in self.enemies do
			local ep = worldToScreen(e.pos)
			e.frame.Position = UDim2.fromOffset(ep.X, ep.Y)
		end
		for _, tg in self.telegraphs do
			local tp = worldToScreen(tg.pos)
			tg.frame.Position = UDim2.fromOffset(tp.X, tp.Y)
		end
		for _, p in self.projectiles do
			local pp = worldToScreen(p.pos)
			p.sprite.Position = UDim2.fromOffset(pp.X, pp.Y)
		end
		for _, pk in self.pickups do
			local pp = worldToScreen(pk.pos)
			pk.sprite.Position = UDim2.fromOffset(pp.X, pp.Y)
		end
		for _, v in self.vfxList do
			local vp = worldToScreen(v.pos)
			v.frame.Position = UDim2.fromOffset(vp.X, vp.Y)
		end
		for _, d in self.dmgList do
			local dp = worldToScreen(d.pos)
			d.label.Position = UDim2.fromOffset(dp.X, dp.Y)
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		self:step(dt)
	end)

	return self
end

return SurvivorCombatEngine
