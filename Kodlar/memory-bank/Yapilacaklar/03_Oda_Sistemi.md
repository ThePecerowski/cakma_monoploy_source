# Aşama 3 - Oda Sistemi

## Amaç
Oyuncuların oda açıp, şifre ile odaya katılabilmesini sağlamak.

## Yapılacaklar

### 3.1 Oda Oluşturma (Server)
1. Oyuncu "Oda Aç" butonuna basar
2. UI'dan kişi sayısı seçilir (2-4)
3. Şifre belirlenir (metin inputu)
4. "Başlat" butonuna basılır
5. Client → Server: `CreateRoom` RemoteFunction çağrılır
6. Server yeni bir Room objesi oluşturur ve oda listesine ekler
7. Kurucu oyuncu otomatik olarak odaya eklenir
8. Server → Client: Oda başarıyla oluşturuldu yanıtı

### 3.2 Odaya Katılma (Server)
1. Oyuncu "Odaya Katıl" butonuna basar
2. Şifre input alanı görünür
3. Oyuncu şifreyi girer ve "Gir" butonuna basar
4. Client → Server: `JoinRoom` RemoteFunction çağrılır

### 3.3 Katılma Kontrolleri (Server tarafı)
Sırasıyla kontrol edilecekler:
```
1. Şifre doğru mu? → Yanlışsa: "Şifre hatalı" hatası döndür
2. Oda dolu mu? → Doluysa: "Oda dolu" hatası döndür
3. Oyun başlamış mı? → Başlamışsa: "Oyun devam ediyor" hatası döndür
4. 30 saniye timeout kontrolü → Süre aşımı: bağlantıyı kes
```

### 3.4 Timeout Mekanizması
- Katılma isteği başladığında sunucu tarafında bir zamanlayıcı başlar
- 30 saniye içinde bağlantı tamamlanmazsa oyuncu otomatik çıkarılır
- Client'a timeout mesajı gönderilir

### 3.5 Script Yapısı
```
ServerScriptService/
└── RoomManager.lua      -- Oda oluşturma, katılma, kontroller

StarterPlayerScripts/
└── RoomClient.lua       -- UI etkileşimi, Remote çağrıları
```

### 3.6 Güvenlik
- Şifre kontrolü SADECE sunucu tarafında yapılır
- Oda bilgileri ServerStorage'da tutulur, client erişemez
- Rate limiting: Bir oyuncu saniyede en fazla 1 katılma isteği gönderebilir

## Tamamlanma Kriterleri
- [ ] Oda oluşturma çalışıyor
- [ ] Şifre ile katılma çalışıyor
- [ ] Kapasite kontrolü çalışıyor
- [ ] Timeout mekanizması çalışıyor
- [ ] how_to_use.md güncellendi
