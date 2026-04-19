-- MoneyUI.client.lua
-- Para göstergesini, kira/satın alma bildirimlerini ve
-- satın alma popup'larını yönetir.
-- StarterPlayerScripts > MoneyUI (LocalScript) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local BuyProperty  = GameEvents:WaitForChild("BuyProperty")   -- RemoteEvent
local BuyFromOwner = GameEvents:WaitForChild("BuyFromOwner")  -- RemoteEvent
local UpdateUI     = UIEvents:WaitForChild("UpdateUI")        -- RemoteEvent

-- =============================================
-- GUI REFERANSLARI
-- =============================================

local MonopolyGui   = playerGui:WaitForChild("MonopolyGui")
local GameHUD       = MonopolyGui:WaitForChild("GameHUD")

-- Para göstergesi (her oyuncunun parası — ScrollingFrame veya birden fazla label)
local MoneyDisplay  = GameHUD:WaitForChild("MoneyDisplay")      -- Frame

-- Satın alma popup'ı
local BuyPopup      = MonopolyGui:WaitForChild("BuyPopup")      -- Frame, başta Visible=false
local BuyTitleLabel = BuyPopup:WaitForChild("TitleLabel")       -- TextLabel (alan adı)
local BuyCostLabel  = BuyPopup:WaitForChild("CostLabel")        -- TextLabel (fiyat)
local BuyRentLabel  = BuyPopup:WaitForChild("RentLabel")        -- TextLabel (kira)
local BuyConfirmBtn = BuyPopup:WaitForChild("ConfirmBtn")       -- TextButton ("Satın Al")
local BuyPassBtn    = BuyPopup:WaitForChild("PassBtn")          -- TextButton ("Geç")

-- Kira + el değiştirme popup'ı
local RentPopup        = MonopolyGui:WaitForChild("RentPopup")        -- Frame, başta Visible=false
local RentInfoLabel    = RentPopup:WaitForChild("InfoLabel")          -- TextLabel
local RentBuyBtn       = RentPopup:WaitForChild("BuyFromOwnerBtn")    -- TextButton ("Satın Al")
local RentCloseBtn     = RentPopup:WaitForChild("CloseBtn")           -- TextButton ("Kapat")

-- Bildirim (geçici, 3 sn sonra kapanır)
local Notification     = GameHUD:WaitForChild("Notification")         -- Frame
local NotifLabel       = Notification:WaitForChild("Label")           -- TextLabel

-- =============================================
-- DURUM
-- =============================================

local pendingBuyTileIndex    = nil   -- Satın alınmak istenen tile
local pendingBuyFromOwnerIdx = nil   -- Sahibinden alınmak istenen tile

-- =============================================
-- YARDIMCI
-- =============================================

local function hideAllPopups()
	BuyPopup.Visible  = false
	RentPopup.Visible = false
end

local notifThread = nil
local function showNotification(text, color)
	NotifLabel.Text       = text
	NotifLabel.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	Notification.Visible  = true

	if notifThread then task.cancel(notifThread) end
	notifThread = task.delay(3, function()
		Notification.Visible = false
	end)
end

-- Para metnini formatla (+/- renk dahil olarak ayarla)
local function formatMoney(amount)
	if amount < 0 then
		return string.format("-%d TL", math.abs(amount))
	end
	return string.format("%d TL", amount)
end

-- =============================================
-- PARA GÖSTERGESİ
-- MoneyDisplay içindeki label'ları oyuncu userId'siyle eşleştir.
-- Label isimleri: "Money_{userId}" olarak oluşturulur.
-- =============================================

local function getOrCreateMoneyLabel(userId, displayName)
	local existing = MoneyDisplay:FindFirstChild("Money_" .. userId)
	if existing then return existing end

	local label = Instance.new("TextLabel")
	label.Name              = "Money_" .. userId
	label.Size              = UDim2.new(1, 0, 0, 28)
	label.BackgroundTransparency = 1
	label.TextScaled        = true
	label.TextXAlignment    = Enum.TextXAlignment.Left
	label.Text              = displayName .. ": 0 TL"
	label.TextColor3        = Color3.fromRGB(255, 255, 255)
	label.Parent            = MoneyDisplay
	return label
end

local function updateMoneyLabel(userId, displayName, amount)
	local label = MoneyDisplay:FindFirstChild("Money_" .. userId)
	if not label then return end

	label.Text = displayName .. ": " .. formatMoney(amount)

	-- Negatif bakiye kırmızı, pozitif beyaz
	if amount < 0 then
		label.TextColor3 = Color3.fromRGB(220, 60, 60)
	else
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

-- =============================================
-- SERVER'DAN GELEN EVENTLER
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, data)

	-- ---- Oyun başladığında para label'larını oluştur ----
	if eventName == "GameStarted" then
		for _, pData in ipairs(data) do
			local lbl = getOrCreateMoneyLabel(pData.userId, pData.displayName)
			lbl.Text = pData.displayName .. ": " .. formatMoney(pData.money)
		end

	-- ---- Tüm oyuncuların para göstergesi güncelle ----
	elseif eventName == "MoneyUpdatedAll" then
		-- displayName bilinmiyor, mevcut label'ı güncelle
		local label = MoneyDisplay:FindFirstChild("Money_" .. data.userId)
		if label then
			-- Label metninden ismi koru
			local currentText = label.Text
			local colonPos    = string.find(currentText, ":")
			local name        = colonPos and string.sub(currentText, 1, colonPos - 1) or "?"
			updateMoneyLabel(data.userId, name, data.money)

			-- Para değişim animasyonu (kısa renk flash)
			local flashColor = data.money < 0
				and Color3.fromRGB(220, 60, 60)
				or  Color3.fromRGB(80, 220, 80)
			local origColor = label.TextColor3
			label.TextColor3 = flashColor
			task.delay(0.4, function()
				if label and label.Parent then
					label.TextColor3 = data.money < 0
						and Color3.fromRGB(220, 60, 60)
						or  Color3.fromRGB(255, 255, 255)
				end
			end)
		end

	-- ---- Satın alma teklifi (boş arsa/fabrika) ----
	elseif eventName == "ShowBuyOption" then
		pendingBuyTileIndex = data.tileIndex
		BuyTitleLabel.Text  = data.tileName
		BuyCostLabel.Text   = "Fiyat: " .. data.cost .. " TL"
		BuyRentLabel.Text   = "Kira: "  .. data.rentCost .. " TL"
		BuyConfirmBtn.Text  = data.isFactory and "Fabrikayı Satın Al" or "Arsayı Satın Al"
		hideAllPopups()
		BuyPopup.Visible = true

	-- ---- Kira ödendi (herkes görür) ----
	elseif eventName == "RentPaid" then
		local msg = data.payerName .. ", " .. data.ownerName
			.. "'e " .. data.tileName .. " için "
			.. data.amount .. " TL kira ödedi."
		showNotification(msg, Color3.fromRGB(220, 200, 80))

		-- Eğer bu oyuncu kira ödeyen ise ve arsa ise el değiştirme popup'ını göster
		if data.payerUserId == player.UserId and data.canBuy then
			pendingBuyFromOwnerIdx = data.tileIndex
			RentInfoLabel.Text = data.tileName .. " için " .. data.amount
				.. " TL kira ödedin.\n" .. data.ownerName
				.. "'den " .. data.buyCost .. " TL'ye satın alabilirsin."
			RentBuyBtn.Text    = "Satın Al (" .. data.buyCost .. " TL)"
			RentPopup.Visible  = true
		end

	-- ---- Arsa sahipliği değişti (herkese bildir) ----
	elseif eventName == "PropertyBought" or eventName == "FactoryBought" then
		local msg = data.ownerName .. ", " .. data.tileName
			.. (eventName == "FactoryBought" and " fabrikasını" or " arsasını")
			.. " satın aldı."
		showNotification(msg, Color3.fromRGB(80, 180, 255))
	end
end)

-- =============================================
-- SATIN ALMA BUTONLARI
-- =============================================

BuyConfirmBtn.MouseButton1Click:Connect(function()
	if pendingBuyTileIndex == nil then return end
	BuyProperty:FireServer(pendingBuyTileIndex)
	pendingBuyTileIndex = nil
	BuyPopup.Visible = false
end)

BuyPassBtn.MouseButton1Click:Connect(function()
	pendingBuyTileIndex = nil
	BuyPopup.Visible = false
end)

RentBuyBtn.MouseButton1Click:Connect(function()
	if pendingBuyFromOwnerIdx == nil then return end
	BuyFromOwner:FireServer(pendingBuyFromOwnerIdx)
	pendingBuyFromOwnerIdx = nil
	RentPopup.Visible = false
end)

RentCloseBtn.MouseButton1Click:Connect(function()
	pendingBuyFromOwnerIdx = nil
	RentPopup.Visible = false
end)
