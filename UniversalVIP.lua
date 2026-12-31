--[[
================================================================================
    QuiScript v2  |  UniversalVIP.lua
    Target Game : Build a Bakery (Baking Community)
    Place ID    : 113450637321433
    Universe ID : 9469309118
================================================================================
    Real Functional Architecture:
    - Small draggable "Q" floating logo (tap to open/close QuiScript)
    - Very small, compact, draggable QuiScript GUI + Mini-GUI bar + Live Scan
    - Smooth Micro-Flight Engine (glides & faces every station, stall, orchard,
      tea field, display case, register, and upgrade target before interacting)
    - Multi-channel Real Input (ProximityPrompt API + InputHoldBegin/End +
      VirtualInputManager E/T/F keys + Touch/On-Screen Interact button +
      ClickDetector + TouchInterest + GuiInset-corrected button click)
    - Direct Mixer Automation (flies to Mixer -> opens Mixer Menu -> adds
      ingredients directly via bowl cards / hotbar / tool equip -> clicks green
      MIX -> waits -> picks up finished dough/batter)
    - Real Oven Glistening Automation (equips dough -> flies to Oven -> opens
      Oven Menu -> selects best pan/recipe -> 2-frame velocity timing hook hits
      green STOP button on Perfect/Glistening -> collects finished batch)
    - Real Market Stock Buyer (opens stall barricade gates -> flies to every
      stocked ingredient prompt/card -> buys up to x12 stack, skips OUT OF STOCK
      and never clicks Robux)
    - Full Main Tab + Player Tab (Players v dropdown w/ Go To, Auto Play All,
      Auto Unlock High->Low, Auto Mix, Auto Cook Glistening, Auto Assembly,
      Auto Display Case, Auto Buy Stock, Auto Fruits, Auto Matcha, Auto Workers,
      Auto Switch WS Recipe, Auto Upgrade Workers, Auto Upgrade Needed First,
      Auto Hold Money 5k+, Auto Expand In-Game Cash Only, Speed, Jump, Inf Jump,
      Fly, NoClip, Click TP Tool, NoClip Tool, TP Fling Tool, Very Small GUI)
================================================================================
]]

--==============================================================================
-- 1. CONFIGURATION & GAME ID VERIFICATION
--==============================================================================
local CONFIG = {
    SCRIPT_NAME       = "QuiScript",
    VERSION           = "v2.0",
    FILE_NAME         = "UniversalVIP.lua",
    GAME_NAME         = "Build a Bakery",
    PLACE_ID          = 113450637321433,
    UNIVERSE_ID       = 9469309118,
    HOLD_MONEY_TARGET = 5000,
    CONFIG_SAVE_FILE  = "QuiScript_UniversalVIP_Config.json",
    SCAN_DUMP_FILE    = "QuiScript_LiveScan.txt",
    FLY_TRAVEL_SPEED  = 46,   -- Smooth short-flight speed (studs/sec)
    FLY_HOVER_HEIGHT  = 4.2,  -- Slight lift while flying between stations
}

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local StarterGui        = game:GetService("StarterGui")
local HttpService       = game:GetService("HttpService")
local GuiService        = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local function isTargetGame()
    return (game.PlaceId == CONFIG.PLACE_ID) or (game.GameId == CONFIG.UNIVERSE_ID)
end

if not isTargetGame() then
    warn(string.format(
        "[QuiScript] Running on PlaceId=%s GameId=%s (Target: %s PlaceId=%d / GameId=%d).",
        tostring(game.PlaceId), tostring(game.GameId), CONFIG.GAME_NAME, CONFIG.PLACE_ID, CONFIG.UNIVERSE_ID
    ))
end

-- Clean up any previous QuiScript instance on re-execution
if type(_G) == "table" and type(_G.QuiScriptCleanup) == "function" then
    pcall(_G.QuiScriptCleanup)
end

local Connections = {}
local function trackConn(conn)
    if conn then table.insert(Connections, conn) end
    return conn
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    local ok, res = pcall(fn, ...)
    return ok, res
end

local function notify(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title    = title or CONFIG.SCRIPT_NAME,
            Text     = text or "",
            Duration = duration or 2.5,
        })
    end)
end

local function normalizeText(s)
    if s == nil then return "" end
    return tostring(s):lower():gsub("[^%w]", "")
end

local function matchesAnyKeyword(name, keywords)
    local norm = normalizeText(name)
    if norm == "" then return false end
    for _, kw in ipairs(keywords) do
        local nkw = normalizeText(kw)
        if nkw ~= "" and norm:find(nkw, 1, true) then
            return true
        end
    end
    return false
end

--==============================================================================
-- 2. BUILD A BAKERY REAL GAME KNOWLEDGE BASE
--==============================================================================
local TIER_RANK = {
    Easy        = 1,
    Advanced    = 2,
    Hard        = 3,
    VeryHard    = 4,
    Masterpiece = 5,
    Winter      = 3,
}

local MARKET_STALLS = {
    {
        StallName  = "Buffy's Basics",
        Keywords   = { "buffy", "basic", "basics", "flour", "butter", "market1", "stall1", "zone1" },
        MinRecipes = 0,
        Items      = {
            { Name = "Flour",  Price = 2, MaxStock = 8, BuyKey = Enum.KeyCode.T },
            { Name = "Butter", Price = 5, MaxStock = 6, BuyKey = Enum.KeyCode.T },
        },
    },
    {
        StallName  = "Bunny's Dairy",
        Keywords   = { "bunny", "dairy", "milk", "egg", "eggs", "market2", "stall2", "zone2" },
        MinRecipes = 2,
        Items      = {
            { Name = "Milk", Price = 4, MaxStock = 6, BuyKey = Enum.KeyCode.T },
            { Name = "Egg",  Price = 5, MaxStock = 6, BuyKey = Enum.KeyCode.T, Aliases = { "Eggs" } },
        },
    },
    {
        StallName  = "Mochi's Flavors",
        Keywords   = { "mochi", "flavor", "exotic", "chocolate", "apple", "blueberry", "lemon", "market3", "zone3" },
        MinRecipes = 6,
        Items      = {
            { Name = "Chocolate", Price = 10, MaxStock = 6, BuyKey = Enum.KeyCode.E },
            { Name = "Apple",     Price = 60, MaxStock = 5, BuyKey = Enum.KeyCode.E },
            { Name = "Blueberry", Price = 60, MaxStock = 5, BuyKey = Enum.KeyCode.E },
            { Name = "Lemon",     Price = 60, MaxStock = 5, BuyKey = Enum.KeyCode.E },
        },
    },
    {
        StallName  = "Hochi's Fruits",
        Keywords   = { "hochi", "farmer", "fruit", "banana", "carrot", "apricot", "pumpkin", "creamcheese", "strawberry", "market4", "zone4" },
        MinRecipes = 10,
        Items      = {
            { Name = "Banana",       Price = 60,   MaxStock = 4, BuyKey = Enum.KeyCode.E },
            { Name = "Carrot",       Price = 60,   MaxStock = 4, BuyKey = Enum.KeyCode.E },
            { Name = "Apricot",      Price = 60,   MaxStock = 4, BuyKey = Enum.KeyCode.E },
            { Name = "Pumpkin",      Price = 60,   MaxStock = 4, BuyKey = Enum.KeyCode.E },
            { Name = "Cream Cheese", Price = 300,  MaxStock = 3, BuyKey = Enum.KeyCode.E },
            { Name = "Strawberry",   Price = 1500, MaxStock = 3, BuyKey = Enum.KeyCode.E },
        },
    },
    {
        StallName  = "Saffron's Spices",
        Keywords   = { "saffron", "spice", "vanilla", "cinnamon", "almond", "coffee", "market5", "zone5" },
        MinRecipes = 15,
        Items      = {
            { Name = "Vanilla",  Price = 300,  MaxStock = 4, BuyKey = Enum.KeyCode.E, Aliases = { "Vanilla Bean" } },
            { Name = "Cinnamon", Price = 300,  MaxStock = 4, BuyKey = Enum.KeyCode.E },
            { Name = "Almond",   Price = 1500, MaxStock = 3, BuyKey = Enum.KeyCode.E, Aliases = { "Almond Flour" } },
            { Name = "Coffee",   Price = 1500, MaxStock = 3, BuyKey = Enum.KeyCode.E },
        },
    },
    {
        StallName  = "Ginger's Spice Shop",
        Keywords   = { "ginger", "winter", "spiceshop", "gingerbread" },
        MinRecipes = 5,
        Items      = {
            { Name = "Gingerbread Spice", Price = 200, MaxStock = 8, BuyKey = Enum.KeyCode.T },
        },
    },
}

local INGREDIENT_INFO = {
    Flour               = { Price = 2,    Source = "Market",  Stall = "Buffy's Basics" },
    Butter              = { Price = 5,    Source = "Market",  Stall = "Buffy's Basics" },
    Milk                = { Price = 4,    Source = "Market",  Stall = "Bunny's Dairy" },
    Egg                 = { Price = 5,    Source = "Market",  Stall = "Bunny's Dairy" },
    Eggs                = { Price = 5,    Source = "Market",  Stall = "Bunny's Dairy" },
    Chocolate           = { Price = 10,   Source = "Market",  Stall = "Mochi's Flavors" },
    Apple               = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Blueberry           = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Lemon               = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Banana              = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Carrot              = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Apricot             = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Pumpkin             = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    ["Cream Cheese"]    = { Price = 300,  Source = "Market",  Stall = "Hochi's Fruits" },
    Strawberry          = { Price = 1500, Source = "Market",  Stall = "Hochi's Fruits" },
    Vanilla             = { Price = 300,  Source = "Market",  Stall = "Saffron's Spices" },
    ["Vanilla Bean"]    = { Price = 300,  Source = "Market",  Stall = "Saffron's Spices" },
    Cinnamon            = { Price = 300,  Source = "Market",  Stall = "Saffron's Spices" },
    Almond              = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    ["Almond Flour"]    = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    Coffee              = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    ["Gingerbread Spice"] = { Price = 200, Source = "Market", Stall = "Ginger's Spice Shop" },
    Starter             = { Price = 1,    Source = "Starter", Stall = "Starter Jar" },
    Pear                = { Price = 300,  Source = "Orchard", Stall = "Orchard" },
    Orange              = { Price = 300,  Source = "Orchard", Stall = "Orchard" },
    Anko                = { Price = 240,  Source = "Garden",  Stall = "Anko Farm" },
    ["Matcha Leaf"]     = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
    ["Matcha Powder"]   = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
    Matcha              = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
}

-- Verified Build a Bakery Recipe Catalog mapped to exact Mixer intermediates & Oven pans
local RECIPE_CATALOG = {
    -- MASTERPIECE
    { Name = "Tiramisu",               Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 5300, BakeTime = 900, MixerIngredients = { "Egg", "Milk" },                                 AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Coffee", Count = 1 } },                 Ingredients = { "Egg", "Milk", "Coffee" } },
    { Name = "Strawberry Matcha Cake",  Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 5020, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },              AssemblyInputs = { { Item = "Simple Cake", Count = 3 }, { Item = "Matcha Powder", Count = 1 }, { Item = "Strawberry", Count = 1 } },     Ingredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder", "Strawberry" } },
    { Name = "Strawberry Shortcake",    Tier = "Masterpiece", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 4650, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Strawberry" },      Ingredients = { "Flour", "Milk", "Butter", "Egg", "Strawberry" } },
    { Name = "Matcha Tiramisu",         Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 4300, BakeTime = 900, MixerIngredients = { "Egg", "Milk" },                                 AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Powder", Count = 1 } },          Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Almond Apricot Cake",     Tier = "Masterpiece", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 4000, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Apricot" },        Ingredients = { "Flour", "Butter", "Egg", "Almond", "Apricot" } },
    { Name = "Panettone",               Tier = "Masterpiece", Station = "Oven", Pan = "Loaf Pan",       Batch = 1, BasePrice = 4000, BakeTime = 900, MixerIngredients = { "Starter", "Flour", "Butter", "Egg", "Strawberry" },    Ingredients = { "Starter", "Flour", "Butter", "Egg", "Strawberry" } },
    { Name = "Matcha Mille-Feuille",    Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 1860, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },              AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Powder", Count = 1 } },         Ingredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder" } },
    { Name = "Matcha Financier",        Tier = "Masterpiece", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 775,  BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Matcha Powder" },  Ingredients = { "Flour", "Butter", "Egg", "Almond", "Matcha Powder" } },
    { Name = "Matcha Macaron",          Tier = "Masterpiece", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 760,  BakeTime = 900, MixerIngredients = { "Egg", "Almond", "Matcha Powder" },                     Ingredients = { "Egg", "Almond", "Matcha Powder" } },
    { Name = "Financier",               Tier = "Masterpiece", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 655,  BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond" },                   Ingredients = { "Flour", "Butter", "Egg", "Almond" } },
    { Name = "Macaron",                 Tier = "Masterpiece", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 650,  BakeTime = 900, MixerIngredients = { "Egg", "Almond" },                                      Ingredients = { "Egg", "Almond" } },

    -- VERY HARD
    { Name = "Pear Charlotte",          Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 3200, BakeTime = 405, MixerIngredients = { "Egg" },                                            AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Pear", Count = 2 } },             Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla", "Pear" } },
    { Name = "Matcha Bread",            Tier = "VeryHard", Station = "Oven", Pan = "Loaf Pan",       Batch = 1, BasePrice = 1400, BakeTime = 405, MixerIngredients = { "Flour", "Matcha Powder" },                            Ingredients = { "Flour", "Matcha Powder" } },
    { Name = "Jasmine Matcha Egg Tart", Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 537,  BakeTime = 405, MixerIngredients = { "Egg", "Milk" },                                    AssemblyInputs = { { Item = "Matcha Egg Tart", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Leaf", Count = 1 } },      Ingredients = { "Egg", "Milk", "Matcha Powder", "Matcha Leaf" } },
    { Name = "Matcha Cheesecake",       Tier = "VeryHard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 1200, BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Matcha Powder", "Cream Cheese" },       Ingredients = { "Egg", "Milk", "Matcha Powder", "Cream Cheese" } },
    { Name = "Sourdough Brioche",       Tier = "VeryHard", Station = "Oven", Pan = "Loaf Pan",       Batch = 1, BasePrice = 1200, BakeTime = 405, MixerIngredients = { "Starter", "Flour", "Butter", "Egg" },                      Ingredients = { "Starter", "Flour", "Butter", "Egg" } },
    { Name = "Napoleon Cake",           Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1590, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                 AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Vanilla", Count = 1 } },               Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Wedding Cake",            Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1560, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                 AssemblyInputs = { { Item = "Simple Cake", Count = 3 } },                                                                              Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Orange Cream Bars",       Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1500, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                 AssemblyInputs = { { Item = "Simple Cake", Count = 1 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Orange", Count = 1 } },        Ingredients = { "Flour", "Milk", "Butter", "Egg", "Orange" } },
    { Name = "Mille-Feuille",           Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1300, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                 AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Chocolate", Count = 1 } },             Ingredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" } },
    { Name = "Cheesecake",              Tier = "VeryHard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 700,  BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Cream Cheese" },                        Ingredients = { "Egg", "Milk", "Cream Cheese" } },
    { Name = "Matcha Purin",            Tier = "VeryHard", Station = "Oven", Pan = "Ramekin",        Batch = 4, BasePrice = 419,  BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Matcha Powder" },                       Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Rose Pear Tart",          Tier = "VeryHard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 379,  BakeTime = 405, MixerIngredients = { "Flour", "Butter", "Pear" },                             Ingredients = { "Flour", "Butter", "Pear" } },
    { Name = "Cream Puff",              Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 300,  BakeTime = 405, MixerIngredients = { "Egg" },                                            AssemblyInputs = { { Item = "Choux Puff", Count = 6 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Vanilla", Count = 1 } },         Ingredients = { "Flour", "Butter", "Milk", "Egg", "Vanilla" } },
    { Name = "Danish",                  Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 290,  BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Cream Cheese" },              Ingredients = { "Flour", "Milk", "Butter", "Cream Cheese" } },
    { Name = "Matcha Egg Tart",         Tier = "VeryHard", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 274,  BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Matcha Powder" },                       Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Melon Pan",               Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 247,  BakeTime = 405, MixerIngredients = { "Flour", "Butter", "Vanilla" },                         Ingredients = { "Flour", "Butter", "Vanilla" } },
    { Name = "Madeleine",               Tier = "VeryHard", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 243,  BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" },           Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Blondie",                 Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 243,  BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" },           Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Eclair",                  Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 242,  BakeTime = 405, MixerIngredients = { "Egg", "Milk" },                                    AssemblyInputs = { { Item = "Choux Puff", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Chocolate", Count = 1 } },             Ingredients = { "Flour", "Butter", "Milk", "Egg", "Chocolate" } },
    { Name = "Cinnamon Bun",            Tier = "VeryHard", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 213,  BakeTime = 405, MixerIngredients = { "Flour", "Cinnamon" },                                   Ingredients = { "Flour", "Cinnamon" } },

    -- HARD
    { Name = "Lattice Peony Mooncake",  Tier = "Hard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 156,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Anko" },                             Ingredients = { "Flour", "Butter", "Anko" } },
    { Name = "Matcha Mochi",            Tier = "Hard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 165,  BakeTime = 105, MixerIngredients = { "Egg", "Milk", "Anko", "Matcha Powder" },                  Ingredients = { "Egg", "Milk", "Anko", "Matcha Powder" } },
    { Name = "Anpan",                  Tier = "Hard", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 101,  BakeTime = 105, MixerIngredients = { "Flour", "Anko" },                                         Ingredients = { "Flour", "Anko" } },
    { Name = "Mochi",                  Tier = "Hard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 104,  BakeTime = 105, MixerIngredients = { "Egg", "Milk", "Anko" },                                  Ingredients = { "Egg", "Milk", "Anko" } },
    { Name = "Apple Pie",              Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apple" },                               Ingredients = { "Flour", "Butter", "Apple" } },
    { Name = "Banana Bread",           Tier = "Hard", Station = "Oven", Pan = "Loaf Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Banana" },              Ingredients = { "Flour", "Milk", "Butter", "Egg", "Banana" } },
    { Name = "Blueberry Pie",          Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Blueberry" },                  Ingredients = { "Flour", "Milk", "Butter", "Blueberry" } },
    { Name = "Carrot Cake",            Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" },              Ingredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" } },
    { Name = "Lemon Loaf",             Tier = "Hard", Station = "Oven", Pan = "Loaf Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Lemon" },               Ingredients = { "Flour", "Milk", "Butter", "Egg", "Lemon" } },
    { Name = "Lemon Meringue Pie",     Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Lemon" },                      Ingredients = { "Flour", "Milk", "Butter", "Lemon" } },
    { Name = "Pumpkin Pie",            Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 1, BasePrice = 450,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Pumpkin" },                    Ingredients = { "Flour", "Milk", "Butter", "Pumpkin" } },
    { Name = "Pound Cake",             Tier = "Hard", Station = "Oven", Pan = "Pound Pan",      Batch = 1, BasePrice = 413,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                         Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Apricot Tart",           Tier = "Hard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 116,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apricot" },                             Ingredients = { "Flour", "Butter", "Apricot" } },
    { Name = "Blueberry Tart",         Tier = "Hard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 116,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Blueberry" },                           Ingredients = { "Flour", "Butter", "Blueberry" } },
    { Name = "Lemon Tart",             Tier = "Hard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 116,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Lemon" },                               Ingredients = { "Flour", "Butter", "Lemon" } },
    { Name = "Chocolate Tart",         Tier = "Hard", Station = "Oven", Pan = "Tart Tin",       Batch = 4, BasePrice = 104,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Chocolate" },                           Ingredients = { "Flour", "Butter", "Chocolate" } },
    { Name = "Puff Sheet",             Tier = "Hard", Station = "Oven", Pan = "Cake Pan",       Batch = 3, BasePrice = 72,   BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter" },                                Ingredients = { "Flour", "Milk", "Butter" } },
    { Name = "Brownie",                Tier = "Hard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 71,   BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" },            Ingredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" } },
    { Name = "Pain au Chocolat",       Tier = "Hard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 70,   BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Chocolate" },                   Ingredients = { "Flour", "Milk", "Butter", "Chocolate" } },
    { Name = "Croissant",              Tier = "Hard", Station = "Oven", Pan = "Baking Tray",    Batch = 6, BasePrice = 68,   BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter" },                                Ingredients = { "Flour", "Milk", "Butter" } },
    { Name = "Sourdough Bagels",       Tier = "Hard", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 68,   BakeTime = 105, MixerIngredients = { "Starter", "Flour", "Butter", "Egg" },                      Ingredients = { "Starter", "Flour", "Butter", "Egg" } },
    { Name = "Choux Puff",             Tier = "Hard", Station = "Oven", Pan = "Muffin Tin",     Batch = 6, BasePrice = 60,   BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Milk", "Egg", "Egg" },                   Ingredients = { "Flour", "Butter", "Milk", "Egg" } },

    -- ADVANCED (30s bakes — top Workstation Lv.2 loops)
    { Name = "Carrot Muffin",          Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin",  Batch = 6, BasePrice = 32,   BakeTime = 30,  MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" },              Ingredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" } },
    { Name = "Pastel de Nata",         Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin",  Batch = 6, BasePrice = 25,   BakeTime = 30,  MixerIngredients = { "Egg", "Milk" },                                           Ingredients = { "Egg", "Milk" } },
    { Name = "Baked Custard",          Tier = "Advanced", Station = "Oven", Pan = "Ramekin",     Batch = 4, BasePrice = 24,   BakeTime = 30,  MixerIngredients = { "Egg", "Milk" },                                           Ingredients = { "Egg", "Milk" } },
    { Name = "Buttermilk Biscuit",     Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin",  Batch = 6, BasePrice = 20,   BakeTime = 30,  MixerIngredients = { "Flour", "Milk", "Butter" },                                Ingredients = { "Flour", "Milk", "Butter" } },
    { Name = "Chocolate Chip Cookies", Tier = "Advanced", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 25,   BakeTime = 30,  MixerIngredients = { "Flour", "Butter", "Chocolate" },                           Ingredients = { "Flour", "Butter", "Chocolate" } },
    { Name = "Muffin",                 Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin",  Batch = 6, BasePrice = 20,   BakeTime = 30,  MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                         Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Simple Cake",            Tier = "Advanced", Station = "Oven", Pan = "Cake Pan",    Batch = 1, BasePrice = 125,  BakeTime = 30,  MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                         Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Waffle",                 Tier = "Advanced", Station = "Oven", Pan = "Waffle Iron", Batch = 1, BasePrice = 125,  BakeTime = 30,  MixerIngredients = { "Flour", "Milk", "Butter", "Egg" },                         Ingredients = { "Flour", "Milk", "Butter", "Egg" } },

    -- EASY (6s bakes)
    { Name = "Sourdough Scones",       Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 10,   BakeTime = 6,   MixerIngredients = { "Starter", "Butter" },                                       Ingredients = { "Starter", "Butter" } },
    { Name = "Buns",                   Tier = "Easy", Station = "Oven", Pan = "Muffin Tin",  Batch = 4, BasePrice = 12,   BakeTime = 6,   MixerIngredients = { "Flour", "Butter" },                                        Ingredients = { "Flour", "Butter" } },
    { Name = "Cookie",                 Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 4, BasePrice = 12,   BakeTime = 6,   MixerIngredients = { "Flour", "Butter" },                                        Ingredients = { "Flour", "Butter" } },
    { Name = "Animal Cookies",         Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 8,    BakeTime = 6,   MixerIngredients = { "Starter", "Butter" },                                       Ingredients = { "Starter", "Butter" } },
    { Name = "Bread Loaf",             Tier = "Easy", Station = "Oven", Pan = "Loaf Pan",    Batch = 1, BasePrice = 30,   BakeTime = 6,   MixerIngredients = { "Flour" },                                                  Ingredients = { "Flour" } },
    { Name = "Flat Bread",             Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 5,    BakeTime = 6,   MixerIngredients = { "Flour" },                                                  Ingredients = { "Flour" } },

    -- WINTER / SEASONAL
    { Name = "Gingerbread Cottage",    Tier = "Winter", Station = "Assembly", Batch = 1, BasePrice = 1800, BakeTime = 405, MixerIngredients = { "Egg" },                                               AssemblyInputs = { { Item = "Gingerbread Sheet", Count = 3 }, { Item = "Gingerbread People", Count = 1 }, { Item = "Whipped Peaks", Count = 1 } }, Ingredients = { "Flour", "Butter", "Gingerbread Spice", "Egg" } },
    { Name = "Christmas Fruitcake",    Tier = "Winter", Station = "Oven", Pan = "Cake Pan",    Batch = 1, BasePrice = 950,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Apple", "Apricot" },          Ingredients = { "Flour", "Milk", "Butter", "Egg", "Apple", "Apricot" } },
    { Name = "Cinnamon Almond Bars",   Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 210,  BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Cinnamon" },               Ingredients = { "Flour", "Butter", "Egg", "Almond", "Cinnamon" } },
    { Name = "Linzer Cookies",         Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 205,  BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Blueberry" },              Ingredients = { "Flour", "Butter", "Egg", "Almond", "Blueberry" } },
    { Name = "Galette des Rois",       Tier = "Winter", Station = "Oven", Pan = "Cake Pan",    Batch = 1, BasePrice = 650,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Vanilla" },                         Ingredients = { "Flour", "Milk", "Butter", "Vanilla" } },
    { Name = "Apple Strudel",          Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 4, BasePrice = 180,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Apple", "Cinnamon" },               Ingredients = { "Flour", "Milk", "Butter", "Apple", "Cinnamon" } },
    { Name = "Rosca de Reyes",         Tier = "Winter", Station = "Oven", Pan = "Cake Pan",    Batch = 1, BasePrice = 520,  BakeTime = 105, MixerIngredients = { "Flour", "Orange", "Pear" },                                    Ingredients = { "Flour", "Orange", "Pear" } },
    { Name = "Mince Pie",              Tier = "Winter", Station = "Oven", Pan = "Tart Tin",    Batch = 4, BasePrice = 150,  BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apple" },                                    Ingredients = { "Flour", "Butter", "Apple" } },
    { Name = "Snickerdoodles",         Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 80,   BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Cinnamon" },                                 Ingredients = { "Flour", "Butter", "Cinnamon" } },
    { Name = "Gingerbread Loaf",       Tier = "Winter", Station = "Oven", Pan = "Loaf Pan",    Batch = 1, BasePrice = 360,  BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Gingerbread Spice" },        Ingredients = { "Flour", "Milk", "Butter", "Egg", "Gingerbread Spice" } },
    { Name = "Gingerbread Sheet",      Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 3, BasePrice = 95,   BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Gingerbread Spice" },                       Ingredients = { "Flour", "Butter", "Gingerbread Spice" } },
    { Name = "Gingerbread People",     Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 45,   BakeTime = 6,   MixerIngredients = { "Flour", "Gingerbread Spice" },                                   Ingredients = { "Flour", "Gingerbread Spice" } },
}

for _, r in ipairs(RECIPE_CATALOG) do
    r.TierRank = TIER_RANK[r.Tier] or 1
    local cost = 0
    for _, ing in ipairs(r.Ingredients) do
        local info = INGREDIENT_INFO[ing]
        cost = cost + (info and info.Price or 5)
    end
    r.EstCost      = cost
    r.BatchGross   = r.BasePrice * (r.Batch or 1)
    r.BatchProfit  = math.max(1, r.BatchGross - cost)
    r.ProfitPerMin = r.BatchProfit / math.max(0.1, (r.BakeTime or 30) / 60)
end

local RECIPE_BY_KEY = {}
for _, r in ipairs(RECIPE_CATALOG) do
    RECIPE_BY_KEY[normalizeText(r.Name)] = r
end

-- Progression priority ladder ("upgrade the things that is needed first")
local UPGRADE_PRIORITY_RULES = {
    { Priority = 1,  StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 2, EstCost = 50,    MinDiscoveries = 0,  Reason = "Register Lv2 ($50)" },
    { Priority = 2,  StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 2, EstCost = 75,    MinDiscoveries = 0,  Reason = "Display Case Lv2 ($75)" },
    { Priority = 3,  StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 2, EstCost = 75,    MinDiscoveries = 2,  Reason = "Mixer Lv2 ($75 / 3 slots)" },
    { Priority = 4,  StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 3, EstCost = 350,   MinDiscoveries = 4,  Reason = "Mixer Lv3 ($350 / 4 slots)" },
    { Priority = 5,  StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 2, EstCost = 400,   MinDiscoveries = 2,  Reason = "Oven Lv2 ($400 / 1.5x)" },
    { Priority = 6,  StationPattern = { "workstation", "helperstation", "workerstation" },                TargetLevel = 2, EstCost = 500,   MinDiscoveries = 10, Reason = "Workstation Lv2 ($500)" },
    { Priority = 7,  StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 3, EstCost = 500,  MinDiscoveries = 6,  Reason = "Register Lv3 ($500 / $4k)" },
    { Priority = 8,  StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 3, EstCost = 300,  MinDiscoveries = 6,  Reason = "Display Case Lv3 ($300)" },
    { Priority = 9,  StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 3, EstCost = 2000,  MinDiscoveries = 8,  Reason = "Oven Lv3 ($2k / 2x batch)" },
    { Priority = 10, StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 4, EstCost = 1500,  MinDiscoveries = 12, Reason = "Mixer Lv4 ($1.5k / 5 slots)" },
    { Priority = 11, StationPattern = { "workstation", "helperstation", "workerstation" },                TargetLevel = 5, EstCost = 2000,  MinDiscoveries = 15, Reason = "Workstation Lv3-5" },
    { Priority = 12, StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 4, EstCost = 10000, MinDiscoveries = 20, Reason = "Oven Lv4 ($10k / 3x batch)" },
    { Priority = 13, StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 5, EstCost = 4000,  MinDiscoveries = 25, Reason = "Mixer Lv5 ($4k / 6 slots)" },
    { Priority = 14, StationPattern = { "assemblybench", "assembly_bench", "assembly" },                   TargetLevel = 5, EstCost = 2000,  MinDiscoveries = 25, Reason = "Assembly Bench" },
    { Priority = 15, StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 4, EstCost = 5000, MinDiscoveries = 15, Reason = "Register Lv4 ($5k / $10k)" },
    { Priority = 16, StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 4, EstCost = 5000, MinDiscoveries = 15, Reason = "Display Case Lv4 ($5k)" },
    { Priority = 17, StationPattern = { "pantry", "storage" },                                            TargetLevel = 6, EstCost = 1500,  MinDiscoveries = 15, Reason = "Pantry Auto-Restock" },
    { Priority = 18, StationPattern = { "matchamill", "tea_mill", "teamill" },                            TargetLevel = 4, EstCost = 1500,  MinDiscoveries = 25, Reason = "Matcha Mill Speed" },
}

local EQUIPMENT_PURCHASE_PRIORITY = {
    { Name = "2nd Oven",        Keywords = { "oven" },                       Cost = 250,  MinDiscoveries = 2,  MaxOwned = 2 },
    { Name = "Workstation",     Keywords = { "workstation" },                Cost = 200,  MinDiscoveries = 10, MaxOwned = 3 },
    { Name = "Storage/Pantry",  Keywords = { "storage", "pantry" },          Cost = 500,  MinDiscoveries = 15, MaxOwned = 1 },
    { Name = "Assembly Bench",  Keywords = { "assembly bench", "assembly" }, Cost = 1000, MinDiscoveries = 25, MaxOwned = 1 },
    { Name = "3rd Oven",        Keywords = { "oven" },                       Cost = 1250, MinDiscoveries = 6,  MaxOwned = 3 },
    { Name = "2nd Workstation", Keywords = { "workstation" },                Cost = 1500, MinDiscoveries = 15, MaxOwned = 2 },
}

--==============================================================================
-- 3. REAL INPUT & PLATFORM COMPATIBILITY ENGINE
--==============================================================================
local RealInput = {}

function RealInput.getGuiParent()
    local candidates = {}
    if type(gethui) == "function" then
        local ok, hui = safeCall(gethui)
        if ok and hui then table.insert(candidates, hui) end
    end
    if type(get_hidden_gui) == "function" then
        local ok, hui = safeCall(get_hidden_gui)
        if ok and hui then table.insert(candidates, hui) end
    end
    local okCore, coreGui = safeCall(function() return game:GetService("CoreGui") end)
    if okCore and coreGui then table.insert(candidates, coreGui) end
    table.insert(candidates, LocalPlayer:FindFirstChildOfClass("PlayerGui"))

    for _, parent in ipairs(candidates) do
        if parent then
            local ok = pcall(function()
                local probe = Instance.new("Folder")
                probe.Name = "__QuiProbe"
                probe.Parent = parent
                probe:Destroy()
            end)
            if ok then return parent end
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

function RealInput.getVim()
    local ok, vim = safeCall(function() return game:GetService("VirtualInputManager") end)
    if ok and vim then return vim end
    return nil
end

-- Send real hardware key press via VirtualInputManager (works on PC executors & PC clients)
function RealInput.tapKey(keyCode, holdSec)
    local vim = RealInput.getVim()
    local dur = holdSec or 0.06
    if vim then
        local ok = pcall(function()
            vim:SendKeyEvent(true, keyCode, false, game)
            task.wait(dur)
            vim:SendKeyEvent(false, keyCode, false, game)
        end)
        if ok then return true end
    end
    return false
end

-- Send real screen tap/click at exact viewport coordinates (with GuiInset correction + Touch support for Delta/Mobile)
function RealInput.clickAt(x, y)
    local inset = Vector2.new(0, 0)
    pcall(function()
        local topbar = select(1, GuiService:GetGuiInset())
        if topbar then inset = topbar end
    end)
    local vx = x + inset.X
    local vy = y + inset.Y

    local vim = RealInput.getVim()
    if vim then
        -- Try Touch tap first on touch-only mobile environments, else mouse button event
        if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
            local okTouch = pcall(function()
                if type(vim.SendTouchEvent) == "function" then
                    vim:SendTouchEvent(1, 0, vx, vy, game)
                    task.wait(0.04)
                    vim:SendTouchEvent(1, 2, vx, vy, game)
                end
            end)
            if not okTouch then
                okTouch = pcall(function()
                    vim:SendTouchEvent(1, 0, vx, vy)
                    task.wait(0.04)
                    vim:SendTouchEvent(1, 2, vx, vy)
                end)
            end
            if okTouch then return true end
        end
        local okMouse = pcall(function()
            vim:SendMouseMoveEvent(vx, vy, game)
            vim:SendMouseButtonEvent(vx, vy, 0, true, game, 1)
            task.wait(0.04)
            vim:SendMouseButtonEvent(vx, vy, 0, false, game, 1)
        end)
        if okMouse then return true end
    end
    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return true end
    end
    return false
end

-- Click a GuiButton without double-toggling (firesignal -> getconnections -> GuiInset-corrected screen click)
function RealInput.clickGuiButton(btn, bypassCurrencyCheck)
    if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
    if not bypassCurrencyCheck then
        local txt = btn.Name .. " " .. (btn:IsA("TextButton") and btn.Text or "")
        for _, d in ipairs(btn:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                txt = txt .. " " .. (d.Text or "")
            end
        end
        if not RealInput.isInGameCurrencyText(txt) then
            return false
        end
    end

    if type(firesignal) == "function" then
        if btn.Activated then
            local ok = pcall(firesignal, btn.Activated)
            if ok then return true end
        end
        if btn.MouseButton1Click then
            local ok = pcall(firesignal, btn.MouseButton1Click)
            if ok then return true end
        end
    end

    if type(getconnections) == "function" then
        local fired = false
        for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click, btn.MouseButton1Down }) do
            if sig then
                local okC, conns = safeCall(getconnections, sig)
                if okC and type(conns) == "table" and #conns > 0 then
                    for _, c in ipairs(conns) do
                        if type(c.Function) == "function" then
                            local okF = pcall(c.Function)
                            if okF then fired = true end
                        elseif type(c.Fire) == "function" then
                            local okF = pcall(c.Fire, c)
                            if okF then fired = true end
                        end
                    end
                    if fired then return true end
                end
            end
        end
    end

    -- Fallback: real screen-coordinate click/tap (with GuiService topbar inset correction)
    local cam = Workspace.CurrentCamera
    if cam and btn.AbsoluteSize.X > 2 and btn.AbsoluteSize.Y > 2 then
        local center = btn.AbsolutePosition + (btn.AbsoluteSize * 0.5)
        local vp = cam.ViewportSize
        if center.X >= 0 and center.Y >= 0 and center.X <= vp.X and center.Y <= vp.Y + 60 then
            if RealInput.clickAt(center.X, center.Y) then
                return true
            end
        end
    end

    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return true end
    end
    return false
end

-- Strict in-game currency guard (NEVER Robux / GamePass / Top Up / Developer Product)
function RealInput.isInGameCurrencyText(text)
    local lower = tostring(text or ""):lower()
    if lower == "" then return true end
    if lower:find("robux", 1, true)
        or lower:find("r$", 1, true)
        or lower:find("gamepass", 1, true)
        or lower:find("game pass", 1, true)
        or lower:find("devproduct", 1, true)
        or lower:find("developer product", 1, true)
        or lower:find("top up", 1, true)
        or lower:find("topup", 1, true)
        or lower:find("starter pack", 1, true)
        or lower:find("buy cash", 1, true)
    then
        return false
    end
    return true
end

function RealInput.extractCashCost(text)
    local s = tostring(text or "")
    if not RealInput.isInGameCurrencyText(s) then return nil end
    local lower = s:lower()
    local kNum = lower:match("%$%s*([%d%.]+)%s*k") or lower:match("([%d%.]+)%s*k%s*coins?") or lower:match("([%d%.]+)%s*k%s*cash")
    if kNum then
        local v = tonumber(kNum)
        if v and v > 0 then return math.floor(v * 1000 + 0.5) end
    end
    local rawNum = s:match("%$%s*([%d,]+)") or s:match("([%d,]+)%s*[Cc]ash") or s:match("([%d,]+)%s*[Cc]oins?") or s:match("([%d,]+)%s*[Bb]ucks?")
    if rawNum then
        local cleaned = rawNum:gsub(",", "")
        local v = tonumber(cleaned)
        if v and v >= 0 then return math.floor(v) end
    end
    return nil
end

-- Smart single-fire ProximityPrompt activation (prevents double-toggling menus open & shut)
function RealInput.triggerPrompt(prompt, holdOverride)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then
        return false
    end

    -- 1. Executor fireproximityprompt (single clean invocation)
    if type(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then
            task.wait(0.08)
            return true
        end
    end

    -- 2. Native Roblox ProximityPrompt InputHoldBegin / InputHoldEnd
    local okNative = pcall(function()
        local origHold = prompt.HoldDuration
        local needHold = holdOverride or (origHold > 0 and (origHold + 0.08) or 0.05)
        if holdOverride then
            prompt.HoldDuration = 0
        end
        prompt:InputHoldBegin()
        task.wait(needHold)
        prompt:InputHoldEnd()
        if holdOverride then
            prompt.HoldDuration = origHold
        end
    end)
    if okNative then
        task.wait(0.08)
        return true
    end

    -- 3. Roblox on-screen Touch/ProximityPrompt button (critical on Delta / Mobile!)
    local promptContainer = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("ProximityPrompts")
    if promptContainer then
        for _, d in ipairs(promptContainer:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X >= 20 then
                if RealInput.clickGuiButton(d, true) then
                    task.wait(0.08)
                    return true
                end
            end
        end
    end

    -- 4. Hardware key fallback (E / T / F)
    local key = prompt.KeyboardKeyCode or Enum.KeyCode.E
    local dur = holdOverride or (prompt.HoldDuration > 0 and math.min(1.2, prompt.HoldDuration + 0.1) or 0.07)
    return RealInput.tapKey(key, dur)
end

function RealInput.triggerClickAndTouch(part)
    if not part or not part:IsA("BasePart") then return false end
    local did = false
    for _, d in ipairs(part:GetDescendants()) do
        if d:IsA("ClickDetector") then
            if type(fireclickdetector) == "function" then
                local ok = pcall(fireclickdetector, d)
                if ok then did = true end
            end
            pcall(function() d.MouseClick:FireServer(LocalPlayer) end)
            did = true
        elseif d:IsA("TouchTransmitter") and type(firetouchinterest) == "function" then
            local _, hrp = RealInput.getCharacter()
            if hrp then
                local ok = pcall(function()
                    firetouchinterest(hrp, part, 0)
                    task.wait(0.05)
                    firetouchinterest(hrp, part, 1)
                end)
                if ok then did = true end
            end
        end
    end
    return did
end

function RealInput.getCharacter()
    local char = LocalPlayer.Character
    if not char or not char.Parent then return nil, nil, nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return nil, nil, nil end
    return char, hrp, hum
end

--==============================================================================
-- 4. SMOOTH MICRO-FLIGHT ENGINE ("fly a little and arrive at the mixer")
--==============================================================================
local SmartFlight = {
    Active        = false,
    FlyNoclipConn = nil,
    BodyVel       = nil,
    BodyGyro      = nil,
}

local function alignLookAt(targetPos)
    local _, hrp = RealInput.getCharacter()
    if not (hrp and targetPos) then return end
    local flatDir = Vector3.new(targetPos.X - hrp.Position.X, 0, targetPos.Z - hrp.Position.Z)
    if flatDir.Magnitude > 0.05 then
        hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z))
        local cam = Workspace.CurrentCamera
        if cam then
            local camPos = hrp.Position + Vector3.new(0, 1.5, 0) - flatDir.Unit * 4.5
            cam.CFrame = CFrame.lookAt(camPos, targetPos)
        end
    end
end

function SmartFlight.cancel()
    SmartFlight.Active = false
    if SmartFlight.FlyNoclipConn then
        pcall(function() SmartFlight.FlyNoclipConn:Disconnect() end)
        SmartFlight.FlyNoclipConn = nil
    end
    if SmartFlight.BodyVel then pcall(function() SmartFlight.BodyVel:Destroy() end) SmartFlight.BodyVel = nil end
    if SmartFlight.BodyGyro then pcall(function() SmartFlight.BodyGyro:Destroy() end) SmartFlight.BodyGyro = nil end
end

-- Smooth short flight to arrive right in front of a target station/stall/item and face it cleanly
function SmartFlight.flyTo(targetCFrame, lookAtPos, stopDist, maxTime)
    local char, hrp, hum = RealInput.getCharacter()
    if not (char and hrp and hum and targetCFrame) then return false end

    stopDist = stopDist or 3.8
    maxTime = maxTime or 6.5

    local targetPos = targetCFrame.Position
    local startDist = (hrp.Position - targetPos).Magnitude

    -- Very short micro-hop (< 7 studs): glide directly into interaction spot and face target
    if startDist <= stopDist + 2.5 then
        alignLookAt(lookAtPos or targetPos)
        task.wait(0.12)
        return true
    end

    -- Clean up any prior flight controller
    SmartFlight.cancel()
    SmartFlight.Active = true

    -- Temporary glide noclip ONLY during auto-flight so walls/counters never snag arrival
    SmartFlight.FlyNoclipConn = RunService.Stepped:Connect(function()
        if not SmartFlight.Active then return end
        local c = LocalPlayer.Character
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide and not part:FindFirstAncestorWhichIsA("Accessory") then
                part.CanCollide = false
            end
        end
    end)

    local bv = Instance.new("BodyVelocity")
    bv.Name = "QuiAutoFlyVel"
    bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    bv.P = 25000
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.Name = "QuiAutoFlyGyro"
    bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    bg.P = 20000
    bg.D = 1200
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    SmartFlight.BodyVel = bv
    SmartFlight.BodyGyro = bg

    local startTime = os.clock()
    local cruiseY = math.max(hrp.Position.Y, targetPos.Y) + CONFIG.FLY_HOVER_HEIGHT

    while SmartFlight.Active and (os.clock() - startTime) < maxTime do
        local c, root, h = RealInput.getCharacter()
        if not (c and root and h) then break end

        local curPos = root.Position
        local toTargetFlat = Vector3.new(targetPos.X - curPos.X, 0, targetPos.Z - curPos.Z)
        local distFlat = toTargetFlat.Magnitude

        if distFlat <= stopDist and math.abs(curPos.Y - targetPos.Y) <= 5.5 then
            break
        end

        local vel
        if distFlat > 9 then
            local desiredY = cruiseY
            local dirFlat = toTargetFlat.Unit
            local yDelta = math.clamp((desiredY - curPos.Y) * 3.0, -18, 22)
            vel = (dirFlat * CONFIG.FLY_TRAVEL_SPEED) + Vector3.new(0, yDelta, 0)
            bg.CFrame = CFrame.lookAt(curPos, Vector3.new(targetPos.X, curPos.Y, targetPos.Z))
        else
            local stepDir = (targetPos - curPos)
            if stepDir.Magnitude > 0.1 then
                vel = stepDir.Unit * math.min(CONFIG.FLY_TRAVEL_SPEED * 0.65, math.max(10, stepDir.Magnitude * 4.5))
            else
                vel = Vector3.zero
            end
            bg.CFrame = CFrame.lookAt(curPos, lookAtPos or targetPos)
        end

        h.PlatformStand = false
        bv.Velocity = vel
        RunService.Heartbeat:Wait()
    end

    SmartFlight.cancel()

    local _, endRoot, endHum = RealInput.getCharacter()
    if endRoot and endHum then
        endRoot.AssemblyLinearVelocity = Vector3.zero
        endRoot.AssemblyAngularVelocity = Vector3.zero
        endHum.PlatformStand = false
        alignLookAt(lookAtPos or targetPos)
    end

    task.wait(0.14)
    return true
end

--==============================================================================
-- 5. LIVE GAME SCANNER, WORLD FINDER & STATE ENGINE
--==============================================================================
local GameBridge = {
    Remotes = {},
    LastRemoteScan = 0,
}

function GameBridge.scanRemotes(force)
    local now = os.clock()
    if not force and (now - GameBridge.LastRemoteScan) < 15 and next(GameBridge.Remotes) ~= nil then
        return GameBridge.Remotes
    end
    GameBridge.LastRemoteScan = now

    local buckets = {
        Buy = {}, Mix = {}, Cook = {}, CookStop = {}, Assemble = {},
        Display = {}, Upgrade = {}, Worker = {}, SetRecipe = {},
        Collect = {}, Expand = {}, Matcha = {}, Fruit = {},
    }
    local patterns = {
        CookStop  = { "stopbake", "bakewindow", "ovenstop", "gauge", "minigame", "bakehit", "perfectstop" },
        Assemble  = { "assemble", "assembly", "benchcraft", "assemblehit" },
        Mix       = { "addingredient", "putmixer", "mixbowl", "startmix", "mixer", "mixdough", "mix" },
        Cook      = { "startbake", "loadoven", "putoven", "selectpan", "ovenbake", "bake", "oven" },
        Buy       = { "buyingredient", "buystall", "marketbuy", "buyitem", "purchase", "buy" },
        Display   = { "displaycase", "stockdisplay", "putdisplay", "placetodisplay", "display" },
        SetRecipe = { "setrecipe", "selectrecipe", "workstationrecipe", "assignrecipe" },
        Worker    = { "promote", "upgradehelper", "assignhelper", "assignworker", "hirehelper", "mail", "helper" },
        Upgrade   = { "upgradestation", "upgrademachine", "upgradefurniture", "upgrade" },
        Collect   = { "collectcash", "register", "checkout", "tipjar", "collect" },
        Expand    = { "expandpatio", "expandbakery", "expandplot", "expand" },
        Matcha    = { "matcha", "teamill", "grind", "shadenet", "harvestleaf" },
        Fruit     = { "orchard", "pickfruit", "harvestfruit", "pear", "orange" },
    }

    local roots = { ReplicatedStorage }
    local wsR = Workspace:FindFirstChild("Remotes")
    if wsR then table.insert(roots, wsR) end

    for _, root in ipairs(roots) do
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                for bName, kws in pairs(patterns) do
                    if matchesAnyKeyword(d.Name, kws) then
                        table.insert(buckets[bName], d)
                    end
                end
            end
        end
    end
    GameBridge.Remotes = buckets
    return buckets
end

function GameBridge.fireRemote(remote, ...)
    if not remote then return false end
    local args = { ... }
    if remote:IsA("RemoteEvent") then
        return pcall(function() remote:FireServer(table.unpack(args)) end)
    elseif remote:IsA("RemoteFunction") then
        return pcall(function() return remote:InvokeServer(table.unpack(args)) end)
    end
    return false
end

function GameBridge.getBasePart(target)
    if not target then return nil end
    if target:IsA("BasePart") then return target end
    if target:IsA("ProximityPrompt") then
        if target.Parent and target.Parent:IsA("BasePart") then return target.Parent end
        if target.Parent and target.Parent:IsA("Attachment") and target.Parent.Parent then
            return target.Parent.Parent:IsA("BasePart") and target.Parent.Parent or target.Parent.Parent:FindFirstChildWhichIsA("BasePart", true)
        end
        return target:FindFirstAncestorWhichIsA("BasePart")
    end
    if target:IsA("Model") then
        return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
    end
    return target:FindFirstChildWhichIsA("BasePart", true)
end

-- Tap Build a Bakery's native top HUD gingham teleport button ("Market", "Bake", "Barn", "Temple", "Chair", "Fountain")
function GameBridge.clickNativeAreaTeleport(areaName)
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return false end
    local targetNorm = normalizeText(areaName)
    local guiParent = RealInput.getGuiParent()
    local qsGui = guiParent and guiParent:FindFirstChild("QuiScriptGui")
    local qsLogo = guiParent and guiParent:FindFirstChild("QuiScriptLogoGui")
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.Y > 0
            and (not qsGui or not d:IsDescendantOf(qsGui))
            and (not qsLogo or not d:IsDescendantOf(qsLogo))
        then
            local txt = d.Name
            if d:IsA("TextButton") then txt = txt .. " " .. d.Text end
            for _, sub in ipairs(d:GetDescendants()) do
                if sub:IsA("TextLabel") and sub.Visible then
                    txt = txt .. " " .. (sub.Text or "")
                end
            end
            if normalizeText(txt):find(targetNorm, 1, true) and #txt < 40 then
                if RealInput.clickGuiButton(d, true) then
                    task.wait(0.55)
                    return true
                end
            end
        end
    end
    return false
end

function GameBridge.getCash()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        for _, cname in ipairs({ "Cash", "Money", "Coins", "Bucks", "Balance", "Gold", "Currency", "Dollars" }) do
            local v = ls:FindFirstChild(cname)
            if v and (v:IsA("IntValue") or v:IsA("NumberValue") or v:IsA("StringValue")) then
                local n = tonumber(tostring(v.Value):gsub("[%$, ]", ""))
                if n then return n end
            end
        end
        for _, child in ipairs(ls:GetChildren()) do
            if child:IsA("IntValue") or child:IsA("NumberValue") then
                return child.Value
            end
        end
    end
    for _, attrName in ipairs({ "Cash", "Money", "Coins", "Bucks", "Balance", "Currency" }) do
        local v = LocalPlayer:GetAttribute(attrName)
        if type(v) == "number" then return v end
    end
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text and #d.Text < 24 then
                if d.Text:find("^%s*%$[%d,%.]+%s*[kKmM]?%s*$") then
                    local parsed = RealInput.extractCashCost(d.Text)
                    if parsed and parsed > 0 then return parsed end
                end
            end
        end
    end
    return 0
end

function GameBridge.getDiscoveredRecipes()
    local discovered = {}
    local count = tonumber(LocalPlayer:GetAttribute("RecipesDiscovered") or LocalPlayer:GetAttribute("DiscoveredRecipes") or LocalPlayer:GetAttribute("DiscoveryCount")) or 0
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("StringValue")) and d.Text then
                local norm = normalizeText(d.Text)
                if norm ~= "" and RECIPE_BY_KEY[norm] then
                    local pName = d.Parent and d.Parent.Name:lower() or ""
                    if not pName:find("lock") and not pName:find("unknown") and not pName:find("??") then
                        discovered[norm] = true
                    end
                end
            end
        end
    end
    local mapCount = 0
    for _ in pairs(discovered) do mapCount = mapCount + 1 end
    return discovered, math.max(count, mapCount)
end

-- Read hotbar & backpack items (Build a Bakery stores ingredients, doughs, and baked trays in slots 1-8!)
function GameBridge.getInventoryItems()
    local counts = {}
    local tools = {}

    local function addItem(itemName, amt, toolObj, hotbarBtn)
        local key = normalizeText(itemName)
        if key ~= "" then
            counts[key] = (counts[key] or 0) + (amt or 1)
        end
        if toolObj or hotbarBtn then
            table.insert(tools, { Name = itemName, Key = key, Amount = amt or 1, Tool = toolObj, HotbarBtn = hotbarBtn })
        end
    end

    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local amt = tonumber(t:GetAttribute("Amount") or t:GetAttribute("Count") or t:GetAttribute("Quantity")) or 1
                addItem(t.Name, amt, t, nil)
                local alias = t:GetAttribute("ItemName") or t:GetAttribute("Ingredient")
                if alias then addItem(alias, amt, t, nil) end
            end
        end
    end

    local char = LocalPlayer.Character
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") then
                local amt = tonumber(t:GetAttribute("Amount") or t:GetAttribute("Count") or t:GetAttribute("Quantity")) or 1
                addItem(t.Name, amt, t, nil)
            end
        end
    end

    -- Scan Build a Bakery's bottom HUD Hotbar (slots 1-8) so direct-adding ingredients works even for non-Tool inventories!
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
                for _, d in ipairs(gui:GetDescendants()) do
                    if d:IsA("Frame") and d.Visible and d.AbsolutePosition.Y > 300 then
                        local dn = d.Name:lower()
                        if dn:find("slot") or dn:find("hotbar") or dn:find("item") or dn:find("inv") or d:GetAttribute("ItemName") or d:GetAttribute("Ingredient") then
                            local itemName = d:GetAttribute("ItemName") or d:GetAttribute("Ingredient")
                            local qty = tonumber(d:GetAttribute("Count") or d:GetAttribute("Amount") or d:GetAttribute("Quantity")) or 0
                            local clickTarget = d:IsA("GuiButton") and d or d:FindFirstChildWhichIsA("GuiButton", true)
                            if not itemName then
                                for _, lbl in ipairs(d:GetDescendants()) do
                                    if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text then
                                        local lt = lbl.Text
                                        local qMatch = lt:match("[xX]%s*(%d+)") or lt:match("^(%d+)%s*$")
                                        if qMatch and qty == 0 then
                                            qty = tonumber(qMatch) or 0
                                        else
                                            local lNorm = normalizeText(lt)
                                            if INGREDIENT_INFO[lt] or lNorm:find("dough") or lNorm:find("batter") or lNorm:find("custard") or lNorm:find("peaks") or RECIPE_BY_KEY[lNorm] then
                                                itemName = lt
                                            end
                                        end
                                    end
                                end
                            end
                            if itemName and clickTarget then
                                local effectiveAmt = math.max(1, qty)
                                counts[normalizeText(itemName)] = math.max(counts[normalizeText(itemName)] or 0, effectiveAmt)
                                table.insert(tools, { Name = itemName, Key = normalizeText(itemName), Amount = effectiveAmt, Tool = nil, HotbarBtn = clickTarget })
                            end
                        end
                    end
                end
            end
        end
    end

    return counts, tools
end

-- Equip an ingredient/dough/pastry into hand (via Backpack Tool OR Hotbar click OR number key 1-8)
function GameBridge.equipInventoryItem(itemNameOrKey)
    local key = normalizeText(itemNameOrKey)
    local _, tools = GameBridge.getInventoryItems()
    local _, _, hum = RealInput.getCharacter()

    for _, entry in ipairs(tools) do
        if entry.Key == key or entry.Key:find(key, 1, true) or key:find(entry.Key, 1, true) then
            if entry.Tool and hum then
                pcall(function() hum:EquipTool(entry.Tool) end)
                task.wait(0.14)
                return true
            elseif entry.HotbarBtn then
                RealInput.clickGuiButton(entry.HotbarBtn, true)
                task.wait(0.14)
                return true
            end
        end
    end
    return false
end

function GameBridge.getOwnPlot()
    local candidates = {}
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") or child:IsA("Folder") then
            local n = child.Name:lower()
            if n:find("plot") or n:find("bakery") or n:find("shop") or n:find("tycoon") or n:find("build") then
                table.insert(candidates, child)
            end
            local subHolder = child:FindFirstChild("Plots") or child:FindFirstChild("Bakeries")
            if subHolder then
                for _, sub in ipairs(subHolder:GetChildren()) do
                    table.insert(candidates, sub)
                end
            end
        end
    end

    local pName = LocalPlayer.Name:lower()
    local pDisp = LocalPlayer.DisplayName:lower()
    local pId   = tostring(LocalPlayer.UserId)

    for _, plot in ipairs(candidates) do
        local ownerAttr = plot:GetAttribute("Owner") or plot:GetAttribute("OwnerName") or plot:GetAttribute("OwnerUserId") or plot:GetAttribute("Player")
        if ownerAttr and (tostring(ownerAttr):lower() == pName or tostring(ownerAttr):lower() == pDisp or tostring(ownerAttr) == pId) then
            return plot
        end
        for _, v in ipairs(plot:GetDescendants()) do
            if (v:IsA("ObjectValue") and v.Value == LocalPlayer) then
                return plot
            elseif (v:IsA("StringValue") or v:IsA("IntValue")) and (v.Name:lower():find("owner") or v.Name:lower():find("player")) then
                if tostring(v.Value):lower() == pName or tostring(v.Value) == pId then
                    return plot
                end
            elseif v:IsA("TextLabel") and v.Text then
                local tl = v.Text:lower()
                if (tl:find(pName, 1, true) or tl:find(pDisp, 1, true)) and #tl < 40 then
                    return plot
                end
            end
        end
    end
    return candidates[1]
end

-- Find ALL interactive prompts & objects matching keywords inside a root
function GameBridge.findAllTargets(keywords, searchRoot)
    local root = searchRoot or Workspace
    local results = {}
    local seen = {}

    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ProximityPrompt") then
            local full = (desc.Name or "") .. " " .. (desc.ActionText or "") .. " " .. (desc.ObjectText or "")
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
            end
            if matchesAnyKeyword(full, keywords) then
                local part = GameBridge.getBasePart(desc)
                if part and not seen[part] then
                    seen[part] = true
                    table.insert(results, { Part = part, Prompt = desc, Text = full })
                end
            end
        end
    end

    if #results == 0 then
        for _, desc in ipairs(root:GetDescendants()) do
            if (desc:IsA("Model") or desc:IsA("BasePart")) and not Players:GetPlayerFromCharacter(desc) then
                if matchesAnyKeyword(desc.Name, keywords) then
                    local part = GameBridge.getBasePart(desc)
                    if part and not seen[part] then
                        seen[part] = true
                        local pr = desc:FindFirstChildWhichIsA("ProximityPrompt", true)
                        table.insert(results, { Part = part, Prompt = pr, Text = desc.Name })
                    end
                end
            end
        end
    end

    return results
end

function GameBridge.findNearestTarget(keywords, searchRoot, requireEnabledPrompt)
    local list = GameBridge.findAllTargets(keywords, searchRoot)
    local _, hrp = RealInput.getCharacter()
    local myPos = hrp and hrp.Position or Vector3.zero
    local best = nil
    local bestDist = math.huge

    for _, item in ipairs(list) do
        if not requireEnabledPrompt or (item.Prompt and item.Prompt.Enabled) then
            local d = (item.Part.Position - myPos).Magnitude
            if d < bestDist then
                bestDist = d
                best = item
            end
        end
    end
    return best
end

-- Live diagnostic dump so any game patch can be diagnosed cleanly in seconds
function GameBridge.runLiveScan()
    local ownPlot = GameBridge.getOwnPlot()
    local lines = {
        "=== QuiScript v2 Live Game Scan ===",
        string.format("PlaceId: %d | GameId: %d", game.PlaceId, game.GameId),
        string.format("Cash: $%d | Plot: %s", GameBridge.getCash(), ownPlot and ownPlot:GetFullName() or "nil"),
    }
    local _, discCount = GameBridge.getDiscoveredRecipes()
    table.insert(lines, "Discoveries: " .. tostring(discCount))

    local counts = GameBridge.getInventoryItems()
    local invParts = {}
    for k, v in pairs(counts) do table.insert(invParts, k .. "x" .. tostring(v)) end
    table.insert(lines, "Inventory: " .. table.concat(invParts, ", "))

    local scanRoot = ownPlot or Workspace
    local promptCount = 0
    for _, d in ipairs(scanRoot:GetDescendants()) do
        if d:IsA("ProximityPrompt") and promptCount < 60 then
            promptCount = promptCount + 1
            table.insert(lines, string.format(
                "PROMPT [%s] Obj='%s' Act='%s' Key=%s Enabled=%s Pos=%s",
                d:GetFullName(), tostring(d.ObjectText), tostring(d.ActionText),
                tostring(d.KeyboardKeyCode), tostring(d.Enabled),
                tostring(GameBridge.getBasePart(d) and GameBridge.getBasePart(d).Position or "?")
            ))
        end
    end

    local uiButtons = 0
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
                table.insert(lines, "ActiveGUI: " .. gui.Name)
                for _, b in ipairs(gui:GetDescendants()) do
                    if b:IsA("TextButton") and b.Visible and b.Text ~= "" and uiButtons < 40 then
                        uiButtons = uiButtons + 1
                        table.insert(lines, "  BTN: " .. b:GetFullName() .. " => '" .. b.Text .. "'")
                    end
                end
            end
        end
    end

    local dump = table.concat(lines, "\n")
    if type(writefile) == "function" then
        safeCall(writefile, CONFIG.SCAN_DUMP_FILE, dump)
        notify(CONFIG.SCRIPT_NAME, "Live scan saved to " .. CONFIG.SCAN_DUMP_FILE .. " (" .. tostring(promptCount) .. " prompts)", 3)
    else
        notify(CONFIG.SCRIPT_NAME, "Scan found " .. tostring(promptCount) .. " prompts, " .. tostring(uiButtons) .. " buttons.", 3)
    end
    return dump
end

--==============================================================================
-- 6. SHARED STATE & PREFERENCES
--==============================================================================
local State = {
    -- Main Tab
    AutoPlayAll        = false,
    AutoUnlockRecipes  = false,
    AutoCookGlistening = false,
    AutoMix            = false,
    AutoAssembly       = false,
    AutoDisplayCase    = false,
    AutoBuyMarket      = false,
    AutoCollectFruits  = false,
    AutoMatchaJob      = false,
    AutoAssignWorkers  = false,
    AutoSwitchRecipe   = false,
    AutoUpgradeWorkers = false,
    AutoUpgradeItems   = false,
    AutoHoldMoney      = false,
    HoldMoneyMode      = "Reserve5k",
    HoldMoneyTarget    = CONFIG.HOLD_MONEY_TARGET,
    AutoExpand         = false,

    -- Player Tab
    SpeedEnabled       = false,
    WalkSpeed          = 16,
    JumpEnabled        = false,
    JumpPower          = 50,
    InfiniteJump       = false,
    FlyEnabled         = false,
    FlySpeed           = 55,
    NoClipEnabled      = false,
    MiniGuiMode        = false,

    -- Cooldowns & Status
    StatusText         = "Ready",
    LastCollectTime    = 0,
    LastUpgradeTime    = 0,
    LastExpandTime     = 0,
    LastMarketTime     = 0,
    LastFruitTime      = 0,
    LastMatchaTime     = 0,
    LastWorkerTime     = 0,
    LastAssignTime     = 0,
    LastSwitchTime     = 0,
}

local function loadPrefs()
    if type(readfile) == "function" and type(isfile) == "function" then
        local okE, exists = safeCall(isfile, CONFIG.CONFIG_SAVE_FILE)
        if okE and exists then
            local okR, raw = safeCall(readfile, CONFIG.CONFIG_SAVE_FILE)
            if okR and type(raw) == "string" and #raw > 0 then
                local okD, dec = safeCall(HttpService.JSONDecode, HttpService, raw)
                if okD and type(dec) == "table" then return dec end
            end
        end
    end
    return nil
end

local saved = loadPrefs()
if type(saved) == "table" then
    if type(saved.WalkSpeed) == "number" then State.WalkSpeed = math.clamp(saved.WalkSpeed, 16, 300) end
    if type(saved.JumpPower) == "number" then State.JumpPower = math.clamp(saved.JumpPower, 50, 400) end
    if type(saved.FlySpeed) == "number" then State.FlySpeed = math.clamp(saved.FlySpeed, 15, 250) end
    if type(saved.HoldMoneyTarget) == "number" then State.HoldMoneyTarget = math.max(0, saved.HoldMoneyTarget) end
    if type(saved.HoldMoneyMode) == "string" then State.HoldMoneyMode = saved.HoldMoneyMode end
end

local function persistSettings()
    if type(writefile) == "function" then
        safeCall(writefile, CONFIG.CONFIG_SAVE_FILE, HttpService:JSONEncode({
            WalkSpeed       = State.WalkSpeed,
            JumpPower       = State.JumpPower,
            FlySpeed        = State.FlySpeed,
            HoldMoneyTarget = State.HoldMoneyTarget,
            HoldMoneyMode   = State.HoldMoneyMode,
        }))
    end
end

function State.isFeatureOn(key)
    if key == "AutoPlayAll" then return State.AutoPlayAll end
    return State[key] == true or State.AutoPlayAll == true
end

function State.canSpendCash(cost)
    local cash = GameBridge.getCash()
    cost = tonumber(cost) or 0
    if cost < 0 then return false end
    if State.AutoHoldMoney then
        if State.HoldMoneyMode == "HoldAt5k" then
            if cash >= State.HoldMoneyTarget then return false end
            return (cash - cost) >= 0
        elseif State.HoldMoneyMode == "Reserve5k" then
            return (cash - cost) >= State.HoldMoneyTarget
        end
    end
    return (cash - cost) >= 0
end

--==============================================================================
-- 7. PLAYER MECHANICS (SPEED, JUMP, INF JUMP, FLY, NOCLIP, TOOLS, FLING)
--==============================================================================
local PlayerEngine = {
    BodyVel      = nil,
    BodyGyro     = nil,
    NoclipToolOn = false,
    FlyUpHeld    = false,
    FlyDownHeld  = false,
    FlingActive  = false,
}

local function applyWalkAndJump()
    local _, _, hum = RealInput.getCharacter()
    if not hum then return end
    if State.SpeedEnabled then hum.WalkSpeed = State.WalkSpeed end
    if State.JumpEnabled then
        if hum.UseJumpPower then hum.JumpPower = State.JumpPower
        else hum.JumpHeight = math.clamp(State.JumpPower * 0.14, 7.2, 60) end
    end
end

local function stopManualFly()
    if PlayerEngine.BodyVel then pcall(function() PlayerEngine.BodyVel:Destroy() end) PlayerEngine.BodyVel = nil end
    if PlayerEngine.BodyGyro then pcall(function() PlayerEngine.BodyGyro:Destroy() end) PlayerEngine.BodyGyro = nil end
end

local function updateManualFly()
    local _, hrp, hum = RealInput.getCharacter()
    if not (State.FlyEnabled and hrp and hum) or SmartFlight.Active then
        stopManualFly()
        return
    end

    if not PlayerEngine.BodyVel or PlayerEngine.BodyVel.Parent ~= hrp then
        stopManualFly()
        local bv = Instance.new("BodyVelocity")
        bv.Name = "QuiManualFlyVel"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.P = 12500
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
        PlayerEngine.BodyVel = bv

        local bg = Instance.new("BodyGyro")
        bg.Name = "QuiManualFlyGyro"
        bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        bg.P = 12500
        bg.D = 1000
        bg.CFrame = hrp.CFrame
        bg.Parent = hrp
        PlayerEngine.BodyGyro = bg
    end

    local cam = Workspace.CurrentCamera
    if not cam then return end

    local moveDir = hum.MoveDirection
    local camLook = cam.CFrame.LookVector
    local camRight = cam.CFrame.RightVector
    local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
    flatLook = flatLook.Magnitude > 0.001 and flatLook.Unit or Vector3.new(0, 0, -1)
    local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
    flatRight = flatRight.Magnitude > 0.001 and flatRight.Unit or Vector3.new(1, 0, 0)

    local flyVec = (camLook * moveDir:Dot(flatLook)) + (camRight * moveDir:Dot(flatRight))
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) or PlayerEngine.FlyUpHeld then
        flyVec = flyVec + Vector3.new(0, 1, 0)
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.Q) or PlayerEngine.FlyDownHeld then
        flyVec = flyVec - Vector3.new(0, 1, 0)
    end

    PlayerEngine.BodyVel.Velocity = (flyVec.Magnitude > 0.01) and (flyVec.Unit * State.FlySpeed) or Vector3.zero
    PlayerEngine.BodyGyro.CFrame = cam.CFrame
end

local function applyNoClip()
    local char = LocalPlayer.Character
    if not char then return end
    if State.NoClipEnabled or PlayerEngine.NoclipToolOn or SmartFlight.Active then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide and not part:FindFirstAncestorWhichIsA("Accessory") then
                part.CanCollide = false
            end
        end
    end
end

trackConn(UserInputService.JumpRequest:Connect(function()
    if not State.InfiniteJump then return end
    local _, _, hum = RealInput.getCharacter()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

function PlayerEngine.goToPlayer(targetPlayer)
    if not targetPlayer or targetPlayer == LocalPlayer then return false end
    local tChar = targetPlayer.Character
    if not tChar then
        notify(CONFIG.SCRIPT_NAME, targetPlayer.Name .. " has no active character.")
        return false
    end
    local tRoot = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChildWhichIsA("BasePart")
    if not tRoot then return false end
    State.StatusText = "Flying -> " .. targetPlayer.Name
    SmartFlight.flyTo(tRoot.CFrame * CFrame.new(0, 0, 3.2), tRoot.Position, 3.5, 6.0)
    State.StatusText = "Arrived: " .. targetPlayer.Name
    return true
end

function PlayerEngine.giveClickTPTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local sg = LocalPlayer:FindFirstChildOfClass("StarterGear")
    if not bp then return end
    if bp:FindFirstChild("Click TP") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Click TP")) then
        notify(CONFIG.SCRIPT_NAME, "Click TP Tool already in Backpack.", 1.6)
        return
    end
    local function build()
        local tool = Instance.new("Tool")
        tool.Name = "Click TP"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Click anywhere to teleport"
        local h = Instance.new("Part")
        h.Name = "Handle"
        h.Size = Vector3.new(0.6, 0.6, 0.6)
        h.Transparency = 0.4
        h.BrickColor = BrickColor.new("Bright blue")
        h.CanCollide = false
        h.Parent = tool
        trackConn(tool.Activated:Connect(function()
            local okR, ray = safeCall(function()
                local loc = UserInputService:GetMouseLocation()
                return Workspace.CurrentCamera:ScreenPointToRay(loc.X, loc.Y)
            end)
            local targetPos = nil
            if okR and ray then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                if LocalPlayer.Character then params.FilterDescendantsInstances = { LocalPlayer.Character } end
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 2500, params)
                if hit then targetPos = hit.Position + Vector3.new(0, 3.2, 0) end
            end
            if not targetPos then
                local m = LocalPlayer:GetMouse()
                if m and m.Hit then targetPos = m.Hit.Position + Vector3.new(0, 3.2, 0) end
            end
            local _, hrp = RealInput.getCharacter()
            if targetPos and hrp then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(targetPos)
            end
        end))
        return tool
    end
    if sg then
        local old = sg:FindFirstChild("Click TP")
        if old then old:Destroy() end
        build().Parent = sg
    end
    build().Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added Click TP Tool!", 2)
end

function PlayerEngine.giveNoClipTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local sg = LocalPlayer:FindFirstChildOfClass("StarterGear")
    if not bp then return end
    if bp:FindFirstChild("NoClip Tool") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("NoClip Tool")) then
        notify(CONFIG.SCRIPT_NAME, "NoClip Tool already in Backpack.", 1.6)
        return
    end
    local function build()
        local tool = Instance.new("Tool")
        tool.Name = "NoClip Tool"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Equip/Activate to toggle NoClip"
        local h = Instance.new("Part")
        h.Name = "Handle"
        h.Size = Vector3.new(0.6, 0.6, 0.6)
        h.Transparency = 0.4
        h.BrickColor = BrickColor.new("Lime green")
        h.CanCollide = false
        h.Parent = tool

        local function setToolClip(on)
            PlayerEngine.NoclipToolOn = on
            if not on and not State.NoClipEnabled and not SmartFlight.Active then
                local char = LocalPlayer.Character
                if char then
                    for _, p in ipairs(char:GetDescendants()) do
                        if p:IsA("BasePart") and not p:FindFirstAncestorWhichIsA("Accessory") then
                            p.CanCollide = true
                        end
                    end
                end
            end
        end
        trackConn(tool.Equipped:Connect(function() setToolClip(true) State.StatusText = "NoClip Tool: ON" end))
        trackConn(tool.Unequipped:Connect(function() setToolClip(false) State.StatusText = "NoClip Tool: OFF" end))
        trackConn(tool.Activated:Connect(function()
            setToolClip(not PlayerEngine.NoclipToolOn)
            State.StatusText = PlayerEngine.NoclipToolOn and "NoClip Tool: ON" or "NoClip Tool: OFF"
        end))
        return tool
    end
    if sg then
        local old = sg:FindFirstChild("NoClip Tool")
        if old then old:Destroy() end
        build().Parent = sg
    end
    build().Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added NoClip Tool!", 2)
end

function PlayerEngine.performTPFling(targetPlayer)
    if PlayerEngine.FlingActive then return false end
    local char, hrp, hum = RealInput.getCharacter()
    if not (char and hrp and hum) then return false end

    local targetChar = nil
    if targetPlayer and targetPlayer ~= LocalPlayer and targetPlayer.Character then
        targetChar = targetPlayer.Character
    else
        local bestDist = math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
                local tHum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if tRoot and tHum and tHum.Health > 0 then
                    local d = (tRoot.Position - hrp.Position).Magnitude
                    if d < bestDist then bestDist = d targetChar = plr.Character end
                end
            end
        end
    end
    if not targetChar then notify(CONFIG.SCRIPT_NAME, "No nearby player to TP Fling.", 1.8) return false end
    local tRoot = targetChar:FindFirstChild("HumanoidRootPart")
    if not tRoot then return false end

    PlayerEngine.FlingActive = true
    local originCF = hrp.CFrame
    local oldSpeed = hum.WalkSpeed
    State.StatusText = "TP Flinging..."

    task.spawn(function()
        local spin, hold, hbConn = nil, nil, nil
        pcall(function()
            hum.PlatformStand = true
            hum.WalkSpeed = 0
            spin = Instance.new("BodyAngularVelocity")
            spin.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
            spin.AngularVelocity = Vector3.new(0, 45000, 0)
            spin.P = 1e5
            spin.Parent = hrp

            hold = Instance.new("BodyVelocity")
            hold.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            hold.P = 1e5
            hold.Velocity = Vector3.zero
            hold.Parent = hrp

            local t0 = os.clock()
            hbConn = RunService.Heartbeat:Connect(function()
                if (os.clock() - t0) > 0.95 then return end
                local _, r = RealInput.getCharacter()
                if r and tRoot and tRoot.Parent then
                    local osc = math.sin((os.clock() - t0) * 55) * 1.4
                    r.CFrame = tRoot.CFrame * CFrame.new(osc, 0, 0)
                    r.AssemblyLinearVelocity = Vector3.new(9000, 4500, 9000)
                    r.AssemblyAngularVelocity = Vector3.new(0, 45000, 0)
                end
            end)
            task.wait(0.95)
        end)
        if hbConn then pcall(function() hbConn:Disconnect() end) end
        if spin then pcall(function() spin:Destroy() end) end
        if hold then pcall(function() hold:Destroy() end) end
        local _, r, h = RealInput.getCharacter()
        if r then
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            r.CFrame = originCF
        end
        if h then
            h.PlatformStand = false
            h.Sit = false
            h.WalkSpeed = oldSpeed
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        PlayerEngine.FlingActive = false
        State.StatusText = "TP Fling Done"
    end)
    return true
end

function PlayerEngine.giveTPFlingTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local sg = LocalPlayer:FindFirstChildOfClass("StarterGear")
    if not bp then return end
    if bp:FindFirstChild("TP Fling") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("TP Fling")) then
        notify(CONFIG.SCRIPT_NAME, "TP Fling Tool already in Backpack.", 1.6)
        return
    end
    local function build()
        local tool = Instance.new("Tool")
        tool.Name = "TP Fling"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Click a player or activate near one to TP Fling"
        local h = Instance.new("Part")
        h.Name = "Handle"
        h.Size = Vector3.new(0.6, 0.6, 0.6)
        h.Transparency = 0.35
        h.BrickColor = BrickColor.new("Really red")
        h.CanCollide = false
        h.Parent = tool
        trackConn(tool.Activated:Connect(function()
            local clickedPlr = nil
            local okR, ray = safeCall(function()
                local loc = UserInputService:GetMouseLocation()
                return Workspace.CurrentCamera:ScreenPointToRay(loc.X, loc.Y)
            end)
            if okR and ray then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                if LocalPlayer.Character then params.FilterDescendantsInstances = { LocalPlayer.Character } end
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
                if hit and hit.Instance then
                    local m = hit.Instance:FindFirstAncestorOfClass("Model")
                    if m then clickedPlr = Players:GetPlayerFromCharacter(m) end
                end
            end
            PlayerEngine.performTPFling(clickedPlr)
        end))
        return tool
    end
    if sg then
        local old = sg:FindFirstChild("TP Fling")
        if old then old:Destroy() end
        build().Parent = sg
    end
    build().Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added TP Fling Tool!", 2)
end

--==============================================================================
-- 8. REAL FUNCTIONAL AUTOMATION ENGINES (MIX, COOK, BUY, ASSEMBLE, DISPLAY, ETC.)
--==============================================================================
local AutoEngine = {}

-- 8.1 Live Oven Timing Gauge (Green STOP button -> Perfect / Glistening) & Assembly Ring Hook
local mgTrack = { LastPos = nil, LastTime = 0, LastTrigger = 0 }

local function checkCookingMinigames()
    if not (State:isFeatureOn("AutoCookGlistening") or State:isFeatureOn("AutoAssembly")) then return end
    local now = os.clock()
    if (now - mgTrack.LastTrigger) < 0.16 then return end

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return end

    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
            local gn = gui.Name:lower()
            -- Check for green STOP button (Build a Bakery's real oven timing gauge button)
            local stopBtn = nil
            local indicator = nil
            local targetZone = nil
            local barTrack = nil

            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("GuiObject") and d.Visible then
                    local dn = d.Name:lower()
                    local txt = (d:IsA("TextButton") or d:IsA("TextLabel")) and (d.Text or ""):lower() or ""
                    if d:IsA("TextButton") and (txt == "stop" or txt:find("stop!", 1, true) or dn == "stop" or dn == "stopbutton") then
                        stopBtn = d
                    elseif dn:find("needle") or dn:find("pointer") or dn:find("marker") or dn:find("cursor") or dn:find("slider") or dn:find("arrow") or dn:find("dial") or dn:find("hand") or dn:find("indicator") then
                        if d.AbsoluteSize.X > 0 and d.AbsoluteSize.X <= 90 then
                            indicator = d
                        end
                    elseif dn:find("glistening") or dn:find("perfect") or dn:find("sweet") or dn:find("green") or dn:find("target") or dn:find("good") or dn:find("hitzone") or dn:find("best") then
                        if d.AbsoluteSize.X >= 8 then
                            targetZone = d
                        end
                    elseif dn:find("track") or dn:find("bar") or dn:find("meter") or dn:find("gauge") or dn:find("bg") then
                        if d.AbsoluteSize.X >= 90 and d.AbsoluteSize.Y <= 90 then
                            barTrack = d
                        end
                    end
                end
            end

            local isMinigameOpen = stopBtn ~= nil or gn:find("bake") or gn:find("cook") or gn:find("oven") or gn:find("minigame") or gn:find("timing") or gn:find("gauge") or gn:find("assembl")
            if isMinigameOpen and indicator and targetZone then
                local indX = indicator.AbsolutePosition.X + (indicator.AbsoluteSize.X * 0.5)
                local tzL  = targetZone.AbsolutePosition.X
                local tzR  = tzL + targetZone.AbsoluteSize.X
                local tzC  = (tzL + tzR) * 0.5
                local tol  = math.max(3, targetZone.AbsoluteSize.X * 0.36)

                local dt = now - mgTrack.LastTime
                local velX = 0
                if mgTrack.LastPos and dt > 0.001 and dt < 0.15 and math.abs(indX - mgTrack.LastPos) < 140 then
                    velX = (indX - mgTrack.LastPos) / dt
                end
                mgTrack.LastPos = indX
                mgTrack.LastTime = now

                local predX = indX + (velX * 0.032)
                local hitNow = (indX >= (tzC - tol) and indX <= (tzC + tol))
                    or (predX >= (tzC - tol * 0.7) and predX <= (tzC + tol * 0.7))

                if hitNow and (tzR - indX) > 2 then
                    mgTrack.LastTrigger = now
                    local remotes = GameBridge.scanRemotes(false)
                    for _, r in ipairs(remotes.CookStop) do
                        GameBridge.fireRemote(r, true, 1, "Perfect", "Glistening")
                    end
                    if State:isFeatureOn("AutoAssembly") and gn:find("assembl") then
                        for _, r in ipairs(remotes.Assemble) do
                            GameBridge.fireRemote(r, "Perfect", true, 1)
                        end
                    end
                    if stopBtn then
                        RealInput.clickGuiButton(stopBtn, true)
                    else
                        RealInput.clickAt(tzC, targetZone.AbsolutePosition.Y + targetZone.AbsoluteSize.Y * 0.5)
                    end
                    return
                end
            elseif isMinigameOpen and stopBtn and indicator and barTrack and not targetZone then
                -- Fallback: Build a Bakery's meter slides right to red, then rebounds into green near ~72%-85%
                local rel = (indicator.AbsolutePosition.X - barTrack.AbsolutePosition.X) / math.max(1, barTrack.AbsoluteSize.X)
                if rel >= 0.72 and rel <= 0.85 then
                    mgTrack.LastTrigger = now
                    RealInput.clickGuiButton(stopBtn, true)
                    return
                end
            end

            -- Assembly Bench shrinking circle ring auto-tap
            if State:isFeatureOn("AutoAssembly") and (gn:find("assembl") or gn:find("minigame")) then
                for _, d in ipairs(gui:GetDescendants()) do
                    if d:IsA("GuiObject") and d.Visible and (d.Name:lower():find("ring") or d.Name:lower():find("circle") or d.Name:lower():find("target")) then
                        local sz = d.AbsoluteSize.X
                        if sz >= 14 and sz <= 110 then
                            mgTrack.LastTrigger = now
                            RealInput.clickAt(d.AbsolutePosition.X + sz * 0.5, d.AbsolutePosition.Y + d.AbsoluteSize.Y * 0.5)
                            return
                        end
                    end
                end
            end
        end
    end
end

trackConn(RunService.RenderStepped:Connect(checkCookingMinigames))

-- Helper: find active open GUI matching keywords (excluding QuiScript itself)
local function findOpenGui(keywords)
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
            if matchesAnyKeyword(gui.Name, keywords) then
                return gui
            end
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("Frame") and d.Visible and d.AbsoluteSize.X > 140 and matchesAnyKeyword(d.Name, keywords) then
                    return d
                end
            end
        end
    end
    return nil
end

-- Helper: find a button inside a GUI by text/name/color match
local function clickButtonInGui(gui, nameKeywords, textKeywords, preferGreen, requireInGameCash)
    if not gui then return false end
    local best = nil
    local bestScore = -1

    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X >= 14 and d.AbsoluteSize.Y >= 12 then
            local txt = d.Name .. " " .. (d:IsA("TextButton") and d.Text or "")
            for _, sub in ipairs(d:GetDescendants()) do
                if sub:IsA("TextLabel") and sub.Visible then
                    txt = txt .. " " .. (sub.Text or "")
                end
            end
            local tl = txt:lower()
            local isBlocked = false
            if requireInGameCash and not RealInput.isInGameCurrencyText(txt) then isBlocked = true end
            if tl:find("robux", 1, true) or tl:find("r$", 1, true) or tl:find("top up", 1, true) or tl:find("close", 1, true) or tl == "x" then
                isBlocked = true
            end

            if not isBlocked then
                local score = 0
                if matchesAnyKeyword(txt, nameKeywords or {}) then score = score + 10 end
                if matchesAnyKeyword(txt, textKeywords or {}) then score = score + 20 end
                if preferGreen and (d.BackgroundColor3.G > 0.55 and d.BackgroundColor3.R < 0.45) then
                    score = score + 15
                end
                if score > bestScore then
                    bestScore = score
                    best = d
                end
            end
        end
    end

    if best and bestScore > 0 then
        RealInput.clickGuiButton(best, not requireInGameCash)
        return true
    end
    return false
end

-- Helper: close any stray station menu cleanly
local function closeOpenStationMenus()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
            local gn = gui.Name:lower()
            if gn:find("mixer") or gn:find("oven") or gn:find("upgrade") or gn:find("workstation") or gn:find("assembl") or gn:find("mail") then
                for _, b in ipairs(gui:GetDescendants()) do
                    if b:IsA("TextButton") and b.Visible then
                        local bt = (b.Name .. " " .. b.Text):lower()
                        if bt == "x" or bt == "close" or bt:find("closebutton") then
                            RealInput.clickGuiButton(b, true)
                            task.wait(0.1)
                            return
                        end
                    end
                end
            end
        end
    end
end

-- Helper: open a station cleanly by flying right in front of it, facing it, and pressing E / firing its Interact prompt
local function arriveAndOpenStation(targetEntry, flyAreaHint, actionKeywords)
    if not targetEntry or not targetEntry.Part then return false, nil end
    local part = targetEntry.Part
    local lookTarget = part.Position

    -- Compute clean standing spot 3.5 studs in front of the station's front face
    local standCF = part.CFrame * CFrame.new(0, 0, -3.5)
    local _, hrp = RealInput.getCharacter()
    if hrp then
        local toMe = Vector3.new(hrp.Position.X - part.Position.X, 0, hrp.Position.Z - part.Position.Z)
        if toMe.Magnitude > 0.2 then
            standCF = CFrame.new(part.Position + (toMe.Unit * 3.6) + Vector3.new(0, 1.5, 0))
        end
    end

    State.StatusText = "Flying -> " .. part.Name
    SmartFlight.flyTo(standCF, lookTarget, 3.6, 7.0)
    alignLookAt(lookTarget)

    -- Try ProximityPrompt matching action keywords (e.g., Open / Interact / Mixer)
    local openedPrompt = false
    local modelRoot = part:FindFirstAncestorOfClass("Model") or part.Parent
    if modelRoot then
        for _, pr in ipairs(modelRoot:GetDescendants()) do
            if pr:IsA("ProximityPrompt") and pr.Enabled then
                local pt = (pr.Name .. " " .. pr.ActionText .. " " .. pr.ObjectText):lower()
                if not pt:find("upgrade") or (actionKeywords and pt:find("upgrade")) then
                    if not actionKeywords or matchesAnyKeyword(pt, actionKeywords) or pt:find("open", 1, true) or pt:find("interact", 1, true) then
                        RealInput.triggerPrompt(pr)
                        openedPrompt = true
                        task.wait(0.28)
                        break
                    end
                end
            end
        end
    end

    if not openedPrompt and targetEntry.Prompt and targetEntry.Prompt.Enabled then
        RealInput.triggerPrompt(targetEntry.Prompt)
        openedPrompt = true
        task.wait(0.28)
    end

    if not openedPrompt then
        RealInput.triggerClickAndTouch(part)
        RealInput.tapKey(Enum.KeyCode.E, 0.08)
        task.wait(0.28)
    end

    return true, part
end

-- Detect current Mixer bowl slot capacity from live Mixer label ("Mixer LV.1" -> 2, LV.2 -> 3, ..., LV.5 -> 6)
local function getMixerSlotCapacity(mixerPart)
    if not mixerPart then return 4 end
    local obj = mixerPart:FindFirstAncestorOfClass("Model") or mixerPart
    local lv = tonumber(obj:GetAttribute("Level") or obj:GetAttribute("MixerLevel"))
    if not lv then
        for _, lbl in ipairs(obj:GetDescendants()) do
            if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text then
                local m = lbl.Text:lower():match("mixer%s*lv%.?%s*(%d+)") or lbl.Text:lower():match("lv%.?%s*(%d+)")
                if m then lv = tonumber(m) break end
            end
        end
    end
    lv = lv or 3
    return math.clamp(lv + 1, 2, 6)
end

-- Click an ingredient card inside the open Mixer GUI (matches Text, Button Name, OR Image asset name)
local function clickMixerIngredientCard(mixerGui, aliases)
    if not mixerGui then return false end
    for _, d in ipairs(mixerGui:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X >= 16 and d.AbsoluteSize.Y >= 16 then
            local txt = d.Name .. " " .. (d:IsA("TextButton") and d.Text or "")
            if d:IsA("ImageButton") and d.Image then txt = txt .. " " .. d.Image end
            for _, sub in ipairs(d:GetDescendants()) do
                if sub:IsA("TextLabel") and sub.Visible then
                    txt = txt .. " " .. (sub.Text or "")
                elseif sub:IsA("ImageLabel") and sub.Visible and sub.Image then
                    txt = txt .. " " .. (sub.Image or "")
                end
            end
            local tl = txt:lower()
            if not tl:find("upgrade", 1, true) and not tl:find("robux", 1, true) and not tl:find("r$", 1, true) and not tl:find("mix", 1, true) then
                if matchesAnyKeyword(txt, aliases) then
                    if RealInput.clickGuiButton(d, true) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- 8.2 REAL DIRECT-ADD AUTO MIX ENGINE (flies to Mixer -> adds ingredients directly -> MIX -> picks up dough!)
function AutoEngine.executeDirectMix(ingredientsList, recipeName)
    local ownPlot = GameBridge.getOwnPlot()
    local mixerTarget = GameBridge.findNearestTarget({ "mixer", "doughmixer", "mixing" }, ownPlot or Workspace)
    if not mixerTarget then
        State.StatusText = "Mixer not found"
        return false
    end

    -- Step 1: Smooth fly a little right up to the Mixer & open Mixer Menu (E)
    State.StatusText = "Flying -> Mixer"
    arriveAndOpenStation(mixerTarget, "Bake", { "mixer", "open mixer", "mix" })

    -- Check if finished dough is ALREADY waiting inside/on the Mixer (pick it up first!)
    local mixerModel = mixerTarget.Part:FindFirstAncestorOfClass("Model") or mixerTarget.Part.Parent
    if mixerModel then
        for _, lbl in ipairs(mixerModel:GetDescendants()) do
            if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text then
                local tl = lbl.Text:lower()
                if (tl:find("collect") or tl:find("take") or tl:find("ready") or tl:find("done") or tl:find("pickup")) and not tl:find("upgrade") then
                    State.StatusText = "Picking up Dough"
                    RealInput.triggerPrompt(mixerTarget.Prompt)
                    task.wait(0.3)
                    return true
                end
            end
        end
    end

    local mixerGui = findOpenGui({ "mixer", "mixing", "dough", "bowl" })
    local remotes = GameBridge.scanRemotes(false)

    -- Step 2: Auto-add each required ingredient DIRECTLY into the Mixer bowl!
    local addedCount = 0
    for _, ingName in ipairs(ingredientsList) do
        local addedThis = false
        local aliases = { ingName }
        if ingName == "Egg" then table.insert(aliases, "Eggs") end
        if ingName == "Eggs" then table.insert(aliases, "Egg") end
        if ingName == "Almond" then table.insert(aliases, "Almond Flour") end
        if ingName == "Vanilla" then table.insert(aliases, "Vanilla Bean") end
        if ingName == "Matcha Powder" then table.insert(aliases, "Matcha") end

        -- Method A: Click matching ingredient card inside the open Mixer Menu GUI
        if mixerGui then
            State.StatusText = "Adding " .. ingName .. " -> Mixer"
            if clickMixerIngredientCard(mixerGui, aliases) then
                addedThis = true
                addedCount = addedCount + 1
                task.wait(0.14)
            end
        end

        -- Method B: Equip/click ingredient directly from Hotbar/Backpack and press E / click Mixer bowl!
        if not addedThis then
            if GameBridge.equipInventoryItem(ingName) then
                State.StatusText = "Adding " .. ingName .. " -> Bowl"
                if mixerTarget.Prompt and mixerTarget.Prompt.Enabled then
                    RealInput.triggerPrompt(mixerTarget.Prompt)
                else
                    RealInput.tapKey(Enum.KeyCode.E, 0.07)
                end
                if mixerGui then
                    clickButtonInGui(mixerGui, { "add", "slot", "bowl", "drop", ingName }, { "add", "slot", "bowl" }, false, true)
                end
                addedThis = true
                addedCount = addedCount + 1
                task.wait(0.16)
            end
        end

        -- Method C: Fire detected Mixer AddIngredient remote directly
        if not addedThis then
            for _, r in ipairs(remotes.Mix) do
                if GameBridge.fireRemote(r, "Add", ingName) or GameBridge.fireRemote(r, ingName) then
                    addedThis = true
                    addedCount = addedCount + 1
                end
            end
        end
    end

    -- Step 3: Click the green MIX button!
    State.StatusText = "Clicking MIX..."
    local startedMix = false
    if mixerGui then
        if clickButtonInGui(mixerGui, { "mix", "mixbutton", "startmix", "confirm", "craft" }, { "mix", "start", "confirm" }, true, true) then
            startedMix = true
        end
    end
    if not startedMix then
        for _, r in ipairs(remotes.Mix) do
            if GameBridge.fireRemote(r, "Mix", ingredientsList, recipeName) or GameBridge.fireRemote(r, ingredientsList) then
                startedMix = true
            end
        end
    end

    if addedCount > 0 or startedMix then
        -- Wait for Build a Bakery's ~2s mix timer to finish
        task.wait(2.3)
        -- Re-interact with Mixer with E to PICK UP the finished dough/batter into hotbar!
        State.StatusText = "Collecting Mixed Dough"
        arriveAndOpenStation(mixerTarget, "Bake", { "mixer", "collect", "take", "pickup", "open" })
        task.wait(0.25)
        return true
    end

    return false
end

-- 8.3 REAL AUTO BUY ALL INGREDIENTS ON STOCK IN MARKET
function AutoEngine.autoBuyMarketStock()
    local now = os.clock()
    if (now - State.LastMarketTime) < 12 then return false end
    State.LastMarketTime = now

    local _, discCount = GameBridge.getDiscoveredRecipes()
    local counts = GameBridge.getInventoryItems()
    local remotes = GameBridge.scanRemotes(false)
    local boughtAny = false

    -- Use native Market HUD teleport button once to arrive cleanly in Market Lane if far
    GameBridge.clickNativeAreaTeleport("Market")

    -- Step 0: Open any barricade gates ("New Stalls! Open the gate" / "New Stand!")
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then full = full .. " " .. desc.Parent.Name end
            local fl = full:lower()
            if (fl:find("new stall") or fl:find("new stand") or fl:find("open gate") or fl:find("uncover")) and RealInput.isInGameCurrencyText(full) then
                local gPart = GameBridge.getBasePart(desc)
                if gPart then
                    State.StatusText = "Opening Market Gate"
                    SmartFlight.flyTo(gPart.CFrame * CFrame.new(0, 0, 3.5), gPart.Position, 3.5, 5.0)
                    RealInput.triggerPrompt(desc)
                    task.wait(0.35)
                end
            end
        end
    end

    -- Step 1: Scan every individual stocked ingredient ProximityPrompt on Market Lane (T / E prompts!)
    local _, hrp = RealInput.getCharacter()
    local myPos = hrp and hrp.Position or Vector3.zero
    local buyPrompts = {}

    for _, stall in ipairs(MARKET_STALLS) do
        if discCount >= stall.MinRecipes then
            for _, desc in ipairs(Workspace:GetDescendants()) do
                if desc:IsA("ProximityPrompt") and desc.Enabled then
                    local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
                    if desc.Parent then
                        full = full .. " " .. desc.Parent.Name
                        if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
                    end
                    local fl = full:lower()
                    -- Skip equipment stalls & Robux prompts
                    if not fl:find("oven") and not fl:find("workstation") and not fl:find("storage") and not fl:find("pantry")
                        and not fl:find("furniture") and not fl:find("robux") and not fl:find("r$")
                    then
                        for _, item in ipairs(stall.Items) do
                            local namesToCheck = { item.Name }
                            if item.Aliases then
                                for _, a in ipairs(item.Aliases) do table.insert(namesToCheck, a) end
                            end
                            local have = counts[normalizeText(item.Name)] or 0
                            if have < 12 and matchesAnyKeyword(full, namesToCheck) then
                                -- Verify surface GUI doesn't say OUT OF STOCK / SOLD OUT
                                local itemRoot = desc.Parent and desc.Parent:FindFirstAncestorOfClass("Model") or desc.Parent
                                local soldOut = false
                                if itemRoot then
                                    for _, lbl in ipairs(itemRoot:GetDescendants()) do
                                        if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text then
                                            local lt = lbl.Text:lower()
                                            if lt:find("out of stock", 1, true) or lt:find("sold out", 1, true) then
                                                soldOut = true
                                                break
                                            end
                                        end
                                    end
                                end
                                if not soldOut and State.canSpendCash(item.Price) then
                                    local part = GameBridge.getBasePart(desc)
                                    if part then
                                        table.insert(buyPrompts, { Prompt = desc, Part = part, Item = item, Dist = (part.Position - myPos).Magnitude })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if #buyPrompts > 0 then
        table.sort(buyPrompts, function(a, b) return a.Dist < b.Dist end)
        local visited = {}
        for _, entry in ipairs(buyPrompts) do
            if entry.Prompt.Parent and entry.Prompt.Enabled and State.canSpendCash(entry.Item.Price) then
                local posKey = math.floor(entry.Part.Position.X) .. "_" .. math.floor(entry.Part.Position.Z)
                State.StatusText = "Buying " .. entry.Item.Name
                if not visited[posKey] then
                    visited[posKey] = true
                    SmartFlight.flyTo(entry.Part.CFrame * CFrame.new(0, 0, 3.2), entry.Part.Position, 3.2, 6.0)
                end
                -- Buy multiple units up to stall max / hotbar x12 cap
                local countsNow = GameBridge.getInventoryItems()
                local need = math.max(1, math.min(entry.Item.MaxStock, 12 - (countsNow[normalizeText(entry.Item.Name)] or 0)))
                for _ = 1, need do
                    if not State.canSpendCash(entry.Item.Price) then break end
                    if not entry.Prompt.Parent or not entry.Prompt.Enabled then break end
                    RealInput.triggerPrompt(entry.Prompt)
                    -- If stall opened a Cash Buy popup instead of instant buy, click its in-game cash Buy button
                    local buyGui = findOpenGui({ "market", "stall", "shop", "buy", "purchase" })
                    if buyGui then
                        clickButtonInGui(buyGui, { "buy", tostring(entry.Item.Name), "1x", "all", "confirm" }, { "%$", "buy" }, true, true)
                    end
                    boughtAny = true
                    task.wait(0.14)
                end
            end
        end
    else
        -- Fallback: check open Market stall GUI cards if stalls use UI purchasing instead of per-item prompts
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _, gui in ipairs(pg:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
                    local gn = gui.Name:lower()
                    if gn:find("market") or gn:find("stall") or gn:find("shop") then
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bTxt = (btn.Name .. " " .. btn.Text):lower()
                                if (bTxt:find("buy") or bTxt:find("%$")) and not bTxt:find("max") and not bTxt:find("close") and RealInput.isInGameCurrencyText(btn.Text) then
                                    local cost = RealInput.extractCashCost(btn.Text) or 0
                                    if State.canSpendCash(cost) then
                                        RealInput.clickGuiButton(btn, false)
                                        boughtAny = true
                                        task.wait(0.1)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        for _, r in ipairs(remotes.Buy) do
            if GameBridge.fireRemote(r, "BuyAllInStock") then boughtAny = true end
        end
    end

    if boughtAny then
        State.StatusText = "Bought Market Stock"
        GameBridge.clickNativeAreaTeleport("Bake")
    end
    return boughtAny
end

-- Helper: fetch a single specific missing ingredient directly
function AutoEngine.fetchSingleIngredient(ingName)
    local info = INGREDIENT_INFO[ingName]
    if not info then return false end
    if info.Source == "Market" then
        if not State.canSpendCash(info.Price) then return false end
        local targets = GameBridge.findAllTargets({ ingName }, Workspace)
        for _, t in ipairs(targets) do
            if t.Prompt and t.Prompt.Enabled then
                local m = t.Part:FindFirstAncestorOfClass("Model") or t.Part.Parent
                local soldOut = false
                if m then
                    for _, l in ipairs(m:GetDescendants()) do
                        if l:IsA("TextLabel") and l.Visible and (l.Text:lower():find("out of stock") or l.Text:lower():find("sold out")) then
                            soldOut = true break
                        end
                    end
                end
                if not soldOut then
                    State.StatusText = "Fetching " .. ingName
                    SmartFlight.flyTo(t.Part.CFrame * CFrame.new(0, 0, 3.2), t.Part.Position, 3.2, 6.0)
                    RealInput.triggerPrompt(t.Prompt)
                    RealInput.tapKey(Enum.KeyCode.T, 0.06)
                    RealInput.tapKey(Enum.KeyCode.E, 0.06)
                    task.wait(0.2)
                    return true
                end
            end
        end
    elseif info.Source == "Orchard" then
        return AutoEngine.autoCollectFruits(true)
    elseif info.Source == "Matcha" then
        return AutoEngine.autoDoMatchaJob(true)
    end
    return false
end

-- 8.4 REAL AUTO COOK TO GLISTENING (equips dough -> flies to Oven -> opens Oven Menu -> selects best pan -> STOP Perfect -> collects)
function AutoEngine.autoCookFromInventory()
    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local counts, items = GameBridge.getInventoryItems()

    -- Step 1: First check if any owned Oven ALREADY finished baking a tray -> fly over & collect with E!
    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local txt = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText):lower()
            if desc.Parent then txt = txt .. " " .. desc.Parent.Name end
            if (txt:find("oven") or txt:find("take") or txt:find("collect")) and (txt:find("take") or txt:find("collect") or txt:find("pickup") or txt:find("grab")) and not txt:find("register") and not txt:find("tip") then
                local part = GameBridge.getBasePart(desc)
                if part then
                    State.StatusText = "Collecting Oven Tray"
                    SmartFlight.flyTo(part.CFrame * CFrame.new(0, 0, 3.5), part.Position, 3.5, 5.5)
                    RealInput.triggerPrompt(desc)
                    RealInput.tapKey(Enum.KeyCode.E, 0.08)
                    task.wait(0.25)
                    return true
                end
            end
        end
    end

    -- Step 2: Look for any mixed Dough/Batter/Custard/Whipped Peaks in inventory ready to bake!
    local heldDough = nil
    for _, entry in ipairs(items) do
        local k = entry.Key
        if k:find("dough") or k:find("batter") or k:find("custard") or k:find("peaks") then
            heldDough = entry
            break
        end
    end
    if not heldDough then return false end

    -- Pick best Oven recipe matching the dough we're holding (works even when ONLY the dough is in hand!)
    local discovered, discCount = GameBridge.getDiscoveredRecipes()
    local bestRecipe = nil
    local bestVal = -1
    local hk = heldDough.Key
    for _, r in ipairs(RECIPE_CATALOG) do
        if r.Station == "Oven" then
            local unlocked = (discCount == 0) or discovered[normalizeText(r.Name)] == true
            if unlocked then
                local match = false
                for _, mIng in ipairs(r.MixerIngredients or r.Ingredients) do
                    local ink = normalizeText(mIng)
                    if counts[ink] and counts[ink] > 0 then
                        match = true
                    elseif hk:find(ink, 1, true) then
                        match = true
                    elseif hk:find("butterdough", 1, true) and (ink == "flour" or ink == "butter") then
                        match = true
                    elseif hk:find("flakydough", 1, true) and (ink == "flour" or ink == "milk" or ink == "butter") then
                        match = true
                    elseif hk:find("batter", 1, true) and (ink == "flour" or ink == "milk" or ink == "butter" or ink == "egg") then
                        match = true
                    elseif hk:find("custard", 1, true) and (ink == "egg" or ink == "milk") then
                        match = true
                    elseif hk:find("whippedpeaks", 1, true) and ink == "egg" then
                        match = true
                    elseif hk:find("chouxdough", 1, true) and (ink == "flour" or ink == "butter" or ink == "milk" or ink == "egg") then
                        match = true
                    elseif hk:find("dough", 1, true) and ink == "flour" then
                        match = true
                    end
                end
                if match and r.BatchGross > bestVal then
                    bestVal = r.BatchGross
                    bestRecipe = r
                end
            end
        end
    end

    -- Find a free Oven in own plot
    local ovens = GameBridge.findAllTargets({ "oven", "furnace" }, root)
    if #ovens == 0 then return false end

    local targetOven = nil
    for _, ov in ipairs(ovens) do
        local busy = ov.Part:GetAttribute("Busy") or ov.Part:GetAttribute("Baking") or ov.Part:GetAttribute("InUse")
        if not busy then targetOven = ov break end
    end
    targetOven = targetOven or ovens[1]

    -- Equip dough in hand, fly smoothly to Oven, open Oven Menu, choose pan/recipe, start bake!
    GameBridge.equipInventoryItem(heldDough.Name)
    State.StatusText = "Flying -> Oven (" .. (bestRecipe and bestRecipe.Name or heldDough.Name) .. ")"
    arriveAndOpenStation(targetOven, "Bake", { "oven", "open oven", "bake" })

    local ovenGui = findOpenGui({ "oven", "bake", "pan", "recipe" })
    if ovenGui then
        if bestRecipe then
            clickButtonInGui(ovenGui, { bestRecipe.Name, bestRecipe.Pan or "" }, { bestRecipe.Name, bestRecipe.Pan or "" }, false, true)
            task.wait(0.15)
        end
        clickButtonInGui(ovenGui, { "bake", "start", "cook", "confirm", "slide" }, { "bake", "start", "cook" }, true, true)
        task.wait(0.3)
    end

    -- Press E again to slide pan in if Oven uses table placement + E
    RealInput.triggerPrompt(targetOven.Prompt)
    RealInput.tapKey(Enum.KeyCode.E, 0.08)
    return true
end

-- 8.5 REAL AUTO PUT COOKED FOOD INTO DISPLAY CASE
function AutoEngine.autoPutToDisplayCase()
    local counts, items = GameBridge.getInventoryItems()
    local bakedItems = {}

    for _, entry in ipairs(items) do
        local k = entry.Key
        local rawWords = { "flour", "butter", "milk", "egg", "dough", "batter", "starter", "leaf", "powder", "anko", "vanilla", "cinnamon", "coffee", "almond", "strawberry", "blueberry", "lemon", "apple", "banana", "carrot", "apricot", "pumpkin", "cheese", "chocolate", "spice", "clicktp", "noclip", "tpfling" }
        local isRaw = false
        for _, rw in ipairs(rawWords) do
            if k:find(rw, 1, true) then isRaw = true break end
        end
        local isBaked = not isRaw and (
            k:find("glistening") or k:find("golden") or k:find("toasty") or k:find("cookie") or k:find("bun")
            or k:find("bread") or k:find("loaf") or k:find("croissant") or k:find("muffin") or k:find("cake")
            or k:find("pie") or k:find("tart") or k:find("biscuit") or k:find("nata") or k:find("custard")
            or k:find("waffle") or k:find("brownie") or k:find("eclair") or k:find("puff") or k:find("tiramisu")
            or k:find("madeleine") or k:find("macaron") or k:find("financier") or k:find("mochi") or k:find("danish")
            or k:find("scone") or k:find("purin") or k:find("mooncake") or k:find("charlotte") or k:find("feuille")
            or (entry.Tool and (entry.Tool:GetAttribute("Baked") or entry.Tool:GetAttribute("Cooked") or entry.Tool:GetAttribute("Variant") or entry.Tool:GetAttribute("Quality")))
        )
        if isBaked then
            local r = RECIPE_BY_KEY[k]
            local val = (entry.Tool and tonumber(entry.Tool:GetAttribute("SellPrice"))) or (r and r.BatchGross) or 20
            if k:find("glistening") then val = val * 2 end
            table.insert(bakedItems, { Entry = entry, Score = val })
        end
    end

    if #bakedItems == 0 then return false end
    table.sort(bakedItems, function(a, b) return a.Score > b.Score end)

    local ownPlot = GameBridge.getOwnPlot()
    local cases = GameBridge.findAllTargets({ "displaycase", "display_case", "display", "showcase", "counter" }, ownPlot or Workspace)
    if #cases == 0 then return false end

    -- Pick a Display Case that isn't showing Full (e.g., 4/4)
    local chosenCase = nil
    for _, dc in ipairs(cases) do
        local full = dc.Part:GetAttribute("Full")
        local m = dc.Part:FindFirstAncestorOfClass("Model") or dc.Part.Parent
        if m then
            for _, lbl in ipairs(m:GetDescendants()) do
                if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text and lbl.Text:lower():find("full") then
                    full = true break
                end
            end
        end
        if not full then chosenCase = dc break end
    end
    chosenCase = chosenCase or cases[1]

    local itemToStock = bakedItems[1].Entry
    GameBridge.equipInventoryItem(itemToStock.Name)
    State.StatusText = "Stocking " .. itemToStock.Name
    arriveAndOpenStation(chosenCase, "Bake", { "display", "place", "stock", "add" })

    local remotes = GameBridge.scanRemotes(false)
    for _, r in ipairs(remotes.Display) do
        GameBridge.fireRemote(r, chosenCase.Part, itemToStock.Tool or itemToStock.Name)
    end
    RealInput.tapKey(Enum.KeyCode.E, 0.08)
    task.wait(0.2)
    return true
end

-- 8.6 REAL AUTO ASSEMBLY (flies to Assembly Bench -> adds components -> Assemble -> Perfect!)
function AutoEngine.autoAssembleBest()
    local ownPlot = GameBridge.getOwnPlot()
    local benchTarget = GameBridge.findNearestTarget({ "assemblybench", "assembly_bench", "assembly", "atelierbench" }, ownPlot or Workspace)
    if not benchTarget then return false end

    local discovered, discCount = GameBridge.getDiscoveredRecipes()
    local counts = GameBridge.getInventoryItems()

    local sorted = {}
    for _, r in ipairs(RECIPE_CATALOG) do
        if r.Station == "Assembly" and r.AssemblyInputs then table.insert(sorted, r) end
    end
    table.sort(sorted, function(a, b) return a.BatchGross > b.BatchGross end)

    for _, recipe in ipairs(sorted) do
        local unlocked = (discCount == 0) or discovered[normalizeText(recipe.Name)] == true
        if unlocked or State:isFeatureOn("AutoUnlockRecipes") then
            local ready = true
            for _, inp in ipairs(recipe.AssemblyInputs) do
                if (counts[normalizeText(inp.Item)] or 0) < (inp.Count or 1) then
                    ready = false
                    break
                end
            end
            if ready then
                State.StatusText = "Assembling " .. recipe.Name
                arriveAndOpenStation(benchTarget, "Fountain", { "assembly", "assemble", "open" })
                local benchGui = findOpenGui({ "assembl", "bench", "craft" })
                if benchGui then
                    for _, inp in ipairs(recipe.AssemblyInputs) do
                        clickButtonInGui(benchGui, { inp.Item }, { inp.Item }, false, true)
                        task.wait(0.1)
                    end
                    clickButtonInGui(benchGui, { recipe.Name }, { recipe.Name }, false, true)
                    task.wait(0.1)
                    clickButtonInGui(benchGui, { "assemble", "start", "craft", "confirm" }, { "assemble", "start" }, true, true)
                    task.wait(0.3)
                end
                return true
            end
        end
    end
    return false
end

-- Helper: check missing ingredients + pre-bake needs for any recipe
local function getMissingForRecipe(recipe, counts)
    local missing = {}
    if recipe.Station == "Assembly" and recipe.AssemblyInputs then
        for _, inp in ipairs(recipe.AssemblyInputs) do
            local have = counts[normalizeText(inp.Item)] or 0
            if have < (inp.Count or 1) then
                local baseRec = RECIPE_BY_KEY[normalizeText(inp.Item)]
                if baseRec and baseRec.Station == "Oven" then
                    local subMiss = getMissingForRecipe(baseRec, counts)
                    if #subMiss == 0 then
                        table.insert(missing, "PREBAKE:" .. inp.Item)
                    else
                        for _, m in ipairs(subMiss) do table.insert(missing, m) end
                    end
                else
                    table.insert(missing, inp.Item)
                end
            end
        end
        return missing
    end
    for _, ing in ipairs(recipe.Ingredients) do
        if (counts[normalizeText(ing)] or 0) < 1 then
            table.insert(missing, ing)
        end
    end
    return missing
end

-- 8.7 REAL FULL RECIPE CYCLE (Highest -> Lowest, auto-fetches when needed, smooth-flies to Mixer & adds directly, cooks to Glistening!)
function AutoEngine.executeRecipeCycle(preferLocked)
    local discovered, _ = GameBridge.getDiscoveredRecipes()
    local counts = GameBridge.getInventoryItems()

    local ownPlot = GameBridge.getOwnPlot()
    local mixerTarget = GameBridge.findNearestTarget({ "mixer", "doughmixer", "mixing" }, ownPlot or Workspace)
    local maxMixerSlots = mixerTarget and getMixerSlotCapacity(mixerTarget.Part) or 4

    local sorted = {}
    for _, r in ipairs(RECIPE_CATALOG) do table.insert(sorted, r) end
    table.sort(sorted, function(a, b)
        if a.BatchGross ~= b.BatchGross then return a.BatchGross > b.BatchGross end
        return a.ProfitPerMin > b.ProfitPerMin
    end)

    local _, tools = GameBridge.getInventoryItems()
    local holdingDough = false
    for _, entry in ipairs(tools) do
        if entry.Key:find("dough") or entry.Key:find("batter") or entry.Key:find("custard") or entry.Key:find("peaks") then
            holdingDough = true
            break
        end
    end

    -- If we already mixed a dough in our hotbar, prioritize flying straight to Oven (or Assembly Bench) to cook it!
    if holdingDough and State:isFeatureOn("AutoCookGlistening") then
        if AutoEngine.autoCookFromInventory() then
            return true
        end
    end

    -- Pass 1: Highest-earning recipe we can ALREADY mix right now from held ingredients (instant fly -> Mixer -> direct add!)
    for _, recipe in ipairs(sorted) do
        local isDiscovered = discovered[normalizeText(recipe.Name)] == true
        if not (preferLocked and isDiscovered) then
            local mixIngredients = recipe.MixerIngredients or recipe.Ingredients
            if #mixIngredients <= maxMixerSlots then
                local allHeld = true
                local tempCounts = {}
                for k, v in pairs(counts) do tempCounts[k] = v end
                for _, ing in ipairs(mixIngredients) do
                    local ik = normalizeText(ing)
                    if (tempCounts[ik] or 0) < 1 then
                        allHeld = false
                        break
                    end
                    tempCounts[ik] = tempCounts[ik] - 1
                end
                if allHeld and (State:isFeatureOn("AutoMix") or State:isFeatureOn("AutoUnlockRecipes")) then
                    State.StatusText = (isDiscovered and "Auto Mix: " or "Unlock Mix: ") .. recipe.Name
                    if AutoEngine.executeDirectMix(mixIngredients, recipe.Name) then
                        return true
                    end
                end
            end
        end
    end

    -- Pass 2: If AutoBuyMarket, AutoPlayAll, or AutoUnlockRecipes is enabled, fetch missing ingredients for highest-earning recipe & mix!
    local allowFetch = State:isFeatureOn("AutoBuyMarket") or State:isFeatureOn("AutoPlayAll") or State:isFeatureOn("AutoUnlockRecipes")
    if not allowFetch then
        if State:isFeatureOn("AutoCookGlistening") then
            return AutoEngine.autoCookFromInventory()
        end
        return false
    end

    for _, recipe in ipairs(sorted) do
        local isDiscovered = discovered[normalizeText(recipe.Name)] == true
        if not (preferLocked and isDiscovered) then
            local missing = getMissingForRecipe(recipe, counts)
            local prebakeTarget = nil
            local fetchableOnly = true

            for _, m in ipairs(missing) do
                local pb = tostring(m):match("^PREBAKE:(.+)$")
                if pb then
                    prebakeTarget = RECIPE_BY_KEY[normalizeText(pb)]
                else
                    local info = INGREDIENT_INFO[m]
                    if info and (info.Source ~= "Market" or State.canSpendCash(info.Price)) then
                        -- fetchable
                    else
                        fetchableOnly = false
                        break
                    end
                end
            end

            if fetchableOnly then
                for _, m in ipairs(missing) do
                    if not tostring(m):find("^PREBAKE:") then
                        AutoEngine.fetchSingleIngredient(m)
                    end
                end
                if #missing > 0 then
                    counts = GameBridge.getInventoryItems()
                    local stillMissing = getMissingForRecipe(recipe, counts)
                    if #stillMissing > 0 and not (preferLocked or State:isFeatureOn("AutoMix")) then
                        continue
                    end
                end

                local mixIngredients = recipe.MixerIngredients or recipe.Ingredients
                if recipe.Station == "Assembly" and prebakeTarget then
                    mixIngredients = prebakeTarget.MixerIngredients or prebakeTarget.Ingredients
                end

                if #mixIngredients <= maxMixerSlots and (State:isFeatureOn("AutoMix") or State:isFeatureOn("AutoUnlockRecipes")) then
                    State.StatusText = (isDiscovered and "Auto Mix: " or "Unlock Mix: ") .. recipe.Name
                    if AutoEngine.executeDirectMix(mixIngredients, recipe.Name) then
                        return true
                    end
                end

                if recipe.Station == "Assembly" and State:isFeatureOn("AutoAssembly") and not prebakeTarget then
                    if AutoEngine.autoAssembleBest() then
                        return true
                    end
                end
            end
        end
    end

    if State:isFeatureOn("AutoCookGlistening") then
        return AutoEngine.autoCookFromInventory()
    end
    return false
end

-- 8.8 REAL AUTO COLLECT ORCHARD FRUITS
function AutoEngine.autoCollectFruits(forceNow)
    local now = os.clock()
    if not forceNow and (now - State.LastFruitTime) < 15 then return false end
    State.LastFruitTime = now

    local myChar, hrp = RealInput.getCharacter()
    local myPos = hrp and hrp.Position or Vector3.zero
    local fruitKws = { "pear", "orange", "orchard", "peartree", "orangetree", "fruittree", "ankofarm", "anko" }

    local ready = {}
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
            end
            if RealInput.isInGameCurrencyText(full) and matchesAnyKeyword(full, fruitKws) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    table.insert(ready, { Prompt = desc, Part = part, Dist = (part.Position - myPos).Magnitude })
                end
            end
        end
    end

    if #ready == 0 then return false end
    table.sort(ready, function(a, b) return a.Dist < b.Dist end)

    local count = 0
    for i = 1, math.min(#ready, 10) do
        local e = ready[i]
        if e.Prompt.Parent and e.Prompt.Enabled then
            State.StatusText = "Flying -> Orchard Fruit"
            SmartFlight.flyTo(e.Part.CFrame * CFrame.new(0, 0, 3.0), e.Part.Position, 3.0, 5.5)
            RealInput.triggerPrompt(e.Prompt)
            RealInput.tapKey(Enum.KeyCode.E, 0.06)
            count = count + 1
            task.wait(0.18)
        end
    end
    if count > 0 then
        State.StatusText = "Collected Fruits (" .. tostring(count) .. ")"
        return true
    end
    return false
end

-- 8.9 REAL AUTO DO MATCHA JOB (Shade Nets -> Harvest Matcha Leaf -> Grind at Tea Mill / Matcha Mill)
function AutoEngine.autoDoMatchaJob(forceNow)
    local now = os.clock()
    if not forceNow and (now - State.LastMatchaTime) < 15 then return false end
    State.LastMatchaTime = now

    local myChar, hrp = RealInput.getCharacter()
    local myPos = hrp and hrp.Position or Vector3.zero

    -- Step 1: Shade Nets (Jerry Order 1)
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then full = full .. " " .. desc.Parent.Name end
            if full:lower():find("shade") or full:lower():find("net") then
                local part = GameBridge.getBasePart(desc)
                if part then
                    State.StatusText = "Flying -> Shade Net"
                    SmartFlight.flyTo(part.CFrame * CFrame.new(0, 0, 3.0), part.Position, 3.0, 6.0)
                    RealInput.triggerPrompt(desc)
                    RealInput.tapKey(Enum.KeyCode.E, 0.08)
                    task.wait(0.25)
                end
            end
        end
    end

    -- Step 2: Harvest ready Matcha Leaves + locate Tea Mill / Matcha Mill
    local leaves = {}
    local millEntry = nil
    local millDist = math.huge

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
            end
            local fl = full:lower()
            local part = GameBridge.getBasePart(desc)
            if part then
                if fl:find("matcha") or fl:find("tealeaf") or fl:find("tea leaf") or fl:find("teabush") then
                    table.insert(leaves, { Prompt = desc, Part = part, Dist = (part.Position - myPos).Magnitude })
                elseif fl:find("mill") or fl:find("grind") then
                    local d = (part.Position - myPos).Magnitude
                    if d < millDist then
                        millDist = d
                        millEntry = { Prompt = desc, Part = part }
                    end
                end
            end
        end
    end

    local didWork = false
    if #leaves > 0 then
        table.sort(leaves, function(a, b) return a.Dist < b.Dist end)
        local picked = 0
        for i = 1, math.min(#leaves, 8) do
            local e = leaves[i]
            if e.Prompt.Parent and e.Prompt.Enabled then
                State.StatusText = "Flying -> Matcha Leaf"
                SmartFlight.flyTo(e.Part.CFrame * CFrame.new(0, 0, 3.0), e.Part.Position, 3.0, 6.0)
                RealInput.triggerPrompt(e.Prompt)
                RealInput.tapKey(Enum.KeyCode.E, 0.07)
                picked = picked + 1
                didWork = true
                task.wait(0.16)
            end
        end
        if picked > 0 then State.StatusText = "Harvested Matcha (" .. tostring(picked) .. ")" end
    end

    -- Step 3: Grind Matcha Leaves into Matcha Powder at Tea Mill / Matcha Mill (keep 1 whole leaf reserved)
    local counts = GameBridge.getInventoryItems()
    local leafCount = (counts[normalizeText("Matcha Leaf")] or 0) + (counts[normalizeText("Matcha")] or 0)
    if millEntry and leafCount > 1 then
        State.StatusText = "Flying -> Tea Mill"
        SmartFlight.flyTo(millEntry.Part.CFrame * CFrame.new(0, 0, 3.2), millEntry.Part.Position, 3.2, 6.5)
        for _ = 1, math.min(leafCount - 1, 6) do
            if millEntry.Prompt.Parent and millEntry.Prompt.Enabled then
                RealInput.triggerPrompt(millEntry.Prompt)
                RealInput.tapKey(Enum.KeyCode.E, 0.2)
                didWork = true
                task.wait(0.45)
            end
        end
    end

    return didWork
end

-- 8.10 REAL AUTO COLLECT CASH REGISTER / TIP JAR & RECIPE BOOK CLAIMS
function AutoEngine.collectRegisterAndClaims()
    local now = os.clock()
    if (now - State.LastCollectTime) < 6 then return false end

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace

    -- Click any Recipe Book CLAIM cash reward button on screen
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextButton") and d.Visible and d.Active and d.Text then
                local t = d.Text:lower()
                if (t == "claim" or t:find("^claim%s*%$")) and RealInput.isInGameCurrencyText(d.Text) then
                    RealInput.clickGuiButton(d, false)
                end
            end
        end
    end

    local reg = GameBridge.findNearestTarget({ "cashregister", "cash_register", "register", "tipjar", "tip_jar", "holdtocollect" }, root)
    if not reg then return false end

    local storedCash = 0
    local m = reg.Part:FindFirstAncestorOfClass("Model") or reg.Part.Parent
    if m then
        for _, d in ipairs(m:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text then
                local c = RealInput.extractCashCost(d.Text)
                if c and c > storedCash then storedCash = c end
            elseif (d:IsA("IntValue") or d:IsA("NumberValue")) and (d.Name:lower():find("cash") or d.Name:lower():find("money") or d.Name:lower():find("stored") or d.Name:lower():find("vault") or d.Name:lower():find("amount")) then
                storedCash = math.max(storedCash, d.Value)
            end
        end
    end

    if storedCash >= State.HoldMoneyTarget or storedCash >= 1150 or storedCash == 0 then
        State.LastCollectTime = now
        State.StatusText = "Flying -> Register"
        SmartFlight.flyTo(reg.Part.CFrame * CFrame.new(0, 0, 3.4), reg.Part.Position, 3.4, 6.0)
        if reg.Prompt and reg.Prompt.Enabled then
            RealInput.triggerPrompt(reg.Prompt, 0.7)
        else
            RealInput.tapKey(Enum.KeyCode.E, 0.7)
        end
        State.StatusText = "Collected Register Cash"
        return true
    end
    return false
end

-- 8.11 REAL AUTO ASSIGN WORKERS & AUTO SWITCH WORKSTATION RECIPE
function AutoEngine.autoAssignWorkers()
    local now = os.clock()
    if (now - State.LastAssignTime) < 12 then return false end
    State.LastAssignTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local remotes = GameBridge.scanRemotes(false)

    -- 1. Cash Register Lv2+
    local reg = GameBridge.findNearestTarget({ "cashregister", "cash_register", "register" }, root)
    if reg then
        local obj = reg.Part:FindFirstAncestorOfClass("Model") or reg.Part
        local lv = tonumber(obj:GetAttribute("Level")) or 1
        local hasW = obj:GetAttribute("Worker") or obj:GetAttribute("Helper") or obj:GetAttribute("AssignedHelper")
        if lv >= 2 and not hasW then
            arriveAndOpenStation(reg, "Bake", { "assign", "helper", "worker", "register" })
            for _, r in ipairs(remotes.Worker) do GameBridge.fireRemote(r, "Assign", obj) end
            local gui = findOpenGui({ "helper", "worker", "assign", "register" })
            if gui then clickButtonInGui(gui, { "assign", "select", "confirm" }, { "assign", "select" }, true, true) end
        end
    end

    -- 2. Open Workstations
    for _, ws in ipairs(GameBridge.findAllTargets({ "workstation", "helperstation", "workerstation" }, root)) do
        local obj = ws.Part:FindFirstAncestorOfClass("Model") or ws.Part
        local hasW = obj:GetAttribute("Worker") or obj:GetAttribute("Helper") or obj:GetAttribute("AssignedHelper") or obj:GetAttribute("Occupied")
        if not hasW then
            arriveAndOpenStation(ws, "Bake", { "assign", "helper", "worker" })
            for _, r in ipairs(remotes.Worker) do GameBridge.fireRemote(r, "Assign", obj) end
            local gui = findOpenGui({ "helper", "worker", "assign", "workstation" })
            if gui then clickButtonInGui(gui, { "assign", "select", "confirm" }, { "assign", "select" }, true, true) end
        end
    end

    -- 3. Hire from Mailbox ($500) if affordable
    local mail = GameBridge.findNearestTarget({ "mailbox", "checkmail", "mail" }, root)
    local helperCount = tonumber(LocalPlayer:GetAttribute("HelperCount") or LocalPlayer:GetAttribute("Workers")) or 0
    if mail and helperCount < 16 and State.canSpendCash(500) then
        arriveAndOpenStation(mail, "Bake", { "mail", "hire", "check" })
        local gui = findOpenGui({ "mail", "letter", "hire" })
        if gui then
            if clickButtonInGui(gui, { "hire", "another" }, { "hire" }, true, true) then
                task.wait(0.3)
                clickButtonInGui(gui, { "select", "hire", "confirm", "accept" }, { "select", "hire", "confirm" }, true, true)
            end
        end
    end
end

function AutoEngine.autoSwitchWorkstationRecipes()
    local now = os.clock()
    if (now - State.LastSwitchTime) < 14 then return false end
    State.LastSwitchTime = now

    local ownPlot = GameBridge.getOwnPlot()
    if not ownPlot then return false end

    local discovered, discCount = GameBridge.getDiscoveredRecipes()
    local counts = GameBridge.getInventoryItems()
    local remotes = GameBridge.scanRemotes(false)
    local workstations = GameBridge.findAllTargets({ "workstation", "helperstation", "workerstation" }, ownPlot)
    if #workstations == 0 then return false end

    local switched = false
    for _, ws in ipairs(workstations) do
        local obj = ws.Part:FindFirstAncestorOfClass("Model") or ws.Part
        local wsLv = tonumber(obj:GetAttribute("Level") or obj:GetAttribute("StationLevel")) or 1
        local maxTier = math.clamp(wsLv, 1, 5)

        local bestRec, bestScore = nil, -1
        for _, r in ipairs(RECIPE_CATALOG) do
            if r.Station == "Oven" and r.TierRank <= maxTier then
                local unlocked = (discCount == 0) or discovered[normalizeText(r.Name)] == true
                if unlocked then
                    local miss = getMissingForRecipe(r, counts)
                    local penalty = (#miss == 0) and 1.0 or 0.12
                    local score = r.ProfitPerMin * penalty
                    if score > bestScore then bestScore = score bestRec = r end
                end
            end
        end

        local curRec = obj:GetAttribute("Recipe") or obj:GetAttribute("SelectedRecipe") or obj:GetAttribute("CurrentRecipe")
        if bestRec and (not curRec or normalizeText(curRec) ~= normalizeText(bestRec.Name)) then
            State.StatusText = "WS -> " .. bestRec.Name
            arriveAndOpenStation(ws, "Bake", { "workstation", "recipe", "set" })
            for _, r in ipairs(remotes.SetRecipe) do
                if GameBridge.fireRemote(r, obj, bestRec.Name) then switched = true end
            end
            local gui = findOpenGui({ "workstation", "recipe", "helper" })
            if gui then
                if clickButtonInGui(gui, { "set recipe", "recipe" }, { "set recipe" }, false, true) then task.wait(0.2) end
                if clickButtonInGui(gui, { bestRec.Name }, { bestRec.Name }, false, true) then switched = true end
                clickButtonInGui(gui, { "select", "confirm", "save", "set" }, { "select", "confirm", "set" }, true, true)
            end
        end
    end
    return switched
end

-- 8.12 REAL AUTO UPGRADE WORKERS (Chef $100 first -> Masterchef $4,000)
function AutoEngine.autoUpgradeWorkers()
    local now = os.clock()
    if (now - State.LastWorkerTime) < 10 then return false end
    State.LastWorkerTime = now

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local upgraded = false
    if pg then
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
                local gn = gui.Name:lower()
                if gn:find("helper") or gn:find("worker") or gn:find("staff") or gn:find("animal") then
                    for _, btn in ipairs(gui:GetDescendants()) do
                        if btn:IsA("TextButton") and btn.Visible and btn.Active then
                            local bt = (btn.Name .. " " .. btn.Text):lower()
                            if bt:find("promote") or bt:find("upgrade") then
                                local cost = RealInput.extractCashCost(btn.Text) or 100
                                if RealInput.isInGameCurrencyText(btn.Text) and State.canSpendCash(cost) then
                                    RealInput.clickGuiButton(btn, false)
                                    upgraded = true
                                    State.StatusText = "Promoted Worker"
                                    task.wait(0.18)
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    local ownPlot = GameBridge.getOwnPlot()
    if ownPlot then
        local remotes = GameBridge.scanRemotes(false)
        for _, desc in ipairs(ownPlot:GetDescendants()) do
            if desc:IsA("Model") and desc:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(desc) then
                local rank = tostring(desc:GetAttribute("Rank") or desc:GetAttribute("Tier") or "Apprentice"):lower()
                local xp   = tonumber(desc:GetAttribute("XP") or desc:GetAttribute("Exp")) or 0
                local cost = (rank:find("apprentice") and 100) or (rank == "chef" and 4000) or 0
                local canProm = (rank:find("apprentice") and xp >= 50) or (rank == "chef" and xp >= 800)
                if canProm and cost > 0 and State.canSpendCash(cost) then
                    for _, r in ipairs(remotes.Worker) do
                        if GameBridge.fireRemote(r, "Promote", desc) then upgraded = true end
                    end
                end
            end
        end
    end
    return upgraded
end

-- 8.13 REAL AUTO UPGRADE NEEDED ITEMS FIRST (flies to station, faces it, fires Upgrade prompt + F key, clicks UPGRADE!)
function AutoEngine.autoUpgradeNeededItems()
    local now = os.clock()
    if (now - State.LastUpgradeTime) < 6 then return false end
    State.LastUpgradeTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local _, discCount = GameBridge.getDiscoveredRecipes()
    local remotes = GameBridge.scanRemotes(false)

    -- First check key missing equipment stands on Market Lane / Maison
    for _, eq in ipairs(EQUIPMENT_PURCHASE_PRIORITY) do
        if discCount >= eq.MinDiscoveries and State.canSpendCash(eq.Cost) then
            local owned = 0
            if ownPlot then
                for _, d in ipairs(ownPlot:GetDescendants()) do
                    if (d:IsA("Model") or d:IsA("BasePart")) and matchesAnyKeyword(d.Name, eq.Keywords) then
                        owned = owned + 1
                    end
                end
            end
            if owned < (eq.MaxOwned or 1) then
                local stand = GameBridge.findNearestTarget(eq.Keywords, Workspace)
                if stand and (not ownPlot or not stand.Part:IsDescendantOf(ownPlot)) then
                    State.StatusText = "Flying -> Buy " .. eq.Name
                    arriveAndOpenStation(stand, "Market", { "buy", "purchase", eq.Name })
                    local gui = findOpenGui({ "shop", "buy", "confirm", "machine" })
                    if gui then clickButtonInGui(gui, { "buy", "purchase", "confirm" }, { "buy", tostring(eq.Cost) }, true, true) end
                    return true
                end
            end
        end
    end

    -- Upgrade existing stations in exact priority order (Register -> Display Case -> Mixer -> Oven -> Workstation -> ...)
    for _, rule in ipairs(UPGRADE_PRIORITY_RULES) do
        if discCount >= rule.MinDiscoveries and State.canSpendCash(rule.EstCost) then
            local list = GameBridge.findAllTargets(rule.StationPattern, root)
            for _, entry in ipairs(list) do
                local obj = entry.Part:FindFirstAncestorOfClass("Model") or entry.Part
                local curLv = 1
                -- Try reading "Mixer LV.1" / "Oven LV.2" label directly from station BillboardGui!
                for _, lbl in ipairs(obj:GetDescendants()) do
                    if lbl:IsA("TextLabel") and lbl.Visible and lbl.Text then
                        local m = lbl.Text:lower():match("lv%.?%s*(%d+)") or lbl.Text:lower():match("level%s*(%d+)")
                        if m then curLv = math.max(curLv, tonumber(m) or 1) end
                    end
                end
                curLv = tonumber(obj:GetAttribute("Level") or obj:GetAttribute("UpgradeLevel")) or curLv

                if curLv < rule.TargetLevel then
                    State.StatusText = "Flying -> Upgrade " .. rule.Reason
                    SmartFlight.flyTo(entry.Part.CFrame * CFrame.new(0, 0, 3.5), entry.Part.Position, 3.5, 6.0)
                    alignLookAt(entry.Part.Position)

                    -- 1. Fire explicit Upgrade ProximityPrompt if present
                    local did = false
                    for _, pr in ipairs(obj:GetDescendants()) do
                        if pr:IsA("ProximityPrompt") and pr.Enabled then
                            local pt = (pr.Name .. " " .. pr.ActionText .. " " .. pr.ObjectText):lower()
                            if (pt:find("upgrade") or pt:find("level") or pt:find("improve")) and RealInput.isInGameCurrencyText(pt) then
                                RealInput.triggerPrompt(pr)
                                did = true
                                break
                            end
                        end
                    end
                    -- 2. Send Build a Bakery's native F upgrade hotkey
                    RealInput.tapKey(Enum.KeyCode.F, 0.1)
                    for _, r in ipairs(remotes.Upgrade) do
                        if GameBridge.fireRemote(r, obj) then did = true end
                    end

                    task.wait(0.32)
                    -- 3. Confirm in-game cash UPGRADE button in popup
                    local upGui = findOpenGui({ "upgrade", "confirm", "station", "machine" })
                    if upGui then
                        if clickButtonInGui(upGui, { "upgrade", "confirm", "buy" }, { "upgrade", "%$" }, true, true) then
                            did = true
                            State.StatusText = "Upgraded " .. rule.Reason
                        end
                    end
                    if did then
                        closeOpenStationMenus()
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- 8.14 REAL AUTO EXPAND BAKERY & PATIO (STRICTLY IN-GAME CURRENCY ONLY — NEVER ROBUX!)
function AutoEngine.autoExpandInGameCurrency()
    local now = os.clock()
    if (now - State.LastExpandTime) < 20 then return false end
    State.LastExpandTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local expandKws = { "expandpatio", "expand_patio", "expandbakery", "expand_bakery", "expandplot", "expand" }

    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
            end
            if matchesAnyKeyword(full, expandKws) and RealInput.isInGameCurrencyText(full) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    local cost = RealInput.extractCashCost(full)
                    if cost and not State.canSpendCash(cost) then return false end
                    State.StatusText = "Flying -> Expand Sign"
                    SmartFlight.flyTo(part.CFrame * CFrame.new(0, 0, 3.5), part.Position, 3.5, 6.5)
                    RealInput.triggerPrompt(desc)
                    task.wait(0.35)

                    local expGui = findOpenGui({ "expand", "patio", "build", "confirm" })
                    if expGui then
                        local allTxt = ""
                        for _, d in ipairs(expGui:GetDescendants()) do
                            if d:IsA("TextLabel") or d:IsA("TextButton") then allTxt = allTxt .. " " .. (d.Text or "") end
                        end
                        if RealInput.isInGameCurrencyText(allTxt) then
                            if clickButtonInGui(expGui, { "expand", "confirm", "buy", "yes" }, { "expand", "confirm", "%$" }, true, true) then
                                State.StatusText = "Expanded (In-Game Cash)"
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

--==============================================================================
-- 9. AUTONOMOUS COORDINATOR LOOP
--==============================================================================
local function runAutomationCoordinator()
    task.spawn(function()
        while type(_G.QuiScriptStopped) ~= "boolean" or not _G.QuiScriptStopped do
            pcall(function()
                if State:isFeatureOn("AutoHoldMoney") or State:isFeatureOn("AutoDisplayCase") or State:isFeatureOn("AutoPlayAll") then
                    AutoEngine.collectRegisterAndClaims()
                end
                if State:isFeatureOn("AutoUpgradeWorkers") then
                    AutoEngine.autoUpgradeWorkers()
                end
                if State:isFeatureOn("AutoSwitchRecipe") then
                    AutoEngine.autoSwitchWorkstationRecipes()
                end
                if State:isFeatureOn("AutoDisplayCase") and AutoEngine.autoPutToDisplayCase() then
                    task.wait(0.35) return
                end
                if (State:isFeatureOn("AutoUnlockRecipes") or State:isFeatureOn("AutoMix") or State:isFeatureOn("AutoCookGlistening") or State:isFeatureOn("AutoAssembly"))
                    and AutoEngine.executeRecipeCycle(State.AutoUnlockRecipes and not State.AutoMix)
                then
                    task.wait(0.45) return
                end
                if State:isFeatureOn("AutoBuyMarket") and AutoEngine.autoBuyMarketStock() then
                    task.wait(0.45) return
                end
                if State:isFeatureOn("AutoCollectFruits") and AutoEngine.autoCollectFruits(false) then
                    task.wait(0.45) return
                end
                if State:isFeatureOn("AutoMatchaJob") and AutoEngine.autoDoMatchaJob(false) then
                    task.wait(0.45) return
                end
                if State:isFeatureOn("AutoAssignWorkers") then
                    AutoEngine.autoAssignWorkers()
                end
                if State:isFeatureOn("AutoUpgradeItems") and AutoEngine.autoUpgradeNeededItems() then
                    task.wait(0.45) return
                end
                if State:isFeatureOn("AutoExpand") and AutoEngine.autoExpandInGameCurrency() then
                    task.wait(0.45) return
                end

                if not State.AutoPlayAll and not State.AutoMix and not State.AutoCookGlistening and not State.AutoBuyMarket
                    and not State.AutoUnlockRecipes and not State.AutoAssembly and not State.AutoDisplayCase
                    and not State.AutoCollectFruits and not State.AutoMatchaJob and not State.AutoUpgradeItems and not State.AutoExpand
                then
                    State.StatusText = "Ready"
                end
            end)
            task.wait(0.55)
        end
    end)
end

trackConn(RunService.Heartbeat:Connect(function()
    applyWalkAndJump()
    updateManualFly()
end))

trackConn(RunService.Stepped:Connect(function()
    applyNoClip()
end))

trackConn(LocalPlayer.CharacterAdded:Connect(function()
    stopManualFly()
    SmartFlight.cancel()
    PlayerEngine.NoclipToolOn = false
    task.wait(0.6)
    applyWalkAndJump()
end))

--==============================================================================
-- 10. VERY SMALL, SLEEK, DRAGGABLE QUISCRIPT GUI
--==============================================================================
local GuiParent = RealInput.getGuiParent()

for _, oldName in ipairs({ "QuiScriptGui", "QuiScriptLogoGui" }) do
    local old = GuiParent:FindFirstChild(oldName)
    if old then old:Destroy() end
end

local function makeCorner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = parent
    return c
end

local function makeStroke(parent, col, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = col or Color3.fromRGB(72, 78, 96)
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0.25
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function attachDraggable(handleObj, targetObj, onTap)
    local dragging, dragStart, startOffset, movedDist, activeInput = false, nil, nil, 0, nil
    trackConn(handleObj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            activeInput = input
            dragStart = input.Position
            startOffset = targetObj.Position
            movedDist = 0
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not dragStart then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            movedDist = math.max(movedDist, delta.Magnitude)
            if movedDist > 4 then
                local cam = Workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
                local newX = startOffset.X.Offset + delta.X
                local newY = startOffset.Y.Offset + delta.Y
                local ax, ay = targetObj.AnchorPoint.X, targetObj.AnchorPoint.Y
                local minX, maxX = -vp.X * ax + 4, vp.X * (1 - ax) - targetObj.AbsoluteSize.X - 4
                local minY, maxY = -vp.Y * ay + 4, vp.Y * (1 - ay) - targetObj.AbsoluteSize.Y - 4
                targetObj.Position = UDim2.new(
                    startOffset.X.Scale, math.clamp(newX, minX, math.max(minX, maxX)),
                    startOffset.Y.Scale, math.clamp(newY, minY, math.max(minY, maxY))
                )
            end
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            local wasTap = (movedDist < 7)
            dragging, dragStart, activeInput = false, nil, nil
            if wasTap and type(onTap) == "function" then onTap() end
        end
    end))
end

-- 10.1 Small Draggable "Q" Floating Logo (34x34 px)
local LogoGui = Instance.new("ScreenGui")
LogoGui.Name = "QuiScriptLogoGui"
LogoGui.ResetOnSpawn = false
LogoGui.IgnoreGuiInset = true
LogoGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
LogoGui.Parent = GuiParent

local LogoBtn = Instance.new("TextButton")
LogoBtn.Name = "QLogo"
LogoBtn.Size = UDim2.new(0, 34, 0, 34)
LogoBtn.Position = UDim2.new(0, 14, 0.42, 0)
LogoBtn.BackgroundColor3 = Color3.fromRGB(20, 22, 29)
LogoBtn.BorderSizePixel = 0
LogoBtn.Text = "Q"
LogoBtn.TextColor3 = Color3.fromRGB(246, 184, 76)
LogoBtn.Font = Enum.Font.GothamBold
LogoBtn.TextSize = 17
LogoBtn.AutoButtonColor = false
LogoBtn.Parent = LogoGui
makeCorner(LogoBtn, 17)
local LogoStroke = makeStroke(LogoBtn, Color3.fromRGB(246, 184, 76), 1.4, 0.15)

-- 10.2 Very Small Compact QuiScript Main Menu (294 x 360 px)
local MainGui = Instance.new("ScreenGui")
MainGui.Name = "QuiScriptGui"
MainGui.ResetOnSpawn = false
MainGui.IgnoreGuiInset = true
MainGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MainGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainWindow"
MainFrame.Size = UDim2.new(0, 294, 0, 360)
MainFrame.Position = UDim2.new(0.5, -147, 0.5, -180)
MainFrame.BackgroundColor3 = Color3.fromRGB(17, 19, 25)
MainFrame.BackgroundTransparency = 0.04
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Parent = MainGui
makeCorner(MainFrame, 9)
makeStroke(MainFrame, Color3.fromRGB(64, 70, 88), 1.1, 0.2)

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 28)
Header.BackgroundColor3 = Color3.fromRGB(23, 26, 35)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
makeCorner(Header, 9)

local HeaderFix = Instance.new("Frame")
HeaderFix.Size = UDim2.new(1, 0, 0, 8)
HeaderFix.Position = UDim2.new(0, 0, 1, -8)
HeaderFix.BackgroundColor3 = Color3.fromRGB(23, 26, 35)
HeaderFix.BorderSizePixel = 0
HeaderFix.Parent = Header

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -94, 1, 0)
TitleLbl.Position = UDim2.new(0, 9, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "QuiScript  ·  VIP"
TitleLbl.TextColor3 = Color3.fromRGB(246, 184, 76)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 12
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local ScanBtn = Instance.new("TextButton")
ScanBtn.Size = UDim2.new(0, 36, 0, 18)
ScanBtn.Position = UDim2.new(1, -84, 0.5, -9)
ScanBtn.BackgroundColor3 = Color3.fromRGB(34, 42, 56)
ScanBtn.Text = "Scan"
ScanBtn.TextColor3 = Color3.fromRGB(246, 184, 76)
ScanBtn.Font = Enum.Font.GothamBold
ScanBtn.TextSize = 9
ScanBtn.BorderSizePixel = 0
ScanBtn.Parent = Header
makeCorner(ScanBtn, 5)

local MiniBtn = Instance.new("TextButton")
MiniBtn.Size = UDim2.new(0, 20, 0, 18)
MiniBtn.Position = UDim2.new(1, -44, 0.5, -9)
MiniBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 50)
MiniBtn.Text = "-"
MiniBtn.TextColor3 = Color3.fromRGB(215, 220, 232)
MiniBtn.Font = Enum.Font.GothamBold
MiniBtn.TextSize = 12
MiniBtn.BorderSizePixel = 0
MiniBtn.Parent = Header
makeCorner(MiniBtn, 5)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 20, 0, 18)
CloseBtn.Position = UDim2.new(1, -22, 0.5, -9)
CloseBtn.BackgroundColor3 = Color3.fromRGB(48, 28, 34)
CloseBtn.Text = "x"
CloseBtn.TextColor3 = Color3.fromRGB(240, 118, 118)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = Header
makeCorner(CloseBtn, 5)

-- 2 Main Tabs: [Main] & [Player]
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -14, 0, 24)
TabBar.Position = UDim2.new(0, 7, 0, 32)
TabBar.BackgroundColor3 = Color3.fromRGB(22, 25, 33)
TabBar.BorderSizePixel = 0
TabBar.Parent = MainFrame
makeCorner(TabBar, 6)

local TabMainBtn = Instance.new("TextButton")
TabMainBtn.Size = UDim2.new(0.5, -3, 1, -4)
TabMainBtn.Position = UDim2.new(0, 2, 0, 2)
TabMainBtn.BackgroundColor3 = Color3.fromRGB(246, 184, 76)
TabMainBtn.Text = "Main"
TabMainBtn.TextColor3 = Color3.fromRGB(18, 20, 26)
TabMainBtn.Font = Enum.Font.GothamBold
TabMainBtn.TextSize = 11
TabMainBtn.BorderSizePixel = 0
TabMainBtn.Parent = TabBar
makeCorner(TabMainBtn, 5)

local TabPlayerBtn = Instance.new("TextButton")
TabPlayerBtn.Size = UDim2.new(0.5, -3, 1, -4)
TabPlayerBtn.Position = UDim2.new(0.5, 1, 0, 2)
TabPlayerBtn.BackgroundColor3 = Color3.fromRGB(28, 31, 42)
TabPlayerBtn.Text = "Player"
TabPlayerBtn.TextColor3 = Color3.fromRGB(170, 178, 196)
TabPlayerBtn.Font = Enum.Font.GothamBold
TabPlayerBtn.TextSize = 11
TabPlayerBtn.BorderSizePixel = 0
TabPlayerBtn.Parent = TabBar
makeCorner(TabPlayerBtn, 5)

local Footer = Instance.new("Frame")
Footer.Size = UDim2.new(1, -14, 0, 20)
Footer.Position = UDim2.new(0, 7, 1, -24)
Footer.BackgroundColor3 = Color3.fromRGB(22, 25, 33)
Footer.BorderSizePixel = 0
Footer.Parent = MainFrame
makeCorner(Footer, 5)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -12, 1, 0)
StatusLbl.Position = UDim2.new(0, 6, 0, 0)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "$0  |  Ready"
StatusLbl.TextColor3 = Color3.fromRGB(165, 174, 194)
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 10
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
StatusLbl.Parent = Footer

local function createTabPage(name, visible)
    local sf = Instance.new("ScrollingFrame")
    sf.Name = name
    sf.Size = UDim2.new(1, -14, 1, -88)
    sf.Position = UDim2.new(0, 7, 0, 60)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = Color3.fromRGB(246, 184, 76)
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible = visible
    sf.Parent = MainFrame
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = sf
    local pad = Instance.new("UIPadding")
    pad.PaddingBottom = UDim.new(0, 6)
    pad.PaddingRight = UDim.new(0, 3)
    pad.Parent = sf
    return sf
end

local PageMain   = createTabPage("MainPage", true)
local PagePlayer = createTabPage("PlayerPage", false)

local function setActiveTab(tabName)
    local isMain = (tabName == "Main")
    PageMain.Visible = isMain
    PagePlayer.Visible = not isMain
    TabMainBtn.BackgroundColor3   = isMain and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(28, 31, 42)
    TabMainBtn.TextColor3         = isMain and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(170, 178, 196)
    TabPlayerBtn.BackgroundColor3 = (not isMain) and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(28, 31, 42)
    TabPlayerBtn.TextColor3       = (not isMain) and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(170, 178, 196)
end

trackConn(TabMainBtn.MouseButton1Click:Connect(function() setActiveTab("Main") end))
trackConn(TabPlayerBtn.MouseButton1Click:Connect(function() setActiveTab("Player") end))
trackConn(ScanBtn.MouseButton1Click:Connect(function() GameBridge.runLiveScan() end))

-- Very Small Mini-GUI Bar
local MiniBar = Instance.new("Frame")
MiniBar.Name = "MiniBar"
MiniBar.Size = UDim2.new(0, 214, 0, 28)
MiniBar.Position = UDim2.new(0.5, -107, 0, 14)
MiniBar.BackgroundColor3 = Color3.fromRGB(17, 19, 25)
MiniBar.BackgroundTransparency = 0.06
MiniBar.BorderSizePixel = 0
MiniBar.Visible = false
MiniBar.Parent = MainGui
makeCorner(MiniBar, 7)
makeStroke(MiniBar, Color3.fromRGB(246, 184, 76), 1, 0.3)

local MiniLayout = Instance.new("UIListLayout")
MiniLayout.FillDirection = Enum.FillDirection.Horizontal
MiniLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
MiniLayout.VerticalAlignment = Enum.VerticalAlignment.Center
MiniLayout.Padding = UDim.new(0, 4)
MiniLayout.Parent = MiniBar

local function makeMiniChip(label, width)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, width, 0, 20)
    b.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
    b.Text = label
    b.TextColor3 = Color3.fromRGB(215, 222, 236)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.BorderSizePixel = 0
    b.Parent = MiniBar
    makeCorner(b, 5)
    return b
end

local MiniFullBtn = makeMiniChip("Open", 42)
local MiniAutoBtn = makeMiniChip("Auto:OFF", 68)
local MiniFlyBtn  = makeMiniChip("Fly", 36)
local MiniClipBtn = makeMiniChip("Clip", 38)

local ToggleRefreshers = {}

local function setMiniGuiMode(enabled)
    State.MiniGuiMode = enabled
    if enabled then
        MainFrame.Visible = false
        MiniBar.Visible = true
    else
        MiniBar.Visible = false
        MainFrame.Visible = true
    end
    if ToggleRefreshers.MiniGuiMode then ToggleRefreshers.MiniGuiMode() end
end

local function toggleMainWindow()
    if State.MiniGuiMode then
        setMiniGuiMode(false)
    else
        MainFrame.Visible = not MainFrame.Visible
    end
    LogoStroke.Color = MainFrame.Visible and Color3.fromRGB(92, 224, 152) or Color3.fromRGB(246, 184, 76)
end

attachDraggable(LogoBtn, LogoBtn, toggleMainWindow)
attachDraggable(Header, MainFrame, nil)
attachDraggable(MiniBar, MiniBar, nil)

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then toggleMainWindow() end
end))

trackConn(MiniBtn.MouseButton1Click:Connect(function() setMiniGuiMode(true) end))
trackConn(CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniBar.Visible = false
    LogoStroke.Color = Color3.fromRGB(246, 184, 76)
end))
trackConn(MiniFullBtn.MouseButton1Click:Connect(function() setMiniGuiMode(false) end))

-- Mobile Fly Pad
local FlyPad = Instance.new("Frame")
FlyPad.Size = UDim2.new(0, 34, 0, 62)
FlyPad.Position = UDim2.new(1, -48, 0.5, -31)
FlyPad.BackgroundTransparency = 1
FlyPad.Visible = false
FlyPad.Parent = MainGui

local FlyLayout = Instance.new("UIListLayout")
FlyLayout.Padding = UDim.new(0, 6)
FlyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
FlyLayout.Parent = FlyPad

local FlyUpBtn = Instance.new("TextButton")
FlyUpBtn.Size = UDim2.new(0, 32, 0, 28)
FlyUpBtn.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
FlyUpBtn.BackgroundTransparency = 0.2
FlyUpBtn.Text = "+"
FlyUpBtn.TextColor3 = Color3.fromRGB(246, 184, 76)
FlyUpBtn.Font = Enum.Font.GothamBold
FlyUpBtn.TextSize = 16
FlyUpBtn.BorderSizePixel = 0
FlyUpBtn.Parent = FlyPad
makeCorner(FlyUpBtn, 8)
makeStroke(FlyUpBtn, Color3.fromRGB(246, 184, 76), 1, 0.4)

local FlyDownBtn = Instance.new("TextButton")
FlyDownBtn.Size = UDim2.new(0, 32, 0, 28)
FlyDownBtn.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
FlyDownBtn.BackgroundTransparency = 0.2
FlyDownBtn.Text = "-"
FlyDownBtn.TextColor3 = Color3.fromRGB(215, 222, 236)
FlyDownBtn.Font = Enum.Font.GothamBold
FlyDownBtn.TextSize = 16
FlyDownBtn.BorderSizePixel = 0
FlyDownBtn.Parent = FlyPad
makeCorner(FlyDownBtn, 8)
makeStroke(FlyDownBtn, Color3.fromRGB(110, 120, 145), 1, 0.4)

trackConn(FlyUpBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then PlayerEngine.FlyUpHeld = true end
end))
trackConn(FlyUpBtn.InputEnded:Connect(function() PlayerEngine.FlyUpHeld = false end))
trackConn(FlyDownBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then PlayerEngine.FlyDownHeld = true end
end))
trackConn(FlyDownBtn.InputEnded:Connect(function() PlayerEngine.FlyDownHeld = false end))

local function addSectionLabel(parent, text, order)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 15)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(132, 142, 164)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.LayoutOrder = order or 1
    lbl.Parent = parent
    return lbl
end

local function addToggleRow(parent, label, stateKey, order, onChanged)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 25)
    row.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
    row.BorderSizePixel = 0
    row.Text = ""
    row.AutoButtonColor = false
    row.LayoutOrder = order or 10
    row.Parent = parent
    makeCorner(row, 5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -46, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(222, 227, 238)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 30, 0, 14)
    pill.Position = UDim2.new(1, -36, 0.5, -7)
    pill.BackgroundColor3 = Color3.fromRGB(44, 48, 62)
    pill.BorderSizePixel = 0
    pill.Parent = row
    makeCorner(pill, 7)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10)
    knob.Position = UDim2.new(0, 2, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(155, 162, 180)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    makeCorner(knob, 5)

    local function refresh()
        local on = State[stateKey] == true
        TweenService:Create(pill, TweenInfo.new(0.14), {
            BackgroundColor3 = on and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(44, 48, 62),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.14), {
            Position = on and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5),
            BackgroundColor3 = on and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(155, 162, 180),
        }):Play()
    end
    ToggleRefreshers[stateKey] = refresh
    refresh()

    trackConn(row.MouseButton1Click:Connect(function()
        State[stateKey] = not State[stateKey]
        refresh()
        if type(onChanged) == "function" then onChanged(State[stateKey]) end
    end))
    return row, refresh
end

--==============================================================================
-- 10.3 MAIN TAB CONTENTS
--==============================================================================
local PlayerDropWrap = Instance.new("Frame")
PlayerDropWrap.Size = UDim2.new(1, 0, 0, 24)
PlayerDropWrap.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
PlayerDropWrap.BorderSizePixel = 0
PlayerDropWrap.ClipsDescendants = true
PlayerDropWrap.LayoutOrder = 1
PlayerDropWrap.Parent = PageMain
makeCorner(PlayerDropWrap, 5)
makeStroke(PlayerDropWrap, Color3.fromRGB(56, 62, 80), 1, 0.35)

local PlayerDropHeader = Instance.new("TextButton")
PlayerDropHeader.Size = UDim2.new(1, 0, 0, 24)
PlayerDropHeader.BackgroundTransparency = 1
PlayerDropHeader.Text = ""
PlayerDropHeader.Parent = PlayerDropWrap

local PlayerDropTitle = Instance.new("TextLabel")
PlayerDropTitle.Size = UDim2.new(1, -28, 1, 0)
PlayerDropTitle.Position = UDim2.new(0, 8, 0, 0)
PlayerDropTitle.BackgroundTransparency = 1
PlayerDropTitle.Text = "Players"
PlayerDropTitle.TextColor3 = Color3.fromRGB(232, 236, 245)
PlayerDropTitle.Font = Enum.Font.GothamMedium
PlayerDropTitle.TextSize = 11
PlayerDropTitle.TextXAlignment = Enum.TextXAlignment.Left
PlayerDropTitle.Parent = PlayerDropHeader

local PlayerDropArrow = Instance.new("TextLabel")
PlayerDropArrow.Size = UDim2.new(0, 14, 0, 14)
PlayerDropArrow.Position = UDim2.new(1, -20, 0.5, -7)
PlayerDropArrow.BackgroundTransparency = 1
PlayerDropArrow.Text = "▾"
PlayerDropArrow.TextColor3 = Color3.fromRGB(246, 184, 76)
PlayerDropArrow.Font = Enum.Font.GothamBold
PlayerDropArrow.TextSize = 10
PlayerDropArrow.Parent = PlayerDropHeader

local PlayerListBox = Instance.new("ScrollingFrame")
PlayerListBox.Size = UDim2.new(1, -8, 0, 108)
PlayerListBox.Position = UDim2.new(0, 4, 0, 26)
PlayerListBox.BackgroundColor3 = Color3.fromRGB(19, 22, 30)
PlayerListBox.BorderSizePixel = 0
PlayerListBox.ScrollBarThickness = 2
PlayerListBox.ScrollBarImageColor3 = Color3.fromRGB(246, 184, 76)
PlayerListBox.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerListBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
PlayerListBox.Parent = PlayerDropWrap
makeCorner(PlayerListBox, 4)

local PLListLayout = Instance.new("UIListLayout")
PLListLayout.Padding = UDim.new(0, 2)
PLListLayout.SortOrder = Enum.SortOrder.LayoutOrder
PLListLayout.Parent = PlayerListBox

local PLPad = Instance.new("UIPadding")
PLPad.PaddingTop = UDim.new(0, 3)
PLPad.PaddingBottom = UDim.new(0, 3)
PLPad.PaddingLeft = UDim.new(0, 3)
PLPad.PaddingRight = UDim.new(0, 3)
PLPad.Parent = PlayerListBox

local playersDropOpen = false
local function setPlayersDropdownOpen(open)
    playersDropOpen = open
    PlayerDropWrap.Size = open and UDim2.new(1, 0, 0, 138) or UDim2.new(1, 0, 0, 24)
    PlayerDropArrow.Text = open and "▴" or "▾"
end

local function rebuildPlayerList()
    for _, c in ipairs(PlayerListBox:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
    local list = Players:GetPlayers()
    PlayerDropTitle.Text = string.format("Players (%d)", #list)
    local order = 1
    for _, plr in ipairs(list) do
        if plr ~= LocalPlayer then
            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, 0, 0, 22)
            row.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
            row.BorderSizePixel = 0
            row.Text = ""
            row.AutoButtonColor = false
            row.LayoutOrder = order
            row.Parent = PlayerListBox
            makeCorner(row, 4)

            local nl = Instance.new("TextLabel")
            nl.Size = UDim2.new(1, -48, 1, 0)
            nl.Position = UDim2.new(0, 6, 0, 0)
            nl.BackgroundTransparency = 1
            nl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
            nl.TextColor3 = Color3.fromRGB(215, 220, 232)
            nl.Font = Enum.Font.GothamMedium
            nl.TextSize = 10
            nl.TextXAlignment = Enum.TextXAlignment.Left
            nl.TextTruncate = Enum.TextTruncate.AtEnd
            nl.Parent = row

            local goBtn = Instance.new("TextButton")
            goBtn.Size = UDim2.new(0, 40, 0, 16)
            goBtn.Position = UDim2.new(1, -43, 0.5, -8)
            goBtn.BackgroundColor3 = Color3.fromRGB(246, 184, 76)
            goBtn.Text = "Go To"
            goBtn.TextColor3 = Color3.fromRGB(18, 20, 26)
            goBtn.Font = Enum.Font.GothamBold
            goBtn.TextSize = 9
            goBtn.BorderSizePixel = 0
            goBtn.Parent = row
            makeCorner(goBtn, 4)

            trackConn(goBtn.MouseButton1Click:Connect(function() PlayerEngine.goToPlayer(plr) end))
            trackConn(row.MouseButton1Click:Connect(function() PlayerEngine.goToPlayer(plr) end))
            order = order + 1
        end
    end
    if order == 1 then
        local emptyLbl = Instance.new("TextLabel")
        emptyLbl.Size = UDim2.new(1, 0, 0, 22)
        emptyLbl.BackgroundTransparency = 1
        emptyLbl.Text = "No other players in server"
        emptyLbl.TextColor3 = Color3.fromRGB(128, 136, 154)
        emptyLbl.Font = Enum.Font.GothamMedium
        emptyLbl.TextSize = 10
        emptyLbl.Parent = PlayerListBox
    end
end

trackConn(PlayerDropHeader.MouseButton1Click:Connect(function()
    rebuildPlayerList()
    setPlayersDropdownOpen(not playersDropOpen)
end))
trackConn(Players.PlayerAdded:Connect(rebuildPlayerList))
trackConn(Players.PlayerRemoving:Connect(function() task.delay(0.2, rebuildPlayerList) end))
rebuildPlayerList()

addSectionLabel(PageMain, "AUTO PLAY & BAKERY", 2)
local _, refreshAutoAll = addToggleRow(PageMain, "Auto Play All (Full Bakery Loop)", "AutoPlayAll", 3, function(on)
    MiniAutoBtn.Text = on and "Auto:ON" or "Auto:OFF"
    MiniAutoBtn.BackgroundColor3 = on and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniAutoBtn.TextColor3 = on and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
    State.StatusText = on and "Auto Play Active" or "Ready"
end)

addToggleRow(PageMain, "Auto Unlock Recipes (High->Low)", "AutoUnlockRecipes", 4)
addToggleRow(PageMain, "Auto Cook (Glistening Perfect)", "AutoCookGlistening", 5)
addToggleRow(PageMain, "Auto Mix (Direct Add, High->Low)", "AutoMix", 6)
addToggleRow(PageMain, "Auto Assembly", "AutoAssembly", 7)
addToggleRow(PageMain, "Auto Put Cook -> Display Case", "AutoDisplayCase", 8)

addSectionLabel(PageMain, "MARKET, ORCHARD & MATCHA", 9)
addToggleRow(PageMain, "Auto Buy All Market Stock", "AutoBuyMarket", 10)
addToggleRow(PageMain, "Auto Collect Fruits (Orchard)", "AutoCollectFruits", 11)
addToggleRow(PageMain, "Auto Do Matcha Job", "AutoMatchaJob", 12)

addSectionLabel(PageMain, "WORKERS, UPGRADES & CASH", 13)
addToggleRow(PageMain, "Auto Assign Workers", "AutoAssignWorkers", 14)
addToggleRow(PageMain, "Auto Switch WS Recipe (Highest)", "AutoSwitchRecipe", 15)
addToggleRow(PageMain, "Auto Upgrade Workers", "AutoUpgradeWorkers", 16)
addToggleRow(PageMain, "Auto Upgrade Items (Needed First)", "AutoUpgradeItems", 17)

-- Auto Hold Money (5k+)
local HoldRow = Instance.new("Frame")
HoldRow.Size = UDim2.new(1, 0, 0, 25)
HoldRow.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
HoldRow.BorderSizePixel = 0
HoldRow.LayoutOrder = 18
HoldRow.Parent = PageMain
makeCorner(HoldRow, 5)

local HoldDot = Instance.new("Frame")
HoldDot.Size = UDim2.new(0, 7, 0, 7)
HoldDot.Position = UDim2.new(0, 6, 0.5, -3.5)
HoldDot.BackgroundColor3 = Color3.fromRGB(75, 82, 100)
HoldDot.BorderSizePixel = 0
HoldDot.Parent = HoldRow
makeCorner(HoldDot, 4)

local HoldToggleBtn = Instance.new("TextButton")
HoldToggleBtn.Size = UDim2.new(1, -100, 1, 0)
HoldToggleBtn.Position = UDim2.new(0, 14, 0, 0)
HoldToggleBtn.BackgroundTransparency = 1
HoldToggleBtn.Text = "Auto Hold Money (5k+)"
HoldToggleBtn.TextColor3 = Color3.fromRGB(222, 227, 238)
HoldToggleBtn.Font = Enum.Font.GothamMedium
HoldToggleBtn.TextSize = 11
HoldToggleBtn.TextXAlignment = Enum.TextXAlignment.Left
HoldToggleBtn.Parent = HoldRow

local HoldModeBtn = Instance.new("TextButton")
HoldModeBtn.Size = UDim2.new(0, 78, 0, 17)
HoldModeBtn.Position = UDim2.new(1, -81, 0.5, -8.5)
HoldModeBtn.BackgroundColor3 = Color3.fromRGB(34, 39, 52)
HoldModeBtn.Text = "Reserve 5k"
HoldModeBtn.TextColor3 = Color3.fromRGB(246, 184, 76)
HoldModeBtn.Font = Enum.Font.GothamBold
HoldModeBtn.TextSize = 9
HoldModeBtn.BorderSizePixel = 0
HoldModeBtn.Parent = HoldRow
makeCorner(HoldModeBtn, 4)

local HOLD_MODES = {
    { Key = "Reserve5k", Label = "Reserve 5k" },
    { Key = "HoldAt5k",  Label = "Hold @ 5k" },
    { Key = "Collect5k", Label = "Collect 5k" },
}

local function updateHoldModeLabel()
    for _, m in ipairs(HOLD_MODES) do
        if m.Key == State.HoldMoneyMode then HoldModeBtn.Text = m.Label return end
    end
    State.HoldMoneyMode = "Reserve5k"
    HoldModeBtn.Text = "Reserve 5k"
end
updateHoldModeLabel()

local function refreshHoldDot()
    HoldDot.BackgroundColor3 = State.AutoHoldMoney and Color3.fromRGB(92, 224, 152) or Color3.fromRGB(75, 82, 100)
end
refreshHoldDot()

trackConn(HoldToggleBtn.MouseButton1Click:Connect(function()
    State.AutoHoldMoney = not State.AutoHoldMoney
    refreshHoldDot()
end))
trackConn(HoldModeBtn.MouseButton1Click:Connect(function()
    local idx = 1
    for i, m in ipairs(HOLD_MODES) do if m.Key == State.HoldMoneyMode then idx = i break end end
    local nxt = HOLD_MODES[(idx % #HOLD_MODES) + 1]
    State.HoldMoneyMode = nxt.Key
    HoldModeBtn.Text = nxt.Label
    persistSettings()
end))

addToggleRow(PageMain, "Auto Expand (In-Game Cash Only)", "AutoExpand", 19)

--==============================================================================
-- 10.4 PLAYER TAB CONTENTS
--==============================================================================
addSectionLabel(PagePlayer, "MOVEMENT & STATS", 1)

local function addStatControl(parent, labelText, minVal, maxVal, defaultVal, order, onApply)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 48)
    box.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
    box.BorderSizePixel = 0
    box.LayoutOrder = order
    box.Parent = parent
    makeCorner(box, 5)

    local topLbl = Instance.new("TextLabel")
    topLbl.Size = UDim2.new(1, -82, 0, 18)
    topLbl.Position = UDim2.new(0, 8, 0, 3)
    topLbl.BackgroundTransparency = 1
    topLbl.Text = labelText .. ": " .. tostring(defaultVal)
    topLbl.TextColor3 = Color3.fromRGB(225, 230, 240)
    topLbl.Font = Enum.Font.GothamMedium
    topLbl.TextSize = 11
    topLbl.TextXAlignment = Enum.TextXAlignment.Left
    topLbl.Parent = box

    local inputBox = Instance.new("TextBox")
    inputBox.Size = UDim2.new(0, 38, 0, 17)
    inputBox.Position = UDim2.new(1, -82, 0, 3)
    inputBox.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
    inputBox.Text = tostring(defaultVal)
    inputBox.TextColor3 = Color3.fromRGB(246, 184, 76)
    inputBox.Font = Enum.Font.GothamBold
    inputBox.TextSize = 10
    inputBox.ClearTextOnFocus = false
    inputBox.BorderSizePixel = 0
    inputBox.Parent = box
    makeCorner(inputBox, 4)

    local setBtn = Instance.new("TextButton")
    setBtn.Size = UDim2.new(0, 34, 0, 17)
    setBtn.Position = UDim2.new(1, -40, 0, 3)
    setBtn.BackgroundColor3 = Color3.fromRGB(246, 184, 76)
    setBtn.Text = "Set"
    setBtn.TextColor3 = Color3.fromRGB(18, 20, 26)
    setBtn.Font = Enum.Font.GothamBold
    setBtn.TextSize = 10
    setBtn.BorderSizePixel = 0
    setBtn.Parent = box
    makeCorner(setBtn, 4)

    local track = Instance.new("TextButton")
    track.Size = UDim2.new(1, -16, 0, 12)
    track.Position = UDim2.new(0, 8, 0, 28)
    track.BackgroundColor3 = Color3.fromRGB(36, 40, 54)
    track.Text = ""
    track.AutoButtonColor = false
    track.BorderSizePixel = 0
    track.Parent = box
    makeCorner(track, 6)

    local fill = Instance.new("Frame")
    local pct = math.clamp((defaultVal - minVal) / math.max(1, maxVal - minVal), 0, 1)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(246, 184, 76)
    fill.BorderSizePixel = 0
    fill.Parent = track
    makeCorner(fill, 6)

    local currentVal = defaultVal
    local function setValue(v, fireApply)
        v = tonumber(v) or currentVal
        v = math.floor(math.clamp(v, minVal, maxVal) + 0.5)
        currentVal = v
        local p = math.clamp((v - minVal) / math.max(1, maxVal - minVal), 0, 1)
        fill.Size = UDim2.new(p, 0, 1, 0)
        topLbl.Text = labelText .. ": " .. tostring(v)
        inputBox.Text = tostring(v)
        if fireApply then onApply(v) end
    end

    local sliding = false
    local function updateFromX(px)
        local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        setValue(minVal + p * (maxVal - minVal), true)
    end

    trackConn(track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = true updateFromX(i.Position.X)
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(i)
        if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(i.Position.X)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end))
    trackConn(setBtn.MouseButton1Click:Connect(function() setValue(inputBox.Text, true) end))
    trackConn(inputBox.FocusLost:Connect(function(enter) if enter then setValue(inputBox.Text, true) end end))

    return { SetValue = setValue }
end

local SpeedCtrl = addStatControl(PagePlayer, "Speed", 16, 300, State.WalkSpeed, 2, function(v)
    State.WalkSpeed = v
    State.SpeedEnabled = true
    if ToggleRefreshers.SpeedEnabled then ToggleRefreshers.SpeedEnabled() end
    applyWalkAndJump()
    persistSettings()
end)
addToggleRow(PagePlayer, "Enable Speed", "SpeedEnabled", 3, function() applyWalkAndJump() end)

local JumpCtrl = addStatControl(PagePlayer, "Jump", 50, 400, State.JumpPower, 4, function(v)
    State.JumpPower = v
    State.JumpEnabled = true
    if ToggleRefreshers.JumpEnabled then ToggleRefreshers.JumpEnabled() end
    applyWalkAndJump()
    persistSettings()
end)
addToggleRow(PagePlayer, "Enable Jump", "JumpEnabled", 5, function() applyWalkAndJump() end)
addToggleRow(PagePlayer, "Infinite Jump", "InfiniteJump", 6)

addSectionLabel(PagePlayer, "FLY & NOCLIP", 7)

local FlyCtrl = addStatControl(PagePlayer, "Fly Speed", 15, 250, State.FlySpeed, 8, function(v)
    State.FlySpeed = v
    persistSettings()
end)

local _, refreshFlyToggle = addToggleRow(PagePlayer, "Fly (WASD + Space/Ctrl)", "FlyEnabled", 9, function(on)
    FlyPad.Visible = on
    if not on then stopManualFly() end
    MiniFlyBtn.BackgroundColor3 = on and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniFlyBtn.TextColor3 = on and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
end)

local _, refreshNoclipToggle = addToggleRow(PagePlayer, "No Clip", "NoClipEnabled", 10, function(on)
    MiniClipBtn.BackgroundColor3 = on and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniClipBtn.TextColor3 = on and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
end)

addToggleRow(PagePlayer, "Very Small Mini-GUI Mode", "MiniGuiMode", 11, function(on)
    setMiniGuiMode(on)
end)

addSectionLabel(PagePlayer, "PLAYER TOOLS (BACKPACK)", 12)

local function addActionBtn(parent, text, accent, order, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 24)
    b.BackgroundColor3 = accent and Color3.fromRGB(34, 42, 56) or Color3.fromRGB(25, 29, 39)
    b.Text = text
    b.TextColor3 = accent and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(222, 227, 238)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.LayoutOrder = order
    b.Parent = parent
    makeCorner(b, 5)
    makeStroke(b, accent and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(54, 60, 76), 1, 0.4)
    trackConn(b.MouseButton1Click:Connect(callback))
    return b
end

addActionBtn(PagePlayer, "+ Give Click TP Tool", true, 13, function() PlayerEngine.giveClickTPTool() end)
addActionBtn(PagePlayer, "+ Give NoClip Tool", true, 14, function() PlayerEngine.giveNoClipTool() end)
addActionBtn(PagePlayer, "+ Give TP Fling Tool", true, 15, function() PlayerEngine.giveTPFlingTool() end)
addActionBtn(PagePlayer, "Reset Player Stats & Close Fly/Clip", false, 16, function()
    State.SpeedEnabled, State.JumpEnabled, State.InfiniteJump, State.FlyEnabled, State.NoClipEnabled = false, false, false, false, false
    State.WalkSpeed, State.JumpPower, State.FlySpeed = 16, 50, 55
    SpeedCtrl.SetValue(16, false)
    JumpCtrl.SetValue(50, false)
    FlyCtrl.SetValue(55, false)
    stopManualFly()
    FlyPad.Visible = false
    local _, _, hum = RealInput.getCharacter()
    if hum then
        hum.WalkSpeed = 16
        if hum.UseJumpPower then hum.JumpPower = 50 else hum.JumpHeight = 7.2 end
    end
    for _, k in ipairs({ "SpeedEnabled", "JumpEnabled", "FlyEnabled", "NoClipEnabled" }) do
        if ToggleRefreshers[k] then ToggleRefreshers[k]() end
    end
    MiniFlyBtn.BackgroundColor3  = Color3.fromRGB(30, 34, 46)
    MiniFlyBtn.TextColor3        = Color3.fromRGB(215, 222, 236)
    MiniClipBtn.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
    MiniClipBtn.TextColor3       = Color3.fromRGB(215, 222, 236)
    persistSettings()
    State.StatusText = "Stats Reset"
end)

trackConn(MiniAutoBtn.MouseButton1Click:Connect(function()
    State.AutoPlayAll = not State.AutoPlayAll
    if refreshAutoAll then refreshAutoAll() end
    MiniAutoBtn.Text = State.AutoPlayAll and "Auto:ON" or "Auto:OFF"
    MiniAutoBtn.BackgroundColor3 = State.AutoPlayAll and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniAutoBtn.TextColor3 = State.AutoPlayAll and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
end))
trackConn(MiniFlyBtn.MouseButton1Click:Connect(function()
    State.FlyEnabled = not State.FlyEnabled
    FlyPad.Visible = State.FlyEnabled
    if not State.FlyEnabled then stopManualFly() end
    if refreshFlyToggle then refreshFlyToggle() end
    MiniFlyBtn.BackgroundColor3 = State.FlyEnabled and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniFlyBtn.TextColor3 = State.FlyEnabled and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
end))
trackConn(MiniClipBtn.MouseButton1Click:Connect(function()
    State.NoClipEnabled = not State.NoClipEnabled
    if refreshNoclipToggle then refreshNoclipToggle() end
    MiniClipBtn.BackgroundColor3 = State.NoClipEnabled and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniClipBtn.TextColor3 = State.NoClipEnabled and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
end))

task.spawn(function()
    while type(_G.QuiScriptStopped) ~= "boolean" or not _G.QuiScriptStopped do
        local cash = GameBridge.getCash()
        local holdTag = State.AutoHoldMoney and ((cash >= State.HoldMoneyTarget) and " [HOLD 5K+]" or " [BUILDING]") or ""
        StatusLbl.Text = string.format("$%s%s  |  %s", tostring(cash), holdTag, tostring(State.StatusText))
        task.wait(0.8)
    end
end)

--==============================================================================
-- 11. STARTUP & CLEAN SHUTDOWN
--==============================================================================
_G.QuiScriptStopped = false
_G.QuiScriptCleanup = function()
    _G.QuiScriptStopped = true
    stopManualFly()
    SmartFlight.cancel()
    for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
    Connections = {}
    pcall(function() LogoGui:Destroy() end)
    pcall(function() MainGui:Destroy() end)
end

GameBridge.scanRemotes(true)
runAutomationCoordinator()

notify(
    CONFIG.SCRIPT_NAME,
    string.format("%s %s loaded for %s (PlaceId: %d). Tap 'Q' to open.", CONFIG.SCRIPT_NAME, CONFIG.VERSION, CONFIG.GAME_NAME, CONFIG.PLACE_ID),
    3.5
)
