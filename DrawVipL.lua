-- DrawmeVip.lua | Draw Me! | Game ID 7628118889 | Place ID 80898524797320
if game.GameId ~= 7628118889 then warn("DrawmeVip: only for Draw Me!") return end
local SN = loadstring(game:HttpGet("https://scriptnow.net/ui/v1.luau"))()
local lp = game:GetService("Players").LocalPlayer
local UIS = game:GetService("UserInputService")
local env = (getgenv and getgenv()) or _G
local V, hex, over = Vector2.new, Color3.fromHex, Enum.ImageCombineType.BlendSourceOver
local img, job, speed, steps = nil, 0, 6, 0
local my = 0

local function tick_() -- paint a little, then show it
    if my ~= job then error("stopped", 0) end
    steps += 1
    if steps % speed == 0 then task.wait() end
end
local function C(c, x, y, r, a) img:DrawCircle(V(x, y), r, hex(c), a or 0, over) tick_() end
local function R(c, x, y, w, h) img:DrawRectangle(V(x, y), V(w, h), hex(c), 0, over) tick_() end
local function G(top, bottom, y0, y1) -- soft gradient
    for y = y0, y1 - 1, 8 do
        img:DrawRectangle(V(0, y), V(512, 8), hex(top):Lerp(hex(bottom), (y - y0) / (y1 - y0)), 0, over)
        tick_()
    end
end
local function L(c, w, p) -- smooth brush stroke through points {x1,y1,x2,y2,...}
    for i = 1, #p - 3, 2 do
        local a, b = V(p[i], p[i + 1]), V(p[i + 2], p[i + 3])
        for k = 0, math.ceil((b - a).Magnitude / math.max(w / 4, 1)) do
            local q = a:Lerp(b, k / math.max(math.ceil((b - a).Magnitude / math.max(w / 4, 1)), 1))
            C(c, q.X, q.Y, w / 2)
        end
    end
end
local function P(c, p) -- filled shape
    for y = 0, 511, 2 do
        local xs = {}
        for i = 1, #p, 2 do
            local x1, y1 = p[i], p[i + 1]
            local x2, y2 = p[(i + 1) % #p + 1], p[(i + 2) % #p + 1]
            if (y1 <= y) ~= (y2 <= y) then xs[#xs + 1] = x1 + (y - y1) / (y2 - y1) * (x2 - x1) end
        end
        table.sort(xs)
        for i = 1, #xs - 1, 2 do
            local x = math.clamp(xs[i], 0, 511)
            local w = math.clamp(xs[i + 1], 0, 512) - x
            if w >= 1 then R(c, x, y, w, 2) end
        end
    end
end
local function E(c, x, y, rx, ry)
    local p = {}
    for i = 0, 35 do
        local t = i / 36 * math.pi * 2
        p[#p + 1] = x + math.cos(t) * rx
        p[#p + 1] = y + math.sin(t) * ry
    end
    P(c, p)
end
local function stars(c, n, maxY)
    for _ = 1, n do
        local x, y, s = math.random(10, 500), math.random(10, maxY), math.random(4, 10)
        L(c, 2, { x - s, y, x + s, y })
        L(c, 2, { x, y - s, x, y + s })
    end
end

local arts = {
    ["Cute kitten"] = function()
        G("#ffd6e8", "#fff4c2", 0, 512)
        P("#ffb36b", { 110, 230, 120, 70, 220, 160 })
        P("#ffb36b", { 402, 230, 392, 70, 292, 160 })
        E("#ffb36b", 256, 290, 165, 145)
        E("#fff1e0", 256, 350, 90, 60)
        for _, x in { 190, 322 } do C("#2b1d2e", x, 275, 32) C("#ffffff", x + 10, 263, 11) C("#ffffff", x - 10, 288, 5) end
        C("#ff8fab", 135, 335, 24, 0.3) C("#ff8fab", 377, 335, 24, 0.3)
        P("#ff6f91", { 242, 322, 270, 322, 256, 338 })
        L("#2b1d2e", 5, { 222, 352, 238, 366, 256, 340, 274, 366, 290, 352 })
        stars("#ff6f91", 12, 140)
    end,
    ["Cool sunset"] = function()
        G("#12003b", "#ff2e88", 0, 320)
        C("#ffd166", 256, 250, 110)
        for y = 250, 330, 20 do R("#e0408a", 140, y, 232, 6) end
        R("#10002b", 0, 320, 512, 192)
        for x = -512, 1024, 128 do L("#00f5d4", 3, { 256 + (x - 256) / 6, 320, x, 512 }) end
        for _, y in { 340, 370, 415, 480 } do L("#00f5d4", 3, { 0, y, 511, y }) end
        L("#05000f", 16, { 80, 420, 95, 300, 120, 200 })
        for _, q in { { 40, 180 }, { 70, 140 }, { 170, 140 }, { 205, 190 }, { 150, 240 } } do L("#05000f", 10, { 120, 200, (120 + q[1]) / 2, q[2] - 10, q[1], q[2] }) end
        stars("#ffffff", 25, 150)
    end,
    ["Creepy eyes"] = function()
        G("#000000", "#1d0b2e", 0, 512)
        C("#e8e6c9", 400, 90, 55)
        E("#050208", 256, 330, 170, 200)
        for _, x in { 190, 322 } do C("#ff1f1f", x, 250, 42, 0.6) E("#fff200", x, 250, 30, 18) E("#000000", x, 250, 5, 17) end
        P("#f2efe4", { 160, 340, 185, 385, 205, 350, 230, 405, 256, 355, 282, 405, 307, 350, 327, 385, 352, 340, 320, 430, 256, 455, 192, 430 })
        for _, x in { 40, 470 } do L("#000000", 18, { x, 511, x, 250 }) L("#000000", 7, { x, 330, x - 35, 260, x - 30, 200 }) L("#000000", 7, { x, 300, x + 35, 220 }) end
    end,
    ["Magical castle"] = function()
        G("#1b1464", "#8e44ad", 0, 512)
        C("#fdf5c9", 100, 100, 50) C("#2c2378", 122, 88, 45)
        E("#1f6f5c", 256, 520, 340, 110)
        for _, t in { { 160, 230, 50 }, { 302, 230, 50 }, { 221, 170, 70 } } do
            R("#d7c6ff", t[1], t[2], t[3], 430 - t[2])
            P("#ff5fa2", { t[1] - 12, t[2], t[1] + t[3] / 2, t[2] - 80, t[1] + t[3] + 12, t[2] })
            E("#ffe066", t[1] + t[3] / 2, t[2] + 45, 10, 18)
        end
        R("#d7c6ff", 190, 310, 132, 120) E("#4a2c7a", 256, 430, 28, 55)
        L("#7df9ff", 4, { 30, 470, 110, 390, 70, 310, 140, 240, 120, 180 })
        stars("#ffe066", 35, 300)
    end,
    ["The Starry Night"] = function()
        G("#0b1f4d", "#2f5fa8", 0, 512)
        for n = 0, 70 do
            local x, y = math.random(0, 512), math.random(0, 340)
            L(({ "#3b6fb6", "#6c9bd2", "#1c3f7c" })[n % 3 + 1], 8, { x, y, x + 25, y - 8, x + 50, y })
        end
        for _, s in { { 420, 80, 42 }, { 90, 60, 18 }, { 180, 120, 14 }, { 310, 60, 16 }, { 260, 160, 12 } } do
            C("#f6e27a", s[1], s[2], s[3] * 1.8, 0.65) C("#f4b92e", s[1], s[2], s[3]) C("#fff3a6", s[1], s[2], s[3] / 2)
        end
        L("#cfe3f5", 14, { 60, 220, 180, 180, 260, 230, 310, 210, 280, 180, 250, 210 })
        P("#16294f", { 0, 380, 120, 330, 260, 370, 400, 320, 512, 360, 512, 512, 0, 512 })
        for x = 140, 450, 55 do R("#0c1a2e", x, 420, 40, 40) P("#08121f", { x - 5, 420, x + 20, 392, x + 45, 420 }) R("#f4b92e", x + 14, 432, 10, 10) end
        P("#0a1a12", { 40, 512, 70, 330, 55, 300, 85, 220, 80, 170, 105, 90, 118, 200, 135, 260, 122, 300, 150, 420, 140, 512 })
    end,
    ["The Great Wave"] = function()
        G("#e9dcc0", "#cbbd9f", 0, 512)
        P("#3b4a63", { 250, 370, 330, 285, 410, 370 })
        P("#ffffff", { 305, 312, 330, 285, 356, 312, 340, 306, 330, 318, 318, 306 })
        P("#1d4e89", { 0, 180, 70, 90, 170, 60, 260, 95, 290, 150, 220, 130, 170, 160, 160, 230, 200, 320, 290, 390, 400, 400, 512, 350, 512, 512, 0, 512 })
        L("#ffffff", 14, { 0, 185, 70, 95, 170, 66, 255, 98, 288, 148 })
        for _, q in { { 270, 140 }, { 245, 160 }, { 285, 180 }, { 225, 130 }, { 195, 135 }, { 265, 190 } } do C("#ffffff", q[1], q[2], 13) end
        for i = 0, 5 do L("#8fb8de", 7, { 20 + i * 14, 500, 50 + i * 16, 300 - i * 12, 120 + i * 14, 180 - i * 8 }) end
        P("#c99b5f", { 230, 430, 270, 455, 450, 450, 490, 420, 440, 432, 280, 436 })
        for x = 285, 435, 30 do C("#1b2a41", x, 428, 9) end
        for _ = 1, 60 do C("#ffffff", math.random(20, 340), math.random(30, 260), math.random(2, 4)) end
    end,
    ["The Scream"] = function()
        G("#d9381e", "#f7a21b", 0, 220)
        for y = 30, 190, 45 do L("#f9d13e", 9, { 0, y, 90, y - 20, 200, y + 15, 320, y - 15, 420, y + 18, 511, y - 5 }) end
        R("#22405f", 0, 220, 512, 292)
        L("#3b6c8f", 18, { 260, 260, 360, 300, 450, 270, 511, 320 })
        P("#8a4f2a", { 0, 250, 512, 470, 512, 512, 0, 512 })
        for _, o in { 0, 45, 95 } do L("#3a1f12", 10, { 0, 250 + o, 511, 468 + o / 3 }) end
        P("#1c1b29", { 230, 330, 310, 330, 350, 512, 190, 512 })
        E("#d8c98f", 270, 260, 55, 82)
        E("#2b2118", 248, 240, 11, 15) E("#2b2118", 292, 240, 11, 15) E("#2b2118", 270, 305, 15, 27)
        L("#d8c98f", 20, { 232, 390, 210, 320, 222, 270 })
        L("#d8c98f", 20, { 308, 390, 330, 320, 318, 270 })
    end,
    ["Mona Lisa"] = function()
        G("#9fb59a", "#5d6b45", 0, 512)
        L("#7d9aa0", 26, { 0, 230, 70, 260, 120, 230 }) L("#7d9aa0", 26, { 390, 250, 450, 210, 511, 240 })
        E("#2e1d12", 256, 250, 115, 165)
        P("#26190f", { 100, 512, 140, 370, 220, 320, 292, 320, 372, 370, 420, 512 })
        P("#d9a87c", { 215, 300, 297, 300, 310, 370, 256, 400, 202, 370 })
        E("#e6bd8f", 256, 215, 72, 98)
        for _, x in { 227, 285 } do E("#f3e6cf", x, 200, 15, 7) C("#3b2414", x, 200, 6) L("#8a5a37", 3, { x - 18, 188, x, 183, x + 18, 188 }) end
        L("#b07e55", 4, { 258, 200, 252, 248, 264, 252 })
        L("#8d4b3a", 5, { 232, 274, 246, 280, 266, 280, 284, 270 })
        E("#d9a87c", 250, 462, 62, 22) E("#e6bd8f", 290, 448, 50, 18)
    end,
    ["Pearl Earring"] = function()
        R("#0d0d0d", 0, 0, 512, 512)
        P("#a87b32", { 90, 512, 140, 370, 260, 340, 380, 400, 420, 512 })
        P("#e8c35a", { 310, 130, 390, 170, 400, 420, 340, 450, 330, 250 })
        E("#e8b996", 255, 240, 80, 110)
        P("#2f66a8", { 165, 215, 175, 120, 255, 85, 345, 120, 355, 205, 300, 165, 220, 165 })
        for _, x in { 228, 288 } do E("#f2ece2", x, 220, 17, 9) C("#4a3624", x, 220, 8) C("#ffffff", x + 3, 217, 2) end
        L("#c48f6d", 4, { 262, 225, 252, 272, 268, 278 })
        E("#b5524a", 255, 310, 26, 11) L("#7c302c", 3, { 230, 310, 255, 314, 280, 310 })
        P("#f4efe4", { 215, 370, 265, 395, 320, 355, 300, 410, 240, 420 })
        C("#8d9aa3", 325, 325, 16) C("#ffffff", 320, 319, 5)
    end,
}

local Window = SN:CreateWindow({ Title = "DrawmeVip", Size = UDim2.fromOffset(380, 300), OnClose = function()
    job += 1
    if env.DM_Q then env.DM_Q:Destroy() end
end })
local styles = Window:CreateTab({ Name = "Styles", Icon = "star" })
local famous = Window:CreateTab({ Name = "Famous", Icon = "palette" })
local function draw(name)
    job += 1
    local id = job
    local ok, err = pcall(function()
        local canvas = lp.PlayerGui.ScreenGui.DrawingCanvasGuis.CanvasGui.CanvasFrame.Canvas
        img = canvas:FindFirstChild("RenderImageLabel", true).ImageContent.Object
        my = id
        R("#ffffff", 0, 0, 512, 512)
        arts[name]()
    end)
    if ok or err ~= "stopped" then
        SN:Notify({ Title = name, Content = ok and "Done! Submit without painting over it." or "Open the drawing canvas first. " .. tostring(err), Duration = 5 })
    end
end
for _, n in { "Cute kitten", "Cool sunset", "Creepy eyes", "Magical castle" } do
    styles:CreateButton({ Name = n, Callback = function() draw(n) end })
end
for _, n in { "Mona Lisa", "The Starry Night", "The Great Wave", "The Scream", "Pearl Earring" } do
    famous:CreateButton({ Name = n, Callback = function() draw(n) end })
end
for _, tab in { styles, famous } do
    tab:CreateSlider({ Name = "Draw speed", Min = 1, Max = 30, Default = 6, Callback = function(n) speed = n end })
    tab:CreateButton({ Name = "Stop drawing", Callback = function() job += 1 end })
end
styles:CreateLabel("Game ID: " .. game.GameId .. " | Place: " .. game.PlaceId)

-- ===================== VVIP add-on: auto draw avatar + idea drawing =====================
do
local Players = game:GetService("Players")
local HS = game:GetService("HttpService")
local auto = Window:CreateTab({ Name = "Auto", Icon = "user" })
local idea = Window:CreateTab({ Name = "Idea", Icon = "bot" })
local picked, pickedFor, ideaText, style, useLook = nil, nil, "", "Painting", false
local autoStatus, ideaStatus

local function say(text)
    if autoStatus then autoStatus:SetText(text) end
    if ideaStatus then ideaStatus:SetText(text) end
end
local function alive(id) if id ~= job then error("stopped", 0) end end

local function fetch(url)
    local req = request or http_request or (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request)
    local why = "no response"
    if req then
        local ok, r = pcall(req, { Url = url, Method = "GET" })
        if ok and type(r) == "table" and r.StatusCode == 200 then return r.Body end
        why = ok and type(r) == "table" and ("status " .. tostring(r.StatusCode)) or tostring(r)
    end
    local ok, body = pcall(game.HttpGet, game, url)
    if ok and body and #body > 0 then return body end
    error("Download failed (" .. why .. ")", 0)
end

---------------------------------------------------------------- PNG reader (pure Luau, any executor)
local LBASE = { 3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258 }
local LEXT = { 0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0 }
local DBASE = { 1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577 }
local DEXT = { 0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13 }
local ORDER = { 16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15 }

local function inflate(src, pos, size)
    local out, n, hold, have, work = buffer.create(size), 0, 0, 0, 0
    local function bits(k)
        while have < k do
            hold += bit32.lshift(string.byte(src, pos) or 0, have)
            pos += 1
            have += 8
        end
        local v = bit32.band(hold, bit32.lshift(1, k) - 1)
        hold = bit32.rshift(hold, k)
        have -= k
        return v
    end
    local function tree(lens, total)
        local count, symbol, offs = {}, {}, { 0 }
        for i = 0, 15 do count[i] = 0 end
        for s = 0, total - 1 do count[lens[s] or 0] += 1 end
        for i = 1, 14 do offs[i + 1] = offs[i] + count[i] end
        for s = 0, total - 1 do
            local l = lens[s] or 0
            if l > 0 then symbol[offs[l]] = s offs[l] += 1 end
        end
        return { count, symbol }
    end
    local function decode(t)
        local count, code, first, index = t[1], 0, 0, 0
        for l = 1, 15 do
            code += bits(1)
            local c = count[l]
            if code - first < c then return t[2][index + code - first] end
            index += c
            first = (first + c) * 2
            code *= 2
        end
        error("bad picture data", 0)
    end
    repeat
        local final, kind = bits(1), bits(2)
        if kind == 0 then
            hold, have = 0, 0
            local len = string.byte(src, pos) + string.byte(src, pos + 1) * 256
            pos += 4
            buffer.writestring(out, n, string.sub(src, pos, pos + len - 1))
            pos += len
            n += len
        else
            local lit, dist
            if kind == 1 then
                local a, b = {}, {}
                for s = 0, 287 do a[s] = s < 144 and 8 or s < 256 and 9 or s < 280 and 7 or 8 end
                for s = 0, 29 do b[s] = 5 end
                lit, dist = tree(a, 288), tree(b, 30)
            else
                local nl, nd, nc = bits(5) + 257, bits(5) + 1, bits(4) + 4
                local cl = {}
                for i = 1, nc do cl[ORDER[i]] = bits(3) end
                local ct, all, i = tree(cl, 19), {}, 0
                while i < nl + nd do
                    local s = decode(ct)
                    if s < 16 then
                        all[i] = s
                        i += 1
                    else
                        local v, rep = 0, 0
                        if s == 16 then v, rep = all[i - 1], bits(2) + 3
                        elseif s == 17 then rep = bits(3) + 3
                        else rep = bits(7) + 11 end
                        for _ = 1, rep do all[i] = v i += 1 end
                    end
                end
                local a, b = {}, {}
                for s = 0, nl - 1 do a[s] = all[s] end
                for s = 0, nd - 1 do b[s] = all[nl + s] end
                lit, dist = tree(a, nl), tree(b, nd)
            end
            while true do
                local s = decode(lit)
                if s < 256 then
                    buffer.writeu8(out, n, s)
                    n += 1
                elseif s == 256 then
                    break
                else
                    local len = LBASE[s - 256] + bits(LEXT[s - 256])
                    local d = decode(dist)
                    local back = DBASE[d + 1] + bits(DEXT[d + 1])
                    for _ = 1, len do
                        buffer.writeu8(out, n, buffer.readu8(out, n - back))
                        n += 1
                    end
                end
                work += 1
                if work % 25000 == 0 then task.wait() end
            end
        end
    until final == 1
    return out
end

local function decodePNG(data)
    assert(string.sub(data, 1, 4) == "\137PNG", "that was not a PNG picture")
    local pos, idat, pal, trns = 9, {}, nil, nil
    local w, h, depth, ctype, lace
    while pos <= #data do
        local len = string.unpack(">I4", data, pos)
        local kind, body = string.sub(data, pos + 4, pos + 7), string.sub(data, pos + 8, pos + 7 + len)
        if kind == "IHDR" then
            w, h, depth, ctype = string.unpack(">I4I4BB", body)
            lace = string.byte(body, 13)
        elseif kind == "PLTE" then pal = body
        elseif kind == "tRNS" then trns = body
        elseif kind == "IDAT" then idat[#idat + 1] = body
        elseif kind == "IEND" then break end
        pos += 12 + len
    end
    assert(lace == 0, "interlaced picture not supported")
    local ch = ({ [0] = 1, [2] = 3, [3] = 1, [4] = 2, [6] = 4 })[ctype]
    local row, bpp = math.ceil(w * ch * depth / 8), math.max(1, ch * depth // 8)
    local raw = inflate(table.concat(idat), 3, h * (row + 1))
    local px = buffer.create(h * row)
    for y = 0, h - 1 do
        local f = buffer.readu8(raw, y * (row + 1))
        for x = 0, row - 1 do
            local v = buffer.readu8(raw, y * (row + 1) + 1 + x)
            local a = x >= bpp and buffer.readu8(px, y * row + x - bpp) or 0
            local b = y > 0 and buffer.readu8(px, (y - 1) * row + x) or 0
            if f == 1 then v += a
            elseif f == 2 then v += b
            elseif f == 3 then v += (a + b) // 2
            elseif f == 4 then
                local c = (x >= bpp and y > 0) and buffer.readu8(px, (y - 1) * row + x - bpp) or 0
                local p = a + b - c
                local pa, pb, pc = math.abs(p - a), math.abs(p - b), math.abs(p - c)
                v += (pa <= pb and pa <= pc) and a or (pb <= pc and b or c)
            end
            buffer.writeu8(px, y * row + x, v % 256)
        end
        if y % 40 == 39 then task.wait() end
    end
    local img_ = { w = w, h = h, data = buffer.create(w * h * 4) }
    local step = depth == 16 and 2 or 1
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local r, g, b, a = 0, 0, 0, 255
            if depth < 8 then
                local bit = x * depth
                local v = bit32.extract(buffer.readu8(px, y * row + bit // 8), 8 - depth - bit % 8, depth)
                if ctype == 3 then
                    r, g, b = string.byte(pal, v * 3 + 1, v * 3 + 3)
                    a = trns and string.byte(trns, v + 1) or 255
                else
                    r = v * 255 // (2 ^ depth - 1) g, b = r, r
                end
            else
                local o = y * row + x * ch * step
                local function s(i) return buffer.readu8(px, o + i * step) end
                if ctype == 3 then
                    local v = s(0)
                    r, g, b = string.byte(pal, v * 3 + 1, v * 3 + 3)
                    a = trns and string.byte(trns, v + 1) or 255
                elseif ctype == 0 then r = s(0) g, b = r, r
                elseif ctype == 4 then r = s(0) g, b, a = r, r, s(1)
                else
                    r, g, b = s(0), s(1), s(2)
                    if ctype == 6 then a = s(3) end
                end
            end
            buffer.writeu32(img_.data, (y * w + x) * 4, r + g * 256 + b * 65536 + a * 16777216)
        end
        if y % 60 == 59 then task.wait() end
    end
    return img_
end

---------------------------------------------------------------- who to draw, and what they look like
local function canvasParts()
    local root = lp.PlayerGui.ScreenGui.DrawingCanvasGuis
    local label = root.CanvasGui.CanvasFrame.Canvas:FindFirstChild("RenderImageLabel", true)
    return root, label
end
local function canvasOpen()
    local ok, open = pcall(function() local root = canvasParts() return root.Visible and root.CanvasGui.Visible end)
    return ok and open
end
local function promptText()
    local ok, t = pcall(function()
        return lp.PlayerGui.ScreenGui.DrawingCanvasGuis.CanvasGui.TopBar.Prompt.PromptLabel.Text
    end)
    return ok and t or ""
end
local function target()
    if picked and picked.Parent and pickedFor == promptText() then return picked end -- a manual pick lasts one round
    local who = string.match(promptText(), "^Draw (.-)!*$")
    if not who then return nil end
    who = string.lower(who)
    if who == "yourself" then return lp end
    for _, p in Players:GetPlayers() do
        if string.lower(p.DisplayName) == who or string.lower(p.Name) == who then return p end
    end
    return nil
end

local function avatarPNG(userId)
    local query = "/v1/users/avatar?userIds=" .. userId .. "&size=420x420&format=Png&isCircular=false"
    local why
    for try = 1, 4 do
        local host = try % 2 == 1 and "https://thumbnails.roblox.com" or "https://thumbnails.roproxy.com"
        local ok, res = pcall(function()
            local d = HS:JSONDecode(fetch(host .. query)).data[1]
            assert(d.state == "Completed" and d.imageUrl ~= "", "avatar picture is " .. tostring(d.state))
            return decodePNG(fetch(d.imageUrl))
        end)
        if ok then return res end
        why = res
        task.wait(1)
    end
    error(tostring(why), 0)
end

local NAMES = {
    black = { 25, 25, 28 }, white = { 240, 240, 240 }, gray = { 128, 128, 130 }, red = { 200, 40, 45 },
    orange = { 235, 135, 35 }, yellow = { 240, 215, 60 }, green = { 60, 160, 70 }, blue = { 45, 90, 200 },
    ["light blue"] = { 130, 195, 235 }, purple = { 130, 65, 180 }, pink = { 240, 140, 190 }, brown = { 115, 75, 45 },
    beige = { 220, 190, 150 },
}
local function mainColor(pic, from, to)
    local votes, best, most = {}, "gray", 0
    for y = math.floor(pic.h * from), math.floor(pic.h * to) - 1, 3 do
        for x = 0, pic.w - 1, 3 do
            local o = (y * pic.w + x) * 4
            if buffer.readu8(pic.data, o + 3) > 200 then
                local r, g, b = buffer.readu8(pic.data, o), buffer.readu8(pic.data, o + 1), buffer.readu8(pic.data, o + 2)
                local name, dist = "gray", math.huge
                for n, c in NAMES do
                    local d = (r - c[1]) ^ 2 + (g - c[2]) ^ 2 + (b - c[3]) ^ 2
                    if d < dist then name, dist = n, d end
                end
                votes[name] = (votes[name] or 0) + 1
                if votes[name] > most then best, most = name, votes[name] end
            end
        end
    end
    return best
end
local function looks(p)
    local parts = {}
    local ok, pic = pcall(avatarPNG, p.UserId)
    if ok then
        parts[#parts + 1] = mainColor(pic, 0, 0.35) .. " head and hair"
        parts[#parts + 1] = mainColor(pic, 0.4, 0.8) .. " outfit"
    end
    local extra = 0
    for _, a in p.Character and p.Character:GetChildren() or {} do
        if a:IsA("Accessory") and extra < 3 then
            local n = a.Name:gsub("Accessory", ""):gsub("[%(%)_]", " "):gsub("^%s+", ""):gsub("%s+$", "")
            if #n > 2 and n ~= "Handle" then parts[#parts + 1] = n extra += 1 end
        end
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------- picture -> canvas
local function fit(pic, W, H, trim)
    local x0, y0, x1, y1 = 0, 0, pic.w - 1, pic.h - 1
    if trim then -- zoom in on the avatar, drop the empty see-through border
        x0, y0, x1, y1 = pic.w, pic.h, 0, 0
        for y = 0, pic.h - 1 do
            for x = 0, pic.w - 1 do
                if buffer.readu8(pic.data, (y * pic.w + x) * 4 + 3) > 20 then
                    x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
                end
            end
        end
        if x1 <= x0 or y1 <= y0 then x0, y0, x1, y1 = 0, 0, pic.w - 1, pic.h - 1 end
    end
    local sw, sh = x1 - x0 + 1, y1 - y0 + 1
    local scale = math.min(W / sw, H / sh) * (trim and 0.92 or 1)
    local ox, oy = (W - sw * scale) / 2, (H - sh * scale) / 2
    local top, bottom = hex("#dff3ff"), hex("#fff1dc")
    local out = buffer.create(W * H * 4)
    for y = 0, H - 1 do
        local bg = trim and top:Lerp(bottom, y / H) or Color3.new(1, 1, 1)
        local br, bgc, bb = bg.R * 255, bg.G * 255, bg.B * 255
        for x = 0, W - 1 do
            local sx, sy = (x - ox) / scale, (y - oy) / scale
            local r, g, b = br, bgc, bb
            if sx >= 0 and sy >= 0 and sx <= sw - 1 and sy <= sh - 1 then
                local ix, iy = math.floor(sx), math.floor(sy)
                local fx, fy = sx - ix, sy - iy
                local R_, G_, B_, A_ = 0, 0, 0, 0
                for j = 0, 1 do
                    for i = 0, 1 do
                        local weight = (i == 1 and fx or 1 - fx) * (j == 1 and fy or 1 - fy)
                        if weight > 0 then
                            local o = ((y0 + iy + j) * pic.w + x0 + ix + i) * 4
                            local a = buffer.readu8(pic.data, o + 3) / 255 * weight
                            R_ += buffer.readu8(pic.data, o) * a
                            G_ += buffer.readu8(pic.data, o + 1) * a
                            B_ += buffer.readu8(pic.data, o + 2) * a
                            A_ += a
                        end
                    end
                end
                r, g, b = R_ + br * (1 - A_), G_ + bgc * (1 - A_), B_ + bb * (1 - A_)
            end
            buffer.writeu32(out, (y * W + x) * 4, math.floor(r) + math.floor(g) * 256 + math.floor(b) * 65536 + 4278190080)
        end
        if y % 40 == 39 then task.wait() end
    end
    return out
end

local function gameCanvas(label) -- optional: lets the drawing stay when you paint on top (needs getgc)
    if not getgc then return nil end
    for _, t in getgc(true) do
        if type(t) == "table" then
            local I = rawget(t, "Internal")
            if type(I) == "table" and rawget(I, "RenderImageLabel") == label and type(rawget(t, "Layers")) == "table" then return t end
        end
    end
    return nil
end

local function paint(id, label, src, W, H)
    local out = label.ImageContent.Object
    local function lum(x, y)
        local o = (y * W + x) * 4
        return buffer.readu8(src, o) * 0.3 + buffer.readu8(src, o + 1) * 0.59 + buffer.readu8(src, o + 2) * 0.11
    end
    say("Sketching the lines...")
    local strips = 0
    for y = 0, H - 1, 8 do -- 1) pencil sketch
        local hh = math.min(8, H - y)
        local strip = buffer.create(W * hh * 4)
        buffer.fill(strip, 0, 255)
        for j = 0, hh - 1 do
            for x = 0, W - 2 do
                if y + j < H - 1 then
                    local v = lum(x, y + j)
                    if math.abs(v - lum(x + 1, y + j)) + math.abs(v - lum(x, y + j + 1)) > 28 then
                        buffer.writeu32(strip, (j * W + x) * 4, 4281084972)
                    end
                end
            end
        end
        out:WritePixelsBuffer(V(0, y), V(W, hh), strip)
        strips += 1
        if strips % math.max(1, speed // 3) == 0 then task.wait() alive(id) end
    end
    say("Coloring...")
    local band, brush, count = 24, 32, 0
    for y = 0, H - 1, band do -- 2) color it in, brush stroke by brush stroke
        local hh = math.min(band, H - y)
        local back = (y // band) % 2 == 1
        for k = 0, math.ceil(W / brush) - 1 do
            local x = (back and math.ceil(W / brush) - 1 - k or k) * brush
            local ww = math.min(brush, W - x)
            local chunk = buffer.create(ww * hh * 4)
            for j = 0, hh - 1 do buffer.copy(chunk, j * ww * 4, src, ((y + j) * W + x) * 4, ww * 4) end
            out:WritePixelsBuffer(V(x, y), V(ww, hh), chunk)
            count += 1
            if count % speed == 0 then task.wait() alive(id) end
        end
    end
    alive(id)
    out:WritePixelsBuffer(V(0, 0), V(W, H), src)
    pcall(function() -- also save it into your active layer
        local c = gameCanvas(label)
        local layer = c and c.Layers.List[c.Layers.ActiveLayerIndex]
        if not layer then return end
        local e = layer.Internal.EditableImage
        if type(e) == "table" then e = e.EditableImage end
        if e.Size == out.Size then
            e:WritePixelsBuffer(V(0, 0), V(W, H), src)
            c:SaveCanvasState()
        end
    end)
end

local function run(title, make, trim, force)
    job += 1
    local id = job
    local ok, err = pcall(function()
        assert(force or canvasOpen(), "Open the drawing canvas first (wait for your round).")
        local pic = make(id)
        alive(id)
        local _, label = canvasParts()
        local size = label.ImageContent.Object.Size
        local src = fit(pic, size.X, size.Y, trim)
        alive(id)
        paint(id, label, src, size.X, size.Y)
    end)
    if ok then
        say("Done! Check it, then press Submit.")
        SN:Notify({ Title = title, Content = "Done! Check it, then press Submit.", Duration = 5 })
    elseif not string.find(tostring(err), "stopped") then
        say("Failed: " .. tostring(err))
        SN:Notify({ Title = title, Content = tostring(err), Duration = 7 })
    end
    return ok, err
end

local function drawAvatar(force)
    local p = target()
    if not p then
        say("Can't tell who to draw. Pick them in the list.")
        SN:Notify({ Title = "Auto draw", Content = "Pick the player in the Auto tab first.", Duration = 5 })
        return false, "no target"
    end
    return run("Drawing " .. p.DisplayName, function()
        say("Getting " .. p.DisplayName .. "'s avatar...")
        return avatarPNG(p.UserId)
    end, true, force)
end

---------------------------------------------------------------- idea -> real artwork (no AI)
local lastWords, lastKey, lastAt = "", "", 0
local fill, extraSimple, instant, savedSpeed, running = true, false, true, nil, 0
local found, pictures, pictureCount = {}, {}, 0

local function pause(y, id)
    if y % 24 == 23 then task.wait() if id then alive(id) end end
end
local function clamp(v) return v < 0 and 0 or v > 255 and 255 or v end
local function grain(x, y) return bit32.band(x * 7919 + y * 104729 + x * y * 31, 255) / 255 end

---------------------------------------------------------------- image helpers
local function load(pic)
    local a = { w = pic.w, h = pic.h, r = table.create(pic.w * pic.h, 0), g = table.create(pic.w * pic.h, 0), b = table.create(pic.w * pic.h, 0) }
    for i = 1, pic.w * pic.h do
        local o = (i - 1) * 4
        local al = buffer.readu8(pic.data, o + 3) / 255
        a.r[i] = buffer.readu8(pic.data, o) * al + 255 * (1 - al)
        a.g[i] = buffer.readu8(pic.data, o + 1) * al + 255 * (1 - al)
        a.b[i] = buffer.readu8(pic.data, o + 2) * al + 255 * (1 - al)
    end
    return a
end
local function make(w, h, id, fn) -- fn(x, y, i) -> r, g, b
    local d = buffer.create(w * h * 4)
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local r, g, b = fn(x, y, y * w + x + 1)
            buffer.writeu32(d, (y * w + x) * 4, math.floor(clamp(r)) + math.floor(clamp(g)) * 256 + math.floor(clamp(b)) * 65536 + 4278190080)
        end
        pause(y, id)
    end
    return { w = w, h = h, data = d }
end
local function lumOf(a)
    local l = table.create(a.w * a.h, 0)
    for i = 1, a.w * a.h do l[i] = a.r[i] * 0.3 + a.g[i] * 0.59 + a.b[i] * 0.11 end
    return l
end
local function blur(p, w, h, rad)
    local mid, out = table.create(w * h, 0), table.create(w * h, 0)
    local n = rad * 2 + 1
    for y = 0, h - 1 do
        local sum = 0
        for k = -rad, rad do sum += p[y * w + math.clamp(k, 0, w - 1) + 1] end
        for x = 0, w - 1 do
            mid[y * w + x + 1] = sum / n
            sum += p[y * w + math.min(x + rad + 1, w - 1) + 1] - p[y * w + math.max(x - rad, 0) + 1]
        end
    end
    for x = 0, w - 1 do
        local sum = 0
        for k = -rad, rad do sum += mid[math.clamp(k, 0, h - 1) * w + x + 1] end
        for y = 0, h - 1 do
            out[y * w + x + 1] = sum / n
            sum += mid[math.min(y + rad + 1, h - 1) * w + x + 1] - mid[math.max(y - rad, 0) * w + x + 1]
        end
    end
    return out
end
local function soft(a, rad)
    return { w = a.w, h = a.h, r = blur(a.r, a.w, a.h, rad), g = blur(a.g, a.w, a.h, rad), b = blur(a.b, a.w, a.h, rad) }
end
local function edges(a, l)
    local w, h = a.w, a.h
    return function(x, y)
        local i = y * w + x + 1
        return math.abs(l[i] - l[x < w - 1 and i + 1 or i]) + math.abs(l[i] - l[y < h - 1 and i + w or i])
    end
end
local function sat(r, g, b, s)
    local l = r * 0.3 + g * 0.59 + b * 0.11
    return l + (r - l) * s, l + (g - l) * s, l + (b - l) * s
end
local function oil(a, rad, id) -- flat brush patches (Kuwahara)
    local w, h = a.w, a.h
    local W = w + 1
    local function integral(f)
        local t = table.create(W * (h + 1), 0)
        for y = 1, h do
            local row = 0
            for x = 1, w do
                row += f((y - 1) * w + x)
                t[y * W + x + 1] = t[(y - 1) * W + x + 1] + row
            end
        end
        return t
    end
    local l = lumOf(a)
    local R_, G_, B_ = integral(function(i) return a.r[i] end), integral(function(i) return a.g[i] end), integral(function(i) return a.b[i] end)
    local L1, L2 = integral(function(i) return l[i] end), integral(function(i) return l[i] * l[i] end)
    local out = { w = w, h = h, r = table.create(w * h, 0), g = table.create(w * h, 0), b = table.create(w * h, 0) }
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local best, br, bg, bb = math.huge, 0, 0, 0
            for q = 0, 3 do
                local x0, y0 = q % 2 == 0 and math.max(x - rad, 0) or x, q < 2 and math.max(y - rad, 0) or y
                local x1, y1 = q % 2 == 0 and x + 1 or math.min(x + rad + 1, w), q < 2 and y + 1 or math.min(y + rad + 1, h)
                local p1, p2, p3, p4 = y1 * W + x1 + 1, y0 * W + x1 + 1, y1 * W + x0 + 1, y0 * W + x0 + 1
                local n = (x1 - x0) * (y1 - y0)
                local m = (L1[p1] - L1[p2] - L1[p3] + L1[p4]) / n
                local var = (L2[p1] - L2[p2] - L2[p3] + L2[p4]) / n - m * m
                if var < best then
                    best = var
                    br = (R_[p1] - R_[p2] - R_[p3] + R_[p4]) / n
                    bg = (G_[p1] - G_[p2] - G_[p3] + G_[p4]) / n
                    bb = (B_[p1] - B_[p2] - B_[p3] + B_[p4]) / n
                end
            end
            local i = y * w + x + 1
            out.r[i], out.g[i], out.b[i] = br, bg, bb
        end
        pause(y, id)
    end
    return out
end
local function keep(a, id) return make(a.w, a.h, id, function(_, _, i) return a.r[i], a.g[i], a.b[i] end) end

---------------------------------------------------------------- art styles
local function sketch(a, id, ink, paper, weight, hatch, rough)
    local l = lumOf(a)
    local inv = table.create(#l, 0)
    for i = 1, #l do inv[i] = 255 - l[i] end
    local bl, e = blur(inv, a.w, a.h, 7), edges(a, blur(l, a.w, a.h, 1))
    return make(a.w, a.h, id, function(x, y, i)
        local v = math.min(255, l[i] * 255 / math.max(1, 255 - bl[i])) - e(x, y) * weight
        if l[i] < 140 and (x + y) % 5 == 0 then v -= (140 - l[i]) * hatch end
        if l[i] < 80 and (x - y) % 5 == 0 then v -= (80 - l[i]) * hatch * 2 end
        v = math.clamp(v + (grain(x, y) - 0.5) * rough, 0, 255) / 255
        local age = math.noise(x / 70, y / 70, 2) * 10
        return ink[1] + (paper[1] - ink[1]) * v + age, ink[2] + (paper[2] - ink[2]) * v + age, ink[3] + (paper[3] - ink[3]) * v + age
    end)
end
local function watercolor(a, id)
    local o = oil(a, 3, id)
    local e = edges(o, lumOf(o))
    return make(a.w, a.h, id, function(x, y)
        local sx = math.clamp(math.floor(x + math.noise(x / 14, y / 14, 0.3) * 7), 0, a.w - 1)
        local sy = math.clamp(math.floor(y + math.noise(x / 14, y / 14, 7.7) * 7), 0, a.h - 1)
        local i = sy * a.w + sx + 1
        local r, g, b = sat(o.r[i], o.g[i], o.b[i], 1.2)
        local wet = 1 - math.min(e(sx, sy), 60) / 230
        local tex = math.noise(x / 30, y / 30, 4) * 28 + (grain(x, y) - 0.5) * 10
        return (r + (255 - r) * 0.2) * wet + tex, (g + (255 - g) * 0.2) * wet + tex, (b + (255 - b) * 0.2) * wet + tex
    end)
end
local function pastel(a, id)
    local s = soft(a, 2)
    return make(a.w, a.h, id, function(x, y, i)
        local r, g, b = sat(s.r[i], s.g[i], s.b[i], 1.15)
        local m = grain(x, y) > 0.8 and 0.65 or 0.3
        local chalk = math.noise((x + y) * 0.45, (x - y) * 0.07, 0.5) * 34
        return r + (252 - r) * m + chalk, g + (244 - g) * m + chalk, b + (238 - b) * m + chalk
    end)
end
local function inkWash(a, id)
    local l = blur(lumOf(a), a.w, a.h, 2)
    local wide, e = blur(l, a.w, a.h, 6), edges(a, l)
    return make(a.w, a.h, id, function(x, y, i)
        local dx, dy = x / a.w - 0.5, y / a.h - 0.5
        local mist = math.clamp(1.5 - math.sqrt(dx * dx + dy * dy) * 2.4, 0, 1)
        local d = ((1 - wide[i] / 255) ^ 1.6) * 0.55 + (e(x, y) > 9 and 0.75 or 0) + (l[i] < 70 and 0.3 or 0)
        d = math.clamp(d + math.noise(x / 9, y / 9, 1) * 0.12, 0, 0.93) * mist
        local tex = (grain(x, y) - 0.5) * 8
        return 236 * (1 - d) + 24 * d + tex + (a.r[i] - l[i]) * 0.2 * mist, 227 * (1 - d) + 22 * d + tex, 205 * (1 - d) + 24 * d + tex + (a.b[i] - l[i]) * 0.2 * mist
    end)
end
local function outlined(a, id, levels, saturation, line, ink, mix, texture)
    local o = oil(a, 3, id)
    local e = edges(o, lumOf(o))
    local step = 255 / (levels - 1)
    return make(a.w, a.h, id, function(x, y, i)
        if e(x, y) > line or (x > 0 and e(x - 1, y) > line) or (y > 0 and e(x, y - 1) > line) then return ink[1], ink[2], ink[3] end
        local r, g, b = sat(o.r[i], o.g[i], o.b[i], saturation)
        r, g, b = math.floor(r / step + 0.5) * step, math.floor(g / step + 0.5) * step, math.floor(b / step + 0.5) * step
        local m = mix
        if texture and (x * 2 + y + math.floor(math.noise(x / 6, y / 6) * 5)) % 7 < 2 then m = 0.75 end
        return r + (246 - r) * m, g + (238 - g) * m, b + (218 - b) * m
    end)
end
local function engraving(a, id)
    local l = blur(lumOf(a), a.w, a.h, 1)
    local e = edges(a, l)
    return make(a.w, a.h, id, function(x, y, i)
        local dark = (1 - l[i] / 255) * 0.95
        local inked = e(x, y) > 20 or ((y + math.floor(math.sin(x / 11) * 3)) % 5) / 5 < dark - 0.12 or (dark > 0.7 and (x + y) % 4 == 0)
        local age = math.noise(x / 45, y / 45, 3) * 24 + (grain(x, y) - 0.5) * 9
        if inked then return 62 + age, 40 + age, 22 + age end
        return 222 + age, 197 + age, 148 + age
    end)
end
local function colorPencil(a, id)
    local s = soft(a, 1)
    local e = edges(a, lumOf(s))
    return make(a.w, a.h, id, function(x, y, i)
        local k = (x + y + math.floor(math.noise(x / 8, y / 8) * 6)) % 4 == 0 and 0.35 or 0.9
        local r, g, b = sat(s.r[i], s.g[i], s.b[i], 1.3)
        local line = math.max(0, e(x, y) - 14) * 2 + (grain(x, y) - 0.5) * 22
        return 255 + (r - 255) * k - line, 255 + (g - 255) * k - line, 255 + (b - 255) * k - line
    end)
end
local function strokes(a, id, gap, len, wide, angle, saturation, jitter, canvas)
    local w, h = a.w, a.h
    local d = canvas and { w = w, h = h, r = table.create(w * h, canvas[1]), g = table.create(w * h, canvas[2]), b = table.create(w * h, canvas[3]) } or soft(a, 3)
    local rng = Random.new(7)
    for y = 0, h - 1, gap do
        for x = 0, w - 1, gap do
            local cx, cy = math.clamp(x + rng:NextInteger(-2, 2), 0, w - 1), math.clamp(y + rng:NextInteger(-2, 2), 0, h - 1)
            local i = cy * w + cx + 1
            local r, g, b = sat(a.r[i], a.g[i], a.b[i], saturation)
            local lift = rng:NextNumber(-jitter, jitter)
            r, g, b = r + lift + rng:NextNumber(-jitter, jitter), g + lift, b + lift + rng:NextNumber(-jitter, jitter)
            local t = angle(cx, cy)
            local ux, uy = math.cos(t), math.sin(t)
            for s = -len, len do
                for oy = -wide, wide do
                    for ox = -wide, wide do
                        if ox * ox + oy * oy <= wide * wide + 1 then
                            local px, py = math.floor(cx + ux * s + ox), math.floor(cy + uy * s + oy)
                            if px >= 0 and py >= 0 and px < w and py < h then
                                local j = py * w + px + 1
                                d.r[j], d.g[j], d.b[j] = r, g, b
                            end
                        end
                    end
                end
            end
        end
        pause(y // gap, id)
    end
    return keep(d, id)
end
local function figure(a) -- which pixels belong to the subject
    local w, h = a.w, a.h
    local l = lumOf(a)
    local c = { 1, w, (h - 1) * w + 1, w * h }
    local br, bg, bb = a.r[1], a.g[1], a.b[1]
    local plain = true
    for _, i in c do
        if math.abs(a.r[i] - br) + math.abs(a.g[i] - bg) + math.abs(a.b[i] - bb) > 40 then plain = false end
    end
    local mean = 0
    for i = 1, w * h do mean += l[i] end
    mean /= w * h
    return function(x, y)
        local i = math.clamp(y, 0, h - 1) * w + math.clamp(x, 0, w - 1) + 1
        if plain then return math.abs(a.r[i] - br) + math.abs(a.g[i] - bg) + math.abs(a.b[i] - bb) > 70 end
        return l[i] < mean * 0.85
    end, edges(a, blur(l, w, h, 1))
end
local function cave(a, id)
    local inside = figure(a)
    return make(a.w, a.h, id, function(x, y)
        local sx, sy = x + math.floor(math.noise(x / 9, y / 9, 1) * 6), y + math.floor(math.noise(x / 9, y / 9, 5) * 6)
        local stone = math.noise(x / 40, y / 40, 8) * 50 + math.noise(x / 7, y / 7, 2) * 22 + (grain(x, y) - 0.5) * 24
        if inside(sx, sy) then
            if not (inside(sx - 3, sy) and inside(sx + 3, sy) and inside(sx, sy - 3) and inside(sx, sy + 3)) then return 52 + stone * 0.5, 26 + stone * 0.4, 16 + stone * 0.3 end
            return 142 + stone, 62 + stone * 0.7, 32 + stone * 0.5
        end
        return 184 + stone, 150 + stone, 112 + stone
    end)
end
local function greek(a, id)
    local inside, e = figure(a)
    return make(a.w, a.h, id, function(x, y)
        local tex = math.noise(x / 25, y / 25, 6) * 18 + (grain(x, y) - 0.5) * 10
        local edge = math.min(y, a.h - 1 - y)
        local band = edge < 34 and (edge < 6 or edge > 30 or (edge > 11 and edge < 25 and (x % 24 < 6 or (edge < 16 and x % 24 < 17))))
        local black = band or (edge >= 40 and inside(x, y) and e(x, y) < 26)
        if black then return 28 + tex, 20 + tex, 16 + tex end
        return 200 + tex, 104 + tex, 52 + tex
    end)
end
local EGYPT = { { 196, 140, 62 }, { 160, 72, 40 }, { 38, 90, 150 }, { 60, 130, 100 }, { 32, 26, 22 }, { 238, 222, 180 }, { 214, 176, 80 } }
local function egypt(a, id)
    local o = oil(a, 3, id)
    local e = edges(o, lumOf(o))
    return make(a.w, a.h, id, function(x, y, i)
        local fiber = math.noise(x / 40, y / 3, 1) * 16 + math.noise(x / 3, y / 40, 9) * 16
        if e(x, y) > 24 or (x > 0 and e(x - 1, y) > 24) then return 36, 24, 16 end
        local best, dist = EGYPT[6], math.huge
        for _, c in EGYPT do
            local d = (o.r[i] - c[1]) ^ 2 + (o.g[i] - c[2]) ^ 2 + (o.b[i] - c[3]) ^ 2
            if d < dist then best, dist = c, d end
        end
        if o.r[i] + o.g[i] + o.b[i] > 690 then best = EGYPT[6] end
        return best[1] + fiber, best[2] + fiber, best[3] + fiber
    end)
end
local function mosaic(a, id, size)
    local s = soft(a, size // 2)
    return make(a.w, a.h, id, function(x, y)
        local yy = y + math.floor(math.noise(x / 50, 0.5) * 5)
        local xx = x + ((yy // size) % 2) * (size // 2)
        if xx % size == 0 or yy % size == 0 then return 196, 188, 170 end
        local cx = math.clamp((xx // size) * size + size // 2 - ((yy // size) % 2) * (size // 2), 0, a.w - 1)
        local cy = math.clamp((yy // size) * size + size // 2, 0, a.h - 1)
        local i = cy * a.w + cx + 1
        local shade = (grain(xx // size, yy // size) - 0.5) * 36
        return s.r[i] + shade, s.g[i] + shade, s.b[i] + shade
    end)
end
local function glass(a, id)
    local s, size = soft(a, 6), 22
    return make(a.w, a.h, id, function(x, y)
        local gx, gy = x // size, y // size
        local d1, d2, bx, by = math.huge, math.huge, 0, 0
        for j = -1, 1 do
            for k = -1, 1 do
                local cx, cy = gx + k, gy + j
                local px, py = (cx + 0.5 + math.noise(cx * 0.73, cy * 0.91, 0.4)) * size, (cy + 0.5 + math.noise(cx * 0.57, cy * 0.83, 9.1)) * size
                local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
                if d < d1 then d1, d2, bx, by = d, d1, px, py elseif d < d2 then d2 = d end
            end
        end
        if d2 - d1 < 2.6 then return 20, 18, 24 end
        local i = math.clamp(math.floor(by), 0, a.h - 1) * a.w + math.clamp(math.floor(bx), 0, a.w - 1) + 1
        local r, g, b = sat(s.r[i], s.g[i], s.b[i], 1.7)
        local shine = math.max(0, 14 - d1) * 3
        return r + shine, g + shine, b + shine
    end)
end
local function pop(a, id)
    local l = blur(lumOf(a), a.w, a.h, 1)
    return make(a.w, a.h, id, function(x, y, i)
        local v = l[i] + (((x % 7 - 3) ^ 2 + (y % 7 - 3) ^ 2 < 5) and -22 or 12)
        if v < 70 then return 35, 20, 80 elseif v < 130 then return 230, 40, 110 elseif v < 195 then return 40, 180, 215 end
        return 255, 225, 60
    end)
end
local function pixels(a, id)
    local s = soft(a, 4)
    return make(a.w, a.h, id, function(x, y)
        local i = math.min((y // 9) * 9 + 4, a.h - 1) * a.w + math.min((x // 9) * 9 + 4, a.w - 1) + 1
        return math.floor(s.r[i] / 40 + 0.5) * 40, math.floor(s.g[i] / 40 + 0.5) * 40, math.floor(s.b[i] / 40 + 0.5) * 40
    end)
end

-- museum = filter for the Cleveland Museum of Art search; real = show the museum piece untouched
local PAINT = "&type=Painting"
local STYLES = {
    { "Painting", museum = PAINT, real = true, hint = " painting", paint = function(a, id) return keep(oil(a, 4, id), id) end },
    { "Chinese painting", museum = "&department=Chinese%20Art&type=Painting", real = true, paint = inkWash },
    { "Japanese woodblock", museum = "&department=Japanese%20Art&type=Print", real = true, paint = function(a, id) return outlined(a, id, 6, 1.1, 24, { 30, 40, 70 }, 0.18) end },
    { "Watercolor", museum = PAINT, paint = watercolor },
    { "Pastel", museum = PAINT, paint = pastel },
    { "Pencil drawing", museum = "&type=Drawing", paint = function(a, id) return sketch(a, id, { 45, 45, 52 }, { 250, 249, 245 }, 3, 0.5, 26) end },
    { "Colored pencil", museum = PAINT, paint = colorPencil },
    { "Charcoal", museum = "&type=Drawing", paint = function(a, id) return sketch(a, id, { 12, 12, 14 }, { 222, 218, 208 }, 5, 0.9, 80) end },
    { "Da Vinci sketch", museum = "&type=Drawing", paint = function(a, id) return sketch(a, id, { 96, 48, 24 }, { 228, 204, 160 }, 3.5, 0.8, 30) end },
    { "Magellan time (1500s)", museum = "&created_after=1450&created_before=1600&type=Print", real = true, paint = engraving },
    { "BCE cave painting", museum = PAINT, shape = true, paint = cave },
    { "BCE Egyptian", museum = PAINT, paint = egypt },
    { "BCE Greek vase", museum = PAINT, shape = true, paint = greek },
    { "Roman mosaic", museum = PAINT, paint = function(a, id) return mosaic(a, id, 10) end },
    { "Stained glass", museum = PAINT, paint = glass },
    { "Oil painting", museum = PAINT, paint = function(a, id) return keep(oil(a, 5, id), id) end },
    { "Van Gogh swirls", museum = PAINT, paint = function(a, id) return strokes(a, id, 4, 6, 1, function(x, y) return math.noise(x / 55, y / 55, 0.7) * 7 end, 1.45, 22) end },
    { "Monet impressionism", museum = PAINT, paint = function(a, id) return strokes(a, id, 4, 2, 2, function(x, y) return math.noise(x / 30, y / 30, 3) * 1.2 end, 1.2, 26) end },
    { "Seurat dots", museum = PAINT, paint = function(a, id) return strokes(a, id, 4, 0, 2, function() return 0 end, 1.35, 30, { 242, 236, 218 }) end },
    { "Simple cartoon", museum = PAINT, paint = function(a, id) return outlined(a, id, 5, 1.4, 22, { 25, 20, 25 }, 0) end },
    { "Crayon doodle", museum = PAINT, paint = function(a, id) return outlined(a, id, 4, 1.5, 26, { 60, 40, 60 }, 0.08, true) end },
    { "Pop art", museum = PAINT, paint = pop },
    { "Pixel art", museum = PAINT, paint = pixels },
    { "Original picture", museum = PAINT, real = true, paint = keep },
}
local byName, styleNames = {}, {}
for _, s in STYLES do byName[s[1]] = s styleNames[#styleNames + 1] = s[1] end

---------------------------------------------------------------- finding a picture for any idea
local SKIP = { "nude", "naked", "sex", "porn", "erotic", "shunga", "venus", "bather", "bathers", "nymph", "odalisque", "leda", "lovers",
    "behead", "beheading", "severed", "crucifixion", "gore" }
local FILLER = { a = true, an = true, the = true, ["and"] = true, of = true, on = true, ["in"] = true, with = true, at = true, to = true, is = true }
local function hasWord(text, word) return string.find(text, "%f[%a]" .. word .. "e?s?%f[%A]") ~= nil end
local function unsafe(text)
    text = string.lower(text or "")
    for _, w in SKIP do if hasWord(text, w) then return true end end
    return false
end
local function json(url) return HS:JSONDecode(fetch(url)) end

local function search(words, st)
    local key = st[1] .. "|" .. words
    if found[key] then return found[key] end
    local terms = {}
    for w in string.gmatch(string.lower(words), "%a+") do if not FILLER[w] then terms[#terms + 1] = w end end
    local list, weak, seen = {}, {}, {}
    local function add(to, url, title, museum)
        if type(url) == "string" and not seen[url] and not unsafe(title) then
            seen[url] = true
            to[#to + 1] = { url = url, title = type(title) == "string" and title or words, museum = museum }
        end
    end
    local function matches(title)
        title = string.lower(type(title) == "string" and title or "")
        for _, w in terms do if hasWord(title, w) then return true end end
        return false
    end
    local function museum(q)
        pcall(function()
            for _, d in json("https://openaccess-api.clevelandart.org/api/artworks/?has_image=1&cc0=1&limit=12&fields=title,images&q=" .. HS:UrlEncode(q) .. st.museum).data do
                local u = d.images and d.images.web and d.images.web.url
                add(matches(d.title) and list or weak, u, d.title, true)
            end
        end)
    end
    local function openverse(q, extra)
        pcall(function()
            for _, r in json("https://api.openverse.org/v1/images/?page_size=10&mature=false&q=" .. HS:UrlEncode(q) .. extra).results do
                add(list, r.url, r.title, false)
            end
        end)
    end
    local function look(q)
        if st.shape then openverse(q, "&source=svgsilh") end
        if #list == 0 then museum(q) end
        if #list == 0 then openverse(q .. (st.hint or ""), "&category=illustration,digitized_artwork") end
        if #list == 0 then openverse(q, "") end
        for _, c in weak do list[#list + 1] = c end
        table.clear(weak)
        if #list == 0 then
            pcall(function()
                for _, r in json("https://api.vam.ac.uk/v2/objects/search?page_size=10&images_exist=1&q=" .. HS:UrlEncode(q)).records do
                    local base = r._images and r._images._iiif_image_base_url
                    if base then add(list, base .. "full/!600,600/0/default.jpg", r._primaryTitle, false) end
                end
            end)
        end
    end
    look(words)
    if #list == 0 and #terms > 1 then -- long idea: try its biggest word
        local big = terms[1]
        for _, w in terms do if #w > #big then big = w end end
        look(big)
    end
    if #list > 0 then list.index = 1 found[key] = list end
    return list
end

local function download(c, shape)
    local mode = (fill and not shape) and "&fit=cover&a=attention" or "&fit=contain&cbg=white"
    local url = "https://wsrv.nl/?url=" .. HS:UrlEncode(c.url) .. "&w=384&h=384&bg=white&output=png" .. mode
    if not pictures[url] then
        local pic = decodePNG(fetch(url))
        if pictureCount >= 10 then table.clear(pictures) pictureCount = 0 end
        pictures[url], pictureCount = pic, pictureCount + 1
    end
    return pictures[url]
end

local function getPicture(words, st, id)
    local list = search(words, st)
    if id then alive(id) end
    assert(#list > 0, "No picture found. Try a simpler English word.")
    local why
    for try = 0, math.min(#list, 5) - 1 do
        local at = (list.index - 1 + try) % #list + 1
        local c = list[at]
        local ok, pic = pcall(download, c, st.shape and string.find(c.url, "svgsilh", 1, true) ~= nil)
        if id then alive(id) end
        if ok then list.index = at return pic, c end
        why = pic
    end
    error("Pictures did not load. " .. tostring(why), 0)
end

local function addAvatar(pic, p) -- small copy of their avatar in the bottom right corner
    local av = avatarPNG(p.UserId)
    local out = { w = pic.w, h = pic.h, data = buffer.create(pic.w * pic.h * 4) }
    buffer.copy(out.data, 0, pic.data)
    local size = math.floor(pic.w * 0.55)
    for y = 0, size - 1 do
        for x = 0, size - 1 do
            local o = (y * av.h // size * av.w + x * av.w // size) * 4
            if buffer.readu8(av.data, o + 3) > 128 then
                local tx, ty = pic.w - size + x, pic.h - size + y
                if ty >= 0 then buffer.copy(out.data, (ty * pic.w + tx) * 4, av.data, o, 4) end
            end
        end
    end
    return out
end

local function cleanIdea(t)
    t = t:gsub("^%s+", ""):gsub("%s+$", "")
    local low = t:lower()
    for _, lead in { "draw them into ", "draw them as ", "draw them like ", "turn them into ", "make them into ", "make them ",
        "draw him as ", "draw her as ", "draw him into ", "draw her into ", "draw me as ", "draw " } do
        if low:sub(1, #lead) == lead then return t:sub(#lead + 1) end
    end
    return t
end
local function drawIdea(words, force)
    words = cleanIdea(words or "")
    if words == "" then
        say("Type your idea first.")
        return false, "empty idea"
    end
    if unsafe(words) then
        say("Pick a different idea (that one can get you banned).")
        return false, "unsafe idea"
    end
    lastWords = words
    local st = byName[style] or byName.Painting
    if not (force or canvasOpen()) then -- load it now so it draws at once when the round starts
        say("Getting \"" .. words .. "\" ready...")
        local ok, err = pcall(getPicture, words, st)
        say(ok and "Ready! Press Confirm when your canvas opens." or tostring(err))
        return false, "canvas closed"
    end
    if instant then savedSpeed = savedSpeed or speed speed = 1000 end
    running += 1
    local ok, err = run(st[1] .. ": " .. words, function(id)
        say("Finding \"" .. words .. "\"...")
        local pic, c = getPicture(words, st, id)
        local p = useLook and target()
        if p then pcall(function() pic = addAvatar(pic, p) end) alive(id) end
        local asIs = st.real and c.museum and not extraSimple and not p
        if asIs then return pic end
        say("Making it " .. st[1] .. "...")
        local a = load(pic)
        if extraSimple then a = oil(a, 5, id) end
        return st.paint(a, id)
    end, false, force)
    running -= 1
    if savedSpeed and running == 0 then speed, savedSpeed = savedSpeed, nil end -- give the other tabs their speed back
    return ok, err
end

local reveal
---------------------------------------------------------------- DrawVipL: rarer art styles
local function addStyle(name, fn, shape)
    local s = { name, museum = "&type=Painting", paint = fn, shape = shape }
    table.insert(STYLES, s)
    byName[name] = s
    table.insert(styleNames, name)
end
local function lineArt(a, id, limit, fn)
    local e = edges(a, blur(lumOf(a), a.w, a.h, 1))
    return make(a.w, a.h, id, function(x, y, i)
        local on = e(x, y) > limit or (x > 0 and e(x - 1, y) > limit) or (y > 0 and e(x, y - 1) > limit)
        return fn(on, x, y, i, (grain(x, y) - 0.5) * 16 + math.noise(x / 30, y / 30, 2) * 14)
    end)
end
addStyle("Chalkboard", function(a, id) return lineArt(a, id, 16, function(on, _, _, _, t)
    if on then return 232 + t * 2, 236 + t * 2, 226 + t * 2 end
    return 40 + t, 72 + t, 58 + t
end) end)
addStyle("Blueprint", function(a, id) return lineArt(a, id, 16, function(on, x, y, _, t)
    if on then return 235, 245, 255 end
    if x % 32 == 0 or y % 32 == 0 then return 82, 130, 190 end
    return 28 + t * 0.5, 68 + t * 0.5, 138 + t
end) end)
addStyle("Nazca lines", function(a, id) return lineArt(a, id, 18, function(on, _, _, _, t)
    if on then return 236 + t, 216 + t, 180 + t end
    return 160 + t * 2, 100 + t * 2, 64 + t * 2
end) end)
addStyle("Neon sign", function(a, id)
    local raw = edges(a, blur(lumOf(a), a.w, a.h, 1))
    local mask = table.create(a.w * a.h, 0)
    for y = 0, a.h - 1 do
        for x = 0, a.w - 1 do mask[y * a.w + x + 1] = raw(x, y) > 16 and 1 or 0 end
    end
    local glow = blur(mask, a.w, a.h, 6)
    return make(a.w, a.h, id, function(x, y, i)
        local hue = Color3.fromHSV((x + y) / (a.w + a.h), 0.85, 1)
        local k = math.min(1, mask[i] + glow[i] * 2.6)
        local hot = mask[i] * 110
        return 12 + hue.R * 235 * k + hot, 8 + hue.G * 235 * k + hot, 24 + hue.B * 230 * k + hot
    end)
end)
addStyle("Linocut print", function(a, id) return lineArt(a, id, 26, function(on, x, y, i, t)
    local l = a.r[i] * 0.3 + a.g[i] * 0.59 + a.b[i] * 0.11
    if on or ((y + math.floor(math.noise(x / 18, y / 18) * 8)) % 7) / 7 < (1 - l / 255) * 1.1 - 0.12 then return 34 + t, 26 + t, 24 + t end
    return 238 + t, 228 + t, 204 + t
end) end)
addStyle("Cyanotype", function(a, id)
    local l = blur(lumOf(a), a.w, a.h, 1)
    return make(a.w, a.h, id, function(x, y, i)
        local k = math.clamp(l[i] / 255 + math.noise(x / 40, y / 40, 5) * 0.16, 0, 1)
        return 14 + 214 * k, 42 + 196 * k, 92 + 152 * k
    end)
end)
addStyle("Byzantine gold icon", function(a, id)
    local o = oil(a, 3, id)
    local inside, e = figure(o)
    return make(a.w, a.h, id, function(x, y, i)
        local t = math.noise(x / 6, y / 6, 3) * 24 + (grain(x, y) - 0.5) * 20
        if inside(x, y) then
            if e(x, y) > 20 then return 48, 22, 16 end
            local r, g, b = sat(o.r[i], o.g[i], o.b[i], 1.25)
            return r * 0.92 + t * 0.4, g * 0.86 + t * 0.4, b * 0.76
        end
        local d = math.sqrt((x - a.w / 2) ^ 2 + (y - a.h * 0.3) ^ 2)
        if math.abs(d - a.w * 0.27) < 3 or x < 9 or y < 9 or x > a.w - 10 or y > a.h - 10 then return 140, 40, 28 end
        return 208 + t, 164 + t, 62 + t
    end)
end)
addStyle("Warli tribal art", function(a, id)
    local inside = figure(a)
    return make(a.w, a.h, id, function(x, y)
        local t = math.noise(x / 14, y / 14, 4) * 22 + (grain(x, y) - 0.5) * 16
        local white = y > a.h - 26 and y < a.h - 21
        if inside(x, y) then
            white = not (inside(x - 4, y) and inside(x + 4, y) and inside(x, y - 4) and inside(x, y + 4)) or (x + y) % 14 < 3 or (x - y) % 14 < 3
        end
        if white then return 240 + t * 0.4, 232 + t * 0.4, 214 + t * 0.4 end
        return 132 + t, 62 + t, 42 + t
    end)
end, true)
local DOTS = { { 236, 228, 210 }, { 222, 150, 40 }, { 190, 62, 34 }, { 244, 204, 80 } }
addStyle("Aboriginal dot art", function(a, id)
    local inside = figure(a)
    local s = soft(a, 3)
    return make(a.w, a.h, id, function(x, y)
        local cx, cy = (x // 8) * 8 + 4, (y // 8) * 8 + 4
        if (x - cx) ^ 2 + (y - cy) ^ 2 > 9 then return 58, 26, 18 end
        if inside(cx, cy) then
            local i = math.min(cy, a.h - 1) * a.w + math.min(cx, a.w - 1) + 1
            local c = DOTS[math.clamp(4 - math.floor((s.r[i] + s.g[i] + s.b[i]) / 192), 1, 4)]
            return c[1], c[2], c[3]
        end
        local ring = math.floor(math.sqrt((cx - a.w / 2) ^ 2 + (cy - a.h / 2) ^ 2) / 24) % 3
        if ring == 0 then return 150, 92, 44 elseif ring == 1 then return 120, 50, 34 end
        return 176, 130, 70
    end)
end, true)

---------------------------------------------------------------- exactly who (or what) this round wants
local roundTable
local function roundPlayer() -- the game's own record of the player being drawn
    if not roundTable and getgc then
        for _, t in getgc(true) do
            if type(t) == "table" then
                local p = rawget(t, "OtherPlayerBeingDrawn")
                if typeof(p) == "Instance" and p:IsA("Player") then roundTable = t break end
            end
        end
    end
    local p = roundTable and rawget(roundTable, "OtherPlayerBeingDrawn")
    return typeof(p) == "Instance" and p.Parent and p or nil
end
local function understand()
    local text = promptText():gsub("<[^>]->", "")
    if picked and picked.Parent and pickedFor == promptText() then return "player", picked end
    local who = text:match("^%s*[Dd]raw%s+(.-)[!%.%s]*$")
    if not who or who == "" then return nil end
    local low = who:lower()
    if low == "yourself" then return "player", lp end
    local same = {}
    for _, p in Players:GetPlayers() do
        if p.DisplayName:lower() == low or p.Name:lower() == low then table.insert(same, p) end
    end
    local real = roundPlayer()
    if real and (#same == 0 or table.find(same, real)) then return "player", real end
    if same[1] then return "player", same[1] end
    return "thing", (who:gsub("^[Aa]n? ", ""):gsub("^[Tt]he ", ""))
end
target = function()
    local kind, v = understand()
    return kind == "player" and v or nil
end

---------------------------------------------------------------- scanner: how other players draw
local scan = { n = 0, colors = 0, cover = 0, lines = 0, seen = setmetatable({}, { __mode = "k" }) }
local scanLabel
local function analyze(e)
    local W, H = e.Size.X, e.Size.Y
    local px = e:ReadPixelsBuffer(V(0, 0), e.Size)
    local bins, total, covered, dark, used = {}, 0, 0, 0, 0
    local step = math.max(1, W // 96)
    for y = 0, H - 1, step do
        for x = 0, W - 1, step do
            local o = (y * W + x) * 4
            local r, g, b = buffer.readu8(px, o), buffer.readu8(px, o + 1), buffer.readu8(px, o + 2)
            total += 1
            if buffer.readu8(px, o + 3) > 20 and r + g + b < 720 then
                covered += 1
                if r + g + b < 180 then dark += 1 end
                local k = r // 64 * 16 + g // 64 * 4 + b // 64
                bins[k] = (bins[k] or 0) + 1
            end
        end
    end
    for _, n in bins do if n > total * 0.01 then used += 1 end end
    return used, covered / total, dark / total
end
local function scanNow()
    for _, gui in lp.PlayerGui:GetChildren() do
        if gui.Name:sub(1, 8) == "Drawing_" and gui.Name ~= "Drawing_" .. lp.Name and not scan.seen[gui] then
            local l = gui:FindFirstChild("DrawingImageLabel", true)
            local ok, colors, cover, lines = pcall(function() return analyze(l.ImageContent.Object) end)
            if ok then
                scan.seen[gui] = true
                if cover > 0.02 then
                    local n = math.min(scan.n, 19)
                    scan.colors = (scan.colors * n + colors) / (n + 1)
                    scan.cover = (scan.cover * n + cover) / (n + 1)
                    scan.lines = (scan.lines * n + lines) / (n + 1)
                    scan.n = n + 1
                end
            end
        end
    end
    if scanLabel then
        scanLabel:SetText(scan.n == 0 and "Scanner: waiting for a voting screen." or
            string.format("Scanned %d drawings: about %.0f colours, %.0f%% of paper used.", scan.n, scan.colors, scan.cover * 100))
    end
    return scan
end
env.DM_SCAN = (env.DM_SCAN or 0) + 1
local scanId = env.DM_SCAN
task.spawn(function()
    while env.DM_SCAN == scanId do
        pcall(scanNow)
        task.wait(2)
    end
end)

---------------------------------------------------------------- painting
local drawTime, look = 25, "Hand drawn"
local function secondsLeft()
    local ok, m, s = pcall(function()
        return lp.PlayerGui.ScreenGui.DrawingCanvasGuis.CanvasGui.TopBar.Prompt.Timer.TimerLabel.Text:match("(%d+):(%d+)")
    end)
    return ok and m and tonumber(m) * 60 + tonumber(s) or nil
end
local function keepOnLayer(label) -- put it on your active layer so it survives Submit
    local out = label.ImageContent.Object
    return pcall(function()
        local c = gameCanvas(label)
        local layer = c.Layers.List[c.Layers.ActiveLayerIndex]
        local e = layer.Internal.EditableImage
        if type(e) == "table" then e = e.EditableImage end
        assert(e.Size == out.Size)
        e:WritePixelsBuffer(V(0, 0), e.Size, out:ReadPixelsBuffer(V(0, 0), out.Size))
        c:SaveCanvasState()
    end)
end
local function play(id, count, seconds, fn) -- spread the strokes over time, like a person
    local start = os.clock()
    for i = 1, count do
        fn(i)
        if i % 150 == 0 or i > (os.clock() - start) / seconds * count then task.wait() alive(id) end
    end
    alive(id)
end
function reveal(id, label, pic)
    local out = label.ImageContent.Object
    local W, H = out.Size.X, out.Size.Y
    local src = fit(pic, W, H, false)
    local cols, rows = math.ceil(W / 32), math.ceil(H / 24)
    play(id, cols * rows, speed > 100 and 0.3 or 6, function(i)
        local row, k = (i - 1) // cols, (i - 1) % cols
        local x, y = (row % 2 == 1 and cols - 1 - k or k) * 32, row * 24
        local w, h = math.min(32, W - x), math.min(24, H - y)
        local chunk = buffer.create(w * h * 4)
        for j = 0, h - 1 do buffer.copy(chunk, j * w * 4, src, ((y + j) * W + x) * 4, w * 4) end
        out:WritePixelsBuffer(V(x, y), V(w, h), chunk)
    end)
    keepOnLayer(label)
end
local function far(a, b) return (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 end
local function nearest(pal, c)
    local best, d = 1, math.huge
    for i, p in pal do
        local q = far(p, c)
        if q < d then best, d = i, q end
    end
    return best
end
local function handDraw(id, label, av)
    local out = label.ImageContent.Object
    local N = 256
    local unit = out.Size.X / N
    local rng = Random.new()
    local x0, y0, x1, y1 = av.w, av.h, 0, 0
    for y = 0, av.h - 1, 2 do
        for x = 0, av.w - 1, 2 do
            if buffer.readu8(av.data, (y * av.w + x) * 4 + 3) > 128 then
                x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
            end
        end
    end
    assert(x1 > x0, "avatar picture is empty")
    local scale = N * rng:NextNumber(0.76, 0.86) / math.max(x1 - x0, y1 - y0)
    local cx, cy = N / 2 + rng:NextNumber(-9, 9), N / 2 + rng:NextNumber(-3, 9)
    local tilt, seed = rng:NextNumber(-0.06, 0.06), rng:NextNumber(0, 50)
    local co, si = math.cos(tilt), math.sin(tilt)
    local colour, samples = {}, {}
    for y = 0, N - 1 do
        for x = 0, N - 1 do
            local dx, dy = x - cx + math.noise(x / 24, y / 24, seed) * 4, y - cy + math.noise(x / 24, y / 24, seed + 9) * 4
            local sx, sy = math.floor((dx * co + dy * si) / scale + (x0 + x1) / 2), math.floor((dy * co - dx * si) / scale + (y0 + y1) / 2)
            if sx >= 0 and sy >= 0 and sx < av.w and sy < av.h then
                local o = (sy * av.w + sx) * 4
                if buffer.readu8(av.data, o + 3) > 128 then
                    local c = { buffer.readu8(av.data, o), buffer.readu8(av.data, o + 1), buffer.readu8(av.data, o + 2) }
                    colour[y * N + x] = c
                    if (x + y * 3) % 7 == 0 then table.insert(samples, c) end
                end
            end
        end
        pause(y, id)
    end
    local seen = scanNow()
    local K = seen.n > 0 and math.clamp(math.floor(seen.colors + 3), 6, 11) or 8
    table.sort(samples, function(a, b) return a[1] + a[2] + a[3] < b[1] + b[2] + b[3] end)
    assert(#samples > 0, "avatar picture is empty")
    local pal = {}
    for i = 1, K do pal[i] = table.clone(samples[math.max(1, math.floor((i - 0.5) / K * #samples))]) end
    for _ = 1, 6 do
        local sum = {}
        for _, c in samples do
            local i = nearest(pal, c)
            local s = sum[i] or { 0, 0, 0, 0 }
            s[1] += c[1] s[2] += c[2] s[3] += c[3] s[4] += 1
            sum[i] = s
        end
        for i, s in sum do pal[i] = { s[1] / s[4], s[2] / s[4], s[3] / s[4] } end
    end
    local raw, lab = {}, {}
    for i = 0, N * N - 1 do raw[i] = colour[i] and nearest(pal, colour[i]) or 0 end
    for y = 0, N - 1 do -- remove specks
        for x = 0, N - 1 do
            local i, votes, best, most = y * N + x, {}, raw[y * N + x], 0
            for j = -1, 1 do
                for k = -1, 1 do
                    local v = raw[math.clamp(y + j, 0, N - 1) * N + math.clamp(x + k, 0, N - 1)]
                    votes[v] = (votes[v] or 0) + 1
                    if votes[v] > most then best, most = v, votes[v] end
                end
            end
            lab[i] = best
        end
        pause(y, id)
    end
    local ops = {}
    local function dab(x, y, r, c) table.insert(ops, { x, y, r, c }) end
    local ink = Color3.fromRGB(38, 30, 34)
    local function edgeAt(x, y)
        local a = lab[y * N + x]
        for _, b in { lab[y * N + math.min(x + 1, N - 1)], lab[math.min(y + 1, N - 1) * N + x] } do
            if a ~= b and (a == 0 or b == 0 or far(pal[a], pal[b]) > 4900) then return (a == 0 or b == 0) and 1 or 2 end
        end
        return nil
    end
    for y = 0, N - 1 do -- 1) rough sketch of the shape
        for x = y % 2, N - 1, 3 do
            if edgeAt(x, y) == 1 then dab(x + rng:NextNumber(-1, 1), y + rng:NextNumber(-1, 1), 0.8, ink) end
        end
    end
    if seen.n > 0 and seen.cover > 0.55 then -- others colour their background, so do the same
        local bg = Color3.fromHSV(rng:NextNumber(), 0.22, 1)
        for y = 3, N - 1, 6 do
            for x = 3, N - 1, 3 do
                if lab[y * N + x] == 0 then dab(x, y + math.noise(x / 30, y, seed) * 3, 3.8, bg) end
            end
        end
    end
    for k = 1, K do -- 2) colour it in, one colour at a time
        local c = Color3.fromRGB(pal[k][1], pal[k][2], pal[k][3])
        for y = 1, N - 1, 3 do
            for x = 0, N - 1, 2 do
                if lab[y * N + x] == k or lab[(y - 1) * N + x] == k then dab(x, y + rng:NextNumber(-0.7, 0.7), 2.1, c) end
            end
        end
    end
    for y = 0, N - 1 do -- 3) outlines
        for x = 0, N - 1 do
            local kind = edgeAt(x, y)
            if kind and (x + y) % 2 == 0 then dab(x, y, kind == 1 and 1.5 or 0.9, ink) end
        end
    end
    local img_ = out
    img_:DrawRectangle(V(0, 0), out.Size, Color3.new(1, 1, 1), 0, over)
    local left = secondsLeft()
    local seconds = math.max(3, math.min(drawTime * rng:NextNumber(0.85, 1.15), left and left - 8 or math.huge))
    play(id, #ops, seconds, function(i)
        local o = ops[i]
        img_:DrawCircle(V(o[1] * unit, o[2] * unit), o[3] * unit, o[4], 0, over)
    end)
    return keepOnLayer(label)
end

local function smartDraw(force)
    local kind, v = understand()
    if not kind then
        say("No round prompt yet.")
        return false, "no prompt"
    end
    if kind == "thing" then return drawIdea(v, force) end
    job += 1
    local id = job
    local ok, err = pcall(function()
        assert(force or canvasOpen(), "Open the drawing canvas first (wait for your round).")
        say("Drawing " .. v.DisplayName .. " (" .. v.Name .. ")...")
        local av = avatarPNG(v.UserId)
        alive(id)
        local _, label = canvasParts()
        if look == "Hand drawn" then
            handDraw(id, label, av)
        else
            local pic = { w = 384, h = 384, data = fit(av, 384, 384, false) }
            local st = byName[look]
            if st then pic = st.paint(load(pic), id) end
            reveal(id, label, pic)
        end
    end)
    if ok then
        say("Done: " .. v.DisplayName .. ". Check it, then press Submit.")
    elseif not tostring(err):find("stopped") then
        say("Failed: " .. tostring(err))
        SN:Notify({ Title = "Auto draw", Content = tostring(err), Duration = 6 })
    end
    return ok, err
end

---------------------------------------------------------------- menu
local looks_ = { "Hand drawn", "Exact avatar" }
for _, n in styleNames do table.insert(looks_, n) end
auto:CreateButton({ Name = "Auto draw now", Callback = function() smartDraw() end })
auto:CreateToggle({ Name = "Auto draw every round", Default = false, Callback = function(on, active)
    local done
    while active() do
        if not canvasOpen() then
            done = nil
        elseif done ~= promptText() and understand() then
            task.wait(math.random(30, 60) / 10)
            local count = lp.PlayerGui.ScreenGui.DrawingCanvasGuis.CanvasGui:FindFirstChild("CountdownGuis", true)
            while active() and count and count.Visible do task.wait(0.5) end
            if active() and canvasOpen() then done = promptText() smartDraw() end
        end
        task.wait(1)
    end
end })
auto:CreateDropdown({ Name = "Who (empty = auto)", Players = true, IncludeSelf = true, Callback = function(p) picked, pickedFor = p, promptText() end })
auto:CreateDropdown({ Name = "Draw it as", Options = looks_, Default = "Hand drawn", Callback = function(v) look = v end })
auto:CreateSlider({ Name = "Drawing time (sec)", Min = 5, Max = 90, Default = 25, Callback = function(n) drawTime = n end })
auto:CreateButton({ Name = "Stop drawing", Callback = function() job += 1 say("Stopped.") end })
autoStatus = auto:CreateLabel("Ready.")
scanLabel = auto:CreateLabel("Scanner: waiting for a voting screen.")

local input
local function go(words, again)
    words = words or ""
    local key = style .. "|" .. words
    if not again and key == lastKey and os.clock() - lastAt < 1.5 then return end -- text box + button fire together
    lastKey, lastAt = key, os.clock()
    drawIdea(words)
end
input = idea:CreateInput({ Name = "Your idea", Placeholder = "e.g. cat, dragon, house", OnEnterOnly = true, Callback = function(t) ideaText = t go(t) end })
idea:CreateButton({ Name = "Confirm and draw", Callback = function()
    local typed = input:Get()
    go((typed and typed ~= "") and typed or ideaText)
end })
idea:CreateButton({ Name = "Another picture", Callback = function()
    if lastWords == "" then say("Type your idea first.") return end
    local list = found[style .. "|" .. lastWords]
    if list then list.index = list.index % #list + 1 end
    go(lastWords, true)
end })
idea:CreateButton({ Name = "New idea (clear box)", Callback = function()
    job += 1
    ideaText, lastWords, lastKey = "", "", ""
    input:Set("", true)
    say("Type your new idea.")
end })
idea:CreateDropdown({ Name = "Art style", Options = styleNames, Default = "Painting", Callback = function(v)
    style = v
    if lastWords ~= "" and canvasOpen() then go(lastWords) end
end })
idea:CreateDropdown({ Name = "Quick ideas", Options = { "cat", "dog", "horse", "rabbit", "tiger", "dragon", "phoenix", "koi fish", "butterfly", "bird", "owl", "panda",
    "monkey", "elephant", "lion", "frog", "flowers", "lotus", "sunflower", "bamboo", "cherry blossom", "tree", "mountain", "river", "waterfall", "ocean",
    "moon", "sunset", "stars", "house", "castle", "bridge", "temple", "ship", "boat", "knight", "king", "queen", "warrior", "angel",
    "fruit", "apple", "cake", "tea", "music", "umbrella", "clock", "car", "train", "balloon" }, Callback = function(v)
    if not v then return end
    ideaText = v
    input:Set(v, true)
    go(v)
end })
idea:CreateToggle({ Name = "Put their avatar in it", Default = false, Callback = function(on) useLook = on end })
idea:CreateToggle({ Name = "Fill the whole canvas", Default = true, Callback = function(on) fill = on end })
idea:CreateToggle({ Name = "Extra simple", Default = false, Callback = function(on) extraSimple = on end })
idea:CreateToggle({ Name = "Instant draw", Default = true, Callback = function(on) instant = on end })
idea:CreateButton({ Name = "Stop drawing", Callback = function() job += 1 say("Stopped.") end })
ideaStatus = idea:CreateLabel("Type an idea, then press Enter.")

env.DM_VVIP = { avatar = smartDraw, idea = drawIdea, target = target, canvasOpen = canvasOpen }
end

-- small draggable Q button
if env.DM_Q then env.DM_Q:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "DrawmeVipQ", false, 100
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
    gui.Parent = lp.PlayerGui
end
env.DM_Q = gui
local q = Instance.new("TextButton")
q.Text, q.Size, q.Position = "Q", UDim2.fromOffset(42, 42), UDim2.new(0, 12, 0.3, 0)
q.BackgroundColor3, q.TextColor3 = Color3.fromRGB(170, 90, 255), Color3.new(1, 1, 1)
q.Font, q.TextSize, q.Parent = Enum.Font.GothamBlack, 24, gui
Instance.new("UICorner", q).CornerRadius = UDim.new(1, 0)
local drag, from, start, moved
q.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag, from, start, moved = i, i.Position, q.Position, false
    end
end)
local c1 = UIS.InputChanged:Connect(function(i)
    if not drag or (i ~= drag and i.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
    local d = i.Position - from
    if not moved and Vector2.new(d.X, d.Y).Magnitude < 8 then return end
    moved = true
    q.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
end)
local c2 = UIS.InputEnded:Connect(function(i)
    if i == drag or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
end)
gui.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
q.Activated:Connect(function()
    if not moved then Window:Toggle() end
end)
Window:Toggle(false)
local lib = gui.Parent:FindFirstChild("ScriptNowUI") -- hide the library's extra button
for _, b in lib and lib:GetChildren() or {} do
    if b:IsA("TextButton") and b.Text == "scriptnow" then
        b.Visible = false
        b:GetPropertyChangedSignal("Visible"):Connect(function() b.Visible = false end)
    end
end
print("[SN] DrawmeVip ready")
