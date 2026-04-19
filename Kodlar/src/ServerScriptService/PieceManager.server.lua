-- PieceManager.server.lua
-- Her oyuncu için renkli bir taş (Part) oluşturur,
-- taşları başlangıç tile'ına yerleştirir ve hareket komutlarını
-- client'lara iletir.
-- ServerScriptService > PieceManager (Script) olarak eklenecek.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig  = require(ReplicatedStorage.Modules.GameConfig)
local BoardData   = require(ReplicatedStorage.Modules.BoardData)

local Remotes     = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents    = Remotes:WaitForChild("UIEvents")
local UpdateUI    = UIEvents:WaitForChild("UpdateUI")

-- =============================================
-- TAŞLAR
-- pieces: { [userId: number] = Part }
-- =============================================

local pieces = {}

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

-- Workspace > GameBoard > Tile_N Part'ının pozisyonunu döndürür
local function getTilePosition(tileIndex)
	local gameBoard = workspace:FindFirstChild("GameBoard")
	if not gameBoard then
		warn("[PieceManager] Workspace'te 'GameBoard' bulunamadı!")
		return Vector3.new(0, 2, 0)
	end
	local tilePart = gameBoard:FindFirstChild("Tile_" .. tileIndex)
	if not tilePart then
		warn(("[PieceManager] Tile_%d bulunamadı!"):format(tileIndex))
		return Vector3.new(0, 2, 0)
	end
	-- Tile'ın üstüne küçük bir ofset ekle
	return tilePart.Position + Vector3.new(0, tilePart.Size.Y / 2 + 1.5, 0)
end

-- Oyuncu indexine göre küçük yatay ofset (aynı tile'da çakışmayı önler)
local PIECE_OFFSETS = {
	Vector3.new(-1,  0, -1),
	Vector3.new( 1,  0, -1),
	Vector3.new(-1,  0,  1),
	Vector3.new( 1,  0,  1),
}

-- =============================================
-- TAŞI OLUŞTUR
-- =============================================

local function createPiece(userId, colorIndex, spawnPosition)
	-- Önceki taş varsa temizle
	if pieces[userId] then
		pieces[userId]:Destroy()
	end

	local piece = Instance.new("Part")
	piece.Name         = "Piece_" .. userId
	piece.Size         = Vector3.new(1.2, 1.8, 1.2)
	piece.Anchored     = true
	piece.CanCollide   = false
	piece.CastShadow   = false
	piece.BrickColor   = BrickColor.new(GameConfig.playerColors[colorIndex])
	piece.Color        = GameConfig.playerColors[colorIndex]
	piece.Material     = Enum.Material.SmoothPlastic
	piece.CFrame       = CFrame.new(spawnPosition)
	piece.Parent       = workspace.GameBoard

	-- Basit silindir görünümü için cylinder mesh
	local mesh = Instance.new("CylinderMesh")
	mesh.Parent = piece

	pieces[userId] = piece
	return piece
end

-- =============================================
-- PUBLIC API
-- =============================================

local PieceManager = {}

--- Tüm oyuncuların taşlarını başlangıç tile'ına (index 0) spawn eder.
-- @param playerDataMap  table  { [userId] = playerData }
-- @param orderedIds     table  { userId } sıralı liste
function PieceManager.spawnAll(playerDataMap, orderedIds)
	local basePos = getTilePosition(0)
	for i, userId in ipairs(orderedIds) do
		local data   = playerDataMap[userId]
		local offset = PIECE_OFFSETS[i] or Vector3.new(0, 0, 0)
		createPiece(userId, data.colorIndex, basePos + offset)
	end
	print(("[PieceManager] %d taş oluşturuldu."):format(#orderedIds))
end

--- Belirtilen oyuncunun taşını hedef tile'a TweenService ile ilerletir.
-- Bu fonksiyon server'da çalışır; taş Part Anchored olduğundan
-- CFrame doğrudan set edilebilir. İnce animasyon için client tarafı kullanılır.
-- @param userId     number
-- @param tileIndex  number
-- @param stepIndex  number  Kaçıncı adım (offset hesabı için)
function PieceManager.movePieceTo(userId, tileIndex, stepIndex)
	local piece = pieces[userId]
	if not piece then return end

	local targetPos = getTilePosition(tileIndex)
	-- Çakışma ofsetini koru (orderIndex bilinmiyorsa 0)
	piece.CFrame = CFrame.new(targetPos)
end

--- Taşı belirli bir tile'ın pozisyonuna anlık taşır (hapishane vb.).
function PieceManager.snapPieceTo(userId, tileIndex)
	PieceManager.movePieceTo(userId, tileIndex, 0)
end

--- Bir oyuncunun taşını siler (oyun bitti / ayrıldı).
function PieceManager.removePiece(userId)
	if pieces[userId] then
		pieces[userId]:Destroy()
		pieces[userId] = nil
	end
end

return PieceManager
