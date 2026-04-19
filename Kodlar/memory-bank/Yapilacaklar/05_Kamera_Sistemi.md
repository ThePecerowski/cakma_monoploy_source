# Aşama 5 - Kamera Sistemi

## Amaç
Tüm oyunculara çapraz kuş bakışı Monopoly kamera açısı sağlamak.

## Yapılacaklar

### 5.1 Kamera Ayarları
- Oyun başladığında her oyuncunun kamerası sabitlenir
- Kamera tipi: `Enum.CameraType.Scriptable` olarak ayarlanır
- Bakış açısı: Tahtaya çapraz yukarıdan bakış (isometric benzeri)

### 5.2 Kamera Pozisyonu Hesaplama
```lua
-- Tahtanın merkez noktası belirlenir
local boardCenter = Vector3.new(0, 0, 0) -- Tahtanın merkezi

-- Kamera yukarıda ve çaprazda konumlandırılır
local cameraOffset = Vector3.new(50, 80, 50) -- Ayarlanabilir değerler
local cameraPosition = boardCenter + cameraOffset

-- Kamera tahtanın merkezine bakar
camera.CFrame = CFrame.new(cameraPosition, boardCenter)
```

### 5.3 Kamera Kilitleme
- Oyuncu kamerayı hareket ettiremez
- Mouse scroll ile zoom desteği OPSİYONEL (ilk aşamada sabit)
- Karakter kamerası devre dışı bırakılır

### 5.4 Script Konumu
```
StarterPlayerScripts/
└── CameraController.lua  -- Kamera yönetimi
```

### 5.5 Uygulama
```lua
local camera = workspace.CurrentCamera
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Oyun başladığında tetiklenir
local function setupGameCamera()
    camera.CameraType = Enum.CameraType.Scriptable
    local boardCenter = workspace.GameBoard.Center.Position -- Tahta merkezi
    local offset = Vector3.new(50, 80, 50)
    camera.CFrame = CFrame.new(boardCenter + offset, boardCenter)
end
```

## Tamamlanma Kriterleri
- [ ] Kamera çapraz kuş bakışına ayarlanıyor
- [ ] Oyuncu kamerayı hareket ettiremiyor
- [ ] Tüm oyuncular aynı açıdan görüyor
- [ ] how_to_use.md güncellendi
