-- /meioplates probe: what this client lets plate code read, saved to MeioPlatesDB.probes so
-- results can be read from SavedVariables. Runs now and once more 2 sec into the next fight.
-- Every value here may be secret: only issecretvalue looks at one before it is described,
-- and every call goes through pcall so a probe never breaks the addon.
local _, ns = ...

local KEEP = 20
local MAX_PLATES = 6
local isSecret = issecretvalue or function() return false end

local function Say(msg) print("|cffb090ffMeioNameplates:|r probe " .. msg) end

local function Describe(v)
    if isSecret(v) then return "secret" end
    if v == nil then return "nil" end
    return tostring(v)
end

-- first return of fn(...), described; "error: ..." when it throws
local function Try(fn, ...)
    if type(fn) ~= "function" then return "missing" end
    local ok, v = pcall(fn, ...)
    if not ok then return "error: " .. Describe(v) end
    return Describe(v)
end

local function TryAll(fn, ...)
    if type(fn) ~= "function" then return "missing" end
    local r = { pcall(fn, ...) }
    if not r[1] then return "error: " .. Describe(r[2]) end
    local out = {}
    for i = 2, #r do out[#out + 1] = Describe(r[i]) end
    return table.concat(out, ",")
end

local percentCurve
local function PercentCurve()
    if percentCurve == nil then
        local ok, c = pcall(function()
            local curve = C_CurveUtil.CreateCurve()
            curve:AddPoint(0, 0)
            curve:AddPoint(100, 100)
            return curve
        end)
        percentCurve = ok and c or false
    end
    return percentCurve or nil
end

local function GroupUnits()
    local units, n = {}, GetNumGroupMembers and GetNumGroupMembers() or 0
    -- raid tokens include you: telling which needs UnitIsUnit, itself maybe secret
    if IsInRaid and IsInRaid() then
        for i = 1, n do units[#units + 1] = "raid" .. i end
    else
        for i = 1, math.max(0, n - 1) do units[#units + 1] = "party" .. i end
    end
    return units
end

local function QuestLines(unit)
    if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return "missing" end
    local ok, data = pcall(C_TooltipInfo.GetUnit, unit)
    if not ok then return "error: " .. Describe(data) end
    if isSecret(data) then return "secret" end
    if type(data) ~= "table" or type(data.lines) ~= "table" then return "no data" end
    local quest = Enum and Enum.TooltipDataLineType
        and Enum.TooltipDataLineType.QuestObjective
    local lines, found, secretTypes = 0, 0, 0
    for _, line in ipairs(data.lines) do
        lines = lines + 1
        if isSecret(line.type) then
            secretTypes = secretTypes + 1
        elseif quest and line.type == quest then
            found = found + 1
        end
    end
    return ("%d lines, %d quest objective, %d secret types"):format(lines, found, secretTypes)
end

local function ProbePlate(unit, group)
    local p = {
        unit = unit,
        health = Try(UnitHealth, unit),
        healthMax = Try(UnitHealthMax, unit),
        percent = Try(UnitHealthPercent, unit, true),
        percentCurve = PercentCurve() and Try(UnitHealthPercent, unit, true, PercentCurve())
            or "no curve",
        name = Try(UnitName, unit),
        guid = Try(UnitGUID, unit),
        isTarget = Try(UnitIsUnit, unit, "target"),
        targetOf = Try(UnitIsUnit, unit .. "target", "player"),
        level = Try(UnitLevel, unit),
        classification = Try(UnitClassification, unit),
        reaction = Try(UnitReaction, unit, "player"),
        tapDenied = Try(UnitIsTapDenied, unit),
        questBoss = Try(UnitIsQuestBoss, unit),
        affectingCombat = Try(UnitAffectingCombat, unit),
        quest = QuestLines(unit),
        cast = TryAll(UnitCastingInfo, unit),
        auraByIndex = Try(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex, unit, 1,
            "HARMFUL|PLAYER"),
        threat = { player = Try(UnitThreatSituation, "player", unit),
            pet = Try(UnitThreatSituation, "pet", unit) },
        detailed = { player = TryAll(UnitDetailedThreatSituation, "player", unit) },
    }
    for _, g in ipairs(group) do
        p.threat[g] = Try(UnitThreatSituation, g, unit)
        p.detailed[g] = TryAll(UnitDetailedThreatSituation, g, unit)
    end
    return p
end

local function IsTarget(u)
    local ok, isTarget = pcall(UnitIsUnit, u, "target")
    if not ok or isSecret(isTarget) then return false end
    if isTarget then return true end
    return false
end

-- your target's plate first when that can be told
local function PlateUnits()
    local units = {}
    for i = 1, 40 do
        local u = "nameplate" .. i
        if UnitExists(u) then
            if IsTarget(u) then
                table.insert(units, 1, u)
            else
                units[#units + 1] = u
            end
        end
    end
    while #units > MAX_PLATES do table.remove(units) end
    return units
end

local function Count(plates, test)
    local n = 0
    for _, p in ipairs(plates) do if test(p) then n = n + 1 end end
    return n
end

local function Summary(r)
    local plates = r.plates
    local allies, readable = 0, 0
    for _, p in ipairs(plates) do
        for who, v in pairs(p.threat) do
            if who ~= "player" and who ~= "pet" then
                allies = allies + 1
                if v ~= "secret" and not v:find("^error") then readable = readable + 1 end
            end
        end
    end
    local n = #plates
    local function Of(field)
        return ("%d/%d"):format(Count(plates, function(p) return p[field] == "secret" end), n)
    end
    Say(("#%d %s: %s, %s, %d plates, template %s"):format(r.n, r.why,
        r.inCombat and "in combat" or "out of combat",
        r.instance ~= "none" and r.instance or "open world", n, r.auraTemplate))
    print(("  secret: health %s, percent %s, curve %s, name %s, target test %s, cast %s"):format(
        Of("health"), Of("percent"), Of("percentCurve"), Of("name"), Of("isTarget"),
        Of("cast")))
    print(("  your threat secret %d/%d; allies' threat readable %d/%d"):format(
        Count(plates, function(p) return p.threat.player == "secret" end), n,
        readable, allies))
end

local armed
local function Run(why)
    MeioPlatesDB = MeioPlatesDB or {}
    MeioPlatesDB.probes = MeioPlatesDB.probes or {}
    local list = MeioPlatesDB.probes
    local name, kind, difficulty = GetInstanceInfo()
    local group = GroupUnits()
    local r = {
        n = (list[#list] and list[#list].n or 0) + 1,
        why = why,
        time = date("%Y-%m-%d %H:%M:%S"),
        client = (GetBuildInfo()),
        inCombat = InCombatLockdown() and true or false,
        instance = Describe(kind) == "none" and "none"
            or ("%s (%s, %s)"):format(Describe(name), Describe(kind), Describe(difficulty)),
        role = Try(UnitGroupRolesAssigned, "player"),
        group = #group,
        auraTemplate = Try(function()
            return C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate") ~= nil
        end),
        plates = {},
    }
    for _, u in ipairs(PlateUnits()) do r.plates[#r.plates + 1] = ProbePlate(u, group) end
    list[#list + 1] = r
    while #list > KEEP do table.remove(list, 1) end
    Summary(r)
end

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_DISABLED")
    if armed then
        armed = nil
        C_Timer.After(2, function() Run("2 sec into a fight") end)
    end
end)

function ns.Probe(arg)
    if arg == "clear" then
        if MeioPlatesDB then MeioPlatesDB.probes = nil end
        Say("saved probes cleared")
        return
    end
    Run("asked")
    if not InCombatLockdown() then
        armed = true
        f:RegisterEvent("PLAYER_REGEN_DISABLED")
        print("  another one runs 2 sec into your next fight; results are saved in "
            .. "SavedVariables (MeioPlatesDB.probes) on /reload or logout")
    end
end
