# Aşama 1 - Proje Altyapısı

## Amaç
Roblox Studio içinde proje iskeletini ve klasör düzenini oluşturmak.

## Yapılacaklar

### 1.1 Roblox Studio Servis Yapısı
- **ReplicatedStorage**: Paylaşılan modüller, RemoteEvent/RemoteFunction tanımları
- **ServerScriptService**: Sunucu tarafı ana scriptler
- **ServerStorage**: Sunucu tarafı veriler (oyuncu dataları, oda bilgileri)
- **StarterGui**: UI elemanları (ScreenGui)
- **StarterPlayerScripts**: Client tarafı scriptler
- **Workspace**: Oyun tahtası, taşlar ve fiziksel objeler

### 1.2 Klasör Düzeni (ReplicatedStorage)
```
ReplicatedStorage/
├── Modules/          -- Paylaşılan modüller
│   ├── GameConfig.lua    -- Oyun sabitleri (başlangıç parası, kira değerleri vb.)
│   └── BoardData.lua     -- Tahta verileri (alan isimleri, tipler, fiyatlar)
├── Remotes/          -- RemoteEvent ve RemoteFunction nesneleri
│   ├── RoomEvents/       -- Oda ile ilgili eventler
│   ├── GameEvents/       -- Oyun akışı eventleri
│   └── UIEvents/         -- UI güncelleme eventleri
```

### 1.3 RemoteEvent / RemoteFunction Listesi
Sunucu-istemci iletişimi için oluşturulacak Remote nesneleri:
- `CreateRoom` (RemoteFunction) -- Oda oluştur
- `JoinRoom` (RemoteFunction) -- Odaya katıl
- `StartGame` (RemoteEvent) -- Oyunu başlat
- `RollDice` (RemoteEvent) -- Zar at
- `BuyProperty` (RemoteEvent) -- Arsa satın al
- `PayRent` (RemoteEvent) -- Kira öde
- `ChanceCard` (RemoteEvent) -- Şans kartı çek
- `JailAction` (RemoteEvent) -- Hapishane aksiyonu
- `UpdateUI` (RemoteEvent) -- UI güncelle (sunucudan cliente)

### 1.4 Temel Modül Yapısı
Her modül bir Luau ModuleScript olacak ve `return` ile tablosunu döndürecek:
```lua
local Module = {}

function Module.init()
    -- başlatma kodları
end

return Module
```

## Tamamlanma Kriterleri
- [ ] Tüm servis klasörleri oluşturuldu
- [ ] Remote nesneleri yerleştirildi
- [ ] Temel modül iskeletleri yazıldı
- [ ] how_to_use.md güncellendi (editörde hangi elemanların eklenmesi gerektiği)
