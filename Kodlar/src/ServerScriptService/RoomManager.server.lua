-- RoomManager.server.lua
-- Oda oluşturma, odaya katılma, oyuncuların çıkarılması ve
-- oda durumu sorgulama işlemlerini yönetir.
-- ServerScriptService > RoomManager (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local Types      = require(ReplicatedStorage.Modules.Types)

-- Remote referansları (RemoteSetup'ın bu scriptten önce çalışmış olması gerekir)
local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local RoomEvents = Remotes:WaitForChild("RoomEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local CreateRoom  = RoomEvents:WaitForChild("CreateRoom")   -- RemoteFunction
local JoinRoom    = RoomEvents:WaitForChild("JoinRoom")     -- RemoteFunction
local RoomUpdated = RoomEvents:WaitForChild("RoomUpdated")  -- RemoteEvent
local UpdateUI    = UIEvents:WaitForChild("UpdateUI")       -- RemoteEvent

-- =============================================
-- İÇ VERİ
-- rooms: { [roomId: string] = Room }
-- playerRoom: { [userId: number] = roomId }  → Hangi oyuncu hangi odada
-- lastJoinRequest: { [userId: number] = tick() }  → Rate limiting
-- =============================================

local rooms           = {}
local playerRoom      = {}
local lastJoinRequest = {}

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

-- Benzersiz oda ID üretir
local function generateRoomId()
	return tostring(math.random(100000, 999999))
end

-- Odadaki oyuncu sayısını döndürür
local function getPlayerCount(room)
	local count = 0
	for _ in pairs(room.currentPlayers) do
		count = count + 1
	end
	return count
end

-- Odadaki tüm Player nesnelerini döndürür
local function getPlayersInRoom(room)
	local list = {}
	for userId in pairs(room.currentPlayers) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(list, player)
		end
	end
	return list
end

-- Oyuncu isimlerinden oluşan düz liste (UI güncellemesi için)
local function buildPlayerNameList(room)
	local names = {}
	for userId in pairs(room.currentPlayers) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(names, player.DisplayName)
		end
	end
	return names
end

-- Oda dolu mu?
local function isRoomFull(room)
	return getPlayerCount(room) >= room.maxPlayers
end

-- =============================================
-- OYUNCU ODA'DAN AYRILMA (temizlik)
-- =============================================

local function removePlayerFromRoom(player)
	local userId = player.UserId
	local roomId = playerRoom[userId]
	if not roomId then return end

	local room = rooms[roomId]
	if room then
		room.currentPlayers[userId] = nil

		-- Oda boşaldıysa sil
		if getPlayerCount(room) == 0 then
			rooms[roomId] = nil
		else
			-- Kurucu ayrıldıysa odayı yok et
			if room.hostPlayerId == userId then
				-- Kalan oyunculara bildir
				for _, p in ipairs(getPlayersInRoom(room)) do
					UpdateUI:FireClient(p, "RoomClosed", "Oda kurucusu ayrıldı.")
				end
				rooms[roomId] = nil
			else
				-- Normal güncelleme
				RoomUpdated:FireAllClients(buildPlayerNameList(room))
			end
		end
	end

	playerRoom[userId]   = nil
	lastJoinRequest[userId] = nil
end

-- =============================================
-- ODA OLUŞTURMA (RemoteFunction)
-- Client → Server: CreateRoom:InvokeServer(password, maxPlayers)
-- Dönüş: { success = bool, roomId = string?, error = string? }
-- =============================================

CreateRoom.OnServerInvoke = function(player, password, maxPlayers)
	local userId = player.UserId

	-- Oyuncu zaten bir odada mı?
	if playerRoom[userId] then
		return { success = false, error = "Zaten bir odasındasın." }
	end

	-- Parametre doğrulama
	if type(password) ~= "string" or #password < 1 or #password > 20 then
		return { success = false, error = "Geçersiz şifre." }
	end

	maxPlayers = math.clamp(math.floor(maxPlayers or 2), GameConfig.minPlayers, GameConfig.maxPlayers)

	local roomId = generateRoomId()
	-- Çakışma ihtimaline karşı yeniden dene
	while rooms[roomId] do
		roomId = generateRoomId()
	end

	local room = Types.newRoom(roomId, userId, password, maxPlayers)
	room.currentPlayers[userId] = true

	rooms[roomId]      = room
	playerRoom[userId] = roomId

	print(("[RoomManager] Oda oluşturuldu: %s — Kurucu: %s"):format(roomId, player.Name))
	return { success = true, roomId = roomId }
end

-- =============================================
-- ODAYA KATILMA (RemoteFunction)
-- Client → Server: JoinRoom:InvokeServer(password)
-- Dönüş: { success = bool, error = string? }
-- =============================================

JoinRoom.OnServerInvoke = function(player, password)
	local userId = player.UserId

	-- Rate limiting: 1 istek / saniye
	local now = tick()
	if lastJoinRequest[userId] and (now - lastJoinRequest[userId]) < 1 then
		return { success = false, error = "Çok hızlı deniyorsun." }
	end
	lastJoinRequest[userId] = now

	-- Oyuncu zaten bir odada mı?
	if playerRoom[userId] then
		return { success = false, error = "Zaten bir odasındasın." }
	end

	-- Parametre doğrulama
	if type(password) ~= "string" or #password < 1 then
		return { success = false, error = "Geçersiz şifre." }
	end

	-- Eşleşen odayı bul (şifre sunucu tarafında karşılaştırılır)
	local targetRoom = nil
	for _, room in pairs(rooms) do
		if room.password == password then
			targetRoom = room
			break
		end
	end

	if not targetRoom then
		return { success = false, error = "Şifre hatalı." }
	end

	if targetRoom.gameStarted then
		return { success = false, error = "Oyun zaten başladı." }
	end

	if isRoomFull(targetRoom) then
		return { success = false, error = "Oda dolu." }
	end

	-- Timeout: 30 sn içinde bağlanılmalı
	-- (Bu istek zaten doğrudan InvokeServer üzerinden geldi, gecikme kontrolü için
	--  createdAt ile şu anki zamanı karşılaştırıyoruz)
	if (tick() - targetRoom.createdAt) > GameConfig.joinTimeoutSeconds then
		rooms[targetRoom.roomId] = nil
		return { success = false, error = "Oda zaman aşımına uğradı." }
	end

	-- Odaya ekle
	targetRoom.currentPlayers[userId] = true
	playerRoom[userId] = targetRoom.roomId

	-- Odadaki herkese güncelleme gönder
	RoomUpdated:FireAllClients(buildPlayerNameList(targetRoom))

	-- Oda doluysa GameStarter'ı tetikle (bir BindableEvent aracılığıyla)
	if isRoomFull(targetRoom) then
		-- GameStarter modülü bu eventi dinler
		local GameStarter = require(script.Parent.GameStarter)
		GameStarter.onRoomFull(targetRoom, getPlayersInRoom(targetRoom))
	end

	print(("[RoomManager] %s odaya katıldı: %s"):format(player.Name, targetRoom.roomId))
	return { success = true }
end

-- =============================================
-- OYUNCU OYUNDAN AYRILINCA TEMİZLİK
-- =============================================

Players.PlayerRemoving:Connect(function(player)
	removePlayerFromRoom(player)
	lastJoinRequest[player.UserId] = nil
end)

-- =============================================
-- DİĞER MODÜLLERİN ERİŞEBİLECEĞİ API
-- =============================================

local RoomManager = {}

function RoomManager.getRoomByPlayer(userId)
	local roomId = playerRoom[userId]
	if roomId then return rooms[roomId] end
	return nil
end

function RoomManager.getRoomById(roomId)
	return rooms[roomId]
end

function RoomManager.getPlayersInRoom(room)
	return getPlayersInRoom(room)
end

return RoomManager
