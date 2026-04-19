-- Types.lua
-- Oyundaki tüm veri modellerini (Room, PlayerData, BoardTile, ChanceCard) constructor
-- fonksiyonları ile tanımlar.
-- ReplicatedStorage > Modules > Types (ModuleScript) olarak eklenecek.

local Types = {}

-- =============================================
-- ODA (Room)
-- ServerStorage tarafında tutulur.
-- =============================================

--- Yeni bir Room objesi oluşturur.
-- @param roomId       string   Benzersiz oda kimliği
-- @param hostUserId   number   Oda kurucusunun UserId'si
-- @param password     string   Oda şifresi
-- @param maxPlayers   number   Maksimum oyuncu sayısı (2-4)
function Types.newRoom(roomId, hostUserId, password, maxPlayers)
	return {
		roomId         = roomId,
		hostPlayerId   = hostUserId,
		password       = password,
		maxPlayers     = maxPlayers,
		currentPlayers = {},      -- {[userId] = true} formatında tutulur
		gameStarted    = false,
		createdAt      = tick(),
	}
end

-- =============================================
-- OYUNCU OYUN VERİSİ (PlayerData)
-- ServerStorage'da, sunucu tarafında tutulur.
-- =============================================

--- Yeni bir PlayerData objesi oluşturur.
-- @param userId       number   Roblox UserId
-- @param displayName  string   Oyuncu görünen adı
-- @param startMoney   number   Başlangıç parası (GameConfig.startingMoney'den alınır)
-- @param colorIndex   number   Oyuncunun renk index'i (1-4 arası, GameConfig.playerColors)
function Types.newPlayerData(userId, displayName, startMoney, colorIndex)
	return {
		userId           = userId,
		displayName      = displayName,
		money            = startMoney,   -- Negatife inebilir
		currentIndex     = 0,            -- Başlangıç alanında (index 0)
		isInJail         = false,
		turnOrder        = 0,            -- TurnManager tarafından atanır
		ownedProperties  = {},           -- Sahip olunan arsa index listesi {number}
		ownedFactories   = {},           -- Sahip olunan fabrika index listesi {number}
		colorIndex       = colorIndex,   -- GameConfig.playerColors[colorIndex]
	}
end

-- =============================================
-- TAHTA ALANI ÇALIŞMA ZAMANLI VERİSİ (TileState)
-- BoardData'daki statik veriyle AYRI tutulur.
-- Dinamik veriler (owner, cost değişimleri) burada yaşar.
-- ServerStorage > TileStates tablosunda saklanır.
-- =============================================

--- Bir BoardData tile'ından çalışma zamanı TileState'i oluşturur.
-- @param tileIndex    number   BoardData içindeki index
-- @param baseData     table    BoardData.tiles[tileIndex] referansı
function Types.newTileState(tileIndex, baseData)
	return {
		index        = tileIndex,
		name         = baseData.name,
		tileType     = baseData.tileType,
		cost         = baseData.cost,       -- Şans kartlarıyla / upgrade ile değişebilir
		rentCost     = baseData.rentCost,   -- cost değişince orantılı güncellenir
		ownerId      = nil,                 -- nil = boş arsa/fabrika
		baseCost     = baseData.cost,       -- Orijinal maliyet (üpgrade hesabı için değişmez)
		tier         = baseData.tier or 1,  -- Arsa kademesi 1-5 (fabrikada kullanılmaz)
		upgradeCount = 0,                   -- Kaç kez yükseltildi
		level        = 1,
		upgradeMultiplier = 1.5,
	}
end

-- =============================================
-- ŞANS KARTI (ChanceCard)
-- ChanceManager modülünde tanımlı 15 kart için
-- bu yapı referans alınır.
-- =============================================

--- Yeni bir ChanceCard objesi oluşturur.
-- @param id             number   Kart numarası (1-15)
-- @param description    string   Kart açıklaması
-- @param actionType     string   İşlem tipi (aşağıda listesi var)
-- @param value          number   Uygulanacak değer (TL veya oran)
-- @param requiresTarget boolean  Oyuncu seçimi gerekiyor mu
-- @param requiresIndex  boolean  Alan seçimi gerekiyor mu
--
-- actionType değerleri:
--   "gain"               → Oyuncuya para ekle
--   "lose"               → Oyuncudan para çıkar
--   "give_all"           → Herkese para ver
--   "take_all"           → Herkesten para al
--   "distribute_pct"     → Toplam paranın %X'ini dağıt
--   "destroy_property"   → Seçilen arsanın owner'ını sil
--   "decrease_property"  → Arsa değerini düşür
--   "increase_property"  → Arsa değerini artır
--   "transfer_property"  → Arsayı kendine aktar
--   "give_property"      → Arsayı başka oyuncuya ver
--   "move_player"        → Oyuncuyu belirli bir index'e taşı
--   "jail_player"        → Oyuncuyu hapse gönder
--   "destroy_factory"    → Seçilen fabrikanın owner'ını sil
--   "give_factory"       → Fabrikayı başka oyuncuya ver
--   "transfer_factory"   → Fabrikayı kendine aktar

function Types.newChanceCard(id, description, actionType, value, requiresTarget, requiresIndex)
	return {
		id             = id,
		description    = description,
		actionType     = actionType,
		value          = value,
		requiresTarget = requiresTarget or false,
		requiresIndex  = requiresIndex  or false,
	}
end

return Types
