-- BoardData.lua
-- Monopoly tahtasındaki tüm alanları tanımlar.
-- ReplicatedStorage > Modules > BoardData (ModuleScript) olarak eklenecek.
--
-- Alan tipleri:
--   "start"       → Başlangıç noktası
--   "property"    → Satın alınabilir arsa (el değiştirebilir)
--   "factory"     → Satın alınabilir fabrika (el değiştiremez)
--   "chance"      → Şans kartı alanı
--   "jail"        → Hapishane alanı (sadece ziyaret veya hapiste kalma)
--   "go_to_jail"  → Bu alana gelince hapishaneye gönderilir
--   "event"       → Özel sabit event alanı

local BoardData = {}

-- =============================================
-- TAHTA ALANLARI
-- index sıfırdan başlar, döngüsel yol
-- =============================================

BoardData.tiles = {
	[0]  = { name = "Başlangıç",          tileType = "start",      cost = 0,     rentCost = 0   },

	-- ---- BÖLGE 1 ----
	[1]  = { name = "Kızılay",            tileType = "property",   cost = 600,   rentCost = 50  },
	[2]  = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[3]  = { name = "Ulus",               tileType = "property",   cost = 600,   rentCost = 50  },
	[4]  = { name = "Çelik Fabrika",      tileType = "factory",    cost = 1000,  rentCost = 100 },
	[5]  = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[6]  = { name = "Çankaya",            tileType = "property",   cost = 1000,  rentCost = 100 },
	[7]  = { name = "Bakır Maden",        tileType = "factory",    cost = 1200,  rentCost = 120 },
	[8]  = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[9]  = { name = "Bahçelievler",       tileType = "property",   cost = 1200,  rentCost = 100 },

	-- ---- HAPISHANE KÖŞESİ ----
	[10] = { name = "Hapishane",          tileType = "jail",       cost = 0,     rentCost = 0   },

	-- ---- BÖLGE 2 ----
	[11] = { name = "Kadıköy",            tileType = "property",   cost = 1400,  rentCost = 150 },
	[12] = { name = "Demir Fabrika",      tileType = "factory",    cost = 1500,  rentCost = 150 },
	[13] = { name = "Beşiktaş",           tileType = "property",   cost = 1400,  rentCost = 150 },
	[14] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[15] = { name = "Şişli",              tileType = "property",   cost = 1600,  rentCost = 175 },
	[16] = { name = "Tekstil Fabrika",    tileType = "factory",    cost = 1800,  rentCost = 180 },
	[17] = { name = "Bağcılar",           tileType = "property",   cost = 1600,  rentCost = 175 },
	[18] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[19] = { name = "Pendik",             tileType = "property",   cost = 1800,  rentCost = 200 },

	-- ---- SERBEST PARK ----
	[20] = { name = "Serbest Park",       tileType = "event",      cost = 0,     rentCost = 0   },

	-- ---- BÖLGE 3 ----
	[21] = { name = "Üsküdar",            tileType = "property",   cost = 2000,  rentCost = 225 },
	[22] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[23] = { name = "Maltepe",            tileType = "property",   cost = 2000,  rentCost = 225 },
	[24] = { name = "Kimya Fabrika",      tileType = "factory",    cost = 2200,  rentCost = 220 },
	[25] = { name = "Kartal",             tileType = "property",   cost = 2200,  rentCost = 250 },
	[26] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[27] = { name = "Tuzla",              tileType = "property",   cost = 2200,  rentCost = 250 },
	[28] = { name = "Elektronik Fabrika", tileType = "factory",    cost = 2500,  rentCost = 250 },
	[29] = { name = "Gebze",              tileType = "property",   cost = 2400,  rentCost = 275 },

	-- ---- HAPİSHANEYE GİT KÖŞESİ ----
	[30] = { name = "Hapishaneye Git",    tileType = "go_to_jail", cost = 0,     rentCost = 0   },

	-- ---- BÖLGE 4 ----
	[31] = { name = "Bornova",            tileType = "property",   cost = 2800,  rentCost = 300 },
	[32] = { name = "Konak",              tileType = "property",   cost = 2800,  rentCost = 300 },
	[33] = { name = "Gıda Fabrika",       tileType = "factory",    cost = 3000,  rentCost = 300 },
	[34] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[35] = { name = "Alsancak",           tileType = "property",   cost = 3000,  rentCost = 325 },
	[36] = { name = "Şans",               tileType = "chance",     cost = 0,     rentCost = 0   },
	[37] = { name = "Güzelbahçe",         tileType = "property",   cost = 3500,  rentCost = 350 },
	[38] = { name = "Enerji Fabrika",     tileType = "factory",    cost = 3500,  rentCost = 350 },
	[39] = { name = "Karşıyaka",          tileType = "property",   cost = 4000,  rentCost = 400 },
}

-- Toplam alan sayısı (döngüsel hareket hesabı için)
BoardData.totalTiles = 40   -- index 0..39

-- Hapishane alanının index'i (go_to_jail tetiklendiğinde buraya taşınır)
BoardData.jailIndex = 10

return BoardData
