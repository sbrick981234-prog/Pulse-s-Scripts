-----/Services/-----
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-----/Variables/-----
local Player = Players.LocalPlayer

local Signal = ReplicatedStorage.HDAdminClient.Signals.RequestCommand
local Prefix = Player.PlayerGui.HDAdminGUIs.MainFrame.Pages.Settings.Custom["AE1 Prefix"].SettingValue.TextBox.Text

local TargetUsername = ""
local KillLoopConnections = {}
local FlingLoopConnections = {}
local JailLoopConnections = {}

-----/Modules/-----
local UILib = loadstring(game:HttpGet("https://raw.githubusercontent.com/sbrick981234-prog/Pulse-s-Scripts/refs/heads/main/Larp%20UI/Source.lua"))()

-----/Values/-----
local LoopDelay = 1

-----/Functions/-----
function Execute(Source : string)
	local Success, Error = pcall(function()
		if Prefix then
			Signal:InvokeServer(Prefix .. Source)

			print("🟢 | Executing : " .. Source)
		else
			print("🔴 | wait for HD Admin")
		end
	end)

	if not Success then
		print("🔴 | Error : " .. Error)
	end
end

function GetAllPlayers()
	local PlayerNames = {}

	for _, OtherPlayer in Players:GetPlayers() do
		if OtherPlayer ~= Player then
			table.insert(PlayerNames, OtherPlayer.Name)
		end
	end

	return PlayerNames
end

function ResolvePlayer(Input : string) : Player?
	if Input == "" then
		return nil
	end

	local LowerInput = string.lower(Input)

	for _, OtherPlayer in Players:GetPlayers() do
		if string.lower(OtherPlayer.Name) == LowerInput then
			return OtherPlayer
		end
	end

	for _, OtherPlayer in Players:GetPlayers() do
		if string.find(string.lower(OtherPlayer.Name), LowerInput, 1, true) then
			return OtherPlayer
		end
	end

	for _, OtherPlayer in Players:GetPlayers() do
		local LowerDisplay = string.lower(OtherPlayer.DisplayName)

		if LowerDisplay == LowerInput or string.find(LowerDisplay, LowerInput, 1, true) then
			return OtherPlayer
		end
	end

	return nil
end

function ResolvePlayerList(Input : string) : {Player}
	local Result = {}
	local Seen = {}

	for Part in string.gmatch(Input, "[^,]+") do
		local Trimmed = string.match(Part, "^%s*(.-)%s*$")

		if Trimmed ~= "" then
			local Target = ResolvePlayer(Trimmed)

			if Target and not Seen[Target] then
				Seen[Target] = true

				table.insert(Result, Target)
			end
		end
	end

	return Result
end

function DisconnectAll(Connections)
	for _, Connection in ipairs(Connections) do
		Connection:Disconnect()
	end

	table.clear(Connections)
end

-----/Main/-----
local Window = UILib:CreateWindow("Vanta Hub : Free Admin")

task.spawn(function()
	local Troll = Window:CreateTab("Troll")

	Troll:CreateLabel("Bring")

	Troll:CreateButton({
		Text = "Bring All", 

		Callback = function()
			local AllPlayers = GetAllPlayers()

			for _, Player in AllPlayers do
				Execute("bring " .. Player)
			end
		end
	})

	Troll:CreateLabel("Kill")

	Troll:CreateButton({
		Text = "Kill All", 

		Callback = function()
			local AllPlayers = GetAllPlayers()

			for _, Player in AllPlayers do
				Execute("smite " .. Player)
			end
		end
	})
	
	Troll:CreateLabel("Fling")
	
	Troll:CreateButton({
		Text = "Fling All",
		
		Callback = function()
			local AllPlayers = GetAllPlayers()
			
			for _, Player in AllPlayers do
				Execute("fling " .. Player)
			end
		end
	})

	Troll:CreateLabel("Morph")

	local MorphUsername = Player.Name

	Troll:CreateButton({
		Text = "Morph All",

		Callback = function()
			local AllPlayers = GetAllPlayers()

			for _, Player in AllPlayers do
				Execute("char " .. Player .. " " .. MorphUsername)
			end
		end
	})

	Troll:CreateTextbox({
		Text = Player.Name,

		PlaceholderText = "Username",

		Callback = function(Text)
			MorphUsername = Text
		end
	})

	Troll:CreateLabel("Jail")

	Troll:CreateButton({
		Text = "Jail All", 

		Callback = function()
			local AllPlayers = GetAllPlayers()

			for _, Player in AllPlayers do
				Execute("jail " .. Player)
			end
		end
	})
end)

task.spawn(function()
	local Self = Window:CreateTab("Self")

	Self:CreateLabel("Safe Mode")

	Self:CreateToggle({
		Text = "Anti Jail",
		Default = false,

		Callback = function(Value)
			for i = 1, #Workspace:GetChildren() do
				local Child = Workspace:GetChildren()[i]

				if Child.Name == Player.Name .. [['s JailCell]] then
					if Value == true then
						Execute("unJail")
					end
				end
			end

			Workspace.ChildAdded:Connect(function(Child)
				if Child.Name == Player.Name .. [['s JailCell]] then
					if Value == true then
						task.wait(0.1)

						Execute("unJail")
					end
				end
			end)
		end
	})

	Self:CreateToggle({
		Text = "Anti Ice",
		Default = false,

		Callback = function(Value)
			for i = 1, #Workspace:GetChildren() do
				local Child = Workspace:GetChildren()[i]

				if Child.Name == Player.Name .. [['s FreezeBlock]] then
					if Value == true then
						Execute("unIce")
					end
				end
			end

			Workspace.ChildAdded:Connect(function(Child)
				if Child.Name == Player.Name .. [['s FreezeBlock]] then
					if Value == true then
						task.wait(0.1)

						Execute("unIce")
					end
				end
			end)
		end
	})

	Self:CreateToggle({
		Text = "Anti Freeze",
		Default = false,

		Callback = function(Value)
			print("Soon")
		end
	})

	Self:CreateLabel("Other")

	Self:CreateToggle({
		Text = "Auto FF",
		Default = false,

		Callback = function(Value)
			if Player.Character then
				if Value == true then
					Execute("ff")
				end
			end

			Player.CharacterAdded:Connect(function(Character)
				if Value == true then
					Execute("ff")
				end
			end)
		end
	})

	Self:CreateToggle({
		Text = "Auto God",
		Default = false,

		Callback = function(Value)
			if Player.Character then
				if Value == true then
					Execute("god")
				end
			end

			Player.CharacterAdded:Connect(function(Character)
				if Value == true then
					Execute("god")
				end
			end)
		end
	})
end)

task.spawn(function()
	local PlayersTab = Window:CreateTab("Players")

	PlayersTab:CreateLabel("Targets (comma separated)")

	PlayersTab:CreateTextbox({
		Text = "",
		PlaceholderText = "Username1, Username2",

		Callback = function(Text)
			TargetUsername = Text

			local Targets = ResolvePlayerList(Text)

			if #Targets > 0 then
				local Names = {}

				for _, Target in ipairs(Targets) do
					table.insert(Names, Target.Name)
				end

				print("🟢 | Successfully : Resolved " .. #Targets .. " target(s) : " .. table.concat(Names, ", "))
			elseif Text ~= "" then
				print("🟡 | Loading : Searching for " .. Text)
			end
		end
	})

	PlayersTab:CreateButton({
		Text = "Resolve Targets",

		Callback = function()
			local Targets = ResolvePlayerList(TargetUsername)

			if #Targets == 0 then
				print("🔴 | Error : No targets found")

				return
			end

			local Names = {}

			for _, Target in ipairs(Targets) do
				table.insert(Names, Target.Name)
			end

			print("🟢 | Successfully : " .. table.concat(Names, ", "))
		end
	})

	PlayersTab:CreateLabel("Loops")

	PlayersTab:CreateToggle({
		Text = "Kill Loop",
		Default = false,

		Callback = function(Value)
			DisconnectAll(KillLoopConnections)

			if not Value then
				return
			end

			local Targets = ResolvePlayerList(TargetUsername)

			if #Targets == 0 then
				print("🔴 | Error : No targets found")

				return
			end

			for _, Target in ipairs(Targets) do
				Execute("smite " .. Target.Name)

				local Connection = Target.CharacterAdded:Connect(function()
					task.wait(LoopDelay)
					Execute("smite " .. Target.Name)
				end)

				table.insert(KillLoopConnections, Connection)
			end
		end
	})

	PlayersTab:CreateToggle({
		Text = "Fling Loop",
		Default = false,

		Callback = function(Value)
			DisconnectAll(FlingLoopConnections)

			if not Value then
				return
			end

			local Targets = ResolvePlayerList(TargetUsername)

			if #Targets == 0 then
				print("🔴 | Error : No targets found")

				return
			end

			for _, Target in ipairs(Targets) do
				Execute("fling " .. Target.Name)

				local Connection = Target.CharacterAdded:Connect(function()
					task.wait(LoopDelay)
					Execute("fling " .. Target.Name)
				end)

				table.insert(FlingLoopConnections, Connection)
			end
		end
	})

	PlayersTab:CreateToggle({
		Text = "Jail Loop",
		Default = false,

		Callback = function(Value)
			DisconnectAll(JailLoopConnections)

			if not Value then
				return
			end

			local Targets = ResolvePlayerList(TargetUsername)

			if #Targets == 0 then
				print("🔴 | Error : No targets found")

				return
			end

			for _, Target in ipairs(Targets) do
				local TargetName = Target.Name

				Execute("jail " .. TargetName)

				local Connection = Workspace.ChildRemoved:Connect(function(Child)
					if Child.Name == TargetName .. "'s JailCell" then
						task.wait(0.1)
						Execute("jail " .. TargetName)
					end
				end)

				table.insert(JailLoopConnections, Connection)
			end
		end
	})
end)
