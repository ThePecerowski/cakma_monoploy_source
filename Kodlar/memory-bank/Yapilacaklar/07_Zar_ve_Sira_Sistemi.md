# Aşama 7 - Zar ve Sıra Sistemi

## Amaç
Oyuncuların sırasını rastgele belirlemek ve zar atma mekaniklerini oluşturmak.

## Yapılacaklar

### 7.1 Sıra Belirleme
- Oyun başladığında tüm oyuncuların sırası rastgele belirlenir
- `math.random` ve Fisher-Yates shuffle algoritması kullanılır
- Sıra bilgisi tüm oyunculara bildirilir

```lua
local function shuffleTurnOrder(players)
    local order = {}
    for i, player in ipairs(players) do
        order[i] = player
    end
    -- Fisher-Yates shuffle
    for i = #order, 2, -1 do
        local j = math.random(1, i)
        order[i], order[j] = order[j], order[i]
    end
    return order
end
```

### 7.2 Zar Atma Mekaniği
- Sırası gelen oyuncuya "Zar At" butonu gösterilir
- Oyuncu butona basınca Client → Server: `RollDice` RemoteEvent
- **Zar değeri SUNUCU tarafında hesaplanır** (hile önleme)
- 2 zar atılır, her biri 1-6 arası rastgele
- Toplam değer hesaplanır ve tüm oyunculara bildirilir

```lua
local function rollDice()
    local dice1 = math.random(1, 6)
    local dice2 = math.random(1, 6)
    return dice1, dice2, dice1 + dice2
end
```

### 7.3 Sıra Döngüsü
```
1. currentTurnIndex = 1 ile başla
2. Sırası gelen oyuncuya "Zar At" UI göster
3. Oyuncu zarı atar
4. Zar sonucu işlenir (hareket, alan işlemi)
5. Tur sonu: currentTurnIndex = (currentTurnIndex % playerCount) + 1
6. Hapiste olan oyuncu atlanmaz, hapishane seçenekleri sunulur
7. Adım 2'ye dön
```

### 7.4 Zar Animasyonu (Client)
- Zar atıldığında UI üzerinde veya 3D olarak zar animasyonu gösterilir
- Animasyon bittikten sonra gerçek sonuç gösterilir
- Tüm oyuncular animasyonu görür

### 7.5 Script Yapısı
```
ServerScriptService/
└── TurnManager.lua       -- Sıra ve zar yönetimi (server)

StarterPlayerScripts/
└── DiceClient.lua        -- Zar UI ve animasyon (client)
```

## Tamamlanma Kriterleri
- [ ] Rastgele sıra belirleme çalışıyor
- [ ] Zar atma sunucu tarafında hesaplanıyor
- [ ] Sıra döngüsü doğru çalışıyor
- [ ] Zar animasyonu görünüyor
- [ ] how_to_use.md güncellendi
