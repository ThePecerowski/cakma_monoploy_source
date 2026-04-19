# Aşama 14 - UI Sistemi

## Amaç
Oyunun tüm ekranlarını ve UI bileşenlerini oluşturmak.

## Yapılacaklar

### 14.1 UI Ekranları Listesi

#### A. Ana Menü Ekranı (Oyun öncesi)
- "Oda Aç" butonu
- "Odaya Katıl" butonu

#### B. Oda Oluşturma Ekranı
- Kişi sayısı seçici (2-4 arası, dropdown veya butonlar)
- Şifre input alanı (TextBox)
- "Başlat" butonu
- "Geri" butonu

#### C. Odaya Katılma Ekranı
- Şifre input alanı (TextBox)
- "Gir" butonu
- "Geri" butonu
- Hata mesajı alanı (şifre hatalı, oda dolu vb.)

#### D. Bekleme Odası Ekranı
- Oyuncu listesi (kim katıldı)
- Geri sayım göstergesi (30 sn)
- "Oyunu Başlat" butonu (sadece kurucu görür)

#### E. Oyun İçi HUD
- **Para göstergesi**: Sol üstte, her oyuncunun parası
- **Sıra göstergesi**: Kimin sırası olduğu
- **Zar At butonu**: Sadece sırası gelen oyuncuda aktif
- **Zar sonucu**: Atılan zarların gösterimi

#### F. Satın Alma Popup
- Alan adı ve tipi
- Fiyat bilgisi
- Kira bilgisi
- "Satın Al" butonu
- "Geç" butonu

#### G. Kira Ödeme Bildirimi
- Ödenen miktar
- Kime ödendiği
- Otomatik kapanır (3 saniye)

#### H. Arsa Satın Alma Teklifi (Sahibinden)
- Alan adı
- Satın alma fiyatı
- "Satın Al" butonu
- "Vazgeç" butonu

#### I. Şans Kartı Ekranı
- Kart açıklaması
- Hedef seçim UI (gerekiyorsa):
  - Oyuncu listesi (seçim için)
  - Arsa/fabrika listesi (seçim için)
  - Tahta alanı seçimi (index seçimi için)
- "Uygula" butonu

#### J. Hapishane Ekranı
- Durum açıklaması
- "Para ile Çık" butonu + fiyat
- "Zar At" butonu

### 14.2 UI Yapısı (StarterGui)
```
StarterGui/
└── MonopolyGui (ScreenGui)
    ├── MainMenu (Frame)
    │   ├── CreateRoomBtn (TextButton)
    │   └── JoinRoomBtn (TextButton)
    ├── CreateRoomPanel (Frame)
    │   ├── PlayerCountSelector
    │   ├── PasswordInput (TextBox)
    │   └── StartBtn (TextButton)
    ├── JoinRoomPanel (Frame)
    │   ├── PasswordInput (TextBox)
    │   ├── JoinBtn (TextButton)
    │   └── ErrorLabel (TextLabel)
    ├── WaitingRoom (Frame)
    │   ├── PlayerList (ScrollingFrame)
    │   ├── CountdownLabel (TextLabel)
    │   └── StartGameBtn (TextButton)
    ├── GameHUD (Frame)
    │   ├── MoneyDisplay (Frame)
    │   ├── TurnIndicator (TextLabel)
    │   ├── RollDiceBtn (TextButton)
    │   └── DiceDisplay (Frame)
    ├── BuyPopup (Frame)
    ├── RentNotification (Frame)
    ├── BuyFromOwnerPopup (Frame)
    ├── ChanceCardPanel (Frame)
    │   ├── CardDescription (TextLabel)
    │   ├── TargetSelector (Frame)
    │   └── ApplyBtn (TextButton)
    └── JailPanel (Frame)
        ├── PayBailBtn (TextButton)
        └── RollDiceBtn (TextButton)
```

### 14.3 UI Controller Script
```
StarterPlayerScripts/
└── UIController.lua      -- Tüm UI etkileşimlerini yöneten client script
```

### 14.4 Genel UI Kuralları
- Aynı anda sadece bir popup/panel görünür
- Popup açıkken diğer butonlar devre dışı
- Tüm UI güncellemeleri sunucudan gelen `UpdateUI` RemoteEvent ile tetiklenir
- Animasyonlu açılma/kapanma (TweenService)

## Tamamlanma Kriterleri
- [ ] Ana menü çalışıyor
- [ ] Oda oluşturma/katılma UI çalışıyor
- [ ] Bekleme odası UI çalışıyor
- [ ] Oyun içi HUD çalışıyor
- [ ] Tüm popup'lar çalışıyor
- [ ] how_to_use.md güncellendi
