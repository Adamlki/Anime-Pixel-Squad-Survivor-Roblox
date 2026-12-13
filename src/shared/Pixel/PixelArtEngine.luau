--!strict
-- PixelArtEngine.luau
-- Procedural 16-bit/32-bit Chibi Pixel Art Sprite Sheet & Tile Generator
-- Uses EditableImage when Security API is enabled, and falls back seamlessly to zero-allocation RLE Pixel Frames in Studio/unpublished places!

local AssetService = game:GetService("AssetService")

local HeroConfig = require(script.Parent.Parent.Config.HeroConfig)
local PetConfig = require(script.Parent.Parent.Config.PetConfig)
local EnemyConfig = require(script.Parent.Parent.Config.EnemyConfig)
local StageConfig = require(script.Parent.Parent.Config.StageConfig)

local PixelArtEngine = {}

local OUTLINE = Color3.fromHex("#120B22")
local WHITE = Color3.fromHex("#FFFFFF")
local GOLD = Color3.fromHex("#F5C542")
local PINK = Color3.fromHex("#EC4899")
local CYAN = Color3.fromHex("#38BDF8")
local CRIMSON = Color3.fromHex("#EF4444")
local EMERALD = Color3.fromHex("#22C55E")
local PURPLE = Color3.fromHex("#A855F7")

export type RLESpan = {
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	alpha: number,
}

export type SpriteSheet = {
	key: string,
	hasEditable: boolean,
	content: Content,
	frameWidth: number,
	frameHeight: number,
	frameCount: number,
	rleFrames: {{RLESpan}},
}

local cache: {[string]: SpriteSheet} = {}
local initialized = false
local editableSupported: boolean? = nil

local function checkEditableSupport(): boolean
	if editableSupported ~= nil then return editableSupported end
	local ok, ed = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(2, 2) })
	end)
	if ok and ed then
		local ok2 = pcall(function()
			local b = buffer.create(16)
			ed:WritePixelsBuffer(Vector2.zero, Vector2.new(2, 2), b)
		end)
		pcall(function() ed:Destroy() end)
		editableSupported = ok2
		return ok2
	end
	editableSupported = false
	return false
end

local function shade(c: Color3, factor: number): Color3
	return Color3.new(
		math.clamp(c.R * factor, 0, 1),
		math.clamp(c.G * factor, 0, 1),
		math.clamp(c.B * factor, 0, 1)
	)
end

local function createCanvas(w: number, h: number)
	local grid = table.create(w * h, false :: any)
	local self = {}

	function self.set(x: number, y: number, color: Color3, alpha: number?)
		local ix = math.floor(x)
		local iy = math.floor(y)
		if ix < 0 or ix >= w or iy < 0 or iy >= h then return end
		grid[iy * w + ix + 1] = { color = color, a = alpha or 255 }
	end

	function self.rect(x: number, y: number, rw: number, rh: number, color: Color3, alpha: number?)
		for dy = 0, rh - 1 do
			for dx = 0, rw - 1 do
				self.set(x + dx, y + dy, color, alpha)
			end
		end
	end

	function self.circle(cx: number, cy: number, r: number, color: Color3, alpha: number?)
		local r2 = r * r
		for y = math.floor(cy - r), math.ceil(cy + r) do
			for x = math.floor(cx - r), math.ceil(cx + r) do
				local dx = x - cx
				local dy = y - cy
				if dx * dx + dy * dy <= r2 then
					self.set(x, y, color, alpha)
				end
			end
		end
	end

	function self.applyOutline(outlineColor: Color3?)
		local oc = outlineColor or OUTLINE
		local toOutline = {}
		local dirs = { {1, 0}, {-1, 0}, {0, 1}, {0, -1} }
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local idx = y * w + x + 1
				if not grid[idx] then
					for _, d in dirs do
						local nx, ny = x + d[1], y + d[2]
						if nx >= 0 and nx < w and ny >= 0 and ny < h then
							local n = grid[ny * w + nx + 1]
							if n and n.a >= 200 then
								table.insert(toOutline, idx)
								break
							end
						end
					end
				end
			end
		end
		for _, idx in toOutline do
			grid[idx] = { color = oc, a = 255 }
		end
	end

	function self.extractRLE(): {RLESpan}
		local spans: {RLESpan} = {}
		for y = 0, h - 1 do
			local x = 0
			while x < w do
				local px = grid[y * w + x + 1]
				if px then
					local runEnd = x + 1
					while runEnd < w do
						local nxt = grid[y * w + runEnd + 1]
						if nxt and nxt.color == px.color and nxt.a == px.a then
							runEnd += 1
						else
							break
						end
					end
					table.insert(spans, {
						x = x,
						y = y,
						w = runEnd - x,
						h = 1,
						color = px.color,
						alpha = px.a,
					})
					x = runEnd
				else
					x += 1
				end
			end
		end
		return spans
	end

	function self.blitToBuffer(buf: buffer, sheetW: number, offsetX: number, offsetY: number)
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local px = grid[y * w + x + 1]
				if px then
					local bi = ((offsetY + y) * sheetW + (offsetX + x)) * 4
					buffer.writeu8(buf, bi, math.floor(px.color.R * 255 + 0.5))
					buffer.writeu8(buf, bi + 1, math.floor(px.color.G * 255 + 0.5))
					buffer.writeu8(buf, bi + 2, math.floor(px.color.B * 255 + 0.5))
					buffer.writeu8(buf, bi + 3, px.a)
				end
			end
		end
	end

	return self
end

local function finalizeSheet(key: string, fw: number, fh: number, count: number, drawFrameFn: (canvas: any, frameIdx: number) -> (), skipOutline: boolean?): SpriteSheet
	if cache[key] then return cache[key] end
	local useEditable = checkEditableSupport()
	local rleFrames: {{RLESpan}} = {}
	local sheetW, sheetH = fw * count, fh
	local buf = useEditable and buffer.create(sheetW * sheetH * 4) or nil

	for f = 0, count - 1 do
		local c = createCanvas(fw, fh)
		drawFrameFn(c, f)
		if not skipOutline then
			c.applyOutline(OUTLINE)
		end
		table.insert(rleFrames, c.extractRLE())
		if buf then
			c.blitToBuffer(buf, sheetW, f * fw, 0)
		end
	end

	if useEditable and buf then
		local ok, editable = pcall(function()
			return AssetService:CreateEditableImage({ Size = Vector2.new(sheetW, sheetH) })
		end)
		if ok and editable then
			local wOk = pcall(function()
				editable:WritePixelsBuffer(Vector2.zero, Vector2.new(sheetW, sheetH), buf)
			end)
			if wOk then
				local sheet: SpriteSheet = {
					key = key,
					hasEditable = true,
					content = Content.fromObject(editable),
					frameWidth = fw,
					frameHeight = fh,
					frameCount = count,
					rleFrames = rleFrames,
				}
				cache[key] = sheet
				return sheet
			end
		end
	end

	local fallback: SpriteSheet = {
		key = key,
		hasEditable = false,
		content = Content.none,
		frameWidth = fw,
		frameHeight = fh,
		frameCount = count,
		rleFrames = rleFrames,
	}
	cache[key] = fallback
	return fallback
end

local function drawChibiHeroFrame(c: any, hero: HeroConfig.HeroDef, awakened: boolean, frameIdx: number)
	local bob = (frameIdx == 1 or frameIdx == 3) and -1 or 0
	local step = (frameIdx == 1) and -1 or ((frameIdx == 3) and 1 or 0)
	local atkSwing = (frameIdx == 3) and 2 or 0

	local bodyCol = awakened and shade(hero.secondaryColor, 1.05) or hero.primaryColor
	local trimCol = awakened and hero.awakenedAccent or hero.secondaryColor
	local hairCol = (awakened and hero.id == "straw_brawler") and WHITE or hero.hairColor
	local eyeCol = awakened and hero.awakenedAccent or hero.accentColor

	if awakened then
		local aura = hero.awakenedAccent
		c.set(4, 10 + bob, aura, 180); c.set(19, 10 + bob, aura, 180)
		c.set(5, 5 + bob, aura, 150); c.set(18, 5 + bob, aura, 150)
		if frameIdx % 2 == 0 then c.set(3, 14, aura, 160); c.set(20, 14, aura, 160) else c.set(4, 16, aura, 160); c.set(19, 16, aura, 160) end
	end

	c.rect(8 + step, 19, 3, 3, shade(bodyCol, 0.7))
	c.rect(13 - step, 19, 3, 3, shade(bodyCol, 0.7))
	c.rect(8, 13 + bob, 8, 6, bodyCol)
	c.rect(10, 13 + bob, 4, 6, trimCol)
	c.rect(6, 14 + bob, 2, 4, hero.skinColor)
	c.rect(16, 14 + bob - (atkSwing > 0 and 1 or 0), 2, 4, hero.skinColor)
	c.rect(7, 5 + bob, 10, 8, hero.skinColor)
	c.rect(7, 11 + bob, 10, 2, shade(hero.skinColor, 0.92))

	c.rect(8, 9 + bob, 2, 2, eyeCol); c.set(8, 9 + bob, WHITE)
	c.rect(14, 9 + bob, 2, 2, eyeCol); c.set(14, 9 + bob, WHITE)

	if hero.id == "boar_swordsman" then
		c.rect(6, 4 + bob, 12, 6, Color3.fromHex("#64748B"))
		c.rect(10, 8 + bob, 4, 3, Color3.fromHex("#F472B6"))
		c.set(11, 9 + bob, OUTLINE); c.set(12, 9 + bob, OUTLINE)
		c.rect(7, 7 + bob, 2, 2, CYAN); c.rect(15, 7 + bob, 2, 2, CYAN)
	elseif hero.id == "straw_brawler" then
		c.rect(5, 4 + bob, 14, 2, GOLD); c.rect(7, 2 + bob, 10, 2, GOLD)
		c.rect(7, 4 + bob, 10, 1, Color3.fromHex("#DC2626")); c.rect(7, 6 + bob, 10, 2, hairCol)
	elseif hero.id == "tide_witch" then
		c.rect(5, 5 + bob, 14, 2, Color3.fromHex("#1E3A8A"))
		c.rect(8, 2 + bob, 8, 3, Color3.fromHex("#1D4ED8"))
		c.rect(10, 1 + bob, 4, 1, CYAN); c.rect(7, 6 + bob, 10, 2, hairCol)
	elseif hero.id == "goggle_slinger" then
		c.rect(7, 3 + bob, 10, 4, hairCol)
		c.rect(8, 5 + bob, 3, 2, CYAN); c.rect(13, 5 + bob, 3, 2, CYAN)
	else
		c.rect(6, 3 + bob, 12, 4, hairCol)
		c.rect(7, 2 + bob, 3, 2, shade(hairCol, 1.15))
		c.rect(12, 2 + bob, 4, 2, shade(hairCol, 1.1))
		c.rect(6, 6 + bob, 2, 4, hairCol); c.rect(16, 6 + bob, 2, 4, hairCol)
		if hero.id == "cursed_sorcerer" then
			if not awakened then c.rect(7, 8 + bob, 10, 3, Color3.fromHex("#0F172A"))
			else c.rect(8, 9 + bob, 2, 2, CYAN); c.rect(14, 9 + bob, 2, 2, CYAN) end
		end
	end

	local wx, wy = 18, 11 + bob - atkSwing
	if hero.weaponType == "Katana" then c.rect(wx, wy - 4, 2, 9, awakened and CRIMSON or WHITE); c.rect(wx - 1, wy + 3, 4, 1, GOLD)
	elseif hero.weaponType == "DualBlade" then c.rect(wx, wy - 2, 2, 7, Color3.fromHex("#CBD5E1")); c.rect(4, wy - 1, 2, 7, Color3.fromHex("#CBD5E1"))
	elseif hero.weaponType == "Fist" then c.rect(wx, wy + 1, 3, 3, awakened and WHITE or Color3.fromHex("#FACC15"))
	elseif hero.weaponType == "FireLeg" then c.rect(14, 18, 4, 3, Color3.fromHex("#F97316")); c.set(17, 17, Color3.fromHex("#FEF08A"))
	elseif hero.weaponType == "Staff" then c.rect(wx, wy - 3, 1, 10, Color3.fromHex("#92400E")); c.rect(wx - 1, wy - 5, 3, 3, CYAN)
	elseif hero.weaponType == "Kunai" then c.rect(wx, wy, 3, 2, GOLD); c.set(wx + 2, wy, CYAN)
	elseif hero.weaponType == "Orb" then c.circle(wx + 1, wy + 1, 2.2, awakened and PINK or PURPLE); c.set(wx + 1, wy + 1, WHITE)
	elseif hero.weaponType == "Slingshot" then c.rect(wx, wy, 2, 5, Color3.fromHex("#B45309")); c.set(wx + 1, wy - 1, GOLD)
	elseif hero.weaponType == "Bow" then c.rect(wx, wy - 4, 2, 9, CYAN); c.set(wx + 1, wy, WHITE)
	elseif hero.weaponType == "Wand" then c.rect(wx, wy - 2, 1, 8, Color3.fromHex("#F472B6")); c.rect(wx - 1, wy - 4, 3, 3, EMERALD) end
end

local function drawPetFrame(c: any, pet: PetConfig.PetDef, shiny: boolean, frameIdx: number)
	local bob = (frameIdx % 2 == 1) and -1 or 0
	local body = shiny and pet.shinyColor or pet.primaryColor
	local acc = shiny and WHITE or pet.accentColor
	if shiny then c.set(3, 5 + bob, GOLD); c.set(19, 4 + bob, GOLD); if frameIdx % 2 == 0 then c.set(12, 2, WHITE) end end
	if pet.id == "sky_cat" or pet.id == "sage_cat" then
		c.rect(6, 5 + bob, 3, 3, body); c.rect(15, 5 + bob, 3, 3, body)
		c.rect(6, 8 + bob, 12, 10, body); c.rect(8, 13 + bob, 8, 5, acc)
		c.rect(8, 10 + bob, 2, 2, OUTLINE); c.rect(14, 10 + bob, 2, 2, OUTLINE); c.set(8, 10 + bob, WHITE); c.set(14, 10 + bob, WHITE)
		if pet.id == "sky_cat" then c.rect(3, 12 + bob, 3, 3, WHITE); c.rect(18, 12 + bob, 3, 3, WHITE) else c.rect(6, 8 + bob, 12, 2, GOLD) end
	elseif pet.id == "ember_fox" then
		c.rect(6, 5 + bob, 3, 3, body); c.rect(15, 5 + bob, 3, 3, body); c.rect(6, 8 + bob, 12, 9, body); c.rect(9, 13 + bob, 6, 4, acc)
		c.rect(8, 10 + bob, 2, 2, OUTLINE); c.rect(14, 10 + bob, 2, 2, OUTLINE); c.rect(18, 10 + bob, 3, 5, acc)
	elseif pet.id == "boss_toad" then
		c.rect(5, 9 + bob, 14, 10, body); c.rect(7, 14 + bob, 10, 5, acc); c.rect(7, 7 + bob, 3, 3, GOLD); c.rect(14, 7 + bob, 3, 3, GOLD)
		c.set(8, 8 + bob, OUTLINE); c.set(15, 8 + bob, OUTLINE); c.rect(9, 5 + bob, 6, 2, GOLD)
	else
		c.rect(7, 7 + bob, 10, 11, body); c.rect(5, 4 + bob, 2, 4, acc); c.rect(17, 4 + bob, 2, 4, acc)
		c.rect(3, 10 + bob, 4, 5, shade(body, 0.8)); c.rect(17, 10 + bob, 4, 5, shade(body, 0.8))
		c.rect(9, 10 + bob, 2, 2, acc); c.rect(13, 10 + bob, 2, 2, acc)
	end
end

local function drawEnemyFrame(c: any, enemy: EnemyConfig.EnemyDef, frameIdx: number)
	local bob = (frameIdx % 2 == 1) and -1 or 0
	local body, dark, eye = enemy.bodyColor, shade(enemy.bodyColor, 0.7), enemy.eyeColor
	if enemy.tier == "Boss" or enemy.tier == "MiniBoss" then
		c.rect(5, 4 + bob, 14, 14, body); c.rect(7, 12 + bob, 10, 7, dark)
		c.rect(4, 2 + bob, 3, 4, GOLD); c.rect(17, 2 + bob, 3, 4, GOLD)
		c.rect(7, 8 + bob, 3, 2, eye); c.rect(14, 8 + bob, 3, 2, eye); c.set(8, 8 + bob, WHITE); c.set(15, 8 + bob, WHITE)
		c.rect(3, 10 + bob, 3, 5, shade(GOLD, 0.85)); c.rect(18, 10 + bob, 3, 5, shade(GOLD, 0.85))
		c.rect(6, 18, 4, 3, dark); c.rect(14, 18, 4, 3, dark)
	elseif enemy.id == "cursed_skull" then
		c.circle(12, 11 + bob, 6, body); c.rect(9, 15 + bob, 6, 3, dark); c.rect(8, 9 + bob, 3, 3, eye); c.rect(13, 9 + bob, 3, 3, eye)
		c.set(10, 16 + bob, WHITE); c.set(12, 16 + bob, WHITE); c.set(14, 16 + bob, WHITE)
	else
		c.rect(7, 6 + bob, 10, 11, body); c.rect(8, 14 + bob, 8, 4, dark); c.rect(8, 9 + bob, 2, 2, eye); c.rect(14, 9 + bob, 2, 2, eye)
		c.rect(7, 18, 3, 3, dark); c.rect(14, 18, 3, 3, dark)
		if enemy.id == "slime_goblin" then c.rect(7, 4 + bob, 2, 2, eye); c.rect(15, 4 + bob, 2, 2, eye)
		elseif enemy.id == "pirate_bruiser" then c.rect(6, 5 + bob, 12, 3, CRIMSON) end
	end
end

function PixelArtEngine.Init()
	if initialized then return end
	initialized = true
	for _, hero in HeroConfig.Heroes do
		finalizeSheet("hero_" .. hero.id .. "_base", 24, 24, 4, function(c, f) drawChibiHeroFrame(c, hero, false, f) end)
		finalizeSheet("hero_" .. hero.id .. "_awakened", 24, 24, 4, function(c, f) drawChibiHeroFrame(c, hero, true, f) end)
	end
	for _, pet in PetConfig.Pets do
		finalizeSheet("pet_" .. pet.id .. "_normal", 24, 24, 2, function(c, f) drawPetFrame(c, pet, false, f) end)
		finalizeSheet("pet_" .. pet.id .. "_shiny", 24, 24, 2, function(c, f) drawPetFrame(c, pet, true, f) end)
	end
	for _, enemy in EnemyConfig.Enemies do
		finalizeSheet("enemy_" .. enemy.id, 24, 24, 2, function(c, f) drawEnemyFrame(c, enemy, f) end)
	end
	local function makeGem(key: string, col: Color3)
		finalizeSheet(key, 16, 16, 1, function(c) c.rect(6, 3, 4, 10, col); c.rect(4, 5, 8, 6, col); c.rect(6, 5, 2, 3, WHITE) end)
	end
	makeGem("pickup_exp_blue", CYAN); makeGem("pickup_exp_green", EMERALD); makeGem("pickup_exp_gold", GOLD)
	makeGem("icon_paid_gem", PINK); makeGem("icon_free_gem", CYAN)
	finalizeSheet("pickup_gold", 16, 16, 1, function(c) c.circle(8, 8, 5, GOLD); c.rect(7, 5, 2, 6, shade(GOLD, 0.7)); c.set(6, 5, WHITE) end)
	finalizeSheet("pickup_ore", 16, 16, 1, function(c) c.rect(4, 5, 8, 7, Color3.fromHex("#64748B")); c.rect(6, 4, 4, 5, CYAN); c.set(7, 5, WHITE) end)
	finalizeSheet("pickup_chest", 16, 16, 1, function(c) c.rect(3, 5, 10, 8, Color3.fromHex("#B45309")); c.rect(3, 5, 10, 2, GOLD); c.rect(3, 8, 10, 2, GOLD); c.rect(7, 8, 2, 3, WHITE) end)
	finalizeSheet("pickup_egg", 16, 16, 1, function(c) c.rect(5, 3, 6, 10, Color3.fromHex("#FEF3C7")); c.rect(4, 5, 8, 7, Color3.fromHex("#FEF3C7")); c.rect(5, 6, 2, 2, PURPLE); c.rect(9, 9, 2, 2, CYAN); c.set(6, 4, WHITE) end)
	finalizeSheet("proj_slash", 16, 16, 1, function(c) c.rect(4, 3, 8, 2, CRIMSON); c.rect(9, 5, 4, 6, CRIMSON); c.rect(4, 11, 8, 2, WHITE) end)
	finalizeSheet("proj_fire", 16, 16, 1, function(c) c.circle(8, 8, 4.5, Color3.fromHex("#F97316")); c.circle(8, 8, 2.5, Color3.fromHex("#FEF08A")) end)
	finalizeSheet("proj_water", 16, 16, 1, function(c) c.circle(8, 8, 4.5, CYAN); c.rect(6, 6, 3, 2, WHITE) end)
	finalizeSheet("proj_lightning", 16, 16, 1, function(c) c.rect(8, 2, 3, 5, GOLD); c.rect(5, 6, 5, 3, GOLD); c.rect(6, 9, 3, 5, WHITE) end)
	finalizeSheet("proj_void", 16, 16, 1, function(c) c.circle(8, 8, 5, PURPLE); c.circle(8, 8, 2.2, OUTLINE); c.set(6, 6, PINK) end)
	finalizeSheet("proj_arrow", 16, 16, 1, function(c) c.rect(2, 7, 10, 2, CYAN); c.rect(10, 5, 3, 6, WHITE) end)
	finalizeSheet("proj_pellet", 16, 16, 1, function(c) c.circle(8, 8, 3, GOLD); c.set(7, 7, WHITE) end)
	finalizeSheet("proj_petal", 16, 16, 1, function(c) c.rect(5, 5, 6, 6, PINK); c.set(7, 7, WHITE) end)

	for _, stage in StageConfig.Stages do
		finalizeSheet("tile_" .. stage.id, 16, 16, 1, function(c)
			c.rect(0, 0, 16, 16, stage.floorBase)
			c.rect(0, 0, 16, 1, stage.gridLine)
			c.rect(0, 0, 1, 16, stage.gridLine)
			c.rect(2, 2, 5, 5, stage.floorAccent, 140)
			c.rect(9, 9, 5, 5, stage.floorAccent, 140)
			c.set(12, 3, stage.propColor, 180)
			c.set(4, 12, stage.ambientTint, 180)
		end, true)
	end
end

function PixelArtEngine.GetHeroSheet(heroId: string, awakened: boolean?): SpriteSheet
	PixelArtEngine.Init()
	return cache["hero_" .. heroId .. (awakened and "_awakened" or "_base")] or cache["hero_orange_reaper_base"]
end

function PixelArtEngine.GetPetSheet(petId: string, shiny: boolean?): SpriteSheet
	PixelArtEngine.Init()
	return cache["pet_" .. petId .. (shiny and "_shiny" or "_normal")] or cache["pet_sky_cat_normal"]
end

function PixelArtEngine.GetEnemySheet(enemyId: string): SpriteSheet
	PixelArtEngine.Init()
	return cache["enemy_" .. enemyId] or cache["enemy_slime_goblin"]
end

function PixelArtEngine.GetSheet(key: string): SpriteSheet?
	PixelArtEngine.Init()
	return cache[key]
end

function PixelArtEngine.ApplyToImageLabel(label: ImageLabel | ImageButton, sheet: SpriteSheet?, frameIdx: number?)
	if not sheet then return end
	local f = (frameIdx or 0) % math.max(1, sheet.frameCount)

	if sheet.hasEditable then
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ImageContent = sheet.content
		label.ImageRectSize = Vector2.new(sheet.frameWidth, sheet.frameHeight)
		label.ImageRectOffset = Vector2.new(f * sheet.frameWidth, 0)
		local old = label:FindFirstChild("PixelFallback")
		if old then old:Destroy() end
		return
	end

	label.ImageContent = Content.none
	label.Image = ""
	local tint = label.ImageColor3
	local container = label:FindFirstChild("PixelFallback") :: Frame?
	local existingKey = label:GetAttribute("PixelKey")
	local existingTint = label:GetAttribute("PixelTint")

	if not container or existingKey ~= sheet.key or existingTint ~= tint then
		if container then container:Destroy() end
		container = Instance.new("Frame")
		container.Name = "PixelFallback"
		container.Size = UDim2.fromScale(1, 1)
		container.BackgroundTransparency = 1
		container.ZIndex = label.ZIndex
		container.Parent = label

		local fw, fh = sheet.frameWidth, sheet.frameHeight
		local isDarkSilhouette = (tint.R < 0.25 and tint.G < 0.25 and tint.B < 0.25)

		for fi = 0, sheet.frameCount - 1 do
			local fFrame = Instance.new("Frame")
			fFrame.Name = "F" .. tostring(fi)
			fFrame.Size = UDim2.fromScale(1, 1)
			fFrame.BackgroundTransparency = 1
			fFrame.Visible = (fi == f)
			fFrame.ZIndex = label.ZIndex
			fFrame.Parent = container

			local spans = sheet.rleFrames[fi + 1] or {}
			for _, sp in spans do
				local px = Instance.new("Frame")
				px.BorderSizePixel = 0
				px.Position = UDim2.fromScale(sp.x / fw, sp.y / fh)
				px.Size = UDim2.fromScale(sp.w / fw, sp.h / fh)
				px.BackgroundColor3 = isDarkSilhouette and tint or sp.color
				px.BackgroundTransparency = 1 - (sp.alpha / 255)
				px.ZIndex = label.ZIndex
				px.Parent = fFrame
			end
		end
		label:SetAttribute("PixelKey", sheet.key)
		label:SetAttribute("PixelTint", tint)
		label:SetAttribute("PixelFrame", f)
	else
		local prevF = label:GetAttribute("PixelFrame")
		if prevF ~= f then
			local prevNode = container:FindFirstChild("F" .. tostring(prevF)) :: Frame?
			local curNode = container:FindFirstChild("F" .. tostring(f)) :: Frame?
			if prevNode then prevNode.Visible = false end
			if curNode then curNode.Visible = true end
			label:SetAttribute("PixelFrame", f)
		end
	end
end

return PixelArtEngine
