-- TileProcessor.server.lua
-- Oyuncunun geldiği alanın tipini belirleyip doğru aksiyon modülünü çağırır.
-- Döngüsel index hesaplama ve alan yönlendirme bu modülde yapılır.
-- ServerScriptService > TileProcessor (Script) olarak eklenecek.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoardData  = require(ReplicatedStorage.Modules.BoardData)

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents   = Remotes:WaitForChild("UIEvents")
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")

-- Diğer modüller
-- local JailManager    = require(script.Parent.JailManager)    -- Aşama 13

local BoardSetup       = require(script.Parent.BoardSetup)
local PieceManager     = require(script.Parent.PieceManager)
local PropertyManager  = require(script.Parent.PropertyManager)
local ChanceManager    = require(script.Parent.ChanceManager)
local GameConfig       = require(ReplicatedStorage.Modules.GameConfig)

-- =============================================
-- INDEX HESAPLAMA
-- =============================================

--- Döngüsel yolda oyuncunun yeni index'ini hesaplar.
-- @param currentIndex  number  Oyuncunun mevcut konumu
-- @param steps         number  Atılacak adım sayısı (zar toplamı)
-- @return              number  Yeni index
local function calcNewIndex(currentIndex, steps)
	return (currentIndex + steps) % BoardData.totalTiles
end

-- =============================================
-- ALAN TİPİNE GÖRE YÖNLENDİRME
-- =============================================

--- Oyuncunun geldiği alana göre uygun işlemi başlatır.
-- @param playerData  table   GameStarter.getPlayerData(userId)
-- @param player      Player  Roblox Player nesnesi
-- @param tileIndex   number  Varılan alan index'i
local function routeTile(playerData, player, tileIndex)
	local tile = BoardSetup.getTile(tileIndex)

	if not tile then
		warn(("[TileProcessor] Geçersiz tile index: %d"):format(tileIndex))
		return
	end

	local tileType = tile.tileType

	-- ---- BAŞLANGIÇ ----
	if tileType == "start" then
		-- Başlangıç noktasına uğramak için bonus para (opsiyonel, ileriki aşamada)
		print(("[TileProcessor] %s başlangıç alanına uğradı."):format(playerData.displayName))

	-- ---- ARSA ----
	elseif tileType == "property" then
		if tile.ownerId == nil then
			PropertyManager.offerBuy(player, playerData, tileIndex)
		elseif tile.ownerId == playerData.userId then
			-- Kendi arsasında → yükseltme teklifi sun
			PropertyManager.offerUpgrade(player, playerData, tileIndex)
		else
			PropertyManager.handleOwnedTile(player, playerData, tileIndex)
		end

	-- ---- FABRİKA ----
	elseif tileType == "factory" then
		if tile.ownerId == nil then
			PropertyManager.offerBuy(player, playerData, tileIndex)
		elseif tile.ownerId == playerData.userId then
			print(("[TileProcessor] %s kendi fabrikasına geldi: %s"):format(
				playerData.displayName, tile.name))
		else
			PropertyManager.handleOwnedTile(player, playerData, tileIndex)  -- canBuy=false fabrika için
		end

	-- ---- ŞANS KARTI ----
	elseif tileType == "chance" then
		ChanceManager.drawAndApply(playerData, player)

	-- ---- HAPİSHANE ZİYARETİ ----
	elseif tileType == "jail" then
		-- Sadece ziyaret, hapiste değil
		print(("[TileProcessor] %s hapishane ziyaretinde."):format(playerData.displayName))

	-- ---- HAPİSHANEYE GİT ----
	elseif tileType == "go_to_jail" then
		-- JailManager.sendToJail(playerData, player) -- Aşama 13'te
		playerData.currentIndex = BoardData.jailIndex
		playerData.isInJail     = true
		UpdateUI:FireAllClients("MoveToJail", { userId = playerData.userId, jailIndex = BoardData.jailIndex })

	-- ---- EVENT ----
	elseif tileType == "event" then
		-- Serbest Park vb. — şimdilik hiçbir şey yapma
		print(("[TileProcessor] %s event alanına geldi: %s"):format(
			playerData.displayName, tile.name))
	end
end

-- =============================================
-- PUBLIC API
-- =============================================

local TileProcessor = {}

--- Oyuncuyu zarı kadar ilerletir ve geldiği alana göre aksiyon başlatır.
-- @param playerData  table   Oyuncunun veri tablosu
-- @param player      Player  Roblox Player nesnesi
-- @param diceTotal   number  Zar toplamı
function TileProcessor.moveAndProcess(playerData, player, diceTotal)
	local startIndex  = playerData.currentIndex
	local targetIndex = calcNewIndex(startIndex, diceTotal)

	-- Adım adım hareket: sunucuda taşı taşı, clientlara animasyon komutu gönder
	for step = 1, diceTotal do
		local nextIndex = calcNewIndex(startIndex, step)
		-- Sunucu tarafında taşı fiziksel olarak taşı
		PieceManager.movePieceTo(playerData.userId, nextIndex, step)
		-- Client animasyonu için event gönder
		UpdateUI:FireAllClients("MoveStep", {
			userId    = playerData.userId,
			tileIndex = nextIndex,
		})
		task.wait(GameConfig.stepWaitTime)
	end

	-- Pozisyonu güncelle
	playerData.currentIndex = targetIndex

	-- Alana göre aksiyon başlat
	routeTile(playerData, player, targetIndex)
end

return TileProcessor
