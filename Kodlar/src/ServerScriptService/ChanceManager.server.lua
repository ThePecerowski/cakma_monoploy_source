-- ChanceManager.server.lua
-- Şans kartı çekme ve 15 event'i uygulama.
-- Hedef gerektiren eventler için client'tan cevap bekler.
-- ServerScriptService > ChanceManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local BoardData  = require(ReplicatedStorage.Modules.BoardData)

local Remotes       = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents    = Remotes:WaitForChild("GameEvents")
local UIEvents      = Remotes:WaitForChild("UIEvents")

local ChanceCardTarget = GameEvents:WaitForChild("ChanceCardTarget")  -- RemoteEvent (client→server)
local UpdateUI         = UIEvents:WaitForChild("UpdateUI")            -- RemoteEvent

local EconomyManager = require(script.Parent.EconomyManager)
local BoardSetup     = require(script.Parent.BoardSetup)
local PieceManager   = require(script.Parent.PieceManager)
local GameStarter    = require(script.Parent.GameStarter)

-- =============================================
-- KART TANIMLARI
-- targetType değerleri:
--   nil            → hedef yok, anında uygulanır
--   "player"       → bir oyuncu seçilir (targetUserId)
--   "property"     → bir oyuncunun arsası seçilir (targetUserId + tileIndex)
--   "factory"      → bir oyuncunun fabrikası seçilir (targetUserId + tileIndex)
--   "player_index" → bir oyuncu + 0-39 arası tile index seçilir
--   "property_transfer" → bir arsa + alıcı oyuncu seçilir
--   "factory_transfer"  → bir fabrika + alıcı oyuncu seçilir
-- =============================================

local CARDS = {
	[1]  = { desc = "1.000 TL kazan",                   targetType = nil },
	[2]  = { desc = "Herkese 1.000 TL ver",             targetType = nil },
	[3]  = { desc = "Toplam paranın %%50'sini dağıt",   targetType = nil },
	[4]  = { desc = "Bir arsayı yok et",                targetType = "property" },
	[5]  = { desc = "Arsa değerini %%20 düşür",         targetType = "property" },
	[6]  = { desc = "Arsa değerini %%20 artır",         targetType = "property" },
	[7]  = { desc = "Arsayı kendine aktar",             targetType = "property" },
	[8]  = { desc = "Arsayı başka bir oyuncuya ver",    targetType = "property_transfer" },
	[9]  = { desc = "1.000 TL kaybet",                  targetType = nil },
	[10] = { desc = "Herkesten 1.000 TL al",            targetType = nil },
	[11] = { desc = "Bir oyuncuyu istediğin yere taşı", targetType = "player_index" },
	[12] = { desc = "Bir oyuncuyu hapse gönder",        targetType = "player" },
	[13] = { desc = "Bir fabrikayı yok et",             targetType = "factory" },
	[14] = { desc = "Fabrikayı başka bir oyuncuya ver", targetType = "factory_transfer" },
	[15] = { desc = "Fabrikayı kendine aktar",          targetType = "factory" },
}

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

local function getPlayerByUserId(userId)
	return Players:GetPlayerByUserId(userId)
end

-- Bir oyuncunun tüm arsalarını { [tileIndex]=TileState } olarak döndür
local function getOwnedProperties(userId)
	return BoardSetup.getPropertiesOf(userId)
end

local function getOwnedFactories(userId)
	return BoardSetup.getFactoriesOf(userId)
end

-- Oyunu oynayan tüm playerData'yı tablo olarak döndür { userId=playerData, ... }
local function getAllPlayerData()
	return GameStarter.getAllPlayerData()
end

-- =============================================
-- EVENT UYGULAMA
-- cardData: çekilen kartın tanımı
-- drawerData: kart çeken oyuncunun verisi
-- targetData: { targetUserId?, tileIndex?, receiverUserId? }
-- =============================================

local function applyCard(cardId, drawerData, targetData)
	local allPlayerData = getAllPlayerData()
	local drawerPlayer  = getPlayerByUserId(drawerData.userId)

	-- ---- Kart 1: 1000 TL kazan ----
	if cardId == 1 then
		EconomyManager.addMoney(drawerData, GameConfig.chanceReward)

	-- ---- Kart 2: Herkese 1000 TL ver ----
	elseif cardId == 2 then
		EconomyManager.giveToAll(drawerData, allPlayerData, GameConfig.chanceReward)

	-- ---- Kart 3: Paranın %50'sini dağıt ----
	elseif cardId == 3 then
		EconomyManager.distributePercent(drawerData, allPlayerData, GameConfig.chanceDistributePct)

	-- ---- Kart 4: Arsayı yok et ----
	elseif cardId == 4 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile and tile.tileType == "property" and tile.ownerId ~= nil then
			local ownerData = getAllPlayerData()[tile.ownerId]
			if ownerData then
				removeFromList(ownerData.ownedProperties, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, nil)
			UpdateUI:FireAllClients("TileOwnerCleared", { tileIndex = tileIndex, tileName = tile.name })
			print(("[ChanceManager] Arsa yok edildi: %s"):format(tile.name))
		end

	-- ---- Kart 5: Arsa değerini %20 düşür ----
	elseif cardId == 5 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile then
			BoardSetup.changeCostByPercent(tileIndex, -GameConfig.costChangePercent)
			UpdateUI:FireAllClients("TileCostChanged", {
				tileIndex = tileIndex, tileName = tile.name,
				newCost   = BoardSetup.getTile(tileIndex).cost,
			})
		end

	-- ---- Kart 6: Arsa değerini %20 artır ----
	elseif cardId == 6 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile then
			BoardSetup.changeCostByPercent(tileIndex, GameConfig.costChangePercent)
			UpdateUI:FireAllClients("TileCostChanged", {
				tileIndex = tileIndex, tileName = tile.name,
				newCost   = BoardSetup.getTile(tileIndex).cost,
			})
		end

	-- ---- Kart 7: Arsayı kendine aktar ----
	elseif cardId == 7 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile and tile.tileType == "property" and tile.ownerId ~= nil
			and tile.ownerId ~= drawerData.userId then
			local oldOwnerData = getAllPlayerData()[tile.ownerId]
			if oldOwnerData then
				removeFromList(oldOwnerData.ownedProperties, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, drawerData.userId)
			table.insert(drawerData.ownedProperties, tileIndex)
			UpdateUI:FireAllClients("PropertyBought", {
				tileIndex = tileIndex, tileName = tile.name,
				ownerId   = drawerData.userId, ownerName = drawerData.displayName,
			})
		end

	-- ---- Kart 8: Arsayı başka oyuncuya ver ----
	elseif cardId == 8 then
		local tileIndex      = targetData.tileIndex
		local receiverUserId = targetData.receiverUserId
		local tile           = BoardSetup.getTile(tileIndex)
		local receiverData   = getAllPlayerData()[receiverUserId]
		if tile and tile.tileType == "property" and tile.ownerId ~= nil and receiverData then
			local oldOwnerData = getAllPlayerData()[tile.ownerId]
			if oldOwnerData then
				removeFromList(oldOwnerData.ownedProperties, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, receiverUserId)
			table.insert(receiverData.ownedProperties, tileIndex)
			UpdateUI:FireAllClients("PropertyBought", {
				tileIndex = tileIndex, tileName = tile.name,
				ownerId   = receiverUserId, ownerName = receiverData.displayName,
			})
		end

	-- ---- Kart 9: 1000 TL kaybet ----
	elseif cardId == 9 then
		EconomyManager.removeMoney(drawerData, GameConfig.chanceReward)

	-- ---- Kart 10: Herkesten 1000 TL al ----
	elseif cardId == 10 then
		EconomyManager.takeFromAll(drawerData, allPlayerData, GameConfig.chanceReward)

	-- ---- Kart 11: Oyuncuyu istediğin yere taşı ----
	elseif cardId == 11 then
		local targetUserId  = targetData.targetUserId
		local targetTileIdx = targetData.tileIndex
		local targetPData   = getAllPlayerData()[targetUserId]
		local targetPlayer  = getPlayerByUserId(targetUserId)
		if targetPData and targetTileIdx and targetTileIdx >= 0 and targetTileIdx <= 39 then
			targetPData.currentIndex = targetTileIdx
			PieceManager.snapPieceTo(targetUserId, targetTileIdx)
			UpdateUI:FireAllClients("MoveStep", {
				userId    = targetUserId,
				tileIndex = targetTileIdx,
			})
			print(("[ChanceManager] %s taşındı: Tile_%d"):format(
				targetPData.displayName, targetTileIdx))
		end

	-- ---- Kart 12: Oyuncuyu hapse gönder ----
	elseif cardId == 12 then
		local targetUserId = targetData.targetUserId
		local targetPData  = getAllPlayerData()[targetUserId]
		if targetPData then
			targetPData.currentIndex = BoardData.jailIndex
			targetPData.isInJail     = true
			PieceManager.snapPieceTo(targetUserId, BoardData.jailIndex)
			UpdateUI:FireAllClients("MoveToJail", {
				userId    = targetUserId,
				jailIndex = BoardData.jailIndex,
			})
			print(("[ChanceManager] %s hapse gönderildi."):format(targetPData.displayName))
		end

	-- ---- Kart 13: Fabrikayı yok et ----
	elseif cardId == 13 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile and tile.tileType == "factory" and tile.ownerId ~= nil then
			local ownerData = getAllPlayerData()[tile.ownerId]
			if ownerData then
				removeFromList(ownerData.ownedFactories, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, nil)
			UpdateUI:FireAllClients("TileOwnerCleared", { tileIndex = tileIndex, tileName = tile.name })
			print(("[ChanceManager] Fabrika yok edildi: %s"):format(tile.name))
		end

	-- ---- Kart 14: Fabrikayı başka oyuncuya ver ----
	elseif cardId == 14 then
		local tileIndex      = targetData.tileIndex
		local receiverUserId = targetData.receiverUserId
		local tile           = BoardSetup.getTile(tileIndex)
		local receiverData   = getAllPlayerData()[receiverUserId]
		if tile and tile.tileType == "factory" and tile.ownerId ~= nil and receiverData then
			local oldOwnerData = getAllPlayerData()[tile.ownerId]
			if oldOwnerData then
				removeFromList(oldOwnerData.ownedFactories, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, receiverUserId)
			table.insert(receiverData.ownedFactories, tileIndex)
			UpdateUI:FireAllClients("FactoryBought", {
				tileIndex = tileIndex, tileName = tile.name,
				ownerId   = receiverUserId, ownerName = receiverData.displayName,
			})
		end

	-- ---- Kart 15: Fabrikayı kendine aktar ----
	elseif cardId == 15 then
		local tileIndex = targetData.tileIndex
		local tile      = BoardSetup.getTile(tileIndex)
		if tile and tile.tileType == "factory" and tile.ownerId ~= nil
			and tile.ownerId ~= drawerData.userId then
			local oldOwnerData = getAllPlayerData()[tile.ownerId]
			if oldOwnerData then
				removeFromList(oldOwnerData.ownedFactories, tileIndex)
			end
			BoardSetup.setOwner(tileIndex, drawerData.userId)
			table.insert(drawerData.ownedFactories, tileIndex)
			UpdateUI:FireAllClients("FactoryBought", {
				tileIndex = tileIndex, tileName = tile.name,
				ownerId   = drawerData.userId, ownerName = drawerData.displayName,
			})
		end
	end
end

-- =============================================
-- HEDEF BEKLEME (targetType ~= nil)
-- =============================================

-- Bekleyen kart çekme coroutine'lerini tut (güvenlik: sadece kart çeken oyuncudan cevap al)
local pendingTargetCallbacks = {}  -- { [userId] = function(targetData) }

ChanceCardTarget.OnServerEvent:Connect(function(player, cardId, targetData)
	-- Güvenlik: sadece kart çeken oyuncu yanıt gönderebilir
	local callback = pendingTargetCallbacks[player.UserId]
	if not callback then
		warn(("[ChanceManager] %s hedef gönderdi ama bekleyen kart yok."):format(player.Name))
		return
	end

	-- cardId doğrulama: gelen cardId doğru mu?
	if type(cardId) ~= "number" or type(targetData) ~= "table" then
		warn(("[ChanceManager] Geçersiz ChanceCardTarget verisi: %s"):format(player.Name))
		return
	end

	-- Callback'i temizle ve tetikle
	pendingTargetCallbacks[player.UserId] = nil
	callback(cardId, targetData)
end)

-- =============================================
-- PUBLIC API
-- =============================================

local ChanceManager = {}

--- Kart çekildiğinde TileProcessor tarafından çağrılır.
-- Anında uygulanabilecek kartlar hemen işlenir.
-- Hedef gerektiren kartlar client'tan cevap bekler (coroutine ile).
function ChanceManager.drawAndApply(playerData, player)
	local cardId   = math.random(1, 15)
	local cardDef  = CARDS[cardId]

	print(("[ChanceManager] %s kart çekti: #%d — %s"):format(
		playerData.displayName, cardId, cardDef.desc))

	-- Herkese kart bilgisini göster
	UpdateUI:FireAllClients("ChanceCardDrawn", {
		drawerId   = playerData.userId,
		drawerName = playerData.displayName,
		cardId     = cardId,
		cardDesc   = cardDef.desc,
		needsTarget = cardDef.targetType ~= nil,
	})

	if cardDef.targetType == nil then
		-- Anında uygula
		task.wait(2)  -- Kartın okunması için kısa bekleme
		applyCard(cardId, playerData, {})
	else
		-- Client'a hedef seçim ekranı gönder
		UpdateUI:FireClient(player, "ShowChanceTarget", {
			cardId      = cardId,
			cardDesc    = cardDef.desc,
			targetType  = cardDef.targetType,
		})

		-- Cevap bekle (coroutine ile, 30 sn timeout)
		local resolved    = false
		local timeoutTask = task.delay(30, function()
			if not resolved then
				resolved = true
				pendingTargetCallbacks[playerData.userId] = nil
				-- Timeout: kartı iptal et, sıra geçsin
				UpdateUI:FireAllClients("ChanceCardCancelled", {
					drawerId = playerData.userId,
					cardId   = cardId,
				})
				print(("[ChanceManager] Kart seçim zaman aşımı: %s"):format(playerData.displayName))
			end
		end)

		-- Callback'i kaydet
		pendingTargetCallbacks[playerData.userId] = function(receivedCardId, targetData)
			if resolved then return end
			resolved = true
			task.cancel(timeoutTask)

			-- Kart ID doğrulama (manipülasyon önleme)
			if receivedCardId ~= cardId then
				warn(("[ChanceManager] CardId uyuşmuyor: %s beklenen %d, gelen %d"):format(
					player.Name, cardId, receivedCardId))
				return
			end

			applyCard(cardId, playerData, targetData)
		end

		-- Coroutine burada bekleyemez; akış TileProcessor'a hemen döner.
		-- TurnManager advanceTurn'ü çağırmadan önce kısa bir bekleme eklenecek
		-- (aşağıda TileProcessor integrasyonunda not alındı)
	end
end

return ChanceManager
