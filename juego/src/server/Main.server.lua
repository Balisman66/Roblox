-- Obby Extremo: lógica principal del servidor
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local map = Workspace:WaitForChild("Map")
local spawnLocation = map:WaitForChild("SpawnLocation")

local checkpoints = {} -- [player] = CFrame al que volver al reaparecer
local coins = {}
local movers = {}

local function playerFromCharacter(character)
	for _, player in Players:GetPlayers() do
		if player.Character == character then
			return player
		end
	end
	return nil
end

local function teleport(player, cframe)
	local character = player.Character
	if not character then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		root.CFrame = cframe
	end
end

local function sendToSpawn(player)
	teleport(player, spawnLocation.CFrame + Vector3.new(0, 4, 0))
end

local function stats(player)
	return player:FindFirstChild("leaderstats")
end

Players.PlayerAdded:Connect(function(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coinsValue = Instance.new("IntValue")
	coinsValue.Name = "Coins"
	coinsValue.Parent = leaderstats

	local stageValue = Instance.new("IntValue")
	stageValue.Name = "Etapa"
	stageValue.Parent = leaderstats

	local winsValue = Instance.new("IntValue")
	winsValue.Name = "Victorias"
	winsValue.Parent = leaderstats

	player.CharacterAdded:Connect(function()
		local checkpoint = checkpoints[player]
		if checkpoint then
			teleport(player, checkpoint)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	checkpoints[player] = nil
end)

for _, part in map:GetChildren() do
	if not part:IsA("BasePart") then
		continue
	end

	if part.Name == "Moving1" then
		table.insert(movers, {
			part = part,
			home = part.Position,
			axis = Vector3.new(1, 0, 0),
			amp = 6,
			speed = 1.2,
			phase = 0,
		})
	elseif part.Name == "Moving2" then
		table.insert(movers, {
			part = part,
			home = part.Position,
			axis = Vector3.new(0, 0, 1),
			amp = 6,
			speed = 1.0,
			phase = 1.5,
		})
	elseif string.sub(part.Name, 1, 4) == "Coin" then
		table.insert(coins, part)
		part.Touched:Connect(function(hit)
			if part:GetAttribute("Collected") then
				return
			end
			local player = playerFromCharacter(hit.Parent)
			if not player then
				return
			end
			part:SetAttribute("Collected", true)
			part.Transparency = 1
			part.CanCollide = false
			local ls = stats(player)
			if ls then
				ls.Coins.Value += 1
			end
		end)
	elseif string.sub(part.Name, 1, 10) == "Checkpoint" then
		local stage = tonumber(string.sub(part.Name, 11)) or 0
		part.Touched:Connect(function(hit)
			local player = playerFromCharacter(hit.Parent)
			if not player then
				return
			end
			checkpoints[player] = part.CFrame + Vector3.new(0, 4, 0)
			local ls = stats(player)
			if ls then
				ls.Etapa.Value = stage
			end
		end)
	elseif string.sub(part.Name, 1, 4) == "Lava" then
		part.Touched:Connect(function(hit)
			local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = 0
			end
		end)
	elseif part.Name == "Finish" then
		part.Touched:Connect(function(hit)
			local player = playerFromCharacter(hit.Parent)
			if not player then
				return
			end
			checkpoints[player] = nil
			local ls = stats(player)
			if ls then
				ls.Victorias.Value += 1
				ls.Etapa.Value = 0
			end
			print(player.Name .. " ha llegado a la meta")
			task.defer(sendToSpawn, player)
		end)
	end
end

RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, mover in movers do
		mover.part.Position = mover.home + mover.axis * (math.sin(t * mover.speed + mover.phase) * mover.amp)
	end
	for _, coin in coins do
		if not coin:GetAttribute("Collected") then
			coin.CFrame = CFrame.new(coin.Position) * CFrame.Angles(0, t * 2, 0)
		end
	end
end)
