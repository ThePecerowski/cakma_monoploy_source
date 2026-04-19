-- EconomyManager.server.lua
-- Oyuncu para yönetimi: ekleme, çıkarma, transfer.
-- Para negatife düşebilir; oyun devam eder.
-- ServerScriptService > EconomyManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes  = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents = Remotes:WaitForChild("UIEvents")
local UpdateUI = UIEvents:WaitForChild("UpdateUI")

-- =============================================
-- YARDIMCI
-- =============================================

local function fireMoneyUpdate(playerData)
	local player = Players:GetPlayerByUserId(playerData.userId)
	if player then
		UpdateUI:FireClient(player, "MoneyUpdated", {
			userId = playerData.userId,
			money  = playerData.money,
		})
	end
	-- Tüm oyunculara da bildir (diğer oyuncuların para göstergesi için)
	UpdateUI:FireAllClients("MoneyUpdatedAll", {
		userId = playerData.userId,
		money  = playerData.money,
	})
end

-- =============================================
-- PUBLIC API
-- =============================================

local EconomyManager = {}

--- Oyuncuya para ekler.
-- @param playerData  table   GameStarter.getPlayerData(userId)
-- @param amount      number  Eklenecek miktar (pozitif)
function EconomyManager.addMoney(playerData, amount)
	playerData.money = playerData.money + amount
	fireMoneyUpdate(playerData)
	print(("[Economy] +%d TL → %s (toplam: %d)"):format(amount, playerData.displayName, playerData.money))
end

--- Oyuncudan para çıkarır. Para negatife inebilir.
-- @param playerData  table   GameStarter.getPlayerData(userId)
-- @param amount      number  Çıkarılacak miktar (pozitif)
function EconomyManager.removeMoney(playerData, amount)
	playerData.money = playerData.money - amount
	fireMoneyUpdate(playerData)
	print(("[Economy] -%d TL → %s (kalan: %d)"):format(amount, playerData.displayName, playerData.money))
end

--- Bir oyuncudan diğerine para transfer eder.
-- @param fromData  table  Ödeyen oyuncunun verisi
-- @param toData    table  Alan oyuncunun verisi
-- @param amount    number Transfer miktarı
function EconomyManager.transfer(fromData, toData, amount)
	EconomyManager.removeMoney(fromData, amount)
	EconomyManager.addMoney(toData, amount)
end

--- Bir oyuncudan tüm diğer oyunculara eşit miktarda para verir.
-- @param fromData      table    Ödeyen oyuncunun verisi
-- @param allPlayerData table    { [userId] = playerData } tüm oyuncular
-- @param amountEach    number   Her oyuncuya verilecek miktar
function EconomyManager.giveToAll(fromData, allPlayerData, amountEach)
	for userId, data in pairs(allPlayerData) do
		if userId ~= fromData.userId then
			EconomyManager.transfer(fromData, data, amountEach)
		end
	end
end

--- Tüm diğer oyunculardan eşit miktarda para alır.
-- @param toData        table    Alan oyuncunun verisi
-- @param allPlayerData table    { [userId] = playerData } tüm oyuncular
-- @param amountEach    number   Her oyuncudan alınacak miktar
function EconomyManager.takeFromAll(toData, allPlayerData, amountEach)
	for userId, data in pairs(allPlayerData) do
		if userId ~= toData.userId then
			EconomyManager.transfer(data, toData, amountEach)
		end
	end
end

--- Oyuncunun toplam parasının belirli bir yüzdesini diğer oyunculara
--- rastgele dağıtır (şans kartı için).
-- @param fromData      table   Dağıtan oyuncunun verisi
-- @param allPlayerData table   { [userId] = playerData }
-- @param pct           number  0.5 = %50
function EconomyManager.distributePercent(fromData, allPlayerData, pct)
	local others = {}
	for userId, data in pairs(allPlayerData) do
		if userId ~= fromData.userId then
			table.insert(others, data)
		end
	end
	if #others == 0 then return end

	local totalToGive = math.floor(math.abs(fromData.money) * pct)
	local remaining   = totalToGive

	for i, otherData in ipairs(others) do
		local share
		if i == #others then
			share = remaining
		else
			share = math.random(0, remaining)
		end
		EconomyManager.transfer(fromData, otherData, share)
		remaining = remaining - share
	end
end

--- Oyuncunun parası yeterli mi? (Bilgi amaçlı — negatif bakiye mümkün)
function EconomyManager.canAfford(playerData, amount)
	return playerData.money >= amount
end

return EconomyManager
