-- Roblox macOS-Style Dynamic Glass GUI ("Broa")
-- 7 top-level locals + scoped builders (Luau 200-local safe)
-- Includes: Keybinds toggle & rebind, Anti-AFK toggle, Save Config toggle, Auto Execute toggle
-- JSON config persistence, glass Notification system, 3D tab (3D Mode + Follow Camera),
-- Nested sidebar tabs: Main -> Player -> Player (All) + Function Settings; Settings, 3D, Server,
-- Redesigned Functions GUI (self-ESP guard, Loop Fling, live target HUD & glow),
-- and a draggable circular ESP colour wheel with centre preview.

local Services = {
    CoreGui          = game:GetService("CoreGui"),
    UserInputService = game:GetService("UserInputService"),
    TweenService     = game:GetService("TweenService"),
    HttpService      = game:GetService("HttpService"),
    RunService       = game:GetService("RunService"),
    Players          = game:GetService("Players"),
    Stats            = game:GetService("Stats"),
    VirtualUser      = game:GetService("VirtualUser"),
    TeleportService  = game:GetService("TeleportService"),
}

local Cfg = {
    TRAFFIC_COLORS = {
        Red    = Color3.fromRGB(255, 95, 87),
        Yellow = Color3.fromRGB(254, 188, 46),
        Green  = Color3.fromRGB(48, 215, 84),
    },
    SHEEN_WINDOW = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(236, 240, 248)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(214, 220, 232)),
    }),
    SHEEN_CARD = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(224, 230, 240)),
    }),
    SIZE_NORMAL          = UDim2.new(0.6, 0, 0.6, 0),
    SIZE_MAX             = UDim2.new(0.8, 0, 0.8, 0),
    POS_CENTER           = UDim2.new(0.5, 0, 0.5, 0),
    MIN_WIN_W            = 480,
    MIN_WIN_H            = 320,
    CONFIG_FOLDER        = "Broa_Gui",
    CONFIG_FILE          = "Broa_Gui/config.json",
    FALLBACK_FILE        = "Broa_Gui.json",
    EDGE_THICKNESS       = 18,
    EDGE_BASE_ZINDEX     = 20,
    FLOW_SPEED           = 0.18,
    WINDOW_CORNER_RADIUS = 20,
    PANEL_CORNER_RADIUS  = 14,
    CARD_CORNER_RADIUS   = 14,
    INPUT_CORNER_RADIUS  = 10,
    BASE_SCALE           = 1.0,
    MIN_SCALE            = 0.65,
    MAX_SCALE            = 1.35,
    REF_VIEWPORT_HEIGHT  = 900,
    CURVE_GAP            = 7,
    CURVE_THICKNESS      = 4,
    CURVE_REST_TRANS     = 0.42,
    SIDEBAR_SCALE        = 0.27,
    INSET                = 10,
    TOOLBAR_H            = 44,
    GAP                  = 10,
    THEME_CLOSED_H       = 94,
    THEME_ROW_H          = 32,
    THEME_LIST_GAP       = 4,
    PILL_BASE_SIZE       = UDim2.new(0, 174, 0, 36),
    PILL_HOVER_SIZE      = UDim2.new(0, 192, 0, 40),
    DEFAULT_WALKSPEED    = 16,
    MAX_WALKSPEED        = 200,
    DEFAULT_JUMPPOWER    = 50,
    MAX_JUMPPOWER        = 250,
    DEFAULT_GRAVITY      = 196.2,
    MAX_GRAVITY          = 300,
    LINK_BLUE_DARK       = Color3.fromRGB(82, 176, 255),
    LINK_BLUE_LIGHT      = Color3.fromRGB(22, 118, 240),
    CANVAS_3D            = Vector2.new(1280, 720),
    PART_3D_SIZE         = Vector3.new(8.8, 4.95, 0.05),
    PART_3D_DISTANCE     = 5.6,
    LOOP_GOTO_INTERVAL   = 0.18,
}

local Themes = {
    Order = {
        "Default",
        "Dark",
        "Midnight Ocean",
        "Sakura Glass",
        "Emerald Mint",
        "Frosted Light",
    },
    Presets = {
        ["Default"] = {
            WindowBg       = Color3.fromRGB(34, 41, 58),
            SidebarBg      = Color3.fromRGB(24, 29, 43),
            ToolbarBg      = Color3.fromRGB(43, 52, 74),
            CardBg         = Color3.fromRGB(48, 58, 84),
            CardHover      = Color3.fromRGB(62, 74, 106),
            CardStroke     = Color3.fromRGB(130, 156, 208),
            InputBg        = Color3.fromRGB(29, 36, 53),
            PillBg         = Color3.fromRGB(30, 37, 54),
            PillHover      = Color3.fromRGB(45, 55, 80),
            DialogBg       = Color3.fromRGB(38, 46, 66),
            CancelBg       = Color3.fromRGB(64, 76, 106),
            BorderLight    = Color3.fromRGB(210, 228, 255),
            StrokeA        = Color3.fromRGB(120, 200, 255),
            StrokeB        = Color3.fromRGB(184, 144, 255),
            StrokeC        = Color3.fromRGB(100, 235, 215),
            DragOutline    = Color3.fromRGB(115, 200, 255),
            CurveColor     = Color3.fromRGB(210, 226, 250),
            TextPrimary    = Color3.fromRGB(255, 255, 255),
            TextSecondary  = Color3.fromRGB(196, 210, 235),
            AccentPrimary  = Color3.fromRGB(56, 152, 255),
            AccentCyan     = Color3.fromRGB(78, 218, 255),
            AccentPurple   = Color3.fromRGB(182, 124, 255),
            AccentGreen    = Color3.fromRGB(60, 222, 140),
            AccentOrange   = Color3.fromRGB(255, 182, 62),
            AccentRed      = Color3.fromRGB(248, 86, 90),
            AccentPink     = Color3.fromRGB(250, 108, 176),
            WindowTrans    = 0.08,
            SidebarTrans   = 0.10,
            ToolbarTrans   = 0.10,
            CardTrans      = 0.08,
            CardHoverTrans = 0.02,
            StrokeTrans    = 0.56,
            EdgePalette    = {
                Color3.fromRGB(235, 100, 210),
                Color3.fromRGB(100, 155, 255),
                Color3.fromRGB(70, 218, 255),
                Color3.fromRGB(95, 238, 185),
            },
            OrbColors      = {
                Color3.fromRGB(85, 165, 255),
                Color3.fromRGB(155, 110, 255),
                Color3.fromRGB(75, 215, 200),
            },
        },
        ["Dark"] = {
            WindowBg       = Color3.fromRGB(23, 25, 32),
            SidebarBg      = Color3.fromRGB(16, 18, 23),
            ToolbarBg      = Color3.fromRGB(31, 34, 43),
            CardBg         = Color3.fromRGB(36, 40, 51),
            CardHover      = Color3.fromRGB(49, 54, 68),
            CardStroke     = Color3.fromRGB(112, 120, 142),
            InputBg        = Color3.fromRGB(21, 23, 30),
            PillBg         = Color3.fromRGB(24, 26, 34),
            PillHover      = Color3.fromRGB(38, 41, 52),
            DialogBg       = Color3.fromRGB(29, 32, 40),
            CancelBg       = Color3.fromRGB(56, 60, 74),
            BorderLight    = Color3.fromRGB(218, 224, 236),
            StrokeA        = Color3.fromRGB(190, 200, 222),
            StrokeB        = Color3.fromRGB(132, 158, 255),
            StrokeC        = Color3.fromRGB(155, 166, 190),
            DragOutline    = Color3.fromRGB(168, 188, 255),
            CurveColor     = Color3.fromRGB(204, 210, 224),
            TextPrimary    = Color3.fromRGB(255, 255, 255),
            TextSecondary  = Color3.fromRGB(186, 193, 208),
            AccentPrimary  = Color3.fromRGB(102, 138, 255),
            AccentCyan     = Color3.fromRGB(110, 214, 255),
            AccentPurple   = Color3.fromRGB(180, 130, 255),
            AccentGreen    = Color3.fromRGB(64, 220, 140),
            AccentOrange   = Color3.fromRGB(255, 182, 68),
            AccentRed      = Color3.fromRGB(248, 88, 94),
            AccentPink     = Color3.fromRGB(248, 112, 176),
            WindowTrans    = 0.05,
            SidebarTrans   = 0.06,
            ToolbarTrans   = 0.06,
            CardTrans      = 0.05,
            CardHoverTrans = 0.01,
            StrokeTrans    = 0.56,
            EdgePalette    = {
                Color3.fromRGB(120, 145, 255),
                Color3.fromRGB(185, 195, 220),
                Color3.fromRGB(115, 215, 255),
                Color3.fromRGB(165, 125, 255),
            },
            OrbColors      = {
                Color3.fromRGB(120, 140, 215),
                Color3.fromRGB(155, 165, 195),
                Color3.fromRGB(105, 175, 225),
            },
        },
        ["Midnight Ocean"] = {
            WindowBg       = Color3.fromRGB(20, 40, 68),
            SidebarBg      = Color3.fromRGB(14, 30, 52),
            ToolbarBg      = Color3.fromRGB(26, 52, 88),
            CardBg         = Color3.fromRGB(30, 60, 100),
            CardHover      = Color3.fromRGB(41, 79, 128),
            CardStroke     = Color3.fromRGB(90, 186, 240),
            InputBg        = Color3.fromRGB(17, 36, 62),
            PillBg         = Color3.fromRGB(19, 39, 66),
            PillHover      = Color3.fromRGB(31, 62, 102),
            DialogBg       = Color3.fromRGB(24, 49, 82),
            CancelBg       = Color3.fromRGB(46, 82, 124),
            BorderLight    = Color3.fromRGB(180, 236, 255),
            StrokeA        = Color3.fromRGB(68, 218, 255),
            StrokeB        = Color3.fromRGB(94, 158, 255),
            StrokeC        = Color3.fromRGB(78, 242, 214),
            DragOutline    = Color3.fromRGB(74, 218, 255),
            CurveColor     = Color3.fromRGB(182, 232, 255),
            TextPrimary    = Color3.fromRGB(250, 254, 255),
            TextSecondary  = Color3.fromRGB(178, 220, 244),
            AccentPrimary  = Color3.fromRGB(34, 172, 255),
            AccentCyan     = Color3.fromRGB(74, 236, 234),
            AccentPurple   = Color3.fromRGB(128, 164, 255),
            AccentGreen    = Color3.fromRGB(58, 230, 172),
            AccentOrange   = Color3.fromRGB(255, 190, 76),
            AccentRed      = Color3.fromRGB(252, 94, 104),
            AccentPink     = Color3.fromRGB(120, 210, 255),
            WindowTrans    = 0.08,
            SidebarTrans   = 0.10,
            ToolbarTrans   = 0.10,
            CardTrans      = 0.08,
            CardHoverTrans = 0.02,
            StrokeTrans    = 0.54,
            EdgePalette    = {
                Color3.fromRGB(40, 190, 255),
                Color3.fromRGB(82, 132, 255),
                Color3.fromRGB(55, 238, 220),
                Color3.fromRGB(100, 245, 195),
            },
            OrbColors      = {
                Color3.fromRGB(65, 200, 255),
                Color3.fromRGB(80, 145, 255),
                Color3.fromRGB(65, 232, 205),
            },
        },
        ["Sakura Glass"] = {
            WindowBg       = Color3.fromRGB(52, 31, 64),
            SidebarBg      = Color3.fromRGB(39, 23, 49),
            ToolbarBg      = Color3.fromRGB(66, 40, 81),
            CardBg         = Color3.fromRGB(74, 46, 91),
            CardHover      = Color3.fromRGB(94, 60, 114),
            CardStroke     = Color3.fromRGB(238, 146, 212),
            InputBg        = Color3.fromRGB(44, 26, 55),
            PillBg         = Color3.fromRGB(49, 29, 61),
            PillHover      = Color3.fromRGB(70, 43, 86),
            DialogBg       = Color3.fromRGB(62, 38, 77),
            CancelBg       = Color3.fromRGB(96, 64, 114),
            BorderLight    = Color3.fromRGB(255, 218, 244),
            StrokeA        = Color3.fromRGB(255, 138, 212),
            StrokeB        = Color3.fromRGB(210, 144, 255),
            StrokeC        = Color3.fromRGB(255, 174, 158),
            DragOutline    = Color3.fromRGB(255, 148, 218),
            CurveColor     = Color3.fromRGB(252, 214, 240),
            TextPrimary    = Color3.fromRGB(255, 250, 255),
            TextSecondary  = Color3.fromRGB(236, 204, 232),
            AccentPrimary  = Color3.fromRGB(236, 86, 166),
            AccentCyan     = Color3.fromRGB(255, 152, 210),
            AccentPurple   = Color3.fromRGB(204, 132, 255),
            AccentGreen    = Color3.fromRGB(94, 232, 172),
            AccentOrange   = Color3.fromRGB(255, 184, 96),
            AccentRed      = Color3.fromRGB(252, 92, 116),
            AccentPink     = Color3.fromRGB(255, 118, 198),
            WindowTrans    = 0.08,
            SidebarTrans   = 0.10,
            ToolbarTrans   = 0.10,
            CardTrans      = 0.08,
            CardHoverTrans = 0.02,
            StrokeTrans    = 0.54,
            EdgePalette    = {
                Color3.fromRGB(255, 105, 188),
                Color3.fromRGB(200, 118, 255),
                Color3.fromRGB(255, 152, 140),
                Color3.fromRGB(245, 118, 218),
            },
            OrbColors      = {
                Color3.fromRGB(245, 125, 195),
                Color3.fromRGB(195, 128, 250),
                Color3.fromRGB(250, 165, 145),
            },
        },
        ["Emerald Mint"] = {
            WindowBg       = Color3.fromRGB(20, 50, 50),
            SidebarBg      = Color3.fromRGB(15, 38, 38),
            ToolbarBg      = Color3.fromRGB(27, 65, 65),
            CardBg         = Color3.fromRGB(32, 74, 74),
            CardHover      = Color3.fromRGB(44, 96, 95),
            CardStroke     = Color3.fromRGB(92, 224, 186),
            InputBg        = Color3.fromRGB(18, 44, 44),
            PillBg         = Color3.fromRGB(20, 48, 48),
            PillHover      = Color3.fromRGB(33, 72, 72),
            DialogBg       = Color3.fromRGB(26, 60, 60),
            CancelBg       = Color3.fromRGB(48, 92, 92),
            BorderLight    = Color3.fromRGB(198, 254, 240),
            StrokeA        = Color3.fromRGB(92, 244, 194),
            StrokeB        = Color3.fromRGB(84, 218, 250),
            StrokeC        = Color3.fromRGB(150, 250, 158),
            DragOutline    = Color3.fromRGB(96, 242, 198),
            CurveColor     = Color3.fromRGB(192, 246, 232),
            TextPrimary    = Color3.fromRGB(248, 255, 253),
            TextSecondary  = Color3.fromRGB(184, 234, 222),
            AccentPrimary  = Color3.fromRGB(36, 192, 140),
            AccentCyan     = Color3.fromRGB(88, 238, 218),
            AccentPurple   = Color3.fromRGB(118, 198, 255),
            AccentGreen    = Color3.fromRGB(78, 242, 152),
            AccentOrange   = Color3.fromRGB(255, 194, 82),
            AccentRed      = Color3.fromRGB(252, 96, 100),
            AccentPink     = Color3.fromRGB(116, 234, 210),
            WindowTrans    = 0.08,
            SidebarTrans   = 0.10,
            ToolbarTrans   = 0.10,
            CardTrans      = 0.08,
            CardHoverTrans = 0.02,
            StrokeTrans    = 0.54,
            EdgePalette    = {
                Color3.fromRGB(58, 235, 172),
                Color3.fromRGB(68, 212, 250),
                Color3.fromRGB(132, 248, 145),
                Color3.fromRGB(72, 238, 208),
            },
            OrbColors      = {
                Color3.fromRGB(80, 230, 180),
                Color3.fromRGB(82, 208, 245),
                Color3.fromRGB(140, 242, 160),
            },
        },
        ["Frosted Light"] = {
            WindowBg       = Color3.fromRGB(224, 232, 246),
            SidebarBg      = Color3.fromRGB(210, 220, 238),
            ToolbarBg      = Color3.fromRGB(235, 240, 252),
            CardBg         = Color3.fromRGB(244, 248, 255),
            CardHover      = Color3.fromRGB(255, 255, 255),
            CardStroke     = Color3.fromRGB(165, 182, 212),
            InputBg        = Color3.fromRGB(222, 230, 245),
            PillBg         = Color3.fromRGB(236, 242, 252),
            PillHover      = Color3.fromRGB(248, 251, 255),
            DialogBg       = Color3.fromRGB(240, 245, 255),
            CancelBg       = Color3.fromRGB(204, 214, 232),
            BorderLight    = Color3.fromRGB(255, 255, 255),
            StrokeA        = Color3.fromRGB(90, 175, 255),
            StrokeB        = Color3.fromRGB(165, 130, 255),
            StrokeC        = Color3.fromRGB(70, 210, 200),
            DragOutline    = Color3.fromRGB(80, 165, 255),
            CurveColor     = Color3.fromRGB(70, 92, 128),
            TextPrimary    = Color3.fromRGB(28, 36, 54),
            TextSecondary  = Color3.fromRGB(90, 104, 132),
            AccentPrimary  = Color3.fromRGB(24, 128, 255),
            AccentCyan     = Color3.fromRGB(18, 168, 220),
            AccentPurple   = Color3.fromRGB(145, 84, 235),
            AccentGreen    = Color3.fromRGB(32, 185, 102),
            AccentOrange   = Color3.fromRGB(232, 142, 24),
            AccentRed      = Color3.fromRGB(232, 64, 64),
            AccentPink     = Color3.fromRGB(230, 68, 142),
            WindowTrans    = 0.12,
            SidebarTrans   = 0.22,
            ToolbarTrans   = 0.22,
            CardTrans      = 0.16,
            CardHoverTrans = 0.04,
            StrokeTrans    = 0.52,
            EdgePalette    = {
                Color3.fromRGB(90, 175, 255),
                Color3.fromRGB(175, 125, 255),
                Color3.fromRGB(75, 215, 235),
                Color3.fromRGB(95, 225, 175),
            },
            OrbColors      = {
                Color3.fromRGB(110, 180, 255),
                Color3.fromRGB(185, 145, 255),
                Color3.fromRGB(95, 225, 215),
            },
        },
    },
}

local State = {
    connections       = {},
    teamConns         = {},
    edgeItems         = {},
    cornerItems       = {},
    numJumpStates     = {},
    onScaleChanged    = {},
    resizeHandles     = {},
    themeHooks        = {},
    trafficGlyphs     = {},
    allTabs           = {},
    dropOptionButtons = {},
    friendIds         = {},
    thumbCache        = {},
    espEntries        = {}, -- [UserId] = { Highlight, Billboard, Label, Player }
    espTargetPlayer   = nil,
    savedHumanoidDefaults = setmetatable({}, { __mode = "k" }),
    originalGravity   = workspace.Gravity,
    espCharConns = {},
    hasFileApi        = (type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"),
    saveConfigEnabled = true,
    saveThemeEnabled  = false,
    autoExecuteEnabled= false,
    currentThemeName  = "Default",
    activeConfigPath  = Cfg.CONFIG_FILE,
    activeTheme       = Themes.Presets["Default"],
    autoScaleEnabled  = true,
    manualScale       = Cfg.BASE_SCALE,
    currentBaseScale  = Cfg.BASE_SCALE,
    keybindsEnabled   = false,
    toggleKey         = Enum.KeyCode.RightShift,
    bindingKey        = false,
    antiAfkEnabled    = false,
    mode3DEnabled     = false,
    followCam3D       = true,
    render3DConn      = nil,
    current3DCF       = nil,
    cameraConn        = nil,
    resizing          = false,
    sliderDragging    = false,
    targetWindowPos   = Cfg.POS_CENTER,
    minimized         = false,
    maximized         = false,
    bottomBarDragging = false,
    currentTab        = nil,
    playerSubTabsOpen = false,
    dropdownOpen      = false,
    dropAnimToken     = 0,
    busyState         = false,
    pillDragged       = false,
    lastToolbarClick  = 0,
    pillDragging      = false,
    pillDragStart     = nil,
    pillStartPos      = nil,
    pillDragInput     = nil,
    dragging          = false,
    dragStart         = nil,
    startPos          = nil,
    dragInput         = nil,
    fpsFrames         = 0,
    fpsAccum          = 0,
    playerStats       = {
        Gravity   = { Pct = 0, Enabled = false },
        WalkSpeed = { Pct = 0, Enabled = false },
        JumpPower = { Pct = 0, Enabled = false },
    },
    selectedPlayer    = nil,
    viewingPlayer     = nil,
    viewRandomActive  = false,
    viewRandomToken   = 0,
    targetEspEnabled  = false,
    espAllEnabled     = false,
    espTeamEnabled    = false,
    espDistanceEnabled= false,
    espHealthEnabled  = false,
    espColor          = Color3.fromRGB(78, 218, 255),
    espContrast       = 0.72,
    espVisibility     = 0.55,
    loopFlingAll      = false,
    loopFlingAllToken = 0,
    toggleA           = false,
    loopGotoPlayer    = nil,
    loopGotoToken     = 0,
    loopFlingPlayer   = nil,
    loopFlingToken    = 0,
    highPingHopEnabled  = false,
    highPingHopMaxTries = 5,
    highPingHopCooldown = 6.5,
    highPingHopTries    = 0,
    highPingHopLastTs   = 0,
    highPingBadServers      = {},
    highPingLastMatchmakeId = "",
}

local UI = {}
local Fn = {
    onSizeUpdated    = function() end,
    openPlaylist     = function() end,
    openFunctions    = function() end,
    openColorPalette = function() end,
    notify           = function() end,
    set3DMode        = function() end,
    minimizeWindow   = function() end,
    restoreWindow    = function() end,
    toggleMinimize   = function() end,
    rebuildEsp       = function() end,
    clearEsp         = function() end,
    stopView         = function() end,
    stopLoopGoto     = function() end,
    stopLoopFling    = function() end,
    stopLoopFlingAll = function() end,
    syncEspAllToggle = function() end,
    syncViewRandomToggle = function() end,
    syncSaveThemeToggle = function() end,
    syncHighPingHopToggle = function() end,
}

local function scope(block)
    return block()
end

-- ============================================
-- 1) CLEANUP, SCREENGUI, NOTIFICATIONS & HELPERS
-- ============================================
scope(function()
    Cfg.THEME_LIST_H = (#Themes.Order * Cfg.THEME_ROW_H) + ((#Themes.Order - 1) * Cfg.THEME_LIST_GAP)
    Cfg.THEME_OPEN_H = Cfg.THEME_CLOSED_H + Cfg.THEME_LIST_H + 12

    for _, gui in ipairs(Services.CoreGui:GetChildren()) do
        if (gui:IsA("ScreenGui") or gui:IsA("SurfaceGui")) and (gui:GetAttribute("BROA_GUI") or gui:GetAttribute("GMP_GUI")) then
            gui:Destroy()
        end
    end
    local oldCam = workspace.CurrentCamera
    if oldCam then
        for _, ch in ipairs(oldCam:GetChildren()) do
            if ch.Name == "Broa3DPlane" then ch:Destroy() end
        end
    end
    for _, ch in ipairs(workspace:GetChildren()) do
        if ch.Name == "Broa3DPlane" then ch:Destroy() end
    end

    function Fn.track(conn)
        table.insert(State.connections, conn)
        return conn
    end

    function Fn.addCorner(parent, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = (radius == "pill") and UDim.new(1, 0) or UDim.new(0, radius)
        corner.Parent = parent
        return corner
    end

    function Fn.addStroke(parent, color, transparency, thickness)
        local s = Instance.new("UIStroke")
        s.Color = color
        s.Transparency = transparency or 0.56
        s.Thickness = thickness or 1.3
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.LineJoinMode = Enum.LineJoinMode.Round
        s.Parent = parent
        return s
    end

    function Fn.addPadding(parent, l, r, t, b)
        local p = Instance.new("UIPadding")
        p.PaddingLeft   = UDim.new(0, l or 0)
        p.PaddingRight  = UDim.new(0, r or l or 0)
        p.PaddingTop    = UDim.new(0, t or l or 0)
        p.PaddingBottom = UDim.new(0, b or t or l or 0)
        p.Parent = parent
        return p
    end

    function Fn.addSheen(parent, seq)
        local g = Instance.new("UIGradient")
        g.Rotation = 135
        g.Color = seq or Cfg.SHEEN_CARD
        g.Parent = parent
        return g
    end

    function Fn.onThemeApply(callback)
        table.insert(State.themeHooks, callback)
    end

    function Fn.getLinkBlue()
        return (State.currentThemeName == "Frosted Light") and Cfg.LINK_BLUE_LIGHT or Cfg.LINK_BLUE_DARK
    end

    function Fn.copyToClipboard(str)
        local clipFn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
        if type(clipFn) == "function" then
            return pcall(clipFn, tostring(str))
        end
        return false
    end

    function Fn.getRoot(plr)
        local char = plr and plr.Character
        return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
    end

    function Fn.getOtherPlayers()
        local lp = Services.Players.LocalPlayer
        local list = {}
        for _, plr in ipairs(Services.Players:GetPlayers()) do
            if plr ~= lp then
                table.insert(list, plr)
            end
        end
        return list
    end

    function Fn.setCameraToPlayer(plr)
        local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        if hum and cam then
            State.viewingPlayer = plr
            cam.CameraSubject = hum
            return true
        end
        return false
    end

    Fn.stopView = function()
        State.viewingPlayer = nil
        State.viewRandomActive = false
        State.viewRandomToken = State.viewRandomToken + 1
        if Fn.syncViewRandomToggle then
            pcall(Fn.syncViewRandomToggle)
        end
        local lp = Services.Players.LocalPlayer
        local cam = workspace.CurrentCamera
        local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if cam and hum then
            cam.CameraSubject = hum
        end
    end

    Fn.stopLoopGoto = function()
        State.loopGotoPlayer = nil
        State.loopGotoToken = State.loopGotoToken + 1
    end

    Fn.stopLoopFling = function()
        State.loopFlingPlayer = nil
        State.loopFlingToken = State.loopFlingToken + 1
        if Fn.refreshActionStates then
            pcall(Fn.refreshActionStates)
        end
    end

    Fn.stopLoopFlingAll = function()
        State.loopFlingAll = false
        State.loopFlingAllToken = State.loopFlingAllToken + 1
        if Fn.setLoopFlingAllVisual then
            pcall(Fn.setLoopFlingAllVisual, false)
        end
        if Fn.refreshActionStates then
            pcall(Fn.refreshActionStates)
        end
    end

    local oldFpdh = workspace.FallenPartsDestroyHeight
    local oldPos = nil

    function Fn.flingPlayer(targetPlayer, silentSit)
        if State.isFlinging then
            return false
        end

        local lp = Services.Players.LocalPlayer
        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = hum and hum.RootPart

        local tChar = targetPlayer and targetPlayer.Character
        if not lp or not char or not hum or not root or not tChar or targetPlayer == lp then
            return false
        end

        local tHum = tChar:FindFirstChildOfClass("Humanoid")
        local tRoot = tHum and tHum.RootPart
        local tHead = tChar:FindFirstChild("Head")
        local accessory = tChar:FindFirstChildOfClass("Accessory")
        local handle = accessory and accessory:FindFirstChild("Handle")

        if tHum and tHum.Sit and not silentSit then
            Fn.notify("Error Occurred", "Target is sitting", "AccentRed", 2.5)
            return false
        end
        if not tChar:FindFirstChildWhichIsA("BasePart") then
            return false
        end
        if not (tRoot or tHead or handle) then
            Fn.notify("Error Occurred", "Target is missing everything", "AccentRed", 2.5)
            return false
        end

        State.isFlinging = true
        oldPos = root.CFrame
        local flingGui = UI.ScreenGui
        local flingToken = (State.flingToken or 0) + 1
        State.flingToken = flingToken

        local function restoreCamera()
            local c = workspace.CurrentCamera
            if not c then return end
            local viewPlr = State.viewingPlayer
            local viewHum = viewPlr and viewPlr.Character and viewPlr.Character:FindFirstChildOfClass("Humanoid")
            if viewHum then
                c.CameraSubject = viewHum
            elseif hum and hum.Parent then
                c.CameraSubject = hum
            end
        end

        local bv = nil
        local ok = pcall(function()
            local cam = workspace.CurrentCamera
            if cam then
                if tHead then
                    cam.CameraSubject = tHead
                elseif handle then
                    cam.CameraSubject = handle
                elseif tHum and tRoot then
                    cam.CameraSubject = tHum
                end
            end

            local function fPos(basePart, pos, ang)
                local cf = CFrame.new(basePart.Position) * pos * ang
                root.CFrame = cf
                char:PivotTo(cf)
                root.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
                root.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
            end

            local function sfBasePart(basePart)
                local timeToWait = 2
                local startTime = tick()
                local angle = 0

                repeat
                    if State.flingToken ~= flingToken or not flingGui or not flingGui.Parent then break end
                    if root and root.Parent and tHum then
                        if basePart.Velocity.Magnitude < 50 then
                            angle = angle + 100
                            local velOffset = tHum.MoveDirection * (basePart.Velocity.Magnitude / 1.25)

                            fPos(basePart, CFrame.new(0, 1.5, 0) + velOffset, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0) + velOffset, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(2.25, 1.5, -2.25) + velOffset, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(-2.25, -1.5, 2.25) + velOffset, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, 1.5, 0) + tHum.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0) + tHum.MoveDirection, CFrame.Angles(math.rad(angle), 0, 0))
                            task.wait()
                        else
                            local spd = tHum.WalkSpeed
                            local tVel = tRoot and (tRoot.Velocity.Magnitude / 1.25) or 0

                            fPos(basePart, CFrame.new(0, 1.5, spd), CFrame.Angles(math.rad(90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, -spd), CFrame.Angles(0, 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, 1.5, spd), CFrame.Angles(math.rad(90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, 1.5, tVel), CFrame.Angles(math.rad(90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, -tVel), CFrame.Angles(0, 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, 1.5, tVel), CFrame.Angles(math.rad(90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0))
                            task.wait()
                            fPos(basePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                            task.wait()
                        end
                    else
                        break
                    end
                until basePart.Velocity.Magnitude > 500
                    or basePart.Parent ~= tChar
                    or targetPlayer.Parent ~= Services.Players
                    or tChar.Parent == nil
                    or (tHum and tHum.Sit)
                    or hum.Health <= 0
                    or State.flingToken ~= flingToken
                    or not flingGui or not flingGui.Parent
                    or tick() > startTime + timeToWait
            end

            -- Leave FallenPartsDestroyHeight unchanged; NaN is not a valid safety boundary.
            bv = Instance.new("BodyVelocity")
            bv.Name = "EpixVel"
            bv.Velocity = Vector3.new(9e8, 9e8, 9e8)
            bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
            bv.Parent = root

            hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

            if tRoot and tHead then
                if (tRoot.Position - tHead.Position).Magnitude > 5 then
                    sfBasePart(tHead)
                else
                    sfBasePart(tRoot)
                end
            elseif tRoot then
                sfBasePart(tRoot)
            elseif tHead then
                sfBasePart(tHead)
            elseif handle then
                sfBasePart(handle)
            end

            if oldPos and root and root.Parent and char and char.Parent then
                local restoreCF = oldPos * CFrame.new(0, 0.5, 0)
                local guard = 0
                repeat
                    root.CFrame = restoreCF
                    char:PivotTo(restoreCF)
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                    for _, part in ipairs(char:GetChildren()) do
                        if part:IsA("BasePart") then
                            part.Velocity, part.RotVelocity = Vector3.zero, Vector3.zero
                        end
                    end
                    guard = guard + 1
                    task.wait()
                until not root.Parent or (root.Position - oldPos.Position).Magnitude < 25 or guard > 40
            end
        end)

        if bv and bv.Parent then
            bv:Destroy()
        end
        if hum and hum.Parent then
            hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        end
        restoreCamera()
        workspace.FallenPartsDestroyHeight = oldFpdh
        State.isFlinging = false
        return ok
    end

    local function destroyEspEntry(entry)
        if not entry then return end
        if entry.Highlight and entry.Highlight.Parent then
            pcall(function() entry.Highlight:Destroy() end)
        end
        if entry.Billboard and entry.Billboard.Parent then
            pcall(function() entry.Billboard:Destroy() end)
        end
    end

    Fn.clearEsp = function()
        for uid, entry in pairs(State.espEntries) do
            destroyEspEntry(entry)
            State.espEntries[uid] = nil
        end
        State.targetEspEnabled = false
        State.espTargetPlayer = nil
        State.espAllEnabled = false
    end

    local function createEspEntry(plr)
        local lp = Services.Players.LocalPlayer
        if not plr or plr == lp or not plr.Character then return nil end
        local existing = State.espEntries[plr.UserId]
        if existing then
            local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChildWhichIsA("BasePart")
            if head then
                if existing.Highlight then existing.Highlight.Adornee = plr.Character end
                if not existing.Billboard then
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "BroaESPTag_" .. tostring(plr.UserId)
                    bb.Adornee = head
                    bb.Size = UDim2.new(0, 220, 0, 34)
                    bb.StudsOffset = Vector3.new(0, 2.6, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = Services.CoreGui
                    local lbl = Instance.new("TextLabel")
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
                    lbl.BackgroundTransparency = 0.25
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 11
                    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
                    lbl.TextWrapped = true
                    lbl.Parent = bb
                    Fn.addCorner(lbl, 8)
                    Fn.addStroke(lbl, State.espColor, 0.25, 1.2)
                    existing.Billboard, existing.Label = bb, lbl
                else
                    existing.Billboard.Adornee = head
                end
            end
            return existing
        end

        local edge = math.floor(State.espContrast * 255 + 0.5)
        local hl = Instance.new("Highlight")
        hl.Name = "BroaESP_" .. tostring(plr.UserId)
        hl.Adornee = plr.Character
        hl.FillColor = State.espColor
        hl.OutlineColor = Color3.fromRGB(edge, edge, edge)
        hl.FillTransparency = 1 - (State.espVisibility * 0.82)
        hl.OutlineTransparency = 1 - (State.espVisibility * 0.95)
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = Services.CoreGui

        local bb, lbl = nil, nil
        local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChildWhichIsA("BasePart")
        if head then
            bb = Instance.new("BillboardGui")
            bb.Name = "BroaESPTag_" .. tostring(plr.UserId)
            bb.Adornee = head
            bb.Size = UDim2.new(0, 220, 0, 34)
            bb.StudsOffset = Vector3.new(0, 2.6, 0)
            bb.AlwaysOnTop = true
            bb.Parent = Services.CoreGui

            lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 1, 0)
            lbl.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
            lbl.BackgroundTransparency = 0.25
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 11
            lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            lbl.TextWrapped = true
            lbl.Parent = bb
            Fn.addCorner(lbl, 8)
            Fn.addStroke(lbl, State.espColor, 0.25, 1.2)
        end

        local entry = { Highlight = hl, Billboard = bb, Label = lbl, Player = plr }
        State.espEntries[plr.UserId] = entry
        return entry
    end

    Fn.rebuildEsp = function()
        local lp = Services.Players.LocalPlayer
        local desired = {}

        if State.espAllEnabled then
            for _, plr in ipairs(Services.Players:GetPlayers()) do
                if plr ~= lp then
                    desired[plr.UserId] = plr
                end
            end
        elseif State.targetEspEnabled and State.espTargetPlayer and State.espTargetPlayer ~= lp then
            desired[State.espTargetPlayer.UserId] = State.espTargetPlayer
        end

        for uid, entry in pairs(State.espEntries) do
            if not desired[uid] then
                destroyEspEntry(entry)
                State.espEntries[uid] = nil
            end
        end

        for uid, plr in pairs(desired) do
            if plr.Character then
                local entry = createEspEntry(plr)
                if entry then
                    local edge = math.floor(State.espContrast * 255 + 0.5)
                    entry.Highlight.Adornee = plr.Character
                    local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChildWhichIsA("BasePart")
                    if entry.Billboard then
                        entry.Billboard.Adornee = head
                    elseif head then
                        local replacement = createEspEntry(plr)
                        if replacement then entry = replacement end
                    end
                    entry.Highlight.FillColor = State.espColor
                    entry.Highlight.OutlineColor = Color3.fromRGB(edge, edge, edge)
                    entry.Highlight.FillTransparency = 1 - (State.espVisibility * 0.82)
                    entry.Highlight.OutlineTransparency = 1 - (State.espVisibility * 0.95)
                    if entry.Label then
                        local st = entry.Label:FindFirstChildOfClass("UIStroke")
                        if st then st.Color = State.espColor end
                    end
                end
            end
        end
    end

    function Fn.makeDraggable(handle, target)
        local dragging, dragStart, startPos, dragInput = false, nil, nil, nil
        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = target.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)
        handle.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
            if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
                local delta = input.Position - dragStart
                target.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end))
    end

    local sg = Instance.new("ScreenGui")
    sg:SetAttribute("BROA_GUI", true)
    sg.Parent = Services.CoreGui
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true

    sg.Destroying:Connect(function()
        State.flingToken = (State.flingToken or 0) + 1
        Fn.clearEsp()
        Fn.stopView()
        Fn.stopLoopGoto()
        Fn.stopLoopFling()
        Fn.stopLoopFlingAll()
        if State.playerStats.Gravity.Enabled then
            workspace.Gravity = State.originalGravity
            State.playerStats.Gravity.Enabled = false
        end
        local currentPlayer = Services.Players.LocalPlayer
        local currentCharacter = currentPlayer and currentPlayer.Character
        local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
        if currentHumanoid then
            local defaults = State.savedHumanoidDefaults[currentHumanoid]
            if defaults then
                pcall(function()
                    currentHumanoid.WalkSpeed = defaults.WalkSpeed
                    currentHumanoid.UseJumpPower = defaults.UseJumpPower
                    currentHumanoid.JumpPower = defaults.JumpPower
                    currentHumanoid.JumpHeight = defaults.JumpHeight
                end)
            end
        end
        if State.render3DConn and State.render3DConn.Connected then
            State.render3DConn:Disconnect()
        end
        if UI.SurfaceGui3D and UI.SurfaceGui3D.Parent then
            UI.SurfaceGui3D:Destroy()
        end
        if UI.Part3D and UI.Part3D.Parent then
            UI.Part3D:Destroy()
        end
        for _, conn in ipairs(State.connections) do
            if conn.Connected then conn:Disconnect() end
        end
        for _, conn in ipairs(State.teamConns) do
            if conn.Connected then conn:Disconnect() end
        end
        table.clear(State.connections)
        table.clear(State.teamConns)
        for _, group in ipairs({State.fnHudConns or {}, State.fnHpConns or {}}) do
            for _, conn in ipairs(group) do
                if conn and conn.Connected then pcall(function() conn:Disconnect() end) end
            end
            table.clear(group)
        end
    end)

    UI.ScreenGui = sg

    task.spawn(function()
        while UI.ScreenGui and UI.ScreenGui.Parent do
            local lp = Services.Players.LocalPlayer
            local myRoot = lp and Fn.getRoot(lp)
            for uid, entry in pairs(State.espEntries) do
                local plr = entry.Player
                if not plr or not plr.Parent or plr == lp then
                    destroyEspEntry(entry)
                    State.espEntries[uid] = nil
                elseif plr.Character then
                    local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChildWhichIsA("BasePart")
                    if entry.Highlight then entry.Highlight.Adornee = plr.Character end
                    if entry.Billboard then
                        entry.Billboard.Adornee = head
                    elseif head then
                        entry = createEspEntry(plr) or entry
                    end
                    if entry.Label then
                    local parts = { plr.DisplayName or plr.Name }
                    if State.espTeamEnabled then
                        table.insert(parts, plr.Team and plr.Team.Name or "No Team")
                    end
                    if State.espHealthEnabled then
                        local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                        if hum then
                            table.insert(parts, string.format("%d/%d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5)))
                        end
                    end
                    if State.espDistanceEnabled and myRoot then
                        local tRoot = Fn.getRoot(plr)
                        if tRoot then
                            local dist = math.floor((tRoot.Position - myRoot.Position).Magnitude + 0.5)
                            table.insert(parts, tostring(dist) .. " studs")
                        end
                    end
                    entry.Label.Text = table.concat(parts, " | ")
                    end
                end
            end
            task.wait(0.25)
        end
    end)

    local nBox = Instance.new("Frame")
    nBox.Name = "NotificationStack"
    nBox.Parent = sg
    nBox.AnchorPoint = Vector2.new(1, 1)
    nBox.Position = UDim2.new(1, -24, 1, -24)
    nBox.Size = UDim2.new(0, 260, 0, 320)
    nBox.BackgroundTransparency = 1
    nBox.BorderSizePixel = 0
    nBox.ZIndex = 30
    nBox.Active = false
    UI.NotifContainer = nBox

    local nLayout = Instance.new("UIListLayout")
    nLayout.Parent = nBox
    nLayout.SortOrder = Enum.SortOrder.LayoutOrder
    nLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    nLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    nLayout.Padding = UDim.new(0, 8)

    local notifOrder = 0
    Fn.notify = function(titleText, subText, accentKey, duration)
        local t = State.activeTheme
        local dur = duration or 2.2
        local accentCol = t[accentKey or "AccentCyan"] or t.AccentPrimary
        local hasSub = (type(subText) == "string" and #subText > 0)
        local h = hasSub and 56 or 40

        notifOrder = notifOrder + 1

        local slot = Instance.new("Frame")
        slot.Name = "NotifSlot"
        slot.LayoutOrder = notifOrder
        slot.Parent = nBox
        slot.Size = UDim2.new(1, 0, 0, h)
        slot.BackgroundTransparency = 1
        slot.BorderSizePixel = 0
        slot.ZIndex = 30

        local card = Instance.new("CanvasGroup")
        card.Parent = slot
        card.AnchorPoint = Vector2.new(1, 0.5)
        card.Position = UDim2.new(1, 90, 0.5, 0)
        card.Size = UDim2.new(1, 0, 1, 0)
        card.BackgroundColor3 = t.CardBg
        card.BackgroundTransparency = 0.04
        card.GroupTransparency = 1
        card.BorderSizePixel = 0
        card.ZIndex = 31
        Fn.addCorner(card, 12)
        Fn.addSheen(card, Cfg.SHEEN_CARD)

        local border = Instance.new("Frame")
        border.Parent = slot
        border.AnchorPoint = Vector2.new(1, 0.5)
        border.Position = card.Position
        border.Size = UDim2.new(1, 0, 1, 0)
        border.BackgroundTransparency = 1
        border.BorderSizePixel = 0
        border.ZIndex = 32
        Fn.addCorner(border, 12)
        local nStroke = Fn.addStroke(border, accentCol, 1, 1.4)

        local dot = Instance.new("Frame")
        dot.Parent = card
        dot.AnchorPoint = Vector2.new(0, 0.5)
        dot.Position = UDim2.new(0, 14, 0.5, 0)
        dot.Size = UDim2.new(0, 9, 0, 9)
        dot.BackgroundColor3 = accentCol
        dot.BorderSizePixel = 0
        dot.ZIndex = 32
        Fn.addCorner(dot, "pill")

        local title = Instance.new("TextLabel")
        title.Parent = card
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 32, 0, hasSub and 8 or 0)
        title.Size = UDim2.new(1, -44, 0, hasSub and 18 or h)
        title.Font = Enum.Font.GothamBold
        title.Text = tostring(titleText or "")
        title.TextSize = 13
        title.TextColor3 = t.TextPrimary
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 32

        if hasSub then
            local sub = Instance.new("TextLabel")
            sub.Parent = card
            sub.BackgroundTransparency = 1
            sub.Position = UDim2.new(0, 32, 0, 28)
            sub.Size = UDim2.new(1, -44, 0, 18)
            sub.Font = Enum.Font.GothamMedium
            sub.Text = subText
            sub.TextSize = 11
            sub.TextColor3 = t.TextSecondary
            sub.TextXAlignment = Enum.TextXAlignment.Left
            sub.TextTruncate = Enum.TextTruncate.AtEnd
            sub.ZIndex = 32
        end

        local prog = Instance.new("Frame")
        prog.Parent = card
        prog.AnchorPoint = Vector2.new(0, 1)
        prog.Position = UDim2.new(0, 10, 1, -2)
        prog.Size = UDim2.new(1, -20, 0, 2)
        prog.BackgroundColor3 = accentCol
        prog.BackgroundTransparency = 0.2
        prog.BorderSizePixel = 0
        prog.ZIndex = 32
        Fn.addCorner(prog, "pill")

        local inInfo = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        Services.TweenService:Create(card, inInfo, {
            Position = UDim2.new(1, 0, 0.5, 0),
            GroupTransparency = 0,
        }):Play()
        Services.TweenService:Create(border, inInfo, {
            Position = UDim2.new(1, 0, 0.5, 0),
        }):Play()
        Services.TweenService:Create(nStroke, TweenInfo.new(0.24), {
            Transparency = 0.28,
        }):Play()
        Services.TweenService:Create(prog, TweenInfo.new(dur, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 0, 2),
        }):Play()

        task.delay(dur, function()
            if not slot or not slot.Parent then return end
            local outInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
            Services.TweenService:Create(card, outInfo, {
                Position = UDim2.new(1, 90, 0.5, 0),
                GroupTransparency = 1,
            }):Play()
            Services.TweenService:Create(border, outInfo, {
                Position = UDim2.new(1, 90, 0.5, 0),
            }):Play()
            Services.TweenService:Create(nStroke, outInfo, { Transparency = 1 }):Play()
            task.delay(0.25, function()
                if slot and slot.Parent then slot:Destroy() end
            end)
        end)
    end
end)

-- ============================================
-- 2) FULL JSON CONFIG STORAGE ("Broa_Gui")
-- ============================================
scope(function()
    function Fn.resolveConfigPath()
        if type(makefolder) == "function" and type(isfolder) == "function" then
            pcall(function()
                if not isfolder(Cfg.CONFIG_FOLDER) then
                    makefolder(Cfg.CONFIG_FOLDER)
                end
            end)
            State.activeConfigPath = Cfg.CONFIG_FILE
            return Cfg.CONFIG_FILE
        end
        State.activeConfigPath = Cfg.FALLBACK_FILE
        return Cfg.FALLBACK_FILE
    end

    function Fn.saveConfig(themeOverride, forceSave)
        if not forceSave and not State.saveConfigEnabled then return false end
        if type(writefile) ~= "function" then return false end
        local path = Fn.resolveConfigPath()
        local payload = {
            saveConfig        = State.saveConfigEnabled,
            saveTheme         = State.saveThemeEnabled,
            autoExecute       = State.autoExecuteEnabled,
            theme             = themeOverride or (State.saveThemeEnabled and State.currentThemeName or "Default"),
            autoScaleEnabled  = State.autoScaleEnabled,
            manualScale       = State.manualScale,
            keybindsEnabled   = State.keybindsEnabled,
            toggleKey         = State.toggleKey and State.toggleKey.Name or "RightShift",
            antiAfkEnabled    = State.antiAfkEnabled,
            mode3DEnabled     = State.mode3DEnabled,
            followCam3D       = State.followCam3D,
            espTeamEnabled    = State.espTeamEnabled,
            espDistanceEnabled= State.espDistanceEnabled,
            espHealthEnabled  = State.espHealthEnabled,
            toggleA           = State.toggleA,
            espContrast       = State.espContrast,
            espVisibility     = State.espVisibility,
            espColor          = {
                math.floor(State.espColor.R * 255 + 0.5),
                math.floor(State.espColor.G * 255 + 0.5),
                math.floor(State.espColor.B * 255 + 0.5),
            },
            highPingHopEnabled  = State.highPingHopEnabled,
            highPingHopMaxTries = State.highPingHopMaxTries,
            highPingHopCooldown = State.highPingHopCooldown,
            highPingHopTries    = State.highPingHopTries,
            highPingHopLastTs   = State.highPingHopLastTs,
            highPingBadServers      = State.highPingBadServers,
            highPingLastMatchmakeId = State.highPingLastMatchmakeId,
        }
        local encOk, encoded = pcall(function()
            return Services.HttpService:JSONEncode(payload)
        end)
        if not encOk or not encoded then return false end
        return pcall(writefile, path, encoded)
    end

    function Fn.loadConfig()
        if not State.hasFileApi then return end
        local path = Fn.resolveConfigPath()
        local existsOk, exists = pcall(isfile, path)
        if existsOk and exists then
            local readOk, raw = pcall(readfile, path)
            if readOk and type(raw) == "string" and #raw > 0 then
                local decOk, data = pcall(function()
                    return Services.HttpService:JSONDecode(raw)
                end)
                if decOk and type(data) == "table" then
                    if type(data.saveConfig) == "boolean" then State.saveConfigEnabled = data.saveConfig end
                    if type(data.saveTheme) == "boolean" then State.saveThemeEnabled = data.saveTheme end
                    if type(data.autoExecute) == "boolean" then State.autoExecuteEnabled = data.autoExecute end
                    if State.saveThemeEnabled and type(data.theme) == "string" and Themes.Presets[data.theme] then
                        State.currentThemeName = data.theme
                    end
                    if type(data.autoScaleEnabled) == "boolean" then State.autoScaleEnabled = data.autoScaleEnabled end
                    if type(data.manualScale) == "number" then
                        State.manualScale = math.clamp(data.manualScale, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
                    end
                    if type(data.keybindsEnabled) == "boolean" then State.keybindsEnabled = data.keybindsEnabled end
                    if type(data.toggleKey) == "string" then
                        local okK, kc = pcall(function() return Enum.KeyCode[data.toggleKey] end)
                        if okK and kc then State.toggleKey = kc end
                    end
                    if type(data.antiAfkEnabled) == "boolean" then State.antiAfkEnabled = data.antiAfkEnabled end
                    if type(data.mode3DEnabled) == "boolean" then State.mode3DEnabled = data.mode3DEnabled end
                    if type(data.followCam3D) == "boolean" then State.followCam3D = data.followCam3D end
                    if type(data.espTeamEnabled) == "boolean" then State.espTeamEnabled = data.espTeamEnabled end
                    if type(data.espDistanceEnabled) == "boolean" then State.espDistanceEnabled = data.espDistanceEnabled end
                    if type(data.espHealthEnabled) == "boolean" then State.espHealthEnabled = data.espHealthEnabled end
                    if type(data.toggleA) == "boolean" then State.toggleA = data.toggleA end
                    if type(data.espContrast) == "number" then
                        State.espContrast = math.clamp(data.espContrast, 0, 1)
                    end
                    if type(data.espVisibility) == "number" then
                        State.espVisibility = math.clamp(data.espVisibility, 0, 1)
                    end
                    if type(data.espColor) == "table" and #data.espColor >= 3 then
                        State.espColor = Color3.fromRGB(
                            math.clamp(tonumber(data.espColor[1]) or 78, 0, 255),
                            math.clamp(tonumber(data.espColor[2]) or 218, 0, 255),
                            math.clamp(tonumber(data.espColor[3]) or 255, 0, 255)
                        )
                    end
                    if type(data.highPingHopEnabled) == "boolean" then
                        State.highPingHopEnabled = data.highPingHopEnabled
                    end
                    if type(data.highPingHopMaxTries) == "number" then
                        State.highPingHopMaxTries = math.clamp(math.floor(data.highPingHopMaxTries + 0.5), 1, 10)
                    end
                    if type(data.highPingHopCooldown) == "number" then
                        State.highPingHopCooldown = math.clamp(math.floor(data.highPingHopCooldown * 10 + 0.5) / 10, 0.5, 10)
                    end
                    if type(data.highPingHopTries) == "number" then
                        State.highPingHopTries = math.max(0, math.floor(data.highPingHopTries))
                    end
                    if type(data.highPingHopLastTs) == "number" then
                        State.highPingHopLastTs = data.highPingHopLastTs
                    end
                    if type(data.highPingBadServers) == "table" then
                        local cleaned = {}
                        for _, id in ipairs(data.highPingBadServers) do
                            if type(id) == "string" and id ~= "" then
                                table.insert(cleaned, id)
                            end
                        end
                        while #cleaned > 30 do
                            table.remove(cleaned, 1)
                        end
                        State.highPingBadServers = cleaned
                    end
                    if type(data.highPingLastMatchmakeId) == "string" then
                        State.highPingLastMatchmakeId = data.highPingLastMatchmakeId
                    end
                end
            end
        else
            Fn.saveConfig(State.currentThemeName, true)
        end
    end

    Fn.loadConfig()
    if not State.saveConfigEnabled then
        State.saveThemeEnabled = false
    end
    if not State.autoExecuteEnabled then
        State.highPingHopEnabled = false
    end
    State.activeTheme = Themes.Presets[State.currentThemeName]
end)

-- ============================================
-- 3) 4 SCREEN-EDGE LINES + 4 SEAMLESS CORNERS
-- ============================================
scope(function()
    local edgeFade = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 0.00),
        NumberSequenceKeypoint.new(0.20, 0.25),
        NumberSequenceKeypoint.new(0.55, 0.72),
        NumberSequenceKeypoint.new(1.00, 1.00),
    })

    local function samplePalette(t)
        local pal = State.activeTheme.EdgePalette
        local count = #pal
        local scaled = (t % 1) * count
        local i = math.floor(scaled) + 1
        local nextI = (i % count) + 1
        return pal[i]:Lerp(pal[nextI], scaled - math.floor(scaled))
    end

    local function makeSegmentSequence(startPhase)
        return ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, samplePalette(startPhase + 0.000)),
            ColorSequenceKeypoint.new(0.25, samplePalette(startPhase + 0.0625)),
            ColorSequenceKeypoint.new(0.50, samplePalette(startPhase + 0.125)),
            ColorSequenceKeypoint.new(0.75, samplePalette(startPhase + 0.1875)),
            ColorSequenceKeypoint.new(1.00, samplePalette(startPhase + 0.250)),
        })
    end

    local function makeEdge(name, anchor, pos, size, colorRot, fadeRot, phaseOffset)
        local group = Instance.new("CanvasGroup")
        group.Name = name
        group.Parent = UI.ScreenGui
        group.AnchorPoint = anchor
        group.Position = pos
        group.Size = size
        group.BackgroundTransparency = 1
        group.BorderSizePixel = 0
        group.GroupTransparency = 0
        group.ZIndex = Cfg.EDGE_BASE_ZINDEX
        group.Active = false

        local fadeGrad = Instance.new("UIGradient")
        fadeGrad.Rotation = fadeRot
        fadeGrad.Transparency = edgeFade
        fadeGrad.Parent = group

        local fill = Instance.new("Frame")
        fill.Name = "ColorFill"
        fill.Parent = group
        fill.Size = UDim2.new(1, 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        fill.BackgroundTransparency = 0
        fill.BorderSizePixel = 0
        fill.Active = false

        local colorGrad = Instance.new("UIGradient")
        colorGrad.Rotation = colorRot
        colorGrad.Color = makeSegmentSequence(phaseOffset)
        colorGrad.Parent = fill

        table.insert(State.edgeItems, {
            Group = group,
            ColorGradient = colorGrad,
            PhaseOffset = phaseOffset,
        })
    end

    local function makeCorner(name, anchor, pos, rotA, rotB, phaseOffset)
        local group = Instance.new("CanvasGroup")
        group.Name = name
        group.Parent = UI.ScreenGui
        group.AnchorPoint = anchor
        group.Position = pos
        group.Size = UDim2.new(0, Cfg.EDGE_THICKNESS, 0, Cfg.EDGE_THICKNESS)
        group.BackgroundTransparency = 1
        group.BorderSizePixel = 0
        group.GroupTransparency = 0
        group.ZIndex = Cfg.EDGE_BASE_ZINDEX
        group.Active = false

        local initCol = samplePalette(phaseOffset)

        local layerA = Instance.new("Frame")
        layerA.Parent = group
        layerA.Size = UDim2.new(1, 0, 1, 0)
        layerA.BackgroundColor3 = initCol
        layerA.BorderSizePixel = 0
        layerA.Active = false

        local gradA = Instance.new("UIGradient")
        gradA.Rotation = rotA
        gradA.Transparency = edgeFade
        gradA.Parent = layerA

        local layerB = Instance.new("Frame")
        layerB.Parent = group
        layerB.Size = UDim2.new(1, 0, 1, 0)
        layerB.BackgroundColor3 = initCol
        layerB.BorderSizePixel = 0
        layerB.Active = false

        local gradB = Instance.new("UIGradient")
        gradB.Rotation = rotB
        gradB.Transparency = edgeFade
        gradB.Parent = layerB

        table.insert(State.cornerItems, {
            Group = group,
            LayerA = layerA,
            LayerB = layerB,
            PhaseOffset = phaseOffset,
        })
    end

    local th = Cfg.EDGE_THICKNESS
    makeEdge("TopEdge",    Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), UDim2.new(1, -th * 2, 0, th), 0,   90,  0.00)
    makeEdge("RightEdge",  Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0), UDim2.new(0, th, 1, -th * 2), 90,  180, 0.25)
    makeEdge("BottomEdge", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), UDim2.new(1, -th * 2, 0, th), 180, 270, 0.50)
    makeEdge("LeftEdge",   Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0), UDim2.new(0, th, 1, -th * 2), 270, 0,   0.75)

    makeCorner("TopLeftCorner",     Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), 90,  0,   0.00)
    makeCorner("TopRightCorner",    Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), 90,  180, 0.25)
    makeCorner("BottomRightCorner", Vector2.new(1, 1), UDim2.new(1, 0, 1, 0), 270, 180, 0.50)
    makeCorner("BottomLeftCorner",  Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), 270, 0,   0.75)

    if Cfg.FLOW_SPEED > 0 then
        task.spawn(function()
            local phase = 0
            while UI.ScreenGui and UI.ScreenGui.Parent do
                local dt = Services.RunService.Heartbeat:Wait()
                phase = (phase + dt * Cfg.FLOW_SPEED) % 1
                for _, edge in ipairs(State.edgeItems) do
                    edge.ColorGradient.Color = makeSegmentSequence(phase + edge.PhaseOffset)
                end
                for _, corner in ipairs(State.cornerItems) do
                    local col = samplePalette(phase + corner.PhaseOffset)
                    corner.LayerA.BackgroundColor3 = col
                    corner.LayerB.BackgroundColor3 = col
                end
            end
        end)
    end

    task.spawn(function()
        local tw = TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        while UI.ScreenGui and UI.ScreenGui.Parent do
            for _, edge in ipairs(State.edgeItems) do
                Services.TweenService:Create(edge.Group, tw, { GroupTransparency = 0.20 }):Play()
            end
            for _, corner in ipairs(State.cornerItems) do
                Services.TweenService:Create(corner.Group, tw, { GroupTransparency = 0.20 }):Play()
            end
            task.wait(1.8)
            for _, edge in ipairs(State.edgeItems) do
                Services.TweenService:Create(edge.Group, tw, { GroupTransparency = 0.00 }):Play()
            end
            for _, corner in ipairs(State.cornerItems) do
                Services.TweenService:Create(corner.Group, tw, { GroupTransparency = 0.00 }):Play()
            end
            task.wait(1.8)
        end
    end)
end)

-- ============================================
-- 4) ANIMATED NUMBER-JUMP COUNTER
-- ============================================
scope(function()
    function Fn.setJumpingNumber(label, targetNum, formatFn, accentColor)
        local st = State.numJumpStates[label]
        if not st then
            local scaleObj = label:FindFirstChildOfClass("UIScale")
            if not scaleObj then
                scaleObj = Instance.new("UIScale")
                scaleObj.Scale = 1
                scaleObj.Parent = label
            end
            st = { Value = nil, BasePos = label.Position, Scale = scaleObj, Token = 0 }
            State.numJumpStates[label] = st
        end

        if st.Value == targetNum then
            label.Text = formatFn(targetNum)
            return
        end

        local startNum = st.Value
        st.Value = targetNum
        st.Token = st.Token + 1
        local myToken = st.Token
        local bp = st.BasePos
        local upPos = UDim2.new(bp.X.Scale, bp.X.Offset, bp.Y.Scale, bp.Y.Offset - 10)

        Services.TweenService:Create(label, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = upPos,
            TextColor3 = accentColor or State.activeTheme.AccentCyan,
        }):Play()
        Services.TweenService:Create(st.Scale, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Scale = 1.09,
        }):Play()

        if startNum == nil then
            label.Text = formatFn(targetNum)
        else
            task.spawn(function()
                local duration = 0.26
                local elapsed = 0
                while elapsed < duration and label and label.Parent and st.Token == myToken do
                    elapsed = elapsed + Services.RunService.Heartbeat:Wait()
                    local alpha = math.clamp(elapsed / duration, 0, 1)
                    local eased = 1 - (1 - alpha) ^ 3
                    label.Text = formatFn(math.floor(startNum + (targetNum - startNum) * eased + 0.5))
                end
                if label and label.Parent and st.Token == myToken then
                    label.Text = formatFn(targetNum)
                end
            end)
        end

        task.delay(0.12, function()
            if not label or not label.Parent or st.Token ~= myToken then return end
            Services.TweenService:Create(label, TweenInfo.new(0.28, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
                Position = bp,
                TextColor3 = State.activeTheme.TextPrimary,
            }):Play()
            Services.TweenService:Create(st.Scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = 1,
            }):Play()
        end)
    end
end)

-- ============================================
-- 5) WINDOW WRAPPER (NATIVE UICORNER) & AUTO SCALE
-- ============================================
scope(function()
    local r = Cfg.WINDOW_CORNER_RADIUS
    local t = State.activeTheme

    local wrap = Instance.new("Frame")
    wrap.Name = "BroaWindow"
    wrap.Parent = UI.ScreenGui
    wrap.AnchorPoint = Vector2.new(0.5, 0.5)
    wrap.Position = Cfg.POS_CENTER
    wrap.Size = Cfg.SIZE_NORMAL
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.ZIndex = 1
    wrap.Active = false
    UI.WindowWrapper = wrap

    local bloom = Instance.new("Frame")
    bloom.Name = "DragBloom"
    bloom.Parent = wrap
    bloom.AnchorPoint = Vector2.new(0.5, 0.5)
    bloom.Position = UDim2.new(0.5, 0, 0.5, 0)
    bloom.Size = UDim2.new(1, 6, 1, 6)
    bloom.BackgroundColor3 = t.DragOutline
    bloom.BackgroundTransparency = 1
    bloom.BorderSizePixel = 0
    bloom.ZIndex = 1
    bloom.Active = false
    Fn.addCorner(bloom, r + 6)
    UI.DragBloom = bloom

    local ring = Instance.new("Frame")
    ring.Name = "DragRing"
    ring.Parent = wrap
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.new(0.5, 0, 0.5, 0)
    ring.Size = UDim2.new(1, 2, 1, 2)
    ring.BackgroundTransparency = 1
    ring.BorderSizePixel = 0
    ring.ZIndex = 1
    ring.Active = false
    Fn.addCorner(ring, r + 3)
    UI.DragRing = ring

    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 2
    ringStroke.Color = t.DragOutline
    ringStroke.Transparency = 1
    ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ringStroke.LineJoinMode = Enum.LineJoinMode.Round
    ringStroke.Parent = ring
    UI.DragRingStroke = ringStroke

    local main = Instance.new("CanvasGroup")
    main.Name = "MainFrame"
    main.Parent = wrap
    main.Size = UDim2.new(1, 0, 1, 0)
    main.BackgroundColor3 = t.WindowBg
    main.BackgroundTransparency = t.WindowTrans
    main.GroupTransparency = 1
    main.BorderSizePixel = 0
    main.Active = true
    main.ZIndex = 2
    Fn.addCorner(main, r)
    Fn.addSheen(main, Cfg.SHEEN_WINDOW)
    UI.MainFrame = main

    local mainBorder = Instance.new("Frame")
    mainBorder.Name = "MainBorder"
    mainBorder.Parent = wrap
    mainBorder.Size = UDim2.new(1, 0, 1, 0)
    mainBorder.BackgroundTransparency = 1
    mainBorder.BorderSizePixel = 0
    mainBorder.ZIndex = 3
    mainBorder.Active = false
    Fn.addCorner(mainBorder, r)

    local mainStroke = Instance.new("UIStroke")
    mainStroke.Thickness = 1.6
    mainStroke.Color = Color3.fromRGB(255, 255, 255)
    mainStroke.Transparency = 0.56
    mainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    mainStroke.LineJoinMode = Enum.LineJoinMode.Round
    mainStroke.Parent = mainBorder
    UI.MainStroke = mainStroke

    local strokeGrad = Instance.new("UIGradient")
    strokeGrad.Rotation = 135
    strokeGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, t.StrokeA),
        ColorSequenceKeypoint.new(0.5, t.StrokeB),
        ColorSequenceKeypoint.new(1.0, t.StrokeC),
    })
    strokeGrad.Parent = mainStroke
    UI.MainStrokeGrad = strokeGrad

    function Fn.setDragOutlineState(active)
        local info = TweenInfo.new(active and 0.28 or 0.34, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        Services.TweenService:Create(UI.MainStroke, info, {
            Thickness = active and 3.4 or 1.6,
            Transparency = active and 0.14 or 0.56,
        }):Play()
        Services.TweenService:Create(UI.DragRing, info, {
            Size = active and UDim2.new(1, 10, 1, 10) or UDim2.new(1, 2, 1, 2),
        }):Play()
        Services.TweenService:Create(UI.DragRingStroke, info, {
            Thickness = active and 5.5 or 2,
            Transparency = active and 0.62 or 1,
        }):Play()
        Services.TweenService:Create(UI.DragBloom, info, {
            Size = active and UDim2.new(1, 22, 1, 22) or UDim2.new(1, 6, 1, 6),
            BackgroundTransparency = active and 0.86 or 1,
        }):Play()
    end

    local uiScale = Instance.new("UIScale")
    uiScale.Parent = wrap
    uiScale.Scale = 1
    UI.UIScale = uiScale

    local animScale = Instance.new("NumberValue")
    animScale.Value = 0.90
    animScale.Parent = wrap
    UI.AnimScaleVal = animScale

    function Fn.applyCombinedScale()
        UI.UIScale.Scale = State.currentBaseScale * UI.AnimScaleVal.Value
    end

    function Fn.computeAutoScale()
        local cam = workspace.CurrentCamera
        if not cam then return Cfg.BASE_SCALE end
        return math.clamp(cam.ViewportSize.Y / Cfg.REF_VIEWPORT_HEIGHT, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
    end

    function Fn.refreshUIScale()
        if State.autoScaleEnabled then
            State.currentBaseScale = Fn.computeAutoScale()
        else
            State.currentBaseScale = math.clamp(State.manualScale, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
        end
        Fn.applyCombinedScale()
        for _, cb in ipairs(State.onScaleChanged) do
            cb(State.currentBaseScale)
        end
    end

    Fn.track(animScale:GetPropertyChangedSignal("Value"):Connect(Fn.applyCombinedScale))
    Fn.refreshUIScale()

    local function bindCamera()
        if State.cameraConn and State.cameraConn.Connected then
            State.cameraConn:Disconnect()
        end
        Fn.refreshUIScale()
        if workspace.CurrentCamera then
            if UI.Part3D and UI.Part3D.Parent then
                UI.Part3D.Parent = workspace.CurrentCamera
            end
            State.cameraConn = Fn.track(
                workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fn.refreshUIScale)
            )
        end
    end
    bindCamera()
    Fn.track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
end)

-- ============================================
-- 6) NATIVE UICORNER RESIZE HANDLES & BOTTOM DRAG BAR
-- ============================================
scope(function()
    local gap   = Cfg.CURVE_GAP
    local thick = Cfg.CURVE_THICKNESS
    local rest  = Cfg.CURVE_REST_TRANS
    local boxSz = 44
    local pad   = gap + thick

    local function makeHandle(side)
        local isRight = (side == "Right")

        local hitbox = Instance.new("TextButton")
        hitbox.Name = "ResizeCurve_" .. side
        hitbox.Parent = UI.WindowWrapper
        hitbox.AnchorPoint = Vector2.new(isRight and 1 or 0, 1)
        hitbox.Position = isRight and UDim2.new(1, pad, 1, pad) or UDim2.new(0, -pad, 1, pad)
        hitbox.Size = UDim2.new(0, boxSz, 0, boxSz)
        hitbox.BackgroundTransparency = 1
        hitbox.Text = ""
        hitbox.AutoButtonColor = false
        hitbox.ClipsDescendants = true
        hitbox.ZIndex = 9
        hitbox.Active = true

        local arcFrame = Instance.new("Frame")
        arcFrame.Parent = hitbox
        arcFrame.AnchorPoint = Vector2.new(isRight and 1 or 0, 1)
        arcFrame.Position = isRight and UDim2.new(1, -thick, 1, -thick) or UDim2.new(0, thick, 1, -thick)
        arcFrame.Size = UDim2.new(0, 74, 0, 74)
        arcFrame.BackgroundTransparency = 1
        arcFrame.BorderSizePixel = 0
        arcFrame.ZIndex = 9
        arcFrame.Active = false
        Fn.addCorner(arcFrame, Cfg.WINDOW_CORNER_RADIUS + gap)

        local arcStroke = Instance.new("UIStroke")
        arcStroke.Color = State.activeTheme.CurveColor
        arcStroke.Transparency = rest
        arcStroke.Thickness = thick
        arcStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        arcStroke.Parent = arcFrame

        local function setActive(active)
            local info = TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            Services.TweenService:Create(arcStroke, info, {
                Transparency = active and 0.05 or rest,
                Color = active and Color3.fromRGB(255, 255, 255) or State.activeTheme.CurveColor,
            }):Play()
        end

        local thisDragging, rStartMouse, rStartW, rStartH, rStartPos, rDragInput = false, nil, 0, 0, nil, nil

        hitbox.MouseEnter:Connect(function()
            if not thisDragging then setActive(true) end
        end)
        hitbox.MouseLeave:Connect(function()
            if not thisDragging then setActive(false) end
        end)

        hitbox.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                thisDragging = true
                State.resizing = true
                State.maximized = false
                setActive(true)
                Fn.setDragOutlineState(true)

                local scale = math.max(UI.UIScale.Scale, 0.1)
                rStartMouse = input.Position
                rStartW = UI.WindowWrapper.AbsoluteSize.X / scale
                rStartH = UI.WindowWrapper.AbsoluteSize.Y / scale
                rStartPos = State.targetWindowPos

                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        thisDragging = false
                        State.resizing = false
                        setActive(false)
                        Fn.setDragOutlineState(false)
                    end
                end)
            end
        end)

        hitbox.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
                rDragInput = input
            end
        end)

        Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
            if not thisDragging or (rDragInput and input ~= rDragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement) then
                return
            end
            local scale = math.max(UI.UIScale.Scale, 0.1)
            local vp = State.mode3DEnabled and Cfg.CANVAS_3D
                or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720))
            local maxW = math.max(Cfg.MIN_WIN_W, (vp.X * 0.94) / scale)
            local maxH = math.max(Cfg.MIN_WIN_H, (vp.Y * 0.92) / scale)

            local delta = input.Position - rStartMouse
            local rawW = isRight and (rStartW + delta.X / scale) or (rStartW - delta.X / scale)
            local rawH = rStartH + delta.Y / scale
            local newW = math.clamp(rawW, Cfg.MIN_WIN_W, maxW)
            local newH = math.clamp(rawH, Cfg.MIN_WIN_H, maxH)

            UI.WindowWrapper.Size = UDim2.new(0, math.floor(newW + 0.5), 0, math.floor(newH + 0.5))

            local shiftX = (isRight and 1 or -1) * ((newW - rStartW) * scale) * 0.5
            local shiftY = ((newH - rStartH) * scale) * 0.5
            State.targetWindowPos = UDim2.new(
                rStartPos.X.Scale, rStartPos.X.Offset + shiftX,
                rStartPos.Y.Scale, rStartPos.Y.Offset + shiftY
            )
            UI.WindowWrapper.Position = State.targetWindowPos
            Fn.onSizeUpdated()
        end))

        table.insert(State.resizeHandles, {
            Hitbox = hitbox,
            Stroke = arcStroke,
        })
    end

    makeHandle("Right")
    makeHandle("Left")

    local bHit = Instance.new("TextButton")
    bHit.Name = "BottomDragBar"
    bHit.Parent = UI.WindowWrapper
    bHit.AnchorPoint = Vector2.new(0.5, 0.5)
    bHit.Position = UDim2.new(0.5, 0, 1, gap + (thick * 0.5))
    bHit.Size = UDim2.new(0, 152, 0, 24)
    bHit.BackgroundTransparency = 1
    bHit.Text = ""
    bHit.AutoButtonColor = false
    bHit.ZIndex = 9
    bHit.Active = true
    UI.BottomDragHitbox = bHit

    local bLine = Instance.new("Frame")
    bLine.Name = "Line"
    bLine.Parent = bHit
    bLine.AnchorPoint = Vector2.new(0.5, 0.5)
    bLine.Position = UDim2.new(0.5, 0, 0.5, 0)
    bLine.Size = UDim2.new(0, 114, 0, thick)
    bLine.BackgroundColor3 = State.activeTheme.CurveColor
    bLine.BackgroundTransparency = rest
    bLine.BorderSizePixel = 0
    bLine.ZIndex = 9
    bLine.Active = false
    Fn.addCorner(bLine, "pill")
    UI.BottomDragLine = bLine

    function Fn.setBottomBarActive(active)
        local info = TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        Services.TweenService:Create(UI.BottomDragLine, info, {
            Size = active and UDim2.new(0, 134, 0, thick + 1) or UDim2.new(0, 114, 0, thick),
            BackgroundTransparency = active and 0.05 or rest,
            BackgroundColor3 = active and Color3.fromRGB(255, 255, 255) or State.activeTheme.CurveColor,
        }):Play()
    end

    bHit.MouseEnter:Connect(function()
        if not State.bottomBarDragging then Fn.setBottomBarActive(true) end
    end)
    bHit.MouseLeave:Connect(function()
        if not State.bottomBarDragging then Fn.setBottomBarActive(false) end
    end)

    function Fn.setHandlesVisible(visible)
        for _, h in ipairs(State.resizeHandles) do
            h.Hitbox.Visible = visible
        end
        UI.BottomDragHitbox.Visible = visible
    end
end)

-- ============================================
-- 7) SUBTLE AMBIENT BOKEH LAYER
-- ============================================
scope(function()
    local layer = Instance.new("Frame")
    layer.Parent = UI.MainFrame
    layer.Size = UDim2.new(1, 0, 1, 0)
    layer.BackgroundTransparency = 1
    layer.BorderSizePixel = 0
    layer.ClipsDescendants = true
    layer.ZIndex = 1
    layer.Active = false
    Fn.addCorner(layer, Cfg.WINDOW_CORNER_RADIUS)

    local function spawnCircle()
        local orbs = State.activeTheme.OrbColors
        local circle = Instance.new("Frame")
        circle.Parent = layer
        circle.BackgroundColor3 = orbs[math.random(1, #orbs)]
        circle.BorderSizePixel = 0
        circle.BackgroundTransparency = 1
        circle.ZIndex = 1
        circle.Active = false

        local sz = math.random(60, 155)
        circle.Size = UDim2.new(0, sz, 0, sz)
        local px, py = math.random(0, 90) / 100, math.random(0, 90) / 100
        circle.Position = UDim2.new(px, 0, py, 0)
        Fn.addCorner(circle, "pill")

        local dx, dy = math.random(-38, 38), math.random(-38, 38)
        local peak = 1 - (math.random(4, 8) / 100)
        local life = 7

        Services.TweenService:Create(circle, TweenInfo.new(life * 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            BackgroundTransparency = peak,
        }):Play()

        local absW = math.max(UI.MainFrame.AbsoluteSize.X, 1)
        local absH = math.max(UI.MainFrame.AbsoluteSize.Y, 1)
        Services.TweenService:Create(circle, TweenInfo.new(life, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
            Position = UDim2.new(px + dx / absW, 0, py + dy / absH, 0),
        }):Play()

        task.delay(life * 0.5, function()
            if circle and circle.Parent then
                Services.TweenService:Create(circle, TweenInfo.new(life * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                    BackgroundTransparency = 1,
                }):Play()
            end
        end)
        task.delay(life + 0.5, function()
            if circle and circle.Parent then circle:Destroy() end
        end)
    end

    task.spawn(function()
        while UI.MainFrame and UI.MainFrame.Parent do
            spawnCircle()
            task.wait(0.95)
        end
    end)
end)

-- ============================================
-- 8) SIDEBAR, TRAFFIC LIGHTS & RIGHT TOOLBAR
-- ============================================
scope(function()
    local inset = Cfg.INSET
    local th = Cfg.TOOLBAR_H
    local sScale = Cfg.SIDEBAR_SCALE
    local t = State.activeTheme

    local sb = Instance.new("Frame")
    sb.Name = "Sidebar"
    sb.Parent = UI.MainFrame
    sb.Position = UDim2.new(0, inset, 0, inset)
    sb.Size = UDim2.new(sScale, -inset, 1, -inset * 2)
    sb.BackgroundColor3 = t.SidebarBg
    sb.BackgroundTransparency = t.SidebarTrans
    sb.BorderSizePixel = 0
    sb.ZIndex = 2
    sb.Active = false
    Fn.addCorner(sb, Cfg.PANEL_CORNER_RADIUS)
    UI.SidebarStroke = Fn.addStroke(sb, t.CardStroke, t.StrokeTrans, 1.3)
    UI.Sidebar = sb

    local cluster = Instance.new("Frame")
    cluster.Name = "TrafficLights"
    cluster.Parent = sb
    cluster.Position = UDim2.new(0, 12, 0, 0)
    cluster.Size = UDim2.new(0, 76, 0, th)
    cluster.BackgroundTransparency = 1
    cluster.ZIndex = 5
    cluster.Active = false

    local function makeLight(name, color, glyph, xOff)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.Parent = cluster
        btn.AnchorPoint = Vector2.new(0.5, 0.5)
        btn.Position = UDim2.new(0, xOff + 8, 0.5, 0)
        btn.Size = UDim2.new(0, 15, 0, 15)
        btn.BackgroundColor3 = color
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold
        btn.Text = glyph
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(35, 12, 12)
        btn.TextTransparency = 0.65
        btn.ZIndex = 6
        Fn.addCorner(btn, "pill")
        table.insert(State.trafficGlyphs, btn)
        return btn
    end

    UI.CloseBtn = makeLight("CloseBtn", Cfg.TRAFFIC_COLORS.Red,    "x", 0)
    UI.MinBtn   = makeLight("MinBtn",   Cfg.TRAFFIC_COLORS.Yellow, "-", 23)
    UI.MaxBtn   = makeLight("MaxBtn",   Cfg.TRAFFIC_COLORS.Green,  "+", 46)

    local function setTrafficHover(hovered, activeBtn)
        local targetTrans = hovered and 0.08 or 0.65
        for _, b in ipairs(State.trafficGlyphs) do
            local targetSz = (hovered and b == activeBtn) and UDim2.new(0, 17, 0, 17) or UDim2.new(0, 15, 0, 15)
            Services.TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                TextTransparency = targetTrans,
                Size = targetSz,
            }):Play()
        end
    end

    for _, b in ipairs(State.trafficGlyphs) do
        b.MouseEnter:Connect(function() setTrafficHover(true, b) end)
        b.MouseLeave:Connect(function() setTrafficHover(false, nil) end)
        b.MouseButton1Down:Connect(function()
            Services.TweenService:Create(b, TweenInfo.new(0.08), { Size = UDim2.new(0, 13, 0, 13) }):Play()
        end)
        b.MouseButton1Up:Connect(function()
            Services.TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 17, 0, 17) }):Play()
        end)
    end

    local sec = Instance.new("TextLabel")
    sec.Parent = sb
    sec.BackgroundTransparency = 1
    sec.Position = UDim2.new(0, 14, 0, th + 2)
    sec.Size = UDim2.new(1, -28, 0, 16)
    sec.Font = Enum.Font.GothamBold
    sec.Text = "WORKSPACE"
    sec.TextSize = 10
    sec.TextColor3 = t.TextSecondary
    sec.TextTransparency = 0.12
    sec.TextXAlignment = Enum.TextXAlignment.Left
    sec.ZIndex = 3
    sec.Active = false
    UI.SidebarSection = sec

    local tScroll = Instance.new("ScrollingFrame")
    tScroll.Parent = sb
    tScroll.Position = UDim2.new(0, 0, 0, th + 22)
    tScroll.Size = UDim2.new(1, 0, 1, -(th + 58))
    tScroll.BackgroundTransparency = 1
    tScroll.BorderSizePixel = 0
    tScroll.ScrollBarThickness = 2
    tScroll.ScrollBarImageColor3 = t.TextSecondary
    tScroll.ScrollBarImageTransparency = 0.65
    tScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    tScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    tScroll.ZIndex = 3
    UI.TabScroll = tScroll

    local tLayout = Instance.new("UIListLayout")
    tLayout.Parent = tScroll
    tLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tLayout.Padding = UDim.new(0, 5)
    tLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    Fn.addPadding(tScroll, 7, 7, 2, 8)

    local footer = Instance.new("Frame")
    footer.Parent = sb
    footer.AnchorPoint = Vector2.new(0, 1)
    footer.Position = UDim2.new(0, 10, 1, -10)
    footer.Size = UDim2.new(1, -20, 0, 28)
    footer.BackgroundColor3 = t.CardBg
    footer.BackgroundTransparency = 0.16
    footer.BorderSizePixel = 0
    footer.ZIndex = 3
    footer.Active = false
    Fn.addCorner(footer, 10)
    UI.FooterStroke = Fn.addStroke(footer, t.CardStroke, t.StrokeTrans, 1.3)
    UI.SidebarFooter = footer

    local fDot = Instance.new("Frame")
    fDot.Parent = footer
    fDot.AnchorPoint = Vector2.new(0, 0.5)
    fDot.Position = UDim2.new(0, 10, 0.5, 0)
    fDot.Size = UDim2.new(0, 7, 0, 7)
    fDot.BackgroundColor3 = t.AccentGreen
    fDot.BorderSizePixel = 0
    fDot.ZIndex = 4
    fDot.Active = false
    Fn.addCorner(fDot, "pill")
    UI.FooterDot = fDot

    local fText = Instance.new("TextLabel")
    fText.Parent = footer
    fText.BackgroundTransparency = 1
    fText.Position = UDim2.new(0, 23, 0, 0)
    fText.Size = UDim2.new(1, -28, 1, 0)
    fText.Font = Enum.Font.GothamSemibold
    fText.Text = "Broa | Online"
    fText.TextSize = 11
    fText.TextColor3 = t.TextPrimary
    fText.TextXAlignment = Enum.TextXAlignment.Left
    fText.ZIndex = 4
    fText.Active = false
    UI.FooterText = fText

    task.spawn(function()
        local tw = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        while UI.FooterDot and UI.FooterDot.Parent do
            Services.TweenService:Create(UI.FooterDot, tw, { BackgroundTransparency = 0.55 }):Play()
            task.wait(1.2)
            Services.TweenService:Create(UI.FooterDot, tw, { BackgroundTransparency = 0.0 }):Play()
            task.wait(1.2)
        end
    end)

    local right = Instance.new("Frame")
    right.Name = "RightPanel"
    right.Parent = UI.MainFrame
    right.Position = UDim2.new(sScale, inset, 0, inset)
    right.Size = UDim2.new(1 - sScale, -inset * 2, 1, -inset * 2)
    right.BackgroundTransparency = 1
    right.BorderSizePixel = 0
    right.ZIndex = 2
    right.Active = false
    UI.RightPanel = right

    local bar = Instance.new("Frame")
    bar.Name = "Toolbar"
    bar.Parent = right
    bar.Size = UDim2.new(1, 0, 0, th)
    bar.BackgroundColor3 = t.ToolbarBg
    bar.BackgroundTransparency = t.ToolbarTrans
    bar.BorderSizePixel = 0
    bar.ZIndex = 3
    bar.Active = true
    Fn.addCorner(bar, Cfg.PANEL_CORNER_RADIUS)
    UI.ToolbarStroke = Fn.addStroke(bar, t.CardStroke, t.StrokeTrans, 1.3)
    UI.TitleBar = bar

    local activeTitle = Instance.new("TextLabel")
    activeTitle.Parent = bar
    activeTitle.BackgroundTransparency = 1
    activeTitle.Position = UDim2.new(0, 16, 0, 0)
    activeTitle.Size = UDim2.new(0.45, 0, 1, 0)
    activeTitle.Font = Enum.Font.GothamBold
    activeTitle.Text = "Main"
    activeTitle.TextSize = 16
    activeTitle.TextColor3 = t.TextPrimary
    activeTitle.TextXAlignment = Enum.TextXAlignment.Left
    activeTitle.ZIndex = 4
    activeTitle.Active = false
    UI.ActiveTabTitle = activeTitle

    local clk = Instance.new("TextLabel")
    clk.Parent = bar
    clk.BackgroundTransparency = 1
    clk.AnchorPoint = Vector2.new(1, 0.5)
    clk.Position = UDim2.new(1, -94, 0.5, 0)
    clk.Size = UDim2.new(0, 56, 0, 24)
    clk.Font = Enum.Font.GothamSemibold
    clk.Text = os.date("%H:%M")
    clk.TextSize = 12
    clk.TextColor3 = t.TextSecondary
    clk.TextXAlignment = Enum.TextXAlignment.Right
    clk.ZIndex = 4
    clk.Active = false
    UI.ClockLabel = clk

    task.spawn(function()
        while UI.ClockLabel and UI.ClockLabel.Parent do
            UI.ClockLabel.Text = os.date("%H:%M")
            task.wait(5)
        end
    end)

    local badge = Instance.new("Frame")
    badge.Parent = bar
    badge.AnchorPoint = Vector2.new(1, 0.5)
    badge.Position = UDim2.new(1, -12, 0.5, 0)
    badge.Size = UDim2.new(0, 72, 0, 26)
    badge.BackgroundColor3 = t.AccentPrimary
    badge.BackgroundTransparency = 0.16
    badge.BorderSizePixel = 0
    badge.ZIndex = 4
    badge.Active = false
    Fn.addCorner(badge, "pill")
    UI.BrandBadge = badge

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Parent = badge
    titleLbl.BackgroundTransparency = 1
    titleLbl.Size = UDim2.new(1, 0, 1, 0)
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.Text = "Broa"
    titleLbl.TextSize = 12
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLbl.ZIndex = 5
    titleLbl.Active = false
    UI.TitleLabel = titleLbl

    local holder = Instance.new("Frame")
    holder.Name = "ContentHolder"
    holder.Parent = right
    holder.Position = UDim2.new(0, -3, 0, th + 7)
    holder.Size = UDim2.new(1, 6, 1, -(th + 4))
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.ClipsDescendants = true
    holder.ZIndex = 2
    holder.Active = false
    Fn.addPadding(holder, 3, 3, 3, 3)
    UI.ContentHolder = holder
end)

-- ============================================
-- 9) DYNAMIC NESTED TAB SYSTEM
-- ============================================
scope(function()
    function Fn.createTab(name, iconStyle, depth, order, expandable)
        local t = State.activeTheme
        local indent = (depth or 0) * 12

        local btn = Instance.new("TextButton")
        btn.LayoutOrder = order or (#State.allTabs + 1)
        btn.Parent = UI.TabScroll
        btn.Size = UDim2.new(1, -indent, 0, (depth and depth > 0) and 32 or 36)
        btn.BackgroundColor3 = t.AccentPrimary
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.ZIndex = 4
        Fn.addCorner(btn, 10)

        local ind = Instance.new("Frame")
        ind.Parent = btn
        ind.AnchorPoint = Vector2.new(0, 0.5)
        ind.Position = UDim2.new(0, 5, 0.5, 0)
        ind.Size = UDim2.new(0, 3, 0, 0)
        ind.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        ind.BackgroundTransparency = 0.05
        ind.BorderSizePixel = 0
        ind.ZIndex = 5
        ind.Active = false
        Fn.addCorner(ind, "pill")

        local iconParts = {}
        local iconStrokes = {}

        if iconStyle == "player" then
            local wrapIcon = Instance.new("Frame")
            wrapIcon.Parent = btn
            wrapIcon.AnchorPoint = Vector2.new(0, 0.5)
            wrapIcon.Position = UDim2.new(0, 12, 0.5, 0)
            wrapIcon.Size = UDim2.new(0, 11, 0, 12)
            wrapIcon.BackgroundTransparency = 1
            wrapIcon.ZIndex = 5
            wrapIcon.Active = false

            local head = Instance.new("Frame")
            head.Parent = wrapIcon
            head.AnchorPoint = Vector2.new(0.5, 0)
            head.Position = UDim2.new(0.5, 0, 0, 0)
            head.Size = UDim2.new(0, 5, 0, 5)
            head.BackgroundColor3 = t.TextSecondary
            head.BorderSizePixel = 0
            head.ZIndex = 5
            head.Active = false
            Fn.addCorner(head, "pill")

            local body = Instance.new("Frame")
            body.Parent = wrapIcon
            body.AnchorPoint = Vector2.new(0.5, 1)
            body.Position = UDim2.new(0.5, 0, 1, 0)
            body.Size = UDim2.new(0, 10, 0, 5)
            body.BackgroundColor3 = t.TextSecondary
            body.BorderSizePixel = 0
            body.ZIndex = 5
            body.Active = false
            Fn.addCorner(body, "pill")

            table.insert(iconParts, head)
            table.insert(iconParts, body)
        elseif iconStyle == "cube" then
            local cubeWrap = Instance.new("Frame")
            cubeWrap.Parent = btn
            cubeWrap.AnchorPoint = Vector2.new(0, 0.5)
            cubeWrap.Position = UDim2.new(0, 12, 0.5, 0)
            cubeWrap.Size = UDim2.new(0, 11, 0, 11)
            cubeWrap.BackgroundTransparency = 1
            cubeWrap.ZIndex = 5
            cubeWrap.Active = false

            local backSq = Instance.new("Frame")
            backSq.Parent = cubeWrap
            backSq.Position = UDim2.new(0, 3, 0, 0)
            backSq.Size = UDim2.new(0, 7, 0, 7)
            backSq.BackgroundTransparency = 1
            backSq.BorderSizePixel = 0
            backSq.ZIndex = 5
            Fn.addCorner(backSq, 2)
            local s1 = Fn.addStroke(backSq, t.TextSecondary, 0.30, 1.4)

            local frontSq = Instance.new("Frame")
            frontSq.Parent = cubeWrap
            frontSq.Position = UDim2.new(0, 0, 0, 3)
            frontSq.Size = UDim2.new(0, 7, 0, 7)
            frontSq.BackgroundTransparency = 1
            frontSq.BorderSizePixel = 0
            frontSq.ZIndex = 6
            Fn.addCorner(frontSq, 2)
            local s2 = Fn.addStroke(frontSq, t.TextSecondary, 0.05, 1.5)

            table.insert(iconStrokes, s1)
            table.insert(iconStrokes, s2)
        elseif iconStyle == "server" then
            local srvWrap = Instance.new("Frame")
            srvWrap.Parent = btn
            srvWrap.AnchorPoint = Vector2.new(0, 0.5)
            srvWrap.Position = UDim2.new(0, 12, 0.5, 0)
            srvWrap.Size = UDim2.new(0, 11, 0, 11)
            srvWrap.BackgroundTransparency = 1
            srvWrap.ZIndex = 5
            srvWrap.Active = false

            local box = Instance.new("Frame")
            box.Parent = srvWrap
            box.AnchorPoint = Vector2.new(0.5, 0.5)
            box.Position = UDim2.new(0.5, 0, 0.5, 0)
            box.Size = UDim2.new(0, 10, 0, 10)
            box.BackgroundTransparency = 1
            box.BorderSizePixel = 0
            box.ZIndex = 5
            box.Active = false
            Fn.addCorner(box, 2)
            local boxStroke = Fn.addStroke(box, t.TextSecondary, 0.05, 1.4)

            local divider = Instance.new("Frame")
            divider.Parent = box
            divider.AnchorPoint = Vector2.new(0, 0.5)
            divider.Position = UDim2.new(0, 0, 0.5, 0)
            divider.Size = UDim2.new(1, 0, 0, 1)
            divider.BackgroundColor3 = t.TextSecondary
            divider.BorderSizePixel = 0
            divider.ZIndex = 6
            divider.Active = false

            local dotTop = Instance.new("Frame")
            dotTop.Parent = box
            dotTop.Position = UDim2.new(0, 2, 0, 1)
            dotTop.Size = UDim2.new(0, 2, 0, 2)
            dotTop.BackgroundColor3 = t.TextSecondary
            dotTop.BorderSizePixel = 0
            dotTop.ZIndex = 6
            dotTop.Active = false
            Fn.addCorner(dotTop, "pill")

            local dotBot = Instance.new("Frame")
            dotBot.Parent = box
            dotBot.Position = UDim2.new(0, 2, 0, 7)
            dotBot.Size = UDim2.new(0, 2, 0, 2)
            dotBot.BackgroundColor3 = t.TextSecondary
            dotBot.BorderSizePixel = 0
            dotBot.ZIndex = 6
            dotBot.Active = false
            Fn.addCorner(dotBot, "pill")

            table.insert(iconStrokes, boxStroke)
            table.insert(iconParts, divider)
            table.insert(iconParts, dotTop)
            table.insert(iconParts, dotBot)
        elseif iconStyle == "main" then
            local gridWrap = Instance.new("Frame")
            gridWrap.Parent = btn
            gridWrap.AnchorPoint = Vector2.new(0, 0.5)
            gridWrap.Position = UDim2.new(0, 12, 0.5, 0)
            gridWrap.Size = UDim2.new(0, 10, 0, 10)
            gridWrap.BackgroundTransparency = 1
            gridWrap.ZIndex = 5
            gridWrap.Active = false

            local coords = {
                {0, 0}, {6, 0}, 
                {0, 6}, {6, 6}, 
            }
            for _, pos in ipairs(coords) do
                local cell = Instance.new("Frame")
                cell.Parent = gridWrap
                cell.Position = UDim2.new(0, pos[1], 0, pos[2])
                cell.Size = UDim2.new(0, 4, 0, 4)
                cell.BackgroundColor3 = t.TextSecondary
                cell.BorderSizePixel = 0
                cell.ZIndex = 5
                cell.Active = false
                Fn.addCorner(cell, 1)
                table.insert(iconParts, cell)
            end

        elseif iconStyle == "players" then
            local grpWrap = Instance.new("Frame")
            grpWrap.Parent = btn
            grpWrap.AnchorPoint = Vector2.new(0, 0.5)
            grpWrap.Position = UDim2.new(0, 12, 0.5, 0)
            grpWrap.Size = UDim2.new(0, 12, 0, 11)
            grpWrap.BackgroundTransparency = 1
            grpWrap.ZIndex = 5
            grpWrap.Active = false

            local backHead = Instance.new("Frame")
            backHead.Parent = grpWrap
            backHead.Position = UDim2.new(0, 8, 0, 2)
            backHead.Size = UDim2.new(0, 3, 0, 3)
            backHead.BackgroundColor3 = t.TextSecondary
            backHead.BackgroundTransparency = 0.45
            backHead.BorderSizePixel = 0
            backHead.ZIndex = 5
            backHead.Active = false
            Fn.addCorner(backHead, "pill")

            local backBody = Instance.new("Frame")
            backBody.Parent = grpWrap
            backBody.Position = UDim2.new(0, 7, 0, 6)
            backBody.Size = UDim2.new(0, 5, 0, 4)
            backBody.BackgroundColor3 = t.TextSecondary
            backBody.BackgroundTransparency = 0.45
            backBody.BorderSizePixel = 0
            backBody.ZIndex = 5
            backBody.Active = false
            Fn.addCorner(backBody, "pill")

            local frontHead = Instance.new("Frame")
            frontHead.Parent = grpWrap
            frontHead.Position = UDim2.new(0, 2, 0, 1)
            frontHead.Size = UDim2.new(0, 4, 0, 4)
            frontHead.BackgroundColor3 = t.TextSecondary
            frontHead.BorderSizePixel = 0
            frontHead.ZIndex = 6
            frontHead.Active = false
            Fn.addCorner(frontHead, "pill")

            local frontBody = Instance.new("Frame")
            frontBody.Parent = grpWrap
            frontBody.Position = UDim2.new(0, 0, 0, 6)
            frontBody.Size = UDim2.new(0, 8, 0, 4)
            frontBody.BackgroundColor3 = t.TextSecondary
            frontBody.BorderSizePixel = 0
            frontBody.ZIndex = 6
            frontBody.Active = false
            Fn.addCorner(frontBody, "pill")

            table.insert(iconParts, backHead)
            table.insert(iconParts, backBody)
            table.insert(iconParts, frontHead)
            table.insert(iconParts, frontBody)

        elseif iconStyle == "sliders" then
            local slWrap = Instance.new("Frame")
            slWrap.Parent = btn
            slWrap.AnchorPoint = Vector2.new(0, 0.5)
            slWrap.Position = UDim2.new(0, 12, 0.5, 0)
            slWrap.Size = UDim2.new(0, 11, 0, 10)
            slWrap.BackgroundTransparency = 1
            slWrap.ZIndex = 5
            slWrap.Active = false

            local rows = {
                { y = 2, knobX = 2 },
                { y = 8, knobX = 6 },
            }
            for _, r in ipairs(rows) do
                local track = Instance.new("Frame")
                track.Parent = slWrap
                track.AnchorPoint = Vector2.new(0, 0.5)
                track.Position = UDim2.new(0, 0, 0, r.y)
                track.Size = UDim2.new(1, 0, 0, 2)
                track.BackgroundColor3 = t.TextSecondary
                track.BackgroundTransparency = 0.45
                track.BorderSizePixel = 0
                track.ZIndex = 5
                track.Active = false
                Fn.addCorner(track, "pill")

                local knob = Instance.new("Frame")
                knob.Parent = slWrap
                knob.AnchorPoint = Vector2.new(0, 0.5)
                knob.Position = UDim2.new(0, r.knobX, 0, r.y)
                knob.Size = UDim2.new(0, 4, 0, 4)
                knob.BackgroundColor3 = t.TextSecondary
                knob.BorderSizePixel = 0
                knob.ZIndex = 6
                knob.Active = false
                Fn.addCorner(knob, "pill")

                table.insert(iconParts, track)
                table.insert(iconParts, knob)
            end

        elseif iconStyle == "settings" then
            local gearWrap = Instance.new("Frame")
            gearWrap.Parent = btn
            gearWrap.AnchorPoint = Vector2.new(0, 0.5)
            gearWrap.Position = UDim2.new(0, 12, 0.5, 0)
            gearWrap.Size = UDim2.new(0, 11, 0, 11)
            gearWrap.BackgroundTransparency = 1
            gearWrap.ZIndex = 5
            gearWrap.Active = false

            local ring = Instance.new("Frame")
            ring.Parent = gearWrap
            ring.AnchorPoint = Vector2.new(0.5, 0.5)
            ring.Position = UDim2.new(0.5, 0, 0.5, 0)
            ring.Size = UDim2.new(0, 5, 0, 5)
            ring.BackgroundTransparency = 1
            ring.BorderSizePixel = 0
            ring.ZIndex = 6
            ring.Active = false
            Fn.addCorner(ring, "pill")
            local ringStroke = Fn.addStroke(ring, t.TextSecondary, 0.05, 1.6)
            table.insert(iconStrokes, ringStroke)

            for deg = 0, 315, 45 do
                local rad = math.rad(deg)
                local tooth = Instance.new("Frame")
                tooth.Parent = gearWrap
                tooth.AnchorPoint = Vector2.new(0.5, 0.5)
                tooth.Position = UDim2.new(
                    0.5, math.floor(math.cos(rad) * 4.2 + 0.5),
                    0.5, math.floor(math.sin(rad) * 4.2 + 0.5)
                )
                tooth.Size = UDim2.new(0, 2, 0, 2)
                tooth.Rotation = deg
                tooth.BackgroundColor3 = t.TextSecondary
                tooth.BorderSizePixel = 0
                tooth.ZIndex = 5
                tooth.Active = false
                table.insert(iconParts, tooth)
            end

        elseif iconStyle == "user" then
            local cardWrap = Instance.new("Frame")
            cardWrap.Parent = btn
            cardWrap.AnchorPoint = Vector2.new(0, 0.5)
            cardWrap.Position = UDim2.new(0, 12, 0.5, 0)
            cardWrap.Size = UDim2.new(0, 11, 0, 9)
            cardWrap.BackgroundTransparency = 1
            cardWrap.BorderSizePixel = 0
            cardWrap.ZIndex = 5
            cardWrap.Active = false
            Fn.addCorner(cardWrap, 2)
            local cardStroke = Fn.addStroke(cardWrap, t.TextSecondary, 0.05, 1.3)
            table.insert(iconStrokes, cardStroke)

            local avatarDot = Instance.new("Frame")
            avatarDot.Parent = cardWrap
            avatarDot.AnchorPoint = Vector2.new(0, 0.5)
            avatarDot.Position = UDim2.new(0, 2, 0.5, 0)
            avatarDot.Size = UDim2.new(0, 3, 0, 3)
            avatarDot.BackgroundColor3 = t.TextSecondary
            avatarDot.BorderSizePixel = 0
            avatarDot.ZIndex = 6
            avatarDot.Active = false
            Fn.addCorner(avatarDot, "pill")

            local line1 = Instance.new("Frame")
            line1.Parent = cardWrap
            line1.Position = UDim2.new(0, 6, 0, 2)
            line1.Size = UDim2.new(0, 3, 0, 1)
            line1.BackgroundColor3 = t.TextSecondary
            line1.BorderSizePixel = 0
            line1.ZIndex = 6
            line1.Active = false

            local line2 = Instance.new("Frame")
            line2.Parent = cardWrap
            line2.Position = UDim2.new(0, 6, 0, 5)
            line2.Size = UDim2.new(0, 2, 0, 1)
            line2.BackgroundColor3 = t.TextSecondary
            line2.BorderSizePixel = 0
            line2.ZIndex = 6
            line2.Active = false

            table.insert(iconParts, avatarDot)
            table.insert(iconParts, line1)
            table.insert(iconParts, line2)

        elseif iconStyle == "info" then
            local infoWrap = Instance.new("Frame")
            infoWrap.Parent = btn
            infoWrap.AnchorPoint = Vector2.new(0, 0.5)
            infoWrap.Position = UDim2.new(0, 12, 0.5, 0)
            infoWrap.Size = UDim2.new(0, 10, 0, 10)
            infoWrap.BackgroundTransparency = 1
            infoWrap.BorderSizePixel = 0
            infoWrap.ZIndex = 5
            infoWrap.Active = false
            Fn.addCorner(infoWrap, "pill")
            local infoStroke = Fn.addStroke(infoWrap, t.TextSecondary, 0.05, 1.4)
            table.insert(iconStrokes, infoStroke)

            local iDot = Instance.new("Frame")
            iDot.Parent = infoWrap
            iDot.AnchorPoint = Vector2.new(0.5, 0)
            iDot.Position = UDim2.new(0.5, 0, 0, 2)
            iDot.Size = UDim2.new(0, 2, 0, 2)
            iDot.BackgroundColor3 = t.TextSecondary
            iDot.BorderSizePixel = 0
            iDot.ZIndex = 6
            iDot.Active = false
            Fn.addCorner(iDot, "pill")

            local iStem = Instance.new("Frame")
            iStem.Parent = infoWrap
            iStem.AnchorPoint = Vector2.new(0.5, 0)
            iStem.Position = UDim2.new(0.5, 0, 0, 5)
            iStem.Size = UDim2.new(0, 2, 0, 3)
            iStem.BackgroundColor3 = t.TextSecondary
            iStem.BorderSizePixel = 0
            iStem.ZIndex = 6
            iStem.Active = false
            Fn.addCorner(iStem, "pill")

            table.insert(iconParts, iDot)
            table.insert(iconParts, iStem)

        elseif iconStyle == "serverCfg" then
            local togWrap = Instance.new("Frame")
            togWrap.Parent = btn
            togWrap.AnchorPoint = Vector2.new(0, 0.5)
            togWrap.Position = UDim2.new(0, 12, 0.5, 0)
            togWrap.Size = UDim2.new(0, 11, 0, 7)
            togWrap.BackgroundTransparency = 1
            togWrap.BorderSizePixel = 0
            togWrap.ZIndex = 5
            togWrap.Active = false
            Fn.addCorner(togWrap, "pill")
            local togStroke = Fn.addStroke(togWrap, t.TextSecondary, 0.05, 1.4)
            table.insert(iconStrokes, togStroke)

            local knob = Instance.new("Frame")
            knob.Parent = togWrap
            knob.AnchorPoint = Vector2.new(1, 0.5)
            knob.Position = UDim2.new(1, -2, 0.5, 0)
            knob.Size = UDim2.new(0, 3, 0, 3)
            knob.BackgroundColor3 = t.TextSecondary
            knob.BorderSizePixel = 0
            knob.ZIndex = 6
            knob.Active = false
            Fn.addCorner(knob, "pill")
            table.insert(iconParts, knob)
        else
            local dot = Instance.new("Frame")
            dot.Parent = btn
            dot.AnchorPoint = Vector2.new(0, 0.5)
            dot.Position = UDim2.new(0, 13, 0.5, 0)
            dot.Size = UDim2.new(0, (depth and depth > 0) and 6 or 8, 0, (depth and depth > 0) and 6 or 8)
            dot.BackgroundColor3 = t.TextSecondary
            dot.BackgroundTransparency = (iconStyle == "ring") and 1 or 0.05
            dot.BorderSizePixel = 0
            dot.ZIndex = 5
            dot.Active = false
            Fn.addCorner(dot, "pill")
            table.insert(iconParts, dot)

            if iconStyle == "ring" then
                local st = Instance.new("UIStroke")
                st.Thickness = 2
                st.Color = t.TextSecondary
                st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                st.Parent = dot
                table.insert(iconStrokes, st)
            end
        end

        local lbl = Instance.new("TextLabel")
        lbl.Parent = btn
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 28, 0, 0)
        lbl.Size = UDim2.new(1, expandable and -52 or -32, 1, 0)
        lbl.Font = Enum.Font.GothamMedium
        lbl.Text = name
        lbl.TextSize = (depth and depth > 0) and 11.5 or 13
        lbl.TextColor3 = t.TextSecondary
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.ZIndex = 5
        lbl.Active = false

        local arrowBtn = nil
        if expandable then
            arrowBtn = Instance.new("TextButton")
            arrowBtn.Name = "ExpandArrow"
            arrowBtn.Parent = btn
            arrowBtn.AnchorPoint = Vector2.new(1, 0.5)
            arrowBtn.Position = UDim2.new(1, -6, 0.5, 0)
            arrowBtn.Size = UDim2.new(0, 20, 0, 20)
            arrowBtn.BackgroundTransparency = 1
            arrowBtn.BorderSizePixel = 0
            arrowBtn.Font = Enum.Font.GothamBold
            arrowBtn.Text = State.playerSubTabsOpen and "v" or ">"
            arrowBtn.TextSize = 11
            arrowBtn.TextColor3 = t.TextSecondary
            arrowBtn.AutoButtonColor = false
            arrowBtn.ZIndex = 6
        end

        local content = Instance.new("Frame")
        content.Parent = UI.ContentHolder
        content.Size = UDim2.new(1, 0, 1, 0)
        content.BackgroundTransparency = 1
        content.BorderSizePixel = 0
        content.Visible = false
        content.ZIndex = 3
        content.Active = false

        local tab = { Tab = btn, Text = lbl, Content = content, Name = name, Arrow = arrowBtn }

        local function styleState(selected)
            local col = selected and Color3.fromRGB(255, 255, 255) or State.activeTheme.TextSecondary
            Services.TweenService:Create(btn, TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                BackgroundColor3 = State.activeTheme.AccentPrimary,
                BackgroundTransparency = selected and 0.12 or 1,
            }):Play()
            Services.TweenService:Create(lbl, TweenInfo.new(0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                TextColor3 = col,
                Position = UDim2.new(0, selected and 30 or 28, 0, 0),
            }):Play()
            if arrowBtn then
                Services.TweenService:Create(arrowBtn, TweenInfo.new(0.20), { TextColor3 = col }):Play()
            end
            for _, part in ipairs(iconParts) do
                Services.TweenService:Create(part, TweenInfo.new(0.20), { BackgroundColor3 = col }):Play()
            end
            for _, st in ipairs(iconStrokes) do
                Services.TweenService:Create(st, TweenInfo.new(0.20), { Color = col }):Play()
            end
            Services.TweenService:Create(ind, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = UDim2.new(0, 3, 0, selected and 15 or 0),
            }):Play()
            lbl.Font = selected and Enum.Font.GothamSemibold or Enum.Font.GothamMedium
        end

        tab.RefreshTheme = function() styleState(State.currentTab == tab) end

        btn.MouseEnter:Connect(function()
            if State.currentTab ~= tab then
                Services.TweenService:Create(btn, TweenInfo.new(0.15), {
                    BackgroundColor3 = State.activeTheme.CardHover,
                    BackgroundTransparency = 0.45,
                }):Play()
                Services.TweenService:Create(lbl, TweenInfo.new(0.15), {
                    TextColor3 = State.activeTheme.TextPrimary,
                    Position = UDim2.new(0, 31, 0, 0),
                }):Play()
            end
        end)
        btn.MouseLeave:Connect(function()
            if State.currentTab ~= tab then styleState(false) end
        end)

        tab.Select = function()
            if State.currentTab == tab then return end
            State.currentTab = tab
            for _, other in ipairs(State.allTabs) do
                other.RefreshTheme()
                if other ~= tab then other.Content.Visible = false end
            end
            UI.ActiveTabTitle.Text = name
            content.Position = UDim2.new(0, 0, 0, 14)
            content.Visible = true
            Services.TweenService:Create(content, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 0, 0, 0),
            }):Play()
        end

        btn.MouseButton1Click:Connect(tab.Select)
        table.insert(State.allTabs, tab)
        return tab
    end

    UI.MainTab             = Fn.createTab("Main", "main", 0, 1, false)
    UI.PlayerTab           = Fn.createTab("Player", "player", 0, 2, true)
    UI.PlayerUserTab       = Fn.createTab("Player (User)", "user", 1, 3, false)
    UI.PlayerAllTab        = Fn.createTab("Player (All)", "players", 1, 4, false)
    UI.FunctionSettingsTab = Fn.createTab("Function Settings", "sliders", 1, 5, false)
    UI.ServerTab           = Fn.createTab("Server", "server", 0, 6, true)
    UI.ServerInfoTab       = Fn.createTab("Server Info", "info", 1, 7, false)
    UI.ServerSettingsTab   = Fn.createTab("Server Settings", "serverCfg", 1, 8, false)
    UI.SettingsTab         = Fn.createTab("Settings", "settings", 0, 9, false)
    UI.Tab3D               = Fn.createTab("3D", "cube", 0, 10, false)

    local function makePlaceholderCard(parent, titleText, descText)
        local card = Instance.new("Frame")
        card.Parent = parent
        card.Position = UDim2.new(0, 0, 0, 0)
        card.Size = UDim2.new(1, 0, 0, 104)
        card.BackgroundColor3 = State.activeTheme.CardBg
        card.BackgroundTransparency = State.activeTheme.CardTrans
        card.BorderSizePixel = 0
        card.ZIndex = 4
        Fn.addCorner(card, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(card, Cfg.SHEEN_CARD)
        local st = Fn.addStroke(card, State.activeTheme.CardStroke, State.activeTheme.StrokeTrans, 1.3)

        local title = Instance.new("TextLabel")
        title.Parent = card
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 14, 0, 14)
        title.Size = UDim2.new(1, -28, 0, 22)
        title.Font = Enum.Font.GothamBold
        title.Text = titleText
        title.TextSize = 14
        title.TextColor3 = State.activeTheme.TextPrimary
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 5

        local desc = Instance.new("TextLabel")
        desc.Parent = card
        desc.BackgroundTransparency = 1
        desc.Position = UDim2.new(0, 14, 0, 42)
        desc.Size = UDim2.new(1, -28, 0, 42)
        desc.Font = Enum.Font.Gotham
        desc.Text = descText
        desc.TextSize = 11.5
        desc.TextColor3 = State.activeTheme.TextSecondary
        desc.TextWrapped = true
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextYAlignment = Enum.TextYAlignment.Top
        desc.ZIndex = 5

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(card, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(st, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(title, info, { TextColor3 = nt.TextPrimary }):Play()
            Services.TweenService:Create(desc, info, { TextColor3 = nt.TextSecondary }):Play()
        end)
    end

    makePlaceholderCard(UI.PlayerUserTab.Content, "PLAYER (USER)", "User-specific tools will be added here.")
    makePlaceholderCard(UI.ServerInfoTab.Content, "SERVER INFO", "Server details will be added here.")

    scope(function()
        local TS = game:GetService("TeleportService")
        local lp = Services.Players.LocalPlayer
        local t = State.activeTheme

        local cachedServers = {}
        local seenServerIds = {}
        local nextPageCursor = nil
        local sortAscending = false
        local isFetching = false
        local serverRows = {}
        local settingCards = {}

        local listCard = Instance.new("Frame")
        listCard.Name = "ServerListCard"
        listCard.Parent = UI.ServerTab.Content
        listCard.Position = UDim2.new(0, 0, 0, 0)
        listCard.Size = UDim2.new(1, 0, 1, 0)
        listCard.BackgroundColor3 = t.CardBg
        listCard.BackgroundTransparency = t.CardTrans
        listCard.BorderSizePixel = 0
        listCard.ClipsDescendants = true
        listCard.ZIndex = 4
        Fn.addCorner(listCard, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(listCard, Cfg.SHEEN_CARD)
        local listStroke = Fn.addStroke(listCard, t.CardStroke, t.StrokeTrans, 1.3)

        local header = Instance.new("Frame")
        header.Parent = listCard
        header.Position = UDim2.new(0, 10, 0, 8)
        header.Size = UDim2.new(1, -20, 0, 28)
        header.BackgroundTransparency = 1
        header.ZIndex = 5

        local listTitle = Instance.new("TextLabel")
        listTitle.Parent = header
        listTitle.BackgroundTransparency = 1
        listTitle.Size = UDim2.new(0.35, 0, 1, 0)
        listTitle.Font = Enum.Font.GothamBold
        listTitle.Text = "SERVERS (0)"
        listTitle.TextSize = 11.5
        listTitle.TextColor3 = t.TextPrimary
        listTitle.TextXAlignment = Enum.TextXAlignment.Left
        listTitle.TextTruncate = Enum.TextTruncate.AtEnd
        listTitle.ZIndex = 6

        local filterBtn = Instance.new("TextButton")
        filterBtn.Parent = header
        filterBtn.AnchorPoint = Vector2.new(0.5, 0.5)
        filterBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
        filterBtn.Size = UDim2.new(0, 96, 0, 26)
        filterBtn.BackgroundColor3 = t.InputBg
        filterBtn.BackgroundTransparency = 0.06
        filterBtn.BorderSizePixel = 0
        filterBtn.Font = Enum.Font.GothamBold
        filterBtn.Text = "High ↓"
        filterBtn.TextSize = 11
        filterBtn.TextColor3 = t.AccentCyan
        filterBtn.AutoButtonColor = false
        filterBtn.ZIndex = 6
        Fn.addCorner(filterBtn, 8)
        local filterStroke = Fn.addStroke(filterBtn, t.CardStroke, t.StrokeTrans, 1.2)

        local refreshBtn = Instance.new("TextButton")
        refreshBtn.Parent = header
        refreshBtn.AnchorPoint = Vector2.new(1, 0.5)
        refreshBtn.Position = UDim2.new(1, 0, 0.5, 0)
        refreshBtn.Size = UDim2.new(0, 68, 0, 26)
        refreshBtn.BackgroundColor3 = t.AccentCyan
        refreshBtn.BackgroundTransparency = 0.12
        refreshBtn.BorderSizePixel = 0
        refreshBtn.Font = Enum.Font.GothamBold
        refreshBtn.Text = "Refresh"
        refreshBtn.TextSize = 11
        refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        refreshBtn.AutoButtonColor = false
        refreshBtn.ZIndex = 6
        Fn.addCorner(refreshBtn, 8)
        local refreshStroke = Fn.addStroke(refreshBtn, t.BorderLight, 0.56, 1.2)

        local srvScroll = Instance.new("ScrollingFrame")
        srvScroll.Parent = listCard
        srvScroll.Position = UDim2.new(0, 8, 0, 42)
        srvScroll.Size = UDim2.new(1, -16, 1, -90)
        srvScroll.BackgroundTransparency = 1
        srvScroll.BorderSizePixel = 0
        srvScroll.ScrollBarThickness = 2
        srvScroll.ScrollBarImageColor3 = t.TextSecondary
        srvScroll.ScrollBarImageTransparency = 0.6
        srvScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        srvScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        srvScroll.ZIndex = 5

        local srvLayout = Instance.new("UIListLayout")
        srvLayout.Parent = srvScroll
        srvLayout.SortOrder = Enum.SortOrder.LayoutOrder
        srvLayout.Padding = UDim.new(0, 6)
        Fn.addPadding(srvScroll, 2, 4, 2, 4)

        local statusLbl = Instance.new("TextLabel")
        statusLbl.Parent = listCard
        statusLbl.BackgroundTransparency = 1
        statusLbl.Position = UDim2.new(0, 12, 0, 56)
        statusLbl.Size = UDim2.new(1, -24, 0, 26)
        statusLbl.Font = Enum.Font.GothamSemibold
        statusLbl.Text = "Loading servers..."
        statusLbl.TextSize = 11.5
        statusLbl.TextColor3 = t.TextSecondary
        statusLbl.Visible = true
        statusLbl.ZIndex = 6

        local loadMoreBtn = Instance.new("TextButton")
        loadMoreBtn.Name = "LoadMoreServersBtn"
        loadMoreBtn.Parent = listCard
        loadMoreBtn.AnchorPoint = Vector2.new(0, 1)
        loadMoreBtn.Position = UDim2.new(0, 10, 1, -8)
        loadMoreBtn.Size = UDim2.new(1, -20, 0, 32)
        loadMoreBtn.BackgroundColor3 = t.AccentPrimary
        loadMoreBtn.BackgroundTransparency = 0.10
        loadMoreBtn.BorderSizePixel = 0
        loadMoreBtn.Font = Enum.Font.GothamBold
        loadMoreBtn.Text = "Load More Servers"
        loadMoreBtn.TextSize = 11.5
        loadMoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        loadMoreBtn.AutoButtonColor = false
        loadMoreBtn.ZIndex = 6
        Fn.addCorner(loadMoreBtn, 9)
        Fn.addSheen(loadMoreBtn, Cfg.SHEEN_CARD)
        local loadMoreStroke = Fn.addStroke(loadMoreBtn, t.BorderLight, 0.56, 1.2)

        local function updateLoadMoreLabel()
            if isFetching then
                loadMoreBtn.Text = "Loading..."
            elseif nextPageCursor and nextPageCursor ~= "" then
                loadMoreBtn.Text = "Load More Servers"
            else
                loadMoreBtn.Text = "No More Servers"
            end
        end

        local function fetchServerPage(cursor)
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?limit=100"
            if cursor and cursor ~= "" then
                url = url .. "&cursor=" .. Services.HttpService:UrlEncode(cursor)
            end
            local ok, raw = pcall(function()
                return game:HttpGet(url)
            end)
            if not ok or type(raw) ~= "string" then
                return nil, nil
            end
            local decOk, data = pcall(function()
                return Services.HttpService:JSONDecode(raw)
            end)
            if decOk and type(data) == "table" and type(data.data) == "table" then
                return data.data, data.nextPageCursor
            end
            return nil, nil
        end

        local function renderServerList()
            if not srvScroll or not srvScroll.Parent then return end

            for _, child in ipairs(srvScroll:GetChildren()) do
                if child:IsA("Frame") then child:Destroy() end
            end
            table.clear(serverRows)

            table.sort(cachedServers, function(a, b)
                local pa = a.playing or 0
                local pb = b.playing or 0
                if sortAscending then
                    return pa < pb
                else
                    return pa > pb
                end
            end)

            local ct = State.activeTheme
            listTitle.Text = string.format("SERVERS (%d)", #cachedServers)
            statusLbl.Visible = (#cachedServers == 0)
            if #cachedServers == 0 then
                statusLbl.Text = "No public servers found"
                return
            end

            for idx, srv in ipairs(cachedServers) do
                local isCurrent = (srv.id == game.JobId)

                local row = Instance.new("Frame")
                row.LayoutOrder = idx
                row.Parent = srvScroll
                row.Size = UDim2.new(1, 0, 0, 48)
                row.BackgroundColor3 = ct.InputBg
                row.BackgroundTransparency = 0.08
                row.BorderSizePixel = 0
                row.ZIndex = 6
                Fn.addCorner(row, 10)
                local rStroke = Fn.addStroke(row, isCurrent and ct.AccentGreen or ct.CardStroke, isCurrent and 0.25 or ct.StrokeTrans, 1.2)

                local pingTxt = srv.ping and ("  |  " .. tostring(math.floor(srv.ping)) .. " ms") or ""
                local infoLbl = Instance.new("TextLabel")
                infoLbl.Parent = row
                infoLbl.BackgroundTransparency = 1
                infoLbl.Position = UDim2.new(0, 10, 0, 6)
                infoLbl.Size = UDim2.new(1, -86, 0, 18)
                infoLbl.Font = Enum.Font.GothamBold
                infoLbl.Text = string.format("Players: %d/%d%s", srv.playing or 0, srv.maxPlayers or 0, pingTxt)
                infoLbl.TextSize = 11.5
                infoLbl.TextColor3 = ct.TextPrimary
                infoLbl.TextXAlignment = Enum.TextXAlignment.Left
                infoLbl.TextTruncate = Enum.TextTruncate.AtEnd
                infoLbl.ZIndex = 7

                local idLbl = Instance.new("TextLabel")
                idLbl.Parent = row
                idLbl.BackgroundTransparency = 1
                idLbl.Position = UDim2.new(0, 10, 0, 25)
                idLbl.Size = UDim2.new(1, -86, 0, 16)
                idLbl.Font = Enum.Font.GothamMedium
                idLbl.Text = isCurrent and "Job ID: Current Server" or ("Job ID: " .. tostring(srv.id or "N/A"))
                idLbl.TextSize = 10
                idLbl.TextColor3 = isCurrent and ct.AccentGreen or ct.TextSecondary
                idLbl.TextXAlignment = Enum.TextXAlignment.Left
                idLbl.TextTruncate = Enum.TextTruncate.AtEnd
                idLbl.ZIndex = 7

                local jBtn = Instance.new("TextButton")
                jBtn.Parent = row
                jBtn.AnchorPoint = Vector2.new(1, 0.5)
                jBtn.Position = UDim2.new(1, -8, 0.5, 0)
                jBtn.Size = UDim2.new(0, 64, 0, 28)
                jBtn.BackgroundColor3 = isCurrent and Color3.fromRGB(92, 100, 120) or ct.AccentPrimary
                jBtn.BackgroundTransparency = 0.08
                jBtn.BorderSizePixel = 0
                jBtn.Font = Enum.Font.GothamBold
                jBtn.Text = isCurrent and "Here" or "Join"
                jBtn.TextSize = 11
                jBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                jBtn.AutoButtonColor = false
                jBtn.ZIndex = 7
                Fn.addCorner(jBtn, 8)

                jBtn.MouseButton1Click:Connect(function()
                    if isCurrent then
                        Fn.notify("Server", "You are already in this server", "AccentCyan", 1.8)
                        return
                    end
                    Fn.notify("Joining Server", "Teleporting...", "AccentPrimary", 2.0)
                    pcall(function()
                        TS:TeleportToPlaceInstance(game.PlaceId, srv.id, lp)
                    end)
                end)

                table.insert(serverRows, {
                    Row = row, Stroke = rStroke, Info = infoLbl,
                    Id = idLbl, Btn = jBtn, IsCurrent = isCurrent,
                })
            end
        end

        local function refreshServers(silent)
            if isFetching then return end
            isFetching = true
            updateLoadMoreLabel()
            if #cachedServers == 0 then
                statusLbl.Text = "Loading servers..."
                statusLbl.Visible = true
            end

            task.spawn(function()
                local list, cursor = fetchServerPage(nil)
                isFetching = false
                if not list then
                    updateLoadMoreLabel()
                    if not silent then
                        Fn.notify("Refresh Failed", "Could not fetch servers (rate limited?)", "AccentRed", 2.2)
                    end
                    if #cachedServers == 0 then
                        statusLbl.Text = "Failed to load - tap Refresh"
                        statusLbl.Visible = true
                    end
                    return
                end

                table.clear(cachedServers)
                table.clear(seenServerIds)
                nextPageCursor = cursor
                for _, s in ipairs(list) do
                    if s.id and not seenServerIds[s.id] then
                        seenServerIds[s.id] = true
                        table.insert(cachedServers, s)
                    end
                end
                renderServerList()
                updateLoadMoreLabel()
                if not silent then
                    Fn.notify("Refreshed", string.format("Loaded %d public servers", #cachedServers), "AccentGreen", 1.8)
                end
            end)
        end

        local function loadMoreServers()
            if isFetching then return end
            if not nextPageCursor or nextPageCursor == "" then
                Fn.notify("Server List", "No more servers to load", "AccentCyan", 1.8)
                return
            end

            isFetching = true
            updateLoadMoreLabel()

            task.spawn(function()
                local list, cursor = fetchServerPage(nextPageCursor)
                isFetching = false
                if not list then
                    updateLoadMoreLabel()
                    Fn.notify("Load More Failed", "Rate limited - try again later", "AccentRed", 2.0)
                    return
                end

                nextPageCursor = cursor
                local added = 0
                for _, s in ipairs(list) do
                    if s.id and not seenServerIds[s.id] then
                        seenServerIds[s.id] = true
                        table.insert(cachedServers, s)
                        added = added + 1
                    end
                end
                renderServerList()
                updateLoadMoreLabel()
                Fn.notify("Loaded More", string.format("+%d servers (Total %d)", added, #cachedServers), "AccentGreen", 1.8)
            end)
        end

        filterBtn.MouseButton1Click:Connect(function()
            sortAscending = not sortAscending
            filterBtn.Text = sortAscending and "Low ↑" or "High ↓"
            renderServerList()
        end)
        refreshBtn.MouseButton1Click:Connect(function() refreshServers(false) end)
        loadMoreBtn.MouseButton1Click:Connect(loadMoreServers)

        local setScroll = Instance.new("ScrollingFrame")
        setScroll.Parent = UI.ServerSettingsTab.Content
        setScroll.Position = UDim2.new(0, -2, 0, -2)
        setScroll.Size = UDim2.new(1, 4, 1, 4)
        setScroll.BackgroundTransparency = 1
        setScroll.BorderSizePixel = 0
        setScroll.ScrollBarThickness = 2
        setScroll.ScrollBarImageColor3 = t.TextSecondary
        setScroll.ScrollBarImageTransparency = 0.65
        setScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        setScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        setScroll.ZIndex = 3

        local setLayout = Instance.new("UIListLayout")
        setLayout.Parent = setScroll
        setLayout.SortOrder = Enum.SortOrder.LayoutOrder
        setLayout.Padding = UDim.new(0, 8)
        Fn.addPadding(setScroll, 2, 6, 2, 8)

        local function makeSettingActionCard(order, titleText, subText, btnText, accentKey, onClick)
            local card = Instance.new("Frame")
            card.LayoutOrder = order
            card.Parent = setScroll
            card.Size = UDim2.new(1, 0, 0, 56)
            card.BackgroundColor3 = t.CardBg
            card.BackgroundTransparency = t.CardTrans
            card.BorderSizePixel = 0
            card.ClipsDescendants = true
            card.ZIndex = 4
            Fn.addCorner(card, Cfg.CARD_CORNER_RADIUS)
            Fn.addSheen(card, Cfg.SHEEN_CARD)
            local cStroke = Fn.addStroke(card, t.CardStroke, t.StrokeTrans, 1.3)

            local dot = Instance.new("Frame")
            dot.Parent = card
            dot.Position = UDim2.new(0, 14, 0, 14)
            dot.Size = UDim2.new(0, 8, 0, 8)
            dot.BackgroundColor3 = t[accentKey] or t.AccentPrimary
            dot.BorderSizePixel = 0
            dot.ZIndex = 5
            Fn.addCorner(dot, "pill")

            local title = Instance.new("TextLabel")
            title.Parent = card
            title.BackgroundTransparency = 1
            title.Position = UDim2.new(0, 28, 0, 9)
            title.Size = UDim2.new(1, -132, 0, 18)
            title.Font = Enum.Font.GothamBold
            title.Text = titleText
            title.TextSize = 13
            title.TextColor3 = t.TextPrimary
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.ZIndex = 5

            local sub = Instance.new("TextLabel")
            sub.Parent = card
            sub.BackgroundTransparency = 1
            sub.Position = UDim2.new(0, 14, 0, 30)
            sub.Size = UDim2.new(1, -120, 0, 16)
            sub.Font = Enum.Font.Gotham
            sub.Text = subText
            sub.TextSize = 11
            sub.TextColor3 = t.TextSecondary
            sub.TextXAlignment = Enum.TextXAlignment.Left
            sub.TextTruncate = Enum.TextTruncate.AtEnd
            sub.ZIndex = 5

            local btn = Instance.new("TextButton")
            btn.Parent = card
            btn.AnchorPoint = Vector2.new(1, 0.5)
            btn.Position = UDim2.new(1, -12, 0.5, 0)
            btn.Size = UDim2.new(0, 88, 0, 32)
            btn.BackgroundColor3 = t[accentKey] or t.AccentPrimary
            btn.BackgroundTransparency = 0.08
            btn.BorderSizePixel = 0
            btn.Font = Enum.Font.GothamBold
            btn.Text = btnText
            btn.TextSize = 12
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.AutoButtonColor = false
            btn.ZIndex = 6
            Fn.addCorner(btn, Cfg.INPUT_CORNER_RADIUS)
            local bStroke = Fn.addStroke(btn, t.BorderLight, 0.54, 1.2)

            btn.MouseEnter:Connect(function()
                Services.TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundTransparency = 0.0 }):Play()
            end)
            btn.MouseLeave:Connect(function()
                Services.TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundTransparency = 0.08 }):Play()
            end)
            btn.MouseButton1Click:Connect(onClick)

            table.insert(settingCards, {
                Card = card, Stroke = cStroke, Dot = dot,
                Title = title, Sub = sub, Btn = btn, BtnStroke = bStroke, Accent = accentKey,
            })
        end

        makeSettingActionCard(1, "Rejoin", "Reconnect to the current server", "Rejoin", "AccentGreen", function()
            Fn.notify("Rejoining", "Reconnecting to current server...", "AccentGreen", 2.0)
            pcall(function()
                if #Services.Players:GetPlayers() <= 1 then
                    TS:Teleport(game.PlaceId, lp)
                else
                    TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
                end
            end)
        end)

        makeSettingActionCard(2, "Server Hop", "Jump to another available server", "Hop", "AccentPrimary", function()
            Fn.notify("Server Hop", "Searching for another server...", "AccentCyan", 2.0)
            task.spawn(function()
                local pool = cachedServers
                if #pool == 0 then
                    local fetched = fetchServerPage(nil)
                    pool = fetched or {}
                end
                local valid = {}
                for _, s in ipairs(pool) do
                    if s.id and s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 1) then
                        table.insert(valid, s)
                    end
                end
                if #valid > 0 then
                    local pick = valid[math.random(1, #valid)]
                    pcall(function()
                        TS:TeleportToPlaceInstance(game.PlaceId, pick.id, lp)
                    end)
                else
                    pcall(function()
                        TS:Teleport(game.PlaceId, lp)
                    end)
                end
            end)
        end)

        makeSettingActionCard(3, "Leave Game", "Close client or disconnect now", "Leave", "AccentRed", function()
            pcall(function() game:Shutdown() end)
            task.delay(0.3, function()
                pcall(function()
                    if lp then lp:Kick("Left game") end
                end)
            end)
        end)

        scope(function()
            local hpCard = Instance.new("Frame")
            hpCard.LayoutOrder = 4
            hpCard.Parent = setScroll
            hpCard.Size = UDim2.new(1, 0, 0, 134)
            hpCard.BackgroundColor3 = t.CardBg
            hpCard.BackgroundTransparency = t.CardTrans
            hpCard.BorderSizePixel = 0
            hpCard.ClipsDescendants = true
            hpCard.ZIndex = 4
            Fn.addCorner(hpCard, Cfg.CARD_CORNER_RADIUS)
            Fn.addSheen(hpCard, Cfg.SHEEN_CARD)
            local hpStroke = Fn.addStroke(hpCard, t.CardStroke, t.StrokeTrans, 1.3)

            local hpDot = Instance.new("Frame")
            hpDot.Parent = hpCard
            hpDot.Position = UDim2.new(0, 14, 0, 14)
            hpDot.Size = UDim2.new(0, 8, 0, 8)
            hpDot.BackgroundColor3 = t.AccentOrange
            hpDot.BorderSizePixel = 0
            hpDot.ZIndex = 5
            Fn.addCorner(hpDot, "pill")

            local hpTitle = Instance.new("TextLabel")
            hpTitle.Parent = hpCard
            hpTitle.BackgroundTransparency = 1
            hpTitle.Position = UDim2.new(0, 28, 0, 9)
            hpTitle.Size = UDim2.new(1, -94, 0, 18)
            hpTitle.Font = Enum.Font.GothamBold
            hpTitle.Text = "[Join Only] Auto Server Hop When High Ping"
            hpTitle.TextSize = 11.5
            hpTitle.TextColor3 = t.TextPrimary
            hpTitle.TextXAlignment = Enum.TextXAlignment.Left
            hpTitle.TextTruncate = Enum.TextTruncate.AtEnd
            hpTitle.ZIndex = 5

            local hpSub = Instance.new("TextLabel")
            hpSub.Parent = hpCard
            hpSub.BackgroundTransparency = 1
            hpSub.Position = UDim2.new(0, 14, 0, 30)
            hpSub.Size = UDim2.new(1, -94, 0, 16)
            hpSub.Font = Enum.Font.Gotham
            hpSub.Text = "180+ ms on first load | req Auto Execute"
            hpSub.TextSize = 10.5
            hpSub.TextColor3 = t.TextSecondary
            hpSub.TextXAlignment = Enum.TextXAlignment.Left
            hpSub.TextTruncate = Enum.TextTruncate.AtEnd
            hpSub.ZIndex = 5

            local initOn = State.highPingHopEnabled and State.autoExecuteEnabled
            local hpToggle = Instance.new("TextButton")
            hpToggle.Parent = hpCard
            hpToggle.AnchorPoint = Vector2.new(1, 0)
            hpToggle.Position = UDim2.new(1, -14, 0, 14)
            hpToggle.Size = UDim2.new(0, 48, 0, 26)
            hpToggle.BackgroundColor3 = initOn and t.AccentGreen or Color3.fromRGB(92, 100, 120)
            hpToggle.BorderSizePixel = 0
            hpToggle.Text = ""
            hpToggle.AutoButtonColor = false
            hpToggle.ZIndex = 6
            Fn.addCorner(hpToggle, "pill")

            local hpKnob = Instance.new("Frame")
            hpKnob.Parent = hpToggle
            hpKnob.AnchorPoint = Vector2.new(0, 0.5)
            hpKnob.Position = initOn and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
            hpKnob.Size = UDim2.new(0, 20, 0, 20)
            hpKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            hpKnob.BorderSizePixel = 0
            hpKnob.ZIndex = 7
            hpKnob.Active = false
            Fn.addCorner(hpKnob, "pill")

            local function setHpVisual(isOn)
                local info = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                Services.TweenService:Create(hpToggle, info, {
                    BackgroundColor3 = isOn and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120),
                }):Play()
                Services.TweenService:Create(hpKnob, info, {
                    Position = isOn and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                }):Play()
            end

            Fn.syncHighPingHopToggle = function()
                setHpVisual(State.highPingHopEnabled and State.autoExecuteEnabled)
            end

            hpToggle.MouseButton1Click:Connect(function()
                if not State.highPingHopEnabled then
                    if not State.autoExecuteEnabled then
                        State.highPingHopEnabled = false
                        setHpVisual(false)
                        Fn.notify("Auto Execute Required", "Turn on Auto Execute in Settings first", "AccentOrange", 2.5)
                        return
                    end
                    State.highPingHopEnabled = true
                    State.highPingHopTries = 0
                    Fn.notify("High Ping Hop On", "Checks 180+ ms on first join only", "AccentGreen", 2.2)
                else
                    State.highPingHopEnabled = false
                    State.highPingHopTries = 0
                    Fn.notify("High Ping Hop Off", "Disabled join-only high ping hop", "AccentPurple", 1.8)
                end
                setHpVisual(State.highPingHopEnabled)
                Fn.saveConfig(nil, true)
            end)

            local hpInputs = {}
            local function makeHpInputRow(yPos, labelText, defaultText, onCommit)
                local row = Instance.new("Frame")
                row.Parent = hpCard
                row.Position = UDim2.new(0, 14, 0, yPos)
                row.Size = UDim2.new(1, -28, 0, 28)
                row.BackgroundTransparency = 1
                row.ZIndex = 5

                local lbl = Instance.new("TextLabel")
                lbl.Parent = row
                lbl.BackgroundTransparency = 1
                lbl.Size = UDim2.new(1, -86, 1, 0)
                lbl.Font = Enum.Font.GothamSemibold
                lbl.Text = labelText
                lbl.TextSize = 11.5
                lbl.TextColor3 = t.TextSecondary
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 6

                local box = Instance.new("TextBox")
                box.Parent = row
                box.AnchorPoint = Vector2.new(1, 0.5)
                box.Position = UDim2.new(1, 0, 0.5, 0)
                box.Size = UDim2.new(0, 74, 0, 26)
                box.BackgroundColor3 = t.InputBg
                box.BackgroundTransparency = 0.04
                box.BorderSizePixel = 0
                box.Font = Enum.Font.GothamBold
                box.TextSize = 11.5
                box.TextColor3 = t.TextPrimary
                box.PlaceholderColor3 = t.TextSecondary
                box.TextXAlignment = Enum.TextXAlignment.Center
                box.TextYAlignment = Enum.TextYAlignment.Center
                box.ClearTextOnFocus = false
                box.Text = defaultText
                box.PlaceholderText = defaultText
                box.ZIndex = 6
                Fn.addCorner(box, 8)
                local bStroke = Fn.addStroke(box, t.CardStroke, t.StrokeTrans, 1.2)

                box.FocusLost:Connect(function()
                    onCommit(box)
                end)

                table.insert(hpInputs, { Lbl = lbl, Box = box, Stroke = bStroke })
            end

            makeHpInputRow(58, "Max Tries (1 - 10)", tostring(State.highPingHopMaxTries), function(box)
                local cleaned = (box.Text or ""):gsub("%s+", "")
                local raw = tonumber(cleaned)
                if not raw then
                    box.Text = tostring(State.highPingHopMaxTries)
                    Fn.notify("Invalid Tries", "Range is 1 to 10", "AccentOrange", 2.0)
                    return
                end
                local rounded = math.floor(raw + 0.5)
                if rounded < 1 or rounded > 10 then
                    rounded = math.clamp(rounded, 1, 10)
                    Fn.notify("Tries Out of Range", "Clamped to " .. tostring(rounded) .. " (1 - 10)", "AccentOrange", 2.2)
                end
                State.highPingHopMaxTries = rounded
                box.Text = tostring(rounded)
                Fn.saveConfig(nil, true)
            end)

            makeHpInputRow(94, "Hop Cooldown (0.5s - 10s)", tostring(State.highPingHopCooldown) .. "s", function(box)
                local cleaned = (box.Text or ""):gsub("[sS%s]", "")
                local raw = tonumber(cleaned)
                if not raw then
                    box.Text = tostring(State.highPingHopCooldown) .. "s"
                    Fn.notify("Invalid Cooldown", "Range is 0.5s to 10s", "AccentOrange", 2.0)
                    return
                end
                local rounded = math.floor(raw * 10 + 0.5) / 10
                if rounded < 0.5 or rounded > 10 then
                    rounded = math.clamp(rounded, 0.5, 10)
                    Fn.notify("Cooldown Out of Range", "Clamped to " .. tostring(rounded) .. "s (0.5s - 10s)", "AccentOrange", 2.2)
                end
                State.highPingHopCooldown = rounded
                box.Text = tostring(rounded) .. "s"
                Fn.saveConfig(nil, true)
            end)

            Fn.onThemeApply(function(nt, info)
                Services.TweenService:Create(hpCard, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
                Services.TweenService:Create(hpStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
                Services.TweenService:Create(hpDot, info, { BackgroundColor3 = nt.AccentOrange }):Play()
                Services.TweenService:Create(hpTitle, info, { TextColor3 = nt.TextPrimary }):Play()
                Services.TweenService:Create(hpSub, info, { TextColor3 = nt.TextSecondary }):Play()
                Fn.syncHighPingHopToggle()
                for _, item in ipairs(hpInputs) do
                    Services.TweenService:Create(item.Lbl, info, { TextColor3 = nt.TextSecondary }):Play()
                    Services.TweenService:Create(item.Box, info, { BackgroundColor3 = nt.InputBg, TextColor3 = nt.TextPrimary }):Play()
                    item.Box.PlaceholderColor3 = nt.TextSecondary
                    Services.TweenService:Create(item.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
                end
            end)
        end)

        Fn.onThemeApply(function(nt, info)
            srvScroll.ScrollBarImageColor3 = nt.TextSecondary
            setScroll.ScrollBarImageColor3 = nt.TextSecondary

            Services.TweenService:Create(listCard, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(listStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(listTitle, info, { TextColor3 = nt.TextPrimary }):Play()
            Services.TweenService:Create(statusLbl, info, { TextColor3 = nt.TextSecondary }):Play()
            Services.TweenService:Create(filterBtn, info, { BackgroundColor3 = nt.InputBg, TextColor3 = nt.AccentCyan }):Play()
            Services.TweenService:Create(filterStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(refreshBtn, info, { BackgroundColor3 = nt.AccentCyan }):Play()
            Services.TweenService:Create(refreshStroke, info, { Color = nt.BorderLight }):Play()
            Services.TweenService:Create(loadMoreBtn, info, { BackgroundColor3 = nt.AccentPrimary }):Play()
            Services.TweenService:Create(loadMoreStroke, info, { Color = nt.BorderLight }):Play()

            for _, r in ipairs(serverRows) do
                if r.Row and r.Row.Parent then
                    Services.TweenService:Create(r.Row, info, { BackgroundColor3 = nt.InputBg }):Play()
                    Services.TweenService:Create(r.Stroke, info, {
                        Color = r.IsCurrent and nt.AccentGreen or nt.CardStroke,
                        Transparency = r.IsCurrent and 0.25 or nt.StrokeTrans,
                    }):Play()
                    Services.TweenService:Create(r.Info, info, { TextColor3 = nt.TextPrimary }):Play()
                    Services.TweenService:Create(r.Id, info, { TextColor3 = r.IsCurrent and nt.AccentGreen or nt.TextSecondary }):Play()
                    if not r.IsCurrent then
                        Services.TweenService:Create(r.Btn, info, { BackgroundColor3 = nt.AccentPrimary }):Play()
                    end
                end
            end

            for _, c in ipairs(settingCards) do
                local col = nt[c.Accent] or nt.AccentPrimary
                Services.TweenService:Create(c.Card, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
                Services.TweenService:Create(c.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
                Services.TweenService:Create(c.Dot, info, { BackgroundColor3 = col }):Play()
                Services.TweenService:Create(c.Title, info, { TextColor3 = nt.TextPrimary }):Play()
                Services.TweenService:Create(c.Sub, info, { TextColor3 = nt.TextSecondary }):Play()
                Services.TweenService:Create(c.Btn, info, { BackgroundColor3 = col }):Play()
                Services.TweenService:Create(c.BtnStroke, info, { Color = nt.BorderLight }):Play()
            end
        end)

        refreshServers(true)
    end)

    local function setPlayerSubTabsOpen(open)
        State.playerSubTabsOpen = open
        UI.PlayerUserTab.Tab.Visible = open
        UI.PlayerAllTab.Tab.Visible = open
        UI.FunctionSettingsTab.Tab.Visible = open
        if UI.PlayerTab.Arrow then
            UI.PlayerTab.Arrow.Text = open and "v" or ">"
            Services.TweenService:Create(UI.PlayerTab.Arrow, TweenInfo.new(0.18), {
                Rotation = open and 0 or -90,
            }):Play()
        end
        if not open and (
            State.currentTab == UI.PlayerUserTab
            or State.currentTab == UI.PlayerAllTab
            or State.currentTab == UI.FunctionSettingsTab
        ) then
            UI.PlayerTab.Select()
        end
    end

    if UI.PlayerTab.Arrow then
        UI.PlayerTab.Arrow.MouseButton1Click:Connect(function()
            setPlayerSubTabsOpen(not State.playerSubTabsOpen)
        end)
    end
    setPlayerSubTabsOpen(State.playerSubTabsOpen)

    local serverSubTabsOpen = false
    local function setServerSubTabsOpen(open)
        serverSubTabsOpen = open
        UI.ServerInfoTab.Tab.Visible = open
        UI.ServerSettingsTab.Tab.Visible = open
        if UI.ServerTab.Arrow then
            UI.ServerTab.Arrow.Text = open and "v" or ">"
            Services.TweenService:Create(UI.ServerTab.Arrow, TweenInfo.new(0.18), {
                Rotation = open and 0 or -90,
            }):Play()
        end
        if not open and (
            State.currentTab == UI.ServerInfoTab
            or State.currentTab == UI.ServerSettingsTab
        ) then
            UI.ServerTab.Select()
        end
    end

    if UI.ServerTab.Arrow then
        UI.ServerTab.Arrow.MouseButton1Click:Connect(function()
            setServerSubTabsOpen(not serverSubTabsOpen)
        end)
    end
    setServerSubTabsOpen(false)

    UI.MainTab.Select()
    end)

-- ============================================
-- 10) MAIN TAB BENTO HUD CARDS
-- ============================================
scope(function()
    local function makeHudCard(parent, name, anchor, pos, size, accentKey, titleText)
        local t = State.activeTheme
        local currentAccent = t[accentKey] or t.AccentPrimary
        local overrideColor = nil

        local card = Instance.new("Frame")
        card.Name = name
        card.Parent = parent
        card.AnchorPoint = anchor
        card.Position = pos
        card.Size = size
        card.BackgroundColor3 = t.CardBg
        card.BackgroundTransparency = t.CardTrans
        card.BorderSizePixel = 0
        card.ZIndex = 4
        card.Active = true
        card.ClipsDescendants = true
        Fn.addCorner(card, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(card, Cfg.SHEEN_CARD)

        local cStroke = Fn.addStroke(card, t.CardStroke, t.StrokeTrans, 1.3)

        local tint = Instance.new("Frame")
        tint.Parent = card
        tint.AnchorPoint = Vector2.new(1, 0)
        tint.Position = UDim2.new(1, -10, 0, 10)
        tint.Size = UDim2.new(0, 34, 0, 34)
        tint.BackgroundColor3 = currentAccent
        tint.BackgroundTransparency = 0.84
        tint.BorderSizePixel = 0
        tint.ZIndex = 4
        tint.Active = false
        Fn.addCorner(tint, "pill")

        local bar = Instance.new("Frame")
        bar.Parent = card
        bar.AnchorPoint = Vector2.new(0, 0.5)
        bar.Position = UDim2.new(0, 14, 0, 18)
        bar.Size = UDim2.new(0, 8, 0, 8)
        bar.BackgroundColor3 = currentAccent
        bar.BorderSizePixel = 0
        bar.ZIndex = 6
        bar.Active = false
        Fn.addCorner(bar, "pill")

        local halo = Instance.new("Frame")
        halo.Parent = bar
        halo.AnchorPoint = Vector2.new(0.5, 0.5)
        halo.Position = UDim2.new(0.5, 0, 0.5, 0)
        halo.Size = UDim2.new(1, 8, 1, 8)
        halo.BackgroundColor3 = currentAccent
        halo.BackgroundTransparency = 0.72
        halo.BorderSizePixel = 0
        halo.ZIndex = 5
        halo.Active = false
        Fn.addCorner(halo, "pill")

        local cap = Instance.new("TextLabel")
        cap.Parent = card
        cap.BackgroundTransparency = 1
        cap.Position = UDim2.new(0, 30, 0, 9)
        cap.Size = UDim2.new(1, -54, 0, 18)
        cap.Font = Enum.Font.GothamBold
        cap.Text = string.upper(titleText or "")
        cap.TextColor3 = t.TextSecondary
        cap.TextScaled = true
        cap.TextXAlignment = Enum.TextXAlignment.Left
        cap.ZIndex = 6
        cap.Active = false

        local capCon = Instance.new("UITextSizeConstraint")
        capCon.MinTextSize = 10
        capCon.MaxTextSize = 13
        capCon.Parent = cap

        local val = Instance.new("TextLabel")
        val.Parent = card
        val.BackgroundTransparency = 1
        val.AnchorPoint = Vector2.new(0, 1)
        val.Position = UDim2.new(0, 14, 1, -12)
        val.Size = UDim2.new(1, -28, 0.54, -8)
        val.Font = Enum.Font.GothamBold
        val.Text = "..."
        val.TextColor3 = t.TextPrimary
        val.TextScaled = true
        val.TextXAlignment = Enum.TextXAlignment.Left
        val.TextYAlignment = Enum.TextYAlignment.Bottom
        val.ZIndex = 6
        val.Active = false

        local valCon = Instance.new("UITextSizeConstraint")
        valCon.MinTextSize = 16
        valCon.MaxTextSize = 34
        valCon.Parent = val

        local hoverInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        card.MouseEnter:Connect(function()
            Services.TweenService:Create(card, hoverInfo, {
                BackgroundColor3 = State.activeTheme.CardHover,
                BackgroundTransparency = State.activeTheme.CardHoverTrans,
            }):Play()
            Services.TweenService:Create(bar, hoverInfo, { Size = UDim2.new(0, 18, 0, 8) }):Play()
            Services.TweenService:Create(cap, hoverInfo, {
                Position = UDim2.new(0, 40, 0, 9),
                TextColor3 = State.activeTheme.TextPrimary,
            }):Play()
        end)
        card.MouseLeave:Connect(function()
            Services.TweenService:Create(card, hoverInfo, {
                BackgroundColor3 = State.activeTheme.CardBg,
                BackgroundTransparency = State.activeTheme.CardTrans,
            }):Play()
            Services.TweenService:Create(bar, hoverInfo, { Size = UDim2.new(0, 8, 0, 8) }):Play()
            Services.TweenService:Create(cap, hoverInfo, {
                Position = UDim2.new(0, 30, 0, 9),
                TextColor3 = State.activeTheme.TextSecondary,
            }):Play()
        end)

        task.spawn(function()
            while card and card.Parent do
                Services.TweenService:Create(halo, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0.52 }):Play()
                task.wait(1.4)
                Services.TweenService:Create(halo, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0.82 }):Play()
                task.wait(1.4)
            end
        end)

        local function setAccent(newCol)
            overrideColor = newCol
            if newCol == currentAccent then return end
            currentAccent = newCol
            Services.TweenService:Create(bar, TweenInfo.new(0.32), { BackgroundColor3 = newCol }):Play()
            Services.TweenService:Create(halo, TweenInfo.new(0.32), { BackgroundColor3 = newCol }):Play()
            Services.TweenService:Create(tint, TweenInfo.new(0.32), { BackgroundColor3 = newCol }):Play()
        end

        Fn.onThemeApply(function(nt, info)
            currentAccent = overrideColor or nt[accentKey] or nt.AccentPrimary
            Services.TweenService:Create(card, info, {
                BackgroundColor3 = nt.CardBg,
                BackgroundTransparency = nt.CardTrans,
            }):Play()
            Services.TweenService:Create(cStroke, info, {
                Color = nt.CardStroke,
                Transparency = nt.StrokeTrans,
            }):Play()
            Services.TweenService:Create(cap, info, { TextColor3 = nt.TextSecondary }):Play()
            Services.TweenService:Create(val, info, { TextColor3 = nt.TextPrimary }):Play()
            Services.TweenService:Create(bar, info, { BackgroundColor3 = currentAccent }):Play()
            Services.TweenService:Create(halo, info, { BackgroundColor3 = currentAccent }):Play()
            Services.TweenService:Create(tint, info, { BackgroundColor3 = currentAccent }):Play()
        end)

        return val, setAccent
    end

    local gap = Cfg.GAP

    local leftCol = Instance.new("Frame")
    leftCol.Parent = UI.MainTab.Content
    leftCol.Size = UDim2.new(0.5, -gap / 2, 1, 0)
    leftCol.BackgroundTransparency = 1
    leftCol.ZIndex = 3
    leftCol.Active = false

    local rightCol = Instance.new("Frame")
    rightCol.Parent = UI.MainTab.Content
    rightCol.AnchorPoint = Vector2.new(1, 0)
    rightCol.Position = UDim2.new(1, 0, 0, 0)
    rightCol.Size = UDim2.new(0.5, -gap / 2, 1, 0)
    rightCol.BackgroundTransparency = 1
    rightCol.ZIndex = 3
    rightCol.Active = false

    UI.UserValue = makeHudCard(leftCol, "UserHud", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.5, -gap / 2), "AccentPrimary", "User")
    UI.TotalFriendValue = makeHudCard(leftCol, "TotalFriendHud", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0.5, -gap / 2), "AccentPurple", "Total Friends")
    UI.PlayerCountValue = makeHudCard(rightCol, "PlayerCountHud", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1 / 3, -gap * 2 / 3), "AccentGreen", "Players")
    UI.PingValue, Fn.setPingAccent = makeHudCard(rightCol, "PingHud", Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 1 / 3, -gap * 2 / 3), "AccentOrange", "Ping")
    UI.FriendInServerValue = makeHudCard(rightCol, "FriendInServerHud", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 1 / 3, -gap * 2 / 3), "AccentPink", "Friends In Server")
end)

-- ============================================
-- 11) PLAYER TAB
-- ============================================
scope(function()
    local t = State.activeTheme
    local lp = Services.Players.LocalPlayer
    local gap = Cfg.GAP

    local function applyStat(statKey)
        local entry = State.playerStats[statKey]
        if not entry then return end
        local pct = entry.Pct / 100

        if statKey == "Gravity" then
            workspace.Gravity = entry.Enabled and (pct * Cfg.MAX_GRAVITY) or State.originalGravity
            return
        end

        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if not State.savedHumanoidDefaults[hum] then
            State.savedHumanoidDefaults[hum] = {
                WalkSpeed = hum.WalkSpeed,
                UseJumpPower = hum.UseJumpPower,
                JumpPower = hum.JumpPower,
                JumpHeight = hum.JumpHeight,
            }
        end
        local defaults = State.savedHumanoidDefaults[hum]

        if statKey == "WalkSpeed" then
            hum.WalkSpeed = entry.Enabled
                and (Cfg.DEFAULT_WALKSPEED + pct * (Cfg.MAX_WALKSPEED - Cfg.DEFAULT_WALKSPEED))
                or defaults.WalkSpeed
        elseif statKey == "JumpPower" then
            hum.UseJumpPower = true
            hum.JumpPower = entry.Enabled
                and (Cfg.DEFAULT_JUMPPOWER + pct * (Cfg.MAX_JUMPPOWER - Cfg.DEFAULT_JUMPPOWER))
                or defaults.JumpPower
            if not entry.Enabled then
                hum.UseJumpPower = defaults.UseJumpPower
                hum.JumpHeight = defaults.JumpHeight
            end
        end
    end

    if lp then
        Fn.track(lp.CharacterAdded:Connect(function(char)
            char:WaitForChild("Humanoid", 5)
            task.wait(0.1)
            if State.playerStats.WalkSpeed.Enabled then applyStat("WalkSpeed") end
            if State.playerStats.JumpPower.Enabled then applyStat("JumpPower") end
            if State.viewingPlayer and not State.viewRandomActive then
                Fn.setCameraToPlayer(State.viewingPlayer)
            end
        end))
    end

    local topRow = Instance.new("Frame")
    topRow.Parent = UI.PlayerTab.Content
    topRow.Size = UDim2.new(1, 0, 1, -(46 + gap))
    topRow.BackgroundTransparency = 1
    topRow.ZIndex = 3
    topRow.Active = false

    local infoCard = Instance.new("Frame")
    infoCard.Name = "UserInfoCard"
    infoCard.Parent = topRow
    infoCard.Size = UDim2.new(0.45, -gap / 2, 1, 0)
    infoCard.BackgroundColor3 = t.CardBg
    infoCard.BackgroundTransparency = t.CardTrans
    infoCard.BorderSizePixel = 0
    infoCard.ClipsDescendants = true
    infoCard.ZIndex = 4
    infoCard.Active = false
    Fn.addCorner(infoCard, Cfg.CARD_CORNER_RADIUS)
    Fn.addSheen(infoCard, Cfg.SHEEN_CARD)
    local infoStroke = Fn.addStroke(infoCard, t.CardStroke, t.StrokeTrans, 1.3)

    local infoHeader = Instance.new("Frame")
    infoHeader.Parent = infoCard
    infoHeader.Position = UDim2.new(0, 12, 0, 12)
    infoHeader.Size = UDim2.new(1, -24, 0, 52)
    infoHeader.BackgroundTransparency = 1
    infoHeader.ZIndex = 5

    local avBox = Instance.new("Frame")
    avBox.Parent = infoHeader
    avBox.Size = UDim2.new(0, 48, 0, 48)
    avBox.Position = UDim2.new(0, 0, 0, 2)
    avBox.BackgroundColor3 = t.InputBg
    avBox.BorderSizePixel = 0
    avBox.ZIndex = 5
    Fn.addCorner(avBox, 12)
    local avStroke = Fn.addStroke(avBox, t.AccentPrimary, 0.30, 1.4)

    local avImg = Instance.new("ImageLabel")
    avImg.Parent = avBox
    avImg.Size = UDim2.new(1, 0, 1, 0)
    avImg.BackgroundTransparency = 1
    avImg.ZIndex = 6
    Fn.addCorner(avImg, 12)

    if lp then
        task.spawn(function()
            local ok, thumb = pcall(function()
                return Services.Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            end)
            if ok and thumb and avImg and avImg.Parent then
                State.thumbCache[lp.UserId] = thumb
                avImg.Image = thumb
            end
        end)
    end

    local dispLbl = Instance.new("TextLabel")
    dispLbl.Parent = infoHeader
    dispLbl.BackgroundTransparency = 1
    dispLbl.Position = UDim2.new(0, 58, 0, 4)
    dispLbl.Size = UDim2.new(1, -60, 0, 22)
    dispLbl.Font = Enum.Font.GothamBold
    dispLbl.Text = lp and (lp.DisplayName or lp.Name) or "Player"
    dispLbl.TextSize = 14
    dispLbl.TextColor3 = t.TextPrimary
    dispLbl.TextXAlignment = Enum.TextXAlignment.Left
    dispLbl.TextTruncate = Enum.TextTruncate.AtEnd
    dispLbl.ZIndex = 5

    local userLbl = Instance.new("TextLabel")
    userLbl.Parent = infoHeader
    userLbl.BackgroundTransparency = 1
    userLbl.Position = UDim2.new(0, 58, 0, 26)
    userLbl.Size = UDim2.new(1, -60, 0, 18)
    userLbl.Font = Enum.Font.GothamMedium
    userLbl.Text = lp and ("@" .. lp.Name) or "@unknown"
    userLbl.TextSize = 11
    userLbl.TextColor3 = t.TextSecondary
    userLbl.TextXAlignment = Enum.TextXAlignment.Left
    userLbl.TextTruncate = Enum.TextTruncate.AtEnd
    userLbl.ZIndex = 5

    local infoScroll = Instance.new("ScrollingFrame")
    infoScroll.Parent = infoCard
    infoScroll.Position = UDim2.new(0, 10, 0, 70)
    infoScroll.Size = UDim2.new(1, -20, 1, -78)
    infoScroll.BackgroundTransparency = 1
    infoScroll.BorderSizePixel = 0
    infoScroll.ScrollBarThickness = 2
    infoScroll.ScrollBarImageColor3 = t.TextSecondary
    infoScroll.ScrollBarImageTransparency = 0.65
    infoScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    infoScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    infoScroll.ZIndex = 5

    local infoList = Instance.new("UIListLayout")
    infoList.Parent = infoScroll
    infoList.SortOrder = Enum.SortOrder.LayoutOrder
    infoList.Padding = UDim.new(0, 6)
    Fn.addPadding(infoScroll, 2, 6, 2, 4)

    local infoRows = {}
    local function addInfoRow(order, labelText, valueText, accentKey, isCopyable)
        local row = Instance.new("Frame")
        row.LayoutOrder = order
        row.Parent = infoScroll
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundColor3 = t.InputBg
        row.BackgroundTransparency = 0.12
        row.BorderSizePixel = 0
        row.ZIndex = 5
        Fn.addCorner(row, 9)
        local rStroke = Fn.addStroke(row, t.CardStroke, t.StrokeTrans + 0.12, 1.3)

        local dot = Instance.new("Frame")
        dot.Parent = row
        dot.AnchorPoint = Vector2.new(0, 0.5)
        dot.Position = UDim2.new(0, 8, 0.5, 0)
        dot.Size = UDim2.new(0, 6, 0, 6)
        dot.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        dot.BorderSizePixel = 0
        dot.ZIndex = 6
        Fn.addCorner(dot, "pill")

        local kLbl = Instance.new("TextLabel")
        kLbl.Parent = row
        kLbl.BackgroundTransparency = 1
        kLbl.Position = UDim2.new(0, 19, 0, 0)
        kLbl.Size = UDim2.new(0.52, -19, 1, 0)
        kLbl.Font = Enum.Font.GothamSemibold
        kLbl.Text = labelText
        kLbl.TextSize = 11
        kLbl.TextColor3 = t.TextSecondary
        kLbl.TextXAlignment = Enum.TextXAlignment.Left
        kLbl.TextTruncate = Enum.TextTruncate.AtEnd
        kLbl.ZIndex = 6

        local vObj
        if isCopyable then
            vObj = Instance.new("TextButton")
            vObj.AutoButtonColor = false
            vObj.TextColor3 = Fn.getLinkBlue()
        else
            vObj = Instance.new("TextLabel")
            vObj.TextColor3 = t.TextPrimary
        end

        vObj.Parent = row
        vObj.BackgroundTransparency = 1
        vObj.AnchorPoint = Vector2.new(1, 0)
        vObj.Position = UDim2.new(1, -8, 0, 0)
        vObj.Size = UDim2.new(0.50, -8, 1, 0)
        vObj.Font = Enum.Font.GothamBold
        vObj.Text = valueText
        vObj.TextSize = 11
        vObj.TextXAlignment = Enum.TextXAlignment.Right
        vObj.TextTruncate = Enum.TextTruncate.AtEnd
        vObj.ZIndex = 6

        if isCopyable then
            vObj.MouseEnter:Connect(function()
                Services.TweenService:Create(vObj, TweenInfo.new(0.14), { TextColor3 = State.activeTheme.AccentCyan }):Play()
            end)
            vObj.MouseLeave:Connect(function()
                Services.TweenService:Create(vObj, TweenInfo.new(0.14), { TextColor3 = Fn.getLinkBlue() }):Play()
            end)
            vObj.MouseButton1Click:Connect(function()
                Fn.copyToClipboard(vObj.Text)
                Fn.notify("Text Copied!", nil, "AccentCyan", 2.0)
            end)
        end

        table.insert(infoRows, {
            Row = row, Stroke = rStroke, Dot = dot, Key = kLbl, Val = vObj,
            Accent = accentKey, IsCopyable = isCopyable,
        })
        return vObj
    end

    addInfoRow(1, "Name", lp and lp.Name or "N/A", "AccentPrimary", false)
    addInfoRow(2, "Age (Days)", lp and (tostring(lp.AccountAge) .. " days") or "0 days", "AccentCyan", false)
    addInfoRow(3, "Account ID", lp and tostring(lp.UserId) or "0", "AccentPrimary", true)
    local teamValLbl = addInfoRow(4, "Team", "None", "AccentGreen", false)
    local teamCountLbl = addInfoRow(5, "Team Players", "No Team", "AccentOrange", false)

    local function updateTeamInfo()
        for _, c in ipairs(State.teamConns) do
            if c.Connected then c:Disconnect() end
        end
        table.clear(State.teamConns)

        local curTeam = lp and lp.Team or nil
        if not curTeam then
            teamValLbl.Text = "None"
            teamCountLbl.Text = "No Team"
            return
        end

        teamValLbl.Text = curTeam.Name
        local function syncCount()
            if lp and lp.Team == curTeam then
                teamCountLbl.Text = tostring(#curTeam:GetPlayers())
            else
                teamCountLbl.Text = "No Team"
            end
        end
        syncCount()

        table.insert(State.teamConns, curTeam.PlayerAdded:Connect(function() task.defer(syncCount) end))
        table.insert(State.teamConns, curTeam.PlayerRemoved:Connect(function() task.defer(syncCount) end))
    end

    updateTeamInfo()
    if lp then Fn.track(lp:GetPropertyChangedSignal("Team"):Connect(updateTeamInfo)) end
    Fn.track(Services.Players.PlayerAdded:Connect(function() task.defer(updateTeamInfo) end))
    Fn.track(Services.Players.PlayerRemoving:Connect(function() task.defer(updateTeamInfo) end))

    local sliderPanel = Instance.new("Frame")
    sliderPanel.Name = "VerticalSlidersPanel"
    sliderPanel.Parent = topRow
    sliderPanel.AnchorPoint = Vector2.new(1, 0)
    sliderPanel.Position = UDim2.new(1, 0, 0, 0)
    sliderPanel.Size = UDim2.new(0.55, -gap / 2, 1, 0)
    sliderPanel.BackgroundTransparency = 1
    sliderPanel.ZIndex = 4
    sliderPanel.Active = false

    local colGap = 8
    local function makeVerticalSliderColumn(colIndex, statKey, displayTitle, accentKey)
        local xScale = (colIndex - 1) / 3
        local xOffset = (colIndex == 1) and 0 or ((colIndex == 2) and (colGap / 3) or (colGap * 2 / 3))
        local wOffset = -(colGap * 2 / 3)

        local col = Instance.new("Frame")
        col.Name = statKey .. "Column"
        col.Parent = sliderPanel
        col.Position = UDim2.new(xScale, xOffset, 0, 0)
        col.Size = UDim2.new(1 / 3, wOffset, 1, 0)
        col.BackgroundColor3 = t.CardBg
        col.BackgroundTransparency = t.CardTrans
        col.BorderSizePixel = 0
        col.ClipsDescendants = true
        col.ZIndex = 4
        col.Active = true
        Fn.addCorner(col, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(col, Cfg.SHEEN_CARD)
        local cStroke = Fn.addStroke(col, t.CardStroke, t.StrokeTrans, 1.3)

        local trackHit = Instance.new("TextButton")
        trackHit.Name = "SliderTrack"
        trackHit.Parent = col
        trackHit.Position = UDim2.new(0, 6, 0, 6)
        trackHit.Size = UDim2.new(1, -12, 1, -48)
        trackHit.BackgroundColor3 = t.InputBg
        trackHit.BackgroundTransparency = 0.08
        trackHit.BorderSizePixel = 0
        trackHit.ClipsDescendants = true
        trackHit.Text = ""
        trackHit.AutoButtonColor = false
        trackHit.ZIndex = 5
        Fn.addCorner(trackHit, 10)
        local trStroke = Fn.addStroke(trackHit, t.CardStroke, t.StrokeTrans + 0.08, 1.3)

        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.Parent = trackHit
        fill.AnchorPoint = Vector2.new(0, 1)
        fill.Position = UDim2.new(0, 0, 1, 0)
        fill.Size = UDim2.new(1, 0, 0, 0)
        fill.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        fill.BackgroundTransparency = 0.14
        fill.BorderSizePixel = 0
        fill.ZIndex = 6
        fill.Active = false
        Fn.addCorner(fill, 10)

        local fillCap = Instance.new("Frame")
        fillCap.Parent = fill
        fillCap.AnchorPoint = Vector2.new(0.5, 0)
        fillCap.Position = UDim2.new(0.5, 0, 0, 3)
        fillCap.Size = UDim2.new(0.42, 0, 0, 3)
        fillCap.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        fillCap.BackgroundTransparency = 0.25
        fillCap.BorderSizePixel = 0
        fillCap.Visible = false
        fillCap.ZIndex = 7
        fillCap.Active = false
        Fn.addCorner(fillCap, "pill")

        local insideLbl = Instance.new("TextLabel")
        insideLbl.Name = "InsideLabel"
        insideLbl.Parent = trackHit
        insideLbl.AnchorPoint = Vector2.new(0.5, 0.5)
        insideLbl.Position = UDim2.new(0.5, 0, 0.5, 0)
        insideLbl.Size = UDim2.new(1, -10, 0, 44)
        insideLbl.BackgroundTransparency = 1
        insideLbl.Font = Enum.Font.GothamBold
        insideLbl.Text = displayTitle .. " 0%"
        insideLbl.TextColor3 = t.TextPrimary
        insideLbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 20)
        insideLbl.TextStrokeTransparency = 0.68
        insideLbl.TextWrapped = true
        insideLbl.TextScaled = true
        insideLbl.ZIndex = 8
        insideLbl.Active = false

        local lblCon = Instance.new("UITextSizeConstraint")
        lblCon.MinTextSize = 10
        lblCon.MaxTextSize = 14
        lblCon.Parent = insideLbl

        local function setSliderFromY(absY)
            local topY = trackHit.AbsolutePosition.Y
            local h = math.max(trackHit.AbsoluteSize.Y, 1)
            local rel = math.clamp(1 - ((absY - topY) / h), 0, 1)
            local pct = math.floor(rel * 100 + 0.5)
            State.playerStats[statKey].Pct = pct
            fill.Size = UDim2.new(1, 0, pct / 100, 0)
            fillCap.Visible = (pct >= 4)
            insideLbl.Text = string.format("%s %d%%", displayTitle, pct)
            if State.playerStats[statKey].Enabled then applyStat(statKey) end
        end

        local thisSlide = false
        trackHit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                thisSlide = true
                State.sliderDragging = true
                setSliderFromY(input.Position.Y)
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        thisSlide = false
                        State.sliderDragging = false
                    end
                end)
            end
        end)

        Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
            if thisSlide and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
                setSliderFromY(input.Position.Y)
            end
        end))

        local togBtn = Instance.new("TextButton")
        togBtn.Name = "ToggleButton"
        togBtn.Parent = col
        togBtn.AnchorPoint = Vector2.new(0, 1)
        togBtn.Position = UDim2.new(0, 6, 1, -6)
        togBtn.Size = UDim2.new(1, -12, 0, 32)
        togBtn.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
        togBtn.BorderSizePixel = 0
        togBtn.Font = Enum.Font.GothamBold
        togBtn.Text = "OFF"
        togBtn.TextSize = 11
        togBtn.TextColor3 = Color3.fromRGB(146, 154, 174)
        togBtn.AutoButtonColor = false
        togBtn.ZIndex = 6
        Fn.addCorner(togBtn, 9)
        local togStroke = Fn.addStroke(togBtn, Color3.fromRGB(68, 76, 96), 0.35, 1.3)

        local function refreshToggle()
            local isOn = State.playerStats[statKey].Enabled
            local info = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            togBtn.Text = isOn and "ON" or "OFF"
            Services.TweenService:Create(togBtn, info, {
                BackgroundColor3 = isOn and Color3.fromRGB(242, 247, 255) or Color3.fromRGB(18, 20, 28),
                TextColor3 = isOn and Color3.fromRGB(20, 26, 40) or Color3.fromRGB(146, 154, 174),
            }):Play()
            Services.TweenService:Create(togStroke, info, {
                Color = isOn and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(68, 76, 96),
                Transparency = isOn and 0.05 or 0.35,
            }):Play()
        end

        togBtn.MouseButton1Click:Connect(function()
            State.playerStats[statKey].Enabled = not State.playerStats[statKey].Enabled
            refreshToggle()
            applyStat(statKey)
        end)

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(col, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(cStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(trackHit, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(trStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans + 0.08 }):Play()
            Services.TweenService:Create(fill, info, { BackgroundColor3 = nt[accentKey] or nt.AccentPrimary }):Play()
            Services.TweenService:Create(insideLbl, info, { TextColor3 = nt.TextPrimary }):Play()
            refreshToggle()
        end)

        refreshToggle()
    end

    makeVerticalSliderColumn(1, "Gravity",   "Gravity",   "AccentPurple")
    makeVerticalSliderColumn(2, "WalkSpeed", "WalkSpeed", "AccentPrimary")
    makeVerticalSliderColumn(3, "JumpPower", "JumpPower", "AccentCyan")

    local playlistBtn = Instance.new("TextButton")
    playlistBtn.Name = "PlayerListBtn"
    playlistBtn.Parent = UI.PlayerTab.Content
    playlistBtn.AnchorPoint = Vector2.new(0, 1)
    playlistBtn.Position = UDim2.new(0, 0, 1, 0)
    playlistBtn.Size = UDim2.new(1, 0, 0, 44)
    playlistBtn.BackgroundColor3 = t.AccentPrimary
    playlistBtn.BackgroundTransparency = 0.08
    playlistBtn.BorderSizePixel = 0
    playlistBtn.Font = Enum.Font.GothamBold
    playlistBtn.Text = "Player list (" .. tostring(#Services.Players:GetPlayers()) .. ")"
    playlistBtn.TextSize = 14
    playlistBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    playlistBtn.AutoButtonColor = false
    playlistBtn.ZIndex = 5
    Fn.addCorner(playlistBtn, 12)
    Fn.addSheen(playlistBtn, Cfg.SHEEN_CARD)
    local plStroke = Fn.addStroke(playlistBtn, t.BorderLight, 0.56, 1.3)
    UI.PlaylistBtn = playlistBtn

    local function updatePlaylistBtnCount()
        playlistBtn.Text = "Player list (" .. tostring(#Services.Players:GetPlayers()) .. ")"
    end
    Fn.track(Services.Players.PlayerAdded:Connect(updatePlaylistBtnCount))
    Fn.track(Services.Players.PlayerRemoving:Connect(updatePlaylistBtnCount))

    playlistBtn.MouseEnter:Connect(function()
        Services.TweenService:Create(playlistBtn, TweenInfo.new(0.16), {
            BackgroundColor3 = State.activeTheme.AccentCyan,
            BackgroundTransparency = 0.0,
        }):Play()
    end)
    playlistBtn.MouseLeave:Connect(function()
        Services.TweenService:Create(playlistBtn, TweenInfo.new(0.16), {
            BackgroundColor3 = State.activeTheme.AccentPrimary,
            BackgroundTransparency = 0.08,
        }):Play()
    end)
    playlistBtn.MouseButton1Click:Connect(function() Fn.openPlaylist() end)

    Fn.onThemeApply(function(nt, info)
        infoScroll.ScrollBarImageColor3 = nt.TextSecondary
        Services.TweenService:Create(infoCard, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
        Services.TweenService:Create(infoStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
        Services.TweenService:Create(avBox, info, { BackgroundColor3 = nt.InputBg }):Play()
        Services.TweenService:Create(avStroke, info, { Color = nt.AccentPrimary }):Play()
        Services.TweenService:Create(dispLbl, info, { TextColor3 = nt.TextPrimary }):Play()
        Services.TweenService:Create(userLbl, info, { TextColor3 = nt.TextSecondary }):Play()
        Services.TweenService:Create(playlistBtn, info, { BackgroundColor3 = nt.AccentPrimary }):Play()
        Services.TweenService:Create(plStroke, info, { Color = nt.BorderLight }):Play()

        for _, r in ipairs(infoRows) do
            Services.TweenService:Create(r.Row, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(r.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans + 0.12 }):Play()
            Services.TweenService:Create(r.Dot, info, { BackgroundColor3 = nt[r.Accent] or nt.AccentPrimary }):Play()
            Services.TweenService:Create(r.Key, info, { TextColor3 = nt.TextSecondary }):Play()
            if r.IsCopyable then
                Services.TweenService:Create(r.Val, info, { TextColor3 = Fn.getLinkBlue() }):Play()
            else
                Services.TweenService:Create(r.Val, info, { TextColor3 = nt.TextPrimary }):Play()
            end
        end
    end)
end)

-- ============================================
-- 12) PLAYER LIST GUI, COOL FUNCTIONS GUI & COLOR PALETTE GUI
-- ============================================
scope(function()
    local t = State.activeTheme

    local function makePopupWindow(name, size, initPos, titleText, zBase, accentKey)
        local wrap = Instance.new("Frame")
        wrap.Name = name .. "_Wrap"
        wrap.Parent = UI.ScreenGui
        wrap.AnchorPoint = Vector2.new(0.5, 0.5)
        wrap.Position = initPos
        wrap.Size = size
        wrap.BackgroundTransparency = 1
        wrap.BorderSizePixel = 0
        wrap.Visible = false
        wrap.ZIndex = zBase
        wrap.Active = false

        local wScale = Instance.new("UIScale")
        wScale.Scale = State.currentBaseScale
        wScale.Parent = wrap
        table.insert(State.onScaleChanged, function(s) wScale.Scale = s end)

        local win = Instance.new("CanvasGroup")
        win.Name = name
        win.Parent = wrap
        win.Size = UDim2.new(1, 0, 1, 0)
        win.BackgroundColor3 = t.WindowBg
        win.BackgroundTransparency = t.WindowTrans
        win.BorderSizePixel = 0
        win.GroupTransparency = 1
        win.Active = true
        win.ZIndex = zBase
        Fn.addCorner(win, 18)
        Fn.addSheen(win, Cfg.SHEEN_WINDOW)

        local borderFrame = Instance.new("Frame")
        borderFrame.Parent = wrap
        borderFrame.Size = UDim2.new(1, 0, 1, 0)
        borderFrame.BackgroundTransparency = 1
        borderFrame.BorderSizePixel = 0
        borderFrame.ZIndex = zBase + 1
        borderFrame.Active = false
        Fn.addCorner(borderFrame, 18)
        local wStroke = Fn.addStroke(borderFrame, t[accentKey or "CardStroke"] or t.CardStroke, 0.35, 1.6)

        local header = Instance.new("Frame")
        header.Parent = win
        header.Position = UDim2.new(0, 10, 0, 10)
        header.Size = UDim2.new(1, -20, 0, 42)
        header.BackgroundColor3 = t.ToolbarBg
        header.BackgroundTransparency = t.ToolbarTrans
        header.BorderSizePixel = 0
        header.ZIndex = zBase + 1
        header.Active = true
        Fn.addCorner(header, 12)
        local hStroke = Fn.addStroke(header, t.CardStroke, t.StrokeTrans, 1.3)

        local hGlow = Instance.new("Frame")
        hGlow.Parent = header
        hGlow.AnchorPoint = Vector2.new(0, 0.5)
        hGlow.Position = UDim2.new(0, 12, 0.5, 0)
        hGlow.Size = UDim2.new(0, 8, 0, 8)
        hGlow.BackgroundColor3 = t[accentKey or "AccentCyan"] or t.AccentCyan
        hGlow.BorderSizePixel = 0
        hGlow.ZIndex = zBase + 2
        Fn.addCorner(hGlow, "pill")

        local hTitle = Instance.new("TextLabel")
        hTitle.Parent = header
        hTitle.BackgroundTransparency = 1
        hTitle.Position = UDim2.new(0, 26, 0, 0)
        hTitle.Size = UDim2.new(1, -68, 1, 0)
        hTitle.Font = Enum.Font.GothamBold
        hTitle.Text = titleText
        hTitle.TextSize = 14
        hTitle.TextColor3 = t.TextPrimary
        hTitle.TextXAlignment = Enum.TextXAlignment.Left
        hTitle.TextTruncate = Enum.TextTruncate.AtEnd
        hTitle.ZIndex = zBase + 2

        local closeBtn = Instance.new("TextButton")
        closeBtn.Parent = header
        closeBtn.AnchorPoint = Vector2.new(1, 0.5)
        closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
        closeBtn.Size = UDim2.new(0, 24, 0, 24)
        closeBtn.BackgroundColor3 = Cfg.TRAFFIC_COLORS.Red
        closeBtn.BorderSizePixel = 0
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.Text = "x"
        closeBtn.TextSize = 12
        closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        closeBtn.AutoButtonColor = false
        closeBtn.ZIndex = zBase + 2
        Fn.addCorner(closeBtn, "pill")

        local body = Instance.new("Frame")
        body.Parent = win
        body.Position = UDim2.new(0, 10, 0, 60)
        body.Size = UDim2.new(1, -20, 1, -70)
        body.BackgroundTransparency = 1
        body.ZIndex = zBase + 1

        Fn.makeDraggable(header, wrap)

        local function show()
            wrap.Visible = true
            win.GroupTransparency = 1
            wStroke.Transparency = 1
            Services.TweenService:Create(win, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
            Services.TweenService:Create(wStroke, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Transparency = 0.35 }):Play()
        end

        local function hide()
            Services.TweenService:Create(win, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { GroupTransparency = 1 }):Play()
            Services.TweenService:Create(wStroke, TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Transparency = 1 }):Play()
            task.delay(0.16, function()
                if wrap and wrap.Parent and win.GroupTransparency > 0.9 then wrap.Visible = false end
            end)
        end

        closeBtn.MouseButton1Click:Connect(hide)

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(win, info, { BackgroundColor3 = nt.WindowBg, BackgroundTransparency = nt.WindowTrans }):Play()
            Services.TweenService:Create(wStroke, info, { Color = nt[accentKey or "CardStroke"] or nt.CardStroke }):Play()
            Services.TweenService:Create(header, info, { BackgroundColor3 = nt.ToolbarBg, BackgroundTransparency = nt.ToolbarTrans }):Play()
            Services.TweenService:Create(hStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(hGlow, info, { BackgroundColor3 = nt[accentKey or "AccentCyan"] or nt.AccentCyan }):Play()
            Services.TweenService:Create(hTitle, info, { TextColor3 = nt.TextPrimary }):Play()
        end)

        return wrap, body, hTitle, show, hide
    end

    -- 1) COLOR PALETTE GUI
    local cpWin, cpBody, _, showCpWin = makePopupWindow(
        "ColorPaletteGui",
        UDim2.new(0, 410, 0, 380),
        UDim2.new(0.68, 0, 0.58, 0),
        "Color Palette",
        19,
        "AccentPurple"
    )
    UI.ColorPaletteWrap = cpWin

    local cpCard = Instance.new("Frame")
    cpCard.Parent = cpBody
    cpCard.Size = UDim2.new(1, 0, 1, 0)
    cpCard.BackgroundColor3 = t.CardBg
    cpCard.BackgroundTransparency = t.CardTrans
    cpCard.BorderSizePixel = 0
    cpCard.ZIndex = 20
    cpCard.ClipsDescendants = true
    Fn.addCorner(cpCard, 14)
    Fn.addSheen(cpCard, Cfg.SHEEN_CARD)
    local cpStroke = Fn.addStroke(cpCard, t.CardStroke, t.StrokeTrans, 1.3)

    -- Procedural full hue/saturation wheel: no external rbxassetid dependency.
    -- Each gradient spoke is centered halfway between the wheel center and edge.
    -- This keeps rotation around the wheel's true center (not an offset pivot).
    local cpWheel = Instance.new("Frame")
    cpWheel.Name = "ColorWheel"
    cpWheel.Parent = cpCard
    cpWheel.Position = UDim2.new(0, 10, 0, 8)
    cpWheel.Size = UDim2.new(0, 104, 0, 104)
    cpWheel.BackgroundTransparency = 1
    cpWheel.BorderSizePixel = 0
    cpWheel.ClipsDescendants = true
    cpWheel.ZIndex = 21
    Fn.addCorner(cpWheel, "pill")

    local wheelRadius = 51
    for segment = 0, 359 do
        local angle = math.rad(segment)
        local hueColor = Color3.fromHSV(segment / 360, 1, 1)

        local spoke = Instance.new("Frame")
        spoke.Name = "HueGradientSegment"
        spoke.Parent = cpWheel
        spoke.AnchorPoint = Vector2.new(0.5, 0.5)
        spoke.Position = UDim2.new(
            0.5, math.cos(angle) * (wheelRadius / 2),
            0.5, math.sin(angle) * (wheelRadius / 2)
        )
        spoke.Size = UDim2.new(0, wheelRadius, 0, 2.8)
        spoke.Rotation = segment
        spoke.BackgroundColor3 = Color3.new(1, 1, 1)
        spoke.BorderSizePixel = 0
        spoke.ZIndex = 21

        local spokeGradient = Instance.new("UIGradient")
        spokeGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
            ColorSequenceKeypoint.new(1, hueColor)
        })
        spokeGradient.Rotation = 0
        spokeGradient.Parent = spoke
    end

    local cpWheelHit = Instance.new("TextButton")
    cpWheelHit.Name = "ColorWheelInput"
    cpWheelHit.Parent = cpWheel
    cpWheelHit.Size = UDim2.new(1, 0, 1, 0)
    cpWheelHit.BackgroundTransparency = 1
    cpWheelHit.BorderSizePixel = 0
    cpWheelHit.Text = ""
    cpWheelHit.AutoButtonColor = false
    cpWheelHit.ZIndex = 23

    local cpPreview = Instance.new("Frame")
    cpPreview.Name = "SelectedColorPreview"
    cpPreview.Parent = cpWheel
    cpPreview.AnchorPoint = Vector2.new(0.5, 0.5)
    cpPreview.Position = UDim2.new(0, 52, 0, 52)
    cpPreview.Size = UDim2.new(0, 32, 0, 32)
    cpPreview.BackgroundColor3 = State.espColor
    cpPreview.BorderSizePixel = 0
    cpPreview.ZIndex = 24
    cpPreview.Active = false
    Fn.addCorner(cpPreview, "pill")
    local cpPreviewStroke = Fn.addStroke(cpPreview, Color3.fromRGB(255, 255, 255), 0.12, 2)

    local cpRgbRow = Instance.new("Frame")
    cpRgbRow.Name = "RGBInputRow"
    cpRgbRow.Parent = cpCard
    cpRgbRow.AnchorPoint = Vector2.new(1, 0)
    cpRgbRow.Position = UDim2.new(1, -10, 0, 10)
    cpRgbRow.Size = UDim2.new(0, 218, 0, 27)
    cpRgbRow.BackgroundTransparency = 1
    cpRgbRow.ZIndex = 24

    local cpRgbBoxes = {}
    local cpRgbStrokes = {}
    local rgbChannels = {"R", "G", "B"}
    local function getEspRgb()
        return {
            math.floor(State.espColor.R * 255 + 0.5),
            math.floor(State.espColor.G * 255 + 0.5),
            math.floor(State.espColor.B * 255 + 0.5),
        }
    end
    for index, channel in ipairs(rgbChannels) do
        local label = Instance.new("TextLabel")
        label.Name = channel .. "Label"
        label.Parent = cpRgbRow
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, (index - 1) * 73, 0, 0)
        label.Size = UDim2.new(0, 13, 1, 0)
        label.Font = Enum.Font.GothamBold
        label.Text = channel
        label.TextSize = 10
        label.TextColor3 = t.TextPrimary
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.ZIndex = 25

        local box = Instance.new("TextBox")
        box.Name = channel .. "Input"
        box.Parent = cpRgbRow
        box.Position = UDim2.new(0, (index - 1) * 73 + 15, 0, 1)
        box.Size = UDim2.new(0, 55, 0, 25)
        box.BackgroundColor3 = t.InputBg
        box.BackgroundTransparency = 0.08
        box.BorderSizePixel = 0
        box.ClearTextOnFocus = false
        box.Text = ""
        box.PlaceholderText = tostring(getEspRgb()[index])
        box.Font = Enum.Font.GothamMedium
        box.TextSize = 10
        box.TextColor3 = t.TextPrimary
        box.PlaceholderColor3 = t.TextSecondary
        box.TextXAlignment = Enum.TextXAlignment.Center
        box.ZIndex = 25
        Fn.addCorner(box, 7)
        cpRgbStrokes[index] = Fn.addStroke(box, t.CardStroke, t.StrokeTrans, 1)
        cpRgbBoxes[index] = box
    end

    local cpControls = Instance.new("Frame")
    cpControls.Parent = cpCard
    cpControls.Position = UDim2.new(0, 124, 0, 36)
    cpControls.Size = UDim2.new(1, -138, 0, 96)
    cpControls.BackgroundTransparency = 1
    cpControls.ZIndex = 21

    local cpSection = Instance.new("TextLabel")
    cpSection.Parent = cpCard
    cpSection.BackgroundTransparency = 1
    cpSection.Position = UDim2.new(0, 14, 0, 132)
    cpSection.Size = UDim2.new(1, -28, 0, 20)
    cpSection.Font = Enum.Font.GothamBold
    cpSection.Text = "16 COMMON COLOURS"
    cpSection.TextSize = 11
    cpSection.TextColor3 = t.TextPrimary
    cpSection.TextXAlignment = Enum.TextXAlignment.Left
    cpSection.ZIndex = 21

    local cpGrid = Instance.new("Frame")
    cpGrid.Parent = cpCard
    cpGrid.Position = UDim2.new(0, 12, 0, 156)
    cpGrid.Size = UDim2.new(1, -24, 0, 144)
    cpGrid.BackgroundTransparency = 1
    cpGrid.ZIndex = 21

    local cpGridLayout = Instance.new("UIGridLayout")
    cpGridLayout.Parent = cpGrid
    cpGridLayout.CellSize = UDim2.new(0.25, -9, 0, 30)
    cpGridLayout.CellPadding = UDim2.new(0, 6, 0, 4)
    cpGridLayout.SortOrder = Enum.SortOrder.LayoutOrder

    local cpColors = {
        {"Red", Color3.fromRGB(239, 68, 68)},
        {"Orange", Color3.fromRGB(249, 115, 22)},
        {"Yellow", Color3.fromRGB(250, 204, 21)},
        {"Lime", Color3.fromRGB(163, 230, 53)},
        {"Green", Color3.fromRGB(34, 197, 94)},
        {"Teal", Color3.fromRGB(20, 184, 166)},
        {"Cyan", Color3.fromRGB(34, 211, 238)},
        {"Sky", Color3.fromRGB(56, 189, 248)},
        {"Blue", Color3.fromRGB(59, 130, 246)},
        {"Indigo", Color3.fromRGB(99, 102, 241)},
        {"Purple", Color3.fromRGB(168, 85, 247)},
        {"Magenta", Color3.fromRGB(217, 70, 239)},
        {"Pink", Color3.fromRGB(236, 72, 153)},
        {"Brown", Color3.fromRGB(146, 92, 62)},
        {"White", Color3.fromRGB(245, 245, 245)},
        {"Black", Color3.fromRGB(28, 32, 42)},
    }

    Fn.espColorButtonPreview = nil
    local cpSliderRefs = {}
    local activePaletteSlider = nil

    local function applyEspPalette()
        local edge = math.floor(State.espContrast * 255 + 0.5)
        local edgeColor = Color3.fromRGB(edge, edge, edge)
        cpPreview.BackgroundColor3 = State.espColor
        cpPreview.BackgroundTransparency = 1 - State.espVisibility
        local cpStroke = cpPreview:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
        cpStroke.Thickness = 2
        cpStroke.Color = edgeColor
        cpStroke.Transparency = 1 - (State.espVisibility * 0.95)
        cpStroke.Parent = cpPreview
        local rgb = getEspRgb()
        for index, box in ipairs(cpRgbBoxes) do
            box.PlaceholderText = tostring(rgb[index])
        end
        if Fn.espColorButtonPreview and Fn.espColorButtonPreview.Parent then
            Fn.espColorButtonPreview.BackgroundColor3 = State.espColor
            Fn.espColorButtonPreview.BackgroundTransparency = 1 - State.espVisibility
            local previewStroke = Fn.espColorButtonPreview:FindFirstChildOfClass("UIStroke")
            if previewStroke then
                previewStroke.Color = edgeColor
                previewStroke.Transparency = 1 - (State.espVisibility * 0.95)
            end
        end
        for _, entry in pairs(State.espEntries) do
            if entry.Highlight then
                entry.Highlight.FillColor = State.espColor
                entry.Highlight.OutlineColor = edgeColor
                entry.Highlight.FillTransparency = 1 - (State.espVisibility * 0.82)
                entry.Highlight.OutlineTransparency = 1 - (State.espVisibility * 0.95)
            end
            if entry.Label then
                local stroke = entry.Label:FindFirstChildOfClass("UIStroke")
                if stroke then stroke.Color = State.espColor end
            end
        end
        Fn.saveConfig()
    end

    local function commitRgbInputs()
        local current = getEspRgb()
        local nextRgb = {current[1], current[2], current[3]}
        local anyEntered = false
        for index, box in ipairs(cpRgbBoxes) do
            local raw = string.gsub(box.Text, "%s+", "")
            if raw ~= "" then
                anyEntered = true
                local value = tonumber(raw)
                if not value or value < 0 or value > 255 or value % 1 ~= 0 then
                    box.Text = ""
                    box.PlaceholderText = "0-255"
                    task.delay(1.2, function()
                        if box and box.Parent then box.PlaceholderText = tostring(getEspRgb()[index]) end
                    end)
                    return
                end
                nextRgb[index] = value
            end
        end
        if anyEntered then
            State.espColor = Color3.fromRGB(nextRgb[1], nextRgb[2], nextRgb[3])
            applyEspPalette()
        end
        for _, box in ipairs(cpRgbBoxes) do box.Text = "" end
    end
    for _, box in ipairs(cpRgbBoxes) do
        box.FocusLost:Connect(commitRgbInputs)
    end

    local wheelDragging = false
    local function selectWheelColor(screenPosition, isDrag)
        local center = cpWheelHit.AbsolutePosition + (cpWheelHit.AbsoluteSize / 2)
        local radius = math.min(cpWheelHit.AbsoluteSize.X, cpWheelHit.AbsoluteSize.Y) * 0.49
        local dx = screenPosition.X - center.X
        local dy = screenPosition.Y - center.Y
        local distance = math.sqrt(dx * dx + dy * dy)
        if not isDrag and distance > radius then return end

        local hue = (math.atan2(dy, dx) / (2 * math.pi)) % 1
        local saturation = math.clamp(distance / radius, 0, 1)
        State.espColor = Color3.fromHSV(hue, saturation, 1)
        applyEspPalette()
    end

    cpWheelHit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            wheelDragging = true
            selectWheelColor(input.Position, false)
        end
    end)
    cpWheelHit.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            wheelDragging = false
        end
    end)
    Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
        if wheelDragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            selectWheelColor(input.Position, true)
        end
    end))
    Fn.track(Services.UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            wheelDragging = false
        end
    end))

    local function makePaletteSlider(name, y, initialValue, description, callback)
        local holder = Instance.new("Frame")
        holder.Parent = cpControls
        holder.Position = UDim2.new(0, 0, 0, y)
        holder.Size = UDim2.new(1, 0, 0, 50)
        holder.BackgroundTransparency = 1
        holder.ZIndex = 22

        local title = Instance.new("TextLabel")
        title.Parent = holder
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 0, 0, 0)
        title.Size = UDim2.new(1, -42, 0, 17)
        title.Font = Enum.Font.GothamSemibold
        title.Text = name
        title.TextSize = 10
        title.TextColor3 = t.TextPrimary
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 23

        local valueLabel = Instance.new("TextLabel")
        valueLabel.Parent = holder
        valueLabel.BackgroundTransparency = 1
        valueLabel.AnchorPoint = Vector2.new(1, 0)
        valueLabel.Position = UDim2.new(1, 0, 0, 0)
        valueLabel.Size = UDim2.new(0, 38, 0, 17)
        valueLabel.Font = Enum.Font.GothamMedium
        valueLabel.Text = tostring(math.floor(initialValue * 100 + 0.5)) .. "%"
        valueLabel.TextSize = 9
        valueLabel.TextColor3 = t.TextSecondary
        valueLabel.TextXAlignment = Enum.TextXAlignment.Right
        valueLabel.ZIndex = 23

        local track = Instance.new("TextButton")
        track.Parent = holder
        track.Position = UDim2.new(0, 0, 0, 23)
        track.Size = UDim2.new(1, 0, 0, 20)
        track.BackgroundColor3 = t.InputBg
        track.BorderSizePixel = 0
        track.Text = ""
        track.AutoButtonColor = false
        track.ZIndex = 23
        Fn.addCorner(track, "pill")

        local fill = Instance.new("Frame")
        fill.Parent = track
        fill.Size = UDim2.new(initialValue, 0, 1, 0)
        fill.BackgroundColor3 = t.AccentPrimary
        fill.BorderSizePixel = 0
        fill.ZIndex = 24
        Fn.addCorner(fill, "pill")

        local knob = Instance.new("Frame")
        knob.Parent = track
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.Position = UDim2.new(initialValue, 0, 0.5, 0)
        knob.Size = UDim2.new(0, 23, 0, 23)
        knob.BackgroundColor3 = t.TextPrimary
        knob.BorderSizePixel = 0
        knob.ZIndex = 25
        Fn.addCorner(knob, "pill")
        local knobStroke = Fn.addStroke(knob, t.AccentPrimary, 0.15, 1.2)

        local current = initialValue
        local function setValue(v)
            current = math.clamp(v, 0, 1)
            fill.Size = UDim2.new(current, 0, 1, 0)
            knob.Position = UDim2.new(current, 0, 0.5, 0)
            valueLabel.Text = tostring(math.floor(current * 100 + 0.5)) .. "%"
            callback(current)
        end
        local function setFromInput(input)
            local x = math.clamp(
                (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1),
                0, 1
            )
            setValue(x)
        end
        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                activePaletteSlider = holder
                State.sliderDragging = true
                setFromInput(input)
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End and activePaletteSlider == holder then
                        activePaletteSlider = nil
                        State.sliderDragging = false
                    end
                end)
            end
        end)
        Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
            if activePaletteSlider == holder and State.sliderDragging and (
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            ) then
                setFromInput(input)
            end
        end))
        table.insert(cpSliderRefs, {
            Title = title,
            Value = valueLabel,
            Track = track,
            Fill = fill,
            Knob = knob,
            KnobStroke = knobStroke
        })
        return setValue
    end

    makePaletteSlider("Contrast · light / dark", 0, State.espContrast, "Contrast", function(v)
        State.espContrast = v
        applyEspPalette()
    end)
    makePaletteSlider("Visibility", 49, State.espVisibility, "Visibility", function(v)
        State.espVisibility = v
        applyEspPalette()
    end)

    for index, item in ipairs(cpColors) do
        local swatch = Instance.new("TextButton")
        swatch.Name = item[1] .. "Swatch"
        swatch.Parent = cpGrid
        swatch.LayoutOrder = index
        swatch.BackgroundColor3 = item[2]
        swatch.BorderSizePixel = 0
        swatch.Text = item[1]
        swatch.Font = Enum.Font.GothamSemibold
        swatch.TextSize = 9
        swatch.TextColor3 = (index == 3 or index == 4 or index == 15) and Color3.fromRGB(35, 35, 40) or Color3.fromRGB(255, 255, 255)
        swatch.AutoButtonColor = false
        swatch.ZIndex = 22
        Fn.addCorner(swatch, 8)
        local swatchStroke = Fn.addStroke(swatch, t.BorderLight, 0.72, 1)
        swatch.MouseButton1Click:Connect(function()
            State.espColor = item[2]
            applyEspPalette()
        end)
        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(swatchStroke, info, {Color = nt.BorderLight}):Play()
        end)
    end

    Fn.onThemeApply(function(nt, info)
        Services.TweenService:Create(cpCard, info, {BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans}):Play()
        Services.TweenService:Create(cpStroke, info, {Color = nt.CardStroke, Transparency = nt.StrokeTrans}):Play()
        Services.TweenService:Create(cpPreviewStroke, info, {
            Color = Color3.fromRGB(
                math.floor(State.espContrast * 255 + 0.5),
                math.floor(State.espContrast * 255 + 0.5),
                math.floor(State.espContrast * 255 + 0.5)
            ),
            Transparency = 1 - (State.espVisibility * 0.95)
        }):Play()
        Services.TweenService:Create(cpSection, info, {TextColor3 = nt.TextPrimary}):Play()
        for _, box in ipairs(cpRgbBoxes) do
            Services.TweenService:Create(box, info, {
                BackgroundColor3 = nt.InputBg,
                TextColor3 = nt.TextPrimary,
                PlaceholderColor3 = nt.TextSecondary
            }):Play()
        end
        for _, stroke in ipairs(cpRgbStrokes) do
            Services.TweenService:Create(stroke, info, {
                Color = nt.CardStroke, Transparency = nt.StrokeTrans
            }):Play()
        end
        for _, child in ipairs(cpRgbRow:GetChildren()) do
            if child:IsA("TextLabel") then
                Services.TweenService:Create(child, info, {TextColor3 = nt.TextPrimary}):Play()
            end
        end
        for _, slider in ipairs(cpSliderRefs) do
            Services.TweenService:Create(slider.Title, info, {TextColor3 = nt.TextPrimary}):Play()
            Services.TweenService:Create(slider.Value, info, {TextColor3 = nt.TextSecondary}):Play()
            Services.TweenService:Create(slider.Track, info, {BackgroundColor3 = nt.InputBg}):Play()
            Services.TweenService:Create(slider.Fill, info, {BackgroundColor3 = nt.AccentPrimary}):Play()
            Services.TweenService:Create(slider.Knob, info, {BackgroundColor3 = nt.TextPrimary}):Play()
            Services.TweenService:Create(slider.KnobStroke, info, {Color = nt.AccentPrimary}):Play()
        end
    end)

    Fn.openColorPalette = function()
        applyEspPalette()
        showCpWin()
    end

    -- 2) COOL FUNCTIONS GUI (Split: Left = Target Data, Right = Actions & Toggles)
    local fnWin, fnBody, fnTitle, showFnWin = makePopupWindow(
        "PlayerFunctionsGui",
        UDim2.new(0, 520, 0, 336),
        UDim2.new(0.56, 0, 0.52, 0),
        "Functions",
        16,
        "AccentCyan"
    )
    UI.FunctionsWrap = fnWin

    local fnGap = 10

    -- Left Card: Target Player Data
    local leftCard = Instance.new("Frame")
    leftCard.Name = "TargetDataCard"
    leftCard.Parent = fnBody
    leftCard.Size = UDim2.new(0.45, -fnGap / 2, 1, 0)
    leftCard.BackgroundColor3 = t.CardBg
    leftCard.BackgroundTransparency = t.CardTrans
    leftCard.BorderSizePixel = 0
    leftCard.ClipsDescendants = true
    leftCard.ZIndex = 17
    Fn.addCorner(leftCard, 14)
    Fn.addSheen(leftCard, Cfg.SHEEN_CARD)
    local leftStroke = Fn.addStroke(leftCard, t.AccentCyan, 0.35, 1.5)

    local tAvBox = Instance.new("Frame")
    tAvBox.Parent = leftCard
    tAvBox.Position = UDim2.new(0, 12, 0, 12)
    tAvBox.Size = UDim2.new(0, 56, 0, 56)
    tAvBox.BackgroundColor3 = t.InputBg
    tAvBox.BorderSizePixel = 0
    tAvBox.ZIndex = 18
    Fn.addCorner(tAvBox, 14)
    local tAvStroke = Fn.addStroke(tAvBox, t.AccentCyan, 0.25, 1.6)

    local tAvImg = Instance.new("ImageLabel")
    tAvImg.Parent = tAvBox
    tAvImg.Size = UDim2.new(1, 0, 1, 0)
    tAvImg.BackgroundTransparency = 1
    tAvImg.ZIndex = 19
    Fn.addCorner(tAvImg, 14)

    local tDispLbl = Instance.new("TextLabel")
    tDispLbl.Parent = leftCard
    tDispLbl.BackgroundTransparency = 1
    tDispLbl.Position = UDim2.new(0, 76, 0, 16)
    tDispLbl.Size = UDim2.new(1, -86, 0, 22)
    tDispLbl.Font = Enum.Font.GothamBold
    tDispLbl.Text = "Target"
    tDispLbl.TextSize = 14
    tDispLbl.TextColor3 = t.TextPrimary
    tDispLbl.TextXAlignment = Enum.TextXAlignment.Left
    tDispLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tDispLbl.ZIndex = 18

    local tUserLbl = Instance.new("TextLabel")
    tUserLbl.Parent = leftCard
    tUserLbl.BackgroundTransparency = 1
    tUserLbl.Position = UDim2.new(0, 76, 0, 38)
    tUserLbl.Size = UDim2.new(1, -86, 0, 18)
    tUserLbl.Font = Enum.Font.GothamMedium
    tUserLbl.Text = "@player"
    tUserLbl.TextSize = 11
    tUserLbl.TextColor3 = t.TextSecondary
    tUserLbl.TextXAlignment = Enum.TextXAlignment.Left
    tUserLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tUserLbl.ZIndex = 18

    local tScroll = Instance.new("ScrollingFrame")
    tScroll.Parent = leftCard
    tScroll.Position = UDim2.new(0, 10, 0, 78)
    tScroll.Size = UDim2.new(1, -20, 1, -86)
    tScroll.BackgroundTransparency = 1
    tScroll.BorderSizePixel = 0
    tScroll.ScrollBarThickness = 2
    tScroll.ScrollBarImageColor3 = t.TextSecondary
    tScroll.ScrollBarImageTransparency = 0.65
    tScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    tScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    tScroll.ZIndex = 18

    local tList = Instance.new("UIListLayout")
    tList.Parent = tScroll
    tList.SortOrder = Enum.SortOrder.LayoutOrder
    tList.Padding = UDim.new(0, 6)
    Fn.addPadding(tScroll, 2, 4, 2, 4)

    local targetMetaRows = {}
    local function makeTargetMetaRow(order, labelText, accentKey, isCopyable)
        local row = Instance.new("Frame")
        row.LayoutOrder = order
        row.Parent = tScroll
        row.Size = UDim2.new(1, 0, 0, 29)
        row.BackgroundColor3 = t.InputBg
        row.BackgroundTransparency = 0.10
        row.BorderSizePixel = 0
        row.ZIndex = 18
        Fn.addCorner(row, 9)
        local st = Fn.addStroke(row, t.CardStroke, t.StrokeTrans + 0.12, 1.2)

        local dot = Instance.new("Frame")
        dot.Parent = row
        dot.AnchorPoint = Vector2.new(0, 0.5)
        dot.Position = UDim2.new(0, 8, 0.5, 0)
        dot.Size = UDim2.new(0, 6, 0, 6)
        dot.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        dot.BorderSizePixel = 0
        dot.ZIndex = 19
        Fn.addCorner(dot, "pill")

        local kLbl = Instance.new("TextLabel")
        kLbl.Parent = row
        kLbl.BackgroundTransparency = 1
        kLbl.Position = UDim2.new(0, 19, 0, 0)
        kLbl.Size = UDim2.new(0.46, -19, 1, 0)
        kLbl.Font = Enum.Font.GothamSemibold
        kLbl.Text = labelText
        kLbl.TextSize = 11
        kLbl.TextColor3 = t.TextSecondary
        kLbl.TextXAlignment = Enum.TextXAlignment.Left
        kLbl.ZIndex = 19

        local vLbl
        if isCopyable then
            vLbl = Instance.new("TextButton")
            vLbl.AutoButtonColor = false
            vLbl.TextColor3 = Fn.getLinkBlue()
        else
            vLbl = Instance.new("TextLabel")
            vLbl.TextColor3 = t.TextPrimary
        end

        vLbl.Parent = row
        vLbl.BackgroundTransparency = 1
        vLbl.AnchorPoint = Vector2.new(1, 0)
        vLbl.Position = UDim2.new(1, -8, 0, 0)
        vLbl.Size = UDim2.new(0.54, -8, 1, 0)
        vLbl.Font = Enum.Font.GothamBold
        vLbl.Text = "-"
        vLbl.TextSize = 11
        vLbl.TextXAlignment = Enum.TextXAlignment.Right
        vLbl.TextTruncate = Enum.TextTruncate.AtEnd
        vLbl.ZIndex = 19

        if isCopyable then
            vLbl.MouseEnter:Connect(function()
                Services.TweenService:Create(vLbl, TweenInfo.new(0.14), { TextColor3 = State.activeTheme.AccentCyan }):Play()
            end)
            vLbl.MouseLeave:Connect(function()
                Services.TweenService:Create(vLbl, TweenInfo.new(0.14), { TextColor3 = Fn.getLinkBlue() }):Play()
            end)
            vLbl.MouseButton1Click:Connect(function()
                if vLbl.Text ~= "-" then
                    Fn.copyToClipboard(vLbl.Text)
                    Fn.notify("Text Copied!", nil, "AccentCyan", 2.0)
                end
            end)
        end

        table.insert(targetMetaRows, { Row = row, Stroke = st, Dot = dot, Key = kLbl, Val = vLbl, Accent = accentKey, IsCopyable = isCopyable })
        return vLbl
    end

    local metaAccountId = makeTargetMetaRow(1, "Account ID", "AccentPrimary", true)
    local metaAge       = makeTargetMetaRow(2, "Age", "AccentCyan", false)
    local metaTeam      = makeTargetMetaRow(3, "Team", "AccentGreen", false)
    local metaHealth    = makeTargetMetaRow(4, "Health", "AccentOrange", false)
    local metaRole      = makeTargetMetaRow(5, "Status", "AccentPurple", false)

    -- Right Card: Player Actions & Toggles
    local rightCard = Instance.new("Frame")
    rightCard.Name = "TargetActionsCard"
    rightCard.Parent = fnBody
    rightCard.AnchorPoint = Vector2.new(1, 0)
    rightCard.Position = UDim2.new(1, 0, 0, 0)
    rightCard.Size = UDim2.new(0.55, -fnGap / 2, 1, 0)
    rightCard.BackgroundColor3 = t.CardBg
    rightCard.BackgroundTransparency = t.CardTrans
    rightCard.BorderSizePixel = 0
    rightCard.ClipsDescendants = true
    rightCard.ZIndex = 17
    Fn.addCorner(rightCard, 14)
    Fn.addSheen(rightCard, Cfg.SHEEN_CARD)
    local rightStroke = Fn.addStroke(rightCard, t.CardStroke, t.StrokeTrans, 1.3)

    local actScroll = Instance.new("ScrollingFrame")
    actScroll.Parent = rightCard
    actScroll.Position = UDim2.new(0, 10, 0, 10)
    actScroll.Size = UDim2.new(1, -20, 1, -20)
    actScroll.BackgroundTransparency = 1
    actScroll.BorderSizePixel = 0
    actScroll.ScrollBarThickness = 2
    actScroll.ScrollBarImageColor3 = t.TextSecondary
    actScroll.ScrollBarImageTransparency = 0.65
    actScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    actScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    actScroll.ZIndex = 18

    local actList = Instance.new("UIListLayout")
    actList.Parent = actScroll
    actList.SortOrder = Enum.SortOrder.LayoutOrder
    actList.Padding = UDim.new(0, 7)
    Fn.addPadding(actScroll, 2, 4, 2, 4)

    local actionButtons = {}
    local function makeActionRow(order, labelText, kind, accentKey, onClick)
        local row = Instance.new("Frame")
        row.LayoutOrder = order
        row.Parent = actScroll
        row.Size = UDim2.new(1, 0, 0, 40)
        row.BackgroundColor3 = t.InputBg
        row.BackgroundTransparency = 0.08
        row.BorderSizePixel = 0
        row.ZIndex = 18
        Fn.addCorner(row, 10)
        local st = Fn.addStroke(row, t.CardStroke, t.StrokeTrans, 1.2)

        local bar = Instance.new("Frame")
        bar.Parent = row
        bar.AnchorPoint = Vector2.new(0, 0.5)
        bar.Position = UDim2.new(0, 6, 0.5, 0)
        bar.Size = UDim2.new(0, 4, 0, 22)
        bar.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        bar.BorderSizePixel = 0
        bar.ZIndex = 19
        Fn.addCorner(bar, "pill")

        local btn = Instance.new("TextButton")
        btn.Parent = row
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.Text = "    " .. labelText
        btn.TextSize = 12
        btn.TextColor3 = t.TextPrimary
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.ZIndex = 19

        local badge = Instance.new("Frame")
        badge.Parent = row
        badge.AnchorPoint = Vector2.new(1, 0.5)
        badge.Position = UDim2.new(1, -9, 0.5, 0)
        badge.Size = UDim2.new(0, 52, 0, 24)
        badge.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        badge.BackgroundTransparency = 0.12
        badge.BorderSizePixel = 0
        badge.ZIndex = 20
        badge.Active = false
        Fn.addCorner(badge, 8)

        local badgeLbl = Instance.new("TextLabel")
        badgeLbl.Parent = badge
        badgeLbl.Size = UDim2.new(1, 0, 1, 0)
        badgeLbl.BackgroundTransparency = 1
        badgeLbl.Font = Enum.Font.GothamBold
        badgeLbl.Text = (kind == "toggle") and "OFF" or "GO"
        badgeLbl.TextSize = 10
        badgeLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        badgeLbl.ZIndex = 21

        btn.MouseEnter:Connect(function()
            Services.TweenService:Create(row, TweenInfo.new(0.14), {
                BackgroundColor3 = State.activeTheme.CardHover,
                BackgroundTransparency = 0.04,
            }):Play()
        end)
        btn.MouseLeave:Connect(function()
            Services.TweenService:Create(row, TweenInfo.new(0.14), {
                BackgroundColor3 = State.activeTheme.InputBg,
                BackgroundTransparency = 0.08,
            }):Play()
        end)
        btn.MouseButton1Click:Connect(onClick)

        local entry = { Row = row, Stroke = st, Bar = bar, Btn = btn, Badge = badge, BadgeLbl = badgeLbl, Kind = kind, Accent = accentKey }
        table.insert(actionButtons, entry)
        return entry
    end

    local function teleportToTarget(plr)
        local lp = Services.Players.LocalPlayer
        local myRoot = lp and Fn.getRoot(lp)
        local tRoot = plr and Fn.getRoot(plr)
        if myRoot and tRoot then
            myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3.5)
            return true
        end
        return false
    end

    local viewEntry, espEntry, loopGotoEntry, loopFlingEntry

    local function refreshActionStates()
        local lp = Services.Players.LocalPlayer
        local p = State.selectedPlayer
        local isSelf = (p ~= nil and lp ~= nil and p == lp)
        local isViewing = (p ~= nil and State.viewingPlayer == p)
        local isEsp = (not isSelf and p ~= nil and (State.espAllEnabled or (State.targetEspEnabled and State.espTargetPlayer == p)))
        local isLoopGoto = (p ~= nil and State.loopGotoPlayer == p)
        local isLoopFling = (p ~= nil and State.loopFlingPlayer == p)

        if viewEntry then
            viewEntry.Btn.Text = isViewing and "    Unview Player" or "    View Player"
            viewEntry.BadgeLbl.Text = isViewing and "ON" or "OFF"
            viewEntry.Badge.BackgroundColor3 = isViewing and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120)
        end
        if espEntry then
            espEntry.Btn.Text = isSelf and "    ESP Target (Self Blocked)" or "    ESP Target"
            espEntry.BadgeLbl.Text = isSelf and "LOCK" or (isEsp and "ON" or "OFF")
            espEntry.Badge.BackgroundColor3 = isSelf and Color3.fromRGB(120, 62, 72) or (isEsp and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120))
        end
        if loopGotoEntry then
            loopGotoEntry.Btn.Text = "    Loop Goto"
            loopGotoEntry.BadgeLbl.Text = isLoopGoto and "ON" or "OFF"
            loopGotoEntry.Badge.BackgroundColor3 = isLoopGoto and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120)
        end
        if loopFlingEntry then
            loopFlingEntry.Btn.Text = "    Loop Fling"
            loopFlingEntry.BadgeLbl.Text = isLoopFling and "ON" or "OFF"
            loopFlingEntry.Badge.BackgroundColor3 = isLoopFling and State.activeTheme.AccentOrange or Color3.fromRGB(92, 100, 120)
        end
    end

    makeActionRow(1, "Goto", "action", "AccentPrimary", function()
        local p = State.selectedPlayer
        if not p then return end
        if teleportToTarget(p) then
            Fn.notify("Teleported", "Moved to " .. (p.DisplayName or p.Name), "AccentGreen", 1.8)
        else
            Fn.notify("Goto Failed", "Target character not found", "AccentRed", 1.8)
        end
    end)

    viewEntry = makeActionRow(2, "View Player", "toggle", "AccentCyan", function()
        local p = State.selectedPlayer
        if not p then return end
        if State.viewingPlayer == p and not State.viewRandomActive then
            Fn.stopView()
            Fn.notify("Unviewed", "Camera returned to your character", "AccentCyan", 1.8)
        else
            State.viewRandomActive = false
            State.viewRandomToken = State.viewRandomToken + 1
            if Fn.syncViewRandomToggle then pcall(Fn.syncViewRandomToggle) end
            if Fn.setCameraToPlayer(p) then
                Fn.notify("Viewing", "Camera locked to " .. (p.DisplayName or p.Name), "AccentGreen", 1.8)
            else
                Fn.notify("View Failed", "Target humanoid unavailable", "AccentRed", 1.8)
            end
        end
        refreshActionStates()
    end)

    makeActionRow(3, "Fling", "action", "AccentOrange", function()
        local p = State.selectedPlayer
        if not p then return end
        if p == Services.Players.LocalPlayer then
            Fn.notify("Fling", "Cannot fling yourself", "AccentRed", 1.8)
            return
        end
        Fn.notify("Fling", "Flinging " .. (p.DisplayName or p.Name), "AccentOrange", 1.8)
        task.spawn(function()
            Fn.flingPlayer(p, false)
        end)
    end)

    loopFlingEntry = makeActionRow(4, "Loop Fling", "toggle", "AccentOrange", function()
        local p = State.selectedPlayer
        if not p then return end
        if p == Services.Players.LocalPlayer then
            Fn.notify("Loop Fling", "Cannot loop fling yourself", "AccentRed", 1.8)
            return
        end
        if State.loopFlingPlayer == p then
            Fn.stopLoopFling()
            Fn.notify("Loop Fling Off", "Stopped loop flinging " .. (p.DisplayName or p.Name), "AccentOrange", 1.8)
        else
            Fn.stopLoopFlingAll()
            Fn.stopLoopFling()
            State.loopFlingPlayer = p
            local myToken = State.loopFlingToken
            Fn.notify("Loop Fling On", "Loop flinging " .. (p.DisplayName or p.Name), "AccentOrange", 1.8)
            task.spawn(function()
                while State.loopFlingPlayer == p and State.loopFlingToken == myToken and UI.ScreenGui and UI.ScreenGui.Parent do
                    Fn.flingPlayer(p, true)
                    task.wait(0.25)
                end
            end)
        end
        refreshActionStates()
    end)

    espEntry = makeActionRow(5, "ESP Target", "toggle", "AccentPurple", function()
        local lp = Services.Players.LocalPlayer
        local p = State.selectedPlayer
        if not p then return end
        if lp and p == lp then
            Fn.notify("ESP Blocked", "You cannot ESP yourself", "AccentRed", 2.0)
            refreshActionStates()
            return
        end
        if State.espAllEnabled or (State.targetEspEnabled and State.espTargetPlayer == p) then
            State.espAllEnabled = false
            State.targetEspEnabled = false
            State.espTargetPlayer = nil
            Fn.rebuildEsp()
            Fn.notify("ESP Off", "Cleared target highlight", "AccentPurple", 1.8)
        else
            State.espAllEnabled = false
            State.targetEspEnabled = true
            State.espTargetPlayer = p
            Fn.rebuildEsp()
            Fn.notify("ESP On", "Highlighting " .. (p.DisplayName or p.Name), "AccentGreen", 1.8)
        end
        Fn.syncEspAllToggle()
        refreshActionStates()
    end)

    Fn.refreshActionStates = refreshActionStates

    loopGotoEntry = makeActionRow(6, "Loop Goto", "toggle", "AccentPink", function()
        local p = State.selectedPlayer
        if not p then return end
        if State.loopGotoPlayer == p then
            Fn.stopLoopGoto()
            Fn.notify("Loop Goto Off", "Stopped following " .. (p.DisplayName or p.Name), "AccentPink", 1.8)
        else
            Fn.stopLoopGoto()
            State.loopGotoPlayer = p
            local myToken = State.loopGotoToken
            Fn.notify("Loop Goto On", "Following " .. (p.DisplayName or p.Name), "AccentGreen", 1.8)
            task.spawn(function()
                while State.loopGotoPlayer == p and State.loopGotoToken == myToken and UI.ScreenGui and UI.ScreenGui.Parent do
                    teleportToTarget(p)
                    task.wait(Cfg.LOOP_GOTO_INTERVAL)
                end
            end)
        end
        refreshActionStates()
    end)

    Fn.openFunctions = function(targetPlayer)
        local lp = Services.Players.LocalPlayer
        State.fnHudConns = State.fnHudConns or {}
        State.fnHpConns = State.fnHpConns or {}

        local function clearConns(list)
            for _, conn in ipairs(list) do
                conn:Disconnect()
            end
            table.clear(list)
        end

        local function resetNoTarget()
            State.selectedPlayer = nil
            fnTitle.Text = "Functions"
            tDispLbl.Text = "No Target"
            tUserLbl.Text = "@unknown"
            metaAccountId.Text = "-"
            metaAge.Text = "-"
            metaTeam.Text = "-"
            metaHealth.Text = "-"
            metaRole.Text = "-"
            tAvImg.Image = ""
            refreshActionStates()
        end

        clearConns(State.fnHudConns)
        clearConns(State.fnHpConns)
        State.selectedPlayer = targetPlayer

        if targetPlayer then
            local isSelf = (lp ~= nil and targetPlayer == lp)
            fnTitle.Text = "Functions - " .. (targetPlayer.DisplayName or targetPlayer.Name)
            tDispLbl.Text = targetPlayer.DisplayName or targetPlayer.Name
            tUserLbl.Text = "@" .. targetPlayer.Name
            metaAccountId.Text = tostring(targetPlayer.UserId)
            metaAge.Text = tostring(targetPlayer.AccountAge) .. " days"
            metaRole.Text = isSelf and "Local User" or "Target"

            local function updateTeam()
                if not metaTeam or not metaTeam.Parent then
                    clearConns(State.fnHudConns)
                    clearConns(State.fnHpConns)
                    return
                end
                metaTeam.Text = targetPlayer.Team and targetPlayer.Team.Name or "None"
            end

            local function updateHealth(hum)
                if not metaHealth or not metaHealth.Parent then
                    clearConns(State.fnHudConns)
                    clearConns(State.fnHpConns)
                    return
                end
                metaHealth.Text = string.format("%d/%d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5))
            end

            local function hookChar(char)
                clearConns(State.fnHpConns)
                if not char then
                    if metaHealth and metaHealth.Parent then
                        metaHealth.Text = "N/A"
                    end
                    return
                end
                local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
                if State.selectedPlayer ~= targetPlayer or targetPlayer.Character ~= char then
                    return
                end
                if not hum then
                    if metaHealth and metaHealth.Parent then
                        metaHealth.Text = "N/A"
                    end
                    return
                end
                updateHealth(hum)
                table.insert(State.fnHpConns, hum.HealthChanged:Connect(function()
                    updateHealth(hum)
                end))
                table.insert(State.fnHpConns, hum:GetPropertyChangedSignal("MaxHealth"):Connect(function()
                    updateHealth(hum)
                end))
            end

            updateTeam()
            if targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid") then
                hookChar(targetPlayer.Character)
            else
                metaHealth.Text = "N/A"
                if targetPlayer.Character then
                    task.spawn(hookChar, targetPlayer.Character)
                end
            end

            table.insert(State.fnHudConns, targetPlayer:GetPropertyChangedSignal("Team"):Connect(updateTeam))
            table.insert(State.fnHudConns, targetPlayer.CharacterAdded:Connect(hookChar))
            table.insert(State.fnHudConns, targetPlayer.CharacterRemoving:Connect(function(char)
                if targetPlayer.Character ~= char then return end
                clearConns(State.fnHpConns)
                if metaHealth and metaHealth.Parent then
                    metaHealth.Text = "N/A"
                end
            end))
            if State.thumbCache[targetPlayer.UserId] then
                tAvImg.Image = State.thumbCache[targetPlayer.UserId]
            else
                tAvImg.Image = ""
                task.spawn(function()
                    local ok, thumb = pcall(function()
                        return Services.Players:GetUserThumbnailAsync(targetPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
                    end)
                    if ok and thumb then
                        State.thumbCache[targetPlayer.UserId] = thumb
                        if State.selectedPlayer == targetPlayer and tAvImg and tAvImg.Parent then
                            tAvImg.Image = thumb
                        end
                    end
                end)
            end
            refreshActionStates()
        else
            resetNoTarget()
        end
        showFnWin()
    end

    -- 3) PLAYER LIST GUI
    local plWin, plBody, plTitle, showPlWin = makePopupWindow(
        "PlayerListGui",
        UDim2.new(0, 420, 0, 360),
        UDim2.new(0.5, 0, 0.5, 0),
        "Player list (" .. tostring(#Services.Players:GetPlayers()) .. ")",
        14,
        "AccentPrimary"
    )
    UI.PlaylistWrap = plWin

    local searchWrap = Instance.new("Frame")
    searchWrap.Name = "SearchBar"
    searchWrap.Parent = plBody
    searchWrap.Position = UDim2.new(0, 0, 0, 0)
    searchWrap.Size = UDim2.new(1, 0, 0, 34)
    searchWrap.BackgroundColor3 = t.InputBg
    searchWrap.BackgroundTransparency = 0.04
    searchWrap.BorderSizePixel = 0
    searchWrap.ZIndex = 15
    Fn.addCorner(searchWrap, 10)
    local searchStroke = Fn.addStroke(searchWrap, t.CardStroke, t.StrokeTrans, 1.3)

    local searchBox = Instance.new("TextBox")
    searchBox.Name = "SearchInput"
    searchBox.Parent = searchWrap
    searchBox.BackgroundTransparency = 1
    searchBox.Position = UDim2.new(0, 12, 0, 0)
    searchBox.Size = UDim2.new(1, -40, 1, 0)
    searchBox.Font = Enum.Font.GothamMedium
    searchBox.PlaceholderText = "Search Player…"
    searchBox.PlaceholderColor3 = t.TextSecondary
    searchBox.Text = ""
    searchBox.TextSize = 12
    searchBox.TextColor3 = t.TextPrimary
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ClearTextOnFocus = false
    searchBox.ZIndex = 16

    local clearBtn = Instance.new("TextButton")
    clearBtn.Parent = searchWrap
    clearBtn.AnchorPoint = Vector2.new(1, 0.5)
    clearBtn.Position = UDim2.new(1, -8, 0.5, 0)
    clearBtn.Size = UDim2.new(0, 20, 0, 20)
    clearBtn.BackgroundColor3 = t.CardHover
    clearBtn.BackgroundTransparency = 0.25
    clearBtn.BorderSizePixel = 0
    clearBtn.Font = Enum.Font.GothamBold
    clearBtn.Text = "x"
    clearBtn.TextSize = 11
    clearBtn.TextColor3 = t.TextPrimary
    clearBtn.AutoButtonColor = false
    clearBtn.Visible = false
    clearBtn.ZIndex = 16
    Fn.addCorner(clearBtn, "pill")

    local plScroll = Instance.new("ScrollingFrame")
    plScroll.Parent = plBody
    plScroll.Position = UDim2.new(0, -2, 0, 42)
    plScroll.Size = UDim2.new(1, 4, 1, -42)
    plScroll.BackgroundTransparency = 1
    plScroll.BorderSizePixel = 0
    plScroll.ScrollBarThickness = 3
    plScroll.ScrollBarImageColor3 = t.TextSecondary
    plScroll.ScrollBarImageTransparency = 0.55
    plScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    plScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    plScroll.ZIndex = 15

    local plLayout = Instance.new("UIListLayout")
    plLayout.Parent = plScroll
    plLayout.SortOrder = Enum.SortOrder.LayoutOrder
    plLayout.Padding = UDim.new(0, 8)
    Fn.addPadding(plScroll, 2, 7, 2, 6)

    local noResultLbl = Instance.new("TextLabel")
    noResultLbl.Parent = plBody
    noResultLbl.BackgroundTransparency = 1
    noResultLbl.Position = UDim2.new(0, 0, 0, 72)
    noResultLbl.Size = UDim2.new(1, 0, 0, 28)
    noResultLbl.Font = Enum.Font.GothamSemibold
    noResultLbl.Text = "No matching players"
    noResultLbl.TextSize = 12
    noResultLbl.TextColor3 = t.TextSecondary
    noResultLbl.Visible = false
    noResultLbl.ZIndex = 16

    local playerRowRefs = {}

    local function applySearchFilter()
        local raw = searchBox.Text or ""
        clearBtn.Visible = (#raw > 0)

        local q = string.lower((raw:gsub("^%s+", ""):gsub("%s+$", "")))
        if string.sub(q, 1, 1) == "@" then q = string.sub(q, 2) end

        local visibleCount = 0
        local totalCount = #playerRowRefs

        for _, r in ipairs(playerRowRefs) do
            if r.Row and r.Row.Parent then
                local matches = (#q == 0)
                    or (string.sub(r.LowerNick, 1, #q) == q)
                    or (string.sub(r.LowerUser, 1, #q) == q)
                r.Row.Visible = matches
                if matches then visibleCount = visibleCount + 1 end
            end
        end

        noResultLbl.Visible = (totalCount > 0 and visibleCount == 0)
        if #q == 0 then
            plTitle.Text = string.format("Player list (%d)", totalCount)
        else
            plTitle.Text = string.format("Player list (%d / %d)", visibleCount, totalCount)
        end
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(applySearchFilter)
    clearBtn.MouseButton1Click:Connect(function() searchBox.Text = "" end)

    local function rebuildPlaylist()
        for _, child in ipairs(plScroll:GetChildren()) do
            if child:IsA("Frame") then child:Destroy() end
        end
        table.clear(playerRowRefs)

        local ct = State.activeTheme
        local players = Services.Players:GetPlayers()

        for idx, plr in ipairs(players) do
            local row = Instance.new("Frame")
            row.LayoutOrder = idx
            row.Name = "Plr_" .. tostring(plr.UserId)
            row.Parent = plScroll
            row.Size = UDim2.new(1, 0, 0, 58)
            row.BackgroundColor3 = ct.CardBg
            row.BackgroundTransparency = ct.CardTrans
            row.BorderSizePixel = 0
            row.ZIndex = 16
            Fn.addCorner(row, 12)
            Fn.addSheen(row, Cfg.SHEEN_CARD)
            local rStroke = Fn.addStroke(row, ct.CardStroke, ct.StrokeTrans, 1.3)

            local avWrap = Instance.new("Frame")
            avWrap.Parent = row
            avWrap.AnchorPoint = Vector2.new(0, 0.5)
            avWrap.Position = UDim2.new(0, 10, 0.5, 0)
            avWrap.Size = UDim2.new(0, 42, 0, 42)
            avWrap.BackgroundColor3 = ct.InputBg
            avWrap.BorderSizePixel = 0
            avWrap.ZIndex = 17
            Fn.addCorner(avWrap, 10)
            local avSt = Fn.addStroke(avWrap, ct.AccentPrimary, 0.42, 1.3)

            local thumbImg = Instance.new("ImageLabel")
            thumbImg.Parent = avWrap
            thumbImg.Size = UDim2.new(1, 0, 1, 0)
            thumbImg.BackgroundTransparency = 1
            thumbImg.ZIndex = 18
            Fn.addCorner(thumbImg, 10)

            if State.thumbCache[plr.UserId] then
                thumbImg.Image = State.thumbCache[plr.UserId]
            else
                task.spawn(function()
                    local ok, thumb = pcall(function()
                        return Services.Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                    end)
                    if ok and thumb then
                        State.thumbCache[plr.UserId] = thumb
                        if thumbImg and thumbImg.Parent then thumbImg.Image = thumb end
                    end
                end)
            end

            local displayName = plr.DisplayName or plr.Name

            local nickLbl = Instance.new("TextLabel")
            nickLbl.Parent = row
            nickLbl.BackgroundTransparency = 1
            nickLbl.Position = UDim2.new(0, 62, 0, 10)
            nickLbl.Size = UDim2.new(1, -162, 0, 20)
            nickLbl.Font = Enum.Font.GothamBold
            nickLbl.Text = displayName
            nickLbl.TextSize = 13
            nickLbl.TextColor3 = ct.TextPrimary
            nickLbl.TextXAlignment = Enum.TextXAlignment.Left
            nickLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nickLbl.ZIndex = 17

            local handleLbl = Instance.new("TextLabel")
            handleLbl.Parent = row
            handleLbl.BackgroundTransparency = 1
            handleLbl.Position = UDim2.new(0, 62, 0, 30)
            handleLbl.Size = UDim2.new(1, -162, 0, 18)
            handleLbl.Font = Enum.Font.GothamMedium
            handleLbl.Text = "@" .. plr.Name
            handleLbl.TextSize = 11
            handleLbl.TextColor3 = ct.TextSecondary
            handleLbl.TextXAlignment = Enum.TextXAlignment.Left
            handleLbl.TextTruncate = Enum.TextTruncate.AtEnd
            handleLbl.ZIndex = 17

            local fnBtn = Instance.new("TextButton")
            fnBtn.Parent = row
            fnBtn.AnchorPoint = Vector2.new(1, 0.5)
            fnBtn.Position = UDim2.new(1, -10, 0.5, 0)
            fnBtn.Size = UDim2.new(0, 84, 0, 32)
            fnBtn.BackgroundColor3 = ct.AccentPrimary
            fnBtn.BackgroundTransparency = 0.08
            fnBtn.BorderSizePixel = 0
            fnBtn.Font = Enum.Font.GothamBold
            fnBtn.Text = "Functions"
            fnBtn.TextSize = 11
            fnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            fnBtn.AutoButtonColor = false
            fnBtn.ZIndex = 17
            Fn.addCorner(fnBtn, 9)

            fnBtn.MouseEnter:Connect(function()
                Services.TweenService:Create(fnBtn, TweenInfo.new(0.14), { BackgroundColor3 = State.activeTheme.AccentCyan, BackgroundTransparency = 0.0 }):Play()
            end)
            fnBtn.MouseLeave:Connect(function()
                Services.TweenService:Create(fnBtn, TweenInfo.new(0.14), { BackgroundColor3 = State.activeTheme.AccentPrimary, BackgroundTransparency = 0.08 }):Play()
            end)
            fnBtn.MouseButton1Click:Connect(function() Fn.openFunctions(plr) end)

            table.insert(playerRowRefs, {
                Row = row, Stroke = rStroke, Av = avWrap, AvStroke = avSt,
                Nick = nickLbl, Handle = handleLbl, Btn = fnBtn,
                LowerNick = string.lower(displayName),
                LowerUser = string.lower(plr.Name),
            })
        end

        applySearchFilter()
    end

    Fn.openPlaylist = function()
        rebuildPlaylist()
        showPlWin()
    end

    Fn.track(Services.Players.PlayerAdded:Connect(function()
        if plWin.Visible then task.wait(0.1) rebuildPlaylist() end
    end))
    Fn.track(Services.Players.PlayerRemoving:Connect(function(plr)
        if State.viewingPlayer == plr then Fn.stopView() end
        if State.loopGotoPlayer == plr then Fn.stopLoopGoto() end
        if State.loopFlingPlayer == plr then Fn.stopLoopFling() end
        if State.selectedPlayer == plr then
            if fnWin and fnWin.Parent and fnWin.Visible then
                -- Defer until the Functions window's target callbacks have finished their current event turn.
                task.defer(function()
                    if State.selectedPlayer == plr then State.selectedPlayer = nil end
                    if fnWin and fnWin.Parent and fnWin.Visible then
                        Fn.openFunctions(nil)
                    end
                end)
            else
                State.selectedPlayer = nil
            end
        end
        Fn.rebuildEsp()
        if plWin.Visible then task.wait(0.1) rebuildPlaylist() end
    end))

    Fn.onThemeApply(function(nt, info)
        plScroll.ScrollBarImageColor3 = nt.TextSecondary
        tScroll.ScrollBarImageColor3 = nt.TextSecondary
        actScroll.ScrollBarImageColor3 = nt.TextSecondary

        Services.TweenService:Create(searchWrap, info, { BackgroundColor3 = nt.InputBg }):Play()
        Services.TweenService:Create(searchStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
        searchBox.PlaceholderColor3 = nt.TextSecondary
        Services.TweenService:Create(searchBox, info, { TextColor3 = nt.TextPrimary }):Play()
        Services.TweenService:Create(clearBtn, info, { BackgroundColor3 = nt.CardHover, TextColor3 = nt.TextPrimary }):Play()
        Services.TweenService:Create(noResultLbl, info, { TextColor3 = nt.TextSecondary }):Play()

        Services.TweenService:Create(leftCard, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
        Services.TweenService:Create(leftStroke, info, { Color = nt.AccentCyan }):Play()
        Services.TweenService:Create(rightCard, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
        Services.TweenService:Create(rightStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
        Services.TweenService:Create(tAvBox, info, { BackgroundColor3 = nt.InputBg }):Play()
        Services.TweenService:Create(tAvStroke, info, { Color = nt.AccentCyan }):Play()
        Services.TweenService:Create(tDispLbl, info, { TextColor3 = nt.TextPrimary }):Play()
        Services.TweenService:Create(tUserLbl, info, { TextColor3 = nt.TextSecondary }):Play()

        for _, m in ipairs(targetMetaRows) do
            Services.TweenService:Create(m.Row, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(m.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans + 0.12 }):Play()
            Services.TweenService:Create(m.Dot, info, { BackgroundColor3 = nt[m.Accent] or nt.AccentPrimary }):Play()
            Services.TweenService:Create(m.Key, info, { TextColor3 = nt.TextSecondary }):Play()
            if m.IsCopyable then
                Services.TweenService:Create(m.Val, info, { TextColor3 = Fn.getLinkBlue() }):Play()
            else
                Services.TweenService:Create(m.Val, info, { TextColor3 = nt.TextPrimary }):Play()
            end
        end

        for _, a in ipairs(actionButtons) do
            Services.TweenService:Create(a.Row, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(a.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(a.Bar, info, { BackgroundColor3 = nt[a.Accent] or nt.AccentPrimary }):Play()
            Services.TweenService:Create(a.Btn, info, { TextColor3 = nt.TextPrimary }):Play()
        end
        refreshActionStates()

        for _, r in ipairs(playerRowRefs) do
            if r.Row and r.Row.Parent then
                Services.TweenService:Create(r.Row, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
                Services.TweenService:Create(r.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
                Services.TweenService:Create(r.Av, info, { BackgroundColor3 = nt.InputBg }):Play()
                Services.TweenService:Create(r.AvStroke, info, { Color = nt.AccentPrimary }):Play()
                Services.TweenService:Create(r.Nick, info, { TextColor3 = nt.TextPrimary }):Play()
                Services.TweenService:Create(r.Handle, info, { TextColor3 = nt.TextSecondary }):Play()
                Services.TweenService:Create(r.Btn, info, { BackgroundColor3 = nt.AccentPrimary }):Play()
            end
        end
    end)
end)

-- ============================================
-- 13) PLAYER (ALL), FUNCTION SETTINGS, SETTINGS & 3D TABS
-- ============================================
scope(function()
    local function makeCard(parent, order, height, titleText, subText, accentKey)
        local t = State.activeTheme
        local card = Instance.new("Frame")
        card.LayoutOrder = order
        card.Parent = parent
        card.Size = UDim2.new(1, 0, 0, height)
        card.BackgroundColor3 = t.CardBg
        card.BackgroundTransparency = t.CardTrans
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.ZIndex = 4
        card.Active = false
        Fn.addCorner(card, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(card, Cfg.SHEEN_CARD)

        local cStroke = Fn.addStroke(card, t.CardStroke, t.StrokeTrans, 1.3)

        local dot = Instance.new("Frame")
        dot.Parent = card
        dot.Position = UDim2.new(0, 14, 0, 14)
        dot.Size = UDim2.new(0, 8, 0, 8)
        dot.BackgroundColor3 = t[accentKey] or t.AccentPrimary
        dot.BorderSizePixel = 0
        dot.ZIndex = 5
        dot.Active = false
        Fn.addCorner(dot, "pill")

        local title = Instance.new("TextLabel")
        title.Parent = card
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 28, 0, 9)
        title.Size = UDim2.new(1, -80, 0, 18)
        title.Font = Enum.Font.GothamBold
        title.Text = titleText
        title.TextSize = 13
        title.TextColor3 = t.TextPrimary
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 5
        title.Active = false

        local sub = Instance.new("TextLabel")
        sub.Parent = card
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.new(0, 14, 0, 28)
        sub.Size = UDim2.new(1, -80, 0, 16)
        sub.Font = Enum.Font.Gotham
        sub.Text = subText
        sub.TextSize = 11
        sub.TextColor3 = t.TextSecondary
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.ZIndex = 5
        sub.Active = false

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(card, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(cStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(dot, info, { BackgroundColor3 = nt[accentKey] or nt.AccentPrimary }):Play()
            Services.TweenService:Create(title, info, { TextColor3 = nt.TextPrimary }):Play()
            Services.TweenService:Create(sub, info, { TextColor3 = nt.TextSecondary }):Play()
        end)

        return card, sub
    end

    local function makeToggle(parent, pos, initialOn)
        local btn = Instance.new("TextButton")
        btn.Parent = parent
        btn.AnchorPoint = Vector2.new(1, 0)
        btn.Position = pos
        btn.Size = UDim2.new(0, 48, 0, 26)
        btn.BackgroundColor3 = initialOn and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.ZIndex = 6
        Fn.addCorner(btn, "pill")

        local knob = Instance.new("Frame")
        knob.Parent = btn
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Position = initialOn and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        knob.Size = UDim2.new(0, 20, 0, 20)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.ZIndex = 7
        knob.Active = false
        Fn.addCorner(knob, "pill")

        local function setVisual(isOn)
            local info = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            Services.TweenService:Create(btn, info, { BackgroundColor3 = isOn and State.activeTheme.AccentGreen or Color3.fromRGB(92, 100, 120) }):Play()
            Services.TweenService:Create(knob, info, { Position = isOn and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }):Play()
        end

        return btn, setVisual
    end

    local function makePill(parent, text, pos, size, isPrimary)
        local t = State.activeTheme
        local b = Instance.new("TextButton")
        b.Parent = parent
        b.Position = pos
        b.Size = size
        b.BackgroundColor3 = isPrimary and t.AccentPrimary or t.InputBg
        b.BackgroundTransparency = isPrimary and 0.06 or 0.04
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.Text = text
        b.TextSize = 12.5
        b.TextColor3 = isPrimary and Color3.fromRGB(255, 255, 255) or t.TextPrimary
        b.AutoButtonColor = false
        b.ZIndex = 6
        Fn.addCorner(b, Cfg.INPUT_CORNER_RADIUS)
        local bStroke = Fn.addStroke(b, isPrimary and t.AccentPrimary or t.CardStroke, isPrimary and 0.45 or t.StrokeTrans, 1.3)

        b.MouseEnter:Connect(function()
            Services.TweenService:Create(b, TweenInfo.new(0.14), {
                BackgroundColor3 = isPrimary and State.activeTheme.AccentCyan or State.activeTheme.CardHover,
                BackgroundTransparency = 0.0,
            }):Play()
        end)
        b.MouseLeave:Connect(function()
            Services.TweenService:Create(b, TweenInfo.new(0.14), {
                BackgroundColor3 = isPrimary and State.activeTheme.AccentPrimary or State.activeTheme.InputBg,
                BackgroundTransparency = isPrimary and 0.06 or 0.04,
            }):Play()
        end)
        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(b, info, {
                BackgroundColor3 = isPrimary and nt.AccentPrimary or nt.InputBg,
                TextColor3 = isPrimary and Color3.fromRGB(255, 255, 255) or nt.TextPrimary,
            }):Play()
            Services.TweenService:Create(bStroke, info, {
                Color = isPrimary and nt.AccentPrimary or nt.CardStroke,
                Transparency = isPrimary and 0.45 or nt.StrokeTrans,
            }):Play()
        end)
        return b
    end

    -- ============================================
    -- PLAYER (ALL) TAB
    -- ============================================
    scope(function()
        local allScroll = Instance.new("ScrollingFrame")
        allScroll.Parent = UI.PlayerAllTab.Content
        allScroll.Position = UDim2.new(0, -2, 0, -2)
        allScroll.Size = UDim2.new(1, 4, 1, 4)
        allScroll.BackgroundTransparency = 1
        allScroll.BorderSizePixel = 0
        allScroll.ScrollBarThickness = 2
        allScroll.ScrollBarImageColor3 = State.activeTheme.TextSecondary
        allScroll.ScrollBarImageTransparency = 0.65
        allScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        allScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        allScroll.ZIndex = 3

        local allLayout = Instance.new("UIListLayout")
        allLayout.Parent = allScroll
        allLayout.SortOrder = Enum.SortOrder.LayoutOrder
        allLayout.Padding = UDim.new(0, 8)
        Fn.addPadding(allScroll, 2, 6, 2, 8)

        local function pickRandomOtherPlayer()
            local pool = Fn.getOtherPlayers()
            if #pool == 0 then return nil end
            return pool[math.random(1, #pool)]
        end

        local espCard, espSub = makeCard(allScroll, 1, 54, "ESP All", "Highlight everyone except you", "AccentPurple")
        local espBtn, setEspVisual = makeToggle(espCard, UDim2.new(1, -14, 0, 14), State.espAllEnabled)

        Fn.syncEspAllToggle = function()
            setEspVisual(State.espAllEnabled)
        end
        espBtn.MouseButton1Click:Connect(function()
            State.espAllEnabled = not State.espAllEnabled
            if State.espAllEnabled then
                State.targetEspEnabled = false
                State.espTargetPlayer = nil
            end
            Fn.rebuildEsp()
            setEspVisual(State.espAllEnabled)
            if Fn.refreshActionStates then pcall(Fn.refreshActionStates) end
            Fn.notify("ESP All", State.espAllEnabled and "Highlighting all other players" or "Disabled", "AccentPurple", 1.8)
        end)

        local flingAllCard = makeCard(allScroll, 2, 54, "Fling All", "Fling everyone except you", "AccentOrange")
        local flingAllBtn = makePill(flingAllCard, "Fling All", UDim2.new(1, -104, 0, 10), UDim2.new(0, 90, 0, 34), true)
        flingAllBtn.MouseButton1Click:Connect(function()
            local targets = Fn.getOtherPlayers()
            if #targets == 0 then
                Fn.notify("Fling All", "No other players in server", "AccentRed", 1.8)
                return
            end
            Fn.notify("Fling All", string.format("Flinging %d players", #targets), "AccentOrange", 1.8)
            task.spawn(function()
                for _, plr in ipairs(targets) do
                    if plr.Parent == Services.Players then
                        Fn.flingPlayer(plr, true)
                        task.wait(0.15)
                    end
                end
            end)
        end)

        local loopFlingAllCard, loopFlingAllSub = makeCard(allScroll, 3, 54, "Loop Fling All", "Continuously fling all other players", "AccentOrange")
        local loopFlingAllBtn, setLoopFlingAllVisual = makeToggle(loopFlingAllCard, UDim2.new(1, -14, 0, 14), State.loopFlingAll)
        Fn.setLoopFlingAllVisual = setLoopFlingAllVisual
        loopFlingAllBtn.MouseButton1Click:Connect(function()
            State.loopFlingAll = not State.loopFlingAll
            setLoopFlingAllVisual(State.loopFlingAll)
            if State.loopFlingAll then
                Fn.stopLoopFling()
                local tok = State.loopFlingAllToken + 1
                State.loopFlingAllToken = tok
                Fn.notify("Loop Fling All", "Started loop flinging others", "AccentOrange", 1.8)
                task.spawn(function()
                    while State.loopFlingAll and State.loopFlingAllToken == tok and UI.ScreenGui and UI.ScreenGui.Parent do
                        for _, plr in ipairs(Fn.getOtherPlayers()) do
                            if not State.loopFlingAll or State.loopFlingAllToken ~= tok then break end
                            if plr.Parent == Services.Players then
                                Fn.flingPlayer(plr, true)
                                task.wait(0.15)
                            end
                        end
                        task.wait(0.25)
                    end
                end)
            else
                Fn.stopLoopFlingAll()
                Fn.notify("Loop Fling All", "Stopped loop flinging others", "AccentOrange", 1.8)
            end
        end)
        local viewRandCard, viewRandSub = makeCard(allScroll, 4, 54, "View Random", "Cycle camera between other players", "AccentCyan")
        local viewRandBtn, setViewRandVisual = makeToggle(viewRandCard, UDim2.new(1, -14, 0, 14), State.viewRandomActive)
        Fn.syncViewRandomToggle = function()
            setViewRandVisual(State.viewRandomActive)
        end
        viewRandBtn.MouseButton1Click:Connect(function()
            if State.viewRandomActive then
                Fn.stopView()
                setViewRandVisual(false)
                Fn.notify("View Random", "Stopped cycling camera", "AccentCyan", 1.8)
            else
                local target = pickRandomOtherPlayer()
                if not target then
                    Fn.notify("View Random", "No other players in server", "AccentRed", 1.8)
                    return
                end
                State.viewRandomActive = true
                local tok = State.viewRandomToken + 1
                State.viewRandomToken = tok
                setViewRandVisual(true)
                Fn.setCameraToPlayer(target)
                Fn.notify("View Random", "Viewing " .. (target.DisplayName or target.Name), "AccentGreen", 1.8)
                task.spawn(function()
                    while State.viewRandomActive and State.viewRandomToken == tok and UI.ScreenGui and UI.ScreenGui.Parent do
                        task.wait(3.0)
                        if not State.viewRandomActive or State.viewRandomToken ~= tok then break end
                        local nextPlr = pickRandomOtherPlayer()
                        if nextPlr then Fn.setCameraToPlayer(nextPlr) end
                    end
                end)
            end
        end)

        local gotoRandCard = makeCard(allScroll, 5, 54, "Goto Random", "Teleport to a random player", "AccentPrimary")
        local gotoRandBtn = makePill(gotoRandCard, "Goto", UDim2.new(1, -94, 0, 10), UDim2.new(0, 80, 0, 34), true)
        gotoRandBtn.MouseButton1Click:Connect(function()
            local target = pickRandomOtherPlayer()
            local lp = Services.Players.LocalPlayer
            local myRoot = lp and Fn.getRoot(lp)
            local tRoot = target and Fn.getRoot(target)
            if myRoot and tRoot then
                myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3.5)
                Fn.notify("Goto Random", "Teleported to " .. (target.DisplayName or target.Name), "AccentGreen", 1.8)
            else
                Fn.notify("Goto Random", "No valid target found", "AccentRed", 1.8)
            end
        end)

        local flingRandCard = makeCard(allScroll, 6, 54, "Fling Random", "Fling a random player (excludes you)", "AccentPink")
        local flingRandBtn = makePill(flingRandCard, "Fling", UDim2.new(1, -94, 0, 10), UDim2.new(0, 80, 0, 34), true)
        flingRandBtn.MouseButton1Click:Connect(function()
            local target = pickRandomOtherPlayer()
            if not target then
                Fn.notify("Fling Random", "No other players in server", "AccentRed", 1.8)
                return
            end
            Fn.notify("Fling Random", "Flinging " .. (target.DisplayName or target.Name), "AccentPink", 1.8)
            task.spawn(function()
                Fn.flingPlayer(target, false)
            end)
        end)

        Fn.onThemeApply(function(nt, info)
            allScroll.ScrollBarImageColor3 = nt.TextSecondary
            setEspVisual(State.espAllEnabled)
            setLoopFlingAllVisual(State.loopFlingAll)
            setViewRandVisual(State.viewRandomActive)
            Services.TweenService:Create(espSub, info, { TextColor3 = nt.TextSecondary }):Play()
            Services.TweenService:Create(loopFlingAllSub, info, { TextColor3 = nt.TextSecondary }):Play()
            Services.TweenService:Create(viewRandSub, info, { TextColor3 = nt.TextSecondary }):Play()
        end)
    end)

    -- ============================================
    -- FUNCTION SETTINGS TAB (Left: ESP | Right: Loop Fling)
    -- ============================================
    scope(function()
        local t = State.activeTheme
        local gap = Cfg.GAP

        local leftCol = Instance.new("Frame")
        leftCol.Name = "EspSettingsCol"
        leftCol.Parent = UI.FunctionSettingsTab.Content
        leftCol.Size = UDim2.new(0.5, -gap / 2, 1, 0)
        leftCol.BackgroundColor3 = t.CardBg
        leftCol.BackgroundTransparency = t.CardTrans
        leftCol.BorderSizePixel = 0
        leftCol.ZIndex = 4
        Fn.addCorner(leftCol, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(leftCol, Cfg.SHEEN_CARD)
        local leftStroke = Fn.addStroke(leftCol, t.CardStroke, t.StrokeTrans, 1.3)

        local espLbl = Instance.new("TextLabel")
        espLbl.Parent = leftCol
        espLbl.BackgroundTransparency = 1
        espLbl.Position = UDim2.new(0, 14, 0, 12)
        espLbl.Size = UDim2.new(1, -28, 0, 22)
        espLbl.Font = Enum.Font.GothamBold
        espLbl.Text = "ESP"
        espLbl.TextSize = 14
        espLbl.TextColor3 = t.AccentCyan
        espLbl.TextXAlignment = Enum.TextXAlignment.Left
        espLbl.ZIndex = 5

        local espRows = {}
        local function addEspToggleRow(order, labelText, getter, setter)
            local row = Instance.new("Frame")
            row.Parent = leftCol
            row.Position = UDim2.new(0, 10, 0, 42 + (order - 1) * 44)
            row.Size = UDim2.new(1, -20, 0, 38)
            row.BackgroundColor3 = t.InputBg
            row.BackgroundTransparency = 0.08
            row.BorderSizePixel = 0
            row.ZIndex = 5
            Fn.addCorner(row, 10)
            local st = Fn.addStroke(row, t.CardStroke, t.StrokeTrans, 1.2)

            local lbl = Instance.new("TextLabel")
            lbl.Parent = row
            lbl.BackgroundTransparency = 1
            lbl.Position = UDim2.new(0, 10, 0, 0)
            lbl.Size = UDim2.new(1, -68, 1, 0)
            lbl.Font = Enum.Font.GothamSemibold
            lbl.Text = labelText
            lbl.TextSize = 12
            lbl.TextColor3 = t.TextPrimary
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.ZIndex = 6

            local tog, setVis = makeToggle(row, UDim2.new(1, -8, 0, 6), getter())
            tog.MouseButton1Click:Connect(function()
                local nextVal = not getter()
                setter(nextVal)
                setVis(nextVal)
                Fn.saveConfig()
            end)

            table.insert(espRows, { Row = row, Stroke = st, Lbl = lbl, Getter = getter, SetVis = setVis })
        end

        addEspToggleRow(1, "ESP Team", function() return State.espTeamEnabled end, function(v) State.espTeamEnabled = v end)
        addEspToggleRow(2, "ESP Distance", function() return State.espDistanceEnabled end, function(v) State.espDistanceEnabled = v end)
        addEspToggleRow(3, "ESP Health", function() return State.espHealthEnabled end, function(v) State.espHealthEnabled = v end)

        local espColorBtn = makePill(leftCol, "ESP Colour Change", UDim2.new(0, 10, 0, 174), UDim2.new(1, -20, 0, 38), true)
        espColorBtn.TextXAlignment = Enum.TextXAlignment.Left
        espColorBtn.Text = "   ESP Colour Change"
        local espColorPreview = Instance.new("Frame")
        espColorPreview.Name = "ESPColourPreview"
        espColorPreview.Parent = espColorBtn
        espColorPreview.AnchorPoint = Vector2.new(1, 0.5)
        espColorPreview.Position = UDim2.new(1, -10, 0.5, 0)
        espColorPreview.Size = UDim2.new(0, 22, 0, 22)
        espColorPreview.BackgroundColor3 = State.espColor
        espColorPreview.BackgroundTransparency = 1 - State.espVisibility
        espColorPreview.BorderSizePixel = 0
        espColorPreview.ZIndex = espColorBtn.ZIndex + 1
        Fn.addCorner(espColorPreview, "pill")
        local espColorPreviewStroke = Fn.addStroke(espColorPreview, Color3.fromRGB(255, 255, 255), 1 - (State.espVisibility * 0.95), 2)
        Fn.espColorButtonPreview = espColorPreview
        espColorBtn.MouseButton1Click:Connect(function()
            Fn.openColorPalette()
        end)
        Fn.onThemeApply(function(nt, info)
            local edge = math.floor(State.espContrast * 255 + 0.5)
            Services.TweenService:Create(espColorPreviewStroke, info, {
                Color = Color3.fromRGB(edge, edge, edge),
                Transparency = 1 - (State.espVisibility * 0.95)
            }):Play()
        end)

        local rightCol = Instance.new("Frame")
        rightCol.Name = "LoopFlingSettingsCol"
        rightCol.Parent = UI.FunctionSettingsTab.Content
        rightCol.AnchorPoint = Vector2.new(1, 0)
        rightCol.Position = UDim2.new(1, 0, 0, 0)
        rightCol.Size = UDim2.new(0.5, -gap / 2, 1, 0)
        rightCol.BackgroundColor3 = t.CardBg
        rightCol.BackgroundTransparency = t.CardTrans
        rightCol.BorderSizePixel = 0
        rightCol.ZIndex = 4
        Fn.addCorner(rightCol, Cfg.CARD_CORNER_RADIUS)
        Fn.addSheen(rightCol, Cfg.SHEEN_CARD)
        local rightStroke = Fn.addStroke(rightCol, t.CardStroke, t.StrokeTrans, 1.3)

        local lfLbl = Instance.new("TextLabel")
        lfLbl.Parent = rightCol
        lfLbl.BackgroundTransparency = 1
        lfLbl.Position = UDim2.new(0, 14, 0, 12)
        lfLbl.Size = UDim2.new(1, -28, 0, 22)
        lfLbl.Font = Enum.Font.GothamBold
        lfLbl.Text = "Loop Fling"
        lfLbl.TextSize = 14
        lfLbl.TextColor3 = t.AccentOrange
        lfLbl.TextXAlignment = Enum.TextXAlignment.Left
        lfLbl.ZIndex = 5

        local rowA = Instance.new("Frame")
        rowA.Parent = rightCol
        rowA.Position = UDim2.new(0, 10, 0, 42)
        rowA.Size = UDim2.new(1, -20, 0, 38)
        rowA.BackgroundColor3 = t.InputBg
        rowA.BackgroundTransparency = 0.08
        rowA.BorderSizePixel = 0
        rowA.ZIndex = 5
        Fn.addCorner(rowA, 10)
        local rowAStroke = Fn.addStroke(rowA, t.CardStroke, t.StrokeTrans, 1.2)

        local lblA = Instance.new("TextLabel")
        lblA.Parent = rowA
        lblA.BackgroundTransparency = 1
        lblA.Position = UDim2.new(0, 10, 0, 0)
        lblA.Size = UDim2.new(1, -68, 1, 0)
        lblA.Font = Enum.Font.GothamSemibold
        lblA.Text = "Toggle A (Soon)"
        lblA.TextSize = 12
        lblA.TextColor3 = t.TextPrimary
        lblA.TextXAlignment = Enum.TextXAlignment.Left
        lblA.ZIndex = 6

        local togA, setTogAVisual = makeToggle(rowA, UDim2.new(1, -8, 0, 6), State.toggleA)
        togA.MouseButton1Click:Connect(function()
            State.toggleA = not State.toggleA
            setTogAVisual(State.toggleA)
            Fn.saveConfig()
            Fn.notify("Toggle A", "Placeholder toggle updated", "AccentOrange", 1.6)
        end)

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(leftCol, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(leftStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(espLbl, info, { TextColor3 = nt.AccentCyan }):Play()
            Services.TweenService:Create(rightCol, info, { BackgroundColor3 = nt.CardBg, BackgroundTransparency = nt.CardTrans }):Play()
            Services.TweenService:Create(rightStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(lfLbl, info, { TextColor3 = nt.AccentOrange }):Play()
            Services.TweenService:Create(rowA, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(rowAStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(lblA, info, { TextColor3 = nt.TextPrimary }):Play()
            setTogAVisual(State.toggleA)
            for _, r in ipairs(espRows) do
                Services.TweenService:Create(r.Row, info, { BackgroundColor3 = nt.InputBg }):Play()
                Services.TweenService:Create(r.Stroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
                Services.TweenService:Create(r.Lbl, info, { TextColor3 = nt.TextPrimary }):Play()
                r.SetVis(r.Getter())
            end
        end)
    end)

    -- ============================================
    -- SETTINGS TAB
    -- ============================================
    local scroll = Instance.new("ScrollingFrame")
    scroll.Parent = UI.SettingsTab.Content
    scroll.Position = UDim2.new(0, -2, 0, -2)
    scroll.Size = UDim2.new(1, 4, 1, 4)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 2
    scroll.ScrollBarImageColor3 = State.activeTheme.TextSecondary
    scroll.ScrollBarImageTransparency = 0.65
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 3

    local sLayout = Instance.new("UIListLayout")
    sLayout.Parent = scroll
    sLayout.SortOrder = Enum.SortOrder.LayoutOrder
    sLayout.Padding = UDim.new(0, 10)
    Fn.addPadding(scroll, 2, 6, 2, 8)

    -- 1) Theme Dropdown Card
    scope(function()
        local t = State.activeTheme
        local themeCard = makeCard(scroll, 1, Cfg.THEME_CLOSED_H, "Theme", "Choose a high-contrast glass theme for Broa", "AccentCyan")

        local dBtn = Instance.new("TextButton")
        dBtn.Parent = themeCard
        dBtn.Position = UDim2.new(0, 14, 0, 50)
        dBtn.Size = UDim2.new(1, -28, 0, 34)
        dBtn.BackgroundColor3 = t.InputBg
        dBtn.BackgroundTransparency = 0.04
        dBtn.BorderSizePixel = 0
        dBtn.Text = ""
        dBtn.AutoButtonColor = false
        dBtn.ZIndex = 6
        Fn.addCorner(dBtn, Cfg.INPUT_CORNER_RADIUS)
        local dBtnStroke = Fn.addStroke(dBtn, t.CardStroke, t.StrokeTrans, 1.3)

        local dDot = Instance.new("Frame")
        dDot.Parent = dBtn
        dDot.AnchorPoint = Vector2.new(0, 0.5)
        dDot.Position = UDim2.new(0, 12, 0.5, 0)
        dDot.Size = UDim2.new(0, 10, 0, 10)
        dDot.BackgroundColor3 = t.AccentPrimary
        dDot.BorderSizePixel = 0
        dDot.ZIndex = 7
        dDot.Active = false
        Fn.addCorner(dDot, "pill")

        local dLbl = Instance.new("TextLabel")
        dLbl.Parent = dBtn
        dLbl.BackgroundTransparency = 1
        dLbl.Position = UDim2.new(0, 30, 0, 0)
        dLbl.Size = UDim2.new(1, -58, 1, 0)
        dLbl.Font = Enum.Font.GothamSemibold
        dLbl.Text = State.currentThemeName
        dLbl.TextSize = 13
        dLbl.TextColor3 = t.TextPrimary
        dLbl.TextXAlignment = Enum.TextXAlignment.Left
        dLbl.ZIndex = 7
        dLbl.Active = false

        local dArrow = Instance.new("TextLabel")
        dArrow.Parent = dBtn
        dArrow.BackgroundTransparency = 1
        dArrow.AnchorPoint = Vector2.new(1, 0.5)
        dArrow.Position = UDim2.new(1, -12, 0.5, 0)
        dArrow.Size = UDim2.new(0, 18, 0, 18)
        dArrow.Font = Enum.Font.GothamBold
        dArrow.Text = "v"
        dArrow.TextSize = 12
        dArrow.TextColor3 = t.TextSecondary
        dArrow.ZIndex = 7
        dArrow.Active = false

        local dList = Instance.new("Frame")
        dList.Parent = themeCard
        dList.Position = UDim2.new(0, 14, 0, Cfg.THEME_CLOSED_H)
        dList.Size = UDim2.new(1, -28, 0, Cfg.THEME_LIST_H)
        dList.BackgroundTransparency = 1
        dList.ClipsDescendants = true
        dList.Visible = false
        dList.ZIndex = 6
        dList.Active = false

        local dListLayout = Instance.new("UIListLayout")
        dListLayout.Parent = dList
        dListLayout.SortOrder = Enum.SortOrder.LayoutOrder
        dListLayout.Padding = UDim.new(0, Cfg.THEME_LIST_GAP)

        local function setOpen(open)
            State.dropdownOpen = open
            State.dropAnimToken = State.dropAnimToken + 1
            local myTok = State.dropAnimToken
            local info = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

            if open then dList.Visible = true end
            Services.TweenService:Create(themeCard, info, { Size = UDim2.new(1, 0, 0, open and Cfg.THEME_OPEN_H or Cfg.THEME_CLOSED_H) }):Play()
            Services.TweenService:Create(dArrow, info, { Rotation = open and 180 or 0 }):Play()

            if not open then
                task.delay(0.24, function()
                    if State.dropAnimToken == myTok and not State.dropdownOpen and dList and dList.Parent then
                        dList.Visible = false
                    end
                end)
            end
        end

        dBtn.MouseButton1Click:Connect(function() setOpen(not State.dropdownOpen) end)

        for idx, name in ipairs(Themes.Order) do
            local preset = Themes.Presets[name]
            local isCur = (name == State.currentThemeName)

            local opt = Instance.new("TextButton")
            opt.LayoutOrder = idx
            opt.Parent = dList
            opt.Size = UDim2.new(1, 0, 0, Cfg.THEME_ROW_H)
            opt.BackgroundColor3 = isCur and t.AccentPrimary or t.InputBg
            opt.BackgroundTransparency = isCur and 0.22 or 0.06
            opt.BorderSizePixel = 0
            opt.Text = ""
            opt.AutoButtonColor = false
            opt.ZIndex = 7
            Fn.addCorner(opt, 9)

            local sw = Instance.new("Frame")
            sw.Parent = opt
            sw.AnchorPoint = Vector2.new(0, 0.5)
            sw.Position = UDim2.new(0, 10, 0.5, 0)
            sw.Size = UDim2.new(0, 11, 0, 11)
            sw.BackgroundColor3 = preset.AccentPrimary
            sw.BorderSizePixel = 0
            sw.ZIndex = 8
            sw.Active = false
            Fn.addCorner(sw, "pill")

            local optText = Instance.new("TextLabel")
            optText.Parent = opt
            optText.BackgroundTransparency = 1
            optText.Position = UDim2.new(0, 28, 0, 0)
            optText.Size = UDim2.new(1, -66, 1, 0)
            optText.Font = Enum.Font.GothamSemibold
            optText.Text = name
            optText.TextSize = 12
            optText.TextColor3 = isCur and Color3.fromRGB(255, 255, 255) or t.TextPrimary
            optText.TextXAlignment = Enum.TextXAlignment.Left
            optText.ZIndex = 8
            optText.Active = false

            local tag = Instance.new("TextLabel")
            tag.Parent = opt
            tag.BackgroundTransparency = 1
            tag.AnchorPoint = Vector2.new(1, 0.5)
            tag.Position = UDim2.new(1, -10, 0.5, 0)
            tag.Size = UDim2.new(0, 44, 0, 18)
            tag.Font = Enum.Font.GothamBold
            tag.Text = isCur and "ON" or ""
            tag.TextSize = 10
            tag.TextColor3 = Color3.fromRGB(255, 255, 255)
            tag.TextXAlignment = Enum.TextXAlignment.Right
            tag.ZIndex = 8
            tag.Active = false

            opt.MouseEnter:Connect(function()
                Services.TweenService:Create(opt, TweenInfo.new(0.12), { BackgroundColor3 = State.activeTheme.CardHover, BackgroundTransparency = 0.02 }):Play()
            end)
            opt.MouseLeave:Connect(function()
                local sel = (name == State.currentThemeName)
                Services.TweenService:Create(opt, TweenInfo.new(0.12), {
                    BackgroundColor3 = sel and State.activeTheme.AccentPrimary or State.activeTheme.InputBg,
                    BackgroundTransparency = sel and 0.22 or 0.06,
                }):Play()
            end)
            opt.MouseButton1Click:Connect(function()
                Fn.applyTheme(name)
                setOpen(false)
            end)

            table.insert(State.dropOptionButtons, { Name = name, Btn = opt, Text = optText, Tag = tag })
        end

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(dBtn, info, { BackgroundColor3 = nt.InputBg }):Play()
            Services.TweenService:Create(dBtnStroke, info, { Color = nt.CardStroke, Transparency = nt.StrokeTrans }):Play()
            Services.TweenService:Create(dDot, info, { BackgroundColor3 = nt.AccentPrimary }):Play()
            Services.TweenService:Create(dLbl, info, { TextColor3 = nt.TextPrimary }):Play()
            Services.TweenService:Create(dArrow, info, { TextColor3 = nt.TextSecondary }):Play()
            dLbl.Text = State.currentThemeName

            for _, item in ipairs(State.dropOptionButtons) do
                local sel = (item.Name == State.currentThemeName)
                Services.TweenService:Create(item.Btn, info, {
                    BackgroundColor3 = sel and nt.AccentPrimary or nt.InputBg,
                    BackgroundTransparency = sel and 0.22 or 0.06,
                }):Play()
                Services.TweenService:Create(item.Text, info, { TextColor3 = sel and Color3.fromRGB(255, 255, 255) or nt.TextPrimary }):Play()
                item.Tag.Text = sel and "ON" or ""
            end
        end)
    end)

    -- 2) Save Config Toggle Card
    scope(function()
        local cfgCard, cfgSub = makeCard(scroll, 2, 54, "Save Config", "", "AccentCyan")
        local cfgBtn, setCfgVisual = makeToggle(cfgCard, UDim2.new(1, -14, 0, 14), State.saveConfigEnabled)

        local function refreshCfgUI()
            setCfgVisual(State.saveConfigEnabled)
            if not State.hasFileApi then
                cfgSub.Text = "File API unavailable in this environment"
            elseif State.saveConfigEnabled then
                cfgSub.Text = string.format("Auto-saving settings -> %s", State.activeConfigPath)
            else
                cfgSub.Text = "Off - settings changes will not be written to disk"
            end
        end

    cfgBtn.MouseButton1Click:Connect(function()
        State.saveConfigEnabled = not State.saveConfigEnabled
        if not State.saveConfigEnabled then
            State.saveThemeEnabled = false
        end
        Fn.saveConfig(nil, true)
        if Fn.syncSaveThemeToggle then pcall(Fn.syncSaveThemeToggle) end
        refreshCfgUI()
    end)

        Fn.onThemeApply(refreshCfgUI)
        refreshCfgUI()
    end)

    -- 3) Save Theme Toggle Card
    scope(function()
        local saveCard, saveSub = makeCard(scroll, 3, 54, "Save Theme", "", "AccentGreen")
        local saveBtn, setSaveVisual = makeToggle(saveCard, UDim2.new(1, -14, 0, 14), State.saveThemeEnabled)

        local function refreshSaveUI()
            setSaveVisual(State.saveThemeEnabled)
            if not State.hasFileApi then
                saveSub.Text = "File API unavailable in this environment"
            elseif State.saveThemeEnabled then
                saveSub.Text = string.format("Saved (%s) -> %s", State.currentThemeName, State.activeConfigPath)
            else
                saveSub.Text = string.format("Off -> %s", State.activeConfigPath)
            end
        end

        saveBtn.MouseButton1Click:Connect(function()
            if not State.saveConfigEnabled then
                State.saveThemeEnabled = false
                refreshSaveUI()
                saveSub.Text = "Turn on Save Config first"
                Fn.notify("Save Theme", "Enable Save Config before using Save Theme", "AccentOrange", 2)
                return
            end
            State.saveThemeEnabled = not State.saveThemeEnabled
            local saved = Fn.saveConfig(State.saveThemeEnabled and State.currentThemeName or "Default", true)
            refreshSaveUI()
            if not saved then
                saveSub.Text = "Save failed — check file permissions"
            end
        end)

        Fn.syncSaveThemeToggle = refreshSaveUI
        Fn.onThemeApply(refreshSaveUI)
        refreshSaveUI()
    end)

    -- 4) Auto Execute Toggle Card
    scope(function()
        local reloadURL = "https://raw.githubusercontent.com/Bro-broa3/Bro_broa-scripts/refs/heads/main/Broa%20Rework"
        local aeCard, aeSub = makeCard(scroll, 4, 54, "Auto Execute", "", "AccentPurple")
        local aeBtn, setAeVisual = makeToggle(aeCard, UDim2.new(1, -14, 0, 14), State.autoExecuteEnabled)

        local queueEnv = _G
        if type(getgenv) == "function" then
            local ok, shared = pcall(getgenv)
            if ok and type(shared) == "table" then queueEnv = shared end
        end
        local queueFlagKey = "__BROA_GUI_AUTOEXEC_QUEUED_V1"

        local function queueReload()
            if queueEnv[queueFlagKey] == true then return true end

            local queueFn = queue_on_teleport or queueonteleport
            if type(queueFn) ~= "function" then
                return false, "Teleport queue API unavailable"
            end
            if not State.hasFileApi then
                return false, "File APIs are required to preserve the toggle state"
            end

            local configPath = State.activeConfigPath
            local queuedCode = string.format([[
                task.wait(0.1)
                local shouldReload = false
                pcall(function()
                    if type(isfile) == "function" and type(readfile) == "function"
                    and isfile(%q) then
                        local config = game:GetService("HttpService"):JSONDecode(readfile(%q))
                        shouldReload = config.autoExecute == true
                    end
                end)
                if shouldReload then
                    loadstring(game:HttpGet(%q))()
                end
            ]], configPath, configPath, reloadURL)

            local ok, err = pcall(queueFn, queuedCode)
            if ok then queueEnv[queueFlagKey] = true end
            return ok, err
        end

        local function refreshAeUI()
            setAeVisual(State.autoExecuteEnabled)
            aeSub.Text = State.autoExecuteEnabled
                and "ON - reloads automatically after teleport"
                or "OFF - manual execution only"
        end

        aeBtn.MouseButton1Click:Connect(function()
            if not State.autoExecuteEnabled then
                if type(queue_on_teleport) ~= "function" and type(queueonteleport) ~= "function" then
                    Fn.notify("Auto Execute", "This executor does not support teleport queueing", "AccentRed", 2.2)
                    return
                end
                if not State.hasFileApi then
                    Fn.notify("Auto Execute", "File APIs are required to save the setting", "AccentRed", 2.2)
                    return
                end

                State.autoExecuteEnabled = true
                local saved = Fn.saveConfig(nil, true)
                local queued, queueError = queueReload()
                if not saved or not queued then
                    State.autoExecuteEnabled = false
                    Fn.saveConfig(nil, true)
                    refreshAeUI()
                    Fn.notify("Auto Execute", tostring(queueError or "Could not save the setting"), "AccentRed", 2.2)
                    return
                end

                Fn.notify("Auto Execute", "Enabled - reload queued for the next teleport", "AccentGreen", 2.0)
            else
                State.autoExecuteEnabled = false
                queueEnv[queueFlagKey] = nil
                if State.highPingHopEnabled then
                    State.highPingHopEnabled = false
                    State.highPingHopTries = 0
                    Fn.syncHighPingHopToggle()
                end
                local saved = Fn.saveConfig(nil, true)
                if saved then
                    Fn.notify("Auto Execute", "Disabled - queued reload will be skipped", "AccentPurple", 2.0)
                else
                    Fn.notify("Auto Execute", "Disabled for this session; config could not be saved", "AccentOrange", 2.2)
                end
            end

            refreshAeUI()
        end)

        Fn.onThemeApply(refreshAeUI)
        refreshAeUI()

        -- Re-queue after a fresh script load when the saved setting is ON.
        if State.autoExecuteEnabled then
            local queued, queueError = queueReload()
            if not queued then
                Fn.notify("Auto Execute", tostring(queueError or "Could not queue reload"), "AccentRed", 2.2)
            end
        end
    end)

    -- 5) Keybinds Toggle & Rebind Card
    scope(function()
        local kbCard, kbSub = makeCard(scroll, 5, 98, "Keybinds", "", "AccentOrange")
        local kbToggle, setKbVisual = makeToggle(kbCard, UDim2.new(1, -14, 0, 12), State.keybindsEnabled)
        local keyBtn = makePill(kbCard, "Toggle Key: " .. State.toggleKey.Name, UDim2.new(0, 14, 1, -46), UDim2.new(1, -28, 0, 34), false)

        local function refreshKbUI()
            setKbVisual(State.keybindsEnabled)
            keyBtn.Text = State.bindingKey and "Press any key... (ESC to cancel)" or ("Toggle Key: " .. State.toggleKey.Name)
            kbSub.Text = State.keybindsEnabled
                and string.format("Press [%s] to hide / show Broa", State.toggleKey.Name)
                or "Disabled - turn on to toggle GUI with a key"
        end

        kbToggle.MouseButton1Click:Connect(function()
            State.keybindsEnabled = not State.keybindsEnabled
            Fn.saveConfig()
            refreshKbUI()
        end)

        keyBtn.MouseButton1Click:Connect(function()
            State.bindingKey = true
            refreshKbUI()
        end)

        Fn.track(Services.UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            if State.bindingKey then
                State.bindingKey = false
                if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
                    State.toggleKey = input.KeyCode
                    Fn.saveConfig()
                end
                refreshKbUI()
                return
            end
            if State.keybindsEnabled and not gameProcessed and input.KeyCode == State.toggleKey then
                Fn.toggleMinimize()
            end
        end))

        Fn.onThemeApply(refreshKbUI)
        refreshKbUI()
    end)

    -- 6) Anti-AFK Toggle Card
    scope(function()
        local afkCard, afkSub = makeCard(scroll, 6, 54, "Anti-AFK", "", "AccentPink")
        local afkBtn, setAfkVisual = makeToggle(afkCard, UDim2.new(1, -14, 0, 14), State.antiAfkEnabled)

        local function refreshAfkUI()
            setAfkVisual(State.antiAfkEnabled)
            afkSub.Text = State.antiAfkEnabled and "Active - preventing 20-minute idle kick" or "Off - click to block automatic idle kick"
        end

        afkBtn.MouseButton1Click:Connect(function()
            State.antiAfkEnabled = not State.antiAfkEnabled
            Fn.saveConfig()
            refreshAfkUI()
        end)

        local lp = Services.Players.LocalPlayer
        if lp then
            Fn.track(lp.Idled:Connect(function()
                if not State.antiAfkEnabled then return end
                pcall(function()
                    Services.VirtualUser:CaptureController()
                    Services.VirtualUser:ClickButton2(Vector2.new())
                end)
            end))
        end

        Fn.onThemeApply(refreshAfkUI)
        refreshAfkUI()
    end)

    -- 7) Auto GUI Scale Card
    scope(function()
        local t = State.activeTheme
        local scaleCard, scaleSub = makeCard(
            scroll, 7, 114,
            "Auto GUI Scale",
            string.format("Base 1.00x | Min %.2fx | Max %.2fx", Cfg.MIN_SCALE, Cfg.MAX_SCALE),
            "AccentPrimary"
        )
        local autoBtn, setAutoVisual = makeToggle(scaleCard, UDim2.new(1, -14, 0, 10), State.autoScaleEnabled)
        Fn.onThemeApply(function() setAutoVisual(State.autoScaleEnabled) end)

        local row = Instance.new("Frame")
        row.Parent = scaleCard
        row.AnchorPoint = Vector2.new(0, 1)
        row.Position = UDim2.new(0, 14, 1, -12)
        row.Size = UDim2.new(1, -28, 0, 34)
        row.BackgroundTransparency = 1
        row.ZIndex = 5
        row.Active = false

        local minusBtn = makePill(row, "- 0.05", UDim2.new(0, 0, 0, 0),    UDim2.new(0.28, -4, 1, 0), false)
        local plusBtn  = makePill(row, "+ 0.05", UDim2.new(0.72, 4, 0, 0), UDim2.new(0.28, -4, 1, 0), false)

        local scaleBox = Instance.new("TextBox")
        scaleBox.Name = "ScaleNumberInput"
        scaleBox.Parent = row
        scaleBox.Position = UDim2.new(0.28, 2, 0, 0)
        scaleBox.Size = UDim2.new(0.44, -4, 1, 0)
        scaleBox.BackgroundColor3 = t.AccentPrimary
        scaleBox.BackgroundTransparency = 0.06
        scaleBox.BorderSizePixel = 0
        scaleBox.Font = Enum.Font.GothamBold
        scaleBox.Text = string.format("%.2fx", State.currentBaseScale)
        scaleBox.TextSize = 13
        scaleBox.TextXAlignment = Enum.TextXAlignment.Center
        scaleBox.TextYAlignment = Enum.TextYAlignment.Center
        scaleBox.TextColor3 = Color3.fromRGB(255, 255, 255)
        scaleBox.ClearTextOnFocus = true
        scaleBox.ZIndex = 6
        Fn.addCorner(scaleBox, Cfg.INPUT_CORNER_RADIUS)
        local scaleBoxStroke = Fn.addStroke(scaleBox, t.AccentPrimary, 0.35, 1.3)
        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(scaleBox, info, {BackgroundColor3 = nt.AccentPrimary}):Play()
            Services.TweenService:Create(scaleBoxStroke, info, {Color = nt.AccentPrimary}):Play()
        end)

        scaleBox.FocusLost:Connect(function()
            local raw = (scaleBox.Text or ""):gsub("[xX%s]", "")
            local num = tonumber(raw)
            if num then
                State.autoScaleEnabled = false
                State.manualScale = math.clamp(math.floor(num * 100 + 0.5) / 100, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
                setAutoVisual(false)
                Fn.refreshUIScale()
                Fn.saveConfig()
            end
            scaleBox.Text = string.format("%.2fx", State.currentBaseScale)
        end)

        table.insert(State.onScaleChanged, function(activeScale)
            scaleSub.Text = string.format(
                "Base 1.00x | Min %.2fx | Max %.2fx | %s",
                Cfg.MIN_SCALE, Cfg.MAX_SCALE, State.autoScaleEnabled and "Auto" or "Manual"
            )
            if not scaleBox:IsFocused() then scaleBox.Text = string.format("%.2fx", activeScale) end
        end)

        autoBtn.MouseButton1Click:Connect(function()
            State.autoScaleEnabled = not State.autoScaleEnabled
            if not State.autoScaleEnabled then State.manualScale = State.currentBaseScale end
            setAutoVisual(State.autoScaleEnabled)
            Fn.refreshUIScale()
            Fn.saveConfig()
        end)
        minusBtn.MouseButton1Click:Connect(function()
            State.autoScaleEnabled = false
            State.manualScale = math.clamp(math.floor((State.currentBaseScale - 0.05) * 100 + 0.5) / 100, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
            setAutoVisual(false)
            Fn.refreshUIScale()
            Fn.saveConfig()
        end)
        plusBtn.MouseButton1Click:Connect(function()
            State.autoScaleEnabled = false
            State.manualScale = math.clamp(math.floor((State.currentBaseScale + 0.05) * 100 + 0.5) / 100, Cfg.MIN_SCALE, Cfg.MAX_SCALE)
            setAutoVisual(false)
            Fn.refreshUIScale()
            Fn.saveConfig()
        end)

        setAutoVisual(State.autoScaleEnabled)
        Fn.refreshUIScale()
    end)

    -- 8) Window Size & Reset Card
    scope(function()
        local sizeCard = makeCard(scroll, 8, 98, "Window Size & Layout", "Drag corner arcs to resize, or bottom bar to move", "AccentPurple")
        local readout = Instance.new("TextLabel")
        readout.Parent = sizeCard
        readout.AnchorPoint = Vector2.new(1, 0)
        readout.Position = UDim2.new(1, -14, 0, 10)
        readout.Size = UDim2.new(0, 110, 0, 18)
        readout.BackgroundTransparency = 1
        readout.Font = Enum.Font.GothamBold
        readout.Text = "60% x 60%"
        readout.TextSize = 11
        readout.TextColor3 = State.activeTheme.AccentCyan
        readout.TextXAlignment = Enum.TextXAlignment.Right
        readout.ZIndex = 5

        Fn.onThemeApply(function(nt, info)
            Services.TweenService:Create(readout, info, { TextColor3 = nt.AccentCyan }):Play()
        end)

        Fn.onSizeUpdated = function()
            local abs = UI.WindowWrapper.AbsoluteSize
            readout.Text = string.format("%d x %d px", math.floor(abs.X + 0.5), math.floor(abs.Y + 0.5))
        end
        task.defer(Fn.onSizeUpdated)

        local resetBtn = makePill(sizeCard, "Reset Size & Position", UDim2.new(0, 14, 1, -46), UDim2.new(1, -28, 0, 34), true)
        resetBtn.MouseButton1Click:Connect(function()
            State.maximized = false
            State.manualScale = Cfg.BASE_SCALE
            Fn.refreshUIScale()
            Fn.saveConfig()
            State.targetWindowPos = Cfg.POS_CENTER
            Services.TweenService:Create(UI.WindowWrapper, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = Cfg.SIZE_NORMAL,
                Position = Cfg.POS_CENTER,
            }):Play()
            task.delay(0.38, Fn.onSizeUpdated)
        end)
    end)

    -- ============================================
    -- 3D TAB (3D MODE TOGGLE + FOLLOW CAMERA TOGGLE)
    -- ============================================
    scope(function()
        local card3D, sub3D = makeCard(UI.Tab3D.Content, 1, 62, "3D Mode", "Render Broa as a floating spatial window in 3D space", "AccentCyan")
        local tog3D, set3DVisual = makeToggle(card3D, UDim2.new(1, -14, 0, 18), State.mode3DEnabled)

        local cardFollow, subFollow = makeCard(UI.Tab3D.Content, 2, 62, "Follow Camera", "Keep the 3D window tracking your camera view", "AccentGreen")
        cardFollow.Position = UDim2.new(0, 0, 0, 74)
        local togFollow, setFollowVisual = makeToggle(cardFollow, UDim2.new(1, -14, 0, 18), State.followCam3D)

        local function refresh3DUI()
            set3DVisual(State.mode3DEnabled)
            setFollowVisual(State.followCam3D)
            sub3D.Text = State.mode3DEnabled and "Active - Broa is floating in 3D spatial space" or "Off - toggle on to project Broa into 3D space"
            subFollow.Text = State.followCam3D and "Active - 3D plane smoothly follows your camera" or "Locked - 3D plane stays anchored at its last spot"
        end

        Fn.set3DMode = function(enabled)
            State.mode3DEnabled = enabled

            if enabled then
                if not UI.Part3D or not UI.Part3D.Parent then
                    local part = Instance.new("Part")
                    part.Name = "Broa3DPlane"
                    part.Size = Cfg.PART_3D_SIZE
                    part.Anchored = true
                    part.CanCollide = false
                    part.CanTouch = false
                    part.CanQuery = true
                    part.CastShadow = false
                    part.Transparency = 1
                    part.Parent = workspace.CurrentCamera or workspace
                    UI.Part3D = part
                end

                if not UI.SurfaceGui3D or not UI.SurfaceGui3D.Parent then
                    local sGui = Instance.new("SurfaceGui")
                    sGui:SetAttribute("BROA_GUI", true)
                    sGui.Name = "Broa3DSurface"
                    sGui.Adornee = UI.Part3D
                    sGui.Face = Enum.NormalId.Front
                    sGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
                    sGui.CanvasSize = Cfg.CANVAS_3D
                    sGui.AlwaysOnTop = true
                    sGui.LightInfluence = 0
                    sGui.ResetOnSpawn = false
                    sGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
                    sGui.Enabled = not State.minimized
                    sGui.Parent = Services.CoreGui
                    UI.SurfaceGui3D = sGui
                end

                UI.WindowWrapper.Parent = UI.SurfaceGui3D
                if UI.PlaylistWrap then UI.PlaylistWrap.Parent = UI.SurfaceGui3D end
                if UI.FunctionsWrap then UI.FunctionsWrap.Parent = UI.SurfaceGui3D end
                if UI.ColorPaletteWrap then UI.ColorPaletteWrap.Parent = UI.SurfaceGui3D end

                local cam = workspace.CurrentCamera
                if cam then
                    local startPos = cam.CFrame.Position + cam.CFrame.LookVector * Cfg.PART_3D_DISTANCE
                    State.current3DCF = CFrame.lookAt(startPos, cam.CFrame.Position)
                    UI.Part3D.CFrame = State.current3DCF
                end

                if State.render3DConn and State.render3DConn.Connected then State.render3DConn:Disconnect() end
                State.render3DConn = Services.RunService.RenderStepped:Connect(function(dt)
                    local c = workspace.CurrentCamera
                    if not c or not UI.Part3D or not UI.Part3D.Parent then return end
                    if UI.Part3D.Parent ~= c then UI.Part3D.Parent = c end

                    if not State.followCam3D then
                        if State.current3DCF then UI.Part3D.CFrame = State.current3DCF end
                        return
                    end

                    local bob = math.sin(os.clock() * 1.7) * 0.045
                    local targetPos = c.CFrame.Position + c.CFrame.LookVector * Cfg.PART_3D_DISTANCE + c.CFrame.UpVector * bob
                    local vp = c.ViewportSize
                    local mPos = Services.UserInputService:GetMouseLocation()
                    local nx = math.clamp(((mPos.X / math.max(vp.X, 1)) - 0.5) * 2, -1, 1)
                    local ny = math.clamp(((mPos.Y / math.max(vp.Y, 1)) - 0.5) * 2, -1, 1)

                    local desiredCF = CFrame.lookAt(targetPos, c.CFrame.Position) * CFrame.Angles(math.rad(-ny * 4.5), math.rad(nx * 6.5), 0)
                    State.current3DCF = State.current3DCF and State.current3DCF:Lerp(desiredCF, 1 - math.exp(-dt * 7.5)) or desiredCF
                    UI.Part3D.CFrame = State.current3DCF
                end)
            else
                if State.render3DConn and State.render3DConn.Connected then State.render3DConn:Disconnect() end
                State.render3DConn = nil
                State.current3DCF = nil

                UI.WindowWrapper.Parent = UI.ScreenGui
                if UI.PlaylistWrap then UI.PlaylistWrap.Parent = UI.ScreenGui end
                if UI.FunctionsWrap then UI.FunctionsWrap.Parent = UI.ScreenGui end
                if UI.ColorPaletteWrap then UI.ColorPaletteWrap.Parent = UI.ScreenGui end

                if UI.SurfaceGui3D and UI.SurfaceGui3D.Parent then UI.SurfaceGui3D:Destroy() end
                UI.SurfaceGui3D = nil
                if UI.Part3D and UI.Part3D.Parent then UI.Part3D:Destroy() end
                UI.Part3D = nil
            end

            refresh3DUI()
        end

        tog3D.MouseButton1Click:Connect(function()
            Fn.set3DMode(not State.mode3DEnabled)
            Fn.saveConfig()
        end)

        togFollow.MouseButton1Click:Connect(function()
            State.followCam3D = not State.followCam3D
            refresh3DUI()
            Fn.saveConfig()
        end)

        Fn.onThemeApply(refresh3DUI)
        refresh3DUI()
    end)
end)

-- ============================================
-- 14) MINIMIZE CAPSULE ("Broa | Fps: XX")
-- ============================================
scope(function()
    local t = State.activeTheme

    local pill = Instance.new("TextButton")
    pill.Name = "MinimizePill"
    pill.Parent = UI.ScreenGui
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.Position = UDim2.new(0.5, 0, 0, 16)
    pill.Size = Cfg.PILL_BASE_SIZE
    pill.BackgroundColor3 = t.PillBg
    pill.BackgroundTransparency = 0.06
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.Visible = false
    pill.ZIndex = 12
    pill.Active = true
    Fn.addCorner(pill, "pill")
    UI.MinimizePill = pill

    local pStroke = Instance.new("UIStroke")
    pStroke.Thickness = 1.6
    pStroke.Color = t.AccentCyan
    pStroke.Transparency = 0.16
    pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    pStroke.Parent = pill

    local pDot = Instance.new("Frame")
    pDot.Parent = pill
    pDot.AnchorPoint = Vector2.new(0, 0.5)
    pDot.Position = UDim2.new(0, 14, 0.5, 0)
    pDot.Size = UDim2.new(0, 8, 0, 8)
    pDot.BackgroundColor3 = t.AccentGreen
    pDot.BorderSizePixel = 0
    pDot.ZIndex = 13
    pDot.Active = false
    Fn.addCorner(pDot, "pill")

    local pLabel = Instance.new("TextLabel")
    pLabel.Parent = pill
    pLabel.BackgroundTransparency = 1
    pLabel.Position = UDim2.new(0, 28, 0, 0)
    pLabel.Size = UDim2.new(1, -38, 1, 0)
    pLabel.Font = Enum.Font.GothamBold
    pLabel.Text = "Broa | Fps: 60"
    pLabel.TextSize = 13
    pLabel.TextColor3 = t.TextPrimary
    pLabel.TextXAlignment = Enum.TextXAlignment.Left
    pLabel.ZIndex = 13
    pLabel.Active = false

    local pScale = Instance.new("UIScale")
    pScale.Scale = State.currentBaseScale
    pScale.Parent = pill
    table.insert(State.onScaleChanged, function(s) pScale.Scale = s end)

    Fn.track(Services.RunService.RenderStepped:Connect(function(dt)
        State.fpsFrames = State.fpsFrames + 1
        State.fpsAccum = State.fpsAccum + dt
        if State.fpsAccum >= 0.35 then
            local fps = math.clamp(math.floor((State.fpsFrames / State.fpsAccum) + 0.5), 1, 999)
            State.fpsFrames = 0
            State.fpsAccum = 0
            pLabel.Text = string.format("Broa | Fps: %d", fps)
        end
    end))

    pill.MouseEnter:Connect(function()
        if State.pillDragging then return end
        Services.TweenService:Create(pill, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = Cfg.PILL_HOVER_SIZE,
            BackgroundColor3 = State.activeTheme.PillHover,
        }):Play()
        Services.TweenService:Create(pStroke, TweenInfo.new(0.18), { Transparency = 0.04, Thickness = 2.1 }):Play()
    end)
    pill.MouseLeave:Connect(function()
        if State.pillDragging then return end
        Services.TweenService:Create(pill, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = Cfg.PILL_BASE_SIZE,
            BackgroundColor3 = State.activeTheme.PillBg,
        }):Play()
        Services.TweenService:Create(pStroke, TweenInfo.new(0.18), { Transparency = 0.16, Thickness = 1.6 }):Play()
    end)

    pill.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            State.pillDragging = true
            State.pillDragged = false
            State.pillDragStart = input.Position
            State.pillStartPos = pill.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    State.pillDragging = false
                    Services.TweenService:Create(pill, TweenInfo.new(0.18), { Size = Cfg.PILL_BASE_SIZE }):Play()
                end
            end)
        end
    end)
    pill.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            State.pillDragInput = input
        end
    end)
    Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
        if State.pillDragging and (input == State.pillDragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - State.pillDragStart
            if delta.Magnitude > 5 then State.pillDragged = true end
            pill.Position = UDim2.new(
                State.pillStartPos.X.Scale, State.pillStartPos.X.Offset + delta.X,
                State.pillStartPos.Y.Scale, State.pillStartPos.Y.Offset + delta.Y
            )
        end
    end))
    pill.MouseButton1Click:Connect(function()
        if State.pillDragged then State.pillDragged = false return end
        Fn.restoreWindow()
    end)

    Fn.onThemeApply(function(nt, info)
        Services.TweenService:Create(pill, info, { BackgroundColor3 = nt.PillBg }):Play()
        Services.TweenService:Create(pStroke, info, { Color = nt.AccentCyan }):Play()
        Services.TweenService:Create(pDot, info, { BackgroundColor3 = nt.AccentGreen }):Play()
        Services.TweenService:Create(pLabel, info, { TextColor3 = nt.TextPrimary }):Play()
    end)
end)

-- ============================================
-- 15) THEME ENGINE, WINDOW CONTROLS & DRAGGING
-- ============================================
scope(function()
    function Fn.applyTheme(themeName)
        local preset = Themes.Presets[themeName]
        if not preset then return end

        State.currentThemeName = themeName
        State.activeTheme = preset
        local info = TweenInfo.new(0.36, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

        Services.TweenService:Create(UI.MainFrame, info, { BackgroundColor3 = preset.WindowBg, BackgroundTransparency = preset.WindowTrans }):Play()
        Services.TweenService:Create(UI.Sidebar, info, { BackgroundColor3 = preset.SidebarBg, BackgroundTransparency = preset.SidebarTrans }):Play()
        Services.TweenService:Create(UI.SidebarStroke, info, { Color = preset.CardStroke, Transparency = preset.StrokeTrans }):Play()
        Services.TweenService:Create(UI.SidebarSection, info, { TextColor3 = preset.TextSecondary }):Play()
        UI.TabScroll.ScrollBarImageColor3 = preset.TextSecondary
        Services.TweenService:Create(UI.SidebarFooter, info, { BackgroundColor3 = preset.CardBg }):Play()
        Services.TweenService:Create(UI.FooterStroke, info, { Color = preset.CardStroke, Transparency = preset.StrokeTrans }):Play()
        Services.TweenService:Create(UI.FooterDot, info, { BackgroundColor3 = preset.AccentGreen }):Play()
        Services.TweenService:Create(UI.FooterText, info, { TextColor3 = preset.TextPrimary }):Play()

        Services.TweenService:Create(UI.TitleBar, info, { BackgroundColor3 = preset.ToolbarBg, BackgroundTransparency = preset.ToolbarTrans }):Play()
        Services.TweenService:Create(UI.ToolbarStroke, info, { Color = preset.CardStroke, Transparency = preset.StrokeTrans }):Play()
        Services.TweenService:Create(UI.ActiveTabTitle, info, { TextColor3 = preset.TextPrimary }):Play()
        Services.TweenService:Create(UI.ClockLabel, info, { TextColor3 = preset.TextSecondary }):Play()
        Services.TweenService:Create(UI.BrandBadge, info, { BackgroundColor3 = preset.AccentPrimary }):Play()

        UI.MainStrokeGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, preset.StrokeA),
            ColorSequenceKeypoint.new(0.5, preset.StrokeB),
            ColorSequenceKeypoint.new(1.0, preset.StrokeC),
        })
        Services.TweenService:Create(UI.DragRingStroke, info, { Color = preset.DragOutline }):Play()
        Services.TweenService:Create(UI.DragBloom, info, { BackgroundColor3 = preset.DragOutline }):Play()

        for _, h in ipairs(State.resizeHandles) do
            Services.TweenService:Create(h.Stroke, info, { Color = preset.CurveColor }):Play()
        end
        Services.TweenService:Create(UI.BottomDragLine, info, { BackgroundColor3 = preset.CurveColor }):Play()

        for _, tab in ipairs(State.allTabs) do tab.RefreshTheme() end
        for _, hook in ipairs(State.themeHooks) do hook(preset, info) end

        if State.saveThemeEnabled then
            Fn.saveConfig(themeName)
        end
    end

    local function setBusy(state) State.busyState = state end

    local function playOpenAnimation()
        setBusy(true)
        UI.WindowWrapper.Visible = true
        UI.WindowWrapper.Size = Cfg.SIZE_NORMAL
        State.targetWindowPos = Cfg.POS_CENTER
        UI.WindowWrapper.Position = Cfg.POS_CENTER
        UI.MainFrame.GroupTransparency = 1
        UI.MainStroke.Transparency = 1
        UI.AnimScaleVal.Value = 0.90
        Fn.setHandlesVisible(false)

        local info = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        Services.TweenService:Create(UI.AnimScaleVal, info, { Value = 1.0 }):Play()
        Services.TweenService:Create(UI.MainFrame, TweenInfo.new(0.30, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
        Services.TweenService:Create(UI.MainStroke, TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Transparency = 0.56 }):Play()

        task.delay(0.42, function()
            if UI.WindowWrapper and UI.WindowWrapper.Parent and not State.minimized then Fn.setHandlesVisible(true) end
            Fn.onSizeUpdated()
            setBusy(false)
        end)
    end

    Fn.minimizeWindow = function()
        if State.busyState or State.minimized then return end
        setBusy(true)
        State.minimized = true
        Fn.setHandlesVisible(false)

        local info = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        Services.TweenService:Create(UI.AnimScaleVal, info, { Value = 0.86 }):Play()
        Services.TweenService:Create(UI.MainFrame, info, { GroupTransparency = 1 }):Play()
        Services.TweenService:Create(UI.MainStroke, info, { Transparency = 1 }):Play()

        task.delay(0.29, function()
            if not State.minimized then setBusy(false) return end
            UI.WindowWrapper.Visible = false
            if UI.SurfaceGui3D then UI.SurfaceGui3D.Enabled = false end
            UI.MinimizePill.Visible = true
            UI.MinimizePill.Position = UDim2.new(0.5, 0, 0, -24)
            Services.TweenService:Create(UI.MinimizePill, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Position = UDim2.new(0.5, 0, 0, 16),
            }):Play()
            setBusy(false)
        end)
    end

    Fn.restoreWindow = function()
        if State.busyState or not State.minimized then return end
        setBusy(true)
        State.minimized = false

        Services.TweenService:Create(UI.MinimizePill, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, 0, 0, -24),
        }):Play()

        task.delay(0.19, function()
            UI.MinimizePill.Visible = false
            UI.WindowWrapper.Visible = true
            if UI.SurfaceGui3D then UI.SurfaceGui3D.Enabled = true end
            UI.MainFrame.GroupTransparency = 1
            UI.MainStroke.Transparency = 1
            UI.AnimScaleVal.Value = 0.90

            local info = TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            Services.TweenService:Create(UI.AnimScaleVal, info, { Value = 1.0 }):Play()
            Services.TweenService:Create(UI.MainFrame, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
            Services.TweenService:Create(UI.MainStroke, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Transparency = 0.56 }):Play()

            task.delay(0.36, function()
                if UI.WindowWrapper and UI.WindowWrapper.Parent and not State.minimized then Fn.setHandlesVisible(true) end
                Fn.onSizeUpdated()
                setBusy(false)
            end)
        end)
    end

    Fn.toggleMinimize = function()
        if State.minimized then Fn.restoreWindow() else Fn.minimizeWindow() end
    end

    local function toggleMaximize()
        if State.busyState then return end
        setBusy(true)
        State.maximized = not State.maximized
        State.targetWindowPos = Cfg.POS_CENTER
        Services.TweenService:Create(UI.WindowWrapper, TweenInfo.new(0.38, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = State.maximized and Cfg.SIZE_MAX or Cfg.SIZE_NORMAL,
            Position = Cfg.POS_CENTER,
        }):Play()
        task.delay(0.40, function() Fn.onSizeUpdated() setBusy(false) end)
    end

    local function closeGui()
        if State.busyState then return end
        setBusy(true)
        Fn.setHandlesVisible(false)
        local info = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        Services.TweenService:Create(UI.AnimScaleVal, info, { Value = 0.86 }):Play()
        Services.TweenService:Create(UI.MainFrame, info, { GroupTransparency = 1 }):Play()
        Services.TweenService:Create(UI.MainStroke, info, { Transparency = 1 }):Play()
        task.delay(0.28, function()
            if UI.ScreenGui and UI.ScreenGui.Parent then UI.ScreenGui:Destroy() end
        end)
    end

    UI.MinBtn.MouseButton1Click:Connect(Fn.minimizeWindow)
    UI.MaxBtn.MouseButton1Click:Connect(toggleMaximize)
    UI.CloseBtn.MouseButton1Click:Connect(closeGui)

    local function beginWindowDrag(input, isBottomBar)
        if State.resizing or State.sliderDragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            State.dragging = true
            State.bottomBarDragging = isBottomBar
            State.dragStart = input.Position
            State.startPos = State.targetWindowPos
            Fn.setDragOutlineState(true)
            if isBottomBar then Fn.setBottomBarActive(true) end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    State.dragging = false
                    State.bottomBarDragging = false
                    Fn.setDragOutlineState(false)
                    Fn.setBottomBarActive(false)
                end
            end)
        end
    end

    UI.TitleBar.InputBegan:Connect(function(input)
        beginWindowDrag(input, false)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local now = os.clock()
            if now - State.lastToolbarClick <= 0.30 then toggleMaximize() end
            State.lastToolbarClick = now
        end
    end)
    UI.TitleBar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            State.dragInput = input
        end
    end)

    UI.BottomDragHitbox.InputBegan:Connect(function(input) beginWindowDrag(input, true) end)
    UI.BottomDragHitbox.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            State.dragInput = input
        end
    end)

    Fn.track(Services.UserInputService.InputChanged:Connect(function(input)
        if State.dragging and not State.resizing and (input == State.dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - State.dragStart
            State.maximized = false
            State.targetWindowPos = UDim2.new(
                State.startPos.X.Scale, State.startPos.X.Offset + delta.X,
                State.startPos.Y.Scale, State.startPos.Y.Offset + delta.Y
            )
            UI.WindowWrapper.Position = State.targetWindowPos
        end
    end))

    Fn.applyTheme(State.currentThemeName)
    if State.mode3DEnabled then
        Fn.set3DMode(true)
    end
    playOpenAnimation()
end)

-- ============================================
-- 16) LIVE HUD DATA & FRIEND TRACKING
-- ============================================
scope(function()
    local refreshCounts
    local lp = Services.Players.LocalPlayer
    if lp then
        UI.UserValue.Text = "@" .. lp.Name
        task.spawn(function()
            local ok, pages = pcall(function() return Services.Players:GetFriendsAsync(lp.UserId) end)
            if not ok or not pages then
                if UI.TotalFriendValue and UI.TotalFriendValue.Parent then UI.TotalFriendValue.Text = "N/A" end
                return
            end
            local total = 0
            while true do
                local page = pages:GetCurrentPage()
                for _, info in ipairs(page) do
                    total = total + 1
                    if info.Id then State.friendIds[info.Id] = true end
                end
                if pages.IsFinished then break end
                local nextOk = pcall(function() pages:AdvanceToNextPageAsync() end)
                if not nextOk then break end
            end
            refreshCounts()
            if UI.TotalFriendValue and UI.TotalFriendValue.Parent then
                Fn.setJumpingNumber(UI.TotalFriendValue, total, function(n) return tostring(n) end, State.activeTheme.AccentPurple)
            end
        end)
    else
        UI.UserValue.Text = "Player"
        UI.TotalFriendValue.Text = "0"
    end

    refreshCounts = function()
        if not UI.PlayerCountValue or not UI.PlayerCountValue.Parent then return end
        local players = Services.Players:GetPlayers()
        local maxPlayers = math.max(Services.Players.MaxPlayers or #players, #players)
        UI.PlayerCountValue.Text = string.format("%d/%d", #players, maxPlayers)

        local friendsInServer = 0
        for _, plr in ipairs(players) do
            if plr ~= lp and State.friendIds[plr.UserId] then
                friendsInServer = friendsInServer + 1
            end
        end
        Fn.setJumpingNumber(UI.FriendInServerValue, friendsInServer, function(n) return tostring(n) end, State.activeTheme.AccentPink)
    end

    local function bindPlayerEsp(plr)
        if plr == Services.Players.LocalPlayer then return end
        local uid = plr.UserId
        if State.espCharConns[uid] then
            State.espCharConns[uid]:Disconnect()
        end
        local conn = plr.CharacterAdded:Connect(function(char)
            char:WaitForChild("HumanoidRootPart", 5)
            if State.espAllEnabled or (State.targetEspEnabled and State.espTargetPlayer == plr) then
                local old = State.espEntries[uid]
                if old then
                    if old.Highlight then
                        pcall(function() old.Highlight:Destroy() end)
                    end
                    if old.Billboard then
                        pcall(function() old.Billboard:Destroy() end)
                    end
                    State.espEntries[uid] = nil
                end
                Fn.rebuildEsp()
            end
        end)
        State.espCharConns[uid] = conn
        Fn.track(conn)
    end

    for _, p in ipairs(Services.Players:GetPlayers()) do
        bindPlayerEsp(p)
    end

    refreshCounts()
    Fn.track(Services.Players.PlayerAdded:Connect(function(plr)
        refreshCounts()
        bindPlayerEsp(plr)
        if State.espAllEnabled then
            Fn.rebuildEsp()
        end
    end))
    Fn.track(Services.Players.PlayerRemoving:Connect(function(plr)
        refreshCounts()
        local uid = plr.UserId
        if State.espCharConns[uid] then
            State.espCharConns[uid]:Disconnect()
            State.espCharConns[uid] = nil
        end
    end))

    task.spawn(function()
        while UI.PingValue and UI.PingValue.Parent do
            local pingMs = 0
            pcall(function()
                local net = Services.Stats.Network
                local item = net and net:FindFirstChild("ServerStatsItem")
                local pingItem = item and item:FindFirstChild("Data Ping")
                if pingItem then pingMs = pingItem:GetValue() end
            end)
            if pingMs <= 0 then
                pcall(function() pingMs = lp:GetNetworkPing() * 1000 end)
            end
            local rounded = math.clamp(math.floor(pingMs + 0.5), 0, 9999)
            local t = State.activeTheme
            local pingColor = (rounded < 90) and t.AccentGreen or ((rounded < 180) and t.AccentOrange or t.AccentRed)
            Fn.setPingAccent(pingColor)
            Fn.setJumpingNumber(UI.PingValue, rounded, function(n) return tostring(n) .. " ms" end, pingColor)
            task.wait(1.2)
        end
    end)
end)

-- =========================================================
-- SECTION 17: [JOIN ONLY] AUTO SERVER HOP ON HIGH PING
-- =========================================================
task.spawn(function()
    local Players         = game:GetService("Players")
    local TeleportService = game:GetService("TeleportService")
    local HttpService     = game:GetService("HttpService")
    local Stats           = game:GetService("Stats")
    local LocalPlayer     = Players.LocalPlayer or Players.PlayerAdded:Wait()

    local HIGH_PING_MS     = 180
    local TRIES_EXPIRE_SEC = 180

    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    
    if not State.highPingHopEnabled or not State.autoExecuteEnabled then
        return
    end

    if type(State.highPingBadServers) ~= "table" then
        State.highPingBadServers = {}
    end
    if type(State.highPingLastMatchmakeId) ~= "string" then
        State.highPingLastMatchmakeId = ""
    end

    local function readPingMs()
        local ok, val = pcall(function()
            local item = Stats.Network.ServerStatsItem["Data Ping"]
            return item and item:GetValue() or 0
        end)
        if ok and type(val) == "number" and val > 0 then
            return val
        end

        local ok2, val2 = pcall(function()
            return LocalPlayer:GetNetworkPing() * 1000
        end)
        if ok2 and type(val2) == "number" and val2 > 0 then
            return val2
        end

        return 0
    end

    local function getStablePingMs()
        task.wait(1.5)

        local sum, count = 0, 0
        for _ = 1, 6 do
            local p = readPingMs()
            if p > 0 then
                sum = sum + p
                count = count + 1
                if count >= 3 then
                    break
                end
            end
            task.wait(0.5)
        end

        if count == 0 then
            return 0
        end
        return sum / count
    end

    local function addHighPingBadServer(jobId)
        if type(jobId) ~= "string" or jobId == "" then
            return
        end
        for i, id in ipairs(State.highPingBadServers) do
            if id == jobId then
                table.remove(State.highPingBadServers, i)
                break
            end
        end
        table.insert(State.highPingBadServers, jobId)
        while #State.highPingBadServers > 30 do
            table.remove(State.highPingBadServers, 1)
        end
    end

    local function isHighPingBadServer(jobId)
        for _, id in ipairs(State.highPingBadServers) do
            if id == jobId then
                return true
            end
        end
        return false
    end

    local function pickLowPopServerIds()
        local strictList  = {}
        local relaxedList = {}
        local cursor      = ""

        for _ = 1, 3 do
            local url = string.format(
                "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100",
                game.PlaceId
            )
            if cursor ~= "" then
                url = url .. "&cursor=" .. HttpService:UrlEncode(cursor)
            end

            local ok, raw = pcall(function()
                return game:HttpGet(url)
            end)
            if not ok or type(raw) ~= "string" then
                break
            end

            local decOk, data = pcall(function()
                return HttpService:JSONDecode(raw)
            end)
            if not decOk or type(data) ~= "table" or type(data.data) ~= "table" then
                break
            end

            for _, s in ipairs(data.data) do
                local id      = s.id
                local maxP    = tonumber(s.maxPlayers) or 0
                local playing = tonumber(s.playing) or 0
                local fps     = tonumber(s.fps) or 60
                local avgPing = tonumber(s.ping) or 999

                if type(id) == "string"
                    and id ~= ""
                    and id ~= game.JobId
                    and not isHighPingBadServer(id)
                    and maxP > 1
                    and playing >= 1
                    and playing < maxP
                then
                    local entry      = { id = id, ping = avgPing, playing = playing }
                    local maxAllowed = math.max(1, math.floor(maxP * 0.7))
                    local freeSlots  = maxP - playing

                    if playing <= maxAllowed and (maxP <= 4 or freeSlots >= 2) and fps >= 50 then
                        table.insert(strictList, entry)
                    elseif freeSlots >= 2 or maxP <= 3 then
                        table.insert(relaxedList, entry)
                    end
                end
            end

            if #strictList >= 10 then
                break
            end
            if type(data.nextPageCursor) == "string" and data.nextPageCursor ~= "" then
                cursor = data.nextPageCursor
            else
                break
            end
        end

        local pool = (#strictList > 0) and strictList or relaxedList
        if #pool == 0 then
            return {}
        end

        table.sort(pool, function(a, b)
            return a.ping < b.ping
        end)

        local topN = math.min(#pool, 10)
        local result = {}
        for i = 1, topN do
            result[i] = pool[i].id
        end
        for i = #result, 2, -1 do
            local j = math.random(1, i)
            result[i], result[j] = result[j], result[i]
        end
        return result
    end

    local function highPingSmartHop()
        addHighPingBadServer(game.JobId)

        local shouldMatchmake = (State.highPingHopTries <= 1) and (State.highPingLastMatchmakeId ~= game.JobId)
        if shouldMatchmake then
            State.highPingLastMatchmakeId = game.JobId
            Fn.saveConfig(nil, true)
            Fn.notify("High Ping Hop", "Re-matching regional server...", "AccentOrange", 2.0)

            local firstMatchmakePending = true
            local firstFailConn
            firstFailConn = Fn.track(TeleportService.TeleportInitFailed:Connect(function(player)
                if player ~= LocalPlayer or not firstMatchmakePending then return end
                firstMatchmakePending = false
                if firstFailConn then firstFailConn:Disconnect(); firstFailConn = nil end
                task.spawn(function()
                    Fn.notify("High Ping Hop", "Regional matchmake failed; trying low-pop servers...", "AccentOrange", 2.0)
                    local candidates = pickLowPopServerIds()
                    local idx = 1
                    local candidateFailConn
                    local function tryNextCandidate()
                        while idx <= #candidates do
                            local targetId = candidates[idx]
                            idx = idx + 1
                            local ok = pcall(function()
                                TeleportService:TeleportToPlaceInstance(game.PlaceId, targetId, LocalPlayer)
                            end)
                            if ok then return true end
                        end
                        return false
                    end
                    candidateFailConn = Fn.track(TeleportService.TeleportInitFailed:Connect(function(failedPlayer)
                        if failedPlayer ~= LocalPlayer then return end
                        if not tryNextCandidate() then
                            if candidateFailConn then candidateFailConn:Disconnect(); candidateFailConn = nil end
                            Fn.notify("High Ping Hop", "No low-pop server accepted the teleport", "AccentRed", 2.5)
                        end
                    end))
                    if not tryNextCandidate() and candidateFailConn then
                        candidateFailConn:Disconnect()
                        candidateFailConn = nil
                    end
                end)
            end))
            local ok = pcall(function()
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end)
            if ok then return end
            firstMatchmakePending = false
            if firstFailConn then firstFailConn:Disconnect(); firstFailConn = nil end
        end

        Fn.saveConfig(nil, true)
        local candidates = pickLowPopServerIds()

        if #candidates > 0 then
            local idx = 1
            local failConn

            local function tryNextCandidate()
                while idx <= #candidates do
                    local targetId = candidates[idx]
                    idx = idx + 1

                    Fn.notify("High Ping Hop", "Hopping to low-pop server...", "AccentOrange", 2.0)
                    local ok = pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, targetId, LocalPlayer)
                    end)
                    if ok then
                        return true
                    end
                end
                return false
            end

            failConn = Fn.track(TeleportService.TeleportInitFailed:Connect(function(player)
                if player ~= LocalPlayer then
                    return
                end
                if not tryNextCandidate() then
                    if failConn then
                        failConn:Disconnect()
                        failConn = nil
                    end
                    Fn.notify("High Ping Hop", "Fallback regional matchmake...", "AccentOrange", 2.0)
                    pcall(function()
                        TeleportService:Teleport(game.PlaceId, LocalPlayer)
                    end)
                end
            end))

            if tryNextCandidate() then
                return
            end
            if failConn then
                failConn:Disconnect()
            end
        end

        Fn.notify("High Ping Hop", "Fallback regional matchmake...", "AccentOrange", 2.0)
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end

    local now = os.time()
    if (State.highPingHopLastTs or 0) > 0 and (now - State.highPingHopLastTs) > TRIES_EXPIRE_SEC then
        State.highPingHopTries = 0
        State.highPingLastMatchmakeId = ""
    end

    local ping = getStablePingMs()
    if ping <= 0 then
        return
    end

    if ping < HIGH_PING_MS then
        if (State.highPingHopTries or 0) > 0 or State.highPingLastMatchmakeId ~= "" then
            State.highPingHopTries = 0
            State.highPingLastMatchmakeId = ""
            Fn.saveConfig(nil, true)
        end
        return
    end

    local maxTries = math.clamp(tonumber(State.highPingHopMaxTries) or 5, 1, 10)
    if (State.highPingHopTries or 0) >= maxTries then
        Fn.notify(
            "Max Tries Reached",
            string.format("Ping %dms (stopped after %d tries)", math.floor(ping), maxTries),
            "AccentRed",
            3.0
        )
        State.highPingHopTries = 0
        State.highPingLastMatchmakeId = ""
        State.highPingHopLastTs = 0
        Fn.saveConfig(nil, true)
        return
    end

    State.highPingHopTries = (State.highPingHopTries or 0) + 1
    State.highPingHopLastTs = os.time()
    Fn.saveConfig(nil, true)

    local cd = math.clamp(tonumber(State.highPingHopCooldown) or 3, 0.5, 10)
    Fn.notify(
        "High Ping Detected",
        string.format("%dms - Hopping in %.1fs (%d/%d)", math.floor(ping), cd, State.highPingHopTries, maxTries),
        "AccentOrange",
        math.min(cd, 2.5)
    )

    task.wait(cd)

    if not State.highPingHopEnabled or not UI.ScreenGui or not UI.ScreenGui.Parent then
        return
    end

    highPingSmartHop()
end)