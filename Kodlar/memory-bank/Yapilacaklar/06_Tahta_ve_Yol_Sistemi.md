# Aşama 6 - Tahta ve Yol Sistemi

## Amaç
Monopoly tahtasını index tabanlı bir yol sistemi olarak tanımlamak.

## Yapılacaklar

### 6.1 Tahta Yapısı
- Tahta, sıralı index'lerden oluşan bir döngüsel yoldur (0'dan N'e kadar)
- Son index'ten sonra tekrar 0'a dönülür
- Her index bir alan tipine sahiptir

### 6.2 Alan Tipleri
| Tip | Açıklama |
|-----|----------|
| `start` | Başlangıç noktası |
| `property` | Satın alınabilir arsa |
| `factory` | Satın alınabilir fabrika |
| `chance` | Şans kartı alanı |
| `jail` | Hapishane alanı |
| `go_to_jail` | Hapishaneye git alanı |
| `event` | Özel event alanı |

### 6.3 BoardData Modülü
```lua
local BoardData = {}

BoardData.tiles = {
    [0]  = { name = "Başlangıç",    tileType = "start",      cost = 0,    rentCost = 0 },
    [1]  = { name = "Arsa 1",       tileType = "property",   cost = 1000, rentCost = 100 },
    [2]  = { name = "Şans",         tileType = "chance",     cost = 0,    rentCost = 0 },
    [3]  = { name = "Arsa 2",       tileType = "property",   cost = 1500, rentCost = 150 },
    [4]  = { name = "Fabrika 1",    tileType = "factory",    cost = 2000, rentCost = 200 },
    -- ... devam eder (toplam alan sayısı tasarıma bağlı)
    [N]  = { name = "Son Alan",     tileType = "property",   cost = 5000, rentCost = 500 },
}

BoardData.totalTiles = #BoardData.tiles + 1 -- Toplam alan sayısı

return BoardData
```

### 6.4 Fiziksel Tahta (Workspace)
- Workspace içinde `GameBoard` adlı bir Model oluşturulur
- Her alan bir Part olarak yerleştirilir
- Part'ların isimleri "Tile_0", "Tile_1", ... şeklinde index'e karşılık gelir
- Alanlar kare şeklinde Monopoly tahtası düzeninde dizilir

### 6.5 Index Hesaplama
```lua
-- Oyuncunun yeni pozisyonunu hesapla (döngüsel)
local function calculateNewIndex(currentIndex, diceTotal)
    return (currentIndex + diceTotal) % BoardData.totalTiles
end
```

### 6.6 Alan Tespiti
```lua
-- Oyuncunun geldiği alanın verisini al
local function getTileData(index)
    return BoardData.tiles[index]
end

-- Alana göre aksiyon belirle
local function processTile(player, tileData)
    if tileData.tileType == "property" then
        -- Arsa işlemleri
    elseif tileData.tileType == "factory" then
        -- Fabrika işlemleri
    elseif tileData.tileType == "chance" then
        -- Şans kartı çek
    elseif tileData.tileType == "jail" then
        -- Hapishane
    elseif tileData.tileType == "event" then
        -- Event işle
    end
end
```

## Tamamlanma Kriterleri
- [ ] BoardData modülü tüm alanlarla dolduruldu
- [ ] Fiziksel tahta Workspace'e yerleştirildi
- [ ] Index hesaplama fonksiyonu çalışıyor
- [ ] Alan tiplerine göre yönlendirme çalışıyor
- [ ] how_to_use.md güncellendi
