-- StarterPlayer > StarterPlayerScripts > LocalScript (назови AdminPanel)
-- Меню: ESP, скелет, аим. Открыть/закрыть: RightShift

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer
local camera = workspace.CurrentCamera

----------------------------------------------------------------
-- ТЕМА И ХЕЛПЕРЫ
----------------------------------------------------------------
local THEME = {
	bg = Color3.fromRGB(16, 16, 24),
	top = Color3.fromRGB(22, 22, 34),
	panel = Color3.fromRGB(26, 26, 40),
	panel2 = Color3.fromRGB(34, 34, 52),
	off = Color3.fromRGB(55, 55, 78),
	accent = Color3.fromRGB(139, 92, 246),
	accent2 = Color3.fromRGB(56, 189, 248),
	green = Color3.fromRGB(52, 211, 153),
	red = Color3.fromRGB(244, 63, 94),
	text = Color3.fromRGB(235, 235, 245),
	sub = Color3.fromRGB(140, 140, 165),
}

local function create(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(r)
	return create("UICorner", {CornerRadius = UDim.new(0, r)})
end

local function stroke(color, thickness, transp)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transp or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	})
end

local function tween(obj, t, props)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function label(parent, text, size, color, font, pos, sz, align)
	return create("TextLabel", {
		Parent = parent,
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color,
		Font = font or Enum.Font.Gotham,
		Position = pos,
		Size = sz,
		TextXAlignment = align or Enum.TextXAlignment.Left,
	})
end

----------------------------------------------------------------
-- СОСТОЯНИЕ
----------------------------------------------------------------
local state = {
	ESP = false,
	Skeleton = false,
	Aim = false,
	AimSmooth = 20,
	AimFov = 200,
	Selected = nil,
	LockTarget = nil,
}

----------------------------------------------------------------
-- ESP + СКЕЛЕТ (Highlight, BillboardGui, Beam)
----------------------------------------------------------------
local espData = {}

local R15 = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

local R6 = {
	{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
	{"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local function clearESP(plr)
	local list = espData[plr]
	if list then
		for _, inst in ipairs(list) do
			if inst and inst.Parent then
				inst:Destroy()
			end
		end
	end
	espData[plr] = nil
end

local function buildESP(plr)
	clearESP(plr)
	if plr == lp or not (state.ESP or state.Skeleton) then return end

	local char = plr.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end

	local objects = {}
	espData[plr] = objects

	if state.ESP then
		table.insert(objects, create("Highlight", {
			Parent = char,
			FillColor = THEME.accent,
			OutlineColor = Color3.new(1, 1, 1),
			FillTransparency = 0.6,
			OutlineTransparency = 0,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		}))

		local tag = create("BillboardGui", {
			Parent = head,
			Size = UDim2.new(0, 140, 0, 30),
			StudsOffset = Vector3.new(0, 2.2, 0),
			AlwaysOnTop = true,
		})
		label(tag, plr.DisplayName, 14, Color3.new(1, 1, 1), Enum.Font.GothamBold, UDim2.new(), UDim2.new(1, 0, 1, 0), Enum.TextXAlignment.Center).TextStrokeTransparency = 0.4
		table.insert(objects, tag)
	end

	if state.Skeleton then
		local pairsList = char:FindFirstChild("UpperTorso") and R15 or R6
		for _, pair in ipairs(pairsList) do
			local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
			if a and b then
				local a0 = create("Attachment", {Parent = a})
				local a1 = create("Attachment", {Parent = b})
				local beam = create("Beam", {
					Parent = a,
					Attachment0 = a0,
					Attachment1 = a1,
					Width0 = 0.14,
					Width1 = 0.14,
					FaceCamera = true,
					LightEmission = 1,
					Color = ColorSequence.new(THEME.accent2),
					Segments = 1,
				})
				table.insert(objects, a0)
				table.insert(objects, a1)
				table.insert(objects, beam)
			end
		end
	end
end

local function refreshESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		buildESP(plr)
	end
end

local function watchPlayer(plr)
	plr.CharacterAdded:Connect(function()
		task.wait(1)
		buildESP(plr)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	watchPlayer(plr)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(clearESP)

----------------------------------------------------------------
-- АИМ (удерживай ПКМ)
----------------------------------------------------------------
local function getAimTarget()
	if state.LockTarget then
		local plr = Players:GetPlayerByUserId(state.LockTarget)
		local char = plr and plr.Character
		local head = char and char:FindFirstChild("Head")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if head and hum and hum.Health > 0 then
			return head
		end
		return nil
	end

	local best, bestDist
	local center = camera.ViewportSize / 2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if plr ~= lp and char then
			local head = char:FindFirstChild("Head")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if head and hum and hum.Health > 0 then
				local pos, onScreen = camera:WorldToViewportPoint(head.Position)
				if onScreen then
					local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
					if d < state.AimFov and (not bestDist or d < bestDist) then
						params.FilterDescendantsInstances = {lp.Character, char}
						local origin = camera.CFrame.Position
						if not workspace:Raycast(origin, head.Position - origin, params) then
							best, bestDist = head, d
						end
					end
				end
			end
		end
	end
	return best
end

----------------------------------------------------------------
-- ИНТЕРФЕЙС: ОКНО
----------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "AdminPanel",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = lp:WaitForChild("PlayerGui"),
})

local fovCircle = create("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, state.AimFov * 2, 0, state.AimFov * 2),
	BackgroundTransparency = 1,
	Visible = false,
}, {corner(1000), stroke(THEME.accent, 1.5, 0.4)})

local main = create("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 540, 0, 380),
	BackgroundColor3 = THEME.bg,
	BorderSizePixel = 0,
}, {corner(14), stroke(THEME.accent, 1.5, 0.45)})

local uiScale = create("UIScale", {Parent = main, Scale = 1})

-- Верхняя панель
local topbar = create("Frame", {Parent = main, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = THEME.top, BorderSizePixel = 0}, {corner(14)})
create("Frame", {Parent = topbar, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = THEME.top, BorderSizePixel = 0})
create("Frame", {Parent = topbar, Position = UDim2.new(0, 14, 0.5, -9), Size = UDim2.new(0, 4, 0, 18), BackgroundColor3 = THEME.accent, BorderSizePixel = 0}, {corner(2)})

label(topbar, "ADMIN PANEL", 16, THEME.text, Enum.Font.GothamBlack, UDim2.new(0, 26, 0, 0), UDim2.new(0, 200, 1, 0))
label(topbar, "RightShift — скрыть/показать", 11, THEME.sub, Enum.Font.Gotham, UDim2.new(1, -330, 0, 0), UDim2.new(0, 230, 1, 0), Enum.TextXAlignment.Right)

local closeBtn = create("TextButton", {
	Parent = topbar,
	Position = UDim2.new(1, -38, 0.5, -13),
	Size = UDim2.new(0, 26, 0, 26),
	BackgroundColor3 = THEME.panel2,
	Text = "✕",
	TextColor3 = THEME.text,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
}, {corner(8)})

closeBtn.MouseEnter:Connect(function() tween(closeBtn, 0.15, {BackgroundColor3 = THEME.red}) end)
closeBtn.MouseLeave:Connect(function() tween(closeBtn, 0.15, {BackgroundColor3 = THEME.panel2}) end)

-- Плавающая кнопка «открыть»
local openBtn = create("TextButton", {
	Parent = gui,
	Position = UDim2.new(0, 16, 0.5, -22),
	Size = UDim2.new(0, 44, 0, 44),
	BackgroundColor3 = THEME.accent,
	Text = "⚡",
	TextSize = 22,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	AutoButtonColor = false,
	Visible = false,
}, {corner(22), stroke(Color3.new(1, 1, 1), 1.5, 0.6)})

-- Перетаскивание окна
do
	local dragging, dragStart, startPos
	topbar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
