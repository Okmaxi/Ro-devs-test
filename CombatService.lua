-- Sistema hecho por okmaxi / SYSTEM MADE BY okmaxi

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local M1RequestEvent = Remotes:FindFirstChild("M1Request")
if not M1RequestEvent then
	M1RequestEvent = Instance.new("RemoteEvent")
	M1RequestEvent.Name = "M1Request"
	M1RequestEvent.Parent = Remotes
end

local M1AnimEvent = Remotes:FindFirstChild("M1Anim")
if not M1AnimEvent then
	M1AnimEvent = Instance.new("RemoteEvent")
	M1AnimEvent.Name = "M1Anim"
	M1AnimEvent.Parent = Remotes
end

-- ============================================================
-- CONFIGURACION
-- ============================================================
local COOLDOWN_TIME   = 1
local HIT_DAMAGE      = 7
local KNOCKBACK_FORCE = 25
local RAGDOLL_TIME    = 1.2

local Cooldowns = {}

-- ============================================================
-- RAGDOLL R6
-- ============================================================

local function ApplyRagdoll(character)
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	humanoid.PlatformStand = true

	local jointNames = {
		"Neck",
		"Left Shoulder",
		"Right Shoulder",
		"Left Hip",
		"Right Hip",
	}

	for _, jointName in ipairs(jointNames) do
		local joint = character.Torso:FindFirstChild(jointName)
		if not joint or not joint:IsA("Motor6D") then continue end

		local part0 = joint.Part0
		local part1 = joint.Part1
		if not part0 or not part1 then continue end

		local att0 = Instance.new("Attachment")
		att0.CFrame = joint.C0
		att0.Name = "RagdollAtt0_" .. jointName
		att0.Parent = part0

		local att1 = Instance.new("Attachment")
		att1.CFrame = joint.C1
		att1.Name = "RagdollAtt1_" .. jointName
		att1.Parent = part1

		local bsc = Instance.new("BallSocketConstraint")
		bsc.Attachment0 = att0
		bsc.Attachment1 = att1
		bsc.LimitsEnabled = true
		bsc.UpperAngle = 45
		bsc.TwistLimitsEnabled = false
		bsc.Name = "RagdollBSC_" .. jointName
		bsc.Parent = part0

		joint.Enabled = false
	end

	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.CanCollide = true
		end
	end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CanCollide = false
	end
end

-- ============================================================
-- QUITAR RAGDOLL
-- ============================================================

local function RemoveRagdoll(character)
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	for _, joint in ipairs(character.Torso:GetDescendants()) do
		if joint:IsA("Motor6D") then
			joint.Enabled = true
		end
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant.Name:find("RagdollAtt") or descendant.Name:find("RagdollBSC") then
			descendant:Destroy()
		end
	end

	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			part.CanCollide = true
		end
	end

	humanoid.PlatformStand = false
end

-- ============================================================
-- KNOCKBACK
-- ============================================================

local function ApplyKnockback(attackerCharacter, victimCharacter)
	local attackerRoot = attackerCharacter:FindFirstChild("HumanoidRootPart")
	local victimRoot   = victimCharacter:FindFirstChild("HumanoidRootPart")
	if not attackerRoot or not victimRoot then return end

	local direction = (victimRoot.CFrame.Position - attackerRoot.CFrame.Position).Unit

	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (direction + Vector3.new(0, 0.5, 0)) * KNOCKBACK_FORCE
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e5
	bv.Parent = victimRoot

	Debris:AddItem(bv, 0.15)
end

-- ============================================================
-- M1
-- ============================================================

M1RequestEvent.OnServerEvent:Connect(function(attacker)
	local userId = attacker.UserId

	if Cooldowns[userId] then return end
	Cooldowns[userId] = true
	task.delay(COOLDOWN_TIME, function()
		Cooldowns[userId] = nil
	end)

	local attackerChar = attacker.Character
	if not attackerChar then return end

	local attackerRoot = attackerChar:FindFirstChild("HumanoidRootPart")
	if not attackerRoot then return end

	M1AnimEvent:FireAllClients(attacker)
	
	task.wait(0.2)

	local hitbox = Instance.new("Part")
	hitbox.Size = Vector3.new(7, 6, 6)
	hitbox.CFrame = attackerRoot.CFrame * CFrame.new(0, 0, -4)
	hitbox.Transparency = 1
	hitbox.CanCollide = false
	hitbox.Anchored = true
	hitbox.Parent = workspace

	local paramsHitbox = OverlapParams.new()
	paramsHitbox.FilterDescendantsInstances = {attackerChar}
	paramsHitbox.FilterType = Enum.RaycastFilterType.Exclude

	local hitParts = workspace:GetPartBoundsInBox(hitbox.CFrame, hitbox.Size, paramsHitbox)
	hitbox:Destroy()

	local alreadyHit = {}

	for _, part in ipairs(hitParts) do
		local victimChar = part.Parent
		if not victimChar then continue end

		local victimHumanoid = victimChar:FindFirstChildOfClass("Humanoid")
		local victimRoot = victimChar:FindFirstChild("HumanoidRootPart")
		if not victimHumanoid or not victimRoot then continue end

		local victimPlayer = Players:GetPlayerFromCharacter(victimChar)
		if not victimPlayer or victimPlayer == attacker then continue end
		if alreadyHit[victimPlayer.UserId] then continue end
		alreadyHit[victimPlayer.UserId] = true

		if _G.InstinctActive and _G.InstinctActive[victimPlayer.UserId] then continue end

		victimHumanoid:TakeDamage(HIT_DAMAGE)
		ApplyKnockback(attackerChar, victimChar)
		ApplyRagdoll(victimChar)

		task.delay(RAGDOLL_TIME, function()
			if not victimChar or not victimChar.Parent then return end

			RemoveRagdoll(victimChar)

			local hrp = victimChar:FindFirstChild("HumanoidRootPart")
			local hum = victimChar:FindFirstChild("Humanoid")
			if hrp and hum then
				local rayOrigin = hrp.Position
				local rayResult = workspace:Raycast(rayOrigin, Vector3.new(0, -10, 0))

				local groundY = rayResult and rayResult.Position.Y or (hrp.Position.Y - 3)

				hrp.CFrame = CFrame.new(hrp.Position.X, groundY + 3.5, hrp.Position.Z)
				hrp.Velocity = Vector3.zero

				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	Cooldowns[player.UserId] = nil
end)