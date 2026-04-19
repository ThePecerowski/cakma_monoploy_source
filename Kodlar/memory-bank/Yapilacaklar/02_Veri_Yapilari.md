# Aşama 2 - Veri Yapıları

## Amaç
Oyundaki tüm varlıkların veri modellerini tanımlamak.

## Yapılacaklar

### 2.1 Oda (Room) Veri Modeli
```lua
local Room = {
    roomId = "",            -- Benzersiz oda kimliği
    hostPlayerId = 0,       -- Oda kurucusunun UserId'si
    password = "",          -- Oda şifresi
    maxPlayers = 0,         -- Maksimum oyuncu sayısı (2-4 arası)
    currentPlayers = {},    -- Mevcut oyuncuların UserId listesi
    gameStarted = false,    -- Oyun başladı mı
    createdAt = 0,          -- Oluşturulma zamanı (tick)
}
```

### 2.2 Oyuncu (Player) Oyun Verisi
```lua
local PlayerData = {
    userId = 0,
    displayName = "",
    money = 15000,          -- Başlangıç parası (ayarlanabilir)
    currentIndex = 0,       -- Oyuncunun tahta üzerindeki mevcut konumu
    isInJail = false,       -- Hapiste mi
    turnOrder = 0,          -- Sıra numarası
    ownedProperties = {},   -- Sahip olunan arsa indexleri
    ownedFactories = {},    -- Sahip olunan fabrika indexleri
    color = Color3.new(),   -- Oyuncu rengi (taş rengi)
}
```

### 2.3 Tahta Alanı (BoardTile) Veri Modeli
```lua
local BoardTile = {
    index = 0,              -- Alanın sıra numarası (0'dan başlar)
    name = "",              -- Alan adı
    tileType = "",          -- "property" | "factory" | "event" | "jail" | "start" | "chance"
    cost = 0,               -- Satın alma fiyatı (property ve factory için)
    rentCost = 0,           -- Kira bedeli
    ownerId = nil,          -- Sahibinin UserId'si (nil = boş)
    level = 1,              -- Arsa seviyesi (yükseltme için)
    upgradeMultiplier = 1.5,-- Seviye yükseltme çarpanı
}
```

### 2.4 Şans Kartı (ChanceCard) Veri Modeli
```lua
local ChanceCard = {
    id = 0,
    description = "",       -- Kartın açıklaması
    actionType = "",        -- Event tipi
    value = 0,              -- İlgili değer (para miktarı, yüzde vb.)
    requiresTarget = false, -- Başka oyuncu seçimi gerekiyor mu
    requiresIndex = false,  -- Alan seçimi gerekiyor mu
}
```

## Tamamlanma Kriterleri
- [ ] Tüm veri modelleri modül olarak yazıldı
- [ ] GameConfig modülüne sabitler eklendi (başlangıç parası, maks oyuncu vb.)
- [ ] BoardData modülüne tahta alanları tanımlandı
