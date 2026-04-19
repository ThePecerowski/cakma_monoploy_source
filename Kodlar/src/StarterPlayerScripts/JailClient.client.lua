-- JailClient.client.lua
-- Hapishane UI: sıra geldiğinde "Para ile Çık" veya "Zar At" seçeneklerini gösterir.
-- StarterPlayerScripts > JailClient (LocalScript) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local JailAction = GameEvents:WaitForChild("JailAction")  -- RemoteEvent (client→server)
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")      -- RemoteEvent

-- =============================================
-- GUI REFERANSLARI
-- =============================================

local MonopolyGui = playerGui:WaitForChild("PlayerGui") -- düzeltme: PlayerGui altında MonopolyGui
local _gui        = playerGui:WaitForChild("MonopolyGui")

-- Hapishane panel
local JailPanel     = _gui:WaitForChild("JailPanel")         -- Frame, başlangıçta Visible=false
local JailInfoLabel = JailPanel:WaitForChild("InfoLabel")    -- TextLabel ("Hapisteyken sıran geldi!")
local PayBailBtn    = JailPanel:WaitForChild("PayBailBtn")   -- TextButton ("Para ile Çık: 2000 TL")
local RollEscBtn    = JailPanel:WaitForChild("RollEscBtn")   -- TextButton ("Zar At (6 gelirse çık)")

-- Sıra etiketi (DiceClient'tan bağımsız bildirim alanı)
local GameHUD   = _gui:WaitForChild("GameHUD")
local TurnLabel = GameHUD:WaitForChild("TurnLabel")

-- =============================================
-- SERVER'DAN GELEN EVENTLER
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, data)

	-- Hapishane seçenekleri (sadece sırası gelen hapisteki oyuncuya gelir)
	if eventName == "ShowJailOptions" then
		JailInfoLabel.Text = "Hapisteyken sıran geldi!"
		PayBailBtn.Text    = string.format("Para ile Çık (%d TL)", data.bailCost)
		RollEscBtn.Text    = string.format("Zar At  (%d gelirse çık)", data.escapeValue or 6)

		-- Panel aç (boyut tween ile)
		JailPanel.Size    = UDim2.new(0, 0, 0, 0)
		JailPanel.Visible = true
		TweenService:Create(JailPanel,
			TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, 320, 0, 160) }
		):Play()

		if TurnLabel then
			TurnLabel.Text = "Hapisteyken sıran! Bir seçenek seç."
		end

	-- Zar kaçış başarısız
	elseif eventName == "JailEscapeFailed" then
		if TurnLabel then
			TurnLabel.Text = "Zarda 6 gelmedi — sıra bir sonraki oyuncuya geçiyor."
		end
		JailPanel.Visible = false

	-- Herhangi bir UpdateTurn geldiğinde (kendi sırası bitti / başkasının sırası)
	elseif eventName == "UpdateTurn" then
		-- Eğer panel açıksa ve artık sıra bende değilse kapat
		if not data.isYourTurn and JailPanel.Visible then
			JailPanel.Visible = false
		end

	-- MoveToJail: herkese "X hapse gitti" bildirimi
	elseif eventName == "MoveToJail" then
		if TurnLabel and data.userId then
			-- Hapise gönderilen kişinin adını göstermek için local Players
			local jailedPlayer = Players:GetPlayerByUserId(data.userId)
			local name = jailedPlayer and jailedPlayer.DisplayName or ("Oyuncu " .. data.userId)
			TurnLabel.Text = name .. " hapse gönderildi!"
		end
	end
end)

-- =============================================
-- BUTON EYLEMLERİ
-- =============================================

PayBailBtn.MouseButton1Click:Connect(function()
	JailPanel.Visible = false
	JailAction:FireServer("pay")
end)

RollEscBtn.MouseButton1Click:Connect(function()
	JailPanel.Visible = false
	JailAction:FireServer("dice")
end)
