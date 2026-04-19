# Aşama 4 - Oyun Başlangıcı

## Amaç
Oda dolduğunda oyunun başlatılma sürecini yönetmek.

## Yapılacaklar

### 4.1 Oyuncu Sayısı Kontrolü
- Oda oluşturulurken belirlenen `maxPlayers` sayısına ulaşılıp ulaşılmadığı sürekli kontrol edilir
- Sayı dolduğunda tüm oyunculara "Oda doldu, oyun hazırlanıyor" bildirimi gönderilir

### 4.2 Geri Sayım (30 Saniye)
1. Oyuncu sayısı dolduğunda 30 saniyelik geri sayım başlar
2. Her saniye tüm oyunculara kalan süre UI üzerinden gösterilir
3. Geri sayım sırasında oda kurucusuna "Oyunu Başlat" butonu aktif olur
4. Kurucu erken başlatabilir VEYA 30 saniye dolduğunda otomatik başlar

### 4.3 Kurucu Onayı
- Kurucu "Oyunu Başlat" butonuna basarsa geri sayım atlanır ve oyun hemen başlar
- Client → Server: `StartGame` RemoteEvent tetiklenir
- Server oyun durumunu `gameStarted = true` yapar

### 4.4 Oyun Başlangıç Sırası
```
1. gameStarted = true olarak ayarla
2. Odaya yeni katılımları engelle
3. Tüm oyuncuları oyun bölgesine taşı (Teleport)
4. Kameraları monopoly bakış açısına ayarla
5. Oyuncu sırasını rastgele belirle
6. Başlangıç parasını dağıt
7. İlk oyuncunun sırasını başlat
```

### 4.5 Oyuncuları Oyun Bölgesine Taşıma
- Workspace içinde bir "GameArea" bölgesi tanımlanır
- Her oyuncu belirli bir spawn noktasına yerleştirilir
- Karakter hareketi kilitlenir (sadece UI etkileşimi yapılabilir)

## Tamamlanma Kriterleri
- [ ] Oyuncu sayısı dolunca geri sayım başlıyor
- [ ] Kurucu erken başlatma yapabiliyor
- [ ] Oyuncular oyun bölgesine taşınıyor
- [ ] Sıra rastgele belirleniyor
- [ ] how_to_use.md güncellendi
