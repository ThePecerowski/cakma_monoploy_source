-- DiceClient.client.lua
-- Zar at butonunu, zar animasyonunu ve taş hareket animasyonunu yönetir.
-- StarterPlayerScripts > DiceClient (LocalScript) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local GameEvents = Remotes:WaitForChild("GameEvents")
local UIEvents   = Remotes:WaitForChild("UIEvents")

local RollDice = GameEvents:WaitForChild("RollDice")  -- RemoteEvent (client→server)
local UpdateUI = UIEvents:WaitForChild("UpdateUI")    -- RemoteEvent (server→client)

-- GUI referansları (MonopolyGui > GameHUD altında olmalı)
local MonopolyGui  = playerGui:WaitForChild("MonopolyGui")
local GameHUD      = MonopolyGui:WaitForChild("GameHUD")
local RollDiceBtn  = GameHUD:WaitForChild("RollDiceBtn")
local DiceDisplay  = GameHUD:WaitForChild("DiceDisplay")    -- Frame içinde Dice1Label, Dice2Label
local Dice1Label   = DiceDisplay:WaitForChild("Dice1Label") -- TextLabel
local Dice2Label   = DiceDisplay:WaitForChild("Dice2Label") -- TextLabel
local TurnLabel    = GameHUD:WaitForChild("TurnLabel")      -- Kimin sırası olduğunu gösterir

-- =============================================
-- DURUM
-- =============================================

local isMyTurn   = false
local isAnimating = false  -- Animasyon sırasında çift tıklamayı engelle

-- =============================================
-- ZAR BUTONU
-- =============================================

-- Başlangıçta gizle
RollDiceBtn.Visible = false

RollDiceBtn.MouseButton1Click:Connect(function()
	if not isMyTurn or isAnimating then return end
	isMyTurn          = false
	RollDiceBtn.Visible = false
	RollDice:FireServer()
end)

-- =============================================
-- SERVER'DAN GELEN EVENTLER
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, data)

	-- ---- Sıra Güncelleme ----
	if eventName == "UpdateTurn" then
		if data.isYourTurn and data.userId == player.UserId then
			isMyTurn            = true
			RollDiceBtn.Visible = true
			TurnLabel.Text      = "Senin sıran!"
			TurnLabel.TextColor3 = Color3.fromRGB(80, 220, 80)
		else
			isMyTurn            = false
			RollDiceBtn.Visible = false
			TurnLabel.Text      = data.displayName .. " oynuyor..."
			TurnLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
		end

	-- ---- Zar Sonucu Animasyonu ----
	elseif eventName == "DiceRolled" then
		isAnimating = true

		-- Önce rastgele değerler göster (spinner efekti)
		local spinFrames = 12
		for i = 1, spinFrames do
			Dice1Label.Text = tostring(math.random(1, 6))
			Dice2Label.Text = tostring(math.random(1, 6))
			task.wait(0.06)
		end

		-- Gerçek değerleri göster
		Dice1Label.Text = tostring(data.dice1)
		Dice2Label.Text = tostring(data.dice2)

		-- Kısa vurgu animasyonu (büyüt-küçült)
		local origSize = DiceDisplay.Size
		local tween = TweenService:Create(
			DiceDisplay,
			TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.new(origSize.X.Scale * 1.3, origSize.X.Offset, origSize.Y.Scale * 1.3, origSize.Y.Offset) }
		)
		tween:Play()
		tween.Completed:Wait()
		local tweenBack = TweenService:Create(
			DiceDisplay,
			TweenInfo.new(0.1),
			{ Size = origSize }
		)
		tweenBack:Play()
		tweenBack.Completed:Wait()

		isAnimating = false

	-- ---- Taş Hareketi Animasyonu ----
	elseif eventName == "MoveStep" then
		-- Yalnızca kendi taşını animasyonla hareket ettir; diğer taşlar PieceManager tarafından
		-- sunucu üzerinde zaten taşındı. Gelişmiş görsel için TweenService kullanılır.
		local tileIndex = data.tileIndex
		local gameBoard = workspace:FindFirstChild("GameBoard")
		if not gameBoard then return end

		local tilePart = gameBoard:FindFirstChild("Tile_" .. tileIndex)
		if not tilePart then return end

		-- Taşın Part'ını bul
		local piecePart = gameBoard:FindFirstChild("Piece_" .. data.userId)
		if not piecePart then return end

		local targetPos = tilePart.Position + Vector3.new(0, tilePart.Size.Y / 2 + 1.5, 0)

		local tween = TweenService:Create(
			piecePart,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = CFrame.new(targetPos) }
		)
		tween:Play()
		-- Animasyonun bitmesini beklemeden devam et (step'ler sunucudan sıralı geliyor)

	-- ---- Hapishane Taşı ----
	elseif eventName == "MoveToJail" then
		local gameBoard = workspace:FindFirstChild("GameBoard")
		if not gameBoard then return end

		local jailTile = gameBoard:FindFirstChild("Tile_" .. data.jailIndex)
		local piecePart = gameBoard:FindFirstChild("Piece_" .. data.userId)
		if not jailTile or not piecePart then return end

		local targetPos = jailTile.Position + Vector3.new(0, jailTile.Size.Y / 2 + 1.5, 0)
		local tween = TweenService:Create(
			piecePart,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = CFrame.new(targetPos) }
		)
		tween:Play()

	-- ---- Hapisten Zar ile Çıkış Başarısız ----
	elseif eventName == "JailEscapeFailed" then
		TurnLabel.Text       = "Zarla çıkış başarısız!"
		TurnLabel.TextColor3 = Color3.fromRGB(220, 80, 80)

	end
end)
