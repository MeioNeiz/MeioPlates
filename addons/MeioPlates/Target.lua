-- Target frame marker (/meioplates target): on the target frame's health bar, the damage still
-- coming from you (MeioPlates.DamageComing) as red diagonal stripes in a pulsing dashed gold
-- outline, and a pulsing red X on the portrait when it will kill. Off while DoesItDie is
-- loaded: it draws the same there.
--
-- Health may be secret, so nothing here compares it: the marker is a StatusBar whose range is
-- the max health and value the damage, anchored at the health fill's edge and clipped to the
-- bar; the X rides the fill edge of a very long StatusBar (range: health, value: damage) of
-- which only the last icon width shows, so it slides into view only once damage >= health.
local ADDON, ns = ...

local TEX = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\"
local STRIPES = { 1, 0.2, 0.2, 1 }
local OUTLINE = { 1, 0.85, 0.1, 0.85 }
local KILL_ICON = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local ICON = 26
local LONG = 10000

local hb, marker, killWindow, killBar
local enabled

local function TargetHealthBar()
    local tf = TargetFrame
    local main = tf and tf.TargetFrameContent and tf.TargetFrameContent.TargetFrameContentMain
    return (main and main.HealthBarsContainer and main.HealthBarsContainer.HealthBar)
        or (main and main.HealthBar) or _G.TargetFrameHealthBar or (tf and tf.healthbar)
end

local function TargetPortrait()
    local tf = TargetFrame
    return (tf and tf.TargetFrameContainer and tf.TargetFrameContainer.Portrait)
        or _G.TargetFramePortrait or (tf and tf.portrait)
end

local function Pulse(region, low, seconds)
    local g = region:CreateAnimationGroup()
    g:SetLooping("BOUNCE")
    local a = g:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(low)
    a:SetDuration(seconds)
    a:SetSmoothing("IN_OUT")
    return g
end

local function Edge(parent, span, horizontal, p1, p2)
    local e = parent:CreateTexture(nil, "OVERLAY", nil, 7)
    e:SetTexture(TEX .. (horizontal and "DashH" or "DashV"), "REPEAT", "REPEAT")
    if horizontal then e:SetHorizTile(true) e:SetHeight(1) else e:SetVertTile(true) e:SetWidth(1) end
    e:SetVertexColor(unpack(OUTLINE))
    e:SetPoint(p1, span, p1)
    e:SetPoint(p2, span, p2)
end

local function Build(bar)
    local clip = CreateFrame("Frame", nil, bar)
    clip:SetAllPoints(bar)
    clip:SetClipsChildren(true)
    clip:SetFrameLevel(bar:GetFrameLevel() + 2)
    local span = CreateFrame("StatusBar", nil, clip)
    span:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    span:SetStatusBarColor(0, 0, 0, 0)
    span:SetReverseFill(true)
    span:SetMinMaxValues(0, 1)
    span:SetValue(0)
    local fill = span:GetStatusBarTexture()
    -- stripes clipped to the span's fill, whose width the client works out
    local stripeClip = CreateFrame("Frame", nil, span)
    stripeClip:SetPoint("TOPLEFT", fill, "TOPLEFT")
    stripeClip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
    stripeClip:SetClipsChildren(true)
    local stripes = stripeClip:CreateTexture(nil, "ARTWORK")
    stripes:SetTexture(TEX .. "Stripes", "REPEAT", "REPEAT")
    stripes:SetHorizTile(true)
    stripes:SetVertTile(true)
    stripes:SetVertexColor(unpack(STRIPES))
    stripes:SetAllPoints(clip)
    local outline = CreateFrame("Frame", nil, span)
    outline:SetAllPoints(span)
    Edge(outline, fill, true, "TOPLEFT", "TOPRIGHT")
    Edge(outline, fill, true, "BOTTOMLEFT", "BOTTOMRIGHT")
    Edge(outline, fill, false, "TOPLEFT", "BOTTOMLEFT")
    Edge(outline, fill, false, "TOPRIGHT", "BOTTOMRIGHT")
    Pulse(outline, 0.3, 0.9):Play()
    marker = { clip = clip, span = span }

    killWindow = CreateFrame("Frame", nil, TargetFrame or UIParent)
    killWindow:SetSize(ICON, ICON)
    killWindow:SetClipsChildren(true)
    killWindow:SetFrameStrata("HIGH")
    killBar = CreateFrame("StatusBar", nil, killWindow)
    killBar:SetSize(LONG, ICON)
    killBar:SetPoint("RIGHT", killWindow, "RIGHT")
    killBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    killBar:SetStatusBarColor(0, 0, 0, 0)
    local icon = killBar:CreateTexture(nil, "OVERLAY")
    icon:SetSize(ICON, ICON)
    icon:SetTexture(KILL_ICON)
    icon:SetPoint("RIGHT", killBar:GetStatusBarTexture(), "RIGHT")
    Pulse(icon, 0.45, 0.7):Play()
    killBar.icon = icon
end

local function Layout()
    local okW, w = pcall(hb.GetWidth, hb)
    w = okW and type(w) == "number" and w > 1 and w or 120
    marker.span:ClearAllPoints()
    marker.span:SetWidth(w)
    local fill = hb:GetStatusBarTexture()
    marker.span:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    marker.span:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
    local portrait = TargetPortrait()
    killWindow:ClearAllPoints()
    if portrait then
        killWindow:SetPoint("CENTER", portrait, "CENTER")
    else
        killWindow:SetPoint("LEFT", hb, "RIGHT", 4, 0)
    end
end

local function Hide()
    if marker then marker.clip:Hide() end
    if killWindow then killWindow:Hide() end
end

local function Update()
    local coming = enabled and UnitExists("target") and MeioPlates.DamageComing("target")
    if not (coming and coming > 0) then Hide() return end
    local attackable = UnitCanAttack("player", "target")
    if (canaccessvalue == nil or canaccessvalue(attackable)) and not attackable then
        Hide()
        return
    end
    if not hb then
        hb = TargetHealthBar()
        if not hb then return end
        Build(hb)
        hb:HookScript("OnSizeChanged", function() if marker then Layout() end end)
        Layout()
    end
    marker.span:SetMinMaxValues(0, UnitHealthMax("target"))
    marker.span:SetValue(coming)
    marker.clip:Show()
    killBar:SetMinMaxValues(0, UnitHealth("target"))
    killBar:SetValue(coming)
    killWindow:Show()
end

function ns.TargetRefresh()
    local didLoaded = C_AddOns.IsAddOnLoaded("DoesItDie")
    enabled = ns.db and ns.db.enabled and ns.db.target and not didLoaded
    Update()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        f:RegisterEvent("PLAYER_TARGET_CHANGED")
        f:RegisterUnitEvent("UNIT_HEALTH", "target")
        f:RegisterUnitEvent("UNIT_MAXHEALTH", "target")
        ns.TargetRefresh()
        C_Timer.NewTicker(0.2, function() if enabled then Update() end end)
    else
        Update()
    end
end)
