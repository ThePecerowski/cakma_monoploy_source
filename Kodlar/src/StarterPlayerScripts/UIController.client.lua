-- UIController.client.lua
-- Tüm panel/popup'ların merkezi yöneticisi.
-- Aynı anda yalnızca bir popup görünür; z-index ve "popup stack" bu modül tarafından yönetilir.
-- Panel geçişlerine TweenService animasyonu uygular.
-- StarterPlayerScripts > UIController (LocalScript) olarak eklenecek.

local Players       = game:GetService("Players")
local TweenService  = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local _gui      = playerGui:WaitForChild("MonopolyGui")  -- ScreenGui

-- =============================================
-- PANELLERİ TOPLUCA TANIMLA
-- =============================================
-- Tüm oyun panelleri / frame'leri burada kayıtlıdır.
-- "persistent" = true olanlar diğer popup'lar açıkken gizlenmez (HUD gibi).
-- "isPopup"   = true olanlar birbirini dışlar (aynı anda biri görünür).

local PANEL_DEFS = {
	-- ---- Oyun öncesi ekranlar ----
	{ name = "MainMenu",         persistent = false, isPopup = false },
	{ name = "CreateRoomPanel",  persistent = false, isPopup = false },
	{ name = "JoinRoomPanel",    persistent = false, isPopup = false },
	{ name = "WaitingRoom",      persistent = false, isPopup = false },

	-- ---- Oyun içi HUD (her zaman görünür kalır) ----
	{ name = "GameHUD",          persistent = true,  isPopup = false },

	-- ---- Popup'lar (birbirini dışlar) ----
	{ name = "BuyPopup",         persistent = false, isPopup = true },
	{ name = "RentPopup",        persistent = false, isPopup = true },
	{ name = "ChanceCardPanel",  persistent = false, isPopup = true },
	{ name = "ChanceTargetPanel",persistent = false, isPopup = true },
	{ name = "JailPanel",        persistent = false, isPopup = true },
}

-- Panel referanslarını bul
local panels = {}
for _, def in ipairs(PANEL_DEFS) do
	local frame = _gui:FindFirstChild(def.name)
	if frame then
		panels[def.name] = {
			frame      = frame,
			persistent = def.persistent,
			isPopup    = def.isPopup,
		}
	end
end

-- =============================================
-- ANİMASYON YARDIMCILARI
-- =============================================

local TWEEN_SHOW = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_HIDE = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function tweenVisible(frame, show)
	-- GroupTransparency üzerinden basit fade
	if not frame:FindFirstChildWhichIsA("CanvasGroup") then
		-- CanvasGroup yoksa sadece Visible toggle et
		frame.Visible = show
		return
	end
	local target = show and 0 or 1
	if show then
		frame.Visible = true
	end
	local t = TweenService:Create(frame, show and TWEEN_SHOW or TWEEN_HIDE,
		{ GroupTransparency = target })
	t:Play()
	if not show then
		t.Completed:Once(function()
			frame.Visible = false
		end)
	end
end

-- =============================================
-- EKRAN YÖNETİMİ
-- =============================================

-- Aktif full-screen panel (MainMenu, CreateRoomPanel vs.)
local activeScreen = nil

--- Yalnızca belirtilen tam ekran paneli göster, diğerlerini gizle (popup'lar hariç).
local function showScreen(name)
	for pName, pData in pairs(panels) do
		if not pData.persistent and not pData.isPopup then
			local shouldShow = (pName == name)
			if pData.frame.Visible ~= shouldShow then
				tweenVisible(pData.frame, shouldShow)
			end
		end
	end
	activeScreen = name
end

--- Popup'ı göster (diğer açık popup'ları kapat).
local function showPopup(name)
	for pName, pData in pairs(panels) do
		if pData.isPopup then
			local shouldShow = (pName == name)
			if pData.frame.Visible ~= shouldShow then
				tweenVisible(pData.frame, shouldShow)
			end
		end
	end
end

--- Tüm popup'ları kapat.
local function closeAllPopups()
	for _, pData in pairs(panels) do
		if pData.isPopup and pData.frame.Visible then
			tweenVisible(pData.frame, false)
		end
	end
end

-- =============================================
-- BAŞLANGIÇ DURUMU
-- =============================================

-- Oyun yüklendiğinde yalnızca MainMenu görünür olsun
task.defer(function()
	showScreen("MainMenu")
end)

-- =============================================
-- PUBLIC API
-- =============================================

local UIController = {}

UIController.showScreen    = showScreen
UIController.showPopup     = showPopup
UIController.closeAllPopups = closeAllPopups

--- Belirli bir panel referansını döndür (diğer client scriptleri bu yolu kullanabilir)
function UIController.getPanel(name)
	local p = panels[name]
	return p and p.frame or nil
end

-- =============================================
-- UpdateUI entegrasyonu — merkezi routing
-- Tüm ekran geçişleri buradan yönetilir.
-- Bireysel scriptler (RoomClient, DiceClient vb.) kendi event'lerini
-- doğrudan dinlemeye devam eder; UIController yalnızca ekran geçişini yönetir.
-- =============================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes    = ReplicatedStorage:WaitForChild("Remotes")
local UIEvents   = Remotes:WaitForChild("UIEvents")
local UpdateUI   = UIEvents:WaitForChild("UpdateUI")

UpdateUI.OnClientEvent:Connect(function(eventName, _data)

	-- ---- Oyun başladı: oyun içi HUD'a geç ----
	if eventName == "GameStarted" then
		showScreen("GameHUD")
		closeAllPopups()

	-- ---- Oda kapandı: ana menüye dön ----
	elseif eventName == "RoomClosed" then
		showScreen("MainMenu")
		closeAllPopups()

	-- ---- Satın alma popup ----
	elseif eventName == "ShowBuyOption" then
		showPopup("BuyPopup")

	-- ---- Kira ödendi + el değiştirme seçeneği: RentPopup ----
	elseif eventName == "RentPaid" then
		-- RentPopup'u sadece kirayı ödeyen oyuncuya MoneyUI açar;
		-- UIController burada popup'u öne getirir.
		showPopup("RentPopup")

	-- ---- Şans kartı çekildi (herkese) ----
	elseif eventName == "ChanceCardDrawn" then
		showPopup("ChanceCardPanel")

	-- ---- Şans kartı hedef seçimi (yalnızca çekene) ----
	elseif eventName == "ShowChanceTarget" then
		showPopup("ChanceTargetPanel")

	-- ---- Şans kartı iptal / tamamlandı ----
	elseif eventName == "ChanceCardCancelled" then
		closeAllPopups()

	-- ---- Hapishane seçenekleri ----
	elseif eventName == "ShowJailOptions" then
		showPopup("JailPanel")

	-- ---- Hapis kaçış başarısız → popup kapat ----
	elseif eventName == "JailEscapeFailed" then
		closeAllPopups()

	-- ---- Yeni tur → popup'ları temizle ----
	elseif eventName == "UpdateTurn" then
		-- BuyPopup ve RentPopup önceki turdan kalmışsa kapat
		local buyPopup  = panels["BuyPopup"]
		local rentPopup = panels["RentPopup"]
		if buyPopup  and buyPopup.frame.Visible  then tweenVisible(buyPopup.frame, false) end
		if rentPopup and rentPopup.frame.Visible then tweenVisible(rentPopup.frame, false) end
	end
end)

return UIController
