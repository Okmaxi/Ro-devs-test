
-- SkillController (LocalScript) - StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FireballRequestEvent  = Remotes:WaitForChild("FireballRequest", 10)
local GenjutsuRequestEvent  = Remotes:WaitForChild("GenjutsuRequest", 10)
local UselessRequestEvent   = Remotes:WaitForChild("UselessRequest", 10)
local InstinctRequestEvent  = Remotes:WaitForChild("InstinctRequest", 10)
local SkillCooldownEvent    = Remotes:WaitForChild("SkillCooldown", 10)
local EquipSkillsEvent      = Remotes:WaitForChild("EquipSkills", 10)
local ForceCooldownEvent    = Remotes:WaitForChild("ForceCooldown", 10)
local PassiveSpeedEvent     = Remotes:WaitForChild("PassiveSpeed", 10)
-- GUI DE HABILIDADES (3 slots)

local skillGui = Instance.new("ScreenGui")
skillGui.Name = "SkillGui"
skillGui.ResetOnSpawn = false
skillGui.Parent = playerGui

local slotsFrame = Instance.new("Frame")
slotsFrame.Size = UDim2.new(0, 240, 0, 70)
slotsFrame.AnchorPoint = Vector2.new(0.5, 1)
slotsFrame.Position = UDim2.new(0.5, 0, 1, -20)
slotsFrame.BackgroundTransparency = 1
slotsFrame.Visible = false
slotsFrame.Parent = skillGui

local uiListLayout = Instance.new("UIListLayout")
uiListLayout.FillDirection = Enum.FillDirection.Horizontal
uiListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
uiListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
uiListLayout.Padding = UDim.new(0, 8)
uiListLayout.Parent = slotsFrame

local slots = {}

for i = 1, 3 do
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 70, 0, 70)
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	frame.BackgroundTransparency = 0.3
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = slotsFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local keyLbl = Instance.new("TextLabel")
	keyLbl.Size = UDim2.new(0, 20, 0, 20)
	keyLbl.Position = UDim2.new(0, 4, 0, 4)
	keyLbl.BackgroundTransparency = 1
	keyLbl.Text = tostring(i)
	keyLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	keyLbl.TextSize = 14
	keyLbl.Font = Enum.Font.GothamBold
	keyLbl.Parent = frame

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0, 20)
	nameLbl.Position = UDim2.new(0, 0, 1, -22)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = ""
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextSize = 11
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Parent = frame

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 0, 0)
	overlay.Position = UDim2.new(0, 0, 0, 0)
	overlay.AnchorPoint = Vector2.new(0, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.4
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 2
	overlay.Parent = frame

	local overlayCorner = Instance.new("UICorner")
	overlayCorner.CornerRadius = UDim.new(0, 8)
	overlayCorner.Parent = overlay

	local cdText = Instance.new("TextLabel")
	cdText.Size = UDim2.new(1, 0, 1, 0)
	cdText.BackgroundTransparency = 1
	cdText.Text = ""
	cdText.TextColor3 = Color3.fromRGB(255, 255, 255)
	cdText.TextSize = 16
	cdText.Font = Enum.Font.GothamBold
	cdText.ZIndex = 3
	cdText.Parent = overlay

	slots[i] = {
		frame   = frame,
		nameLbl = nameLbl,
		overlay = overlay,
		cdText  = cdText,
	}
end


-- ESTADO


local equippedSkills = {}
local onCooldown = {}
local skillActive = false
local activeSkillIndex = nil

skillGui:SetAttribute("SkillActive", false)



local function UpdateSkillGui()
	if #equippedSkills > 0 then
		slotsFrame.Visible = true
		for i = 1, 3 do
			if equippedSkills[i] then
				slots[i].frame.Visible = true
				slots[i].nameLbl.Text = equippedSkills[i]
			else
				slots[i].frame.Visible = false
			end
		end
	else
		slotsFrame.Visible = false
		skillActive = false
		skillGui:SetAttribute("SkillActive", false)
	end
end

local function StartCooldownGui(skillName, duration)
	onCooldown[skillName] = true

	local slotIndex = nil
	for i, name in ipairs(equippedSkills) do
		if name == skillName then slotIndex = i break end
	end
	if not slotIndex then return end

	local slot = slots[slotIndex]
	slot.overlay.Size = UDim2.new(1, 0, 1, 0)
	slot.overlay.Position = UDim2.new(0, 0, 0, 0)

	local tween = TweenService:Create(slot.overlay,
		TweenInfo.new(duration, Enum.EasingStyle.Linear), {
			Size = UDim2.new(1, 0, 0, 0),
		})
	tween:Play()

	local timeLeft = duration
	task.spawn(function()
		while timeLeft > 0 do
			slot.cdText.Text = string.format("%.1f", timeLeft)
			task.wait(0.1)
			timeLeft = timeLeft - 0.1
		end
		slot.cdText.Text = ""
		onCooldown[skillName] = nil
	end)
end


-- INPUT


local keyMap = {
	[Enum.KeyCode.One]   = 1,
	[Enum.KeyCode.Two]   = 2,
	[Enum.KeyCode.Three] = 3,
}

-- Teclas 1/2/3: activar skill
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if keyMap[input.KeyCode] then
		local index = keyMap[input.KeyCode]
		if equippedSkills[index] and not onCooldown[equippedSkills[index]] then

			-- Resetear slot anterior si habia uno seleccionado
			if activeSkillIndex and slots[activeSkillIndex] then
				slots[activeSkillIndex].frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
			end

			activeSkillIndex = index
			skillActive = true
			skillGui:SetAttribute("SkillActive", true)
			if slots[index] then
				slots[index].frame.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
			end
		end
	end
end)

-- Click izquierdo: lanzar skill activa
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if not skillActive then return end

	skillActive = false
	skillGui:SetAttribute("SkillActive", false)
	if slots[activeSkillIndex] then
		slots[activeSkillIndex].frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	end

	local skillName = equippedSkills[activeSkillIndex or 1]
	if not skillName then return end
	if onCooldown[skillName] then return end

	if skillName == "FireBall" then
		local char = player.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local direction = (mouse.Hit.Position - hrp.Position).Unit
		FireballRequestEvent:FireServer(direction)

	elseif skillName == "Genjutsu" then
		GenjutsuRequestEvent:FireServer()

	elseif skillName == "Useless" then
		UselessRequestEvent:FireServer()

	elseif skillName == "Instinct" then
		InstinctRequestEvent:FireServer()
	end
end)

-- Click derecho: cancelar skill activa
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		if skillActive then
			skillActive = false
			skillGui:SetAttribute("SkillActive", false)
			if slots[activeSkillIndex] then
				slots[activeSkillIndex].frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
			end
		end
	end
end)


-- EVENTOS DEL SERVIDOR


SkillCooldownEvent.OnClientEvent:Connect(function(skillName, duration)
	StartCooldownGui(skillName, duration)
end)

-- Al spawnear, limpiar skills
equippedSkills = {}
UpdateSkillGui()
EquipSkillsEvent.OnClientEvent:Connect(function(rngName)
	if rngName == "NONE" then
		equippedSkills = {}
	elseif rngName == "PRUEBA 2" then
		equippedSkills = {"FireBall"}
	elseif rngName == "PRUEBA 1" then
		equippedSkills = {"Genjutsu", "Useless", "Instinct"}
	end
	UpdateSkillGui()
	PassiveSpeedEvent:FireServer(rngName)
end)

ForceCooldownEvent.OnClientEvent:Connect(function(duration)
	for _, skillName in ipairs(equippedSkills) do
		StartCooldownGui(skillName, duration)
	end
	local allSkills = {"Genjutsu", "Useless", "Instinct", "FireBall"}
	for _, skillName in ipairs(allSkills) do
		if not onCooldown[skillName] then
			onCooldown[skillName] = true
			task.delay(duration, function()
				onCooldown[skillName] = nil
			end)
		end
	end
end)