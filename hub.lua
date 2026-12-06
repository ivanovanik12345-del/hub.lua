-- StarterPlayer > StarterPlayerScripts > LocalScript (назови AdminPanel)
-- Меню для СВОЕЙ игры: ESP, скелет, аим. Один LocalScript, сервер не нужен. Открыть/закрыть: RightShift

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lp = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Кто может пользоваться панелью (UserId). В Studio работает у всех.
local ALLOWED = {
	[10066798021] = true, -- владелец игры
	-- [10066798021] = true,   -- добавь другие UserId
}
if not (ALLOWED[lp.UserId] or RunService:IsStudio()) then
	return
end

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
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	inst.Parent = parent
	return inst
end

local function corner(r) return create("UICorner", {CornerRadius = UDim.new(0, r)}) end
local function stroke(color, thickness, transp)
	return create("UIStroke", {Color = color, Thickness = thickness or 1, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function tween(obj, t, props)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function label(parent, text, size, color, font, pos, sz, align)
	return create("TextLabel", {
		Parent = parent, BackgroundTransparency = 1, Text = text, TextSize = size,
		TextColor3 = color, Font = font or Enum.Font.Gotham, Position = pos,
		Size = sz, TextXAlignment = align or Enum.TextXAlignment.Left,
	})
end

----------------------------------------------------------------
-- СОСТОЯНИЕ
----------------------------------------------------------------
local state = {
	ESP = false, Skeleton = false, Aim = false,
	AimSmooth = 20, AimFov = 200, Selected = nil, LockTarget = nil,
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
			if inst and inst.Parent then inst:Destroy() end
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
			Parent = char, FillColor = THEME.accent, OutlineColor = Color3.new(1, 1, 1),
			FillTransparency = 0.6, OutlineTransparency = 0,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		}))
		local tag = create("BillboardGui", {
			Parent = head, Size = UDim2.new(0, 140, 0, 30), StudsOffset = Vector3.new(0, 2.2, 0),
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
					Parent = a, Attachment0 = a0, Attachment1 = a1,
					Width0 = 0.14, Width1 = 0.14, FaceCamera = true, LightEmission = 1,
					Color = ColorSequence.new(THEME.accent2), Segments = 1,
				})
				table.insert(objects, a0)
				table.insert(objects, a1)
				table.insert(objects, beam)
			end
		end
	end
end

local function refreshESP()
	for _, plr in ipairs(Players:GetPlayers()) do buildESP(plr) end
end

local function watchPlayer(plr)
	plr.CharacterAdded:Connect(function()
		task.wait(1)
		buildESP(plr)
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(clearESP)

----------------------------------------------------------------
-- АИМ (удерживай ПКМ). Для тестов в своей игре.
----------------------------------------------------------------
local function getAimTarget()
	-- Если закреплён конкретный игрок — целимся только в него
	if state.LockTarget then
		local plr = Players:GetPlayerByUserId(state.LockTarget)
		local char = plr and plr.Character
		local head = char and char:FindFirstChild("Head")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if head and hum and hum.Health > 0 then return head end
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
	Name = "AdminPanel", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = lp:WaitForChild("PlayerGui"),
})

local fovCircle = create("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, state.AimFov * 2, 0, state.AimFov * 2),
	BackgroundTransparency = 1, Visible = false,
}, {corner(1000), stroke(THEME.accent, 1.5, 0.4)})

local main = create("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 540, 0, 380), BackgroundColor3 = THEME.bg, BorderSizePixel = 0,
}, {corner(14), stroke(THEME.accent, 1.5, 0.45)})
local uiScale = create("UIScale", {Parent = main, Scale = 1})

-- Верхняя панель
local topbar = create("Frame", {Parent = main, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = THEME.top, BorderSizePixel = 0}, {corner(14)})
create("Frame", {Parent = topbar, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = THEME.top, BorderSizePixel = 0})
create("Frame", {Parent = topbar, Position = UDim2.new(0, 14, 0.5, -9), Size = UDim2.new(0, 4, 0, 18), BackgroundColor3 = THEME.accent, BorderSizePixel = 0}, {corner(2)})
label(topbar, "ADMIN PANEL", 16, THEME.text, Enum.Font.GothamBlack, UDim2.new(0, 26, 0, 0), UDim2.new(0, 200, 1, 0))
label(topbar, "RightShift — скрыть/показать", 11, THEME.sub, Enum.Font.Gotham, UDim2.new(1, -330, 0, 0), UDim2.new(0, 230, 1, 0), Enum.TextXAlignment.Right)

local closeBtn = create("TextButton", {
	Parent = topbar, Position = UDim2.new(1, -38, 0.5, -13), Size = UDim2.new(0, 26, 0, 26),
	BackgroundColor3 = THEME.panel2, Text = "✕", TextColor3 = THEME.text, TextSize = 13,
	Font = Enum.Font.GothamBold, AutoButtonColor = false,
}, {corner(8)})
closeBtn.MouseEnter:Connect(function() tween(closeBtn, 0.15, {BackgroundColor3 = THEME.red}) end)
closeBtn.MouseLeave:Connect(function() tween(closeBtn, 0.15, {BackgroundColor3 = THEME.panel2}) end)

-- Плавающая кнопка «открыть»
local openBtn = create("TextButton", {
	Parent = gui, Position = UDim2.new(0, 16, 0.5, -22), Size = UDim2.new(0, 44, 0, 44),
	BackgroundColor3 = THEME.accent, Text = "⚡", TextSize = 22, TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false,
}, {corner(22), stroke(Color3.new(1, 1, 1), 1.5, 0.6)})

-- Перетаскивание окна
do
	local dragging, dragStart, startPos
	topbar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- Открытие / закрытие с анимацией
local isOpen = true
local function setOpen(v)
	isOpen = v
	if v then
		main.Visible = true
		openBtn.Visible = false
		uiScale.Scale = 0.85
		tween(uiScale, 0.25, {Scale = 1})
	else
		tween(uiScale, 0.2, {Scale = 0.85})
		task.delay(0.2, function()
			if not isOpen then main.Visible = false; openBtn.Visible = true end
		end)
	end
end
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
openBtn.MouseButton1Click:Connect(function() setOpen(true) end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then setOpen(not isOpen) end
end)

----------------------------------------------------------------
-- КОМПОНЕНТЫ: переключатель, слайдер, кнопка
----------------------------------------------------------------
local function createToggle(parent, title, desc, default, callback)
	local row = create("Frame", {Parent = parent, Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = THEME.panel}, {corner(10)})
	label(row, title, 14, THEME.text, Enum.Font.GothamBold, UDim2.new(0, 14, 0, 9), UDim2.new(1, -90, 0, 18))
	label(row, desc, 11, THEME.sub, Enum.Font.Gotham, UDim2.new(0, 14, 0, 28), UDim2.new(1, -90, 0, 16))
	local track = create("Frame", {Parent = row, Position = UDim2.new(1, -60, 0.5, -11), Size = UDim2.new(0, 46, 0, 22), BackgroundColor3 = THEME.off}, {corner(11)})
	local knob = create("Frame", {Parent = track, Position = UDim2.new(0, 3, 0.5, -8), Size = UDim2.new(0, 16, 0, 16), BackgroundColor3 = Color3.new(1, 1, 1)}, {corner(8)})
	local btn = create("TextButton", {Parent = row, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = ""})
	local on = default
	local function render()
		tween(track, 0.2, {BackgroundColor3 = on and THEME.accent or THEME.off})
		tween(knob, 0.2, {Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)})
	end
	btn.MouseButton1Click:Connect(function()
		on = not on
		render()
		callback(on)
	end)
	render()
	return row
end

local function createSlider(parent, title, min, max, default, callback)
	local row = create("Frame", {Parent = parent, Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = THEME.panel}, {corner(10)})
	label(row, title, 14, THEME.text, Enum.Font.GothamBold, UDim2.new(0, 14, 0, 8), UDim2.new(0.6, 0, 0, 18))
	local valueLbl = label(row, tostring(default), 13, THEME.accent2, Enum.Font.GothamBold, UDim2.new(1, -74, 0, 8), UDim2.new(0, 60, 0, 18), Enum.TextXAlignment.Right)
	local track = create("Frame", {Parent = row, Position = UDim2.new(0, 14, 0, 40), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = THEME.off}, {corner(3)})
	local a0 = (default - min) / (max - min)
	local fill = create("Frame", {Parent = track, Size = UDim2.new(a0, 0, 1, 0), BackgroundColor3 = THEME.accent}, {corner(3)})
	local knob = create("Frame", {Parent = track, Position = UDim2.new(a0, -7, 0.5, -7), Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = Color3.new(1, 1, 1)}, {corner(7)})
	local hit = create("TextButton", {Parent = row, Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = ""})

	local dragging = false
	local function setFromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, -7, 0.5, -7)
		local v = math.floor(min + (max - min) * a + 0.5)
		valueLbl.Text = tostring(v)
		callback(v)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	return row
end

local function createButton(parent, text, color, pos, size, callback)
	local b = create("TextButton", {
		Parent = parent, Position = pos, Size = size, BackgroundColor3 = color, Text = text,
		TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	}, {corner(8)})
	b.MouseEnter:Connect(function() tween(b, 0.15, {BackgroundTransparency = 0.2}) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, {BackgroundTransparency = 0}) end)
	b.MouseButton1Click:Connect(callback)
	return b
end

----------------------------------------------------------------
-- ВКЛАДКИ
----------------------------------------------------------------
local sidebar = create("Frame", {Parent = main, Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(0, 118, 1, -64), BackgroundColor3 = THEME.top}, {corner(10)})
create("UIListLayout", {Parent = sidebar, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
create("UIPadding", {Parent = sidebar, PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})

local content = create("Frame", {Parent = main, Position = UDim2.new(0, 138, 0, 54), Size = UDim2.new(1, -148, 1, -64), BackgroundTransparency = 1})

local pages, tabButtons = {}, {}
local function selectTab(name)
	for n, page in pairs(pages) do page.Visible = (n == name) end
	for n, b in pairs(tabButtons) do
		tween(b, 0.2, {BackgroundColor3 = (n == name) and THEME.accent or THEME.top, TextColor3 = (n == name) and Color3.new(1, 1, 1) or THEME.sub})
	end
end

local function addTab(name, icon, order)
	local b = create("TextButton", {
		Parent = sidebar, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = THEME.top, LayoutOrder = order,
		Text = icon .. "  " .. name, TextColor3 = THEME.sub, TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	}, {corner(8)})
	local page = create("Frame", {Parent = content, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false})
	pages[name], tabButtons[name] = page, b
	b.MouseButton1Click:Connect(function() selectTab(name) end)
	return page
end

local playersPage = addTab("Игроки", "👥", 1)
local visualsPage = addTab("Визуалы", "👁", 2)
local aimPage = addTab("Аим", "🎯", 3)

-- Страница «Визуалы»
create("UIListLayout", {Parent = visualsPage, Padding = UDim.new(0, 8)})
createToggle(visualsPage, "ESP", "Подсветка и ники игроков сквозь стены", false, function(v)
	state.ESP = v
	refreshESP()
end)
createToggle(visualsPage, "Скелет", "Линии костей по телу игрока", false, function(v)
	state.Skeleton = v
	refreshESP()
end)

-- Страница «Аим»
create("UIListLayout", {Parent = aimPage, Padding = UDim.new(0, 8)})
createToggle(aimPage, "Аим", "Наведение на голову, пока зажата ПКМ", false, function(v)
	state.Aim = v
	fovCircle.Visible = v
end)
createSlider(aimPage, "Плавность (больше = быстрее)", 1, 100, state.AimSmooth, function(v) state.AimSmooth = v end)
createSlider(aimPage, "Радиус FOV", 50, 500, state.AimFov, function(v)
	state.AimFov = v
	fovCircle.Size = UDim2.new(0, v * 2, 0, v * 2)
end)

----------------------------------------------------------------
-- СТРАНИЦА «ИГРОКИ»
----------------------------------------------------------------
local search = create("TextBox", {
	Parent = playersPage, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = THEME.panel,
	PlaceholderText = "🔍  Поиск игрока...", PlaceholderColor3 = THEME.sub, Text = "",
	TextColor3 = THEME.text, TextSize = 13, Font = Enum.Font.Gotham, ClearTextOnFocus = false,
}, {corner(8)})

local list = create("ScrollingFrame", {
	Parent = playersPage, Position = UDim2.new(0, 0, 0, 38), Size = UDim2.new(1, 0, 1, -122),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	ScrollBarImageColor3 = THEME.accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
create("UIListLayout", {Parent = list, Padding = UDim.new(0, 6)})

local bottom = create("Frame", {Parent = playersPage, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = THEME.panel}, {corner(10)})
local status = label(bottom, "Выбери игрока из списка", 12, THEME.sub, Enum.Font.Gotham, UDim2.new(0, 12, 0, 6), UDim2.new(1, -24, 0, 18))

createButton(bottom, "🎯 Закрепить аим", THEME.accent, UDim2.new(0, 10, 0, 32), UDim2.new(0.5, -14, 0, 34), function()
	local target = state.Selected and Players:GetPlayerByUserId(state.Selected)
	if not target then
		status.Text = "⚠ Сначала выбери игрока"
		status.TextColor3 = THEME.red
		return
	end
	state.LockTarget = target.UserId
	status.Text = "✔ Аим закреплён на " .. target.DisplayName
	status.TextColor3 = THEME.green
end)
createButton(bottom, "✖ Сбросить цель", THEME.off, UDim2.new(0.5, 4, 0, 32), UDim2.new(0.5, -14, 0, 34), function()
	state.LockTarget = nil
	status.Text = "Аим снова целится в ближайшего"
	status.TextColor3 = THEME.sub
end)

local rows = {}
local function rebuildList()
	for _, r in pairs(rows) do r:Destroy() end
	table.clear(rows)
	local q = search.Text:lower()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp and (q == "" or plr.Name:lower():find(q, 1, true) or plr.DisplayName:lower():find(q, 1, true)) then
			local selected = state.Selected == plr.UserId
			local row = create("TextButton", {
				Parent = list, Size = UDim2.new(1, -6, 0, 44), Text = "", AutoButtonColor = false,
				BackgroundColor3 = selected and THEME.panel2 or THEME.panel,
			}, {corner(10), stroke(THEME.accent, 1.5, selected and 0 or 1)})
			local avatar = create("ImageLabel", {Parent = row, Position = UDim2.new(0, 8, 0.5, -16), Size = UDim2.new(0, 32, 0, 32), BackgroundColor3 = THEME.off}, {corner(16)})
			task.spawn(function()
				local ok, img = pcall(Players.GetUserThumbnailAsync, Players, plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
				if ok and avatar.Parent then avatar.Image = img end
			end)
			label(row, plr.DisplayName, 14, THEME.text, Enum.Font.GothamBold, UDim2.new(0, 48, 0, 5), UDim2.new(1, -60, 0, 18))
			label(row, "@" .. plr.Name, 11, THEME.sub, Enum.Font.Gotham, UDim2.new(0, 48, 0, 23), UDim2.new(1, -60, 0, 14))
			row.MouseButton1Click:Connect(function()
				state.Selected = plr.UserId
				status.Text = "Выбран: " .. plr.DisplayName
				status.TextColor3 = THEME.accent2
				rebuildList()
			end)
			rows[plr] = row
		end
	end
end
search:GetPropertyChangedSignal("Text"):Connect(rebuildList)
Players.PlayerAdded:Connect(function() task.wait(0.5) rebuildList() end)
Players.PlayerRemoving:Connect(function(plr)
	if state.Selected == plr.UserId then state.Selected = nil end
	task.defer(rebuildList)
end)

----------------------------------------------------------------
-- ГЛАВНЫЙ ЦИКЛ (аим)
----------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	if state.Aim and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local head = getAimTarget()
		if head then
			local goal = CFrame.lookAt(camera.CFrame.Position, head.Position)
			camera.CFrame = camera.CFrame:Lerp(goal, state.AimSmooth / 100)
		end
	end
end)

rebuildList()
selectTab("Игроки")
setOpen(true)
