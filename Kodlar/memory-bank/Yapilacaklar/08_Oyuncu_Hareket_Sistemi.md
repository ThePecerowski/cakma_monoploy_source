# Aşama 8 - Oyuncu Hareket Sistemi

## Amaç
Zar sonucuna göre oyuncu taşını tahta üzerinde adım adım ilerletmek.

## Yapılacaklar

### 8.1 Taş Hareketi Mantığı
- Oyuncunun taşı, zar toplamı kadar adım SIRAYLA ilerler
- Her adımda taş bir sonraki tile'ın pozisyonuna hareket eder (animasyonlu)
- Son adımda durur ve o tile'ın işlemi başlatılır

### 8.2 Hareket Algoritması (Server)
```lua
local function movePlayer(playerData, diceTotal)
    local startIndex = playerData.currentIndex
    local targetIndex = (startIndex + diceTotal) % BoardData.totalTiles
    
    -- Adım adım ilerle
    for step = 1, diceTotal do
        local nextIndex = (startIndex + step) % BoardData.totalTiles
        -- Her adım için client'a animasyon komutu gönder
        UpdateUI:FireAllClients("MoveStep", playerData.userId, nextIndex)
        task.wait(0.3) -- Adımlar arası bekleme
    end
    
    -- Son pozisyonu kaydet
    playerData.currentIndex = targetIndex
    
    -- Gelinen alanı işle
    local tileData = BoardData.tiles[targetIndex]
    processTile(playerData, tileData)
end
```

### 8.3 Taş Animasyonu (Client)
```lua
-- Client tarafında taşın fiziksel hareketi
local function animatePieceMove(pieceModel, targetTile)
    local targetPosition = workspace.GameBoard["Tile_" .. targetTile].Position
    -- TweenService ile yumuşak hareket
    local tween = TweenService:Create(pieceModel.PrimaryPart, TweenInfo.new(0.25), {
        Position = targetPosition + Vector3.new(0, 1, 0) -- Tile üstünde dur
    })
    tween:Play()
    tween.Completed:Wait()
end
```

### 8.4 Taş Modelleri
- Her oyuncunun farklı renkte bir taşı olacak
- Taşlar Workspace.GameBoard altında spawn edilir
- Taş pozisyonları server tarafından kontrol edilir

### 8.5 Başlangıç Noktasından Geçme
- Oyuncu tahtayı tam tur atıp başlangıçtan geçerse bonus para alabilir (opsiyonel)

## Tamamlanma Kriterleri
- [ ] Taş adım adım ilerliyor
- [ ] Hareket animasyonu düzgün çalışıyor
- [ ] Döngüsel hareket (son index → ilk index) çalışıyor
- [ ] Tüm oyuncular hareketi görüyor
- [ ] how_to_use.md güncellendi
