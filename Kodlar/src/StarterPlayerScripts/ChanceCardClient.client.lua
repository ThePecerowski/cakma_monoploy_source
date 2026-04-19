-- ChanceCardClient.client.lua
-- Şans kartı bildirimini gösterir.
-- Hedef gerektiren kartlar için seçim UI'sını açar ve sunucuya cevap gönderir.
-- StarterPlayerScripts > ChanceCardClient (LocalScript) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local ChanceCardTarget = GameEvents:WaitForChild("ChanceCardTarget")  -- RemoteEvent
local UpdateUI         = UIEvents:WaitForChild("UpdateUI")            -- RemoteEvent

-- =============================================
-- GUI REFERANSLARI
-- =============================================

local MonopolyGui = playerGui:WaitForChild("MonopolyGui")

-- Kart bilgi paneli (herkese gösterilir)
local ChanceCardPanel    = MonopolyGui:WaitForChild("ChanceCardPanel")   -- Frame
local CardDrawerLabel    = ChanceCardPanel:WaitForChild("DrawerLabel")   -- TextLabel
local CardDescLabel      = ChanceCardPanel:WaitForChild("DescLabel")     -- TextLabel
local CardCloseBtn       = ChanceCardPanel:WaitForChild("CloseBtn")      -- TextButton ("Tamam")

-- Hedef seçim paneli (sadece kart çekene gösterilir)
local ChanceTargetPanel  = MonopolyGui:WaitForChild("ChanceTargetPanel") -- Frame
local TargetTitleLabel   = ChanceTargetPanel:WaitForChild("TitleLabel")  -- TextLabel (kart açıklaması)
local TargetPlayerList   = ChanceTargetPanel:WaitForChild("PlayerList")  -- ScrollingFrame (oyuncu seçimi)
local TargetTileList     = ChanceTargetPanel:WaitForChild("TileList")    -- ScrollingFrame (tile seçimi, gizli başlar)
local TargetIndexInput   = ChanceTargetPanel:WaitForChild("IndexInput")  -- TextBox (tile index girişi, gizli başlar)
local TargetRecvList     = ChanceTargetPanel:WaitForChild("ReceiverList")-- ScrollingFrame (2. oyuncu seçimi, gizli başlar)
local TargetConfirmBtn   = ChanceTargetPanel:WaitForChild("ConfirmBtn")  -- TextButton ("Onayla")
local TargetCancelBtn    = ChanceTargetPanel:WaitForChild("CancelBtn")   -- TextButton ("Geç / İptal")

-- =============================================
-- DURUM
-- =============================================

local currentCardId    = nil
local currentTargetType = nil

local selectedTargetUserId   = nil
local selectedTileIndex      = nil
local selectedReceiverUserId = nil

-- =============================================
-- YARDIMCI
-- =============================================

local function clearTargetPanel()
	selectedTargetUserId   = nil
	selectedTileIndex      = nil
	selectedReceiverUserId = nil

	-- Tüm liste butonlarını temizle
	for _, child in ipairs(TargetPlayerList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, child in ipairs(TargetTileList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, child in ipairs(TargetRecvList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end

	TargetIndexInput.Text = ""
	TargetTileList.Visible   = false
	TargetIndexInput.Visible = false
	TargetRecvList.Visible   = false
	TargetConfirmBtn.Active  = false
	TargetConfirmBtn.BackgroundTransparency = 0.5
end

local function setConfirmReady(ready)
	TargetConfirmBtn.Active = ready
	TargetConfirmBtn.BackgroundTransparency = ready and 0 or 0.5
end

-- Listeye seçim butonu ekle, seçilince renk değişir
local function addSelectButton(parent, label, value, onSelect)
	local btn = Instance.new("TextButton")
	btn.Size              = UDim2.new(1, -8, 0, 32)
	btn.BackgroundColor3  = Color3.fromRGB(50, 50, 60)
	btn.TextColor3        = Color3.fromRGB(255, 255, 255)
	btn.TextScaled        = true
	btn.Text              = label
	btn.Name              = tostring(value)
	btn.Parent            = parent

	btn.MouseButton1Click:Connect(function()
		-- Tüm kardeşlerin rengini sıfırla
		for _, sib in ipairs(parent:GetChildren()) do
			if sib:IsA("TextButton") then
				sib.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
			end
		end
		-- Bu butonu vurgula
		btn.BackgroundColor3 = Color3.fromRGB(30, 130, 80)
		onSelect(value)
	end)

	return btn
end

-- Oyuncu listesini doldur (kendisi hariç seçenekler)
local function populatePlayerList(container, excludeSelf, onSelect)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end

	-- Tüm oyuncu bilgisi UpdateUI:GameStarted ile kaydedildi;
	-- ancak LocalScript'te tam PlayerData yok. Players servisini kullan.
	local allPlayers = Players:GetPlayers()
	for _, p in ipairs(allPlayers) do
		if excludeSelf and p.UserId == player.UserId then continue end
		addSelectButton(container, p.DisplayName, p.UserId, function(uid)
			onSelect(uid)
		end)
	end
end

-- =============================================
-- SERVER'DAN GELEN EVENTLER
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, data)

	-- ---- Kart çekildi: herkese göster ----
	if eventName == "ChanceCardDrawn" then
		CardDrawerLabel.Text = data.drawerName .. " bir şans kartı çekti!"
		CardDescLabel.Text   = "#" .. data.cardId .. "  " .. data.cardDesc
		ChanceCardPanel.Visible = true

		-- 5 saniye sonra otomatik kapat
		task.delay(5, function()
			if ChanceCardPanel.Visible then
				ChanceCardPanel.Visible = false
			end
		end)

	-- ---- Kart iptal / timeout ----
	elseif eventName == "ChanceCardCancelled" then
		ChanceCardPanel.Visible  = false
		ChanceTargetPanel.Visible = false
		clearTargetPanel()
		currentCardId     = nil
		currentTargetType = nil

	-- ---- Hedef seçim ekranı (sadece kart çekene açılır) ----
	elseif eventName == "ShowChanceTarget" then
		currentCardId      = data.cardId
		currentTargetType  = data.targetType

		clearTargetPanel()
		TargetTitleLabel.Text = data.cardDesc

		local tType = data.targetType

		-- --- player: sadece oyuncu seç ---
		if tType == "player" then
			populatePlayerList(TargetPlayerList, false, function(uid)
				selectedTargetUserId = uid
				setConfirmReady(true)
			end)
			TargetPlayerList.Visible = true

		-- --- player_index: oyuncu + tile index ---
		elseif tType == "player_index" then
			populatePlayerList(TargetPlayerList, false, function(uid)
				selectedTargetUserId = uid
				-- Her iki alan da doluysa onayla
				local idx = tonumber(TargetIndexInput.Text)
				setConfirmReady(selectedTargetUserId ~= nil and idx ~= nil and idx >= 0 and idx <= 39)
			end)
			TargetPlayerList.Visible = true
			TargetIndexInput.Visible = true

			TargetIndexInput:GetPropertyChangedSignal("Text"):Connect(function()
				local idx = tonumber(TargetIndexInput.Text)
				setConfirmReady(selectedTargetUserId ~= nil and idx ~= nil and idx >= 0 and idx <= 39)
			end)

		-- --- property / factory: oyuncu seç → o oyuncunun tile'larını listele ---
		elseif tType == "property" or tType == "factory" then
			populatePlayerList(TargetPlayerList, false, function(uid)
				selectedTargetUserId = uid
				selectedTileIndex = nil
				setConfirmReady(false)

				-- Tile listesini doldur
				for _, child in ipairs(TargetTileList:GetChildren()) do
					if child:IsA("TextButton") then child:Destroy() end
				end

				-- Tile isimlerini getirmek için RemoteFunction yok;
				-- BoardData verisi ReplicatedStorage'da, require ile alırız
				local BoardData = require(ReplicatedStorage.Modules.BoardData)
				local tiles     = BoardData.tiles

				local hasAny = false
				for idx = 0, BoardData.totalTiles - 1 do
					local t = tiles[idx]
					if t and t.tileType == tType then
						-- Sahibini bilemeyiz doğrudan LocalScript'te,
						-- bu yüzden TileOwner bilgisini UpdateUI eventlerinden takip ediyoruz.
						-- Şimdilik tüm o tipte tile'ları listele, sunucu doğrular.
						local btnLabel = string.format("[%d] %s", idx, t.name)
						addSelectButton(TargetTileList, btnLabel, idx, function(tileIdx)
							selectedTileIndex = tileIdx
							setConfirmReady(selectedTargetUserId ~= nil)
						end)
						hasAny = true
					end
				end

				TargetTileList.Visible = true
				if not hasAny then
					-- Bu tip tile yok; onay butonunu devre dışı bırak
					setConfirmReady(false)
				end
			end)
			TargetPlayerList.Visible = true

		-- --- property_transfer / factory_transfer: tile seç + alıcı oyuncu seç ---
		elseif tType == "property_transfer" or tType == "factory_transfer" then
			local realType = tType == "property_transfer" and "property" or "factory"

			-- 1. Tile seçimi (tüm talihsiz tile'lar)
			local BoardData = require(ReplicatedStorage.Modules.BoardData)
			local tiles     = BoardData.tiles
			for idx = 0, BoardData.totalTiles - 1 do
				local t = tiles[idx]
				if t and t.tileType == realType then
					local btnLabel = string.format("[%d] %s", idx, t.name)
					addSelectButton(TargetTileList, btnLabel, idx, function(tileIdx)
						selectedTileIndex = tileIdx
						setConfirmReady(selectedTileIndex ~= nil and selectedReceiverUserId ~= nil)
					end)
				end
			end
			TargetTileList.Visible = true

			-- 2. Alıcı oyuncu seçimi
			populatePlayerList(TargetRecvList, true, function(uid)
				selectedReceiverUserId = uid
				setConfirmReady(selectedTileIndex ~= nil and selectedReceiverUserId ~= nil)
			end)
			TargetRecvList.Visible = true
		end

		ChanceTargetPanel.Visible = true

	-- ---- Tile sahipliği değişti ----
	elseif eventName == "TileOwnerCleared" then
		-- Gelecekteki tile seçimlerinde bu tile'ın "sahipsiz" olduğu bilinsin
		-- (LocalScript'te tile ownership cache'i tutmak isteğe bağlı)

	-- ---- Tile maliyet değişti ----
	elseif eventName == "TileCostChanged" then
		-- UI'da göster (isteğe bağlı, notif yeterli olabilir)
		-- showNotification bu dosyada yok; MoneyUI'nin showNotification'ı tetiklenmez
		-- Basit bildirim için ChanceCardPanel'ı geçici kullan
		CardDrawerLabel.Text = "Arsa Değişti!"
		CardDescLabel.Text   = data.tileName .. " → " .. data.newCost .. " TL"
		ChanceCardPanel.Visible = true
		task.delay(3, function()
			if ChanceCardPanel.Visible then
				ChanceCardPanel.Visible = false
			end
		end)
	end
end)

-- =============================================
-- ONAYLA / İPTAL BUTONLARI
-- =============================================

CardCloseBtn.MouseButton1Click:Connect(function()
	ChanceCardPanel.Visible = false
end)

TargetConfirmBtn.MouseButton1Click:Connect(function()
	if not TargetConfirmBtn.Active then return end
	if currentCardId == nil then return end

	local tType = currentTargetType

	local targetData = {}

	if tType == "player" then
		if not selectedTargetUserId then return end
		targetData.targetUserId = selectedTargetUserId

	elseif tType == "player_index" then
		if not selectedTargetUserId then return end
		local idx = tonumber(TargetIndexInput.Text)
		if not idx or idx < 0 or idx > 39 then return end
		targetData.targetUserId = selectedTargetUserId
		targetData.tileIndex    = math.floor(idx)

	elseif tType == "property" or tType == "factory" then
		if not selectedTargetUserId or not selectedTileIndex then return end
		targetData.targetUserId = selectedTargetUserId
		targetData.tileIndex    = selectedTileIndex

	elseif tType == "property_transfer" or tType == "factory_transfer" then
		if not selectedTileIndex or not selectedReceiverUserId then return end
		targetData.tileIndex      = selectedTileIndex
		targetData.receiverUserId = selectedReceiverUserId
	end

	-- Sunucuya gönder
	ChanceCardTarget:FireServer(currentCardId, targetData)

	-- Paneli kapat
	ChanceTargetPanel.Visible = false
	clearTargetPanel()
	currentCardId     = nil
	currentTargetType = nil
end)

TargetCancelBtn.MouseButton1Click:Connect(function()
	-- Seçim iptal edilirse sunucuya bildirim göndermiyoruz;
	-- sunucu zaten 30 sn timeout ile kendi kendine iptal eder.
	ChanceTargetPanel.Visible = false
	clearTargetPanel()
end)
