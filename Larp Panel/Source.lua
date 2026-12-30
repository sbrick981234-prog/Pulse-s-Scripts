-----/Services/-----
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-----/Variables/-----
local Player = Players.LocalPlayer
local PanelPart : Part
local EqualizerPart : Part
local PanelSurface : SurfaceGui
local EqualizerSurface : SurfaceGui
local PanelRoot : Frame
local PanelScale : UIScale
local MainFrame : CanvasGroup
local MusicList : ScrollingFrame
local UrlBox : TextBox
local NameBox : TextBox
local EqualizerButton : TextButton
local EqualizerRoot : Frame
local EqualizerScale : UIScale
local EqualizerFrame : CanvasGroup
local MusicsFolder : Folder
local CurrentSound : Sound
local TrackEntries = {}
local SliderValues = {
	Speed = 1,
	Bass = 0,
	Pitch = 0,
}
local OrbitAngle = math.pi
local OrbitRadius = 6
local OrbitHeight = 1.5
local EqOrbitAngle = math.pi + 0.7
local EqOrbitRadius = 6
local EqOrbitHeight = 1.5
local HandleDragging = false
local HandleDragStartX = 0
local HandleStartAngle = 0
local Initialized = false
local EqInitialized = false
local IsEqualizerOpen = false
local Connections = {}
local Sliders = {}

-----/Assets/-----
local Icons = {
	Close = "rbxassetid://95068687055250",
	Music = "rbxassetid://110952058341414",
	Play = "rbxassetid://95810174193700",
	Pause = "rbxassetid://109211249571561",
	Brain = "rbxassetid://80540757208334",
}

-----/Values/-----
local Colors = {
	Background = Color3.fromRGB(0, 0, 0),
	Secondary = Color3.fromRGB(10, 10, 10),
	White = Color3.fromRGB(255, 255, 255),
	Hover = Color3.fromRGB(20, 20, 20),
	Selected = Color3.fromRGB(30, 30, 30),
	Dim = Color3.fromRGB(120, 120, 120),
	Danger = Color3.fromRGB(60, 10, 10),
}
local Config = {
	MainSize = Vector3.new(4, 3, 0.05),
	MainCanvas = Vector2.new(500, 375),
	EqualizerSize = Vector3.new(3.5, 2.5, 0.05),
	EqualizerCanvas = Vector2.new(450, 320),
	FollowSpeed = 8,
	OpenTime = 0.25,
}

-----/Functions/-----
local function ObjectTween(Arguments)
	local Object = Arguments.Object

	if not Object then
		return
	end

	local Time = Arguments.Time or 0.25
	local Info = TweenInfo.new(Time, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

	task.spawn(function()
		local MainTween

		if Arguments.MainTransparency ~= nil then
			if Object:IsA("CanvasGroup") then
				MainTween = TweenService:Create(Object, Info, {
					GroupTransparency = Arguments.MainTransparency,
				})

				MainTween:Play()
			elseif Object:IsA("GuiObject") then
				MainTween = TweenService:Create(Object, Info, {
					BackgroundTransparency = Arguments.MainTransparency,
				})

				MainTween:Play()
			end
		end

		if Arguments.OutlineTransparency ~= nil then
			local UIStroke = Object:FindFirstChildOfClass("UIStroke")

			if UIStroke then
				TweenService:Create(UIStroke, Info, {
					Transparency = Arguments.OutlineTransparency,
				}):Play()
			end
		end

		if Arguments.ShadowTransparency ~= nil then
			local UIShadow = Object:FindFirstChildOfClass("UIShadow")

			if UIShadow then
				TweenService:Create(UIShadow, Info, {
					Transparency = Arguments.ShadowTransparency,
				}):Play()
			end
		end

		if Arguments.BlurTransparency ~= nil then
			local UIBlur = Object:FindFirstChildOfClass("UIBlur")

			if UIBlur then
				TweenService:Create(UIBlur, Info, {
					Transparency = Arguments.BlurTransparency,
				}):Play()
			end
		end

		if not Arguments.Callback then
			return
		end

		if MainTween then
			MainTween.Completed:Connect(Arguments.Callback)
		else
			Arguments.Callback()
		end
	end)
end

local function ApplyStroke(Object : Instance)
	local Stroke = Instance.new("UIStroke")
	Stroke.Color = Colors.White
	Stroke.Transparency = 0.8
	Stroke.Parent = Object

	return Stroke
end

local function ApplyCorner(Object : Instance, Radius : number)
	local Corner = Instance.new("UICorner")
	Corner.CornerRadius = UDim.new(0, Radius)
	Corner.Parent = Object

	return Corner
end

local function CreatePanelPart() : Part
	local Part = Instance.new("Part")
	Part.Name = "LarpPanelPart"
	Part.Size = Config.MainSize
	Part.Anchored = true
	Part.CanCollide = false
	Part.CanQuery = true
	Part.CanTouch = false
	Part.Transparency = 1
	Part.CastShadow = false
	Part.Parent = Workspace

	return Part
end

local function CreateEqualizerPart() : Part
	local Part = Instance.new("Part")
	Part.Name = "LarpEqualizerPart"
	Part.Size = Config.EqualizerSize
	Part.Anchored = true
	Part.CanCollide = false
	Part.CanQuery = true
	Part.CanTouch = false
	Part.Transparency = 1
	Part.CastShadow = false
	Part.Parent = Workspace

	return Part
end

local function CreateSurfaceGui(ParentPart : Part, CanvasSize : Vector2) : SurfaceGui
	local Surface = Instance.new("SurfaceGui")
	Surface.Name = "LarpSurface"
	Surface.Face = Enum.NormalId.Front
	Surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	Surface.CanvasSize = CanvasSize
	Surface.LightInfluence = 0
	Surface.Active = true
	Surface.Parent = ParentPart

	return Surface
end

local function HasExecutorDownloadSupport() : boolean
	return typeof(getcustomasset) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
end

local function DownloadAndRegisterTrack(Url : string, CustomName : string) : Sound?
	local FileName = CustomName .. ".mp3"

	if not isfile(FileName) then
		local Ok, Response = pcall(function()
			return game:HttpGet(Url)
		end)

		if not Ok or type(Response) ~= "string" or #Response == 0 then
			print("🔴 | Error : Failed to download track")

			return nil
		end

		local WriteOk, WriteErr = pcall(function()
			writefile(FileName, Response)
		end)

		if not WriteOk then
			print("🔴 | Error : Failed to write track file - " .. tostring(WriteErr))

			return nil
		end
	end

	local AssetOk, AssetId = pcall(function()
		return getcustomasset(FileName)
	end)

	if not AssetOk or type(AssetId) ~= "string" or AssetId == "" then
		print("🔴 | Error : getcustomasset failed")

		return nil
	end

	local Sound = Instance.new("Sound")
	Sound.Name = FileName
	Sound.SoundId = AssetId
	Sound.Volume = 0.5
	Sound.Parent = MusicsFolder

	local Eq = Instance.new("EqualizerSoundEffect")
	Eq.LowGain = SliderValues.Bass
	Eq.MidGain = 0
	Eq.HighGain = 0
	Eq.Parent = Sound

	local Pitch = Instance.new("PitchShiftSoundEffect")
	Pitch.Octave = SliderValues.Pitch
	Pitch.Parent = Sound

	ApplySettingsToSound(Sound)

	return Sound
end

local function ExtractAssetId(Input : string) : string?
	local Trimmed = Input:match("^%s*(.-)%s*$")

	if Trimmed == "" then
		return nil
	end

	local Match = Trimmed:match("rbxassetid://(%d+)")

	if Match then
		return "rbxassetid://" .. Match
	end

	Match = Trimmed:match("roblox%.com/library/(%d+)")

	if Match then
		return "rbxassetid://" .. Match
	end

	Match = Trimmed:match("roblox%.com/audio/(%d+)")

	if Match then
		return "rbxassetid://" .. Match
	end

	if Trimmed:match("^%d+$") then
		return "rbxassetid://" .. Trimmed
	end

	return nil
end

local function SaveSettings()
	Player:SetAttribute("LarpEqSpeed", SliderValues.Speed)
	Player:SetAttribute("LarpEqBass", SliderValues.Bass)
	Player:SetAttribute("LarpEqPitch", SliderValues.Pitch)
end

local function LoadSettings()
	local Speed = Player:GetAttribute("LarpEqSpeed")
	local Bass = Player:GetAttribute("LarpEqBass")
	local Pitch = Player:GetAttribute("LarpEqPitch")

	if typeof(Speed) == "number" then
		SliderValues.Speed = Speed
	end

	if typeof(Bass) == "number" then
		SliderValues.Bass = Bass
	end

	if typeof(Pitch) == "number" then
		SliderValues.Pitch = Pitch
	end
end

local function ApplySettingsToSound(Sound : Sound)
	if not Sound then
		return
	end

	Sound.PlaybackSpeed = SliderValues.Speed

	local Eq = Sound:FindFirstChildOfClass("EqualizerSoundEffect")

	if not Eq then
		Eq = Instance.new("EqualizerSoundEffect")
		Eq.Parent = Sound
	end

	Eq.LowGain = SliderValues.Bass

	local Pitch = Sound:FindFirstChildOfClass("PitchShiftSoundEffect")

	if not Pitch then
		Pitch = Instance.new("PitchShiftSoundEffect")
		Pitch.Parent = Sound
	end

	Pitch.Octave = SliderValues.Pitch
end

local function ApplySettingsToAll()
	if not MusicsFolder then
		return
	end

	for _, Sound in ipairs(MusicsFolder:GetChildren()) do
		if Sound:IsA("Sound") then
			ApplySettingsToSound(Sound)
		end
	end
end

local function CreateSlider(Name : string, Parent : Frame, YPos : number, MinVal : number, MaxVal : number, Default : number, Suffix : string)
	local Container = Instance.new("Frame")
	Container.Name = Name .. "Container"
	Container.Size = UDim2.new(1, -20, 0, 44)
	Container.Position = UDim2.fromOffset(10, YPos)
	Container.BackgroundTransparency = 1
	Container.Parent = Parent

	local Label = Instance.new("TextLabel")
	Label.Name = "Name"
	Label.Size = UDim2.fromOffset(80, 14)
	Label.Position = UDim2.fromOffset(0, 0)
	Label.BackgroundTransparency = 1
	Label.Font = Enum.Font.Code
	Label.Text = Name
	Label.TextColor3 = Colors.White
	Label.TextSize = 13
	Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Parent = Container

	local ValueLabel = Instance.new("TextLabel")
	ValueLabel.Name = "Value"
	ValueLabel.Size = UDim2.fromOffset(100, 14)
	ValueLabel.Position = UDim2.new(1, -100, 0, 0)
	ValueLabel.BackgroundTransparency = 1
	ValueLabel.Font = Enum.Font.Code
	ValueLabel.Text = string.format("%.2f", Default) .. Suffix
	ValueLabel.TextColor3 = Colors.Dim
	ValueLabel.TextSize = 13
	ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
	ValueLabel.Parent = Container

	local Track = Instance.new("Frame")
	Track.Name = "Track"
	Track.Size = UDim2.new(1, 0, 0, 8)
	Track.Position = UDim2.fromOffset(0, 22)
	Track.BackgroundColor3 = Colors.Secondary
	Track.BorderSizePixel = 0
	Track.Parent = Container

	ApplyCorner(Track, 4)

	local Fill = Instance.new("Frame")
	Fill.Name = "Fill"
	Fill.Size = UDim2.new((Default - MinVal) / (MaxVal - MinVal), 0, 1, 0)
	Fill.BackgroundColor3 = Colors.White
	Fill.BorderSizePixel = 0
	Fill.Parent = Track

	ApplyCorner(Fill, 4)

	local Knob = Instance.new("Frame")
	Knob.Name = "Knob"
	Knob.Size = UDim2.fromOffset(14, 14)
	Knob.Position = UDim2.new((Default - MinVal) / (MaxVal - MinVal), -7, 0.5, -7)
	Knob.BackgroundColor3 = Colors.White
	Knob.BorderSizePixel = 0
	Knob.Parent = Track

	ApplyCorner(Knob, 7)

	local Click = Instance.new("TextButton")
	Click.Name = "Click"
	Click.Size = UDim2.new(1, 0, 0, 24)
	Click.Position = UDim2.fromOffset(0, 14)
	Click.BackgroundTransparency = 1
	Click.Text = ""
	Click.Parent = Container

	local function SetValue(Value : number)
		Value = math.clamp(Value, MinVal, MaxVal)
		local Alpha = (Value - MinVal) / (MaxVal - MinVal)
		Fill.Size = UDim2.new(Alpha, 0, 1, 0)
		Knob.Position = UDim2.new(Alpha, -7, 0.5, -7)
		ValueLabel.Text = string.format("%.2f", Value) .. Suffix
		SliderValues[Name] = Value
		ApplySettingsToAll()
		SaveSettings()
	end

	Click.MouseButton1Down:Connect(function()
		local TrackAbsPos = Track.AbsolutePosition.X
		local TrackAbsSize = Track.AbsoluteSize.X

		local function UpdateFromMouse()
			local MouseX = UserInputService:GetMouseLocation().X
			local Alpha = math.clamp((MouseX - TrackAbsPos) / TrackAbsSize, 0, 1)
			SetValue(MinVal + (MaxVal - MinVal) * Alpha)
		end

		UpdateFromMouse()

		local MoveConn
		MoveConn = UserInputService.InputChanged:Connect(function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseMovement then
				UpdateFromMouse()
			end
		end)

		local EndConn
		EndConn = UserInputService.InputEnded:Connect(function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 then
				MoveConn:Disconnect()
				EndConn:Disconnect()
			end
		end)
	end)

	Sliders[Name] = SetValue

	return SetValue
end

local function UpdateTrackVisual(Entry : Frame, Sound : Sound)
	local PlayButton = Entry:FindFirstChild("PlayButton")

	if not PlayButton then
		return
	end

	if CurrentSound == Sound and Sound.IsPlaying then
		PlayButton.Image = Icons.Pause
	else
		PlayButton.Image = Icons.Play
	end
end

local function StopCurrentSound()
	if CurrentSound then
		CurrentSound:Stop()

		local Entry = TrackEntries[CurrentSound]

		if Entry then
			UpdateTrackVisual(Entry, CurrentSound)
		end

		CurrentSound = nil
	end
end

local function PlayTrack(Sound : Sound)
	if CurrentSound == Sound and Sound.IsPlaying then
		StopCurrentSound()

		return
	end

	StopCurrentSound()
	CurrentSound = Sound
	ApplySettingsToSound(Sound)
	Sound:Play()

	local Entry = TrackEntries[Sound]

	if Entry then
		UpdateTrackVisual(Entry, Sound)
	end
end

local function RemoveTrack(Sound : Sound)
	if CurrentSound == Sound then
		StopCurrentSound()
	end

	local Entry = TrackEntries[Sound]

	if Entry then
		Entry:Destroy()
		TrackEntries[Sound] = nil
	end

	Sound:Destroy()
end

local function AddTrackEntry(Sound : Sound)
	if TrackEntries[Sound] then
		return
	end

	local Entry = Instance.new("Frame")
	Entry.Name = Sound.Name .. "Entry"
	Entry.Size = UDim2.new(1, -8, 0, 36)
	Entry.BackgroundColor3 = Colors.Secondary
	Entry.BorderSizePixel = 0
	Entry.Parent = MusicList

	ApplyCorner(Entry, 6)
	ApplyStroke(Entry)

	local PlayButton = Instance.new("ImageButton")
	PlayButton.Name = "PlayButton"
	PlayButton.Size = UDim2.fromOffset(20, 20)
	PlayButton.Position = UDim2.fromOffset(8, 8)
	PlayButton.BackgroundTransparency = 1
	PlayButton.Image = Icons.Play
	PlayButton.ImageColor3 = Colors.White
	PlayButton.Parent = Entry

	local NameLabel = Instance.new("TextLabel")
	NameLabel.Name = "Name"
	NameLabel.Size = UDim2.new(1, -80, 1, 0)
	NameLabel.Position = UDim2.fromOffset(34, 0)
	NameLabel.BackgroundTransparency = 1
	NameLabel.Font = Enum.Font.Code
	NameLabel.Text = Sound.Name
	NameLabel.TextColor3 = Colors.White
	NameLabel.TextSize = 14
	NameLabel.TextXAlignment = Enum.TextXAlignment.Left
	NameLabel.Parent = Entry

	local RemoveButton = Instance.new("TextButton")
	RemoveButton.Name = "RemoveButton"
	RemoveButton.Size = UDim2.fromOffset(24, 24)
	RemoveButton.Position = UDim2.new(1, -30, 0.5, -12)
	RemoveButton.BackgroundColor3 = Colors.Secondary
	RemoveButton.BorderSizePixel = 0
	RemoveButton.Font = Enum.Font.Code
	RemoveButton.Text = "×"
	RemoveButton.TextColor3 = Colors.White
	RemoveButton.TextSize = 16
	RemoveButton.AutoButtonColor = false
	RemoveButton.Parent = Entry

	ApplyCorner(RemoveButton, 5)
	ApplyStroke(RemoveButton)

	PlayButton.MouseButton1Click:Connect(function()
		PlayTrack(Sound)
	end)

	RemoveButton.MouseEnter:Connect(function()
		TweenService:Create(RemoveButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Hover}):Play()
	end)

	RemoveButton.MouseLeave:Connect(function()
		TweenService:Create(RemoveButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Secondary}):Play()
	end)

	RemoveButton.MouseButton1Click:Connect(function()
		RemoveTrack(Sound)
	end)

	TrackEntries[Sound] = Entry
end

local function AddTrack()
	local Url = UrlBox.Text:match("^%s*(.-)%s*$")

	if Url == "" then
		print("🔴 | Error : URL is empty")

		return
	end

	local CustomName = NameBox.Text:match("^%s*(.-)%s*$")

	if CustomName == "" then
		print("🔴 | Error : Name is empty")

		return
	end

	if CustomName:find("[\\/:*?\"<>|]") then
		print("🔴 | Error : Name contains invalid characters")

		return
	end

	for _, Existing in ipairs(MusicsFolder:GetChildren()) do
		if Existing:IsA("Sound") and Existing.Name == CustomName .. ".mp3" then
			print("🔴 | Error : Track already exists")

			return
		end
	end

	if Url:match("^https?://") then
		if not HasExecutorDownloadSupport() then
			print("🔴 | Error : Executor does not support getcustomasset / writefile")

			return
		end

		print("🟡 | Loading : Downloading " .. CustomName .. ".mp3")

		local Sound = DownloadAndRegisterTrack(Url, CustomName)

		if not Sound then
			return
		end

		AddTrackEntry(Sound)
		UrlBox.Text = ""
		NameBox.Text = ""

		print("🟢 | Successfully : Added track '" .. CustomName .. ".mp3'")

		return
	end

	local AssetId = ExtractAssetId(Url)

	if not AssetId then
		print("🔴 | Error : Invalid URL or asset ID")

		return
	end

	local Sound = Instance.new("Sound")
	Sound.Name = CustomName .. ".mp3"
	Sound.SoundId = AssetId
	Sound.Volume = 0.5
	Sound.Parent = MusicsFolder

	local Eq = Instance.new("EqualizerSoundEffect")
	Eq.LowGain = SliderValues.Bass
	Eq.MidGain = 0
	Eq.HighGain = 0
	Eq.Parent = Sound

	local Pitch = Instance.new("PitchShiftSoundEffect")
	Pitch.Octave = SliderValues.Pitch
	Pitch.Parent = Sound

	ApplySettingsToSound(Sound)
	AddTrackEntry(Sound)

	UrlBox.Text = ""
	NameBox.Text = ""

	print("🟢 | Successfully : Added track '" .. CustomName .. ".mp3'")
end

local function ToggleEqualizer()
	IsEqualizerOpen = not IsEqualizerOpen

	if IsEqualizerOpen then
		EqualizerSurface.Enabled = true
		TweenService:Create(EqualizerScale, TweenInfo.new(Config.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale = 1}):Play()
		ObjectTween({
			Object = EqualizerFrame,
			Time = Config.OpenTime,
			MainTransparency = 0,
		})
	else
		TweenService:Create(EqualizerScale, TweenInfo.new(Config.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale = 0}):Play()
		ObjectTween({
			Object = EqualizerFrame,
			Time = Config.OpenTime,
			MainTransparency = 1,
			Callback = function()
				if not IsEqualizerOpen then
					EqualizerSurface.Enabled = false
				end
			end,
		})
	end
end

local function TogglePanel()
	if PanelSurface.Enabled then
		TweenService:Create(PanelScale, TweenInfo.new(Config.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale = 0}):Play()
		ObjectTween({
			Object = MainFrame,
			Time = Config.OpenTime,
			MainTransparency = 1,
			Callback = function()
				if PanelScale.Scale < 0.5 then
					PanelSurface.Enabled = false
				end
			end,
		})
	else
		PanelSurface.Enabled = true
		TweenService:Create(PanelScale, TweenInfo.new(Config.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Scale = 1}):Play()
		ObjectTween({
			Object = MainFrame,
			Time = Config.OpenTime,
			MainTransparency = 0,
		})
	end
end

local function EnsureFolders()
	local Base = Workspace:FindFirstChild("LarpPanel")

	if not Base then
		Base = Instance.new("Folder")
		Base.Name = "LarpPanel"
		Base.Parent = Workspace
	end

	MusicsFolder = Base:FindFirstChild("Musics")

	if not MusicsFolder then
		MusicsFolder = Instance.new("Folder")
		MusicsFolder.Name = "Musics"
		MusicsFolder.Parent = Base
	end
end

local function BuildMainUI(Surface : SurfaceGui)
	PanelRoot = Instance.new("Frame")
	PanelRoot.Name = "PanelRoot"
	PanelRoot.Size = UDim2.fromScale(1, 1)
	PanelRoot.BackgroundTransparency = 1
	PanelRoot.Parent = Surface

	PanelScale = Instance.new("UIScale")
	PanelScale.Name = "PanelScale"
	PanelScale.Scale = 1
	PanelScale.Parent = PanelRoot

	MainFrame = Instance.new("CanvasGroup")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.fromScale(1, 1)
	MainFrame.BackgroundColor3 = Colors.Background
	MainFrame.BorderSizePixel = 0
	MainFrame.Parent = PanelRoot

	ApplyCorner(MainFrame, 10)
	ApplyStroke(MainFrame)

	local TitleBar = Instance.new("Frame")
	TitleBar.Name = "TitleBar"
	TitleBar.Size = UDim2.new(1, 0, 0, 40)
	TitleBar.BackgroundTransparency = 1
	TitleBar.Parent = MainFrame

	local Title = Instance.new("TextLabel")
	Title.Name = "Title"
	Title.Size = UDim2.new(1, -50, 1, 0)
	Title.Position = UDim2.fromOffset(15, 0)
	Title.BackgroundTransparency = 1
	Title.Font = Enum.Font.Code
	Title.Text = "Larp Panel • Music"
	Title.TextColor3 = Colors.White
	Title.TextSize = 20
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Parent = TitleBar

	local CloseButton = Instance.new("TextButton")
	CloseButton.Name = "CloseButton"
	CloseButton.Size = UDim2.fromOffset(28, 28)
	CloseButton.Position = UDim2.new(1, -36, 0.5, -14)
	CloseButton.BackgroundColor3 = Colors.Secondary
	CloseButton.BorderSizePixel = 0
	CloseButton.Font = Enum.Font.Code
	CloseButton.Text = "×"
	CloseButton.TextColor3 = Colors.White
	CloseButton.TextSize = 22
	CloseButton.AutoButtonColor = false
	CloseButton.Parent = TitleBar

	ApplyCorner(CloseButton, 6)
	ApplyStroke(CloseButton)

	CloseButton.MouseButton1Click:Connect(TogglePanel)

	local InputBar = Instance.new("Frame")
	InputBar.Name = "InputBar"
	InputBar.Size = UDim2.new(1, -20, 0, 34)
	InputBar.Position = UDim2.fromOffset(10, 48)
	InputBar.BackgroundTransparency = 1
	InputBar.Parent = MainFrame

	UrlBox = Instance.new("TextBox")
	UrlBox.Name = "UrlBox"
	UrlBox.Size = UDim2.new(0.55, -4, 1, 0)
	UrlBox.Position = UDim2.fromOffset(0, 0)
	UrlBox.BackgroundColor3 = Colors.Secondary
	UrlBox.BorderSizePixel = 0
	UrlBox.Font = Enum.Font.Code
	UrlBox.PlaceholderText = "Direct URL or asset ID"
	UrlBox.PlaceholderColor3 = Colors.Dim
	UrlBox.Text = ""
	UrlBox.TextColor3 = Colors.White
	UrlBox.TextSize = 13
	UrlBox.ClearTextOnFocus = false
	UrlBox.Parent = InputBar

	ApplyCorner(UrlBox, 6)
	ApplyStroke(UrlBox)

	NameBox = Instance.new("TextBox")
	NameBox.Name = "NameBox"
	NameBox.Size = UDim2.new(0.3, -4, 1, 0)
	NameBox.Position = UDim2.new(0.55, 4, 0, 0)
	NameBox.BackgroundColor3 = Colors.Secondary
	NameBox.BorderSizePixel = 0
	NameBox.Font = Enum.Font.Code
	NameBox.PlaceholderText = "Name"
	NameBox.PlaceholderColor3 = Colors.Dim
	NameBox.Text = ""
	NameBox.TextColor3 = Colors.White
	NameBox.TextSize = 13
	NameBox.ClearTextOnFocus = false
	NameBox.Parent = InputBar

	ApplyCorner(NameBox, 6)
	ApplyStroke(NameBox)

	local AddButton = Instance.new("TextButton")
	AddButton.Name = "AddButton"
	AddButton.Size = UDim2.new(0.15, -4, 1, 0)
	AddButton.Position = UDim2.new(0.85, 4, 0, 0)
	AddButton.BackgroundColor3 = Colors.Secondary
	AddButton.BorderSizePixel = 0
	AddButton.Font = Enum.Font.Code
	AddButton.Text = "Add"
	AddButton.TextColor3 = Colors.White
	AddButton.TextSize = 14
	AddButton.AutoButtonColor = false
	AddButton.Parent = InputBar

	ApplyCorner(AddButton, 6)
	ApplyStroke(AddButton)

	AddButton.MouseEnter:Connect(function()
		TweenService:Create(AddButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Hover}):Play()
	end)

	AddButton.MouseLeave:Connect(function()
		TweenService:Create(AddButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Secondary}):Play()
	end)

	AddButton.MouseButton1Click:Connect(AddTrack)

	MusicList = Instance.new("ScrollingFrame")
	MusicList.Name = "MusicList"
	MusicList.Size = UDim2.new(1, -20, 1, -130)
	MusicList.Position = UDim2.fromOffset(10, 90)
	MusicList.BackgroundTransparency = 1
	MusicList.BorderSizePixel = 0
	MusicList.ScrollBarThickness = 4
	MusicList.ScrollBarImageColor3 = Colors.White
	MusicList.CanvasSize = UDim2.new(0, 0, 0, 0)
	MusicList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	MusicList.Parent = MainFrame

	local ListLayout = Instance.new("UIListLayout")
	ListLayout.Padding = UDim.new(0, 4)
	ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	ListLayout.Parent = MusicList

	local ListPadding = Instance.new("UIPadding")
	ListPadding.PaddingLeft = UDim.new(0, 4)
	ListPadding.PaddingRight = UDim.new(0, 4)
	ListPadding.PaddingTop = UDim.new(0, 4)
	ListPadding.Parent = MusicList

	EqualizerButton = Instance.new("TextButton")
	EqualizerButton.Name = "EqualizerButton"
	EqualizerButton.Size = UDim2.new(1, -20, 0, 34)
	EqualizerButton.Position = UDim2.new(0, 10, 1, -44)
	EqualizerButton.BackgroundColor3 = Colors.Secondary
	EqualizerButton.BorderSizePixel = 0
	EqualizerButton.Font = Enum.Font.Code
	EqualizerButton.Text = "Equalizer"
	EqualizerButton.TextColor3 = Colors.White
	EqualizerButton.TextSize = 14
	EqualizerButton.AutoButtonColor = false
	EqualizerButton.Parent = MainFrame

	ApplyCorner(EqualizerButton, 6)
	ApplyStroke(EqualizerButton)

	EqualizerButton.MouseEnter:Connect(function()
		TweenService:Create(EqualizerButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Hover}):Play()
	end)

	EqualizerButton.MouseLeave:Connect(function()
		TweenService:Create(EqualizerButton, TweenInfo.new(0.12), {BackgroundColor3 = Colors.Secondary}):Play()
	end)

	EqualizerButton.MouseButton1Click:Connect(ToggleEqualizer)

	local Handle = Instance.new("TextButton")
	Handle.Name = "Handle"
	Handle.Size = UDim2.new(0.4, 0, 0, 10)
	Handle.Position = UDim2.new(0.3, 0, 1, -14)
	Handle.BackgroundColor3 = Colors.Secondary
	Handle.BorderSizePixel = 0
	Handle.Text = ""
	Handle.AutoButtonColor = false
	Handle.Parent = MainFrame

	ApplyCorner(Handle, 5)
	ApplyStroke(Handle)

	Handle.MouseButton1Down:Connect(function()
		HandleDragging = true
		HandleDragStartX = UserInputService:GetMouseLocation().X
		HandleStartAngle = OrbitAngle
	end)
end

local function BuildEqualizerUI(Surface : SurfaceGui)
	EqualizerRoot = Instance.new("Frame")
	EqualizerRoot.Name = "EqualizerRoot"
	EqualizerRoot.Size = UDim2.fromScale(1, 1)
	EqualizerRoot.BackgroundTransparency = 1
	EqualizerRoot.Parent = Surface

	EqualizerScale = Instance.new("UIScale")
	EqualizerScale.Name = "EqualizerScale"
	EqualizerScale.Scale = 0
	EqualizerScale.Parent = EqualizerRoot

	EqualizerFrame = Instance.new("CanvasGroup")
	EqualizerFrame.Name = "EqualizerFrame"
	EqualizerFrame.Size = UDim2.fromScale(1, 1)
	EqualizerFrame.BackgroundColor3 = Colors.Background
	EqualizerFrame.BorderSizePixel = 0
	EqualizerFrame.GroupTransparency = 1
	EqualizerFrame.Parent = EqualizerRoot

	ApplyCorner(EqualizerFrame, 10)
	ApplyStroke(EqualizerFrame)

	local TitleBar = Instance.new("Frame")
	TitleBar.Name = "TitleBar"
	TitleBar.Size = UDim2.new(1, 0, 0, 40)
	TitleBar.BackgroundTransparency = 1
	TitleBar.Parent = EqualizerFrame

	local Title = Instance.new("TextLabel")
	Title.Name = "Title"
	Title.Size = UDim2.new(1, -50, 1, 0)
	Title.Position = UDim2.fromOffset(15, 0)
	Title.BackgroundTransparency = 1
	Title.Font = Enum.Font.Code
	Title.Text = "Equalizer"
	Title.TextColor3 = Colors.White
	Title.TextSize = 20
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Parent = TitleBar

	local CloseButton = Instance.new("TextButton")
	CloseButton.Name = "CloseButton"
	CloseButton.Size = UDim2.fromOffset(28, 28)
	CloseButton.Position = UDim2.new(1, -36, 0.5, -14)
	CloseButton.BackgroundColor3 = Colors.Secondary
	CloseButton.BorderSizePixel = 0
	CloseButton.Font = Enum.Font.Code
	CloseButton.Text = "×"
	CloseButton.TextColor3 = Colors.White
	CloseButton.TextSize = 22
	CloseButton.AutoButtonColor = false
	CloseButton.Parent = TitleBar

	ApplyCorner(CloseButton, 6)
	ApplyStroke(CloseButton)

	CloseButton.MouseButton1Click:Connect(ToggleEqualizer)

	local Visualizer = Instance.new("Frame")
	Visualizer.Name = "Visualizer"
	Visualizer.Size = UDim2.new(1, -40, 0, 80)
	Visualizer.Position = UDim2.fromOffset(20, 52)
	Visualizer.BackgroundColor3 = Colors.Secondary
	Visualizer.BorderSizePixel = 0
	Visualizer.Parent = EqualizerFrame

	ApplyCorner(Visualizer, 6)
	ApplyStroke(Visualizer)

	local VisualLayout = Instance.new("UIListLayout")
	VisualLayout.FillDirection = Enum.FillDirection.Horizontal
	VisualLayout.Padding = UDim.new(0, 4)
	VisualLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	VisualLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	VisualLayout.Parent = Visualizer

	local Bars = {}

	for Index = 1, 16 do
		local Bar = Instance.new("Frame")
		Bar.Name = "Bar" .. Index
		Bar.Size = UDim2.fromOffset(14, 10)
		Bar.BackgroundColor3 = Colors.White
		Bar.BorderSizePixel = 0
		Bar.AnchorPoint = Vector2.new(0, 1)
		Bar.Parent = Visualizer

		ApplyCorner(Bar, 2)
		Bars[Index] = Bar
	end

	local VisualizerLoop = RunService.RenderStepped:Connect(function()
		if not IsEqualizerOpen or not CurrentSound or not CurrentSound.IsPlaying then
			for _, Bar in ipairs(Bars) do
				Bar.Size = UDim2.fromOffset(14, 10)
			end

			return
		end

		local Time = os.clock() * 8

		for Index, Bar in ipairs(Bars) do
			local Base = 20
			local Amp = 30 * math.abs(math.sin(Time + Index * 0.5))
			local BassBoost = math.max(0, SliderValues.Bass) * 0.5
			Bar.Size = UDim2.fromOffset(14, Base + Amp + BassBoost)
		end
	end)

	Connections[#Connections + 1] = VisualizerLoop

	CreateSlider("Speed", EqualizerFrame, 148, 0.5, 2, SliderValues.Speed, "x")
	CreateSlider("Bass", EqualizerFrame, 198, -20, 10, SliderValues.Bass, " dB")
	CreateSlider("Pitch", EqualizerFrame, 248, -1, 1, SliderValues.Pitch, "")

	local SaveNote = Instance.new("TextLabel")
	SaveNote.Name = "SaveNote"
	SaveNote.Size = UDim2.new(1, -20, 0, 14)
	SaveNote.Position = UDim2.new(0, 10, 1, -20)
	SaveNote.BackgroundTransparency = 1
	SaveNote.Font = Enum.Font.Code
	SaveNote.Text = "Settings saved for current session"
	SaveNote.TextColor3 = Colors.Dim
	SaveNote.TextSize = 11
	SaveNote.TextXAlignment = Enum.TextXAlignment.Center
	SaveNote.Parent = EqualizerFrame
end

local function UpdatePanelTransforms(Delta : number)
	local Char = Player.Character

	if not Char then
		return
	end

	local HRP = Char:FindFirstChild("HumanoidRootPart")

	if not HRP then
		return
	end

	local Alpha = 1 - math.exp(-Config.FollowSpeed * Delta)
	local CharCFrame = HRP.CFrame

	local MainLocalOffset = Vector3.new(math.sin(OrbitAngle) * OrbitRadius, OrbitHeight, math.cos(OrbitAngle) * OrbitRadius)
	local MainTargetPos = HRP.Position + CharCFrame:VectorToWorldSpace(MainLocalOffset)
	local EqLocalOffset = Vector3.new(math.sin(EqOrbitAngle) * EqOrbitRadius, EqOrbitHeight, math.cos(EqOrbitAngle) * EqOrbitRadius)
	local EqTargetPos = HRP.Position + CharCFrame:VectorToWorldSpace(EqLocalOffset)

	if not Initialized then
		PanelPart.CFrame = CFrame.lookAt(MainTargetPos, HRP.Position)
		Initialized = true
	else
		local NewPos = PanelPart.Position:Lerp(MainTargetPos, Alpha)
		PanelPart.CFrame = CFrame.lookAt(NewPos, HRP.Position)
	end

	if not EqInitialized then
		EqualizerPart.CFrame = CFrame.lookAt(EqTargetPos, HRP.Position)
		EqInitialized = true
	else
		local NewPos = EqualizerPart.Position:Lerp(EqTargetPos, Alpha)
		EqualizerPart.CFrame = CFrame.lookAt(NewPos, HRP.Position)
	end
end

local function SetupFollowLoop()
	Connections[#Connections + 1] = RunService.RenderStepped:Connect(function(Delta)
		UpdatePanelTransforms(Delta)
	end)
end

local function SetupInput()
	Connections[#Connections + 1] = UserInputService.InputBegan:Connect(function(Input, Processed)
		if Processed then
			return
		end

		if Input.KeyCode == Enum.KeyCode.Insert then
			TogglePanel()
		end
	end)

	Connections[#Connections + 1] = UserInputService.InputChanged:Connect(function(Input)
		if not HandleDragging then
			return
		end

		if Input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end

		local CurrentX = UserInputService:GetMouseLocation().X
		OrbitAngle = HandleStartAngle + (CurrentX - HandleDragStartX) * 0.01
	end)

	Connections[#Connections + 1] = UserInputService.InputEnded:Connect(function(Input)
		if Input.UserInputType == Enum.UserInputType.MouseButton1 then
			HandleDragging = false
		end
	end)
end

-----/Main/-----
EnsureFolders()
LoadSettings()

PanelPart = CreatePanelPart()
EqualizerPart = CreateEqualizerPart()
PanelSurface = CreateSurfaceGui(PanelPart, Config.MainCanvas)
EqualizerSurface = CreateSurfaceGui(EqualizerPart, Config.EqualizerCanvas)
EqualizerSurface.Enabled = false

BuildMainUI(PanelSurface)
BuildEqualizerUI(EqualizerSurface)

for _, Sound in ipairs(MusicsFolder:GetChildren()) do
	if Sound:IsA("Sound") then
		ApplySettingsToSound(Sound)
		AddTrackEntry(Sound)
	end
end

SetupFollowLoop()
SetupInput()
