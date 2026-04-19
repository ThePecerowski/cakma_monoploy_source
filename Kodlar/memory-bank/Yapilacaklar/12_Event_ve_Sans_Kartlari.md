# Aşama 12 - Event ve Şans Kartları Sistemi

## Amaç
Şans kartı alanlarına gelindiğinde rastgele bir event tetiklemek ve 15 farklı event'i uygulamak.

## Yapılacaklar

### 12.1 Şans Kartı Çekme
- Oyuncu `chance` tipindeki alana geldiğinde otomatik olarak bir şans kartı çekilir
- Kart, 15 event'ten rastgele seçilir (sunucu tarafında)
- Kart bilgisi tüm oyunculara gösterilir

### 12.2 Şans Kartları Listesi

| # | Event | Hedef Gerekir | Açıklama |
|---|-------|---------------|----------|
| 1 | 1000 TL kazan | Hayır | Oyuncuya 1000 TL eklenir |
| 2 | 1000 TL herkese ver | Hayır | Oyuncudan her diğer oyuncuya 1000 TL |
| 3 | Toplam paranın %50'sini dağıt | Hayır | Oyuncunun parasının yarısı rastgele dağıtılır |
| 4 | Bir oyuncunun arsasını yok et | Oyuncu + Arsa seç | Seçilen arsanın ownerId = nil yapılır |
| 5 | Arsa değerini %20 düşür | Oyuncu + Arsa seç | Seçilen arsanın cost değeri %20 azalır |
| 6 | Arsa değerini %20 artır | Oyuncu + Arsa seç | Seçilen arsanın cost değeri %20 artar |
| 7 | Arsayı kendine aktar | Oyuncu + Arsa seç | Seçilen arsa kart çeken oyuncuya geçer |
| 8 | Arsayı başka oyuncuya ver | 2 Oyuncu + Arsa seç | Seçilen arsa başka bir oyuncuya aktarılır |
| 9 | 1000 TL kaybet | Hayır | Oyuncudan 1000 TL çıkar |
| 10 | Herkesten 1000 TL al | Hayır | Her oyuncudan 1000 TL alınır, kart çekene verilir |
| 11 | Oyuncuyu istediğin yere at | Oyuncu + Index seç | Seçilen oyuncunun index'i değiştirilir |
| 12 | Oyuncuyu hapse gönder | Oyuncu seç | Seçilen oyuncu hapishaneye gönderilir |
| 13 | Fabrikayı yok et | Oyuncu + Fabrika seç | Seçilen fabrikanın ownerId = nil yapılır |
| 14 | Fabrikayı başka oyuncuya ver | 2 Oyuncu + Fabrika seç | Fabrikanın sahipliği değişir |
| 15 | Fabrikayı kendine aktar | Oyuncu + Fabrika seç | Fabrika kart çekene geçer |

### 12.3 Event İşleme (Server)
```lua
local ChanceManager = {}

local chanceEvents = {
    [1]  = { desc = "1000 TL kazan",                    needsTarget = false },
    [2]  = { desc = "Herkese 1000 TL ver",              needsTarget = false },
    [3]  = { desc = "Paranın %50'sini dağıt",           needsTarget = false },
    [4]  = { desc = "Bir arsayı yok et",                needsTarget = true, targetType = "property" },
    [5]  = { desc = "Arsa değerini %20 düşür",          needsTarget = true, targetType = "property" },
    [6]  = { desc = "Arsa değerini %20 artır",          needsTarget = true, targetType = "property" },
    [7]  = { desc = "Arsayı kendine aktar",             needsTarget = true, targetType = "property" },
    [8]  = { desc = "Arsayı başkasına ver",             needsTarget = true, targetType = "property" },
    [9]  = { desc = "1000 TL kaybet",                   needsTarget = false },
    [10] = { desc = "Herkesten 1000 TL al",             needsTarget = false },
    [11] = { desc = "Oyuncuyu bir yere taşı",           needsTarget = true, targetType = "player_index" },
    [12] = { desc = "Oyuncuyu hapse gönder",            needsTarget = true, targetType = "player" },
    [13] = { desc = "Fabrikayı yok et",                 needsTarget = true, targetType = "factory" },
    [14] = { desc = "Fabrikayı başkasına ver",           needsTarget = true, targetType = "factory" },
    [15] = { desc = "Fabrikayı kendine aktar",           needsTarget = true, targetType = "factory" },
}

function ChanceManager.drawCard()
    local cardId = math.random(1, 15)
    return chanceEvents[cardId], cardId
end
```

### 12.4 Hedef Seçme UI Akışı
Hedef gerektiren kartlar için:
1. Server → Client: "Hedef seç" mesajı gönderilir
2. Client'ta seçim UI açılır (oyuncu listesi, arsa listesi vb.)
3. Oyuncu seçim yapar
4. Client → Server: Seçilen hedef gönderilir
5. Server event'i uygular

### 12.5 %50 Dağıtım Algoritması
```lua
local function distributeRandomly(playerData, allPlayers)
    local totalToDistribute = math.floor(playerData.money * 0.5)
    local otherPlayers = getOtherPlayers(playerData, allPlayers)
    local remaining = totalToDistribute
    
    for i, other in ipairs(otherPlayers) do
        if i == #otherPlayers then
            -- Son oyuncuya kalanı ver
            EconomyManager.transfer(playerData, other, remaining)
        else
            local share = math.random(0, remaining)
            EconomyManager.transfer(playerData, other, share)
            remaining = remaining - share
        end
    end
end
```

## Tamamlanma Kriterleri
- [ ] Rastgele kart çekme çalışıyor
- [ ] 15 event'in tamamı uygulanmış
- [ ] Hedef seçme UI çalışıyor
- [ ] Para dağıtım doğru çalışıyor
- [ ] how_to_use.md güncellendi
