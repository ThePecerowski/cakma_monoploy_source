# Aşama 13 - Hapishane Sistemi

## Amaç
Hapishane mekaniğini oluşturmak: hapse düşme, çıkış yöntemleri.

## Yapılacaklar

### 13.1 Hapse Düşme Koşulları
1. Oyuncu `go_to_jail` tipindeki alana geldiğinde
2. Şans kartı ile başka bir oyuncu tarafından gönderildiğinde

### 13.2 Hapse Düşme İşlemi
```lua
local function sendToJail(playerData)
    playerData.isInJail = true
    -- Oyuncunun index'ini hapishane alanına taşı
    local jailIndex = findTileByType("jail")
    playerData.currentIndex = jailIndex
    -- Taşı hapishane pozisyonuna animasyonla taşı
    UpdateUI:FireAllClients("MoveToJail", playerData.userId, jailIndex)
end
```

### 13.3 Hapiste Sıra Geldiğinde
Oyuncu hapisteyken sırası gelirse:
- Oyuncu para kaybetmez, bir şey kazanmaz
- İki seçenek UI olarak sunulur:
  1. **Para ile çık**: Belirlenen miktarı ödeyerek çık (örn: 2000 TL)
  2. **Zar ile çık**: Zar at, 6 gelirse çık

### 13.4 Hapisten Çıkış
```lua
local function handleJailTurn(playerData)
    -- Client'a hapishane seçeneklerini gönder
    UpdateUI:FireClient(player, "ShowJailOptions", {
        bailCost = GameConfig.jailBailCost, -- örn: 2000
    })
    
    -- Client'tan seçim beklenir
end

-- Para ile çıkış
local function payBail(playerData)
    EconomyManager.removeMoney(playerData, GameConfig.jailBailCost)
    playerData.isInJail = false
    -- Normal tur devam eder, oyuncu zar atar
end

-- Zar ile çıkış denemesi
local function tryDiceEscape(playerData)
    local dice1, dice2, total = rollDice()
    UpdateUI:FireAllClients("DiceRolled", playerData.userId, dice1, dice2)
    
    if dice1 == 6 or dice2 == 6 then
        -- Zarlardan biri 6 geldi, çıkış başarılı
        playerData.isInJail = false
        -- Zar toplamı kadar ilerle
        movePlayer(playerData, total)
    else
        -- Çıkış başarısız, sıra bir sonraki oyuncuya geçer
        UpdateUI:FireClient(player, "JailEscapeFailed")
    end
end
```

### 13.5 Hapishane UI
- Hapiste olan oyuncunun taşı hapishane bölgesinde görünür
- Sıra geldiğinde iki buton gösterilir:
  - "Para ile Çık (2000 TL)"
  - "Zar At (6 gelirse çık)"

## Tamamlanma Kriterleri
- [ ] Hapse düşme çalışıyor
- [ ] Para ile çıkış çalışıyor
- [ ] Zar ile çıkış çalışıyor
- [ ] Hapishane UI gösteriliyor
- [ ] how_to_use.md güncellendi
