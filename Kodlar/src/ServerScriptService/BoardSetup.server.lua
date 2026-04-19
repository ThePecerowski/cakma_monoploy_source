-- BoardSetup.server.lua
-- Oyun başlangıcında BoardData'daki statik tile tanımlarından
-- çalışma zamanı TileState kopyalarını oluşturur.
-- Arsa/fabrika owner değişimleri, cost değişimleri burada yaşar.
-- ServerScriptService > BoardSetup (Script) olarak eklenecek.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoardData = require(ReplicatedStorage.Modules.BoardData)
local Types     = require(ReplicatedStorage.Modules.Types)

-- =============================================
-- ÇALIŞMA ZAMANI TILE DURUMLARI
-- tileStates: { [index: number] = TileState }
-- =============================================

local tileStates = {}

local function initTileStates()
	for index, baseData in pairs(BoardData.tiles) do
		tileStates[index] = Types.newTileState(index, baseData)
	end
	print(("[BoardSetup] %d alan başlatıldı."):format(BoardData.totalTiles))
end

initTileStates()

-- =============================================
-- PUBLIC API
-- =============================================

local BoardSetup = {}

--- Belirtilen index'teki TileState'i döndürür.
function BoardSetup.getTile(index)
	return tileStates[index]
end

--- Tüm tileStates tablosunu döndürür.
function BoardSetup.getAllTiles()
	return tileStates
end

--- Belirtilen index'teki TileState'in owner'ını günceller.
function BoardSetup.setOwner(index, userId)
	local tile = tileStates[index]
	if tile then
		tile.ownerId = userId
	end
end

--- Belirtilen index'in cost değerini yüzde kadar değiştirir.
-- @param index    number   Alan index'i
-- @param pct      number   0.20 = %20 artış, -0.20 = %20 azalış
function BoardSetup.changeCostByPercent(index, pct)
	local tile = tileStates[index]
	if not tile then return end
	tile.cost     = math.max(0, math.floor(tile.cost     * (1 + pct)))
	tile.rentCost = math.max(0, math.floor(tile.rentCost * (1 + pct)))
end

--- Belirtilen oyuncuya ait tüm arsa index'lerini döndürür.
function BoardSetup.getPropertiesOf(userId)
	local result = {}
	for index, tile in pairs(tileStates) do
		if tile.tileType == "property" and tile.ownerId == userId then
			table.insert(result, index)
		end
	end
	return result
end

--- Belirtilen oyuncuya ait tüm fabrika index'lerini döndürür.
function BoardSetup.getFactoriesOf(userId)
	local result = {}
	for index, tile in pairs(tileStates) do
		if tile.tileType == "factory" and tile.ownerId == userId then
			table.insert(result, index)
		end
	end
	return result
end

return BoardSetup
