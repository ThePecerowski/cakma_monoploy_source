-- TradeClient.client.lua
-- Takas / arsa satış teklifi arayüzü.
-- GameHUD içinde her zaman görünür "TradeBtn" ile açılır.
-- StarterPlayerScripts > TradeClient (LocalScript) olarak eklenecek.

-- Studio'da oluşturulması gereken UI elementleri (MonopolyGui > GameHUD altında):
--   TradeBtn         : TextButton  — "🤝 Takas" butonu
--   TradePanel       : Frame       — Takas paneli (başlangıçta Visible=false)
--     TradePanelClose: TextButton  — Paneli kapat
--     -- TEKLIF ET bölümü --
--     OfferSection   : Frame
--       TargetScroll : ScrollingFrame
--         (Dinamik: PlayerBtn_[userId] TextButton'lar oluşturulur)
--       SelectedPlayerLabel : TextLabel  — "Seçili: ..."
--       PropScroll   : ScrollingFrame
--         (Dinamik: PropBtn_[tileIndex] TextButton'lar oluşturulur)
--       SelectedPropLabel   : TextLabel  — "Arsa: ..."
--       PriceInput   : TextBox          — Fiyat gir
--       SendOfferBtn : TextButton        — "Teklifi Gönder"
--     -- GELEN / AKTİF TEKLİFLER bölümü --
--     OffersScroll   : ScrollingFrame
--       (Dinamik: TradeRow_[tradeId] Frame'ler oluşturulur)

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local PlayerGui   = localPlayer:WaitForChild("PlayerGui")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")

local TradeOffer  = GameEvents:WaitForChild("TradeOffer")
local AcceptTrade = GameEvents:WaitForChild("AcceptTrade")
local RejectTrade = GameEvents:WaitForChild("RejectTrade")

-- =============================================
-- UI REFERANSLARI
-- =============================================

local MonopolyGui = PlayerGui:WaitForChild("MonopolyGui")
local GameHUD     = MonopolyGui:WaitForChild("GameHUD")

local TradeBtn         = GameHUD:WaitForChild("TradeBtn")
local TradePanel       = GameHUD:WaitForChild("TradePanel")
local TradePanelClose  = TradePanel:WaitForChild("TradePanelClose")

-- Teklif et bölümü
local OfferSection       = TradePanel:WaitForChild("OfferSection")
local TargetScroll       = OfferSection:WaitForChild("TargetScroll")
local SelectedPlayerLabel = OfferSection:WaitForChild("SelectedPlayerLabel")
local PropScroll         = OfferSection:WaitForChild("PropScroll")
local SelectedPropLabel  = OfferSection:WaitForChild("SelectedPropLabel")
local PriceInput         = OfferSection:WaitForChild("PriceInput")
local SendOfferBtn       = OfferSection:WaitForChild("SendOfferBtn")

-- Aktif teklifler bölümü
local OffersScroll = TradePanel:WaitForChild("OffersScroll")

-- =============================================
-- DURUM
-- =============================================

local selectedTargetUserId = nil
local selectedTargetName   = nil
local selectedTileIndex    = nil
local selectedTileName     = nil

-- Sunucudan alınan en son oyuncu listesi ve teklif listesi
local cachedPlayerList = {}  -- { { userId, displayName, properties } }
local cachedOfferList  = {}  -- { tradeData }

-- =============================================
-- YARDIMCI
-- =============================================

local function clearChildren(parent, prefix)
	for _, child in ipairs(parent:GetChildren()) do
		if prefix == nil or child.Name:sub(1, #prefix) == prefix then
			child:Destroy()
		end
	end
end

local function createTextButton(name, text, parent, size, position)
	local btn = Instance.new("TextButton")
	btn.Name            = name
	btn.Text            = text
	btn.Size            = size or UDim2.new(1, -8, 0, 36)
	btn.Position        = position or UDim2.new(0, 4, 0, 0)
	btn.BackgroundColor3 = Color3.fromRGB(60, 120, 200)
	btn.TextColor3      = Color3.new(1, 1, 1)
	btn.Font            = Enum.Font.GothamBold
	btn.TextSize        = 14
	btn.AutoButtonColor = true
	btn.Parent          = parent
	return btn
end

-- =============================================
-- PANEL AÇ / KAPAT
-- =============================================

local function openPanel()
	TradePanel.Visible = true
	TradePanel:TweenPosition(
		UDim2.new(0.5, -200, 0.5, -250),
		Enum.EasingDirection.Out,
		Enum.EasingStyle.Back,
		0.35, true
	)
end

local function closePanel()
	TradePanel:TweenPosition(
		UDim2.new(0.5, -200, 1.5, 0),
		Enum.EasingDirection.In,
		Enum.EasingStyle.Quart,
		0.25, true, function()
			TradePanel.Visible = false
		end
	)
end

-- =============================================
-- OYUNCU LİSTESİNİ GÜNCELLE
-- =============================================

local function refreshPlayerList()
	clearChildren(TargetScroll, "PlayerBtn_")

	local yOffset = 0
	for _, info in ipairs(cachedPlayerList) do
		if info.userId ~= localPlayer.UserId then
			local btn = createTextButton(
				"PlayerBtn_" .. info.userId,
				info.displayName,
				TargetScroll,
				UDim2.new(1, -8, 0, 36),
				UDim2.new(0, 4, 0, yOffset)
			)
			btn.MouseButton1Click:Connect(function()
				selectedTargetUserId = info.userId
				selectedTargetName   = info.displayName
				selectedTileIndex    = nil
				selectedTileName     = nil
				SelectedPlayerLabel.Text = "Seçili oyuncu: " .. info.displayName
				SelectedPropLabel.Text   = "Arsa: (seçilmedi)"

				-- O oyuncuya ait arsaları göster
				clearChildren(PropScroll, "PropBtn_")
				local propOffset = 0
				for _, prop in ipairs(info.properties or {}) do
					local pb = createTextButton(
						"PropBtn_" .. prop.tileIndex,
						prop.tileName .. " (" .. prop.cost .. " TL)",
						PropScroll,
						UDim2.new(1, -8, 0, 36),
						UDim2.new(0, 4, 0, propOffset)
					)
					pb.MouseButton1Click:Connect(function()
						selectedTileIndex = prop.tileIndex
						selectedTileName  = prop.tileName
						SelectedPropLabel.Text = "Arsa: " .. prop.tileName
					end)
					propOffset = propOffset + 40
				end
				PropScroll.CanvasSize = UDim2.new(0, 0, 0, propOffset)
			end)
			yOffset = yOffset + 40
		end
	end
	TargetScroll.CanvasSize = UDim2.new(0, 0, 0, yOffset)
end

-- =============================================
-- AKTİF TEKLİFLER LİSTESİNİ GÜNCELLE
-- =============================================

local function refreshOfferList()
	clearChildren(OffersScroll, "TradeRow_")

	local yOffset = 0
	for _, trade in ipairs(cachedOfferList) do
		local isReceived = trade.toUserId   == localPlayer.UserId
		local isSent     = trade.fromUserId == localPlayer.UserId

		local rowFrame = Instance.new("Frame")
		rowFrame.Name            = "TradeRow_" .. trade.tradeId
		rowFrame.Size            = UDim2.new(1, -8, 0, 60)
		rowFrame.Position        = UDim2.new(0, 4, 0, yOffset)
		rowFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
		rowFrame.BorderSizePixel = 0
		rowFrame.Parent          = OffersScroll

		local label = Instance.new("TextLabel")
		label.Size      = UDim2.new(1, -120, 1, 0)
		label.Position  = UDim2.new(0, 4, 0, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font      = Enum.Font.Gotham
		label.TextSize  = 12
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		if isSent then
			label.Text = ("→ %s'e: %s için %d TL"):format(trade.toName, trade.tileName, trade.price)
		else
			label.Text = ("← %s'den: %s için %d TL"):format(trade.fromName, trade.tileName, trade.price)
		end
		label.Parent = rowFrame

		-- Kabul / Red butonları (yalnızca alıcıya göster)
		if isReceived then
			local acceptBtn = Instance.new("TextButton")
			acceptBtn.Name             = "AcceptBtn"
			acceptBtn.Text             = "✓"
			acceptBtn.Size             = UDim2.new(0, 40, 0, 28)
			acceptBtn.Position         = UDim2.new(1, -106, 0.5, -14)
			acceptBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 80)
			acceptBtn.TextColor3       = Color3.new(1, 1, 1)
			acceptBtn.Font             = Enum.Font.GothamBold
			acceptBtn.TextSize         = 16
			acceptBtn.Parent           = rowFrame
			acceptBtn.MouseButton1Click:Connect(function()
				AcceptTrade:FireServer(trade.tradeId)
			end)
		end

		-- Reddet butonu (hem gönderen hem alıcı)
		local rejectBtn = Instance.new("TextButton")
		rejectBtn.Name             = "RejectBtn"
		rejectBtn.Text             = "✗"
		rejectBtn.Size             = UDim2.new(0, 40, 0, 28)
		rejectBtn.Position         = UDim2.new(1, -58, 0.5, -14)
		rejectBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
		rejectBtn.TextColor3       = Color3.new(1, 1, 1)
		rejectBtn.Font             = Enum.Font.GothamBold
		rejectBtn.TextSize         = 16
		rejectBtn.Parent           = rowFrame
		rejectBtn.MouseButton1Click:Connect(function()
			RejectTrade:FireServer(trade.tradeId)
		end)

		yOffset = yOffset + 66
	end
	OffersScroll.CanvasSize = UDim2.new(0, 0, 0, yOffset)
end

-- =============================================
-- BUTON BAĞLANTILARI
-- =============================================

TradeBtn.MouseButton1Click:Connect(function()
	if TradePanel.Visible then
		closePanel()
	else
		openPanel()
	end
end)

TradePanelClose.MouseButton1Click:Connect(closePanel)

SendOfferBtn.MouseButton1Click:Connect(function()
	if not selectedTargetUserId then
		SelectedPlayerLabel.Text = "⚠ Önce bir oyuncu seçin!"
		return
	end
	if not selectedTileIndex then
		SelectedPropLabel.Text = "⚠ Önce bir arsa seçin!"
		return
	end
	local priceText = PriceInput.Text:match("^%s*(%d+)%s*$")
	local price     = tonumber(priceText)
	if not price or price <= 0 then
		PriceInput.PlaceholderText = "⚠ Geçerli fiyat girin"
		return
	end

	TradeOffer:FireServer(selectedTargetUserId, selectedTileIndex, price)

	-- Formu sıfırla
	selectedTargetUserId = nil
	selectedTargetName   = nil
	selectedTileIndex    = nil
	selectedTileName     = nil
	PriceInput.Text      = ""
	SelectedPlayerLabel.Text = "Seçili oyuncu: (seçilmedi)"
	SelectedPropLabel.Text   = "Arsa: (seçilmedi)"
	clearChildren(PropScroll, "PropBtn_")
end)

-- =============================================
-- SUNUCU OLAYLARI
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, data)
	-- ---- OYUN BAŞLADI: oyuncu listesini al ----
	if eventName == "GameStarted" then
		-- Oyuncu listesini sunucudan çekmek için PlayerList isteği gönderilmez;
		-- MoneyUpdatedAll / TradeOffersUpdated ile güncel tutulur.
		cachedPlayerList = {}
		cachedOfferList  = {}

	-- ---- PARA GÜNCELLENDİ: oyuncu listesini güncelle ----
	elseif eventName == "MoneyUpdatedAll" then
		-- data.players = { { userId, displayName, money, properties = {...} } }
		if data and data.players then
			cachedPlayerList = data.players
			refreshPlayerList()
		end

	-- ---- TAKAS TEKLİFİ ALINDI ----
	elseif eventName == "TradeOfferReceived" then
		-- Gelen teklifi listeye ekle
		table.insert(cachedOfferList, data)
		refreshOfferList()

		-- Kısa bildirim
		local notif = Instance.new("TextLabel")
		notif.Name             = "TradeNotif"
		notif.Text             = ("🤝 %s arsanız için teklif verdi!"):format(data.fromName)
		notif.Size             = UDim2.new(0, 320, 0, 40)
		notif.Position         = UDim2.new(0.5, -160, 0, 80)
		notif.BackgroundColor3 = Color3.fromRGB(50, 100, 180)
		notif.TextColor3       = Color3.new(1, 1, 1)
		notif.Font             = Enum.Font.GothamBold
		notif.TextSize         = 14
		notif.ZIndex           = 20
		notif.Parent           = MonopolyGui
		task.delay(4, function()
			if notif and notif.Parent then notif:Destroy() end
		end)

	-- ---- TEKLİFLER GÜNCELLENDİ ----
	elseif eventName == "TradeOffersUpdated" then
		if data and data.trades then
			cachedOfferList = data.trades
			refreshOfferList()
		end

	-- ---- TEKLİF KABUL EDİLDİ ----
	elseif eventName == "TradeAccepted" then
		-- Kabul edilen teklifi listeden çıkar
		for i, trade in ipairs(cachedOfferList) do
			if trade.tradeId == data.tradeId then
				table.remove(cachedOfferList, i)
				break
			end
		end
		refreshOfferList()

	-- ---- TEKLİF REDDEDİLDİ ----
	elseif eventName == "TradeRejected" then
		for i, trade in ipairs(cachedOfferList) do
			if trade.tradeId == data.tradeId then
				table.remove(cachedOfferList, i)
				break
			end
		end
		refreshOfferList()

	-- ---- HATA ----
	elseif eventName == "TradeError" then
		-- Kısa hata mesajı göster
		local errLabel = Instance.new("TextLabel")
		errLabel.Name             = "TradeErrNotif"
		errLabel.Text             = "⚠ " .. (data and data.reason or "Bilinmeyen hata")
		errLabel.Size             = UDim2.new(0, 300, 0, 36)
		errLabel.Position         = UDim2.new(0.5, -150, 0, 130)
		errLabel.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
		errLabel.TextColor3       = Color3.new(1, 1, 1)
		errLabel.Font             = Enum.Font.Gotham
		errLabel.TextSize         = 13
		errLabel.ZIndex           = 20
		errLabel.Parent           = MonopolyGui
		task.delay(3, function()
			if errLabel and errLabel.Parent then errLabel:Destroy() end
		end)
	end
end)
