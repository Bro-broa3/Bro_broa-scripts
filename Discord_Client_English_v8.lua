--[[
Discord-style Roblox client (Bot authentication)
Features:
1. Adaptive unread badges for channels
2. Animated long-press message actions with a copy button
]]

local http = game:GetService("HttpService")
local players = game:GetService("Players")
local textService = game:GetService("TextService")
local uis = game:GetService("UserInputService")
local tweenService = game:GetService("TweenService")
local ws_connect = WebSocket and WebSocket.connect or syn and syn.websocket and syn.websocket.connect

local BOT_TOKEN = ""
local GUILD_ID = ""
local CHANNEL_REFRESH_INTERVAL = 5
local LONG_PRESS_TIME = 0.5
local IMAGE_MAX_WIDTH = 300
local MAX_CACHE_FILES = 20
local CHANNEL_SWITCH_COOLDOWN = 1.5
local SEND_COOLDOWN = 0.5
local MIN_ICON = "rbxassetid://90602349315916"
-- ==========================

local IMG_FOLDER = "DownloadedImages"
if not isfolder(IMG_FOLDER) then makefolder(IMG_FOLDER) end
local imageCache = {}

local function urlToFileName(url)
	local hash = 0
	for i = 1, #url do
		hash = (hash * 31 + string.byte(url, i)) % 2147483647
	end
	local ext = ".png"
	local lower = url:lower()
	if lower:find("%.jpg") or lower:find("%.jpeg") then ext = ".jpg"
	elseif lower:find("%.gif") then ext = ".gif"
	elseif lower:find("%.webp") then ext = ".webp" end
	return IMG_FOLDER .. "/" .. tostring(hash) .. ext
end

local function getCacheFileCount()
	if not isfolder(IMG_FOLDER) then return 0 end
	local ok, files = pcall(listfiles, IMG_FOLDER)
	return ok and files and #files or 0
end

local function clearImageCache()
	imageCache = {}
	if isfolder(IMG_FOLDER) then
		local ok, files = pcall(listfiles, IMG_FOLDER)
		if ok and files then
			for _, f in ipairs(files) do pcall(delfile, f) end
		end
	end
end

local function autoCleanCache()
	if getCacheFileCount() > MAX_CACHE_FILES then clearImageCache() end
end

local function downloadImage(url)
	if not url or url == "" then return "" end
	if imageCache[url] then return imageCache[url] end
	local fileName = urlToFileName(url)
	if isfile(fileName) then
		local ok, asset = pcall(getcustomasset, fileName)
		if ok and asset then imageCache[url] = asset return asset end
	end
	local ok, data = pcall(function() return game:HttpGet(url) end)
	if not ok or not data then return "" end
	local ok2 = pcall(writefile, fileName, data)
	if not ok2 then return "" end
	autoCleanCache()
	local ok3, asset = pcall(getcustomasset, fileName)
	if ok3 and asset then imageCache[url] = asset return asset end
	return ""
end

local function avatarUrl(userId, avatarHash)
	if not avatarHash then return "" end
	return "https://cdn.discordapp.com/avatars/" .. tostring(userId) .. "/" .. avatarHash .. ".png?size=64"
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 6)
	c.Parent = parent
	return c
end

local function copyText(text)
	if setclipboard then pcall(setclipboard, text)
	elseif toClipboard then pcall(toClipboard, text)
	elseif Clipboard and Clipboard.set then pcall(Clipboard.set, text) end
end

local function formatLocalTime(iso)
	if not iso or iso == "" then return "" end
	local y, mo, d, h, mi, s = iso:match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
	if not y then return "" end
	local utcTable = {
		year = tonumber(y), month = tonumber(mo), day = tonumber(d),
		hour = tonumber(h), min = tonumber(mi), sec = tonumber(s),
	}
	local nowLocal = os.date("*t")
	local nowUtc = os.date("!*t")
	local offset = os.time(nowLocal) - os.time(nowUtc)
	local realUnix = os.time(utcTable) - offset
	local localUnix = realUnix + offset
	local lt = os.date("*t", localUnix)
	return string.format("%04d-%02d-%02d %02d:%02d", lt.year, lt.month, lt.day, lt.hour, lt.min)
end

local function makeScrollable(scroll, wheelSpeed)
	scroll.ScrollingEnabled = true
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = Color3.fromRGB(88, 101, 242)
	scroll.Active = true
	scroll.ClipsDescendants = true
	scroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
end

-- ========== API ==========
local function api(method, path, body)
	local url = "https://discord.com/api/v9" .. path
	local headers = {
		["Authorization"] = "Bot " .. BOT_TOKEN,
		["Content-Type"] = "application/json",
	}
	local opts = { Url = url, Method = method, Headers = headers }
	if body then opts.Body = http:JSONEncode(body) end
	local ok, res = pcall(function() return request(opts) end)
	if not ok or not res then return nil end
	local ok2, data = pcall(http.JSONDecode, http, res.Body)
	if ok2 then return data end
	return nil
end

local function deleteDiscordMessage(channelId, messageId)
	local url = "https://discord.com/api/v9/channels/" .. tostring(channelId) .. "/messages/" .. tostring(messageId)
	local ok, res = pcall(function()
		return request({
			Url = url,
			Method = "DELETE",
			Headers = {
				["Authorization"] = "Bot " .. BOT_TOKEN,
				["Content-Type"] = "application/json",
			},
		})
	end)
	if not ok or not res then return false, "Request failed" end
	local status = tonumber(res.StatusCode) or 0
	if status >= 200 and status < 300 then return true, "Deleted" end
	if status == 403 then return false, "Missing Manage Messages permission" end
	if status == 404 then return false, "Message not found" end
	return false, "Discord API error (" .. tostring(status) .. ")"
end

local function askToken()
	local sg = Instance.new("ScreenGui")
	sg.Name = "DiscordTokenPrompt"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.Parent = game:GetService("CoreGui")

	local frame = Instance.new("Frame")
 	frame.Size = UDim2.new(0, 360, 0, 220)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	local promptConstraint = Instance.new("UISizeConstraint")
	promptConstraint.MinSize = Vector2.new(300, 200)
	promptConstraint.MaxSize = Vector2.new(420, 240)
	promptConstraint.Parent = frame
	local promptScale = Instance.new("UIScale")
	promptScale.Scale = math.clamp(math.min(workspace.CurrentCamera.ViewportSize.X / 1000, workspace.CurrentCamera.ViewportSize.Y / 700), 0.65, 0.9)
	promptScale.Parent = frame
	frame.BackgroundColor3 = Color3.fromRGB(49, 51, 56)
	frame.BorderSizePixel = 0
	frame.Parent = sg
	addCorner(frame, 10)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 40)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "Discord  •  Connect Bot"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = frame

	title.Active = true
	local tokenDragging, tokenDragStart, tokenStartPos = false, nil, nil
	title.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tokenDragging = true
			tokenDragStart = input.Position
			tokenStartPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then tokenDragging = false end
			end)
		end
	end)
	uis.InputChanged:Connect(function(input)
		if tokenDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - tokenDragStart
			frame.Position = UDim2.new(tokenStartPos.X.Scale, tokenStartPos.X.Offset + delta.X, tokenStartPos.Y.Scale, tokenStartPos.Y.Offset + delta.Y)
		end
	end)

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -20, 0, 28)
	hint.Position = UDim2.new(0, 10, 0, 46)
	hint.BackgroundTransparency = 1
	hint.Text = "Use a bot token only — never your personal account token."
	hint.TextColor3 = Color3.fromRGB(185, 187, 190)
	hint.TextSize = 12
	hint.Font = Enum.Font.Gotham
	hint.TextWrapped = true
	hint.Parent = frame

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, -20, 0, 50)
	box.Position = UDim2.new(0, 10, 0, 78)
	box.BackgroundColor3 = Color3.fromRGB(32, 34, 37)
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.PlaceholderText = "Paste your bot token here..."
	box.Text = ""
	box.TextScaled = false
	box.TextSize = 14
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Font = Enum.Font.Gotham
	box.Parent = frame
	addCorner(box, 6)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -20, 0, 40)
	btn.Position = UDim2.new(0, 10, 0, 140)
	btn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
	btn.Text = "Connect"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextScaled = true
	btn.Font = Enum.Font.GothamBold
	btn.Parent = frame
	addCorner(btn, 6)

	local cancel = Instance.new("TextButton")
	cancel.Size = UDim2.new(1, -20, 0, 22)
	cancel.Position = UDim2.new(0, 10, 0, 185)
	cancel.BackgroundColor3 = Color3.fromRGB(64, 68, 75)
	cancel.Text = "Cancel"
	cancel.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancel.TextScaled = true
	cancel.Font = Enum.Font.Gotham
	cancel.Parent = frame
	addCorner(cancel, 6)

	local done = false
	local token = nil
	btn.MouseButton1Click:Connect(function()
		if box.Text ~= "" then token = box.Text done = true sg:Destroy() end
	end)
	cancel.MouseButton1Click:Connect(function() done = true sg:Destroy() end)
	while not done do task.wait(0.1) end
	return token
end

local gui
local function buildGUI()
	local sg = Instance.new("ScreenGui")
	sg.Name = "DiscordGUI"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.Parent = game:GetService("CoreGui")

	local main = Instance.new("Frame")
	main.Name = "Frame"
	main.Size = UDim2.new(0.94, 0, 0.88, 0)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.new(0.5, 0, 0.5, 0)
	main.BackgroundColor3 = Color3.fromRGB(27, 28, 32)
	main.BorderSizePixel = 0
	main.Active = true
	main.ClipsDescendants = true
	main.Parent = sg
	addCorner(main, 10)

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MinSize = Vector2.new(520, 340)
	sizeConstraint.MaxSize = Vector2.new(1400, 860)
	sizeConstraint.Parent = main

	local mainScale = Instance.new("UIScale")
	local function updateMainScale()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local viewport = camera.ViewportSize
		mainScale.Scale = math.clamp(math.min(viewport.X / 1450, viewport.Y / 900), 0.68, 0.90)
	end
	mainScale.Parent = main
	updateMainScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateMainScale)
	end

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 40)
	header.BackgroundColor3 = Color3.fromRGB(32, 34, 39)
	header.BorderSizePixel = 0
	header.Active = true
	header.Parent = main
	addCorner(header, 8)

	local serverBtn = Instance.new("TextButton")
	serverBtn.Name = "ServerButton"
	serverBtn.Size = UDim2.new(1, -440, 0, 32)
	serverBtn.Position = UDim2.new(0, 10, 0, 4)
	serverBtn.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
	serverBtn.Text = "Loading server... ▼"
	serverBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	serverBtn.TextScaled = false
	serverBtn.TextSize = 15
	serverBtn.Font = Enum.Font.GothamBold
	serverBtn.TextXAlignment = Enum.TextXAlignment.Left
	serverBtn.TextTruncate = Enum.TextTruncate.AtEnd
	serverBtn.Visible = false
	serverBtn.Parent = header
	addCorner(serverBtn, 4)
	local serverPad = Instance.new("UIPadding")
	serverPad.PaddingLeft = UDim.new(0, 42)
	serverPad.Parent = serverBtn
	local headerServerIcon = Instance.new("ImageLabel")
	headerServerIcon.Name = "ServerIcon"
	headerServerIcon.Size = UDim2.new(0, 28, 0, 28)
	headerServerIcon.Position = UDim2.new(0, 3, 0, 2)
	headerServerIcon.BackgroundColor3 = Color3.fromRGB(32, 34, 37)
	headerServerIcon.Image = ""
	headerServerIcon.ScaleType = Enum.ScaleType.Crop
	headerServerIcon.Parent = serverBtn
	addCorner(headerServerIcon, 6)

	local serverDropdown = Instance.new("Frame")
	serverDropdown.Name = "ServerDropdown"
	serverDropdown.Size = UDim2.new(0, 300, 0, 180)
	serverDropdown.Position = UDim2.new(0, 10, 0, 44)
	serverDropdown.BackgroundColor3 = Color3.fromRGB(47, 49, 54)
	serverDropdown.BorderSizePixel = 0
	serverDropdown.Visible = false
	serverDropdown.ZIndex = 40
	serverDropdown.Visible = false
	serverDropdown.Parent = main
	addCorner(serverDropdown, 6)

	local serverScroll = Instance.new("ScrollingFrame")
	serverScroll.Name = "ServerScroll"
	serverScroll.Size = UDim2.new(1, 0, 1, 0)
	serverScroll.BackgroundTransparency = 1
	serverScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	serverScroll.ZIndex = 41
	serverScroll.Parent = serverDropdown
	makeScrollable(serverScroll, 40)

	local serverLayout = Instance.new("UIListLayout")
	serverLayout.Name = "Layout"
	serverLayout.SortOrder = Enum.SortOrder.LayoutOrder
	serverLayout.Padding = UDim.new(0, 4)
	serverLayout.Parent = serverScroll
	serverLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		serverScroll.CanvasSize = UDim2.new(0, 0, 0, serverLayout.AbsoluteContentSize.Y + 8)
	end)

	local clearBtn = Instance.new("TextButton")
	clearBtn.Size = UDim2.new(0, 88, 0, 32)
	clearBtn.Position = UDim2.new(1, -190, 0, 4)
	clearBtn.BackgroundColor3 = Color3.fromRGB(64, 68, 75)
	clearBtn.Text = "Clear Cache"
	clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	clearBtn.TextScaled = false
	clearBtn.TextSize = 10
	clearBtn.Font = Enum.Font.GothamBold
	clearBtn.Parent = header
	addCorner(clearBtn, 4)
	clearBtn.MouseButton1Click:Connect(function()
		clearImageCache()
		clearBtn.Text = "Cleared!"
		task.wait(1)
		if clearBtn.Parent then clearBtn.Text = "Clear Cache" end
	end)

	local membersBtn = Instance.new("TextButton")
	membersBtn.Name = "ToggleMembersButton"
	membersBtn.Size = UDim2.new(0, 82, 0, 32)
	membersBtn.Position = UDim2.new(1, -430, 0, 4)
	membersBtn.BackgroundColor3 = Color3.fromRGB(64, 68, 75)
	membersBtn.Text = "Hide Members"
	membersBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	membersBtn.TextSize = 11
	membersBtn.TextTruncate = Enum.TextTruncate.AtEnd
	membersBtn.Font = Enum.Font.GothamBold
	membersBtn.Parent = header
	addCorner(membersBtn, 5)

	local refreshBtn = Instance.new("TextButton")
	refreshBtn.Name = "RefreshButton"
	refreshBtn.Size = UDim2.new(0, 72, 0, 32)
	refreshBtn.Position = UDim2.new(1, -344, 0, 4)
	refreshBtn.BackgroundColor3 = Color3.fromRGB(64, 68, 75)
	refreshBtn.Text = "Refresh"
	refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	refreshBtn.TextSize = 11
	refreshBtn.Font = Enum.Font.GothamBold
	refreshBtn.Parent = header
	addCorner(refreshBtn, 5)

	local minBtn = Instance.new("TextButton")
	minBtn.Name = "MinimizeButton"
	minBtn.Size = UDim2.new(0, 32, 0, 32)
	minBtn.Position = UDim2.new(1, -92, 0, 4)
	minBtn.BackgroundColor3 = Color3.fromRGB(64, 68, 75)
	minBtn.Text = "-"
	minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minBtn.TextScaled = true
	minBtn.Font = Enum.Font.GothamBold
	minBtn.Parent = header
	addCorner(minBtn, 4)

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 32, 0, 32)
	closeBtn.Position = UDim2.new(1, -52, 0, 4)
	closeBtn.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.TextScaled = true
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Parent = header
	addCorner(closeBtn, 4)

	local dragging, dragStart, startPos = false, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	header.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and dragStart and startPos then
				local delta = input.Position - dragStart
				main.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Size = UDim2.new(1, 0, 1, -40)
	body.Position = UDim2.new(0, 0, 0, 40)
	body.BackgroundTransparency = 1
	body.Parent = main

	local serverRail = Instance.new("ScrollingFrame")
	serverRail.Name = "ServerIconRail"
	serverRail.Size = UDim2.new(0, 48, 1, 0)
	serverRail.Position = UDim2.new(0, 0, 0, 0)
	serverRail.BackgroundColor3 = Color3.fromRGB(30, 31, 35)
	serverRail.BorderSizePixel = 0
	serverRail.CanvasSize = UDim2.new(0, 0, 0, 0)
	serverRail.Parent = body
	makeScrollable(serverRail, 42)
	local railLayout = Instance.new("UIListLayout")
	railLayout.SortOrder = Enum.SortOrder.LayoutOrder
	railLayout.Padding = UDim.new(0, 8)
	railLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	railLayout.Parent = serverRail
	railLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		serverRail.CanvasSize = UDim2.new(0, 0, 0, railLayout.AbsoluteContentSize.Y + 12)
	end)
	local railPadding = Instance.new("UIPadding")
	railPadding.PaddingTop = UDim.new(0, 10)
	railPadding.Parent = serverRail

	local chFrame = Instance.new("Frame")
	chFrame.Name = "ChannelFrame"
	chFrame.Size = UDim2.new(0.17, -8, 1, 0)
	chFrame.Position = UDim2.new(0, 48, 0, 0)
	chFrame.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
	chFrame.BorderSizePixel = 0
	chFrame.ClipsDescendants = true
	chFrame.Parent = body
	addCorner(chFrame, 9)

	local serverNameLabel = Instance.new("TextLabel")
	serverNameLabel.Name = "CurrentServerName"
	serverNameLabel.Size = UDim2.new(1, -16, 0, 24)
	serverNameLabel.Position = UDim2.new(0, 8, 0, 6)
	serverNameLabel.BackgroundTransparency = 1
	serverNameLabel.Text = "Server"
	serverNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	serverNameLabel.TextSize = 14
	serverNameLabel.Font = Enum.Font.GothamBold
	serverNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	serverNameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	serverNameLabel.Parent = chFrame

	local chLabel = Instance.new("TextLabel")
	chLabel.Size = UDim2.new(1, -10, 0, 20)
	chLabel.Position = UDim2.new(0, 10, 0, 32)
	chLabel.BackgroundTransparency = 1
	chLabel.Text = "CHANNELS"
	chLabel.TextColor3 = Color3.fromRGB(185, 187, 190)
	chLabel.TextScaled = false
	chLabel.TextSize = 15
	chLabel.Font = Enum.Font.GothamBold
	chLabel.TextXAlignment = Enum.TextXAlignment.Left
	chLabel.Parent = chFrame

	local chScroll = Instance.new("ScrollingFrame")
	chScroll.Name = "ChannelScroll"
 	chScroll.Size = UDim2.new(1, 0, 1, -58)
	chScroll.Position = UDim2.new(0, 0, 0, 58)
	chScroll.BackgroundTransparency = 1
	chScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	chScroll.Parent = chFrame
	makeScrollable(chScroll, 40)

	local chLayout = Instance.new("UIListLayout")
	chLayout.Name = "Layout"
	chLayout.SortOrder = Enum.SortOrder.LayoutOrder
	chLayout.Padding = UDim.new(0, 4)
	chLayout.Parent = chScroll
	chLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		chScroll.CanvasSize = UDim2.new(0, 0, 0, chLayout.AbsoluteContentSize.Y + 8)
	end)

	local msgFrame = Instance.new("Frame")
	msgFrame.Name = "MessageFrame"
	msgFrame.Size = UDim2.new(0.65, -48, 1, -48)
	msgFrame.Position = UDim2.new(0.17, 48, 0, 0)
	msgFrame.BackgroundColor3 = Color3.fromRGB(49, 51, 58)
	msgFrame.BorderSizePixel = 0
	msgFrame.ClipsDescendants = true
	msgFrame.Parent = body
	addCorner(msgFrame, 9)

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "MessageSearch"
	searchBox.Size = UDim2.new(1, -16, 0, 28)
	searchBox.Position = UDim2.new(0, 8, 0, 36)
	searchBox.Visible = false
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.BackgroundColor3 = Color3.fromRGB(35, 36, 40)
	searchBox.BorderSizePixel = 0
	searchBox.Text = ""
	searchBox.PlaceholderText = "Search loaded messages..."
	searchBox.PlaceholderColor3 = Color3.fromRGB(150, 152, 157)
	searchBox.TextColor3 = Color3.fromRGB(230, 231, 232)
	searchBox.TextSize = 13
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.Font = Enum.Font.Gotham
	searchBox.ClearTextOnFocus = false
	searchBox.Parent = msgFrame
	addCorner(searchBox, 6)
	local searchPad = Instance.new("UIPadding")
	searchPad.PaddingLeft = UDim.new(0, 9)
	searchPad.Parent = searchBox

	local channelNameLabel = Instance.new("TextButton")
	channelNameLabel.Name = "ChannelNameLabel"
	channelNameLabel.Size = UDim2.new(1, -16, 0, 28)
	channelNameLabel.Position = UDim2.new(0, 8, 0, 6)
	channelNameLabel.BackgroundColor3 = Color3.fromRGB(35, 36, 40)
	channelNameLabel.BorderSizePixel = 0
	channelNameLabel.Text = "# channel"
	channelNameLabel.TextColor3 = Color3.fromRGB(230, 231, 232)
	channelNameLabel.TextSize = 14
	channelNameLabel.Font = Enum.Font.GothamBold
	channelNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	channelNameLabel.Parent = msgFrame
	addCorner(channelNameLabel, 6)
	local channelNamePad = Instance.new("UIPadding")
	channelNamePad.PaddingLeft = UDim.new(0, 10)
	channelNamePad.Parent = channelNameLabel
	local searchOpen = false

	local copyNotice = Instance.new("TextLabel")
	copyNotice.Name = "CopyMessageNotice"
	copyNotice.AnchorPoint = Vector2.new(0.5, 0)
	copyNotice.Size = UDim2.new(0.72, 0, 0, 26)
	copyNotice.Position = UDim2.new(0.5, 0, 0, 34)
	copyNotice.BackgroundColor3 = Color3.fromRGB(32, 34, 37)
	copyNotice.BackgroundTransparency = 0.08
	copyNotice.BorderSizePixel = 0
	copyNotice.Text = "Message Copied!"
	copyNotice.TextColor3 = Color3.fromRGB(235, 236, 239)
	copyNotice.TextSize = 12
	copyNotice.Font = Enum.Font.GothamBold
	copyNotice.Visible = false
	copyNotice.ZIndex = 25
	copyNotice.Parent = msgFrame
	addCorner(copyNotice, 6)

	local msgScroll = Instance.new("ScrollingFrame")
	msgScroll.Name = "ScrollingFrame"
	msgScroll.Size = UDim2.new(1, 0, 1, -40)
	msgScroll.Position = UDim2.new(0, 0, 0, 40)
	msgScroll.TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png"
	msgScroll.BackgroundTransparency = 1
	msgScroll.ScrollingEnabled = true
	msgScroll.ScrollBarThickness = 6
	msgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	msgScroll.Active = true
	msgScroll.Parent = msgFrame
	makeScrollable(msgScroll, 80)

	channelNameLabel.Activated:Connect(function()
		searchOpen = not searchOpen
		searchBox.Visible = true
		searchBox:TweenPosition(UDim2.new(0, 8, 0, searchOpen and 38 or 36), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.18, true)
		msgScroll:TweenPosition(UDim2.new(0, 0, 0, searchOpen and 70 or 40), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.18, true)
		msgScroll:TweenSize(UDim2.new(1, 0, 1, -(searchOpen and 70 or 40)), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.18, true)
		if searchOpen then
			searchBox:CaptureFocus()
		else
			searchBox:ReleaseFocus()
			task.delay(0.2, function() if not searchOpen and searchBox.Parent then searchBox.Visible = false end end)
		end
	end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local query = searchBox.Text:lower()
		for _, child in ipairs(msgScroll:GetChildren()) do
			if child:IsA("Frame") and child.Name == "MessageRow" then
				local haystack = ""
				for _, label in ipairs(child:GetDescendants()) do
					if label:IsA("TextLabel") then haystack = haystack .. " " .. label.Text end
				end
				child.Visible = query == "" or haystack:lower():find(query, 1, true) ~= nil
			end
		end
	end)

	local msgLayout = Instance.new("UIListLayout")
	msgLayout.Name = "Layout"
	msgLayout.SortOrder = Enum.SortOrder.LayoutOrder
	msgLayout.Padding = UDim.new(0, 2)
	msgLayout.Parent = msgScroll
	msgLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		msgScroll.CanvasSize = UDim2.new(0, 0, 0, msgLayout.AbsoluteContentSize.Y + 8)
	end)

	local newBadge = Instance.new("TextButton")
	newBadge.Name = "NewMessageBadge"
	newBadge.Size = UDim2.new(0, 0, 0, 26)
	newBadge.Position = UDim2.new(1, -10, 1, -10)
	newBadge.AnchorPoint = Vector2.new(1, 1)
	newBadge.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
	newBadge.Text = "0"
	newBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
	newBadge.TextScaled = true
	newBadge.Font = Enum.Font.GothamBold
	newBadge.ZIndex = 20
	newBadge.Visible = false
	newBadge.Parent = msgFrame
	addCorner(newBadge, 13)
	local badgePad = Instance.new("UIPadding")
	badgePad.PaddingLeft = UDim.new(0, 8)
	badgePad.PaddingRight = UDim.new(0, 8)
	badgePad.Parent = newBadge

	local floatBtn = Instance.new("ImageButton")
	floatBtn.Name = "FloatButton"
	floatBtn.Size = UDim2.new(0, 42, 0, 42)
	floatBtn.Position = UDim2.new(0, 18, 1, -60)
	floatBtn.BackgroundTransparency = 1
	floatBtn.Image = MIN_ICON
	floatBtn.ImageTransparency = 0
	floatBtn.ScaleType = Enum.ScaleType.Fit
	floatBtn.ZIndex = 30
	floatBtn.Visible = false
	floatBtn.Parent = sg
	-- Original circular minimize asset only; unread count is a separate red badge.
	local floatBadge = Instance.new("TextLabel")
	floatBadge.Name = "MiniUnreadBadge"
	floatBadge.Size = UDim2.new(0, 19, 0, 19)
	floatBadge.Position = UDim2.new(0, 45, 1, -66)
	floatBadge.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
	floatBadge.TextColor3 = Color3.new(1, 1, 1)
	floatBadge.TextSize = 11
	floatBadge.Font = Enum.Font.GothamBold
	floatBadge.Text = ""
	floatBadge.Visible = false
	floatBadge.ZIndex = 35
	floatBadge.Parent = sg
	addCorner(floatBadge, 10)

	local miniNotice = Instance.new("TextLabel")
	miniNotice.Name = "MiniNotice"
	miniNotice.AnchorPoint = Vector2.new(0, 1)
	miniNotice.Size = UDim2.new(0, 220, 0, 30)
	miniNotice.Position = UDim2.new(0, 68, 1, -66)
	miniNotice.BackgroundColor3 = Color3.fromRGB(32, 34, 37)
	miniNotice.TextColor3 = Color3.fromRGB(245, 245, 245)
	miniNotice.TextSize = 12
	miniNotice.Font = Enum.Font.GothamBold
	miniNotice.TextXAlignment = Enum.TextXAlignment.Left
	miniNotice.TextTruncate = Enum.TextTruncate.AtEnd
	miniNotice.Visible = false
	miniNotice.ZIndex = 60
	miniNotice.Parent = sg
	addCorner(miniNotice, 7)
	local miniNoticePad = Instance.new("UIPadding")
	miniNoticePad.PaddingLeft = UDim.new(0, 10)
	miniNoticePad.Parent = miniNotice

	local function showMiniNotice(message)
		miniNotice.Text = tostring(message or "")
		miniNotice.Visible = true
		miniNotice.TextTransparency = 0
		miniNotice.BackgroundTransparency = 0.08
		miniNotice.Position = UDim2.new(0, 68, 1, -66)
		tweenService:Create(miniNotice, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 68, 1, -78)
		}):Play()
		task.delay(2.4, function()
			if miniNotice.Parent then
				tweenService:Create(miniNotice, TweenInfo.new(0.18), {TextTransparency = 1, BackgroundTransparency = 1}):Play()
				task.delay(0.2, function() if miniNotice.Parent then miniNotice.Visible = false end end)
			end
		end)
	end

	local inputFrame
	local actionBar
	local memFrame = Instance.new("Frame")
	memFrame.Name = "MemberFrame"
 	memFrame.Size = UDim2.new(0.18, -48, 1, 0)
	memFrame.Position = UDim2.new(0.82, 48, 0, 0)
	memFrame.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
	memFrame.BorderSizePixel = 0
	memFrame.ClipsDescendants = true
	memFrame.Parent = body
	addCorner(memFrame, 9)

 	membersBtn.MouseButton1Click:Connect(function()
		memFrame.Visible = not memFrame.Visible
		local chatWidth = memFrame.Visible and 0.65 or 0.83
		msgFrame.Position = UDim2.new(0.17, 48, 0, 0)
		msgFrame.Size = UDim2.new(chatWidth, 0, 1, -48)
		inputFrame.Position = UDim2.new(0.17, 48, 1, -48)
		inputFrame.Size = UDim2.new(chatWidth, 0, 0, 48)
		actionBar.Position = UDim2.new(0.17, 48, 1, -48)
		actionBar.Size = UDim2.new(chatWidth, 0, 0, 76)
		memFrame.Position = UDim2.new(memFrame.Visible and 0.82 or 1.0, 0, 0, 0)
		membersBtn.Text = memFrame.Visible and "Hide Members" or "Show Members"
	end)

	local memLabel = Instance.new("TextLabel")
	memLabel.Size = UDim2.new(1, -10, 0, 26)
	memLabel.Position = UDim2.new(0, 10, 0, 4)
	memLabel.BackgroundTransparency = 1
	memLabel.Text = "Server"
	memLabel.TextColor3 = Color3.fromRGB(185, 187, 190)
	memLabel.TextScaled = false
	memLabel.TextSize = 15
	memLabel.Font = Enum.Font.GothamBold
 	memLabel.TextXAlignment = Enum.TextXAlignment.Left
	memLabel.TextTruncate = Enum.TextTruncate.AtEnd
	memLabel.Parent = memFrame

	local memScroll = Instance.new("ScrollingFrame")
	memScroll.Name = "MemberScroll"
	memScroll.Size = UDim2.new(1, 0, 1, -32)
	memScroll.Position = UDim2.new(0, 0, 0, 32)
	memScroll.BackgroundTransparency = 1
	memScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	memScroll.Parent = memFrame
	makeScrollable(memScroll, 40)

	local memLayout = Instance.new("UIListLayout")
	memLayout.Name = "Layout"
	memLayout.SortOrder = Enum.SortOrder.LayoutOrder
	memLayout.Padding = UDim.new(0, 4)
	memLayout.Parent = memScroll
	memLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		memScroll.CanvasSize = UDim2.new(0, 0, 0, memLayout.AbsoluteContentSize.Y + 8)
	end)

	inputFrame = Instance.new("Frame")
	inputFrame.Name = "InputFrame"
 	inputFrame.Size = UDim2.new(0.65, 0, 0, 48)
	inputFrame.Position = UDim2.new(0.17, 48, 1, -48)
	inputFrame.BackgroundColor3 = Color3.fromRGB(35, 36, 40)
	inputFrame.BorderSizePixel = 0
	inputFrame.Parent = body
	addCorner(inputFrame, 9)

	local inputBox = Instance.new("TextBox")
	inputBox.Name = "InputBox"
	inputBox.Size = UDim2.new(1, -70, 1, -12)
	inputBox.Position = UDim2.new(0, 10, 0, 6)
	inputBox.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
	inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	inputBox.PlaceholderText = "Message this channel..."
	inputBox.PlaceholderColor3 = Color3.fromRGB(150, 152, 157)
	inputBox.Text = ""
	inputBox.TextScaled = false
	inputBox.TextSize = 15
	inputBox.TextXAlignment = Enum.TextXAlignment.Left
	inputBox.Font = Enum.Font.Gotham
	inputBox.ClearTextOnFocus = false
	inputBox.Parent = inputFrame
	addCorner(inputBox, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.Parent = inputBox

	local sendBtn = Instance.new("TextButton")
	sendBtn.Name = "SendButton"
	sendBtn.Size = UDim2.new(0, 50, 1, -12)
	sendBtn.Position = UDim2.new(1, -58, 0, 6)
	sendBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
	sendBtn.Text = "Send"
	sendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	sendBtn.TextScaled = false
	sendBtn.TextSize = 14
	sendBtn.Font = Enum.Font.GothamBold
	sendBtn.Parent = inputFrame
	addCorner(sendBtn, 4)

	local state = { minimized = false, selectedMessage = nil }

	actionBar = Instance.new("Frame")
	actionBar.Name = "MessageActionBackground"
 	actionBar.Size = UDim2.new(0.65, 0, 0, 76)
	actionBar.Position = UDim2.new(0.17, 48, 1, -48)
	actionBar.BackgroundColor3 = Color3.fromRGB(24, 25, 29)
	actionBar.BackgroundTransparency = 0.08
	actionBar.BorderSizePixel = 0
	actionBar.Visible = false
	actionBar.ZIndex = 30
	actionBar.Parent = body
	addCorner(actionBar, 8)

	local copyActionButton = Instance.new("TextButton")
	copyActionButton.Name = "CopyMessageButton"
	copyActionButton.Size = UDim2.new(1, -8, 0, 32)
	copyActionButton.Position = UDim2.new(0, 4, 0, 4)
	copyActionButton.BackgroundColor3 = Color3.fromRGB(45, 47, 52)
	copyActionButton.Text = "Copy Text"
	copyActionButton.TextColor3 = Color3.new(1, 1, 1)
	copyActionButton.TextScaled = true
	copyActionButton.Font = Enum.Font.GothamBold
	copyActionButton.ZIndex = 31
	copyActionButton.Parent = actionBar
	addCorner(copyActionButton, 6)

	local deleteActionButton = Instance.new("TextButton")
	deleteActionButton.Name = "DeleteMessageButton"
	deleteActionButton.Size = UDim2.new(1, -8, 0, 32)
	deleteActionButton.Position = UDim2.new(0, 4, 0, 40)
	deleteActionButton.BackgroundColor3 = Color3.fromRGB(218, 62, 68)
	deleteActionButton.Text = "Delete Message"
	deleteActionButton.TextColor3 = Color3.new(1, 1, 1)
	deleteActionButton.TextScaled = true
	deleteActionButton.Font = Enum.Font.GothamBold
	deleteActionButton.ZIndex = 31
	deleteActionButton.Parent = actionBar
	addCorner(deleteActionButton, 6)

	local function hideActionBar()
		if not actionBar.Visible then return end
		actionBar:TweenPosition(UDim2.new(0.17, 48, 1, -38), Enum.EasingDirection.In, Enum.EasingStyle.Quint, 0.18, true, function()
			if actionBar and actionBar.Parent then actionBar.Visible = false end
		end)
	end
	uis.InputBegan:Connect(function(input, processed)
		if not actionBar.Visible then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local pos = input.Position
		local ap, as = actionBar.AbsolutePosition, actionBar.AbsoluteSize
		local inside = pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
		if not inside then hideActionBar() end
	end)

	copyActionButton.MouseButton1Click:Connect(function()
		local selected = state.selectedMessage
		if not selected then return end
		copyText(selected.content or "")
		if not main.Visible then
			showMiniNotice("Message Copied!")
		end
		if gui.copyNotice then
			gui.copyNotice.Visible = true
			gui.copyNotice.TextTransparency = 1
			local noticeY = searchOpen and 70 or 34
			gui.copyNotice.Position = UDim2.new(0.5, 0, 0, noticeY)
			gui.copyNotice:TweenPosition(UDim2.new(0.5, 0, 0, noticeY + 8), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.18, true)
			game:GetService("TweenService"):Create(gui.copyNotice, TweenInfo.new(0.18), {TextTransparency = 0}):Play()
		end
		task.delay(1.6, function()
			if gui.copyNotice then gui.copyNotice.Visible = false end
			hideActionBar()
		end)
	end)

	deleteActionButton.MouseButton1Click:Connect(function()
		local selected = state.selectedMessage
		if not selected or not selected.id or not selected.channelId then
			showMiniNotice("Unable to delete this message")
			return
		end
		local ok, result = deleteDiscordMessage(selected.channelId, selected.id)
		if ok then
			local scroll = gui.msgScroll
			for _, messageRow in ipairs(scroll:GetChildren()) do
				if messageRow:IsA("Frame") and messageRow.Name == "MessageRow"
					and tostring(messageRow:GetAttribute("MessageId")) == tostring(selected.id) then
					messageRow:Destroy()
				end
			end
			local layout = gui.msgLayout
			scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
			if actionBar.Parent then actionBar.Visible = false end
 		else
			local failureNotice = tostring(result or "Unable to delete message")
			if failureNotice == "Missing Manage Messages permission" or failureNotice == "Message not found" then
				failureNotice = "Unable to delete message"
			end
			if main.Visible and gui.copyNotice then
				gui.copyNotice.Text = failureNotice
				gui.copyNotice.Visible = true
				task.delay(2, function()
					if gui.copyNotice and gui.copyNotice.Parent then
						gui.copyNotice.Text = "Message Copied!"
						gui.copyNotice.Visible = false
					end
				end)
			else
				showMiniNotice(result or "Delete failed")
			end
		end
	end)

	minBtn.MouseButton1Click:Connect(function()
		state.minimized = true
		main.Visible = false
		floatBtn.Visible = true
		if gui.floatBadge then gui.floatBadge.Visible = newMsgCount > 0 end
	end)

 	floatBtn.MouseButton1Click:Connect(function()
		state.minimized = false
		main.Visible = true
		floatBtn.Visible = false
		miniNotice.Visible = false
	end)

	closeBtn.MouseButton1Click:Connect(function() sg:Destroy() end)

	return {
		sg = sg, main = main, body = body,
 		serverBtn = serverBtn,
		serverIcon = headerServerIcon,
		serverNameLabel = serverNameLabel,
		refreshBtn = refreshBtn,
		searchBox = searchBox,
		channelNameLabel = channelNameLabel,
		copyNotice = copyNotice,
		miniNotice = miniNotice,
		showMiniNotice = showMiniNotice,
		memLabel = memLabel,
		serverRail = serverRail, railLayout = railLayout,
		memberFrame = memFrame,
		serverDropdown = serverDropdown,
		serverScroll = serverScroll,
		serverLayout = serverLayout,
		chScroll = chScroll, chLayout = chLayout,
		msgScroll = msgScroll, msgLayout = msgLayout,
		memScroll = memScroll, memLayout = memLayout,
		inputBox = inputBox, sendBtn = sendBtn,
		newBadge = newBadge,
		floatBtn = floatBtn,
 		actionBar = actionBar,
		copyActionButton = copyActionButton,
		deleteActionButton = deleteActionButton,
		state = state,
	}
end

local function updateCanvas(scroll, layout)
	if scroll and layout and scroll.Parent then
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
	end
end

local function scrollToBottom(scroll, layout)
	task.spawn(function()
		local last = -1
		for i = 1, 20 do
			task.wait(0.05)
			local cur = layout.AbsoluteContentSize.Y
			if cur == last and cur > 0 then break end
			last = cur
		end
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
		local maxY = math.max(0, layout.AbsoluteContentSize.Y - scroll.AbsoluteWindowSize.Y)
		scroll.CanvasPosition = Vector2.new(0, maxY)
	end)
end

local function restoreScroll(scroll, layout, oldY, wasBottom)
	task.spawn(function()
		local last = -1
		for i = 1, 20 do
			task.wait(0.05)
			local cur = layout.AbsoluteContentSize.Y
			if cur == last and cur > 0 then break end
			last = cur
		end
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
		local maxY = math.max(0, layout.AbsoluteContentSize.Y - scroll.AbsoluteWindowSize.Y)
		if wasBottom then
			scroll.CanvasPosition = Vector2.new(0, maxY)
		else
			scroll.CanvasPosition = Vector2.new(0, math.clamp(oldY, 0, maxY))
		end
	end)
end

local function openImagePreview(parentGui, asset)
	if not asset or asset == "" then return end
	local overlay = Instance.new("Frame")
	overlay.Name = "ImagePreviewOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.Position = UDim2.new(0, 0, 0, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Active = true
	overlay.ZIndex = 100
	overlay.Parent = parentGui

	local big = Instance.new("ImageLabel")
	big.Name = "BigImage"
	big.Size = UDim2.new(0.3, 0, 0.3, 0)
	big.Position = UDim2.new(0.5, 0, 0.5, 0)
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.BackgroundColor3 = Color3.fromRGB(32, 34, 37)
	big.BackgroundTransparency = 0.1
	big.BorderSizePixel = 0
	big.Image = asset
	big.ScaleType = Enum.ScaleType.Fit
	big.ZIndex = 101
	big.Parent = overlay

	local xBtn = Instance.new("TextButton")
	xBtn.Name = "ClosePreview"
	xBtn.Size = UDim2.new(0, 40, 0, 40)
	xBtn.Position = UDim2.new(1, -50, 0, 50)
	xBtn.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
	xBtn.Text = "X"
	xBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	xBtn.TextScaled = true
	xBtn.Font = Enum.Font.GothamBold
	xBtn.ZIndex = 102
	xBtn.Visible = false
	xBtn.Parent = overlay
	addCorner(xBtn, 6)

	local info1 = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tweenService:Create(overlay, info1, { BackgroundTransparency = 0.25 }):Play()
	local info2 = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tweenService:Create(big, info2, { Size = UDim2.new(1, 0, 1, 0) }):Play()
	task.delay(0.3, function()
		if xBtn.Parent then xBtn.Visible = true end
	end)

	local function close()
		if overlay.Parent then overlay:Destroy() end
	end
	xBtn.MouseButton1Click:Connect(close)
	overlay.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			close()
		end
	end)
end

local currentChannel = nil
local channelButtons = {}
local selectChannel
local myUser = nil
local updateChannelHighlight
local lastSwitchTime = 0
local newMsgCount = 0
local msgOrderCounter = 0
local lastSendTime = 0
local newIndicators = {}
local channelUnread = {} -- channelId -> count
local seenMessageIds = {} -- channelId -> { [messageId] = true }

local function updateBadge(gui)
	if not gui.newBadge then return end
	if newMsgCount > 0 then
		gui.newBadge.Text = tostring(newMsgCount)
		local w = 26 + math.max(0, (#tostring(newMsgCount) - 1) * 8)
		gui.newBadge.Size = UDim2.new(0, w, 0, 26)
		gui.newBadge.Visible = true
	else
		gui.newBadge.Visible = false
	end

end

local function clearNewIndicators()
	for _, ind in ipairs(newIndicators) do
		if ind and ind.Parent then ind:Destroy() end
	end
	newIndicators = {}
end

local function clearBadge(gui)
	newMsgCount = 0
	updateBadge(gui)
	clearNewIndicators()
end

local function updateChannelUnreadBadge(chId)
	local item = channelButtons[tostring(chId)]
	if not item or not item.btn or not item.btn.Parent then return end
	local count = channelUnread[tostring(chId)] or 0
	if count > 0 then
		local text = count > 99 and "99+" or tostring(count)
		local w = 16 + math.max(0, (#text - 1) * 7)
		if not item.badge or not item.badge.Parent then
			local badge = Instance.new("TextLabel")
			badge.Name = "UnreadBadge"
			badge.Size = UDim2.new(0, w, 0, 16)
			badge.Position = UDim2.new(1, -w - 6, 0.5, -8)
			badge.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
			badge.BorderSizePixel = 0
			badge.Text = text
			badge.TextColor3 = Color3.fromRGB(255, 255, 255)
			badge.TextScaled = true
			badge.Font = Enum.Font.GothamBold
			badge.ZIndex = 3
			badge.Parent = item.btn
			addCorner(badge, 8)
			item.badge = badge
		else
			item.badge.Text = text
			item.badge.Size = UDim2.new(0, w, 0, 16)
			item.badge.Position = UDim2.new(1, -w - 6, 0.5, -8)
			item.badge.Visible = true
		end
	else
		if item.badge and item.badge.Parent then
			item.badge:Destroy()
		end
		item.badge = nil
	end
end

local function clearMessages(gui)
	for _, c in ipairs(gui.msgScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	gui.msgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	gui.msgScroll.CanvasPosition = Vector2.new(0, 0)
	msgOrderCounter = 0
	newIndicators = {}
	clearBadge(gui)
end

local function isImageAttachment(att)
	if not att or not att.url then return false end
	local ct = (att.content_type or ""):lower()
	if ct:find("^image/") then return true end
	local lower = att.url:lower()
	if lower:find("%.png") or lower:find("%.jpg") or lower:find("%.jpeg") or lower:find("%.gif") or lower:find("%.webp") then
		return true
	end
	return false
end

local function addMessage(gui, msg, isNew)
	msgOrderCounter = msgOrderCounter + 1
	local authorName = (msg.author and msg.author.username) or "Unknown"
	local content = msg.content or ""
	if type(msg.mentions) == "table" then
		for _, mentioned in ipairs(msg.mentions) do
			local mentionId = mentioned.id and tostring(mentioned.id)
			local mentionName = mentioned.username or mentioned.global_name or "user"
			if mentionId then
				content = content:gsub("<@!?" .. mentionId .. ">", "@" .. mentionName)
			end
		end
	end
	local timeStr = formatLocalTime(msg.timestamp)
	local wasEdited = msg.edited_timestamp ~= nil and msg.edited_timestamp ~= ""

	local padding = 4
	local avatarSize = 32
	local msgAreaWidth = gui.msgScroll.AbsoluteWindowSize.X
	if msgAreaWidth <= 0 then msgAreaWidth = 352 end
	local contentWidth = math.max(100, msgAreaWidth - padding * 2 - avatarSize - 8 - 14)

	local textH = 0
	if content ~= "" then
		local ts = textService:GetTextSize(content, 14, Enum.Font.Gotham, Vector2.new(contentWidth, 100000))
		textH = math.max(ts.Y, 18)
	end

	local images = {}
	if type(msg.attachments) == "table" then
		for _, att in ipairs(msg.attachments) do
			if isImageAttachment(att) then table.insert(images, att) end
		end
	end

	local imgWidth = math.min(IMAGE_MAX_WIDTH, contentWidth)
	local imgHeight = math.floor(imgWidth * 0.75)
	local imgBlockH = 0
	if #images > 0 then
		imgBlockH = #images * imgHeight + (#images - 1) * 6 + 6
	end

	local nameH = 16
	local textBlockH = textH > 0 and (nameH + 2 + textH) or nameH
 	local rowH = math.max(avatarSize + padding * 2, textBlockH + imgBlockH + padding * 2)

	local row = Instance.new("Frame")
 	row.Name = "MessageRow"
	row:SetAttribute("MessageId", tostring(msg.id or ""))
	row.LayoutOrder = msgOrderCounter
	row.Size = UDim2.new(1, -12, 0, rowH)
	row.BackgroundColor3 = Color3.fromRGB(49, 51, 56)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Active = true
	row.ClipsDescendants = false
	row.Parent = gui.msgScroll
	addCorner(row, 6)
	local rowPad = Instance.new("UIPadding")
	rowPad.PaddingLeft = UDim.new(0, 10)
	rowPad.PaddingTop = UDim.new(0, 3)
	rowPad.PaddingRight = UDim.new(0, 8)
	rowPad.PaddingBottom = UDim.new(0, 3)
	rowPad.Parent = row

	if isNew then
		local ind = Instance.new("Frame")
		ind.Name = "NewIndicator"
		ind.Size = UDim2.new(0, 4, 1, -12)
		ind.Position = UDim2.new(0, 0, 0, 6)
		ind.BackgroundColor3 = Color3.fromRGB(237, 66, 69)
		ind.BorderSizePixel = 0
		ind.ZIndex = 4
		ind.Parent = row
		addCorner(ind, 2)
		table.insert(newIndicators, ind)
	end

	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.new(0, avatarSize, 0, avatarSize)
	avatar.Position = UDim2.new(0, 6, 0, 0)
	avatar.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
	avatar.BorderSizePixel = 0
	avatar.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
	avatar.Parent = row
	addCorner(avatar, 16)

	local nameTextSize = textService:GetTextSize(authorName, 16, Enum.Font.GothamBold, Vector2.new(10000, 100))
	local nameW = math.min(nameTextSize.X + 4, 130)

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(0, nameW, 0, nameH)
	name.Position = UDim2.new(0, avatarSize + 14, 0, 0)
	name.BackgroundTransparency = 1
	name.Text = authorName
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.TextScaled = false
	name.TextSize = 16
	name.Font = Enum.Font.GothamBold
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Parent = row

	if timeStr ~= "" then
		local timeLabel = Instance.new("TextLabel")
		timeLabel.Size = UDim2.new(0, 190, 0, nameH)
		timeLabel.Position = UDim2.new(0, avatarSize + 14 + nameW + 6, 0, 0)
		timeLabel.BackgroundTransparency = 1
		timeLabel.Text = timeStr .. (wasEdited and "  (Edited)" or "")
		timeLabel.TextColor3 = Color3.fromRGB(150, 152, 157)
		timeLabel.TextScaled = false
		timeLabel.TextSize = 11
		timeLabel.Font = Enum.Font.Gotham
		timeLabel.TextXAlignment = Enum.TextXAlignment.Left
		timeLabel.Parent = row
	end

	local botPinged = false
	for _, mentioned in ipairs(msg.mentions or {}) do
		if myUser and tostring(mentioned.id) == tostring(myUser.id) then botPinged = true break end
	end
 	if botPinged then
		row.BackgroundColor3 = Color3.fromRGB(58, 55, 43)
		row.BackgroundTransparency = 0
		local pingLine = Instance.new("Frame")
		pingLine.Name = "BotMentionAccent"
		pingLine.Size = UDim2.new(0, 3, 1, -12)
		pingLine.Position = UDim2.new(0, 0, 0, 6)
		pingLine.BackgroundColor3 = Color3.fromRGB(254, 231, 92)
		pingLine.BorderSizePixel = 0
		pingLine.ZIndex = 5
		pingLine.Parent = row
		addCorner(pingLine, 2)
	end

	local yCursor = nameH + 4
	if content ~= "" then
		local contentLabel = Instance.new("TextLabel")
		contentLabel.Size = UDim2.new(1, -(avatarSize + 14), 0, textH)
		contentLabel.Position = UDim2.new(0, avatarSize + 14, 0, yCursor)
  		contentLabel.BackgroundColor3 = botPinged and Color3.fromRGB(92, 78, 38) or Color3.fromRGB(55, 75, 145)
		contentLabel.BackgroundTransparency = 1
		local richContent = content:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		for _, mentioned in ipairs(msg.mentions or {}) do
			local mentionId = tostring(mentioned.id or "")
			local mentionName = "@" .. tostring(mentioned.username or mentioned.global_name or "user")
			if mentionId ~= "" then
 				local isBotMention = myUser and tostring(myUser.id) == mentionId
				local color = isBotMention and "#FEE75C" or "#8EA1F2"
				local escapedName = mentionName:gsub("([%-%.%+%[%]%(%)%$%^%%%?%*])", "%%%1")
 				local styledMention = isBotMention
					and ('<font color="#FEE75C"><b>★ ' .. mentionName .. ' ★</b></font>')
					or ('<font color="#FFFFFF"><b>[' .. mentionName .. ']</b></font>')
				richContent = richContent:gsub(escapedName, styledMention)
			end
		end
		contentLabel.RichText = true
		contentLabel.Text = richContent
		contentLabel.TextColor3 = Color3.fromRGB(220, 221, 222)
		contentLabel.TextScaled = false
		contentLabel.TextSize = 14
		contentLabel.Font = Enum.Font.Gotham
		contentLabel.TextXAlignment = Enum.TextXAlignment.Left
		contentLabel.TextYAlignment = Enum.TextYAlignment.Top
		contentLabel.TextWrapped = true
		contentLabel.TextTruncate = Enum.TextTruncate.None
		contentLabel.Parent = row
		if type(msg.mentions) == "table" and #msg.mentions > 0 then
			local mentionPill = Instance.new("TextLabel")
			mentionPill.Name = "MentionHighlight"
			mentionPill.Size = UDim2.new(0, math.min(contentWidth, 150), 0, 18)
			mentionPill.Position = UDim2.new(0, avatarSize + 14, 0, yCursor + textH + 1)
			mentionPill.BackgroundColor3 = botPinged and Color3.fromRGB(116, 92, 28) or Color3.fromRGB(54, 82, 170)
			mentionPill.BorderSizePixel = 0
			local firstMention = msg.mentions[1]
			local firstName = firstMention.username or firstMention.global_name or "user"
			mentionPill.Text = "@" .. tostring(firstName)
			mentionPill.TextColor3 = botPinged and Color3.fromRGB(255, 226, 92) or Color3.fromRGB(255, 255, 255)
			mentionPill.TextSize = 12
			mentionPill.Font = Enum.Font.GothamBold
			mentionPill.ZIndex = 5
			mentionPill.Parent = row
			addCorner(mentionPill, 4)
		end
		yCursor = yCursor + textH + 2
	end

	if #images > 0 then
		for i, att in ipairs(images) do
			local imgLabel = Instance.new("ImageLabel")
			imgLabel.Name = "MessageImage"
			imgLabel.Size = UDim2.new(0, imgWidth, 0, imgHeight)
			imgLabel.Position = UDim2.new(0, avatarSize + 14, 0, yCursor)
			imgLabel.BackgroundColor3 = Color3.fromRGB(54, 57, 63)
			imgLabel.BorderSizePixel = 0
			imgLabel.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
			imgLabel.ScaleType = Enum.ScaleType.Fit
			imgLabel.Active = true
			imgLabel.Parent = row
			addCorner(imgLabel, 4)

			local loadedAsset = ""
			task.spawn(function()
				local asset = downloadImage(att.url)
				if asset ~= "" and imgLabel.Parent then
					loadedAsset = asset
					imgLabel.Image = asset
				end
			end)

			imgLabel.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					if loadedAsset ~= "" then
						openImagePreview(gui.sg, loadedAsset)
					end
				end
			end)

			yCursor = yCursor + imgHeight + 3
		end
	end

	local avHash = msg.author and msg.author.avatar
	local userId = msg.author and msg.author.id
	if avHash and userId then
		local url = avatarUrl(userId, avHash)
		task.spawn(function()
			local asset = downloadImage(url)
			if asset ~= "" and avatar.Parent then avatar.Image = asset end
		end)
	elseif msg.author and msg.author.bot and myUser and myUser.avatar then
		local url = avatarUrl(myUser.id, myUser.avatar)
		task.spawn(function()
			local asset = downloadImage(url)
			if asset ~= "" and avatar.Parent then avatar.Image = asset end
		end)
	end

	local function openActionBar()
		if not gui.actionBar or not row.Parent then return end
		gui.state.selectedMessage = {
			id = msg.id,
			channelId = currentChannel and currentChannel.id,
			content = content,
			authorId = msg.author and msg.author.id,
		}
		gui.actionBar.Visible = true
		gui.actionBar.Position = UDim2.new(0.17, 48, 1, -38)
		gui.actionBar.BackgroundTransparency = 0.12
		gui.copyActionButton.Size = UDim2.new(1, -8, 0, 32)
		gui.copyActionButton.Position = UDim2.new(0, 4, 0, 4)
		gui.deleteActionButton.Size = UDim2.new(1, -8, 0, 32)
		gui.deleteActionButton.Position = UDim2.new(0, 4, 0, 40)
		gui.actionBar.Size = UDim2.new(gui.memberFrame.Visible and 0.65 or 0.83, 0, 0, 76)
		gui.actionBar.Position = UDim2.new(0.17, 48, 1, -38)
		gui.actionBar:TweenPosition(UDim2.new(0.17, 48, 1, -124), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.22, true)
	end

	local longPressConn, pressStart
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressStart = tick()
			longPressConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					if longPressConn then longPressConn:Disconnect() longPressConn = nil end
					pressStart = nil
				end
			end)
			task.spawn(function()
				task.wait(LONG_PRESS_TIME)
				if pressStart and (tick() - pressStart) >= LONG_PRESS_TIME - 0.05 then
					openActionBar()
				end
			end)
		end
	end)

	updateCanvas(gui.msgScroll, gui.msgLayout)

	if isNew then
		newMsgCount = newMsgCount + 1
		updateBadge(gui)
	end
end

local function rebuildChannels(gui, channels)
	for _, item in pairs(channelButtons) do
		if item.btn and item.btn.Parent then item.btn:Destroy() end
	end
	channelButtons = {}

	for _, ch in ipairs(channels) do
		if ch.type == 0 then
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -10, 0, 32)
			btn.Position = UDim2.new(0, 5, 0, 0)
			btn.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
			btn.Text = "# " .. (ch.name or "CHANNELS")
			btn.TextColor3 = Color3.fromRGB(185, 187, 190)
			btn.TextScaled = false
			btn.TextSize = 14
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Font = Enum.Font.Gotham
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.Active = true
			btn.AutoButtonColor = true
			btn.ZIndex = 2
			btn.Parent = gui.chScroll
			addCorner(btn, 4)
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 8)
			pad.Parent = btn
			local chCopy = ch
			btn.MouseButton1Click:Connect(function()
				channelUnread[tostring(chCopy.id)] = nil
				updateChannelUnreadBadge(chCopy.id)
				if selectChannel then selectChannel(chCopy) end
			end)
			channelButtons[tostring(ch.id)] = { btn = btn, ch = ch }
		end
	end
	updateCanvas(gui.chScroll, gui.chLayout)
	for id, _ in pairs(channelUnread) do
		updateChannelUnreadBadge(id)
	end
	if updateChannelHighlight then updateChannelHighlight() end
end

updateChannelHighlight = function()
	for id, item in pairs(channelButtons) do
		local btn = item.btn
		if btn and btn.Parent then
			if currentChannel and id == tostring(currentChannel.id) then
				btn.BackgroundColor3 = Color3.fromRGB(64, 68, 190)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
				btn.TextColor3 = Color3.fromRGB(185, 187, 190)
			end
		end
	end
end

local mentionLookup = {}

local function addMemberRow(gui, member)
	if member.user and member.user.id and member.user.username then
		mentionLookup[string.lower(member.user.username)] = tostring(member.user.id)
		if member.user.global_name then mentionLookup[string.lower(member.user.global_name)] = tostring(member.user.id) end
	end
	local row = Instance.new("Frame")
	row.Name = "MemberRow"
	row.Size = UDim2.new(1, -10, 0, 44)
	row.BackgroundColor3 = Color3.fromRGB(49, 51, 56)
	row.BackgroundTransparency = 0
	row.BorderSizePixel = 0
	row.Parent = gui.memScroll
	addCorner(row, 6)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = row

	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.new(0, 32, 0, 32)
	avatar.Position = UDim2.new(0, 0, 0, 6)
	avatar.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
	avatar.BorderSizePixel = 0
	avatar.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
	avatar.Parent = row
	addCorner(avatar, 16)

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, -40, 1, 0)
	name.Position = UDim2.new(0, 38, 0, 0)
	name.BackgroundTransparency = 1
	name.Text = "@" .. ((member.user and member.user.username) or "Unknown")
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.TextScaled = false
	name.TextSize = 14
	name.Font = Enum.Font.Gotham
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = row


	if member.user and member.user.avatar then
		local url = avatarUrl(member.user.id, member.user.avatar)
		task.spawn(function()
			local asset = downloadImage(url)
			if asset ~= "" and avatar.Parent then avatar.Image = asset end
		end)
	end

	updateCanvas(gui.memScroll, gui.memLayout)
end

local function clearMemberRows(gui)
	mentionLookup = {}
	for _, c in ipairs(gui.memScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	gui.memScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
end

local token = askToken()
if not token or token == "" then return end
BOT_TOKEN = token

gui = buildGUI()

gui.newBadge.MouseButton1Click:Connect(function()
	scrollToBottom(gui.msgScroll, gui.msgLayout)
	clearBadge(gui)
end)

local me = api("GET", "/users/@me")
if me then myUser = me end

local guilds = api("GET", "/users/@me/guilds")
if not guilds or #guilds == 0 then
	gui.serverBtn.Text = "No servers found"
	return
end

local currentGuild = nil
local currentChannels = {}

local function closeDropdown()
	gui.serverDropdown.Visible = false
end

local function rebuildServerList(gui, guilds)
	for _, c in ipairs(gui.serverScroll:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for _, item in ipairs(gui.serverRail:GetChildren()) do
		if item:IsA("ImageButton") then item:Destroy() end
	end
	for index, g in ipairs(guilds) do
		local railBtn = Instance.new("ImageButton")
		railBtn.Name = "GuildIcon_" .. tostring(g.id)
		railBtn.Size = UDim2.new(0, 36, 0, 36)
		railBtn.BackgroundColor3 = Color3.fromRGB(47, 49, 54)
		railBtn.BorderSizePixel = 0
		railBtn.Image = ""
		railBtn.LayoutOrder = index
		railBtn.Parent = gui.serverRail
		addCorner(railBtn, 10)
		if g.icon then
			task.spawn(function()
				local asset = downloadImage("https://cdn.discordapp.com/icons/" .. tostring(g.id) .. "/" .. tostring(g.icon) .. ".png?size=64")
				if asset ~= "" and railBtn.Parent then railBtn.Image = asset end
			end)
		end
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 32)
		btn.Position = UDim2.new(0, 5, 0, 0)
		btn.BackgroundColor3 = Color3.fromRGB(43, 45, 49)
		btn.Text = g.name or "Server"
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextScaled = false
		btn.TextSize = 14
		btn.Font = Enum.Font.Gotham
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Active = true
		btn.ZIndex = 42
		btn.Parent = gui.serverScroll
		addCorner(btn, 4)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 42)
		pad.Parent = btn
		local icon = Instance.new("ImageLabel")
		icon.Name = "ServerIcon"
		icon.Size = UDim2.new(0, 26, 0, 26)
		icon.Position = UDim2.new(0, 4, 0, 3)
		icon.BackgroundTransparency = 1
		icon.ScaleType = Enum.ScaleType.Crop
		icon.Parent = btn
		if g.icon then
			task.spawn(function()
				local asset = downloadImage("https://cdn.discordapp.com/icons/" .. tostring(g.id) .. "/" .. tostring(g.icon) .. ".png?size=64")
				if asset ~= "" and icon.Parent then icon.Image = asset end
			end)
		end
		addCorner(icon, 6)
		local gCopy = g
		railBtn.Activated:Connect(function()
			btn:Activate()
		end)
		btn.Activated:Connect(function()
			closeDropdown()
			currentGuild = gCopy
			gui.memLabel.Text = tostring(gCopy.name or "Server")
			gui.serverNameLabel.Text = tostring(gCopy.name or "Server")
			gui.serverBtn.Text = ""
			gui.serverIcon.Image = ""
			if gCopy.icon then
				task.spawn(function()
					local asset = downloadImage("https://cdn.discordapp.com/icons/" .. tostring(gCopy.id) .. "/" .. tostring(gCopy.icon) .. ".png?size=64")
					if asset ~= "" and gui.serverIcon.Parent then gui.serverIcon.Image = asset end
				end)
			end
			clearMemberRows(gui)
			local chs = api("GET", "/guilds/" .. gCopy.id .. "/channels")
			if chs then
				currentChannels = chs
				rebuildChannels(gui, chs)
			end
			local members = api("GET", "/guilds/" .. gCopy.id .. "/members?limit=100")
			for _, m in ipairs(members or {}) do
				addMemberRow(gui, m)
			end
			for _, ch in ipairs(currentChannels) do
				if ch.type == 0 then
					lastSwitchTime = 0
					selectChannel(ch)
					break
				end
			end
		end)
	end
	updateCanvas(gui.serverScroll, gui.serverLayout)
	gui.serverRail.CanvasSize = UDim2.new(0, 0, 0, gui.railLayout.AbsoluteContentSize.Y + 12)
end

gui.serverBtn.MouseButton1Click:Connect(function()
	gui.serverDropdown.Visible = false
end)

rebuildServerList(gui, guilds)

local guild = nil
if GUILD_ID ~= "" then
	for _, g in ipairs(guilds) do
		if tostring(g.id) == tostring(GUILD_ID) then guild = g break end
	end
end
guild = guild or guilds[1]
currentGuild = guild
gui.memLabel.Text = "MEMBERS  ·  " .. tostring(guild.name or "Server")
gui.serverBtn.Text = ""
gui.serverIcon.Image = ""
if guild.icon then
	task.spawn(function()
		local asset = downloadImage("https://cdn.discordapp.com/icons/" .. tostring(guild.id) .. "/" .. tostring(guild.icon) .. ".png?size=64")
		if asset ~= "" and gui.serverIcon.Parent then gui.serverIcon.Image = asset end
	end)
end

selectChannel = function(ch)
	if not ch then return end
	local now = tick()
	if now - lastSwitchTime < CHANNEL_SWITCH_COOLDOWN then return end
	lastSwitchTime = now

	currentChannel = ch
	gui.channelNameLabel.Text = "# " .. tostring(ch.name or "channel")
	gui.inputBox.PlaceholderText = "Send message to #" .. tostring(ch.name or "channel")
	channelUnread[tostring(ch.id)] = nil
	updateChannelUnreadBadge(ch.id)
	clearMessages(gui)
	local msgs = api("GET", "/channels/" .. ch.id .. "/messages?limit=50")
	if msgs then
		table.sort(msgs, function(a, b)
			return (a.timestamp or "") < (b.timestamp or "")
		end)
 		local seen = {}
		seenMessageIds[tostring(ch.id)] = seen
		for _, m in ipairs(msgs) do
			if m.id then seen[tostring(m.id)] = true end
			addMessage(gui, m, false)
		end
	end
	updateCanvas(gui.msgScroll, gui.msgLayout)
	scrollToBottom(gui.msgScroll, gui.msgLayout)
	updateChannelHighlight()
end

local function refreshChannels()
	if not currentGuild then return end
	local chs = api("GET", "/guilds/" .. currentGuild.id .. "/channels")
	if not chs then return end
	currentChannels = chs
	rebuildChannels(gui, chs)
end

local function refreshCurrentMessages()
	if not currentChannel then return end
	local oldY = gui.msgScroll.CanvasPosition.Y
	local maxY = math.max(0, gui.msgLayout.AbsoluteContentSize.Y - gui.msgScroll.AbsoluteWindowSize.Y)
	local wasBottom = oldY >= maxY - 40
	local channelKey = tostring(currentChannel.id)
	local seen = seenMessageIds[channelKey] or {}
	seenMessageIds[channelKey] = seen

	for _, c in ipairs(gui.msgScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	msgOrderCounter = 0
	newIndicators = {}
	local msgs = api("GET", "/channels/" .. currentChannel.id .. "/messages?limit=50")
	local newCount = 0
	if msgs then
		table.sort(msgs, function(a, b)
			return (a.timestamp or "") < (b.timestamp or "")
		end)
		for _, m in ipairs(msgs) do
			local id = m.id and tostring(m.id) or nil
			local isNew = id ~= nil and not seen[id] and not (m.author and myUser and tostring(m.author.id) == tostring(myUser.id))
			if id then seen[id] = true end
			if isNew then newCount = newCount + 1 end
			addMessage(gui, m, isNew)
		end
	end
	if newCount > 0 then
		if wasBottom and not gui.state.minimized then
			clearBadge(gui)
		else
			newMsgCount = newMsgCount + newCount
			updateBadge(gui)
		end
	end
 	updateCanvas(gui.msgScroll, gui.msgLayout)
	local query = gui.searchBox.Text:lower()
	if query ~= "" then
		for _, child in ipairs(gui.msgScroll:GetChildren()) do
			if child:IsA("Frame") and child.Name == "MessageRow" then
				local haystack = ""
				for _, label in ipairs(child:GetDescendants()) do
					if label:IsA("TextLabel") then haystack = haystack .. " " .. label.Text end
				end
				child.Visible = haystack:lower():find(query, 1, true) ~= nil
			end
		end
	end
	restoreScroll(gui.msgScroll, gui.msgLayout, oldY, wasBottom)
end

gui.refreshBtn.MouseButton1Click:Connect(function()
	gui.refreshBtn.Text = "Refreshing..."
	refreshChannels()
	refreshCurrentMessages()
	task.delay(0.8, function()
		if gui.refreshBtn.Parent then gui.refreshBtn.Text = "Refresh" end
	end)
end)

local chs0 = api("GET", "/guilds/" .. guild.id .. "/channels")
if chs0 then
	currentChannels = chs0
	rebuildChannels(gui, chs0)
end
local members0 = api("GET", "/guilds/" .. guild.id .. "/members?limit=100")
for _, m in ipairs(members0 or {}) do
	addMemberRow(gui, m)
end

local gatewayConnected = false
task.spawn(function()
	while gui.sg.Parent do
		task.wait(CHANNEL_REFRESH_INTERVAL)
		if not gatewayConnected then
			refreshChannels()
			refreshCurrentMessages()
		end
	end
end)

local function sendMessage()
	local text = gui.inputBox.Text
	if text == "" or not currentChannel then return end
	local outgoingText = text:gsub("@([%w_%.%-]+)", function(handle)
		local userId = mentionLookup[string.lower(handle)]
		return userId and ("<@" .. userId .. ">") or ("@" .. handle)
	end)
	local now = tick()
	if now - lastSendTime < SEND_COOLDOWN then return end
	lastSendTime = now

	api("POST", "/channels/" .. currentChannel.id .. "/messages", { content = outgoingText })
	gui.inputBox.Text = ""
	addMessage(gui, {
		author = {
			username = (myUser and myUser.username) or "Me",
			id = myUser and myUser.id,
			avatar = myUser and myUser.avatar,
			bot = true,
		},
		content = text,
		timestamp = os.date("!%Y-%m-%dT%H:%M:%S.000Z"),
	}, false)
	updateCanvas(gui.msgScroll, gui.msgLayout)
	scrollToBottom(gui.msgScroll, gui.msgLayout)
	clearBadge(gui)

	gui.sendBtn.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
	gui.sendBtn.Text = "Wait..."
	task.delay(SEND_COOLDOWN, function()
		if gui.sendBtn.Parent then
			gui.sendBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
			gui.sendBtn.Text = "Send"
		end
	end)
end

gui.sendBtn.MouseButton1Click:Connect(sendMessage)
gui.inputBox.FocusLost:Connect(function(enter)
	if enter then sendMessage() end
end)

-- ========== 7. WebSocket ==========
if ws_connect then
	task.spawn(function()
		local retryDelay = 2
		while gui.sg.Parent do
			local socket
			local connected = pcall(function()
				socket = ws_connect("wss://gateway.discord.gg/?v=10&encoding=json")
			end)
			if connected and socket then
				local active = true
				local seq = nil
				local heartbeatInterval = 41.25
				local heartbeatStarted = false
				local lastHeartbeatAck = tick()

				socket.OnMessage:Connect(function(raw)
					local ok, data = pcall(http.JSONDecode, http, raw)
					if not ok or type(data) ~= "table" then return end
					if type(data.s) == "number" then seq = data.s end
					if data.op == 11 then lastHeartbeatAck = tick() return end

					if data.op == 10 then -- HELLO
						heartbeatInterval = math.max(((data.d and data.d.heartbeat_interval) or 41250) / 1000, 1)
						if not heartbeatStarted then
							heartbeatStarted = true
							task.spawn(function()
								while active and gui.sg.Parent do
									task.wait(heartbeatInterval)
									if active then
										pcall(function()
											socket:Send(http:JSONEncode({ op = 1, d = seq }))
										end)
									end
								end
							end)
						end
						pcall(function()
							socket:Send(http:JSONEncode({
								op = 2,
								d = {
									token = BOT_TOKEN,
									intents = 33283,
									properties = { os = "windows", browser = "discord-client", device = "roblox" },
								},
							}))
						end)
					elseif data.op == 1 then -- server-requested heartbeat
						pcall(function() socket:Send(http:JSONEncode({ op = 1, d = seq })) end)
					elseif data.op == 0 then
						local evType = data.t
						local d = data.d
						if evType == "READY" or evType == "RESUMED" then
							gatewayConnected = true
						elseif evType == "MESSAGE_CREATE" then
							if not d then return end
						if d.author and myUser and tostring(d.author.id) == tostring(myUser.id) then return end
							local chId = tostring(d.channel_id)
						local seen = seenMessageIds[chId] or {}
						seenMessageIds[chId] = seen
						if d.id then
							local messageId = tostring(d.id)
							if seen[messageId] then return end
							seen[messageId] = true
						end
							if currentChannel and chId == tostring(currentChannel.id) then
								local maxY = math.max(0, gui.msgLayout.AbsoluteContentSize.Y - gui.msgScroll.AbsoluteWindowSize.Y)
								local atBottom = gui.msgScroll.CanvasPosition.Y >= maxY - 60
								addMessage(gui, d, true)
								updateCanvas(gui.msgScroll, gui.msgLayout)
								if atBottom and not gui.state.minimized then
									scrollToBottom(gui.msgScroll, gui.msgLayout)
									clearBadge(gui)
								end
							else
								channelUnread[chId] = (channelUnread[chId] or 0) + 1
								updateChannelUnreadBadge(chId)
							end
						elseif evType == "MESSAGE_UPDATE" then
							if d and currentChannel and tostring(d.channel_id) == tostring(currentChannel.id) then
								task.defer(refreshCurrentMessages)
							end
						elseif evType == "MESSAGE_DELETE" or evType == "MESSAGE_DELETE_BULK" then
							local chId = d and d.channel_id
							if chId and currentChannel and tostring(chId) == tostring(currentChannel.id) then
								local deleted = {}
								if evType == "MESSAGE_DELETE" and d.id then
									deleted[tostring(d.id)] = true
								elseif type(d.ids) == "table" then
									for _, id in ipairs(d.ids) do deleted[tostring(id)] = true end
								end
								for _, child in ipairs(gui.msgScroll:GetChildren()) do
									if child:IsA("Frame") and child.Name == "MessageRow" then
										local rowId = child:GetAttribute("MessageId")
										if rowId and deleted[tostring(rowId)] then child:Destroy() end
									end
								end
								updateCanvas(gui.msgScroll, gui.msgLayout)
								for id in pairs(deleted) do
									if seenMessageIds[chId] then seenMessageIds[chId][id] = nil end
								end
							end
						elseif evType == "CHANNEL_CREATE" or evType == "CHANNEL_UPDATE" or evType == "CHANNEL_DELETE" then
							task.defer(refreshChannels)
						elseif evType == "GUILD_MEMBER_ADD" or evType == "GUILD_MEMBER_REMOVE" then
							if currentGuild and d and tostring(d.guild_id) == tostring(currentGuild.id) then
								task.defer(function()
									clearMemberRows(gui)
									local latest = api("GET", "/guilds/" .. currentGuild.id .. "/members?limit=100")
									for _, member in ipairs(latest or {}) do addMemberRow(gui, member) end
								end)
							end
						end
					elseif data.op == 7 or data.op == 9 then -- reconnect / invalid session
						gatewayConnected = false
						active = false
						pcall(function() socket:Close() end)
					end
				end)

				socket.OnClose:Connect(function() active = false gatewayConnected = false end)
				retryDelay = 2
				while active and gui.sg.Parent do task.wait(0.5) end
				pcall(function() socket:Close() end)
			end
			task.wait(retryDelay)
			retryDelay = math.min(retryDelay * 2, 30)
		end
	end)
end

for _, ch in ipairs(currentChannels) do
	if ch.type == 0 then
		selectChannel(ch)
		break
	end
end
