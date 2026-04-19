-- RoomClient.client.lua
-- Ana menü, oda oluşturma ve odaya katılma UI akışını yönetir.
-- StarterPlayerScripts > RoomClient (LocalScript) olarak eklenecek.
-- UI elementleri için bkz. how_to_use.md

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Remote referansları
local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local RoomEvents = Remotes:WaitForChild("RoomEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local CreateRoom  = RoomEvents:WaitForChild("CreateRoom")   -- RemoteFunction
local JoinRoom    = RoomEvents:WaitForChild("JoinRoom")     -- RemoteFunction
local RoomUpdated = RoomEvents:WaitForChild("RoomUpdated")  -- RemoteEvent
local StartGame   = RoomEvents:WaitForChild("StartGame")    -- RemoteEvent (client→server)
local UpdateUI    = UIEvents:WaitForChild("UpdateUI")       -- RemoteEvent (server→client)

-- GUI referansları
local MonopolyGui       = playerGui:WaitForChild("MonopolyGui")
local MainMenu          = MonopolyGui:WaitForChild("MainMenu")
local CreateRoomPanel   = MonopolyGui:WaitForChild("CreateRoomPanel")
local JoinRoomPanel     = MonopolyGui:WaitForChild("JoinRoomPanel")
local WaitingRoom       = MonopolyGui:WaitForChild("WaitingRoom")

-- MainMenu elementleri
local CreateRoomBtn     = MainMenu:WaitForChild("CreateRoomBtn")
local JoinRoomBtn       = MainMenu:WaitForChild("JoinRoomBtn")

-- CreateRoomPanel elementleri
local PlayerCountBtns   = CreateRoomPanel:WaitForChild("PlayerCountSelector"):GetChildren()
local CreatePasswordIn  = CreateRoomPanel:WaitForChild("PasswordInput")
local StartRoomBtn      = CreateRoomPanel:WaitForChild("StartBtn")
local CreateBackBtn     = CreateRoomPanel:WaitForChild("BackBtn")
local CreateErrorLabel  = CreateRoomPanel:WaitForChild("ErrorLabel")

-- JoinRoomPanel elementleri
local JoinPasswordIn    = JoinRoomPanel:WaitForChild("PasswordInput")
local JoinBtn           = JoinRoomPanel:WaitForChild("JoinBtn")
local JoinBackBtn       = JoinRoomPanel:WaitForChild("BackBtn")
local JoinErrorLabel    = JoinRoomPanel:WaitForChild("ErrorLabel")

-- WaitingRoom elementleri
local PlayerList        = WaitingRoom:WaitForChild("PlayerList")
local CountdownLabel    = WaitingRoom:WaitForChild("CountdownLabel")
local StartGameBtn      = WaitingRoom:WaitForChild("StartGameBtn")

-- =============================================
-- PANEL GEÇİŞ YARDIMCISI
-- =============================================

local allPanels = { MainMenu, CreateRoomPanel, JoinRoomPanel, WaitingRoom }

local function showPanel(panel)
	for _, p in ipairs(allPanels) do
		p.Visible = false
	end
	panel.Visible = true
end

-- =============================================
-- DURUM
-- =============================================

local selectedMaxPlayers = 2   -- Varsayılan 2 kişi
local isHost             = false

-- =============================================
-- ANA MENÜ
-- =============================================

showPanel(MainMenu)

CreateRoomBtn.MouseButton1Click:Connect(function()
	CreateErrorLabel.Text = ""
	CreatePasswordIn.Text = ""
	showPanel(CreateRoomPanel)
end)

JoinRoomBtn.MouseButton1Click:Connect(function()
	JoinErrorLabel.Text = ""
	JoinPasswordIn.Text = ""
	showPanel(JoinRoomPanel)
end)

-- =============================================
-- ODA OLUŞTURMA PANELİ
-- =============================================

-- Kişi sayısı seçim butonları (2, 3, 4 yazan TextButton'lar)
for _, btn in ipairs(PlayerCountBtns) do
	if btn:IsA("TextButton") then
		btn.MouseButton1Click:Connect(function()
			local val = tonumber(btn.Text)
			if val then
				selectedMaxPlayers = val
				-- Seçili butonu vurgula (tüm butonları sıfırla)
				for _, b in ipairs(PlayerCountBtns) do
					if b:IsA("TextButton") then
						b.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
					end
				end
				btn.BackgroundColor3 = Color3.fromRGB(80, 160, 255)
			end
		end)
	end
end

CreateBackBtn.MouseButton1Click:Connect(function()
	showPanel(MainMenu)
end)

StartRoomBtn.MouseButton1Click:Connect(function()
	local password = CreatePasswordIn.Text

	if #password < 1 then
		CreateErrorLabel.Text = "Şifre boş olamaz."
		return
	end
	if #password > 20 then
		CreateErrorLabel.Text = "Şifre en fazla 20 karakter olabilir."
		return
	end

	StartRoomBtn.Active = false
	CreateErrorLabel.Text = ""

	local result = CreateRoom:InvokeServer(password, selectedMaxPlayers)

	if result.success then
		isHost = true
		StartGameBtn.Visible = true   -- Sadece kurucu görür
		showPanel(WaitingRoom)
	else
		CreateErrorLabel.Text = result.error or "Bir hata oluştu."
	end

	StartRoomBtn.Active = true
end)

-- =============================================
-- ODAYA KATILMA PANELİ
-- =============================================

JoinBackBtn.MouseButton1Click:Connect(function()
	showPanel(MainMenu)
end)

JoinBtn.MouseButton1Click:Connect(function()
	local password = JoinPasswordIn.Text

	if #password < 1 then
		JoinErrorLabel.Text = "Şifre boş olamaz."
		return
	end

	JoinBtn.Active = false
	JoinErrorLabel.Text = ""

	local result = JoinRoom:InvokeServer(password)

	if result.success then
		isHost = false
		StartGameBtn.Visible = false
		showPanel(WaitingRoom)
	else
		JoinErrorLabel.Text = result.error or "Bir hata oluştu."
	end

	JoinBtn.Active = true
end)

-- =============================================
-- BEKLEME ODASI
-- =============================================

-- Sunucudan oyuncu listesi güncellemesi geldiğinde
RoomUpdated.OnClientEvent:Connect(function(playerNames)
	-- Mevcut listeyi temizle
	for _, child in ipairs(PlayerList:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	-- Yeni listeyi oluştur
	for i, name in ipairs(playerNames) do
		local label = Instance.new("TextLabel")
		label.Name            = "Player_" .. i
		label.Size            = UDim2.new(1, 0, 0, 30)
		label.BackgroundTransparency = 1
		label.TextColor3      = Color3.fromRGB(255, 255, 255)
		label.TextScaled      = true
		label.Text            = i .. ". " .. name
		label.Parent          = PlayerList
	end
end)

-- Geri sayım güncelleme
UpdateUI.OnClientEvent:Connect(function(eventName, data)
	if eventName == "CountdownUpdate" then
		CountdownLabel.Text = "Oyun " .. data .. " saniye içinde başlıyor..."
	elseif eventName == "RoomClosed" then
		-- Oda kapatıldı, ana menüye dön
		showPanel(MainMenu)
		-- (İsteğe bağlı: kullanıcıya bilgi mesajı göster)
	end
end)

-- Kurucu "Oyunu Başlat" butonuna basar
StartGameBtn.MouseButton1Click:Connect(function()
	if isHost then
		StartGameBtn.Active = false
		StartGame:FireServer()
	end
end)
