--[[
================================================================================
    QuiScript  |  UniversalVIP.lua
    Target Game : Build a Bakery (Baking Community)
    Place ID    : 113450637321433
    Universe ID : 9469309118
================================================================================
    Features:
    - Small draggable "Q" floating logo (tap to toggle QuiScript menu)
    - Very small, compact, draggable QuiScript GUI with Mini-GUI mode
    - 2 Main Tabs: [Main] and [Player]
    - [Main Tab]
        * Very small Players dropdown with down arrow (v) + tap player / Go To TP
        * Master Auto Play All (autonomous full bakery loop)
        * Auto Unlock Recipes (highest to lowest, TP + ingredients + mix + cook)
        * Auto Cook (perfectly cooks to Glistening via live timing-bar hook)
        * Auto Mix (highest to lowest unlocked or locked-to-cook recipes)
        * Auto Assembly (Assembly Bench recipes + perfect ring/knob minigame)
        * Auto Put Cooked Food to Display Case
        * Auto Buy All Ingredients On Stock in Market
        * Auto Collect Fruits (Orchard Pears & Oranges)
        * Auto Do Matcha Job (Shade Nets, Harvest Matcha Leaves, Tea Mill Grind)
        * Auto Assign Workers (Register -> Workstations -> Pantry)
        * Auto Switch Workstation Recipe (highest earning in-stock per station lv)
        * Auto Upgrade Workers (Chef $100 first -> Masterchef $4,000)
        * Auto Upgrade Items (needed progression upgrades first)
        * Auto Hold Money (when reach 5k or above: Reserve / Hold / Collect modes)
        * Auto Expand (strictly uses in-game currency ONLY, never Robux)
    - [Player Tab]
        * Adjustable Speed + Set / Reset
        * Adjustable Jump + Set / Reset
        * Infinite Jump
        * Fly (with adjustable Fly Speed & mobile/PC controls)
        * No Clip
        * Click TP Tool (added to Backpack)
        * NoClip Tool (added to Backpack)
        * TP Fling Tool (added to Backpack)
        * Very Small Mini-GUI toggle
================================================================================
]]

--==============================================================================
-- 1. CONFIGURATION & GAME ID CHECK
--==============================================================================
local CONFIG = {
    SCRIPT_NAME       = "QuiScript",
    FILE_NAME         = "UniversalVIP.lua",
    GAME_NAME         = "Build a Bakery",
    PLACE_ID          = 113450637321433,
    UNIVERSE_ID       = 9469309118,
    STRICT_GAME_CHECK = true,   -- Set false only if testing outside Build a Bakery
    HOLD_MONEY_TARGET = 5000,   -- 5k threshold
    CONFIG_SAVE_FILE  = "QuiScript_UniversalVIP_Config.json",
}

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local StarterGui        = game:GetService("StarterGui")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local function isTargetGame()
    return (game.PlaceId == CONFIG.PLACE_ID) or (game.GameId == CONFIG.UNIVERSE_ID)
end

if CONFIG.STRICT_GAME_CHECK and not isTargetGame() then
    warn(string.format(
        "[QuiScript] Loaded on PlaceId=%s GameId=%s (Expected Build a Bakery PlaceId=%d / GameId=%d). Running in compatible fallback mode.",
        tostring(game.PlaceId),
        tostring(game.GameId),
        CONFIG.PLACE_ID,
        CONFIG.UNIVERSE_ID
    ))
end

-- Clean up previous QuiScript instance if re-executed
if type(_G) == "table" and type(_G.QuiScriptCleanup) == "function" then
    pcall(_G.QuiScriptCleanup)
end

local Connections = {}
local function trackConn(conn)
    if conn then
        table.insert(Connections, conn)
    end
    return conn
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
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

--==============================================================================
-- 2. BUILD A BAKERY KNOWLEDGE BASE (ANALYZED GAME DATA)
--==============================================================================
local TIER_RANK = {
    Easy        = 1,
    Advanced    = 2,
    Hard        = 3,
    VeryHard    = 4,
    Masterpiece = 5,
    Winter      = 3,
}

-- Market Stalls analyzed from Build a Bakery progression & restock tables
local MARKET_STALLS = {
    {
        StallName   = "Buffy's Basics",
        Keywords    = { "buffy", "basic", "basics", "stall1", "market1", "flour" },
        MinRecipes  = 0,
        RestockSec  = 240,
        Items       = {
            { Name = "Flour",  Price = 2, MaxStock = 8 },
            { Name = "Butter", Price = 5, MaxStock = 6 },
        },
    },
    {
        StallName   = "Bunny's Dairy",
        Keywords    = { "bunny", "dairy", "stall2", "market2", "milk" },
        MinRecipes  = 2,
        RestockSec  = 240,
        Items       = {
            { Name = "Milk", Price = 4, MaxStock = 6 },
            { Name = "Egg",  Price = 5, MaxStock = 6 },
        },
    },
    {
        StallName   = "Mochi's Flavors",
        Keywords    = { "mochi", "flavor", "exotic", "stall3", "market3", "chocolate" },
        MinRecipes  = 6,
        RestockSec  = 600,
        Items       = {
            { Name = "Chocolate", Price = 10, MaxStock = 6 },
            { Name = "Apple",     Price = 60, MaxStock = 5 },
            { Name = "Blueberry", Price = 60, MaxStock = 5 },
            { Name = "Lemon",     Price = 60, MaxStock = 5 },
        },
    },
    {
        StallName   = "Hochi's Fruits",
        Keywords    = { "hochi", "fruit", "farmer", "stall4", "market4", "strawberry" },
        MinRecipes  = 10,
        RestockSec  = 1080,
        Items       = {
            { Name = "Banana",       Price = 60,   MaxStock = 4 },
            { Name = "Carrot",       Price = 60,   MaxStock = 4 },
            { Name = "Apricot",      Price = 60,   MaxStock = 4 },
            { Name = "Pumpkin",      Price = 60,   MaxStock = 4 },
            { Name = "Cream Cheese", Price = 300,  MaxStock = 3 },
            { Name = "Strawberry",   Price = 1500, MaxStock = 3 },
        },
    },
    {
        StallName   = "Saffron's Spices",
        Keywords    = { "saffron", "spice", "stall5", "market5", "almond", "coffee", "vanilla" },
        MinRecipes  = 15,
        RestockSec  = 9600,
        Items       = {
            { Name = "Vanilla",  Price = 300,  MaxStock = 4 },
            { Name = "Cinnamon", Price = 300,  MaxStock = 4 },
            { Name = "Almond",   Price = 1500, MaxStock = 3 },
            { Name = "Coffee",   Price = 1500, MaxStock = 3 },
        },
    },
    {
        StallName   = "Ginger's Spice Shop",
        Keywords    = { "ginger", "winter", "holiday", "spiceshop" },
        MinRecipes  = 5,
        RestockSec  = 3600,
        Items       = {
            { Name = "Gingerbread Spice", Price = 200, MaxStock = 8 },
        },
    },
}

-- Ingredient price / source reference (24 standard + seasonal)
local INGREDIENT_INFO = {
    Flour              = { Price = 2,    Source = "Market",  Stall = "Buffy's Basics" },
    Butter             = { Price = 5,    Source = "Market",  Stall = "Buffy's Basics" },
    Milk               = { Price = 4,    Source = "Market",  Stall = "Bunny's Dairy" },
    Egg                = { Price = 5,    Source = "Market",  Stall = "Bunny's Dairy" },
    Chocolate          = { Price = 10,   Source = "Market",  Stall = "Mochi's Flavors" },
    Apple              = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Blueberry          = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Lemon              = { Price = 60,   Source = "Market",  Stall = "Mochi's Flavors" },
    Banana             = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Carrot             = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Apricot            = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    Pumpkin            = { Price = 60,   Source = "Market",  Stall = "Hochi's Fruits" },
    ["Cream Cheese"]   = { Price = 300,  Source = "Market",  Stall = "Hochi's Fruits" },
    Strawberry         = { Price = 1500, Source = "Market",  Stall = "Hochi's Fruits" },
    Vanilla            = { Price = 300,  Source = "Market",  Stall = "Saffron's Spices" },
    Cinnamon           = { Price = 300,  Source = "Market",  Stall = "Saffron's Spices" },
    Almond             = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    ["Almond Flour"]   = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    Coffee             = { Price = 1500, Source = "Market",  Stall = "Saffron's Spices" },
    ["Gingerbread Spice"] = { Price = 200, Source = "Market", Stall = "Ginger's Spice Shop" },
    Starter            = { Price = 1,    Source = "Starter", Stall = "Starter Jar" },
    Pear               = { Price = 300,  Source = "Orchard", Stall = "Orchard" },
    Orange             = { Price = 300,  Source = "Orchard", Stall = "Orchard" },
    Anko               = { Price = 240,  Source = "Garden",  Stall = "Anko Farm" },
    ["Matcha Leaf"]    = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
    ["Matcha Powder"]  = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
    Matcha             = { Price = 500,  Source = "Matcha",  Stall = "Tea Field" },
}

-- Complete Build a Bakery Recipe Catalog (Oven + Assembly Bench + Winter Update)
-- Sorted dynamically by profit/value when selecting highest-to-lowest targets.
local RECIPE_CATALOG = {
    -- MASTERPIECE (Highest earning tier)
    { Name = "Tiramisu",             Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 5300, BakeTime = 900, MixerIngredients = { "Egg", "Milk" }, AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Coffee", Count = 1 } }, Ingredients = { "Egg", "Milk", "Coffee" } },
    { Name = "Strawberry Matcha Cake", Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 5020, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Simple Cake", Count = 3 }, { Item = "Matcha Powder", Count = 1 }, { Item = "Strawberry", Count = 1 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder", "Strawberry" } },
    { Name = "Strawberry Shortcake",  Tier = "Masterpiece", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 4650, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Strawberry" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Strawberry" } },
    { Name = "Matcha Tiramisu",       Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 4300, BakeTime = 900, MixerIngredients = { "Egg", "Milk" }, AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Powder", Count = 1 } }, Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Almond Apricot Cake",   Tier = "Masterpiece", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 4000, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Apricot" }, Ingredients = { "Flour", "Butter", "Egg", "Almond", "Apricot" } },
    { Name = "Panettone",             Tier = "Masterpiece", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 4000, BakeTime = 900, MixerIngredients = { "Starter", "Flour", "Butter", "Egg", "Strawberry" }, Ingredients = { "Starter", "Flour", "Butter", "Egg", "Strawberry" } },
    { Name = "Matcha Mille-Feuille",  Tier = "Masterpiece", Station = "Assembly", Batch = 1, BasePrice = 1860, BakeTime = 900, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Powder", Count = 1 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder" } },
    { Name = "Financier",             Tier = "Masterpiece", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 655, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond" }, Ingredients = { "Flour", "Butter", "Egg", "Almond" } },
    { Name = "Matcha Financier",      Tier = "Masterpiece", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 775, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Matcha Powder" }, Ingredients = { "Flour", "Butter", "Egg", "Almond", "Matcha Powder" } },
    { Name = "Macaron",               Tier = "Masterpiece", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 650, BakeTime = 900, MixerIngredients = { "Egg", "Almond" }, Ingredients = { "Egg", "Almond" } },
    { Name = "Matcha Macaron",        Tier = "Masterpiece", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 760, BakeTime = 900, MixerIngredients = { "Egg", "Almond", "Matcha Powder" }, Ingredients = { "Egg", "Almond", "Matcha Powder" } },

    -- VERY HARD
    { Name = "Pear Charlotte",        Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 3200, BakeTime = 405, MixerIngredients = { "Egg" }, AssemblyInputs = { { Item = "Madeleine", Count = 6 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Pear", Count = 2 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla", "Pear" } },
    { Name = "Jasmine Matcha Egg Tart", Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 537, BakeTime = 405, MixerIngredients = { "Egg", "Milk" }, AssemblyInputs = { { Item = "Matcha Egg Tart", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Matcha Leaf", Count = 1 } }, Ingredients = { "Egg", "Milk", "Matcha Powder", "Matcha Leaf" } },
    { Name = "Matcha Cheesecake",     Tier = "VeryHard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 1200, BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Cream Cheese", "Matcha Powder" }, Ingredients = { "Egg", "Milk", "Cream Cheese", "Matcha Powder" } },
    { Name = "Cheesecake",            Tier = "VeryHard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 700, BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Cream Cheese" }, Ingredients = { "Egg", "Milk", "Cream Cheese" } },
    { Name = "Sourdough Brioche",     Tier = "VeryHard", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 1200, BakeTime = 405, MixerIngredients = { "Starter", "Flour", "Butter", "Egg" }, Ingredients = { "Starter", "Flour", "Butter", "Egg" } },
    { Name = "Napoleon Cake",         Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1590, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Vanilla", Count = 1 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Wedding Cake",          Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1560, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Simple Cake", Count = 3 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Orange Cream Bars",     Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1500, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Simple Cake", Count = 1 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Orange", Count = 1 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Orange" } },
    { Name = "Mille-Feuille",         Tier = "VeryHard", Station = "Assembly", Batch = 1, BasePrice = 1300, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, AssemblyInputs = { { Item = "Puff Sheet", Count = 3 }, { Item = "Custard", Count = 1 }, { Item = "Chocolate", Count = 1 } }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" } },
    { Name = "Cream Puff",            Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 300, BakeTime = 405, MixerIngredients = { "Egg" }, AssemblyInputs = { { Item = "Choux Puff", Count = 6 }, { Item = "Whipped Peaks", Count = 1 }, { Item = "Vanilla", Count = 1 } }, Ingredients = { "Flour", "Butter", "Milk", "Egg", "Vanilla" } },
    { Name = "Eclair",                Tier = "VeryHard", Station = "Assembly", Batch = 6, BasePrice = 242, BakeTime = 405, MixerIngredients = { "Egg", "Milk" }, AssemblyInputs = { { Item = "Choux Puff", Count = 6 }, { Item = "Custard", Count = 1 }, { Item = "Chocolate", Count = 1 } }, Ingredients = { "Flour", "Butter", "Milk", "Egg", "Chocolate" } },
    { Name = "Matcha Purin",          Tier = "VeryHard", Station = "Oven", Pan = "Ramekin", Batch = 4, BasePrice = 419, BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Matcha Powder" }, Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Rose Pear Tart",        Tier = "VeryHard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 379, BakeTime = 405, MixerIngredients = { "Flour", "Butter", "Pear" }, Ingredients = { "Flour", "Butter", "Pear" } },
    { Name = "Danish",                Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 290, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Cream Cheese" }, Ingredients = { "Flour", "Milk", "Butter", "Cream Cheese" } },
    { Name = "Matcha Egg Tart",       Tier = "VeryHard", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 274, BakeTime = 405, MixerIngredients = { "Egg", "Milk", "Matcha Powder" }, Ingredients = { "Egg", "Milk", "Matcha Powder" } },
    { Name = "Melon Pan",             Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 247, BakeTime = 405, MixerIngredients = { "Flour", "Butter", "Vanilla" }, Ingredients = { "Flour", "Butter", "Vanilla" } },
    { Name = "Madeleine",             Tier = "VeryHard", Station = "Oven", Pan = "Madeleine Mold", Batch = 6, BasePrice = 243, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Blondie",               Tier = "VeryHard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 243, BakeTime = 405, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Vanilla" } },
    { Name = "Cinnamon Bun",          Tier = "VeryHard", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 213, BakeTime = 405, MixerIngredients = { "Flour", "Cinnamon" }, Ingredients = { "Flour", "Cinnamon" } },

    -- HARD
    { Name = "Lattice Peony Mooncake", Tier = "Hard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 156, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Anko" }, Ingredients = { "Flour", "Butter", "Anko" } },
    { Name = "Apple Pie",             Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apple" }, Ingredients = { "Flour", "Butter", "Apple" } },
    { Name = "Banana Bread",          Tier = "Hard", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Banana" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Banana" } },
    { Name = "Blueberry Pie",         Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Blueberry", "Milk" }, Ingredients = { "Flour", "Butter", "Blueberry", "Milk" } },
    { Name = "Carrot Cake",           Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" } },
    { Name = "Lemon Loaf",            Tier = "Hard", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Lemon" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Lemon" } },
    { Name = "Lemon Meringue Pie",    Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Lemon", "Milk" }, Ingredients = { "Flour", "Butter", "Lemon", "Milk" } },
    { Name = "Pumpkin Pie",           Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 450, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Pumpkin", "Milk" }, Ingredients = { "Flour", "Butter", "Pumpkin", "Milk" } },
    { Name = "Pound Cake",            Tier = "Hard", Station = "Oven", Pan = "Pound Pan", Batch = 1, BasePrice = 413, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Apricot Tart",          Tier = "Hard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 116, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apricot" }, Ingredients = { "Flour", "Butter", "Apricot" } },
    { Name = "Blueberry Tart",        Tier = "Hard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 116, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Blueberry" }, Ingredients = { "Flour", "Butter", "Blueberry" } },
    { Name = "Lemon Tart",            Tier = "Hard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 116, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Lemon" }, Ingredients = { "Flour", "Butter", "Lemon" } },
    { Name = "Chocolate Tart",        Tier = "Hard", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 104, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Chocolate" }, Ingredients = { "Flour", "Butter", "Chocolate" } },
    { Name = "Mochi",                 Tier = "Hard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 104, BakeTime = 105, MixerIngredients = { "Egg", "Milk", "Anko" }, Ingredients = { "Egg", "Milk", "Anko" } },
    { Name = "Matcha Mochi",          Tier = "Hard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 165, BakeTime = 105, MixerIngredients = { "Egg", "Milk", "Anko", "Matcha Powder" }, Ingredients = { "Egg", "Milk", "Anko", "Matcha Powder" } },
    { Name = "Anpan",                 Tier = "Hard", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 101, BakeTime = 105, MixerIngredients = { "Flour", "Anko" }, Ingredients = { "Flour", "Anko" } },
    { Name = "Matcha Bread",          Tier = "Hard", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 1400, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Matcha Powder" } },
    { Name = "Puff Sheet",            Tier = "Hard", Station = "Oven", Pan = "Cake Pan", Batch = 3, BasePrice = 72, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter" }, Ingredients = { "Flour", "Milk", "Butter" } },
    { Name = "Brownie",               Tier = "Hard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 71, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Chocolate" } },
    { Name = "Pain au Chocolat",      Tier = "Hard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 70, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Chocolate" }, Ingredients = { "Flour", "Milk", "Butter", "Chocolate" } },
    { Name = "Croissant",             Tier = "Hard", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 68, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Milk" }, Ingredients = { "Flour", "Butter", "Milk" } },
    { Name = "Sourdough Bagels",      Tier = "Hard", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 68, BakeTime = 105, MixerIngredients = { "Starter", "Flour", "Butter", "Egg" }, Ingredients = { "Starter", "Flour", "Butter", "Egg" } },
    { Name = "Choux Puff",            Tier = "Hard", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 60, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Milk", "Egg", "Egg" }, Ingredients = { "Flour", "Butter", "Milk", "Egg" } },

    -- ADVANCED (Best Workstation loops: Chocolate Chip Cookies, Pastel de Nata, Baked Custard, Simple Cake, Muffin)
    { Name = "Chocolate Chip Cookies", Tier = "Advanced", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 25, BakeTime = 30, MixerIngredients = { "Flour", "Butter", "Chocolate" }, Ingredients = { "Flour", "Butter", "Chocolate" } },
    { Name = "Pastel de Nata",        Tier = "Advanced", Station = "Oven", Pan = "Tart Tin", Batch = 6, BasePrice = 26, BakeTime = 30, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Baked Custard",         Tier = "Advanced", Station = "Oven", Pan = "Ramekin", Batch = 4, BasePrice = 24, BakeTime = 30, MixerIngredients = { "Egg", "Milk" }, Ingredients = { "Egg", "Milk" } },
    { Name = "Carrot Muffin",         Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 32, BakeTime = 30, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Carrot" } },
    { Name = "Muffin",                Tier = "Advanced", Station = "Oven", Pan = "Muffin Tin", Batch = 6, BasePrice = 20, BakeTime = 30, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Simple Cake",           Tier = "Advanced", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 125, BakeTime = 30, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },
    { Name = "Waffle",                Tier = "Advanced", Station = "Oven", Pan = "Waffle Iron", Batch = 1, BasePrice = 125, BakeTime = 30, MixerIngredients = { "Flour", "Milk", "Butter", "Egg" }, Ingredients = { "Flour", "Milk", "Butter", "Egg" } },

    -- EASY (Fast 6s loops)
    { Name = "Sourdough Scones",      Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 10, BakeTime = 6, MixerIngredients = { "Starter", "Flour", "Butter" }, Ingredients = { "Starter", "Flour", "Butter" } },
    { Name = "Buns",                  Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 8, BakeTime = 6, MixerIngredients = { "Flour", "Milk", "Butter" }, Ingredients = { "Flour", "Milk", "Butter" } },
    { Name = "Animal Cookies",        Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 8, BakeTime = 6, MixerIngredients = { "Starter", "Butter" }, Ingredients = { "Starter", "Butter" } },
    { Name = "Bread Loaf",            Tier = "Easy", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 30, BakeTime = 6, MixerIngredients = { "Flour" }, Ingredients = { "Flour" } },
    { Name = "Cookie",                Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 7, BakeTime = 6, MixerIngredients = { "Flour", "Butter" }, Ingredients = { "Flour", "Butter" } },
    { Name = "Flat Bread",            Tier = "Easy", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 5, BakeTime = 6, MixerIngredients = { "Flour" }, Ingredients = { "Flour" } },

    -- WINTER / SEASONAL UPDATE RECIPES
    { Name = "Gingerbread Cottage",   Tier = "Winter", Station = "Assembly", Batch = 1, BasePrice = 1800, BakeTime = 405, MixerIngredients = { "Egg" }, AssemblyInputs = { { Item = "Gingerbread Sheet", Count = 3 }, { Item = "Gingerbread People", Count = 1 }, { Item = "Whipped Peaks", Count = 1 } }, Ingredients = { "Flour", "Butter", "Gingerbread Spice", "Egg" } },
    { Name = "Christmas Fruitcake",   Tier = "Winter", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 950, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Apple", "Apricot" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Apple", "Apricot" } },
    { Name = "Cinnamon Almond Bars",  Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 210, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Cinnamon" }, Ingredients = { "Flour", "Butter", "Egg", "Almond", "Cinnamon" } },
    { Name = "Linzer Cookies",        Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 205, BakeTime = 900, MixerIngredients = { "Flour", "Butter", "Egg", "Almond", "Blueberry" }, Ingredients = { "Flour", "Butter", "Egg", "Almond", "Blueberry" } },
    { Name = "Galette des Rois",      Tier = "Winter", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 650, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Vanilla" }, Ingredients = { "Flour", "Milk", "Butter", "Vanilla" } },
    { Name = "Apple Strudel",         Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 4, BasePrice = 180, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Apple", "Cinnamon" }, Ingredients = { "Flour", "Milk", "Butter", "Apple", "Cinnamon" } },
    { Name = "Rosca de Reyes",        Tier = "Winter", Station = "Oven", Pan = "Cake Pan", Batch = 1, BasePrice = 520, BakeTime = 105, MixerIngredients = { "Flour", "Orange", "Pear" }, Ingredients = { "Flour", "Orange", "Pear" } },
    { Name = "Mince Pie",             Tier = "Winter", Station = "Oven", Pan = "Tart Tin", Batch = 4, BasePrice = 150, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Apple" }, Ingredients = { "Flour", "Butter", "Apple" } },
    { Name = "Snickerdoodles",        Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 80, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Cinnamon" }, Ingredients = { "Flour", "Butter", "Cinnamon" } },
    { Name = "Gingerbread Loaf",      Tier = "Winter", Station = "Oven", Pan = "Loaf Pan", Batch = 1, BasePrice = 360, BakeTime = 105, MixerIngredients = { "Flour", "Milk", "Butter", "Egg", "Gingerbread Spice" }, Ingredients = { "Flour", "Milk", "Butter", "Egg", "Gingerbread Spice" } },
    { Name = "Gingerbread Sheet",     Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 3, BasePrice = 95, BakeTime = 105, MixerIngredients = { "Flour", "Butter", "Gingerbread Spice" }, Ingredients = { "Flour", "Butter", "Gingerbread Spice" } },
    { Name = "Gingerbread People",    Tier = "Winter", Station = "Oven", Pan = "Baking Tray", Batch = 6, BasePrice = 45, BakeTime = 6, MixerIngredients = { "Flour", "Gingerbread Spice" }, Ingredients = { "Flour", "Gingerbread Spice" } },
}

-- Precompute BatchProfit & ProfitPerMinute for fast ranking (highest to lowest)
for _, r in ipairs(RECIPE_CATALOG) do
    r.TierRank = TIER_RANK[r.Tier] or 1
    local cost = 0
    for _, ing in ipairs(r.Ingredients) do
        local info = INGREDIENT_INFO[ing]
        cost = cost + (info and info.Price or 5)
    end
    r.EstCost        = cost
    r.BatchGross     = r.BasePrice * (r.Batch or 1)
    r.BatchProfit    = math.max(1, r.BatchGross - cost)
    r.ProfitPerMin   = r.BatchProfit / math.max(0.1, (r.BakeTime or 30) / 60)
end

-- Smart progression upgrade priority order ("upgrade the things that is needed first")
-- Evaluated in strict priority order based on Build a Bakery bottlenecks & unlocks.
local UPGRADE_PRIORITY_RULES = {
    -- Priority 1: Cash Register Lv.2 ($50) -> enables cashier worker & $1,200 vault
    { Priority = 1,  StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 2, EstCost = 50,    MinDiscoveries = 0,  Reason = "Register Lv2 (Cashier)" },
    -- Priority 2: Display Case Lv.2 ($75) -> prevents oven clog (4 -> 6 slots)
    { Priority = 2,  StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 2, EstCost = 75,    MinDiscoveries = 0,  Reason = "Display Case Lv2" },
    -- Priority 3: First Oven Lv.2 ($400) -> 1.5x speed multiplier
    { Priority = 3,  StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 2, EstCost = 400,   MinDiscoveries = 0,  MaxStationIndex = 1, Reason = "Oven #1 Lv2 (1.5x)" },
    -- Priority 4: Mixer Lv.2 & Lv.3 ($75 / $350) -> 3 & 4 ingredient doughs/batters
    { Priority = 4,  StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 3, EstCost = 425,   MinDiscoveries = 2,  Reason = "Mixer Lv3 (4 slots)" },
    -- Priority 5: Workstation Lv.2 ($500) -> Advanced 10s worker loops
    { Priority = 5,  StationPattern = { "workstation", "helperstation", "workerstation" },                TargetLevel = 2, EstCost = 500,   MinDiscoveries = 10, Reason = "Workstation Lv2" },
    -- Priority 6: Cash Register Lv.3 ($500) & Display Case Lv.3 ($300)
    { Priority = 6,  StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 3, EstCost = 500,  MinDiscoveries = 6,  Reason = "Register Lv3 ($4k)" },
    { Priority = 7,  StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 3, EstCost = 300,  MinDiscoveries = 6,  Reason = "Display Case Lv3" },
    -- Priority 8: Oven Lv.3 ($2,000) -> 2x speed & 2 doughs at once
    { Priority = 8,  StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 3, EstCost = 2000,  MinDiscoveries = 8,  Reason = "Oven Lv3 (2x / 2x batch)" },
    -- Priority 9: Mixer Lv.4 ($1,500) -> 5 ingredients (Very Hard / Masterpiece doughs)
    { Priority = 9,  StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 4, EstCost = 1500,  MinDiscoveries = 12, Reason = "Mixer Lv4 (5 slots)" },
    -- Priority 10: Workstation Lv.3 ($2,000) & Lv.4 ($6,000) & Lv.5 ($15,000)
    { Priority = 10, StationPattern = { "workstation", "helperstation", "workerstation" },                TargetLevel = 5, EstCost = 23500, MinDiscoveries = 15, Reason = "Workstation Max" },
    -- Priority 11: Assembly Bench Lv.2-5 (if owned & 25+ recipes)
    { Priority = 11, StationPattern = { "assemblybench", "assembly_bench", "assembly", "atelier" },       TargetLevel = 5, EstCost = 2000,  MinDiscoveries = 25, Reason = "Assembly Bench" },
    -- Priority 12: Oven Lv.4 ($10,000) -> 2.25x speed & 3 doughs at once
    { Priority = 12, StationPattern = { "oven", "furnace", "bakeroven" },                                 TargetLevel = 4, EstCost = 10000, MinDiscoveries = 20, Reason = "Oven Lv4 (2.25x / 3x)" },
    -- Priority 13: Mixer Lv.5 ($4,000) -> 6 ingredients
    { Priority = 13, StationPattern = { "mixer", "doughmixer", "mixing" },                                TargetLevel = 5, EstCost = 4000,  MinDiscoveries = 25, Reason = "Mixer Lv5 (6 slots)" },
    -- Priority 14: Cash Register Lv.4 ($5,000) & Display Case Lv.4 ($5,000)
    { Priority = 14, StationPattern = { "cashregister", "cash_register", "register", "checkout", "till" }, TargetLevel = 4, EstCost = 5000, MinDiscoveries = 15, Reason = "Register Lv4 ($10k)" },
    { Priority = 15, StationPattern = { "displaycase", "display_case", "display", "counter", "showcase" }, TargetLevel = 4, EstCost = 5000, MinDiscoveries = 15, Reason = "Display Case Lv4" },
    -- Priority 16: Pantry Lv.2-6 & Matcha Mill Lv.2-4
    { Priority = 16, StationPattern = { "pantry", "storage", "shelf" },                                   TargetLevel = 6, EstCost = 1500,  MinDiscoveries = 15, Reason = "Pantry Auto-Restock" },
    { Priority = 17, StationPattern = { "matchamill", "tea_mill", "teamill", "mill" },                    TargetLevel = 4, EstCost = 1500,  MinDiscoveries = 25, Reason = "Matcha Mill Speed" },
}

-- New Equipment Purchase Priority (when player doesn't own them yet)
local EQUIPMENT_PURCHASE_PRIORITY = {
    { Name = "Assembly Bench",   Keywords = { "assembly bench", "assemblybench", "assembly" }, Cost = 1000, MinDiscoveries = 25, Shop = "Atelier" },
    { Name = "2nd Oven",         Keywords = { "oven" },                                        Cost = 250,  MinDiscoveries = 2,  MaxOwned = 2, Shop = "Market" },
    { Name = "Workstation",      Keywords = { "workstation" },                                 Cost = 200,  MinDiscoveries = 10, MaxOwned = 3, Shop = "Market" },
    { Name = "Pantry",           Keywords = { "pantry" },                                      Cost = 500,  MinDiscoveries = 15, MaxOwned = 1, Shop = "Market" },
    { Name = "3rd Oven",         Keywords = { "oven" },                                        Cost = 1250, MinDiscoveries = 6,  MaxOwned = 3, Shop = "Market" },
    { Name = "2nd Workstation",  Keywords = { "workstation" },                                 Cost = 1500, MinDiscoveries = 15, MaxOwned = 2, Shop = "Market" },
}

--==============================================================================
-- 3. EXECUTOR & PLATFORM COMPATIBILITY HELPERS
--==============================================================================
local Compat = {}

function Compat.getGuiParent()
    local candidates = {}
    if type(gethui) == "function" then
        local ok, hui = safeCall(gethui)
        if ok and hui then table.insert(candidates, hui) end
    end
    if type(gethui) ~= "function" and type(get_hidden_gui) == "function" then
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
            if ok then
                return parent
            end
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

function Compat.firePrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then
        return false
    end
    if type(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then return true end
    end
    local okHold = pcall(function()
        local oldHold = prompt.HoldDuration
        prompt.HoldDuration = 0
        prompt:InputHoldBegin()
        task.wait(0.05)
        prompt:InputHoldEnd()
        prompt.HoldDuration = oldHold
    end)
    return okHold
end

function Compat.clickScreen()
    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return true end
    end
    local okVim, vim = safeCall(function() return game:GetService("VirtualInputManager") end)
    if okVim and vim then
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local cx, cy = vp.X * 0.5, vp.Y * 0.5
        local ok = pcall(function()
            vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
        if ok then return true end
    end
    return false
end

function Compat.sendKey(keyCode, holdSec)
    local okVim, vim = safeCall(function() return game:GetService("VirtualInputManager") end)
    if not (okVim and vim) then return false end
    return pcall(function()
        vim:SendKeyEvent(true, keyCode, false, game)
        if holdSec and holdSec > 0 then
            task.wait(holdSec)
        end
        vim:SendKeyEvent(false, keyCode, false, game)
    end)
end

function Compat.savePrefs(tbl)
    if type(writefile) == "function" then
        safeCall(function()
            writefile(CONFIG.CONFIG_SAVE_FILE, HttpService:JSONEncode(tbl))
        end)
    end
end

function Compat.loadPrefs()
    if type(readfile) == "function" and type(isfile) == "function" then
        local okExists, exists = safeCall(isfile, CONFIG.CONFIG_SAVE_FILE)
        if okExists and exists then
            local okRead, raw = safeCall(readfile, CONFIG.CONFIG_SAVE_FILE)
            if okRead and type(raw) == "string" and #raw > 0 then
                local okDec, decoded = safeCall(HttpService.JSONDecode, HttpService, raw)
                if okDec and type(decoded) == "table" then
                    return decoded
                end
            end
        end
    end
    return nil
end

--==============================================================================
-- 4. LIVE GAME BRIDGE & RUNTIME ANALYZER
--==============================================================================
local GameBridge = {
    Remotes = {},
    RemoteCacheTime = 0,
}

local function normalizeText(s)
    if s == nil then return "" end
    return tostring(s):lower():gsub("[^%w]", "")
end

local function matchesAnyKeyword(name, keywords)
    local norm = normalizeText(name)
    if norm == "" then return false end
    for _, kw in ipairs(keywords) do
        if norm:find(normalizeText(kw), 1, true) then
            return true
        end
    end
    return false
end

function GameBridge.scanRemotes(force)
    local now = os.clock()
    if not force and (now - GameBridge.RemoteCacheTime) < 12 and next(GameBridge.Remotes) ~= nil then
        return GameBridge.Remotes
    end
    GameBridge.RemoteCacheTime = now

    local buckets = {
        Buy        = {},
        Mix        = {},
        Cook       = {},
        CookResult = {},
        Assemble   = {},
        Display    = {},
        Upgrade    = {},
        Worker     = {},
        SetRecipe  = {},
        Collect    = {},
        Claim      = {},
        Expand     = {},
        Matcha     = {},
        Fruit      = {},
        Teleport   = {},
    }

    local patterns = {
        CookResult = { "bakeresult", "cookresult", "minigame", "finishbake", "bakehit", "ovenresult", "timing", "glistening" },
        Assemble   = { "assemble", "assembly", "benchcraft", "assemblehit" },
        Mix        = { "mixer", "mixdough", "startmix", "mixingredient", "mix" },
        Cook       = { "bake", "cook", "startoven", "loadoven", "putoven", "oven" },
        Buy        = { "buyingredient", "buystall", "purchaseitem", "marketbuy", "shopbuy", "buyitem", "purchase", "buy" },
        Display    = { "displaycase", "stockdisplay", "putdisplay", "placetodisplay", "display", "stock" },
        SetRecipe  = { "setrecipe", "selectrecipe", "workstationrecipe", "changerecipe", "assignrecipe" },
        Worker     = { "promote", "upgradehelper", "upgradeworker", "assignhelper", "assignworker", "hirehelper", "hire", "mail", "worker", "helper" },
        Upgrade    = { "upgradestation", "upgrademachine", "upgradefurniture", "upgradeitem", "upgrade" },
        Claim      = { "claimrecipe", "recipereward", "claimreward", "claim" },
        Collect    = { "collectcash", "register", "checkout", "tipjar", "collectmoney", "collect" },
        Expand     = { "expandpatio", "expandbakery", "expandplot", "expand" },
        Matcha     = { "matcha", "teamill", "grind", "shadenet", "harvestleaf", "jerry" },
        Fruit      = { "orchard", "pickfruit", "harvestfruit", "collectfruit", "pear", "orange" },
        Teleport   = { "teleport", "markettp", "areatp", "gotoarea" },
    }

    local roots = { ReplicatedStorage }
    local wsRemotes = Workspace:FindFirstChild("Remotes")
    if wsRemotes then table.insert(roots, wsRemotes) end

    for _, root in ipairs(roots) do
        for _, desc in ipairs(root:GetDescendants()) do
            if desc:IsA("RemoteEvent") or desc:IsA("RemoteFunction") then
                local n = desc.Name
                for bucketName, kws in pairs(patterns) do
                    if matchesAnyKeyword(n, kws) then
                        table.insert(buckets[bucketName], desc)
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
        local ok = pcall(function() remote:FireServer(table.unpack(args)) end)
        return ok
    elseif remote:IsA("RemoteFunction") then
        local ok = pcall(function() return remote:InvokeServer(table.unpack(args)) end)
        return ok
    end
    return false
end

function GameBridge.getCharacter()
    local char = LocalPlayer.Character
    if not char or not char.Parent then return nil, nil, nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return nil, nil, nil end
    return char, hrp, hum
end

function GameBridge.teleportToCFrame(cf, settleTime)
    local _, hrp = GameBridge.getCharacter()
    if not hrp then return false end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.CFrame = cf + Vector3.new(0, 3.2, 0)
    if settleTime and settleTime > 0 then
        task.wait(settleTime)
    else
        task.wait(0.22)
    end
    return true
end

function GameBridge.getBasePart(target)
    if not target then return nil end
    if target:IsA("BasePart") then return target end
    if target:IsA("ProximityPrompt") then
        if target.Parent and target.Parent:IsA("BasePart") then
            return target.Parent
        elseif target.Parent and target.Parent:IsA("Attachment") and target.Parent.Parent then
            return target.Parent.Parent:IsA("BasePart") and target.Parent.Parent or target.Parent.Parent:FindFirstChildWhichIsA("BasePart", true)
        end
        return target:FindFirstAncestorWhichIsA("BasePart")
    end
    if target:IsA("Model") then
        return target.PrimaryPart or target:FindFirstChild("HumanoidRootPart") or target:FindFirstChildWhichIsA("BasePart", true)
    end
    return target:FindFirstChildWhichIsA("BasePart", true)
end

-- Strictly verify whether a UI string or instance represents in-game currency (NEVER Robux)
function GameBridge.isInGameCurrencyText(text)
    local lower = tostring(text or ""):lower()
    if lower == "" then return false end
    -- Hard block any Robux / GamePass / Developer Product purchase
    if lower:find("robux", 1, true)
        or lower:find("r$", 1, true)
        or lower:find("gamepass", 1, true)
        or lower:find("game pass", 1, true)
        or lower:find("devproduct", 1, true)
        or lower:find("developer product", 1, true)
        or lower:find("real money", 1, true)
        or lower:find("buy with robux", 1, true)
    then
        return false
    end
    return true
end

function GameBridge.extractCashCost(text)
    local s = tostring(text or "")
    if not GameBridge.isInGameCurrencyText(s) then
        return nil
    end
    local lower = s:lower()
    -- Match shorthand like 120k, 500k, 1.5k, 5000, $120,000
    local kNum = lower:match("%$%s*([%d%.]+)%s*k") or lower:match("([%d%.]+)%s*k%s*coins?") or lower:match("([%d%.]+)%s*k%s*cash")
    if kNum then
        local v = tonumber(kNum)
        if v and v > 0 then
            return math.floor(v * 1000 + 0.5)
        end
    end
    local rawNum = s:match("%$%s*([%d,]+)") or s:match("([%d,]+)%s*[Cc]ash") or s:match("([%d,]+)%s*[Cc]oins?") or s:match("([%d,]+)%s*[Bb]ucks?")
    if rawNum then
        local cleaned = rawNum:gsub(",", "")
        local v = tonumber(cleaned)
        if v and v >= 0 then
            return math.floor(v)
        end
    end
    return nil
end

-- Safely click a GuiButton ONLY if neither its text nor any ancestor/descendant text mentions Robux
function GameBridge.safeClickGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
    local label = btn.Name
    if btn:IsA("TextButton") then
        label = label .. " " .. btn.Text
    end
    for _, d in ipairs(btn:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            label = label .. " " .. d.Text
        end
    end
    if not GameBridge.isInGameCurrencyText(label) then
        return false
    end
    local ok = false
    if type(getconnections) == "function" then
        local okConn, conns = safeCall(getconnections, btn.Activated)
        if okConn and type(conns) == "table" and #conns > 0 then
            for _, c in ipairs(conns) do
                if type(c.Function) == "function" then
                    pcall(c.Function)
                    ok = true
                end
            end
        end
        local okMB, mConns = safeCall(getconnections, btn.MouseButton1Click)
        if okMB and type(mConns) == "table" and #mConns > 0 then
            for _, c in ipairs(mConns) do
                if type(c.Function) == "function" then
                    pcall(c.Function)
                    ok = true
                end
            end
        end
    end
    if not ok then
        local cam = Workspace.CurrentCamera
        if cam then
            local pos = btn.AbsolutePosition + (btn.AbsoluteSize * 0.5)
            local okVim, vim = safeCall(function() return game:GetService("VirtualInputManager") end)
            if okVim and vim then
                ok = pcall(function()
                    vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
                    task.wait(0.03)
                    vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
                end)
            end
        end
    end
    return ok
end

-- Read player's live in-game Cash/Coins from leaderstats, attributes, or HUD
function GameBridge.getCash()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        local priorityNames = { "Cash", "Money", "Coins", "Bucks", "Balance", "Gold", "Currency", "Dollars" }
        for _, cname in ipairs(priorityNames) do
            local valObj = ls:FindFirstChild(cname)
            if valObj and (valObj:IsA("IntValue") or valObj:IsA("NumberValue") or valObj:IsA("StringValue")) then
                local n = tonumber(tostring(valObj.Value):gsub("[%$, ]", ""))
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
        if type(v) == "number" then
            return v
        end
    end
    -- Fallback: inspect HUD cash label
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text and #d.Text < 24 then
                local t = d.Text
                if t:find("^%s*%$[%d,%.]+%s*[kKmM]?%s*$") then
                    local parsed = GameBridge.extractCashCost(t)
                    if parsed and parsed > 0 then
                        return parsed
                    end
                end
            end
        end
    end
    return 0
end

-- Read discovered recipe names & count from PlayerGui / Attributes / Plot RecipeBook
function GameBridge.getDiscoveredRecipes()
    local discovered = {}
    local count = 0

    -- Check LocalPlayer attributes first
    local attrCount = LocalPlayer:GetAttribute("RecipesDiscovered") or LocalPlayer:GetAttribute("DiscoveredRecipes") or LocalPlayer:GetAttribute("DiscoveryCount")
    if type(attrCount) == "number" then
        count = attrCount
    end

    local tableAttr = LocalPlayer:GetAttribute("DiscoveredRecipes") or LocalPlayer:GetAttribute("UnlockedRecipes")
    if type(tableAttr) == "string" then
        local ok, dec = safeCall(HttpService.JSONDecode, HttpService, tableAttr)
        if ok and type(dec) == "table" then
            for k, v in pairs(dec) do
                if type(k) == "string" and v then
                    discovered[normalizeText(k)] = true
                    count = math.max(count, 1)
                elseif type(v) == "string" then
                    discovered[normalizeText(v)] = true
                    count = math.max(count, 1)
                end
            end
        end
    end

    -- Check RecipeBook GUI entries in PlayerGui
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("StringValue")) and d.Text then
                local norm = normalizeText(d.Text)
                if norm ~= "" then
                    for _, r in ipairs(RECIPE_CATALOG) do
                        if normalizeText(r.Name) == norm then
                            local parentName = d.Parent and d.Parent.Name:lower() or ""
                            if not parentName:find("lock") and not parentName:find("unknown") and not parentName:find("??") then
                                discovered[norm] = true
                            end
                        end
                    end
                end
            end
        end
    end

    local discMapCount = 0
    for _ in pairs(discovered) do
        discMapCount = discMapCount + 1
    end
    return discovered, math.max(count, discMapCount)
end

-- Count owned inventory items (Backpack + PlayerGui inventory/Pantry attributes)
function GameBridge.getInventoryCounts()
    local counts = {}
    local function bump(itemName, amt)
        local key = normalizeText(itemName)
        if key ~= "" then
            counts[key] = (counts[key] or 0) + (amt or 1)
        end
    end

    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                local amt = tool:GetAttribute("Amount") or tool:GetAttribute("Count") or tool:GetAttribute("Quantity") or 1
                if type(amt) ~= "number" then amt = tonumber(amt) or 1 end
                bump(tool.Name, amt)
                local itemName = tool:GetAttribute("ItemName") or tool:GetAttribute("Ingredient")
                if itemName then bump(itemName, amt) end
            end
        end
    end

    local char = LocalPlayer.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local amt = tool:GetAttribute("Amount") or tool:GetAttribute("Count") or 1
                if type(amt) ~= "number" then amt = tonumber(amt) or 1 end
                bump(tool.Name, amt)
            end
        end
    end

    -- Check PlayerGui hotbar / pantry counters
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("Frame") and d.Visible then
                local itemAttr = d:GetAttribute("ItemName") or d:GetAttribute("Ingredient")
                local qtyAttr  = d:GetAttribute("Count") or d:GetAttribute("Amount") or d:GetAttribute("Quantity")
                if itemAttr and type(qtyAttr) == "number" and qtyAttr > 0 then
                    local key = normalizeText(itemAttr)
                    counts[key] = math.max(counts[key] or 0, qtyAttr)
                end
            end
        end
    end

    return counts
end

-- Find LocalPlayer's Bakery Plot in Workspace
function GameBridge.getOwnPlot()
    local candidates = {}
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") or child:IsA("Folder") then
            local n = child.Name:lower()
            if n:find("plot") or n:find("bakery") or n:find("shop") or n:find("house") or n:find("tycoon") or n:find("build") then
                table.insert(candidates, child)
            end
            local wsPlots = child:FindFirstChild("Plots") or child:FindFirstChild("Bakeries")
            if wsPlots then
                for _, sub in ipairs(wsPlots:GetChildren()) do
                    table.insert(candidates, sub)
                end
            end
        end
    end

    local pName = LocalPlayer.Name:lower()
    local pDisplay = LocalPlayer.DisplayName:lower()
    local pId = tostring(LocalPlayer.UserId)

    for _, plot in ipairs(candidates) do
        local ownerAttr = plot:GetAttribute("Owner") or plot:GetAttribute("OwnerName") or plot:GetAttribute("OwnerUserId") or plot:GetAttribute("Player")
        if ownerAttr and (tostring(ownerAttr):lower() == pName or tostring(ownerAttr):lower() == pDisplay or tostring(ownerAttr) == pId) then
            return plot
        end
        for _, v in ipairs(plot:GetDescendants()) do
            if (v:IsA("StringValue") or v:IsA("ObjectValue") or v:IsA("IntValue")) and (v.Name:lower():find("owner") or v.Name:lower():find("player")) then
                if v:IsA("ObjectValue") and v.Value == LocalPlayer then
                    return plot
                elseif tostring(v.Value):lower() == pName or tostring(v.Value) == pId then
                    return plot
                end
            elseif v:IsA("TextLabel") and v.Text then
                local tl = v.Text:lower()
                if tl:find(pName, 1, true) or tl:find(pDisplay, 1, true) then
                    return plot
                end
            end
        end
    end

    return candidates[1]
end

-- Find nearest matching interactive object (ProximityPrompt or BasePart) in plot or workspace
function GameBridge.findTargetObject(patterns, searchRoot)
    local root = searchRoot or Workspace
    local bestPrompt = nil
    local bestPart = nil
    local _, hrp = GameBridge.getCharacter()
    local myPos = hrp and hrp.Position or Vector3.zero
    local bestDist = math.huge

    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local fullText = (desc.Name or "") .. " " .. (desc.ActionText or "") .. " " .. (desc.ObjectText or "")
            if desc.Parent then
                fullText = fullText .. " " .. desc.Parent.Name
                if desc.Parent.Parent then
                    fullText = fullText .. " " .. desc.Parent.Parent.Name
                end
            end
            if matchesAnyKeyword(fullText, patterns) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    local d = (part.Position - myPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPrompt = desc
                        bestPart = part
                    end
                end
            end
        end
    end

    if bestPrompt and bestPart then
        return bestPart, bestPrompt
    end

    -- Fallback: direct part/model match inside own plot or workspace
    for _, desc in ipairs(root:GetDescendants()) do
        if (desc:IsA("Model") or desc:IsA("BasePart")) and not Players:GetPlayerFromCharacter(desc) then
            if matchesAnyKeyword(desc.Name, patterns) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    local d = (part.Position - myPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = part
                    end
                end
            end
        end
    end

    return bestPart, nil
end

--==============================================================================
-- 5. SHARED SCRIPT STATE & PREFERENCES
--==============================================================================
local State = {
    -- Main Tab Automations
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
    HoldMoneyMode      = "Reserve5k",  -- "Reserve5k" | "HoldAt5k" | "Collect5k"
    HoldMoneyTarget    = CONFIG.HOLD_MONEY_TARGET,
    AutoExpand         = false,
    AutoClaimBook      = false,

    -- Player Tab Controls
    SpeedEnabled       = false,
    WalkSpeed          = 16,
    JumpEnabled        = false,
    JumpPower          = 50,
    InfiniteJump       = false,
    FlyEnabled         = false,
    FlySpeed           = 55,
    NoClipEnabled      = false,
    MiniGuiMode        = false,

    -- Runtime status
    StatusText         = "Ready",
    CurrentTask        = "Idle",
    LastCollectTime    = 0,
    LastUpgradeTime    = 0,
    LastExpandTime     = 0,
    LastMarketTime     = 0,
    LastFruitTime      = 0,
    LastMatchaTime     = 0,
    LastWorkerTime     = 0,
    LastAssignTime     = 0,
    LastSwitchTime     = 0,
    ActiveWorldTask    = nil,
}

local saved = Compat.loadPrefs()
if type(saved) == "table" then
    if type(saved.WalkSpeed) == "number" then State.WalkSpeed = math.clamp(saved.WalkSpeed, 16, 300) end
    if type(saved.JumpPower) == "number" then State.JumpPower = math.clamp(saved.JumpPower, 50, 400) end
    if type(saved.FlySpeed) == "number" then State.FlySpeed = math.clamp(saved.FlySpeed, 15, 250) end
    if type(saved.HoldMoneyTarget) == "number" then State.HoldMoneyTarget = math.max(0, saved.HoldMoneyTarget) end
    if type(saved.HoldMoneyMode) == "string" then State.HoldMoneyMode = saved.HoldMoneyMode end
end

local function persistSettings()
    Compat.savePrefs({
        WalkSpeed       = State.WalkSpeed,
        JumpPower       = State.JumpPower,
        FlySpeed        = State.FlySpeed,
        HoldMoneyTarget = State.HoldMoneyTarget,
        HoldMoneyMode   = State.HoldMoneyMode,
    })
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
            -- Once wallet reaches 5k or above, hold money (pause auto-spenders)
            if cash >= State.HoldMoneyTarget then
                return false
            end
            return (cash - cost) >= 0
        elseif State.HoldMoneyMode == "Reserve5k" then
            -- Keep at least 5k safely held in wallet
            return (cash - cost) >= State.HoldMoneyTarget
        end
    end
    return (cash - cost) >= 0
end

--==============================================================================
-- 6. PLAYER MECHANICS (SPEED, JUMP, INF JUMP, FLY, NOCLIP, TOOLS, FLING)
--==============================================================================
local PlayerEngine = {
    BodyVel       = nil,
    BodyGyro      = nil,
    NoclipToolOn  = false,
    FlyUpHeld     = false,
    FlyDownHeld   = false,
    FlingActive   = false,
}

local function applyWalkAndJump()
    local _, _, hum = GameBridge.getCharacter()
    if not hum then return end
    if State.SpeedEnabled then
        hum.WalkSpeed = State.WalkSpeed
    end
    if State.JumpEnabled then
        if hum.UseJumpPower then
            hum.JumpPower = State.JumpPower
        else
            hum.JumpHeight = math.clamp(State.JumpPower * 0.14, 7.2, 60)
        end
    end
end

local function stopFlyPhysics()
    if PlayerEngine.BodyVel then
        pcall(function() PlayerEngine.BodyVel:Destroy() end)
        PlayerEngine.BodyVel = nil
    end
    if PlayerEngine.BodyGyro then
        pcall(function() PlayerEngine.BodyGyro:Destroy() end)
        PlayerEngine.BodyGyro = nil
    end
    local _, _, hum = GameBridge.getCharacter()
    if hum then
        pcall(function()
            hum.PlatformStand = false
        end)
    end
end

local function updateFlyPhysics()
    local _, hrp, hum = GameBridge.getCharacter()
    if not (State.FlyEnabled and hrp and hum) then
        stopFlyPhysics()
        return
    end

    if not PlayerEngine.BodyVel or PlayerEngine.BodyVel.Parent ~= hrp then
        stopFlyPhysics()
        local bv = Instance.new("BodyVelocity")
        bv.Name = "QuiFlyVelocity"
        bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        bv.P = 12500
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
        PlayerEngine.BodyVel = bv

        local bg = Instance.new("BodyGyro")
        bg.Name = "QuiFlyGyro"
        bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        bg.P = 12500
        bg.D = 1000
        bg.CFrame = hrp.CFrame
        bg.Parent = hrp
        PlayerEngine.BodyGyro = bg
    end

    hum.PlatformStand = false

    local cam = Workspace.CurrentCamera
    if not cam then return end

    local moveDir = hum.MoveDirection
    local camLook = cam.CFrame.LookVector
    local camRight = cam.CFrame.RightVector

    -- Convert humanoid horizontal MoveDirection into camera-relative flight vector
    local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
    if flatLook.Magnitude > 0.001 then flatLook = flatLook.Unit else flatLook = Vector3.new(0, 0, -1) end
    local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
    if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit else flatRight = Vector3.new(1, 0, 0) end

    local forwardInput = moveDir:Dot(flatLook)
    local rightInput   = moveDir:Dot(flatRight)

    local flyVec = (camLook * forwardInput) + (camRight * rightInput)
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) or PlayerEngine.FlyUpHeld then
        flyVec = flyVec + Vector3.new(0, 1, 0)
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.Q) or PlayerEngine.FlyDownHeld then
        flyVec = flyVec - Vector3.new(0, 1, 0)
    end

    if flyVec.Magnitude > 0.01 then
        PlayerEngine.BodyVel.Velocity = flyVec.Unit * State.FlySpeed
    else
        PlayerEngine.BodyVel.Velocity = Vector3.zero
    end
    PlayerEngine.BodyGyro.CFrame = cam.CFrame
end

local function applyNoClip()
    local char = LocalPlayer.Character
    if not char then return end
    local active = State.NoClipEnabled or PlayerEngine.NoclipToolOn
    if active then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                -- Avoid forcing colliders on accessories
                if not part:FindFirstAncestorWhichIsA("Accessory") then
                    part.CanCollide = false
                end
            end
        end
    end
end

-- Infinite Jump hook
trackConn(UserInputService.JumpRequest:Connect(function()
    if not State.InfiniteJump then return end
    local _, _, hum = GameBridge.getCharacter()
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

-- Teleport to another player ("go to" from Main Tab dropdown)
function PlayerEngine.goToPlayer(targetPlayer)
    if not targetPlayer or targetPlayer == LocalPlayer then return false end
    local tChar = targetPlayer.Character
    if not tChar then
        notify(CONFIG.SCRIPT_NAME, targetPlayer.Name .. " has no active character.")
        return false
    end
    local tRoot = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChildWhichIsA("BasePart")
    if not tRoot then return false end
    local destCF = tRoot.CFrame * CFrame.new(0, 0, 3)
    GameBridge.teleportToCFrame(destCF, 0.1)
    State.StatusText = "TP -> " .. targetPlayer.Name
    notify(CONFIG.SCRIPT_NAME, "Teleported to " .. targetPlayer.Name, 1.8)
    return true
end

-- Tool 1: Click TP Tool
function PlayerEngine.giveClickTPTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local sg = LocalPlayer:FindFirstChildOfClass("StarterGear")
    if not bp then return end
    if bp:FindFirstChild("Click TP") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Click TP")) then
        notify(CONFIG.SCRIPT_NAME, "Click TP Tool already in Backpack.", 1.6)
        return
    end

    local function buildTool()
        local tool = Instance.new("Tool")
        tool.Name = "Click TP"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Click anywhere in the world to teleport"

        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(0.6, 0.6, 0.6)
        handle.Transparency = 0.4
        handle.BrickColor = BrickColor.new("Bright blue")
        handle.CanCollide = false
        handle.Parent = tool

        trackConn(tool.Activated:Connect(function()
            local okRay, rayRes = safeCall(function()
                local cam = Workspace.CurrentCamera
                local loc = UserInputService:GetMouseLocation()
                return cam:ScreenPointToRay(loc.X, loc.Y)
            end)
            local targetPos = nil
            if okRay and rayRes then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                if LocalPlayer.Character then
                    params.FilterDescendantsInstances = { LocalPlayer.Character }
                end
                local hit = Workspace:Raycast(rayRes.Origin, rayRes.Direction * 2500, params)
                if hit then
                    targetPos = hit.Position + Vector3.new(0, 3.2, 0)
                end
            end
            if not targetPos then
                local mouse = LocalPlayer:GetMouse()
                if mouse and mouse.Hit then
                    targetPos = mouse.Hit.Position + Vector3.new(0, 3.2, 0)
                end
            end
            local _, hrp = GameBridge.getCharacter()
            if targetPos and hrp then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.new(targetPos)
            end
        end))
        return tool
    end

    if sg then
        local oldSg = sg:FindFirstChild("Click TP")
        if oldSg then oldSg:Destroy() end
        local sgTool = buildTool()
        sgTool.Parent = sg
    end
    local liveTool = buildTool()
    liveTool.Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added Click TP Tool to Backpack!", 2)
end

-- Tool 2: NoClip Tool
function PlayerEngine.giveNoClipTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local sg = LocalPlayer:FindFirstChildOfClass("StarterGear")
    if not bp then return end
    if bp:FindFirstChild("NoClip Tool") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("NoClip Tool")) then
        notify(CONFIG.SCRIPT_NAME, "NoClip Tool already in Backpack.", 1.6)
        return
    end

    local function buildTool()
        local tool = Instance.new("Tool")
        tool.Name = "NoClip Tool"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Equip to enable NoClip, unequip to restore"

        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(0.6, 0.6, 0.6)
        handle.Transparency = 0.4
        handle.BrickColor = BrickColor.new("Lime green")
        handle.CanCollide = false
        handle.Parent = tool

        local function setToolNoclip(on)
            PlayerEngine.NoclipToolOn = on
            if not on and not State.NoClipEnabled then
                local char = LocalPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") and not part:FindFirstAncestorWhichIsA("Accessory") then
                            part.CanCollide = true
                        end
                    end
                end
            end
        end

        trackConn(tool.Equipped:Connect(function()
            setToolNoclip(true)
            State.StatusText = "NoClip Tool: ON"
        end))

        trackConn(tool.Unequipped:Connect(function()
            setToolNoclip(false)
            State.StatusText = "NoClip Tool: OFF"
        end))

        trackConn(tool.Activated:Connect(function()
            setToolNoclip(not PlayerEngine.NoclipToolOn)
            State.StatusText = PlayerEngine.NoclipToolOn and "NoClip Tool: ON" or "NoClip Tool: OFF"
        end))
        return tool
    end

    if sg then
        local oldSg = sg:FindFirstChild("NoClip Tool")
        if oldSg then oldSg:Destroy() end
        local sgTool = buildTool()
        sgTool.Parent = sg
    end
    local liveTool = buildTool()
    liveTool.Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added NoClip Tool to Backpack!", 2)
end

-- Tool 3: TP Fling Tool
function PlayerEngine.performTPFling(targetPlayer)
    if PlayerEngine.FlingActive then return false end
    local char, hrp, hum = GameBridge.getCharacter()
    if not (char and hrp and hum) then return false end

    -- Resolve target player (explicit or nearest other player)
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
                    if d < bestDist then
                        bestDist = d
                        targetChar = plr.Character
                    end
                end
            end
        end
    end

    if not targetChar then
        notify(CONFIG.SCRIPT_NAME, "No nearby player to TP Fling.", 1.8)
        return false
    end

    local tRoot = targetChar:FindFirstChild("HumanoidRootPart")
    if not tRoot then return false end

    PlayerEngine.FlingActive = true
    local originCF = hrp.CFrame
    local oldSpeed = hum.WalkSpeed
    State.StatusText = "TP Flinging..."

    task.spawn(function()
        local spin = nil
        local posLock = nil
        local hbConn = nil
        local ok = pcall(function()
            hum.PlatformStand = true
            hum.WalkSpeed = 0

            spin = Instance.new("BodyAngularVelocity")
            spin.Name = "QuiFlingSpin"
            spin.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
            spin.AngularVelocity = Vector3.new(0, 45000, 0)
            spin.P = 1e5
            spin.Parent = hrp

            posLock = Instance.new("BodyVelocity")
            posLock.Name = "QuiFlingHold"
            posLock.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            posLock.P = 1e5
            posLock.Velocity = Vector3.zero
            posLock.Parent = hrp

            local startTime = os.clock()
            hbConn = RunService.Heartbeat:Connect(function()
                if (os.clock() - startTime) > 0.95 then return end
                local _, myRoot = GameBridge.getCharacter()
                if myRoot and tRoot and tRoot.Parent then
                    local osc = math.sin((os.clock() - startTime) * 55) * 1.4
                    myRoot.CFrame = tRoot.CFrame * CFrame.new(osc, 0, 0)
                    myRoot.AssemblyLinearVelocity = Vector3.new(9000, 4500, 9000)
                    myRoot.AssemblyAngularVelocity = Vector3.new(0, 45000, 0)
                end
            end)
            task.wait(0.95)
        end)

        if hbConn then pcall(function() hbConn:Disconnect() end) end
        if spin then pcall(function() spin:Destroy() end) end
        if posLock then pcall(function() posLock:Destroy() end) end

        local _, myRoot, myHum = GameBridge.getCharacter()
        if myRoot then
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.AssemblyAngularVelocity = Vector3.zero
            myRoot.CFrame = originCF
        end
        if myHum then
            myHum.PlatformStand = false
            myHum.Sit = false
            myHum.WalkSpeed = oldSpeed
            myHum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        PlayerEngine.FlingActive = false
        State.StatusText = ok and "TP Fling Done" or "TP Fling Reset"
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

    local function buildTool()
        local tool = Instance.new("Tool")
        tool.Name = "TP Fling"
        tool.RequiresHandle = false
        tool.CanBeDropped = false
        tool.ToolTip = "Click a player (or activate near one) to TP Fling"

        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(0.6, 0.6, 0.6)
        handle.Transparency = 0.35
        handle.BrickColor = BrickColor.new("Really red")
        handle.CanCollide = false
        handle.Parent = tool

        trackConn(tool.Activated:Connect(function()
            local clickedPlr = nil
            local okRay, rayRes = safeCall(function()
                local cam = Workspace.CurrentCamera
                local loc = UserInputService:GetMouseLocation()
                return cam:ScreenPointToRay(loc.X, loc.Y)
            end)
            if okRay and rayRes then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                if LocalPlayer.Character then
                    params.FilterDescendantsInstances = { LocalPlayer.Character }
                end
                local hit = Workspace:Raycast(rayRes.Origin, rayRes.Direction * 1000, params)
                if hit and hit.Instance then
                    local hitChar = hit.Instance:FindFirstAncestorOfClass("Model")
                    if hitChar then
                        clickedPlr = Players:GetPlayerFromCharacter(hitChar)
                    end
                end
            end
            PlayerEngine.performTPFling(clickedPlr)
        end))
        return tool
    end

    if sg then
        local oldSg = sg:FindFirstChild("TP Fling")
        if oldSg then oldSg:Destroy() end
        local sgTool = buildTool()
        sgTool.Parent = sg
    end
    local liveTool = buildTool()
    liveTool.Parent = bp
    notify(CONFIG.SCRIPT_NAME, "Added TP Fling Tool to Backpack!", 2)
end

--==============================================================================
-- 7. AUTOMATION ENGINES (BUILD A BAKERY CORE LOGIC)
--==============================================================================
local AutoEngine = {}

-- 7.1 Perfect Oven Glistening & Assembly Minigame Hook (RenderStepped with 2-frame velocity prediction)
local lastMinigameTrigger = 0
local mgTrack = { LastX = nil, LastTime = 0 }

local function checkCookingMinigames()
    if not (State:isFeatureOn("AutoCookGlistening") or State:isFeatureOn("AutoAssembly")) then
        return
    end
    local now = os.clock()
    if (now - lastMinigameTrigger) < 0.14 then return end

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return end

    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name ~= "QuiScriptLogoGui" then
            local gName = gui.Name:lower()
            local isBakeUI = gName:find("bake") or gName:find("cook") or gName:find("oven") or gName:find("minigame") or gName:find("timing") or gName:find("meter") or gName:find("assembl")
            if isBakeUI then
                -- Strategy A: Sliding timing bar (Oven Glistening / Perfect green zone)
                local indicator = nil
                local targetZone = nil
                local barTrack = nil

                for _, d in ipairs(gui:GetDescendants()) do
                    if d:IsA("GuiObject") and d.Visible then
                        local dn = d.Name:lower()
                        if dn:find("needle") or dn:find("pointer") or dn:find("marker") or dn:find("cursor") or dn:find("slider") or dn:find("arrow") or dn:find("indicator") then
                            if d.AbsoluteSize.X > 0 and d.AbsoluteSize.X <= 80 then
                                indicator = d
                            end
                        elseif dn:find("glistening") or dn:find("perfect") or dn:find("sweet") or dn:find("green") or dn:find("target") or dn:find("good") or dn:find("hitzone") or dn:find("success") then
                            if d.AbsoluteSize.X >= 8 then
                                targetZone = d
                            end
                        elseif dn:find("track") or dn:find("bar") or dn:find("meter") or dn:find("bg") or dn:find("background") then
                            if d.AbsoluteSize.X >= 100 and d.AbsoluteSize.Y <= 80 then
                                barTrack = d
                            end
                        end
                    end
                end

                if indicator and targetZone then
                    local indCenter = indicator.AbsolutePosition.X + (indicator.AbsoluteSize.X * 0.5)
                    local tzLeft    = targetZone.AbsolutePosition.X
                    local tzRight   = tzLeft + targetZone.AbsoluteSize.X
                    local tzCenter  = (tzLeft + tzRight) * 0.5
                    local tol       = math.max(3, targetZone.AbsoluteSize.X * 0.36)

                    -- Measure live horizontal velocity to predict 1-2 frames ahead & avoid overshooting past Glistening
                    local dt = now - mgTrack.LastTime
                    local velX = 0
                    if mgTrack.LastX and dt > 0.001 and dt < 0.15 and math.abs(indCenter - mgTrack.LastX) < 140 then
                        velX = (indCenter - mgTrack.LastX) / dt
                    end
                    mgTrack.LastX = indCenter
                    mgTrack.LastTime = now

                    local predictedX = indCenter + (velX * 0.032)
                    local inWindow = (indCenter >= (tzCenter - tol) and indCenter <= (tzCenter + tol))
                        or (predictedX >= (tzCenter - tol * 0.7) and predictedX <= (tzCenter + tol * 0.7))

                    if inWindow and (tzRight - indCenter) > 2 then
                        lastMinigameTrigger = now
                        local remotes = GameBridge.scanRemotes(false)
                        local fired = false
                        for _, r in ipairs(remotes.CookResult) do
                            if GameBridge.fireRemote(r, true, 1, "Perfect", "Glistening") then
                                fired = true
                            end
                        end
                        for _, r in ipairs(remotes.Assemble) do
                            if State:isFeatureOn("AutoAssembly") and gName:find("assembl") then
                                GameBridge.fireRemote(r, "Perfect", true, 1)
                            end
                        end
                        if not fired then
                            local clickedBtn = false
                            for _, b in ipairs(gui:GetDescendants()) do
                                if b:IsA("TextButton") and b.Visible and b.Active then
                                    local bt = (b.Name .. " " .. b.Text):lower()
                                    if bt:find("hit") or bt:find("bake") or bt:find("tap") or bt:find("stop") or bt:find("cook") or bt:find("assemble") or bt:find("confirm") then
                                        GameBridge.safeClickGuiButton(b)
                                        clickedBtn = true
                                        break
                                    end
                                end
                            end
                            if not clickedBtn then
                                Compat.clickScreen()
                            end
                        end
                        return
                    end
                elseif barTrack and indicator and not targetZone then
                    -- Fallback if green/Glistening zone is an unnamed image: aim at return-pass sweet spot (72%-85%)
                    local rel = (indicator.AbsolutePosition.X - barTrack.AbsolutePosition.X) / math.max(1, barTrack.AbsoluteSize.X)
                    if rel >= 0.72 and rel <= 0.85 then
                        lastMinigameTrigger = now
                        Compat.clickScreen()
                        return
                    end
                end

                -- Strategy B: Assembly Bench shrinking circle rings (tap right as outer ring closes onto target)
                if State:isFeatureOn("AutoAssembly") and gName:find("assembl") then
                    for _, d in ipairs(gui:GetDescendants()) do
                        if d:IsA("GuiObject") and d.Visible and (d.Name:lower():find("ring") or d.Name:lower():find("circle") or d.Name:lower():find("note")) then
                            local sz = d.AbsoluteSize.X
                            if sz > 10 and sz <= 120 then
                                lastMinigameTrigger = now
                                Compat.clickScreen()
                                return
                            end
                        end
                    end
                end
            end
        end
    end
end

trackConn(RunService.RenderStepped:Connect(checkCookingMinigames))

-- 7.2 Auto Collect Register / Tip Jar (triggers when >= 5k or near vault cap) & Recipe Book Claims
function AutoEngine.collectRegisterAndClaims()
    local now = os.clock()
    if (now - State.LastCollectTime) < 4 then return end

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace

    -- Check Register / Tip Jar displayed stored amount
    local regPart, regPrompt = GameBridge.findTargetObject({ "cashregister", "cash_register", "register", "tipjar", "tip_jar", "collectcash", "checkout" }, root)
    if regPart then
        local storedCash = 0
        for _, d in ipairs(regPart.Parent:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text then
                local c = GameBridge.extractCashCost(d.Text)
                if c and c > storedCash then
                    storedCash = c
                end
            elseif (d:IsA("IntValue") or d:IsA("NumberValue")) and (d.Name:lower():find("cash") or d.Name:lower():find("money") or d.Name:lower():find("stored") or d.Name:lower():find("vault") or d.Name:lower():find("amount")) then
                storedCash = math.max(storedCash, d.Value)
            end
        end

        -- Trigger if storedCash >= HoldMoneyTarget (5k+) OR near vault cap (>= 1150) OR no visible counter
        local shouldCollect = (storedCash >= State.HoldMoneyTarget) or (storedCash >= 1150) or (storedCash == 0)
        if shouldCollect then
            State.LastCollectTime = now
            local remotes = GameBridge.scanRemotes(false)
            local fired = false
            for _, r in ipairs(remotes.Collect) do
                if GameBridge.fireRemote(r, regPart) then fired = true end
            end
            if regPrompt and regPrompt.Enabled then
                Compat.firePrompt(regPrompt)
                Compat.sendKey(Enum.KeyCode.E, 0.25)
                State.StatusText = "Collected Cash"
            elseif not fired then
                GameBridge.teleportToCFrame(regPart.CFrame, 0.15)
                if regPrompt then Compat.firePrompt(regPrompt) end
                Compat.sendKey(Enum.KeyCode.E, 0.3)
                State.StatusText = "Collected Cash"
            end
        end
    end

    -- Also auto-claim Recipe Book discovery bonuses ($15-$300 each!)
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextButton") and d.Visible and d.Active and d.Text then
                local t = d.Text:lower()
                if t == "claim" or t:find("^claim%s*%$") then
                    if GameBridge.isInGameCurrencyText(d.Text) then
                        GameBridge.safeClickGuiButton(d)
                    end
                end
            end
        end
    end
end

-- 7.3 Auto Buy All Ingredients On Stock in the Market
function AutoEngine.autoBuyMarketStock()
    local now = os.clock()
    if (now - State.LastMarketTime) < 10 then return false end
    State.LastMarketTime = now

    local _, discCount = GameBridge.getDiscoveredRecipes()
    local remotes = GameBridge.scanRemotes(false)
    local inv = GameBridge.getInventoryCounts()
    local boughtAny = false

    for _, stall in ipairs(MARKET_STALLS) do
        if discCount >= stall.MinRecipes then
            -- Search workspace for stall model or ProximityPrompt
            local stallPart, stallPrompt = GameBridge.findTargetObject(stall.Keywords, Workspace)
            if stallPart then
                -- Check live stock labels inside stall model
                local stallRoot = stallPart:FindFirstAncestorOfClass("Model") or stallPart.Parent
                local hasVisibleStock = false
                local stockButtons = {}

                if stallRoot then
                    for _, d in ipairs(stallRoot:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Visible and d.Text then
                            local txt = d.Text:lower()
                            if not txt:find("out of stock") and not txt:find("sold out") and not txt:find("^0/") and not txt:find("^0x") then
                                for _, item in ipairs(stall.Items) do
                                    if txt:find(item.Name:lower(), 1, true) then
                                        local stockMatch = txt:match("(%d+)%s*/%s*%d+") or txt:match("[xX]%s*(%d+)")
                                        local stockNum = tonumber(stockMatch)
                                        if (stockNum == nil or stockNum > 0) and (inv[normalizeText(item.Name)] or 0) < 24 then
                                            hasVisibleStock = true
                                        end
                                    end
                                end
                            end
                        elseif d:IsA("GuiButton") and d.Visible then
                            local bt = (d.Name .. " " .. (d:IsA("TextButton") and d.Text or "")):lower()
                            if not bt:find("robux") and not bt:find("r$") and not bt:find("sold") and not bt:find("out") then
                                for _, item in ipairs(stall.Items) do
                                    if bt:find(item.Name:lower(), 1, true) then
                                        table.insert(stockButtons, { Btn = d, Item = item })
                                    end
                                end
                            end
                        end
                    end
                end

                if hasVisibleStock or #stockButtons > 0 or stallPrompt then
                    GameBridge.teleportToCFrame(stallPart.CFrame * CFrame.new(0, 0, 3.5), 0.25)
                    if stallPrompt and stallPrompt.Enabled then
                        Compat.firePrompt(stallPrompt)
                        task.wait(0.3)
                    end

                    -- Buy individual items via detected market buttons or remotes while stock > 0
                    for _, entry in ipairs(stockButtons) do
                        if State.canSpendCash(entry.Item.Price) then
                            if GameBridge.safeClickGuiButton(entry.Btn) then
                                boughtAny = true
                                task.wait(0.08)
                            end
                        end
                    end

                    for _, item in ipairs(stall.Items) do
                        local have = inv[normalizeText(item.Name)] or 0
                        local needed = math.max(0, item.MaxStock - have)
                        if needed > 0 and State.canSpendCash(item.Price) then
                            for _, r in ipairs(remotes.Buy) do
                                if GameBridge.fireRemote(r, item.Name, needed) or GameBridge.fireRemote(r, stall.StallName, item.Name, needed) then
                                    boughtAny = true
                                end
                            end
                        end
                    end

                    -- Check newly opened Market GUI for stock buttons (strictly excluding Robux buttons!)
                    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    if pg then
                        for _, gui in ipairs(pg:GetChildren()) do
                            if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" then
                                local gn = gui.Name:lower()
                                if gn:find("market") or gn:find("shop") or gn:find("stall") or gn:find("buffy") or gn:find("bunny") or gn:find("mochi") or gn:find("hochi") or gn:find("saffron") then
                                    for _, btn in ipairs(gui:GetDescendants()) do
                                        if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                            local bTxt = (btn.Name .. " " .. btn.Text):lower()
                                            if (bTxt:find("buy") or bTxt:find("%$")) and not bTxt:find("max") and not bTxt:find("close") and not bTxt:find("x") then
                                                local cost = GameBridge.extractCashCost(btn.Text) or 0
                                                if GameBridge.isInGameCurrencyText(btn.Text) and State.canSpendCash(cost) then
                                                    GameBridge.safeClickGuiButton(btn)
                                                    boughtAny = true
                                                    task.wait(0.06)
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if boughtAny then
        State.StatusText = "Bought Market Stock"
    end
    return boughtAny
end

-- 7.4 Auto Collect Orchard Fruits (Pears & Oranges)
function AutoEngine.autoCollectFruits()
    local now = os.clock()
    if (now - State.LastFruitTime) < 14 then return false end
    State.LastFruitTime = now

    local _, _, hum = GameBridge.getCharacter()
    local myPos = hum and hum.RootPart and hum.RootPart.Position or Vector3.zero
    local fruitKeywords = { "pear", "orange", "fruit", "orchard", "fruittree", "peartree", "orangetree", "ankofarm", "anko" }

    local readyPrompts = {}
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then
                    full = full .. " " .. desc.Parent.Parent.Name
                end
            end
            local fl = full:lower()
            if not fl:find("robux") and matchesAnyKeyword(full, fruitKeywords) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    table.insert(readyPrompts, {
                        Prompt = desc,
                        Part   = part,
                        Dist   = (part.Position - myPos).Magnitude,
                    })
                end
            end
        end
    end

    if #readyPrompts == 0 then return false end
    table.sort(readyPrompts, function(a, b) return a.Dist < b.Dist end)

    local collected = 0
    for i = 1, math.min(#readyPrompts, 12) do
        local entry = readyPrompts[i]
        if entry.Prompt.Parent and entry.Prompt.Enabled then
            GameBridge.teleportToCFrame(entry.Part.CFrame, 0.16)
            if Compat.firePrompt(entry.Prompt) then
                collected = collected + 1
                task.wait(0.12)
            end
        end
    end

    if collected > 0 then
        State.StatusText = "Collected Fruits (" .. tostring(collected) .. ")"
        return true
    end
    return false
end

-- 7.5 Auto Do Matcha Job (Japanese Area: Shade Nets -> Harvest Matcha Leaf -> Tea Mill Grind)
function AutoEngine.autoDoMatchaJob()
    local now = os.clock()
    if (now - State.LastMatchaTime) < 14 then return false end
    State.LastMatchaTime = now

    local myPos = GameBridge.getCharacter()
    myPos = myPos and myPos:GetPivot().Position or Vector3.zero

    -- Step 1: Set up any unplaced Shade Nets (Jerry Order 1)
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then full = full .. " " .. desc.Parent.Name end
            local fl = full:lower()
            if fl:find("shade") or fl:find("net") then
                local part = GameBridge.getBasePart(desc)
                if part then
                    State.StatusText = "Matcha: Shade Nets"
                    GameBridge.teleportToCFrame(part.CFrame, 0.2)
                    Compat.firePrompt(desc)
                    task.wait(0.25)
                end
            end
        end
    end

    -- Step 2: Harvest ready Matcha Leaves in the Tea Field
    local leafPrompts = {}
    local millPrompt = nil
    local millPart = nil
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
                if fl:find("matcha") or fl:find("tealeaf") or fl:find("tea leaf") or fl:find("teabush") or fl:find("tea bush") then
                    table.insert(leafPrompts, {
                        Prompt = desc,
                        Part   = part,
                        Dist   = (part.Position - myPos).Magnitude,
                    })
                elseif fl:find("mill") or fl:find("grind") or fl:find("matchamill") or fl:find("teamill") then
                    local d = (part.Position - myPos).Magnitude
                    if d < millDist then
                        millDist = d
                        millPrompt = desc
                        millPart = part
                    end
                end
            end
        end
    end

    local didWork = false
    if #leafPrompts > 0 then
        table.sort(leafPrompts, function(a, b) return a.Dist < b.Dist end)
        local picked = 0
        for i = 1, math.min(#leafPrompts, 8) do
            local entry = leafPrompts[i]
            if entry.Prompt.Parent and entry.Prompt.Enabled then
                State.StatusText = "Harvesting Matcha Leaf"
                GameBridge.teleportToCFrame(entry.Part.CFrame, 0.18)
                if Compat.firePrompt(entry.Prompt) then
                    picked = picked + 1
                    didWork = true
                    task.wait(0.14)
                end
            end
        end
        if picked > 0 then
            State.StatusText = "Picked Matcha (" .. tostring(picked) .. ")"
        end
    end

    -- Step 3: Grind harvested Matcha Leaves into Matcha Powder at Stone Tea Mill / Matcha Mill
    local inv = GameBridge.getInventoryCounts()
    local leavesHave = (inv[normalizeText("Matcha Leaf")] or 0) + (inv[normalizeText("Matcha")] or 0)
    -- Keep 1 whole Matcha Leaf reserved if player owns Assembly Bench (for Jasmine Matcha Egg Tart)
    if millPart and millPrompt and leavesHave > 1 then
        State.StatusText = "Grinding Matcha Mill"
        GameBridge.teleportToCFrame(millPart.CFrame, 0.25)
        local grindCount = math.min(leavesHave - 1, 6)
        for _ = 1, grindCount do
            if millPrompt.Enabled then
                Compat.firePrompt(millPrompt)
                Compat.sendKey(Enum.KeyCode.E, 0.25)
                didWork = true
                task.wait(0.45)
            end
        end
    end

    return didWork
end

-- Helper: verify all ingredients for a recipe (including pre-baked Assembly inputs!) are available
local RECIPE_BY_KEY = {}
for _, r in ipairs(RECIPE_CATALOG) do
    RECIPE_BY_KEY[normalizeText(r.Name)] = r
end

local function getMissingIngredientsForRecipe(recipe, invCounts)
    local missing = {}
    if recipe.Station == "Assembly" and type(recipe.AssemblyInputs) == "table" then
        for _, inp in ipairs(recipe.AssemblyInputs) do
            local have = invCounts[normalizeText(inp.Item)] or 0
            local need = inp.Count or 1
            if have < need then
                -- If this missing item is a pre-baked base (e.g. Simple Cake, Madeleine, Choux Puff, Puff Sheet),
                -- check whether we can bake its raw ingredients first!
                local baseRecipe = RECIPE_BY_KEY[normalizeText(inp.Item)]
                if baseRecipe and baseRecipe.Station == "Oven" then
                    local baseMissing = getMissingIngredientsForRecipe(baseRecipe, invCounts)
                    if #baseMissing == 0 then
                        table.insert(missing, "PREBAKE:" .. inp.Item)
                    else
                        for _, bm in ipairs(baseMissing) do
                            table.insert(missing, bm)
                        end
                    end
                else
                    table.insert(missing, inp.Item)
                end
            end
        end
        return missing
    end

    for _, ing in ipairs(recipe.Ingredients) do
        local needAmt = 1
        local have = invCounts[normalizeText(ing)] or 0
        if have < needAmt then
            table.insert(missing, ing)
        end
    end
    return missing
end

-- Helper: pick best recipe sorted from HIGHEST to LOWEST (for Auto Unlock locked OR Auto Mix/Cook unlocked)
local function pickBestRecipe(preferLocked)
    local discovered, _ = GameBridge.getDiscoveredRecipes()
    local inv = GameBridge.getInventoryCounts()

    local sorted = {}
    for _, r in ipairs(RECIPE_CATALOG) do
        table.insert(sorted, r)
    end
    table.sort(sorted, function(a, b)
        if a.BatchGross ~= b.BatchGross then
            return a.BatchGross > b.BatchGross
        end
        return a.ProfitPerMin > b.ProfitPerMin
    end)

    local candidates = {}
    for _, r in ipairs(sorted) do
        local isDiscovered = discovered[normalizeText(r.Name)] == true
        local missing = getMissingIngredientsForRecipe(r, inv)
        if preferLocked then
            if not isDiscovered then
                -- Accept either fully ready or pre-bakeable locked recipes so we unlock highest -> lowest
                local hardMissing = false
                for _, m in ipairs(missing) do
                    if not tostring(m):find("^PREBAKE:") then
                        hardMissing = true
                        break
                    end
                end
                if not hardMissing then
                    table.insert(candidates, { Recipe = r, Missing = missing, IsLocked = true })
                end
            end
        else
            -- Includes BOTH unlocked and locked-to-cook recipes, ordered highest -> lowest
            local hardMissing = false
            for _, m in ipairs(missing) do
                if not tostring(m):find("^PREBAKE:") then
                    hardMissing = true
                    break
                end
            end
            if not hardMissing then
                table.insert(candidates, { Recipe = r, Missing = missing, IsLocked = not isDiscovered })
            end
        end
    end

    return candidates
end

-- 7.6 Auto Mix + Cook to Glistening (Highest -> Lowest, auto pre-bakes Assembly base items!)
function AutoEngine.executeRecipeCycle(preferLocked)
    local targets = pickBestRecipe(preferLocked)
    if #targets == 0 then return false end

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace

    for _, entry in ipairs(targets) do
        local recipe = entry.Recipe
        local mixerPart, mixerPrompt = GameBridge.findTargetObject({ "mixer", "doughmixer", "mix" }, root)
        local ovenPart, ovenPrompt = nil, nil
        if recipe.Station == "Oven" then
            ovenPart, ovenPrompt = GameBridge.findTargetObject({ "oven", "furnace" }, root)
        end
        local benchPart, benchPrompt = nil, nil
        if recipe.Station == "Assembly" then
            benchPart, benchPrompt = GameBridge.findTargetObject({ "assemblybench", "assembly_bench", "assembly" }, root)
        end

        -- Handle missing raw ingredients OR pre-bake required Assembly base items first
        if #entry.Missing > 0 then
            local prebakeTarget = nil
            local fetched = false
            for _, ingName in ipairs(entry.Missing) do
                local pbName = tostring(ingName):match("^PREBAKE:(.+)$")
                if pbName then
                    prebakeTarget = RECIPE_BY_KEY[normalizeText(pbName)]
                else
                    local info = INGREDIENT_INFO[ingName]
                    if info then
                        if info.Source == "Market" and State.canSpendCash(info.Price) then
                            local stallPart, sp = GameBridge.findTargetObject({ info.Stall, ingName }, Workspace)
                            if stallPart then
                                GameBridge.teleportToCFrame(stallPart.CFrame * CFrame.new(0, 0, 3), 0.2)
                                if sp then Compat.firePrompt(sp) end
                                local remotes = GameBridge.scanRemotes(false)
                                for _, r in ipairs(remotes.Buy) do
                                    GameBridge.fireRemote(r, ingName, 1)
                                end
                                fetched = true
                            end
                        elseif info.Source == "Orchard" then
                            local fp, pr = GameBridge.findTargetObject({ ingName, "orchard", "fruit" }, Workspace)
                            if fp then
                                GameBridge.teleportToCFrame(fp.CFrame, 0.2)
                                if pr then Compat.firePrompt(pr) end
                                fetched = true
                            end
                        elseif info.Source == "Matcha" then
                            local mp, pr = GameBridge.findTargetObject({ "matcha", "tealeaf", "teamill" }, Workspace)
                            if mp then
                                GameBridge.teleportToCFrame(mp.CFrame, 0.2)
                                if pr then Compat.firePrompt(pr) end
                                fetched = true
                            end
                        end
                    end
                end
            end

            -- If Assembly recipe requires pre-baked base components (e.g. 3x Simple Cake / 6x Madeleine), bake them first!
            if prebakeTarget and mixerPart then
                local pbMixerPart, pbMixerPrompt = GameBridge.findTargetObject({ "mixer", "doughmixer", "mix" }, root)
                local pbOvenPart, pbOvenPrompt   = GameBridge.findTargetObject({ "oven", "furnace" }, root)
                if pbMixerPart and pbOvenPart then
                    State.StatusText = "Pre-Bake: " .. prebakeTarget.Name
                    GameBridge.teleportToCFrame(pbMixerPart.CFrame, 0.2)
                    if pbMixerPrompt and pbMixerPrompt.Enabled then
                        Compat.firePrompt(pbMixerPrompt)
                        task.wait(0.2)
                    end
                    local remotes = GameBridge.scanRemotes(false)
                    for _, r in ipairs(remotes.Mix) do
                        GameBridge.fireRemote(r, prebakeTarget.Ingredients, prebakeTarget.MixerIngredients, prebakeTarget.Name)
                    end
                    GameBridge.teleportToCFrame(pbOvenPart.CFrame, 0.2)
                    if pbOvenPrompt and pbOvenPrompt.Enabled then
                        Compat.firePrompt(pbOvenPrompt)
                        task.wait(0.2)
                    end
                    for _, r in ipairs(remotes.Cook) do
                        GameBridge.fireRemote(r, prebakeTarget.Name, prebakeTarget.Pan, "Glistening")
                    end
                    return true
                end
            end

            if not fetched then
                continue
            end
        end

        -- Step 1: Mix ingredients at Mixer (highest to lowest priority)
        if mixerPart and (State:isFeatureOn("AutoMix") or State:isFeatureOn("AutoUnlockRecipes")) then
            State.StatusText = (entry.IsLocked and "Unlock Mix: " or "Mix: ") .. recipe.Name
            GameBridge.teleportToCFrame(mixerPart.CFrame, 0.22)
            if mixerPrompt and mixerPrompt.Enabled then
                Compat.firePrompt(mixerPrompt)
                task.wait(0.25)
            end

            local remotes = GameBridge.scanRemotes(false)
            for _, r in ipairs(remotes.Mix) do
                GameBridge.fireRemote(r, recipe.Ingredients, recipe.MixerIngredients, recipe.Name)
            end

            -- Interact with open Mixer GUI if present
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, gui in ipairs(pg:GetChildren()) do
                    if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name:lower():find("mix") then
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                for _, ingName in ipairs(recipe.Ingredients) do
                                    if bt:find(ingName:lower(), 1, true) and not bt:find("robux") then
                                        GameBridge.safeClickGuiButton(btn)
                                        task.wait(0.05)
                                    end
                                end
                                if bt:find("mix") or bt:find("start") or bt:find("confirm") then
                                    GameBridge.safeClickGuiButton(btn)
                                    task.wait(0.35)
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Step 2: Cook in Oven (to Glistening) OR Assemble at Assembly Bench
        if recipe.Station == "Oven" and ovenPart and (State:isFeatureOn("AutoCookGlistening") or State:isFeatureOn("AutoUnlockRecipes")) then
            State.StatusText = (entry.IsLocked and "Unlock Cook: " or "Baking: ") .. recipe.Name
            GameBridge.teleportToCFrame(ovenPart.CFrame, 0.25)
            if ovenPrompt and ovenPrompt.Enabled then
                Compat.firePrompt(ovenPrompt)
                task.wait(0.25)
            end
            local remotes = GameBridge.scanRemotes(false)
            for _, r in ipairs(remotes.Cook) do
                GameBridge.fireRemote(r, recipe.Name, recipe.Pan, "Glistening")
            end

            -- Select pan/recipe & Bake inside Oven UI if open
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, gui in ipairs(pg:GetChildren()) do
                    if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and (gui.Name:lower():find("oven") or gui.Name:lower():find("bake") or gui.Name:lower():find("pan")) then
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                if (recipe.Pan and bt:find(recipe.Pan:lower(), 1, true)) or bt:find(recipe.Name:lower(), 1, true) then
                                    GameBridge.safeClickGuiButton(btn)
                                    task.wait(0.08)
                                end
                            end
                        end
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                if bt == "bake" or bt:find("start") or bt:find("cook") or bt:find("confirm") then
                                    GameBridge.safeClickGuiButton(btn)
                                    task.wait(0.25)
                                end
                            end
                        end
                    end
                end
            end
            return true

        elseif recipe.Station == "Assembly" and State:isFeatureOn("AutoAssembly") and benchPart then
            State.StatusText = (entry.IsLocked and "Unlock Assemble: " or "Assembling: ") .. recipe.Name
            GameBridge.teleportToCFrame(benchPart.CFrame, 0.25)
            if benchPrompt and benchPrompt.Enabled then
                Compat.firePrompt(benchPrompt)
                task.wait(0.25)
            end
            local remotes = GameBridge.scanRemotes(false)
            for _, r in ipairs(remotes.Assemble) do
                GameBridge.fireRemote(r, recipe.Name, recipe.AssemblyInputs, true)
            end
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, gui in ipairs(pg:GetChildren()) do
                    if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name:lower():find("assembl") then
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                if bt:find("assemble") or bt:find("start") or bt:find("craft") then
                                    GameBridge.safeClickGuiButton(btn)
                                    task.wait(0.3)
                                end
                            end
                        end
                    end
                end
            end
            return true
        end
    end

    return false
end

-- 7.7 Auto Put Cooked Food into Display Case (highest value finished goods first)
function AutoEngine.autoPutToDisplayCase()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not bp then return false end

    local cookedItems = {}
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") then
            local tn = tool.Name:lower()
            local isFinished = tool:GetAttribute("Baked") or tool:GetAttribute("Cooked") or tool:GetAttribute("Variant") or tool:GetAttribute("Quality") or tool:GetAttribute("SellPrice")
                or tn:find("glistening") or tn:find("golden") or tn:find("toasty") or tn:find("cake") or tn:find("tart") or tn:find("cookie")
                or tn:find("bread") or tn:find("croissant") or tn:find("pie") or tn:find("muffin") or tn:find("bun") or tn:find("tiramisu")
                or tn:find("puff") or tn:find("eclair") or tn:find("madeleine") or tn:find("macaron") or tn:find("financier") or tn:find("cheesecake")
                or tn:find("mochi") or tn:find("danish") or tn:find("brownie") or tn:find("scone") or tn:find("custard") or tn:find("waffle")
            local isRaw = tn:find("flour") or tn:find("butter") or tn:find("milk") or tn:find("egg") or tn:find("dough") or tn:find("batter") or tn:find("starter") or tn:find("leaf") or tn:find("powder") or tn:find("click tp") or tn:find("noclip") or tn:find("fling")
            if isFinished and not isRaw then
                local val = tool:GetAttribute("SellPrice") or tool:GetAttribute("Value") or 10
                if type(val) ~= "number" then val = 10 end
                local variant = tostring(tool:GetAttribute("Variant") or tool:GetAttribute("Quality") or ""):lower()
                if variant:find("glistening") then val = val * 2.2 end
                table.insert(cookedItems, { Tool = tool, Score = val })
            end
        end
    end

    if #cookedItems == 0 then return false end
    table.sort(cookedItems, function(a, b) return a.Score > b.Score end)

    local ownPlot = GameBridge.getOwnPlot()
    local dispPart, dispPrompt = GameBridge.findTargetObject({ "displaycase", "display_case", "display", "showcase", "counter" }, ownPlot or Workspace)
    if not dispPart then return false end

    State.StatusText = "Stocking Display Case"
    GameBridge.teleportToCFrame(dispPart.CFrame, 0.22)

    local remotes = GameBridge.scanRemotes(false)
    local stocked = false

    -- Equip highest-value baked item and stock via ProximityPrompt / Remote / E key
    for i = 1, math.min(#cookedItems, 4) do
        local tool = cookedItems[i].Tool
        if tool and tool.Parent == bp then
            local _, _, hum = GameBridge.getCharacter()
            if hum then
                pcall(function() hum:EquipTool(tool) end)
                task.wait(0.12)
            end
            for _, r in ipairs(remotes.Display) do
                if GameBridge.fireRemote(r, dispPart, tool) or GameBridge.fireRemote(r, tool.Name) then
                    stocked = true
                end
            end
            if dispPrompt and dispPrompt.Enabled then
                Compat.firePrompt(dispPrompt)
                Compat.sendKey(Enum.KeyCode.E, 0.18)
                stocked = true
            end
            task.wait(0.14)
        end
    end

    return stocked
end

-- 7.8 Auto Assign Workers (Cash Register -> Workstations -> Pantry)
function AutoEngine.autoAssignWorkers()
    local now = os.clock()
    if (now - State.LastAssignTime) < 10 then return false end
    State.LastAssignTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local remotes = GameBridge.scanRemotes(false)

    -- 1. Check if Cash Register Lv2+ has an open helper slot
    local regPart, regPrompt = GameBridge.findTargetObject({ "cashregister", "cash_register", "register", "checkout" }, root)
    if regPart then
        local regLevel = regPart:GetAttribute("Level") or 1
        local hasWorker = regPart:GetAttribute("Worker") or regPart:GetAttribute("Helper") or regPart:GetAttribute("AssignedHelper")
        if regLevel >= 2 and not hasWorker then
            for _, r in ipairs(remotes.Worker) do
                if GameBridge.fireRemote(r, "Assign", regPart) then
                    State.StatusText = "Assigned Register Worker"
                end
            end
            GameBridge.teleportToCFrame(regPart.CFrame, 0.2)
            if regPrompt and regPrompt.Enabled then
                Compat.firePrompt(regPrompt)
                task.wait(0.2)
            end
        end
    end

    -- 2. Assign free helpers to unoccupied Workstations
    for _, desc in ipairs(root:GetDescendants()) do
        if (desc:IsA("Model") or desc:IsA("BasePart")) and matchesAnyKeyword(desc.Name, { "workstation", "helperstation", "workerstation" }) then
            local hasWorker = desc:GetAttribute("Worker") or desc:GetAttribute("Helper") or desc:GetAttribute("AssignedHelper") or desc:GetAttribute("Occupied")
            if not hasWorker then
                local part = GameBridge.getBasePart(desc)
                if part then
                    for _, r in ipairs(remotes.Worker) do
                        GameBridge.fireRemote(r, "Assign", desc)
                    end
                    GameBridge.teleportToCFrame(part.CFrame, 0.2)
                    for _, p in ipairs(desc:GetDescendants()) do
                        if p:IsA("ProximityPrompt") and p.Enabled then
                            Compat.firePrompt(p)
                            State.StatusText = "Assigned Workstation Worker"
                            task.wait(0.2)
                            break
                        end
                    end
                end
            end
        end
    end

    -- 3. Check Mailbox to hire a new helper ($500) if affordable & under cap
    local mailPart, mailPrompt = GameBridge.findTargetObject({ "mailbox", "mail", "letter" }, root)
    if mailPart and mailPrompt and mailPrompt.Enabled and State.canSpendCash(500) then
        local helperCount = LocalPlayer:GetAttribute("HelperCount") or LocalPlayer:GetAttribute("Workers") or 0
        if type(helperCount) == "number" and helperCount < 16 then
            GameBridge.teleportToCFrame(mailPart.CFrame, 0.22)
            Compat.firePrompt(mailPrompt)
            task.wait(0.25)
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, gui in ipairs(pg:GetChildren()) do
                    if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" and gui.Name:lower():find("mail") then
                        for _, btn in ipairs(gui:GetDescendants()) do
                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                if (bt:find("hire") or bt:find("select") or bt:find("confirm") or bt:find("accept")) and GameBridge.isInGameCurrencyText(btn.Text) then
                                    local c = GameBridge.extractCashCost(btn.Text) or 500
                                    if State.canSpendCash(c) then
                                        GameBridge.safeClickGuiButton(btn)
                                        State.StatusText = "Hired New Worker"
                                        task.wait(0.2)
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

-- 7.9 Auto Switch Workstation Recipe to Highest Earning for Each Workstation Level
function AutoEngine.autoSwitchWorkstationRecipes()
    local now = os.clock()
    if (now - State.LastSwitchTime) < 12 then return false end
    State.LastSwitchTime = now

    local ownPlot = GameBridge.getOwnPlot()
    if not ownPlot then return false end

    local _, discCount = GameBridge.getDiscoveredRecipes()
    local discovered, _ = GameBridge.getDiscoveredRecipes()
    local inv = GameBridge.getInventoryCounts()
    local remotes = GameBridge.scanRemotes(false)

    local workstations = {}
    for _, desc in ipairs(ownPlot:GetDescendants()) do
        if (desc:IsA("Model") or desc:IsA("BasePart")) and matchesAnyKeyword(desc.Name, { "workstation", "helperstation", "workerstation" }) then
            table.insert(workstations, desc)
        end
    end

    if #workstations == 0 then return false end

    -- Map Workstation Level -> Max Recipe Tier Rank (Lv1=Easy, Lv2=Advanced, Lv3=Hard, Lv4=VeryHard, Lv5=Masterpiece)
    local switched = false
    for _, wsObj in ipairs(workstations) do
        local wsLv = tonumber(wsObj:GetAttribute("Level") or wsObj:GetAttribute("StationLevel")) or 1
        local maxTierRank = math.clamp(wsLv, 1, 5)
        local wsPart = GameBridge.getBasePart(wsObj)

        -- Build ingredient pool including market stock so workers never stall on out-of-stock flavors
        local bestRecipe = nil
        local bestScore = -1

        for _, r in ipairs(RECIPE_CATALOG) do
            if r.Station == "Oven" and r.TierRank <= maxTierRank then
                local unlocked = (discCount == 0) or discovered[normalizeText(r.Name)] == true
                if unlocked then
                    local missing = getMissingIngredientsForRecipe(r, inv)
                    -- Prefer recipes whose ingredients are currently stocked (or basics Flour/Butter/Milk/Egg)
                    local stockPenalty = (#missing == 0) and 1.0 or 0.15
                    local score = r.ProfitPerMin * stockPenalty
                    if score > bestScore then
                        bestScore = score
                        bestRecipe = r
                    end
                end
            end
        end

        local currentRecipe = wsObj:GetAttribute("Recipe") or wsObj:GetAttribute("SelectedRecipe") or wsObj:GetAttribute("CurrentRecipe")
        if bestRecipe and (not currentRecipe or normalizeText(currentRecipe) ~= normalizeText(bestRecipe.Name)) then
            State.StatusText = "WS -> " .. bestRecipe.Name
            for _, r in ipairs(remotes.SetRecipe) do
                if GameBridge.fireRemote(r, wsObj, bestRecipe.Name) then
                    switched = true
                end
            end
            if wsPart then
                GameBridge.teleportToCFrame(wsPart.CFrame, 0.2)
                for _, p in ipairs(wsObj:GetDescendants()) do
                    if p:IsA("ProximityPrompt") and p.Enabled then
                        Compat.firePrompt(p)
                        task.wait(0.25)
                        break
                    end
                end
                local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if pg then
                    for _, gui in ipairs(pg:GetChildren()) do
                        if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" then
                            local gn = gui.Name:lower()
                            if gn:find("workstation") or gn:find("recipe") or gn:find("helper") then
                                for _, btn in ipairs(gui:GetDescendants()) do
                                    if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                        local bt = (btn.Name .. " " .. btn.Text):lower()
                                        if bt:find(bestRecipe.Name:lower(), 1, true) then
                                            GameBridge.safeClickGuiButton(btn)
                                            switched = true
                                            task.wait(0.1)
                                        elseif bt:find("set recipe") or bt:find("select") or bt:find("confirm") then
                                            GameBridge.safeClickGuiButton(btn)
                                            task.wait(0.1)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return switched
end

-- 7.10 Auto Upgrade Workers (Chef $100 first across roster, then Masterchef $4,000)
function AutoEngine.autoUpgradeWorkers()
    local now = os.clock()
    if (now - State.LastWorkerTime) < 8 then return false end
    State.LastWorkerTime = now

    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local upgraded = false

    -- Check open Helper/Worker GUI cards for Promote / Upgrade buttons
    if pg then
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" then
                local gn = gui.Name:lower()
                if gn:find("helper") or gn:find("worker") or gn:find("staff") or gn:find("animal") then
                    for _, btn in ipairs(gui:GetDescendants()) do
                        if btn:IsA("TextButton") and btn.Visible and btn.Active then
                            local bt = (btn.Name .. " " .. btn.Text):lower()
                            if bt:find("promote") or bt:find("upgrade") or bt:find("level up") then
                                local cost = GameBridge.extractCashCost(btn.Text) or 100
                                if GameBridge.isInGameCurrencyText(btn.Text) and State.canSpendCash(cost) then
                                    GameBridge.safeClickGuiButton(btn)
                                    upgraded = true
                                    State.StatusText = "Upgraded Worker"
                                    task.wait(0.15)
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- Also fire worker promotion remotes / interact with owned worker NPCs in own plot
    local ownPlot = GameBridge.getOwnPlot()
    if ownPlot then
        local remotes = GameBridge.scanRemotes(false)
        for _, desc in ipairs(ownPlot:GetDescendants()) do
            if desc:IsA("Model") and desc:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(desc) then
                local rank = tostring(desc:GetAttribute("Rank") or desc:GetAttribute("Tier") or "Apprentice"):lower()
                local xp   = tonumber(desc:GetAttribute("XP") or desc:GetAttribute("Exp")) or 0
                local cost = (rank:find("apprentice") and 100) or (rank:find("chef") and 4000) or 0
                local canPromote = (rank:find("apprentice") and xp >= 50) or (rank == "chef" and xp >= 800)
                if canPromote and cost > 0 and State.canSpendCash(cost) then
                    for _, r in ipairs(remotes.Worker) do
                        if GameBridge.fireRemote(r, "Promote", desc) or GameBridge.fireRemote(r, "Upgrade", desc) then
                            upgraded = true
                            State.StatusText = "Promoted " .. desc.Name
                        end
                    end
                end
            end
        end
    end

    return upgraded
end

-- 7.11 Auto Upgrade Items ("upgrade the things that is needed first")
function AutoEngine.autoUpgradeNeededItems()
    local now = os.clock()
    if (now - State.LastUpgradeTime) < 5 then return false end
    State.LastUpgradeTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local _, discCount = GameBridge.getDiscoveredRecipes()
    local remotes = GameBridge.scanRemotes(false)

    -- Sort rules explicitly by Priority (1 = most essential first)
    local rules = {}
    for _, r in ipairs(UPGRADE_PRIORITY_RULES) do
        table.insert(rules, r)
    end
    table.sort(rules, function(a, b) return a.Priority < b.Priority end)

    -- First check if we should purchase missing key equipment (Assembly Bench, 2nd Oven, Workstation, Pantry)
    for _, eq in ipairs(EQUIPMENT_PURCHASE_PRIORITY) do
        if discCount >= eq.MinDiscoveries and State.canSpendCash(eq.Cost) then
            local ownedCount = 0
            if ownPlot then
                for _, d in ipairs(ownPlot:GetDescendants()) do
                    if (d:IsA("Model") or d:IsA("BasePart")) and matchesAnyKeyword(d.Name, eq.Keywords) then
                        ownedCount = ownedCount + 1
                    end
                end
            end
            local maxOwn = eq.MaxOwned or 1
            if ownedCount < maxOwn then
                local shopPart, shopPrompt = GameBridge.findTargetObject(eq.Keywords, Workspace)
                if shopPart and shopPart:IsDescendantOf(Workspace) and (not ownPlot or not shopPart:IsDescendantOf(ownPlot)) then
                    State.StatusText = "Buying " .. eq.Name
                    GameBridge.teleportToCFrame(shopPart.CFrame * CFrame.new(0, 0, 3), 0.25)
                    if shopPrompt and shopPrompt.Enabled then
                        Compat.firePrompt(shopPrompt)
                        task.wait(0.25)
                    end
                    return true
                end
            end
        end
    end

    -- Evaluate upgrades in strict priority order
    for _, rule in ipairs(rules) do
        if discCount >= rule.MinDiscoveries and State.canSpendCash(rule.EstCost) then
            local stationPart, _ = GameBridge.findTargetObject(rule.StationPattern, root)
            if stationPart then
                local stationObj = stationPart:FindFirstAncestorOfClass("Model") or stationPart
                local curLv = tonumber(stationObj:GetAttribute("Level") or stationObj:GetAttribute("UpgradeLevel") or stationObj:GetAttribute("Tier")) or 1

                if curLv < rule.TargetLevel then
                    State.StatusText = "Upgrading " .. rule.Reason
                    GameBridge.teleportToCFrame(stationPart.CFrame, 0.22)

                    -- Attempt F upgrade hotkey (Build a Bakery's native Upgrade hotkey) + Prompt + Remote
                    local upgraded = false
                    for _, r in ipairs(remotes.Upgrade) do
                        if GameBridge.fireRemote(r, stationObj) or GameBridge.fireRemote(r, stationObj.Name) then
                            upgraded = true
                        end
                    end

                    for _, d in ipairs(stationObj:GetDescendants()) do
                        if d:IsA("ProximityPrompt") and d.Enabled then
                            local txt = (d.ActionText .. " " .. d.ObjectText .. " " .. d.Name):lower()
                            if (txt:find("upgrade") or txt:find("level") or txt:find("improve")) and GameBridge.isInGameCurrencyText(txt) then
                                Compat.firePrompt(d)
                                upgraded = true
                                break
                            end
                        end
                    end

                    if not upgraded then
                        Compat.sendKey(Enum.KeyCode.F, 0.12)
                        task.wait(0.22)
                        -- Confirm in-game currency upgrade popup if shown
                        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                        if pg then
                            for _, gui in ipairs(pg:GetChildren()) do
                                if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" then
                                    local gn = gui.Name:lower()
                                    if gn:find("upgrade") or gn:find("confirm") or gn:find("station") or gn:find("machine") then
                                        for _, btn in ipairs(gui:GetDescendants()) do
                                            if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                                local bt = (btn.Name .. " " .. btn.Text):lower()
                                                if (bt:find("upgrade") or bt:find("buy") or bt:find("confirm")) and GameBridge.isInGameCurrencyText(btn.Text) then
                                                    local cost = GameBridge.extractCashCost(btn.Text) or rule.EstCost
                                                    if State.canSpendCash(cost) then
                                                        GameBridge.safeClickGuiButton(btn)
                                                        upgraded = true
                                                        break
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end

                    if upgraded then
                        return true
                    end
                end
            end
        end
    end

    return false
end

-- 7.12 Auto Expand Bakery & Patio (STRICTLY USES IN-GAME CURRENCY ONLY — NEVER ROBUX!)
function AutoEngine.autoExpandInGameCurrency()
    local now = os.clock()
    if (now - State.LastExpandTime) < 20 then return false end
    State.LastExpandTime = now

    local ownPlot = GameBridge.getOwnPlot()
    local root = ownPlot or Workspace
    local remotes = GameBridge.scanRemotes(false)

    local expandKeywords = { "expandpatio", "expand_patio", "expandbakery", "expand_bakery", "expandplot", "expand" }
    local bestPrompt = nil
    local bestPart = nil

    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled then
            local full = (desc.Name .. " " .. desc.ActionText .. " " .. desc.ObjectText)
            if desc.Parent then
                full = full .. " " .. desc.Parent.Name
                if desc.Parent.Parent then full = full .. " " .. desc.Parent.Parent.Name end
            end
            -- Hard block any Robux expansion prompt!
            if matchesAnyKeyword(full, expandKeywords) and GameBridge.isInGameCurrencyText(full) then
                local part = GameBridge.getBasePart(desc)
                if part then
                    bestPrompt = desc
                    bestPart = part
                    break
                end
            end
        end
    end

    if bestPart and bestPrompt then
        local cost = GameBridge.extractCashCost(bestPrompt.ObjectText) or GameBridge.extractCashCost(bestPrompt.ActionText)
        if cost and not State.canSpendCash(cost) then
            return false
        end
        State.StatusText = "Expanding (In-Game Cash)"
        GameBridge.teleportToCFrame(bestPart.CFrame, 0.25)
        Compat.firePrompt(bestPrompt)
        task.wait(0.3)

        -- Confirm ONLY in-game currency expansion dialog
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _, gui in ipairs(pg:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "QuiScriptGui" then
                    local gn = gui.Name:lower()
                    if gn:find("expand") or gn:find("patio") or gn:find("build") or gn:find("confirm") then
                        -- Scan whole dialog text for any Robux mention before clicking
                        local dialogText = ""
                        for _, d in ipairs(gui:GetDescendants()) do
                            if d:IsA("TextLabel") or d:IsA("TextButton") then
                                dialogText = dialogText .. " " .. (d.Text or "")
                            end
                        end
                        if GameBridge.isInGameCurrencyText(dialogText) then
                            for _, btn in ipairs(gui:GetDescendants()) do
                                if btn:IsA("TextButton") and btn.Visible and btn.Active then
                                    local bt = (btn.Name .. " " .. btn.Text):lower()
                                    if (bt:find("expand") or bt:find("confirm") or bt:find("buy") or bt:find("yes")) and not bt:find("cancel") and not bt:find("no") then
                                        local btnCost = GameBridge.extractCashCost(btn.Text) or cost or 0
                                        if GameBridge.isInGameCurrencyText(btn.Text) and State.canSpendCash(btnCost) then
                                            GameBridge.safeClickGuiButton(btn)
                                            State.StatusText = "Expanded Bakery!"
                                            return true
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        for _, r in ipairs(remotes.Expand) do
            if GameBridge.fireRemote(r, bestPart, "Cash") or GameBridge.fireRemote(r, bestPart, "Coins") then
                State.StatusText = "Expanded (In-Game Cash)"
                return true
            end
        end
    end

    return false
end

--==============================================================================
-- 8. AUTONOMOUS COORDINATOR LOOP (NO TELEPORT THRASHING)
--==============================================================================
local function runAutomationCoordinator()
    task.spawn(function()
        while type(_G.QuiScriptStopped) ~= "boolean" or not _G.QuiScriptStopped do
            local ok, err = pcall(function()
                -- Non-teleporting background helpers run cleanly every cycle
                if State:isFeatureOn("AutoHoldMoney") or State:isFeatureOn("AutoDisplayCase") or State:isFeatureOn("AutoPlayAll") then
                    AutoEngine.collectRegisterAndClaims()
                end

                if State:isFeatureOn("AutoUpgradeWorkers") then
                    AutoEngine.autoUpgradeWorkers()
                end

                if State:isFeatureOn("AutoSwitchRecipe") then
                    AutoEngine.autoSwitchWorkstationRecipes()
                end

                -- Serialized world tasks (one movement task at a time to avoid teleport jitter)
                if State:isFeatureOn("AutoDisplayCase") then
                    if AutoEngine.autoPutToDisplayCase() then
                        task.wait(0.35)
                        return
                    end
                end

                if State:isFeatureOn("AutoUnlockRecipes") then
                    if AutoEngine.executeRecipeCycle(true) then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoMix") or State:isFeatureOn("AutoCookGlistening") or State:isFeatureOn("AutoAssembly") then
                    if AutoEngine.executeRecipeCycle(false) then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoBuyMarket") then
                    if AutoEngine.autoBuyMarketStock() then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoCollectFruits") then
                    if AutoEngine.autoCollectFruits() then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoMatchaJob") then
                    if AutoEngine.autoDoMatchaJob() then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoAssignWorkers") then
                    AutoEngine.autoAssignWorkers()
                end

                if State:isFeatureOn("AutoUpgradeItems") then
                    if AutoEngine.autoUpgradeNeededItems() then
                        task.wait(0.5)
                        return
                    end
                end

                if State:isFeatureOn("AutoExpand") then
                    if AutoEngine.autoExpandInGameCurrency() then
                        task.wait(0.5)
                        return
                    end
                end

                -- Reset idle status if no automation active
                if not State.AutoPlayAll
                    and not State.AutoUnlockRecipes
                    and not State.AutoMix
                    and not State.AutoCookGlistening
                    and not State.AutoAssembly
                    and not State.AutoBuyMarket
                    and not State.AutoCollectFruits
                    and not State.AutoMatchaJob
                    and not State.AutoDisplayCase
                    and not State.AutoUpgradeItems
                    and not State.AutoExpand
                then
                    State.StatusText = "Ready"
                end
            end)

            if not ok and err then
                State.StatusText = "Loop Recovering..."
            end

            task.wait(0.65)
        end
    end)
end

-- Heartbeat & Stepped player mechanics loop
trackConn(RunService.Heartbeat:Connect(function()
    applyWalkAndJump()
    updateFlyPhysics()
end))

trackConn(RunService.Stepped:Connect(function()
    applyNoClip()
end))

trackConn(LocalPlayer.CharacterAdded:Connect(function()
    stopFlyPhysics()
    PlayerEngine.NoclipToolOn = false
    task.wait(0.6)
    applyWalkAndJump()
end))

--==============================================================================
-- 9. VERY SMALL, SLEEK, DRAGGABLE QUISCRIPT GUI
--==============================================================================
local GuiParent = Compat.getGuiParent()

-- Remove any stale GUI from prior run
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

-- Drag helper that distinguishes tap/click from drag cleanly (works on PC & Mobile Touch)
local function attachDraggable(handleObj, targetObj, onTap)
    local dragging = false
    local dragStart = nil
    local startOffset = nil
    local movedDist = 0
    local activeInput = nil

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
                local anchorX = targetObj.AnchorPoint.X
                local anchorY = targetObj.AnchorPoint.Y
                local minX = -vp.X * anchorX + 4
                local maxX = vp.X * (1 - anchorX) - targetObj.AbsoluteSize.X - 4
                local minY = -vp.Y * anchorY + 4
                local maxY = vp.Y * (1 - anchorY) - targetObj.AbsoluteSize.Y - 4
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
            dragging = false
            dragStart = nil
            activeInput = nil
            if wasTap and type(onTap) == "function" then
                onTap()
            end
        end
    end))
end

-- 9.1 Small Draggable "Q" Logo Button (34x34 px — tap to open/close QuiScript)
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

-- 9.2 Very Small Compact QuiScript Main Menu (294 x 358 px)
local MainGui = Instance.new("ScreenGui")
MainGui.Name = "QuiScriptGui"
MainGui.ResetOnSpawn = false
MainGui.IgnoreGuiInset = true
MainGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MainGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainWindow"
MainFrame.Size = UDim2.new(0, 294, 0, 358)
MainFrame.Position = UDim2.new(0.5, -147, 0.5, -179)
MainFrame.BackgroundColor3 = Color3.fromRGB(17, 19, 25)
MainFrame.BackgroundTransparency = 0.04
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Parent = MainGui
makeCorner(MainFrame, 9)
makeStroke(MainFrame, Color3.fromRGB(64, 70, 88), 1.1, 0.2)

-- Header Bar (28px tall)
local Header = Instance.new("Frame")
Header.Name = "Header"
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
TitleLbl.Size = UDim2.new(1, -64, 1, 0)
TitleLbl.Position = UDim2.new(0, 9, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "QuiScript  ·  VIP"
TitleLbl.TextColor3 = Color3.fromRGB(246, 184, 76)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 12
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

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

-- Two Main Tabs Bar: [Main] and [Player]
local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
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

-- Status Footer Strip (20px)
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
StatusLbl.Text = "Cash: $0  |  Ready"
StatusLbl.TextColor3 = Color3.fromRGB(165, 174, 194)
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 10
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
StatusLbl.Parent = Footer

-- Tab Content Containers (scrollable, slim custom scrollbars)
local function createTabPage(name, visible)
    local sf = Instance.new("ScrollingFrame")
    sf.Name = name
    sf.Size = UDim2.new(1, -14, 1, -86)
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
    TabMainBtn.BackgroundColor3 = isMain and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(28, 31, 42)
    TabMainBtn.TextColor3       = isMain and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(170, 178, 196)
    TabPlayerBtn.BackgroundColor3 = (not isMain) and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(28, 31, 42)
    TabPlayerBtn.TextColor3       = (not isMain) and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(170, 178, 196)
end

trackConn(TabMainBtn.MouseButton1Click:Connect(function() setActiveTab("Main") end))
trackConn(TabPlayerBtn.MouseButton1Click:Connect(function() setActiveTab("Player") end))

-- 9.3 Very Small Mini-GUI Bar (optional compact strip toggled from Player Tab or "-" button)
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

local function setMiniGuiMode(enabled)
    State.MiniGuiMode = enabled
    if enabled then
        MainFrame.Visible = false
        MiniBar.Visible = true
    else
        MiniBar.Visible = false
        MainFrame.Visible = true
    end
    if ToggleRefreshers and ToggleRefreshers.MiniGuiMode then
        ToggleRefreshers.MiniGuiMode()
    end
end

local function toggleMainWindow()
    if State.MiniGuiMode then
        setMiniGuiMode(false)
    else
        MainFrame.Visible = not MainFrame.Visible
    end
    LogoStroke.Color = MainFrame.Visible and Color3.fromRGB(92, 224, 152) or Color3.fromRGB(246, 184, 76)
end

-- Optional PC hotkey toggle (RightShift) in addition to tapping the draggable 'Q' logo
trackConn(UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        toggleMainWindow()
    end
end))

attachDraggable(LogoBtn, LogoBtn, toggleMainWindow)
attachDraggable(Header, MainFrame, nil)
attachDraggable(MiniBar, MiniBar, nil)

trackConn(MiniBtn.MouseButton1Click:Connect(function() setMiniGuiMode(true) end))
trackConn(CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniBar.Visible = false
    LogoStroke.Color = Color3.fromRGB(246, 184, 76)
end))
trackConn(MiniFullBtn.MouseButton1Click:Connect(function() setMiniGuiMode(false) end))

-- Mobile Touch Fly Up/Down compact floating pad (visible ONLY while Fly is enabled)
local FlyPad = Instance.new("Frame")
FlyPad.Name = "FlyPad"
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
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        PlayerEngine.FlyUpHeld = true
    end
end))
trackConn(FlyUpBtn.InputEnded:Connect(function() PlayerEngine.FlyUpHeld = false end))
trackConn(FlyDownBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        PlayerEngine.FlyDownHeld = true
    end
end))
trackConn(FlyDownBtn.InputEnded:Connect(function() PlayerEngine.FlyDownHeld = false end))

-- UI Builder Helpers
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

local ToggleRefreshers = {}

local function addToggleRow(parent, label, stateKey, order, onChanged)
    local row = Instance.new("TextButton")
    row.Name = stateKey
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
        if type(onChanged) == "function" then
            onChanged(State[stateKey])
        end
    end))

    return row, refresh
end

--==============================================================================
-- 9.4 MAIN TAB CONTENTS
--==============================================================================

-- 1) VERY SMALL PLAYERS DROPDOWN WITH DOWNWARD ARROW ("v") + TAP / GO TO TP
local PlayerDropWrap = Instance.new("Frame")
PlayerDropWrap.Name = "PlayersDropdown"
PlayerDropWrap.Size = UDim2.new(1, 0, 0, 24)
PlayerDropWrap.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
PlayerDropWrap.BorderSizePixel = 0
PlayerDropWrap.ClipsDescendants = true
PlayerDropWrap.LayoutOrder = 1
PlayerDropWrap.Parent = PageMain
makeCorner(PlayerDropWrap, 5)
makeStroke(PlayerDropWrap, Color3.fromRGB(56, 62, 80), 1, 0.35)

local PlayerDropHeader = Instance.new("TextButton")
PlayerDropHeader.Name = "DropHeader"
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

-- Very small downward arrow pointing below
local PlayerDropArrow = Instance.new("TextLabel")
PlayerDropArrow.Name = "DownArrow"
PlayerDropArrow.Size = UDim2.new(0, 14, 0, 14)
PlayerDropArrow.Position = UDim2.new(1, -20, 0.5, -7)
PlayerDropArrow.BackgroundTransparency = 1
PlayerDropArrow.Text = "▾"
PlayerDropArrow.TextColor3 = Color3.fromRGB(246, 184, 76)
PlayerDropArrow.Font = Enum.Font.GothamBold
PlayerDropArrow.TextSize = 10
PlayerDropArrow.Parent = PlayerDropHeader

local PlayerListBox = Instance.new("ScrollingFrame")
PlayerListBox.Name = "PlayerList"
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
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
            c:Destroy()
        end
    end

    local list = Players:GetPlayers()
    PlayerDropTitle.Text = string.format("Players (%d)", #list)

    local order = 1
    for _, plr in ipairs(list) do
        if plr ~= LocalPlayer then
            local itemRow = Instance.new("TextButton")
            itemRow.Size = UDim2.new(1, 0, 0, 22)
            itemRow.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
            itemRow.BorderSizePixel = 0
            itemRow.Text = ""
            itemRow.AutoButtonColor = false
            itemRow.LayoutOrder = order
            itemRow.Parent = PlayerListBox
            makeCorner(itemRow, 4)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size = UDim2.new(1, -48, 1, 0)
            nameLbl.Position = UDim2.new(0, 6, 0, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
            nameLbl.TextColor3 = Color3.fromRGB(215, 220, 232)
            nameLbl.Font = Enum.Font.GothamMedium
            nameLbl.TextSize = 10
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.Parent = itemRow

            local goBtn = Instance.new("TextButton")
            goBtn.Size = UDim2.new(0, 40, 0, 16)
            goBtn.Position = UDim2.new(1, -43, 0.5, -8)
            goBtn.BackgroundColor3 = Color3.fromRGB(246, 184, 76)
            goBtn.Text = "Go To"
            goBtn.TextColor3 = Color3.fromRGB(18, 20, 26)
            goBtn.Font = Enum.Font.GothamBold
            goBtn.TextSize = 9
            goBtn.BorderSizePixel = 0
            goBtn.Parent = itemRow
            makeCorner(goBtn, 4)

            -- Tapping either the player row OR "Go To" teleports right to that player
            trackConn(goBtn.MouseButton1Click:Connect(function()
                PlayerEngine.goToPlayer(plr)
            end))
            trackConn(itemRow.MouseButton1Click:Connect(function()
                PlayerEngine.goToPlayer(plr)
            end))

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
trackConn(Players.PlayerRemoving:Connect(function()
    task.delay(0.2, rebuildPlayerList)
end))
rebuildPlayerList()

-- 2) MASTER AUTO PLAY + ALL MAIN TAB AUTOMATION TOGGLES
addSectionLabel(PageMain, "AUTO PLAY & BAKERY", 2)

local refreshAutoAll
_, refreshAutoAll = addToggleRow(PageMain, "Auto Play All (Full Bakery Loop)", "AutoPlayAll", 3, function(on)
    MiniAutoBtn.Text = on and "Auto:ON" or "Auto:OFF"
    MiniAutoBtn.BackgroundColor3 = on and Color3.fromRGB(246, 184, 76) or Color3.fromRGB(30, 34, 46)
    MiniAutoBtn.TextColor3 = on and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 236)
    State.StatusText = on and "Auto Play Active" or "Ready"
end)

addToggleRow(PageMain, "Auto Unlock Recipes (High->Low)", "AutoUnlockRecipes", 4)
addToggleRow(PageMain, "Auto Cook (Glistening Perfect)", "AutoCookGlistening", 5)
addToggleRow(PageMain, "Auto Mix (High->Low)", "AutoMix", 6)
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

-- Auto Hold Money (5k+) with inline compact mode selector pill
local HoldRow = Instance.new("Frame")
HoldRow.Size = UDim2.new(1, 0, 0, 25)
HoldRow.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
HoldRow.BorderSizePixel = 0
HoldRow.LayoutOrder = 18
HoldRow.Parent = PageMain
makeCorner(HoldRow, 5)

local HoldToggleBtn = Instance.new("TextButton")
HoldToggleBtn.Size = UDim2.new(1, -86, 1, 0)
HoldToggleBtn.BackgroundTransparency = 1
HoldToggleBtn.Text = "  Auto Hold Money (5k+)"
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
        if m.Key == State.HoldMoneyMode then
            HoldModeBtn.Text = m.Label
            return
        end
    end
    State.HoldMoneyMode = "Reserve5k"
    HoldModeBtn.Text = "Reserve 5k"
end
updateHoldModeLabel()

local HoldDot = Instance.new("Frame")
HoldDot.Size = UDim2.new(0, 7, 0, 7)
HoldDot.Position = UDim2.new(0, 6, 0.5, -3.5)
HoldDot.BackgroundColor3 = Color3.fromRGB(75, 82, 100)
HoldDot.BorderSizePixel = 0
HoldDot.Parent = HoldRow
makeCorner(HoldDot, 4)
HoldToggleBtn.Position = UDim2.new(0, 14, 0, 0)
HoldToggleBtn.Size = UDim2.new(1, -100, 1, 0)
HoldToggleBtn.Text = "Auto Hold Money (5k+)"

local function refreshHoldDot()
    HoldDot.BackgroundColor3 = State.AutoHoldMoney and Color3.fromRGB(92, 224, 152) or Color3.fromRGB(75, 82, 100)
end
refreshHoldDot()

trackConn(HoldToggleBtn.MouseButton1Click:Connect(function()
    State.AutoHoldMoney = not State.AutoHoldMoney
    refreshHoldDot()
end))

trackConn(HoldModeBtn.MouseButton1Click:Connect(function()
    local curIdx = 1
    for i, m in ipairs(HOLD_MODES) do
        if m.Key == State.HoldMoneyMode then curIdx = i break end
    end
    local nxt = HOLD_MODES[(curIdx % #HOLD_MODES) + 1]
    State.HoldMoneyMode = nxt.Key
    HoldModeBtn.Text = nxt.Label
    persistSettings()
end))

addToggleRow(PageMain, "Auto Expand (In-Game Cash Only)", "AutoExpand", 19)

--==============================================================================
-- 9.5 PLAYER TAB CONTENTS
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

    -- Compact custom slider track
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
        if fireApply then
            onApply(v)
        end
    end

    local sliding = false
    local function updateFromX(px)
        local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        local v = minVal + p * (maxVal - minVal)
        setValue(v, true)
    end

    trackConn(track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateFromX(i.Position.X)
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(i)
        if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(i.Position.X)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end))

    trackConn(setBtn.MouseButton1Click:Connect(function()
        setValue(inputBox.Text, true)
    end))
    trackConn(inputBox.FocusLost:Connect(function(enter)
        if enter then
            setValue(inputBox.Text, true)
        end
    end))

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
    if not on then stopFlyPhysics() end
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

addActionBtn(PagePlayer, "+ Give Click TP Tool", true, 13, function()
    PlayerEngine.giveClickTPTool()
end)

addActionBtn(PagePlayer, "+ Give NoClip Tool", true, 14, function()
    PlayerEngine.giveNoClipTool()
end)

addActionBtn(PagePlayer, "+ Give TP Fling Tool", true, 15, function()
    PlayerEngine.giveTPFlingTool()
end)

addActionBtn(PagePlayer, "Reset Player Stats & Close Fly/Clip", false, 16, function()
    State.SpeedEnabled  = false
    State.JumpEnabled   = false
    State.InfiniteJump  = false
    State.FlyEnabled    = false
    State.NoClipEnabled = false
    State.WalkSpeed     = 16
    State.JumpPower     = 50
    State.FlySpeed      = 55
    SpeedCtrl.SetValue(16, false)
    JumpCtrl.SetValue(50, false)
    FlyCtrl.SetValue(55, false)
    stopFlyPhysics()
    FlyPad.Visible = false
    local _, _, hum = GameBridge.getCharacter()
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

-- Wire MiniBar chips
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
    if not State.FlyEnabled then stopFlyPhysics() end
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

-- Live Footer Telemetry Refresh
task.spawn(function()
    while type(_G.QuiScriptStopped) ~= "boolean" or not _G.QuiScriptStopped do
        local cash = GameBridge.getCash()
        local holdTag = ""
        if State.AutoHoldMoney then
            holdTag = (cash >= State.HoldMoneyTarget) and " [HOLD 5K+]" or " [BUILDING]"
        end
        StatusLbl.Text = string.format(
            "$%s%s  |  %s",
            tostring(cash),
            holdTag,
            tostring(State.StatusText)
        )
        task.wait(1.0)
    end
end)

--==============================================================================
-- 10. STARTUP & CLEAN SHUTDOWN HOOK
--==============================================================================
_G.QuiScriptStopped = false
_G.QuiScriptCleanup = function()
    _G.QuiScriptStopped = true
    stopFlyPhysics()
    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    Connections = {}
    pcall(function() LogoGui:Destroy() end)
    pcall(function() MainGui:Destroy() end)
end

GameBridge.scanRemotes(true)
runAutomationCoordinator()

notify(
    CONFIG.SCRIPT_NAME,
    string.format("Loaded for %s (PlaceId: %d). Tap the draggable 'Q' logo to open!", CONFIG.GAME_NAME, CONFIG.PLACE_ID),
    3.5
)
