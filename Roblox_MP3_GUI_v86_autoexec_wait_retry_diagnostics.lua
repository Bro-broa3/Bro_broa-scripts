-- Roblox MP3 Player GUI - v81 blue welcome gradients, clear Debug and saved Console exports, v78 mute restore
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local LogService = game:GetService("LogService")

-- Parent every interface to the executor's hidden GUI container when available.
-- CoreGui is retained only as a compatibility fallback for executors without gethui().
local function getExecutorGuiParent()
    local ok, hidden = pcall(function()
        if type(gethui) == "function" then return gethui() end
        if type(get_hidden_gui) == "function" then return get_hidden_gui() end
        return nil
    end)
    if ok and typeof(hidden) == "Instance" then return hidden end
    return CoreGui
end
local GUI_PARENT = getExecutorGuiParent()

-- Each execution supersedes older copies. Older asynchronous downloads/restores
-- must not create another Sound or rebuild a second GUI after a newer run starts.
local sharedExecutionEnv = _G
pcall(function()
    if type(getgenv) == "function" then
        local env = getgenv()
        if type(env) == "table" then sharedExecutionEnv = env end
    end
end)
local EXECUTION_TOKEN_KEY = "__BRO_MP3_PLAYER_EXECUTION_TOKEN"
-- Queued teleport callbacks capture this generation. Closing the GUI increments it,
-- permanently invalidating every callback that was queued before the close.
local AUTOEXEC_CANCEL_GENERATION_KEY = "__BRO_MP3_PLAYER_AUTOEXEC_CANCEL_GENERATION"
local autoExecCancelGeneration = tonumber(sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]) or 0
local executionToken = (tonumber(sharedExecutionEnv[EXECUTION_TOKEN_KEY]) or 0) + 1
sharedExecutionEnv[EXECUTION_TOKEN_KEY] = executionToken
local function isCurrentExecution()
    return tonumber(sharedExecutionEnv[EXECUTION_TOKEN_KEY]) == executionToken
end
pcall(function()
    local oldAutoHideConnection=sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION
    if oldAutoHideConnection then oldAutoHideConnection:Disconnect() end
    sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION=nil
end)

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- ========== FOLDER STRUCTURE ==========
local MUSIC_FOLDER = "MusicPlayerData"
local CACHE_FOLDER = MUSIC_FOLDER .. "/Cache"
local IMAGES_FOLDER = MUSIC_FOLDER .. "/Images"
local WELCOME_SEEN_FILE = MUSIC_FOLDER .. "/welcome_seen.txt"
local showFirstRunWelcome

pcall(function() if makefolder then makefolder(MUSIC_FOLDER) end end)
pcall(function() if makefolder then makefolder(CACHE_FOLDER) end end)
pcall(function() if makefolder then makefolder(IMAGES_FOLDER) end end)

-- Error/warning diagnostics are written only when a problem is detected.
-- Folder: Music_Player_Debug | Log: Debug.txt
local DEBUG_FOLDER = "Music_Player_Debug"
local DEBUG_FILE = DEBUG_FOLDER .. "/Debug.txt"
local debugStorageCreated = false
pcall(function()
    local folderExists = type(isfolder) == "function" and isfolder(DEBUG_FOLDER)
    if not folderExists and type(makefolder) == "function" then
        makefolder(DEBUG_FOLDER)
        debugStorageCreated = true
    end
    local fileExists = type(isfile) == "function" and isfile(DEBUG_FILE)
    if not fileExists and type(writefile) == "function" then
        writefile(DEBUG_FILE, "")
        debugStorageCreated = true
    end
end)
local function writeMusicPlayerDebug(message, messageType)
    pcall(function()
        if type(makefolder) == "function" and (not isfolder or not isfolder(DEBUG_FOLDER)) then
            makefolder(DEBUG_FOLDER)
        end
        local line = os.date("[%Y-%m-%d %H:%M:%S]") .. " [" .. tostring(messageType or "ERROR") .. "] " .. tostring(message) .. "\n"
        if type(appendfile) == "function" then
            appendfile(DEBUG_FILE, line)
        elseif type(writefile) == "function" then
            local previous = ""
            if type(isfile) == "function" and isfile(DEBUG_FILE) and type(readfile) == "function" then
                previous = readfile(DEBUG_FILE) or ""
            end
            writefile(DEBUG_FILE, previous .. line)
        end
    end)
end
local debugLogConnection
pcall(function()
    local previousDebugConnection=sharedExecutionEnv.__BRO_MP3_DEBUG_LOG_CONNECTION
    if previousDebugConnection then pcall(function() previousDebugConnection:Disconnect() end) end
    debugLogConnection = LogService.MessageOut:Connect(function(message, messageType)
        -- MessageOut is global to the whole game. Only collect messages explicitly
        -- tagged by this player; initialization failures are logged directly below.
        local messageText = tostring(message)
        if not string.find(messageText, "[MusicPlayer]", 1, true) then return end
        if messageType == Enum.MessageType.MessageError then
            writeMusicPlayerDebug(messageText, "ERROR")
        elseif messageType == Enum.MessageType.MessageWarning then
            writeMusicPlayerDebug(messageText, "WARNING")
        end
    end)
    sharedExecutionEnv.__BRO_MP3_DEBUG_LOG_CONNECTION=debugLogConnection
end)

-- Lightweight startup overlay: stays visible while saved translation data is loaded
-- and the initial GUI translation pass completes.
local loadingGui, loadingStatusLabel, loadingBarFill
local function addBlueCornerGlows(parent, baseZIndex)
    -- Four soft edge gradients. Keep the v78 blue palette and do not animate
    -- Offset: moving the gradient exposed a visible travelling seam/line.
    local edgeSpecs = {
        {name="TopBlueGradient", position=UDim2.fromScale(0, 0), size=UDim2.new(1, 0, 0, 190), rotation=90},
        {name="BottomBlueGradient", position=UDim2.new(0, 0, 1, -190), size=UDim2.new(1, 0, 0, 190), rotation=270},
        {name="LeftBlueGradient", position=UDim2.fromScale(0, 0), size=UDim2.new(0, 190, 1, 0), rotation=0},
        {name="RightBlueGradient", position=UDim2.new(1, -190, 0, 0), size=UDim2.new(0, 190, 1, 0), rotation=180},
    }

    for _, info in ipairs(edgeSpecs) do
        local edge = Instance.new("Frame")
        edge.Name = info.name
        edge.Position = info.position
        edge.Size = info.size
        edge.BackgroundColor3 = Color3.fromRGB(35, 105, 255)
        edge.BackgroundTransparency = 0
        edge.BorderSizePixel = 0
        edge.ZIndex = baseZIndex or 1
        edge.Parent = parent

        local gradient = Instance.new("UIGradient")
        gradient.Rotation = info.rotation
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 105, 255)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(35, 155, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(105, 190, 255)),
        })
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.48),
            NumberSequenceKeypoint.new(0.18, 0.62),
            NumberSequenceKeypoint.new(0.48, 0.84),
            NumberSequenceKeypoint.new(0.78, 0.96),
            NumberSequenceKeypoint.new(1, 1),
        })
        gradient.Parent = edge
    end
end

local function setLoadingStatus(message, progress)
    pcall(function()
        if loadingStatusLabel then loadingStatusLabel.Text = tostring(message or "Loading...") end
        if loadingBarFill and progress ~= nil then
            TweenService:Create(loadingBarFill, TweenInfo.new(0.18), {Size = UDim2.new(math.clamp(progress, 0, 1), 0, 1, 0)}):Play()
        end
    end)
end
pcall(function()
    local old = GUI_PARENT:FindFirstChild("MusicPlayerLoadingGui")
    if old then old:Destroy() end
    loadingGui = Instance.new("ScreenGui")
    loadingGui.Name = "MusicPlayerLoadingGui"
    loadingGui.IgnoreGuiInset = true
    loadingGui.ResetOnSpawn = false
    loadingGui.DisplayOrder = 100000
    loadingGui.Parent = GUI_PARENT
    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    -- Original semi-black loading backdrop: black, but not an opaque blackout.
    -- The blue corner glow is only created by the welcome screen after loading.
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 0.28
    backdrop.BorderSizePixel = 0
    backdrop.Parent = loadingGui
    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.new(0, 300, 0, 112)
    card.BackgroundColor3 = Color3.fromRGB(28, 31, 42)
    card.BorderSizePixel = 0
    card.ZIndex = 5
    card.Parent = backdrop
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
    local loadingOutline = Instance.new("UIStroke")
    loadingOutline.Thickness = 3
    loadingOutline.Color = Color3.fromRGB(80, 80, 80)
    loadingOutline.Parent = card
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 16, 0, 12)
    title.Size = UDim2.new(1, -32, 0, 25)
    title.Font = Enum.Font.GothamBold
    title.Text = "Music Player"
    title.TextColor3 = Color3.fromRGB(245, 247, 255)
    title.TextSize = 17
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 6
    title.Parent = card
    loadingStatusLabel = Instance.new("TextLabel")
    loadingStatusLabel.BackgroundTransparency = 1
    loadingStatusLabel.Position = UDim2.new(0, 16, 0, 42)
    loadingStatusLabel.Size = UDim2.new(1, -32, 0, 20)
    loadingStatusLabel.Font = Enum.Font.Gotham
    loadingStatusLabel.Text = "Preparing player..."
    loadingStatusLabel.TextColor3 = Color3.fromRGB(190, 198, 215)
    loadingStatusLabel.TextSize = 12
    loadingStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    loadingStatusLabel.ZIndex = 6
    loadingStatusLabel.Parent = card
    local bar = Instance.new("Frame")
    bar.Position = UDim2.new(0, 16, 0, 78)
    bar.Size = UDim2.new(1, -32, 0, 8)
    bar.BackgroundColor3 = Color3.fromRGB(55, 60, 76)
    bar.BorderSizePixel = 0
    bar.ClipsDescendants = true
    bar.ZIndex = 6
    bar.Parent = card
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    loadingBarFill = Instance.new("Frame")
    loadingBarFill.Size = UDim2.new(0.08, 0, 1, 0)
    loadingBarFill.BackgroundColor3 = Color3.fromRGB(90, 155, 255)
    loadingBarFill.BorderSizePixel = 0
    loadingBarFill.ZIndex = 7
    loadingBarFill.Parent = bar
    Instance.new("UICorner", loadingBarFill).CornerRadius = UDim.new(1, 0)
end)
local function finishLoadingGui()
    setLoadingStatus("Ready", 1)
    task.delay(0.25, function()
        -- First run: replace the player GUI with the welcome screen. Later runs
        -- retain the normal saved-layout restore behavior.
        local welcomeShown = false
        pcall(function()
            if showFirstRunWelcome then welcomeShown = showFirstRunWelcome() == true end
        end)
        if not welcomeShown then
            pcall(function()
                local anyVisible = false
                for _, gui in pairs({S.ScreenGui, S.MiniScreenGui, S.ExtraMiniScreenGui, S.YouTubeScreenGui}) do
                    if gui and gui.Parent and gui.Enabled then anyVisible = true end
                end
                if not anyVisible and not S.isGuiHidden and S.ScreenGui and S.ScreenGui.Parent then S.ScreenGui.Enabled = true end
            end)
        end
        pcall(function() if loadingGui then loadingGui:Destroy() end end)
        loadingGui = nil
    end)
end

local HISTORY_FILE = MUSIC_FOLDER .. "/mp3_history.json"
local CACHE_FILE = MUSIC_FOLDER .. "/mp3_cache.json"
local SETTINGS_FILE = MUSIC_FOLDER .. "/mp3_settings.json"
local KEY_FILE = MUSIC_FOLDER .. "/mp3_key.txt"
local IMAGE_CACHE_FILE = MUSIC_FOLDER .. "/image_cache.json"
local TOTAL_RUNTIME_FILE = MUSIC_FOLDER .. "/total_runtime.json"
local TIME_REWARDS_FILE = MUSIC_FOLDER .. "/time_rewards.json"
local PLAYLIST_DATA_FILE = MUSIC_FOLDER .. "/user_playlist.json"
local PLAYLIST_ORDER_FILE = MUSIC_FOLDER .. "/playlist_order.json"
local STATS_FILE = MUSIC_FOLDER .. "/music_stats.json"
local PLAYBACK_STATE_FILE = MUSIC_FOLDER .. "/last_playback.json"
local GUI_STATE_FILE = MUSIC_FOLDER .. "/last_gui_mode.json"
local TRANSLATION_CACHE_FILE = MUSIC_FOLDER .. "/translation_cache.json"
-- A file-backed generation survives teleport/executor environment resets, so X
-- can invalidate callbacks queued by earlier executions as well as this one.
local AUTOEXEC_CANCEL_FILE = MUSIC_FOLDER .. "/autoexec_cancel_generation.txt"
pcall(function()
    if type(readfile)=="function" and type(isfile)=="function" and isfile(AUTOEXEC_CANCEL_FILE) then
        local stored=tonumber(readfile(AUTOEXEC_CANCEL_FILE))
        if stored and stored>autoExecCancelGeneration then autoExecCancelGeneration=stored end
    end
    -- Advance the generation on every fresh script load. This invalidates any
    -- stale teleport callback left behind by an earlier script version (for
    -- example, a callback still pointing at the old 7.0 URL).
    autoExecCancelGeneration=autoExecCancelGeneration+1
    sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]=autoExecCancelGeneration
    pcall(function()
        if type(writefile)=="function" then
            writefile(AUTOEXEC_CANCEL_FILE,tostring(autoExecCancelGeneration))
        end
    end)
end)
local AUTO_EXECUTE_SCRIPT_URL = "https://raw.githubusercontent.com/Bro-broa3/Bro_bro-scripts/refs/heads/main/GitHub%20mp3%20music%20player%207.1"
local AUTO_EXECUTE_SCRIPT_FALLBACK_URL = "https://github.com/Bro-broa3/Bro_bro-scripts/raw/refs/heads/main/GitHub%20mp3%20music%20player%207.1"

-- Read the previous run snapshot before cleaning up its Sound instance.
local previousPlaybackState = nil
pcall(function()
    if readfile and isfile and isfile(PLAYBACK_STATE_FILE) then
        local decoded = HttpService:JSONDecode(readfile(PLAYBACK_STATE_FILE))
        if type(decoded) == "table" and type(decoded.url) == "string" and decoded.url ~= "" then
            previousPlaybackState = decoded
        end
    end
end)
local previousGuiMode = nil
local previousHiddenReturnMode = nil
pcall(function()
    if readfile and isfile and isfile(GUI_STATE_FILE) then
        local decoded = HttpService:JSONDecode(readfile(GUI_STATE_FILE))
        if type(decoded) == "table" then
            if type(decoded.mode) == "string" then previousGuiMode = decoded.mode end
            if type(decoded.hiddenReturnMode) == "string" then previousHiddenReturnMode = decoded.hiddenReturnMode end
        end
    end
end)
if previousPlaybackState and type(previousPlaybackState.hiddenReturnMode) == "string" then
    previousHiddenReturnMode = previousPlaybackState.hiddenReturnMode
end
if previousPlaybackState and type(previousPlaybackState.guiMode) == "string" then
    previousGuiMode = previousPlaybackState.guiMode
end
-- v22 removes Floating Bar Mode; migrate any old saved Floating Bar layout to Main.
if previousGuiMode == "floatingBar" then previousGuiMode = "main" end
if previousPlaybackState and previousPlaybackState.guiMode == "floatingBar" then previousPlaybackState.guiMode = "main" end

-- ========== CUSTOM NOTIFICATION SYSTEM ==========
local notificationGui = nil
local activeNotification = nil
local notificationToken = 0
local function showNotification(title, message, duration)
    duration = math.max(1, tonumber(duration) or 5)
    print("[MusicPlayer] " .. tostring(title) .. ": " .. tostring(message))
    pcall(function()
        if not notificationGui or not notificationGui.Parent then
            notificationGui = Instance.new("ScreenGui")
            notificationGui.Name = "MusicPlayerNotifications"
            notificationGui.ResetOnSpawn = false
            notificationGui.IgnoreGuiInset = true
            notificationGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            notificationGui.Parent = GUI_PARENT
        end
        if activeNotification and activeNotification.Parent then activeNotification:Destroy() end
        notificationToken = notificationToken + 1
        local myToken = notificationToken
        local card = Instance.new("Frame")
        card.Name = "NotificationCard"
        card.AnchorPoint = Vector2.new(1, 0)
        card.Position = UDim2.new(1, 330, 0, 18)
        card.Size = UDim2.new(0, 310, 0, 82)
        card.BackgroundColor3 = Color3.fromRGB(31, 33, 43)
        card.BorderSizePixel = 0
        card.Active = true
        card.ClipsDescendants = true
        card.Parent = notificationGui
        activeNotification = card
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
        local stroke = Instance.new("UIStroke", card)
        stroke.Color = Color3.fromRGB(90, 120, 170)
        stroke.Transparency = 0.25
        local heading = Instance.new("TextLabel")
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.new(0, 12, 0, 7)
        heading.Size = UDim2.new(1, -48, 0, 20)
        heading.Font = Enum.Font.GothamBold
        heading.TextSize = 13
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.TextColor3 = Color3.fromRGB(245, 245, 255)
        heading.Text = tostring(title or "Music Player")
        heading.Parent = card
        local body = Instance.new("TextLabel")
        body.BackgroundTransparency = 1
        body.Position = UDim2.new(0, 12, 0, 29)
        body.Size = UDim2.new(1, -24, 0, 35)
        body.Font = Enum.Font.Gotham
        body.TextSize = 11
        body.TextWrapped = true
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextYAlignment = Enum.TextYAlignment.Top
        body.TextColor3 = Color3.fromRGB(205, 208, 220)
        body.Text = tostring(message or "")
        body.Parent = card
        local close = Instance.new("TextButton")
        close.BackgroundTransparency = 1
        close.Position = UDim2.new(1, -31, 0, 5)
        close.Size = UDim2.new(0, 25, 0, 25)
        close.Font = Enum.Font.GothamBold
        close.TextSize = 17
        close.TextColor3 = Color3.fromRGB(190, 195, 210)
        close.Text = "×"
        close.Parent = card
        local track = Instance.new("Frame")
        track.BorderSizePixel = 0
        track.BackgroundColor3 = Color3.fromRGB(65, 68, 82)
        track.Position = UDim2.new(0, 12, 1, -11)
        track.Size = UDim2.new(1, -24, 0, 4)
        track.Parent = card
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame")
        fill.BorderSizePixel = 0
        fill.BackgroundColor3 = Color3.fromRGB(105, 165, 255)
        fill.Size = UDim2.new(1, 0, 1, 0)
        fill.Parent = track
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local function closeCard()
            if myToken ~= notificationToken or not card.Parent then return end
            notificationToken = notificationToken + 1
            TweenService:Create(card, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(1, 330, 0, 18), BackgroundTransparency = 1}):Play()
            task.delay(0.2, function() if card and card.Parent then card:Destroy() end end)
            if activeNotification == card then activeNotification = nil end
        end
        close.MouseButton1Click:Connect(closeCard)
        card.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then closeCard() end
        end)
        TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(1, -14, 0, 18)}):Play()
        TweenService:Create(fill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)}):Play()
        task.delay(duration, closeCard)
    end)
end

-- ========== STOP OLD MUSIC & CLEANUP ==========
-- If a newer copy was executed while this one was still starting, this stale
-- copy must exit before it can capture/destroy the newer copy's active Sound/GUI.
if not isCurrentExecution() then
    pcall(function() if loadingGui then loadingGui:Destroy() end end)
    return
end
-- A queued Auto Execute launch can race another queued launch. The executor-level
-- guard above prevents the common case; this short wait also lets a just-created
-- GUI become visible before this run starts replacing it.
pcall(function()
    local startedAt = os.clock()
    while os.clock() - startedAt < 0.35 do
        local existing = GUI_PARENT:FindFirstChild("MusicPlayerGUI")
            or GUI_PARENT:FindFirstChild("MusicPlayerMiniGUI")
            or GUI_PARENT:FindFirstChild("MusicPlayerExtraMini")
            or GUI_PARENT:FindFirstChild("MusicPlayerYouTubeMode")
        if existing then break end
        task.wait(0.05)
    end
end)
-- Capture the currently running instance before replacing its GUI/Sound. This closes
-- the gap where a fast re-execute happened between periodic JSON writes.
pcall(function()
    if not isCurrentExecution() then return end
    local liveSound = nil
    for _,container in ipairs({workspace, SoundService}) do
        for _,obj in ipairs(container:GetDescendants()) do
            if obj:IsA("Sound") and obj.Name=="MusicPlayerSound" then
                liveSound=obj
                break
            end
        end
        if liveSound then break end
    end
    local liveMode = previousGuiMode or (previousPlaybackState and previousPlaybackState.guiMode) or "main"
    local oldExtra = GUI_PARENT:FindFirstChild("MusicPlayerExtraMini")
    local oldYouTube = GUI_PARENT:FindFirstChild("MusicPlayerYouTubeMode")
    local oldFloating = GUI_PARENT:FindFirstChild("MusicPlayerFloatingBar")
    local oldMini = GUI_PARENT:FindFirstChild("MusicPlayerMiniGUI")
    local oldMain = GUI_PARENT:FindFirstChild("MusicPlayerGUI")
    local foundOldPlayerGui = oldExtra ~= nil or oldFloating ~= nil or oldMini ~= nil or oldMain ~= nil or oldYouTube ~= nil
    -- The currently enabled ScreenGui is the source of truth. Sound attributes can
    -- be stale if the previous script was re-executed between save cycles.
    if oldFloating and oldFloating:IsA("ScreenGui") and oldFloating.Enabled then
        liveMode = "main"
    end
    if oldYouTube and oldYouTube:IsA("ScreenGui") and oldYouTube.Enabled then
        liveMode = "youtube"
    elseif oldExtra and oldExtra:IsA("ScreenGui") and oldExtra.Enabled then
        liveMode = "extraMini"
    elseif oldMini and oldMini:IsA("ScreenGui") and oldMini.Enabled then
        liveMode = "mini"
    elseif oldMain and oldMain:IsA("ScreenGui") and oldMain.Enabled then
        liveMode = "main"
    end
    local hideGui = GUI_PARENT:FindFirstChild("MusicPlayerShowGui")
    local showButton = hideGui and hideGui:FindFirstChild("MusicPlayerShowBtn", true)
    if showButton and showButton.Visible then liveMode = "hidden" end
    if liveSound then
        previousPlaybackState = previousPlaybackState or {}
        local function liveAttribute(name, fallback)
            local value
            pcall(function() value = liveSound:GetAttribute(name) end)
            if value ~= nil then return value end
            return fallback
        end
        -- Attributes are written onto the live Sound every save cycle, so a new
        -- execution can recover the exact prior script state even after its locals vanish.
        previousPlaybackState.url = tostring(liveAttribute("MP3_URL", previousPlaybackState.url or ""))
        previousPlaybackState.fileName = tostring(liveAttribute("MP3_FileName", previousPlaybackState.fileName or "audio.mp3"))
        local livePosition = tonumber(liveSound.TimePosition)
        local attributePosition = tonumber(liveAttribute("MP3_SavedPosition", nil))
        if livePosition and livePosition > 0 then
            previousPlaybackState.timePosition = livePosition
        else
            previousPlaybackState.timePosition = math.max(0, attributePosition or livePosition or tonumber(previousPlaybackState.timePosition) or 0)
        end
        local savedPaused = liveAttribute("MP3_IsPaused", previousPlaybackState.isPaused == true) == true
        local savedPlaying = liveAttribute("MP3_IsPlaying", previousPlaybackState.isPlaying == true) == true
        local actualPlaying = liveAttribute("MP3_ActualIsPlaying", liveSound.IsPlaying == true) == true
        local actuallyRunning = liveSound.IsPlaying == true or actualPlaying or savedPlaying
        previousPlaybackState.isPaused = savedPaused and not actuallyRunning
        -- The live Sound state wins over stale Lua flags. A stale pause bit cannot
        -- turn an actively-playing Sound into a paused restore snapshot.
        previousPlaybackState.isPlaying = not previousPlaybackState.isPaused and (actuallyRunning or previousPlaybackState.isPlaying == true)
        previousPlaybackState.volume = tonumber(liveAttribute("MP3_Volume", liveSound.Volume)) or previousPlaybackState.volume or 1
        previousPlaybackState.speed = tonumber(liveAttribute("MP3_BaseSpeed", previousPlaybackState.speed)) or tonumber(previousPlaybackState.speed) or 1
        previousPlaybackState.soundEffect = tostring(liveAttribute("MP3_SoundEffect", previousPlaybackState.soundEffect or "Default"))
        previousPlaybackState.loopState = tonumber(liveAttribute("MP3_LoopState", previousPlaybackState.loopState)) or previousPlaybackState.loopState or 1
        previousPlaybackState.playlistIndex = tonumber(liveAttribute("MP3_PlaylistIndex", previousPlaybackState.playlistIndex)) or previousPlaybackState.playlistIndex or 0
        previousPlaybackState.guiMode = liveMode
        if liveMode == "hidden" then
            previousPlaybackState.hiddenReturnMode = previousHiddenReturnMode or previousPlaybackState.hiddenReturnMode or "main"
        end
        previousGuiMode = liveMode
        previousPlaybackState.capturedAt = os.time()
        if writefile then
            writefile(PLAYBACK_STATE_FILE, HttpService:JSONEncode(previousPlaybackState))
            writefile(GUI_STATE_FILE, HttpService:JSONEncode({mode=liveMode, hiddenReturnMode=previousPlaybackState.hiddenReturnMode, savedAt=os.time()}))
        end
    elseif previousPlaybackState or foundOldPlayerGui then
        previousPlaybackState = previousPlaybackState or {}
        previousPlaybackState.guiMode = liveMode
        if liveMode == "hidden" then
            previousPlaybackState.hiddenReturnMode = previousHiddenReturnMode or previousPlaybackState.hiddenReturnMode or "main"
        end
        previousGuiMode = liveMode
        if writefile then
            writefile(PLAYBACK_STATE_FILE, HttpService:JSONEncode(previousPlaybackState))
            writefile(GUI_STATE_FILE, HttpService:JSONEncode({mode=liveMode, hiddenReturnMode=previousPlaybackState.hiddenReturnMode, savedAt=os.time()}))
        end
    end
end)

if not isCurrentExecution() then
    pcall(function() if loadingGui then loadingGui:Destroy() end end)
    return
end
pcall(function() local oldGui = GUI_PARENT:FindFirstChild("MusicPlayerGUI"); if oldGui then oldGui:Destroy() end end)
pcall(function() local oldMini = GUI_PARENT:FindFirstChild("MusicPlayerMiniGUI"); if oldMini then oldMini:Destroy() end end)
pcall(function() local oldExtra = GUI_PARENT:FindFirstChild("MusicPlayerExtraMini"); if oldExtra then oldExtra:Destroy() end end)
pcall(function() local oldYouTube = GUI_PARENT:FindFirstChild("MusicPlayerYouTubeMode"); if oldYouTube then oldYouTube:Destroy() end end)
pcall(function() local oldFloating = GUI_PARENT:FindFirstChild("MusicPlayerFloatingBar"); if oldFloating then oldFloating:Destroy() end end)
pcall(function() local oldHide = GUI_PARENT:FindFirstChild("MusicPlayerHideBtn"); if oldHide then oldHide:Destroy() end end)
pcall(function() local oldShow = GUI_PARENT:FindFirstChild("MusicPlayerShowGui"); if oldShow then oldShow:Destroy() end end)
pcall(function() local oldNotifications = GUI_PARENT:FindFirstChild("MusicPlayerNotifications"); if oldNotifications then oldNotifications:Destroy() end end)
pcall(function()
    for _,container in ipairs({workspace, SoundService}) do
        for _,obj in ipairs(container:GetDescendants()) do
            if obj:IsA("Sound") and obj.Name=="MusicPlayerSound" then obj:Stop(); obj:Destroy() end
        end
    end
end)

-- ========== TEXTBOX SCROLLING HELPER ==========
local function createScrollableTextBox(parent, size, position, placeholder)
    local container = Instance.new("Frame")
    container.Size = size
    container.Position = position
    container.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    container.BorderSizePixel = 0
    container.ClipsDescendants = true
    container.Parent = parent
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 4)

    local scrollFrame = Instance.new("ScrollingFrame")
    scrollFrame.Size = UDim2.new(1, 0, 1, 0)
    scrollFrame.BackgroundTransparency = 1
    scrollFrame.BorderSizePixel = 0
    scrollFrame.ScrollBarThickness = 5
    scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(150, 150, 160)
    scrollFrame.VerticalScrollBarInset = Enum.ScrollBarInset.None
    scrollFrame.HorizontalScrollBarInset = Enum.ScrollBarInset.Always
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollFrame.ElasticBehavior = Enum.ElasticBehavior.Never
    scrollFrame.ScrollingDirection = Enum.ScrollingDirection.X
    scrollFrame.Parent = container

    local textBox = Instance.new("TextBox")
    textBox.Size = UDim2.new(1, 0, 1, 0)
    textBox.Position = UDim2.new(0, 5, 0, 0)
    textBox.BackgroundTransparency = 1
    textBox.Text = ""
    textBox.PlaceholderText = placeholder or ""
    textBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
    textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    textBox.Font = Enum.Font.Gotham
    textBox.TextSize = 10
    textBox.ClearTextOnFocus = false
    textBox.TextXAlignment = Enum.TextXAlignment.Left
    textBox.TextWrapped = false
    textBox.Parent = scrollFrame

    local function updateScrollingFrame()
        local textWidth = textBox.TextBounds.X
        local frameWidth = scrollFrame.AbsoluteSize.X
        
        if textWidth > frameWidth - 10 then
            scrollFrame.CanvasSize = UDim2.new(0, textWidth + 20, 0, 0)
        else
            scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
        end
    end

    textBox:GetPropertyChangedSignal("Text"):Connect(updateScrollingFrame)
    textBox:GetPropertyChangedSignal("TextBounds"):Connect(updateScrollingFrame)
    scrollFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScrollingFrame)

    return container, textBox
end

-- ========== AUTO TRANSLATE SYSTEM ==========

local function detectUserLanguage()
    local locale = "en"
    pcall(function()
        local localizationService = game:GetService("LocalizationService")
        if localizationService and localizationService.RobloxLocaleId then
            local fullLocale = localizationService.RobloxLocaleId:lower()
            locale = fullLocale:match("^(%w+)") or "en"
        end
    end)
    return locale
end

local function translateText(text, targetLang)
    if not text or text == "" then return text end
    if targetLang == "en" then return text end

    local cacheKey = text .. "|" .. targetLang
    if S.translationCache[cacheKey] then
        return S.translationCache[cacheKey]
    end

    -- Never wait for a remote translation request during GUI creation. Return the
    -- original text immediately and fetch/cache the translation in a background task.
    S.translationRequests = S.translationRequests or {}
    if not S.translationRequests[cacheKey] then
        S.translationRequests[cacheKey] = true
        local translationRequestFinished = false
        task.delay(12, function()
            if not translationRequestFinished and S.autoTranslateEnabled and not S.translationFailureNotified then
                S.translationFailureNotified = true
                showNotification("Auto Translate", "Translation service is taking too long or is offline. Original text will remain visible.", 4)
            end
        end)
        task.spawn(function()
            local translated = nil
            local ok = pcall(function()
                local url = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=" .. targetLang .. "&dt=t&q=" .. HttpService:UrlEncode(text)
                local response = game:HttpGet(url)
                local decoded = HttpService:JSONDecode(response)
                if decoded and decoded[1] and decoded[1][1] and decoded[1][1][1] then
                    translated = tostring(decoded[1][1][1])
                end
            end)
            translationRequestFinished = true
            S.translationRequests[cacheKey] = nil
            if not ok or not translated or translated == "" then
                if S.autoTranslateEnabled and not S.translationFailureNotified then
                    S.translationFailureNotified = true
                    task.defer(function()
                        if showNotification then
                            showNotification("Auto Translate", "Translation service is unavailable. Showing original text until it recovers.", 4)
                        end
                    end)
                end
                return
            end
            S.translationFailureNotified = false

            S.translationCache[cacheKey] = translated
            pcall(function()
                if type(writefile) == "function" then
                    writefile(TRANSLATION_CACHE_FILE, HttpService:JSONEncode(S.translationCache))
                end
            end)
            -- Refresh matching labels when the background result arrives, but only
            -- if the user has not changed language/text or disabled translation.
            if S.autoTranslateEnabled and S.userLanguage == targetLang then
                for _, item in ipairs(S.translatableElements or {}) do
                    if item.element and item.element.Parent and item.original == text then
                        pcall(function() item.element.Text = translated end)
                    end
                end
            end
        end)
    end
    return text
end

local function registerForTranslation(guiElement, originalText)
    if not guiElement or not originalText or originalText=="Button" or originalText=="TextButton" then return end
    S.translatableElements = S.translatableElements or {}
    for _, item in ipairs(S.translatableElements) do
        if item.element == guiElement then item.original = originalText; return end
    end
    table.insert(S.translatableElements, {element = guiElement, original = originalText})
end

local function updateTranslatableText(guiElement, newText)
    if not guiElement or not newText then return end
    local found = false
    for _, item in ipairs(S.translatableElements) do
        if item.element == guiElement then
            item.original = newText
            found = true
            break
        end
    end
    if not found then
        registerForTranslation(guiElement, newText)
    end
    if S.autoTranslateEnabled then
        guiElement.Text = translateText(newText, S.userLanguage)
    else
        guiElement.Text = newText
    end
end

local function applyTranslations()
    for _, item in ipairs(S.translatableElements) do
        if item.element and item.element.Parent then
            if item.original ~= "Button" and item.original ~= "TextButton" then
                if S.autoTranslateEnabled then
                    local translated = translateText(item.original, S.userLanguage)
                    if translated and translated ~= "" then item.element.Text = translated end
                else
                    item.element.Text = item.original
                end
            end
        end
    end
end

local function registerStaticGuiText(root)
    if not root then return end
    local skip={SearchResultItem=true,PlaylistItem=true,DataSongItem=true,MiniSongLabel=true,InnerText=true,CurrentSong=true,playingSongLabel=true}
    for _,obj in ipairs(root:GetDescendants()) do
        if not skip[obj.Name] then
            if obj:IsA("TextButton") or obj:IsA("TextLabel") then
                -- Roblox TextButtons default to the literal "Button"; never translate/register that placeholder.
                if obj.Text and obj.Text~="" and obj.Text~="Button" and obj.Text~="TextButton" and not string.find(obj.Text,"http://",1,true) and not string.find(obj.Text,"https://",1,true) then
                    registerForTranslation(obj,obj.Text)
                end
            elseif obj:IsA("TextBox") and obj.PlaceholderText and obj.PlaceholderText~="" then
                local p=obj.PlaceholderText
                if not string.find(p,"http://",1,true) and not string.find(p,"https://",1,true) then
                    registerForTranslation(obj,p)
                end
            end
        end
    end
end

-- ========== SHARED STATE ==========
S = {
    autoTranslateEnabled=true, autoExecuteEnabled=true, translationCache={}, userLanguage="en", translatableElements={},
    currentSound=nil, currentMusicUrl="", currentSoundFileName="", isLooping=true, currentVolume=1.0, currentSpeed=1.0, isMinimized=false,
    downloadHistory={}, isPlaying=false, isPaused=false, pausedTimePosition=0,
    isDraggingTimeSlider=false, isDraggingMiniTimeSlider=false, isDraggingExtraSlider=false, isDraggingDataInterval=false,
    activeTimeSlider=nil, draggingPlaylist=false, draggingPlaylistIndex=nil, draggingPlaylistTarget=nil, draggingPlaylistSongUrl=nil, finishPlaylistDrag=nil,
    currentTheme="Default", currentSongName="", saveThemeEnabled=false, rememberKeyEnabled=false, autoHideOffscreenEnabled=false,
    miniPlayMode=false, extraMiniPlayMode=false, youtubeModeEnabled=false, isGameMuted=false, timeSliderBlue=true,
    secretKey="", isKeyCorrect=false, timeRewards={claimed={[1]=false,[2]=false,[3]=false,[4]=false},permanentKeyUnlocked=false}, playlistSongs={}, currentSearchTab="Search", currentPlaylistIndex=0,
    musicCache={}, imageCache={}, isSearchOpen=false, isInfoOpen=false, isSettingsOpen=false, isHistoryOpen=false,
    userPlaylist={}, customPlaylists={}, selectedPlaylistName="Default", allowPlaylistTabDragging=true,
    playlistLoopEnabled=false, playlistCheckConnection=nil, loopState=1, mainLoopOn=true,
    currentSoundEffect="Default", playingTabOpen=false, gameSoundsMuted={}, gameSoundGroupsMuted={}, mutedVolumeConnections={}, muteVolumeWriteGuard={}, savePlaylistEnabled=false, hideButton=nil, showButton=nil,
    keybindEnabled=false, keybindConnection=nil, hiddenGuis={}, rainbowAnimation=nil,
    soundEffectPresets={
        {name="Default", speed=1, bass=1, treble=1, reverb=0, echo=0},
        {name="Bass Boost", speed=1, bass=3, treble=1, reverb=0, echo=0},
        {name="Treble Boost", speed=1, bass=0.5, treble=3, reverb=0, echo=0},
        {name="Concert Hall", speed=1, bass=1.2, treble=1.05, reverb=0.32, echo=0.04, decay=4.5, density=0.78, diffusion=0.9},
        {name="Nightcore", speed=1.25, bass=1, treble=1.35, reverb=0, echo=0},
        {name="Slowed+Reverb", speed=0.85, bass=1.15, treble=0.92, reverb=0.26, echo=0.04, decay=3.8, density=0.72, diffusion=0.82},
        {name="8D Audio", speed=1, bass=1.03, treble=1.02, reverb=0.08, echo=0.03, chorus=0.55, tremolo=0.32, tremoloRate=0.45, decay=1.6, density=0.5, diffusion=0.65},
        {name="Vaporwave", speed=0.82, bass=1.15, treble=0.72, reverb=0.18, echo=0.08, decay=2.8, density=0.62, diffusion=0.72},
        {name="Lo-Fi", speed=0.95, bass=1.3, treble=0.65, reverb=0.12, echo=0.03, decay=1.8, density=0.55, diffusion=0.6},
        {name="Chipmunk", speed=1.5, bass=0.65, treble=1.7, reverb=0, echo=0},
        {name="Deep Voice", speed=0.72, bass=1.7, treble=0.7, reverb=0.05, echo=0},
        {name="Radio", speed=1, bass=0.72, treble=1.55, reverb=0.04, echo=0.02},
        {name="Underwater", speed=1, bass=0.7, treble=0.35, reverb=0.14, echo=0.05, decay=2.4, density=0.7, diffusion=0.65},
        {name="Stadium", speed=1, bass=1.12, treble=1.05, reverb=0.28, echo=0.12, decay=5.2, density=0.84, diffusion=0.92},
        {name="Jazz Club", speed=1, bass=1.08, treble=0.95, reverb=0.16, echo=0.025, decay=1.9, density=0.68, diffusion=0.76},
        {name="Cinematic", speed=0.98, bass=1.12, treble=1.08, reverb=0.24, echo=0.07, decay=4.2, density=0.8, diffusion=0.92},
        {name="Dreamy", speed=0.94, bass=1.08, treble=1.1, reverb=0.22, echo=0.08, chorus=0.28, decay=3.6, density=0.68, diffusion=0.86},
        {name="Wide Echo", speed=1, bass=1.02, treble=1.05, reverb=0.1, echo=0.2, chorus=0.2, decay=2.6, density=0.58, diffusion=0.7},
        {name="Phone", speed=1, bass=0.55, treble=1.45, reverb=0.02, echo=0},
        {name="Game Boy", speed=1.08, bass=0.5, treble=1.8, reverb=0.02, echo=0.01},
        {name="Bass Punch", speed=1, bass=3.2, treble=1.08, reverb=0, echo=0},
        {name="Idk", speed=0.72, bass=1, treble=1, reverb=0, echo=0},
    }, themes={}, rainbowColorList={}, musicStats={}, dataRefreshInterval=15
}

-- Keep mute state and the original game-audio volumes across Auto Execute reruns.
-- The shared executor environment survives a re-execution, unlike this script's locals.
pcall(function()
    local savedSoundVolumes = sharedExecutionEnv.__BRO_MP3_GAME_SOUND_VOLUMES
    if type(savedSoundVolumes) ~= "table" then savedSoundVolumes = {}; sharedExecutionEnv.__BRO_MP3_GAME_SOUND_VOLUMES = savedSoundVolumes end
    local savedGroupVolumes = sharedExecutionEnv.__BRO_MP3_GAME_SOUNDGROUP_VOLUMES
    if type(savedGroupVolumes) ~= "table" then savedGroupVolumes = {}; sharedExecutionEnv.__BRO_MP3_GAME_SOUNDGROUP_VOLUMES = savedGroupVolumes end
    S.gameSoundsMuted = savedSoundVolumes
    S.gameSoundGroupsMuted = savedGroupVolumes
    S.isGameMuted = sharedExecutionEnv.__BRO_MP3_GAME_MUTED == true
    -- Old listeners close over the previous execution's state. Disconnect them
    -- before this run installs fresh listeners, otherwise an old callback could
    -- immediately re-mute sounds after the new GUI is unmuted.
    local oldAdded = sharedExecutionEnv.__BRO_MP3_GAME_SOUND_ADDED_CONNECTION
    if oldAdded then pcall(function() oldAdded:Disconnect() end) end
    sharedExecutionEnv.__BRO_MP3_GAME_SOUND_ADDED_CONNECTION = nil
    local oldVolumeConnections = sharedExecutionEnv.__BRO_MP3_GAME_VOLUME_CONNECTIONS
    if type(oldVolumeConnections) == "table" then
        for _, connection in pairs(oldVolumeConnections) do pcall(function() connection:Disconnect() end) end
        table.clear(oldVolumeConnections)
        S.mutedVolumeConnections = oldVolumeConnections
    else
        S.mutedVolumeConnections = {}
        sharedExecutionEnv.__BRO_MP3_GAME_VOLUME_CONNECTIONS = S.mutedVolumeConnections
    end
    S.gameSoundAddedConnection = nil
end)

local playbackRestoreInProgress = previousPlaybackState ~= nil and type(previousPlaybackState.url) == "string" and previousPlaybackState.url ~= ""
local function savePlaybackState()
    if not writefile then return end
    local sound = S.currentSound
    local prior = previousPlaybackState or {}
    local restoring = playbackRestoreInProgress == true
    local hasLiveTrack = sound ~= nil and sound.Parent ~= nil and (S.currentMusicUrl or "") ~= ""
    local mode = (S.youtubeModeEnabled and "youtube") or (S.extraMiniPlayMode and "extraMini") or (S.miniPlayMode and "mini") or "main"
    -- GUI Enabled states win over stale booleans; this also captures Extra Mini
    -- immediately after a layout transition and on every periodic save.
    if S.YouTubeScreenGui and S.YouTubeScreenGui.Enabled then
        mode = "youtube"
    elseif S.ExtraMiniScreenGui and S.ExtraMiniScreenGui.Enabled then
        mode = "extraMini"
    elseif S.MiniScreenGui and S.MiniScreenGui.Enabled then
        mode = "mini"
    elseif S.ScreenGui and S.ScreenGui.Enabled then
        mode = "main"
    end
    if S.isGuiHidden or (S.showButton and S.showButton.Visible) then
        mode = "hidden"
    end
    local snapshot = {
        url = hasLiveTrack and S.currentMusicUrl or (restoring and prior.url or (S.currentMusicUrl or prior.url or "")),
        fileName = (hasLiveTrack and (S.currentSoundFileName or S.currentSongName)) or prior.fileName or S.currentSoundFileName or S.currentSongName or "audio.mp3",
        timePosition = (restoring and tonumber(prior.timePosition)) or (hasLiveTrack and tonumber(sound.TimePosition)) or tonumber(prior.timePosition) or 0,
        isPlaying = restoring and (prior.isPaused ~= true) or (not restoring and hasLiveTrack and (sound.IsPlaying == true or (S.isPlaying == true and S.isPaused ~= true))),
        isPaused = restoring and prior.isPaused == true or (not restoring and hasLiveTrack and S.isPaused == true and sound.IsPlaying ~= true),
        volume = restoring and (tonumber(prior.volume) or tonumber(S.currentVolume) or 1) or (tonumber(S.currentVolume) or tonumber(prior.volume) or 1),
        speed = restoring and (tonumber(prior.speed) or tonumber(S.currentSpeed) or 1) or (tonumber(S.currentSpeed) or tonumber(prior.speed) or 1),
        soundEffect = tostring((restoring and prior.soundEffect) or S.currentSoundEffect or prior.soundEffect or "Default"),
        isLooping = restoring and prior.isLooping == true or (not restoring and S.isLooping == true),
        playlistLoopEnabled = restoring and prior.playlistLoopEnabled == true or (not restoring and S.playlistLoopEnabled == true),
        loopState = restoring and (tonumber(prior.loopState) or ((prior.playlistLoopEnabled and 2) or (prior.isLooping and 1) or 0)) or (tonumber(S.loopState) or ((S.playlistLoopEnabled and 2) or (S.isLooping and 1) or 0)),
        playlistIndex = restoring and (tonumber(prior.playlistIndex) or 0) or (tonumber(S.currentPlaylistIndex) or tonumber(prior.playlistIndex) or 0),
        guiMode = restoring and (prior.guiMode or mode) or mode,
        hiddenReturnMode = S.isGuiHidden and (S.hiddenReturnMode or prior.hiddenReturnMode or "main") or (prior.hiddenReturnMode or "main"),
        savedAt = os.time()
    }
    -- Store a parallel snapshot on the Sound itself. This survives local-variable
    -- teardown during a fast re-execution and avoids relying only on disk timing.
    if hasLiveTrack then
        pcall(function()
            sound:SetAttribute("MP3_URL", snapshot.url)
            sound:SetAttribute("MP3_FileName", snapshot.fileName)
            sound:SetAttribute("MP3_BaseSpeed", snapshot.speed)
            sound:SetAttribute("MP3_Volume", snapshot.volume)
            sound:SetAttribute("MP3_SoundEffect", snapshot.soundEffect)
            sound:SetAttribute("MP3_IsPlaying", snapshot.isPlaying)
            sound:SetAttribute("MP3_IsPaused", snapshot.isPaused)
            sound:SetAttribute("MP3_ActualIsPlaying", sound.IsPlaying == true)
            sound:SetAttribute("MP3_GuiMode", snapshot.guiMode)
            sound:SetAttribute("MP3_LoopState", snapshot.loopState)
            sound:SetAttribute("MP3_PlaylistIndex", snapshot.playlistIndex)
            sound:SetAttribute("MP3_SavedPosition", snapshot.timePosition)
        end)
    end
    local ok = pcall(function()
        writefile(PLAYBACK_STATE_FILE, HttpService:JSONEncode(snapshot))
        writefile(GUI_STATE_FILE, HttpService:JSONEncode({mode=snapshot.guiMode, hiddenReturnMode=snapshot.hiddenReturnMode, savedAt=os.time()}))
    end)
    if ok then previousPlaybackState = snapshot; previousGuiMode = snapshot.guiMode end
end
-- Forward declarations
local updateDataPanel
local updateExtraMiniToggle
local loadPlaylist

-- ========== IMAGE CACHE ==========
local function loadImageCache() local s, r = pcall(function() if readfile and isfile and isfile(IMAGE_CACHE_FILE) then return HttpService:JSONDecode(readfile(IMAGE_CACHE_FILE)) end end); return s and r or {} end
local function saveImageCache() pcall(function() if writefile then writefile(IMAGE_CACHE_FILE, HttpService:JSONEncode(S.imageCache)) end end) end

-- ========== IMAGE DOWNLOAD ==========
local function downloadImage(url, songIndex)
    if not url or url == "" then return "" end; url = string.gsub(url, "^%s+", ""); url = string.gsub(url, "%s+$", "")
    if S.imageCache[url] then local cachedFile = S.imageCache[url].file; if isfile and isfile(cachedFile) then return S.imageCache[url].asset else S.imageCache[url] = nil end end
    local urlHash = 0; for i = 1, #url do urlHash = (urlHash * 31 + string.byte(url, i)) % 10000000 end
    local ext = ".jpeg"; if string.find(string.lower(url), ".png") then ext = ".png" elseif string.find(string.lower(url), ".jpg") then ext = ".jpg" elseif string.find(string.lower(url), ".webp") then ext = ".webp" elseif string.find(string.lower(url), ".gif") then ext = ".gif" end
    local fn = IMAGES_FOLDER .. "/img_" .. urlHash .. ext
    if isfile and isfile(fn) then local as, a = pcall(function() return getcustomasset(fn) end); if as and a and a ~= "" then S.imageCache[url] = {file = fn, asset = a}; saveImageCache(); return a end end
    local success = pcall(function() local d = game:HttpGet(url); if d and #d > 100 then writefile(fn, d) end end)
    if success and isfile and isfile(fn) then local as, a = pcall(function() return getcustomasset(fn) end); if as and a and a ~= "" then S.imageCache[url] = {file = fn, asset = a}; saveImageCache(); return a end end
    return url
end

-- ========== ALL THEMES (18 themes) ==========
S.themes = {
    Default = {mainBg=Color3.fromRGB(40,40,40),titleBg=Color3.fromRGB(30,30,30),outlineColor=Color3.fromRGB(80,80,80),inputBg=Color3.fromRGB(60,60,60),playColor=Color3.fromRGB(70,180,70),pauseColor=Color3.fromRGB(255,180,50),stopColor=Color3.fromRGB(200,70,70),historyColor=Color3.fromRGB(100,100,200),muteColor=Color3.fromRGB(180,80,80),muteOnColor=Color3.fromRGB(80,180,80),searchColor=Color3.fromRGB(100,150,255),infoColor=Color3.fromRGB(100,180,255),settingColor=Color3.fromRGB(150,150,150),timeSlider=Color3.fromRGB(100,180,255),speedBtnColor=Color3.fromRGB(100,100,180),textColor=Color3.fromRGB(255,255,255),labelColor=Color3.fromRGB(255,255,255),miniBtnColor=Color3.fromRGB(80,80,80),tabActive=Color3.fromRGB(100,150,255),tabInactive=Color3.fromRGB(60,60,70),scrollBarColor=Color3.fromRGB(130,130,140),loopRed=Color3.fromRGB(200,70,70),loopGreen=Color3.fromRGB(70,180,70),loopOrange=Color3.fromRGB(255,150,50),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(70,180,70)},
    ["Dark Blue"] = {mainBg=Color3.fromRGB(15,25,45),titleBg=Color3.fromRGB(10,18,35),outlineColor=Color3.fromRGB(40,80,140),inputBg=Color3.fromRGB(25,40,65),playColor=Color3.fromRGB(50,140,200),pauseColor=Color3.fromRGB(200,150,40),stopColor=Color3.fromRGB(180,60,60),historyColor=Color3.fromRGB(60,80,160),muteColor=Color3.fromRGB(160,70,70),muteOnColor=Color3.fromRGB(60,160,80),searchColor=Color3.fromRGB(70,120,220),infoColor=Color3.fromRGB(70,140,220),settingColor=Color3.fromRGB(80,100,150),timeSlider=Color3.fromRGB(70,150,230),speedBtnColor=Color3.fromRGB(60,80,150),textColor=Color3.fromRGB(220,230,255),labelColor=Color3.fromRGB(200,215,245),miniBtnColor=Color3.fromRGB(50,50,70),tabActive=Color3.fromRGB(70,120,220),tabInactive=Color3.fromRGB(30,40,60),scrollBarColor=Color3.fromRGB(80,80,100),loopRed=Color3.fromRGB(180,60,60),loopGreen=Color3.fromRGB(60,160,80),loopOrange=Color3.fromRGB(200,150,40),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(60,160,80)},
    Light = {mainBg=Color3.fromRGB(235,235,240),titleBg=Color3.fromRGB(220,220,225),outlineColor=Color3.fromRGB(180,180,190),inputBg=Color3.fromRGB(210,210,215),playColor=Color3.fromRGB(80,200,80),pauseColor=Color3.fromRGB(255,170,40),stopColor=Color3.fromRGB(220,80,80),historyColor=Color3.fromRGB(130,130,220),muteColor=Color3.fromRGB(200,100,100),muteOnColor=Color3.fromRGB(100,200,100),searchColor=Color3.fromRGB(120,170,255),infoColor=Color3.fromRGB(120,190,255),settingColor=Color3.fromRGB(170,170,180),timeSlider=Color3.fromRGB(120,190,255),speedBtnColor=Color3.fromRGB(130,130,200),textColor=Color3.fromRGB(30,30,35),labelColor=Color3.fromRGB(40,40,45),miniBtnColor=Color3.fromRGB(200,200,210),tabActive=Color3.fromRGB(120,170,255),tabInactive=Color3.fromRGB(190,190,200),scrollBarColor=Color3.fromRGB(160,160,170),loopRed=Color3.fromRGB(220,80,80),loopGreen=Color3.fromRGB(80,200,80),loopOrange=Color3.fromRGB(255,170,40),loopOff=Color3.fromRGB(180,180,180),loopOn=Color3.fromRGB(80,200,80)},
    ["Neon Light"] = {mainBg=Color3.fromRGB(8,10,24),titleBg=Color3.fromRGB(14,18,38),outlineColor=Color3.fromRGB(0,220,255),inputBg=Color3.fromRGB(20,26,50),playColor=Color3.fromRGB(0,220,255),pauseColor=Color3.fromRGB(165,105,255),stopColor=Color3.fromRGB(125,80,220),historyColor=Color3.fromRGB(155,105,255),muteColor=Color3.fromRGB(125,80,220),muteOnColor=Color3.fromRGB(0,220,255),searchColor=Color3.fromRGB(0,220,255),infoColor=Color3.fromRGB(175,115,255),settingColor=Color3.fromRGB(125,95,215),timeSlider=Color3.fromRGB(0,220,255),speedBtnColor=Color3.fromRGB(140,95,235),textColor=Color3.fromRGB(242,248,255),labelColor=Color3.fromRGB(185,195,235),miniBtnColor=Color3.fromRGB(30,35,65),tabActive=Color3.fromRGB(0,175,220),tabInactive=Color3.fromRGB(30,26,58),scrollBarColor=Color3.fromRGB(115,80,205),loopRed=Color3.fromRGB(145,90,235),loopGreen=Color3.fromRGB(0,220,255),loopOrange=Color3.fromRGB(165,105,255),loopOff=Color3.fromRGB(90,85,135),loopOn=Color3.fromRGB(0,220,255)},
    ["Dark Light"] = {mainBg=Color3.fromRGB(50,50,55),titleBg=Color3.fromRGB(40,40,45),outlineColor=Color3.fromRGB(100,100,110),inputBg=Color3.fromRGB(70,70,75),playColor=Color3.fromRGB(90,190,90),pauseColor=Color3.fromRGB(240,170,50),stopColor=Color3.fromRGB(210,80,80),historyColor=Color3.fromRGB(120,120,210),muteColor=Color3.fromRGB(190,90,90),muteOnColor=Color3.fromRGB(90,190,90),searchColor=Color3.fromRGB(110,160,255),infoColor=Color3.fromRGB(110,190,255),settingColor=Color3.fromRGB(160,160,170),timeSlider=Color3.fromRGB(110,190,255),speedBtnColor=Color3.fromRGB(120,120,190),textColor=Color3.fromRGB(240,240,245),labelColor=Color3.fromRGB(220,220,230),miniBtnColor=Color3.fromRGB(70,70,80),tabActive=Color3.fromRGB(110,160,255),tabInactive=Color3.fromRGB(60,60,70),scrollBarColor=Color3.fromRGB(100,100,110),loopRed=Color3.fromRGB(210,80,80),loopGreen=Color3.fromRGB(90,190,90),loopOrange=Color3.fromRGB(240,170,50),loopOff=Color3.fromRGB(150,150,150),loopOn=Color3.fromRGB(90,190,90)},
    Bright = {mainBg=Color3.fromRGB(255,255,255),titleBg=Color3.fromRGB(240,240,245),outlineColor=Color3.fromRGB(200,200,210),inputBg=Color3.fromRGB(230,230,235),playColor=Color3.fromRGB(60,200,60),pauseColor=Color3.fromRGB(255,160,30),stopColor=Color3.fromRGB(255,60,60),historyColor=Color3.fromRGB(100,100,255),muteColor=Color3.fromRGB(255,80,80),muteOnColor=Color3.fromRGB(80,255,80),searchColor=Color3.fromRGB(100,150,255),infoColor=Color3.fromRGB(100,200,255),settingColor=Color3.fromRGB(180,180,190),timeSlider=Color3.fromRGB(100,180,255),speedBtnColor=Color3.fromRGB(120,120,220),textColor=Color3.fromRGB(20,20,25),labelColor=Color3.fromRGB(30,30,35),miniBtnColor=Color3.fromRGB(220,220,230),tabActive=Color3.fromRGB(100,150,255),tabInactive=Color3.fromRGB(220,220,230),scrollBarColor=Color3.fromRGB(180,180,190),loopRed=Color3.fromRGB(255,60,60),loopGreen=Color3.fromRGB(60,200,60),loopOrange=Color3.fromRGB(255,160,30),loopOff=Color3.fromRGB(200,200,200),loopOn=Color3.fromRGB(60,200,60)},
    Blue = {mainBg=Color3.fromRGB(20,40,80),titleBg=Color3.fromRGB(15,30,60),outlineColor=Color3.fromRGB(50,100,180),inputBg=Color3.fromRGB(30,55,100),playColor=Color3.fromRGB(50,160,220),pauseColor=Color3.fromRGB(220,160,40),stopColor=Color3.fromRGB(200,70,70),historyColor=Color3.fromRGB(80,100,200),muteColor=Color3.fromRGB(180,80,80),muteOnColor=Color3.fromRGB(80,200,100),searchColor=Color3.fromRGB(80,140,240),infoColor=Color3.fromRGB(80,160,240),settingColor=Color3.fromRGB(100,120,180),timeSlider=Color3.fromRGB(80,170,250),speedBtnColor=Color3.fromRGB(80,100,180),textColor=Color3.fromRGB(230,240,255),labelColor=Color3.fromRGB(210,225,250),miniBtnColor=Color3.fromRGB(40,50,80),tabActive=Color3.fromRGB(80,140,240),tabInactive=Color3.fromRGB(25,45,70),scrollBarColor=Color3.fromRGB(60,70,100),loopRed=Color3.fromRGB(200,70,70),loopGreen=Color3.fromRGB(80,200,100),loopOrange=Color3.fromRGB(220,160,40),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(80,200,100)},
    Purple = {mainBg=Color3.fromRGB(40,20,60),titleBg=Color3.fromRGB(30,15,45),outlineColor=Color3.fromRGB(120,60,180),inputBg=Color3.fromRGB(55,30,80),playColor=Color3.fromRGB(130,80,220),pauseColor=Color3.fromRGB(220,150,50),stopColor=Color3.fromRGB(200,60,100),historyColor=Color3.fromRGB(100,80,200),muteColor=Color3.fromRGB(180,70,100),muteOnColor=Color3.fromRGB(80,180,100),searchColor=Color3.fromRGB(150,100,255),infoColor=Color3.fromRGB(140,100,255),settingColor=Color3.fromRGB(150,120,180),timeSlider=Color3.fromRGB(150,100,255),speedBtnColor=Color3.fromRGB(120,80,200),textColor=Color3.fromRGB(240,230,255),labelColor=Color3.fromRGB(230,215,255),miniBtnColor=Color3.fromRGB(60,40,90),tabActive=Color3.fromRGB(150,100,255),tabInactive=Color3.fromRGB(50,35,70),scrollBarColor=Color3.fromRGB(100,70,140),loopRed=Color3.fromRGB(200,60,100),loopGreen=Color3.fromRGB(80,200,100),loopOrange=Color3.fromRGB(255,150,50),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(80,200,100)},
    Red = {mainBg=Color3.fromRGB(60,20,20),titleBg=Color3.fromRGB(45,15,15),outlineColor=Color3.fromRGB(180,40,40),inputBg=Color3.fromRGB(75,25,25),playColor=Color3.fromRGB(220,50,50),pauseColor=Color3.fromRGB(255,150,40),stopColor=Color3.fromRGB(180,40,40),historyColor=Color3.fromRGB(200,60,60),muteColor=Color3.fromRGB(200,60,60),muteOnColor=Color3.fromRGB(60,200,60),searchColor=Color3.fromRGB(255,60,60),infoColor=Color3.fromRGB(255,80,80),settingColor=Color3.fromRGB(180,120,120),timeSlider=Color3.fromRGB(255,60,60),speedBtnColor=Color3.fromRGB(200,60,60),textColor=Color3.fromRGB(255,230,230),labelColor=Color3.fromRGB(255,215,215),miniBtnColor=Color3.fromRGB(80,30,30),tabActive=Color3.fromRGB(255,60,60),tabInactive=Color3.fromRGB(70,30,30),scrollBarColor=Color3.fromRGB(140,50,50),loopRed=Color3.fromRGB(255,30,30),loopGreen=Color3.fromRGB(60,200,60),loopOrange=Color3.fromRGB(255,150,40),loopOff=Color3.fromRGB(150,150,150),loopOn=Color3.fromRGB(60,200,60)},
    Green = {mainBg=Color3.fromRGB(20,50,30),titleBg=Color3.fromRGB(15,38,22),outlineColor=Color3.fromRGB(40,160,60),inputBg=Color3.fromRGB(25,65,38),playColor=Color3.fromRGB(50,200,70),pauseColor=Color3.fromRGB(220,160,40),stopColor=Color3.fromRGB(200,60,60),historyColor=Color3.fromRGB(60,160,80),muteColor=Color3.fromRGB(180,60,60),muteOnColor=Color3.fromRGB(60,200,60),searchColor=Color3.fromRGB(60,220,80),infoColor=Color3.fromRGB(60,220,80),settingColor=Color3.fromRGB(100,160,120),timeSlider=Color3.fromRGB(60,220,80),speedBtnColor=Color3.fromRGB(60,180,80),textColor=Color3.fromRGB(220,255,230),labelColor=Color3.fromRGB(210,255,220),miniBtnColor=Color3.fromRGB(30,70,40),tabActive=Color3.fromRGB(60,220,80),tabInactive=Color3.fromRGB(25,60,35),scrollBarColor=Color3.fromRGB(50,130,65),loopRed=Color3.fromRGB(200,50,50),loopGreen=Color3.fromRGB(50,220,60),loopOrange=Color3.fromRGB(240,160,40),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(50,220,60)},
    Midnight = {mainBg=Color3.fromRGB(10,12,25),titleBg=Color3.fromRGB(8,10,20),outlineColor=Color3.fromRGB(30,60,120),inputBg=Color3.fromRGB(15,20,40),playColor=Color3.fromRGB(30,120,200),pauseColor=Color3.fromRGB(180,130,30),stopColor=Color3.fromRGB(160,40,60),historyColor=Color3.fromRGB(40,70,180),muteColor=Color3.fromRGB(150,50,60),muteOnColor=Color3.fromRGB(40,160,70),searchColor=Color3.fromRGB(50,100,220),infoColor=Color3.fromRGB(50,120,220),settingColor=Color3.fromRGB(60,80,150),timeSlider=Color3.fromRGB(50,140,230),speedBtnColor=Color3.fromRGB(40,70,170),textColor=Color3.fromRGB(200,215,250),labelColor=Color3.fromRGB(190,210,245),miniBtnColor=Color3.fromRGB(20,25,50),tabActive=Color3.fromRGB(50,100,220),tabInactive=Color3.fromRGB(15,25,50),scrollBarColor=Color3.fromRGB(40,50,90),loopRed=Color3.fromRGB(180,40,60),loopGreen=Color3.fromRGB(40,170,70),loopOrange=Color3.fromRGB(200,140,40),loopOff=Color3.fromRGB(130,130,130),loopOn=Color3.fromRGB(40,170,70)},
    ["Sunset"] = {mainBg=Color3.fromRGB(58,30,42),titleBg=Color3.fromRGB(42,20,32),outlineColor=Color3.fromRGB(210,80,100),inputBg=Color3.fromRGB(82,42,58),playColor=Color3.fromRGB(90,190,100),pauseColor=Color3.fromRGB(255,165,70),stopColor=Color3.fromRGB(220,65,85),historyColor=Color3.fromRGB(170,85,170),muteColor=Color3.fromRGB(190,70,90),muteOnColor=Color3.fromRGB(80,180,100),searchColor=Color3.fromRGB(255,105,130),infoColor=Color3.fromRGB(255,145,100),settingColor=Color3.fromRGB(180,110,125),timeSlider=Color3.fromRGB(255,110,120),speedBtnColor=Color3.fromRGB(160,80,150),textColor=Color3.fromRGB(255,235,240),labelColor=Color3.fromRGB(255,220,230),miniBtnColor=Color3.fromRGB(75,40,55),tabActive=Color3.fromRGB(230,85,115),tabInactive=Color3.fromRGB(80,42,58),scrollBarColor=Color3.fromRGB(155,80,100),loopRed=Color3.fromRGB(230,65,85),loopGreen=Color3.fromRGB(80,190,100),loopOrange=Color3.fromRGB(255,165,70),loopOff=Color3.fromRGB(145,120,130),loopOn=Color3.fromRGB(80,190,100)},
    ["Ocean"] = {mainBg=Color3.fromRGB(12,48,62),titleBg=Color3.fromRGB(8,34,48),outlineColor=Color3.fromRGB(40,180,200),inputBg=Color3.fromRGB(18,70,84),playColor=Color3.fromRGB(50,190,150),pauseColor=Color3.fromRGB(245,180,60),stopColor=Color3.fromRGB(210,70,80),historyColor=Color3.fromRGB(60,130,190),muteColor=Color3.fromRGB(180,75,80),muteOnColor=Color3.fromRGB(60,190,130),searchColor=Color3.fromRGB(40,190,220),infoColor=Color3.fromRGB(60,210,220),settingColor=Color3.fromRGB(80,150,165),timeSlider=Color3.fromRGB(40,200,220),speedBtnColor=Color3.fromRGB(40,120,170),textColor=Color3.fromRGB(225,250,255),labelColor=Color3.fromRGB(205,240,245),miniBtnColor=Color3.fromRGB(25,75,85),tabActive=Color3.fromRGB(40,190,220),tabInactive=Color3.fromRGB(20,65,78),scrollBarColor=Color3.fromRGB(55,125,140),loopRed=Color3.fromRGB(210,70,80),loopGreen=Color3.fromRGB(50,190,140),loopOrange=Color3.fromRGB(245,180,60),loopOff=Color3.fromRGB(120,150,155),loopOn=Color3.fromRGB(50,190,140)},
    ["Rose"] = {mainBg=Color3.fromRGB(62,30,48),titleBg=Color3.fromRGB(45,20,34),outlineColor=Color3.fromRGB(220,90,155),inputBg=Color3.fromRGB(86,42,68),playColor=Color3.fromRGB(90,195,115),pauseColor=Color3.fromRGB(250,175,70),stopColor=Color3.fromRGB(225,70,105),historyColor=Color3.fromRGB(170,90,180),muteColor=Color3.fromRGB(200,75,105),muteOnColor=Color3.fromRGB(80,190,110),searchColor=Color3.fromRGB(230,90,170),infoColor=Color3.fromRGB(240,120,190),settingColor=Color3.fromRGB(185,120,160),timeSlider=Color3.fromRGB(235,90,175),speedBtnColor=Color3.fromRGB(160,80,160),textColor=Color3.fromRGB(255,235,248),labelColor=Color3.fromRGB(245,220,238),miniBtnColor=Color3.fromRGB(78,42,65),tabActive=Color3.fromRGB(230,90,170),tabInactive=Color3.fromRGB(85,42,70),scrollBarColor=Color3.fromRGB(155,80,125),loopRed=Color3.fromRGB(225,70,105),loopGreen=Color3.fromRGB(80,190,110),loopOrange=Color3.fromRGB(250,175,70),loopOff=Color3.fromRGB(145,120,135),loopOn=Color3.fromRGB(80,190,110)},
    ["Cyberpunk"] = {mainBg=Color3.fromRGB(20,18,30),titleBg=Color3.fromRGB(12,10,20),outlineColor=Color3.fromRGB(255,0,170),inputBg=Color3.fromRGB(38,30,50),playColor=Color3.fromRGB(0,240,150),pauseColor=Color3.fromRGB(255,190,0),stopColor=Color3.fromRGB(255,50,100),historyColor=Color3.fromRGB(120,0,255),muteColor=Color3.fromRGB(255,50,90),muteOnColor=Color3.fromRGB(0,230,140),searchColor=Color3.fromRGB(255,0,200),infoColor=Color3.fromRGB(0,230,255),settingColor=Color3.fromRGB(190,120,210),timeSlider=Color3.fromRGB(0,240,220),speedBtnColor=Color3.fromRGB(160,70,220),textColor=Color3.fromRGB(255,255,255),labelColor=Color3.fromRGB(220,255,245),miniBtnColor=Color3.fromRGB(48,35,58),tabActive=Color3.fromRGB(255,0,200),tabInactive=Color3.fromRGB(45,30,55),scrollBarColor=Color3.fromRGB(115,70,130),loopRed=Color3.fromRGB(255,50,100),loopGreen=Color3.fromRGB(0,240,150),loopOrange=Color3.fromRGB(255,190,0),loopOff=Color3.fromRGB(140,120,150),loopOn=Color3.fromRGB(0,240,150)},
    ["Forest"] = {mainBg=Color3.fromRGB(18,48,30),titleBg=Color3.fromRGB(12,34,22),outlineColor=Color3.fromRGB(70,190,95),inputBg=Color3.fromRGB(25,68,40),playColor=Color3.fromRGB(60,205,85),pauseColor=Color3.fromRGB(235,175,55),stopColor=Color3.fromRGB(205,70,75),historyColor=Color3.fromRGB(70,150,100),muteColor=Color3.fromRGB(175,70,75),muteOnColor=Color3.fromRGB(60,200,85),searchColor=Color3.fromRGB(75,210,105),infoColor=Color3.fromRGB(80,225,130),settingColor=Color3.fromRGB(110,165,125),timeSlider=Color3.fromRGB(70,215,115),speedBtnColor=Color3.fromRGB(60,155,90),textColor=Color3.fromRGB(225,255,232),labelColor=Color3.fromRGB(210,245,218),miniBtnColor=Color3.fromRGB(28,68,40),tabActive=Color3.fromRGB(65,210,100),tabInactive=Color3.fromRGB(28,65,40),scrollBarColor=Color3.fromRGB(60,130,80),loopRed=Color3.fromRGB(205,70,75),loopGreen=Color3.fromRGB(60,205,85),loopOrange=Color3.fromRGB(235,175,55),loopOff=Color3.fromRGB(125,145,130),loopOn=Color3.fromRGB(60,205,85)},
    ["Coffee"] = {mainBg=Color3.fromRGB(58,42,32),titleBg=Color3.fromRGB(42,29,23),outlineColor=Color3.fromRGB(190,130,80),inputBg=Color3.fromRGB(80,58,45),playColor=Color3.fromRGB(95,175,90),pauseColor=Color3.fromRGB(225,160,65),stopColor=Color3.fromRGB(195,75,65),historyColor=Color3.fromRGB(145,100,170),muteColor=Color3.fromRGB(180,75,70),muteOnColor=Color3.fromRGB(80,170,90),searchColor=Color3.fromRGB(205,145,90),infoColor=Color3.fromRGB(220,170,110),settingColor=Color3.fromRGB(165,130,105),timeSlider=Color3.fromRGB(210,145,85),speedBtnColor=Color3.fromRGB(125,90,75),textColor=Color3.fromRGB(255,242,225),labelColor=Color3.fromRGB(240,220,195),miniBtnColor=Color3.fromRGB(72,52,42),tabActive=Color3.fromRGB(205,145,90),tabInactive=Color3.fromRGB(78,55,43),scrollBarColor=Color3.fromRGB(125,95,80),loopRed=Color3.fromRGB(195,75,65),loopGreen=Color3.fromRGB(95,175,90),loopOrange=Color3.fromRGB(225,160,65),loopOff=Color3.fromRGB(145,130,120),loopOn=Color3.fromRGB(95,175,90)},
    ["Aurora"] = {mainBg=Color3.fromRGB(18,30,42),titleBg=Color3.fromRGB(10,20,30),outlineColor=Color3.fromRGB(70,220,190),inputBg=Color3.fromRGB(28,50,62),playColor=Color3.fromRGB(60,210,150),pauseColor=Color3.fromRGB(245,185,75),stopColor=Color3.fromRGB(215,75,100),historyColor=Color3.fromRGB(105,100,210),muteColor=Color3.fromRGB(185,70,90),muteOnColor=Color3.fromRGB(65,205,140),searchColor=Color3.fromRGB(70,200,220),infoColor=Color3.fromRGB(100,220,190),settingColor=Color3.fromRGB(120,170,175),timeSlider=Color3.fromRGB(70,220,205),speedBtnColor=Color3.fromRGB(75,130,190),textColor=Color3.fromRGB(230,250,255),labelColor=Color3.fromRGB(215,240,240),miniBtnColor=Color3.fromRGB(35,60,70),tabActive=Color3.fromRGB(65,205,210),tabInactive=Color3.fromRGB(30,55,68),scrollBarColor=Color3.fromRGB(70,130,145),loopRed=Color3.fromRGB(215,75,100),loopGreen=Color3.fromRGB(60,210,150),loopOrange=Color3.fromRGB(245,185,75),loopOff=Color3.fromRGB(125,145,150),loopOn=Color3.fromRGB(60,210,150)},
}

-- ASTRO: deep-space violet/blue with bright cyan and magenta aura accents.
S.themes["Astro"] = {}
for key, value in pairs(S.themes["Neon Light"]) do S.themes["Astro"][key] = value end
local astro = S.themes["Astro"]
astro.mainBg=Color3.fromRGB(7,9,27); astro.titleBg=Color3.fromRGB(27,18,66)
astro.outlineColor=Color3.fromRGB(83,205,255); astro.inputBg=Color3.fromRGB(18,22,52)
astro.playColor=Color3.fromRGB(48,231,210); astro.pauseColor=Color3.fromRGB(183,119,255)
astro.stopColor=Color3.fromRGB(255,91,143); astro.historyColor=Color3.fromRGB(128,111,244)
astro.muteColor=Color3.fromRGB(220,83,128); astro.muteOnColor=Color3.fromRGB(58,210,183)
astro.searchColor=Color3.fromRGB(60,211,255); astro.infoColor=Color3.fromRGB(190,126,255)
astro.settingColor=Color3.fromRGB(137,105,238); astro.timeSlider=Color3.fromRGB(57,213,255)
astro.speedBtnColor=Color3.fromRGB(69,65,135); astro.textColor=Color3.fromRGB(246,248,255)
astro.labelColor=Color3.fromRGB(188,202,232); astro.miniBtnColor=Color3.fromRGB(27,34,68)
astro.tabActive=Color3.fromRGB(112,91,232); astro.tabInactive=Color3.fromRGB(24,27,62)
astro.scrollBarColor=Color3.fromRGB(52,220,255); astro.loopRed=Color3.fromRGB(255,91,143)
astro.loopGreen=Color3.fromRGB(58,210,183); astro.loopOrange=Color3.fromRGB(239,174,94)
astro.loopOff=Color3.fromRGB(92,101,143); astro.loopOn=Color3.fromRGB(58,210,183)

-- ========== SETTINGS ==========
local function loadSettings()
    setLoadingStatus("Loading saved translation data...", 0.22)
    local tcOk, tcData = pcall(function()
        if readfile and isfile and isfile(TRANSLATION_CACHE_FILE) then
            return HttpService:JSONDecode(readfile(TRANSLATION_CACHE_FILE))
        end
    end)
    if tcOk and type(tcData) == "table" then S.translationCache = tcData end
    local s, r = pcall(function() if readfile and isfile and isfile(SETTINGS_FILE) then return HttpService:JSONDecode(readfile(SETTINGS_FILE)) end end)
    if s and r then
        if r.theme then S.currentTheme=r.theme end
        if r.saveThemeEnabled~=nil then S.saveThemeEnabled=r.saveThemeEnabled end
        if r.rememberKeyEnabled~=nil then S.rememberKeyEnabled=r.rememberKeyEnabled end
        if r.timeSliderBlue~=nil then S.timeSliderBlue=r.timeSliderBlue end
        if r.keybindEnabled~=nil then S.keybindEnabled=r.keybindEnabled end
        if r.savePlaylistEnabled~=nil then S.savePlaylistEnabled=r.savePlaylistEnabled end
        if r.autoTranslateEnabled~=nil then S.autoTranslateEnabled=r.autoTranslateEnabled end
        if r.autoExecuteEnabled~=nil then S.autoExecuteEnabled=(r.autoExecuteEnabled==true) end
        if r.autoHideOffscreenEnabled~=nil then S.autoHideOffscreenEnabled=(r.autoHideOffscreenEnabled==true) end
        if r.dataRefreshInterval~=nil then S.dataRefreshInterval=r.dataRefreshInterval end
        if r.allowPlaylistTabDragging~=nil then S.allowPlaylistTabDragging=(r.allowPlaylistTabDragging==true) end
        if r.selectedPlaylistName and tostring(r.selectedPlaylistName)~="" then S.selectedPlaylistName=tostring(r.selectedPlaylistName) end
    end
    local rk, rv = pcall(function() if readfile and isfile and isfile(KEY_FILE) then return HttpService:JSONDecode(readfile(KEY_FILE)) end end)
    if rk and rv then 
        if rv.rememberKeyEnabled~=nil then S.rememberKeyEnabled=rv.rememberKeyEnabled end
        if rv.isKeyCorrect then 
            S.isKeyCorrect=true
            if loadPlaylist then pcall(loadPlaylist) end
        end 
    end
    local trOk, trData = pcall(function()
        if type(readfile)=="function" and type(isfile)=="function" and isfile(TIME_REWARDS_FILE) then
            return HttpService:JSONDecode(readfile(TIME_REWARDS_FILE))
        end
    end)
    if trOk and type(trData)=="table" then
        if type(trData.claimed)=="table" then
            for tier=1,4 do S.timeRewards.claimed[tier]=(trData.claimed[tier]==true or trData.claimed[tostring(tier)]==true) end
        end
        S.timeRewards.permanentKeyUnlocked=(trData.permanentKeyUnlocked==true)
        if S.timeRewards.permanentKeyUnlocked then S.isKeyCorrect=true end
    end
    local up, upv = pcall(function() if readfile and isfile and isfile(PLAYLIST_DATA_FILE) then return HttpService:JSONDecode(readfile(PLAYLIST_DATA_FILE)) end end)
    if up and type(upv)=="table" then
        if type(upv.playlists)=="table" then
            S.customPlaylists=upv.playlists
            S.userPlaylist=S.customPlaylists[S.selectedPlaylistName]
            if type(S.userPlaylist)~="table" then
                S.selectedPlaylistName="Default"
                S.userPlaylist=S.customPlaylists.Default or {}
            end
        elseif #upv>0 then
            -- Backward compatibility with the old flat user_playlist.json format.
            S.customPlaylists={Default=upv}
            S.selectedPlaylistName="Default"
            S.userPlaylist=upv
        end
    end
    if type(S.customPlaylists)~="table" then S.customPlaylists={} end
    if type(S.customPlaylists.Default)~="table" then S.customPlaylists.Default=S.userPlaylist or {} end
    if up and type(upv)=="table" and upv.selected and tostring(upv.selected)~="" then
        S.selectedPlaylistName=tostring(upv.selected)
    end
    S.userPlaylist=S.customPlaylists[S.selectedPlaylistName]
    if type(S.userPlaylist)~="table" then
        S.selectedPlaylistName="Default"
        S.userPlaylist=S.customPlaylists.Default
    end
end

local function saveSettings()
    pcall(function()
        if writefile then
            writefile(SETTINGS_FILE, HttpService:JSONEncode({
                theme=S.currentTheme,
                saveThemeEnabled=S.saveThemeEnabled,
                rememberKeyEnabled=S.rememberKeyEnabled,
                timeSliderBlue=S.timeSliderBlue,
                keybindEnabled=S.keybindEnabled,
                savePlaylistEnabled=S.savePlaylistEnabled,
                autoTranslateEnabled=S.autoTranslateEnabled,
                autoExecuteEnabled=S.autoExecuteEnabled,
                autoHideOffscreenEnabled=S.autoHideOffscreenEnabled==true,
                dataRefreshInterval=S.dataRefreshInterval,
                allowPlaylistTabDragging=S.allowPlaylistTabDragging,
                selectedPlaylistName=S.selectedPlaylistName
            }))
        end
    end)
end

local function saveKeyState() pcall(function() if writefile then writefile(KEY_FILE, HttpService:JSONEncode({rememberKeyEnabled=S.rememberKeyEnabled,isKeyCorrect=S.isKeyCorrect})) end end) end
local function saveTimeRewards()
    pcall(function()
        if type(writefile)=="function" then
            writefile(TIME_REWARDS_FILE,HttpService:JSONEncode({
                claimed=S.timeRewards.claimed,
                permanentKeyUnlocked=S.timeRewards.permanentKeyUnlocked==true,
                updatedAt=os.time()
            }))
        end
    end)
end
local function deleteKeyFile() pcall(function() if isfile and isfile(KEY_FILE) then delfile(KEY_FILE) end end) end
local function saveUserPlaylist()
    pcall(function()
        if writefile then
            if type(S.customPlaylists)~="table" then S.customPlaylists={} end
            if type(S.userPlaylist)=="table" then S.customPlaylists[S.selectedPlaylistName or "Default"]=S.userPlaylist end
            writefile(PLAYLIST_DATA_FILE, HttpService:JSONEncode({
                playlists=S.customPlaylists,
                selected=S.selectedPlaylistName or "Default"
            }))
        end
    end)
end

local function savePlaylistOrder()
    if not S.savePlaylistEnabled or not writefile then return end
    local order={}
    for _,song in ipairs(S.playlistSongs or {}) do
        if song and song.url then table.insert(order,song.url) end
    end
    pcall(function()
        local allOrders={}
        if readfile and isfile and isfile(PLAYLIST_ORDER_FILE) then
            local ok,old=pcall(function() return HttpService:JSONDecode(readfile(PLAYLIST_ORDER_FILE)) end)
            if ok and type(old)=="table" then
                allOrders=old
                -- Migrate the old single-array order format into Default.
                if #allOrders>0 then allOrders={Default=old} end
            end
        end
        allOrders[S.selectedPlaylistName or "Default"]=order
        writefile(PLAYLIST_ORDER_FILE, HttpService:JSONEncode(allOrders))
    end)
end

local function clearPlaylistOrder()
    pcall(function() if isfile and isfile(PLAYLIST_ORDER_FILE) then delfile(PLAYLIST_ORDER_FILE) end end)
end

local function applySavedPlaylistOrder()
    if not S.savePlaylistEnabled or not readfile or not isfile or not isfile(PLAYLIST_ORDER_FILE) then return end
    local ok, saved=pcall(function() return HttpService:JSONDecode(readfile(PLAYLIST_ORDER_FILE)) end)
    if not ok or type(saved)~="table" then return end
    if #saved==0 and type(saved[S.selectedPlaylistName or "Default"])=="table" then
        saved=saved[S.selectedPlaylistName or "Default"]
    elseif #saved==0 then
        return
    end
    local byUrl={}
    for _,song in ipairs(S.playlistSongs or {}) do byUrl[song.url]=song end
    local reordered={}
    local used={}
    for _,url in ipairs(saved) do
        local song=byUrl[url]
        if song and not used[url] then table.insert(reordered,song); used[url]=true end
    end
    for _,song in ipairs(S.playlistSongs or {}) do
        if song and not used[song.url] then table.insert(reordered,song); used[song.url]=true end
    end
    S.playlistSongs=reordered
end

-- ========== CLEAN SONG NAME ==========
local function cleanSongName(fn) if not fn then return "Unknown" end; fn=string.gsub(fn,"%.mp3$",""); fn=string.gsub(fn,"%.MP3$",""); fn=string.gsub(fn,"%%20"," "); return fn end

-- ========== UPDATE SLIDER COLORS ==========
local function updateSliderColors()
    local t=S.themes and (S.themes[S.currentTheme] or S.themes["Default"])
    local sliderColor=S.timeSliderBlue and ((t and t.timeSlider) or Color3.fromRGB(100,180,255)) or Color3.fromRGB(255,80,80)
    if S.TimeSlider then S.TimeSlider.BackgroundColor3=sliderColor end
    if S.MiniTimeSlider then S.MiniTimeSlider.BackgroundColor3=sliderColor end
    if S.ExtraTimeSlider then S.ExtraTimeSlider.BackgroundColor3=sliderColor end
end
local function updateSliderColorToggle() if not S.SliderColorToggle then return end; if S.timeSliderBlue then S.SliderColorToggle.BackgroundColor3=Color3.fromRGB(80,180,255); S.SliderColorToggle.Text="BLUE" else S.SliderColorToggle.BackgroundColor3=Color3.fromRGB(255,80,80); S.SliderColorToggle.Text="RED" end end

-- Continuous spectral drift for the Astro theme; stops automatically when another theme is selected.
if not S._astroAuraLoopStarted then
    S._astroAuraLoopStarted=true
    task.spawn(function()
        while isCurrentExecution() do
            if S.currentTheme=="Astro" and S.AstroMainGradient and S.AstroTitleGradient then
                pcall(function()
                    TweenService:Create(S.AstroMainGradient,TweenInfo.new(7,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Rotation=S.AstroMainGradient.Rotation+180}):Play()
                    TweenService:Create(S.AstroTitleGradient,TweenInfo.new(5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Rotation=S.AstroTitleGradient.Rotation+180}):Play()
                    if S.AstroTitleShine then TweenService:Create(S.AstroTitleShine,TweenInfo.new(6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Rotation=S.AstroTitleShine.Rotation+180}):Play() end
                    if S.AstroInnerStroke then TweenService:Create(S.AstroInnerStroke,TweenInfo.new(6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Transparency=0.38}):Play(); task.delay(2.5,function() if S.AstroInnerStroke then TweenService:Create(S.AstroInnerStroke,TweenInfo.new(6),{Transparency=0.52}):Play() end end) end
                    if S.AstroAuraStroke then
                        local nextColor=Color3.fromRGB(110,145,255)
                        TweenService:Create(S.AstroAuraStroke,TweenInfo.new(8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Color=nextColor,Thickness=3.2,Transparency=0.16}):Play()
                    end
                    if S.AstroAuraTitleStroke then
                        TweenService:Create(S.AstroAuraTitleStroke,TweenInfo.new(8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Thickness=2.2,Transparency=0.18}):Play()
                    end
                    for _,panel in ipairs({S.MiniFrame,S.ExtraMiniFrame,S.SettingsPanel,S.InfoPanel,S.SearchPanel,S.HistoryPanel,S.playingPanel,S.PluginPanel,S.InfoExtraFrame,S.YouTubeFrame,S.ServerHopperView,S.ServerHopperList}) do
                        local surfaceGradient=panel and panel:FindFirstChild("AstroSurfaceGradient")
                        if surfaceGradient then TweenService:Create(surfaceGradient,TweenInfo.new(12,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Rotation=surfaceGradient.Rotation+35}):Play() end
                    end
                end)
            end
            task.wait(12)
        end
    end)
end

-- ========== LOOP TOGGLE DISPLAY ==========
local function updateLoopToggleDisplay()
    if not S.LoopToggle then return end
    local t=S.themes[S.currentTheme] or S.themes["Default"]
    if S.mainLoopOn then
        S.LoopToggle.BackgroundColor3=t.loopOn or Color3.fromRGB(70,180,70)
        updateTranslatableText(S.LoopToggle, "🔁 LOOP: ON")
    else
        S.LoopToggle.BackgroundColor3=t.loopOff or Color3.fromRGB(130,130,130)
        updateTranslatableText(S.LoopToggle, "🔁 LOOP: OFF")
    end
end
local function updateExtraLoopButton()
    if not S.ExtraLoopImageButton then return end
    if S.loopState==0 then S.ExtraLoopImageButton.Image="rbxassetid://72571947341676"
    elseif S.loopState==1 then S.ExtraLoopImageButton.Image="rbxassetid://133261841375114"
    elseif S.loopState==2 then S.ExtraLoopImageButton.Image="rbxassetid://70388482182322" end
end

-- ========== APPLY THEME ==========
local function applyTheme(tn)
    local wasAstro=S.currentTheme=="Astro"
    if wasAstro and tn~="Astro" and S._AstroSavedColors then
        for obj,props in pairs(S._AstroSavedColors) do
            if obj and obj.Parent then
                for prop,value in pairs(props) do pcall(function() obj[prop]=value end) end
            end
        end
        S._AstroSavedColors=nil
    end
    local t=S.themes[tn] or S.themes["Default"]; S.currentTheme=tn
    if not S.MainFrame then return end
    S.MainFrame.BackgroundColor3=t.mainBg; S.OutlineFrame.BackgroundColor3=t.mainBg; S.TitleBar.BackgroundColor3=t.titleBg; S.UIStroke.Color=t.outlineColor; S.ContentFrame.BackgroundTransparency=1
    -- Astro gets a layered gradient aura; all other themes remove the special overlay.
    if tn=="Astro" then
        if not S._AstroSavedColors then
            S._AstroSavedColors={}
            for _,root in ipairs({S.ScreenGui,S.MiniScreenGui,S.ExtraMiniScreenGui,S.YouTubeScreenGui}) do
                if root then
                    local objects={root}
                    for _,desc in ipairs(root:GetDescendants()) do table.insert(objects,desc) end
                    for _,obj in ipairs(objects) do
                        if obj:IsA("GuiObject") then
                            local props={}
                            for _,prop in ipairs({"BackgroundColor3","TextColor3","PlaceholderColor3","ImageColor3","ScrollBarImageColor3"}) do
                                local ok,value=pcall(function() return obj[prop] end)
                                if ok then props[prop]=value end
                            end
                            S._AstroSavedColors[obj]=props
                        end
                    end
                end
            end
        end
        -- Frosted-glass treatment: translucent shell, soft inner highlight and luminous title glass.
        S.MainFrame.BackgroundTransparency=0.10
        S.TitleBar.BackgroundTransparency=0.16
        if S.SettingsPanel then S.SettingsPanel.BackgroundTransparency=0.10 end
        if S.InfoPanel then S.InfoPanel.BackgroundTransparency=0.10 end
        if not S.AstroGlassStroke then
            S.AstroGlassStroke=Instance.new("UIStroke")
            S.AstroGlassStroke.Name="AstroGlassHighlight"
            S.AstroGlassStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            S.AstroGlassStroke.Parent=S.MainFrame
        end
        S.AstroGlassStroke.Color=Color3.fromRGB(220,245,255)
        S.AstroGlassStroke.Thickness=2.8
        S.AstroGlassStroke.Transparency=0.10
        for _,panel in ipairs({S.SettingsPanel,S.InfoPanel,S.SearchPanel,S.HistoryPanel}) do
            if panel and panel:IsA("GuiObject") then
                local glass=panel:FindFirstChild("AstroGlassWash")
                if not glass then
                    glass=Instance.new("Frame"); glass.Name="AstroGlassWash"; glass.Size=UDim2.fromScale(1,1)
                    glass.BackgroundColor3=Color3.fromRGB(205,230,255); glass.BackgroundTransparency=0.82
                    glass.BorderSizePixel=0; glass.ZIndex=math.max(1,panel.ZIndex+1); glass.Parent=panel
                    local corner=panel:FindFirstChildOfClass("UICorner")
                    if corner then local c=corner:Clone(); c.Parent=glass end
                    local grad=Instance.new("UIGradient"); grad.Rotation=115
                    grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(185,225,255)),ColorSequenceKeypoint.new(0.45,Color3.fromRGB(115,90,210)),ColorSequenceKeypoint.new(1,Color3.fromRGB(30,220,235))})
                    grad.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.45),NumberSequenceKeypoint.new(0.5,0.9),NumberSequenceKeypoint.new(1,0.5)}); grad.Parent=glass
                end
                glass.Active=false
            end
        end
        if not S.AstroMainGradient then S.AstroMainGradient=Instance.new("UIGradient"); S.AstroMainGradient.Name="AstroAuraGradient"; S.AstroMainGradient.Parent=S.MainFrame end
        S.AstroMainGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(8,12,36)),ColorSequenceKeypoint.new(0.22,Color3.fromRGB(43,24,96)),ColorSequenceKeypoint.new(0.48,Color3.fromRGB(16,72,112)),ColorSequenceKeypoint.new(0.72,Color3.fromRGB(53,29,104)),ColorSequenceKeypoint.new(1,Color3.fromRGB(7,27,51))})
        S.AstroMainGradient.Rotation=32
        S.AstroMainGradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.10),NumberSequenceKeypoint.new(0.5,0.035),NumberSequenceKeypoint.new(1,0.12)})
        if not S.AstroAuraStroke then S.AstroAuraStroke=Instance.new("UIStroke"); S.AstroAuraStroke.Name="AstroOuterAura"; S.AstroAuraStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; S.AstroAuraStroke.Parent=S.MainFrame end
        S.AstroAuraStroke.Color=Color3.fromRGB(63,211,255); S.AstroAuraStroke.Thickness=3.4; S.AstroAuraStroke.Transparency=0.08
        if not S.AstroAuraTitleStroke then S.AstroAuraTitleStroke=Instance.new("UIStroke"); S.AstroAuraTitleStroke.Name="AstroTitleAuraStroke"; S.AstroAuraTitleStroke.Parent=S.TitleBar end
        S.AstroAuraTitleStroke.Color=Color3.fromRGB(176,120,255); S.AstroAuraTitleStroke.Thickness=2.2; S.AstroAuraTitleStroke.Transparency=0.16
        if not S.AstroTitleGradient then S.AstroTitleGradient=Instance.new("UIGradient"); S.AstroTitleGradient.Name="AstroTitleAura"; S.AstroTitleGradient.Parent=S.TitleBar end
        S.AstroTitleGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(91,54,176)),ColorSequenceKeypoint.new(0.32,Color3.fromRGB(44,139,208)),ColorSequenceKeypoint.new(0.68,Color3.fromRGB(30,184,190)),ColorSequenceKeypoint.new(1,Color3.fromRGB(91,54,176))})
        S.AstroTitleGradient.Rotation=0
        S.TitleBar.BackgroundTransparency=0.04
        S.UIStroke.Thickness=2.8
        -- A second, softer inset rim gives Astro a layered holographic-glass edge.
        if not S.AstroInnerStroke then
            S.AstroInnerStroke=Instance.new("UIStroke")
            S.AstroInnerStroke.Name="AstroInnerGlassRim"
            S.AstroInnerStroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            S.AstroInnerStroke.Parent=S.MainFrame
        end
        S.AstroInnerStroke.Color=Color3.fromRGB(173,190,232)
        S.AstroInnerStroke.Thickness=1.2
        S.AstroInnerStroke.Transparency=0.48
        if not S.AstroTitleShine then
            S.AstroTitleShine=Instance.new("UIGradient")
            S.AstroTitleShine.Name="AstroTitlePrismShine"
            S.AstroTitleShine.Parent=S.TitleBar
        end
        S.AstroTitleShine.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(190,205,240)),
            ColorSequenceKeypoint.new(0.35,Color3.fromRGB(127,164,218)),
            ColorSequenceKeypoint.new(0.7,Color3.fromRGB(152,145,212)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(190,205,240))})
        S.AstroTitleShine.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.88),NumberSequenceKeypoint.new(0.5,0.96),NumberSequenceKeypoint.new(1,0.88)})
        S.AstroTitleShine.Rotation=90
    else
        S.MainFrame.BackgroundTransparency=0
        S.TitleBar.BackgroundTransparency=0
        if S.SettingsPanel then S.SettingsPanel.BackgroundTransparency=0 end
        if S.InfoPanel then S.InfoPanel.BackgroundTransparency=0 end
        if S.AstroGlassStroke then S.AstroGlassStroke:Destroy(); S.AstroGlassStroke=nil end
        if S.AstroMainGradient then S.AstroMainGradient:Destroy(); S.AstroMainGradient=nil end
        if S.AstroTitleGradient then S.AstroTitleGradient:Destroy(); S.AstroTitleGradient=nil end
        if S.AstroAuraStroke then S.AstroAuraStroke:Destroy(); S.AstroAuraStroke=nil end
        if S.AstroAuraTitleStroke then S.AstroAuraTitleStroke:Destroy(); S.AstroAuraTitleStroke=nil end
        if S.AstroInnerStroke then S.AstroInnerStroke:Destroy(); S.AstroInnerStroke=nil end
        if S.AstroTitleShine then S.AstroTitleShine:Destroy(); S.AstroTitleShine=nil end
        for _,panel in ipairs({S.SettingsPanel,S.InfoPanel,S.SearchPanel,S.HistoryPanel}) do
            if panel then local glass=panel:FindFirstChild("AstroGlassWash"); if glass then glass:Destroy() end end
        end
        for _,root in ipairs({S.ScreenGui,S.MiniScreenGui,S.ExtraMiniScreenGui,S.YouTubeScreenGui}) do
            if root then
                for _,obj in ipairs(root:GetDescendants()) do
                    if string.sub(obj.Name,1,5)=="Astro" then pcall(function() obj:Destroy() end) end
                end
            end
        end
    end
    if S.UrlContainer then S.UrlContainer.BackgroundColor3=t.inputBg end
    if S.PlayButton then S.PlayButton.BackgroundColor3=t.playColor end; if S.PauseButton then S.PauseButton.BackgroundColor3=t.pauseColor end
    if S.StopButton then S.StopButton.BackgroundColor3=t.stopColor end; if S.HistoryButton then S.HistoryButton.BackgroundColor3=t.historyColor end
    if S.MuteToggle then S.MuteToggle.BackgroundColor3=S.isGameMuted and t.muteOnColor or t.muteColor end
    if S.LoopToggle then updateLoopToggleDisplay() end
    if S.SearchButton then S.SearchButton.BackgroundColor3=t.searchColor end; if S.InfoButton then S.InfoButton.BackgroundColor3=t.infoColor end
    if S.SettingsButton then S.SettingsButton.BackgroundColor3=t.settingColor end; updateSliderColors()
    if S.TimeSliderBg then S.TimeSliderBg.BackgroundColor3=t.inputBg end
    if S.VolumeTextBox then S.VolumeTextBox.BackgroundColor3=Color3.fromRGB(60,60,70); S.VolumeTextBox.TextColor3=t.textColor end
    if S.StatusLabel then S.StatusLabel.TextColor3=t.textColor end; if S.TitleText then S.TitleText.TextColor3=t.textColor end
    if S.UrlTextBox then S.UrlTextBox.TextColor3=t.textColor end; if S.SecretKeyTextBox then S.SecretKeyTextBox.TextColor3=t.textColor end
    if S.SecretKeyContainer then S.SecretKeyContainer.BackgroundColor3=t.inputBg end
    if S.SettingsScrollFrame then S.SettingsScrollFrame.ScrollBarImageColor3=t.scrollBarColor end
    if S.SettingsTabRail then S.SettingsTabRail.ScrollBarImageColor3=t.scrollBarColor end
    if S.ConsoleScroll then S.ConsoleScroll.ScrollBarImageColor3=t.scrollBarColor end
    if S.SearchPanelStroke then
        S.SearchPanelStroke.Color=t.searchColor
        S.SearchPanelStroke.Thickness=3.5
        S.SearchPanelStroke.Transparency=0.5
    end
    if S.InfoPanelStroke then
        S.InfoPanelStroke.Color=t.infoColor
        S.InfoPanelStroke.Thickness=3.5
        S.InfoPanelStroke.Transparency=0.5
    end
    -- Extended theme coverage: reuse existing S. references only; no extra local GUI variables.
    if S.SearchPanel then S.SearchPanel.BackgroundColor3=t.mainBg end
    if S.InfoPanel then S.InfoPanel.BackgroundColor3=t.mainBg end
    if S.SettingsPanel then S.SettingsPanel.BackgroundColor3=t.mainBg end
    if S.HistoryPanel then S.HistoryPanel.BackgroundColor3=t.mainBg end
    if S.playingPanel then S.playingPanel.BackgroundColor3=t.mainBg end
    if S.SettingsPanelUIStroke then S.SettingsPanelUIStroke.Color=(tn=="Neon Light") and t.infoColor or t.outlineColor end
    if S.SearchTabsScroll then S.SearchTabsScroll.BackgroundColor3=t.inputBg end
    if S.InfoTabsScroll then S.InfoTabsScroll.BackgroundColor3=t.inputBg end
    if S.InfoExtraFrame then
        S.InfoExtraFrame.BackgroundColor3=t.mainBg
        S.InfoExtraFrame.ScrollBarImageColor3=t.scrollBarColor
    end
    if S.ExtraGameDetails then S.ExtraGameDetails.ScrollBarImageColor3=t.scrollBarColor end
    if S.ProfileDetails then
        S.ProfileDetails.BackgroundColor3=t.mainBg
        S.ProfileDetails.ScrollBarImageColor3=t.scrollBarColor
    end
    if S.ProfileDetailHeader then S.ProfileDetailHeader.BackgroundColor3=t.titleBg end
    if S.ProfileDetailImage then S.ProfileDetailImage.BackgroundColor3=t.inputBg end
    if S.ProfileDetailRows then
        for key,row in pairs(S.ProfileDetailRows) do
            if row and row.Parent then
                row.BackgroundColor3=t.inputBg
                row.TextColor3=(key=="Account ID") and t.infoColor or t.labelColor
            end
        end
    end
    if S.UserProfileCard then S.UserProfileCard.BackgroundColor3=t.inputBg end
    if S.UserProfileThumbnail then S.UserProfileThumbnail.BackgroundColor3=t.mainBg end
    if S.ProfileDisplayName then S.ProfileDisplayName.TextColor3=t.textColor end
    if S.ProfileDisplayHint then S.ProfileDisplayHint.TextColor3=t.infoColor end
    if S.ProfileDetailHeader then
        for _,obj in ipairs(S.ProfileDetailHeader:GetDescendants()) do
            if obj:IsA("TextLabel") then obj.TextColor3=t.textColor
            elseif obj:IsA("TextButton") then obj.BackgroundColor3=t.stopColor; obj.TextColor3=t.textColor end
        end
    end
    if S.ServerHopperCard then S.ServerHopperCard.BackgroundColor3=t.inputBg; S.ServerHopperCard.TextColor3=t.infoColor end
    if S.ServerHopperHint then S.ServerHopperHint.TextColor3=t.labelColor end
    if S.ServerHopperView then S.ServerHopperView.BackgroundColor3=t.mainBg end
    if S.ServerHopperHeader then S.ServerHopperHeader.BackgroundColor3=t.titleBg end
    if S.ServerHopperFooter then S.ServerHopperFooter.BackgroundColor3=t.titleBg end
    if S.ServerHopperList then S.ServerHopperList.ScrollBarImageColor3=t.scrollBarColor end
    if S.ServerHopperTitle then S.ServerHopperTitle.TextColor3=t.textColor; S.ServerHopperTitle.BackgroundColor3=t.inputBg end
    if S.ServerSortButton then S.ServerSortButton.BackgroundColor3=t.tabActive; S.ServerSortButton.TextColor3=t.textColor end
    if S.ServerRefreshButton then S.ServerRefreshButton.BackgroundColor3=t.inputBg; S.ServerRefreshButton.TextColor3=t.textColor end
    if S.ServerScrollToEdgeButton then S.ServerScrollToEdgeButton.BackgroundColor3=t.tabActive; S.ServerScrollToEdgeButton.TextColor3=t.textColor end
    if S.ServerCloseButton then S.ServerCloseButton.BackgroundColor3=t.stopColor end
    if S.ServerHopperStatus then S.ServerHopperStatus.TextColor3=t.labelColor end
    if S.ServerHopperRows then
        for _,row in ipairs(S.ServerHopperRows) do
            if row and row.Parent then
                if row:IsA("Frame") then row.BackgroundColor3=t.inputBg
                elseif row:IsA("TextButton") then row.BackgroundColor3=t.tabInactive; row.TextColor3=t.textColor end
                for _,child in ipairs(row:GetDescendants()) do
                    if child:IsA("TextLabel") then child.TextColor3=t.labelColor
                    elseif child:IsA("TextButton") then child.TextColor3=t.textColor end
                end
            end
        end
    end
    if S.InfoExtraTab then S.InfoExtraTab.TextColor3=t.textColor end
    if S.UpdVersionTabs then S.UpdVersionTabs.BackgroundColor3=t.inputBg end
    if S.SearchScrollFrame then S.SearchScrollFrame.BackgroundColor3=t.mainBg end
    if S.PlaylistScrollFrame then S.PlaylistScrollFrame.BackgroundColor3=t.mainBg end
    if S.SettingsScrollFrame then S.SettingsScrollFrame.BackgroundColor3=t.mainBg end
    if S.InfoDataScroll then S.InfoDataScroll.BackgroundColor3=t.mainBg end
    if S.UpdInfoScroll then S.UpdInfoScroll.BackgroundColor3=t.mainBg end
    if S.TimeLabel then S.TimeLabel.TextColor3=t.labelColor end
    if S.TitleText then S.TitleText.TextColor3=t.textColor end
    if S.SearchTextBox then S.SearchTextBox.BackgroundColor3=t.inputBg; S.SearchTextBox.TextColor3=t.textColor end
    if S.SecretKeyTextBox then S.SecretKeyTextBox.BackgroundColor3=t.inputBg end
    if S.PlaylistSettingsTabBtn then S.PlaylistSettingsTabBtn.TextColor3=t.textColor end
    -- Theme every control in Playlist Settings, including dynamically-created dropdown rows.
    if S.PlaylistSettingsFrame then
        S.PlaylistSettingsFrame.BackgroundColor3=t.mainBg
        S.PlaylistSettingsFrame.ScrollBarImageColor3=t.scrollBarColor
        for _,obj in ipairs(S.PlaylistSettingsFrame:GetDescendants()) do
            if obj:IsA("TextLabel") then obj.TextColor3=t.labelColor
            elseif obj:IsA("TextBox") then obj.BackgroundColor3=t.inputBg; obj.TextColor3=t.textColor; obj.PlaceholderColor3=t.labelColor
            elseif obj:IsA("TextButton") then obj.BackgroundColor3=t.inputBg; obj.TextColor3=t.textColor
            elseif obj:IsA("ScrollingFrame") then obj.BackgroundColor3=t.inputBg; obj.ScrollBarImageColor3=t.scrollBarColor
            elseif obj:IsA("Frame") and obj.BackgroundTransparency<1 then obj.BackgroundColor3=t.inputBg end
        end
        if S.AllowPlaylistTabDraggingToggle then
            S.AllowPlaylistTabDraggingToggle.BackgroundColor3=S.allowPlaylistTabDragging and t.tabActive or t.tabInactive
            S.AllowPlaylistTabDraggingToggle.TextColor3=t.textColor
        end
    end
    if S.SearchTabBtn and S.PlaylistTabBtn then
        S.SearchTabBtn.BackgroundColor3=S.currentSearchTab=="Search" and t.tabActive or t.tabInactive
        S.PlaylistTabBtn.BackgroundColor3=S.currentSearchTab=="Playlist" and t.tabActive or t.tabInactive
        if S.PlaylistSettingsTabBtn then S.PlaylistSettingsTabBtn.BackgroundColor3=S.currentSearchTab=="PlaylistSettings" and t.tabActive or t.tabInactive end
        if S.TimeRewardTabBtn then S.TimeRewardTabBtn.BackgroundColor3=S.currentSearchTab=="TimeReward" and t.tabActive or t.tabInactive end
        if S.SearchTabsScroll then S.SearchTabsScroll.ScrollBarImageColor3=t.scrollBarColor end
        if S.InfoTabsScroll then S.InfoTabsScroll.ScrollBarImageColor3=t.scrollBarColor end
        if S.UpdVersionTabs then S.UpdVersionTabs.ScrollBarImageColor3=t.scrollBarColor end
        if S.SearchScrollFrame then S.SearchScrollFrame.ScrollBarImageColor3=t.scrollBarColor end
        if S.PlaylistScrollFrame then S.PlaylistScrollFrame.ScrollBarImageColor3=t.scrollBarColor end
    end
    if S.MiniFrame then S.MiniFrame.BackgroundColor3=t.mainBg; S.MiniOutlineFrame.BackgroundColor3=t.mainBg; S.MiniUIStroke.Color=t.outlineColor end
    if S.ExtraMiniFrame then
        S.ExtraMiniFrame.BackgroundColor3=t.mainBg
        local extraStroke=S.ExtraMiniFrame:FindFirstChild("ThemeStroke")
        if not extraStroke then extraStroke=Instance.new("UIStroke"); extraStroke.Name="ThemeStroke"; extraStroke.Parent=S.ExtraMiniFrame end
        extraStroke.Color=t.outlineColor
        extraStroke.Thickness=(tn=="Neon Light") and 1.8 or 1
        extraStroke.Transparency=(tn=="Neon Light") and 0.12 or 0.45
    end
    -- Astro treatment extends to every player surface, not only the main window.
    if tn=="Astro" then
        local astroPanels={S.MiniFrame,S.ExtraMiniFrame,S.SettingsPanel,S.InfoPanel,S.SearchPanel,
            S.HistoryPanel,S.playingPanel,S.PluginPanel,S.InfoExtraFrame,S.TimeRewardFrame,S.ConsoleScroll,
            S.ExtraGameDetails,S.ProfileDetails,S.YouTubeFrame,S.ServerHopperView,S.ServerHopperList}
        for _,panel in ipairs(astroPanels) do
            if panel and panel.Parent and panel:IsA("GuiObject") then
                panel.BackgroundColor3=Color3.fromRGB(10,8,34)
                if panel:IsA("ScrollingFrame") then
                    panel.ScrollBarImageColor3=Color3.fromRGB(0,225,255)
                    panel.ScrollBarImageTransparency=0
                end
                local stroke=panel:FindFirstChild("AstroPanelAura")
                if not stroke then
                    stroke=Instance.new("UIStroke")
                    stroke.Name="AstroPanelAura"
                    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                    stroke.Parent=panel
                end
                stroke.Color=Color3.fromRGB(79,211,255)
                stroke.Thickness=2.4
                stroke.Transparency=0.08
                local surfaceGradient=panel:FindFirstChild("AstroSurfaceGradient")
                if not surfaceGradient then
                    surfaceGradient=Instance.new("UIGradient")
                    surfaceGradient.Name="AstroSurfaceGradient"
                    surfaceGradient.Parent=panel
                end
                surfaceGradient.Rotation=35
                surfaceGradient.Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,Color3.fromRGB(53,24,119)),
                    ColorSequenceKeypoint.new(0.34,Color3.fromRGB(25,55,139)),
                    ColorSequenceKeypoint.new(0.68,Color3.fromRGB(9,112,137)),
                    ColorSequenceKeypoint.new(1,Color3.fromRGB(76,31,139))
                })
                surfaceGradient.Transparency=NumberSequence.new({
                    NumberSequenceKeypoint.new(0,0.12),
                    NumberSequenceKeypoint.new(0.55,0.04),
                    NumberSequenceKeypoint.new(1,0.14)
                })
            end
        end
        -- Richer Astro gradients on profile, experience, and Server Hopper cards.
        for _,surface in ipairs({S.UserProfileCard,S.ServerHopperCard,S.ServerHopperHeader,
            S.ServerHopperFooter,S.ExperienceDetailsHeader,S.ProfileDetailHeader}) do
            if surface and surface.Parent then
                local gradient=surface:FindFirstChild("AstroAccentGradient")
                if not gradient then gradient=Instance.new("UIGradient"); gradient.Name="AstroAccentGradient"; gradient.Parent=surface end
                gradient.Rotation=18
                gradient.Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,Color3.fromRGB(112,43,196)),
                    ColorSequenceKeypoint.new(0.42,Color3.fromRGB(39,105,218)),
                    ColorSequenceKeypoint.new(0.72,Color3.fromRGB(12,177,190)),
                    ColorSequenceKeypoint.new(1,Color3.fromRGB(145,48,192))
                })
                gradient.Transparency=NumberSequence.new({
                    NumberSequenceKeypoint.new(0,0.00),
                    NumberSequenceKeypoint.new(0.55,0.06),
                    NumberSequenceKeypoint.new(1,0.00)
                })
            end
        end
        -- Keep each control's semantic color (play, stop, mute, tabs, etc.);
        -- Astro's palette and panel surfaces provide the theme without flattening buttons.
        for _,root in ipairs({S.ScreenGui,S.MiniScreenGui,S.ExtraMiniScreenGui,S.YouTubeScreenGui}) do
            if root then
                for _,obj in ipairs(root:GetDescendants()) do
                    if obj:IsA("TextBox") then
                        obj.BackgroundColor3=Color3.fromRGB(25,28,53)
                        obj.TextColor3=Color3.fromRGB(240,242,255)
                        obj.PlaceholderColor3=Color3.fromRGB(164,174,207)
                    end
                end
            end
        end
        if S.YouTubeFrame then
            S.YouTubeFrame.BackgroundColor3=Color3.fromRGB(8,5,28)
            local ys=S.YouTubeFrame:FindFirstChild("AstroYouTubeAura")
            if not ys then ys=Instance.new("UIStroke"); ys.Name="AstroYouTubeAura"; ys.Parent=S.YouTubeFrame end
            ys.Color=Color3.fromRGB(0,235,255); ys.Thickness=2.5; ys.Transparency=0.08
        end
    else
        for _,panel in ipairs({S.MiniFrame,S.ExtraMiniFrame,S.SettingsPanel,S.InfoPanel,S.SearchPanel,
            S.HistoryPanel,S.playingPanel,S.PluginPanel,S.InfoExtraFrame,S.TimeRewardFrame,S.ConsoleScroll,
            S.ExtraGameDetails,S.ProfileDetails,S.YouTubeFrame,S.ServerHopperView,S.ServerHopperList}) do
            if panel and panel.Parent then
                local stroke=panel:FindFirstChild("AstroPanelAura")
                if stroke then stroke:Destroy() end
                local surfaceGradient=panel:FindFirstChild("AstroSurfaceGradient")
                if surfaceGradient then surfaceGradient:Destroy() end
            end
        end
        if S.YouTubeFrame then
            local ys=S.YouTubeFrame:FindFirstChild("AstroYouTubeAura")
            if ys then ys:Destroy() end
        end
        for _,surface in ipairs({S.UserProfileCard,S.ServerHopperCard,S.ServerHopperHeader,
            S.ServerHopperFooter,S.ExperienceDetailsHeader,S.ProfileDetailHeader}) do
            if surface and surface.Parent then
                local gradient=surface:FindFirstChild("AstroAccentGradient")
                if gradient then gradient:Destroy() end
            end
        end
        if S.ServerHopperRows then
            for _,row in ipairs(S.ServerHopperRows) do
                if row and row.Parent then
                    local gradient=row:FindFirstChild("AstroServerCardGradient")
                    if gradient then gradient:Destroy() end
                end
            end
        end
    end
    -- Preserve the original outline sizing across themes.
    if S.UIStroke then S.UIStroke.Thickness=3 end
    if S.SearchPanelStroke then S.SearchPanelStroke.Thickness=3.5; S.SearchPanelStroke.Transparency=0.5 end
    if S.InfoPanelStroke then S.InfoPanelStroke.Thickness=3.5; S.InfoPanelStroke.Transparency=0.5 end
    if S.MiniSongLabel then S.MiniSongLabel.TextColor3=t.textColor end
    if S.MiniTimeLabel then S.MiniTimeLabel.TextColor3=t.labelColor end
    if S.VolumeLabel then S.VolumeLabel.TextColor3=t.labelColor end; if S.SpeedLabel then S.SpeedLabel.TextColor3=t.labelColor end
    if S.SpeedTextBox then S.SpeedTextBox.TextColor3=t.textColor; S.SpeedTextBox.Text=string.format("%.2f",tonumber(S.currentSpeed) or 1).."x" end
    if S.VolumeTextBox then S.VolumeTextBox.TextColor3=t.textColor; S.VolumeTextBox.Text=string.format("%.2f",tonumber(S.currentVolume) or 1) end
    if S.SpeedDownButton then S.SpeedDownButton.BackgroundColor3=t.speedBtnColor end; if S.SpeedUpButton then S.SpeedUpButton.BackgroundColor3=t.speedBtnColor end
    if S.showButton then
        S.showButton.BackgroundColor3=t.mainBg
        S.showButton.TextColor3=t.textColor
    end
    if S.showButtonStroke then S.showButtonStroke.Color=t.outlineColor end
    if S.saveThemeEnabled then saveSettings() end
end

-- ========== FORMAT TIME ==========
local function formatTime(s) if s<0 then s=0 end; return string.format("%d:%02d",math.floor(s/60),math.floor(s%60)) end
S.rainbowColorList={Color3.fromRGB(255,50,50),Color3.fromRGB(255,150,50),Color3.fromRGB(255,255,50),Color3.fromRGB(50,255,50),Color3.fromRGB(50,150,255),Color3.fromRGB(150,50,255),Color3.fromRGB(255,50,255)}

-- ========== OLD-STYLE SMOOTH RAINBOW ANIMATION ==========
local function startRainbowAnimation()
    S.rainbowAnimation=(tonumber(S.rainbowAnimation) or 0)+1
    local token=S.rainbowAnimation
    task.spawn(function()
        local ci=1
        while S.rainbowAnimation==token and S.TimeLabel and S.TimeLabel.Parent do
            if S.currentSongName~="" then
                local c=S.rainbowColorList[ci]
                if S._rainbowTweens then
                    for _,tw in ipairs(S._rainbowTweens) do pcall(function() tw:Cancel() end) end
                end
                S._rainbowTweens={}
                local targets={S.TimeLabel,S.MiniSongLabel}
                for _,label in ipairs(targets) do
                    if label and label.Parent and label.Text~="" then
                        local tw=TweenService:Create(label,TweenInfo.new(1.15,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{TextColor3=c})
                        table.insert(S._rainbowTweens,tw); tw:Play()
                    end
                end
                ci=ci%#S.rainbowColorList+1
            end
            task.wait(1.15)
        end
    end)
end

local function stopRainbowAnimation()
    S.rainbowAnimation=(tonumber(S.rainbowAnimation) or 0)+1
    if S._rainbowTweens then
        for _,tw in ipairs(S._rainbowTweens) do pcall(function() tw:Cancel() end) end
        S._rainbowTweens=nil
    end
end

-- ========== SOUND FUNCTIONS ==========
local function updateSpeedDisplay()
    S.currentSpeed=tonumber(S.currentSpeed) or 1.0
    if S.SpeedTextBox then S.SpeedTextBox.Text=string.format("%.2f",S.currentSpeed).."x" end
    if S.SpeedLabel then S.SpeedLabel.Text="Speed: "..string.format("%.2f",S.currentSpeed).."x" end
end

local function getSoundEffectSpeedMultiplier(effectName)
    for _, preset in ipairs(S.soundEffectPresets or {}) do
        if preset.name == effectName then
            return tonumber(preset.speed) or 1
        end
    end
    return 1
end

local function cleanAllEffects()
    if S.currentSound then
        pcall(function()
            for _, v in pairs(S.currentSound:GetChildren()) do
                if v:IsA("SoundEffect") then
                    v:Destroy()
                end
            end
        end)
    end
end

local function applySoundEffect(effectName)
    local effect=nil
    for _,e in ipairs(S.soundEffectPresets) do if e.name==effectName then effect=e; break end end
    if not effect then effect=S.soundEffectPresets[1]; effectName="Default" end
    S.currentSoundEffect=effectName
    cleanAllEffects()
    if S.currentSound then
        S.currentSound.PlaybackSpeed=math.clamp((tonumber(S.currentSpeed) or 1) * (tonumber(effect.speed) or 1),0.05,10)
    end
    if effectName=="Default" then
        updateSpeedDisplay()
        savePlaybackState()
        return
    end
    if S.currentSound then
        if effect.bass~=1 or effect.treble~=1 then
            pcall(function()
                local eq=Instance.new("EqualizerSoundEffect")
                eq.Parent=S.currentSound
                eq.LowGain=math.clamp((effect.bass-1)*8,-12,12)
                eq.MidGain=math.clamp(((effect.bass+effect.treble)/2-1)*5,-8,8)
                eq.HighGain=math.clamp((effect.treble-1)*8,-12,12)
            end)
        end
        if effect.reverb and effect.reverb>0 then
            pcall(function()
                local r=Instance.new("ReverbSoundEffect")
                r.Parent=S.currentSound
                r.DryLevel=math.clamp(-1-(effect.reverb*2),-8,0)
                r.WetLevel=math.clamp(-34+(effect.reverb*34),-34,-2)
                r.DecayTime=math.clamp(effect.decay or (1.5+effect.reverb*5),0.1,20)
                r.Density=math.clamp(effect.density or 0.7,0,1)
                r.Diffusion=math.clamp(effect.diffusion or 0.75,0,1)
            end)
        end
        if effect.echo and effect.echo>0 then
            pcall(function()
                local e=Instance.new("EchoSoundEffect")
                e.Parent=S.currentSound
                e.DryLevel=math.clamp(-1-(effect.echo*2),-8,0)
                e.WetLevel=math.clamp(-38+(effect.echo*38),-38,-4)
                e.Delay=math.clamp(0.08+(effect.echo*0.45),0.05,1)
                e.Feedback=math.clamp(effect.echo*0.55,0,0.6)
            end)
        end
        if effect.chorus and effect.chorus>0 then
            pcall(function()
                local c=Instance.new("ChorusSoundEffect")
                c.Parent=S.currentSound
                c.Mix=math.clamp(effect.chorus,0,1)
                c.Depth=math.clamp(0.12+effect.chorus*0.35,0,1)
                c.Rate=math.clamp(0.35+effect.chorus*0.8,0.1,5)
            end)
        end
        if effect.tremolo and effect.tremolo>0 then
            pcall(function()
                local tr=Instance.new("TremoloSoundEffect")
                tr.Parent=S.currentSound
                tr.Depth=math.clamp(effect.tremolo,0,1)
                tr.Duty=0.5
                tr.Frequency=math.clamp(effect.tremoloRate or 0.45,0.1,20)
            end)
        end
    end
    updateSpeedDisplay()
    savePlaybackState()
end

local function updateSoundEffectList()
    if not S.soundEffectScrollFrame then return end
    for _, c in pairs(S.soundEffectScrollFrame:GetChildren()) do
        if c.Name=="EffectItem" then c:Destroy() end
    end

    local descriptions = {
        ["Default"]="Original playback",
        ["Bass Boost"]="Heavy low-end",
        ["Treble Boost"]="Bright high-end",
        ["Concert Hall"]="Large room ambience",
        ["Nightcore"]="Fast + bright",
        ["Slowed+Reverb"]="Slow + spacious",
        ["8D Audio"]="Wide echo effect",
        ["Vaporwave"]="Slow + warm",
        ["Lo-Fi"]="Soft + filtered",
        ["Chipmunk"]="High-speed pitch",
        ["Deep Voice"]="Low-speed pitch",
        ["Radio"]="Telephone/radio tone",
        ["Underwater"]="Muffled + echo",
        ["Stadium"]="Big venue sound",
        ["Jazz Club"]="Warm room sound",
        ["Phone"]="Narrow phone-like tone",
        ["Cinematic"]="Deep + spacious",
        ["Dreamy"]="Soft + floaty",
        ["Game Boy"]="Bright retro tone",
        ["Bass Punch"]="Extra punchy bass",
        ["Wide Echo"]="Strong spacious echo",
        ["Idk"]="Maybe it's working sometimes",
    }

    local th=0
    for _, effect in ipairs(S.soundEffectPresets) do
        local item=Instance.new("Frame")
        item.Name="EffectItem"
        item.Size=UDim2.new(1,-5,0,44)
        item.Position=UDim2.new(0,2,0,th)
        item.BackgroundColor3=S.currentSoundEffect==effect.name and Color3.fromRGB(55,75,65) or Color3.fromRGB(45,45,55)
        item.BorderSizePixel=0
        item.Parent=S.soundEffectScrollFrame
        Instance.new("UICorner",item).CornerRadius=UDim.new(0,7)

        local accent=Instance.new("Frame")
        accent.Size=UDim2.new(0,3,1,-10)
        accent.Position=UDim2.new(0,3,0,5)
        accent.BackgroundColor3=S.currentSoundEffect==effect.name and Color3.fromRGB(100,210,130) or Color3.fromRGB(80,130,200)
        accent.BorderSizePixel=0
        accent.Parent=item
        Instance.new("UICorner",accent).CornerRadius=UDim.new(1,0)

        local nameLabel=Instance.new("TextLabel")
        nameLabel.Size=UDim2.new(1,-78,0,19)
        nameLabel.Position=UDim2.new(0,12,0,4)
        nameLabel.BackgroundTransparency=1
        nameLabel.Text=effect.name
        nameLabel.TextColor3=Color3.fromRGB(255,255,255)
        nameLabel.Font=Enum.Font.GothamBold
        nameLabel.TextSize=11
        nameLabel.TextXAlignment=Enum.TextXAlignment.Left
        nameLabel.Parent=item

        local descLabel=Instance.new("TextLabel")
        descLabel.Size=UDim2.new(1,-78,0,16)
        descLabel.Position=UDim2.new(0,12,0,23)
        descLabel.BackgroundTransparency=1
        descLabel.Text=descriptions[effect.name] or "Custom"
        descLabel.TextColor3=Color3.fromRGB(155,155,175)
        descLabel.Font=Enum.Font.Gotham
        descLabel.TextSize=9
        descLabel.TextXAlignment=Enum.TextXAlignment.Left
        descLabel.Parent=item

        local useBtn=Instance.new("TextButton")
        useBtn.Size=UDim2.new(0,55,0,24)
        useBtn.Position=UDim2.new(1,-61,0,10)
        useBtn.BorderSizePixel=0
        useBtn.Font=Enum.Font.GothamBold
        useBtn.TextSize=9
        useBtn.TextColor3=Color3.fromRGB(255,255,255)
        useBtn.Parent=item
        Instance.new("UICorner",useBtn).CornerRadius=UDim.new(0,5)

        if S.currentSoundEffect==effect.name then
            useBtn.BackgroundColor3=Color3.fromRGB(80,180,100)
            useBtn.Text="USING"
        else
            useBtn.BackgroundColor3=Color3.fromRGB(80,130,200)
            useBtn.Text="USE"
        end

        local en=effect.name
        useBtn.MouseButton1Click:Connect(function()
            applySoundEffect(en)
            updateSoundEffectList()
        end)

        -- Small press animation.
        useBtn.MouseButton1Down:Connect(function()
            TweenService:Create(useBtn,TweenInfo.new(0.08),{Size=UDim2.new(0,51,0,22),Position=UDim2.new(1,-59,0,11)}):Play()
        end)
        useBtn.MouseButton1Up:Connect(function()
            TweenService:Create(useBtn,TweenInfo.new(0.08),{Size=UDim2.new(0,55,0,24),Position=UDim2.new(1,-61,0,10)}):Play()
        end)

        th=th+48
    end
    S.soundEffectScrollFrame.CanvasSize=UDim2.new(0,0,0,th+5)
end

local function updateTimeDisplay()
    if not S.currentSound then
        if S.TimeLabel then S.TimeLabel.Text="0:00 / 0:00"; S.TimeLabel.TextColor3=Color3.fromRGB(200,200,200) end
        if S.TimeSlider then S.TimeSlider.Size=UDim2.new(0,0,1,0) end; if S.MiniTimeLabel then S.MiniTimeLabel.Text="0:00 / 0:00" end
        if S.MiniTimeSlider then S.MiniTimeSlider.Size=UDim2.new(0,0,1,0) end; if S.ExtraTimeLabel then S.ExtraTimeLabel.Text="0:00 / 0:00" end
        if S.ExtraTimeSlider then S.ExtraTimeSlider.Size=UDim2.new(0,0,1,0) end
        if S.MiniPauseImageButton then S.MiniPauseImageButton.Image="rbxassetid://80704722265943" end
        if S.ExtraPauseImageButton then S.ExtraPauseImageButton.Image="rbxassetid://80704722265943" end
        return
    end
    local tp=S.currentSound.TimePosition; local tl=S.currentSound.TimeLength
    if tp~=tp then tp=0 end; if tl~=tl or tl<=0 then tl=1 end
    local timeText=formatTime(tp).." / "..formatTime(tl)
    if S.TimeLabel then S.TimeLabel.Text=S.currentSongName~="" and (timeText.."   "..S.currentSongName) or timeText end
    local frac=math.clamp(tp/tl,0,1)
    if S.TimeSlider then
        S.TimeSlider.Size=UDim2.new(frac,0,1,0)
        local knob=S.TimeSliderBg and S.TimeSliderBg:FindFirstChild("RealSliderKnob")
        if knob then knob.Position=UDim2.new(frac,0,0.5,0) end
    end
    if S.MiniTimeLabel then S.MiniTimeLabel.Text=timeText end
    if S.MiniTimeSlider then
        S.MiniTimeSlider.Size=UDim2.new(frac,0,1,0)
        local knob=S.MiniTimeSliderBg and S.MiniTimeSliderBg:FindFirstChild("RealSliderKnob")
        if knob then knob.Position=UDim2.new(frac,0,0.5,0) end
    end
    if S.MiniSongLabel and S.currentSongName~="" then S.MiniSongLabel.Text=S.currentSongName end
    
    local songEnded=(not S.isPlaying and not S.isPaused and not S.isLooping and not S.playlistLoopEnabled)
    if S.MiniPauseImageButton then 
        if songEnded then S.MiniPauseImageButton.Image="rbxassetid://110560238983134"
        else S.MiniPauseImageButton.Image=S.isPaused and "rbxassetid://110560238983134" or "rbxassetid://80704722265943" end
    end
    if S.ExtraTimeLabel then S.ExtraTimeLabel.Text=timeText end
    if S.ExtraTimeSlider then
        S.ExtraTimeSlider.Size=UDim2.new(frac,0,1,0)
        local extraBg=S.ExtraTimeSlider.Parent
        local knob=extraBg and extraBg:FindFirstChild("RealSliderKnob")
        if knob then knob.Position=UDim2.new(frac,0,0.5,0) end
    end
    if S.ExtraPauseImageButton then 
        if songEnded then S.ExtraPauseImageButton.Image="rbxassetid://110560238983134"
        else S.ExtraPauseImageButton.Image=S.isPaused and "rbxassetid://110560238983134" or "rbxassetid://80704722265943" end
    end
    if songEnded and S.currentSound then updateTranslatableText(S.PauseButton, "▶ RESUME") end
end

-- ========== SIMPLE AUTO SCROLL ==========
local function startAutoScroll(label)
    if not label then return end; local oldContainer=label:FindFirstChild("ScrollContainer"); if oldContainer then oldContainer:Destroy() end
    local songName=label.Text; if songName=="" then return end
    label.Text=""; label.TextTruncate=Enum.TextTruncate.None; label.ClipsDescendants=true
    local scrollContainer=Instance.new("Frame"); scrollContainer.Name="ScrollContainer"; scrollContainer.Size=UDim2.new(1,0,1,0); scrollContainer.Position=UDim2.new(0,0,0,0)
    scrollContainer.BackgroundTransparency=1; scrollContainer.ClipsDescendants=true; scrollContainer.Parent=label
    local innerText=Instance.new("TextLabel"); innerText.Name="InnerText"; innerText.BackgroundTransparency=1
    innerText.TextColor3=Color3.fromRGB(255,255,255); innerText.Font=Enum.Font.GothamBold; innerText.TextSize=11
    innerText.TextXAlignment=Enum.TextXAlignment.Left; innerText.TextYAlignment=Enum.TextYAlignment.Center; innerText.Parent=scrollContainer
    innerText.Text=songName; innerText.Size=UDim2.new(0,innerText.TextBounds.X+10,1,0); wait(0.1); innerText.Size=UDim2.new(0,innerText.TextBounds.X+10,1,0)
    spawn(function()
        while scrollContainer and scrollContainer.Parent do
            local textWidth=innerText.TextBounds.X; local containerWidth=scrollContainer.AbsoluteSize.X
            if textWidth>containerWidth and containerWidth>10 then
                innerText.Size=UDim2.new(0,textWidth+40,1,0); innerText.Position=UDim2.new(0,containerWidth,0,0); wait(0.8)
                if not scrollContainer.Parent then break end
                local endX=-textWidth-20; local distance=containerWidth-endX; local duration=distance/40
                local tween=TweenService:Create(innerText,TweenInfo.new(duration,Enum.EasingStyle.Linear,Enum.EasingDirection.Out),{Position=UDim2.new(0,endX,0,0)})
                tween:Play(); wait(duration+0.3)
            else innerText.Size=UDim2.new(1,-10,1,0); innerText.Position=UDim2.new(0,5,0,0); innerText.TextXAlignment=Enum.TextXAlignment.Center; wait(2) end
        end
    end)
end

-- ========== COMPLETED PLAY STATS ==========
local function loadMusicStats()
    local ok, data = pcall(function()
        if readfile and isfile and isfile(STATS_FILE) then
            return HttpService:JSONDecode(readfile(STATS_FILE))
        end
    end)
    if ok and type(data)=="table" then
        S.musicStats=data
    else
        S.musicStats={}
    end
end

local function saveMusicStats()
    pcall(function()
        if writefile then
            writefile(STATS_FILE, HttpService:JSONEncode(S.musicStats or {}))
        end
    end)
end

local function recordCompletedPlay(url, fileName)
    local key=tostring(url or fileName or "Unknown")
    local old=S.musicStats[key]
    if type(old)~="table" then
        old={name=cleanSongName(fileName), url=url or "", count=0}
        S.musicStats[key]=old
    end
    old.name=cleanSongName(fileName) or old.name or "Unknown"
    old.url=url or old.url or ""
    old.count=(tonumber(old.count) or 0)+1
    old.lastPlayed=os.time()
    saveMusicStats()
    if updateDataPanel then
        pcall(updateDataPanel)
    end
end

local function getTopMusicStats(limit)
    local list={}
    for _,entry in pairs(S.musicStats or {}) do
        if type(entry)=="table" and (tonumber(entry.count) or 0)>0 then
            table.insert(list, entry)
        end
    end
    table.sort(list,function(a,b)
        return (tonumber(a.count) or 0)>(tonumber(b.count) or 0)
    end)
    local result={}
    for i=1,math.min(limit or 3,#list) do
        result[i]=list[i]
    end
    return result
end

updateDataPanel = function()
    if not S.InfoDataFrame then return end
    for _,child in pairs(S.InfoDataFrame:GetChildren()) do
        if child.Name=="DataSongItem" then child:Destroy() end
    end
    local top=getTopMusicStats(3)
    if #top==0 then
        if S.DataEmptyLabel then
            S.DataEmptyLabel.Visible=true
            S.DataEmptyLabel.Text="No completed songs yet.\nA play is counted only when the song reaches Ended."
        end
    else
        if S.DataEmptyLabel then S.DataEmptyLabel.Visible=false end
        for i,entry in ipairs(top) do
            local item=Instance.new("Frame")
            item.Name="DataSongItem"
            item.Size=UDim2.new(1,-20,0,58)
            item.Position=UDim2.new(0,10,0,10+(i-1)*64)
            item.BackgroundColor3=Color3.fromRGB(50,55,62)
            item.BorderSizePixel=0
            item.Parent=S.InfoDataFrame
            Instance.new("UICorner",item).CornerRadius=UDim.new(0,7)
            local rank=Instance.new("TextLabel")
            rank.Size=UDim2.new(0,32,1,0)
            rank.Position=UDim2.new(0,5,0,0)
            rank.BackgroundTransparency=1
            rank.Text="#"..i
            if i==1 then
                rank.TextColor3=Color3.fromRGB(255,215,0) -- gold
            elseif i==2 then
                rank.TextColor3=Color3.fromRGB(192,192,192) -- silver
            else
                rank.TextColor3=Color3.fromRGB(150,95,45) -- brown
            end
            rank.Font=Enum.Font.GothamBold
            rank.TextSize=16
            rank.Parent=item
            local img=Instance.new("ImageLabel")
            img.Size=UDim2.new(0,46,0,46)
            img.Position=UDim2.new(0,38,0,6)
            img.BackgroundTransparency=1
            img.Image=""
            img.ScaleType=Enum.ScaleType.Crop
            img.ZIndex=3
            img.Parent=item
            Instance.new("UICorner",img).CornerRadius=UDim.new(0,4)
            for _,song in pairs(S.playlistSongs or {}) do
                if song.url==entry.url and song.imageAsset and song.imageAsset~="" then
                    img.Image=song.imageAsset
                    break
                end
            end
            local nameFrame=Instance.new("Frame")
            nameFrame.Size=UDim2.new(1,-92,0,25)
            nameFrame.Position=UDim2.new(0,92,0,6)
            nameFrame.BackgroundTransparency=1
            nameFrame.ClipsDescendants=true
            nameFrame.Parent=item
            local name=Instance.new("TextLabel")
            name.Size=UDim2.new(1,0,1,0)
            name.Position=UDim2.new(0,0,0,0)
            name.BackgroundTransparency=1
            name.Text=entry.name or "Unknown"
            name.TextColor3=Color3.fromRGB(255,255,255)
            name.TextXAlignment=Enum.TextXAlignment.Left
            name.Font=Enum.Font.GothamBold
            name.TextSize=12
            name.TextTruncate=Enum.TextTruncate.None
            name.Parent=nameFrame
            spawn(function()
                while nameFrame and nameFrame.Parent do
                    local textWidth=name.TextBounds.X
                    local containerWidth=nameFrame.AbsoluteSize.X
                    if textWidth>containerWidth and containerWidth>10 then
                        name.Size=UDim2.new(0,textWidth+40,1,0)
                        name.Position=UDim2.new(0,0,0,0)
                        wait(1)
                        local tween=TweenService:Create(name,TweenInfo.new(textWidth/40,Enum.EasingStyle.Linear),{Position=UDim2.new(0,-textWidth+containerWidth-20,0,0)})
                        tween:Play()
                        wait(textWidth/40+0.3)
                    else
                        name.Size=UDim2.new(1,0,1,0)
                        name.Position=UDim2.new(0,0,0,0)
                        wait(2)
                    end
                    if not nameFrame.Parent then break end
                end
            end)
            local plays=Instance.new("TextLabel")
            plays.Size=UDim2.new(0,75,0,22)
            plays.Position=UDim2.new(1,-82,0,18)
            plays.BackgroundTransparency=1
            plays.Text=tostring(entry.count or 0).." plays"
            plays.TextColor3=Color3.fromRGB(120,220,255)
            plays.Font=Enum.Font.GothamBold
            plays.TextSize=11
            plays.TextXAlignment=Enum.TextXAlignment.Right
            plays.Parent=item
        end
    end
    if S.DataLastUpdatedLabel then
        S.DataLastUpdatedLabel.Text="Updated: "..os.date("%H:%M:%S")
    end
end

local function setDataRefreshInterval(seconds)
    S.dataRefreshInterval=math.clamp(math.floor(seconds+0.5),5,60)
    if S.DataIntervalLabel then
        S.DataIntervalLabel.Text="Auto refresh: "..S.dataRefreshInterval.."s"
    end
    if S.DataIntervalFill then
        local frac=(S.dataRefreshInterval-5)/55
        S.DataIntervalFill.Size=UDim2.new(frac,0,1,0)
    end
    saveSettings()
end

-- ========== CORE FUNCTIONS ==========
local function loadCache() local s,r=pcall(function() if readfile and isfile and isfile(CACHE_FILE) then return HttpService:JSONDecode(readfile(CACHE_FILE)) end end); return s and r or {} end
local function saveCache() pcall(function() if writefile then writefile(CACHE_FILE,HttpService:JSONEncode(S.musicCache)) end end) end
local function loadHistory() local s,r=pcall(function() if readfile and isfile and isfile(HISTORY_FILE) then return HttpService:JSONDecode(readfile(HISTORY_FILE)) end end); return s and r or {} end
local function saveHistory() pcall(function() if writefile then writefile(HISTORY_FILE,HttpService:JSONEncode(S.downloadHistory)) end end) end
local function addToHistory(url,fn)
    for i,e in ipairs(S.downloadHistory) do if e.url==url then table.remove(S.downloadHistory,i); break end end
    table.insert(S.downloadHistory,1,{url=url,fileName=fn,timestamp=os.time(),date=os.date("%Y-%m-%d %H:%M:%S")})
    if #S.downloadHistory>50 then for i=51,#S.downloadHistory do S.downloadHistory[i]=nil end end; saveHistory()
end
local function removeFromHistory(idx) if S.downloadHistory[idx] then table.remove(S.downloadHistory,idx); saveHistory(); return true end; return false end

local function stopMusic() 
    if S.playlistCheckConnection then pcall(function() S.playlistCheckConnection:Disconnect() end); S.playlistCheckConnection=nil end
    if S.currentSound then pcall(function() S.currentSound:Stop(); S.currentSound:Destroy() end); S.currentSound=nil end
    S.isPlaying=false; S.isPaused=false; S.pausedTimePosition=0; S.currentSongName=""; S.currentMusicUrl=""; S.currentSoundFileName=""; S.currentPlaylistIndex=0
    savePlaybackState()
    stopRainbowAnimation()
    updateTranslatableText(S.PauseButton, "⏸ PAUSE")
    updateTranslatableText(S.PlayButton, "▶ PLAY")
    if S.playingSongLabel then S.playingSongLabel.Text='Now Playing: <font color="#888888">Nothing</font>' end
    if S.MinimizedSongLabel then S.MinimizedSongLabel.Text="Nothing playing" end
    if S.MinimizedArtwork then S.MinimizedArtwork.Image="" end
    if S.YoutubeMainImageButton then S.YouTubeArtworkLabel.Image="" end
    updateTimeDisplay() 
end

local function updateVolume(v)
    S.currentVolume=math.clamp(v,0,100)
    if S.VolumeTextBox then S.VolumeTextBox.Text=string.format("%.2f",S.currentVolume) end
    if S.VolumeLabel then S.VolumeLabel.Text="Volume: "..string.format("%.2f",S.currentVolume) end
    if S.currentSound then S.currentSound.Volume=S.currentVolume end
    savePlaybackState()
end
local function updateVolumeDisplayOnly()
    S.currentVolume=tonumber(S.currentVolume) or 1.0
    if S.VolumeTextBox then S.VolumeTextBox.Text=string.format("%.2f",S.currentVolume) end
    if S.VolumeLabel then S.VolumeLabel.Text="Volume: "..string.format("%.2f",S.currentVolume) end
    if S.currentSound then S.currentSound.Volume=S.currentVolume end
end
local function updateSpeed(s) 
    S.currentSpeed=math.clamp(s,0,100); updateSpeedDisplay()
    if S.currentSound then
        S.currentSound.PlaybackSpeed=math.clamp(S.currentSpeed * getSoundEffectSpeedMultiplier(S.currentSoundEffect),0.05,10)
    end
    savePlaybackState()
end

local function seekMusicBySeconds(delta)
    local sound=S.currentSound
    if not sound then return end
    local current=0
    local length=0
    pcall(function() current=sound.TimePosition; length=sound.TimeLength end)
    local target=current+(tonumber(delta) or 0)
    if length>0 and S.isLooping and target>=length-0.15 then
        target=0
        pcall(function() sound.TimePosition=0 end)
        if S.isPaused then
            S.pausedTimePosition=0
        else
            pcall(function() sound:Play() end)
            S.isPlaying=true
            S.isPaused=false
            S.pausedTimePosition=0
        end
    else
        if length>0 then target=math.clamp(target,0,math.max(0,length-0.08))
        else target=math.max(0,target) end
        pcall(function() sound.TimePosition=target end)
        if S.isPaused then S.pausedTimePosition=target end
    end
    updateTimeDisplay()
    savePlaybackState()
end

local function togglePause()
    if not S.currentSound then return end
    if S.isPaused then 
        S.currentSound.TimePosition=S.pausedTimePosition; S.currentSound:Resume(); S.isPaused=false; S.isPlaying=true
        updateTranslatableText(S.PauseButton, "⏸ PAUSE")
        updateTranslatableText(S.PlayButton, "▶ PLAY")
    elseif S.isPlaying then
        S.pausedTimePosition=S.currentSound.TimePosition; S.currentSound:Pause(); S.isPaused=true; S.isPlaying=false
        updateTranslatableText(S.PauseButton, "▶ RESUME")
        updateTranslatableText(S.PlayButton, "▶ PLAY")
    else
        S.currentSound.TimePosition=0; S.currentSound:Play(); S.isPlaying=true; S.isPaused=false
        updateTranslatableText(S.PauseButton, "⏸ PAUSE")
        updateTranslatableText(S.PlayButton, "▶ PLAY")
    end
    if S.YouTubeControls and S.YouTubeControls[6] then
        S.YouTubeControls[6].Image=S.isPaused and "rbxassetid://119936293795425" or "rbxassetid://110232191351528"
    end
    if S.MinimizedPauseButton then S.MinimizedPauseButton.Image=S.isPaused and "rbxassetid://110560238983134" or "rbxassetid://80704722265943" end
    updateTimeDisplay()
    savePlaybackState()
end

local function setupPlaylistLoop()
    if not S.playlistLoopEnabled then if S.playlistCheckConnection then pcall(function() S.playlistCheckConnection:Disconnect() end); S.playlistCheckConnection=nil end end
end

local function playMusicFromUrl(url, fn, playlistIdx)
    if not isCurrentExecution() then return false end
    S._playRequestId=(tonumber(S._playRequestId) or 0)+1
    local playRequestId=S._playRequestId
    local newIndex=playlistIdx or 0
    if S.currentSound then pcall(function() S.currentSound:Stop(); S.currentSound:Destroy() end); S.currentSound=nil end
    if S.playlistCheckConnection then pcall(function() S.playlistCheckConnection:Disconnect() end); S.playlistCheckConnection=nil end
    S.isPlaying=false; S.isPaused=false; S.pausedTimePosition=0
    S.currentSongName=cleanSongName(fn); S.currentMusicUrl=url; S.currentSoundFileName=fn or "audio.mp3"; S.currentPlaylistIndex=newIndex
    
    updateTranslatableText(S.StatusLabel, "⏬ Loading...")
    if S.StatusLabel then S.StatusLabel.TextColor3=Color3.fromRGB(255,200,100) end
    if S.MiniSongLabel then S.MiniSongLabel.Text=S.currentSongName end
    updateTranslatableText(S.PauseButton, "⏸ PAUSE")
    updateTranslatableText(S.PlayButton, "▶ PLAY")
    if S.playingSongLabel and S.playingTabOpen then S.playingSongLabel.Text='Now Playing: <font color="#ff9944">'..S.currentSongName..'</font>' end
    
    if S.TimeLabel and S.currentSongName~="" then stopRainbowAnimation(); startRainbowAnimation() end
    
    if S.ExtraSongLabel then pcall(function() local oldContainer=S.ExtraSongLabel:FindFirstChild("ScrollContainer"); if oldContainer then oldContainer:Destroy() end; S.ExtraSongLabel.Text=S.currentSongName; startAutoScroll(S.ExtraSongLabel) end) end
    if S.ExtraMiniImage and S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] then local img=S.playlistSongs[S.currentPlaylistIndex].imageAsset; S.ExtraMiniImage.Image=(img and img~="") and img or "" elseif S.ExtraMiniImage then S.ExtraMiniImage.Image="" end
    local currentArtwork=(S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] and S.playlistSongs[S.currentPlaylistIndex].imageAsset) or ""
    if S.YoutubeMainImageButton then S.YouTubeArtworkLabel.Image=(currentArtwork and currentArtwork~="") and currentArtwork or "" end
    if S.MinimizedArtwork then S.MinimizedArtwork.Image=(currentArtwork and currentArtwork~="") and currentArtwork or "" end
    if S.MinimizedSongLabel then S.MinimizedSongLabel.Text=S.currentSongName~="" and S.currentSongName or "Nothing playing" end
    if S.MinimizedPauseButton then S.MinimizedPauseButton.Image="rbxassetid://80704722265943" end
    if S.YouTubeControls and S.YouTubeControls[6] then S.YouTubeControls[6].Image="rbxassetid://110232191351528" end
    
    local function createAndPlaySound(soundId)
        if not isCurrentExecution() or playRequestId~=S._playRequestId then return false end
        -- Remove any orphaned player sounds before creating the single active track.
        for _,container in ipairs({workspace, SoundService}) do
            pcall(function()
                for _,obj in ipairs(container:GetDescendants()) do
                    if obj:IsA("Sound") and obj.Name=="MusicPlayerSound" then
                        obj:Stop(); obj:Destroy()
                    end
                end
            end)
        end
        if not isCurrentExecution() or playRequestId~=S._playRequestId then return false end
        local sound=Instance.new("Sound"); S.currentSound=sound; sound.Name="MusicPlayerSound"; sound.SoundId=soundId
        -- Only keep the exact saved track silent while its restore worker seeks.
        -- A new/manual track must always start at the selected volume.
        local restoringThisTrack = playbackRestoreInProgress and previousPlaybackState
            and url == previousPlaybackState.url
        sound.Volume=restoringThisTrack and 0 or S.currentVolume; sound.Looped=false; sound.PlaybackSpeed=S.currentSpeed
        -- Keep player audio out of Workspace so games that mute every Workspace
        -- Sound do not accidentally mute the music player too.
        local musicGroup=S.MusicPlayerSoundGroup
        if not musicGroup or not musicGroup.Parent then
            musicGroup=SoundService:FindFirstChild("BroMP3PlayerAudioGroup")
        end
        if not musicGroup or not musicGroup:IsA("SoundGroup") then
            musicGroup=Instance.new("SoundGroup")
            musicGroup.Name="BroMP3PlayerAudioGroup"
            musicGroup.Parent=SoundService
        end
        pcall(function() musicGroup.Volume=1 end)
        S.MusicPlayerSoundGroup=musicGroup
        pcall(function() sound.SoundGroup=musicGroup end)
        sound.Parent=SoundService

        local loopRestarting=false
        local lastLoopRestart=0
        local completionRecorded=false
        local lastObservedPosition=0
        local lastObservedAt=os.clock()
        local function markCompletedOnce()
            if completionRecorded then return end
            completionRecorded=true
            recordCompletedPlay(url,fn)
        end
        local function handleEnded()
            if S.currentSound~=sound then return end
            if S.isLooping and not S.isPaused and
                (loopRestarting or (os.clock()-lastLoopRestart)<0.3) then return end
            markCompletedOnce()
            if S.isLooping and not S.isPaused then
                loopRestarting=true; lastLoopRestart=os.clock()
                pcall(function() sound.TimePosition=0; sound:Play() end)
                completionRecorded=false
                S.isPlaying=true; S.isPaused=false; S.pausedTimePosition=0
                loopRestarting=false
                updateTimeDisplay()
                return
            end
            if S.playlistLoopEnabled and #S.playlistSongs>0 then
                local ni=S.currentPlaylistIndex+1; if ni>#S.playlistSongs then ni=1 end
                local song=S.playlistSongs[ni]
                if song then pcall(function() playMusicFromUrl(song.url,song.fileName,ni) end) end
            else
                S.isPlaying=false; S.isPaused=false
                updateTranslatableText(S.PauseButton, "▶ RESUME")
                if S.MiniPauseImageButton then S.MiniPauseImageButton.Image="rbxassetid://110560238983134" end
                if S.ExtraPauseImageButton then S.ExtraPauseImageButton.Image="rbxassetid://110560238983134" end
            end
        end
        sound.Ended:Connect(handleEnded)

        -- Independent script-managed loop watchdog; never relies on Sound.Looped.
        task.spawn(function()
            while S.currentSound==sound and sound.Parent do
                task.wait(0.04)
                if S.currentSound~=sound then break end
                local currentLength=sound.TimeLength
                local currentPosition=tonumber(sound.TimePosition) or 0
                local now=os.clock()
                -- Some Roblox clients reset TimePosition before Ended is delivered.
                -- Detect genuine forward playback reaching the final 0.35s as a fallback.
                if currentLength and currentLength>0 and not completionRecorded and
                    not S.isPaused and S.isPlaying and currentPosition>=currentLength-0.35 and
                    currentPosition>=lastObservedPosition and (now-lastObservedAt)<=0.35 then
                    markCompletedOnce()
                end
                if currentPosition+0.08<lastObservedPosition then
                    lastObservedAt=now
                elseif currentPosition>lastObservedPosition+0.01 then
                    lastObservedAt=now
                end
                lastObservedPosition=currentPosition
                if currentLength and currentLength>0 and not sound.IsPlaying and
                    not S.isPaused and S.isPlaying and currentPosition>=currentLength-0.12 and not completionRecorded then
                    handleEnded()
                end
                if S.isLooping and not S.isPaused and S.isPlaying then
                    local length=sound.TimeLength
                    if length>0 and sound.TimePosition>=length-0.12 and (os.clock()-lastLoopRestart)>0.3 then
                        loopRestarting=true; lastLoopRestart=os.clock()
                        pcall(function() sound.TimePosition=0; sound:Play() end)
                        completionRecorded=false
                        S.isPlaying=true; S.isPaused=false
                        loopRestarting=false
                    end
                end
            end
        end)

        applySoundEffect(S.currentSoundEffect or "Default")
        sound:Play()
        if not restoringThisTrack then
            pcall(function() sound.Volume = S.currentVolume end)
        end
        if restoringThisTrack then
            -- Let Roblox finish loading the asset while muted; the restore worker seeks
            -- first, then applies the saved paused/playing state and real volume.
            S.isPlaying=true; S.isPaused=false; S.pausedTimePosition=0
        else
            S.isPlaying=true; S.isPaused=false; S.pausedTimePosition=0
        end
        if S.StatusLabel then S.StatusLabel.Text="🎵 "..S.currentSongName; S.StatusLabel.TextColor3=Color3.fromRGB(100,255,100) end
        addToHistory(url,fn); updateTimeDisplay(); savePlaybackState(); return true
    end
    
    if S.musicCache[url] and S.musicCache[url].fileName then
        local cf=S.musicCache[url].fileName
        if isfile and isfile(cf) then return createAndPlaySound(getcustomasset(cf)) else S.musicCache[url]=nil; saveCache() end
    end
    
    local success,result=pcall(function() local d=game:HttpGet(url); local ts=os.time(); local cfn=CACHE_FOLDER.."/cache_"..ts..".mp3"; writefile(cfn,d); S.musicCache[url]={fileName=cfn,timestamp=ts}; saveCache(); return getcustomasset(cfn) end)
    if success and result then return createAndPlaySound(result)
    else showNotification("Error","❌ Failed to load music!",3); S.currentSongName=""; stopMusic(); return false end
end

local function applyLoopState()
    -- Main Loop toggle represents single-track loop only; keep all loop indicators in sync.
    S.loopState = S.mainLoopOn and 1 or 0
    S.isLooping = S.mainLoopOn == true
    S.playlistLoopEnabled = false
    if S.currentSound then S.currentSound.Looped = false end
    setupPlaylistLoop(); updateLoopToggleDisplay(); updateExtraLoopButton(); savePlaybackState()
end
local function applyExtraLoopState()
    S.loopState = math.clamp(tonumber(S.loopState) or 0, 0, 2)
    S.isLooping = S.loopState == 1
    S.playlistLoopEnabled = S.loopState == 2
    S.mainLoopOn = S.loopState == 1
    if S.currentSound then S.currentSound.Looped = false end
    setupPlaylistLoop(); updateLoopToggleDisplay(); updateExtraLoopButton(); savePlaybackState()
end

-- ========== REAL TIME SLIDER ==========
local function setSoundTimeFromX(sliderBg, x)
    if not sliderBg or not sliderBg.Parent or not S.currentSound then return end
    local length=S.currentSound.TimeLength
    if not length or length<=0 then return end

    local width=sliderBg.AbsoluteSize.X
    if width<=0 then return end

    local frac=math.clamp((x-sliderBg.AbsolutePosition.X)/width,0,1)
    S.currentSound.TimePosition=frac*length
    if S.isPaused then
        S.pausedTimePosition=S.currentSound.TimePosition
    end
    updateTimeDisplay()
end

local function setupRealTimeSlider(sliderBg, fill, dragFlagName)
    if not sliderBg or not fill then return end

    -- Remove old transparent hitbox if this function is accidentally called twice.
    local old=sliderBg:FindFirstChild("RealSliderHitbox")
    if old then old:Destroy() end
    local oldKnob=sliderBg:FindFirstChild("RealSliderKnob")
    if oldKnob then oldKnob:Destroy() end

    sliderBg.Active=true

    local knob=Instance.new("Frame")
    knob.Name="RealSliderKnob"
    knob.Size=UDim2.new(0,10,0,10)
    knob.AnchorPoint=Vector2.new(0.5,0.5)
    knob.Position=UDim2.new(0,0,0.5,0)
    knob.BackgroundColor3=Color3.fromRGB(245,245,245)
    knob.BorderSizePixel=0
    knob.ZIndex=8
    knob.Parent=sliderBg
    Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)

    local stroke=Instance.new("UIStroke")
    stroke.Thickness=1
    stroke.Color=Color3.fromRGB(120,120,130)
    stroke.Parent=knob

    local hitbox=Instance.new("TextButton")
    hitbox.Name="RealSliderHitbox"
    hitbox.Size=UDim2.new(1,0,1,12)
    hitbox.Position=UDim2.new(0,0,0,-6)
    hitbox.BackgroundTransparency=1
    hitbox.BorderSizePixel=0
    hitbox.Text=""
    hitbox.AutoButtonColor=false
    hitbox.ZIndex=10
    hitbox.Parent=sliderBg

    local function beginDrag(input)
        S[dragFlagName]=true
        S.activeTimeSlider=sliderBg
        TweenService:Create(knob,TweenInfo.new(0.12,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.new(0,20,0,20)}):Play()
        setSoundTimeFromX(sliderBg,input.Position.X)
    end

    hitbox.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            beginDrag(input)
        end
    end)

    hitbox.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            S[dragFlagName]=false
            TweenService:Create(knob,TweenInfo.new(0.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,10,0,10)}):Play()
            if S.activeTimeSlider==sliderBg then
                S.activeTimeSlider=nil
            end
        end
    end)

    knob.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            beginDrag(input)
        end
    end)

    knob.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            S[dragFlagName]=false
            TweenService:Create(knob,TweenInfo.new(0.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(0,10,0,10)}):Play()
            if S.activeTimeSlider==sliderBg then
                S.activeTimeSlider=nil
            end
        end
    end)

    sliderBg:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if knob and knob.Parent and S.currentSound then
            local length=S.currentSound.TimeLength
            if length and length>0 then
                local frac=math.clamp(S.currentSound.TimePosition/length,0,1)
                knob.Position=UDim2.new(frac,0,0.5,0)
            end
        end
    end)
end

-- ========== PLAYLIST ==========
loadPlaylist = function()
    S.playlistSongs={}

    if type(S.customPlaylists)~="table" then S.customPlaylists={} end
    if type(S.customPlaylists.Default)~="table" then S.customPlaylists.Default=S.userPlaylist or {} end
    if not S.selectedPlaylistName or S.selectedPlaylistName=="" then S.selectedPlaylistName="Default" end

    local selectedUser=S.customPlaylists[S.selectedPlaylistName]
    if type(selectedUser)~="table" then
        S.selectedPlaylistName="Default"
        selectedUser=S.customPlaylists.Default or {}
    end
    S.userPlaylist=selectedUser

    -- The remote PrimeMusic list is the Default playlist.
    if S.selectedPlaylistName=="Default" then
        local s,data=pcall(function() return game:HttpGet("https://raw.githubusercontent.com/Bro-broa3/PrimeMusic/refs/heads/main/Playlist") end)
        if s and data then
            local index=1
            for line in string.gmatch(data,"[^\r\n]+") do
                line=string.gsub(line,"^%s+",""); line=string.gsub(line,"%s+$","")
                if line~="" then
                    local commaPos=string.find(line," , "); local url,imageUrl="",""
                    if commaPos then url=string.sub(line,1,commaPos-1); imageUrl=string.sub(line,commaPos+3)
                    else commaPos=string.find(line,","); if commaPos then url=string.sub(line,1,commaPos-1); imageUrl=string.sub(line,commaPos+1) else url=line end end
                    url=string.gsub(url,"^%s+",""); url=string.gsub(url,"%s+$",""); imageUrl=string.gsub(imageUrl,"^%s+",""); imageUrl=string.gsub(imageUrl,"%s+$","")
                    if url~="" and string.find(url,".mp3") then
                        local fn="audio.mp3"; local pts=string.split(url,"/"); if #pts>0 and string.find(pts[#pts],".mp3") then fn=string.gsub(string.gsub(pts[#pts],"%%20"," "),"%%25","%%") end
                        local imageAsset=""; if imageUrl~="" then imageAsset=downloadImage(imageUrl,index) end
                        table.insert(S.playlistSongs,{url=url,fileName=fn,imageUrl=imageUrl,imageAsset=imageAsset,isDefault=true}); index=index+1
                    end
                end
            end
        end
    end

    for _,song in ipairs(selectedUser) do
        if type(song)=="table" and song.url then
            song.isDefault=false
            table.insert(S.playlistSongs,song)
        end
    end
    applySavedPlaylistOrder()
end
updateExtraMiniToggle = function()
    if not S.ExtraMiniToggle then return end
    S.isKeyCorrect = S.isKeyCorrect == true
    if not S.isKeyCorrect then S.ExtraMiniToggle.BackgroundColor3=Color3.fromRGB(180,80,80); S.ExtraMiniToggle.Text="LOCKED"; return end
    S.ExtraMiniToggle.BackgroundColor3=S.extraMiniPlayMode and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80)
    S.ExtraMiniToggle.Text=S.extraMiniPlayMode and "ON" or "OFF"
end

function checkSecretKey(input, isTimeRewardUnlock)
    if not isTimeRewardUnlock then
        local s,fetchedKey=pcall(function() return game:HttpGet("https://raw.githubusercontent.com/Bro-broa3/PrimeMusic/refs/heads/main/Key") end)
        if s and fetchedKey then fetchedKey=string.gsub(fetchedKey,"^%s+",""); fetchedKey=string.gsub(fetchedKey,"%s+$",""); S.secretKey=fetchedKey end
    end
    if isTimeRewardUnlock==true or input==S.secretKey then
        S.isKeyCorrect=true
        if S.InfoExtraTab then S.InfoExtraTab.Visible=true; S.InfoExtraTab.Text="🔓 EXTRA DATA" end
        if S.ExtraDataLockLabel then S.ExtraDataLockLabel.Visible=false end
        if S.ExtraGameImage then S.ExtraGameImage.Visible=true end
        if S.ExtraGameTitleCard then S.ExtraGameTitleCard.Visible=true end
        if S.UserProfileCard then S.UserProfileCard.Visible=true end
        if S.ServerHopperCard then S.ServerHopperCard.Visible=true end
        if S.TotalRuntimeCard then S.TotalRuntimeCard.Visible=true end
        if S.ExecutorInfoCard then S.ExecutorInfoCard.Visible=true end
        if S.ServerHopperRuntimeLabel then S.ServerHopperRuntimeLabel.Visible=true end
        if S.YouTubeModeToggle then S.YouTubeModeToggle.Text=S.youtubeModeEnabled and "ON" or "OFF" end
        S.SecretKeyTextBox.Text=""
        if updateExtraMiniToggle then updateExtraMiniToggle() end
        if S.rememberKeyEnabled or isTimeRewardUnlock==true then saveKeyState() end
        if loadPlaylist then loadPlaylist() end
        showNotification("GitHub MP3 Player","✅ Key correct!",3)
        updateSavePlaylistToggle()
        if S.PlaylistSettingsTabBtn then
            S.PlaylistSettingsTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70)
        end
        if S.PlaylistSettingsLockLabel then
            S.PlaylistSettingsLockLabel.Text="🔓 Playlist Settings unlocked"
            S.PlaylistSettingsLockLabel.TextColor3=Color3.fromRGB(100,210,130)
        end
        if S.isSearchOpen and S.currentSearchTab=="Playlist" then updatePlaylistDisplay() end
        return true
    else 
        S.SecretKeyTextBox.Text=""
        showNotification("GitHub MP3 Player","❌ Wrong key!",3)
        return false 
    end
end

function updatePlaylistDisplay()
    if not S.PlaylistScrollFrame then return end

    for _,c in pairs(S.PlaylistScrollFrame:GetChildren()) do
        if c.Name=="PlaylistItem" or c.Name=="AddMusicButton" or c.Name=="AddMusicPanel" then
            c:Destroy()
        end
    end

    if not S.isKeyCorrect then
        if S.PlaylistNoResultsLabel then
            S.PlaylistNoResultsLabel.Visible=true
            S.PlaylistNoResultsLabel.Text="Enter secret key!"
        end
        S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,0)
        return
    end

    -- A newly-created custom playlist is intentionally empty. Do not show a
    -- permanent Loading state; continue rendering the Add Music button/panel.
    if #S.playlistSongs==0 and S.selectedPlaylistName=="Default" then
        if S.PlaylistNoResultsLabel then
            S.PlaylistNoResultsLabel.Visible=true
            S.PlaylistNoResultsLabel.Text="Loading..."
        end
        S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,0)
        return
    end

    if S.PlaylistNoResultsLabel then S.PlaylistNoResultsLabel.Visible=false end
    local itemHeight=55
    local gap=4
    local th=0

    local function saveCurrentPlaylistOrder()
        local reordered={}
        local byUrl={}
        for _,song in ipairs(S.userPlaylist or {}) do
            byUrl[song.url]=song
        end

        for _,song in ipairs(S.playlistSongs) do
            if not song.isDefault and byUrl[song.url] then
                table.insert(reordered,byUrl[song.url])
            end
        end

        -- Preserve any local entries that were not represented in playlistSongs.
        for _,song in ipairs(S.userPlaylist or {}) do
            local found=false
            for _,ordered in ipairs(reordered) do
                if ordered.url==song.url then found=true break end
            end
            if not found then table.insert(reordered,song) end
        end

        S.userPlaylist=reordered
        if S.savePlaylistEnabled then saveUserPlaylist() end
    end

    local function animatePlaylistPositions(exceptIndex)
        local y=0
        for i,songFrame in ipairs(S.PlaylistScrollFrame:GetChildren()) do
            if songFrame.Name=="PlaylistItem" and songFrame:GetAttribute("PlaylistIndex") then
                local index=songFrame:GetAttribute("PlaylistIndex")
                if index~=exceptIndex then
                    local targetY=(index-1)*(itemHeight+gap)
                    TweenService:Create(
                        songFrame,
                        TweenInfo.new(0.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                        {Position=UDim2.new(0,5,0,targetY)}
                    ):Play()
                end
            end
        end
    end

    local function reorderPlaylist(fromIndex,toIndex)
        if fromIndex==toIndex or not S.playlistSongs[fromIndex] then return end

        local moved=table.remove(S.playlistSongs,fromIndex)
        table.insert(S.playlistSongs,toIndex,moved)

        if S.currentPlaylistIndex==fromIndex then
            S.currentPlaylistIndex=toIndex
        elseif fromIndex<toIndex and S.currentPlaylistIndex>fromIndex and S.currentPlaylistIndex<=toIndex then
            S.currentPlaylistIndex=S.currentPlaylistIndex-1
        elseif fromIndex>toIndex and S.currentPlaylistIndex>=toIndex and S.currentPlaylistIndex<fromIndex then
            S.currentPlaylistIndex=S.currentPlaylistIndex+1
        end

        if S.savePlaylistEnabled then savePlaylistOrder() end
        updatePlaylistDisplay()
    end

    -- Expose the current playlist reorder function to the global input-release
    -- safety handler. The function used to be local to updatePlaylistDisplay(),
    -- which caused "attempt to call a nil value" when releasing a drag.
    S.reorderPlaylist=S.reorderPlaylist or reorderPlaylist
    S.reorderPlaylist=reorderPlaylist

    for idx,song in ipairs(S.playlistSongs) do
        local item=Instance.new("Frame")
        item.Name="PlaylistItem"
        item.Size=UDim2.new(1,-10,0,itemHeight)
        item.Position=UDim2.new(0,5,0,th)
        item.BackgroundColor3=Color3.fromRGB(50,50,60)
        item.BorderSizePixel=0
        item.Parent=S.PlaylistScrollFrame
        item:SetAttribute("PlaylistIndex",idx)
        item.Active=true
        Instance.new("UICorner",item).CornerRadius=UDim.new(0,4)

        -- Entire row is the drag surface; no visible drag square/handle.
        item.Active=true
        item.Selectable=false
        local hasImage=song.imageAsset~=""
        local imageX=hasImage and 5 or 5
        if hasImage then
            local img=Instance.new("ImageLabel")
            img.Size=UDim2.new(0,42,0,42)
            img.Position=UDim2.new(0,5,0,6)
            img.BackgroundTransparency=1
            img.Image=song.imageAsset
            img.ScaleType=Enum.ScaleType.Crop
            img.ZIndex=3
            img.Parent=item
            Instance.new("UICorner",img).CornerRadius=UDim.new(0,4)
        end

        local nameStartX=hasImage and 52 or 5
        local scrollFrame=Instance.new("Frame")
        scrollFrame.Size=UDim2.new(1,-nameStartX-120,0,35)
        scrollFrame.Position=UDim2.new(0,nameStartX,0,5)
        scrollFrame.BackgroundTransparency=1
        scrollFrame.ClipsDescendants=true
        scrollFrame.ZIndex=3
        scrollFrame.Parent=item

        local lb=Instance.new("TextLabel")
        lb.Size=UDim2.new(0,0,1,0)
        lb.Position=UDim2.new(0,0,0,0)
        lb.BackgroundTransparency=1
        lb.Text=cleanSongName(song.fileName)
        lb.TextColor3=Color3.fromRGB(255,255,255)
        lb.Font=Enum.Font.GothamBold
        lb.TextSize=12
        lb.TextTruncate=Enum.TextTruncate.None
        lb.TextXAlignment=Enum.TextXAlignment.Left
        lb.Parent=scrollFrame

        local pb=Instance.new("TextButton")
        pb.Size=UDim2.new(0,50,0,25)
        pb.Position=UDim2.new(1,-110,0,5)
        pb.BackgroundColor3=Color3.fromRGB(70,150,70)
        pb.BorderSizePixel=0
        pb.Text="PLAY"
        pb.TextColor3=Color3.fromRGB(255,255,255)
        pb.Font=Enum.Font.GothamBold
        pb.TextSize=10
        pb.ZIndex=6
        pb.Parent=item
        Instance.new("UICorner",pb).CornerRadius=UDim.new(0,4)

        local delBtn=Instance.new("TextButton")
        delBtn.Size=UDim2.new(0,50,0,25)
        delBtn.Position=UDim2.new(1,-55,0,5)
        delBtn.BackgroundColor3=Color3.fromRGB(200,70,70)
        delBtn.BorderSizePixel=0
        delBtn.Text="DEL"
        delBtn.TextColor3=Color3.fromRGB(255,255,255)
        delBtn.Font=Enum.Font.GothamBold
        delBtn.TextSize=10
        delBtn.ZIndex=6
        delBtn.Parent=item
        Instance.new("UICorner",delBtn).CornerRadius=UDim.new(0,4)

        -- Existing marquee behavior.
        task.spawn(function()
            while scrollFrame and scrollFrame.Parent do
                local textWidth=lb.TextBounds.X
                local containerWidth=scrollFrame.AbsoluteSize.X
                if textWidth>containerWidth and containerWidth>10 then
                    lb.Size=UDim2.new(0,textWidth+40,1,0)
                    lb.Position=UDim2.new(0,0,0,0)
                    task.wait(0.8)
                    if not scrollFrame.Parent then break end
                    local duration=math.max(0.7,textWidth/40)
                    local tween=TweenService:Create(
                        lb,
                        TweenInfo.new(duration,Enum.EasingStyle.Linear),
                        {Position=UDim2.new(0,-textWidth+containerWidth-20,0,0)}
                    )
                    tween:Play()
                    task.wait(duration+0.25)
                else
                    lb.Size=UDim2.new(1,0,1,0)
                    lb.Position=UDim2.new(0,0,0,0)
                    task.wait(2)
                end
            end
        end)

        local si=idx
        local su,sf=song.url,song.fileName

        pb.MouseButton1Click:Connect(function()
            if S.isSearchOpen then toggleSearchPanel() end
            playMusicFromUrl(su,sf,si)
        end)

        if not song.isDefault then
            delBtn.MouseButton1Click:Connect(function()
                for i,us in ipairs(S.userPlaylist) do
                    if us.url==su then
                        table.remove(S.userPlaylist,i)
                        break
                    end
                end
                saveUserPlaylist()
                if S.savePlaylistEnabled then savePlaylistOrder() end
                loadPlaylist()
                updatePlaylistDisplay()
                showNotification("Playlist","✅ Removed!",2)
            end)
        else
            delBtn.BackgroundColor3=Color3.fromRGB(100,100,100)
            delBtn.Text="🔒"
            delBtn.MouseButton1Click:Connect(function()
                showNotification("Playlist","❌ Cannot delete!",2)
            end)
        end

        -- Drag-and-drop reorder animation.
        local dragging=false
        local dragStartY=0
        local originalY=th

        local function beginPlaylistDrag(input)
            if S.draggingPlaylist then return end
            if S.allowPlaylistTabDragging==false then return end
            S.finishPlaylistDrag=nil
            if input.UserInputType~=Enum.UserInputType.MouseButton1
                and input.UserInputType~=Enum.UserInputType.Touch then return end
            dragging=true
            dragStartY=input.Position.Y
            originalY=item.Position.Y.Offset
            item:SetAttribute("DragStartY",input.Position.Y)
            item:SetAttribute("DragMoved",false)
            S.draggingPlaylist=true
            S.draggingPlaylistIndex=si
            S.draggingPlaylistTarget=si
            S.draggingPlaylistSongUrl=su
            if S.PlaylistScrollFrame then S.PlaylistScrollFrame.ScrollingEnabled=false end
            item.ZIndex=20
            item.BackgroundColor3=Color3.fromRGB(65,75,95)
            TweenService:Create(item,TweenInfo.new(0.12,Enum.EasingStyle.Quad),{
                Size=UDim2.new(1,-4,0,itemHeight+4)
            }):Play()
        end

        local function endPlaylistDrag(input)
            if input and input.UserInputType~=Enum.UserInputType.MouseButton1
                and input.UserInputType~=Enum.UserInputType.Touch then return end
            if not dragging then return end

            dragging=false
            if S.PlaylistScrollFrame then S.PlaylistScrollFrame.ScrollingEnabled=true end

            local target=S.draggingPlaylistTarget or si
            local moved=item:GetAttribute("DragMoved")==true

            S.draggingPlaylist=false
            S.draggingPlaylistIndex=nil
            S.draggingPlaylistTarget=nil
            S.draggingPlaylistSongUrl=nil
            S.finishPlaylistDrag=nil

            item.ZIndex=1
            TweenService:Create(item,TweenInfo.new(0.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
                Size=UDim2.new(1,-10,0,itemHeight),
                Position=UDim2.new(0,5,0,(target-1)*(itemHeight+gap)),
                BackgroundColor3=Color3.fromRGB(50,50,60)
            }):Play()

            if moved and target~=si then
                -- Commit the new order immediately so a reverse drag starts from
                -- the real order, not the old visual order.
                reorderPlaylist(si,target)
            end
        end

        -- Invisible drag surface: no square/handle is shown and PLAY/DEL remain clickable.
        local dragHitbox=Instance.new("TextButton")
        dragHitbox.Name="PlaylistDragHitbox"
        dragHitbox.Size=UDim2.new(1,-115,1,0)
        dragHitbox.Position=UDim2.new(0,0,0,0)
        dragHitbox.BackgroundTransparency=1
        dragHitbox.BorderSizePixel=0
        dragHitbox.Text=""
        dragHitbox.AutoButtonColor=false
        dragHitbox.ZIndex=5
        dragHitbox.Parent=item
        dragHitbox.InputBegan:Connect(beginPlaylistDrag)

        th=th+itemHeight+gap

        -- Per-item movement handler. One shared UIS connection below handles the actual motion.
        item:SetAttribute("DragOriginalY",originalY)
        item:SetAttribute("DragStartY",dragStartY)
        item:SetAttribute("DragIndex",si)
    end

    local addBtn=Instance.new("TextButton")
    addBtn.Name="AddMusicButton"
    addBtn.Size=UDim2.new(1,-10,0,35)
    addBtn.Position=UDim2.new(0,5,0,th+10)
    addBtn.BackgroundColor3=Color3.fromRGB(100,180,100)
    addBtn.BorderSizePixel=0
    addBtn.Text="➕ Add your music to "..tostring(S.selectedPlaylistName or "playlist")
    addBtn.TextColor3=Color3.fromRGB(255,255,255)
    addBtn.Font=Enum.Font.GothamBold
    addBtn.TextSize=12
    addBtn.Parent=S.PlaylistScrollFrame
    Instance.new("UICorner",addBtn).CornerRadius=UDim.new(0,6)

    local btnTh=th+10+35+10

    local addPanel=Instance.new("Frame")
    addPanel.Name="AddMusicPanel"
    addPanel.Size=UDim2.new(1,-10,0,140)
    addPanel.Position=UDim2.new(0,5,0,btnTh)
    addPanel.BackgroundColor3=Color3.fromRGB(45,45,55)
    addPanel.BorderSizePixel=0
    addPanel.Visible=false
    addPanel.Parent=S.PlaylistScrollFrame
    Instance.new("UICorner",addPanel).CornerRadius=UDim.new(0,6)

    local mp3Label=Instance.new("TextLabel")
    mp3Label.Size=UDim2.new(1,-10,0,18)
    mp3Label.Position=UDim2.new(0,5,0,5)
    mp3Label.BackgroundTransparency=1
    mp3Label.Text="GitHub MP3 URL:"
    mp3Label.TextColor3=Color3.fromRGB(255,255,255)
    mp3Label.TextXAlignment=Enum.TextXAlignment.Left
    mp3Label.Font=Enum.Font.Gotham
    mp3Label.TextSize=11
    mp3Label.Parent=addPanel

    local mp3Container, mp3TextBox=createScrollableTextBox(
        addPanel,UDim2.new(1,-10,0,28),UDim2.new(0,5,0,26),
        "https://raw.githubusercontent.com/.../audio.mp3"
    )

    local imgLabel=Instance.new("TextLabel")
    imgLabel.Size=UDim2.new(1,-10,0,18)
    imgLabel.Position=UDim2.new(0,5,0,60)
    imgLabel.BackgroundTransparency=1
    imgLabel.Text="Raw Image Link (optional):"
    imgLabel.TextColor3=Color3.fromRGB(255,255,255)
    imgLabel.TextXAlignment=Enum.TextXAlignment.Left
    imgLabel.Font=Enum.Font.Gotham
    imgLabel.TextSize=11
    imgLabel.Parent=addPanel

    local imgContainer, imgTextBox=createScrollableTextBox(
        addPanel,UDim2.new(1,-10,0,28),UDim2.new(0,5,0,81),
        "https://raw.githubusercontent.com/.../image.png"
    )

    local addConfirmBtn=Instance.new("TextButton")
    addConfirmBtn.Size=UDim2.new(1,-10,0,25)
    addConfirmBtn.Position=UDim2.new(0,5,0,115)
    addConfirmBtn.BackgroundColor3=Color3.fromRGB(70,150,70)
    addConfirmBtn.BorderSizePixel=0
    addConfirmBtn.Text="Add"
    addConfirmBtn.TextColor3=Color3.fromRGB(255,255,255)
    addConfirmBtn.Font=Enum.Font.GothamBold
    addConfirmBtn.TextSize=12
    addConfirmBtn.Parent=addPanel
    Instance.new("UICorner",addConfirmBtn).CornerRadius=UDim.new(0,4)

    addBtn.MouseButton1Click:Connect(function()
        addPanel.Visible=not addPanel.Visible
        if addPanel.Visible then
            S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,btnTh+145)
        else
            S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,btnTh)
        end
    end)

    addConfirmBtn.MouseButton1Click:Connect(function()
        local mp3Url=mp3TextBox.Text
        local imgUrl=imgTextBox.Text
        if mp3Url=="" then
            showNotification("Error","❌ Please enter an MP3 URL!",2)
            return
        end
        if not string.find(string.lower(mp3Url),".mp3") then
            showNotification("Error","❌ URL must end with .mp3!",2)
            return
        end
        local fn="audio.mp3"
        local pts=string.split(mp3Url,"/")
        if #pts>0 and string.find(pts[#pts],".mp3") then
            fn=string.gsub(string.gsub(pts[#pts],"%%20"," "),"%%25","%%")
        end
        local imageAsset=""
        if imgUrl~="" then imageAsset=downloadImage(imgUrl,#S.userPlaylist+1) end
        table.insert(S.userPlaylist,{url=mp3Url,fileName=fn,imageUrl=imgUrl,imageAsset=imageAsset,isDefault=false})
        saveUserPlaylist()
        if S.savePlaylistEnabled then savePlaylistOrder() end
        loadPlaylist()
        updatePlaylistDisplay()
        mp3TextBox.Text=""
        imgTextBox.Text=""
        showNotification("Playlist","✅ Added!",2)
    end)

    S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,btnTh+10)
end

-- ========== TOGGLE FUNCTIONS ==========
local function updateSaveThemeToggle() if not S.SaveThemeToggle then return end; S.SaveThemeToggle.BackgroundColor3=S.saveThemeEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.SaveThemeToggle.Text=S.saveThemeEnabled and "ON" or "OFF" end
local function updateRememberKeyToggle() if not S.RememberKeyToggle then return end; S.RememberKeyToggle.BackgroundColor3=S.rememberKeyEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.RememberKeyToggle.Text=S.rememberKeyEnabled and "ON" or "OFF" end
local function updateMiniPlayToggle() if not S.MiniPlayToggle then return end; S.MiniPlayToggle.BackgroundColor3=S.miniPlayMode and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.MiniPlayToggle.Text=S.miniPlayMode and "ON" or "OFF" end
local function updateKeybindToggle() if not S.KeybindToggle then return end; S.KeybindToggle.BackgroundColor3=S.keybindEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.KeybindToggle.Text=S.keybindEnabled and "ON" or "OFF" end
function updateSavePlaylistToggle()
    if not S.SavePlaylistToggle then return end
    if not S.isKeyCorrect then
        S.SavePlaylistToggle.BackgroundColor3=Color3.fromRGB(100,100,105)
        S.SavePlaylistToggle.Text="LOCKED"
    else
        S.SavePlaylistToggle.BackgroundColor3=S.savePlaylistEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80)
        S.SavePlaylistToggle.Text=S.savePlaylistEnabled and "ON" or "OFF"
    end
    if S.ResetPlaylistButton then
        S.ResetPlaylistButton.BackgroundColor3=S.isKeyCorrect and Color3.fromRGB(170,80,80) or Color3.fromRGB(100,100,105)
        S.ResetPlaylistButton.Text=S.isKeyCorrect and "RESET PLAYLIST" or "LOCKED"
    end
end
local function updateAutoTranslateToggle() if not S.AutoTranslateToggle then return end; S.AutoTranslateToggle.BackgroundColor3=S.autoTranslateEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.AutoTranslateToggle.Text=S.autoTranslateEnabled and "ON" or "OFF" end

local function updateAutoHideOffscreenToggle() if not S.AutoHideOffscreenToggle then return end; S.AutoHideOffscreenToggle.BackgroundColor3=S.autoHideOffscreenEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80); S.AutoHideOffscreenToggle.Text=S.autoHideOffscreenEnabled and "ON" or "OFF" end
local function updateAutoExecuteToggle()
    if not S.AutoExecuteToggle then return end
    S.AutoExecuteToggle.BackgroundColor3 = S.autoExecuteEnabled and Color3.fromRGB(80,180,80) or Color3.fromRGB(180,80,80)
    S.AutoExecuteToggle.Text = S.autoExecuteEnabled and "ON" or "OFF"
end

local autoExecuteQueued = false
local function queueAutoExecute()
    if autoExecuteQueued or not S.autoExecuteEnabled then return false end
    pcall(function()
        local sharedGeneration=tonumber(sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]) or 0
        local fileGeneration=0
        if type(readfile)=="function" and type(isfile)=="function" and isfile(AUTOEXEC_CANCEL_FILE) then
            fileGeneration=tonumber(readfile(AUTOEXEC_CANCEL_FILE)) or 0
        end
        autoExecCancelGeneration=math.max(autoExecCancelGeneration,sharedGeneration,fileGeneration)
        sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]=autoExecCancelGeneration
    end)
    local queueFn = queue_on_teleport or queueonteleport
    if not queueFn then
        pcall(function() if syn and syn.queue_on_teleport then queueFn = syn.queue_on_teleport end end)
    end
    if not queueFn then
        showNotification("Auto Execute", "Your executor does not expose queue_on_teleport.", 4)
        return false
    end
    -- Check the saved toggle at teleport time so switching Auto Execute OFF
    -- after queueing still prevents the next game from running the script.
    local queuedSource = string.format([[
        local sharedEnv = _G
        pcall(function()
            if type(getgenv) == "function" then
                local env = getgenv()
                if type(env) == "table" then sharedEnv = env end
            end
        end)
        local cancelKey = %q
        local cancelFile = %q
        local queuedGeneration = %d
        local function currentCancelGeneration()
            local generation = tonumber(sharedEnv[cancelKey]) or 0
            pcall(function()
                if type(readfile) == "function" and type(isfile) == "function" and isfile(cancelFile) then
                    local stored = tonumber(readfile(cancelFile))
                    if stored and stored > generation then generation = stored end
                end
            end)
            return generation
        end
        if currentCancelGeneration() ~= queuedGeneration then return end
        task.wait(2)
        if currentCancelGeneration() ~= queuedGeneration then return end

        -- Multiple queued callbacks can coexist; only a callback from the
        -- current, not-cancelled generation may launch the player.
        local guardKey = "__BRO_MP3_PLAYER_AUTOEXEC_LAUNCH_GUARD"
        local now = os.clock()
        local previousLaunch = tonumber(sharedEnv[guardKey])
        if previousLaunch and (now - previousLaunch) < 20 then
            return
        end

        local enabled = true
        pcall(function()
            if readfile and isfile and isfile(%q) then
                local settings = game:GetService("HttpService"):JSONDecode(readfile(%q))
                if type(settings) == "table" and settings.autoExecuteEnabled ~= nil then
                    enabled = settings.autoExecuteEnabled == true
                end
            end
        end)

        if enabled then
            -- Teleport callbacks can run before Roblox has finished loading the
            -- destination place. Wait for the client, then retry transient HTTP failures.
            pcall(function()
                if not game:IsLoaded() then game.Loaded:Wait() end
            end)
            task.wait(3)

            local function fetchScriptUrl(url)
                local requestFn = nil
                pcall(function()
                    if type(request) == "function" then requestFn = request
                    elseif type(http_request) == "function" then requestFn = http_request
                    elseif type(syn) == "table" and type(syn.request) == "function" then requestFn = syn.request
                    elseif type(http) == "table" and type(http.request) == "function" then requestFn = http.request end
                end)

                if requestFn then
                    local requestOK, response = pcall(function()
                        return requestFn({Url = url, Method = "GET"})
                    end)
                    if requestOK and type(response) == "table" then
                        local status = tonumber(response.StatusCode or response.Status or response.status_code)
                        local body = response.Body or response.body
                        if type(body) == "string" and #body > 0
                            and (not status or status == 200)
                            and not body:find("404: Not Found", 1, true) then
                            return body, nil
                        end
                    end
                end

                local getOK, bodyOrError = pcall(function() return game:HttpGet(url) end)
                if getOK and type(bodyOrError) == "string" and #bodyOrError > 0
                    and not bodyOrError:find("404: Not Found", 1, true) then
                    return bodyOrError, nil
                end
                return nil, tostring(bodyOrError)
            end

            local source = nil
            local fetchErrors = {}
            for attempt = 1, 3 do
                local primarySource, primaryError = fetchScriptUrl(%q)
                if primarySource then
                    source = primarySource
                    break
                end
                table.insert(fetchErrors, "primary attempt " .. attempt .. ": " .. tostring(primaryError))

                local fallbackSource, fallbackError = fetchScriptUrl(%q)
                if fallbackSource then
                    source = fallbackSource
                    break
                end
                table.insert(fetchErrors, "fallback attempt " .. attempt .. ": " .. tostring(fallbackError))

                if attempt < 3 then task.wait(attempt * 2) end
            end

            assert(type(source) == "string" and #source > 0,
                "Auto-execute download failed after retries: " .. table.concat(fetchErrors, " | "))
            if currentCancelGeneration() ~= queuedGeneration then return end

            -- Only set the launch guard after a valid response was obtained.
            sharedEnv[guardKey] = os.clock()
            local compiled, compileError = loadstring(source)
            assert(type(compiled) == "function", "Downloaded script could not compile: " .. tostring(compileError))
            compiled()
        end
    ]], AUTOEXEC_CANCEL_GENERATION_KEY, AUTOEXEC_CANCEL_FILE, autoExecCancelGeneration, SETTINGS_FILE, SETTINGS_FILE, AUTO_EXECUTE_SCRIPT_URL, AUTO_EXECUTE_SCRIPT_FALLBACK_URL)
    local ok = pcall(function() queueFn(queuedSource) end)
    if ok then
        autoExecuteQueued = true
        return true
    end
    showNotification("Auto Execute", "Could not queue script on teleport.", 4)
    return false
end

local function toggleAutoTranslate()
    S.autoTranslateEnabled = not S.autoTranslateEnabled
    applyTranslations()
    saveSettings()
    updateAutoTranslateToggle()
end

-- ========== HIDE/SHOW SYSTEM ==========
local function getVisibleGuiMode()
    if S.YouTubeScreenGui and S.YouTubeScreenGui.Enabled then return "youtube" end
    if S.ExtraMiniScreenGui and S.ExtraMiniScreenGui.Enabled then return "extraMini" end
    if S.MiniScreenGui and S.MiniScreenGui.Enabled then return "mini" end
    return "main"
end

local function hideAllGuis()
    if not S.isGuiHidden then S.hiddenReturnMode = getVisibleGuiMode() end
    S.isGuiHidden = true
    S.hiddenGuis = {}
    if S.ScreenGui and S.ScreenGui.Enabled then S.ScreenGui.Enabled = false; table.insert(S.hiddenGuis,S.ScreenGui) end
    if S.MiniScreenGui and S.MiniScreenGui.Enabled then S.MiniScreenGui.Enabled = false; table.insert(S.hiddenGuis,S.MiniScreenGui) end
    if S.ExtraMiniScreenGui and S.ExtraMiniScreenGui.Enabled then S.ExtraMiniScreenGui.Enabled = false; table.insert(S.hiddenGuis,S.ExtraMiniScreenGui) end
    if S.YouTubeScreenGui and S.YouTubeScreenGui.Enabled then S.YouTubeScreenGui.Enabled = false; table.insert(S.hiddenGuis,S.YouTubeScreenGui) end
    if S.hideButton then S.hideButton.Visible = false end
    if S.showButton then S.showButton.Visible = true end
    savePlaybackState()
end

-- SHOW is deliberately a direct route back to the full Main GUI. This avoids
-- stale mini-mode values or lost hiddenGuis references trapping the user in SHOW.
local function showAllGuis()
    S.isGuiHidden = false
    S.hiddenReturnMode = "main"
    S.hiddenGuis = {}
    S.extraMiniPlayMode = false
    S.miniPlayMode = false
    S.youtubeModeEnabled = false

    if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled = false end
    if S.YouTubeModeToggle then S.YouTubeModeToggle.Text="OFF"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(180,80,80) end
    if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
    if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
    if S.ScreenGui then S.ScreenGui.Enabled = true end

    -- Always put the Main window fully inside the current viewport before
    -- re-enabling Auto Hide checks, so it cannot immediately disappear again.
    local function centerMainIfNeeded()
        local camera = workspace.CurrentCamera
        if not camera or not S.MainFrame or not S.MainFrame.Parent then return end
        local viewport = camera.ViewportSize
        local size = S.MainFrame.AbsoluteSize
        if size.X <= 0 or size.Y <= 0 then size = Vector2.new(400, 345) end
        local x = math.max(8, math.floor((viewport.X - size.X) / 2))
        local y = math.max(8, math.floor((viewport.Y - size.Y) / 2))
        S.MainFrame.Position = UDim2.new(0, x, 0, y)
    end
    centerMainIfNeeded()
    S.autoHideSuppressUntil = os.clock() + 3
    task.defer(centerMainIfNeeded)

    if S.hideButton then S.hideButton.Visible = true end
    if S.showButton then S.showButton.Visible = false end
    if S.MiniPlayToggle then updateMiniPlayToggle() end
    if S.ExtraMiniToggle then updateExtraMiniToggle() end
    savePlaybackState()
end

local function createHideShowButtons()
    if S.ContentFrame then
        if S.hideButton then S.hideButton:Destroy() end
        S.hideButton = Instance.new("TextButton")
        S.hideButton.Name = "MusicPlayerHideBtn"
        S.hideButton.Size = UDim2.new(0,50,0,25)
        S.hideButton.Position = UDim2.new(0,5,1,-30)
        S.hideButton.BackgroundColor3 = Color3.fromRGB(60,60,70)
        S.hideButton.BorderSizePixel = 0
        S.hideButton.Text = "👁 Hide"
        S.hideButton.TextColor3 = Color3.fromRGB(255,255,255)
        S.hideButton.Font = Enum.Font.GothamBold
        S.hideButton.TextSize = 11
        S.hideButton.Parent = S.ContentFrame
        S.hideButton.Visible = true
        S.hideButton.ZIndex = 5
        Instance.new("UICorner",S.hideButton).CornerRadius = UDim.new(0,5)
        S.hideButton.Activated:Connect(hideAllGuis)
        registerForTranslation(S.hideButton,"👁 Hide")
    end

    -- Restore the old simple SHOW-only GUI; retain the theme styling.
    local oldShow = GUI_PARENT:FindFirstChild("MusicPlayerShowGui")
    if oldShow then oldShow:Destroy() end
    local showScreenGui = Instance.new("ScreenGui")
    showScreenGui.Name = "MusicPlayerShowGui"
    showScreenGui.ResetOnSpawn = false
    showScreenGui.IgnoreGuiInset = true
    showScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    showScreenGui.DisplayOrder = 99999
    showScreenGui.Parent = GUI_PARENT

    S.showButton = Instance.new("TextButton")
    S.showButton.Name = "MusicPlayerShowBtn"
    S.showButton.Size = UDim2.new(0,80,0,40)
    S.showButton.Position = UDim2.new(0.5,-40,0.85,0)
    S.showButton.BackgroundColor3 = Color3.fromRGB(70,180,70)
    S.showButton.BorderSizePixel = 0
    S.showButton.Text = "🎵 SHOW"
    S.showButton.TextColor3 = Color3.fromRGB(255,255,255)
    S.showButton.Font = Enum.Font.GothamBold
    S.showButton.TextSize = 16
    S.showButton.Parent = showScreenGui
    S.showButton.Visible = false
    S.showButton.ZIndex = 999
    S.showButton.Active = true
    S.showButton.Selectable = true
    S.showButton.Draggable = true
    Instance.new("UICorner",S.showButton).CornerRadius = UDim.new(0,10)
    S.showButtonStroke = Instance.new("UIStroke",S.showButton)
    S.showButtonStroke.Thickness = 2
    S.showButtonStroke.Transparency = 0.15
    S.showButton.Activated:Connect(showAllGuis)
    S.showButton.MouseButton1Click:Connect(showAllGuis)
    registerForTranslation(S.showButton,"🎵 SHOW")

    task.spawn(function()
        while showScreenGui.Parent and isCurrentExecution() do
            local theme = S.themes and (S.themes[S.currentTheme] or S.themes.Default)
            if theme and S.showButton and S.showButton.Parent then
                S.showButton.BackgroundColor3 = theme.mainBg or Color3.fromRGB(40,40,40)
                S.showButton.TextColor3 = theme.textColor or Color3.fromRGB(255,255,255)
                if S.showButtonStroke then
                    S.showButtonStroke.Color = theme.outlineColor or theme.tabActive or Color3.fromRGB(100,150,255)
                end
            end
            task.wait(0.25)
        end
    end)
end

-- ========== EXTRA MINI GUI ==========
local function createExtraMiniGUI()
    if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui:Destroy() end
    S.ExtraMiniScreenGui=Instance.new("ScreenGui"); S.ExtraMiniScreenGui.Name="MusicPlayerExtraMini"; S.ExtraMiniScreenGui.ResetOnSpawn=false; S.ExtraMiniScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; S.ExtraMiniScreenGui.Parent=GUI_PARENT; S.ExtraMiniScreenGui.Enabled=false
    S.ExtraMiniFrame=Instance.new("Frame"); S.ExtraMiniFrame.Size=UDim2.new(0,220,0,280); S.ExtraMiniFrame.Position=UDim2.new(0.5,-110,0.35,-140); S.ExtraMiniFrame.BackgroundColor3=Color3.fromRGB(20,20,20); S.ExtraMiniFrame.BackgroundTransparency=0.5; S.ExtraMiniFrame.BorderSizePixel=0; S.ExtraMiniFrame.Active=true; S.ExtraMiniFrame.Draggable=true; S.ExtraMiniFrame.Parent=S.ExtraMiniScreenGui; Instance.new("UICorner",S.ExtraMiniFrame).CornerRadius=UDim.new(0,15)
    local ecb=Instance.new("TextButton"); ecb.Size=UDim2.new(0,25,0,25); ecb.Position=UDim2.new(1,-28,0,3); ecb.BackgroundColor3=Color3.fromRGB(20,20,20); ecb.BackgroundTransparency=1; ecb.BorderSizePixel=0; ecb.Text="X"; ecb.TextColor3=Color3.fromRGB(255,255,255); ecb.Font=Enum.Font.GothamBold; ecb.TextSize=14; ecb.Parent=S.ExtraMiniFrame; Instance.new("UICorner",ecb).CornerRadius=UDim.new(1,0)
    ecb.MouseButton1Click:Connect(function() S.extraMiniPlayMode=false; if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled=false end; if S.ScreenGui then S.ScreenGui.Enabled=true end; updateExtraMiniToggle(); savePlaybackState() end)
    S.ExtraLoopImageButton=Instance.new("ImageButton"); S.ExtraLoopImageButton.Size=UDim2.new(0,25,0,25); S.ExtraLoopImageButton.Position=UDim2.new(0,3,0,3); S.ExtraLoopImageButton.BackgroundTransparency=1; S.ExtraLoopImageButton.BorderSizePixel=0; S.ExtraLoopImageButton.Parent=S.ExtraMiniFrame; Instance.new("UICorner",S.ExtraLoopImageButton).CornerRadius=UDim.new(1,0); updateExtraLoopButton()
    S.ExtraLoopImageButton.MouseButton1Click:Connect(function() S.loopState=S.loopState+1; if S.loopState>2 then S.loopState=0 end; S.mainLoopOn=(S.loopState~=0); applyExtraLoopState() end)
    S.ExtraSongLabel=Instance.new("TextLabel"); S.ExtraSongLabel.Size=UDim2.new(1,-60,0,22); S.ExtraSongLabel.Position=UDim2.new(0,30,0,5); S.ExtraSongLabel.BackgroundTransparency=1; S.ExtraSongLabel.Text=""; S.ExtraSongLabel.TextColor3=Color3.fromRGB(255,255,255); S.ExtraSongLabel.Font=Enum.Font.GothamBold; S.ExtraSongLabel.TextSize=11; S.ExtraSongLabel.Parent=S.ExtraMiniFrame; S.ExtraSongLabel.ClipsDescendants=true
    S.ExtraMiniImage=Instance.new("ImageLabel"); S.ExtraMiniImage.Size=UDim2.new(1,-20,0,140); S.ExtraMiniImage.Position=UDim2.new(0,10,0,32); S.ExtraMiniImage.BackgroundTransparency=1; S.ExtraMiniImage.Image=""; S.ExtraMiniImage.ScaleType=Enum.ScaleType.Crop; S.ExtraMiniImage.Parent=S.ExtraMiniFrame; Instance.new("UICorner",S.ExtraMiniImage).CornerRadius=UDim.new(0,8)
    local esb=Instance.new("Frame"); esb.Size=UDim2.new(1,-20,0,6); esb.Position=UDim2.new(0,10,0,178); esb.BackgroundColor3=Color3.fromRGB(60,60,60); esb.BorderSizePixel=0; esb.Active=true; esb.Parent=S.ExtraMiniFrame; Instance.new("UICorner",esb).CornerRadius=UDim.new(0,3)
    S.ExtraTimeSlider=Instance.new("Frame"); S.ExtraTimeSlider.Size=UDim2.new(0,0,1,0); S.ExtraTimeSlider.BackgroundColor3=S.timeSliderBlue and Color3.fromRGB(100,180,255) or Color3.fromRGB(255,80,80); S.ExtraTimeSlider.BorderSizePixel=0; S.ExtraTimeSlider.Parent=esb; Instance.new("UICorner",S.ExtraTimeSlider).CornerRadius=UDim.new(0,3)
    S.ExtraTimeLabel=Instance.new("TextLabel"); S.ExtraTimeLabel.Size=UDim2.new(1,-20,0,15); S.ExtraTimeLabel.Position=UDim2.new(0,10,0,188); S.ExtraTimeLabel.BackgroundTransparency=1; S.ExtraTimeLabel.Text="0:00 / 0:00"; S.ExtraTimeLabel.TextColor3=Color3.fromRGB(200,200,200); S.ExtraTimeLabel.Font=Enum.Font.Gotham; S.ExtraTimeLabel.TextSize=10; S.ExtraTimeLabel.TextXAlignment=Enum.TextXAlignment.Center; S.ExtraTimeLabel.Parent=S.ExtraMiniFrame
    setupRealTimeSlider(esb,S.ExtraTimeSlider,"isDraggingExtraSlider")
    local ecf=Instance.new("Frame"); ecf.Size=UDim2.new(1,-20,0,30); ecf.Position=UDim2.new(0,10,0,210); ecf.BackgroundTransparency=1; ecf.Parent=S.ExtraMiniFrame
    local btnSize=30; local totalBtns=5; local totalWidth=btnSize*totalBtns+5*(totalBtns-1); local startX=(200-totalWidth)/2
    local function meb(img,px) local btn=Instance.new("ImageButton"); btn.Size=UDim2.new(0,btnSize,0,btnSize); btn.Position=UDim2.new(0,px,0,0); btn.BackgroundTransparency=1; btn.BorderSizePixel=0; btn.Image=img; btn.Parent=ecf; Instance.new("UICorner",btn).CornerRadius=UDim.new(1,0); return btn end
    
    local extraLastCooldown = false
    local lastBtn=meb("rbxassetid://88757150664292",startX)
    lastBtn.MouseButton1Click:Connect(function()
        if extraLastCooldown then return end
        extraLastCooldown = true
        spawn(function() wait(0.25); extraLastCooldown = false end)
        if #S.playlistSongs>0 then local ni=S.currentPlaylistIndex-1; if ni<1 then ni=#S.playlistSongs end; local song=S.playlistSongs[ni]; if song then playMusicFromUrl(song.url,song.fileName,ni) end end
    end)
    
    local rewindBtn=meb("rbxassetid://122950454234379",startX+btnSize+5); rewindBtn.MouseButton1Click:Connect(function() seekMusicBySeconds(-10) end)
    S.ExtraPauseImageButton=meb("rbxassetid://80704722265943",startX+btnSize*2+10); S.ExtraPauseImageButton.MouseButton1Click:Connect(function() if not S.currentSound then return end; togglePause() end)
    local forwardBtn=meb("rbxassetid://102857578902137",startX+btnSize*3+15); forwardBtn.MouseButton1Click:Connect(function() seekMusicBySeconds(10) end)
    
    local extraNextCooldown = false
    local nextBtn=meb("rbxassetid://82401540450034",startX+btnSize*4+20)
    nextBtn.MouseButton1Click:Connect(function()
        if extraNextCooldown then return end
        extraNextCooldown = true
        spawn(function() wait(0.25); extraNextCooldown = false end)
        if #S.playlistSongs>0 then local ni=S.currentPlaylistIndex+1; if ni>#S.playlistSongs then ni=1 end; local song=S.playlistSongs[ni]; if song then playMusicFromUrl(song.url,song.fileName,ni) end end
    end)
end

local function toggleExtraMiniMode()
    S.isKeyCorrect = S.isKeyCorrect == true
    if not S.isKeyCorrect then if S.ExtraMiniToggle then S.ExtraMiniToggle.BackgroundColor3=Color3.fromRGB(180,80,80); S.ExtraMiniToggle.Text="LOCKED" end; showNotification("GitHub MP3 Player","Unlock playlist first!",2); wait(1); updateExtraMiniToggle(); return end
    S.extraMiniPlayMode=not S.extraMiniPlayMode; updateExtraMiniToggle()
    if S.extraMiniPlayMode then createExtraMiniGUI(); if S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] then local img=S.playlistSongs[S.currentPlaylistIndex].imageAsset; if img and img~="" and S.ExtraMiniImage then S.ExtraMiniImage.Image=img end end; if S.currentSongName~="" and S.ExtraSongLabel then S.ExtraSongLabel.Text=S.currentSongName; startAutoScroll(S.ExtraSongLabel) end; if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled=true end; if S.ScreenGui then S.ScreenGui.Enabled=false end; if S.MiniScreenGui then S.MiniScreenGui.Enabled=false end
    else if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled=false end; if S.ScreenGui then S.ScreenGui.Enabled=true end; if S.MiniScreenGui then S.MiniScreenGui.Enabled=S.miniPlayMode end end
    savePlaybackState()
end

-- ========== YOUTUBE-STYLE ARTWORK PLAYER ==========
local function createYouTubeModeGUI()
    if S.YouTubeArtworkTapConnection then
        pcall(function() S.YouTubeArtworkTapConnection:Disconnect() end)
        S.YouTubeArtworkTapConnection=nil
    end
    if S.YouTubeScreenGui and S.YouTubeScreenGui.Parent then S.YouTubeScreenGui:Destroy() end
    S.YouTubeScreenGui=Instance.new("ScreenGui"); S.YouTubeScreenGui.Name="MusicPlayerYouTubeMode"; S.YouTubeScreenGui.ResetOnSpawn=false; S.YouTubeScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; S.YouTubeScreenGui.Parent=GUI_PARENT; S.YouTubeScreenGui.Enabled=false
    S.YouTubeFrame=Instance.new("Frame"); S.YouTubeFrame.Name="YouTubeModeMain"; S.YouTubeFrame.Size=UDim2.new(0,360,0,300); S.YouTubeFrame.Position=UDim2.new(0.5,-180,0.5,-150); S.YouTubeFrame.BackgroundColor3=Color3.fromRGB(0,0,0); S.YouTubeFrame.BorderSizePixel=0; S.YouTubeFrame.Active=true; S.YouTubeFrame.ClipsDescendants=true; S.YouTubeFrame.Parent=S.YouTubeScreenGui; Instance.new("UICorner",S.YouTubeFrame).CornerRadius=UDim.new(0,12)
    S.YouTubeScale=Instance.new("UIScale"); S.YouTubeScale.Scale=1; S.YouTubeScale.Parent=S.YouTubeFrame
    S.YouTubeArtworkLabel=Instance.new("ImageLabel"); S.YouTubeArtworkLabel.Name="PlaylistArtwork"; S.YouTubeArtworkLabel.Size=UDim2.new(1,0,1,0); S.YouTubeArtworkLabel.Position=UDim2.new(0,0,0,0); S.YouTubeArtworkLabel.BackgroundColor3=Color3.fromRGB(0,0,0); S.YouTubeArtworkLabel.BorderSizePixel=0; S.YouTubeArtworkLabel.Image=""; S.YouTubeArtworkLabel.ImageColor3=Color3.fromRGB(255,255,255); S.YouTubeArtworkLabel.ScaleType=Enum.ScaleType.Crop; S.YouTubeArtworkLabel.ZIndex=1; S.YouTubeArtworkLabel.Parent=S.YouTubeFrame; Instance.new("UICorner",S.YouTubeArtworkLabel).CornerRadius=UDim.new(0,12)
    local border=Instance.new("UIStroke"); border.Color=Color3.fromRGB(255,255,255); border.Thickness=1; border.Transparency=0.5; border.Parent=S.YouTubeFrame
    S.YoutubeMainImageButton=Instance.new("ImageButton"); S.YoutubeMainImageButton.Name="MainArtworkButton"; S.YoutubeMainImageButton.Size=UDim2.new(1,0,1,0); S.YoutubeMainImageButton.Position=UDim2.new(0,0,0,0); S.YoutubeMainImageButton.BackgroundColor3=Color3.fromRGB(0,0,0); S.YoutubeMainImageButton.BackgroundTransparency=1; S.YoutubeMainImageButton.BorderSizePixel=0; S.YoutubeMainImageButton.Image=""; S.YoutubeMainImageButton.ImageTransparency=1; S.YoutubeMainImageButton.ImageColor3=Color3.fromRGB(255,255,255); S.YoutubeMainImageButton.Active=true; S.YoutubeMainImageButton.ZIndex=2; S.YoutubeMainImageButton.Parent=S.YouTubeFrame; Instance.new("UICorner",S.YoutubeMainImageButton).CornerRadius=UDim.new(0,12)
    local function makeImageButton(name,img,size,pos,parent)
        local b=Instance.new("ImageButton"); b.Name=name; b.Size=size; b.Position=pos; b.BackgroundColor3=Color3.fromRGB(8,8,20); b.BackgroundTransparency=0.18; b.BorderSizePixel=0; b.Image="rbxassetid://"..tostring(img); b.ImageColor3=Color3.fromRGB(255,255,255); b.ImageTransparency=0; b.Visible=true; b.Active=true; b.Selectable=true; b.ZIndex=12; b.Parent=parent; Instance.new("UICorner",b).CornerRadius=UDim.new(0,8); return b
    end
    S.YouTubeControls={}
    -- One adaptive size button: its icon always describes the next action.
    local sizeToggle=makeImageButton("SizeToggleButton",73952228795506,UDim2.new(0,46,0,46),UDim2.new(0,10,0,10),S.YouTubeFrame)
    local close=makeImageButton("CloseYouTubeModeButton",71780293592221,UDim2.new(0,46,0,46),UDim2.new(1,-56,0,10),S.YouTubeFrame)
    -- Five playback buttons share one evenly spaced row:
    -- previous track, -10 seconds, play/pause, +10 seconds, next track.
    local previous=makeImageButton("PreviousTrackButton",122582556337724,UDim2.new(0,46,0,46),UDim2.new(0,12,1,-64),S.YouTubeFrame)
    S.PreviousTrackButton=previous
    local rewind=makeImageButton("Back10SecondsButton",95993997488260,UDim2.new(0,46,0,46),UDim2.new(0,83,1,-64),S.YouTubeFrame)
    local pause=makeImageButton("PlayPauseButton",110232191351528,UDim2.new(0,46,0,46),UDim2.new(0,154,1,-64),S.YouTubeFrame)
    local forward=makeImageButton("Forward10SecondsButton",95582496868769,UDim2.new(0,46,0,46),UDim2.new(0,225,1,-64),S.YouTubeFrame)
    local nextTrack=makeImageButton("NextTrackButton",101914600863480,UDim2.new(0,46,0,46),UDim2.new(0,296,1,-64),S.YouTubeFrame)
    -- The currently playing state shows the pause icon; paused state shows resume.
    pause.Image=S.isPaused and "rbxassetid://119936293795425" or "rbxassetid://110232191351528"
    S.YouTubeControls={sizeToggle,close,previous,nextTrack,rewind,pause,forward}
    S.YouTubeIsBigger=false
    -- Keep transport buttons instantiated and ready; the ScreenGui itself is
    -- disabled until YouTube Mode is selected.
    S.YouTubeControlsVisible=false
    local youtubeFadeTweens = {}
    local YOUTUBE_FADE_DURATION = 0.5
    local function setYouTubeControlsVisible(show)
        show = show == true
        S.YouTubeControlsVisible = show
        for _,b in ipairs(S.YouTubeControls) do
            if b and b.Parent then
                local oldTween = youtubeFadeTweens[b]
                if oldTween then pcall(function() oldTween:Cancel() end) end
                if show then
                    b.Visible = true
                    -- Keep the control hitbox active throughout the fade. Otherwise
                    -- taps fall through to the artwork button and reverse the fade.
                    b.Active = true
                    b.Selectable = true
                    -- Do not reset transparency here: if the user reverses a fade,
                    -- continue smoothly from the current tweened value.
                    local tween = TweenService:Create(b, TweenInfo.new(YOUTUBE_FADE_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        ImageTransparency = 0,
                        BackgroundTransparency = 0.15
                    })
                    youtubeFadeTweens[b] = tween
                    tween:Play()
                    task.delay(YOUTUBE_FADE_DURATION, function()
                        if b.Parent and S.YouTubeControlsVisible and youtubeFadeTweens[b] == tween then
                            b.Active = true
                            b.Selectable = true
                        end
                    end)
                else
                    -- Controls remain interactive while fading out; they are
                    -- disabled only after the fade has completely finished.
                    b.Active = true
                    b.Selectable = true
                    if b.Visible then
                        local tween = TweenService:Create(b, TweenInfo.new(YOUTUBE_FADE_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                            ImageTransparency = 1,
                            BackgroundTransparency = 1
                        })
                        youtubeFadeTweens[b] = tween
                        tween:Play()
                        task.delay(YOUTUBE_FADE_DURATION, function()
                            if b.Parent and not S.YouTubeControlsVisible and youtubeFadeTweens[b] == tween then
                                b.Visible = false
                                b.Active = false
                                b.Selectable = false
                            end
                        end)
                    else
                        b.ImageTransparency = 1
                        b.BackgroundTransparency = 1
                        b.Active = false
                        b.Selectable = false
                    end
                end
            end
        end
    end
    setYouTubeControlsVisible(false)
    S.YouTubeWasDragged=false
    -- The full-frame ImageButton is the artwork's actual tap target. Activated
    -- works for mouse and touch and does not steal taps from the transport buttons
    -- layered above it. Keep this connection for the whole GUI lifetime so it
    -- still works after closing and reopening YouTube Mode.
    S.YouTubeArtworkLabel.Active = false
    S.YoutubeMainImageButton.Active = true
    S.YoutubeMainImageButton.Selectable = true
    local youtubeArtworkTapConnection
    youtubeArtworkTapConnection = S.YoutubeMainImageButton.Activated:Connect(function()
        if not S.YouTubeScreenGui or not S.YouTubeScreenGui.Enabled then return end
        if S.YouTubeWasDragged then return end
        setYouTubeControlsVisible(not S.YouTubeControlsVisible)
    end)
    S.YouTubeArtworkTapConnection = youtubeArtworkTapConnection
    close.Activated:Connect(function()
        S.youtubeModeEnabled=false
        S.YouTubeControlsVisible=false
        for _,b in ipairs(S.YouTubeControls or {}) do
            b.Visible=false; b.Active=false; b.ImageTransparency=1; b.BackgroundTransparency=1
        end
        if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled=false end
        if S.ScreenGui then S.ScreenGui.Enabled=true end
        if S.YouTubeModeToggle then S.YouTubeModeToggle.Text="OFF"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(180,80,80) end
        savePlaybackState()
    end)
    sizeToggle.Activated:Connect(function()
        S.YouTubeIsBigger=not S.YouTubeIsBigger
        if S.YouTubeScale then S.YouTubeScale.Scale=S.YouTubeIsBigger and 1.2 or 1 end
        sizeToggle.Image=S.YouTubeIsBigger and "rbxassetid://104681366724942" or "rbxassetid://73952228795506"
    end)
    pause.Activated:Connect(function() if S.currentSound then togglePause() end end)
    rewind.Activated:Connect(function()
        seekMusicBySeconds(-10)
    end)
    forward.Activated:Connect(function()
        seekMusicBySeconds(10)
    end)
    local nextCooldown=false
    nextTrack.Activated:Connect(function()
        if nextCooldown then return end
        nextCooldown=true; task.delay(0.25,function() nextCooldown=false end)
        if #S.playlistSongs>0 then
            local ni=S.currentPlaylistIndex+1
            if ni>#S.playlistSongs then ni=1 end
            local song=S.playlistSongs[ni]
            if song then playMusicFromUrl(song.url,song.fileName,ni) end
        end
    end)
    local previousCooldown=false
    previous.Activated:Connect(function()
        if previousCooldown then return end
        previousCooldown=true; task.delay(0.25,function() previousCooldown=false end)
        if #S.playlistSongs>0 then
            local ni=S.currentPlaylistIndex-1
            if ni<1 then ni=#S.playlistSongs end
            local song=S.playlistSongs[ni]
            if song then playMusicFromUrl(song.url,song.fileName,ni) end
        end
    end)
    -- Drag from the artwork/background; controls remain independently clickable.
    local dragging=false; local dragStart; local startPos
    S.YoutubeMainImageButton.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            local p=input.Position
            local overControl=false
            for _,b in ipairs(S.YouTubeControls) do if b.Visible then local ap=b.AbsolutePosition; local as=b.AbsoluteSize; if p.X>=ap.X and p.X<=ap.X+as.X and p.Y>=ap.Y and p.Y<=ap.Y+as.Y then overControl=true; break end end end
            if not overControl then S.YouTubeWasDragged=false; dragging=true; dragStart=p; startPos=S.YouTubeFrame.Position end
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local d=input.Position-dragStart
            if d.Magnitude>6 then S.YouTubeWasDragged=true end
            S.YouTubeFrame.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false; task.delay(0.12,function() S.YouTubeWasDragged=false end) end end)
    if S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] then local song=S.playlistSongs[S.currentPlaylistIndex]; S.YouTubeArtworkLabel.Image=(song.imageAsset and song.imageAsset~="" and song.imageAsset) or (song.imageUrl and song.imageUrl~="" and song.imageUrl) or "" end
end

local function toggleYouTubeMode()
    if not S.isKeyCorrect then
        showNotification("YouTube Mode", "Enter the secret key first!", 3)
        if S.YouTubeModeToggle then
            S.YouTubeModeToggle.Text="LOCKED"
            S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(180,80,80)
        end
        return
    end
    S.youtubeModeEnabled=not S.youtubeModeEnabled
    if S.youtubeModeEnabled then
        if S.extraMiniPlayMode then S.extraMiniPlayMode=false; if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled=false end; updateExtraMiniToggle() end
        if S.miniPlayMode then S.miniPlayMode=false; if S.MiniScreenGui then S.MiniScreenGui.Enabled=false end; updateMiniPlayToggle() end
        if S.isSettingsOpen then S.SettingsPanel.Visible=false; S.isSettingsOpen=false end
        if S.isInfoOpen then S.InfoPanel.Visible=false; S.isInfoOpen=false end
        if S.isSearchOpen then S.SearchPanel.Visible=false; S.isSearchOpen=false end
        if S.isHistoryOpen then S.HistoryPanel.Visible=false; S.isHistoryOpen=false end
        if not S.YouTubeScreenGui or not S.YouTubeScreenGui.Parent then createYouTubeModeGUI() end
        if S.YoutubeMainImageButton and S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] then local song=S.playlistSongs[S.currentPlaylistIndex]; S.YouTubeArtworkLabel.Image=(song.imageAsset and song.imageAsset~="" and song.imageAsset) or (song.imageUrl and song.imageUrl~="" and song.imageUrl) or "" end
        S.YouTubeScreenGui.Enabled=true; S.ScreenGui.Enabled=false
        -- Start with artwork unobstructed; tapping the image reveals controls.
        if S.YouTubeControls then
            for _,b in ipairs(S.YouTubeControls) do
                b.Visible=false; b.Active=false; b.Selectable=false
                b.ImageTransparency=1; b.BackgroundTransparency=1
            end
        end
        S.YouTubeControlsVisible=false
        if S.YouTubeModeToggle then S.YouTubeModeToggle.Text="ON"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(80,180,80) end
    else
        S.YouTubeControlsVisible=false
        for _,b in ipairs(S.YouTubeControls or {}) do b.Visible=false; b.Active=false; b.ImageTransparency=1; b.BackgroundTransparency=1 end
        if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled=false end
        if S.ScreenGui then S.ScreenGui.Enabled=true end
        if S.YouTubeModeToggle then S.YouTubeModeToggle.Text="OFF"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(180,80,80) end
    end
    savePlaybackState()
end

-- ========== TOGGLE PANELS ==========
local function hideSearchPanelNow()
    if S.SearchPanel then S.SearchPanel.Visible=false end
    S.isSearchOpen=false
end
local function hideInfoPanelNow()
    if S.InfoPanel then S.InfoPanel.Visible=false end
    S.isInfoOpen=false
end
local function hideSettingsPanelNow()
    if S.SettingsPanel then S.SettingsPanel.Visible=false end
    S.isSettingsOpen=false
end
function toggleSettingsPanel()
    if not S.SettingsPanel then return end
    if S.isSettingsOpen then
        TweenService:Create(S.SettingsPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In),{Position=UDim2.new(0,0,0,-290)}):Play()
        task.wait(0.3); hideSettingsPanelNow()
    else
        if S.isHistoryOpen then toggleHistoryPanel() end
        S.SettingsPanel.Visible=true; S.isSettingsOpen=true
        TweenService:Create(S.SettingsPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(0,0,0,-290)}):Play()
    end
end
function toggleInfoPanel()
    if not S.InfoPanel then return end
    if S.isInfoOpen then
        TweenService:Create(S.InfoPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In),{Position=UDim2.new(0,-290,0,0)}):Play()
        task.wait(0.3); hideInfoPanelNow()
    else
        if S.isHistoryOpen then toggleHistoryPanel() end
        S.InfoPanel.Visible=true; S.isInfoOpen=true
        TweenService:Create(S.InfoPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(0,-290,0,0)}):Play()
    end
end
function toggleSearchPanel()
    if not S.SearchPanel then return end
    if S.isHistoryOpen then toggleHistoryPanel() end
    S.isSearchOpen=not S.isSearchOpen
    if S.isSearchOpen then
        S.SearchPanel.Visible=true
        TweenService:Create(S.SearchPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(1,10,0,0)}):Play()
        S.SearchTextBox.Text=""
        for _,c in pairs(S.SearchScrollFrame:GetChildren()) do if c.Name=="SearchResultItem" then c:Destroy() end end
        S.SearchNoResultsLabel.Visible=true; S.SearchNoResultsLabel.Text="Enter a search term or URL"
    else
        TweenService:Create(S.SearchPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In),{Position=UDim2.new(1,310,0,0)}):Play()
        task.wait(0.3); S.SearchPanel.Visible=false
    end
end
function toggleHistoryPanel() if not S.HistoryPanel then return end; S.isHistoryOpen=not S.isHistoryOpen; if S.isHistoryOpen then S.HistoryPanel.Visible=true; TweenService:Create(S.HistoryPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(0,0,0,0)}):Play(); updateTranslatableText(S.HistoryButton, "← HISTORY"); updateHistoryList() else TweenService:Create(S.HistoryPanel,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In),{Position=UDim2.new(1,0,0,0)}):Play(); updateTranslatableText(S.HistoryButton, "→ HISTORY"); wait(0.3); S.HistoryPanel.Visible=false end end
function updateHistoryList() if not S.HistoryScrollFrame then return end; for _,c in pairs(S.HistoryScrollFrame:GetChildren()) do if c.Name=="HistoryItem" then c:Destroy() end end; S.NoHistoryLabel.Visible=#S.downloadHistory==0; if #S.downloadHistory==0 then S.HistoryScrollFrame.CanvasSize=UDim2.new(0,0,0,0); return end; local ih,spc,th=45,5,0; for i,e in ipairs(S.downloadHistory) do local ce,ci={url=e.url,fileName=e.fileName,date=e.date},i; local it=Instance.new("Frame"); it.Name="HistoryItem"; it.Size=UDim2.new(1,-10,0,ih); it.Position=UDim2.new(0,5,0,th); it.BackgroundColor3=i%2==0 and Color3.fromRGB(55,55,55) or Color3.fromRGB(50,50,50); it.BorderSizePixel=0; it.Parent=S.HistoryScrollFrame; Instance.new("UICorner",it).CornerRadius=UDim.new(0,4); local fl=Instance.new("TextLabel"); fl.Size=UDim2.new(0.6,-5,0,20); fl.Position=UDim2.new(0,5,0,5); fl.BackgroundTransparency=1; fl.Text=ce.fileName or "Unknown"; fl.TextColor3=Color3.fromRGB(255,255,255); fl.Font=Enum.Font.Gotham; fl.TextSize=11; fl.TextTruncate=Enum.TextTruncate.AtEnd; fl.Parent=it; local dl=Instance.new("TextLabel"); dl.Size=UDim2.new(0.6,-5,0,15); dl.Position=UDim2.new(0,5,0,25); dl.BackgroundTransparency=1; dl.Text=ce.date or "Unknown"; dl.TextColor3=Color3.fromRGB(180,180,180); dl.Font=Enum.Font.Gotham; dl.TextSize=9; dl.Parent=it; local pb=Instance.new("TextButton"); pb.Size=UDim2.new(0.15,-5,0,25); pb.Position=UDim2.new(0.6,5,0,10); pb.BackgroundColor3=Color3.fromRGB(70,150,70); pb.BorderSizePixel=0; pb.Text="▶"; pb.TextColor3=Color3.fromRGB(255,255,255); pb.Font=Enum.Font.GothamBold; pb.TextSize=12; pb.Parent=it; Instance.new("UICorner",pb).CornerRadius=UDim.new(0,4); local db=Instance.new("TextButton"); db.Size=UDim2.new(0.15,-5,0,25); db.Position=UDim2.new(0.8,10,0,10); db.BackgroundColor3=Color3.fromRGB(200,80,80); db.BorderSizePixel=0; db.Text="🗑️"; db.TextColor3=Color3.fromRGB(255,255,255); db.Font=Enum.Font.Gotham; db.TextSize=12; db.Parent=it; Instance.new("UICorner",db).CornerRadius=UDim.new(0,4); pb.MouseButton1Click:Connect(function() if ce and ce.url then if S.isHistoryOpen then toggleHistoryPanel() end; playMusicFromUrl(ce.url,ce.fileName or "audio.mp3") end end); db.MouseButton1Click:Connect(function() if removeFromHistory(ci) then updateHistoryList() end end); th=th+ih+spc end; S.HistoryScrollFrame.CanvasSize=UDim2.new(0,0,0,th) end

-- ========== SLIDER + PLAYLIST DRAGGING ==========
UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseMovement
        or input.UserInputType==Enum.UserInputType.Touch then

        local x=input.Position.X

        if S.isDraggingDataInterval and S.DataIntervalSlider and S.DataIntervalSlider.AbsoluteSize.X>0 then
            local mx=x-S.DataIntervalSlider.AbsolutePosition.X
            local frac=math.clamp(mx/S.DataIntervalSlider.AbsoluteSize.X,0,1)
            setDataRefreshInterval(5+frac*55)

        elseif S.activeTimeSlider then
            setSoundTimeFromX(S.activeTimeSlider,x)

        elseif S.draggingPlaylist and S.draggingPlaylistSongUrl then
            local frame=S.PlaylistScrollFrame
            if frame and frame.Parent then
                local draggingFrame=nil
                local currentIndex=nil

                -- Find the dragged song by URL instead of trusting a stale row index.
                for idx,song in ipairs(S.playlistSongs or {}) do
                    if song.url==S.draggingPlaylistSongUrl then
                        currentIndex=idx
                        break
                    end
                end

                for _,child in ipairs(frame:GetChildren()) do
                    if child.Name=="PlaylistItem" and child:GetAttribute("DragIndex") then
                        local idx=child:GetAttribute("PlaylistIndex")
                        if currentIndex and idx==currentIndex then
                            draggingFrame=child
                            break
                        end
                    end
                end

                if draggingFrame and currentIndex then
                    local startY=draggingFrame:GetAttribute("DragStartY")
                    if not startY then startY=input.Position.Y end
                    if math.abs(input.Position.Y-startY)<=5 then return end

                    draggingFrame:SetAttribute("DragMoved",true)

                    local pointerY=(input.Position.Y-frame.AbsolutePosition.Y)+frame.CanvasPosition.Y
                    local rowHeight=draggingFrame.AbsoluteSize.Y
                    local maxY=math.max(0,frame.CanvasSize.Y.Offset-rowHeight)
                    local y=math.clamp(pointerY-rowHeight/2,0,maxY)
                    draggingFrame.Position=UDim2.new(0,3,0,y)

                    local itemStep=55+4
                    -- Calculate the destination from the pointer itself. This makes
                    -- dragging an item back to position 1 reliable.
                    local target=math.clamp(math.floor(pointerY/itemStep)+1,1,#S.playlistSongs)

                    if target~=currentIndex then
                        for _,child in ipairs(frame:GetChildren()) do
                            if child.Name=="PlaylistItem" then
                                local idx=child:GetAttribute("PlaylistIndex")
                                if idx and idx~=currentIndex then
                                    local newIndex=idx
                                    if currentIndex<target and idx>currentIndex and idx<=target then
                                        newIndex=idx-1
                                    elseif currentIndex>target and idx>=target and idx<currentIndex then
                                        newIndex=idx+1
                                    end
                                    TweenService:Create(
                                        child,
                                        TweenInfo.new(0.12,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                                        {Position=UDim2.new(0,5,0,(newIndex-1)*itemStep)}
                                    ):Play()
                                end
                            end
                        end
                        S.draggingPlaylistTarget=target
                    end
                end
            end
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1
        or input.UserInputType==Enum.UserInputType.Touch then
        -- The hitbox handles the normal release. If the pointer leaves the row,
        -- finish the active drag here as a safety net.
        if S.draggingPlaylist then
            local activeIndex=nil
            local activeUrl=S.draggingPlaylistSongUrl

            -- Resolve the current index from the song itself, so reverse dragging
            -- cannot use an old index from the previous playlist render.
            for idx,song in ipairs(S.playlistSongs or {}) do
                if activeUrl and song.url==activeUrl then
                    activeIndex=idx
                    break
                end
            end

            local moved=false
            local target=S.draggingPlaylistTarget
            for _,child in ipairs(S.PlaylistScrollFrame and S.PlaylistScrollFrame:GetChildren() or {}) do
                if child.Name=="PlaylistItem" and activeIndex
                    and child:GetAttribute("PlaylistIndex")==activeIndex then
                    moved=child:GetAttribute("DragMoved")==true
                    break
                end
            end

            S.draggingPlaylist=false
            S.draggingPlaylistIndex=nil
            S.draggingPlaylistTarget=nil
            S.draggingPlaylistSongUrl=nil
            if S.PlaylistScrollFrame then S.PlaylistScrollFrame.ScrollingEnabled=true end

            if moved and activeIndex and target and target~=activeIndex and S.reorderPlaylist then
                S.reorderPlaylist(activeIndex,target)
            end
        end
        S.isDraggingTimeSlider=false
        S.isDraggingMiniTimeSlider=false
        S.isDraggingExtraSlider=false
        S.isDraggingDataInterval=false
        S.activeTimeSlider=nil
        if not S.draggingPlaylist and S.PlaylistScrollFrame then
            S.PlaylistScrollFrame.ScrollingEnabled=true
        end
    end
end)

-- ========== GAME SOUND MUTE (EXCLUDES THIS MUSIC PLAYER) ==========
local function isOwnMusicPlayerSound(sound)
    if not sound or not sound:IsA("Sound") then return false end
    if sound == S.currentSound then return true end
    if sound.Name == "MusicPlayerSound" then return true end
    local ok, tag = pcall(function() return sound:GetAttribute("MP3_URL") end)
    return ok and tag ~= nil
end

local function watchMutedVolume(instance, store)
    S.mutedVolumeConnections = S.mutedVolumeConnections or {}
    S.muteVolumeWriteGuard = S.muteVolumeWriteGuard or {}
    if S.mutedVolumeConnections[instance] then return end
    local ok, connection = pcall(function()
        return instance:GetPropertyChangedSignal("Volume"):Connect(function()
            if not S.isGameMuted or S.muteVolumeWriteGuard[instance] then return end
            local readOk, changedVolume = pcall(function() return instance.Volume end)
            if not readOk then return end
            -- A game's own volume slider changed this object while muted.
            -- Remember its new requested value, then immediately keep it muted.
            store[instance] = changedVolume
            if changedVolume ~= 0 then
                S.muteVolumeWriteGuard[instance] = true
                pcall(function() instance.Volume = 0 end)
                S.muteVolumeWriteGuard[instance] = nil
            end
        end)
    end)
    if ok and connection then
        S.mutedVolumeConnections[instance] = connection
        pcall(function() sharedExecutionEnv.__BRO_MP3_GAME_VOLUME_CONNECTIONS = S.mutedVolumeConnections end)
    end
end

local function muteOneGameSound(sound)
    if not S.isGameMuted or not sound or not sound:IsA("Sound") or isOwnMusicPlayerSound(sound) then return end
    if S.gameSoundsMuted[sound] == nil then
        local ok, originalVolume = pcall(function() return sound.Volume end)
        if not ok then return end
        S.gameSoundsMuted[sound] = originalVolume
        watchMutedVolume(sound, S.gameSoundsMuted)
    end
    S.muteVolumeWriteGuard[sound] = true
    pcall(function() sound.Volume = 0 end)
    S.muteVolumeWriteGuard[sound] = nil
end

local function muteOneGameSoundGroup(group)
    if not S.isGameMuted or not group or not group:IsA("SoundGroup") then return end
    -- Never mute the dedicated group used by this music player, even if the
    -- game-mute toggle is enabled before the first track starts.
    if group == S.MusicPlayerSoundGroup then return end
    local ownGroup
    pcall(function() if S.currentSound then ownGroup = S.currentSound.SoundGroup end end)
    if ownGroup == group then return end
    S.gameSoundGroupsMuted = S.gameSoundGroupsMuted or {}
    if S.gameSoundGroupsMuted[group] == nil then
        local ok, originalVolume = pcall(function() return group.Volume end)
        if not ok then return end
        S.gameSoundGroupsMuted[group] = originalVolume
        watchMutedVolume(group, S.gameSoundGroupsMuted)
    end
    S.muteVolumeWriteGuard[group] = true
    pcall(function() group.Volume = 0 end)
    S.muteVolumeWriteGuard[group] = nil
end

local function setGameMuted(shouldMute)
    shouldMute = shouldMute == true
    S.isGameMuted = shouldMute
    pcall(function() sharedExecutionEnv.__BRO_MP3_GAME_MUTED = shouldMute end)

    if shouldMute then
        -- Capture original values once, then mute existing and newly-created game audio.
        for _, obj in ipairs(game:GetDescendants()) do
            if obj:IsA("Sound") then
                muteOneGameSound(obj)
            elseif obj:IsA("SoundGroup") then
                muteOneGameSoundGroup(obj)
            end
        end
        if not S.gameSoundAddedConnection then
            S.gameSoundAddedConnection = game.DescendantAdded:Connect(function(obj)
                if obj:IsA("Sound") or obj:IsA("SoundGroup") then
                    task.defer(function()
                        if not S.isGameMuted or not obj or not obj.Parent then return end
                        if obj:IsA("Sound") then muteOneGameSound(obj)
                        elseif obj:IsA("SoundGroup") then muteOneGameSoundGroup(obj) end
                    end)
                end
            end)
            pcall(function() sharedExecutionEnv.__BRO_MP3_GAME_SOUND_ADDED_CONNECTION = S.gameSoundAddedConnection end)
        end
    else
        -- Stop future muting and disconnect every watcher before restoring volumes.
        if S.gameSoundAddedConnection then
            pcall(function() S.gameSoundAddedConnection:Disconnect() end)
            S.gameSoundAddedConnection = nil
        end
        pcall(function() sharedExecutionEnv.__BRO_MP3_GAME_SOUND_ADDED_CONNECTION = nil end)
        for instance, connection in pairs(S.mutedVolumeConnections or {}) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(S.mutedVolumeConnections or {})

        S.muteVolumeWriteGuard = S.muteVolumeWriteGuard or {}
        -- Restore group levels first, then each Sound's own level. This handles games
        -- that control ambience/music through SoundGroups as well as direct Sound.Volume.
        for group, originalVolume in pairs(S.gameSoundGroupsMuted or {}) do
            if group and group.Parent then
                S.muteVolumeWriteGuard[group] = true
                pcall(function() group.Volume = originalVolume end)
                S.muteVolumeWriteGuard[group] = nil
            end
        end
        for sound, originalVolume in pairs(S.gameSoundsMuted or {}) do
            if sound and sound.Parent and not isOwnMusicPlayerSound(sound) then
                S.muteVolumeWriteGuard[sound] = true
                pcall(function() sound.Volume = originalVolume end)
                S.muteVolumeWriteGuard[sound] = nil
            end
        end
        table.clear(S.gameSoundsMuted or {})
        table.clear(S.gameSoundGroupsMuted or {})
        table.clear(S.muteVolumeWriteGuard)
    end

    local theme = S.themes and (S.themes[S.currentTheme] or S.themes["Default"]) or nil
    if S.MuteToggle then
        if shouldMute then
            updateTranslatableText(S.MuteToggle, "🔊 UNMUTE")
            S.MuteToggle.BackgroundColor3 = (theme and theme.muteOnColor) or Color3.fromRGB(80,180,80)
        else
            updateTranslatableText(S.MuteToggle, "🔇 MUTE GAME")
            S.MuteToggle.BackgroundColor3 = (theme and theme.muteColor) or Color3.fromRGB(180,80,80)
        end
    end
end

-- ========== KEYBIND SYSTEM ==========
local function setupKeybind()
    if S.keybindConnection then pcall(function() S.keybindConnection:Disconnect() end); S.keybindConnection=nil end
    if not S.keybindEnabled then return end
    S.keybindConnection=UserInputService.InputBegan:Connect(function(input,gp) 
        if gp then return end
        if input.KeyCode==Enum.KeyCode.H then
            if #S.hiddenGuis>0 or (S.showButton and S.showButton.Visible) then showAllGuis() else hideAllGuis() end
        elseif input.KeyCode==Enum.KeyCode.P then
            if S.currentSound then togglePause() end
        elseif input.KeyCode==Enum.KeyCode.S then
            stopMusic(); updateTranslatableText(S.StatusLabel, "⏹ Music Stopped"); updateTimeDisplay()
        elseif input.KeyCode==Enum.KeyCode.M then
            setGameMuted(not S.isGameMuted)
        elseif input.KeyCode==Enum.KeyCode.L then
            S.mainLoopOn=(S.loopState ~= 1); applyLoopState()
        end
    end)
    print("[MusicPlayer] Keybinds: H=Hide/Show, P=Play/Pause, S=Stop, M=Mute Game, L=Loop")
end

-- ========== TEXTBOX ANIMATION ==========
local function animateTextboxPlaceholder(textbox, texts)
    if not textbox then return end
    local ti=1
    spawn(function()
        while textbox and textbox.Parent do
            local ft=texts[ti]; local ct=""
            for i=1,#ft do if not textbox or not textbox.Parent then return end; ct=ct..string.sub(ft,i,i); textbox.PlaceholderText=ct.."_"; wait(0.15) end
            if not textbox or not textbox.Parent then return end; textbox.PlaceholderText=ft.."_"; wait(0.3)
            for b=1,3 do if not textbox or not textbox.Parent then return end; textbox.PlaceholderText=ft; wait(0.2); if not textbox or not textbox.Parent then return end; textbox.PlaceholderText=ft.."_"; wait(0.2) end
            wait(1.5); if not textbox or not textbox.Parent then return end; textbox.PlaceholderText=""; wait(0.5)
            ti=ti+1; if ti>#texts then ti=1 end
        end
    end)
end

-- ========== CREATE MAIN GUI ==========
local function createMainGUI()
    S.translatableElements = S.translatableElements or {}
    S.translationCache = S.translationCache or {}
    S.soundEffectPresets = S.soundEffectPresets or {}
    S.musicStats = S.musicStats or {}

    print("[MusicPlayer] Creating main GUI...")
    S.ScreenGui=Instance.new("ScreenGui"); S.ScreenGui.Name="MusicPlayerGUI"; S.ScreenGui.ResetOnSpawn=false; S.ScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; S.ScreenGui.DisplayOrder=100; S.ScreenGui.Parent=GUI_PARENT; S.ScreenGui.Enabled=false
    S.MainFrame=Instance.new("Frame"); S.MainFrame.Size=UDim2.new(0,400,0,345); S.MainFrame.Position=UDim2.new(0.5,-200,0.5,-172); S.MainFrame.BackgroundColor3=Color3.fromRGB(40,40,40); S.MainFrame.BorderSizePixel=0; S.MainFrame.Active=true; S.MainFrame.Draggable=false; S.MainFrame.ClipsDescendants=false; S.MainFrame.Parent=S.ScreenGui; Instance.new("UICorner",S.MainFrame).CornerRadius=UDim.new(0,10)
    S.OutlineFrame=Instance.new("Frame"); S.OutlineFrame.Size=UDim2.new(1,6,1,6); S.OutlineFrame.Position=UDim2.new(0,-3,0,-3); S.OutlineFrame.BackgroundColor3=Color3.fromRGB(40,40,40); S.OutlineFrame.BorderSizePixel=0; S.OutlineFrame.ZIndex=0; S.OutlineFrame.Parent=S.MainFrame; Instance.new("UICorner",S.OutlineFrame).CornerRadius=UDim.new(0,12)
    S.UIStroke=Instance.new("UIStroke"); S.UIStroke.Thickness=3; S.UIStroke.Color=Color3.fromRGB(80,80,80); S.UIStroke.Parent=S.OutlineFrame
    spawn(function() local i=1; while S.UIStroke and S.UIStroke.Parent do local cl=(S.currentTheme=="Neon Light") and {Color3.fromRGB(0,220,255),Color3.fromRGB(165,105,255)} or ((S.currentTheme=="Astro") and {Color3.fromRGB(0,238,255),Color3.fromRGB(165,80,255),Color3.fromRGB(255,70,220),Color3.fromRGB(80,110,255)} or {Color3.fromRGB(255,50,50),Color3.fromRGB(255,150,50),Color3.fromRGB(255,255,50),Color3.fromRGB(50,255,50),Color3.fromRGB(50,150,255),Color3.fromRGB(150,50,255),Color3.fromRGB(255,50,255)}); if i>#cl then i=1 end; TweenService:Create(S.UIStroke,TweenInfo.new(2),{Color=cl[i]}):Play(); i=i+1; wait(2) end end)
    
    S.TitleBar=Instance.new("Frame"); S.TitleBar.Size=UDim2.new(1,0,0,35); S.TitleBar.BackgroundColor3=Color3.fromRGB(30,30,30); S.TitleBar.BorderSizePixel=0; S.TitleBar.ZIndex=50; S.TitleBar.ClipsDescendants=false; S.TitleBar.Parent=S.MainFrame; Instance.new("UICorner",S.TitleBar).CornerRadius=UDim.new(0,10)
    S.TitleText=Instance.new("TextLabel"); S.TitleText.Size=UDim2.new(0,200,1,0); S.TitleText.Position=UDim2.new(0,15,0,0); S.TitleText.BackgroundTransparency=1; S.TitleText.Text="GitHub MP3 Player"; S.TitleText.TextColor3=Color3.fromRGB(255,255,255); S.TitleText.TextXAlignment=Enum.TextXAlignment.Left; S.TitleText.Font=Enum.Font.GothamBold; S.TitleText.TextSize=16; S.TitleText.Parent=S.TitleBar
    -- Only the title area drags the main window; playlist/search/settings clicks no longer move the GUI.
    local mainDrag=false
    local mainDragStart
    local mainStartPos
    S.TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            -- Only the left title area drags the window; toolbar buttons never drag it.
            local relX=input.Position.X-S.TitleBar.AbsolutePosition.X
            if relX>195 then return end
            mainDrag=true; mainDragStart=input.Position; mainStartPos=S.MainFrame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if mainDrag and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local d=input.Position-mainDragStart
            S.MainFrame.Position=UDim2.new(mainStartPos.X.Scale,mainStartPos.X.Offset+d.X,mainStartPos.Y.Scale,mainStartPos.Y.Offset+d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then mainDrag=false end
    end)
    
    local function mkBtn(tx,px,cl,pr) local b=Instance.new("TextButton"); b.Size=UDim2.new(0,35,0,35); b.Position=UDim2.new(1,px,0,0); b.BackgroundColor3=cl; b.BorderSizePixel=0; b.Text=tx; b.TextColor3=Color3.fromRGB(255,255,255); b.Font=Enum.Font.GothamBold; b.TextSize=18; b.Parent=pr; Instance.new("UICorner",b).CornerRadius=UDim.new(0,8); return b end
    S.InfoButton=mkBtn("ℹ",-200,Color3.fromRGB(100,180,255),S.TitleBar); S.SettingsButton=mkBtn("⚙",-160,Color3.fromRGB(150,150,150),S.TitleBar); S.SearchButton=mkBtn("🔍",-120,Color3.fromRGB(100,150,255),S.TitleBar); local MinimizeButton=mkBtn("-",-80,Color3.fromRGB(255,180,60),S.TitleBar)
    local CloseButton=Instance.new("TextButton"); CloseButton.Name="MainCloseButton"; CloseButton.Size=UDim2.new(0,40,0,35); CloseButton.Position=UDim2.new(1,-40,0,0); CloseButton.BackgroundColor3=Color3.fromRGB(255,60,60); CloseButton.BorderSizePixel=0; CloseButton.Text="X"; CloseButton.TextColor3=Color3.fromRGB(255,255,255); CloseButton.Font=Enum.Font.GothamBold; CloseButton.TextSize=14; CloseButton.Parent=S.TitleBar; CloseButton.Active=true; CloseButton.Selectable=true; CloseButton.ZIndex=50; Instance.new("UICorner",CloseButton).CornerRadius=UDim.new(0,8)
    -- Compact player strip shown by the reworked minimize button.
    S.MinimizedBar=Instance.new("Frame"); S.MinimizedBar.Name="CompactPlayerBar"; S.MinimizedBar.Size=UDim2.new(1,0,0,52); S.MinimizedBar.Position=UDim2.new(0,0,0,35); S.MinimizedBar.BackgroundColor3=Color3.fromRGB(24,24,24); S.MinimizedBar.BorderSizePixel=0; S.MinimizedBar.Visible=false; S.MinimizedBar.Parent=S.MainFrame; Instance.new("UICorner",S.MinimizedBar).CornerRadius=UDim.new(0,8)
    S.MinimizedArtwork=Instance.new("ImageLabel"); S.MinimizedArtwork.Size=UDim2.new(0,42,0,42); S.MinimizedArtwork.Position=UDim2.new(0,7,0,5); S.MinimizedArtwork.BackgroundColor3=Color3.fromRGB(0,0,0); S.MinimizedArtwork.BorderSizePixel=0; S.MinimizedArtwork.Image=""; S.MinimizedArtwork.ScaleType=Enum.ScaleType.Crop; S.MinimizedArtwork.Parent=S.MinimizedBar; Instance.new("UICorner",S.MinimizedArtwork).CornerRadius=UDim.new(0,6)
    S.MinimizedSongLabel=Instance.new("TextLabel"); S.MinimizedSongLabel.Size=UDim2.new(1,-145,1,0); S.MinimizedSongLabel.Position=UDim2.new(0,57,0,0); S.MinimizedSongLabel.BackgroundTransparency=1; S.MinimizedSongLabel.Text="Nothing playing"; S.MinimizedSongLabel.TextColor3=Color3.fromRGB(255,255,255); S.MinimizedSongLabel.TextXAlignment=Enum.TextXAlignment.Left; S.MinimizedSongLabel.Font=Enum.Font.GothamBold; S.MinimizedSongLabel.TextSize=12; S.MinimizedSongLabel.TextTruncate=Enum.TextTruncate.AtEnd; S.MinimizedSongLabel.Parent=S.MinimizedBar
    S.MinimizedPauseButton=Instance.new("ImageButton"); S.MinimizedPauseButton.Size=UDim2.new(0,30,0,30); S.MinimizedPauseButton.Position=UDim2.new(1,-75,0.5,-15); S.MinimizedPauseButton.BackgroundColor3=Color3.fromRGB(0,0,0); S.MinimizedPauseButton.BorderSizePixel=0; S.MinimizedPauseButton.Image="rbxassetid://80704722265943"; S.MinimizedPauseButton.Parent=S.MinimizedBar; Instance.new("UICorner",S.MinimizedPauseButton).CornerRadius=UDim.new(1,0)
    S.MinimizedExpandButton=Instance.new("TextButton"); S.MinimizedExpandButton.Size=UDim2.new(0,30,0,30); S.MinimizedExpandButton.Position=UDim2.new(1,-38,0.5,-15); S.MinimizedExpandButton.BackgroundColor3=Color3.fromRGB(55,55,55); S.MinimizedExpandButton.BorderSizePixel=0; S.MinimizedExpandButton.Text="↗"; S.MinimizedExpandButton.TextColor3=Color3.fromRGB(255,255,255); S.MinimizedExpandButton.Font=Enum.Font.GothamBold; S.MinimizedExpandButton.TextSize=17; S.MinimizedExpandButton.Parent=S.MinimizedBar; Instance.new("UICorner",S.MinimizedExpandButton).CornerRadius=UDim.new(1,0)
    
    -- Settings Panel
    S.SettingsPanel=Instance.new("Frame"); S.SettingsPanel.Size=UDim2.new(1,0,0,280); S.SettingsPanel.Position=UDim2.new(0,0,0,-290); S.SettingsPanel.BackgroundColor3=Color3.fromRGB(35,35,42); S.SettingsPanel.BorderSizePixel=0; S.SettingsPanel.Visible=false; S.SettingsPanel.Parent=S.MainFrame; S.SettingsPanel.ZIndex=10; Instance.new("UICorner",S.SettingsPanel).CornerRadius=UDim.new(0,8); S.SettingsPanelUIStroke=Instance.new("UIStroke",S.SettingsPanel); S.SettingsPanelUIStroke.Thickness=3.5; S.SettingsPanelUIStroke.Color=Color3.fromRGB(150,150,160); S.SettingsPanelUIStroke.Transparency=0.5
    local settingsTabBtn=Instance.new("TextButton"); settingsTabBtn.Size=UDim2.new(1/3,0,0,28); settingsTabBtn.Position=UDim2.new(0,0,0,1); settingsTabBtn.BackgroundColor3=Color3.fromRGB(100,150,255); settingsTabBtn.BorderSizePixel=0; settingsTabBtn.Text="⚙ Settings"; settingsTabBtn.TextColor3=Color3.fromRGB(255,255,255); settingsTabBtn.Font=Enum.Font.GothamBold; settingsTabBtn.TextSize=11; settingsTabBtn.Parent=S.SettingsPanel; settingsTabBtn.ZIndex=11; Instance.new("UICorner",settingsTabBtn).CornerRadius=UDim.new(0,5)
    local playingTabBtn=Instance.new("TextButton"); playingTabBtn.Size=UDim2.new(1/3,0,0,28); playingTabBtn.Position=UDim2.new(1/3,0,0,1); playingTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); playingTabBtn.BorderSizePixel=0; playingTabBtn.Text="🎵 Playing"; playingTabBtn.TextColor3=Color3.fromRGB(255,255,255); playingTabBtn.Font=Enum.Font.GothamBold; playingTabBtn.TextSize=11; playingTabBtn.Parent=S.SettingsPanel; playingTabBtn.ZIndex=11; Instance.new("UICorner",playingTabBtn).CornerRadius=UDim.new(0,5)
    
    -- Auto Execute is pinned beneath the tabs so it is immediately discoverable.
    -- The remaining settings keep their own scrolling area below this fixed row.
    S.SettingsScrollFrame=Instance.new("ScrollingFrame"); S.SettingsScrollFrame.Size=UDim2.new(1,-5,1,-37); S.SettingsScrollFrame.Position=UDim2.new(0,0,0,35); S.SettingsScrollFrame.BackgroundTransparency=1; S.SettingsScrollFrame.BorderSizePixel=0; S.SettingsScrollFrame.ScrollBarThickness=5; S.SettingsScrollFrame.CanvasSize=UDim2.new(0,0,0,500); S.SettingsScrollFrame.Parent=S.SettingsPanel
    
    local yPos=5; local tl=Instance.new("TextLabel"); tl.Size=UDim2.new(0,120,0,25); tl.Position=UDim2.new(0,15,0,yPos); tl.BackgroundTransparency=1; tl.Text="Theme:"; tl.TextColor3=Color3.fromRGB(220,220,230); tl.TextXAlignment=Enum.TextXAlignment.Left; tl.Font=Enum.Font.GothamBold; tl.TextSize=13; tl.Parent=S.SettingsScrollFrame; yPos=yPos+30
    local td=Instance.new("TextButton"); td.Size=UDim2.new(1,-30,0,30); td.Position=UDim2.new(0,15,0,yPos); td.BackgroundColor3=Color3.fromRGB(60,60,70); td.BorderSizePixel=0; td.Text=S.currentTheme.." ▼"; td.TextColor3=Color3.fromRGB(255,255,255); td.Font=Enum.Font.GothamBold; td.TextSize=13; td.Parent=S.SettingsScrollFrame; Instance.new("UICorner",td).CornerRadius=UDim.new(0,6); yPos=yPos+35
    local tml=Instance.new("ScrollingFrame"); tml.Size=UDim2.new(1,-30,0,55); tml.Position=UDim2.new(0,15,0,yPos); tml.BackgroundColor3=Color3.fromRGB(50,50,58); tml.BorderSizePixel=0; tml.ScrollBarThickness=6; tml.CanvasSize=UDim2.new(0,0,0,0); tml.Visible=false; tml.ZIndex=30; tml.Parent=S.SettingsScrollFrame; Instance.new("UICorner",tml).CornerRadius=UDim.new(0,5)
    local allThemes={"Default","Dark Blue","Light","Neon Light","Dark Light","Bright","Blue","Purple","Red","Green","Midnight","Sunset","Ocean","Rose","Cyberpunk","Forest","Coffee","Aurora","Astro"}
    for i,n in ipairs(allThemes) do local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-10,0,28); b.Position=UDim2.new(0,5,0,(i-1)*30+3); b.BackgroundColor3=Color3.fromRGB(55,55,63); b.BorderSizePixel=0; b.Text=n; b.TextColor3=Color3.fromRGB(255,255,255); b.Font=Enum.Font.Gotham; b.TextSize=12; b.ZIndex=31; b.Parent=tml; Instance.new("UICorner",b).CornerRadius=UDim.new(0,4); b.MouseButton1Click:Connect(function() applyTheme(n); td.Text=n.." ▼"; tml.Visible=false end) end
    tml.CanvasSize=UDim2.new(0,0,0,#allThemes*30+6); td.MouseButton1Click:Connect(function() tml.Visible=not tml.Visible end); yPos=yPos+5
    
    local SaveThemeLabel=Instance.new("TextLabel"); SaveThemeLabel.Size=UDim2.new(0,200,0,25); SaveThemeLabel.Position=UDim2.new(0,15,0,yPos+5); SaveThemeLabel.BackgroundTransparency=1; SaveThemeLabel.Text="Save Theme:"; SaveThemeLabel.TextColor3=Color3.fromRGB(220,220,230); SaveThemeLabel.TextXAlignment=Enum.TextXAlignment.Left; SaveThemeLabel.Font=Enum.Font.GothamBold; SaveThemeLabel.TextSize=13; SaveThemeLabel.Parent=S.SettingsScrollFrame
    S.SaveThemeToggle=Instance.new("TextButton"); S.SaveThemeToggle.Size=UDim2.new(0,60,0,28); S.SaveThemeToggle.Position=UDim2.new(0,220,0,yPos+5); S.SaveThemeToggle.BorderSizePixel=0; S.SaveThemeToggle.Font=Enum.Font.GothamBold; S.SaveThemeToggle.TextSize=12; S.SaveThemeToggle.TextColor3=Color3.fromRGB(255,255,255); S.SaveThemeToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.SaveThemeToggle).CornerRadius=UDim.new(0,6)
    S.SaveThemeToggle.MouseButton1Click:Connect(function() S.saveThemeEnabled=not S.saveThemeEnabled; updateSaveThemeToggle(); if S.saveThemeEnabled then saveSettings() else pcall(function() if isfile and isfile(SETTINGS_FILE) then delfile(SETTINGS_FILE) end end) end end)
    local RememberKeyLabel=Instance.new("TextLabel"); RememberKeyLabel.Size=UDim2.new(0,200,0,25); RememberKeyLabel.Position=UDim2.new(0,15,0,yPos+40); RememberKeyLabel.BackgroundTransparency=1; RememberKeyLabel.Text="Remember Key:"; RememberKeyLabel.TextColor3=Color3.fromRGB(220,220,230); RememberKeyLabel.TextXAlignment=Enum.TextXAlignment.Left; RememberKeyLabel.Font=Enum.Font.GothamBold; RememberKeyLabel.TextSize=13; RememberKeyLabel.Parent=S.SettingsScrollFrame
    S.RememberKeyToggle=Instance.new("TextButton"); S.RememberKeyToggle.Size=UDim2.new(0,60,0,28); S.RememberKeyToggle.Position=UDim2.new(0,220,0,yPos+40); S.RememberKeyToggle.BorderSizePixel=0; S.RememberKeyToggle.Font=Enum.Font.GothamBold; S.RememberKeyToggle.TextSize=12; S.RememberKeyToggle.TextColor3=Color3.fromRGB(255,255,255); S.RememberKeyToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.RememberKeyToggle).CornerRadius=UDim.new(0,6)
    S.RememberKeyToggle.MouseButton1Click:Connect(function() S.rememberKeyEnabled=not S.rememberKeyEnabled; updateRememberKeyToggle(); if S.rememberKeyEnabled then if S.isKeyCorrect then saveKeyState() end else deleteKeyFile() end end)
    local SavePlaylistLabel=Instance.new("TextLabel"); SavePlaylistLabel.Size=UDim2.new(0,200,0,25); SavePlaylistLabel.Position=UDim2.new(0,15,0,yPos+75); SavePlaylistLabel.BackgroundTransparency=1; SavePlaylistLabel.Text="Save Playlist:"; SavePlaylistLabel.TextColor3=Color3.fromRGB(220,220,230); SavePlaylistLabel.TextXAlignment=Enum.TextXAlignment.Left; SavePlaylistLabel.Font=Enum.Font.GothamBold; SavePlaylistLabel.TextSize=13; SavePlaylistLabel.Parent=S.SettingsScrollFrame
    S.SavePlaylistToggle=Instance.new("TextButton"); S.SavePlaylistToggle.Size=UDim2.new(0,60,0,28); S.SavePlaylistToggle.Position=UDim2.new(0,220,0,yPos+75); S.SavePlaylistToggle.BorderSizePixel=0; S.SavePlaylistToggle.Font=Enum.Font.GothamBold; S.SavePlaylistToggle.TextSize=12; S.SavePlaylistToggle.TextColor3=Color3.fromRGB(255,255,255); S.SavePlaylistToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.SavePlaylistToggle).CornerRadius=UDim.new(0,6)
    S.ResetPlaylistButton=Instance.new("TextButton"); S.ResetPlaylistButton.Size=UDim2.new(0,84,0,28); S.ResetPlaylistButton.Position=UDim2.new(0,285,0,yPos+75); S.ResetPlaylistButton.BorderSizePixel=0; S.ResetPlaylistButton.BackgroundColor3=Color3.fromRGB(100,100,105); S.ResetPlaylistButton.Font=Enum.Font.GothamBold; S.ResetPlaylistButton.TextSize=9; S.ResetPlaylistButton.TextTruncate=Enum.TextTruncate.AtEnd; S.ResetPlaylistButton.ClipsDescendants=true; S.ResetPlaylistButton.TextColor3=Color3.fromRGB(255,255,255); S.ResetPlaylistButton.Text="LOCKED"; S.ResetPlaylistButton.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.ResetPlaylistButton).CornerRadius=UDim.new(0,6)
    S.SavePlaylistToggle.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then showNotification("Playlist","🔒 Enter the key first!",2); updateSavePlaylistToggle(); return end
        S.savePlaylistEnabled=not S.savePlaylistEnabled
        if S.savePlaylistEnabled then
            savePlaylistOrder()
            saveUserPlaylist()
        else
            clearPlaylistOrder()
        end
        saveSettings()
        updateSavePlaylistToggle()
        showNotification("Playlist",S.savePlaylistEnabled and "✅ Save Playlist ON" or "⏹ Save Playlist OFF",2)
    end)
    S.ResetPlaylistButton.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then showNotification("Playlist","🔒 Enter the key first!",2); return end
        clearPlaylistOrder()
        loadPlaylist()
        S.currentPlaylistIndex=0
        updatePlaylistDisplay()
        showNotification("Playlist","↩ Playlist order reset!",2)
    end)
    S.ClearDebugConsoleLabel=Instance.new("TextLabel")
    S.ClearDebugConsoleLabel.Name="ClearDebugConsoleLabel"
    S.ClearDebugConsoleLabel.Size=UDim2.new(0,195,0,28)
    S.ClearDebugConsoleLabel.Position=UDim2.new(0,15,0,yPos+108)
    S.ClearDebugConsoleLabel.BackgroundTransparency=1
    S.ClearDebugConsoleLabel.Text="Clear Debug+Console.txt"
    S.ClearDebugConsoleLabel.TextColor3=Color3.fromRGB(220,220,230)
    S.ClearDebugConsoleLabel.Font=Enum.Font.GothamBold
    S.ClearDebugConsoleLabel.TextSize=11
    S.ClearDebugConsoleLabel.TextXAlignment=Enum.TextXAlignment.Left
    S.ClearDebugConsoleLabel.Parent=S.SettingsScrollFrame

    S.ClearDebugConsoleButton=Instance.new("TextButton")
    S.ClearDebugConsoleButton.Name="ClearDebugConsoleButton"
    S.ClearDebugConsoleButton.Size=UDim2.new(0,60,0,28)
    S.ClearDebugConsoleButton.Position=UDim2.new(0,220,0,yPos+108)
    S.ClearDebugConsoleButton.BackgroundColor3=Color3.fromRGB(180,80,80)
    S.ClearDebugConsoleButton.BorderSizePixel=0
    S.ClearDebugConsoleButton.Text="Clear"
    S.ClearDebugConsoleButton.TextColor3=Color3.fromRGB(255,255,255)
    S.ClearDebugConsoleButton.Font=Enum.Font.GothamBold
    S.ClearDebugConsoleButton.TextSize=11
    S.ClearDebugConsoleButton.Parent=S.SettingsScrollFrame
    Instance.new("UICorner",S.ClearDebugConsoleButton).CornerRadius=UDim.new(0,6)
    S.ClearDebugConsoleButton.Activated:Connect(function()
        local cleared = 0
        local failures = {}
        local function clearTextFile(path)
            if type(isfile) == "function" and not isfile(path) then return end
            local ok, err = pcall(function()
                if type(writefile) ~= "function" then error("Executor file writing is unavailable") end
                writefile(path, "")
            end)
            if ok then cleared = cleared + 1 else table.insert(failures, tostring(path) .. ": " .. tostring(err)) end
        end
        clearTextFile(DEBUG_FILE)
        -- Clear the persistent Console.txt file and every timestamped .txt
        -- export created by the Console tab. Do not clear live in-app entries.
        clearTextFile(MUSIC_FOLDER .. "/Console.txt")
        local consoleFolder = MUSIC_FOLDER .. "/ConsoleLogs"
        if type(listfiles) == "function" then
            local listOk, paths = pcall(function() return listfiles(consoleFolder) end)
            if listOk and type(paths) == "table" then
                for _, path in ipairs(paths) do
                    local normalized = tostring(path):gsub("\\", "/")
                    if string.lower(normalized):match("%.txt$") then clearTextFile(normalized) end
                end
            elseif not listOk then
                table.insert(failures, "ConsoleLogs: " .. tostring(paths))
            end
        end
        if #failures == 0 then
            showNotification("Clear", "Cleared Debug.txt and saved Console .txt files. Live Console entries were kept.", 3)
        else
            showNotification("Clear", "Some files could not be cleared: " .. table.concat(failures, " | "), 5)
        end
    end)
    local SliderColorLabel=Instance.new("TextLabel"); SliderColorLabel.Size=UDim2.new(0,200,0,25); SliderColorLabel.Position=UDim2.new(0,15,0,yPos+145); SliderColorLabel.BackgroundTransparency=1; SliderColorLabel.Text="Slider Color:"; SliderColorLabel.TextColor3=Color3.fromRGB(220,220,230); SliderColorLabel.TextXAlignment=Enum.TextXAlignment.Left; SliderColorLabel.Font=Enum.Font.GothamBold; SliderColorLabel.TextSize=13; SliderColorLabel.Parent=S.SettingsScrollFrame
    S.SliderColorToggle=Instance.new("TextButton"); S.SliderColorToggle.Size=UDim2.new(0,60,0,28); S.SliderColorToggle.Position=UDim2.new(0,220,0,yPos+145); S.SliderColorToggle.BorderSizePixel=0; S.SliderColorToggle.Font=Enum.Font.GothamBold; S.SliderColorToggle.TextSize=12; S.SliderColorToggle.TextColor3=Color3.fromRGB(255,255,255); S.SliderColorToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.SliderColorToggle).CornerRadius=UDim.new(0,6)
    S.SliderColorToggle.MouseButton1Click:Connect(function() S.timeSliderBlue=not S.timeSliderBlue; updateSliderColors(); updateSliderColorToggle(); if S.saveThemeEnabled then saveSettings() end end)
    local MiniPlayLabel=Instance.new("TextLabel"); MiniPlayLabel.Size=UDim2.new(0,200,0,25); MiniPlayLabel.Position=UDim2.new(0,15,0,yPos+180); MiniPlayLabel.BackgroundTransparency=1; MiniPlayLabel.Text="Mini Play Mode:"; MiniPlayLabel.TextColor3=Color3.fromRGB(220,220,230); MiniPlayLabel.TextXAlignment=Enum.TextXAlignment.Left; MiniPlayLabel.Font=Enum.Font.GothamBold; MiniPlayLabel.TextSize=13; MiniPlayLabel.Parent=S.SettingsScrollFrame
    S.MiniPlayToggle=Instance.new("TextButton"); S.MiniPlayToggle.Size=UDim2.new(0,60,0,28); S.MiniPlayToggle.Position=UDim2.new(0,220,0,yPos+180); S.MiniPlayToggle.BorderSizePixel=0; S.MiniPlayToggle.Font=Enum.Font.GothamBold; S.MiniPlayToggle.TextSize=12; S.MiniPlayToggle.TextColor3=Color3.fromRGB(255,255,255); S.MiniPlayToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.MiniPlayToggle).CornerRadius=UDim.new(0,6)
    local ExtraMiniLabel=Instance.new("TextLabel"); ExtraMiniLabel.Size=UDim2.new(0,200,0,25); ExtraMiniLabel.Position=UDim2.new(0,15,0,yPos+215); ExtraMiniLabel.BackgroundTransparency=1; ExtraMiniLabel.Text="Extra Mini Mode:"; ExtraMiniLabel.TextColor3=Color3.fromRGB(220,220,230); ExtraMiniLabel.TextXAlignment=Enum.TextXAlignment.Left; ExtraMiniLabel.Font=Enum.Font.GothamBold; ExtraMiniLabel.TextSize=13; ExtraMiniLabel.Parent=S.SettingsScrollFrame
    S.ExtraMiniToggle=Instance.new("TextButton"); S.ExtraMiniToggle.Size=UDim2.new(0,60,0,28); S.ExtraMiniToggle.Position=UDim2.new(0,220,0,yPos+215); S.ExtraMiniToggle.BorderSizePixel=0; S.ExtraMiniToggle.Font=Enum.Font.GothamBold; S.ExtraMiniToggle.TextSize=12; S.ExtraMiniToggle.TextColor3=Color3.fromRGB(255,255,255); S.ExtraMiniToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.ExtraMiniToggle).CornerRadius=UDim.new(0,6)
    S.ExtraMiniToggle.Activated:Connect(function() toggleExtraMiniMode() end)
    local YouTubeModeLabel=Instance.new("TextLabel"); YouTubeModeLabel.Size=UDim2.new(0,200,0,25); YouTubeModeLabel.Position=UDim2.new(0,15,0,yPos+250); YouTubeModeLabel.BackgroundTransparency=1; YouTubeModeLabel.Text="YouTube Mode:"; YouTubeModeLabel.TextColor3=Color3.fromRGB(220,220,230); YouTubeModeLabel.TextXAlignment=Enum.TextXAlignment.Left; YouTubeModeLabel.Font=Enum.Font.GothamBold; YouTubeModeLabel.TextSize=13; YouTubeModeLabel.Parent=S.SettingsScrollFrame
    S.YouTubeModeToggle=Instance.new("TextButton"); S.YouTubeModeToggle.Size=UDim2.new(0,60,0,28); S.YouTubeModeToggle.Position=UDim2.new(0,220,0,yPos+250); S.YouTubeModeToggle.BorderSizePixel=0; S.YouTubeModeToggle.Font=Enum.Font.GothamBold; S.YouTubeModeToggle.TextSize=12; S.YouTubeModeToggle.TextColor3=Color3.fromRGB(255,255,255); S.YouTubeModeToggle.Text=S.isKeyCorrect and "OFF" or "LOCKED"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(180,80,80); S.YouTubeModeToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.YouTubeModeToggle).CornerRadius=UDim.new(0,6)
    registerForTranslation(YouTubeModeLabel,"YouTube Mode:")
    local KeybindLabel=Instance.new("TextLabel"); KeybindLabel.Size=UDim2.new(0,200,0,25); KeybindLabel.Position=UDim2.new(0,15,0,yPos+285); KeybindLabel.BackgroundTransparency=1; KeybindLabel.Text="Keybinds:"; KeybindLabel.TextColor3=Color3.fromRGB(220,220,230); KeybindLabel.TextXAlignment=Enum.TextXAlignment.Left; KeybindLabel.Font=Enum.Font.GothamBold; KeybindLabel.TextSize=13; KeybindLabel.Parent=S.SettingsScrollFrame
    S.KeybindToggle=Instance.new("TextButton"); S.KeybindToggle.Size=UDim2.new(0,60,0,28); S.KeybindToggle.Position=UDim2.new(0,220,0,yPos+285); S.KeybindToggle.BorderSizePixel=0; S.KeybindToggle.Font=Enum.Font.GothamBold; S.KeybindToggle.TextSize=12; S.KeybindToggle.TextColor3=Color3.fromRGB(255,255,255); S.KeybindToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.KeybindToggle).CornerRadius=UDim.new(0,6)
    S.KeybindToggle.MouseButton1Click:Connect(function() S.keybindEnabled=not S.keybindEnabled; updateKeybindToggle(); saveSettings(); setupKeybind() end)
    
    local AutoTranslateLabel=Instance.new("TextLabel"); AutoTranslateLabel.Size=UDim2.new(0,200,0,25); AutoTranslateLabel.Position=UDim2.new(0,15,0,yPos+320); AutoTranslateLabel.BackgroundTransparency=1; AutoTranslateLabel.Text="Auto Translate:"; AutoTranslateLabel.TextColor3=Color3.fromRGB(220,220,230); AutoTranslateLabel.TextXAlignment=Enum.TextXAlignment.Left; AutoTranslateLabel.Font=Enum.Font.GothamBold; AutoTranslateLabel.TextSize=13; AutoTranslateLabel.Parent=S.SettingsScrollFrame
    S.AutoTranslateToggle=Instance.new("TextButton"); S.AutoTranslateToggle.Size=UDim2.new(0,60,0,28); S.AutoTranslateToggle.Position=UDim2.new(0,220,0,yPos+320); S.AutoTranslateToggle.BorderSizePixel=0; S.AutoTranslateToggle.Font=Enum.Font.GothamBold; S.AutoTranslateToggle.TextSize=12; S.AutoTranslateToggle.TextColor3=Color3.fromRGB(255,255,255); S.AutoTranslateToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.AutoTranslateToggle).CornerRadius=UDim.new(0,6)
    S.AutoTranslateToggle.MouseButton1Click:Connect(function() toggleAutoTranslate() end)

    local AutoExecuteLabel=Instance.new("TextLabel"); AutoExecuteLabel.Size=UDim2.new(0,200,0,25); AutoExecuteLabel.Position=UDim2.new(0,15,0,yPos+355); AutoExecuteLabel.BackgroundTransparency=1; AutoExecuteLabel.Text="Auto Execute:"; AutoExecuteLabel.TextColor3=Color3.fromRGB(220,220,230); AutoExecuteLabel.TextXAlignment=Enum.TextXAlignment.Left; AutoExecuteLabel.Font=Enum.Font.GothamBold; AutoExecuteLabel.TextSize=13; AutoExecuteLabel.Parent=S.SettingsScrollFrame
    S.AutoExecuteToggle=Instance.new("TextButton"); S.AutoExecuteToggle.Size=UDim2.new(0,60,0,28); S.AutoExecuteToggle.Position=UDim2.new(0,220,0,yPos+355); S.AutoExecuteToggle.BorderSizePixel=0; S.AutoExecuteToggle.Font=Enum.Font.GothamBold; S.AutoExecuteToggle.TextSize=12; S.AutoExecuteToggle.TextColor3=Color3.fromRGB(255,255,255); S.AutoExecuteToggle.Parent=S.SettingsScrollFrame; Instance.new("UICorner",S.AutoExecuteToggle).CornerRadius=UDim.new(0,6)
    updateAutoExecuteToggle()
    S.AutoExecuteToggle.MouseButton1Click:Connect(function()
        S.autoExecuteEnabled = not S.autoExecuteEnabled
        updateAutoExecuteToggle()
        saveSettings()
        if S.autoExecuteEnabled then
            queueAutoExecute()
        else
            showNotification("Auto Execute", "Disabled for the next teleport.", 2)
        end
    end)
    
    local AutoHideOffscreenLabel=Instance.new("TextLabel")
    AutoHideOffscreenLabel.Size=UDim2.new(0,200,0,25)
    AutoHideOffscreenLabel.Position=UDim2.new(0,15,0,yPos+390)
    AutoHideOffscreenLabel.BackgroundTransparency=1
    AutoHideOffscreenLabel.Text="Auto Hide Offscreen (35%):"
    AutoHideOffscreenLabel.TextColor3=Color3.fromRGB(220,220,230)
    AutoHideOffscreenLabel.TextXAlignment=Enum.TextXAlignment.Left
    AutoHideOffscreenLabel.Font=Enum.Font.GothamBold
    AutoHideOffscreenLabel.TextSize=12
    AutoHideOffscreenLabel.Parent=S.SettingsScrollFrame
    S.AutoHideOffscreenToggle=Instance.new("TextButton")
    S.AutoHideOffscreenToggle.Size=UDim2.new(0,60,0,28)
    S.AutoHideOffscreenToggle.Position=UDim2.new(0,220,0,yPos+390)
    S.AutoHideOffscreenToggle.BorderSizePixel=0
    S.AutoHideOffscreenToggle.Font=Enum.Font.GothamBold
    S.AutoHideOffscreenToggle.TextSize=12
    S.AutoHideOffscreenToggle.TextColor3=Color3.fromRGB(255,255,255)
    S.AutoHideOffscreenToggle.Parent=S.SettingsScrollFrame
    Instance.new("UICorner",S.AutoHideOffscreenToggle).CornerRadius=UDim.new(0,6)
    updateAutoHideOffscreenToggle()
    S.AutoHideOffscreenToggle.Activated:Connect(function()
        S.autoHideOffscreenEnabled=not S.autoHideOffscreenEnabled
        updateAutoHideOffscreenToggle()
        saveSettings()
        showNotification("Auto Hide Offscreen",S.autoHideOffscreenEnabled and "ON — hides when 35% or more is outside the screen" or "OFF",3)
    end)
    local RecommendedDeviceLabel=Instance.new("TextLabel")
    RecommendedDeviceLabel.Size=UDim2.new(1,-30,0,20)
    RecommendedDeviceLabel.Position=UDim2.new(0,15,0,yPos+422)
    RecommendedDeviceLabel.BackgroundTransparency=1
    RecommendedDeviceLabel.Text="Recommended device: iPad"
    RecommendedDeviceLabel.TextColor3=Color3.fromRGB(155,165,190)
    RecommendedDeviceLabel.Font=Enum.Font.Gotham
    RecommendedDeviceLabel.TextSize=10
    RecommendedDeviceLabel.TextXAlignment=Enum.TextXAlignment.Left
    RecommendedDeviceLabel.Parent=S.SettingsScrollFrame

    S.SettingsScrollFrame.CanvasSize=UDim2.new(0,0,0,yPos+485)
    
    -- Sound Effects Tab
    S.playingPanel=Instance.new("Frame"); S.playingPanel.Size=UDim2.new(1,0,1,-35); S.playingPanel.Position=UDim2.new(0,0,0,33); S.playingPanel.BackgroundColor3=Color3.fromRGB(35,35,42); S.playingPanel.BorderSizePixel=0; S.playingPanel.Visible=false; S.playingPanel.Parent=S.SettingsPanel; S.playingPanel.ZIndex=11; Instance.new("UICorner",S.playingPanel).CornerRadius=UDim.new(0,6)
    S.playingSongLabel=Instance.new("TextLabel"); S.playingSongLabel.Size=UDim2.new(1,-20,0,25); S.playingSongLabel.Position=UDim2.new(0,10,0,5); S.playingSongLabel.BackgroundTransparency=1; S.playingSongLabel.Text='Now Playing: <font color="#888888">Nothing</font>'; S.playingSongLabel.TextColor3=Color3.fromRGB(200,200,220); S.playingSongLabel.Font=Enum.Font.GothamBold; S.playingSongLabel.TextSize=12; S.playingSongLabel.TextTruncate=Enum.TextTruncate.AtEnd; S.playingSongLabel.TextXAlignment=Enum.TextXAlignment.Left; S.playingSongLabel.RichText=true; S.playingSongLabel.Parent=S.playingPanel
    S.soundEffectScrollFrame=Instance.new("ScrollingFrame"); S.soundEffectScrollFrame.Size=UDim2.new(1,-10,1,-40); S.soundEffectScrollFrame.Position=UDim2.new(0,5,0,35); S.soundEffectScrollFrame.BackgroundTransparency=1; S.soundEffectScrollFrame.BorderSizePixel=0; S.soundEffectScrollFrame.ScrollBarThickness=6; S.soundEffectScrollFrame.CanvasSize=UDim2.new(0,0,0,0); S.soundEffectScrollFrame.Parent=S.playingPanel
    local pluginTabBtn=Instance.new("TextButton"); pluginTabBtn.Size=UDim2.new(1/3,0,0,28); pluginTabBtn.Position=UDim2.new(2/3,0,0,1); pluginTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); pluginTabBtn.BorderSizePixel=0; pluginTabBtn.Text="Console"; pluginTabBtn.TextColor3=Color3.fromRGB(255,255,255); pluginTabBtn.Font=Enum.Font.GothamBold; pluginTabBtn.TextSize=11; pluginTabBtn.Parent=S.SettingsPanel; pluginTabBtn.ZIndex=11; Instance.new("UICorner",pluginTabBtn).CornerRadius=UDim.new(0,5)
    S.PluginTabButton=pluginTabBtn
    S.PluginPanel=Instance.new("Frame"); S.PluginPanel.Name="ConsolePanel"; S.PluginPanel.Size=UDim2.new(1,0,1,-35); S.PluginPanel.Position=UDim2.new(0,0,0,33); S.PluginPanel.BackgroundColor3=Color3.fromRGB(35,35,42); S.PluginPanel.BorderSizePixel=0; S.PluginPanel.Visible=false; S.PluginPanel.Parent=S.SettingsPanel; S.PluginPanel.ZIndex=11; Instance.new("UICorner",S.PluginPanel).CornerRadius=UDim.new(0,6)
    -- Client console: mirrors LogService output (prints, warnings, errors, and info).
    S.ConsoleLogEntries={}
    local consoleTitle=Instance.new("TextLabel")
    consoleTitle.Size=UDim2.new(1,-190,0,25); consoleTitle.Position=UDim2.new(0,10,0,5)
    consoleTitle.BackgroundTransparency=1; consoleTitle.Text="CLIENT OUTPUT"
    consoleTitle.TextColor3=Color3.fromRGB(225,235,255); consoleTitle.Font=Enum.Font.GothamBold
    consoleTitle.TextSize=11; consoleTitle.TextXAlignment=Enum.TextXAlignment.Left
    consoleTitle.Parent=S.PluginPanel
    S.ConsoleStatus=Instance.new("TextLabel")
    S.ConsoleStatus.Size=UDim2.new(1,-20,0,16); S.ConsoleStatus.Position=UDim2.new(0,10,1,-19)
    S.ConsoleStatus.BackgroundTransparency=1; S.ConsoleStatus.Text="Listening to client output"
    S.ConsoleStatus.TextColor3=Color3.fromRGB(145,165,190); S.ConsoleStatus.Font=Enum.Font.Gotham
    S.ConsoleStatus.TextSize=9; S.ConsoleStatus.TextXAlignment=Enum.TextXAlignment.Left
    S.ConsoleStatus.Parent=S.PluginPanel
    local consoleClear=Instance.new("TextButton")
    consoleClear.Size=UDim2.new(0,76,0,25); consoleClear.Position=UDim2.new(1,-166,0,5)
    consoleClear.BackgroundColor3=Color3.fromRGB(135,65,75); consoleClear.BorderSizePixel=0
    consoleClear.Text="Clear Log"; consoleClear.TextColor3=Color3.new(1,1,1)
    consoleClear.Font=Enum.Font.GothamBold; consoleClear.TextSize=9; consoleClear.Parent=S.PluginPanel
    Instance.new("UICorner",consoleClear).CornerRadius=UDim.new(0,6)
    local consoleExport=Instance.new("TextButton")
    consoleExport.Size=UDim2.new(0,82,0,25); consoleExport.Position=UDim2.new(1,-84,0,5)
    consoleExport.BackgroundColor3=Color3.fromRGB(55,125,185); consoleExport.BorderSizePixel=0
    consoleExport.Text="Export .txt"; consoleExport.TextColor3=Color3.new(1,1,1)
    consoleExport.Font=Enum.Font.GothamBold; consoleExport.TextSize=9; consoleExport.Parent=S.PluginPanel
    Instance.new("UICorner",consoleExport).CornerRadius=UDim.new(0,6)
    S.ConsoleScroll=Instance.new("ScrollingFrame")
    S.ConsoleScroll.Name="ConsoleOutputScroll"; S.ConsoleScroll.Size=UDim2.new(1,-12,1,-52)
    S.ConsoleScroll.Position=UDim2.new(0,6,0,34); S.ConsoleScroll.BackgroundColor3=Color3.fromRGB(15,18,25)
    S.ConsoleScroll.BorderSizePixel=0; S.ConsoleScroll.ScrollBarThickness=8
    S.ConsoleScroll.ScrollBarImageColor3=Color3.fromRGB(100,175,255)
    S.ConsoleScroll.ScrollBarImageTransparency=0
    S.ConsoleScroll.VerticalScrollBarInset=Enum.ScrollBarInset.Always
    S.ConsoleScroll.CanvasSize=UDim2.new(0,0,0,0); S.ConsoleScroll.AutomaticCanvasSize=Enum.AutomaticSize.None
    S.ConsoleScroll.ScrollingDirection=Enum.ScrollingDirection.Y
    S.ConsoleScroll.ScrollingEnabled=true; S.ConsoleScroll.Active=true
    S.ConsoleScroll.Parent=S.PluginPanel
    Instance.new("UICorner",S.ConsoleScroll).CornerRadius=UDim.new(0,6)
    local consolePadding=Instance.new("UIPadding")
    consolePadding.PaddingTop=UDim.new(0,5); consolePadding.PaddingBottom=UDim.new(0,5)
    consolePadding.PaddingLeft=UDim.new(0,5); consolePadding.PaddingRight=UDim.new(0,5)
    consolePadding.Parent=S.ConsoleScroll
    local consoleLayout=Instance.new("UIListLayout")
    consoleLayout.SortOrder=Enum.SortOrder.LayoutOrder; consoleLayout.Padding=UDim.new(0,3)
    consoleLayout.Parent=S.ConsoleScroll
    local function refreshConsoleCanvas()
        local contentHeight=math.max(0,consoleLayout.AbsoluteContentSize.Y+12)
        S.ConsoleScroll.CanvasSize=UDim2.new(0,0,0,contentHeight)
        -- Keep the view at the newest output while ensuring the vertical
        -- scrollbar becomes usable as soon as the log exceeds the viewport.
        local maxY=math.max(0,contentHeight-S.ConsoleScroll.AbsoluteWindowSize.Y)
        S.ConsoleScroll.CanvasPosition=Vector2.new(0,maxY)
    end
    consoleLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshConsoleCanvas)
    local function consoleTypeName(messageType)
        local raw=tostring(messageType)
        if raw:find("MessageError",1,true) then return "ERROR",Color3.fromRGB(255,105,115) end
        if raw:find("MessageWarning",1,true) then return "WARN",Color3.fromRGB(255,205,105) end
        if raw:find("MessageInfo",1,true) then return "INFO",Color3.fromRGB(120,190,255) end
        return "PRINT",Color3.fromRGB(220,230,240)
    end
    local function addConsoleEntry(message,messageType)
        local _,color=consoleTypeName(messageType)
        -- Show the original output only: no generated [PRINT]/[WARN]/[ERROR]/[INFO] tags.
        local line=tostring(message)
        table.insert(S.ConsoleLogEntries,line)
        local row=Instance.new("Frame")
        row.Name="ConsoleLine"; row.BackgroundTransparency=1; row.BorderSizePixel=0
        row.Size=UDim2.new(1,-4,0,0); row.AutomaticSize=Enum.AutomaticSize.Y
        row.LayoutOrder=#S.ConsoleLogEntries; row.Parent=S.ConsoleScroll
        local copyButton=Instance.new("TextButton")
        copyButton.Name="CopyLine"; copyButton.Size=UDim2.new(0,23,0,16)
        copyButton.Position=UDim2.new(0,0,0,0); copyButton.BackgroundTransparency=1
        copyButton.BorderSizePixel=0; copyButton.Text="[C]"; copyButton.TextColor3=Color3.fromRGB(75,165,255)
        copyButton.Font=Enum.Font.Code; copyButton.TextSize=10; copyButton.TextXAlignment=Enum.TextXAlignment.Left
        copyButton.AutoButtonColor=false; copyButton.Parent=row
        copyButton.Activated:Connect(function()
            if type(setclipboard)=="function" then
                pcall(setclipboard,line)
                S.ConsoleStatus.Text="Copied console line"
            else
                S.ConsoleStatus.Text="Clipboard is unavailable in this executor"
            end
        end)
        local messageLabel=Instance.new("TextLabel")
        messageLabel.Name="Message"; messageLabel.BackgroundTransparency=1; messageLabel.BorderSizePixel=0
        messageLabel.Size=UDim2.new(1,-25,0,0); messageLabel.Position=UDim2.new(0,25,0,0)
        messageLabel.AutomaticSize=Enum.AutomaticSize.Y; messageLabel.Font=Enum.Font.Code
        messageLabel.TextSize=10; messageLabel.TextColor3=color
        messageLabel.TextXAlignment=Enum.TextXAlignment.Left; messageLabel.TextYAlignment=Enum.TextYAlignment.Top
        messageLabel.TextWrapped=true; messageLabel.RichText=false; messageLabel.Text=line
        messageLabel.Parent=row
        while #S.ConsoleLogEntries>300 do table.remove(S.ConsoleLogEntries,1) end
        local rows={}
        for _,child in ipairs(S.ConsoleScroll:GetChildren()) do
            if child:IsA("Frame") and child.Name=="ConsoleLine" then table.insert(rows,child) end
        end
        if #rows>300 then table.sort(rows,function(a,b) return a.LayoutOrder<b.LayoutOrder end); rows[1]:Destroy() end
        task.defer(refreshConsoleCanvas)
    end
    consoleClear.Activated:Connect(function()
        table.clear(S.ConsoleLogEntries)
        for _,child in ipairs(S.ConsoleScroll:GetChildren()) do
            if child:IsA("Frame") and child.Name=="ConsoleLine" then child:Destroy() end
        end
        S.ConsoleStatus.Text="Log cleared"
        refreshConsoleCanvas()
    end)
    consoleExport.Activated:Connect(function()
        local folder=MUSIC_FOLDER.."/ConsoleLogs"
        local ok,message=pcall(function()
            if type(makefolder)=="function" and type(isfolder)=="function" and not isfolder(folder) then makefolder(folder)
            elseif type(makefolder)=="function" and type(isfolder)~="function" then pcall(makefolder,folder) end
            assert(type(writefile)=="function","Executor file writing is unavailable")
            local filename=folder.."/Console_"..os.date("%Y%m%d_%H%M%S")..".txt"
            writefile(filename,table.concat(S.ConsoleLogEntries,"\n"))
            return filename
        end)
        if ok then S.ConsoleStatus.Text="Saved: "..tostring(message)
        else S.ConsoleStatus.Text="Export failed: "..tostring(message) end
    end)
    pcall(function()
        local previous=sharedExecutionEnv.__BRO_MP3_CONSOLE_CONNECTION
        if previous then previous:Disconnect() end
        sharedExecutionEnv.__BRO_MP3_CONSOLE_CONNECTION=LogService.MessageOut:Connect(addConsoleEntry)
    end)
    -- Do not insert a synthetic startup line; the console displays actual client output only.
    settingsTabBtn.MouseButton1Click:Connect(function()
        S.playingTabOpen=false; S.SettingsScrollFrame.Visible=true; S.playingPanel.Visible=false; S.PluginPanel.Visible=false
        if AutoExecuteLabel then AutoExecuteLabel.Visible=true end
        if S.AutoExecuteToggle then S.AutoExecuteToggle.Visible=true end
        settingsTabBtn.BackgroundColor3=Color3.fromRGB(100,150,255); playingTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); pluginTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70)
    end)
    playingTabBtn.MouseButton1Click:Connect(function()
        S.playingTabOpen=true; S.SettingsScrollFrame.Visible=false; S.playingPanel.Visible=true; S.PluginPanel.Visible=false
        if AutoExecuteLabel then AutoExecuteLabel.Visible=false end
        if S.AutoExecuteToggle then S.AutoExecuteToggle.Visible=false end
        playingTabBtn.BackgroundColor3=Color3.fromRGB(100,150,255); settingsTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); pluginTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70)
        if S.playingSongLabel then S.playingSongLabel.Text=S.currentSongName~="" and 'Now Playing: <font color="#ff9944">'..S.currentSongName..'</font>' or 'Now Playing: <font color="#888888">Nothing</font>' end
        updateSoundEffectList()
    end)
    pluginTabBtn.MouseButton1Click:Connect(function()
        S.playingTabOpen=false; S.SettingsScrollFrame.Visible=false; S.playingPanel.Visible=false; S.PluginPanel.Visible=true
        if AutoExecuteLabel then AutoExecuteLabel.Visible=false end
        if S.AutoExecuteToggle then S.AutoExecuteToggle.Visible=false end
        pluginTabBtn.BackgroundColor3=Color3.fromRGB(100,150,255); settingsTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); playingTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70)
    end)
    -- Rebuilt horizontal tab rail: exactly two equal-width tabs fit; swipe to reveal tab 3.
    local settingsTabRail=Instance.new("ScrollingFrame")
    S.SettingsTabRail=settingsTabRail
    settingsTabRail.Name="SettingsTabRail"
    settingsTabRail.Size=UDim2.new(1,0,0,33)
    settingsTabRail.Position=UDim2.new(0,0,0,0)
    settingsTabRail.BackgroundTransparency=1
    settingsTabRail.BorderSizePixel=0
    settingsTabRail.ScrollBarThickness=3
    settingsTabRail.ScrollBarImageColor3=Color3.fromRGB(100,175,255)
    settingsTabRail.ScrollingDirection=Enum.ScrollingDirection.X
    settingsTabRail.AutomaticCanvasSize=Enum.AutomaticSize.None
    settingsTabRail.Active=true
    settingsTabRail.ScrollingEnabled=true
    settingsTabRail.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    settingsTabRail.ClipsDescendants=true
    settingsTabRail.ZIndex=30
    settingsTabRail.CanvasPosition=Vector2.new(0,0)
    settingsTabRail.Parent=S.SettingsPanel
    local settingsTabList={settingsTabBtn,playingTabBtn,pluginTabBtn}
    for _,tab in ipairs(settingsTabList) do
        tab.Parent=settingsTabRail
        tab.AnchorPoint=Vector2.new(0,0)
        tab.Size=UDim2.new(0,0,0,28)
        tab.ZIndex=31
        tab.AutoButtonColor=true
        local tabCorner=tab:FindFirstChildOfClass("UICorner")
        if not tabCorner then
            tabCorner=Instance.new("UICorner")
            tabCorner.Parent=tab
        end
        tabCorner.CornerRadius=UDim.new(0,7)
    end
    local function layoutSettingsTabs()
        local w=math.max(2,settingsTabRail.AbsoluteSize.X)
        local slot=math.floor(w/2)
        local previousX=settingsTabRail.CanvasPosition.X
        settingsTabRail.CanvasSize=UDim2.new(0,slot*3,0,0)
        for i,tab in ipairs(settingsTabList) do
            tab.Position=UDim2.new(0,(i-1)*slot,0,1)
            tab.Size=UDim2.new(0,slot,0,28)
        end
        -- Re-layout/resizing must never jump back to the first tab.
        local maxX=math.max(0,settingsTabRail.CanvasSize.X.Offset-w)
        settingsTabRail.CanvasPosition=Vector2.new(math.clamp(previousX,0,maxX),0)
    end
    task.defer(layoutSettingsTabs)
    settingsTabRail:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutSettingsTabs)
    -- Tab clicks must not change the horizontal scroll position. The user
    -- controls which two tabs are visible by swiping the rail; selecting a tab
    -- must never pull the rail back toward Settings.
    local function showSettingsTab(_index)
        return
    end
    settingsTabBtn.MouseButton1Click:Connect(function() showSettingsTab(1) end)
    playingTabBtn.MouseButton1Click:Connect(function() showSettingsTab(2) end)
    pluginTabBtn.MouseButton1Click:Connect(function() showSettingsTab(3) end)

    -- Info Panel
    S.InfoPanel=Instance.new("Frame"); S.InfoPanel.Size=UDim2.new(0,280,1,0); S.InfoPanel.Position=UDim2.new(0,-290,0,0); S.InfoPanel.BackgroundColor3=Color3.fromRGB(30,35,40); S.InfoPanel.BorderSizePixel=0; S.InfoPanel.Visible=false; S.InfoPanel.Parent=S.MainFrame; S.InfoPanel.ZIndex=10; Instance.new("UICorner",S.InfoPanel).CornerRadius=UDim.new(0,8)
    S.InfoPanelStroke=Instance.new("UIStroke",S.InfoPanel); S.InfoPanelStroke.Thickness=3.5; S.InfoPanelStroke.Color=Color3.fromRGB(150,150,160); S.InfoPanelStroke.Transparency=0.5

    -- Info Panel
    S.InfoPanel=Instance.new("Frame"); S.InfoPanel.Size=UDim2.new(0,280,1,0); S.InfoPanel.Position=UDim2.new(0,-290,0,0); S.InfoPanel.BackgroundColor3=Color3.fromRGB(30,35,40); S.InfoPanel.BorderSizePixel=0; S.InfoPanel.Visible=false; S.InfoPanel.Parent=S.MainFrame; S.InfoPanel.ZIndex=10; Instance.new("UICorner",S.InfoPanel).CornerRadius=UDim.new(0,8)
    S.InfoPanelStroke=Instance.new("UIStroke",S.InfoPanel); S.InfoPanelStroke.Thickness=3.5; S.InfoPanelStroke.Color=Color3.fromRGB(150,150,160); S.InfoPanelStroke.Transparency=0.5

    -- The top tab strip is horizontally scrollable. On a normal 280px panel,
    -- HOW TO USE and DATA are visible first; UPD-LOG is reached by scrolling.
    local infoTabs=Instance.new("ScrollingFrame")
    infoTabs.Name="InfoTabsScroll"
    infoTabs.Size=UDim2.new(1,0,0,35)
    infoTabs.Position=UDim2.new(0,0,0,0)
    infoTabs.BackgroundColor3=Color3.fromRGB(40,45,50)
    infoTabs.BorderSizePixel=0
    infoTabs.ScrollBarThickness=5
    infoTabs.ScrollBarImageColor3=(S.themes[S.currentTheme] and S.themes[S.currentTheme].scrollBarColor) or Color3.fromRGB(130,130,140)
    infoTabs.ScrollingDirection=Enum.ScrollingDirection.X
    infoTabs.CanvasSize=UDim2.new(0,560,0,0)
    infoTabs.CanvasPosition=Vector2.new(0,0)
    infoTabs.HorizontalScrollBarInset=Enum.ScrollBarInset.None
    infoTabs.VerticalScrollBarInset=Enum.ScrollBarInset.None
    infoTabs.Parent=S.InfoPanel
    S.InfoTabsScroll=infoTabs
    infoTabs.ZIndex=11
    Instance.new("UICorner",infoTabs).CornerRadius=UDim.new(0,6)

    S.InfoHowTab=Instance.new("TextButton")
    S.InfoHowTab.Size=UDim2.new(0,140,0,29)
    S.InfoHowTab.Position=UDim2.new(0,0,0,1)
    S.InfoHowTab.BackgroundColor3=Color3.fromRGB(100,150,255)
    S.InfoHowTab.BorderSizePixel=0
    S.InfoHowTab.Text="📖 HOW TO USE"
    S.InfoHowTab.TextColor3=Color3.fromRGB(255,255,255)
    S.InfoHowTab.Font=Enum.Font.GothamBold
    S.InfoHowTab.TextSize=10
    S.InfoHowTab.Parent=infoTabs
    S.InfoHowTab.ZIndex=100
    S.InfoHowTab.Active=true; S.InfoHowTab.Selectable=true
    Instance.new("UICorner",S.InfoHowTab).CornerRadius=UDim.new(0,6)

    S.InfoDataTab=Instance.new("TextButton")
    S.InfoDataTab.Size=UDim2.new(0,140,0,29)
    S.InfoDataTab.Position=UDim2.new(0,140,0,1)
    S.InfoDataTab.BackgroundColor3=Color3.fromRGB(60,65,72)
    S.InfoDataTab.BorderSizePixel=0
    S.InfoDataTab.Text="📊 DATA"
    S.InfoDataTab.TextColor3=Color3.fromRGB(255,255,255)
    S.InfoDataTab.Font=Enum.Font.GothamBold
    S.InfoDataTab.TextSize=10
    S.InfoDataTab.Parent=infoTabs
    S.InfoDataTab.ZIndex=100
    S.InfoDataTab.Active=true; S.InfoDataTab.Selectable=true
    Instance.new("UICorner",S.InfoDataTab).CornerRadius=UDim.new(0,6)

    S.InfoUpdTab=Instance.new("TextButton")
    S.InfoUpdTab.Size=UDim2.new(0,140,0,29)
    S.InfoUpdTab.Position=UDim2.new(0,280,0,1)
    S.InfoUpdTab.BackgroundColor3=Color3.fromRGB(60,65,72)
    S.InfoUpdTab.BorderSizePixel=0
    S.InfoUpdTab.Text="📝 UPD-LOG"
    S.InfoUpdTab.TextColor3=Color3.fromRGB(255,255,255)
    S.InfoUpdTab.Font=Enum.Font.GothamBold
    S.InfoUpdTab.TextSize=10
    S.InfoUpdTab.Parent=infoTabs
    S.InfoUpdTab.ZIndex=100
    S.InfoUpdTab.Active=true; S.InfoUpdTab.Selectable=true
    Instance.new("UICorner",S.InfoUpdTab).CornerRadius=UDim.new(0,6)

    S.InfoExtraTab=Instance.new("TextButton")
    S.InfoExtraTab.Size=UDim2.new(0,140,0,29)
    S.InfoExtraTab.Position=UDim2.new(0,420,0,1)
    S.InfoExtraTab.BackgroundColor3=Color3.fromRGB(60,65,72)
    S.InfoExtraTab.BorderSizePixel=0
    S.InfoExtraTab.Text="🔒 EXTRA DATA"
    S.InfoExtraTab.TextColor3=Color3.fromRGB(255,255,255)
    S.InfoExtraTab.Font=Enum.Font.GothamBold
    S.InfoExtraTab.TextSize=10
    S.InfoExtraTab.Visible=true
    if S.isKeyCorrect then S.InfoExtraTab.Text="🔓 EXTRA DATA" end
    S.InfoExtraTab.Parent=infoTabs
    S.InfoExtraTab.ZIndex=100
    S.InfoExtraTab.Active=true
    S.InfoExtraTab.Selectable=true
    S.InfoHowTab.ZIndex=100; S.InfoHowTab.Active=true; S.InfoHowTab.Selectable=true
    S.InfoDataTab.ZIndex=100; S.InfoDataTab.Active=true; S.InfoDataTab.Selectable=true
    S.InfoUpdTab.ZIndex=100; S.InfoUpdTab.Active=true; S.InfoUpdTab.Selectable=true
    Instance.new("UICorner",S.InfoExtraTab).CornerRadius=UDim.new(0,6)

    S.InfoHowFrame=Instance.new("ScrollingFrame")
    S.InfoHowFrame.Size=UDim2.new(1,-20,1,-52)
    S.InfoHowFrame.Position=UDim2.new(0,10,0,47)
    S.InfoHowFrame.BackgroundColor3=Color3.fromRGB(35,40,45)
    S.InfoHowFrame.BorderSizePixel=0
    S.InfoHowFrame.ScrollBarThickness=8
    S.InfoHowFrame.CanvasSize=UDim2.new(0,0,0,0)
    S.InfoHowFrame.Parent=S.InfoPanel
    Instance.new("UICorner",S.InfoHowFrame).CornerRadius=UDim.new(0,6)

    local howText=Instance.new("TextLabel"); howText.Size=UDim2.new(1,-20,0,650); howText.Position=UDim2.new(0,10,0,10); howText.BackgroundTransparency=1
    howText.Text=[[<b>STEPS TO PLAY MUSIC:</b>
<font color="#ff4444">1. UPLOAD</font> <font color="#ffffff">a music from</font> <font color="#ff4444">GitHub</font>
<font color="#ff4444">2. RAW</font> <font color="#ffffff">the uploaded music link</font>
<font color="#ff4444">3. PASTE</font> <font color="#ffffff">the raw GitHub link</font>

<b>PLAYLIST:</b>
<font color="#ffffff">Enter the secret key in the</font>
<font color="#f1c40f">key textbox</font> <font color="#ffffff">to unlock!</font>

<b>EXTRA MINI MODE:</b>
<font color="#ffffff">Compact player with image!</font>

<b>LOOP MODES (Extra Mini):</b>
<font color="#ff4444">RED = No Loop</font>
<font color="#44ff44">GREEN = Single Loop</font>
<font color="#ff9944">ORANGE = Playlist Auto-Next</font>

<b>PLAYLIST DRAG:</b> Drag anywhere on a playlist row (except PLAY/DEL) to reorder songs with animation.

<b>SOUND EFFECTS:</b> Settings > Playing tab — more presets added.

<b>KEYBINDS (PC):</b>
<font color="#ff9944">H</font> - Hide/Show all GUIs
<font color="#ff9944">P</font> - Play/Pause music
<font color="#ff9944">S</font> - Stop music
<font color="#ff9944">M</font> - Mute/Unmute game sounds
<font color="#ff9944">L</font> - Toggle loop ON/OFF

<b>MOBILE:</b> Use Hide button on player
Green Show button to restore

<font color="#9b59b6">DISCORD LINK:</font>
<font color="#3498db">https://discord.gg/hTEvZ3nkZd</font>]]
    howText.TextColor3=Color3.fromRGB(200,220,240); howText.TextXAlignment=Enum.TextXAlignment.Left; howText.TextYAlignment=Enum.TextYAlignment.Top; howText.Font=Enum.Font.Gotham; howText.TextSize=13; howText.TextWrapped=true; howText.RichText=true; howText.Parent=S.InfoHowFrame
    howText:GetPropertyChangedSignal("TextBounds"):Connect(function() S.InfoHowFrame.CanvasSize=UDim2.new(0,0,0,howText.TextBounds.Y+20) end)

    S.InfoDataFrame=Instance.new("Frame"); S.InfoDataFrame.Size=UDim2.new(1,-20,1,-52); S.InfoDataFrame.Position=UDim2.new(0,10,0,47); S.InfoDataFrame.BackgroundColor3=Color3.fromRGB(35,40,45); S.InfoDataFrame.BorderSizePixel=0; S.InfoDataFrame.Visible=false; S.InfoDataFrame.Parent=S.InfoPanel; Instance.new("UICorner",S.InfoDataFrame).CornerRadius=UDim.new(0,6)

    local dataTitle=Instance.new("TextLabel"); dataTitle.Size=UDim2.new(1,-20,0,25); dataTitle.Position=UDim2.new(0,10,0,8); dataTitle.BackgroundTransparency=1; dataTitle.Text="TOP 3 COMPLETED PLAYS"; dataTitle.TextColor3=Color3.fromRGB(255,255,255); dataTitle.Font=Enum.Font.GothamBold; dataTitle.TextSize=12; dataTitle.TextXAlignment=Enum.TextXAlignment.Left; dataTitle.Parent=S.InfoDataFrame
    S.DataEmptyLabel=Instance.new("TextLabel"); S.DataEmptyLabel.Size=UDim2.new(1,-20,0,70); S.DataEmptyLabel.Position=UDim2.new(0,10,0,45); S.DataEmptyLabel.BackgroundTransparency=1; S.DataEmptyLabel.Text="No completed songs yet.\nA play is counted only when the song reaches Ended."; S.DataEmptyLabel.TextColor3=Color3.fromRGB(160,170,180); S.DataEmptyLabel.Font=Enum.Font.Gotham; S.DataEmptyLabel.TextSize=11; S.DataEmptyLabel.TextWrapped=true; S.DataEmptyLabel.Parent=S.InfoDataFrame
    S.DataLastUpdatedLabel=Instance.new("TextLabel"); S.DataLastUpdatedLabel.Size=UDim2.new(1,-20,0,18); S.DataLastUpdatedLabel.Position=UDim2.new(0,10,1,-70); S.DataLastUpdatedLabel.BackgroundTransparency=1; S.DataLastUpdatedLabel.Text="Updated: --:--:--"; S.DataLastUpdatedLabel.TextColor3=Color3.fromRGB(140,150,160); S.DataLastUpdatedLabel.Font=Enum.Font.Gotham; S.DataLastUpdatedLabel.TextSize=9; S.DataLastUpdatedLabel.TextXAlignment=Enum.TextXAlignment.Left; S.DataLastUpdatedLabel.Parent=S.InfoDataFrame
    S.DataRefreshButton=Instance.new("TextButton"); S.DataRefreshButton.Size=UDim2.new(0,78,0,27); S.DataRefreshButton.Position=UDim2.new(1,-88,1,-76); S.DataRefreshButton.BackgroundColor3=Color3.fromRGB(80,140,210); S.DataRefreshButton.BorderSizePixel=0; S.DataRefreshButton.Text="REFRESH"; S.DataRefreshButton.TextColor3=Color3.fromRGB(255,255,255); S.DataRefreshButton.Font=Enum.Font.GothamBold; S.DataRefreshButton.TextSize=9; S.DataRefreshButton.Parent=S.InfoDataFrame; Instance.new("UICorner",S.DataRefreshButton).CornerRadius=UDim.new(0,5)
    local intervalTitle=Instance.new("TextLabel"); intervalTitle.Size=UDim2.new(1,-20,0,18); intervalTitle.Position=UDim2.new(0,10,1,-43); intervalTitle.BackgroundTransparency=1; intervalTitle.Text="Auto refresh interval"; intervalTitle.TextColor3=Color3.fromRGB(190,200,210); intervalTitle.Font=Enum.Font.Gotham; intervalTitle.TextSize=9; intervalTitle.TextXAlignment=Enum.TextXAlignment.Left; intervalTitle.Parent=S.InfoDataFrame
    S.DataIntervalSlider=Instance.new("Frame"); S.DataIntervalSlider.Size=UDim2.new(1,-110,0,8); S.DataIntervalSlider.Position=UDim2.new(0,10,1,-22); S.DataIntervalSlider.BackgroundColor3=Color3.fromRGB(65,70,78); S.DataIntervalSlider.BorderSizePixel=0; S.DataIntervalSlider.Active=true; S.DataIntervalSlider.Parent=S.InfoDataFrame; Instance.new("UICorner",S.DataIntervalSlider).CornerRadius=UDim.new(0,4)
    S.DataIntervalFill=Instance.new("Frame"); S.DataIntervalFill.Size=UDim2.new(0.18,0,1,0); S.DataIntervalFill.BackgroundColor3=Color3.fromRGB(100,180,255); S.DataIntervalFill.BorderSizePixel=0; S.DataIntervalFill.Parent=S.DataIntervalSlider; Instance.new("UICorner",S.DataIntervalFill).CornerRadius=UDim.new(0,4)
    local intervalButton=Instance.new("ImageButton"); intervalButton.Size=UDim2.new(1,0,1,0); intervalButton.BackgroundTransparency=1; intervalButton.Image="rbxassetid://0"; intervalButton.ImageTransparency=1; intervalButton.BorderSizePixel=0; intervalButton.ZIndex=5; intervalButton.Parent=S.DataIntervalSlider
    S.DataIntervalLabel=Instance.new("TextLabel"); S.DataIntervalLabel.Size=UDim2.new(0,82,0,18); S.DataIntervalLabel.Position=UDim2.new(1,-88,1,-27); S.DataIntervalLabel.BackgroundTransparency=1; S.DataIntervalLabel.Text="Auto refresh: 15s"; S.DataIntervalLabel.TextColor3=Color3.fromRGB(120,220,255); S.DataIntervalLabel.Font=Enum.Font.GothamBold; S.DataIntervalLabel.TextSize=9; S.DataIntervalLabel.TextXAlignment=Enum.TextXAlignment.Right; S.DataIntervalLabel.Parent=S.InfoDataFrame

    intervalButton.MouseButton1Down:Connect(function()
        S.isDraggingDataInterval=true
        local mx=mouse.X-S.DataIntervalSlider.AbsolutePosition.X
        local frac=math.clamp(mx/S.DataIntervalSlider.AbsoluteSize.X,0,1)
        setDataRefreshInterval(5+frac*55)
    end)

    -- EXTRA DATA: server/account details, unlocked with the same secret key as Playlist.
    S.InfoExtraFrame=Instance.new("ScrollingFrame")
    S.InfoExtraFrame.Name="ExtraDataFrame"
    S.InfoExtraFrame.Size=UDim2.new(1,-20,1,-52)
    S.InfoExtraFrame.Position=UDim2.new(0,10,0,47)
    S.InfoExtraFrame.BackgroundColor3=Color3.fromRGB(35,40,45)
    S.InfoExtraFrame.BorderSizePixel=0
    S.InfoExtraFrame.ScrollBarThickness=6
    S.InfoExtraFrame.CanvasSize=UDim2.new(0,0,0,305)
    S.InfoExtraFrame.Active=true
    S.InfoExtraFrame.ScrollingDirection=Enum.ScrollingDirection.Y
    S.InfoExtraFrame.AutomaticCanvasSize=Enum.AutomaticSize.None
    S.InfoExtraFrame.ScrollingEnabled=true
    S.InfoExtraFrame.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    S.InfoExtraFrame.Visible=false
    S.InfoExtraFrame.Parent=S.InfoPanel
    Instance.new("UICorner",S.InfoExtraFrame).CornerRadius=UDim.new(0,6)

    S.ExtraDataValues={}
    S.ExtraDataRows={}
    S.ExtraDataHint=nil
    -- One unified game card: thumbnail is the background and the lower title strip
    -- overlays it. The entire card is clickable to open the scrollable detail view.
    S.ExtraGameTitleCard=Instance.new("TextButton")
    S.ExtraGameTitleCard.Name="ExperienceGameCard"
    S.ExtraGameTitleCard.Size=UDim2.new(1,-32,0,108)
    S.ExtraGameTitleCard.Position=UDim2.new(0,16,0,8)
    S.ExtraGameTitleCard.BackgroundColor3=Color3.fromRGB(22,26,38)
    S.ExtraGameTitleCard.BackgroundTransparency=1
    S.ExtraGameTitleCard.BorderSizePixel=0
    S.ExtraGameTitleCard.Text=""
    S.ExtraGameTitleCard.AutoButtonColor=true
    S.ExtraGameTitleCard.ClipsDescendants=true
    S.ExtraGameTitleCard.Parent=S.InfoExtraFrame
    Instance.new("UICorner",S.ExtraGameTitleCard).CornerRadius=UDim.new(0,11)
    local experienceCardStroke=Instance.new("UIStroke"); experienceCardStroke.Color=Color3.fromRGB(105,135,175); experienceCardStroke.Transparency=0.38; experienceCardStroke.Thickness=1; experienceCardStroke.Parent=S.ExtraGameTitleCard
    S.ExtraGameImage=Instance.new("ImageLabel")
    S.ExtraGameImage.Name="ExperienceThumbnail"
    S.ExtraGameImage.Size=UDim2.fromScale(1,1)
    S.ExtraGameImage.Position=UDim2.fromScale(0,0)
    S.ExtraGameImage.AnchorPoint=Vector2.new(0,0)
    S.ExtraGameImage.BackgroundTransparency=1
    S.ExtraGameImage.BackgroundColor3=Color3.new(1,1,1)
    S.ExtraGameImage.BorderSizePixel=0
    S.ExtraGameImage.ScaleType=Enum.ScaleType.Crop
    S.ExtraGameImage.ImageTransparency=0
    S.ExtraGameImage.Image="rbxthumb://type=GameThumbnail&id="..tostring(game.GameId).."&w=768&h=432"
    S.ExtraGameImage.ZIndex=1
    S.ExtraGameImage.ClipsDescendants=true
    S.ExtraGameImage.Parent=S.ExtraGameTitleCard
    Instance.new("UICorner",S.ExtraGameImage).CornerRadius=UDim.new(0,9)
    local gameCardShade=Instance.new("Frame")
    gameCardShade.Name="TitleShade"; gameCardShade.Size=UDim2.new(1,0,0,66); gameCardShade.Position=UDim2.new(0,0,1,-66)
    gameCardShade.BackgroundColor3=Color3.fromRGB(8,10,18); gameCardShade.BackgroundTransparency=0.12; gameCardShade.BorderSizePixel=0
    gameCardShade.ZIndex=2; gameCardShade.Parent=S.ExtraGameTitleCard
    Instance.new("UICorner",gameCardShade).CornerRadius=UDim.new(0,9)
    local shadeGradient=Instance.new("UIGradient"); shadeGradient.Rotation=90; shadeGradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0.08)}); shadeGradient.Parent=gameCardShade
    S.ExtraGameEnglishName=Instance.new("TextLabel")
    S.ExtraGameEnglishName.Size=UDim2.new(1,-20,0,27); S.ExtraGameEnglishName.Position=UDim2.new(0,10,1,-58)
    S.ExtraGameEnglishName.BackgroundTransparency=1; S.ExtraGameEnglishName.Text="Loading experience..."
    S.ExtraGameEnglishName.TextColor3=Color3.fromRGB(255,255,255); S.ExtraGameEnglishName.Font=Enum.Font.GothamBold
    S.ExtraGameEnglishName.TextSize=14; S.ExtraGameEnglishName.TextXAlignment=Enum.TextXAlignment.Left
    S.ExtraGameEnglishName.TextTruncate=Enum.TextTruncate.AtEnd; S.ExtraGameEnglishName.ZIndex=3
    S.ExtraGameNameScroll=Instance.new("ScrollingFrame")
    S.ExtraGameNameScroll.Name="GameNameMarquee"; S.ExtraGameNameScroll.Size=UDim2.new(1,-20,0,27); S.ExtraGameNameScroll.Position=UDim2.new(0,10,1,-58)
    S.ExtraGameNameScroll.BackgroundTransparency=1; S.ExtraGameNameScroll.BorderSizePixel=0; S.ExtraGameNameScroll.ScrollBarThickness=0
    S.ExtraGameNameScroll.ScrollingDirection=Enum.ScrollingDirection.X; S.ExtraGameNameScroll.ScrollingEnabled=false
    S.ExtraGameNameScroll.ClipsDescendants=true; S.ExtraGameNameScroll.ZIndex=3; S.ExtraGameNameScroll.Parent=S.ExtraGameTitleCard
    S.ExtraGameEnglishName.Position=UDim2.new(0,0,0,0); S.ExtraGameEnglishName.Size=UDim2.new(1,0,1,0); S.ExtraGameEnglishName.Parent=S.ExtraGameNameScroll
    S.ExtraGameOriginalName=Instance.new("TextLabel")
    S.ExtraGameOriginalName.Size=UDim2.new(1,-20,0,18); S.ExtraGameOriginalName.Position=UDim2.new(0,10,1,-30)
    S.ExtraGameOriginalName.BackgroundTransparency=1; S.ExtraGameOriginalName.Text="Tap for game details"
    S.ExtraGameOriginalName.TextColor3=Color3.fromRGB(195,205,230); S.ExtraGameOriginalName.Font=Enum.Font.Gotham
    S.ExtraGameOriginalName.TextSize=10; S.ExtraGameOriginalName.TextXAlignment=Enum.TextXAlignment.Left
    S.ExtraGameOriginalName.TextTruncate=Enum.TextTruncate.AtEnd; S.ExtraGameOriginalName.ZIndex=3; S.ExtraGameOriginalName.Parent=S.ExtraGameTitleCard
    local detailHeader=nil
    S.ExtraGameTitleCard.Activated:Connect(function()
        if S.ProfileDetails then S.ProfileDetails.Visible=false end
        if S.ProfileDetailHeader then S.ProfileDetailHeader.Visible=false end
        if S.ExtraGameDetails then
            S.ExtraGameDetails.CanvasPosition=Vector2.new(0,0); S.ExtraGameDetails.Visible=true
            if detailHeader then detailHeader.Visible=true end
            S.InfoExtraFrame.Visible=false
        end
    end)
    -- Clickable local-player profile card. Account age and friend totals are
    -- intentionally kept inside the detail view instead of the Extra Data overview.
    S.UserProfileCard=Instance.new("TextButton")
    S.UserProfileCard.Name="UserProfileCard"
    S.UserProfileCard.Size=UDim2.new(1,-32,0,78)
    S.UserProfileCard.Position=UDim2.new(0,16,0,124)
    S.UserProfileCard.BackgroundColor3=Color3.fromRGB(26,31,48)
    S.UserProfileCard.BorderSizePixel=0
    S.UserProfileCard.Text=""
    S.UserProfileCard.AutoButtonColor=true
    S.UserProfileCard.Parent=S.InfoExtraFrame
    Instance.new("UICorner",S.UserProfileCard).CornerRadius=UDim.new(0,9)
    S.UserProfileThumbnail=Instance.new("ImageLabel")
    S.UserProfileThumbnail.Name="UserThumbnail"
    S.UserProfileThumbnail.Size=UDim2.new(0,62,0,62)
    S.UserProfileThumbnail.Position=UDim2.new(0,8,0,8)
    S.UserProfileThumbnail.BackgroundColor3=Color3.fromRGB(45,48,68)
    S.UserProfileThumbnail.BorderSizePixel=0
    S.UserProfileThumbnail.ScaleType=Enum.ScaleType.Fit
    S.UserProfileThumbnail.Image="rbxthumb://type=AvatarBust&id="..tostring(player.UserId).."&w=352&h=352"
    S.UserProfileThumbnail.Parent=S.UserProfileCard
    Instance.new("UICorner",S.UserProfileThumbnail).CornerRadius=UDim.new(0,8)
    local profileName=Instance.new("TextLabel")
    profileName.Name="ProfileDisplayName"
    S.ProfileDisplayName=profileName
    profileName.Size=UDim2.new(1,-92,0,26)
    profileName.Position=UDim2.new(0,80,0,13)
    profileName.BackgroundTransparency=1
    profileName.Text=player.DisplayName.."  (@"..player.Name..")"
    profileName.TextColor3=Color3.fromRGB(245,242,255)
    profileName.Font=Enum.Font.GothamBold
    profileName.TextSize=12
    profileName.TextXAlignment=Enum.TextXAlignment.Left
    profileName.TextTruncate=Enum.TextTruncate.AtEnd
    profileName.Parent=S.UserProfileCard
    local profileHint=Instance.new("TextLabel")
    profileHint.Size=UDim2.new(1,-92,0,22)
    profileHint.Position=UDim2.new(0,80,0,39)
    profileHint.BackgroundTransparency=1
    profileHint.Text="VIEW ACCOUNT DETAILS  ›"
    profileHint.TextColor3=Color3.fromRGB(100,210,255)
    profileHint.Font=Enum.Font.GothamBold
    profileHint.TextSize=9
    profileHint.TextXAlignment=Enum.TextXAlignment.Left
    profileHint.Parent=S.UserProfileCard
    S.ProfileDisplayHint=profileHint
    S.ExtraSummaryRows={}
    local runtimeCard=Instance.new("Frame")
    runtimeCard.Name="TotalRuntimeCard"
    runtimeCard.Size=UDim2.new(1,-32,0,25)
    runtimeCard.Position=UDim2.new(0,16,0,278)
    runtimeCard.BackgroundColor3=Color3.fromRGB(36,42,57)
    runtimeCard.BorderSizePixel=0
    runtimeCard.Visible=S.isKeyCorrect
    runtimeCard.Parent=S.InfoExtraFrame
    Instance.new("UICorner",runtimeCard).CornerRadius=UDim.new(0,5)
    local runtimeRow=Instance.new("TextLabel")
    runtimeRow.Name="ExtraSummary_TotalRuntime"
    runtimeRow.Size=UDim2.new(1,-12,1,0)
    runtimeRow.Position=UDim2.new(0,6,0,0)
    runtimeRow.BackgroundTransparency=1
    runtimeRow.BorderSizePixel=0
    runtimeRow.Text="Total Runtime: Loading..."
    runtimeRow.TextColor3=Color3.fromRGB(220,228,242)
    runtimeRow.Font=Enum.Font.Gotham
    runtimeRow.TextSize=10
    runtimeRow.TextTruncate=Enum.TextTruncate.AtEnd
    runtimeRow.TextXAlignment=Enum.TextXAlignment.Left
    runtimeRow.Parent=runtimeCard
    S.TotalRuntimeCard=runtimeCard
    S.ExtraSummaryRows["Total Runtime"]=runtimeRow

    local executorName = "Unknown"
    pcall(function()
        if type(identifyexecutor) == "function" then
            local detected = identifyexecutor()
            if type(detected) == "string" and detected ~= "" then executorName = detected end
        end
        if executorName == "Unknown" and type(getexecutorname) == "function" then
            local detected = getexecutorname()
            if type(detected) == "string" and detected ~= "" then executorName = detected end
        end
        if executorName == "Unknown" and type(executor_name) == "string" and executor_name ~= "" then
            executorName = executor_name
        end
    end)
    local executorCard=Instance.new("Frame")
    executorCard.Name="ExecutorInfoCard"
    executorCard.Size=UDim2.new(1,-32,0,25)
    executorCard.Position=UDim2.new(0,16,0,309)
    executorCard.BackgroundColor3=Color3.fromRGB(36,42,57)
    executorCard.BorderSizePixel=0
    executorCard.Visible=S.isKeyCorrect
    executorCard.Parent=S.InfoExtraFrame
    Instance.new("UICorner",executorCard).CornerRadius=UDim.new(0,5)
    local executorRow=Instance.new("TextLabel")
    executorRow.Name="ExtraSummary_Executor"
    executorRow.Size=UDim2.new(1,-12,1,0)
    executorRow.Position=UDim2.new(0,6,0,0)
    executorRow.BackgroundTransparency=1
    executorRow.BorderSizePixel=0
    executorRow.Text="Executor: "..executorName
    executorRow.TextColor3=Color3.fromRGB(220,228,242)
    executorRow.Font=Enum.Font.Gotham
    executorRow.TextSize=10
    executorRow.TextTruncate=Enum.TextTruncate.AtEnd
    executorRow.TextXAlignment=Enum.TextXAlignment.Left
    executorRow.Parent=executorCard
    S.ExecutorInfoCard=executorCard
    S.ExecutorLabel=executorRow
    S.UserProfileCard.Visible=S.isKeyCorrect

    S.ServerHopperCard=Instance.new("TextButton")
    S.ServerHopperCard.Name="ServerHopperCard"
    S.ServerHopperCard.Size=UDim2.new(1,-32,0,60)
    S.ServerHopperCard.Position=UDim2.new(0,16,0,210)
    S.ServerHopperCard.BackgroundColor3=Color3.fromRGB(29,39,62)
    S.ServerHopperCard.BorderSizePixel=0
    S.ServerHopperCard.Text=""
    S.ServerHopperCard.TextColor3=Color3.fromRGB(145,210,255)
    S.ServerHopperCard.Font=Enum.Font.GothamBold
    S.ServerHopperCard.TextSize=13
    S.ServerHopperCard.TextXAlignment=Enum.TextXAlignment.Left
    S.ServerHopperCard.Visible=S.isKeyCorrect
    S.ServerHopperCard.Parent=S.InfoExtraFrame
    Instance.new("UICorner",S.ServerHopperCard).CornerRadius=UDim.new(0,9)
    local hopperTitle=Instance.new("TextLabel")
    hopperTitle.Name="ServerHopperTitle"
    hopperTitle.BackgroundTransparency=1
    hopperTitle.Size=UDim2.new(1,-20,0,22)
    hopperTitle.Position=UDim2.new(0,10,0,7)
    hopperTitle.Text="SERVER HOPPER   ›"
    hopperTitle.TextColor3=Color3.fromRGB(145,210,255)
    hopperTitle.Font=Enum.Font.GothamBold
    hopperTitle.TextSize=13
    hopperTitle.TextXAlignment=Enum.TextXAlignment.Left
    hopperTitle.Parent=S.ServerHopperCard
    S.ServerHopperRuntimeLabel=runtimeRow
    local serverHopperHint=Instance.new("TextLabel")
    serverHopperHint.BackgroundTransparency=1
    serverHopperHint.Size=UDim2.new(1,-20,0,16)
    serverHopperHint.Position=UDim2.new(0,10,0,31)
    serverHopperHint.Text="Browse public servers and join"
    serverHopperHint.TextColor3=Color3.fromRGB(180,190,215)
    serverHopperHint.Font=Enum.Font.Gotham
    serverHopperHint.TextSize=10
    serverHopperHint.TextXAlignment=Enum.TextXAlignment.Left
    serverHopperHint.Parent=S.ServerHopperCard
    S.ServerHopperHint=serverHopperHint
    S.InfoExtraFrame.CanvasSize=UDim2.new(0,0,0,356)
    S.ExtraGameDetails=Instance.new("ScrollingFrame")
    S.ExtraGameDetails.Name="ExperienceDetails"
    S.ExtraGameDetails.Size=UDim2.new(1,-20,1,-90)
    S.ExtraGameDetails.Position=UDim2.new(0,10,0,85)
    S.ExtraGameDetails.BackgroundColor3=Color3.fromRGB(20,25,38)
    S.ExtraGameDetails.BorderSizePixel=0
    S.ExtraGameDetails.ScrollBarThickness=7
    S.ExtraGameDetails.ScrollBarImageColor3=Color3.fromRGB(95,185,255)
    S.ExtraGameDetails.ScrollingDirection=Enum.ScrollingDirection.Y
    S.ExtraGameDetails.CanvasSize=UDim2.new(0,0,0,390)
    S.ExtraGameDetails.Active=true
    S.ExtraGameDetails.ScrollingEnabled=true
    S.ExtraGameDetails.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    S.ExtraGameDetails.AutomaticCanvasSize=Enum.AutomaticSize.None
    S.ExtraGameDetails.Visible=false
    S.ExtraGameDetails.ZIndex=20
    S.ExtraGameDetails.Parent=S.InfoPanel
    Instance.new("UICorner",S.ExtraGameDetails).CornerRadius=UDim.new(0,8)
    detailHeader=Instance.new("Frame")
    detailHeader.Name="ExperienceDetailsHeader"; detailHeader.Size=UDim2.new(1,-20,0,38); detailHeader.Position=UDim2.new(0,10,0,47)
    detailHeader.BackgroundColor3=Color3.fromRGB(20,25,38); detailHeader.BorderSizePixel=0; detailHeader.ZIndex=24; detailHeader.Active=true; detailHeader.Parent=S.InfoPanel
    detailHeader.ClipsDescendants=true
    S.ExperienceDetailsHeader=detailHeader
    Instance.new("UICorner",detailHeader).CornerRadius=UDim.new(0,12)
    local experienceHeaderStroke=Instance.new("UIStroke"); experienceHeaderStroke.Color=Color3.fromRGB(82,112,155); experienceHeaderStroke.Transparency=0.45; experienceHeaderStroke.Thickness=1; experienceHeaderStroke.Parent=detailHeader
    local detailTitle=Instance.new("TextLabel")
    detailTitle.Size=UDim2.new(1,-52,1,0); detailTitle.Position=UDim2.new(0,10,0,0)
    detailTitle.BackgroundTransparency=1; detailTitle.Text="Game/Server Info"; detailTitle.TextColor3=Color3.fromRGB(235,240,255)
    detailTitle.Font=Enum.Font.GothamBold; detailTitle.TextSize=12; detailTitle.TextXAlignment=Enum.TextXAlignment.Left; detailTitle.ZIndex=25; detailTitle.Active=false; detailTitle.Parent=detailHeader
    local detailClose=Instance.new("TextButton")
    detailClose.Size=UDim2.new(0,32,0,30); detailClose.Position=UDim2.new(1,-38,0,4); detailClose.BackgroundColor3=Color3.fromRGB(155,55,75)
    detailClose.BorderSizePixel=0; detailClose.ClipsDescendants=true; detailClose.Text="X"; detailClose.TextColor3=Color3.new(1,1,1); detailClose.Font=Enum.Font.GothamBold; detailClose.TextSize=12; detailClose.ZIndex=26; detailClose.Parent=detailHeader
    Instance.new("UICorner",detailClose).CornerRadius=UDim.new(0,10)
    detailClose.Activated:Connect(function() S.ExtraGameDetails.Visible=false; detailHeader.Visible=false; S.InfoExtraFrame.Visible=true; S.InfoExtraFrame.ScrollingEnabled=true; S.InfoExtraFrame.Active=true end)
    detailHeader.Visible=false
    S.ExtraGameDetailsImage=Instance.new("ImageLabel")
    S.ExtraGameDetailsImage.Size=UDim2.new(1,-20,0,108); S.ExtraGameDetailsImage.Position=UDim2.new(0,10,0,6)
    S.ExtraGameDetailsImage.BackgroundTransparency=1; S.ExtraGameDetailsImage.BackgroundColor3=Color3.new(1,1,1); S.ExtraGameDetailsImage.BorderSizePixel=0
    S.ExtraGameDetailsImage.ScaleType=Enum.ScaleType.Crop; S.ExtraGameDetailsImage.ImageTransparency=0; S.ExtraGameDetailsImage.Image=""; S.ExtraGameDetailsImage.ZIndex=21; S.ExtraGameDetailsImage.ClipsDescendants=true; S.ExtraGameDetailsImage.Parent=S.ExtraGameDetails
    Instance.new("UICorner",S.ExtraGameDetailsImage).CornerRadius=UDim.new(0,7)
    -- Keep the image exactly the same size as its frame. A UIAspectRatioConstraint
    -- here was shrinking it and exposing the frame background as empty bands.
    local function makeGameDetailRow(key,y,copyable)
        local row=Instance.new(copyable and "TextButton" or "TextLabel")
        row.Name="GameDetail_"..key; row.Size=UDim2.new(1,-20,0,24); row.Position=UDim2.new(0,10,0,y)
        row.BackgroundColor3=copyable and Color3.fromRGB(34,52,78) or Color3.fromRGB(36,42,57); row.BackgroundTransparency=copyable and 0 or 0.15
        row.BorderSizePixel=0; row.Font=Enum.Font.Gotham; row.TextSize=10; row.TextXAlignment=Enum.TextXAlignment.Left
        row.TextColor3=copyable and Color3.fromRGB(105,190,255) or Color3.fromRGB(225,230,242); row.Text="  "..key..": Loading..."
        row.ZIndex=21; row.Parent=S.ExtraGameDetails; Instance.new("UICorner",row).CornerRadius=UDim.new(0,5)
        if copyable then row.Activated:Connect(function()
            local value=S.ExtraDataValues[key]
            if value and type(setclipboard)=="function" then pcall(setclipboard,tostring(value)) end
        end) end
        S.GameDetailRows=S.GameDetailRows or {}; S.GameDetailRows[key]=row
    end
    makeGameDetailRow("Place Name",122,true)
    makeGameDetailRow("Original Place Name",148,true)
    makeGameDetailRow("Server Ping",174,false)
    makeGameDetailRow("Server Players",200,false)
    makeGameDetailRow("FPS",226,false)
    makeGameDetailRow("Place ID",252,true)
    makeGameDetailRow("Job ID",278,true)
    S.ExtraGameDetails.CanvasSize=UDim2.new(0,0,0,416)
    S.ExtraGameDetails.ClipsDescendants=true

    S.ProfileDetails=Instance.new("ScrollingFrame")
    S.ProfileDetails.Name="UserProfileDetails"
    S.ProfileDetails.Size=UDim2.new(1,-20,1,-90)
    S.ProfileDetails.Position=UDim2.new(0,10,0,85)
    S.ProfileDetails.BackgroundColor3=Color3.fromRGB(20,25,38)
    S.ProfileDetails.BorderSizePixel=0
    S.ProfileDetails.ScrollBarThickness=7
    S.ProfileDetails.ScrollBarImageColor3=Color3.fromRGB(95,185,255)
    S.ProfileDetails.ScrollingDirection=Enum.ScrollingDirection.Y
    S.ProfileDetails.CanvasSize=UDim2.new(0,0,0,330)
    S.ProfileDetails.Active=true
    S.ProfileDetails.ScrollingEnabled=true
    S.ProfileDetails.AutomaticCanvasSize=Enum.AutomaticSize.None
    S.ProfileDetails.Visible=false
    S.ProfileDetails.ZIndex=20
    S.ProfileDetails.Parent=S.InfoPanel
    Instance.new("UICorner",S.ProfileDetails).CornerRadius=UDim.new(0,8)
    S.ProfileDetailHeader=Instance.new("Frame")
    S.ProfileDetailHeader.Name="UserProfileDetailsHeader"
    S.ProfileDetailHeader.Size=UDim2.new(1,-20,0,38)
    S.ProfileDetailHeader.Position=UDim2.new(0,10,0,47)
    S.ProfileDetailHeader.BackgroundColor3=Color3.fromRGB(20,25,38)
    S.ProfileDetailHeader.BorderSizePixel=0
    S.ProfileDetailHeader.ClipsDescendants=true
    S.ProfileDetailHeader.ZIndex=24
    -- Keep title-bar drags from reaching the scrolling details panel underneath.
    S.ProfileDetailHeader.Active=true
    S.ProfileDetailHeader.Visible=false
    S.ProfileDetailHeader.Parent=S.InfoPanel
    Instance.new("UICorner",S.ProfileDetailHeader).CornerRadius=UDim.new(0,12)
    local profileHeaderStroke=Instance.new("UIStroke"); profileHeaderStroke.Color=Color3.fromRGB(82,112,155); profileHeaderStroke.Transparency=0.45; profileHeaderStroke.Thickness=1; profileHeaderStroke.Parent=S.ProfileDetailHeader
    -- User Account Details header stays fixed while the details list scrolls below it.
    local profileDetailTitle=Instance.new("TextLabel")
    profileDetailTitle.Size=UDim2.new(1,-52,1,0)
    profileDetailTitle.Position=UDim2.new(0,10,0,0)
    profileDetailTitle.BackgroundTransparency=1
    profileDetailTitle.Text="Account Info"
    profileDetailTitle.TextColor3=Color3.fromRGB(235,240,255)
    profileDetailTitle.Font=Enum.Font.GothamBold
    profileDetailTitle.TextSize=12
    profileDetailTitle.TextXAlignment=Enum.TextXAlignment.Left
    profileDetailTitle.ZIndex=25
    profileDetailTitle.Active=false
    profileDetailTitle.Parent=S.ProfileDetailHeader
    local profileDetailClose=Instance.new("TextButton")
    profileDetailClose.Size=UDim2.new(0,32,0,30)
    profileDetailClose.Position=UDim2.new(1,-38,0,4)
    profileDetailClose.BackgroundColor3=Color3.fromRGB(155,55,75)
    profileDetailClose.BorderSizePixel=0
    profileDetailClose.ClipsDescendants=true
    profileDetailClose.Text="X"
    profileDetailClose.TextColor3=Color3.new(1,1,1)
    profileDetailClose.Font=Enum.Font.GothamBold
    profileDetailClose.TextSize=12
    profileDetailClose.ZIndex=26
    profileDetailClose.Parent=S.ProfileDetailHeader
    Instance.new("UICorner",profileDetailClose).CornerRadius=UDim.new(0,10)
    profileDetailClose.Activated:Connect(function()
        S.ProfileDetails.Visible=false
        S.ProfileDetailHeader.Visible=false
        S.InfoExtraFrame.Visible=true
        S.InfoExtraFrame.ScrollingEnabled=true
        S.InfoExtraFrame.Active=true
    end)
    S.ProfileDetailImage=Instance.new("ImageLabel")
    S.ProfileDetailImage.Name="ProfileDetailThumbnail"
    S.ProfileDetailImage.Size=UDim2.new(0,164,0,164)
    S.ProfileDetailImage.Position=UDim2.new(0.5,-82,0,10)
    S.ProfileDetailImage.BackgroundColor3=Color3.fromRGB(35,40,58)
    S.ProfileDetailImage.BorderSizePixel=0
    S.ProfileDetailImage.ScaleType=Enum.ScaleType.Fit
    S.ProfileDetailImage.Image="rbxthumb://type=AvatarBust&id="..tostring(player.UserId).."&w=420&h=420"
    S.ProfileDetailImage.ZIndex=21
    S.ProfileDetailImage.Parent=S.ProfileDetails
    Instance.new("UICorner",S.ProfileDetailImage).CornerRadius=UDim.new(0,12)
    S.ProfileDetailRows={}
    local function makeProfileDetailRow(key,y,copyable)
        local row=Instance.new(copyable and "TextButton" or "TextLabel")
        row.Name="ProfileDetail_"..key
        row.Size=UDim2.new(1,-20,0,25)
        row.Position=UDim2.new(0,10,0,y)
        row.BackgroundColor3=copyable and Color3.fromRGB(34,52,78) or Color3.fromRGB(36,42,57)
        row.BackgroundTransparency=copyable and 0 or 0.12
        row.BorderSizePixel=0
        row.Font=Enum.Font.Gotham
        row.TextSize=10
        row.TextXAlignment=Enum.TextXAlignment.Left
        row.TextColor3=copyable and Color3.fromRGB(105,190,255) or Color3.fromRGB(225,230,242)
        row.Text="  "..key..": Loading..."
        row.ZIndex=21
        row.Parent=S.ProfileDetails
        Instance.new("UICorner",row).CornerRadius=UDim.new(0,5)
        if copyable then
            row.Activated:Connect(function()
                if type(setclipboard)=="function" then pcall(setclipboard,tostring(player.UserId)) end
            end)
        end
        S.ProfileDetailRows[key]=row
    end
    makeProfileDetailRow("Display Name",184,false)
    makeProfileDetailRow("Username",211,false)
    makeProfileDetailRow("Account ID",238,true)
    makeProfileDetailRow("Account Age",265,false)
    makeProfileDetailRow("Total Friends",292,false)
    makeProfileDetailRow("Online Friends",319,false)
    S.ProfileDetails.CanvasSize=UDim2.new(0,0,0,470)
    S.ProfileDetails.AutomaticCanvasSize=Enum.AutomaticSize.Y
    S.ProfileDetails.ClipsDescendants=true
    S.ProfileDetails.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    S.UserProfileCard.Activated:Connect(function()
        if S.ExtraGameDetails then S.ExtraGameDetails.Visible=false end
        if detailHeader then detailHeader.Visible=false end
        if S.ServerHopperView then S.ServerHopperView.Visible=false end
        S.InfoExtraFrame.CanvasPosition=Vector2.new(0,0)
        S.ProfileDetails.CanvasPosition=Vector2.new(0,0)
        S.ProfileDetails.Visible=true
        S.ProfileDetailHeader.Visible=true
        S.InfoExtraFrame.Visible=false
    end)

    -- Public Server Hopper overlay. It pages the official games.roblox.com
    -- public-server endpoint and sorts fetched servers by current player count.
    S.ServerHopperView=Instance.new("Frame")
    S.ServerHopperView.Name="ServerHopperView"
    S.ServerHopperView.Size=UDim2.new(1,-20,1,-52)
    S.ServerHopperView.Position=UDim2.new(0,10,0,47)
    S.ServerHopperView.BackgroundColor3=Color3.fromRGB(17,21,37)
    S.ServerHopperView.BorderSizePixel=0
    S.ServerHopperView.ClipsDescendants=true
    S.ServerHopperView.Visible=false
    S.ServerHopperView.ZIndex=40
    S.ServerHopperView.Active=true
    S.ServerHopperView.Parent=S.InfoPanel
    Instance.new("UICorner",S.ServerHopperView).CornerRadius=UDim.new(0,8)
    S.ServerHopperHeader=Instance.new("Frame")
    S.ServerHopperHeader.Name="ServerHopperHeader"
    S.ServerHopperHeader.Size=UDim2.new(1,0,0,42)
    S.ServerHopperHeader.BackgroundColor3=Color3.fromRGB(26,31,55)
    S.ServerHopperHeader.BorderSizePixel=0
    S.ServerHopperHeader.ZIndex=41
    S.ServerHopperHeader.Active=true
    S.ServerHopperHeader.Parent=S.ServerHopperView
    -- Clip every child to the rounded header so all four outer corners remain visible.
    S.ServerHopperHeader.ClipsDescendants=true
    Instance.new("UICorner",S.ServerHopperHeader).CornerRadius=UDim.new(0,12)
    local serverHeaderStroke=Instance.new("UIStroke"); serverHeaderStroke.Color=Color3.fromRGB(82,112,155); serverHeaderStroke.Transparency=0.4; serverHeaderStroke.Thickness=1; serverHeaderStroke.Parent=S.ServerHopperHeader
    local serverTitle=Instance.new("TextLabel")
    serverTitle.BackgroundTransparency=1
    serverTitle.Position=UDim2.new(0,12,0,5)
    serverTitle.Size=UDim2.new(0,68,0,32)
    serverTitle.Text="Server"
    serverTitle.TextColor3=Color3.fromRGB(238,241,255)
    serverTitle.Font=Enum.Font.GothamBold
    serverTitle.TextSize=15
    serverTitle.TextTruncate=Enum.TextTruncate.AtEnd
    serverTitle.TextXAlignment=Enum.TextXAlignment.Left
    serverTitle.ZIndex=42
    serverTitle.Active=false
    serverTitle.Parent=S.ServerHopperHeader
    S.ServerHopperTitle=serverTitle
    S.ServerSortButton=Instance.new("TextButton")
    S.ServerSortButton.Name="SortServersButton"
    S.ServerSortButton.Size=UDim2.new(1,-200,0,28)
    S.ServerSortButton.Position=UDim2.new(0,88,0,7)
    S.ServerSortButton.BackgroundColor3=Color3.fromRGB(61,77,125)
    S.ServerSortButton.BorderSizePixel=0
    S.ServerSortButton.Text="MOST PLAYERS"
    S.ServerSortButton.TextColor3=Color3.new(1,1,1)
    S.ServerSortButton.Font=Enum.Font.GothamBold
    S.ServerSortButton.TextSize=9
    S.ServerSortButton.ZIndex=42
    S.ServerSortButton.Parent=S.ServerHopperHeader
    Instance.new("UICorner",S.ServerSortButton).CornerRadius=UDim.new(0,6)
    S.ServerRefreshButton=Instance.new("TextButton")
    S.ServerRefreshButton.Size=UDim2.new(0,62,0,28)
    S.ServerRefreshButton.Position=UDim2.new(1,-108,0,7)
    S.ServerRefreshButton.BackgroundColor3=Color3.fromRGB(48,65,96)
    S.ServerRefreshButton.BorderSizePixel=0
    S.ServerRefreshButton.Text="REFRESH"
    S.ServerRefreshButton.TextColor3=Color3.new(1,1,1)
    S.ServerRefreshButton.Font=Enum.Font.GothamBold
    S.ServerRefreshButton.TextSize=9
    S.ServerRefreshButton.ZIndex=42
    S.ServerRefreshButton.ClipsDescendants=true
    S.ServerRefreshButton.Parent=S.ServerHopperHeader
    Instance.new("UICorner",S.ServerRefreshButton).CornerRadius=UDim.new(0,6)
    S.ServerCloseButton=Instance.new("TextButton")
    S.ServerCloseButton.Size=UDim2.new(0,30,0,28)
    S.ServerCloseButton.Position=UDim2.new(1,-36,0,7)
    S.ServerCloseButton.BackgroundColor3=Color3.fromRGB(150,57,78)
    S.ServerCloseButton.BorderSizePixel=0
    S.ServerCloseButton.Text="X"
    S.ServerCloseButton.TextColor3=Color3.new(1,1,1)
    S.ServerCloseButton.Font=Enum.Font.GothamBold
    S.ServerCloseButton.TextSize=12
    S.ServerCloseButton.ZIndex=42
    S.ServerCloseButton.ClipsDescendants=true
    S.ServerCloseButton.Parent=S.ServerHopperHeader
    Instance.new("UICorner",S.ServerCloseButton).CornerRadius=UDim.new(0,8)
    local serverCloseStroke=Instance.new("UIStroke")
    serverCloseStroke.Color=Color3.fromRGB(255,170,190)
    serverCloseStroke.Thickness=1
    serverCloseStroke.Transparency=0.25
    serverCloseStroke.Parent=S.ServerCloseButton
    S.ServerHopperStatus=Instance.new("TextLabel")
    S.ServerHopperStatus.BackgroundTransparency=1
    S.ServerHopperStatus.Size=UDim2.new(1,-20,0,22)
    S.ServerHopperStatus.Position=UDim2.new(0,10,0,44)
    S.ServerHopperStatus.Text="Tap refresh to load public servers"
    S.ServerHopperStatus.TextColor3=Color3.fromRGB(175,185,210)
    S.ServerHopperStatus.Font=Enum.Font.Gotham
    S.ServerHopperStatus.TextSize=10
    S.ServerHopperStatus.TextTruncate=Enum.TextTruncate.AtEnd
    S.ServerHopperStatus.TextXAlignment=Enum.TextXAlignment.Left
    S.ServerHopperStatus.ZIndex=41
    S.ServerHopperStatus.Parent=S.ServerHopperView
    S.ServerHopperList=Instance.new("ScrollingFrame")
    S.ServerHopperList.Name="ServerList"
    S.ServerHopperList.Size=UDim2.new(1,-12,1,-135)
    S.ServerHopperList.Position=UDim2.new(0,6,0,68)
    S.ServerHopperList.BackgroundTransparency=1
    S.ServerHopperList.BorderSizePixel=0
    S.ServerHopperList.ScrollBarThickness=9
    S.ServerHopperList.ScrollBarImageColor3=Color3.fromRGB(103,127,205)
    S.ServerHopperList.ScrollingDirection=Enum.ScrollingDirection.Y
    S.ServerHopperList.VerticalScrollBarInset=Enum.ScrollBarInset.Always
    S.ServerHopperList.ScrollingEnabled=true
    S.ServerHopperList.Active=true
    S.ServerHopperList.CanvasSize=UDim2.new(0,0,0,0)
    S.ServerHopperList.ZIndex=41
    S.ServerHopperList.Parent=S.ServerHopperView
    S.ServerHopperList.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    S.ServerHopperFooter=Instance.new("Frame")
    S.ServerHopperFooter.Name="ServerHopperFooter"
    S.ServerHopperFooter.Size=UDim2.new(1,-12,0,44)
    S.ServerHopperFooter.Position=UDim2.new(0,6,1,-59)
    S.ServerHopperFooter.BackgroundColor3=Color3.fromRGB(25,31,52)
    S.ServerHopperFooter.BorderSizePixel=0
    S.ServerHopperFooter.ZIndex=60
    S.ServerHopperFooter.Visible=true
    S.ServerHopperFooter.Parent=S.ServerHopperView
    Instance.new("UICorner",S.ServerHopperFooter).CornerRadius=UDim.new(0,7)
    S.ServerScrollToEdgeButton=Instance.new("TextButton")
    S.ServerScrollToEdgeButton.Name="ScrollToBottomTopButton"
    S.ServerScrollToEdgeButton.Size=UDim2.new(0,36,0,36)
    S.ServerScrollToEdgeButton.Position=UDim2.new(1,-42,0,4)
    S.ServerScrollToEdgeButton.BackgroundColor3=Color3.fromRGB(65,105,165)
    S.ServerScrollToEdgeButton.BorderSizePixel=0
    S.ServerScrollToEdgeButton.Text="↓"
    S.ServerScrollToEdgeButton.TextColor3=Color3.new(1,1,1)
    S.ServerScrollToEdgeButton.Font=Enum.Font.GothamBold
    S.ServerScrollToEdgeButton.TextSize=23
    S.ServerScrollToEdgeButton.ZIndex=62
    S.ServerScrollToEdgeButton.Parent=S.ServerHopperFooter
    S.ServerLoadMoreButton=Instance.new("TextButton")
    S.ServerLoadMoreButton.Name="FooterLoadMoreServers"
    S.ServerLoadMoreButton.Size=UDim2.new(1,-58,0,32)
    S.ServerLoadMoreButton.Position=UDim2.new(0,7,0,6)
    S.ServerLoadMoreButton.BackgroundColor3=Color3.fromRGB(56,63,76)
    S.ServerLoadMoreButton.BorderSizePixel=0
    S.ServerLoadMoreButton.Text="LOAD MORE SERVERS"
    S.ServerLoadMoreButton.TextColor3=Color3.fromRGB(232,236,244)
    S.ServerLoadMoreButton.Font=Enum.Font.GothamBold
    S.ServerLoadMoreButton.TextSize=9
    S.ServerLoadMoreButton.ZIndex=62
    S.ServerLoadMoreButton.Visible=false
    S.ServerLoadMoreButton.Parent=S.ServerHopperFooter
    S.ServerLoadMoreButton.ClipsDescendants=true
    Instance.new("UICorner",S.ServerLoadMoreButton).CornerRadius=UDim.new(0,9)
    Instance.new("UICorner",S.ServerScrollToEdgeButton).CornerRadius=UDim.new(1,0)
    local edgeButtonStroke=Instance.new("UIStroke")
    edgeButtonStroke.Color=Color3.fromRGB(175,215,255)
    edgeButtonStroke.Thickness=1.5
    edgeButtonStroke.Transparency=0.08
    edgeButtonStroke.Parent=S.ServerScrollToEdgeButton
    S.ServerHopperServers={}
    S.ServerHopperCursor=nil
    S.ServerSortMost=true
    S.ServerHopperLoading=false
    S.ServerHopperRows={}
    local function serverHttpJson(url)
        local body=nil
        local statusCode=nil
        local requestError=nil
        pcall(function()
            local req=nil
            if type(request)=="function" then req=request
            elseif type(http_request)=="function" then req=http_request
            elseif syn and type(syn.request)=="function" then req=syn.request end
            if req then
                local ok,response=pcall(req,{Url=url,Method="GET",Headers={["Accept"]="application/json"}})
                if ok and response then
                    body=response.Body or response.body
                    statusCode=tonumber(response.StatusCode or response.Status or response.status_code)
                elseif not ok then
                    requestError=tostring(response)
                end
            end
        end)
        if type(body)~="string" or body=="" then
            local ok,result=pcall(function() return game:HttpGet(url) end)
            if ok then body=result else requestError=requestError or tostring(result) end
        end
        if type(body)=="string" and body~="" then
            local ok,decoded=pcall(function() return HttpService:JSONDecode(body) end)
            if ok then return decoded,statusCode,requestError end
        end
        return nil,statusCode,requestError
    end
    local function serverLoadFailureText(decoded,statusCode,requestError)
        local detail=tostring(requestError or "")
        if tonumber(statusCode)==429 or detail:lower():find("429",1,true) or detail:lower():find("rate limit",1,true) then
            return "API RATE LIMIT — wait a little, then tap REFRESH."
        end
        if decoded and type(decoded.errors)=="table" then
            for _,apiError in ipairs(decoded.errors) do
                local message=tostring(apiError.message or "")
                if message:lower():find("rate",1,true) then
                    return "API RATE LIMIT — wait a little, then tap REFRESH."
                end
            end
        end
        return "Could not load servers — check HTTP access, then tap REFRESH."
    end
    local serverRenderToken=0
    local function renderServerRows()
        serverRenderToken=serverRenderToken+1
        local myRenderToken=serverRenderToken
        for _,row in ipairs(S.ServerHopperRows) do pcall(function() row:Destroy() end) end
        S.ServerHopperRows={}
        local sorted={}
        for _,server in ipairs(S.ServerHopperServers) do table.insert(sorted,server) end
        table.sort(sorted,function(a,b)
            local ap=tonumber(a.playing) or 0
            local bp=tonumber(b.playing) or 0
            if ap==bp then return tostring(a.id)<tostring(b.id) end
            if S.ServerSortMost then return ap>bp end
            return ap<bp
        end)
        local y=4
        for index,server in ipairs(sorted) do
            if myRenderToken~=serverRenderToken then return end
            local playing=tonumber(server.playing) or 0
            local maximum=tonumber(server.maxPlayers) or 0
            local ratio=maximum>0 and math.clamp(playing/maximum,0,1) or 0
            local card=Instance.new("Frame")
            card.Name="PublicServer_"..tostring(index)
            card.Size=UDim2.new(1,-14,0,82)
            card.Position=UDim2.new(0,5,0,y)
            card.BackgroundColor3=Color3.fromRGB(36,41,51)
            card.BorderSizePixel=0
            card.ZIndex=42
            card.Parent=S.ServerHopperList
            card.ClipsDescendants=true
            Instance.new("UICorner",card).CornerRadius=UDim.new(0,9)
            table.insert(S.ServerHopperRows,card)

            local playersLabel=Instance.new("TextLabel")
            playersLabel.Name="PlayersLabel"
            playersLabel.BackgroundTransparency=1
            playersLabel.Size=UDim2.new(1,-104,0,21)
            playersLabel.Position=UDim2.new(0,10,0,5)
            playersLabel.Text="Player: "..tostring(playing).."/"..(maximum>0 and tostring(maximum) or "?")
            playersLabel.TextColor3=Color3.fromRGB(232,236,244)
            playersLabel.Font=Enum.Font.GothamBold
            playersLabel.TextSize=11
            playersLabel.TextXAlignment=Enum.TextXAlignment.Left
            playersLabel.ZIndex=43
            playersLabel.Parent=card

            local job=Instance.new("TextButton")
            job.Name="JobIdCopy"
            job.Size=UDim2.new(1,-100,0,21)
            job.Position=UDim2.new(0,10,0,29)
            job.BackgroundColor3=Color3.fromRGB(47,53,64)
            job.BackgroundTransparency=0
            job.Text="Job ID: "..tostring(server.id or "Unavailable")
            job.TextColor3=Color3.fromRGB(145,190,220)
            job.Font=Enum.Font.Gotham
            job.TextSize=9
            job.TextXAlignment=Enum.TextXAlignment.Left
            job.TextTruncate=Enum.TextTruncate.AtEnd
            job.ClipsDescendants=true
            job.ZIndex=43
            job.Parent=card
            Instance.new("UICorner",job).CornerRadius=UDim.new(0,6)
            job.Activated:Connect(function()
                if type(setclipboard)=="function" then pcall(setclipboard,tostring(server.id or "")) end
            end)

            -- Restored player-capacity slider. It is display-only and uses just
            -- two lightweight Frames per card (track + fill), not a draggable Slider.
            local sliderBg=Instance.new("Frame")
            sliderBg.Name="PlayerCapacitySlider"
            sliderBg.Size=UDim2.new(1,-100,0,7)
            sliderBg.Position=UDim2.new(0,10,0,57)
            sliderBg.BackgroundColor3=Color3.fromRGB(67,75,88)
            sliderBg.BorderSizePixel=0
            sliderBg.ZIndex=43
            sliderBg.Parent=card
            Instance.new("UICorner",sliderBg).CornerRadius=UDim.new(1,0)
            local sliderFill=Instance.new("Frame")
            sliderFill.Name="PlayerCapacityFill"
            sliderFill.Size=UDim2.new(ratio,0,1,0)
            sliderFill.BackgroundColor3=(ratio>=1 and Color3.fromRGB(190,85,85) or Color3.fromRGB(91,164,133))
            sliderFill.BorderSizePixel=0
            sliderFill.ZIndex=44
            sliderFill.Parent=sliderBg
            Instance.new("UICorner",sliderFill).CornerRadius=UDim.new(1,0)

            local join=Instance.new("TextButton")
            join.Name="JoinServerButton"
            join.Size=UDim2.new(0,72,0,32)
            join.Position=UDim2.new(1,-82,0.5,-16)
            join.BackgroundColor3=Color3.fromRGB(53,126,100)
            join.BorderSizePixel=0
            join.Text="JOIN"
            join.TextColor3=Color3.new(1,1,1)
            join.Font=Enum.Font.GothamBold
            join.TextSize=10
            join.ZIndex=43
            join.Parent=card
            Instance.new("UICorner",join).CornerRadius=UDim.new(0,7)
            local isCurrent=tostring(server.id)==tostring(game.JobId)
            local isFull=maximum>0 and playing>=maximum
            if isCurrent or isFull then
                join.Text=isCurrent and "CURRENT" or "FULL"
                join.BackgroundColor3=Color3.fromRGB(56,63,76)
                join.Active=false
                join.AutoButtonColor=false
            else
                join.Activated:Connect(function()
                    S.ServerHopperStatus.Text="Joining selected server..."
                    local ok,err=pcall(function()
                        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,tostring(server.id),player)
                    end)
                    if not ok then
                        S.ServerHopperStatus.Text="Join failed: "..tostring(err)
                        writeMusicPlayerDebug("Server join failed: "..tostring(err),"ERROR")
                    end
                end)
            end
            y=y+88
            -- Spread instance creation over frames to avoid a single 100-card hitch.
            if index%10==0 then task.wait() end
        end
        if myRenderToken~=serverRenderToken then return end
        S.ServerHopperFooter.Visible=true
        S.ServerLoadMoreButton.Visible=true
        S.ServerLoadMoreButton.Active=S.ServerHopperCursor~=nil and not S.ServerHopperLoading
        S.ServerLoadMoreButton.AutoButtonColor=S.ServerHopperCursor~=nil and not S.ServerHopperLoading
        S.ServerLoadMoreButton.Text=S.ServerHopperLoading and "LOADING..." or (S.ServerHopperCursor and "LOAD MORE SERVERS" or "NO MORE SERVERS")
        S.ServerLoadMoreButton.TextColor3=S.ServerHopperCursor and Color3.fromRGB(232,236,244) or Color3.fromRGB(150,158,170)
        S.ServerHopperList.CanvasSize=UDim2.new(0,0,0,y+8)
        task.defer(function()
            if S.ServerScrollToEdgeButton then S.ServerScrollToEdgeButton.Visible=true end
        end)
    end
    local function loadPublicServers(reset)
        if S.ServerHopperLoading then return end
        if reset then S.ServerHopperServers={}; S.ServerHopperCursor=nil end
        S.ServerHopperLoading=true
        S.ServerHopperStatus.Text="Loading public servers..."
        -- Load up to 100 servers per API page. Capacity bars are lightweight
        -- Frames, and row creation is spread across frames to reduce UI spikes.
        local url="https://games.roblox.com/v1/games/"..tostring(game.PlaceId).."/servers/Public?limit=100&sortOrder=Desc"
        if not reset and S.ServerHopperCursor then
            url=url.."&cursor="..HttpService:UrlEncode(S.ServerHopperCursor)
        end
        task.spawn(function()
            local decoded,statusCode,requestError=serverHttpJson(url)
            if decoded and type(decoded.data)=="table" then
                local seen={}
                for _,item in ipairs(S.ServerHopperServers) do seen[tostring(item.id)]=true end
                for _,item in ipairs(decoded.data) do
                    if item.id and not seen[tostring(item.id)] then table.insert(S.ServerHopperServers,item); seen[tostring(item.id)]=true end
                end
                S.ServerHopperCursor=decoded.nextPageCursor
                S.ServerHopperStatus.Text=tostring(#S.ServerHopperServers).." public servers loaded"
            else
                S.ServerHopperStatus.Text=serverLoadFailureText(decoded,statusCode,requestError)
                writeMusicPlayerDebug("Server Hopper request failed; HTTP status="..tostring(statusCode).."; error="..tostring(requestError).."; response="..tostring(decoded and HttpService:JSONEncode(decoded) or "no decoded response"),"ERROR")
            end
            S.ServerHopperLoading=false
            renderServerRows()
        end)
    end
    S.ServerLoadMoreButton.Activated:Connect(function()
        if S.ServerHopperLoading or not S.ServerHopperCursor then return end
        loadPublicServers(false)
    end)
    local function updateServerScrollEdgeButton()
        if not S.ServerHopperList or not S.ServerScrollToEdgeButton then return end
        local maxY=math.max(0,S.ServerHopperList.CanvasSize.Y.Offset-S.ServerHopperList.AbsoluteWindowSize.Y)
        local atBottom=maxY>0 and S.ServerHopperList.CanvasPosition.Y>=maxY-8
        S.ServerScrollToEdgeButton.Text=atBottom and "↑" or "↓"
        S.ServerScrollToEdgeButton.Visible=true
        S.ServerScrollToEdgeButton.Active=maxY>8
        S.ServerScrollToEdgeButton.AutoButtonColor=maxY>8
        S.ServerScrollToEdgeButton.TextColor3=maxY>8 and Color3.new(1,1,1) or Color3.fromRGB(145,150,160)
    end
    S.ServerHopperList:GetPropertyChangedSignal("CanvasPosition"):Connect(updateServerScrollEdgeButton)
    S.ServerHopperList:GetPropertyChangedSignal("CanvasSize"):Connect(updateServerScrollEdgeButton)
    S.ServerHopperList:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(updateServerScrollEdgeButton)
    -- Server Hopper title/header stays fixed; only the server list scrolls.
    S.ServerScrollToEdgeButton.Activated:Connect(function()
        local maxY=math.max(0,S.ServerHopperList.CanvasSize.Y.Offset-S.ServerHopperList.AbsoluteWindowSize.Y)
        if maxY<=8 then return end
        local atBottom=S.ServerHopperList.CanvasPosition.Y>=maxY-8
        local target=atBottom and 0 or maxY
        TweenService:Create(S.ServerHopperList,TweenInfo.new(0.32,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
            CanvasPosition=Vector2.new(0,target)
        }):Play()
    end)
    task.defer(updateServerScrollEdgeButton)
    S.ServerSortButton.Activated:Connect(function()
        S.ServerSortMost=not S.ServerSortMost
        S.ServerSortButton.Text=S.ServerSortMost and "MOST PLAYERS" or "LESS PLAYERS"
        renderServerRows()
        task.defer(updateServerScrollEdgeButton)
    end)
    local lastServerRefreshAt=0
    S.ServerRefreshButton.Activated:Connect(function()
        local now=os.clock()
        if S.ServerHopperLoading or (now-lastServerRefreshAt)<0.8 then return end
        lastServerRefreshAt=now
        S.ServerHopperList.CanvasPosition=Vector2.new(0,0)
        S.ServerHopperStatus.Text="Refreshing public servers..."
        loadPublicServers(true)
    end)
    S.ServerCloseButton.Activated:Connect(function()
        S.ServerHopperView.Visible=false
        S.InfoExtraFrame.Visible=true
        S.InfoExtraFrame.ScrollingEnabled=true
        S.InfoExtraFrame.Active=true
    end)
    S.ServerHopperCard.Activated:Connect(function()
        if S.ProfileDetails then S.ProfileDetails.Visible=false end
        if S.ProfileDetailHeader then S.ProfileDetailHeader.Visible=false end
        if S.ExtraGameDetails then S.ExtraGameDetails.Visible=false end
        if detailHeader then detailHeader.Visible=false end
        S.InfoExtraFrame.CanvasPosition=Vector2.new(0,0)
        S.ServerHopperView.Visible=true
        S.InfoExtraFrame.Visible=false
        if #S.ServerHopperServers==0 then loadPublicServers(true) end
    end)
    S.ExtraDataLockLabel=Instance.new("TextLabel")
    S.ExtraDataLockLabel.Name="ExtraDataLockedPrompt"
    S.ExtraDataLockLabel.Size=UDim2.new(1,-24,0,90)
    S.ExtraDataLockLabel.Position=UDim2.new(0,12,0,70)
    S.ExtraDataLockLabel.BackgroundTransparency=1
    S.ExtraDataLockLabel.Text="EXTRA DATA LOCKED\n\nEnter the secret key in the main player to unlock this tab."
    S.ExtraDataLockLabel.TextColor3=Color3.fromRGB(220,225,235)
    S.ExtraDataLockLabel.Font=Enum.Font.GothamBold
    S.ExtraDataLockLabel.TextSize=13
    S.ExtraDataLockLabel.TextWrapped=true
    S.ExtraDataLockLabel.TextXAlignment=Enum.TextXAlignment.Center
    S.ExtraDataLockLabel.TextYAlignment=Enum.TextYAlignment.Center
    S.ExtraDataLockLabel.Visible=not S.isKeyCorrect
    S.ExtraDataLockLabel.ZIndex=30
    S.ExtraDataLockLabel.Parent=S.InfoExtraFrame
    S.ExtraGameImage.Visible=S.isKeyCorrect; S.ExtraGameTitleCard.Visible=S.isKeyCorrect
    S.ExtraGameDetails.Visible=false

    -- UPD-LOG: the version strip is horizontally scrollable, while the selected
    -- update text has its own vertical scrollbar.
    S.InfoUpdFrame=Instance.new("Frame")
    S.InfoUpdFrame.Size=UDim2.new(1,-20,1,-52)
    S.InfoUpdFrame.Position=UDim2.new(0,10,0,47)
    S.InfoUpdFrame.BackgroundColor3=Color3.fromRGB(35,40,45)
    S.InfoUpdFrame.BorderSizePixel=0
    S.InfoUpdFrame.Visible=false
    S.InfoUpdFrame.Parent=S.InfoPanel
    Instance.new("UICorner",S.InfoUpdFrame).CornerRadius=UDim.new(0,6)

    local updTitle=Instance.new("TextLabel")
    updTitle.Size=UDim2.new(1,-20,0,22)
    updTitle.Position=UDim2.new(0,10,0,7)
    updTitle.BackgroundTransparency=1
    updTitle.Text="UPDATE LOG"
    updTitle.TextColor3=Color3.fromRGB(255,255,255)
    updTitle.Font=Enum.Font.GothamBold
    updTitle.TextSize=12
    updTitle.TextXAlignment=Enum.TextXAlignment.Left
    updTitle.Parent=S.InfoUpdFrame

    S.UpdVersionTabs=Instance.new("ScrollingFrame")
    S.UpdVersionTabs.Size=UDim2.new(1,-20,0,32)
    S.UpdVersionTabs.Position=UDim2.new(0,10,0,34)
    S.UpdVersionTabs.BackgroundColor3=Color3.fromRGB(45,50,57)
    S.UpdVersionTabs.BorderSizePixel=0
    S.UpdVersionTabs.ScrollBarThickness=5
    S.UpdVersionTabs.ScrollBarImageColor3=(S.themes[S.currentTheme] and S.themes[S.currentTheme].scrollBarColor) or Color3.fromRGB(130,130,140)
    S.UpdVersionTabs.ScrollingDirection=Enum.ScrollingDirection.X
    S.UpdVersionTabs.CanvasSize=UDim2.new(0,420,0,0)
    S.UpdVersionTabs.HorizontalScrollBarInset=Enum.ScrollBarInset.None
    S.UpdVersionTabs.VerticalScrollBarInset=Enum.ScrollBarInset.None
    S.UpdVersionTabs.Parent=S.InfoUpdFrame
    Instance.new("UICorner",S.UpdVersionTabs).CornerRadius=UDim.new(0,5)

    S.UpdVersionButtons={}
    for i,version in ipairs({"1.0","2.0","3.0","4.0","5.0","6.0"}) do
        local vb=Instance.new("TextButton")
        vb.Name="UpdVersion"..version:gsub("%.","_")
        vb.Size=UDim2.new(0,65,0,26)
        vb.Position=UDim2.new(0,(i-1)*70+3,0,1)
        vb.BackgroundColor3=(i==1) and Color3.fromRGB(100,150,255) or Color3.fromRGB(60,65,72)
        vb.BorderSizePixel=0
        vb.Text=version
        vb.TextColor3=Color3.fromRGB(255,255,255)
        vb.Font=Enum.Font.GothamBold
        vb.TextSize=10
        vb.Parent=S.UpdVersionTabs
        vb.ZIndex=12
        Instance.new("UICorner",vb).CornerRadius=UDim.new(0,5)
        S.UpdVersionButtons[i]=vb
    end

    S.UpdInfoScroll=Instance.new("ScrollingFrame")
    S.UpdInfoScroll.Size=UDim2.new(1,-20,1,-78)
    S.UpdInfoScroll.Position=UDim2.new(0,10,0,72)
    S.UpdInfoScroll.BackgroundColor3=Color3.fromRGB(45,50,57)
    S.UpdInfoScroll.BorderSizePixel=0
    S.UpdInfoScroll.ScrollBarThickness=8
    S.UpdInfoScroll.CanvasSize=UDim2.new(0,0,0,0)
    S.UpdInfoScroll.Visible=false
    S.UpdInfoScroll.Parent=S.InfoUpdFrame
    Instance.new("UICorner",S.UpdInfoScroll).CornerRadius=UDim.new(0,5)

    S.UpdInfoText=Instance.new("TextLabel")
    S.UpdInfoText.Size=UDim2.new(1,-20,0,10000)
    S.UpdInfoText.AutomaticSize=Enum.AutomaticSize.None
    S.UpdInfoText.Position=UDim2.new(0,10,0,10)
    S.UpdInfoText.BackgroundTransparency=1
    S.UpdInfoText.Text="text"
    S.UpdInfoText.TextColor3=Color3.fromRGB(210,220,235)
    S.UpdInfoText.Font=Enum.Font.Gotham
    S.UpdInfoText.TextSize=13
    S.UpdInfoText.TextWrapped=true
    S.UpdInfoText.TextXAlignment=Enum.TextXAlignment.Left
    S.UpdInfoText.TextYAlignment=Enum.TextYAlignment.Top
    S.UpdInfoText.Parent=S.UpdInfoScroll

    local updateVersionTexts={
        ["1.0"]=[[VERSION 1.0

BASE RELEASE

• Added the main music player with play, pause, stop and volume controls.
• Added looping, minimize and close controls.
• Added music history with saved entries and play/delete controls.
• Improved the player window and basic playback controls.]],
        ["2.0"]=[[VERSION 2.0

SEARCH UPDATE

NEW
• Added music search and search results.
• Added quick Play buttons for search results.
• Added support for searching with music names or direct links.
• Improved switching between Search and History.

FIXES
• Improved duplicate handling and music file cleanup.
• Improved playback status and search behavior.]],
        ["3.0"]=[[VERSION 3.0

SETTINGS / THEMES / TIME SLIDER

NEW
• Added multiple themes and a theme-saving option.
• Added a Settings panel with more player options.
• Added a real draggable time slider and time display.
• Added playback speed controls and Pause/Resume.
• Added rainbow song-name animation.

FIXES
• Improved startup cleanup and duplicate-player handling.
• Improved music search, history and panel switching.
• Improved the main player layout.]],
        ["4.0"]=[[VERSION 4.0

MAJOR PLAYER UPDATE

NEW
• Added Mini and Extra Mini player modes.
• Added playlist support with artwork.
• Added Search and Playlist tabs.
• Added slider color settings and animated input hints.
• Added rewind, forward, previous and next controls.
• Added more mobile-friendly controls and notifications.

FIXES
• Improved playlist playback and navigation.
• Improved artwork loading and long song-name display.
• Improved Mini Player and Extra Mini behavior.]],
        ["5.0"]=[[VERSION 5.0

FEATURE UPDATE

NEW
• Added more sound-effect presets.
• Added a separate Playing section for sound effects.
• Added keyboard shortcuts and improved mobile controls.
• Added a draggable Show button for hidden player windows.
• Added custom playlist editing with music and artwork.
• Added multiple loop modes and automatic next-track playback.
• Added editable volume controls.
• Added more themes and improved long-name scrolling.
• Added saved playlist and player settings.

FIXES
• Improved sound-effect behavior and playback consistency.
• Improved Mini and Extra Mini controls.
• Improved playlist navigation and saving.
• Improved player cleanup and panel switching.]],
        ["6.0"]=[[text]]
    }

    local updateUpdLogCanvas

    updateUpdLogCanvas=function()
        if not S.UpdInfoScroll or not S.UpdInfoText then return end

        -- First give Roblox a large temporary height so TextBounds can calculate
        -- every wrapped line. Then shrink the label to the measured height.
        S.UpdInfoText.Size=UDim2.new(1,-20,0,10000)

        task.defer(function()
            if not S.UpdInfoScroll or not S.UpdInfoText then return end

            local h=S.UpdInfoText.TextBounds.Y
            if h<1 then
                h=20
            end

            h=math.ceil(h)+20
            S.UpdInfoText.Size=UDim2.new(1,-20,0,h)
            S.UpdInfoScroll.CanvasSize=UDim2.new(0,0,0,h+20)
        end)
    end

    S.UpdInfoText:GetPropertyChangedSignal("Text"):Connect(function()
        task.defer(updateUpdLogCanvas)
    end)

    task.defer(updateUpdLogCanvas)

    S.UpdInfoScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        task.defer(updateUpdLogCanvas)
    end)

    local function showUpdateVersion(version,index)
        S.UpdInfoText.Text=updateVersionTexts[version] or "text"
        S.UpdInfoScroll.CanvasPosition=Vector2.new(0,0)
        S.UpdInfoScroll.Visible=true
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        for i,b in ipairs(S.UpdVersionButtons) do
            b.BackgroundColor3=(i==index) and t.tabActive or t.tabInactive
        end
        task.defer(function()
            updateUpdLogCanvas()
        end)
    end

    for i,version in ipairs({"1.0","2.0","3.0","4.0","5.0","6.0"}) do
        S.UpdVersionButtons[i].MouseButton1Click:Connect(function()
            showUpdateVersion(version,i)
        end)
    end

    -- Open Update Log on version 1.0 by default; versions switch in-place.
    showUpdateVersion("1.0",1)

    local function closeExtraDataOverlaysForTabSwitch()
        -- These views are siblings of the tab content (not children of Extra Data),
        -- so every tab change must explicitly close each overlay.
        if S.ExtraGameDetails then S.ExtraGameDetails.Visible=false end
        if S.ProfileDetails then S.ProfileDetails.Visible=false end
        if S.ServerHopperView then S.ServerHopperView.Visible=false end
        if S.InfoExtraFrame then S.InfoExtraFrame.Visible=false end
        if detailHeader then detailHeader.Visible=false end
        if S.ProfileDetailHeader then S.ProfileDetailHeader.Visible=false end
    end

    S.InfoHowTab.Activated:Connect(function()
        closeExtraDataOverlaysForTabSwitch()
        S.InfoHowFrame.Visible=true; S.InfoDataFrame.Visible=false; S.InfoUpdFrame.Visible=false; if S.InfoExtraFrame then S.InfoExtraFrame.Visible=false end
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.InfoHowTab.BackgroundColor3=t.tabActive; S.InfoDataTab.BackgroundColor3=t.tabInactive; S.InfoUpdTab.BackgroundColor3=t.tabInactive; if S.InfoExtraTab then S.InfoExtraTab.BackgroundColor3=t.tabInactive end
    end)

    S.InfoDataTab.Activated:Connect(function()
        closeExtraDataOverlaysForTabSwitch()
        S.InfoHowFrame.Visible=false; S.InfoDataFrame.Visible=true; S.InfoUpdFrame.Visible=false; if S.InfoExtraFrame then S.InfoExtraFrame.Visible=false end
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.InfoHowTab.BackgroundColor3=t.tabInactive; S.InfoDataTab.BackgroundColor3=t.tabActive; S.InfoUpdTab.BackgroundColor3=t.tabInactive; if S.InfoExtraTab then S.InfoExtraTab.BackgroundColor3=t.tabInactive end
        updateDataPanel()
    end)

    S.InfoUpdTab.Activated:Connect(function()
        closeExtraDataOverlaysForTabSwitch()
        S.InfoHowFrame.Visible=false; S.InfoDataFrame.Visible=false; S.InfoUpdFrame.Visible=true; if S.InfoExtraFrame then S.InfoExtraFrame.Visible=false end
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.InfoHowTab.BackgroundColor3=t.tabInactive; S.InfoDataTab.BackgroundColor3=t.tabInactive; S.InfoUpdTab.BackgroundColor3=t.tabActive; if S.InfoExtraTab then S.InfoExtraTab.BackgroundColor3=t.tabInactive end
    end)

    -- Cumulative runtime is persisted as JSON across executions, not reset to zero per launch.
    local savedRuntimeSeconds=0
    pcall(function()
        if type(readfile)=="function" and type(isfile)=="function" and isfile(TOTAL_RUNTIME_FILE) then
            local decoded=HttpService:JSONDecode(readfile(TOTAL_RUNTIME_FILE))
            if type(decoded)=="table" then savedRuntimeSeconds=math.max(0,tonumber(decoded.totalSeconds) or 0) end
        end
    end)
    local runtimeSessionStart=os.clock()
    local function getTotalRuntimeSeconds()
        return savedRuntimeSeconds+math.max(0,math.floor(os.clock()-runtimeSessionStart))
    end
    local function saveTotalRuntime()
        pcall(function()
            if type(writefile)=="function" then
                writefile(TOTAL_RUNTIME_FILE,HttpService:JSONEncode({totalSeconds=getTotalRuntimeSeconds(),updatedAt=os.time(),userId=player.UserId}))
            end
        end)
    end
    local extraPlaceName="Loading..."
    local extraOriginalPlaceName=""
    S.totalFriendCount="Loading..."
    task.spawn(function()
        local total=0
        local ok=pcall(function()
            local pages=Players:GetFriendsAsync(player.UserId)
            while true do
                for _,friend in ipairs(pages:GetCurrentPage()) do total=total+1 end
                if pages.IsFinished then break end
                pages:AdvanceToNextPageAsync()
            end
        end)
        S.totalFriendCount=ok and tostring(total) or "Unavailable"
    end)
    S.onlineFriendCount="Loading..."
    local function refreshOnlineFriendCount()
        local count=nil
        -- Prefer the Roblox Players API; it is the native online-friends query.
        local ok,native=pcall(function()
            local friends=Players:GetFriendsOnline(player.UserId,200)
            local total=0
            for _,friend in ipairs(friends) do
                if type(friend)=="table" then total=total+1 end
            end
            return total
        end)
        if ok then count=native end
        -- Some clients/executors do not expose GetFriendsOnline; fall back to
        -- Roblox's public online-friends endpoint when HTTP is available.
        if count==nil then
            local url="https://friends.roblox.com/v1/users/"..tostring(player.UserId).."/friends/online"
            local body=nil
            pcall(function()
                local req=nil
                if type(request)=="function" then req=request
                elseif type(http_request)=="function" then req=http_request
                elseif syn and type(syn.request)=="function" then req=syn.request end
                if req then
                    local response=req({Url=url,Method="GET",Headers={["Accept"]="application/json"}})
                    if response then body=response.Body or response.body end
                end
            end)
            if type(body)~="string" or body=="" then
                pcall(function() body=game:HttpGet(url) end)
            end
            if type(body)=="string" and body~="" then
                local decodedOk,decoded=pcall(function() return HttpService:JSONDecode(body) end)
                if decodedOk and type(decoded)=="table" and type(decoded.data)=="table" then
                    count=#decoded.data
                end
            end
        end
        S.onlineFriendCount=count~=nil and tostring(count) or "Unavailable"
    end
    task.spawn(function()
        while S.InfoExtraFrame and S.InfoExtraFrame.Parent and isCurrentExecution() do
            refreshOnlineFriendCount()
            task.wait(60)
        end
    end)
    local function setExtraData(key,value)
        value=tostring(value or "N/A")
        S.ExtraDataValues[key]=value
        local row=S.GameDetailRows and S.GameDetailRows[key]
        if row then row.Text="  "..key..": "..value end
    end
    local function updateExtraData()
        if not S.InfoExtraFrame then return end
        local ping="N/A"
        pcall(function()
            local stats=game:GetService("Stats")
            local item=stats.Network.ServerStatsItem["Data Ping"]
            local numeric=tonumber(item:GetValue())
            if not numeric then
                local raw=tostring(item:GetValueString()):gsub("[^%d%.]","")
                numeric=tonumber(raw)
            end
            if numeric then ping=tostring(math.floor(numeric+0.5)) end
        end)
        setExtraData("Server Ping",ping..(ping~="N/A" and " ms" or ""))
        local maxPlayers="?"
        pcall(function() maxPlayers=tostring(Players.MaxPlayers) end)
        setExtraData("Server Players",tostring(#Players:GetPlayers()).." / "..maxPlayers)
        setExtraData("Place ID",game.PlaceId)
        setExtraData("Job ID",game.JobId~="" and game.JobId or "Studio / unavailable")
        setExtraData("Place Name",extraPlaceName)
        setExtraData("Original Place Name",extraOriginalPlaceName~="" and extraOriginalPlaceName or "Unavailable")
        local accountAgeDays=0; pcall(function() accountAgeDays=player.AccountAge end)
        local runtimeSeconds=getTotalRuntimeSeconds()
        local rd=math.floor(runtimeSeconds/86400); local rh=math.floor(runtimeSeconds%86400/3600); local rm=math.floor(runtimeSeconds%3600/60); local rs=runtimeSeconds%60
        local runtimeText=string.format("%dd %dh %dm %ds",rd,rh,rm,rs)
        if S.ServerHopperRuntimeLabel then
            S.ServerHopperRuntimeLabel.Text="Total Runtime: "..runtimeText
        end
        if S.ProfileDetailRows then
            if S.ProfileDetailRows["Display Name"] then S.ProfileDetailRows["Display Name"].Text="  Display Name: "..tostring(player.DisplayName) end
            if S.ProfileDetailRows["Username"] then S.ProfileDetailRows["Username"].Text="  Username: @"..tostring(player.Name) end
            if S.ProfileDetailRows["Account ID"] then S.ProfileDetailRows["Account ID"].Text="  Account ID: "..tostring(player.UserId) end
            if S.ProfileDetailRows["Account Age"] then S.ProfileDetailRows["Account Age"].Text="  Account Age: "..tostring(accountAgeDays).." days" end
            if S.ProfileDetailRows["Total Friends"] then S.ProfileDetailRows["Total Friends"].Text="  Total Friends: "..tostring(S.totalFriendCount or "Unavailable") end
            if S.ProfileDetailRows["Online Friends"] then S.ProfileDetailRows["Online Friends"].Text="  Online Friends: "..tostring(S.onlineFriendCount or "Loading...") end
        end
        if S.ExtraGameEnglishName and S.ExtraGameEnglishName.Text~=extraPlaceName then
            S.ExtraGameEnglishName.Text=extraPlaceName
            S.GameNameMarqueeToken=(S.GameNameMarqueeToken or 0)+1
            local token=S.GameNameMarqueeToken
            task.defer(function()
                if not S.ExtraGameEnglishName or not S.ExtraGameNameScroll then return end
                local textWidth=math.ceil(S.ExtraGameEnglishName.TextBounds.X)+8
                local viewWidth=S.ExtraGameNameScroll.AbsoluteSize.X
                S.ExtraGameEnglishName.Size=UDim2.new(0,math.max(viewWidth,textWidth),1,0)
                S.ExtraGameNameScroll.CanvasSize=UDim2.new(0,math.max(viewWidth,textWidth),0,0)
                S.ExtraGameNameScroll.CanvasPosition=Vector2.new(0,0)
                if textWidth>viewWidth+2 then
                    task.spawn(function()
                        while token==S.GameNameMarqueeToken and S.ExtraGameNameScroll and S.ExtraGameNameScroll.Parent do
                            task.wait(1.1)
                            if token~=S.GameNameMarqueeToken then break end
                            local maxX=math.max(0,textWidth-viewWidth)
                            if maxX>0 then
                                local tw=TweenService:Create(S.ExtraGameNameScroll,TweenInfo.new(math.max(2,maxX/24),Enum.EasingStyle.Linear),{CanvasPosition=Vector2.new(maxX,0)})
                                tw:Play(); tw.Completed:Wait(); task.wait(0.8)
                                if token~=S.GameNameMarqueeToken then break end
                                local back=TweenService:Create(S.ExtraGameNameScroll,TweenInfo.new(math.max(2,maxX/24),Enum.EasingStyle.Linear),{CanvasPosition=Vector2.new(0,0)})
                                back:Play(); back.Completed:Wait(); task.wait(0.8)
                            end
                        end
                    end)
                end
            end)
        end
        if S.ExtraGameOriginalName then
            local showOriginal=S.autoTranslateEnabled and extraOriginalPlaceName~="" and extraOriginalPlaceName~=extraPlaceName
            S.ExtraGameOriginalName.Text=showOriginal and extraOriginalPlaceName or ""
        end
    end
    task.spawn(function()
        local requestFn=nil
        pcall(function()
            if type(request)=="function" then requestFn=request
            elseif type(http_request)=="function" then requestFn=http_request
            elseif syn and type(syn.request)=="function" then requestFn=syn.request end
        end)
        local function requestJson(url,headers)
            local body=nil
            if requestFn then
                local ok,response=pcall(requestFn,{Url=url,Method="GET",Headers=headers or {['Accept-Language']='en-US,en;q=0.9'}})
                if ok and response then body=response.Body or response.body end
            end
            if (type(body)~="string" or body=="") then
                local ok,httpBody=pcall(function() return game:HttpGet(url) end)
                if ok then body=httpBody end
            end
            if type(body)=="string" and body~="" then
                local decodedOk,decoded=pcall(function() return HttpService:JSONDecode(body) end)
                if decodedOk then return decoded end
            end
            return nil
        end
        local apiUrl="https://games.roblox.com/v1/games?universeIds="..tostring(game.GameId).."&languageCode=en_us"
        local decoded=requestJson(apiUrl,{['Accept-Language']='en-US,en;q=0.9',['Content-Type']='application/json'})
        local item=decoded and decoded.data and decoded.data[1]
        if item and type(item.name)=="string" and item.name~="" then extraPlaceName=item.name end
        -- Localized product metadata is shown as the original-language label when Auto Translate is enabled.
        pcall(function()
            local MarketplaceService=game:GetService("MarketplaceService")
            local product=MarketplaceService:GetProductInfo(game.PlaceId,Enum.InfoType.Asset)
            if product and type(product.Name)=="string" and product.Name~="" then extraOriginalPlaceName=product.Name end
        end)
        -- Clear stale game-icon files from the previous experience while keeping
        -- the current PlaceId cache available for a fast reload.
        pcall(function()
            if type(listfiles)=="function" and type(delfile)=="function" then
                for _,path in ipairs(listfiles(IMAGES_FOLDER)) do
                    local normalized=tostring(path):gsub("\\","/")
                    if (normalized:find("gameicon_",1,true) or normalized:find("gamethumb_",1,true)) and not (normalized:find("gameicon_"..tostring(game.PlaceId)..".png",1,true) or normalized:find("gamethumb_"..tostring(game.PlaceId)..".png",1,true)) then
                        pcall(delfile,path)
                    end
                end
            elseif type(listfiles)=="function" and type(deletefile)=="function" then
                for _,path in ipairs(listfiles(IMAGES_FOLDER)) do
                    local normalized=tostring(path):gsub("\\","/")
                    if (normalized:find("gameicon_",1,true) or normalized:find("gamethumb_",1,true)) and not (normalized:find("gameicon_"..tostring(game.PlaceId)..".png",1,true) or normalized:find("gamethumb_"..tostring(game.PlaceId)..".png",1,true)) then
                        pcall(deletefile,path)
                    end
                end
            end
        end)
        -- Use the actual landscape experience thumbnail (not the square game icon).
        -- Both Roblox's native thumbnail URI and the public thumbnail endpoint are attempted.
        local gameImage="rbxthumb://type=GameThumbnail&id="..tostring(game.GameId).."&w=768&h=432"
        S.ExtraGameImage.Image=gameImage
        S.ExtraGameDetailsImage.Image=gameImage
        local thumbInfo=requestJson("https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds="..tostring(game.GameId).."&countPerUniverse=1&defaults=true&size=768x432&format=Png")
        local thumbItem=thumbInfo and thumbInfo.data and thumbInfo.data[1]
        local thumbEntry=thumbItem and thumbItem.thumbnails and thumbItem.thumbnails[1]
        local thumbUrl=thumbEntry and thumbEntry.imageUrl
        if type(thumbUrl)=="string" and thumbUrl~="" then
            -- Fetch binary thumbnail bytes through the executor request API; fall back to HttpGet.
            local imageBytes=nil
            if requestFn then
                local rawOk,rawResponse=pcall(requestFn,{Url=thumbUrl,Method="GET",Headers={['Accept']='image/png,image/*;q=0.9,*/*;q=0.8'}})
                if rawOk and type(rawResponse)=="table" then
                    imageBytes=rawResponse.Body or rawResponse.body
                end
            end
            if type(imageBytes)~="string" or #imageBytes==0 then
                local rawOk,rawBody=pcall(function() return game:HttpGet(thumbUrl) end)
                if rawOk and type(rawBody)=="string" then imageBytes=rawBody end
            end
            if type(imageBytes)=="string" and #imageBytes>100 then
                pcall(function()
                    if type(writefile)=="function" and type(getcustomasset)=="function" then
                        local imagePath=IMAGES_FOLDER.."/gamethumb_"..tostring(game.PlaceId)..".png"
                        writefile(imagePath,imageBytes)
                        local localImage=getcustomasset(imagePath)
                        if type(localImage)=="string" and localImage~="" then
                            gameImage=localImage
                            S.ExtraGameImage.Image=gameImage
                            S.ExtraGameDetailsImage.Image=gameImage
                        end
                    elseif type(writefile)=="function" and type(getsynasset)=="function" then
                        local imagePath=IMAGES_FOLDER.."/gamethumb_"..tostring(game.PlaceId)..".png"
                        writefile(imagePath,imageBytes)
                        local localImage=getsynasset(imagePath)
                        if type(localImage)=="string" and localImage~="" then
                            gameImage=localImage
                            S.ExtraGameImage.Image=gameImage
                            S.ExtraGameDetailsImage.Image=gameImage
                        end
                    end
                end)
            end
        end
        pcall(function()
            local ContentProvider=game:GetService("ContentProvider")
            ContentProvider:PreloadAsync({S.ExtraGameImage,S.ExtraGameDetailsImage})
        end)
        updateExtraData()
    end)
    -- Keep the displayed player count current immediately when the roster changes.
    Players.PlayerAdded:Connect(function()
        task.defer(function() if isCurrentExecution() then updateExtraData() end end)
    end)
    Players.PlayerRemoving:Connect(function()
        task.defer(function() if isCurrentExecution() then updateExtraData() end end)
    end)
    local fpsFrameCount=0
    local fpsWindowStart=os.clock()
    S.FPSRenderConnection=RunService.RenderStepped:Connect(function()
        fpsFrameCount=fpsFrameCount+1
    end)
    task.spawn(function()
        local lastRuntimeSave=0
        while S.InfoExtraFrame and S.InfoExtraFrame.Parent and isCurrentExecution() do
            local fpsNow=os.clock()
            local fpsElapsed=fpsNow-fpsWindowStart
            if fpsElapsed>=1 then
                local measuredFPS=math.floor((fpsFrameCount/fpsElapsed)+0.5)
                fpsFrameCount=0
                fpsWindowStart=fpsNow
                setExtraData("FPS",tostring(measuredFPS).." FPS")
            end
            -- The details view is an overlay and intentionally hides InfoExtraFrame.
            -- Keep ping/player rows live in either the overview or Game/Server Info.
            if (S.InfoExtraFrame and S.InfoExtraFrame.Visible)
                or (S.ExtraGameDetails and S.ExtraGameDetails.Visible) then
                updateExtraData()
            end
            if os.clock()-lastRuntimeSave>=10 then saveTotalRuntime(); lastRuntimeSave=os.clock() end
            task.wait(1)
        end
        saveTotalRuntime()
        if S.FPSRenderConnection then S.FPSRenderConnection:Disconnect(); S.FPSRenderConnection=nil end
    end)
    pcall(function()
        if game.BindToClose then game:BindToClose(saveTotalRuntime) end
    end)

    S.InfoExtraTab.Activated:Connect(function()
        closeExtraDataOverlaysForTabSwitch()
        S.InfoHowFrame.Visible=false; S.InfoDataFrame.Visible=false; S.InfoUpdFrame.Visible=false; S.InfoExtraFrame.Visible=true
        if S.ProfileDetails then S.ProfileDetails.Visible=false end
        if S.ProfileDetailHeader then S.ProfileDetailHeader.Visible=false end
        if S.ExtraGameDetails then S.ExtraGameDetails.Visible=false end
        if detailHeader then detailHeader.Visible=false end
        if S.ServerHopperView then S.ServerHopperView.Visible=false end
        S.InfoExtraFrame.Visible=true
        S.InfoExtraFrame.ScrollingEnabled=true
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.InfoHowTab.BackgroundColor3=t.tabInactive; S.InfoDataTab.BackgroundColor3=t.tabInactive; S.InfoUpdTab.BackgroundColor3=t.tabInactive; S.InfoExtraTab.BackgroundColor3=t.tabActive
        if not S.isKeyCorrect then
            S.ExtraDataLockLabel.Visible=true
            S.ExtraGameImage.Visible=false; S.ExtraGameTitleCard.Visible=false; S.ExtraGameDetails.Visible=false
            if S.UserProfileCard then S.UserProfileCard.Visible=false end
            if S.ServerHopperRuntimeLabel then S.ServerHopperRuntimeLabel.Visible=false end
            showNotification("Extra Data", "Enter the secret key first!", 2)
            return
        end
        S.ExtraDataLockLabel.Visible=false
        S.ExtraGameImage.Visible=true; S.ExtraGameTitleCard.Visible=true
        if S.UserProfileCard then S.UserProfileCard.Visible=true end
        if S.ServerHopperRuntimeLabel then S.ServerHopperRuntimeLabel.Visible=true end
        updateExtraData()
    end)

    S.DataRefreshButton.MouseButton1Click:Connect(function()
        updateDataPanel()
    end)

    setDataRefreshInterval(S.dataRefreshInterval)

    S.ContentFrame=Instance.new("Frame"); S.ContentFrame.Size=UDim2.new(1,-20,1,-55); S.ContentFrame.Position=UDim2.new(0,10,0,45); S.ContentFrame.BackgroundTransparency=1; S.ContentFrame.Parent=S.MainFrame
    local ul=Instance.new("TextLabel"); ul.Size=UDim2.new(1,0,0,18); ul.BackgroundTransparency=1; ul.Text="GitHub MP3 URL:"; ul.TextColor3=Color3.fromRGB(255,255,255); ul.TextXAlignment=Enum.TextXAlignment.Left; ul.Font=Enum.Font.Gotham; ul.TextSize=12; ul.Parent=S.ContentFrame
    
    S.UrlContainer, S.UrlTextBox = createScrollableTextBox(S.ContentFrame, UDim2.new(1,0,0,32), UDim2.new(0,0,0,22), "https://github.com/.../audio.mp3")
    
    local cb=Instance.new("Frame"); cb.Size=UDim2.new(1,0,0,35); cb.Position=UDim2.new(0,0,0,60); cb.BackgroundTransparency=1; cb.Parent=S.ContentFrame
    S.PlayButton=Instance.new("TextButton"); S.PlayButton.Size=UDim2.new(0.31,0,1,0); S.PlayButton.BackgroundColor3=Color3.fromRGB(70,180,70); S.PlayButton.BorderSizePixel=0; S.PlayButton.Text="▶ PLAY"; S.PlayButton.TextColor3=Color3.fromRGB(255,255,255); S.PlayButton.Font=Enum.Font.GothamBold; S.PlayButton.TextSize=13; S.PlayButton.Parent=cb; Instance.new("UICorner",S.PlayButton).CornerRadius=UDim.new(0,6)
    S.PauseButton=Instance.new("TextButton"); S.PauseButton.Size=UDim2.new(0.31,0,1,0); S.PauseButton.Position=UDim2.new(0.345,0,0,0); S.PauseButton.BackgroundColor3=Color3.fromRGB(255,180,50); S.PauseButton.BorderSizePixel=0; S.PauseButton.Text="⏸ PAUSE"; S.PauseButton.TextColor3=Color3.fromRGB(255,255,255); S.PauseButton.Font=Enum.Font.GothamBold; S.PauseButton.TextSize=13; S.PauseButton.Parent=cb; Instance.new("UICorner",S.PauseButton).CornerRadius=UDim.new(0,6)
    S.StopButton=Instance.new("TextButton"); S.StopButton.Size=UDim2.new(0.31,0,1,0); S.StopButton.Position=UDim2.new(0.69,0,0,0); S.StopButton.BackgroundColor3=Color3.fromRGB(200,70,70); S.StopButton.BorderSizePixel=0; S.StopButton.Text="⏹ STOP"; S.StopButton.TextColor3=Color3.fromRGB(255,255,255); S.StopButton.Font=Enum.Font.GothamBold; S.StopButton.TextSize=13; S.StopButton.Parent=cb; Instance.new("UICorner",S.StopButton).CornerRadius=UDim.new(0,6)
    
    local tf=Instance.new("Frame"); tf.Size=UDim2.new(1,0,0,35); tf.Position=UDim2.new(0,0,0,100); tf.BackgroundTransparency=1; tf.Parent=S.ContentFrame
    S.TimeLabel=Instance.new("TextLabel"); S.TimeLabel.Size=UDim2.new(1,-5,0,15); S.TimeLabel.Position=UDim2.new(0,0,0,0); S.TimeLabel.BackgroundTransparency=1; S.TimeLabel.Text="0:00 / 0:00"; S.TimeLabel.TextColor3=Color3.fromRGB(200,200,200); S.TimeLabel.TextXAlignment=Enum.TextXAlignment.Left; S.TimeLabel.Font=Enum.Font.Gotham; S.TimeLabel.TextSize=11; S.TimeLabel.TextTruncate=Enum.TextTruncate.AtEnd; S.TimeLabel.Parent=tf
    S.TimeSliderBg=Instance.new("Frame"); S.TimeSliderBg.Size=UDim2.new(1,0,0,8); S.TimeSliderBg.Position=UDim2.new(0,0,0,18); S.TimeSliderBg.BackgroundColor3=Color3.fromRGB(60,60,60); S.TimeSliderBg.BorderSizePixel=0; S.TimeSliderBg.Active=true; S.TimeSliderBg.Parent=tf; Instance.new("UICorner",S.TimeSliderBg).CornerRadius=UDim.new(0,4)
    S.TimeSlider=Instance.new("Frame"); S.TimeSlider.Size=UDim2.new(0,0,1,0); S.TimeSlider.BackgroundColor3=Color3.fromRGB(100,180,255); S.TimeSlider.BorderSizePixel=0; S.TimeSlider.Parent=S.TimeSliderBg; Instance.new("UICorner",S.TimeSlider).CornerRadius=UDim.new(0,4)
    setupRealTimeSlider(S.TimeSliderBg,S.TimeSlider,"isDraggingTimeSlider")
    
    S.HistoryButton=Instance.new("TextButton"); S.HistoryButton.Size=UDim2.new(1,0,0,25); S.HistoryButton.Position=UDim2.new(0,0,0,140); S.HistoryButton.BackgroundColor3=Color3.fromRGB(100,100,200); S.HistoryButton.BorderSizePixel=0; S.HistoryButton.Text="→ HISTORY"; S.HistoryButton.TextColor3=Color3.fromRGB(255,255,255); S.HistoryButton.Font=Enum.Font.GothamBold; S.HistoryButton.TextSize=12; S.HistoryButton.Parent=S.ContentFrame; Instance.new("UICorner",S.HistoryButton).CornerRadius=UDim.new(0,6)
    
    local tgf=Instance.new("Frame"); tgf.Size=UDim2.new(1,0,0,28); tgf.Position=UDim2.new(0,0,0,170); tgf.BackgroundTransparency=1; tgf.Parent=S.ContentFrame; local bw,sp=0.32,0.02
    S.MuteToggle=Instance.new("TextButton"); S.MuteToggle.Size=UDim2.new(bw,0,0,28); S.MuteToggle.Position=UDim2.new(0,0,0,0); S.MuteToggle.BackgroundColor3=Color3.fromRGB(180,80,80); S.MuteToggle.BorderSizePixel=0; S.MuteToggle.Text="🔇 MUTE GAME"; S.MuteToggle.TextColor3=Color3.fromRGB(255,255,255); S.MuteToggle.Font=Enum.Font.Gotham; S.MuteToggle.TextSize=10; S.MuteToggle.Parent=tgf; Instance.new("UICorner",S.MuteToggle).CornerRadius=UDim.new(0,6)
    
    S.SecretKeyContainer, S.SecretKeyTextBox = createScrollableTextBox(tgf, UDim2.new(bw,0,0,28), UDim2.new(bw+sp,0,0,0), "")
    S.SecretKeyTextBox.TextSize = 9
    S.SecretKeyTextBox.FocusLost:Connect(function(ep) if ep and S.SecretKeyTextBox.Text~="" then checkSecretKey(S.SecretKeyTextBox.Text) end end)
    
    S.LoopToggle=Instance.new("TextButton"); S.LoopToggle.Size=UDim2.new(bw,0,0,28); S.LoopToggle.Position=UDim2.new(bw*2+sp*2,0,0,0); S.LoopToggle.BackgroundColor3=Color3.fromRGB(70,180,70); S.LoopToggle.BorderSizePixel=0; S.LoopToggle.Text="🔁 LOOP: ON"; S.LoopToggle.TextColor3=Color3.fromRGB(255,255,255); S.LoopToggle.Font=Enum.Font.Gotham; S.LoopToggle.TextSize=11; S.LoopToggle.Parent=tgf; Instance.new("UICorner",S.LoopToggle).CornerRadius=UDim.new(0,6)
    
    local vf=Instance.new("Frame"); vf.Size=UDim2.new(1,0,0,35); vf.Position=UDim2.new(0,0,0,205); vf.BackgroundTransparency=1; vf.Parent=S.ContentFrame
    S.VolumeLabel=Instance.new("TextLabel"); S.VolumeLabel.Size=UDim2.new(0,80,0,18); S.VolumeLabel.BackgroundTransparency=1; S.VolumeLabel.Text="Volume: 1.00"; S.VolumeLabel.TextColor3=Color3.fromRGB(255,255,255); S.VolumeLabel.TextXAlignment=Enum.TextXAlignment.Left; S.VolumeLabel.Font=Enum.Font.Gotham; S.VolumeLabel.TextSize=12; S.VolumeLabel.Parent=vf
    S.VolumeTextBox=Instance.new("TextBox"); S.VolumeTextBox.Size=UDim2.new(1,-130,0,22); S.VolumeTextBox.Position=UDim2.new(0,85,0,6); S.VolumeTextBox.BackgroundColor3=Color3.fromRGB(60,60,70); S.VolumeTextBox.BorderSizePixel=0; S.VolumeTextBox.Text="1.00"; S.VolumeTextBox.TextColor3=Color3.fromRGB(255,255,255); S.VolumeTextBox.Font=Enum.Font.GothamBold; S.VolumeTextBox.TextSize=12; S.VolumeTextBox.TextXAlignment=Enum.TextXAlignment.Center; S.VolumeTextBox.PlaceholderText=""; S.VolumeTextBox.PlaceholderColor3=Color3.fromRGB(150,150,150); S.VolumeTextBox.Parent=vf; Instance.new("UICorner",S.VolumeTextBox).CornerRadius=UDim.new(0,5)
    S.VolumeDownButton=Instance.new("TextButton"); S.VolumeDownButton.Size=UDim2.new(0,20,0,22); S.VolumeDownButton.Position=UDim2.new(1,-40,0,6); S.VolumeDownButton.BackgroundColor3=Color3.fromRGB(100,100,180); S.VolumeDownButton.BorderSizePixel=0; S.VolumeDownButton.Text="<"; S.VolumeDownButton.TextColor3=Color3.fromRGB(255,255,255); S.VolumeDownButton.Font=Enum.Font.GothamBold; S.VolumeDownButton.TextSize=14; S.VolumeDownButton.AutoButtonColor=true; S.VolumeDownButton.Parent=vf; Instance.new("UICorner",S.VolumeDownButton).CornerRadius=UDim.new(0,5)
    S.VolumeUpButton=Instance.new("TextButton"); S.VolumeUpButton.Size=UDim2.new(0,20,0,22); S.VolumeUpButton.Position=UDim2.new(1,-15,0,6); S.VolumeUpButton.BackgroundColor3=Color3.fromRGB(100,100,180); S.VolumeUpButton.BorderSizePixel=0; S.VolumeUpButton.Text=">"; S.VolumeUpButton.TextColor3=Color3.fromRGB(255,255,255); S.VolumeUpButton.Font=Enum.Font.GothamBold; S.VolumeUpButton.TextSize=14; S.VolumeUpButton.AutoButtonColor=true; S.VolumeUpButton.Parent=vf; Instance.new("UICorner",S.VolumeUpButton).CornerRadius=UDim.new(0,5)
    
    local sf=Instance.new("Frame"); sf.Size=UDim2.new(1,0,0,35); sf.Position=UDim2.new(0,0,0,245); sf.BackgroundTransparency=1; sf.Parent=S.ContentFrame
    S.SpeedLabel=Instance.new("TextLabel"); S.SpeedLabel.Size=UDim2.new(0,80,0,18); S.SpeedLabel.BackgroundTransparency=1; S.SpeedLabel.Text="Speed: 1.00x"; S.SpeedLabel.TextColor3=Color3.fromRGB(255,255,255); S.SpeedLabel.TextXAlignment=Enum.TextXAlignment.Left; S.SpeedLabel.Font=Enum.Font.Gotham; S.SpeedLabel.TextSize=12; S.SpeedLabel.Parent=sf
    S.SpeedTextBox=Instance.new("TextBox"); S.SpeedTextBox.Size=UDim2.new(1,-130,0,22); S.SpeedTextBox.Position=UDim2.new(0,85,0,6); S.SpeedTextBox.BackgroundColor3=Color3.fromRGB(60,60,70); S.SpeedTextBox.BorderSizePixel=0; S.SpeedTextBox.Text="1.00x"; S.SpeedTextBox.TextColor3=Color3.fromRGB(255,255,255); S.SpeedTextBox.Font=Enum.Font.GothamBold; S.SpeedTextBox.TextSize=12; S.SpeedTextBox.TextXAlignment=Enum.TextXAlignment.Center; S.SpeedTextBox.PlaceholderText=""; S.SpeedTextBox.PlaceholderColor3=Color3.fromRGB(150,150,150); S.SpeedTextBox.Parent=sf; Instance.new("UICorner",S.SpeedTextBox).CornerRadius=UDim.new(0,5)
    S.SpeedDownButton=Instance.new("TextButton"); S.SpeedDownButton.Size=UDim2.new(0,20,0,22); S.SpeedDownButton.Position=UDim2.new(1,-40,0,6); S.SpeedDownButton.BackgroundColor3=Color3.fromRGB(100,100,180); S.SpeedDownButton.BorderSizePixel=0; S.SpeedDownButton.Text="<"; S.SpeedDownButton.TextColor3=Color3.fromRGB(255,255,255); S.SpeedDownButton.Font=Enum.Font.GothamBold; S.SpeedDownButton.TextSize=14; S.SpeedDownButton.AutoButtonColor=true; S.SpeedDownButton.Parent=sf; Instance.new("UICorner",S.SpeedDownButton).CornerRadius=UDim.new(0,5)
    S.SpeedUpButton=Instance.new("TextButton"); S.SpeedUpButton.Size=UDim2.new(0,20,0,22); S.SpeedUpButton.Position=UDim2.new(1,-15,0,6); S.SpeedUpButton.BackgroundColor3=Color3.fromRGB(100,100,180); S.SpeedUpButton.BorderSizePixel=0; S.SpeedUpButton.Text=">"; S.SpeedUpButton.TextColor3=Color3.fromRGB(255,255,255); S.SpeedUpButton.Font=Enum.Font.GothamBold; S.SpeedUpButton.TextSize=14; S.SpeedUpButton.AutoButtonColor=true; S.SpeedUpButton.Parent=sf; Instance.new("UICorner",S.SpeedUpButton).CornerRadius=UDim.new(0,5)
    
    S.StatusLabel=Instance.new("TextLabel"); S.StatusLabel.Size=UDim2.new(1,0,0,18); S.StatusLabel.Position=UDim2.new(0,0,1,-22); S.StatusLabel.BackgroundTransparency=1; S.StatusLabel.Text="Ready to play music"; S.StatusLabel.TextColor3=Color3.fromRGB(200,200,200); S.StatusLabel.TextXAlignment=Enum.TextXAlignment.Center; S.StatusLabel.Font=Enum.Font.Gotham; S.StatusLabel.TextSize=11; S.StatusLabel.Parent=S.ContentFrame
    
    -- History Panel
    S.HistoryPanel=Instance.new("Frame"); S.HistoryPanel.Size=UDim2.new(1,0,1,0); S.HistoryPanel.Position=UDim2.new(1,0,0,0); S.HistoryPanel.BackgroundColor3=Color3.fromRGB(35,35,35); S.HistoryPanel.BorderSizePixel=0; S.HistoryPanel.Visible=false; S.HistoryPanel.Parent=S.ContentFrame; Instance.new("UICorner",S.HistoryPanel).CornerRadius=UDim.new(0,8)
    local htitle=Instance.new("TextLabel"); htitle.Size=UDim2.new(1,0,0,30); htitle.BackgroundColor3=Color3.fromRGB(50,50,50); htitle.BorderSizePixel=0; htitle.Text="DOWNLOAD HISTORY"; htitle.TextColor3=Color3.fromRGB(255,255,255); htitle.Font=Enum.Font.GothamBold; htitle.TextSize=14; htitle.Parent=S.HistoryPanel; Instance.new("UICorner",htitle).CornerRadius=UDim.new(0,8)
    S.BackButton=Instance.new("TextButton"); S.BackButton.Size=UDim2.new(0,80,0,25); S.BackButton.Position=UDim2.new(0,10,0,35); S.BackButton.BackgroundColor3=Color3.fromRGB(80,130,200); S.BackButton.BorderSizePixel=0; S.BackButton.Text="← BACK"; S.BackButton.TextColor3=Color3.fromRGB(255,255,255); S.BackButton.Font=Enum.Font.GothamBold; S.BackButton.TextSize=12; S.BackButton.Parent=S.HistoryPanel; Instance.new("UICorner",S.BackButton).CornerRadius=UDim.new(0,6); S.BackButton.MouseButton1Click:Connect(function() toggleHistoryPanel() end)
    S.HistoryScrollFrame=Instance.new("ScrollingFrame"); S.HistoryScrollFrame.Size=UDim2.new(1,-20,1,-70); S.HistoryScrollFrame.Position=UDim2.new(0,10,0,70); S.HistoryScrollFrame.BackgroundColor3=Color3.fromRGB(45,45,45); S.HistoryScrollFrame.BorderSizePixel=0; S.HistoryScrollFrame.ScrollBarThickness=8; S.HistoryScrollFrame.CanvasSize=UDim2.new(0,0,0,0); S.HistoryScrollFrame.Parent=S.HistoryPanel; Instance.new("UICorner",S.HistoryScrollFrame).CornerRadius=UDim.new(0,6)
    S.NoHistoryLabel=Instance.new("TextLabel"); S.NoHistoryLabel.Size=UDim2.new(1,0,0,50); S.NoHistoryLabel.Position=UDim2.new(0,0,0.5,-25); S.NoHistoryLabel.BackgroundTransparency=1; S.NoHistoryLabel.Text="No download history yet"; S.NoHistoryLabel.TextColor3=Color3.fromRGB(150,150,150); S.NoHistoryLabel.Font=Enum.Font.Gotham; S.NoHistoryLabel.TextSize=12; S.NoHistoryLabel.TextWrapped=true; S.NoHistoryLabel.Visible=true; S.NoHistoryLabel.Parent=S.HistoryScrollFrame
    
    -- Search Panel
    S.SearchPanel=Instance.new("Frame"); S.SearchPanel.Size=UDim2.new(0,300,1,0); S.SearchPanel.Position=UDim2.new(1,10,0,0); S.SearchPanel.BackgroundColor3=Color3.fromRGB(35,35,45); S.SearchPanel.BorderSizePixel=0; S.SearchPanel.Visible=false; S.SearchPanel.Parent=S.MainFrame; S.SearchPanel.ZIndex=10; Instance.new("UICorner",S.SearchPanel).CornerRadius=UDim.new(0,8)
    S.SearchPanelStroke=Instance.new("UIStroke",S.SearchPanel); S.SearchPanelStroke.Thickness=3.5; S.SearchPanelStroke.Color=Color3.fromRGB(150,150,160); S.SearchPanelStroke.Transparency=0.5
    local tbf=Instance.new("ScrollingFrame")
    tbf.Name="SearchTabsScroll"
    tbf.Size=UDim2.new(1,0,0,35)
    tbf.BackgroundColor3=Color3.fromRGB(40,45,50)
    tbf.BorderSizePixel=0
    tbf.ScrollBarThickness=5
    tbf.ScrollBarImageColor3=(S.themes[S.currentTheme] and S.themes[S.currentTheme].scrollBarColor) or Color3.fromRGB(130,130,140)
    tbf.ScrollingDirection=Enum.ScrollingDirection.X
    tbf.CanvasSize=UDim2.new(0,600,0,0)
    tbf.HorizontalScrollBarInset=Enum.ScrollBarInset.None
    tbf.VerticalScrollBarInset=Enum.ScrollBarInset.None
    tbf.Parent=S.SearchPanel
    tbf.ZIndex=11
    S.SearchTabsScroll=tbf
    Instance.new("UICorner",tbf).CornerRadius=UDim.new(0,6)

    S.SearchTabBtn=Instance.new("TextButton"); S.SearchTabBtn.Size=UDim2.new(0,150,0,29); S.SearchTabBtn.Position=UDim2.new(0,0,0,1); S.SearchTabBtn.Active=true; S.SearchTabBtn.ZIndex=12; S.SearchTabBtn.BackgroundColor3=Color3.fromRGB(100,150,255); S.SearchTabBtn.BorderSizePixel=0; S.SearchTabBtn.Text="🔍 Search"; S.SearchTabBtn.TextColor3=Color3.fromRGB(255,255,255); S.SearchTabBtn.Font=Enum.Font.GothamBold; S.SearchTabBtn.TextSize=12; S.SearchTabBtn.Parent=tbf; Instance.new("UICorner",S.SearchTabBtn).CornerRadius=UDim.new(0,6)
    S.PlaylistTabBtn=Instance.new("TextButton"); S.PlaylistTabBtn.Size=UDim2.new(0,150,0,29); S.PlaylistTabBtn.Position=UDim2.new(0,150,0,1); S.PlaylistTabBtn.Active=true; S.PlaylistTabBtn.ZIndex=12; S.PlaylistTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); S.PlaylistTabBtn.BorderSizePixel=0; S.PlaylistTabBtn.Text="📋 Playlist"; S.PlaylistTabBtn.TextColor3=Color3.fromRGB(255,255,255); S.PlaylistTabBtn.Font=Enum.Font.GothamBold; S.PlaylistTabBtn.TextSize=12; S.PlaylistTabBtn.Parent=tbf; Instance.new("UICorner",S.PlaylistTabBtn).CornerRadius=UDim.new(0,6)

    S.PlaylistSettingsTabBtn=Instance.new("TextButton"); S.PlaylistSettingsTabBtn.Size=UDim2.new(0,150,0,29); S.PlaylistSettingsTabBtn.Position=UDim2.new(0,300,0,1); S.PlaylistSettingsTabBtn.Active=true; S.PlaylistSettingsTabBtn.ZIndex=12; S.PlaylistSettingsTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); S.PlaylistSettingsTabBtn.BorderSizePixel=0; S.PlaylistSettingsTabBtn.Text="⚙ Playlist Settings"; S.PlaylistSettingsTabBtn.TextColor3=Color3.fromRGB(255,255,255); S.PlaylistSettingsTabBtn.Font=Enum.Font.GothamBold; S.PlaylistSettingsTabBtn.TextSize=10; S.PlaylistSettingsTabBtn.Parent=tbf; Instance.new("UICorner",S.PlaylistSettingsTabBtn).CornerRadius=UDim.new(0,6)
    S.TimeRewardTabBtn=Instance.new("TextButton"); S.TimeRewardTabBtn.Size=UDim2.new(0,150,0,29); S.TimeRewardTabBtn.Position=UDim2.new(0,450,0,1); S.TimeRewardTabBtn.Active=true; S.TimeRewardTabBtn.ZIndex=12; S.TimeRewardTabBtn.BackgroundColor3=Color3.fromRGB(60,60,70); S.TimeRewardTabBtn.BorderSizePixel=0; S.TimeRewardTabBtn.Text="⏱ Time Reward"; S.TimeRewardTabBtn.TextColor3=Color3.fromRGB(255,255,255); S.TimeRewardTabBtn.Font=Enum.Font.GothamBold; S.TimeRewardTabBtn.TextSize=11; S.TimeRewardTabBtn.Parent=tbf; Instance.new("UICorner",S.TimeRewardTabBtn).CornerRadius=UDim.new(0,6)

    local scf=Instance.new("Frame"); scf.Size=UDim2.new(1,0,1,-35); scf.Position=UDim2.new(0,0,0,35); scf.BackgroundTransparency=1; scf.Visible=true; scf.Parent=S.SearchPanel
    
    -- Search textbox - RESTORED to original size (280,40)
    local sif = Instance.new("Frame")
    sif.Size = UDim2.new(1,-20,0,40)
    sif.Position = UDim2.new(0,10,0,8)
    sif.BackgroundColor3 = Color3.fromRGB(60,60,70)
    sif.BorderSizePixel = 0
    sif.ClipsDescendants = true
    sif.Parent = scf
    Instance.new("UICorner", sif).CornerRadius = UDim.new(0,6)
    
    local ssf2 = Instance.new("ScrollingFrame")
    ssf2.Size = UDim2.new(1,-40,1,0)
    ssf2.BackgroundTransparency = 1
    ssf2.BorderSizePixel = 0
    ssf2.ScrollBarThickness = 6
    ssf2.VerticalScrollBarInset = Enum.ScrollBarInset.None
    ssf2.HorizontalScrollBarInset = Enum.ScrollBarInset.Always
    ssf2.CanvasSize = UDim2.new(0,0,0,0)
    ssf2.ElasticBehavior = Enum.ElasticBehavior.Never
    ssf2.ScrollingDirection = Enum.ScrollingDirection.X
    ssf2.Parent = sif
    
    S.SearchTextBox = Instance.new("TextBox")
    S.SearchTextBox.Size = UDim2.new(1,-10,1,-10)
    S.SearchTextBox.Position = UDim2.new(0,5,0,5)
    S.SearchTextBox.BackgroundTransparency = 1
    S.SearchTextBox.Text = ""
    S.SearchTextBox.PlaceholderText = ""
    S.SearchTextBox.PlaceholderColor3 = Color3.fromRGB(180,180,180)
    S.SearchTextBox.TextColor3 = Color3.fromRGB(255,255,255)
    S.SearchTextBox.Font = Enum.Font.Gotham
    S.SearchTextBox.TextSize = 12
    S.SearchTextBox.ClearTextOnFocus = false
    S.SearchTextBox.TextXAlignment = Enum.TextXAlignment.Left
    S.SearchTextBox.TextWrapped = false
    S.SearchTextBox.Parent = ssf2
    
    -- Update scrolling for search textbox
    local function updateSearchScrolling()
        local textWidth = S.SearchTextBox.TextBounds.X
        local frameWidth = ssf2.AbsoluteSize.X
        if textWidth > frameWidth - 10 then
            ssf2.CanvasSize = UDim2.new(0, textWidth + 20, 0, 0)
        else
            ssf2.CanvasSize = UDim2.new(0, 0, 0, 0)
        end
    end
    S.SearchTextBox:GetPropertyChangedSignal("Text"):Connect(updateSearchScrolling)
    S.SearchTextBox:GetPropertyChangedSignal("TextBounds"):Connect(updateSearchScrolling)
    ssf2:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSearchScrolling)
    
    local spb=Instance.new("TextButton"); spb.Size=UDim2.new(0,30,0,30); spb.Position=UDim2.new(1,-35,0,5); spb.BackgroundColor3=Color3.fromRGB(100,150,255); spb.BorderSizePixel=0; spb.Text="🔍"; spb.TextColor3=Color3.fromRGB(255,255,255); spb.Font=Enum.Font.GothamBold; spb.TextSize=14; spb.Parent=sif; Instance.new("UICorner",spb).CornerRadius=UDim.new(0,4)
    
    local si=Instance.new("TextLabel"); si.Size=UDim2.new(1,-20,0,25); si.Position=UDim2.new(0,10,0,53); si.BackgroundTransparency=1; si.Text="Enter song name or full GitHub raw URL"; si.TextColor3=Color3.fromRGB(200,200,220); si.TextXAlignment=Enum.TextXAlignment.Left; si.TextWrapped=true; si.Font=Enum.Font.Gotham; si.TextSize=10; si.Parent=scf
    S.SearchScrollFrame=Instance.new("ScrollingFrame"); S.SearchScrollFrame.Size=UDim2.new(1,-20,1,-88); S.SearchScrollFrame.Position=UDim2.new(0,10,0,83); S.SearchScrollFrame.BackgroundColor3=Color3.fromRGB(45,45,55); S.SearchScrollFrame.BorderSizePixel=0; S.SearchScrollFrame.ScrollBarThickness=8; S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,0); S.SearchScrollFrame.Parent=scf; Instance.new("UICorner",S.SearchScrollFrame).CornerRadius=UDim.new(0,6)
    S.SearchNoResultsLabel=Instance.new("TextLabel"); S.SearchNoResultsLabel.Size=UDim2.new(1,0,0,50); S.SearchNoResultsLabel.Position=UDim2.new(0,0,0.5,-25); S.SearchNoResultsLabel.BackgroundTransparency=1; S.SearchNoResultsLabel.Text="Enter a search term or URL"; S.SearchNoResultsLabel.TextColor3=Color3.fromRGB(150,150,160); S.SearchNoResultsLabel.Font=Enum.Font.Gotham; S.SearchNoResultsLabel.TextSize=12; S.SearchNoResultsLabel.TextWrapped=true; S.SearchNoResultsLabel.Visible=true; S.SearchNoResultsLabel.Parent=S.SearchScrollFrame
    local pcf=Instance.new("Frame"); pcf.Size=UDim2.new(1,0,1,-35); pcf.Position=UDim2.new(0,0,0,35); pcf.BackgroundTransparency=1; pcf.Visible=false; pcf.Parent=S.SearchPanel
    S.PlaylistScrollFrame=Instance.new("ScrollingFrame"); S.PlaylistScrollFrame.Size=UDim2.new(1,-20,1,-10); S.PlaylistScrollFrame.Position=UDim2.new(0,10,0,5); S.PlaylistScrollFrame.BackgroundColor3=Color3.fromRGB(45,45,55); S.PlaylistScrollFrame.BorderSizePixel=0; S.PlaylistScrollFrame.ScrollBarThickness=8; S.PlaylistScrollFrame.CanvasSize=UDim2.new(0,0,0,0); S.PlaylistScrollFrame.Parent=pcf; Instance.new("UICorner",S.PlaylistScrollFrame).CornerRadius=UDim.new(0,6)
    S.PlaylistNoResultsLabel=Instance.new("TextLabel"); S.PlaylistNoResultsLabel.Size=UDim2.new(1,0,0,50); S.PlaylistNoResultsLabel.Position=UDim2.new(0,0,0.5,-25); S.PlaylistNoResultsLabel.BackgroundTransparency=1; S.PlaylistNoResultsLabel.Text="Enter secret key!"; S.PlaylistNoResultsLabel.TextColor3=Color3.fromRGB(150,150,160); S.PlaylistNoResultsLabel.Font=Enum.Font.Gotham; S.PlaylistNoResultsLabel.TextSize=12; S.PlaylistNoResultsLabel.TextWrapped=true; S.PlaylistNoResultsLabel.Visible=true; S.PlaylistNoResultsLabel.Parent=S.PlaylistScrollFrame

    -- Playlist Settings tab/page.
    local psf=Instance.new("ScrollingFrame")
    psf.Name="PlaylistSettingsFrame"
    psf.Size=UDim2.new(1,0,1,-35)
    psf.Position=UDim2.new(0,0,0,35)
    psf.BackgroundColor3=Color3.fromRGB(35,35,45)
    psf.BorderSizePixel=0
    psf.ScrollBarThickness=8
    psf.CanvasSize=UDim2.new(0,0,0,570)
    psf.Visible=false
    psf.Parent=S.SearchPanel
    psf.ZIndex=11
    S.PlaylistSettingsFrame=psf

    -- Time Reward page: four nested tiers, with locally persisted claims.
    local trf=Instance.new("Frame")
    trf.Name="TimeRewardFrame"
    trf.Size=UDim2.new(1,0,1,-35)
    trf.Position=UDim2.new(0,0,0,35)
    trf.BackgroundColor3=Color3.fromRGB(31,34,45)
    trf.BorderSizePixel=0
    trf.Visible=false
    trf.Parent=S.SearchPanel
    trf.ZIndex=11
    Instance.new("UICorner",trf).CornerRadius=UDim.new(0,6)
    S.TimeRewardFrame=trf

    local rewardTitle=Instance.new("TextLabel")
    rewardTitle.Size=UDim2.new(1,-20,0,24)
    rewardTitle.Position=UDim2.new(0,10,0,8)
    rewardTitle.BackgroundTransparency=1
    rewardTitle.Text="TOTAL RUNTIME REWARDS"
    rewardTitle.TextColor3=Color3.fromRGB(240,244,255)
    rewardTitle.Font=Enum.Font.GothamBold
    rewardTitle.TextSize=13
    rewardTitle.TextXAlignment=Enum.TextXAlignment.Left
    rewardTitle.Parent=trf

    local rewardTierBar=Instance.new("Frame")
    rewardTierBar.Size=UDim2.new(1,-20,0,32)
    rewardTierBar.Position=UDim2.new(0,10,0,39)
    rewardTierBar.BackgroundTransparency=1
    rewardTierBar.Parent=trf
    S.TimeRewardTierButtons={}

    local rewardDefinitions={
        {name="Bronze Badge",time=600,description="Spend 10 minutes with the player to earn the Bronze Time Badge."},
        {name="Silver Badge",time=1500,description="Reach 25 minutes of total runtime to earn the Silver Time Badge."},
        {name="Gold Badge",time=2700,description="Reach 45 minutes of total runtime to earn the Gold Time Badge."},
        {name="Permanent Key Unlock",time=3600,description="Reach 1 hour of total runtime to permanently unlock the key-gated features on this device."}
    }
    S.TimeRewardDefinitions=rewardDefinitions
    local selectedRewardTier=1
    local rewardTierButtons={}
    for tier=1,4 do
        local tierButton=Instance.new("TextButton")
        tierButton.Name="TimeRewardTier"..tier
        tierButton.Size=UDim2.new(0,math.floor((280-6)/4),0,29)
        tierButton.Position=UDim2.new(0,(tier-1)*68,0,0)
        tierButton.BackgroundColor3=Color3.fromRGB(55,59,77)
        tierButton.BorderSizePixel=0
        tierButton.Text="TIER "..tier
        tierButton.TextColor3=Color3.fromRGB(240,244,255)
        tierButton.Font=Enum.Font.GothamBold
        tierButton.TextSize=10
        tierButton.Parent=rewardTierBar
        Instance.new("UICorner",tierButton).CornerRadius=UDim.new(0,6)
        rewardTierButtons[tier]=tierButton
        S.TimeRewardTierButtons[tier]=tierButton
    end

    local rewardCard=Instance.new("Frame")
    rewardCard.Name="TimeRewardCard"
    rewardCard.Size=UDim2.new(1,-20,1,-83)
    rewardCard.Position=UDim2.new(0,10,0,78)
    rewardCard.BackgroundColor3=Color3.fromRGB(22,25,37)
    rewardCard.BorderSizePixel=0
    rewardCard.Parent=trf
    Instance.new("UICorner",rewardCard).CornerRadius=UDim.new(0,9)
    local rewardNameLabel=Instance.new("TextLabel")
    rewardNameLabel.Size=UDim2.new(1,-24,0,34)
    rewardNameLabel.Position=UDim2.new(0,12,0,15)
    rewardNameLabel.BackgroundTransparency=1
    rewardNameLabel.TextColor3=Color3.fromRGB(245,246,255)
    rewardNameLabel.Font=Enum.Font.GothamBold
    rewardNameLabel.TextSize=15
    rewardNameLabel.TextXAlignment=Enum.TextXAlignment.Left
    rewardNameLabel.Parent=rewardCard
    local rewardDescriptionLabel=Instance.new("TextLabel")
    rewardDescriptionLabel.Size=UDim2.new(1,-24,0,54)
    rewardDescriptionLabel.Position=UDim2.new(0,12,0,52)
    rewardDescriptionLabel.BackgroundTransparency=1
    rewardDescriptionLabel.TextColor3=Color3.fromRGB(183,193,216)
    rewardDescriptionLabel.Font=Enum.Font.Gotham
    rewardDescriptionLabel.TextSize=11
    rewardDescriptionLabel.TextWrapped=true
    rewardDescriptionLabel.TextXAlignment=Enum.TextXAlignment.Left
    rewardDescriptionLabel.TextYAlignment=Enum.TextYAlignment.Top
    rewardDescriptionLabel.Parent=rewardCard
    local rewardProgressLabel=Instance.new("TextLabel")
    rewardProgressLabel.Size=UDim2.new(1,-24,0,22)
    rewardProgressLabel.Position=UDim2.new(0,12,0,115)
    rewardProgressLabel.BackgroundTransparency=1
    rewardProgressLabel.TextColor3=Color3.fromRGB(105,205,255)
    rewardProgressLabel.Font=Enum.Font.GothamBold
    rewardProgressLabel.TextSize=10
    rewardProgressLabel.TextXAlignment=Enum.TextXAlignment.Left
    rewardProgressLabel.Parent=rewardCard
    local rewardClaimButton=Instance.new("TextButton")
    rewardClaimButton.Name="TimeRewardClaimButton"
    rewardClaimButton.Size=UDim2.new(1,-24,0,38)
    rewardClaimButton.Position=UDim2.new(0,12,1,-50)
    rewardClaimButton.BackgroundColor3=Color3.fromRGB(42,45,53)
    rewardClaimButton.BorderSizePixel=0
    rewardClaimButton.Text="🔒 LOCKED"
    rewardClaimButton.TextColor3=Color3.fromRGB(230,233,242)
    rewardClaimButton.Font=Enum.Font.GothamBold
    rewardClaimButton.TextSize=12
    rewardClaimButton.Parent=rewardCard
    Instance.new("UICorner",rewardClaimButton).CornerRadius=UDim.new(0,7)
    S.TimeRewardClaimButton=rewardClaimButton

    local function updateTimeRewardPage()
        local definition=rewardDefinitions[selectedRewardTier]
        local totalSeconds=getTotalRuntimeSeconds()
        local claimed=S.timeRewards.claimed[selectedRewardTier]==true
        local unlocked=totalSeconds>=definition.time
        rewardNameLabel.Text="TIER "..selectedRewardTier.."  •  "..definition.name
        rewardDescriptionLabel.Text=definition.description
        rewardProgressLabel.Text="Total Runtime: "..formatTime(totalSeconds).." / "..formatTime(definition.time)
        if claimed then
            rewardClaimButton.BackgroundColor3=Color3.fromRGB(214,174,57)
            rewardClaimButton.Text="✓ CLAIMED"
        elseif unlocked then
            rewardClaimButton.BackgroundColor3=Color3.fromRGB(55,174,100)
            rewardClaimButton.Text="CLAIM REWARD"
        else
            rewardClaimButton.BackgroundColor3=Color3.fromRGB(39,42,51)
            rewardClaimButton.Text="🔒 LOCKED"
        end
        for tier,button in ipairs(rewardTierButtons) do
            button.BackgroundColor3=(tier==selectedRewardTier) and Color3.fromRGB(91,112,184) or Color3.fromRGB(55,59,77)
        end
    end
    S.UpdateTimeRewardPage=updateTimeRewardPage
    for tier,button in ipairs(rewardTierButtons) do
        button.Activated:Connect(function()
            selectedRewardTier=tier
            updateTimeRewardPage()
        end)
    end
    rewardClaimButton.Activated:Connect(function()
        local definition=rewardDefinitions[selectedRewardTier]
        local totalSeconds=getTotalRuntimeSeconds()
        if S.timeRewards.claimed[selectedRewardTier] then
            showNotification("Time Reward","You already claimed this reward.",2)
            return
        end
        if totalSeconds<definition.time then
            showNotification("Time Reward","Keep using the player to unlock this tier.",2)
            return
        end
        S.timeRewards.claimed[selectedRewardTier]=true
        if selectedRewardTier==4 then
            S.timeRewards.permanentKeyUnlocked=true
            saveTimeRewards()
            checkSecretKey(nil,true)
            showNotification("Time Reward","🎉 Permanent key unlock earned!",4)
        else
            saveTimeRewards()
            showNotification("Time Reward","🎉 "..definition.name.." claimed!",3)
        end
        updateTimeRewardPage()
    end)
    updateTimeRewardPage()
    task.spawn(function()
        while trf.Parent and isCurrentExecution() do
            if S.UpdateTimeRewardPage then S.UpdateTimeRewardPage() end
            task.wait(1)
        end
    end)

    local playlistSettingsLockLabel=Instance.new("TextLabel")
    playlistSettingsLockLabel.Size=UDim2.new(1,-24,0,24)
    playlistSettingsLockLabel.Position=UDim2.new(0,12,0,0)
    playlistSettingsLockLabel.BackgroundTransparency=1
    playlistSettingsLockLabel.Text="🔒 Enter the secret key to unlock Playlist Settings"
    playlistSettingsLockLabel.TextColor3=Color3.fromRGB(220,180,80)
    playlistSettingsLockLabel.Font=Enum.Font.GothamBold
    playlistSettingsLockLabel.TextSize=10
    playlistSettingsLockLabel.TextXAlignment=Enum.TextXAlignment.Left
    playlistSettingsLockLabel.Parent=psf
    S.PlaylistSettingsLockLabel=playlistSettingsLockLabel
    playlistSettingsLockLabel.Text=S.isKeyCorrect and "🔓 Playlist Settings unlocked" or "🔒 Enter the secret key to unlock Playlist Settings"

    local dragLabel=Instance.new("TextLabel")
    dragLabel.Size=UDim2.new(1,-90,0,34)
    dragLabel.Position=UDim2.new(0,12,0,30)
    dragLabel.BackgroundTransparency=1
    dragLabel.Text="Allow Playlist Tab Dragging"
    dragLabel.TextColor3=Color3.fromRGB(225,225,235)
    dragLabel.TextXAlignment=Enum.TextXAlignment.Left
    dragLabel.Font=Enum.Font.GothamBold
    dragLabel.TextSize=12
    dragLabel.Parent=psf

    S.AllowPlaylistTabDraggingToggle=Instance.new("TextButton")
    S.AllowPlaylistTabDraggingToggle.Size=UDim2.new(0,62,0,28)
    S.AllowPlaylistTabDraggingToggle.Position=UDim2.new(1,-74,0,33)
    S.AllowPlaylistTabDraggingToggle.BorderSizePixel=0
    S.AllowPlaylistTabDraggingToggle.Font=Enum.Font.GothamBold
    S.AllowPlaylistTabDraggingToggle.TextSize=11
    S.AllowPlaylistTabDraggingToggle.TextColor3=Color3.fromRGB(255,255,255)
    S.AllowPlaylistTabDraggingToggle.Parent=psf
    Instance.new("UICorner",S.AllowPlaylistTabDraggingToggle).CornerRadius=UDim.new(0,6)

    local createLabel=Instance.new("TextLabel")
    createLabel.Size=UDim2.new(1,-20,0,20)
    createLabel.Position=UDim2.new(0,12,0,80)
    createLabel.BackgroundTransparency=1
    createLabel.Text="Create a separate playlist"
    createLabel.TextColor3=Color3.fromRGB(170,175,190)
    createLabel.TextXAlignment=Enum.TextXAlignment.Left
    createLabel.Font=Enum.Font.Gotham
    createLabel.TextSize=10
    createLabel.Parent=psf

    S.CreatePlaylistButton=Instance.new("TextButton")
    S.CreatePlaylistButton.Size=UDim2.new(1,-24,0,34)
    S.CreatePlaylistButton.Position=UDim2.new(0,12,0,105)
    S.CreatePlaylistButton.BackgroundColor3=Color3.fromRGB(70,150,100)
    S.CreatePlaylistButton.BorderSizePixel=0
    S.CreatePlaylistButton.Text="Create Your Own Playlist"
    S.CreatePlaylistButton.TextColor3=Color3.fromRGB(255,255,255)
    S.CreatePlaylistButton.Font=Enum.Font.GothamBold
    S.CreatePlaylistButton.TextSize=12
    S.CreatePlaylistButton.Parent=psf
    Instance.new("UICorner",S.CreatePlaylistButton).CornerRadius=UDim.new(0,6)

    local playlistNameLabel=Instance.new("TextLabel")
    playlistNameLabel.Size=UDim2.new(0,92,0,30)
    playlistNameLabel.Position=UDim2.new(0,12,0,147)
    playlistNameLabel.BackgroundTransparency=1
    playlistNameLabel.Text="Playlist Name:"
    playlistNameLabel.TextColor3=Color3.fromRGB(225,225,235)
    playlistNameLabel.TextXAlignment=Enum.TextXAlignment.Left
    playlistNameLabel.Font=Enum.Font.GothamBold
    playlistNameLabel.TextSize=10
    playlistNameLabel.Parent=psf

    local createNameContainer, createNameTextBox=createScrollableTextBox(
        psf,
        UDim2.new(1,-116,0,30),
        UDim2.new(0,104,0,147),
        ""
    )
    createNameContainer.Visible=false
    S.CreatePlaylistNameBox=createNameTextBox

    S.CreatePlaylistConfirm=Instance.new("TextButton")
    S.CreatePlaylistConfirm.Size=UDim2.new(0,80,0,30)
    S.CreatePlaylistConfirm.Position=UDim2.new(1,-92,0,189)
    S.CreatePlaylistConfirm.BackgroundColor3=Color3.fromRGB(70,140,200)
    S.CreatePlaylistConfirm.BorderSizePixel=0
    S.CreatePlaylistConfirm.Text="CREATE"
    S.CreatePlaylistConfirm.TextColor3=Color3.fromRGB(255,255,255)
    S.CreatePlaylistConfirm.Font=Enum.Font.GothamBold
    S.CreatePlaylistConfirm.TextSize=10
    S.CreatePlaylistConfirm.Visible=false
    S.CreatePlaylistConfirm.Parent=psf
    Instance.new("UICorner",S.CreatePlaylistConfirm).CornerRadius=UDim.new(0,5)

    local dropLabel=Instance.new("TextLabel")
    dropLabel.Size=UDim2.new(1,-24,0,20)
    dropLabel.Position=UDim2.new(0,12,0,238)
    dropLabel.BackgroundTransparency=1
    dropLabel.Text="Choose Playlist"
    dropLabel.TextColor3=Color3.fromRGB(225,225,235)
    dropLabel.TextXAlignment=Enum.TextXAlignment.Left
    dropLabel.Font=Enum.Font.GothamBold
    dropLabel.TextSize=12
    dropLabel.Parent=psf

    S.PlaylistDropdownButton=Instance.new("TextButton")
    S.PlaylistDropdownButton.Size=UDim2.new(1,-24,0,34)
    S.PlaylistDropdownButton.Position=UDim2.new(0,12,0,263)
    S.PlaylistDropdownButton.BackgroundColor3=Color3.fromRGB(60,60,70)
    S.PlaylistDropdownButton.BorderSizePixel=0
    S.PlaylistDropdownButton.TextColor3=Color3.fromRGB(255,255,255)
    S.PlaylistDropdownButton.Font=Enum.Font.GothamBold
    S.PlaylistDropdownButton.TextSize=11
    S.PlaylistDropdownButton.TextXAlignment=Enum.TextXAlignment.Left
    S.PlaylistDropdownButton.Parent=psf
    Instance.new("UICorner",S.PlaylistDropdownButton).CornerRadius=UDim.new(0,6)

    S.PlaylistDropdownList=Instance.new("ScrollingFrame")
    S.PlaylistDropdownList.Size=UDim2.new(1,-24,0,100)
    S.PlaylistDropdownList.Position=UDim2.new(0,12,0,301)
    S.PlaylistDropdownList.ZIndex=20
    S.PlaylistDropdownList.BackgroundColor3=Color3.fromRGB(45,45,55)
    S.PlaylistDropdownList.BorderSizePixel=0
    S.PlaylistDropdownList.ScrollBarThickness=6
    S.PlaylistDropdownList.CanvasSize=UDim2.new(0,0,0,0)
    S.PlaylistDropdownList.Visible=false
    S.PlaylistDropdownList.Parent=psf
    Instance.new("UICorner",S.PlaylistDropdownList).CornerRadius=UDim.new(0,6)

    local deleteLabel=Instance.new("TextLabel")
    deleteLabel.Size=UDim2.new(0,110,0,20)
    deleteLabel.Position=UDim2.new(0,12,0,340)
    deleteLabel.BackgroundTransparency=1
    deleteLabel.Text="Delete Playlist"
    deleteLabel.TextColor3=Color3.fromRGB(225,225,235)
    deleteLabel.TextXAlignment=Enum.TextXAlignment.Left
    deleteLabel.Font=Enum.Font.GothamBold
    deleteLabel.TextSize=12
    deleteLabel.Parent=psf

    S.DeletePlaylistDropdownButton=Instance.new("TextButton")
    S.DeletePlaylistDropdownButton.Size=UDim2.new(1,-116,0,32)
    S.DeletePlaylistDropdownButton.Position=UDim2.new(0,104,0,334)
    S.DeletePlaylistDropdownButton.BackgroundColor3=Color3.fromRGB(60,60,70)
    S.DeletePlaylistDropdownButton.BorderSizePixel=0
    S.DeletePlaylistDropdownButton.TextColor3=Color3.fromRGB(255,255,255)
    S.DeletePlaylistDropdownButton.Font=Enum.Font.GothamBold
    S.DeletePlaylistDropdownButton.TextSize=10
    S.DeletePlaylistDropdownButton.TextXAlignment=Enum.TextXAlignment.Left
    S.DeletePlaylistDropdownButton.Parent=psf
    Instance.new("UICorner",S.DeletePlaylistDropdownButton).CornerRadius=UDim.new(0,6)

    S.DeletePlaylistList=Instance.new("ScrollingFrame")
    S.DeletePlaylistList.Size=UDim2.new(1,-116,0,90)
    S.DeletePlaylistList.Position=UDim2.new(0,104,0,368)
    S.DeletePlaylistList.BackgroundColor3=Color3.fromRGB(45,45,55)
    S.DeletePlaylistList.BorderSizePixel=0
    S.DeletePlaylistList.ScrollBarThickness=6
    S.DeletePlaylistList.CanvasSize=UDim2.new(0,0,0,0)
    S.DeletePlaylistList.Visible=false
    S.DeletePlaylistList.ZIndex=30
    S.DeletePlaylistList.Parent=psf
    Instance.new("UICorner",S.DeletePlaylistList).CornerRadius=UDim.new(0,6)

    S.DeletePlaylistButton=Instance.new("TextButton")
    S.DeletePlaylistButton.Size=UDim2.new(0,88,0,30)
    S.DeletePlaylistButton.Position=UDim2.new(1,-100,0,468)
    S.DeletePlaylistButton.BackgroundColor3=Color3.fromRGB(100,100,105)
    S.DeletePlaylistButton.BorderSizePixel=0
    S.DeletePlaylistButton.Text="DELETE"
    S.DeletePlaylistButton.TextColor3=Color3.fromRGB(255,255,255)
    S.DeletePlaylistButton.Font=Enum.Font.GothamBold
    S.DeletePlaylistButton.TextSize=10
    S.DeletePlaylistButton.Parent=psf
    Instance.new("UICorner",S.DeletePlaylistButton).CornerRadius=UDim.new(0,5)

    local savedHint=Instance.new("TextLabel")
    savedHint.Size=UDim2.new(1,-24,0,45)
    savedHint.Position=UDim2.new(0,12,0,505)
    savedHint.BackgroundTransparency=1
    savedHint.Text="Playlist settings are saved automatically."
    savedHint.TextColor3=Color3.fromRGB(130,190,150)
    savedHint.TextXAlignment=Enum.TextXAlignment.Left
    savedHint.TextYAlignment=Enum.TextYAlignment.Top
    savedHint.Font=Enum.Font.Gotham
    savedHint.TextSize=10
    savedHint.TextWrapped=true
    savedHint.Parent=psf

    local function updatePlaylistSettingsToggle()
        if not S.AllowPlaylistTabDraggingToggle then return end
        local theme=S.themes[S.currentTheme] or S.themes.Default
        S.AllowPlaylistTabDraggingToggle.BackgroundColor3=S.allowPlaylistTabDragging and theme.tabActive or theme.tabInactive
        S.AllowPlaylistTabDraggingToggle.Text=S.allowPlaylistTabDragging and "ON" or "OFF"
        S.AllowPlaylistTabDraggingToggle.TextColor3=theme.textColor
    end

    local function savePlaylistSettingsState()
        if type(S.customPlaylists)~="table" then S.customPlaylists={} end
        S.customPlaylists[S.selectedPlaylistName or "Default"]=S.userPlaylist or {}
        saveUserPlaylist()
        saveSettings()
    end

    local function refreshPlaylistDropdown()
        if not S.PlaylistDropdownList or not S.PlaylistDropdownButton then return end

        for _,child in ipairs(S.PlaylistDropdownList:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        for _,child in ipairs(S.DeletePlaylistList:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end

        local names={}
        if type(S.customPlaylists)=="table" then
            for name,_ in pairs(S.customPlaylists) do table.insert(names,tostring(name)) end
        end
        if not table.find(names,"Default") then table.insert(names,"Default") end
        table.sort(names,function(a,b)
            if a=="Default" then return true end
            if b=="Default" then return false end
            return string.lower(a)<string.lower(b)
        end)

        local y=0
        for _,name in ipairs(names) do
            local b=Instance.new("TextButton")
            b.Size=UDim2.new(1,-6,0,28)
            b.Position=UDim2.new(0,3,0,y)
            local theme=S.themes[S.currentTheme] or S.themes.Default
            b.BackgroundColor3=(name==S.selectedPlaylistName) and theme.tabActive or theme.inputBg
            b.BorderSizePixel=0
            b.Text=name
            b.TextColor3=theme.textColor
            b.Font=Enum.Font.Gotham
            b.TextSize=10
            b.TextXAlignment=Enum.TextXAlignment.Left
            b.ZIndex=21
            b.Parent=S.PlaylistDropdownList
            Instance.new("UICorner",b).CornerRadius=UDim.new(0,4)
            b.MouseButton1Click:Connect(function()
                S.selectedPlaylistName=name
                if type(S.customPlaylists[name])~="table" then S.customPlaylists[name]={} end
                S.userPlaylist=S.customPlaylists[name]
                S.PlaylistDropdownList.Visible=false
                S.PlaylistDropdownButton.Text="  "..name.."  ▼"
                savePlaylistSettingsState()
                if loadPlaylist then loadPlaylist() end
                if updatePlaylistDisplay then updatePlaylistDisplay() end
                showNotification("Playlist","✅ Switched to "..name,2)
                refreshPlaylistDropdown()
            end)

            local d=Instance.new("TextButton")
            d.Size=UDim2.new(1,-6,0,28)
            d.Position=UDim2.new(0,3,0,y)
            d.BackgroundColor3=theme.inputBg
            d.BorderSizePixel=0
            d.Text=name..(name=="Default" and "  (cannot delete)" or "")
            d.TextColor3=name=="Default" and theme.labelColor or theme.textColor
            d.Font=Enum.Font.Gotham
            d.TextSize=10
            d.TextXAlignment=Enum.TextXAlignment.Left
            d.ZIndex=31
            d.Parent=S.DeletePlaylistList
            Instance.new("UICorner",d).CornerRadius=UDim.new(0,4)
            d.MouseButton1Click:Connect(function()
                S.DeletePlaylistList.Visible=false
                S.deletePlaylistTarget=name
                S.DeletePlaylistDropdownButton.Text="  "..name.."  ▼"
                if name=="Default" then
                    S.DeletePlaylistButton.BackgroundColor3=Color3.fromRGB(100,100,105)
                    S.DeletePlaylistButton.Text="CANNOT DELETE"
                else
                    S.DeletePlaylistButton.BackgroundColor3=Color3.fromRGB(190,70,70)
                    S.DeletePlaylistButton.Text="DELETE"
                end
            end)
            y=y+31
        end

        S.PlaylistDropdownList.CanvasSize=UDim2.new(0,0,0,math.max(y,1))
        S.DeletePlaylistList.CanvasSize=UDim2.new(0,0,0,math.max(y,1))
        S.PlaylistDropdownButton.Text="  "..tostring(S.selectedPlaylistName or "Default").."  ▼"
        S.deletePlaylistTarget=S.deletePlaylistTarget or "Default"
        if S.deletePlaylistTarget=="Default" then
            S.DeletePlaylistDropdownButton.Text="  Default  ▼"
            S.DeletePlaylistButton.BackgroundColor3=Color3.fromRGB(100,100,105)
            S.DeletePlaylistButton.Text="CANNOT DELETE"
        end
    end
    S.AllowPlaylistTabDraggingToggle.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        S.allowPlaylistTabDragging=not S.allowPlaylistTabDragging
        updatePlaylistSettingsToggle()
        saveSettings()
    end)

    S.CreatePlaylistButton.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        local visible=not S.CreatePlaylistNameBox.Visible
        S.CreatePlaylistNameBox.Visible=visible
        createNameContainer.Visible=visible
        S.CreatePlaylistConfirm.Visible=visible
        if visible then
            S.CreatePlaylistNameBox.Text=""
            S.CreatePlaylistNameBox.PlaceholderText=""
            S.CreatePlaylistNameBox:CaptureFocus()
        end
    end)

    S.CreatePlaylistConfirm.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        local name=string.gsub(S.CreatePlaylistNameBox.Text,"^%s+","")
        name=string.gsub(name,"%s+$","")
        if name=="" then
            showNotification("Playlist","❌ Enter a playlist name.",2)
            return
        end
        if string.lower(name)=="default" then
            showNotification("Playlist","❌ Default already exists.",2)
            return
        end
        if type(S.customPlaylists[name])=="table" then
            showNotification("Playlist","❌ That playlist already exists.",2)
            return
        end
        S.customPlaylists[name]={}
        S.selectedPlaylistName=name
        S.userPlaylist=S.customPlaylists[name]
        S.CreatePlaylistNameBox.Text=""
        S.CreatePlaylistNameBox.Visible=false
        createNameContainer.Visible=false
        S.CreatePlaylistConfirm.Visible=false
        savePlaylistSettingsState()
        refreshPlaylistDropdown()
        if addBtn then addBtn.Text="➕ Add your music to "..tostring(S.selectedPlaylistName or "playlist") end
        if loadPlaylist then loadPlaylist() end
        if updatePlaylistDisplay then updatePlaylistDisplay() end
        showNotification("Playlist","✅ Created "..name,2)
    end)

    S.PlaylistDropdownButton.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        S.PlaylistDropdownList.Visible=not S.PlaylistDropdownList.Visible
        S.DeletePlaylistList.Visible=false
    end)

    S.DeletePlaylistDropdownButton.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        S.DeletePlaylistList.Visible=not S.DeletePlaylistList.Visible
        S.PlaylistDropdownList.Visible=false
    end)

    S.DeletePlaylistButton.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            return
        end
        local target=S.deletePlaylistTarget or "Default"
        if target=="Default" then
            showNotification("Playlist","❌ Default playlist cannot be deleted.",2)
            return
        end
        if type(S.customPlaylists[target])~="table" then
            showNotification("Playlist","❌ Playlist not found.",2)
            refreshPlaylistDropdown()
            return
        end

        S.customPlaylists[target]=nil
        if S.selectedPlaylistName==target then
            S.selectedPlaylistName="Default"
            S.userPlaylist=S.customPlaylists.Default or {}
        end
        S.deletePlaylistTarget="Default"
        S.DeletePlaylistList.Visible=false
        savePlaylistSettingsState()
        loadPlaylist()
        updatePlaylistDisplay()
        refreshPlaylistDropdown()
        if addBtn then addBtn.Text="➕ Add your music to "..tostring(S.selectedPlaylistName or "playlist") end
        showNotification("Playlist","✅ Deleted "..target,2)
    end)

    updatePlaylistSettingsToggle()
    refreshPlaylistDropdown()

    S.SearchTabBtn.MouseButton1Click:Connect(function()
        S.currentSearchTab="Search"; scf.Visible=true; pcf.Visible=false; psf.Visible=false; trf.Visible=false
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.SearchTabBtn.BackgroundColor3=t.tabActive; S.PlaylistTabBtn.BackgroundColor3=t.tabInactive; S.PlaylistSettingsTabBtn.BackgroundColor3=t.tabInactive; S.TimeRewardTabBtn.BackgroundColor3=t.tabInactive
    end)
    S.PlaylistTabBtn.MouseButton1Click:Connect(function()
        S.currentSearchTab="Playlist"; scf.Visible=false; pcf.Visible=true; psf.Visible=false; trf.Visible=false
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.PlaylistTabBtn.BackgroundColor3=t.tabActive; S.SearchTabBtn.BackgroundColor3=t.tabInactive; S.PlaylistSettingsTabBtn.BackgroundColor3=t.tabInactive; S.TimeRewardTabBtn.BackgroundColor3=t.tabInactive
        updatePlaylistDisplay()
    end)
    S.PlaylistSettingsTabBtn.MouseButton1Click:Connect(function()
        if not S.isKeyCorrect then
            showNotification("Playlist Settings","🔒 Enter the secret key first!",2)
            S.currentSearchTab="Playlist"
            scf.Visible=false
            pcf.Visible=true
            psf.Visible=false
            trf.Visible=false
            local t=S.themes[S.currentTheme] or S.themes["Default"]
            S.PlaylistTabBtn.BackgroundColor3=t.tabActive
            S.SearchTabBtn.BackgroundColor3=t.tabInactive
            S.PlaylistSettingsTabBtn.BackgroundColor3=t.tabInactive
            S.TimeRewardTabBtn.BackgroundColor3=t.tabInactive
            return
        end
        S.currentSearchTab="PlaylistSettings"; scf.Visible=false; pcf.Visible=false; psf.Visible=true; trf.Visible=false
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.PlaylistSettingsTabBtn.BackgroundColor3=t.tabActive; S.SearchTabBtn.BackgroundColor3=t.tabInactive; S.PlaylistTabBtn.BackgroundColor3=t.tabInactive; S.TimeRewardTabBtn.BackgroundColor3=t.tabInactive
        refreshPlaylistDropdown()
    end)
    S.TimeRewardTabBtn.Activated:Connect(function()
        S.currentSearchTab="TimeReward"; scf.Visible=false; pcf.Visible=false; psf.Visible=false; trf.Visible=true
        local t=S.themes[S.currentTheme] or S.themes["Default"]
        S.TimeRewardTabBtn.BackgroundColor3=t.tabActive; S.SearchTabBtn.BackgroundColor3=t.tabInactive; S.PlaylistTabBtn.BackgroundColor3=t.tabInactive; S.PlaylistSettingsTabBtn.BackgroundColor3=t.tabInactive
        updateTimeRewardPage()
    end)
    
    -- Mini GUI
    S.MiniScreenGui=Instance.new("ScreenGui"); S.MiniScreenGui.Name="MusicPlayerMiniGUI"; S.MiniScreenGui.ResetOnSpawn=false; S.MiniScreenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; S.MiniScreenGui.Parent=GUI_PARENT; S.MiniScreenGui.Enabled=false
    S.MiniFrame=Instance.new("Frame"); S.MiniFrame.Size=UDim2.new(0,360,0,80); S.MiniFrame.Position=UDim2.new(0.5,-180,0.1,0); S.MiniFrame.BackgroundColor3=Color3.fromRGB(40,40,40); S.MiniFrame.BorderSizePixel=0; S.MiniFrame.Active=true; S.MiniFrame.Draggable=true; S.MiniFrame.Parent=S.MiniScreenGui; Instance.new("UICorner",S.MiniFrame).CornerRadius=UDim.new(0,15)
    S.MiniOutlineFrame=Instance.new("Frame"); S.MiniOutlineFrame.Size=UDim2.new(1,6,1,6); S.MiniOutlineFrame.Position=UDim2.new(0,-3,0,-3); S.MiniOutlineFrame.BackgroundColor3=Color3.fromRGB(40,40,40); S.MiniOutlineFrame.BorderSizePixel=0; S.MiniOutlineFrame.ZIndex=0; S.MiniOutlineFrame.Parent=S.MiniFrame; Instance.new("UICorner",S.MiniOutlineFrame).CornerRadius=UDim.new(0,16)
    S.MiniUIStroke=Instance.new("UIStroke"); S.MiniUIStroke.Thickness=3; S.MiniUIStroke.Color=Color3.fromRGB(80,80,80); S.MiniUIStroke.Parent=S.MiniOutlineFrame
    spawn(function() local i=1; while S.MiniUIStroke and S.MiniUIStroke.Parent do local cl=(S.currentTheme=="Neon Light") and {Color3.fromRGB(0,220,255),Color3.fromRGB(165,105,255)} or ((S.currentTheme=="Astro") and {Color3.fromRGB(0,238,255),Color3.fromRGB(165,80,255),Color3.fromRGB(255,70,220),Color3.fromRGB(80,110,255)} or {Color3.fromRGB(255,50,50),Color3.fromRGB(255,150,50),Color3.fromRGB(255,255,50),Color3.fromRGB(50,255,50),Color3.fromRGB(50,150,255),Color3.fromRGB(150,50,255),Color3.fromRGB(255,50,255)}); if i>#cl then i=1 end; TweenService:Create(S.MiniUIStroke,TweenInfo.new(2),{Color=cl[i]}):Play(); i=i+1; wait(2) end end)
    S.MiniSongLabel=Instance.new("TextLabel"); S.MiniSongLabel.Size=UDim2.new(1,-65,0,22); S.MiniSongLabel.Position=UDim2.new(0,15,0,5); S.MiniSongLabel.BackgroundTransparency=1; S.MiniSongLabel.Text=""; S.MiniSongLabel.TextColor3=Color3.fromRGB(255,255,255); S.MiniSongLabel.TextXAlignment=Enum.TextXAlignment.Left; S.MiniSongLabel.Font=Enum.Font.GothamBold; S.MiniSongLabel.TextSize=14; S.MiniSongLabel.TextTruncate=Enum.TextTruncate.AtEnd; S.MiniSongLabel.Parent=S.MiniFrame
    S.MiniTimeLabel=Instance.new("TextLabel"); S.MiniTimeLabel.Size=UDim2.new(1,-60,0,16); S.MiniTimeLabel.Position=UDim2.new(0,15,0,27); S.MiniTimeLabel.BackgroundTransparency=1; S.MiniTimeLabel.Text="0:00 / 0:00"; S.MiniTimeLabel.TextColor3=Color3.fromRGB(200,200,200); S.MiniTimeLabel.TextXAlignment=Enum.TextXAlignment.Left; S.MiniTimeLabel.Font=Enum.Font.Gotham; S.MiniTimeLabel.TextSize=11; S.MiniTimeLabel.Parent=S.MiniFrame
    S.MiniTimeSliderBg=Instance.new("Frame"); S.MiniTimeSliderBg.Size=UDim2.new(1,-60,0,8); S.MiniTimeSliderBg.Position=UDim2.new(0,15,0,49); S.MiniTimeSliderBg.BackgroundColor3=Color3.fromRGB(60,60,60); S.MiniTimeSliderBg.BorderSizePixel=0; S.MiniTimeSliderBg.Active=true; S.MiniTimeSliderBg.Parent=S.MiniFrame; Instance.new("UICorner",S.MiniTimeSliderBg).CornerRadius=UDim.new(0,5)
    S.MiniTimeSlider=Instance.new("Frame"); S.MiniTimeSlider.Size=UDim2.new(0,0,1,0); S.MiniTimeSlider.BackgroundColor3=Color3.fromRGB(100,180,255); S.MiniTimeSlider.BorderSizePixel=0; S.MiniTimeSlider.Parent=S.MiniTimeSliderBg; Instance.new("UICorner",S.MiniTimeSlider).CornerRadius=UDim.new(0,5)
    setupRealTimeSlider(S.MiniTimeSliderBg,S.MiniTimeSlider,"isDraggingMiniTimeSlider")
    local mbf=Instance.new("Frame"); mbf.Name="MiniTransportControls"; mbf.Size=UDim2.new(0,130,0,32); mbf.Position=UDim2.new(0.5,-65,0,70); mbf.BackgroundTransparency=1; mbf.Visible=false; mbf.Parent=S.MiniFrame; S.MiniTransportControls=mbf
    S.MiniRewindImageButton=Instance.new("ImageButton"); S.MiniRewindImageButton.Size=UDim2.new(0,32,0,32); S.MiniRewindImageButton.Position=UDim2.new(0,0,0,0); S.MiniRewindImageButton.BackgroundTransparency=1; S.MiniRewindImageButton.BorderSizePixel=0; S.MiniRewindImageButton.Image="rbxassetid://122950454234379"; S.MiniRewindImageButton.Parent=mbf; Instance.new("UICorner",S.MiniRewindImageButton).CornerRadius=UDim.new(1,0)
    S.MiniPauseImageButton=Instance.new("ImageButton"); S.MiniPauseImageButton.Size=UDim2.new(0,32,0,32); S.MiniPauseImageButton.Position=UDim2.new(0,49,0,0); S.MiniPauseImageButton.BackgroundTransparency=1; S.MiniPauseImageButton.BorderSizePixel=0; S.MiniPauseImageButton.Image="rbxassetid://80704722265943"; S.MiniPauseImageButton.Parent=mbf; Instance.new("UICorner",S.MiniPauseImageButton).CornerRadius=UDim.new(1,0)
    S.MiniForwardImageButton=Instance.new("ImageButton"); S.MiniForwardImageButton.Size=UDim2.new(0,32,0,32); S.MiniForwardImageButton.Position=UDim2.new(0,98,0,0); S.MiniForwardImageButton.BackgroundTransparency=1; S.MiniForwardImageButton.BorderSizePixel=0; S.MiniForwardImageButton.Image="rbxassetid://102857578902137"; S.MiniForwardImageButton.Parent=mbf; Instance.new("UICorner",S.MiniForwardImageButton).CornerRadius=UDim.new(1,0)
    S.MiniShowButton=Instance.new("TextButton"); S.MiniShowButton.Size=UDim2.new(0,35,0,35); S.MiniShowButton.Position=UDim2.new(1,-42,0,8); S.MiniShowButton.BackgroundColor3=Color3.fromRGB(80,80,80); S.MiniShowButton.BorderSizePixel=0; S.MiniShowButton.Text="📂"; S.MiniShowButton.TextColor3=Color3.fromRGB(255,255,255); S.MiniShowButton.Font=Enum.Font.GothamBold; S.MiniShowButton.TextSize=18; S.MiniShowButton.Parent=S.MiniFrame; Instance.new("UICorner",S.MiniShowButton).CornerRadius=UDim.new(0,8)

    -- Swipe up on the mini-player to reveal centered -10 / pause / +10 controls.
    -- Swipe down to tuck them away and return to the compact 80px layout.
    S.MiniControlsExpanded=false
    local miniSwipeStart=nil
    local miniControlsActivityToken=0
    local setMiniControlsExpanded
    local function scheduleMiniControlsAutoClose()
        miniControlsActivityToken=miniControlsActivityToken+1
        local token=miniControlsActivityToken
        task.delay(5,function()
            if token==miniControlsActivityToken and S.MiniControlsExpanded then
                setMiniControlsExpanded(false)
            end
        end)
    end
    setMiniControlsExpanded=function(expanded)
        if S.MiniControlsExpanded==expanded then
            if expanded then scheduleMiniControlsAutoClose() end
            return
        end
        S.MiniControlsExpanded=expanded
        miniControlsActivityToken=miniControlsActivityToken+1
        if S.MiniTransportControls then
            S.MiniTransportControls.Visible=true
            S.MiniTransportControls.Position=UDim2.new(0.5,-65,0,70)
        end
        local targetHeight=expanded and 112 or 80
        TweenService:Create(S.MiniFrame,TweenInfo.new(0.22,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=UDim2.new(0,360,0,targetHeight)}):Play()
        if S.MiniTransportControls then
            TweenService:Create(S.MiniTransportControls,TweenInfo.new(0.22,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=UDim2.new(0.5,-65,0,70)}):Play()
            if not expanded then
                task.delay(0.23,function() if S.MiniTransportControls and not S.MiniControlsExpanded then S.MiniTransportControls.Visible=false end end)
            else
                scheduleMiniControlsAutoClose()
            end
        end
    end
    -- Any interaction with the three transport buttons restarts the idle timer.
    for _,control in ipairs({S.MiniRewindImageButton,S.MiniPauseImageButton,S.MiniForwardImageButton}) do
        control.InputBegan:Connect(function(input)
            if S.MiniControlsExpanded and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
                scheduleMiniControlsAutoClose()
            end
        end)
    end
    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
            local pos=input.Position
            local framePos=S.MiniFrame.AbsolutePosition
            local frameSize=S.MiniFrame.AbsoluteSize
            local inside=pos.X>=framePos.X and pos.X<=framePos.X+frameSize.X and pos.Y>=framePos.Y and pos.Y<=framePos.Y+frameSize.Y
            if inside then miniSwipeStart=pos.Y end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if miniSwipeStart and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
            local delta=input.Position.Y-miniSwipeStart
            miniSwipeStart=nil
            if delta < -24 then setMiniControlsExpanded(true)
            elseif delta > 24 then setMiniControlsExpanded(false)
            elseif S.MiniControlsExpanded then scheduleMiniControlsAutoClose() end
        end
    end)
    
    -- ========== REGISTER ELEMENTS FOR TRANSLATION ==========
    registerForTranslation(ul, "GitHub MP3 URL:")
    registerForTranslation(S.PlayButton, "▶ PLAY")
    registerForTranslation(S.PauseButton, "⏸ PAUSE")
    registerForTranslation(S.StopButton, "⏹ STOP")
    registerForTranslation(S.HistoryButton, "→ HISTORY")
    registerForTranslation(S.MuteToggle, "🔇 MUTE GAME")
    registerForTranslation(S.VolumeLabel, "Volume: 1.00")
    registerForTranslation(S.SpeedLabel, "Speed: 1.00x")
    registerForTranslation(S.StatusLabel, "Ready to play music")
    registerForTranslation(settingsTabBtn, "⚙ Settings")
    registerForTranslation(playingTabBtn, "🎵 Playing")
    registerForTranslation(SaveThemeLabel, "Save Theme:")
    registerForTranslation(RememberKeyLabel, "Remember Key:")
    registerForTranslation(SavePlaylistLabel, "Save Playlist:")
    registerForTranslation(SliderColorLabel, "Slider Color:")
    registerForTranslation(MiniPlayLabel, "Mini Play Mode:")
    registerForTranslation(ExtraMiniLabel, "Extra Mini Mode:")
    registerForTranslation(KeybindLabel, "Keybinds:")
    registerForTranslation(AutoTranslateLabel, "Auto Translate:")
    registerForTranslation(AutoExecuteLabel, "Auto Execute:")
    registerForTranslation(S.InfoHowTab, "📖 HOW TO USE")
    registerForTranslation(S.InfoDataTab, "📊 DATA")
    registerForTranslation(S.InfoUpdTab, "📝 UPD-LOG")
    registerForTranslation(S.SearchTabBtn, "🔍 Search")
    registerForTranslation(S.TimeRewardTabBtn, "⏱ Time Reward")
    registerForTranslation(S.PlaylistTabBtn, "📋 Playlist")
    registerForTranslation(S.PlaylistSettingsTabBtn, "⚙ Playlist Settings")
    registerForTranslation(dragLabel, "Allow Playlist Tab Dragging")
    registerForTranslation(S.CreatePlaylistButton, "Create Your Own Playlist")
    registerForTranslation(dropLabel, "Choose Playlist")
    registerForTranslation(playlistNameLabel, "Playlist Name:")
    registerForTranslation(deleteLabel, "Delete Playlist")
    registerForTranslation(S.DeletePlaylistButton, "DELETE")
    registerForTranslation(S.BackButton, "← BACK")
    registerForTranslation(si, "Enter song name or full GitHub raw URL")
    registerForTranslation(S.NoHistoryLabel, "No download history yet")
    registerForTranslation(S.LoopToggle, "🔁 LOOP: ON")
    
    local function applySpeedFromTextBox() local t=string.gsub(string.gsub(S.SpeedTextBox.Text,"x",""),"X",""); local s=tonumber(t); if s then updateSpeed(math.clamp(s,0,100)) else S.SpeedTextBox.Text=string.format("%.2f",S.currentSpeed).."x" end end
    local function applyVolumeFromText() if not S.VolumeTextBox then return end; local t=string.gsub(S.VolumeTextBox.Text,"%s",""); local v=tonumber(t); if v then local clampedV=math.clamp(v,0,100); S.currentVolume=clampedV; if S.currentSound then S.currentSound.Volume=S.currentVolume end; S.VolumeLabel.Text="Volume: "..string.format("%.2f",S.currentVolume); S.VolumeTextBox.Text=string.format("%.2f",S.currentVolume); savePlaybackState() else S.VolumeTextBox.Text=string.format("%.2f",S.currentVolume) end end
    local function toggleMiniPlayMode() S.miniPlayMode=not S.miniPlayMode; updateMiniPlayToggle(); if S.miniPlayMode then if S.extraMiniPlayMode then toggleExtraMiniMode() end; if S.ScreenGui then S.ScreenGui.Enabled=false end; if S.MiniScreenGui then S.MiniScreenGui.Enabled=true end else if S.ScreenGui then S.ScreenGui.Enabled=true end; if S.MiniScreenGui then S.MiniScreenGui.Enabled=false end end; savePlaybackState() end
    
    local function searchMusic(st)
        if not S.SearchScrollFrame then return end
        for _,c in pairs(S.SearchScrollFrame:GetChildren()) do if c.Name=="SearchResultItem" then c:Destroy() end end
        if st=="" then if S.SearchNoResultsLabel then S.SearchNoResultsLabel.Visible=true; S.SearchNoResultsLabel.Text="Enter a search term or URL" end; S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,0); return end
        S.SearchNoResultsLabel.Visible=false; local isFU=string.find(st,"http") and string.find(st,".mp3")
        if isFU then local s,r=pcall(function() return game:HttpGet(st) end)
            if s and r and #r>0 then local fn="audio.mp3"; local pts=string.split(st,"/"); if #pts>0 and string.find(pts[#pts],".mp3") then fn=string.gsub(string.gsub(pts[#pts],"%%20"," "),"%%25","%%") end
                local it=Instance.new("Frame"); it.Name="SearchResultItem"; it.Size=UDim2.new(1,-10,0,50); it.Position=UDim2.new(0,5,0,0); it.BackgroundColor3=Color3.fromRGB(50,50,60); it.BorderSizePixel=0; it.Parent=S.SearchScrollFrame; Instance.new("UICorner",it).CornerRadius=UDim.new(0,4)
                local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,-70,0,20); lb.Position=UDim2.new(0,5,0,5); lb.BackgroundTransparency=1; lb.Text=fn; lb.TextColor3=Color3.fromRGB(255,255,255); lb.Font=Enum.Font.GothamBold; lb.TextSize=12; lb.Parent=it
                local pb=Instance.new("TextButton"); pb.Size=UDim2.new(0,60,0,30); pb.Position=UDim2.new(1,-65,0,10); pb.BackgroundColor3=Color3.fromRGB(70,150,70); pb.BorderSizePixel=0; pb.Text="PLAY"; pb.TextColor3=Color3.fromRGB(255,255,255); pb.Font=Enum.Font.GothamBold; pb.TextSize=10; pb.Parent=it; Instance.new("UICorner",pb).CornerRadius=UDim.new(0,4)
                pb.MouseButton1Click:Connect(function() if S.isSearchOpen then toggleSearchPanel() end; playMusicFromUrl(st,fn) end); S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,60)
            else S.SearchNoResultsLabel.Visible=true; S.SearchNoResultsLabel.Text="❌ URL not found"; S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,0) end
        else local fd={}; pcall(function() local bu="https://github.com/Bro-broa3/PrimeMusic/raw/main/"; local tr={string.gsub(st," ","%%20")..".mp3",string.gsub(string.lower(st)," ","%%20")..".mp3",string.gsub(st," ","")..".mp3",string.gsub(string.lower(st)," ","_")..".mp3",string.gsub(string.lower(st)," ","-")..".mp3",string.lower(string.gsub(st," ",""))..".mp3"}; for _,fn in ipairs(tr) do pcall(function() local rp=game:HttpGet(bu..fn); if rp and #rp>1000 then table.insert(fd,{url=bu..fn,fileName=string.gsub(fn,"%%20"," ")}) end end) end end)
            if #fd>0 then local th=0; for _,rs in ipairs(fd) do local it=Instance.new("Frame"); it.Name="SearchResultItem"; it.Size=UDim2.new(1,-10,0,50); it.Position=UDim2.new(0,5,0,th); it.BackgroundColor3=Color3.fromRGB(50,50,60); it.BorderSizePixel=0; it.Parent=S.SearchScrollFrame; Instance.new("UICorner",it).CornerRadius=UDim.new(0,4)
                local lb=Instance.new("TextLabel"); lb.Size=UDim2.new(1,-70,0,20); lb.Position=UDim2.new(0,5,0,5); lb.BackgroundTransparency=1; lb.Text=rs.fileName; lb.TextColor3=Color3.fromRGB(255,255,255); lb.Font=Enum.Font.GothamBold; lb.TextSize=12; lb.Parent=it
                local pb=Instance.new("TextButton"); pb.Size=UDim2.new(0,60,0,30); pb.Position=UDim2.new(1,-65,0,10); pb.BackgroundColor3=Color3.fromRGB(70,150,70); pb.BorderSizePixel=0; pb.Text="PLAY"; pb.TextColor3=Color3.fromRGB(255,255,255); pb.Font=Enum.Font.GothamBold; pb.TextSize=10; pb.Parent=it; Instance.new("UICorner",pb).CornerRadius=UDim.new(0,4)
                local ru,rf=rs.url,rs.fileName; pb.MouseButton1Click:Connect(function() if S.isSearchOpen then toggleSearchPanel() end; playMusicFromUrl(ru,rf) end); th=th+55 end
                S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,th)
            else S.SearchNoResultsLabel.Visible=true; S.SearchNoResultsLabel.Text="❌ No results found"; S.SearchScrollFrame.CanvasSize=UDim2.new(0,0,0,0) end
        end
    end
    
    -- Connect events
    S.LoopToggle.MouseButton1Click:Connect(function() S.mainLoopOn=(S.loopState ~= 1); applyLoopState() end)
    S.SpeedTextBox.FocusLost:Connect(function(ep) applySpeedFromTextBox() end)
    S.SpeedUpButton.MouseButton1Click:Connect(function() updateSpeed(math.min(S.currentSpeed+0.25,100)) end)
    S.SpeedDownButton.MouseButton1Click:Connect(function() updateSpeed(math.max(S.currentSpeed-0.25,0)) end)
    S.VolumeTextBox.FocusLost:Connect(function(ep) applyVolumeFromText() end)
    S.VolumeUpButton.MouseButton1Click:Connect(function() updateVolume(math.min(S.currentVolume+0.5,100)) end)
    S.VolumeDownButton.MouseButton1Click:Connect(function() updateVolume(math.max(S.currentVolume-0.5,0)) end)
    local function closeMainPlayer()
        if S._closingPlayer then return end
        S._closingPlayer=true
        -- X means a real close: cancel any already-queued teleport launch once,
        -- without changing the user's saved Auto Execute preference.
        local latestGeneration=math.max(
            autoExecCancelGeneration,
            tonumber(sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]) or 0
        )
        pcall(function()
            if type(readfile)=="function" and type(isfile)=="function" and isfile(AUTOEXEC_CANCEL_FILE) then
                latestGeneration=math.max(latestGeneration,tonumber(readfile(AUTOEXEC_CANCEL_FILE)) or 0)
            end
        end)
        autoExecCancelGeneration=latestGeneration+1
        sharedExecutionEnv[AUTOEXEC_CANCEL_GENERATION_KEY]=autoExecCancelGeneration
        pcall(function() if type(writefile)=="function" then writefile(AUTOEXEC_CANCEL_FILE,tostring(autoExecCancelGeneration)) end end)
        -- Also invalidate callbacks queued by older player versions.
        sharedExecutionEnv.__BRO_MP3_PLAYER_CANCEL_QUEUED_ONCE=true
        -- X cancels only the already-queued launch for the next teleport.
        -- Keep the saved Auto Execute toggle ON so a fresh manual script load
        -- restores the normal preference and can queue future teleports again.
        pcall(function() if S.playlistCheckConnection then S.playlistCheckConnection:Disconnect(); S.playlistCheckConnection=nil end end)
        pcall(stopMusic)
        pcall(function() for _,container in ipairs({workspace,SoundService}) do for _,obj in ipairs(container:GetDescendants()) do if obj:IsA("Sound") and obj.Name=="MusicPlayerSound" then obj:Stop(); obj:Destroy() end end end end)
        pcall(function() if S.ScreenGui then S.ScreenGui:Destroy() end end)
        pcall(function() if S.MiniScreenGui then S.MiniScreenGui:Destroy() end end)
        pcall(function() if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui:Destroy() end end)
        pcall(function() if S.YouTubeArtworkTapConnection then S.YouTubeArtworkTapConnection:Disconnect(); S.YouTubeArtworkTapConnection=nil end end)
        pcall(function() if S.YouTubeScreenGui then S.YouTubeScreenGui:Destroy() end end)
        pcall(function() if S.hideButton then S.hideButton:Destroy() end end)
        pcall(function() if S.showButton and S.showButton.Parent then S.showButton.Parent:Destroy() end end)
        pcall(function() local oldShow=GUI_PARENT:FindFirstChild("MusicPlayerShowGui"); if oldShow then oldShow:Destroy() end end)
        pcall(function() if notificationGui then notificationGui:Destroy(); notificationGui=nil end end)
        pcall(function() if S.autoHideConnection then S.autoHideConnection:Disconnect(); S.autoHideConnection=nil end end)
        pcall(function() if sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION then sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION:Disconnect(); sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION=nil end end)
    end
    CloseButton.Activated:Connect(closeMainPlayer)
    local function setMainMinimized(minimized)
        S.isMinimized=minimized
        if minimized then
            if S.isSettingsOpen then S.SettingsPanel.Visible=false; S.isSettingsOpen=false end
            if S.isInfoOpen then S.InfoPanel.Visible=false; S.isInfoOpen=false end
            if S.isSearchOpen then S.SearchPanel.Visible=false; S.isSearchOpen=false end
            if S.isHistoryOpen then S.HistoryPanel.Visible=false; S.isHistoryOpen=false end
            S.ContentFrame.Visible=false; S.MinimizedBar.Visible=true; S.OutlineFrame.Visible=true
            S.MainFrame.Size=UDim2.new(0,400,0,87)
            MinimizeButton.Text="-"
        else
            S.MinimizedBar.Visible=false; S.ContentFrame.Visible=true; S.OutlineFrame.Visible=true
            S.MainFrame.Size=UDim2.new(0,400,0,345)
            MinimizeButton.Text="-"
        end
    end
    MinimizeButton.MouseButton1Click:Connect(function() setMainMinimized(not S.isMinimized) end)
    S.MinimizedExpandButton.MouseButton1Click:Connect(function() setMainMinimized(false) end)
    S.MinimizedPauseButton.MouseButton1Click:Connect(function() if S.currentSound then togglePause() end end)
    S.SettingsButton.MouseButton1Click:Connect(function() toggleSettingsPanel() end)
    S.InfoButton.MouseButton1Click:Connect(function() toggleInfoPanel() end)
    S.SearchButton.MouseButton1Click:Connect(function() toggleSearchPanel() end)
    spb.MouseButton1Click:Connect(function() searchMusic(S.SearchTextBox.Text) end)
    S.SearchTextBox.FocusLost:Connect(function(ep) if ep then searchMusic(S.SearchTextBox.Text) end end)
    S.HistoryButton.MouseButton1Click:Connect(function() toggleHistoryPanel() end)
    
    S.MuteToggle.MouseButton1Click:Connect(function()
        local nextMuted = not S.isGameMuted
        local ok, err = pcall(function() setGameMuted(nextMuted) end)
        if not ok then
            warn("[MusicPlayer] Game mute toggle error: " .. tostring(err))
            S.isGameMuted = not nextMuted
            pcall(function() sharedExecutionEnv.__BRO_MP3_GAME_MUTED = S.isGameMuted end)
        end
    end)
    -- Restore the saved mute state only after the replacement button exists.
    if S.isGameMuted then
        task.defer(function()
            if isCurrentExecution() and S.MuteToggle and S.MuteToggle.Parent then
                pcall(function() setGameMuted(true) end)
            end
        end)
    end
    
    S.PlayButton.MouseButton1Click:Connect(function() local url=S.UrlTextBox.Text; if url=="" then updateTranslatableText(S.StatusLabel, "❌ Error: Please enter URL"); return end; if string.sub(string.lower(url),-4)~=".mp3" then updateTranslatableText(S.StatusLabel, "❌ Error: URL must end with .mp3"); return end; local fn="audio.mp3"; local pts=string.split(url,"/"); if #pts>0 and string.find(pts[#pts],".mp3") then fn=string.gsub(string.gsub(pts[#pts],"%%20"," "),"%%25","%%") end; playMusicFromUrl(url,fn) end)
    S.PauseButton.MouseButton1Click:Connect(function() if not S.currentSound then return end; togglePause() end)
    S.StopButton.MouseButton1Click:Connect(function() stopMusic(); updateTranslatableText(S.StatusLabel, "⏹ Music Stopped"); updateTimeDisplay() end)
    S.MiniPlayToggle.MouseButton1Click:Connect(toggleMiniPlayMode)
    S.YouTubeModeToggle.Activated:Connect(toggleYouTubeMode)
    S.MiniShowButton.MouseButton1Click:Connect(function() toggleMiniPlayMode() end)
    S.MiniRewindImageButton.MouseButton1Click:Connect(function() seekMusicBySeconds(-10) end)
    S.MiniPauseImageButton.MouseButton1Click:Connect(function() if not S.currentSound then return end; togglePause() end)
    S.MiniForwardImageButton.MouseButton1Click:Connect(function() seekMusicBySeconds(10) end)
    
    createHideShowButtons()
    -- Optional auto-hide: hide when at least 35% of the main window area is outside the viewport.
    if S.autoHideConnection then pcall(function() S.autoHideConnection:Disconnect() end) end
    S.autoHideConnection=RunService.Heartbeat:Connect(function()
        if not isCurrentExecution() or not S.autoHideOffscreenEnabled then return end
        if S.autoHideSuppressUntil and os.clock() < S.autoHideSuppressUntil then return end
        if not S.ScreenGui or not S.ScreenGui.Enabled or not S.MainFrame or not S.MainFrame.Parent then return end
        if S.showButton and S.showButton.Visible then return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        local pos=S.MainFrame.AbsolutePosition
        local size=S.MainFrame.AbsoluteSize
        if size.X<=0 or size.Y<=0 then return end
        local viewport=camera.ViewportSize
        local left=math.max(0,pos.X)
        local top=math.max(0,pos.Y)
        local right=math.min(viewport.X,pos.X+size.X)
        local bottom=math.min(viewport.Y,pos.Y+size.Y)
        local visibleArea=math.max(0,right-left)*math.max(0,bottom-top)
        local totalArea=size.X*size.Y
        local outsideRatio=1-(visibleArea/totalArea)
        if outsideRatio>=0.35 then
            hideAllGuis()
            showNotification("Auto Hide","Main player moved mostly offscreen. Tap SHOW to bring it back.",3)
        end
    end)
    sharedExecutionEnv.__BRO_MP3_AUTOHIDE_CONNECTION=S.autoHideConnection
    spawn(function() animateTextboxPlaceholder(S.SearchTextBox, {"search by name or paste URL","type a song name to find...","paste GitHub raw URL here...","find your favorite music...","enter URL ending with .mp3..."}) end)
    spawn(function() animateTextboxPlaceholder(S.SecretKeyTextBox, {"enter a secret key","unlock the playlist...","type the key to access..."}) end)
    
    registerStaticGuiText(S.ScreenGui)
    if S.SpeedTextBox then S.SpeedTextBox.PlaceholderText = "" end
    if S.VolumeTextBox then S.VolumeTextBox.PlaceholderText = "" end
    applyTranslations()
    if S._firstTranslationCacheBuild then
        -- First-run translation JSON creation is a one-time setup pass; leave
        -- Auto Translate OFF afterwards as requested.
        S.autoTranslateEnabled=false
        S._firstTranslationCacheBuild=false
        saveSettings()
        applyTranslations()
    end
    updateAutoTranslateToggle()
    updateAutoExecuteToggle()
    
    print("[MusicPlayer] Main GUI created!")
end

-- ========== INIT ==========
S.translatableElements = S.translatableElements or {}
S.translationCache = S.translationCache or {}
S.soundEffectPresets = S.soundEffectPresets or {}
S.musicStats = S.musicStats or {}
S.dataRefreshInterval = tonumber(S.dataRefreshInterval) or 15
S.currentVolume = tonumber(S.currentVolume) or 1
S.currentSpeed = tonumber(S.currentSpeed) or 1
S.isKeyCorrect = S.isKeyCorrect == true
S.savePlaylistEnabled = S.savePlaylistEnabled == true

print("[MusicPlayer] Clean runtime build starting...")
print("[MusicPlayer] Starting...")

local function runInitStep(name, fn)
    local ok, err=xpcall(fn,function(e)
        return tostring(e).."\n"..debug.traceback()
    end)
    if ok then
        print("[MusicPlayer] "..name.." OK")
    else
        warn("[MusicPlayer] "..name.." FAILED")
        warn(err)
        writeMusicPlayerDebug("Initialization step '"..tostring(name).."' failed: "..tostring(err),"ERROR")
        print("[MusicPlayer] "..name.." FAILED: "..tostring(err))
    end
    return ok
end

-- ========== FIRST-RUN WELCOME SCREEN ==========
showFirstRunWelcome = function()
    local alreadySeen = false
    pcall(function()
        if type(isfile) == "function" and type(readfile) == "function" and isfile(WELCOME_SEEN_FILE) then
            alreadySeen = tostring(readfile(WELCOME_SEEN_FILE) or "") == "seen"
        end
    end)
    if alreadySeen or sharedExecutionEnv.__BRO_MP3_WELCOME_SEEN == true then
        return false
    end
    if not S.ScreenGui or not S.ScreenGui.Parent then return false end

    -- Keep every player layout hidden until the user confirms the welcome screen.
    for _, gui in ipairs({S.ScreenGui, S.MiniScreenGui, S.ExtraMiniScreenGui, S.YouTubeScreenGui}) do
        if gui and gui.Parent then gui.Enabled = false end
    end
    S.isGuiHidden = false
    S.firstRunWelcomePending = true
    S.firstRunWelcomeCompleted = false
    S.youtubeModeEnabled = false
    S.extraMiniPlayMode = false
    S.miniPlayMode = false

    local welcomeGui = Instance.new("ScreenGui")
    welcomeGui.Name = "MusicPlayerWelcomeGui"
    welcomeGui.ResetOnSpawn = false
    welcomeGui.IgnoreGuiInset = true
    welcomeGui.DisplayOrder = 100001
    welcomeGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    welcomeGui.Parent = GUI_PARENT

    local backdrop = Instance.new("Frame")
    backdrop.Name = "GlassBackdrop"
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
    backdrop.BackgroundTransparency = 0.5
    backdrop.BorderSizePixel = 0
    backdrop.Parent = welcomeGui
    addBlueCornerGlows(backdrop, 1)

    local card = Instance.new("Frame")
    card.Name = "WelcomeGlassCard"
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.new(0, 360, 0, 190)
    card.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
    card.BackgroundTransparency = 0.5
    card.BorderSizePixel = 0
    card.ZIndex = 5
    card.Parent = backdrop
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)
    local welcomeOutline = Instance.new("UIStroke")
    welcomeOutline.Thickness = 3
    welcomeOutline.Color = Color3.fromRGB(80, 80, 80)
    welcomeOutline.Parent = card
    task.spawn(function()
        local i = 1
        while welcomeOutline and welcomeOutline.Parent do
            local colors = (S.currentTheme == "Neon Light")
                and {Color3.fromRGB(0,220,255), Color3.fromRGB(165,105,255)}
                or ((S.currentTheme == "Astro")
                    and {Color3.fromRGB(0,238,255), Color3.fromRGB(165,80,255), Color3.fromRGB(255,70,220), Color3.fromRGB(80,110,255)}
                    or {Color3.fromRGB(255,50,50), Color3.fromRGB(255,150,50), Color3.fromRGB(255,255,50), Color3.fromRGB(50,255,50), Color3.fromRGB(50,150,255), Color3.fromRGB(150,50,255), Color3.fromRGB(255,50,255)})
            if i > #colors then i = 1 end
            TweenService:Create(welcomeOutline, TweenInfo.new(2), {Color = colors[i]}):Play()
            i = i + 1
            task.wait(2)
        end
    end)
    local cardGradient = Instance.new("UIGradient")
    cardGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 105, 255)),
        ColorSequenceKeypoint.new(0.48, Color3.fromRGB(35, 155, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(105, 190, 255)),
    })
    cardGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.18),
        NumberSequenceKeypoint.new(0.5, 0.34),
        NumberSequenceKeypoint.new(1, 0.18),
    })
    cardGradient.Rotation = 25
    cardGradient.Parent = card

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 18, 0, 35)
    title.Size = UDim2.new(1, -36, 0, 62)
    title.Font = Enum.Font.GothamBold
    title.Text = ""
    title.TextWrapped = true
    title.TextColor3 = Color3.fromRGB(248, 252, 255)
    title.TextSize = 19
    title.TextXAlignment = Enum.TextXAlignment.Center
    title.ZIndex = 6
    title.Parent = card

    local welcomeButton = Instance.new("TextButton")
    welcomeButton.Name = "WelcomeUseButton"
    welcomeButton.AnchorPoint = Vector2.new(0.5, 0)
    welcomeButton.Position = UDim2.new(0.5, 0, 0, 112)
    welcomeButton.Size = UDim2.new(1, -52, 0, 46)
    welcomeButton.BackgroundColor3 = Color3.fromRGB(170, 170, 170)
    welcomeButton.BorderSizePixel = 0
    welcomeButton.AutoButtonColor = true
    welcomeButton.Font = Enum.Font.GothamBold
    welcomeButton.Text = ""
    welcomeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    welcomeButton.TextSize = 15
    welcomeButton.ZIndex = 6
    welcomeButton.Parent = card
    Instance.new("UICorner", welcomeButton).CornerRadius = UDim.new(0, 12)
    local buttonGradient = Instance.new("UIGradient")
    buttonGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 105, 255)),
        ColorSequenceKeypoint.new(0.48, Color3.fromRGB(35, 155, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(105, 190, 255))
    })
    buttonGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(0.5, 0.24),
        NumberSequenceKeypoint.new(1, 0.12)
    })
    buttonGradient.Rotation = 0
    buttonGradient.Parent = welcomeButton

    -- Print each line once, character by character; no other welcome labels.
    local titleText = "Welcome to use GitHub MP3 Player"
    local buttonText = "Start Now!"
    local welcomeReady = false
    task.spawn(function()
        for i = 1, #titleText do
            if not title.Parent then return end
            title.Text = string.sub(titleText, 1, i)
            task.wait(0.035)
        end
        for i = 1, #buttonText do
            if not welcomeButton.Parent then return end
            welcomeButton.Text = string.sub(buttonText, 1, i)
            task.wait(0.055)
        end
        welcomeReady = true
    end)

    welcomeButton.MouseButton1Click:Connect(function()
        if not welcomeReady then return end
        pcall(function()
            if type(writefile) == "function" then writefile(WELCOME_SEEN_FILE, "seen") end
        end)
        sharedExecutionEnv.__BRO_MP3_WELCOME_SEEN = true
        if welcomeGui and welcomeGui.Parent then welcomeGui:Destroy() end
        if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled = false end
        if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
        if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
        S.firstRunWelcomePending = false
        S.firstRunWelcomeCompleted = true
        S.youtubeModeEnabled = false
        S.extraMiniPlayMode = false
        S.miniPlayMode = false
        S.isGuiHidden = false
        if S.showButton then S.showButton.Visible = false end
        if S.hideButton then S.hideButton.Visible = true end
        if S.ScreenGui and S.ScreenGui.Parent then S.ScreenGui.Enabled = true end
        if updateExtraMiniToggle then pcall(updateExtraMiniToggle) end
        if updateMiniPlayToggle then pcall(updateMiniPlayToggle) end
        pcall(savePlaybackState)
    end)
    return true
end

runInitStep("load settings/data",function()
    setLoadingStatus("Loading settings and translation cache...", 0.38)
    S._firstTranslationCacheBuild = not (isfile and isfile(TRANSLATION_CACHE_FILE))
    loadSettings()
    S.imageCache=loadImageCache()
    S.musicCache=loadCache()
    S.downloadHistory=loadHistory()
    S.userLanguage=detectUserLanguage()
    loadMusicStats()
end)

local guiOK=runInitStep("create main GUI",function()
    setLoadingStatus("Building player interface...", 0.62)
    if not isCurrentExecution() then error("This execution was superseded by a newer launch") end
    createMainGUI()
    setLoadingStatus("Building interface and applying saved translations...", 0.82)
end)

if guiOK then
    runInitStep("create extra GUI/setup",function()
        createExtraMiniGUI()
        -- Build YouTube Mode on startup as a disabled ScreenGui so its controls
        -- (including PreviousTrackButton) always exist after script execution.
        if not S.YouTubeScreenGui or not S.YouTubeScreenGui.Parent then
            createYouTubeModeGUI()
        end
        applyLoopState()
        updateExtraLoopButton()
        updateExtraMiniToggle()
        applyTheme(S.currentTheme)
        updateSaveThemeToggle()
        updateRememberKeyToggle()
        updateMiniPlayToggle()
        updateKeybindToggle()
        updateSavePlaylistToggle()
        setupKeybind()
        updateSliderColors()
        updateSliderColorToggle()
        updateVolumeDisplayOnly()
        updateSpeed(S.currentSpeed)
        updateTimeDisplay()
        updateDataPanel()

        -- Restore the last visible player layout as well as playback.
        local savedGuiMode = previousGuiMode or (previousPlaybackState and previousPlaybackState.guiMode) or "main"
        if savedGuiMode == "floatingBar" then savedGuiMode = "main" end
        if savedGuiMode == "hidden" then
            S.hiddenReturnMode = (previousPlaybackState and previousPlaybackState.hiddenReturnMode) or previousHiddenReturnMode or "main"
            S.isGuiHidden = true
            if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
                if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
            if S.ScreenGui then S.ScreenGui.Enabled = false end
            if S.hideButton then S.hideButton.Visible = false end
            if S.showButton then S.showButton.Visible = true end
        elseif savedGuiMode == "youtube" then
            S.youtubeModeEnabled = true; S.extraMiniPlayMode = false; S.miniPlayMode = false
            if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
            if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
            if S.ScreenGui then S.ScreenGui.Enabled = false end
            if not S.YouTubeScreenGui or not S.YouTubeScreenGui.Parent then createYouTubeModeGUI() end
            if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled = true end
            -- Auto-execute restore should reopen YouTube Mode with its transport
            -- controls visible, rather than leaving every button in its hidden
            -- startup state (including PreviousTrackButton).
            S.YouTubeControlsVisible = true
            if S.PreviousTrackButton and S.PreviousTrackButton.Parent then
                S.PreviousTrackButton.Visible=true
                S.PreviousTrackButton.Active=true
                S.PreviousTrackButton.ImageTransparency=0
                S.PreviousTrackButton.ZIndex=12
            end
            for _,button in ipairs(S.YouTubeControls or {}) do
                if button and button.Parent then
                    button.Visible = true
                    button.Active = true
                    button.Selectable = true
                    button.ImageTransparency = 0
                    button.BackgroundTransparency = 0.15
                end
            end
            if S.YouTubeModeToggle then S.YouTubeModeToggle.Text="ON"; S.YouTubeModeToggle.BackgroundColor3=Color3.fromRGB(80,180,80) end
        elseif savedGuiMode == "extraMini" then
            S.extraMiniPlayMode = true; S.miniPlayMode = false; S.youtubeModeEnabled = false
            if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = true end
            if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
            if S.ScreenGui then S.ScreenGui.Enabled = false end
            if S.currentSongName ~= "" and S.ExtraSongLabel then S.ExtraSongLabel.Text = S.currentSongName; startAutoScroll(S.ExtraSongLabel) end
            updateExtraMiniToggle()
        elseif savedGuiMode == "mini" then
            S.youtubeModeEnabled = false; S.extraMiniPlayMode = false; S.miniPlayMode = true
            if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
            if S.MiniScreenGui then S.MiniScreenGui.Enabled = true end
            if S.ScreenGui then S.ScreenGui.Enabled = false end
            updateMiniPlayToggle()
        else
            S.youtubeModeEnabled = false; S.extraMiniPlayMode = false; S.miniPlayMode = false
            if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled = false end
            if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
            if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
            if S.ScreenGui then S.ScreenGui.Enabled = true end
            updateExtraMiniToggle(); updateMiniPlayToggle()
        end
        -- Commit the selected layout explicitly before the first new-run save.
        if S.YouTubeScreenGui and S.YouTubeScreenGui.Enabled then
            S.youtubeModeEnabled = true; S.extraMiniPlayMode = false; S.miniPlayMode = false
        elseif S.ExtraMiniScreenGui and S.ExtraMiniScreenGui.Enabled then
            S.youtubeModeEnabled = false; S.extraMiniPlayMode = true; S.miniPlayMode = false
        elseif S.MiniScreenGui and S.MiniScreenGui.Enabled then
            S.youtubeModeEnabled = false; S.extraMiniPlayMode = false; S.miniPlayMode = true
        else
            S.youtubeModeEnabled = false; S.extraMiniPlayMode = false; S.miniPlayMode = false
        end
        savePlaybackState()

        if S.isKeyCorrect then
            loadPlaylist()
            updateSavePlaylistToggle()
            if S.YouTubeArtworkLabel and S.currentPlaylistIndex>0 and S.playlistSongs[S.currentPlaylistIndex] then
                S.YouTubeArtworkLabel.Image=(S.playlistSongs[S.currentPlaylistIndex].imageAsset and S.playlistSongs[S.currentPlaylistIndex].imageAsset~="" and S.playlistSongs[S.currentPlaylistIndex].imageAsset) or S.playlistSongs[S.currentPlaylistIndex].imageUrl or ""
            end
        end
    end)

    -- Restore the previous track after the sound cache and GUI are ready.
    if previousPlaybackState and previousPlaybackState.url and previousPlaybackState.url ~= "" then
        S.currentVolume = math.clamp(tonumber(previousPlaybackState.volume) or 1, 0, 100)
        S.currentSpeed = math.clamp(tonumber(previousPlaybackState.speed) or 1, 0.05, 10)
        S.currentSoundEffect = tostring(previousPlaybackState.soundEffect or "Default")
        S.loopState = math.clamp(tonumber(previousPlaybackState.loopState) or (previousPlaybackState.playlistLoopEnabled and 2 or (previousPlaybackState.isLooping and 1 or 0)), 0, 2)
        S.isLooping = S.loopState == 1
        S.playlistLoopEnabled = S.loopState == 2
        S.mainLoopOn = S.loopState == 1
        updateLoopToggleDisplay()
        updateExtraLoopButton()
        local restoreUrl = previousPlaybackState.url
        local restoreName = previousPlaybackState.fileName or "audio.mp3"
        local restorePosition = math.max(0, tonumber(previousPlaybackState.timePosition) or 0)
        -- Missing/stale isPlaying fields must not convert a previously-playing
        -- track into a paused one. An explicit isPaused=true is authoritative.
        local shouldPause = previousPlaybackState.isPaused == true
        local shouldPlay = not shouldPause
        playbackRestoreInProgress = true
        task.spawn(function()
            local ok = playMusicFromUrl(restoreUrl, restoreName, tonumber(previousPlaybackState.playlistIndex) or 0)
            if not ok or not S.currentSound then
                playbackRestoreInProgress = false
                savePlaybackState()
            end
            if ok and S.currentSound then
                local restoredSound = S.currentSound
                local deadline = os.clock() + 35
                while restoredSound.Parent and not restoredSound.IsLoaded and os.clock() < deadline do task.wait(0.1) end
                while restoredSound.Parent and restoredSound.TimeLength <= 0 and os.clock() < deadline do task.wait(0.1) end
                if S.currentSound == restoredSound and restoredSound.Parent then
                    S.currentVolume = math.clamp(tonumber(previousPlaybackState.volume) or 1, 0, 100)
                    S.currentSpeed = math.clamp(tonumber(previousPlaybackState.speed) or 1, 0.05, 10)
                    S.currentSoundEffect = tostring(previousPlaybackState.soundEffect or "Default")
                    -- Refresh the text fields without unmuting the loading Sound.
                    if S.VolumeTextBox then S.VolumeTextBox.Text = string.format("%.2f", S.currentVolume) end
                    if S.VolumeLabel then S.VolumeLabel.Text = "Volume: " .. string.format("%.2f", S.currentVolume) end
                    updateSpeedDisplay()
                    applySoundEffect(S.currentSoundEffect)
                    local maxPos = restoredSound.TimeLength > 0 and math.max(0, restoredSound.TimeLength - 0.25) or restorePosition
                    local targetPos = math.min(restorePosition, maxPos)
                    -- Keep a previously-playing track running silently while seeking. The
                    -- old Pause()->Play() sequence can restart a fresh Sound at 0:00.
                    if shouldPause then
                        pcall(function() restoredSound:Pause() end)
                        S.isPaused = true; S.isPlaying = false
                    else
                        S.isPaused = false; S.isPlaying = true
                    end
                    local positionReached = targetPos <= 0.2
                    for attempt = 1, 60 do
                        if S.currentSound ~= restoredSound or not restoredSound.Parent then break end
                        pcall(function() restoredSound.TimePosition = targetPos end)
                        task.wait(0.10)
                        pcall(function() positionReached = math.abs(restoredSound.TimePosition - targetPos) <= 0.65 end)
                        if positionReached then break end
                    end
                    -- Final seek after retries, then restore audible volume without calling Play().
                    if S.currentSound == restoredSound and restoredSound.Parent then
                        pcall(function() restoredSound.TimePosition = targetPos end)
                    end
                    if not positionReached and targetPos > 1 then
                        warn("[MusicPlayer] Roblox did not confirm the saved seek position; kept the saved timestamp for the next save cycle.")
                    end
                    restoredSound.Volume = S.currentVolume
                    if shouldPause then
                        pcall(function() restoredSound:Pause() end)
                        S.isPaused = true; S.isPlaying = false; S.pausedTimePosition = targetPos
                        updateTranslatableText(S.PauseButton, "▶ RESUME")
                    else
                        S.isPaused = false; S.isPlaying = true; S.pausedTimePosition = targetPos
                        updateTranslatableText(S.PauseButton, "⏸ PAUSE")
                    end
                    updateTimeDisplay()
                    local restoreGuiMode = S.firstRunWelcomePending and "welcome" or (S.firstRunWelcomeCompleted and "main" or (previousGuiMode or (previousPlaybackState and previousPlaybackState.guiMode) or "main"))
                    if restoreGuiMode == "floatingBar" then restoreGuiMode = "main" end
                    if restoreGuiMode == "welcome" then
                        if S.YouTubeScreenGui then S.YouTubeScreenGui.Enabled = false end
                        if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
                        if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
                        if S.ScreenGui then S.ScreenGui.Enabled = false end
                    elseif restoreGuiMode == "hidden" then
                        S.hiddenReturnMode = (previousPlaybackState and previousPlaybackState.hiddenReturnMode) or previousHiddenReturnMode or S.hiddenReturnMode or "main"
                        S.isGuiHidden = true
                        if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
                        if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
                        if S.ScreenGui then S.ScreenGui.Enabled = false end
                        if S.hideButton then S.hideButton.Visible = false end
                        if S.showButton then S.showButton.Visible = true end
                    elseif restoreGuiMode == "extraMini" then
                                    S.extraMiniPlayMode = true; S.miniPlayMode = false
                        if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = true end
                        if S.MiniScreenGui then S.MiniScreenGui.Enabled = false end
                        if S.ScreenGui then S.ScreenGui.Enabled = false end
                        updateExtraMiniToggle(); updateMiniPlayToggle()
                    elseif restoreGuiMode == "mini" then
                        S.extraMiniPlayMode = false; S.miniPlayMode = true
                        if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui.Enabled = false end
                        if S.MiniScreenGui then S.MiniScreenGui.Enabled = true end
                        if S.ScreenGui then S.ScreenGui.Enabled = false end
                        updateExtraMiniToggle(); updateMiniPlayToggle()
                    end
                    showNotification("Playback Restored", "Restored " .. tostring(restoreName), 3)
                end
            end
            playbackRestoreInProgress = false
            savePlaybackState()
        end)
    end

    -- Persist the startup Auto Translate default/state into the settings JSON.
    saveSettings()
    updateAutoExecuteToggle()
    if S.autoExecuteEnabled then
        queueAutoExecute()
    end
    setLoadingStatus("Finishing setup...", 0.96)
    finishLoadingGui()

    -- Save playback details ten times per second. The new run also captures the
    -- live Sound attributes before destroying it, covering fast re-execution.
    task.spawn(function()
        while task.wait(0.10) do
            if (S.currentSound and S.currentMusicUrl ~= "") or S.ExtraMiniScreenGui or S.MiniScreenGui or S.ScreenGui then
                savePlaybackState()
            end
        end
    end)

    task.spawn(function()
        while task.wait(0.05) do
            if S.currentSound then
                pcall(updateTimeDisplay)
            end
        end
    end)

    task.spawn(function()
        while task.wait(S.dataRefreshInterval or 15) do
            if S.InfoDataFrame and S.InfoDataFrame.Visible then
                updateDataPanel()
            end
        end
    end)

    print("[MusicPlayer] Ready!")
    showNotification("GitHub MP3 Player","✅ GUI Loaded!",3)
    if debugStorageCreated then
        task.delay(0.6, function()
            if showNotification then showNotification("Debug", "Debug folder and Debug.txt were created.", 3) end
        end)
        debugStorageCreated = false
    end
else
    finishLoadingGui()
    warn("[MusicPlayer] GUI creation failed. The script stopped before creating the player.")
end

player.CharacterAdded:Connect(function(char)
    if S.currentSound and S.isPlaying then
        S.currentSound.Parent=workspace
        if not S.currentSound.IsPlaying then
            S.currentSound:Play()
        end
    end
end)

Players.PlayerRemoving:Connect(function(lp)
    if lp~=player then return end
    if S.playlistCheckConnection then
        pcall(function() S.playlistCheckConnection:Disconnect() end)
        S.playlistCheckConnection=nil
    end
    pcall(savePlaybackState)
    pcall(function() if S.currentSound then S.currentSound:Stop(); S.currentSound:Destroy(); S.currentSound=nil end end)
    pcall(function() if S.ScreenGui then S.ScreenGui:Destroy() end end)
    pcall(function() if S.MiniScreenGui then S.MiniScreenGui:Destroy() end end)
    pcall(function() if S.ExtraMiniScreenGui then S.ExtraMiniScreenGui:Destroy() end end)
    pcall(function() if S.hideButton then S.hideButton:Destroy() end end)
    pcall(function() if S.showButton and S.showButton.Parent then S.showButton.Parent:Destroy() end end)
end)