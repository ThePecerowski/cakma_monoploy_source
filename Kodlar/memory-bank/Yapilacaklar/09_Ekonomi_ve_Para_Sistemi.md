# Aşama 9 - Ekonomi ve Para Sistemi

## Amaç
Oyuncu para yönetimini sağlamak. Para negatife düşebilir.

## Yapılacaklar

### 9.1 Para Yönetim Modülü
```lua
local EconomyManager = {}

-- Para ekle
function EconomyManager.addMoney(playerData, amount)
    playerData.money = playerData.money + amount
    -- UI güncelle
    UpdateUI:FireClient(player, "UpdateMoney", playerData.money)
end

-- Para çıkar (negatife inebilir)
function EconomyManager.removeMoney(playerData, amount)
    playerData.money = playerData.money - amount
    -- UI güncelle
    UpdateUI:FireClient(player, "UpdateMoney", playerData.money)
end

-- Oyuncudan oyuncuya transfer
function EconomyManager.transfer(fromPlayer, toPlayer, amount)
    EconomyManager.removeMoney(fromPlayer, amount)
    EconomyManager.addMoney(toPlayer, amount)
end

-- Yeterli para kontrolü (bilgi amaçlı, zorunlu değil çünkü negatife inebilir)
function EconomyManager.canAfford(playerData, amount)
    return playerData.money >= amount
end

return EconomyManager
```

### 9.2 Başlangıç Parası
- Oyun başladığında her oyuncuya `GameConfig.startingMoney` kadar para verilir
- Varsayılan: 15000 TL (GameConfig'den ayarlanabilir)

### 9.3 Para Akışları
| Durum | İşlem |
|-------|-------|
| Arsa satın alma | Oyuncudan sisteme para çıkar |
| Kira ödeme | Oyuncudan arsa sahibine transfer |
| Fabrika kira | Oyuncudan fabrika sahibine transfer |
| Şans kartı kazanma | Sisteme para eklenir |
| Şans kartı kaybetme | Sistemden para çıkar |
| Şans kartı dağıtım | Oyuncudan diğer oyunculara dağıtılır |

### 9.4 Negatif Bakiye
- Oyuncunun parası 0'ın altına düşebilir
- Negatif bakiye durumunda UI'da para kırmızı renkte gösterilir
- Oyuncu negatif bakiyede olsa bile oynamaya devam eder

### 9.5 Para UI Gösterimi
- Her oyuncunun parası ekranda sürekli görünür
- Para değişimlerinde animasyonlu güncelleme (+1000 yeşil, -1000 kırmızı)

## Tamamlanma Kriterleri
- [ ] Para ekleme/çıkarma çalışıyor
- [ ] Transfer işlemleri çalışıyor
- [ ] Negatif bakiye destekleniyor
- [ ] UI'da para gösterimi çalışıyor
- [ ] how_to_use.md güncellendi
