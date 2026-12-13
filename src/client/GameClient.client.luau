--!strict
-- GameClient.client.luau
-- Client entry point: binds IAS inputs, initializes 2D SurvivorCombatEngine, HUD, and all Modals

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local PixelArtEngine = require(ReplicatedStorage.Shared.Pixel.PixelArtEngine)
local AudioManager = require(script.Parent.Core.AudioManager)
local SurvivorCombatEngine = require(script.Parent.Core.SurvivorCombatEngine)
local HUDController = require(script.Parent.UI.HUDController)

local WelcomeBackModal = require(script.Parent.UI.Modals.WelcomeBackModal)
local PlayModal = require(script.Parent.UI.Modals.PlayModal)
local HeroesModal = require(script.Parent.UI.Modals.HeroesModal)
local BagModal = require(script.Parent.UI.Modals.BagModal)
local PetsModal = require(script.Parent.UI.Modals.PetsModal)
local SummonModal = require(script.Parent.UI.Modals.SummonModal)
local MoreModal = require(script.Parent.UI.Modals.MoreModal)
local ShopModal = require(script.Parent.UI.Modals.ShopModal)
local GuildModal = require(script.Parent.UI.Modals.GuildModal)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

-- Hide default Roblox TopBar clutter & default mobile TouchGui (we use our custom IAS thumbstick + Dash button)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	local UIS = game:GetService("UserInputService")
	UIS.ModalEnabled = true
end)

PixelArtEngine.Init()
AudioManager.Init()

-- Wait for IAS tree authored under ReplicatedStorage/Inputs
local inputsFolder = ReplicatedStorage:FindFirstChild("Inputs")
if not inputsFolder then
	-- Fallback creation if place was built purely from Rojo without studio IAS tree
	inputsFolder = Instance.new("Folder")
	inputsFolder.Name = "Inputs"
	local ctx = Instance.new("InputContext")
	ctx.Name = "GameplayContext"; ctx.Enabled = true; ctx.Priority = 1000; ctx.Sink = false; ctx.Parent = inputsFolder
	local mv = Instance.new("InputAction"); mv.Name = "MoveAction"; mv.Type = Enum.InputActionType.Direction2D; mv.Parent = ctx
	local wb = Instance.new("InputBinding"); wb.Name = "WASDBinding"; wb.Up = Enum.KeyCode.W; wb.Down = Enum.KeyCode.S; wb.Left = Enum.KeyCode.A; wb.Right = Enum.KeyCode.D; wb.Parent = mv
	local ab = Instance.new("InputBinding"); ab.Name = "ArrowsBinding"; ab.Up = Enum.KeyCode.Up; ab.Down = Enum.KeyCode.Down; ab.Left = Enum.KeyCode.Left; ab.Right = Enum.KeyCode.Right; ab.Parent = mv
	local gp = Instance.new("InputBinding"); gp.Name = "GamepadBinding"; gp.KeyCode = Enum.KeyCode.Thumbstick1; gp.Parent = mv
	local ts = Instance.new("InputBinding"); ts.Name = "TouchStick"; ts.Type = Enum.InputBindingType.Scriptable; ts.Parent = mv
	local da = Instance.new("InputAction"); da.Name = "DashAction"; da.Type = Enum.InputActionType.Bool; da.Parent = ctx
	local sb = Instance.new("InputBinding"); sb.Name = "SpaceBinding"; sb.KeyCode = Enum.KeyCode.Space; sb.Parent = da
	local sh = Instance.new("InputBinding"); sh.Name = "ShiftBinding"; sh.KeyCode = Enum.KeyCode.LeftShift; sh.Parent = da
	local tb = Instance.new("InputBinding"); tb.Name = "TouchButton"; tb.Parent = da
	inputsFolder.Parent = ReplicatedStorage
end
local gameplayCtx = inputsFolder:WaitForChild("GameplayContext") :: InputContext
local moveAction = gameplayCtx:WaitForChild("MoveAction") :: InputAction
local dashAction = gameplayCtx:WaitForChild("DashAction") :: InputAction
local touchStickBinding = moveAction:FindFirstChild("TouchStick") :: InputBinding?
local touchDashBinding = dashAction:FindFirstChild("TouchButton") :: InputBinding?

-- Root 2D ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AnimePixelSquadGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local snapshot: any = nil
local combatEngine: any = nil
local hud: any = nil
local modals: {[string]: any} = {}

local function closeAllModals(exceptKey: string?)
	for k, m in modals do
		if k ~= exceptKey and m.Hide then
			m.Hide()
		end
	end
end

-- Build Combat Engine
combatEngine = SurvivorCombatEngine.new(screenGui, moveAction, dashAction, {
	onCutIn = function(title, heroId, isBoss, accent)
		if hud then hud.PlayCutIn(title, heroId, isBoss, accent) end
	end,
	onLevelUpChoices = function(cards, isChest)
		if hud then hud.ShowUpgradeChoices(cards, isChest, combatEngine.autoMode) end
	end,
	onMatchReport = function(payload)
		Remotes.Event("ReportMatchProgress"):FireServer(payload)
	end,
	onToast = function(msg, col)
		if hud then hud.ShowToast(msg, col) end
	end,
})

-- Build Modals
modals.WELCOME = WelcomeBackModal.new(screenGui, function()
	Remotes.Event("ClaimIdleRewards"):FireServer()
end)

modals.PLAY = PlayModal.new(screenGui, function(stageId, modeId)
	combatEngine:startRun(stageId, modeId)
	Remotes.Event("ReportMatchProgress"):FireServer({ kills = 0, bosses = 0, wave = 1, survivalSeconds = 0, goldEarned = 0, oreEarned = 0, crestsEarned = 0, eggsEarned = 0, gemsEarned = 0, stageId = stageId, modeId = modeId, stageCleared = false })
end)

modals.HEROES = HeroesModal.new(screenGui, {
	equipSlot = function(slot, heroId) Remotes.Event("EquipSquadSlot"):FireServer(slot, heroId) end,
	applyPreset = function(idx, save) Remotes.Event("ApplyPreset"):FireServer(idx, save) end,
	upgradeHero = function(heroId, useScroll) Remotes.Event("UpgradeHero"):FireServer(heroId, useScroll) end,
	awakenHero = function(heroId) Remotes.Event("AwakenHero"):FireServer(heroId) end,
	rerollCrest = function(heroId)
		local res = Remotes.Func("PerformCrestReroll"):InvokeServer(heroId)
		if res and hud then hud.ShowToast(res.msg, res.ok and Color3.fromHex("#A855F7") or Color3.fromHex("#EF4444")) end
		return res
	end,
	equipGear = function(heroId, gearUid) Remotes.Event("EquipGear"):FireServer(heroId, gearUid) end,
	claimMilestone = function(count) Remotes.Event("ClaimIndexMilestone"):FireServer(count) end,
})

modals.PETS = PetsModal.new(screenGui, {
	hatchEggs = function(count)
		local res = Remotes.Func("PerformHatch"):InvokeServer(count)
		if res and not res.ok and hud then hud.ShowToast(res.err or "Failed", Color3.fromHex("#EF4444")) end
		return res
	end,
	equipPet = function(uid) Remotes.Event("EquipPet"):FireServer(uid) end,
	buyEgg = function(qty) Remotes.Event("PurchaseShopItem"):FireServer("BuyEgg", tostring(qty)) end,
	buySkin = function(skinId) Remotes.Event("PurchaseShopItem"):FireServer("Skin", skinId) end,
})

modals.BAG = BagModal.new(screenGui, {
	openPets = function()
		closeAllModals("PETS")
		modals.PETS.Show(snapshot.profile)
	end,
	openHeroes = function()
		closeAllModals("HEROES")
		modals.HEROES.Show(snapshot.profile)
	end,
	upgradeGear = function(uid) Remotes.Event("UpgradeGear"):FireServer(uid) end,
})

modals.SUMMON = SummonModal.new(screenGui, {
	summonPull = function(pullType)
		local res = Remotes.Func("PerformSummon"):InvokeServer(pullType)
		if res and not res.ok and hud then hud.ShowToast(res.err or "Summon failed", Color3.fromHex("#EF4444")) end
		return res
	end,
	setSetting = function(k, v) Remotes.Event("UpdateSettings"):FireServer(k, v) end,
})

modals.MORE = MoreModal.new(screenGui, {
	claimDaily = function() Remotes.Event("ClaimDailyReward"):FireServer() end,
	claimQuest = function(id) Remotes.Event("ClaimQuest"):FireServer(id) end,
	redeemCode = function(code) Remotes.Event("RedeemCode"):FireServer(code) end,
	setSetting = function(k, v) Remotes.Event("UpdateSettings"):FireServer(k, v) end,
	fetchLeaderboards = function(kind) return Remotes.Func("GetLeaderboards"):InvokeServer(kind) end,
})

modals.SHOP = ShopModal.new(screenGui, function(cat, itemId)
	Remotes.Event("PurchaseShopItem"):FireServer(cat, itemId)
end)

modals.GUILD = GuildModal.new(screenGui, function(action)
	Remotes.Event("GuildAction"):FireServer(action)
end)

-- Build Persistent HUD
hud = HUDController.new(screenGui, touchStickBinding, {
	onSidebar = function(key)
		if not snapshot then return end
		local target = modals[key]
		if target then
			local wasOpen = target.IsVisible()
			closeAllModals()
			if not wasOpen then
				if key == "MORE" then
					target.Show(snapshot.profile, snapshot.friendBoostPct or 0)
				else
					target.Show(snapshot.profile)
				end
			end
		end
	end,
	onTogglePause = function()
		combatEngine.paused = not combatEngine.paused
		return combatEngine.paused
	end,
	onCycleSpeed = function()
		local has3x = snapshot and snapshot.profile and snapshot.profile.gamepasses and snapshot.profile.gamepasses.speed_3x
		if combatEngine.speedMult == 1 then
			combatEngine.speedMult = 2
		elseif combatEngine.speedMult == 2 then
			combatEngine.speedMult = has3x and 3 or 1
		else
			combatEngine.speedMult = 1
		end
		return combatEngine.speedMult
	end,
	onToggleAuto = function()
		combatEngine.autoMode = not combatEngine.autoMode
		return combatEngine.autoMode
	end,
	onHeroCardTap = function(slot)
		combatEngine:triggerUltimate(slot)
	end,
	onSummonClick = function()
		if not snapshot then return end
		local wasOpen = modals.SUMMON.IsVisible()
		closeAllModals()
		if not wasOpen then
			modals.SUMMON.Show(snapshot.profile, snapshot.paidRandomRestricted == true)
		end
	end,
	onShopGemsClick = function()
		if not snapshot then return end
		closeAllModals()
		modals.SHOP.Show(snapshot.profile)
	end,
	onFriendsClick = function()
		if not snapshot then return end
		closeAllModals()
		modals.MORE.Show(snapshot.profile, snapshot.friendBoostPct or 0, "Friends")
	end,
	onPickUpgrade = function(card)
		combatEngine:applyUpgradeCard(card)
	end,
})

-- Bind runtime PlayerGui DashButton into IAS TouchButton binding
if touchDashBinding and hud.dashButton then
	touchDashBinding.UIButton = hud.dashButton
end

-- Wire IAS Ultimate hotkeys 1-5 and Pause P
for idx, keyName in { "Ult1", "Ult2", "Ult3", "Ult4", "Ult5" } do
	local act = gameplayCtx:FindFirstChild(keyName) :: InputAction?
	if act then
		act.Pressed:Connect(function()
			combatEngine:triggerUltimate(idx)
		end)
	end
end
local pauseAct = gameplayCtx:FindFirstChild("PauseAction") :: InputAction?
if pauseAct then
	pauseAct.Pressed:Connect(function()
		combatEngine.paused = not combatEngine.paused
	end)
end

-- Listen to server updates
local function applySnapshot(newSnap: any, meta: any?)
	snapshot = newSnap
	if not snapshot or not snapshot.profile then return end
	combatEngine:syncProfile(snapshot.profile)
	if snapshot.profile.settings then
		AudioManager.SetSettings(snapshot.profile.settings.sfx ~= false, snapshot.profile.settings.music ~= false)
	end
	if modals.HEROES then modals.HEROES.Update(snapshot.profile) end
	if modals.BAG then modals.BAG.Update(snapshot.profile) end
	if modals.PETS then modals.PETS.Update(snapshot.profile) end
	if modals.SUMMON then modals.SUMMON.Update(snapshot.profile, snapshot.paidRandomRestricted == true) end
	if modals.MORE then modals.MORE.Update(snapshot.profile, snapshot.friendBoostPct or 0) end
	if modals.SHOP then modals.SHOP.Update(snapshot.profile) end
	if modals.GUILD then modals.GUILD.Update(snapshot.profile) end
	if meta and meta.toast then
		hud.ShowToast(meta.toast, meta.ok and Color3.fromHex("#22C55E") or Color3.fromHex("#EF4444"))
	end
end

Remotes.Event("ProfileUpdated").OnClientEvent:Connect(applySnapshot)
Remotes.Event("ServerPlayersUpdated").OnClientEvent:Connect(function(list)
	hud.UpdateServerPlayers(list)
end)

-- Fetch initial server state
local initSnap = Remotes.Func("GetInitialState"):InvokeServer()
applySnapshot(initSnap, nil)
combatEngine:startRun(initSnap.profile.activeStageId or "lantern_temple", initSnap.profile.activeModeId or "INFINITE")

-- Show WELCOME BACK! Idle Rewards Popup on login if offline >= 60s
if initSnap.idlePreview and initSnap.idlePreview.cappedSeconds >= 60 and not initSnap.profile.pendingIdleCollected then
	modals.WELCOME.Show(initSnap.idlePreview, initSnap.profile.bestInfiniteWave or 1)
end

-- Periodic HUD refresh (10 Hz to avoid unnecessary text churn)
local hudAccum = 0
RunService.RenderStepped:Connect(function(dt)
	hudAccum += dt
	if hudAccum >= 0.1 then
		hudAccum = 0
		if snapshot then
			hud.Refresh(snapshot, combatEngine)
		end
	end
end)
