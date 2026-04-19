-- PropertyManager.server.lua
-- Arsa satın alma, kira ödeme ve el değiştirme işlemlerini yönetir.
-- Fabrika kurallarını da içerir: fabrikalar el değiştirmez (RemoteEvent ile gelen
-- BuyFromOwner isteğinde fabrikaya izin verilmez).
-- ServerScriptService > PropertyManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local BuyProperty   = GameEvents:WaitForChild("BuyProperty")
local BuyFromOwner  = GameEvents:WaitForChild("BuyFromOwner")
local UpgradeProperty = GameEvents:WaitForChild("UpgradeProperty")
local SellProperty    = GameEvents:WaitForChild("SellProperty")
local UpdateUI      = UIEvents:WaitForChild("UpdateUI")

local GameConfig     = require(ReplicatedStorage.Modules.GameConfig)
local EconomyManager = require(script.Parent.EconomyManager)
local BoardSetup     = require(script.Parent.BoardSetup)
local GameStarter    = require(script.Parent.GameStarter)

-- =============================================
-- YARDIMCI
-- =============================================

local function removeFromList(tbl, value)
	for i, v in ipairs(tbl) do
		if v == value then
			table.remove(tbl, i)
			return
		end
	end
end

-- Oyuncunun doğrulama: isteği gönderen oyuncu gerçekten o konumda mı?
local function validateTileOwnership(playerData, tileIndex)
	-- Oyuncunun mevcut konumu ile isteğin tile'ı eşleşmeli
	return playerData.currentIndex == tileIndex
end

-- =============================================
-- ARSA / FABRİKA SATIN ALMA (BuyProperty)
-- Client → Server: BuyProperty:FireServer(tileIndex)
-- =============================================

BuyProperty.OnServerEvent:Connect(function(player, tileIndex)
	if type(tileIndex) ~= "number" then return end

	local playerData = GameStarter.getPlayerData(player.UserId)
	if not playerData then return end

	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end

	-- Yalnızca property ve factory satın alınabilir
	if tile.tileType ~= "property" and tile.tileType ~= "factory" then return end

	-- Alan zaten dolu mu?
	if tile.ownerId ~= nil then
		return
	end

	-- Oyuncu bu tile'da mı? (güvenlik)
	if not validateTileOwnership(playerData, tileIndex) then
		warn(("[PropertyManager] %s farklı tile'dan satın alma denemesi: %d"):format(player.Name, tileIndex))
		return
	end

	-- Satın alma
	EconomyManager.removeMoney(playerData, tile.cost)
	BoardSetup.setOwner(tileIndex, playerData.userId)

	if tile.tileType == "property" then
		table.insert(playerData.ownedProperties, tileIndex)
		UpdateUI:FireAllClients("PropertyBought", {
			tileIndex   = tileIndex,
			tileName    = tile.name,
			ownerId     = playerData.userId,
			ownerName   = playerData.displayName,
		})
	else
		table.insert(playerData.ownedFactories, tileIndex)
		UpdateUI:FireAllClients("FactoryBought", {
			tileIndex   = tileIndex,
			tileName    = tile.name,
			ownerId     = playerData.userId,
			ownerName   = playerData.displayName,
		})
	end

	print(("[PropertyManager] %s satın aldı: %s (%d TL)"):format(
		playerData.displayName, tile.name, tile.cost))
end)

-- =============================================
-- SAHIBINDEN ARSA SATIN ALMA (BuyFromOwner)
-- Client → Server: BuyFromOwner:FireServer(tileIndex)
-- SADECE arsa (property) için geçerlidir. Fabrika el değiştirmez.
-- =============================================

BuyFromOwner.OnServerEvent:Connect(function(player, tileIndex)
	if type(tileIndex) ~= "number" then return end

	local buyerData = GameStarter.getPlayerData(player.UserId)
	if not buyerData then return end

	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end

	-- Yalnızca arsa el değiştirebilir
	if tile.tileType ~= "property" then
		warn(("[PropertyManager] %s fabrikayı satın almaya çalıştı (izin verilmez)."):format(player.Name))
		return
	end

	-- Alan sahipli mi?
	if tile.ownerId == nil then return end
	-- Kendi arsası mı?
	if tile.ownerId == buyerData.userId then return end

	-- Güvenlik: alıcı bu tile'da mı?
	if not validateTileOwnership(buyerData, tileIndex) then return end

	local ownerData = GameStarter.getPlayerData(tile.ownerId)
	if not ownerData then return end

	-- El değiştirme fiyatı = tile.cost * areaCostMultiplier (%50 daha pahalı)
	local purchasePrice = math.floor(tile.cost * GameConfig.areaCostMultiplier)

	-- Transfer: alıcıdan eski sahibe
	EconomyManager.transfer(buyerData, ownerData, purchasePrice)

	-- Eski sahipten çıkar
	removeFromList(ownerData.ownedProperties, tileIndex)

	-- Yeni sahibi ata
	BoardSetup.setOwner(tileIndex, buyerData.userId)
	table.insert(buyerData.ownedProperties, tileIndex)

	UpdateUI:FireAllClients("PropertyBought", {
		tileIndex   = tileIndex,
		tileName    = tile.name,
		ownerId     = buyerData.userId,
		ownerName   = buyerData.displayName,
	})

	print(("[PropertyManager] %s, %s'den %s'yi satın aldı (%d TL)"):format(
		buyerData.displayName, ownerData.displayName, tile.name, purchasePrice))
end)

-- =============================================
-- PUBLIC API — TileProcessor tarafından çağrılır
-- =============================================

local PropertyManager = {}

--- Boş arsaya/fabrikaya gelindiğinde çağrılır.
-- Satın alma teklifini client'a gönderir.
function PropertyManager.offerBuy(player, playerData, tileIndex)
	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end

	UpdateUI:FireClient(player, "ShowBuyOption", {
		tileIndex = tileIndex,
		tileName  = tile.name,
		cost      = tile.cost,
		rentCost  = tile.rentCost,
		isFactory = tile.tileType == "factory",
	})
end

--- Başkasının arsasına/fabrikasına gelindiğinde kira öder ve
--- arsa ise el değiştirme teklifini de gösterir.
function PropertyManager.handleOwnedTile(player, playerData, tileIndex)
	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end
	if tile.ownerId == nil then return end
	if tile.ownerId == playerData.userId then return end

	local ownerData = GameStarter.getPlayerData(tile.ownerId)
	if not ownerData then return end

	-- Kira öde
	EconomyManager.transfer(playerData, ownerData, tile.rentCost)

	UpdateUI:FireAllClients("RentPaid", {
		payerUserId  = playerData.userId,
		payerName    = playerData.displayName,
		ownerUserId  = tile.ownerId,
		ownerName    = ownerData.displayName,
		amount       = tile.rentCost,
		tileName     = tile.name,
		-- Arsa ise el değiştirme seçeneği sun, fabrika ise sunma
		canBuy       = tile.tileType == "property",
		tileIndex    = tileIndex,
		buyCost      = math.floor(tile.cost * GameConfig.areaCostMultiplier),  -- area_cost
	})
end

-- =============================================
-- ARSA YÜKSELTME (UpgradeProperty)
-- Client → Server: UpgradeProperty:FireServer(tileIndex)
-- Oyuncu kendi arsaında iken çağrılır.
-- =============================================

UpgradeProperty.OnServerEvent:Connect(function(player, tileIndex)
	if type(tileIndex) ~= "number" then return end

	local playerData = GameStarter.getPlayerData(player.UserId)
	if not playerData then return end

	local tile = BoardSetup.getTile(tileIndex)
	if not tile or tile.tileType ~= "property" then return end
	if tile.ownerId ~= playerData.userId then return end
	if not validateTileOwnership(playerData, tileIndex) then return end

	-- Max maliyet hesapla
	local maxMultiplier = GameConfig.tierMaxMultiplier[tile.tier] or 2.0
	local maxCost       = math.floor(tile.baseCost * maxMultiplier)

	if tile.cost >= maxCost then
		-- Zaten maksimuma ulaştı
		UpdateUI:FireClient(player, "UpgradeMaxReached", { tileName = tile.name })
		return
	end

	local stepCost = math.floor(tile.baseCost * GameConfig.upgradeStepPercent)

	if playerData.money < stepCost then
		UpdateUI:FireClient(player, "UpgradeNotEnoughMoney", {
			tileName = tile.name, stepCost = stepCost
		})
		return
	end

	-- Uygula: parayı düş, cost ve rentCost artır
	local oldCost    = tile.cost
	local newCost    = math.min(tile.cost + stepCost, maxCost)
	local rentRatio  = tile.rentCost / oldCost
	tile.cost        = newCost
	tile.rentCost    = math.floor(newCost * rentRatio)
	tile.upgradeCount = (tile.upgradeCount or 0) + 1

	EconomyManager.removeMoney(playerData, stepCost)

	UpdateUI:FireAllClients("PropertyUpgraded", {
		tileIndex    = tileIndex,
		tileName     = tile.name,
		ownerId      = playerData.userId,
		ownerName    = playerData.displayName,
		newCost      = newCost,
		newRentCost  = tile.rentCost,
		upgradeCount = tile.upgradeCount,
		maxCost      = maxCost,
		stepCost     = stepCost,
	})
	print(("[PropertyManager] %s %s'yi yükselltti: %d → %d TL (%d TL ödedi)"):format(
		playerData.displayName, tile.name, oldCost, newCost, stepCost))
end)

-- =============================================
-- ARSA SATMA - İFLAS DURUMU (SellProperty)
-- Client → Server: SellProperty:FireServer(tileIndex)
-- İflas durumunda oyuncu arsaını satarak borçtan kurtulur.
-- Arsa değeri oyuncunun parasına eklenir, arsa boşalır.
-- =============================================

SellProperty.OnServerEvent:Connect(function(player, tileIndex)
	if type(tileIndex) ~= "number" then return end

	local playerData = GameStarter.getPlayerData(player.UserId)
	if not playerData then return end

	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end
	if tile.ownerId ~= playerData.userId then return end

	-- Arsa değerini ekle
	local sellValue = tile.cost
	EconomyManager.addMoney(playerData, sellValue)

	-- Sahipliği kaldır
	if tile.tileType == "property" then
		removeFromList(playerData.ownedProperties, tileIndex)
	else
		removeFromList(playerData.ownedFactories, tileIndex)
	end
	BoardSetup.setOwner(tileIndex, nil)

	-- Arsa değerini sıfırla (yeniden satılırken taban fiyat geçerli)
	tile.cost        = tile.baseCost
	tile.rentCost    = tile.baseCost > 0 and math.floor(tile.baseCost * (tile.rentCost / (tile.cost > 0 and tile.cost or 1))) or tile.rentCost
	tile.upgradeCount = 0

	UpdateUI:FireAllClients("TileOwnerCleared", { tileIndex = tileIndex, tileName = tile.name })
	print(("[PropertyManager] %s %s'yi sattı: +%d TL (kalan: %d TL)"):format(
		playerData.displayName, tile.name, sellValue, playerData.money))

	-- İflas yöneticisine bildir (yüklendiyse)
	local ok, BankruptcyManager = pcall(require, script.Parent.BankruptcyManager)
	if ok and BankruptcyManager then
		BankruptcyManager.checkBankruptcy(playerData, player)
	end
end)

-- =============================================
-- PUBLIC API EKI — offerUpgrade
-- =============================================

--- Oyuncu kendi arsasında durduğunda çağrılır.
--- Yükseltme teklifini veya maksimum mesajını client'a gönderir.
function PropertyManager.offerUpgrade(player, playerData, tileIndex)
	local tile = BoardSetup.getTile(tileIndex)
	if not tile or tile.tileType ~= "property" then return end
	if tile.ownerId ~= playerData.userId then return end

	local maxMultiplier = GameConfig.tierMaxMultiplier[tile.tier] or 2.0
	local maxCost       = math.floor(tile.baseCost * maxMultiplier)
	local stepCost      = math.floor(tile.baseCost * GameConfig.upgradeStepPercent)
	local canUpgrade    = tile.cost < maxCost

	UpdateUI:FireClient(player, "ShowUpgradeOption", {
		tileIndex    = tileIndex,
		tileName     = tile.name,
		currentCost  = tile.cost,
		currentRent  = tile.rentCost,
		stepCost     = stepCost,
		maxCost      = maxCost,
		upgradeCount = tile.upgradeCount or 0,
		tier         = tile.tier,
		canUpgrade   = canUpgrade,
	})
end

return PropertyManager
