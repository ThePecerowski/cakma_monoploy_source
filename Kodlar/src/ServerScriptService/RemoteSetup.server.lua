-- RemoteSetup.server.lua
-- Oyunun ihtiyaç duyduğu tüm RemoteEvent ve RemoteFunction nesnelerini
-- ReplicatedStorage içinde programatik olarak oluşturur.
-- Bu Script'in oyun başladığında ilk çalışması gerekir.
-- ServerScriptService > RemoteSetup (Script) olarak eklenecek.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

local function ensureFolder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name   = name
	folder.Parent = parent
	return folder
end

local function createRemoteEvent(parent, name)
	if parent:FindFirstChild(name) then return end
	local remote = Instance.new("RemoteEvent")
	remote.Name   = name
	remote.Parent = parent
end

local function createRemoteFunction(parent, name)
	if parent:FindFirstChild(name) then return end
	local remote = Instance.new("RemoteFunction")
	remote.Name   = name
	remote.Parent = parent
end

-- =============================================
-- KLASÖR YAPISI
-- ReplicatedStorage/Remotes/
--   RoomEvents/
--   GameEvents/
--   UIEvents/
-- =============================================

local Remotes     = ensureFolder(ReplicatedStorage, "Remotes")
local RoomEvents  = ensureFolder(Remotes, "RoomEvents")
local GameEvents  = ensureFolder(Remotes, "GameEvents")
local UIEvents    = ensureFolder(Remotes, "UIEvents")

-- =============================================
-- ODA EVENTLERİ (RoomEvents)
-- =============================================

-- Client → Server: Oda oluştur
-- FireServer(password: string, maxPlayers: number) → {success, roomId / errorMsg}
createRemoteFunction(RoomEvents, "CreateRoom")

-- Client → Server: Odaya katıl
-- FireServer(password: string) → {success, errorMsg?}
createRemoteFunction(RoomEvents, "JoinRoom")

-- Client → Server: Kurucu oyunu başlatır
-- FireServer()
createRemoteEvent(RoomEvents, "StartGame")

-- Server → Client (FireAllClients): Oda güncellendi (oyuncu katıldı/ayrıldı)
-- FireAllClients(playerList: table)
createRemoteEvent(RoomEvents, "RoomUpdated")

-- =============================================
-- OYUN EVENTLERİ (GameEvents)
-- =============================================

-- Client → Server: Zar at
-- FireServer()
createRemoteEvent(GameEvents, "RollDice")

-- Client → Server: Arsa / fabrika satın al
-- FireServer(tileIndex: number)
createRemoteEvent(GameEvents, "BuyProperty")

-- Client → Server: Sahibinden arsa satın al
-- FireServer(tileIndex: number)
createRemoteEvent(GameEvents, "BuyFromOwner")

-- Client → Server: Şans kartı hedef seçimi gönderildi
-- FireServer(targetUserId: number?, targetIndex: number?)
createRemoteEvent(GameEvents, "ChanceCardTarget")

-- Client → Server: Hapishane aksiyonu
-- FireServer(action: "pay" | "dice")
createRemoteEvent(GameEvents, "JailAction")

-- Client → Server: Arsa yükseltme isteği
-- FireServer(tileIndex: number)
createRemoteEvent(GameEvents, "UpgradeProperty")

-- Client → Server: Arsa sat (iflas durumunda zorunlu satış)
-- FireServer(tileIndex: number)
createRemoteEvent(GameEvents, "SellProperty")

-- Client → Server: Takas teklifi gönder
-- FireServer(targetUserId: number, tileIndex: number, price: number)
createRemoteEvent(GameEvents, "TradeOffer")

-- Client → Server: Takas teklifini kabul et
-- FireServer(tradeId: number)
createRemoteEvent(GameEvents, "AcceptTrade")

-- Client → Server: Takas teklifini reddet
-- FireServer(tradeId: number)
createRemoteEvent(GameEvents, "RejectTrade")

-- =============================================
-- UI EVENTLERİ (UIEvents)
-- =============================================

-- Server → Client (FireClient veya FireAllClients): UI durumu güncelleme
-- Tüm oyun içi UI güncellemeleri bu tek event üzerinden taşınır.
-- Argümanlar: (eventName: string, data: any)
-- Örnek eventName değerleri:
--   "UpdateMoney"       → Bir oyuncunun parasını güncelle
--   "UpdateTurn"        → Sırayı güncelle
--   "MoveStep"          → Taşı bir adım ilerlet
--   "MoveToJail"        → Taşı hapishaneye taşı
--   "ShowBuyOption"     → Satın alma popup'ını aç
--   "ShowJailOptions"   → Hapishane seçeneklerini göster
--   "ShowChanceCard"    → Şans kartını göster
--   "ShowChanceTarget"  → Hedef seçim UI'sini aç
--   "RentPaid"          → Kira ödeme bildirimi
--   "PropertyBought"    → Arsa sahipliği değişti
--   "FactoryBought"     → Fabrika sahipliği değişti
--   "GameStarted"       → Oyun başladı, kamerayı ayarla
--   "CountdownUpdate"   → Geri sayım güncellemesi
--   "JailEscapeFailed"  → Zarla hapisten çıkış başarısız
createRemoteEvent(UIEvents, "UpdateUI")

print("[RemoteSetup] Tüm Remote nesneleri başarıyla oluşturuldu.")
