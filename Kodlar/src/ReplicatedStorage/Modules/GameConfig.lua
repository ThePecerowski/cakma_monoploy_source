-- GameConfig.lua
-- Oyunun tüm sabitlerini ve ayarlarını içerir.
-- ReplicatedStorage > Modules > GameConfig (ModuleScript) olarak eklenecek.

local GameConfig = {}

-- =============================================
-- OYUNCU AYARLARI
-- =============================================

GameConfig.startingMoney       = 15000  -- Her oyuncunun başlangıç parası (TL)
GameConfig.minPlayers          = 2      -- Minimum oyuncu sayısı
GameConfig.maxPlayers          = 4      -- Maksimum oyuncu sayısı

-- =============================================
-- ODA AYARLARI
-- =============================================

GameConfig.joinTimeoutSeconds  = 30     -- Odaya katılım zaman aşımı (saniye)
GameConfig.startCountdown      = 30     -- Oda dolduğunda oyun başlangıç geri sayımı (saniye)

-- =============================================
-- OYUN AYARLARI
-- =============================================

GameConfig.jailBailCost        = 2000   -- Hapisten para ile çıkış ücreti (TL)
GameConfig.jailEscapeDiceValue = 6      -- Zarlardan birinin bu değere eşit olması hapisten çıkarır

-- =============================================
-- EKONOMİ AYARLARI
-- =============================================

GameConfig.chanceReward        = 1000   -- Şans kartı: kazan / kaybet / herkese ver sabit miktarı (TL)
GameConfig.chanceDistributePct = 0.50   -- Şans kartı: toplam paranın dağıtılacak yüzdesi (%50)
GameConfig.costChangePercent   = 0.20   -- Şans kartı: arsa değer değişimi yüzdesi (%20)

-- =============================================
-- ARSA / FABRİKA SATIN ALMA & YÜKSELTME
-- =============================================

GameConfig.areaCostMultiplier  = 1.50   -- Sahibinden alımda fiyat çarpanı (%50 daha pahalı)
GameConfig.upgradeStepPercent  = 0.20   -- Her yükseltme adımında base cost'un eklenen oranı (%20)

-- Kademe (tier) → Bu kademede bir arsa en fazla kaç katına yükselebilir
GameConfig.tierMaxMultiplier = {
	[1] = 2.0,  -- cok_ucuz
	[2] = 2.5,  -- orta_ucuz
	[3] = 3.0,  -- orta_maliyet
	[4] = 3.5,  -- yuksek_maliyet
	[5] = 4.0,  -- asiri_yuksek_maliyet
}

-- Kademe görünen adları
GameConfig.tierNames = {
	[1] = "Çok Ucuz",
	[2] = "Orta Ucuz",
	[3] = "Orta Maliyet",
	[4] = "Yüksek Maliyet",
	[5] = "Aşırı Yüksek Maliyet",
}

-- =============================================
-- OYUNCU RENK PALETİ (taşlar için)
-- =============================================

GameConfig.playerColors = {
	Color3.fromRGB(220,  50,  50),  -- Oyuncu 1: Kırmızı
	Color3.fromRGB( 50, 120, 220),  -- Oyuncu 2: Mavi
	Color3.fromRGB( 50, 200,  80),  -- Oyuncu 3: Yeşil
	Color3.fromRGB(230, 180,  30),  -- Oyuncu 4: Sarı
}

-- =============================================
-- HAREKET AYARLARI
-- =============================================

GameConfig.stepWaitTime        = 0.3    -- Taşın her adımı arasındaki bekleme süresi (saniye)
GameConfig.moveTweenTime       = 0.25   -- Her adımın animasyon süresi (saniye)

return GameConfig
