# How To Use — Roblox Studio Kurulum Kılavuzu

Bu dosya, yazılan her script için Roblox Studio'da hangi adımların atılması gerektiğini açıklar.

---

## Aşama 1 & 2 — Proje Altyapısı ve Veri Yapıları

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `ReplicatedStorage/Modules/GameConfig.lua` | ReplicatedStorage > Modules > **GameConfig** | ModuleScript |
| `ReplicatedStorage/Modules/BoardData.lua` | ReplicatedStorage > Modules > **BoardData** | ModuleScript |
| `ReplicatedStorage/Modules/Types.lua` | ReplicatedStorage > Modules > **Types** | ModuleScript |
| `ServerScriptService/RemoteSetup.server.lua` | ServerScriptService > **RemoteSetup** | Script |

---

### Adım Adım Studio Kurulumu

#### 1. Klasör Yapısını Oluştur

**ReplicatedStorage** altında:
1. `Remotes` adında bir **Folder** ekle
2. `Remotes` içine `RoomEvents`, `GameEvents`, `UIEvents` adında 3 adet **Folder** ekle
3. `Modules` adında bir **Folder** ekle

**ServerStorage** altında:
1. `RoomData` adında bir **Folder** ekle *(oda verileri burada tutulacak)*
2. `PlayerData` adında bir **Folder** ekle *(oyuncu verileri burada tutulacak)*
3. `TileStates` adında bir **Folder** ekle *(tahta alan durumları burada tutulacak)*

#### 2. ModuleScript'leri Ekle

`ReplicatedStorage > Modules` klasörüne 3 adet **ModuleScript** ekle:

- **GameConfig** → `src/ReplicatedStorage/Modules/GameConfig.lua` içeriğini yapıştır
- **BoardData** → `src/ReplicatedStorage/Modules/BoardData.lua` içeriğini yapıştır
- **Types** → `src/ReplicatedStorage/Modules/Types.lua` içeriğini yapıştır

> Her ModuleScript'e sağ tıkla → Properties → Name alanını yukarıdaki isimlerle eşleştir.

#### 3. RemoteSetup Script'ini Ekle

`ServerScriptService` içine bir **Script** (sunucu tipi) ekle:
- Adını **RemoteSetup** yap
- `src/ServerScriptService/RemoteSetup.server.lua` içeriğini yapıştır
- Bu script oyun başlarken otomatik çalışır ve tüm RemoteEvent/RemoteFunction nesnelerini oluşturur

#### 4. Doğrulama

Oyunu Play ile başlat. Output penceresinde şu mesajı görmelisin:
```
[RemoteSetup] Tüm Remote nesneleri başarıyla oluşturuldu.
```
`ReplicatedStorage > Remotes` altında 3 klasör ve içlerinde Remote nesneleri oluşmuş olmalı.

---

### Diğer Modüllere Erişim (require)

Yazılan tüm modüller hem Server hem Client tarafından şöyle çağrılır:

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local BoardData  = require(ReplicatedStorage.Modules.BoardData)
local Types      = require(ReplicatedStorage.Modules.Types)
```

Remote nesnelerine erişim:
```lua
local Remotes    = ReplicatedStorage.Remotes
local UpdateUI   = Remotes.UIEvents.UpdateUI          -- RemoteEvent
local CreateRoom = Remotes.RoomEvents.CreateRoom      -- RemoteFunction
```

---

## Aşama 3 & 4 — Oda Sistemi ve Oyun Başlangıcı

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `ServerScriptService/RoomManager.server.lua` | ServerScriptService > **RoomManager** | Script |
| `ServerScriptService/GameStarter.server.lua` | ServerScriptService > **GameStarter** | Script |
| `StarterPlayerScripts/RoomClient.client.lua` | StarterPlayerScripts > **RoomClient** | LocalScript |

---

### Adım Adım Studio Kurulumu

#### 1. Server Scriptlerini Ekle

`ServerScriptService` içine iki adet **Script** ekle:
- **RoomManager** → `src/ServerScriptService/RoomManager.server.lua` içeriğini yapıştır
- **GameStarter** → `src/ServerScriptService/GameStarter.server.lua` içeriğini yapıştır

> Script çalışma sırası önemli: RemoteSetup en önce çalışır. Roblox Studio'da Script'lerin `RunContext` = `Server` olduğundan emin ol.

#### 2. Client Scriptini Ekle

`StarterPlayerScripts` içine bir **LocalScript** ekle:
- **RoomClient** → `src/StarterPlayerScripts/RoomClient.client.lua` içeriğini yapıştır

#### 3. UI Elemanlarını Oluştur

`StarterGui` içine `MonopolyGui` adında bir **ScreenGui** ekle. Altına şu **Frame**'leri oluştur:

**MainMenu** (Frame)
- `CreateRoomBtn` — TextButton ("Oda Aç")
- `JoinRoomBtn` — TextButton ("Odaya Katıl")

**CreateRoomPanel** (Frame, başlangıçta Visible = false)
- `PlayerCountSelector` — Frame (içine "2", "3", "4" yazan 3 adet TextButton)
- `PasswordInput` — TextBox
- `StartBtn` — TextButton ("Başlat")
- `BackBtn` — TextButton ("Geri")
- `ErrorLabel` — TextLabel (başlangıçta boş)

**JoinRoomPanel** (Frame, başlangıçta Visible = false)
- `PasswordInput` — TextBox
- `JoinBtn` — TextButton ("Gir")
- `BackBtn` — TextButton ("Geri")
- `ErrorLabel` — TextLabel (başlangıçta boş)

**WaitingRoom** (Frame, başlangıçta Visible = false)
- `PlayerList` — ScrollingFrame (oyuncu listesi için)
- `CountdownLabel` — TextLabel (geri sayım metni)
- `StartGameBtn` — TextButton ("Oyunu Başlat") — başlangıçta Visible = false

#### 4. Workspace'e GameArea Ekle

`Workspace` altında `GameArea` adında bir **Model** veya **Folder** oluştur. İçine oyuncu sayısı kadar spawn noktası ekle:
- `Spawn1` — Part (oyuncu 1 spawn pozisyonu, Anchored = true)
- `Spawn2` — Part (oyuncu 2 spawn pozisyonu, Anchored = true)
- `Spawn3` — Part (oyuncu 3 spawn pozisyonu, Anchored = true)
- `Spawn4` — Part (oyuncu 4 spawn pozisyonu, Anchored = true)

> Part'ları tahtanın kenarına, oyuncuların oturacağı konumlara yerleştir.

#### 5. Script Çalışma Sırası

```
1. RemoteSetup   → Remote nesnelerini oluşturur
2. RoomManager   → Oda mantığını başlatır
3. GameStarter   → Geri sayım ve oyun başlatma hazır
4. RoomClient    → Client UI hazır (LocalScript)
```

#### 6. Doğrulama

1. Studio > Test > Start (2 oyuncu) ile test et
2. Oyuncu 1: Oda aç → şifre belirle → Başlat
3. Oyuncu 2: Odaya Katıl → aynı şifreyi gir
4. Bekleme odasında her iki oyuncunun adı görünmeli
5. Sayı dolunca 30 saniyelik geri sayım başlamalı
6. Kurucu "Oyunu Başlat" butonuna basınca oyuncular GameArea'ya taşınmalı
7. Output'ta `[GameStarter] Oyun başladı!` mesajı görünmeli

---

## Aşama 5 & 6 — Kamera Sistemi ve Tahta/Yol Sistemi

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `StarterPlayerScripts/CameraController.client.lua` | StarterPlayerScripts > **CameraController** | LocalScript |
| `ServerScriptService/BoardSetup.server.lua` | ServerScriptService > **BoardSetup** | Script |
| `ServerScriptService/TileProcessor.server.lua` | ServerScriptService > **TileProcessor** | Script |

---

### Adım Adım Studio Kurulumu

#### 1. CameraController LocalScript'i Ekle

`StarterPlayerScripts` içine bir **LocalScript** ekle:
- Adını **CameraController** yap
- `src/StarterPlayerScripts/CameraController.client.lua` içeriğini yapıştır
- Sunucudan `GameStarted` eventi geldiğinde otomatik devreye girer

#### 2. BoardSetup ve TileProcessor Script'lerini Ekle

`ServerScriptService` içine iki adet **Script** ekle:
- **BoardSetup** → `src/ServerScriptService/BoardSetup.server.lua` içeriğini yapıştır
- **TileProcessor** → `src/ServerScriptService/TileProcessor.server.lua` içeriğini yapıştır

#### 3. Workspace'e GameBoard Modeli Ekle

`Workspace` altında `GameBoard` adında bir **Model** oluştur. İçine şunları ekle:

- **Center** — Part (tahta merkezi, `Anchored = true`, görünmez yapılabilir `Transparency = 1`)
  - Kameranın baktığı nokta burası. Tahtanın tam ortasına koy.

- **Tile_0** ile **Tile_39** arası 40 adet Part (her alan için)
  - Adlandırma: `Tile_0`, `Tile_1`, `Tile_2`, ... `Tile_39`
  - Hepsi `Anchored = true`
  - Monopoly tahtası düzeninde kare şeklinde diz:
    - index 0–9: alt kenar (soldan sağa)
    - index 10–19: sağ kenar (aşağıdan yukarı)
    - index 20–29: üst kenar (sağdan sola)
    - index 30–39: sol kenar (yukarıdan aşağı)

> Tile Part'larının boyutları eşit olsun (örn. 6x0.5x6). Aralarında boşluk bırakma.

#### 4. Kamera Ofset Ayarı

`CameraController.client.lua` dosyasındaki `CAMERA_CONFIG` tablosunu tahtanın boyutuna göre ayarla:
```lua
local CAMERA_CONFIG = {
    boardCenterName = "Center",
    offsetX = 55,   -- Tahtanın yarı genişliği + biraz fazlası
    offsetY = 85,   -- Yükseklik (daha yüksek = daha uzaktan bakar)
    offsetZ = 55,   -- Tahtanın yarı derinliği + biraz fazlası
    tweenDuration = 1.5,
}
```

#### 5. Doğrulama

1. Oyunu başlat — `[BoardSetup] 40 alan başlatıldı.` mesajı Output'ta görünmeli
2. GameStarted eventi tetiklendiğinde kamera çapraz kuş bakışına geçmeli
3. Oyuncu mouse scroll veya sürükleme ile kamerayı hareket ettiremez olmalı
4. `TileProcessor.moveAndProcess(playerData, player, diceTotal)` çağrıldığında
   `MoveStep` eventleri client'lara ulaşmalı

---

## Aşama 7 & 8 — Zar/Sıra Sistemi ve Oyuncu Hareket Sistemi

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `ServerScriptService/TurnManager.server.lua` | ServerScriptService > **TurnManager** | Script |
| `ServerScriptService/PieceManager.server.lua` | ServerScriptService > **PieceManager** | Script |
| `StarterPlayerScripts/DiceClient.client.lua` | StarterPlayerScripts > **DiceClient** | LocalScript |

---

### Adım Adım Studio Kurulumu

#### 1. Server Script'lerini Ekle

`ServerScriptService` içine iki adet **Script** ekle:
- **TurnManager** → `src/ServerScriptService/TurnManager.server.lua`
- **PieceManager** → `src/ServerScriptService/PieceManager.server.lua`

#### 2. Client Script'i Ekle

`StarterPlayerScripts` içine bir **LocalScript** ekle:
- **DiceClient** → `src/StarterPlayerScripts/DiceClient.client.lua`

#### 3. GameHUD UI Elemanlarını Ekle

`StarterGui > MonopolyGui > GameHUD` (Frame) altına şu elemanları oluştur:

- **RollDiceBtn** — TextButton ("Zar At"), başlangıçta `Visible = false`
- **TurnLabel** — TextLabel (kimin sırası), başta boş
- **DiceDisplay** — Frame (zar gösterimi)
  - **Dice1Label** — TextLabel (1. zar değeri)
  - **Dice2Label** — TextLabel (2. zar değeri)

> DiceDisplay boyutu örn. `UDim2.new(0, 100, 0, 50)`. TweenService büyütme/küçültme animasyonu için boyutun Scale bazlı olmaması gerekir (Offset kullan).

#### 4. Taş Modelleri

Taşlar `PieceManager` tarafından otomatik oluşturulur ve `Workspace > GameBoard` altına `Piece_{userId}` adıyla eklenir. Ek bir Studio kurulumu gerekmez.

#### 5. Script Bağımlılıkları

```
GameStarter  →  TurnManager.startTurns()
TurnManager  →  PieceManager.spawnAll() + TileProcessor.moveAndProcess()
TileProcessor →  PieceManager.movePieceTo()
```

#### 6. Doğrulama

1. Oyun başladığında Output'ta `[PieceManager] N taş oluşturuldu.` görünmeli
2. İlk oyuncuya "Zar At" butonu görünmeli, diğerlerine görünmemeli
3. "Zar At"a basınca:
   - Spinner animasyonu çalışmalı, ardından gerçek değerler gösterilmeli
   - Taş adım adım ilerlemeli (her adım arasında ~0.3 sn)
4. Sıra otomatik olarak bir sonraki oyuncuya geçmeli
5. Hapisteki oyuncuya "Zar At" yerine hapishane seçenekleri görünmeli

---

## Aşama 9 & 10 — Ekonomi Sistemi ve Arsa/Fabrika Sistemi

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `ServerScriptService/EconomyManager.server.lua` | ServerScriptService > **EconomyManager** | Script |
| `ServerScriptService/PropertyManager.server.lua` | ServerScriptService > **PropertyManager** | Script |
| `StarterPlayerScripts/MoneyUI.client.lua` | StarterPlayerScripts > **MoneyUI** | LocalScript |

> **Not:** Bu aşamadan itibaren `TileProcessor.server.lua` güncellendi. Eski içeriğin üzerine yaz.

---

### Adım Adım Studio Kurulumu

#### 1. Server Script'lerini Ekle

`ServerScriptService` içine iki adet **Script** ekle:
- **EconomyManager** → `src/ServerScriptService/EconomyManager.server.lua`
- **PropertyManager** → `src/ServerScriptService/PropertyManager.server.lua`

> `PropertyManager`, `EconomyManager`'ı ve `GameStarter`'ı `require` eder. Roblox, aynı service içindeki Script'leri `require` ile birbirine bağlamak için `script.Parent.ModülAdı` sözdizimini kullanır. Script'lerin **adları** `require` içindeki adla birebir eşleşmeli.

#### 2. Client Script'i Ekle

`StarterPlayerScripts` içine bir **LocalScript** ekle:
- **MoneyUI** → `src/StarterPlayerScripts/MoneyUI.client.lua`

#### 3. TileProcessor'ı Güncelle

`ServerScriptService > TileProcessor` script'inin içeriğini `src/ServerScriptService/TileProcessor.server.lua` ile **tamamen değiştir**. Bu versiyonda:
- `EconomyManager` ve `ChanceManager` stub'ları kaldırıldı
- Arsa/fabrika işlemleri `PropertyManager.offerBuy()` ve `PropertyManager.handleOwnedTile()` üzerinden çalışıyor

#### 4. MonopolyGui UI Elemanlarını Oluştur

`StarterGui > MonopolyGui > GameHUD` (Frame) altına şu elemanları ekle:

**MoneyDisplay** (Frame)
- Boyut örn. `UDim2.new(0, 220, 1, 0)` — sol kenara sabitlenebilir
- `UIListLayout` ekle (dikey liste için)
- Para label'ları `MoneyUI.client.lua` tarafından dinamik oluşturulur (`Money_{userId}`)

**Notification** (Frame, başlangıçta `Visible = false`)
- Konumu: ekranın üstüne sabitle
- **Label** — TextLabel (bildirim metni)

`StarterGui > MonopolyGui` altına şu Frame'leri ekle:

**BuyPopup** (Frame, başlangıçta `Visible = false`)
- Konumu: ekran ortası
- **TitleLabel** — TextLabel (alan adı)
- **CostLabel** — TextLabel (fiyat)
- **RentLabel** — TextLabel (kira miktarı)
- **ConfirmBtn** — TextButton ("Satın Al")
- **PassBtn** — TextButton ("Geç")

**RentPopup** (Frame, başlangıçta `Visible = false`)
- Konumu: ekran ortası
- **InfoLabel** — TextLabel (kira bilgisi + el değiştirme açıklaması)
- **BuyFromOwnerBtn** — TextButton ("Satın Al")
- **CloseBtn** — TextButton ("Kapat")

#### 5. Script Bağımlılıkları

```
TileProcessor  →  PropertyManager.offerBuy() / handleOwnedTile()
PropertyManager →  EconomyManager.transfer() / removeMoney()
PropertyManager →  BoardSetup.setOwner() / getTile()
PropertyManager →  GameStarter.getPlayerData()
EconomyManager  →  UpdateUI:FireClient / FireAllClients
MoneyUI         →  UpdateUI.OnClientEvent ("MoneyUpdatedAll", "ShowBuyOption", "RentPaid", ...)
MoneyUI         →  BuyProperty:FireServer / BuyFromOwner:FireServer
```

#### 6. Doğrulama

1. Oyun başladığında `GameHUD > MoneyDisplay` içinde her oyuncunun ismi ve `15000 TL` görünmeli
2. Boş bir arsaya gelindiğinde **BuyPopup** açılmalı
   - "Satın Al" → para azalmalı, bildirim çıkmalı
   - "Geç" → popup kapanmalı
3. Başkasının arsasına gelindiğinde:
   - Kira otomatik düşmeli (sunucu hesaplar)
   - **RentPopup** açılmalı, arsa ise "Satın Al" butonu görünmeli, fabrika ise görünmemeli
4. Para negatife düştüğünde label kırmızıya dönmeli
5. Output'ta `[Economy]` ve `[PropertyManager]` log satırları görünmeli

---

## Aşama 11 & 12 — Fabrika Sistemi ve Şans Kartları

### Aşama 11 Hakkında Not

Fabrika sistemi, **Aşama 10'da yazılan PropertyManager.server.lua** içinde tamamen kapsanmaktadır:
- Boş fabrikaya gelindiğinde `PropertyManager.offerBuy()` → BuyPopup açılır (`isFactory=true`)
- Dolu fabrikaya gelindiğinde `PropertyManager.handleOwnedTile()` → kira ödenir, `canBuy=false` gönderilir
- `BuyFromOwner` isteğinde fabrika el değiştirme sunucu tarafında engellenir
- Şans kartıyla fabrika transferi Aşama 12'de `ChanceManager` üzerinden yapılır

Aşama 11 için ekstra dosya veya Studio kurulumu gerekmemektedir.

---

### Aşama 12 — Şans Kartları

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `ServerScriptService/ChanceManager.server.lua` | ServerScriptService > **ChanceManager** | Script |
| `StarterPlayerScripts/ChanceCardClient.client.lua` | StarterPlayerScripts > **ChanceCardClient** | LocalScript |

> **Not:** `TileProcessor.server.lua` güncellendi — chance stub kaldırıldı, `ChanceManager.drawAndApply()` çağrısı eklendi. Eski içeriğin üzerine yaz.

---

### Adım Adım Studio Kurulumu

#### 1. Server Script'i Ekle

`ServerScriptService` içine bir **Script** ekle:
- **ChanceManager** → `src/ServerScriptService/ChanceManager.server.lua`

#### 2. Client Script'i Ekle

`StarterPlayerScripts` içine bir **LocalScript** ekle:
- **ChanceCardClient** → `src/StarterPlayerScripts/ChanceCardClient.client.lua`

#### 3. TileProcessor'ı Güncelle

`ServerScriptService > TileProcessor` içeriğini güncel `src/ServerScriptService/TileProcessor.server.lua` ile değiştir.

#### 4. MonopolyGui — Şans Kartı UI Elemanları

`StarterGui > MonopolyGui` altına şu Frame'leri ekle:

**ChanceCardPanel** (Frame, başlangıçta `Visible = false`)
- Konumu: ekran ortası/üstü
- **DrawerLabel** — TextLabel (kimin çektiği)
- **DescLabel** — TextLabel (kart açıklaması)
- **CloseBtn** — TextButton ("Tamam")

**ChanceTargetPanel** (Frame, başlangıçta `Visible = false`)
- Konumu: ekran ortası, biraz daha büyük
- **TitleLabel** — TextLabel (kart açıklaması)
- **PlayerList** — ScrollingFrame (oyuncu butonları)
- **TileList** — ScrollingFrame (tile butonları), başlangıçta `Visible = false`
- **IndexInput** — TextBox (0-39 arası sayı girişi), başlangıçta `Visible = false`
- **ReceiverList** — ScrollingFrame (alıcı oyuncu butonları), başlangıçta `Visible = false`
- **ConfirmBtn** — TextButton ("Onayla"), başlangıçta `Active = false`, `BackgroundTransparency = 0.5`
- **CancelBtn** — TextButton ("İptal")

#### 5. Kart Listesi Özeti

| # | Kart | Hedef |
|---|------|-------|
| 1 | 1.000 TL kazan | Yok |
| 2 | Herkese 1.000 TL ver | Yok |
| 3 | Paranın %50'sini dağıt | Yok |
| 4 | Arsayı yok et | Oyuncu + Arsa tile seç |
| 5 | Arsa değerini %20 düşür | Oyuncu + Arsa tile seç |
| 6 | Arsa değerini %20 artır | Oyuncu + Arsa tile seç |
| 7 | Arsayı kendine aktar | Oyuncu + Arsa tile seç |
| 8 | Arsayı başka oyuncuya ver | Arsa tile + Alıcı oyuncu seç |
| 9 | 1.000 TL kaybet | Yok |
| 10 | Herkesten 1.000 TL al | Yok |
| 11 | Bir oyuncuyu istediğin yere taşı | Oyuncu seç + tile index (0-39) gir |
| 12 | Bir oyuncuyu hapse gönder | Oyuncu seç |
| 13 | Fabrikayı yok et | Oyuncu + Fabrika tile seç |
| 14 | Fabrikayı başka oyuncuya ver | Fabrika tile + Alıcı oyuncu seç |
| 15 | Fabrikayı kendine aktar | Oyuncu + Fabrika tile seç |

#### 6. Script Bağımlılıkları

```
TileProcessor  →  ChanceManager.drawAndApply(playerData, player)
ChanceManager  →  EconomyManager (para işlemleri)
ChanceManager  →  BoardSetup (tile owner değiştirme)
ChanceManager  →  PieceManager.snapPieceTo (kart 11, 12 için taşı taşı)
ChanceManager  →  GameStarter.getAllPlayerData()
ChanceManager  →  ChanceCardTarget (RemoteEvent, hedef cevabı bekler)
ChanceCardClient → UpdateUI.OnClientEvent ("ChanceCardDrawn", "ShowChanceTarget", ...)
ChanceCardClient → ChanceCardTarget:FireServer(cardId, targetData)
```

#### 7. Doğrulama

1. Şans kartı alanına gelindiğinde `ChanceCardPanel` herkese açılmalı
2. Hedef gerektiren kartlarda yalnızca kart çeken oyuncuya `ChanceTargetPanel` açılmalı
3. Hedef seçilip "Onayla"ya basınca:
   - Para eventleri (1,2,3,9,10) anında uygulanmalı, MoneyDisplay güncellemelı
   - Arsa/fabrika eventleri (4–8, 13–15) BoardSetup'ta değişmeli, bildirim çıkmalı
   - Taşıma eventleri (11) oyuncunun taşını ilgili tile'a götürmeli
   - Hapis eventi (12) oyuncuyu Tile_10'a taşımalı ve `isInJail=true` yapmalı
4. 30 saniye seçim yapılmazsa kart otomatik iptal olmalı
5. Output'ta `[ChanceManager]` log satırları görünmeli

---

## Aşama 13 & 14 — Hapishane Sistemi ve UI Controller

### Aşama 13 — Hapishane Sistemi

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `StarterPlayerScripts/JailClient.client.lua` | StarterPlayerScripts > **JailClient** | LocalScript |

> **Not:** `TurnManager.server.lua` güncellendi — jail "pay" stub'ı `EconomyManager.removeMoney()` çağrısına dönüştürüldü. Eski içeriğin üzerine yaz.

**Hapis düşme yolları (mevcut scriptlerde hazır):**
- `TileProcessor` → `go_to_jail` tile → `isInJail=true`, `MoveToJail` eventi
- `ChanceManager` → Kart #12 → hedef oyuncu hapise gönderilir

**Hapisten çıkış yolları (TurnManager.JailAction):**
- `"pay"` → `EconomyManager.removeMoney(jailBailCost)` → serbest, zar at
- `"dice"` → zarlardan biri `jailEscapeDiceValue (=6)` gelirse çık; gelmezse `JailEscapeFailed`

#### Studio UI — JailPanel

`StarterGui > MonopolyGui > JailPanel` (Frame, başlangıçta `Visible = false`):
- **InfoLabel** — TextLabel ("Hapisteyken sıran geldi!")
- **PayBailBtn** — TextButton ("Para ile Çık: 2000 TL")
- **RollEscBtn** — TextButton ("Zar At (6 gelirse çık)")

> Panel `UDim2.new(0, 320, 0, 160)` boyutunda ekran ortasına yerleştir.

#### Doğrulama

1. `go_to_jail` tile'a gelince taş anında Tile_10'a gitmalı, `isInJail=true`
2. Hapisteki oyuncuya sıra gelince "Zar At" yerine JailPanel açılmalı
3. "Para ile Çık" → para düşmeli, normal tur devam etmeli
4. "Zar At" → 6 gelince çıkmalı; gelmeyince `TurnLabel` bilgi verip sıra geçmeli
5. Şans kartı #12 ile başka oyuncu da hapise gönderilebilmeli

---

### Aşama 14 — UI Controller (Merkezi Panel Yönetimi)

### Gerekli Dosyalar
| Dosya (src/) | Studio'da Eklenecek Yer | Nesne Tipi |
|---|---|---|
| `StarterPlayerScripts/UIController.client.lua` | StarterPlayerScripts > **UIController** | LocalScript |

`UIController`, ayrı bir oyun mantığı içermez. Görevleri:
1. Oyun başlangıcında `MainMenu` göster
2. `GameStarted` → `GameHUD`'a geç, tüm popup'ları kapat
3. `RoomClosed` → `MainMenu`'ye dön
4. Her popup eventi geldiğinde önceki popup'ı kapatıp yenisini aç
5. `UpdateTurn` geldiğinde önceki turdan kalan `BuyPopup` / `RentPopup`'ları kapat

#### Tam MonopolyGui UI Ağacı (tüm aşamalar tamamlandığında)

```
StarterGui/
└── MonopolyGui (ScreenGui)
    │
    ├── MainMenu (Frame)
    │   ├── CreateRoomBtn
    │   └── JoinRoomBtn
    │
    ├── CreateRoomPanel (Frame, Visible=false)
    │   ├── PlayerCountSelector
    │   │   ├── Btn2, Btn3, Btn4
    │   ├── PasswordInput (TextBox)
    │   ├── StartBtn
    │   ├── BackBtn
    │   └── ErrorLabel
    │
    ├── JoinRoomPanel (Frame, Visible=false)
    │   ├── PasswordInput
    │   ├── JoinBtn
    │   ├── BackBtn
    │   └── ErrorLabel
    │
    ├── WaitingRoom (Frame, Visible=false)
    │   ├── PlayerList (ScrollingFrame)
    │   ├── CountdownLabel
    │   └── StartGameBtn
    │
    ├── GameHUD (Frame, Visible=false)
    │   ├── MoneyDisplay (Frame + UIListLayout)
    │   ├── TurnLabel
    │   ├── RollDiceBtn (Visible=false)
    │   └── DiceDisplay (Frame)
    │       ├── Dice1Label
    │       └── Dice2Label
    │
    ├── BuyPopup (Frame, Visible=false)
    │   ├── TitleLabel
    │   ├── CostLabel
    │   ├── RentLabel
    │   ├── ConfirmBtn
    │   └── PassBtn
    │
    ├── RentPopup (Frame, Visible=false)
    │   ├── InfoLabel
    │   ├── BuyFromOwnerBtn
    │   └── CloseBtn
    │
    ├── ChanceCardPanel (Frame, Visible=false)
    │   ├── DrawerLabel
    │   ├── DescLabel
    │   └── CloseBtn
    │
    ├── ChanceTargetPanel (Frame, Visible=false)
    │   ├── TitleLabel
    │   ├── PlayerList (ScrollingFrame)
    │   ├── TileList (ScrollingFrame, Visible=false)
    │   ├── IndexInput (TextBox, Visible=false)
    │   ├── ReceiverList (ScrollingFrame, Visible=false)
    │   ├── ConfirmBtn
    │   └── CancelBtn
    │
    ├── JailPanel (Frame, Visible=false)
    │   ├── InfoLabel
    │   ├── PayBailBtn
    │   └── RollEscBtn
    │
    └── Notification (Frame içinde Label — GameHUD altında)
```

#### Script Yükleme Sırası (LocalScripts)

```
1. UIController   → Panel geçişlerini yönetir (en önce yüklenmeli)
2. RoomClient     → Oda oluşturma/katılma
3. CameraController → Kamera
4. DiceClient     → Zar, sıra
5. MoneyUI        → Para göstergesi, BuyPopup, RentPopup
6. ChanceCardClient → Şans kartı
7. JailClient     → Hapishane
```

> Roblox, `StarterPlayerScripts` içindeki LocalScript'leri alfabetik sırayla çalıştırır. `UIController`'ın hepsinden önce hazır olması için önce `task.defer` kullanılır; kritik referanslar `WaitForChild` ile beklenir.

#### Doğrulama

1. Oyun açıldığında yalnızca `MainMenu` görünür, diğer tüm paneller gizli
2. Oyun başlayınca `GameHUD` görünür, `MainMenu` gizlenir
3. Bir popup açıkken `UpdateTurn` gelince önceki popup otomatik kapanır
4. Tüm geçişlerde (Fade) TweenService animasyonu çalışır
5. `RoomClosed` eventi gelince `GameHUD` kapanır, `MainMenu` açılır

---

---

## Update Sistemleri

A�a��daki 6 sistem `update.md` kapsam�nda eklenmi�tir.

---

### 1. Kamera Rotasyon Butonu

**Dosya:** `src/StarterPlayerScripts/CameraController.client.lua`

Kamera 4 farkl� k��e a��s�nda tutulabilir (KD/KB/GB/GD). Oyun ba�lay�nca `GameHUD` i�indeki **`RotateCameraBtn`** butonuna her t�klamada kamera bir sonraki a��ya kayar (0.5 sn Tween).

#### Studio'da Yap�lmas� Gerekenler

`MonopolyGui > GameHUD` alt�na:

| Ad | T�r |
|----|-----|
| `RotateCameraBtn` | TextButton |

�rnek metin: `"??"` veya `"Kamera"`

---

### 2. Area Cost � Sahipten Sat�n Alma Fiyat�

**Dosya:** `src/ServerScriptService/PropertyManager.server.lua`  
**Config:** `GameConfig.areaCostMultiplier = 1.50`

Ba�ka bir oyuncunun arsas�na k�ral�k �dendikten sonra g�sterilen "Sat�n Al" butonu art�k arsan�n anl�k maliyetinin **�1.5 kat�n�** talep eder. Bu de�er `RentPopup` i�indeki fiyat etiketine yans�t�l�r.

---

### 3. Arsa Y�kseltme Sistemi

**Dosya:** `src/ServerScriptService/PropertyManager.server.lua`  
**Config:** `GameConfig.upgradeStepPercent = 0.20`

Oyuncu kendi arsas�na geldi�inde sunucu `ShowUpgradeOption` eventi atar. �stemci bu eventle **`UpgradePopup`** panelini a�ar.

#### Studio'da Yap�lmas� Gerekenler

`MonopolyGui > GameHUD` alt�na:

| Ad | T�r | ��erik |
|----|-----|--------|
| `UpgradePopup` | Frame | Ba�lang��ta Visible=false |
| `UpgradePopup > UpgradeInfoLabel` | TextLabel | Mevcut/max maliyet bilgisi |
| `UpgradePopup > UpgradeConfirmBtn` | TextButton | "Y�kselt" |
| `UpgradePopup > UpgradeCancelBtn` | TextButton | "�ptal" |

`UpgradeConfirmBtn` � `UpgradeProperty:FireServer(tileIndex)` g�nderir.

#### Tier Sistemi

Her arsan�n `tier` de�eri (1�5) BoardData'da tan�ml�d�r. Tier, arsan�n ula�abilece�i maksimum maliyeti belirler:

| Tier | �sim | Max �arpan |
|------|------|-----------|
| 1 | �ok Ucuz | baseCost � 2.0 |
| 2 | Orta Ucuz | baseCost � 2.5 |
| 3 | Orta Maliyet | baseCost � 3.0 |
| 4 | Y�ksek Maliyet | baseCost � 3.5 |
| 5 | A��r� Y�ksek Maliyet | baseCost � 4.0 |

Her y�kseltme ad�m� `baseCost � 0.20` TL maliyet ta��r.

#### Sunucu Olaylar�

| Olay | Y�n | A��klama |
|------|-----|---------|
| `ShowUpgradeOption` | S�C | Y�kseltme popup verisi |
| `PropertyUpgraded` | S�Herkese | Y�kseltme tamamland� |
| `UpgradeMaxReached` | S�C | Maksimuma ula��ld� uyar�s� |
| `UpgradeNotEnoughMoney` | S�C | Para yetersiz uyar�s� |

---

### 4. �flas ve Kazanma Ko�ulu

**Dosya:** `src/ServerScriptService/BankruptcyManager.server.lua`

Her para de�i�iminden sonra `BankruptcyManager.checkBankruptcy(playerData, player)` �a�r�l�r.

#### Ak��

```
Para < 0?
  +�� Toplam m�lk de�eri ? bor�?
  -     L�� Evet � ShowForceSell (zorunlu sat�� ekran�)
  L�� Hay�r � handleBankruptcy() � PlayerBankrupt � (1 oyuncu kald�ysa) GameOver
```

#### Studio'da Yap�lmas� Gerekenler

`MonopolyGui > GameHUD` alt�na:

| Ad | T�r | ��erik |
|----|-----|--------|
| `ForceSellPanel` | Frame | Ba�lang��ta Visible=false |
| `ForceSellPanel > DebtLabel` | TextLabel | Bor� miktar� |
| `ForceSellPanel > PropertyList` | ScrollingFrame | Sat�labilir m�lk listesi |

Her m�lk sat�r�na `SellProperty:FireServer(tileIndex)` ba�l� buton eklenmeli.

#### Sunucu Olaylar�

| Olay | Y�n | A��klama |
|------|-----|---------|
| `ShowForceSell` | S�C | Zorunlu sat�� listesi |
| `PlayerBankrupt` | S�Herkese | Oyuncu iflas etti |
| `YouAreBankrupt` | S�C | Kendi iflas�n� bildir |
| `GameOver` | S�Herkese | `{ winnerId, winnerName }` |

---

### 5. Takas Sistemi

**Sunucu:** `src/ServerScriptService/TradeManager.server.lua`  
**�stemci:** `src/StarterPlayerScripts/TradeClient.client.lua`

#### Studio'da Yap�lmas� Gerekenler

`MonopolyGui > GameHUD` alt�na:

| Ad | T�r | A��klama |
|----|-----|---------|
| `TradeBtn` | TextButton | "?? Takas" � Her zaman g�r�n�r |
| `TradePanel` | Frame | Ba�lang��ta Visible=false |
| `TradePanel > TradePanelClose` | TextButton | Paneli kapat |
| `TradePanel > OfferSection` | Frame | Teklif et formu |
| `OfferSection > TargetScroll` | ScrollingFrame | Oyuncu listesi |
| `OfferSection > SelectedPlayerLabel` | TextLabel | Se�ili oyuncu |
| `OfferSection > PropScroll` | ScrollingFrame | Arsa listesi |
| `OfferSection > SelectedPropLabel` | TextLabel | Se�ili arsa |
| `OfferSection > PriceInput` | TextBox | Fiyat giri�i |
| `OfferSection > SendOfferBtn` | TextButton | "Teklifi G�nder" |
| `TradePanel > OffersScroll` | ScrollingFrame | Aktif teklifler |

#### RemoteEvent'ler

| Event | Y�n | Parametre |
|-------|-----|---------|
| `TradeOffer` | C�S | `targetUserId, tileIndex, price` |
| `AcceptTrade` | C�S | `tradeId` |
| `RejectTrade` | C�S | `tradeId` |
| `TradeOfferReceived` | S�C | trade verisi |
| `TradeOffersUpdated` | S�Herkese | g�ncel teklif listesi |
| `TradeAccepted` | S�Herkese | kabul verisi |
| `TradeRejected` | S��lgili | red verisi |
| `TradeError` | S�C | `{ reason }` |

#### Kural

- Yaln�zca **arsa** (property) el de�i�tirebilir, fabrikalar takas edilemez.
- Al�c�n�n paras� yeterli de�ilse sunucu `TradeError` atar.
- Teklif g�nderen veya hedef oyuncu teklifi reddedebilir.

---

### 6. StarterPlayerScripts Y�kleme S�ras� (G�ncel)

```
1. UIController      � Ekran y�netimi
2. RoomClient        � Oda olu�turma/kat�lma
3. CameraController  � Kamera + rotasyon butonu
4. DiceClient        � Zar, s�ra
5. MoneyUI           � Para g�stergesi, BuyPopup, RentPopup, UpgradePopup
6. ChanceCardClient  � �ans kart�
7. JailClient        � Hapishane
8. TradeClient       � Takas sistemi
```
