-- TurnManager.server.lua
-- Oyuncu sırasını yönetir: kimin sırası, zar atma, tur geçişi.
-- Zar değeri hile önlemek için sunucu tarafında üretilir.
-- ServerScriptService > TurnManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig    = require(ReplicatedStorage.Modules.GameConfig)
local BoardData     = require(ReplicatedStorage.Modules.BoardData)

local Remotes       = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents    = Remotes:WaitForChild("GameEvents")
local UIEvents      = Remotes:WaitForChild("UIEvents")

local RollDice      = GameEvents:WaitForChild("RollDice")    -- RemoteEvent (client→server)
local JailAction    = GameEvents:WaitForChild("JailAction")  -- RemoteEvent (client→server)
local UpdateUI      = UIEvents:WaitForChild("UpdateUI")      -- RemoteEvent (server→client)

-- Diğer modüller
local BoardSetup       = require(script.Parent.BoardSetup)
local TileProcessor    = require(script.Parent.TileProcessor)
local PieceManager     = require(script.Parent.PieceManager)
local EconomyManager   = require(script.Parent.EconomyManager)

-- =============================================
-- İÇ DURUM
-- =============================================

local turnOrder      = {}    -- { [sıra numarası (1-N)] = userId }
local currentTurn    = 1     -- Şu anki sıra index'i (1 tabanlı)
local playerDataRef  = {}    -- { [userId] = playerData } — GameStarter'dan alınır
local isWaitingInput = false -- Sunucu bir client cevabı bekliyor mu

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

local function rollDice()
	local d1 = math.random(1, 6)
	local d2 = math.random(1, 6)
	return d1, d2, d1 + d2
end

local function getPlayerByUserId(userId)
	return Players:GetPlayerByUserId(userId)
end

-- Sıradaki oyuncuya geç (1-tabanlı döngüsel)
local function advanceTurn()
	currentTurn = (currentTurn % #turnOrder) + 1
end

-- Sırası gelen oyuncuya "Zar At" talimatı gönder
local function promptCurrentPlayer()
	local userId = turnOrder[currentTurn]
	local player = getPlayerByUserId(userId)
	if not player then
		-- Oyuncu ayrılmışsa sırayı geç
		advanceTurn()
		promptCurrentPlayer()
		return
	end

	local data = playerDataRef[userId]

	-- Hapiste mi?
	if data.isInJail then
		-- Hapishane seçeneklerini göster (JailManager aşamasına kadar stub)
		UpdateUI:FireClient(player, "ShowJailOptions", {
			bailCost = GameConfig.jailBailCost,
		})
		-- JailAction eventi bekleniyor (isWaitingInput = true)
		isWaitingInput = true
		return
	end

	-- Normal sıra: "Zar At" UI göster
	UpdateUI:FireClient(player, "UpdateTurn", {
		userId      = userId,
		displayName = data.displayName,
		isYourTurn  = true,
	})
	-- Diğer oyunculara kimin sırası olduğunu bildir
	UpdateUI:FireAllClients("UpdateTurn", {
		userId      = userId,
		displayName = data.displayName,
		isYourTurn  = false,
	})
	isWaitingInput = true
end

-- =============================================
-- ZAR ATMA (RemoteEvent: RollDice)
-- =============================================

RollDice.OnServerEvent:Connect(function(player)
	if not isWaitingInput then return end

	local userId = player.UserId

	-- Sırası gelen oyuncu mu?
	if turnOrder[currentTurn] ~= userId then
		return
	end

	local data = playerDataRef[userId]
	if not data or data.isInJail then return end

	isWaitingInput = false

	-- Sunucu tarafında zarları at
	local d1, d2, total = rollDice()

	-- Tüm oyunculara zar sonucunu bildir
	UpdateUI:FireAllClients("DiceRolled", {
		userId = userId,
		dice1  = d1,
		dice2  = d2,
		total  = total,
	})

	-- Animasyon süresini bekle, sonra hareketi işle
	task.wait(1.2)   -- Client'taki animasyon süresiyle senkronize (DiceClient'ta aynı değer)

	-- Taşı ilerlet ve alana göre aksiyon başlat (TileProcessor)
	TileProcessor.moveAndProcess(data, player, total)

	-- Tur işlemleri tamamlandıktan sonra sıradaki oyuncuya geç
	-- (TileProcessor bir popup açtıysa, onun kapanması için kısa bekle)
	task.wait(0.5)
	advanceTurn()
	promptCurrentPlayer()
end)

-- =============================================
-- HAPİSHANE AKSİYONU (RemoteEvent: JailAction)
-- Aşama 13 tamamlanana kadar stub olarak burada ele alınır.
-- =============================================

JailAction.OnServerEvent:Connect(function(player, action)
	local userId = player.UserId
	if turnOrder[currentTurn] ~= userId then return end

	local data = playerDataRef[userId]
	if not data or not data.isInJail then return end

	isWaitingInput = false

	if action == "pay" then
		-- Para ile çık
		EconomyManager.removeMoney(data, GameConfig.jailBailCost)
		data.isInJail = false

		-- Zar attır
		local d1, d2, total = rollDice()
		UpdateUI:FireAllClients("DiceRolled", { userId = userId, dice1 = d1, dice2 = d2, total = total })
		task.wait(1.2)
		TileProcessor.moveAndProcess(data, player, total)

	elseif action == "dice" then
		-- Zarla çık denemesi
		local d1, d2, total = rollDice()
		UpdateUI:FireAllClients("DiceRolled", { userId = userId, dice1 = d1, dice2 = d2, total = total })
		task.wait(1.2)

		if d1 == GameConfig.jailEscapeDiceValue or d2 == GameConfig.jailEscapeDiceValue then
			data.isInJail = false
			TileProcessor.moveAndProcess(data, player, total)
		else
			UpdateUI:FireClient(player, "JailEscapeFailed", {})
		end
	end

	task.wait(0.5)
	advanceTurn()
	promptCurrentPlayer()
end)

-- =============================================
-- PUBLIC API — GameStarter tarafından çağrılır
-- =============================================

local TurnManager = {}

--- Oyun başladığında TurnManager'ı başlat.
-- @param orderedPlayerData  table  { [userId] = PlayerData } (GameStarter'dan)
-- @param orderedUserIds     table  { number } sıralı userId listesi
function TurnManager.startTurns(orderedPlayerData, orderedUserIds)
	playerDataRef = orderedPlayerData
	turnOrder     = orderedUserIds
	currentTurn   = 1

	-- Taşları spawn et
	PieceManager.spawnAll(orderedPlayerData, orderedUserIds)

	-- Kısa bekleyip ilk oyuncuyu başlat
	task.wait(2)
	promptCurrentPlayer()
end

return TurnManager
