-- Own enemy plates (beta, off by default: /meioplates own): a health bar with class, reaction,
-- tapped and threat colours, name and level, and a target outline, hung on Blizzard's plate.
-- The bands then draw on our bar. With another plate addon loaded they stay off.
--
-- Taint rules (Threat Plates' Forever lessons): never write fields on or replace functions of
-- Blizzard's frames; its UnitFrame is only hidden by alpha. Health, names and the target test
-- may be secret: they only go into widget calls that take secrets.
local _, ns = ...

local canaccess = canaccessvalue or function() return true end
local function Readable(v) return type(v) == "nil" or canaccess(v) end

local WIDTH, HEIGHT = 130, 11
local POOL_AT_LOAD, POOL_MAX = 8, 40
local OTHERS = {
    { "TidyPlates_ThreatPlates", "Threat Plates" }, { "Plater", "Plater" },
    { "Platynator", "Platynator" }, { "Kui_Nameplates", "KuiNameplates" },
}
local HOSTILE = { 0.85, 0.12, 0.10 }
local NEUTRAL = { 0.95, 0.80, 0.15 }
local FRIENDLY = { 0.20, 0.75, 0.20 }
local TAPPED = { 0.55, 0.55, 0.55 }
-- by UnitThreatSituation: 0 not on its list near the top .. 3 it attacks you
local THREAT = {
    dps = { [1] = { 1.00, 0.85, 0.15 }, [2] = { 1.00, 0.50, 0.10 }, [3] = { 1.00, 0.10, 0.10 } },
    tank = { [0] = { 1.00, 0.10, 0.10 }, [1] = { 1.00, 0.50, 0.10 },
        [2] = { 1.00, 0.85, 0.15 }, [3] = { 0.15, 0.70, 1.00 } },
}
-- added to the plate's scale (Threat Plates' defaults): by threat level
-- (UnitThreatSituation 0 low, 1-2 medium, 3 high), target, elite, boss
local THREAT_SCALE = {
    dps = { [0] = -0.1, [1] = 0, [2] = 0, [3] = 0.1 },
    tank = { [0] = 0.2, [1] = 0, [2] = 0, [3] = -0.1 },
}
local TARGET_SCALE, ELITE_SCALE, BOSS_SCALE = 0.1, 0.1, 0.2
local NO_TARGET_ALPHA = 0.7
local GLOW = { 0, 0.96, 1 }
-- tank stances and forms (GetShapeshiftFormID), Righteous Fury
local TANK_FORMS = { [18] = true, [5] = true, [8] = true }
local RIGHTEOUS_FURY = 25780

local pool, byPlate, waiting = {}, setmetatable({}, { __mode = "k" }), {}
local conflict, warned

local function Say(msg) print("|cffb090ffMeioNameplates:|r " .. msg) end

local function OtherPlateAddon()
    for _, a in ipairs(OTHERS) do
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, a[1])
        if ok and loaded then return a[2] end
    end
end

local function Active() return ns.db and ns.db.own and not conflict end

local function Build()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(WIDTH, HEIGHT)
    f:Hide()
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetAllPoints()
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.06, 0.06, 0.85)
    local border = f:CreateTexture(nil, "BORDER")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0, 0, 0, 1)
    -- the target outline, shown by alpha from the (maybe secret) target test
    local glow = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    glow:SetPoint("TOPLEFT", -2, 2)
    glow:SetPoint("BOTTOMRIGHT", 2, -2)
    glow:SetColorTexture(GLOW[1], GLOW[2], GLOW[3], 0.9)
    glow:SetAlpha(0)
    local name = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("BOTTOM", f, "TOP", 0, 3)
    name:SetWidth(WIDTH + 20)
    name:SetWordWrap(false)
    name:SetTextColor(1, 1, 1)
    local level = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    level:SetPoint("RIGHT", f, "LEFT", -3, 0)
    f.bar, f.glow, f.name, f.level = bar, glow, name, level
    ns.OwnPartsBuild(f)
    return f
end

local function Fill(n)
    while #pool < n and not InCombatLockdown() do pool[#pool + 1] = Build() end
end

local built = 0
local function Take()
    local f = table.remove(pool)
    if f then return f end
    if InCombatLockdown() or built >= POOL_MAX then return nil end
    built = built + 1
    return Build()
end

local function IsTank()
    local role = ns.db and ns.db.ownRole
    if role == "tank" or role == "damage" then return role == "tank" end
    if UnitGroupRolesAssigned("player") == "TANK" then return true end
    local form = GetShapeshiftFormID and GetShapeshiftFormID()
    if form and TANK_FORMS[form] then return true end
    local rf = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
        and C_UnitAuras.GetPlayerAuraBySpellID(RIGHTEOUS_FURY)
    return Readable(rf) and rf ~= nil
end

local function BaseColour(unit)
    local isPlayer = UnitIsPlayer(unit)
    if Readable(isPlayer) and isPlayer then
        local _, class = UnitClass(unit)
        local c = type(class) == "string" and canaccess(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return { c.r, c.g, c.b } end
    end
    local tapped = UnitIsTapDenied(unit)
    if Readable(tapped) and tapped then return TAPPED end
    local r = UnitReaction(unit, "player")
    if not (Readable(r) and r) then return HOSTILE end
    return r <= 3 and HOSTILE or r == 4 and NEUTRAL or FRIENDLY
end

local function ThreatShown()
    local where = ns.db and ns.db.ownThreat or "instance"
    if where == "instance" then return (IsInInstance()) == true end
    return where ~= "off"
end

-- your threat situation on this mob when its colours apply, else nil
local function Threat(unit)
    if not ThreatShown() then return nil end
    local status = UnitThreatSituation("player", unit)
    if Readable(status) and status then return status end
end

local function Colour(unit, status)
    local base = BaseColour(unit)
    if base == TAPPED or not status then return base end
    local set = IsTank() and THREAT.tank or THREAT.dps
    return set[status] or base
end

local function Scale(f, unit, status)
    if not (ns.db and ns.db.ownScale) then return 1 end
    local s = 1
    if status then
        s = s + ((IsTank() and THREAT_SCALE.tank or THREAT_SCALE.dps)[status] or 0)
    end
    -- the plate, unlike UnitIsUnit, is never secret
    local tp = C_NamePlate.GetNamePlateForUnit("target")
    if tp and f:GetParent() == tp then s = s + TARGET_SCALE end
    local class, lvl = UnitClassification(unit), UnitLevel(unit)
    if Readable(class) and Readable(lvl) then
        if class == "worldboss" or (lvl and lvl < 0) then
            s = s + BOSS_SCALE
        elseif class == "elite" or class == "rareelite" then
            s = s + ELITE_SCALE
        end
    end
    return s
end

local function LevelText(f, unit)
    local lvl = UnitLevel(unit)
    local class = UnitClassification(unit)
    local elite = Readable(class) and (class == "elite" or class == "rareelite"
        or class == "worldboss")
    if not Readable(lvl) then
        f.level:SetText(lvl)
        f.level:SetTextColor(1, 0.82, 0)
        return
    end
    if lvl == nil or lvl < 0 then
        f.level:SetText("??")
        f.level:SetTextColor(1, 0.1, 0.1)
        return
    end
    f.level:SetText(lvl .. (elite and "+" or ""))
    local c = GetCreatureDifficultyColor and GetCreatureDifficultyColor(lvl)
    if c then f.level:SetTextColor(c.r, c.g, c.b) else f.level:SetTextColor(1, 0.82, 0) end
end

local function Paint(f)
    local unit = f.unit
    f.bar:SetMinMaxValues(0, UnitHealthMax(unit))
    f.bar:SetValue(UnitHealth(unit))
    local status = Threat(unit)
    f.bar:SetStatusBarColor(unpack(Colour(unit, status)))
    f:SetScale(Scale(f, unit, status))
    local faded = ns.db and ns.db.ownScale and not UnitExists("target")
    f:SetAlpha(faded and NO_TARGET_ALPHA or 1)
    f.name:SetText(UnitName(unit))
    LevelText(f, unit)
    f.glow:SetAlphaFromBoolean(UnitIsUnit(unit, "target"), 0.9, 0)
end

local function IsEnemy(unit)
    local attackable = UnitCanAttack("player", unit)
    return not Readable(attackable) or attackable == true
end

local function Release(plate)
    local f = byPlate[plate]
    if not f then return end
    byPlate[plate] = nil
    ns.OwnPartsRelease(f)
    f:Hide()
    f:ClearAllPoints()
    f:SetParent(UIParent)
    f:SetScale(1)
    f:SetAlpha(1)
    f.unit = nil
    pool[#pool + 1] = f
    if plate.UnitFrame then plate.UnitFrame:SetAlpha(1) end
end

local function Attach(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or plate:IsForbidden() then return end
    if not (Active() and IsEnemy(unit)) then
        Release(plate)
        return
    end
    local f = byPlate[plate]
    if not f then
        f = Take()
        if not f then
            waiting[unit] = true
            return
        end
        byPlate[plate] = f
        f:SetParent(plate)
        f:ClearAllPoints()
        f:SetPoint("CENTER", plate, "CENTER", 0, 0)
    end
    f.unit = unit
    if plate.UnitFrame then plate.UnitFrame:SetAlpha(0) end
    f:Show()
    Paint(f)
    ns.OwnPartsAttach(f, unit)
end

-- unit events also fire for target, targettarget etc., which GetNamePlateForUnit rejects
local function ForUnit(unit)
    if not (unit and unit:find("^nameplate%d+$")) then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    local f = plate and byPlate[plate]
    if f and f.unit == unit then return f end
end

-- the bar the bands draw on for this plate, while ours is up
function ns.OwnBar(plate)
    local f = byPlate[plate]
    return f and f:IsShown() and f.bar or nil
end

function ns.OwnRefresh()
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        local unit = plate.namePlateUnitToken
        if unit then Attach(unit) end
    end
end

-- what /meioplates status says, nil when there is nothing to say
function ns.OwnStatus()
    if conflict and ns.db.own then
        return ("own plates stay off while %s is loaded"):format(conflict)
    end
end

local function WarnOnce()
    if warned or not (conflict and ns.db and ns.db.own) then return end
    warned = true
    Say(("own plates stay off while %s is loaded; the bands draw on its plates. "
        .. "Turn one of them off to change that"):format(conflict))
end
ns.OwnWarn = WarnOnce

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        conflict = OtherPlateAddon()
        Fill(POOL_AT_LOAD)
        built = #pool
        -- the rest of the pool a few at a time after login, out of combat
        C_Timer.NewTicker(1, function(t)
            if built >= POOL_MAX then t:Cancel() return end
            if InCombatLockdown() then return end
            -- aura rows cost ~25 ms each: one pooled frame's per tick, only with own plates on
            if Active() then
                for _, p in ipairs(pool) do
                    if p.debuffs == nil then ns.OwnPartsPrepare(p) break end
                end
            end
            for _ = 1, 4 do
                if built < POOL_MAX then pool[#pool + 1] = Build(); built = built + 1 end
            end
        end)
        for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
            "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_THREAT_SITUATION_UPDATE",
            "UNIT_THREAT_LIST_UPDATE", "PLAYER_TARGET_CHANGED", "UNIT_NAME_UPDATE",
            "UNIT_FACTION", "UNIT_LEVEL", "UPDATE_SHAPESHIFT_FORM", "PLAYER_ROLES_ASSIGNED",
            "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "RAID_TARGET_UPDATE" }) do
            f:RegisterEvent(e)
        end
        f:RegisterUnitEvent("UNIT_AURA", "player")
    elseif event == "PLAYER_ENTERING_WORLD" then
        WarnOnce()
        ns.OwnRefresh()
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Attach(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        waiting[unit] = nil
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate then Release(plate) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        for u in pairs(waiting) do
            waiting[u] = nil
            if UnitExists(u) then Attach(u) end
        end
        -- plates attached in combat get their aura rows now
        if Active() then ns.OwnRefresh() end
    elseif event == "RAID_TARGET_UPDATE" then
        for _, o in pairs(byPlate) do ns.OwnPartsMark(o) end
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        local own = ForUnit(unit)
        if own then
            own.bar:SetMinMaxValues(0, UnitHealthMax(unit))
            own.bar:SetValue(UnitHealth(unit))
        end
    elseif event == "UNIT_THREAT_SITUATION_UPDATE" or event == "UNIT_THREAT_LIST_UPDATE"
        or event == "UNIT_FACTION" or event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" then
        local own = ForUnit(unit)
        if own then
            Paint(own)
        elseif unit == "player" and Active() then
            -- your threat situation changed: any plate's colour may have
            for _, o in pairs(byPlate) do Paint(o) end
        end
    else
        if Active() then for _, o in pairs(byPlate) do Paint(o) end end
    end
end)
