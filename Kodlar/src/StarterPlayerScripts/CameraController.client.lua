-- CameraController.client.lua
-- Oyun başladığında kamerayı Monopoly çapraz kuş bakışına alır ve kilitler.
-- StarterPlayerScripts > CameraController (LocalScript) olarak eklenecek.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Remotes  = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents = Remotes:WaitForChild("UIEvents")
local UpdateUI = UIEvents:WaitForChild("UpdateUI")

-- =============================================
-- KAMERA AYARLARI
-- Bu değerleri tahtanın boyutuna göre ayarla.
-- =============================================

local CAMERA_CONFIG = {
	-- Tahta merkezinin Workspace'teki adı
	-- Workspace > GameBoard > Center (Part, Anchored)
	boardCenterName = "Center",

	-- Tahta merkezine göre kamera ofseti
	-- X ve Z: çapraz bakış açısı
	-- Y: yükseklik
	offsetX = 55,
	offsetY = 85,
	offsetZ = 55,

	-- Kamera geçiş animasyonu süresi (saniye)
	tweenDuration = 1.5,
}

-- =============================================
-- İÇ DURUM
-- =============================================

local isGameCamera = false     -- Oyun kamerası aktif mi
local boardCenter  = nil       -- Tahtanın merkez pozisyonu (Vector3)
local targetCFrame = nil       -- Kameranın tutulacağı CFrame

-- =============================================
-- YARDIMCI FONKSİYONLAR
-- =============================================

-- GameBoard'un merkez Part'ını bul ve pozisyonunu döndür
local function getBoardCenter()
	local gameBoard = workspace:FindFirstChild("GameBoard")
	if not gameBoard then
		warn("[CameraController] Workspace içinde 'GameBoard' bulunamadı!")
		return Vector3.new(0, 0, 0)
	end
	local centerPart = gameBoard:FindFirstChild(CAMERA_CONFIG.boardCenterName)
	if not centerPart then
		warn("[CameraController] GameBoard içinde '" .. CAMERA_CONFIG.boardCenterName .. "' Part bulunamadı!")
		return gameBoard:GetModelCFrame().Position
	end
	return centerPart.Position
end

-- Hedef CFrame'i hesapla
local function calcTargetCFrame(center)
	local offset = Vector3.new(
		CAMERA_CONFIG.offsetX,
		CAMERA_CONFIG.offsetY,
		CAMERA_CONFIG.offsetZ
	)
	return CFrame.new(center + offset, center)
end

-- =============================================
-- KAMERA KURULUMU
-- =============================================

local function setupGameCamera()
	boardCenter  = getBoardCenter()
	targetCFrame = calcTargetCFrame(boardCenter)

	-- Scripable moda al
	camera.CameraType = Enum.CameraType.Scriptable

	-- Mevcut pozisyondan hedef pozisyona yumuşak geçiş
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(CAMERA_CONFIG.tweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = targetCFrame }
	)
	tween:Play()

	isGameCamera = true
end

-- =============================================
-- KAMERA KİLİTLEME (Her frame sabit tut)
-- Oyuncu sürükleme / scroll ile kamerayı hareket ettiremez.
-- =============================================

RunService.RenderStepped:Connect(function()
	if isGameCamera and targetCFrame then
		-- Kameranın Scriptable modda kaymamasını garantile
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		camera.CFrame = targetCFrame
	end
end)

-- Mouse scroll'u devre dışı bırak (zoom engeli)
UserInputService.InputChanged:Connect(function(input)
	if isGameCamera and input.UserInputType == Enum.UserInputType.MouseWheel then
		-- Hiçbir şey yapma → zoom olmasını engeller
	end
end)

-- =============================================
-- KAMERA AÇISI DÖNDÜRME
-- 4 köşe açısı: KD, KB, GB, GD (yükseklik sabit)
-- =============================================

-- Her açı için (offsetX, offsetZ) çifti; offsetY sabittir.
local CAMERA_ANGLES = {
	{  CAMERA_CONFIG.offsetX,  CAMERA_CONFIG.offsetZ },  -- 1: Kuzey-Doğu
	{ -CAMERA_CONFIG.offsetX,  CAMERA_CONFIG.offsetZ },  -- 2: Kuzey-Batı
	{ -CAMERA_CONFIG.offsetX, -CAMERA_CONFIG.offsetZ },  -- 3: Güney-Batı
	{  CAMERA_CONFIG.offsetX, -CAMERA_CONFIG.offsetZ },  -- 4: Güney-Doğu
}
local currentAngle = 1

local function rotateCameraToAngle(angleIndex)
	if not boardCenter then return end
	local ax, az = CAMERA_ANGLES[angleIndex][1], CAMERA_ANGLES[angleIndex][2]
	local offset  = Vector3.new(ax, CAMERA_CONFIG.offsetY, az)
	targetCFrame  = CFrame.new(boardCenter + offset, boardCenter)

	TweenService:Create(
		camera,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = targetCFrame }
	):Play()
end

-- Kamera döndürme butonunu GameHUD'a bağla
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

task.defer(function()
	local gui      = playerGui:WaitForChild("MonopolyGui")
	local hud      = gui:WaitForChild("GameHUD")
	local rotateBtn = hud:WaitForChild("RotateCameraBtn")

	rotateBtn.MouseButton1Click:Connect(function()
		if not isGameCamera then return end
		currentAngle = (currentAngle % #CAMERA_ANGLES) + 1
		rotateCameraToAngle(currentAngle)
	end)
end)

-- =============================================
-- SERVER'DAN "GameStarted" SİNYALİ
-- =============================================

UpdateUI.OnClientEvent:Connect(function(eventName, _data)
	if eventName == "GameStarted" then
		setupGameCamera()
	end
end)
