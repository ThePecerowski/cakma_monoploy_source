-- GameStarter.server.lua
-- Oda dolduğunda geri sayımı başlatır, kurucu onayını bekler ve oyunu başlatır.
-- Oyuncuları oyun bölgesine taşır, karakterleri kilitler, sırayı belirler ve
-- başlangıç paralarını dağıtır.
-- ServerScriptService > GameStarter (Script) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local Types      = require(ReplicatedStorage.Modules.Types)

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local RoomEvents = Remotes:WaitForChild("RoomEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local StartGame  = RoomEvents:WaitForChild("StartGame")   -- RemoteEvent (client→server)
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")      -- RemoteEvent (server→client)

-- =============================================
-- OYUNCU VERİSİ DEPOSU
-- Diğer modüller (TurnManager, EconomyManager vb.) bu tabloya erişir.
-- { [userId: number] = PlayerData }
-- =============================================

local playerDataStore = {}

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

-- Fisher-Yates shuffle ile oyuncuların sırasını karıştır
local function shufflePlayers(playerList)
	local t = {}
	for i, v in ipairs(playerList) do t[i] = v end
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

-- Oyuncu karakterinin hareketini kilitle / aç
local function setCharacterMovement(player, enabled)
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed  = enabled and 16 or 0
		humanoid.JumpHeight = enabled and 7.2 or 0
	end
end

-- Oyuncuyu Workspace'teki bir SpawnPart'a ışınla
-- Part isimleri: GameArea/Spawn1, Spawn2, Spawn3, Spawn4
local function teleportToSpawn(player, spawnIndex)
	local character = player.Character
	if not character then return end

	local gameArea = workspace:FindFirstChild("GameArea")
	if not gameArea then
		warn("[GameStarter] GameArea bulunamadı! Workspace'e bir 'GameArea' klasörü ekleyin.")
		return
	end

	local spawnPart = gameArea:FindFirstChild("Spawn" .. spawnIndex)
	if not spawnPart then
		warn("[GameStarter] Spawn" .. spawnIndex .. " bulunamadı.")
		return
	end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = spawnPart.CFrame + Vector3.new(0, 3, 0)
	end
end

-- =============================================
-- OYUN BAŞLATMA ANA FONKSİYONU
-- =============================================

local activeCountdownThread = nil   -- Mevcut geri sayım coroutine'ini takip eder

local function startGame(room, playerList)
	-- Oyunu başlatılmış olarak işaretle
	room.gameStarted = true

	-- Devam eden geri sayım varsa iptal et (kurucu erken bastı)
	if activeCountdownThread then
		task.cancel(activeCountdownThread)
		activeCountdownThread = nil
	end

	-- Rastgele sıra belirle
	local orderedPlayers = shufflePlayers(playerList)

	-- PlayerData oluştur ve başlangıç parasını dağıt
	playerDataStore = {}
	for i, player in ipairs(orderedPlayers) do
		local data = Types.newPlayerData(
			player.UserId,
			player.DisplayName,
			GameConfig.startingMoney,
			i  -- colorIndex
		)
		data.turnOrder          = i
		playerDataStore[player.UserId] = data
	end

	-- Oyuncuları oyun bölgesine taşı ve kilitle
	for i, player in ipairs(orderedPlayers) do
		teleportToSpawn(player, i)
		task.wait(0.1)   -- Ardışık teleportları hafifçe dağıt
		setCharacterMovement(player, false)
	end

	-- Tüm clientlara "oyun başladı" sinyali gönder
	-- data içinde sıra bilgisi ve başlangıç paraları var
	local gameStartData = {}
	for i, player in ipairs(orderedPlayers) do
		gameStartData[i] = {
			userId      = player.UserId,
			displayName = player.DisplayName,
			money       = GameConfig.startingMoney,
			turnOrder   = i,
			colorIndex  = i,
		}
	end

	UpdateUI:FireAllClients("GameStarted", gameStartData)

	print(("[GameStarter] Oyun başladı! Sıra: %s"):format(
		table.concat((function()
			local names = {}
			for _, p in ipairs(orderedPlayers) do table.insert(names, p.Name) end
			return names
		end)(), " → ")
	))

	-- TurnManager'ı başlat
	local TurnManager = require(script.Parent.TurnManager)
	local orderedIds  = {}
	for i, player in ipairs(orderedPlayers) do
		orderedIds[i] = player.UserId
	end
	TurnManager.startTurns(playerDataStore, orderedIds)
end

-- =============================================
-- ODA DOLDUĞUNDA GERİ SAYIM
-- RoomManager bu fonksiyonu çağırır
-- =============================================

local GameStarter = {}

function GameStarter.onRoomFull(room, playerList)
	-- Tüm oyunculara bildir
	UpdateUI:FireAllClients("CountdownUpdate", GameConfig.startCountdown)

	-- Geri sayım coroutine
	activeCountdownThread = task.spawn(function()
		for remaining = GameConfig.startCountdown, 1, -1 do
			task.wait(1)
			UpdateUI:FireAllClients("CountdownUpdate", remaining - 1)
		end
		-- Süre doldu, oyunu başlat (kurucu henüz basmadıysa)
		if not room.gameStarted then
			startGame(room, playerList)
		end
	end)
end

-- =============================================
-- KURUCU ERKEN BAŞLATMA (RemoteEvent)
-- =============================================

StartGame.OnServerEvent:Connect(function(player)
	-- Oyuncunun kurucusu olduğu odayı bul
	local RoomManager = require(script.Parent.RoomManager)
	local room = RoomManager.getRoomByPlayer(player.UserId)

	if not room then
		warn("[GameStarter] " .. player.Name .. " bir odada değil.")
		return
	end

	if room.hostPlayerId ~= player.UserId then
		warn("[GameStarter] " .. player.Name .. " bu odanın kurucusu değil.")
		return
	end

	if room.gameStarted then
		return  -- Zaten başladı
	end

	local playerList = RoomManager.getPlayersInRoom(room)
	startGame(room, playerList)
end)

-- =============================================
-- DİĞER MODÜLLERİN ERİŞEBİLECEĞİ API
-- =============================================

function GameStarter.getPlayerData(userId)
	return playerDataStore[userId]
end

function GameStarter.getAllPlayerData()
	return playerDataStore
end

return GameStarter
