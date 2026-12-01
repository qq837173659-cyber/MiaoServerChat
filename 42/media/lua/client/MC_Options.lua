local MC_Incident = require("MC_Incident")

local MC_Options = {}

local MOD_ID = "MongooseChat"
local PAGE_NAME = "MongooseChat"
local OPTIONS_EPOCH = "0108r1"

MC_Options.OPTIONS_EPOCH = OPTIONS_EPOCH

local function openChatWindow()
    local ok, chatWindow = pcall(require, "MC_ChatWindow")
    if not ok or type(chatWindow) ~= "table" then return end
    local win = chatWindow.instance
    if not win and type(chatWindow.create) == "function" then
        local made, result = pcall(chatWindow.create)
        if made then win = result end
    end
    if win and type(chatWindow.openWindow) == "function" then
        pcall(chatWindow.openWindow, win)
    end
end

local function onOpenChatWindow(_target, _button)
    openChatWindow()
end

local function onOpenManual(_target, _button)
    require("MC_Manual").open()
end

-- id is the stable logical name used by MC callers. storageId() owns the
-- one-time 0.10.8 saved-choice epoch used by PZAPI/ModOptions.ini.
local SPEC = {
    { section = "Reading" },
    { kind = "combo", id = "textSize", label = "\232\129\138\229\164\169\229\173\151\229\143\183",
      help = "\232\129\138\229\164\169\231\170\151\229\143\163\233\135\140\230\150\135\229\173\151\231\154\132\229\164\167\229\176\143\227\128\130\227\128\140\232\183\159\233\154\143\230\184\184\230\136\143\227\128\141\228\189\191\231\148\168\230\184\184\230\136\143\232\135\170\229\184\166\231\154\132\232\129\138\229\164\169\229\173\151\228\189\147\232\174\190\231\189\174\227\128\130",
      default = 1, items = { "\232\183\159\233\154\143\230\184\184\230\136\143", "\229\176\143", "\228\184\173", "\229\164\167" },
      into = function(a, v)
          a.followVanillaFont = (v == 1)
          a.fontStep = math.max(1, v - 1)
      end },
    { kind = "combo", id = "nameplateTextSize", label = "\229\144\141\231\137\140\229\173\151\229\143\183",
      help = "\231\142\169\229\174\182\229\164\180\233\161\182\229\144\141\229\173\151\229\146\140\231\173\190\229\144\141\231\154\132\229\164\167\229\176\143\227\128\130\227\128\140\232\183\159\233\154\143\232\129\138\229\164\169\227\128\141\228\189\191\231\148\168\228\184\138\233\157\162\231\154\132\232\129\138\229\164\169\229\173\151\229\143\183\227\128\130",
      default = 1, items = { "\232\183\159\233\154\143\232\129\138\229\164\169", "\229\176\143", "\228\184\173", "\229\164\167" },
      into = function(a, v)
          a.nameplateFollowChat = (v == 1)
          a.nameplateFontStep = math.max(1, v - 1)
      end },
    { kind = "slider", id = "lineSpacing", label = "\232\161\140\233\151\180\232\183\157",
      help = "\229\144\140\228\184\128\230\157\161\230\182\136\230\129\175\229\134\133\232\161\140\228\184\142\232\161\140\228\185\139\233\151\180\233\162\157\229\164\150\231\154\132\229\131\143\231\180\160\233\151\180\232\183\157\227\128\130",
      default = 2, min = 0, max = 8, step = 1,
      into = function(a, v) a.lineSpacing = v end },
    { kind = "slider", id = "messageGap", label = "\230\182\136\230\129\175\233\151\180\232\183\157",
      help = "\228\184\164\230\157\161\230\182\136\230\129\175\228\185\139\233\151\180\233\162\157\229\164\150\231\154\132\229\131\143\231\180\160\233\151\180\232\183\157\227\128\130",
      default = 3, min = 0, max = 12, step = 1,
      into = function(a, v) a.messageGap = v end },
    { kind = "tick", id = "applyBubbles", label = "\229\173\151\229\143\183\229\144\140\230\151\182\231\148\168\228\186\142\229\164\180\233\161\182\230\176\148\230\179\161",
      help = "\229\164\180\233\161\182\230\176\148\230\179\161\228\189\191\231\148\168\228\184\138\233\157\162\231\154\132\232\129\138\229\164\169\229\173\151\229\143\183\239\188\140\232\128\140\228\184\141\230\152\175\230\184\184\230\136\143\231\154\132\228\184\173\229\143\183\229\173\151\228\189\147\227\128\130",
      default = true, into = function(a, v) a.applyBubbles = v end },
    { kind = "tick", id = "applyNotes", label = "\229\173\151\229\143\183\229\144\140\230\151\182\231\148\168\228\186\142\229\156\176\233\157\162\228\190\191\230\157\161",
      help = "\229\156\176\228\184\138\231\154\132\230\137\139\229\134\153\228\190\191\230\157\161\228\189\191\231\148\168\228\184\138\233\157\162\231\154\132\232\129\138\229\164\169\229\173\151\229\143\183\230\152\190\231\164\186\227\128\130",
      default = true, into = function(a, v) a.applyNotes = v end },
    { kind = "tick", id = "applySheet", label = "\229\173\151\229\143\183\229\144\140\230\151\182\231\148\168\228\186\142\228\186\186\231\137\169\229\141\161",
      help = "\228\186\186\231\137\169\229\141\161\239\188\136\231\173\190\229\144\141\227\128\129\230\143\143\232\191\176\227\128\129\231\167\129\228\186\186\231\172\148\232\174\176\239\188\137\228\189\191\231\148\168\228\184\138\233\157\162\231\154\132\232\129\138\229\164\169\229\173\151\229\143\183\227\128\130",
      default = true, into = function(a, v) a.applySheet = v end },
    { kind = "tick", id = "speakerGap", label = "\230\141\162\228\186\186\230\151\182\229\164\154\231\149\153\229\141\138\232\161\140",
      help = "\232\175\180\232\175\157\228\186\186\229\143\152\229\140\150\230\151\182\229\162\158\229\138\160\229\141\138\232\161\140\231\169\186\231\153\189\227\128\130",
      default = false, into = function(a, v) a.speakerGap = v end },
    { kind = "tick", id = "boldNames", label = "\232\175\180\232\175\157\228\186\186\229\144\141\229\173\151\229\138\160\231\178\151",
      help = "\230\138\138\232\175\180\232\175\157\228\186\186\231\154\132\229\144\141\229\173\151\231\148\187\229\190\151\230\155\180\231\178\151\239\188\140\230\150\185\228\190\191\228\184\128\231\156\188\230\137\190\229\136\176\232\176\129\229\156\168\232\175\180\232\175\157\227\128\130",
      default = false, into = function(a, v) a.boldNames = v end },
    { kind = "tick", id = "altShading", label = "\230\182\136\230\129\175\233\154\148\232\161\140\229\186\149\232\137\178",
      help = "\230\175\143\233\154\148\228\184\128\230\157\161\230\182\136\230\129\175\229\138\160\228\184\128\229\177\130\230\183\161\230\183\161\231\154\132\229\186\149\232\137\178\239\188\140\228\190\191\228\186\142\229\140\186\229\136\134\230\182\136\230\129\175\232\190\185\231\149\140\227\128\130",
      default = false, into = function(a, v) a.altShading = v end },
    { kind = "combo", id = "timestamps", label = "\230\151\182\233\151\180\230\136\179",
      help = "\229\156\168\230\175\143\230\157\161\230\182\136\230\129\175\229\137\141\230\152\190\231\164\186\230\151\182\233\151\180\227\128\130\227\128\140\232\183\159\233\154\143\230\184\184\230\136\143\227\128\141\228\189\191\231\148\168\230\184\184\230\136\143\232\135\170\229\184\166\231\154\132\232\129\138\229\164\169\232\174\190\231\189\174\227\128\130",
      default = 1, items = { "\232\183\159\233\154\143\230\184\184\230\136\143", "\229\188\128", "\229\133\179" },
      into = function(a, v)
          if v == 2 then a.timestamps = true
          elseif v == 3 then a.timestamps = false
          else a.timestamps = nil end
      end },
    { note = "For a dyslexia-friendly font, turn on the game's own Dyslexic font under Display. MongooseChat follows it." },

    { section = "Colour and contrast" },
    { kind = "combo", id = "colourMode", label = "\233\133\141\232\137\178\230\168\161\229\188\143",
      help = "\230\153\174\233\128\154\239\188\154\228\191\157\231\149\153\229\142\159\230\156\137\233\133\141\232\137\178\227\128\130\233\171\152\229\175\185\230\175\148\239\188\154\229\156\168\230\183\177\232\137\178\233\157\162\230\157\191\228\184\138\230\143\144\228\186\174\230\154\151\232\137\178\229\185\182\228\191\157\230\140\129\230\150\135\229\173\151\230\184\133\230\153\176\227\128\130\228\187\133\230\160\135\231\173\190\239\188\154\229\143\170\230\152\190\231\164\186\233\162\145\233\129\147\230\160\135\231\173\190\227\128\130",
      default = 1, items = { "\230\153\174\233\128\154", "\233\171\152\229\175\185\230\175\148", "\228\187\133\230\160\135\231\173\190" },
      into = function(a, v)
          a.highContrast = (v == 2)
          a.tagsOnly = (v == 3)
      end },
    { kind = "tick", id = "playerHueOnly", label = "\229\143\170\231\148\168\231\142\169\229\174\182\232\135\170\229\183\177\231\154\132\233\162\156\232\137\178",
      help = "\230\137\128\230\156\137\231\170\151\229\143\163\228\184\187\233\162\152\229\146\140\229\189\162\231\138\182\228\184\139\239\188\140\230\142\167\228\187\182\233\131\189\231\148\168\228\189\160\232\135\170\229\183\177\231\154\132\231\142\169\229\174\182\232\137\178\227\128\130\227\128\140\233\171\152\229\175\185\230\175\148\227\128\141\228\188\154\232\135\170\229\138\168\230\143\144\228\186\174\239\188\140\227\128\140\228\187\133\230\160\135\231\173\190\227\128\141\228\191\157\230\140\129\230\156\180\231\180\160\227\128\130",
      default = false, into = function(a, v) a.playerHueOnly = v end },
    { kind = "slider", id = "opacity", label = "\231\170\151\229\143\163\233\128\143\230\152\142\229\186\166",
      help = "\232\129\138\229\164\169\231\170\151\229\143\163\231\154\132\228\184\141\233\128\143\230\152\142\231\168\139\229\186\166\239\188\140\228\187\142\229\141\138\233\128\143\230\152\142\229\136\176\229\174\140\229\133\168\228\184\141\233\128\143\230\152\142\227\128\130\233\171\152\229\175\185\230\175\148\230\168\161\229\188\143\229\155\186\229\174\154\228\184\186\228\184\141\233\128\143\230\152\142\227\128\130",
      default = 80, min = 20, max = 100, step = 5,
      into = function(a, v) a.opacity = v / 100 end },
    { kind = "combo", id = "interfaceShape0108", label = "\231\149\140\233\157\162\229\189\162\231\138\182",
      help = "\230\159\148\229\146\140\229\156\134\232\167\146\239\188\154MongooseChat \233\187\152\232\174\164\229\164\150\232\167\130\227\128\130\233\148\144\229\136\169 1px\239\188\154\228\191\157\231\149\153\233\133\141\232\137\178\228\189\134\230\148\185\228\184\186\231\155\180\232\167\146\227\128\130\231\187\143\229\133\184 PZ\239\188\154\230\142\165\232\191\145\230\184\184\230\136\143\229\142\159\231\148\159\232\190\185\230\161\134\227\128\130",
      default = 3, items = { "\230\159\148\229\146\140\229\156\134\232\167\146", "\233\148\144\229\136\169 1px", "\231\187\143\229\133\184 PZ" },
      into = function(a, v)
          a.interfaceSkin = ({ "soft", "sharp", "vanilla" })[v] or "soft"
      end },
    { kind = "combo", id = "windowTheme", label = "\231\170\151\229\143\163\228\184\187\233\162\152",
      help = "\229\143\170\230\148\185\229\143\152 MongooseChat \231\154\132\231\170\151\229\143\163\229\146\140\230\142\167\228\187\182\229\164\150\232\167\130\227\128\130\227\128\140\232\183\159\233\154\143\231\149\140\233\157\162\229\189\162\231\138\182\227\128\141\228\191\157\230\140\129\229\189\147\229\137\141\229\164\150\232\167\130\227\128\130",
      default = 1, items = { "\232\183\159\233\154\143\231\149\140\233\157\162\229\189\162\231\138\182", "Bubbly", "Blocky", "8Bit", "Gothic", "Pillow" },
      into = function(a, v)
          a.windowTheme = ({ false, "bubbly", "blocky", "8bit", "gothic", "pillow" })[v]
      end },

    { section = "Motion" },
    { kind = "tick", id = "lichenShimmer", label = "\232\139\148\232\151\147\229\190\174\229\133\137",
      help = "\229\143\150\230\182\136\229\139\190\233\128\137\229\143\170\229\133\179\230\142\137\231\187\191\232\137\178\231\154\132\232\139\148\232\151\147\229\190\174\229\133\137\239\188\140\229\133\182\229\174\131\229\138\168\230\149\136\232\174\190\231\189\174\228\184\141\229\143\151\229\189\177\229\147\141\227\128\130",
      default = true, into = function(a, v) a.lichenShimmer = v end },
    { kind = "tick", id = "reduceMotion", label = "\229\135\143\229\188\177\229\138\168\230\149\136",
      help = "\229\133\179\233\151\173 MongooseChat \229\134\133\230\137\128\230\156\137\230\183\161\229\133\165\230\183\161\229\135\186\229\146\140\229\138\168\231\148\187\239\188\154\230\176\148\230\179\161\227\128\129\230\137\147\229\173\151\231\130\185\227\128\129\229\144\141\231\137\140\227\128\129\229\156\176\233\157\162\228\190\191\230\157\161\227\128\130",
      default = false,
      into = function(a, v) a.reducedMotion = v end },
    { kind = "combo", id = "bubbleHold", label = "\230\176\148\230\179\161\233\162\157\229\164\150\229\129\156\231\149\153",
      help = "\232\174\169\229\164\180\233\161\182\230\176\148\230\179\161\230\175\148\230\156\141\229\138\161\229\153\168\232\174\190\231\189\174\229\164\154\229\129\156\231\149\153\228\184\128\228\188\154\229\132\191\239\188\140\228\184\141\228\188\154\230\155\180\231\159\173\227\128\130",
      default = 1, items = { "\232\183\159\233\154\143\230\156\141\229\138\161\229\153\168", "\229\164\154 2 \231\167\146", "\229\164\154 5 \231\167\146", "\229\164\154 10 \231\167\146" },
      into = function(a, v) a.bubbleHoldMs = ({ 0, 2000, 5000, 10000 })[v] or 0 end },
    { kind = "combo", id = "typingDots", label = "\230\137\147\229\173\151\229\138\168\231\148\187\231\130\185",
      help = "\230\173\163\229\156\168\230\137\147\229\173\151\231\154\132\231\142\169\229\174\182\229\164\180\233\161\182\231\154\132\229\176\143\229\156\134\231\130\185\227\128\130\233\157\153\230\173\162\239\188\154\230\152\190\231\164\186\228\189\134\228\184\141\232\183\179\229\138\168\227\128\130\229\133\179\233\151\173\239\188\154\228\184\141\230\152\190\231\164\186\227\128\130",
      default = 1, items = { "\229\188\128", "\233\157\153\230\173\162", "\229\133\179" },
      into = function(a, v) a.typingDots = ({ "on", "still", "off" })[v] or "on" end },

    { section = "Typing" },
    { kind = "tick", id = "escapeCancelsFocus", label = "Esc \231\166\187\229\188\128\232\190\147\229\133\165\230\161\134",
      help = "\230\140\137 Esc \231\166\187\229\188\128\232\129\138\229\164\169\232\190\147\229\133\165\230\161\134\227\128\130\230\152\175\229\144\166\230\184\133\231\169\186\230\156\170\229\143\145\233\128\129\231\154\132\230\150\135\229\173\151\231\148\177\228\184\139\233\157\162\231\154\132\233\128\137\233\161\185\229\134\179\229\174\154\227\128\130",
      default = true, into = function(a, v) a.escapeCancelsFocus = v end },
    { kind = "tick", id = "escapeClearsInput", label = "Esc \230\184\133\231\169\186\232\141\137\231\168\191",
      help = "\230\140\137 Esc \231\166\187\229\188\128\232\190\147\229\133\165\230\161\134\230\151\182\230\184\133\231\169\186\232\175\165\230\160\135\231\173\190\233\161\181\233\135\140\231\154\132\232\141\137\231\168\191\227\128\130",
      default = true, into = function(a, v) a.escapeClearsInput = v end },
    { kind = "tick", id = "selectTextOnFocus", label = "\232\129\154\231\132\166\230\151\182\229\133\168\233\128\137\230\150\135\229\173\151",
      help = "\232\129\138\229\164\169\230\161\134\232\142\183\229\190\151\231\132\166\231\130\185\230\151\182\229\133\168\233\128\137\231\142\176\230\156\137\230\150\135\229\173\151\239\188\140\230\150\185\228\190\191\231\155\180\230\142\165\232\166\134\231\155\150\232\190\147\229\133\165\227\128\130",
      default = true, into = function(a, v) a.selectTextOnFocus = v end },
    { kind = "combo", id = "enterCooldown", label = "\229\143\145\233\128\129\229\144\142\229\129\156\233\161\191",
      help = "\229\143\145\233\128\129\229\144\142\229\164\154\228\185\133\229\134\133\229\191\189\231\149\165\229\155\158\232\189\166\239\188\140\233\152\178\230\173\162\232\191\158\230\140\137\228\184\164\230\172\161\229\143\136\230\137\147\229\188\128\232\190\147\229\133\165\230\161\134\227\128\130",
      default = 2, items = { "\229\133\179", "\231\159\173", "\233\149\191" },
      into = function(a, v) a.enterCooldownMs = ({ 0, 200, 500 })[v] or 200 end },
    { kind = "slider", id = "qHold", label = "Q \229\150\138\232\175\157\233\149\191\230\140\137\230\151\182\233\151\180",
      help = "\230\140\137\228\189\143 Q \229\164\154\228\185\133\230\137\141\228\188\154\230\137\147\229\188\128\232\161\168\230\131\133\232\189\174\231\155\152\232\128\140\228\184\141\230\152\175\229\150\138\232\175\157\239\188\136\230\175\171\231\167\146\239\188\137\227\128\130\232\175\175\232\167\166\229\176\177\232\176\131\229\164\167\227\128\130",
      default = 450, min = 150, max = 1000, step = 50,
      into = function(a, v) a.qHoldMs = v end },
    { kind = "tick", id = "placeholder", label = "\231\169\186\232\190\147\229\133\165\230\161\134\230\143\144\231\164\186\230\150\135\229\173\151",
      help = "\232\190\147\229\133\165\230\161\134\228\184\186\231\169\186\230\151\182\230\152\190\231\164\186\227\128\140\232\190\147\229\133\165\229\134\133\229\174\185\239\188\140/ \230\159\165\231\156\139\229\145\189\228\187\164\227\128\141\232\191\153\231\177\187\230\143\144\231\164\186\227\128\130",
      default = true, into = function(a, v) a.placeholder = v end },

    { section = "Window" },
    { kind = "tick", id = "locked", label = "\233\148\129\229\174\154\232\129\138\229\164\169\231\170\151",
      help = "\231\166\129\230\173\162\230\139\150\229\138\168\229\146\140\231\188\169\230\148\190\232\129\138\229\164\169\231\170\151\239\188\140\233\152\178\230\173\162\232\175\175\230\147\141\228\189\156\227\128\130",
      default = false,
      into = function(a, v) a.locked = v end },
    { kind = "tick", id = "echoWhereTyped", label = "\232\135\170\229\183\177\231\154\132\230\182\136\230\129\175\228\185\159\229\156\168\229\189\147\229\137\141\233\161\181\230\152\190\231\164\186",
      help = "\232\135\170\229\183\177\229\143\145\231\154\132\230\182\136\230\129\175\233\153\164\228\186\134\232\191\155\229\133\165\229\175\185\229\186\148\230\160\135\231\173\190\233\161\181\239\188\140\228\185\159\231\149\153\229\156\168\228\189\160\229\189\147\230\151\182\230\137\128\229\156\168\231\154\132\233\161\181\233\157\162\239\188\140\233\129\191\229\133\141\229\143\145\229\174\140\229\176\177\230\182\136\229\164\177\227\128\130",
      default = true, into = function(a, v) a.echoWhereTyped = v end },
    { kind = "tick", id = "unreadCounts", label = "\230\160\135\231\173\190\233\161\181\230\156\170\232\175\187\230\149\176\229\173\151",
      help = "\229\156\168\230\178\161\231\156\139\231\154\132\230\160\135\231\173\190\233\161\181\228\184\138\230\152\190\231\164\186\230\156\137\229\164\154\229\176\145\230\157\161\230\150\176\230\182\136\230\129\175\227\128\130",
      default = true,
      into = function(a, v) a.unreadCounts = v end },
}

MC_Options._SPEC = SPEC

local function storageId(id)
    return "mc" .. OPTIONS_EPOCH .. "_" .. id
end

MC_Options.storageId = storageId

--[[
    Build the access table from a getter. Pure, so the offline suite can
    drive it with a fake getter and the page with a fake PZAPI.

    @param getValue  function(spec) -> raw value or nil
    @return access table
]]
function MC_Options.valuesFrom(getValue)
    local a = {}
    for _, spec in ipairs(SPEC) do
        if spec.kind then
            local v = getValue and getValue(spec)
            if v == nil or type(v) ~= type(spec.default) then v = spec.default end
            if spec.kind == "combo" and (v < 1 or v > #spec.items) then v = spec.default end
            if spec.kind == "slider" then
                if v < spec.min then v = spec.min elseif v > spec.max then v = spec.max end
            end
            spec.into(a, v)
        end
    end
    return a
end

function MC_Options.defaults()
    return MC_Options.valuesFrom(nil)
end

-- Fallback stores predate PZAPI and keep the derived access-table fields.
-- Reset only those owned fields once; leave all foreign/player data alone.
function MC_Options.resetFallback(store)
    if type(store) ~= "table" then return false end
    if store._optionsEpoch == OPTIONS_EPOCH then return false end
    local defaults = MC_Options.defaults()
    for key, value in pairs(defaults) do store[key] = value end
    -- Follow-game timestamps is represented by absence, not a boolean.
    store.timestamps = nil
    store._optionsEpoch = OPTIONS_EPOCH
    return true
end

local page = nil
local cached = nil
local applyListeners = {}

local function pzapiAvailable()
    return type(PZAPI) == "table" and type(PZAPI.ModOptions) == "table"
        and type(PZAPI.ModOptions.create) == "function"
end

function MC_Options.available()
    return page ~= nil
end

--[[
    Called on every settings change (Apply on the Options screen, or a
    programmatic set). Drops the cache and tells listeners.
]]
function MC_Options.refresh()
    cached = nil
    for _, fn in ipairs(applyListeners) do
        pcall(fn)
    end
end

function MC_Options.onApply(fn)
    if type(fn) == "function" then applyListeners[#applyListeners + 1] = fn end
end

--[[
    Build the page. Idempotent. Accepts an injected API table so the
    offline suite can pass a fake; in the game the global PZAPI is used.
]]
function MC_Options.build(api)
    if page then return page end
    api = api or (pzapiAvailable() and PZAPI.ModOptions) or nil
    if not api then
        return nil
    end

    local ok = pcall(function()
        local p = api:create(MOD_ID, PAGE_NAME)
        p.onChangeApply = function() MC_Options.refresh() end
        p.apply = function() MC_Options.refresh() end

        for _, spec in ipairs(SPEC) do
            if spec.section then
                p:addTitle(spec.section)
                if spec.section == "Window" and type(p.addButton) == "function" then
                    p:addButton("openChatWindow", "Open chat window",
                        "Shows the chat window again if it was closed.",
                        onOpenChatWindow, nil)
                    p:addButton("openManual", "Open MongooseChat manual",
                        "Opens the guide to chat, languages, radios, and settings.",
                        onOpenManual, nil)
                end
            elseif spec.note then
                p:addDescription(spec.note)
            elseif spec.kind == "tick" then
                p:addTickBox(storageId(spec.id), spec.label, spec.default, spec.help)
            elseif spec.kind == "slider" then
                p:addSlider(storageId(spec.id), spec.label, spec.min, spec.max, spec.step,
                    spec.default, spec.help)
            elseif spec.kind == "combo" then
                local opt = p:addComboBox(storageId(spec.id), spec.label, spec.help)
                for i, item in ipairs(spec.items) do
                    opt:addItem(item, i == spec.default)
                end
            end
        end
        page = p
    end)
    if not ok then
        MC_Incident.report("OPTIONS_PAGE_FAILED", "options page could not be built")
        page = nil
        return nil
    end

    -- Values are only loaded by the engine when the Options screen is
    -- first opened. Load them now so the first frame is already right.
    pcall(function() if api.load then api:load() end end)
    cached = nil
    return page
end

local function rawValue(spec)
    if not page then return nil end
    local opt = page:getOption(storageId(spec.id))
    if not opt or type(opt.getValue) ~= "function" then return nil end
    local ok, v = pcall(opt.getValue, opt)
    if ok then return v end
    return nil
end

function MC_Options.spec(id)
    if type(id) ~= "string" then return nil end
    for _, spec in ipairs(SPEC) do
        if spec.id == id then return spec end
    end
    return nil
end

function MC_Options.raw(id)
    local spec = MC_Options.spec(id)
    if not spec then return nil end
    local v = page and rawValue(spec) or nil
    if v == nil or type(v) ~= type(spec.default) then return spec.default end
    return v
end

function MC_Options.access()
    if cached then return cached end
    cached = MC_Options.valuesFrom(page and rawValue or nil)
    return cached
end

--[[
    Programmatic set by option id (the Lock word on the window uses it).
    Writes through to the page and saves, so the Options screen and the
    ini agree with what the player just did.
]]
function MC_Options.set(id, value)
    if not page or type(id) ~= "string" then return false end
    local opt = page:getOption(storageId(id))
    if not opt or type(opt.setValue) ~= "function" then return false end
    local ok = pcall(opt.setValue, opt, value)
    if not ok then return false end
    pcall(function()
        if PZAPI and PZAPI.ModOptions and PZAPI.ModOptions.save then
            PZAPI.ModOptions:save()
        end
    end)
    MC_Options.refresh()
    return true
end

-- Built at load so the page exists before the main menu's Options screen
-- is first opened.
MC_Options.build()

return MC_Options
