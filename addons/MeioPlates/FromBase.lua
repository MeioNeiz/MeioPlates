-- Damage on clients whose spell descriptions aren't English: from the client's spell data
-- (b in MeioDPS Data.lua, MeioPlates Base.lua, both from tools/gen-meiodps-data.mjs), as
-- the tooltip works it out, then matched to the description's own numbers, which carry
-- talents. No game calls. The same file is in MeioDPS and MeioPlates: change both.

local _, ns = ...
ns = ns or {}

-- The numbers in a description in any language, in order: thousands separators dropped,
-- the client's decimal mark read (deDE "1.234" and "1,5")
local function Escape(c) return (c:gsub("%p", "%%%0")) end
function ns.Numbers(text)
    if type(text) ~= "string" then return {} end
    local thousands = Escape(_G.LARGE_NUMBER_SEPARATOR or ",")
    local decimal = Escape(_G.DECIMAL_SEPARATOR or ".")
    local t = text:gsub("(%d)" .. thousands .. "(%d%d%d)", "%1%2")
    if decimal ~= "%." then t = t:gsub("(%d)" .. decimal .. "(%d)", "%1.%2") end
    local out = {}
    for n in t:gmatch("%d+%.?%d*") do out[#out + 1] = tonumber(n) end
    return out
end

local WORDS = { "physical", "holy", "fire", "nature", "frost", "shadow", "arcane" }

local function Points(part, level)
    local v, l = part[1], part.l
    if l then
        local at = level
        if l[4] > 0 and at > l[4] then at = l[4] elseif at < l[3] then at = l[3] end
        local grow = (at - l[2]) * l[1]
        v = v + (grow >= 0 and math.floor(grow) or math.ceil(grow))
    end
    return v
end

-- low and high of parts summed, at combo points; scale: the spell's level formula (pw)
local function Sum(parts, level, points, scale)
    local lo, hi = 0, 0
    for _, part in ipairs(parts) do
        local v, spread, n = Points(part, level) * scale, part[2] / 2, part[3]
        local cp = (part.cp or 0) * points
        lo = lo + (math.floor(v * (1 - spread) + 0.5) + cp) * n
        hi = hi + (math.floor(v * (1 + spread) + 0.5) + cp) * n
    end
    return lo, hi
end

local function HasCP(parts)
    for _, part in ipairs(parts or {}) do if part.cp then return true end end
end

-- the description's number nearest want, if one is close enough to be it (talents add up
-- to about a third); skip: numbers that are something else (the duration)
local function Close(n, want, skip)
    return n and not skip[n] and n >= want * 0.85 and n <= want * 1.35
end

local function Nearest(numbers, want, skip)
    if not want or want <= 0 then return nil end
    local best
    for _, n in ipairs(numbers) do
        if Close(n, want, skip) and (not best or math.abs(n - want) < math.abs(best - want)) then
            best = n
        end
    end
    return best
end

-- a range is two numbers side by side ("13 to 18"): snapped apart, a talent's 10% can
-- pull both ends onto the low one
local function NearestRange(numbers, lo, hi, skip)
    if lo <= 0 or lo == hi then
        local n = Nearest(numbers, lo, skip)
        return n, n
    end
    local bestLo, bestHi, bestOff
    for i = 1, #numbers - 1 do
        local a, b = numbers[i], numbers[i + 1]
        if a < b and Close(a, lo, skip) and Close(b, hi, skip) then
            local off = math.abs(a - lo) + math.abs(b - hi)
            if not bestOff or off < bestOff then bestLo, bestHi, bestOff = a, b, off end
        end
    end
    return bestLo, bestHi
end

-- { direct, lo, hi, dot, dotTime, school, ... } as ParseDescription gives, from data:
-- an entry of Data.lua SPELLS, level: the player's, spellPower: for the spell's school (0
-- for pet spells, whose descriptions leave it out), text: the description, any language
function ns.FromBase(data, level, spellPower, text)
    local b = data and data.b
    if not (b and (b.d or b.o)) then return nil end
    local points = (HasCP(b.d) or HasCP(b.o)) and 5 or 0
    local r = { schoolIndex = b.s, school = WORDS[b.s] or "physical", aoe = b.aoe or false,
        points = points > 0 and points or nil, apUnknown = b.s == 1, base = true }
    local pw = b.pw
    local scale = pw and (pw[1] + pw[2] * level + pw[3] * level * level) / 100 or 1
    local numbers, skip = ns.Numbers(text), {}
    if b.sec then skip[b.sec] = true end
    if b.d then
        local lo, hi = Sum(b.d, level, points, scale)
        local add = (data.d or 0) * spellPower
        lo, hi = lo + add, hi + add
        local nlo, nhi = NearestRange(numbers, lo, hi, skip)
        r.lo, r.hi = nlo or lo, nhi or hi
        r.direct = (r.lo + r.hi) / 2
    end
    if b.o then
        local lo, hi = Sum(b.o, level, points, scale)
        local dot = (lo + hi) / 2 + (data.p or 0) * spellPower
        r.dot, r.dotTime = Nearest(numbers, dot, skip) or dot, b.sec
    end
    if b.drain then r.heal = (r.direct or 0) + (r.dot or 0) end
    return r
end

return ns
