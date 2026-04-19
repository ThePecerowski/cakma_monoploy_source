# Aşama 10 - Arsa Sistemi

## Amaç
Arsa satın alma, kira ödeme ve el değiştirme mekaniklerini oluşturmak.

## Yapılacaklar

### 10.1 Boş Arsaya Gelme
Oyuncu `property` tipinde bir alana geldiğinde ve alan boşsa (`ownerId == nil`):
1. UI'da "Satın Al" butonu gösterilir
2. Fiyat bilgisi gösterilir
3. Oyuncu satın alabilir veya geçebilir

```lua
local function handleEmptyProperty(playerData, tile)
    -- Client'a satın alma teklifi gönder
    UpdateUI:FireClient(player, "ShowBuyOption", {
        tileName = tile.name,
        cost = tile.cost,
        rentCost = tile.rentCost,
    })
end
```

### 10.2 Satın Alma İşlemi
```lua
local function buyProperty(playerData, tileIndex)
    local tile = BoardData.tiles[tileIndex]
    -- Para çıkar
    EconomyManager.removeMoney(playerData, tile.cost)
    -- Sahipliği ata
    tile.ownerId = playerData.userId
    -- Oyuncunun arsa listesine ekle
    table.insert(playerData.ownedProperties, tileIndex)
    -- Tüm oyunculara bildir
    UpdateUI:FireAllClients("PropertyBought", tileIndex, playerData.userId)
end
```

### 10.3 Dolu Arsaya Gelme (Kira Ödeme)
Oyuncu başkasının arsasına geldiğinde:
1. Arsa sahibine `rentCost` kadar para transfer edilir
2. UI'da kira ödeme bildirimi gösterilir

```lua
local function handleOwnedProperty(playerData, tile)
    local ownerData = getPlayerData(tile.ownerId)
    EconomyManager.transfer(playerData, ownerData, tile.rentCost)
    -- Bildirim gönder
    UpdateUI:FireAllClients("RentPaid", playerData.userId, tile.ownerId, tile.rentCost)
end
```

### 10.4 Arsayı Satın Alma (El Değiştirme)
Oyuncu başkasının arsasına geldiğinde ve kira ödedikten sonra:
1. "Bu arsayı satın al" seçeneği sunulur
2. Satın alma fiyatı: mevcut `cost` değeri (veya artırılmış fiyat)
3. Oyuncu kabul ederse:
   - Eski sahibinden para ödenir
   - Sahiplik yeni oyuncuya geçer

```lua
local function buyFromOwner(buyerData, tile, tileIndex)
    local ownerData = getPlayerData(tile.ownerId)
    local purchasePrice = tile.cost -- veya tile.cost * 1.5 (artırılmış fiyat)
    
    EconomyManager.transfer(buyerData, ownerData, purchasePrice)
    
    -- Eski sahipten çıkar
    removeFromList(ownerData.ownedProperties, tileIndex)
    -- Yeni sahibe ekle
    tile.ownerId = buyerData.userId
    table.insert(buyerData.ownedProperties, tileIndex)
end
```

### 10.5 Arsa Seviye Sistemi (Opsiyonel)
- Arsalar farklı seviyelerde satın alınabilir
- Seviye arttıkça cost ve rentCost artar
- `level` ve `upgradeMultiplier` kullanılır

## Tamamlanma Kriterleri
- [ ] Boş arsa satın alma çalışıyor
- [ ] Kira ödeme çalışıyor
- [ ] El değiştirme (arsayı sahibinden alma) çalışıyor
- [ ] UI bildirimleri gösteriliyor
- [ ] how_to_use.md güncellendi
