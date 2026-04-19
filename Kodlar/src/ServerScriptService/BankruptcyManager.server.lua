-- BankruptcyManager.server.lua
-- Oyuncuların iflas durumunu izler. Para < 0 olduğunda:
--   1. Satılabilir mülk değerlerinin toplamı borcu karşılıyorsa → zorunlu satış ekranı göster.
--   2. Karşılamıyorsa → iflas: mülkleri boşalt, oyuncuyu oyundan çıkar.
--   3. Aktif oyuncu sayısı 1'e düşerse → oyun biter (kazanan ilan edilir).
-- ServerScriptService > BankruptcyManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents   = Remotes:WaitForChild("UIEvents")
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")

local EconomyManager = require(script.Parent.EconomyManager)
local BoardSetup     = require(script.Parent.BoardSetup)
local GameStarter    = require(script.Parent.GameStarter)

-- =============================================
-- YARDIMCI
-- =============================================

--- Oyuncunun tüm mülklerinin toplam değerini döner.
local function getTotalPropertyValue(playerData)
	local total = 0
	for _, tileIndex in ipairs(playerData.ownedProperties) do
		local tile = BoardSetup.getTile(tileIndex)
		if tile then total = total + tile.cost end
	end
	for _, tileIndex in ipairs(playerData.ownedFactories) do
		local tile = BoardSetup.getTile(tileIndex)
		if tile then total = total + tile.cost end
	end
	return total
end

--- Tüm mülkleri boşalt (iflas), sahipliği kaldır.
local function clearAllProperties(playerData)
	for _, tileIndex in ipairs(playerData.ownedProperties) do
		local tile = BoardSetup.getTile(tileIndex)
		if tile then
			tile.cost         = tile.baseCost or tile.cost
			tile.upgradeCount = 0
		end
		BoardSetup.setOwner(tileIndex, nil)
	end
	for _, tileIndex in ipairs(playerData.ownedFactories) do
		BoardSetup.setOwner(tileIndex, nil)
	end
	playerData.ownedProperties = {}
	playerData.ownedFactories  = {}
end

--- Aktif oyuncu sayısını döner (para >= 0 ve oyunda olan).
local function countActivePlayers()
	local allData = GameStarter.getAllPlayerData()
	local count   = 0
	local lastData = nil
	for _, pd in pairs(allData) do
		if not pd.isBankrupt then
			count    = count + 1
			lastData = pd
		end
	end
	return count, lastData
end

-- =============================================
-- ZORUNLU SATIŞ (ForeSell)
-- =============================================

--- Oyuncuya hangi mülkleri satabileceğini gösterir.
local function forceSellRequest(playerData)
	local player = Players:GetPlayerByUserId(playerData.userId)
	if not player then return end

	local propertyList = {}
	for _, tileIndex in ipairs(playerData.ownedProperties) do
		local tile = BoardSetup.getTile(tileIndex)
		if tile then
			table.insert(propertyList, {
				tileIndex = tileIndex,
				tileName  = tile.name,
				sellValue = tile.cost,
			})
		end
	end
	for _, tileIndex in ipairs(playerData.ownedFactories) do
		local tile = BoardSetup.getTile(tileIndex)
		if tile then
			table.insert(propertyList, {
				tileIndex = tileIndex,
				tileName  = tile.name,
				sellValue = tile.cost,
				isFactory = true,
			})
		end
	end

	UpdateUI:FireClient(player, "ShowForceSell", {
		debt         = math.abs(playerData.money),
		propertyList = propertyList,
	})
end

-- =============================================
-- İFLAS YÖNETİMİ
-- =============================================

--- Oyuncuyu iflas ettir: mülkleri temizle, diğerlerine duyur, kazananı kontrol et.
local function handleBankruptcy(playerData)
	local player = Players:GetPlayerByUserId(playerData.userId)

	-- Mülkleri boşalt
	clearAllProperties(playerData)
	playerData.money     = 0
	playerData.isBankrupt = true

	-- Tüm clientlara bildir
	UpdateUI:FireAllClients("PlayerBankrupt", {
		userId      = playerData.userId,
		displayName = playerData.displayName,
	})

	-- Oyuncu ayrıldıysa (Players'da yoksa) sorun olmaz, devam et
	if player then
		UpdateUI:FireClient(player, "YouAreBankrupt", {
			displayName = playerData.displayName,
		})
	end

	print(("[BankruptcyManager] %s iflas etti!"):format(playerData.displayName))

	-- Kazanan kontrolü
	local remaining, winnerData = countActivePlayers()
	if remaining <= 1 and winnerData then
		UpdateUI:FireAllClients("GameOver", {
			winnerId   = winnerData.userId,
			winnerName = winnerData.displayName,
		})
		print(("[BankruptcyManager] Oyun bitti! Kazanan: %s"):format(winnerData.displayName))
	end
end

-- =============================================
-- PUBLIC API
-- =============================================

local BankruptcyManager = {}

--- Her para değişikliğinden sonra çağrılır.
--- Para >= 0 ise hiçbir şey yapma.
--- Para < 0 ise mülk değeri borcu karşılıyorsa → forceSellRequest.
--- Karşılamıyorsa → handleBankruptcy.
function BankruptcyManager.checkBankruptcy(playerData, player)
	if playerData.money >= 0 then return end
	if playerData.isBankrupt then return end

	local debt      = math.abs(playerData.money)
	local propValue = getTotalPropertyValue(playerData)

	if propValue >= debt then
		-- Oyuncu satarak kurtulabilir
		forceSellRequest(playerData)
	else
		-- Kurtarılamaz → iflas
		handleBankruptcy(playerData)
	end
end

return BankruptcyManager
