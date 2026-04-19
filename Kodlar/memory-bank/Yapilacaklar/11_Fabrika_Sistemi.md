# Aşama 11 - Fabrika Sistemi

## Amaç
Fabrika alanlarının satın alma ve kira mekaniklerini oluşturmak. Fabrikalar el değiştirmez.

## Yapılacaklar

### 11.1 Fabrika Kuralları
- Fabrikalar `factory` tipindeki alanlardır
- Boş fabrika satın alınabilir
- Dolu fabrikaya gelindiğinde sahibine `rentCost` ödenir
- **Fabrikalar ASLA el değiştirmez** - bir kere satın alındığında sonsuza kadar o oyuncuda kalır
- Sahibinden satın alınamaz (arsa sisteminden farklı)

### 11.2 Boş Fabrikaya Gelme
```lua
local function handleEmptyFactory(playerData, tile)
    UpdateUI:FireClient(player, "ShowBuyOption", {
        tileName = tile.name,
        cost = tile.cost,
        rentCost = tile.rentCost,
        isFactory = true,
    })
end
```

### 11.3 Fabrika Satın Alma
```lua
local function buyFactory(playerData, tileIndex)
    local tile = BoardData.tiles[tileIndex]
    EconomyManager.removeMoney(playerData, tile.cost)
    tile.ownerId = playerData.userId
    table.insert(playerData.ownedFactories, tileIndex)
    UpdateUI:FireAllClients("FactoryBought", tileIndex, playerData.userId)
end
```

### 11.4 Dolu Fabrikaya Gelme
```lua
local function handleOwnedFactory(playerData, tile)
    local ownerData = getPlayerData(tile.ownerId)
    EconomyManager.transfer(playerData, ownerData, tile.rentCost)
    -- Sadece kira ödenir, satın alma seçeneği YOKTUR
    UpdateUI:FireAllClients("FactoryRentPaid", playerData.userId, tile.ownerId, tile.rentCost)
end
```

### 11.5 Arsa vs Fabrika Farkları
| Özellik | Arsa | Fabrika |
|---------|------|---------|
| Satın alınabilir | ✅ | ✅ |
| Kira ödenebilir | ✅ | ✅ |
| Sahibinden alınabilir | ✅ | ❌ |
| Şans kartıyla yok edilebilir | ✅ | ✅ |
| Şans kartıyla devredilir | ✅ | ✅ (sadece şans kartıyla) |

## Tamamlanma Kriterleri
- [ ] Fabrika satın alma çalışıyor
- [ ] Fabrika kira ödeme çalışıyor
- [ ] Sahibinden satın alma ENGELLENMİŞ
- [ ] how_to_use.md güncellendi
