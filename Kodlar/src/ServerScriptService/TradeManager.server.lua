-- TradeManager.server.lua
-- Oyuncular arası arsa takas/satış teklifleri yönetimi.
-- Teklif veren: TradeOffer:FireServer(targetUserId, tileIndex, price)
-- Kabul eden:   AcceptTrade:FireServer(tradeId)
-- Reddeden:     RejectTrade:FireServer(tradeId)
-- ServerScriptService > TradeManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")

local TradeOffer  = GameEvents:WaitForChild("TradeOffer")
local AcceptTrade = GameEvents:WaitForChild("AcceptTrade")
local RejectTrade = GameEvents:WaitForChild("RejectTrade")

local EconomyManager = require(script.Parent.EconomyManager)
local BoardSetup     = require(script.Parent.BoardSetup)
local GameStarter    = require(script.Parent.GameStarter)

-- =============================================
-- BEKLEYEN TEKLİFLER
-- [tradeId] = { tradeId, fromUserId, toUserId, tileIndex, price }
-- =============================================

local pendingTrades = {}
local nextTradeId   = 1

local function generateTradeId()
	local id = nextTradeId
	nextTradeId = nextTradeId + 1
	return id
end

local function removeTrade(tradeId)
	pendingTrades[tradeId] = nil
end

--- Belirtilen userId'ye ait tüm teklifleri (gönderilen + alınan) listeler.
local function getTradesForUser(userId)
	local result = {}
	for _, trade in pairs(pendingTrades) do
		if trade.fromUserId == userId or trade.toUserId == userId then
			table.insert(result, trade)
		end
	end
	return result
end

-- =============================================
-- TEKLIF GÖNDER (TradeOffer)
-- Client → Server: TradeOffer:FireServer(targetUserId, tileIndex, price)
-- =============================================

TradeOffer.OnServerEvent:Connect(function(player, targetUserId, tileIndex, price)
	if type(targetUserId) ~= "number" then return end
	if type(tileIndex) ~= "number" then return end
	if type(price) ~= "number" or price < 0 then return end

	local fromData = GameStarter.getPlayerData(player.UserId)
	if not fromData then return end

	local toData = GameStarter.getPlayerData(targetUserId)
	if not toData then return end

	-- Hedef oyuncu bu arsa sahip mi?
	local tile = BoardSetup.getTile(tileIndex)
	if not tile then return end
	if tile.ownerId ~= targetUserId then
		UpdateUI:FireClient(player, "TradeError", { reason = "Bu arsa hedef oyuncuya ait değil." })
		return
	end

	-- Satın alacak kişinin parası yeterli mi?
	if not EconomyManager.canAfford(fromData, price) then
		UpdateUI:FireClient(player, "TradeError", { reason = "Yeterli paranız yok." })
		return
	end

	-- Aynı arsa için zaten bekleyen teklif var mı? (aynı gönderenden)
	for _, trade in pairs(pendingTrades) do
		if trade.fromUserId == player.UserId and trade.tileIndex == tileIndex then
			UpdateUI:FireClient(player, "TradeError", { reason = "Bu arsa için zaten bir teklifiniz var." })
			return
		end
	end

	-- Teklifi kaydet
	local tradeId = generateTradeId()
	local tradeData = {
		tradeId     = tradeId,
		fromUserId  = player.UserId,
		fromName    = fromData.displayName,
		toUserId    = targetUserId,
		toName      = toData.displayName,
		tileIndex   = tileIndex,
		tileName    = tile.name,
		price       = price,
	}
	pendingTrades[tradeId] = tradeData

	-- Hedef oyuncuya bildir
	local targetPlayer = Players:GetPlayerByUserId(targetUserId)
	if targetPlayer then
		UpdateUI:FireClient(targetPlayer, "TradeOfferReceived", tradeData)
	end

	-- Tüm clientlara güncel teklif listesini gönder
	UpdateUI:FireAllClients("TradeOffersUpdated", { trades = getTradesForUser(player.UserId) })

	print(("[TradeManager] %s → %s: %s için %d TL teklif (ID: %d)"):format(
		fromData.displayName, toData.displayName, tile.name, price, tradeId))
end)

-- =============================================
-- TEKLİF KABUL (AcceptTrade)
-- Client → Server: AcceptTrade:FireServer(tradeId)
-- Kabul eden = toUserId (arsa sahibi)
-- =============================================

AcceptTrade.OnServerEvent:Connect(function(player, tradeId)
	if type(tradeId) ~= "number" then return end

	local trade = pendingTrades[tradeId]
	if not trade then
		UpdateUI:FireClient(player, "TradeError", { reason = "Teklif artık geçerli değil." })
		return
	end

	-- Yalnızca hedef oyuncu kabul edebilir
	if trade.toUserId ~= player.UserId then
		UpdateUI:FireClient(player, "TradeError", { reason = "Bu teklifi kabul etme yetkiniz yok." })
		return
	end

	local buyerData  = GameStarter.getPlayerData(trade.fromUserId)
	local sellerData = GameStarter.getPlayerData(trade.toUserId)
	if not buyerData or not sellerData then return end

	local tile = BoardSetup.getTile(trade.tileIndex)
	if not tile then return end

	-- Arsa hâlâ satıcıda mı?
	if tile.ownerId ~= trade.toUserId then
		removeTrade(tradeId)
		UpdateUI:FireClient(player, "TradeError", { reason = "Arsa artık size ait değil." })
		return
	end

	-- Alıcının parası yeterli mi?
	if not EconomyManager.canAfford(buyerData, trade.price) then
		UpdateUI:FireClient(player, "TradeError", { reason = "Alıcının parası yetersiz." })
		return
	end

	-- Para transferi
	EconomyManager.transfer(buyerData, sellerData, trade.price)

	-- Mülk transferi
	for i, idx in ipairs(sellerData.ownedProperties) do
		if idx == trade.tileIndex then
			table.remove(sellerData.ownedProperties, i)
			break
		end
	end
	BoardSetup.setOwner(trade.tileIndex, trade.fromUserId)
	table.insert(buyerData.ownedProperties, trade.tileIndex)

	-- Teklifi kaldır
	removeTrade(tradeId)

	-- Tüm clientlara bildir
	UpdateUI:FireAllClients("TradeAccepted", {
		tradeId    = tradeId,
		buyerId    = buyerData.userId,
		buyerName  = buyerData.displayName,
		sellerId   = sellerData.userId,
		sellerName = sellerData.displayName,
		tileIndex  = trade.tileIndex,
		tileName   = tile.name,
		price      = trade.price,
	})

	print(("[TradeManager] Takas kabul: %s → %s, %s, %d TL"):format(
		sellerData.displayName, buyerData.displayName, tile.name, trade.price))
end)

-- =============================================
-- TEKLİF RED (RejectTrade)
-- Client → Server: RejectTrade:FireServer(tradeId)
-- Hedef veya gönderen reddedebilir.
-- =============================================

RejectTrade.OnServerEvent:Connect(function(player, tradeId)
	if type(tradeId) ~= "number" then return end

	local trade = pendingTrades[tradeId]
	if not trade then return end

	-- Yalnızca ilgili oyuncular reddedebilir
	if trade.fromUserId ~= player.UserId and trade.toUserId ~= player.UserId then
		return
	end

	removeTrade(tradeId)

	-- İlgili oyunculara bildir
	local fromPlayer = Players:GetPlayerByUserId(trade.fromUserId)
	local toPlayer   = Players:GetPlayerByUserId(trade.toUserId)
	local rejectData = {
		tradeId   = tradeId,
		tileName  = trade.tileName,
		rejector  = player.DisplayName or player.Name,
	}
	if fromPlayer then UpdateUI:FireClient(fromPlayer, "TradeRejected", rejectData) end
	if toPlayer   then UpdateUI:FireClient(toPlayer,   "TradeRejected", rejectData) end

	print(("[TradeManager] Takas reddedildi: ID %d, %s tarafından"):format(
		tradeId, player.Name))
end)

-- =============================================
-- PUBLIC API
-- =============================================

local TradeManager = {}

--- Belirli bir userId'nin tüm aktif tekliflerini döner.
function TradeManager.getAllTradesFor(userId)
	return getTradesForUser(userId)
end

return TradeManager
