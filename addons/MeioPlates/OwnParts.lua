-- Own plates, the parts Blizzard's hidden UnitFrame took with it: cast bar, your debuffs, crowd
-- control and the raid mark. Laid out like a common Threat Plates setup: cast bar under the
-- health bar, debuffs above the name, big CC icons left of the plate, raid mark beside the
-- level.
--
-- Enemy casts and in-combat auras are secret to addons. The cast bar takes its time from a
-- duration object and its shield from SetVertexColorFromBoolean; "is it casting" comes from
-- isTradeskill, which is never secret. Auras go through Blizzard's CustomAuraContainer, which
-- filters and draws in secure code; its buttons are touched only in initializeFrame (after
-- that they deny tainted access while auras are secret). Containers cost ~25 ms each and
-- can't be made in combat: built per plate frame out of combat, never in Build's pool burst.
local _, ns = ...

local canaccess = canaccessvalue or function() return true end
local function Readable(v) return type(v) == "nil" or canaccess(v) end

local CAST_H, CAST_GAP = 8, 3
local DEBUFF_SIZE, DEBUFF_MAX = 18, 6
local CC_SIZE, CC_MAX = 30, 2
local MARK_SIZE = 16
local CAST = { 0.95, 0, 1 }
local SHIELDED = { 0.55, 0.55, 0.55 }
local INTERRUPTED_COLOUR = { 1, 0.57, 0 }
local FLASH_TIME = 0.6
local DEBUFFS = "HARMFUL|PLAYER|!CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY"
local CROWD = "HARMFUL|CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY"
local CAST_EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
}

local castColour, shieldColour
local function Colours()
    if not castColour and CreateColor then
        castColour = CreateColor(CAST[1], CAST[2], CAST[3], 1)
        shieldColour = CreateColor(SHIELDED[1], SHIELDED[2], SHIELDED[3], 1)
    end
    return castColour, shieldColour
end

local hasContainers
local function ContainersExist()
    if hasContainers == nil then
        local info = C_XMLUtil and C_XMLUtil.GetTemplateInfo
            and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")
        hasContainers = info ~= nil
    end
    return hasContainers
end

-- cast bar ------------------------------------------------------------------------------

local function BuildCast(f)
    local c = CreateFrame("StatusBar", nil, f)
    c:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -CAST_GAP)
    c:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -CAST_GAP)
    c:SetHeight(CAST_H)
    c:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    c:SetStatusBarColor(CAST[1], CAST[2], CAST[3])
    local bg = c:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", -1, 1)
    bg:SetPoint("BOTTOMRIGHT", 1, -1)
    bg:SetColorTexture(0, 0, 0, 0.85)
    local icon = c:CreateTexture(nil, "OVERLAY")
    icon:SetSize(CAST_H + 4, CAST_H + 4)
    icon:SetPoint("RIGHT", c, "LEFT", -2, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local text = c:CreateFontString(nil, "OVERLAY", "SystemFont_Shadow_Small")
    text:SetPoint("CENTER", 0, 0)
    text:SetPoint("LEFT", 2, 0)
    text:SetPoint("RIGHT", -2, 0)
    text:SetWordWrap(false)
    text:SetTextColor(1, 1, 1)
    c.icon, c.text = icon, text
    c:Hide()
    return c
end

-- the bar of the unit's cast or channel, from its readable times (the workbench, or a client
-- without duration objects); secret times leave it full
local function FallbackTimes(c, startMs, endMs, channel)
    c:SetScript("OnUpdate", nil)
    if not (Readable(startMs) and Readable(endMs) and startMs and endMs and endMs > startMs) then
        c:SetMinMaxValues(0, 1)
        c:SetValue(1)
        return
    end
    c:SetMinMaxValues(startMs, endMs)
    local function Tick()
        local now = GetTime() * 1000
        c:SetValue(channel and (endMs - (now - startMs)) or now)
    end
    Tick()
    c:SetScript("OnUpdate", Tick)
end

local function ShowCast(f)
    local c, unit = f.cast, f.unit
    if c.flashing then return end
    local channel = false
    local name, display, tex, startMs, endMs, trade, _, notInt = UnitCastingInfo(unit)
    if trade == nil then
        channel = true
        name, display, tex, startMs, endMs, trade, notInt = UnitChannelInfo(unit)
    end
    if trade == nil then
        c:SetScript("OnUpdate", nil)
        c:Hide()
        return
    end
    c.text:SetText(display or name)
    c.icon:SetTexture(tex)
    local dur = channel and UnitChannelDuration and UnitChannelDuration(unit)
        or not channel and UnitCastingDuration and UnitCastingDuration(unit)
    if dur and c.SetTimerDuration and Enum.StatusBarTimerDirection then
        c:SetScript("OnUpdate", nil)
        c:SetTimerDuration(dur, Enum.StatusBarInterpolation and
            Enum.StatusBarInterpolation.Immediate or 0, channel and
            Enum.StatusBarTimerDirection.RemainingTime or
            Enum.StatusBarTimerDirection.ElapsedTime)
    else
        FallbackTimes(c, startMs, endMs, channel)
    end
    -- the bar texture's vertex colour is the bar colour (SetStatusBarColor sets the same)
    local bar = c:GetStatusBarTexture()
    local cast, shield = Colours()
    if type(notInt) == "nil" then
        bar:SetVertexColor(CAST[1], CAST[2], CAST[3])
    elseif canaccess(notInt) then
        local col = notInt and SHIELDED or CAST
        bar:SetVertexColor(col[1], col[2], col[3])
    elseif bar.SetVertexColorFromBoolean and cast then
        bar:SetVertexColorFromBoolean(notInt, shield, cast)
    end
    c:Show()
end

local function Interrupted(f)
    local c = f.cast
    c:SetScript("OnUpdate", nil)
    c:SetMinMaxValues(0, 1)
    c:SetValue(1)
    c:SetStatusBarColor(unpack(INTERRUPTED_COLOUR))
    c.text:SetText(INTERRUPTED or "Interrupted")
    c:Show()
    c.flashing = true
    local serial = (c.serial or 0) + 1
    c.serial = serial
    C_Timer.After(FLASH_TIME, function()
        if c.serial ~= serial then return end
        c.flashing = nil
        if f.unit then ShowCast(f) else c:Hide() end
    end)
end

local function OnCastEvent(f, event, unit)
    if not f.unit or unit ~= f.unit then return end
    if event == "UNIT_SPELLCAST_INTERRUPTED" then
        Interrupted(f)
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        -- a new cast ends the flash of the last one
        f.cast.flashing = nil
        f.cast.serial = (f.cast.serial or 0) + 1
        ShowCast(f)
    else
        ShowCast(f)
    end
end

-- auras ---------------------------------------------------------------------------------

local function Initializer(size)
    return function(button)
        button:SetSize(size, size)
        local border = button:CreateTexture(nil, "BACKGROUND")
        border:SetPoint("TOPLEFT", -1, 1)
        border:SetPoint("BOTTOMRIGHT", 1, -1)
        border:SetColorTexture(0, 0, 0, 1)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if button.SetIcon then button:SetIcon(icon) end
        local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
        cd:SetAllPoints()
        cd:SetReverse(true)
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        if button.SetDurationCooldown then button:SetDurationCooldown(cd) end
        local over = CreateFrame("Frame", nil, button)
        over:SetAllPoints()
        over:SetFrameLevel(cd:GetFrameLevel() + 1)
        local dur = over:CreateFontString(nil, "OVERLAY", size > 24 and "NumberFontNormal"
            or "NumberFontNormalSmall")
        dur:SetPoint("CENTER", 0, 0)
        if button.SetDurationText then button:SetDurationText(dur) end
        local count = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        count:SetPoint("BOTTOMRIGHT", 3, -1)
        if button.SetApplicationCount then button:SetApplicationCount(count) end
        -- plates are clicked to target: icons mustn't swallow it
        if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
        if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
    end
end

local function Container(f, key, filter, size, max)
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, f, "CustomAuraContainerTemplate")
    if not ok or not c then return nil end
    local added = pcall(c.AddAuraGroup, c, key, filter, {
        maxFrameCount = max,
        initializeFrame = Initializer(size),
        layout = { elementWidth = size, elementHeight = size, elementSpacing = 3 },
    })
    if not added then return nil end
    return c
end

-- the two aura rows, made out of combat once per plate frame; false when this client has no
-- containers (or making one failed), so it isn't tried again
local function BuildAuras(f)
    if f.debuffs ~= nil or InCombatLockdown() then return end
    if not ContainersExist() then
        f.debuffs, f.crowd = false, false
        return
    end
    local d = Container(f, "mine", DEBUFFS, DEBUFF_SIZE, DEBUFF_MAX)
    if d then
        d:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        d:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right,
            AnchorUtil.FlowDirection.Up)
        d:SetPoint("BOTTOMLEFT", f.name, "TOPLEFT", 10, 2)
    end
    local cc = Container(f, "cc", CROWD, CC_SIZE, CC_MAX)
    if cc then
        cc:SetFlowLayoutAnchorPoint("TOPRIGHT")
        cc:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left,
            AnchorUtil.FlowDirection.Down)
        cc:SetPoint("TOPRIGHT", f.mark, "TOPLEFT", -3, (CC_SIZE - MARK_SIZE) / 2)
    end
    f.debuffs, f.crowd = d or false, cc or false
end

local function SetAuraUnit(f, unit)
    for _, c in ipairs({ f.debuffs, f.crowd }) do
        if c then
            c:SetUnit(unit or "none")
            if c.SetEnabled then c:SetEnabled(unit ~= nil) end
        end
    end
end

-- raid mark -----------------------------------------------------------------------------

local function ShowMark(f)
    local m, unit = f.mark, f.unit
    local i = unit and GetRaidTargetIndex(unit)
    if not Readable(i) then
        m:SetSpriteSheetCell(i, 4, 4)
        m:Show()
    elseif i then
        if SetRaidTargetIconTexture then SetRaidTargetIconTexture(m, i)
        else m:SetSpriteSheetCell(i, 4, 4) end
        m:Show()
    else
        m:Hide()
    end
end

-- hooks for Own.lua ---------------------------------------------------------------------

function ns.OwnPartsBuild(f)
    f.cast = BuildCast(f)
    local mark = f:CreateTexture(nil, "OVERLAY")
    mark:SetSize(MARK_SIZE, MARK_SIZE)
    mark:SetPoint("RIGHT", f.level, "LEFT", -2, 0)
    mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    mark:Hide()
    f.mark = mark
    f:SetScript("OnEvent", OnCastEvent)
end

function ns.OwnPartsAttach(f, unit)
    BuildAuras(f)
    f:UnregisterAllEvents()
    for _, e in ipairs(CAST_EVENTS) do f:RegisterUnitEvent(e, unit) end
    f.cast.flashing = nil
    f.cast.serial = (f.cast.serial or 0) + 1
    ShowCast(f)
    ShowMark(f)
    SetAuraUnit(f, unit)
end

function ns.OwnPartsRelease(f)
    f:UnregisterAllEvents()
    f.cast:SetScript("OnUpdate", nil)
    f.cast.flashing = nil
    f.cast:Hide()
    f.mark:Hide()
    SetAuraUnit(f, nil)
end

ns.OwnPartsMark = ShowMark
-- a pooled frame's aura rows ahead of need (Own.lua's pool ticker, out of combat)
ns.OwnPartsPrepare = BuildAuras
