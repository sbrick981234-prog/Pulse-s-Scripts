require(game.ReplicatedStorage.kAPILoader.kAPI)()

-----/Services/-----
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

-----/Variables/-----
local Player = Players.LocalPlayer

-----/Assets/-----
local UILibUrl = "https://raw.githubusercontent.com/sbrick981234-prog/Pulse-s-Scripts/refs/heads/main/Larp%20UI/Source.lua"
local ScriptListUrl = "https://raw.githubusercontent.com/sbrick981234-prog/Pulse-s-Scripts/refs/heads/main/Vanta/Assets/Scripts.lua"

-----/Modules/-----
local UILib = loadstring(game:HttpGet(UILibUrl))()

-----/Values/-----
local ESPTag = "LarpESP"
local ESPWatchedAttribute = "LarpESPWatched"
local ObjectESPTag = "LarpObjectESP"
local FlyVelocityName = "LarpFlyVelocity"
local FlyGyroName = "LarpFlyGyro"

-----/Functions/-----
local function AddToggle(Tab : any, Text : string, Default : boolean, Callback : (boolean) -> ()) : any
	return Tab:CreateToggle({
		Text = Text,
		Default = Default,
		Callback = Callback,
	})
end

local function AddTextbox(Tab : any, Placeholder : string, Callback : (string, boolean) -> ()) : any
	return Tab:CreateTextbox({
		Text = "",
		Placeholder = Placeholder,
		Callback = Callback,
	})
end

local function AddButton(Tab : any, Text : string, Callback : () -> ()) : any
	return Tab:CreateButton({
		Text = Text,
		Callback = Callback,
	})
end

local function LoadScriptList(Source : string) : { any }
	if type(Source) ~= "string" or Source == "" then

		return {}
	end

	local Chunk = loadstring(Source)

	if Chunk then
		local Success, Result = pcall(Chunk)

		if Success and type(Result) == "table" then

			return Result
		end
	end

	local Wrapped = loadstring("return " .. Source)

	if Wrapped then
		local Success, Result = pcall(Wrapped)

		if Success and type(Result) == "table" then

			return Result
		end
	end

	return {}
end

local function ResolvePath(PathString : string) : Instance?
	if PathString == "" then

		return nil
	end

	local Current : Instance? = game

	for Segment in PathString:gmatch("[^%.]+") do
		if not Current then

			return nil
		end

		if Segment == "game" then
			continue
		end

		Current = Current:FindFirstChild(Segment)
	end

	return Current
end

local function GetLocalHumanoid() : Humanoid?
	local Character = Player.Character

	if not Character then

		return nil
	end

	return Character:FindFirstChildOfClass("Humanoid")
end

local function ParseNumber(Text : string, Fallback : number) : number
	local Digits = Text:gsub("%D+", "")

	return tonumber(Digits) or Fallback
end

local function RunScriptEntry(ScriptEntry : any)
	local Success, Error = pcall(function()
		loadstring(ScriptEntry.Source)()
	end)

	if not Success then
		print("🔴 | Error : Failed to load " .. ScriptEntry.Name .. " : " .. tostring(Error))
	end
end

-----/Main/-----
local Window = UILib:CreateWindow("Vanta")

local CharacterTab = Window:CreateTab("Character")
local VisualTab = Window:CreateTab("Visual")
local ScriptHubTab = Window:CreateTab("Script Hub")

task.spawn(function()
	local NoclipConnection
	local FlyConnection

	local OriginalCollide = setmetatable({}, { __mode = "k" })

	local WalkSpeed = StarterPlayer.CharacterWalkSpeed
	local JumpPower = StarterPlayer.CharacterJumpPower
	local JumpHeight = StarterPlayer.CharacterJumpHeight
	local FlySpeed = 50

	local function SetNoclip(State : boolean)
		local Character = Player.Character

		if not Character then

			return
		end

		for _, Descendant in ipairs(Character:GetDescendants()) do
			if not Descendant:IsA("BasePart") then
				continue
			end

			if State then
				if OriginalCollide[Descendant] == nil then
					OriginalCollide[Descendant] = Descendant.CanCollide
				end

				Descendant.CanCollide = false
			else
				local Original = OriginalCollide[Descendant]

				if Original ~= nil then
					Descendant.CanCollide = Original
					OriginalCollide[Descendant] = nil
				end
			end
		end
	end

	local function StopFly()
		if FlyConnection then
			FlyConnection:Disconnect()
			FlyConnection = nil
		end

		local Character = Player.Character

		if not Character then

			return
		end

		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		local Root = Character:FindFirstChild("HumanoidRootPart")

		if Root then
			local Velocity = Root:FindFirstChild(FlyVelocityName)

			if Velocity then
				Velocity:Destroy()
			end

			local Gyro = Root:FindFirstChild(FlyGyroName)

			if Gyro then
				Gyro:Destroy()
			end
		end

		if Humanoid then
			Humanoid.PlatformStand = false
		end
	end

	local function StartFly()
		local Character = Player.Character

		if not Character then

			return
		end

		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		local Root = Character:FindFirstChild("HumanoidRootPart")

		if not Humanoid or not Root then

			return
		end

		local BodyVelocity = Instance.new("BodyVelocity")
		BodyVelocity.Name = FlyVelocityName
		BodyVelocity.MaxForce = Vector3.one * math.huge
		BodyVelocity.Velocity = Vector3.zero
		BodyVelocity.Parent = Root

		local BodyGyro = Instance.new("BodyGyro")
		BodyGyro.Name = FlyGyroName
		BodyGyro.MaxTorque = Vector3.one * math.huge
		BodyGyro.D = 10
		BodyGyro.P = 100
		BodyGyro.CFrame = Root.CFrame
		BodyGyro.Parent = Root

		Humanoid.PlatformStand = true

		FlyConnection = RunService.RenderStepped:Connect(function()
			local Camera = Workspace.CurrentCamera

			if not Camera or not Root.Parent then
				StopFly()

				return
			end

			local Direction = Vector3.zero

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				Direction += Camera.CFrame.LookVector
			end

			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				Direction -= Camera.CFrame.LookVector
			end

			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				Direction -= Camera.CFrame.RightVector
			end

			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				Direction += Camera.CFrame.RightVector
			end

			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				Direction += Vector3.yAxis
			end

			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				Direction -= Vector3.yAxis
			end

			if Direction.Magnitude > 0 then
				Direction = Direction.Unit
			end

			BodyVelocity.Velocity = Direction * FlySpeed
			BodyGyro.CFrame = Camera.CFrame
		end)
	end

	CharacterTab:CreateLabel("Movement")

	AddToggle(CharacterTab, "Noclip", false, function(State : boolean)
		if NoclipConnection then
			NoclipConnection:Disconnect()
			NoclipConnection = nil
		end

		SetNoclip(State)

		if State then
			NoclipConnection = RunService.Stepped:Connect(function()
				SetNoclip(true)
			end)
		end
	end)

	AddToggle(CharacterTab, "Fly", false, function(State : boolean)
		if State then
			StartFly()
		else
			StopFly()
		end
	end)

	AddTextbox(CharacterTab, "FlySpeed : " .. FlySpeed, function(Text : string, EnterPressed : boolean)
		FlySpeed = ParseNumber(Text, FlySpeed)

		if not EnterPressed then

			return
		end
	end)

	CharacterTab:CreateLabel("Humanoid")

	AddTextbox(CharacterTab, "WalkSpeed : " .. WalkSpeed, function(Text : string, EnterPressed : boolean)
		WalkSpeed = ParseNumber(Text, WalkSpeed)

		if not EnterPressed then

			return
		end

		local Humanoid = GetLocalHumanoid()

		if Humanoid then
			Humanoid.WalkSpeed = WalkSpeed
		end
	end)

	if StarterPlayer.CharacterUseJumpPower then
		AddTextbox(CharacterTab, "JumpPower : " .. JumpPower, function(Text : string, EnterPressed : boolean)
			JumpPower = ParseNumber(Text, JumpPower)

			if not EnterPressed then

				return
			end

			local Humanoid = GetLocalHumanoid()

			if Humanoid then
				Humanoid.JumpPower = JumpPower
			end
		end)
	else
		AddTextbox(CharacterTab, "JumpHeight : " .. JumpHeight, function(Text : string, EnterPressed : boolean)
			JumpHeight = ParseNumber(Text, JumpHeight)

			if not EnterPressed then

				return
			end

			local Humanoid = GetLocalHumanoid()

			if Humanoid then
				Humanoid.JumpHeight = JumpHeight
			end
		end)
	end
end)

task.spawn(function()
	local RandomColors : {[Player] : Color3} = {}
	
	local ESPColor = Color3.fromRGB(255, 255, 255)

	local IsESPEnabled = false
	local IsESPTeamColor = false
	local IsESPRandomColors = false
	local IsESPIgnoreTeammates = false
	local IsESPDeathFilter = false
	
	local function GetRandomColorForPlayer(TargetPlayer : Player?) : Color3
		if not TargetPlayer then

			return Color3.fromRGB(math.random(0, 255), math.random(0, 255), math.random(0, 255))
		end

		local Cached = RandomColors[TargetPlayer]

		if not Cached then
			Cached = Color3.fromRGB(math.random(0, 255), math.random(0, 255), math.random(0, 255))
			RandomColors[TargetPlayer] = Cached
		end

		return Cached
	end

	local function IsTeammate(TargetPlayer : Player?) : boolean
		if not TargetPlayer then

			return false
		end

		local MyTeam = Player.Team
		local TheirTeam = TargetPlayer.Team

		return MyTeam ~= nil and TheirTeam ~= nil and MyTeam == TheirTeam
	end

	local function ApplyESP(Model : Model?)
		if not Model or not Model:IsA("Model") then

			return
		end

		local Humanoid = Model:FindFirstChildOfClass("Humanoid")
		local Existing = Model:FindFirstChild(ESPTag)
		local TargetPlayer = Players:GetPlayerFromCharacter(Model)

		if not Humanoid or not IsESPEnabled or (IsESPDeathFilter and Humanoid.Health <= 0) or (IsESPIgnoreTeammates and IsTeammate(TargetPlayer)) then
			if Existing then
				Existing:Destroy()
			end

			return
		end

		local ESP = Existing

		if not ESP then
			ESP = Instance.new("Highlight")
			ESP.Name = ESPTag
			ESP.FillTransparency = 0.5
			ESP.OutlineTransparency = 0
			ESP.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			ESP.Parent = Model
		end

		local Color = ESPColor

		if IsESPTeamColor and TargetPlayer then
			Color = TargetPlayer.TeamColor.Color
		elseif IsESPRandomColors and not IsESPTeamColor then
			Color = GetRandomColorForPlayer(TargetPlayer)
		end

		ESP.FillColor = Color
		ESP.OutlineColor = Color
	end

	local function RefreshAllESP()
		for _, Descendant in ipairs(Workspace:GetDescendants()) do
			if Descendant:IsA("Humanoid") then
				ApplyESP(Descendant.Parent)
			end
		end
	end

	local function WatchHumanoid(Humanoid : Humanoid)
		if Humanoid:GetAttribute(ESPWatchedAttribute) then

			return
		end

		Humanoid:SetAttribute(ESPWatchedAttribute, true)
		
		Humanoid.HealthChanged:Connect(function()
			ApplyESP(Humanoid.Parent)
		end)
	end
	
	VisualTab:CreateLabel("Player ESP")

	AddToggle(VisualTab, "Enable Player ESP", false, function(State : boolean)
		IsESPEnabled = State
		RefreshAllESP()
	end)

	AddToggle(VisualTab, "Team Color", IsESPTeamColor, function(State : boolean)
		IsESPTeamColor = State
		RefreshAllESP()
	end)

	AddToggle(VisualTab, "Random Colors", IsESPRandomColors, function(State : boolean)
		IsESPRandomColors = State

		if not State then
			table.clear(RandomColors)
		end

		RefreshAllESP()
	end)

	AddToggle(VisualTab, "Ignore Teammates", IsESPIgnoreTeammates, function(State : boolean)
		IsESPIgnoreTeammates = State
		RefreshAllESP()
	end)

	AddToggle(VisualTab, "Death Filter", IsESPDeathFilter, function(State : boolean)
		IsESPDeathFilter = State
		RefreshAllESP()
	end)

	Players.PlayerRemoving:Connect(function(LeavingPlayer : Player)
		RandomColors[LeavingPlayer] = nil
	end)
	
	for _, Descendant in ipairs(Workspace:GetDescendants()) do
		if Descendant:IsA("Humanoid") then
			WatchHumanoid(Descendant)
			ApplyESP(Descendant.Parent)
		end
	end

	Workspace.DescendantAdded:Connect(function(Descendant)
		if Descendant:IsA("Humanoid") then
			WatchHumanoid(Descendant)
			ApplyESP(Descendant.Parent)
		end
	end)
end)

task.spawn(function()
	local Paths : {[number] : Instance?} = {}
	local PathCounter : number = 0
	local Enabled : boolean = false
	local ObjectColor : Color3 = Color3.fromRGB(255, 255, 255)
	
	local function ClearObjectESP(Target : Instance?)
		if not Target then

			return
		end

		for _, Descendant in ipairs(Target:GetDescendants()) do
			local Existing = Descendant:FindFirstChild(ObjectESPTag)

			if Existing then
				Existing:Destroy()
			end
		end
	end

	local function UpdateObjectESP(Target : Instance?)
		if not Target then

			return
		end

		for _, Child in ipairs(Target:GetChildren()) do
			if not Child:IsA("BasePart") and not Child:IsA("Model") then
				continue
			end

			local Existing = Child:FindFirstChild(ObjectESPTag)

			if not Enabled then
				if Existing then
					Existing:Destroy()
				end

				continue
			end

			if not Existing then
				Existing = Instance.new("Highlight")
				Existing.Name = ObjectESPTag
				Existing.FillColor = ObjectColor
				Existing.OutlineColor = ObjectColor
				Existing.FillTransparency = 0.5
				Existing.OutlineTransparency = 0
				Existing.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				Existing.Parent = Child
			end
		end
	end

	local function UpdateAllObjectESP()
		for _, Target in pairs(Paths) do
			UpdateObjectESP(Target)
		end
	end
	
	VisualTab:CreateLabel("Object ESP")

	AddToggle(VisualTab, "Enable Object ESP", false, function(State : boolean)
		Enabled = State
		UpdateAllObjectESP()
	end)

	AddTextbox(VisualTab, "Path : ", function(Text : string)
		Text = Text:gsub("%s+", "")
		
		local Parts = Text:split(",")
		local NewPaths = {}
		
		for _, Part in ipairs(Parts) do
			local PartNumber = tonumber(Part)
			
			if not PartNumber then
				continue
			end
			
			table.insert(NewPaths, PartNumber)
		end
		
		Paths = NewPaths
		UpdateAllObjectESP()
	end)
end)

task.spawn(function()
	local ScriptList = LoadScriptList(game:HttpGet(ScriptListUrl))

	if #ScriptList == 0 then
		print("🔴 | Error : Failed to load script list")

		return
	end

	for _, ScriptEntry in ipairs(ScriptList) do
		AddButton(ScriptHubTab, ScriptEntry.Name, function()
			RunScriptEntry(ScriptEntry)
		end)
	end
end)
