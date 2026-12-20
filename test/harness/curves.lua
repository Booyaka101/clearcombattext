-- Native C++ C_CurveUtil styling tests: zero-branch secret color evaluation and graceful fallback.
local function expect(cond, msg)
    if not cond then error("ASSERT FAILED: " .. msg, 0) end
end

local function close(a, b)
    return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.001
end

local main, updater
for _, frame in ipairs(FRAMES) do
    if frame.events and frame.events.PLAYER_LOGIN then main = frame end
    if frame.scripts and frame.scripts.OnUpdate then updater = frame end
end
expect(main and updater, "addon frames missing")
main.scripts.OnEvent(main, "PLAYER_LOGIN")

local function expire()
    CLOCK = CLOCK + 4
    updater.scripts.OnUpdate(updater, 4)
end

local function fire(mtype, data, a2, a3)
    EVENTS[#EVENTS + 1] = { data = data, a2 = a2, a3 = a3 }
    main.hooks.OnEvent(main, "COMBAT_TEXT_UPDATE", mtype)
end

local function lastShown()
    for i = #FONTSTRINGS, 1, -1 do
        if FONTSTRINGS[i]:IsShown() then return FONTSTRINGS[i] end
    end
    error("no shown font string")
end

-- Strict secret sentinel: any Lua arithmetic, comparison, or length throws immediately.
local function makeSecret(hiddenValue, label)
    return setmetatable({ secret = true, _hidden = hiddenValue }, {
        __len = function() error("secret length accessed in Lua") end,
        __add = function() error("secret arithmetic in Lua") end,
        __sub = function() error("secret arithmetic in Lua") end,
        __mul = function() error("secret arithmetic in Lua") end,
        __div = function() error("secret arithmetic in Lua") end,
        __lt  = function() error("secret comparison in Lua") end,
        __le  = function() error("secret comparison in Lua") end,
        __tostring = function() return label or "secret display" end,
    })
end

-- Helper to install a realistic WoW Midnight C_CurveUtil + CreateColor stub.
local function installCurveStubs(mode)
    Enum = { LuaCurveType = { Linear = 0, Step = 1 } }
    CreateColor = function(r, g, b, a)
        local c = { r = r, g = g, b = b, a = a == nil and 1 or a }
        function c:GetRGBA() return self.r, self.g, self.b, self.a end
        return c
    end
    local function evalCurve(points, raw)
        local x = type(raw) == "table" and raw._hidden or raw
        if type(x) ~= "number" or #points == 0 then return nil end
        if x <= points[1].x then return points[1].color end
        for i = 2, #points do
            if x <= points[i].x then
                local p0, p1 = points[i - 1], points[i]
                local t = (x - p0.x) / (p1.x - p0.x)
                local r0, g0, b0, a0 = p0.color:GetRGBA()
                local r1, g1, b1, a1 = p1.color:GetRGBA()
                return CreateColor(
                    r0 + (r1 - r0) * t,
                    g0 + (g1 - g0) * t,
                    b0 + (b1 - b0) * t,
                    a0 + (a1 - a0) * t
                )
            end
        end
        return points[#points].color
    end
    C_CurveUtil = {
        created = 0,
        CreateColorCurve = function()
            C_CurveUtil.created = C_CurveUtil.created + 1
            local curve = { points = {}, curveType = nil }
            function curve:SetType(t) self.curveType = t end
            function curve:AddPoint(x, colorObj)
                self.points[#self.points + 1] = { x = x, color = colorObj }
            end
            if mode == "unpacked" then
                function curve:EvaluateUnpacked(raw)
                    local c = evalCurve(self.points, raw)
                    if not c then return nil end
                    return c:GetRGBA()
                end
            else
                function curve:Evaluate(raw)
                    return evalCurve(self.points, raw)
                end
            end
            return curve
        end,
        EvaluateColorFromBoolean = function(flag, onTrue, onFalse)
            local v = flag
            if type(flag) == "table" then v = flag._hidden end
            if v then return onTrue end
            return onFalse
        end,
    }
end

-- No pcall allowed on the combat hot path.
local originalPcall = pcall
pcall = function() error("protected call on combat hot path") end

-- 1. Graceful fallback when C_CurveUtil is absent (older builds): static TYPES colors apply.
C_CurveUtil = nil
CreateColor = nil
expire()
fire("SPELL_DAMAGE", makeSecret(25000, "secret dmg"))
local fallbackFs = lastShown()
expect(close(fallbackFs.color[1], 1.00) and close(fallbackFs.color[2], 0.95) and close(fallbackFs.color[3], 0.55),
    "fallback damage color wrong when C_CurveUtil absent")
expire()
fire("BLOCK", makeSecret(500, "500"), makeSecret(200, "200"), makeSecret(true, "crit"))
local fallbackMit = lastShown()
expect(close(fallbackMit.color[1], 0.60) and close(fallbackMit.color[2], 0.60) and close(fallbackMit.color[3], 0.90),
    "fallback mitigation color wrong when C_CurveUtil absent")

-- 2. Dynamic availability: installing C_CurveUtil after load immediately activates curves.
installCurveStubs("object")

-- Incoming secret damage scales smoothly from warm low hit to urgent orange-red heavy hit.
expire()
fire("SPELL_DAMAGE", makeSecret(0, "small hit"))
local lowFs = lastShown()
expect(close(lowFs.color[1], 1.00) and close(lowFs.color[2], 0.95) and close(lowFs.color[3], 0.70) and close(lowFs.color[4], 1.0),
    "low secret damage curve color wrong")

expire()
fire("SPELL_DAMAGE", makeSecret(25000, "heavy hit"))
local heavyFs = lastShown()
expect(close(heavyFs.color[1], 1.00) and close(heavyFs.color[2], 0.35) and close(heavyFs.color[3], 0.15) and close(heavyFs.color[4], 1.0),
    "heavy secret damage curve color wrong")

-- Periodic secret damage preserves dim alpha (0.75) on its cached curve.
expire()
fire("PERIODICAURA_DAMAGE", makeSecret(5000, "dot tick"))
local dotFs = lastShown()
expect(close(dotFs.color[1], 1.00) and close(dotFs.color[2], 0.78) and close(dotFs.color[3], 0.25) and close(dotFs.color[4], 0.75),
    "periodic dim secret damage curve color/alpha wrong")

-- Secret heals and absorbed heals use the gains curve.
expire()
fire("HEAL", "Healer", makeSecret(25000, "big heal"))
local healFs = lastShown()
expect(close(healFs.color[1], 0.15) and close(healFs.color[2], 1.00) and close(healFs.color[3], 0.72) and close(healFs.color[4], 1.0),
    "heavy secret heal curve color wrong")

expire()
fire("HEAL_ABSORB", "Healer", makeSecret(5000, "mid heal"), makeSecret(800, "abs"))
local absHealFs = lastShown()
expect(close(absHealFs.color[1], 0.10) and close(absHealFs.color[2], 0.98) and close(absHealFs.color[3], 0.35),
    "absorbed secret heal curve color wrong")

-- Curve caching: repeated calls reuse cached curve objects instead of recreating per event.
local createdBefore = C_CurveUtil.created
for i = 1, 5 do
    expire()
    fire("SPELL_DAMAGE", makeSecret(1000 * i, "cached hit"))
end
expect(C_CurveUtil.created == createdBefore, "curve object was recreated instead of cached")

-- 3. EvaluateColorFromBoolean styles secret mitigation crit flags with zero Lua branching.
expire()
fire("BLOCK", makeSecret(1200, "1200"), makeSecret(400, "400"), makeSecret(true, "crit"))
local critMitFs = lastShown()
expect(close(critMitFs.color[1], 1.00) and close(critMitFs.color[2], 0.82) and close(critMitFs.color[3], 0.00) and close(critMitFs.color[4], 1.0),
    "secret crit mitigation did not receive DAMAGE_CRIT color via EvaluateColorFromBoolean")

expire()
fire("BLOCK", makeSecret(1200, "1200"), makeSecret(400, "400"), makeSecret(false, "normal"))
local normMitFs = lastShown()
expect(close(normMitFs.color[1], 0.60) and close(normMitFs.color[2], 0.60) and close(normMitFs.color[3], 0.90) and close(normMitFs.color[4], 0.75),
    "secret non-crit mitigation did not receive base dim color via EvaluateColorFromBoolean")

-- 4. EvaluateUnpacked-only curve objects also work cleanly.
installCurveStubs("unpacked")
expire()
fire("SPELL_DAMAGE", makeSecret(25000, "unpacked heavy"))
local unpackedFs = lastShown()
expect(close(unpackedFs.color[1], 1.00) and close(unpackedFs.color[2], 0.35) and close(unpackedFs.color[3], 0.15),
    "EvaluateUnpacked curve color wrong")

-- 5. Custom area colors override curve styling when enabled.
ADDON.SetOption(nil, "incomingColor", { 0.2, 0.4, 0.8 })
ADDON.SetOption(nil, "customColors", true)
expire()
fire("SPELL_DAMAGE", makeSecret(25000, "custom override"))
local customFs = lastShown()
expect(close(customFs.color[1], 0.2) and close(customFs.color[2], 0.4) and close(customFs.color[3], 0.8),
    "custom area color did not override curve styling")
ADDON.SetOption(nil, "customColors", false)

-- 6. Malformed or partial C_CurveUtil surfaces fall back gracefully without throwing.
for _, broken in ipairs({
    function() C_CurveUtil = {} end,
    function() C_CurveUtil = { CreateColorCurve = true, EvaluateColorFromBoolean = true } end,
    function() C_CurveUtil = { CreateColorCurve = function() return {} end, EvaluateColorFromBoolean = function() return nil end } end,
    function() installCurveStubs("object"); CreateColor = nil end,
    function() C_CurveUtil = nil; CreateColor = nil end,
}) do
    broken()
    expire()
    fire("SPELL_DAMAGE", makeSecret(25000, "degraded dmg"))
    local fs = lastShown()
    expect(close(fs.color[1], 1.00) and close(fs.color[2], 0.95) and close(fs.color[3], 0.55),
        "degraded C_CurveUtil did not fall back to static damage color")
    expire()
    fire("ABSORB", makeSecret(100, "100"), makeSecret(50, "50"), makeSecret(true, "crit"))
    local mfs = lastShown()
    expect(close(mfs.color[1], 0.55) and close(mfs.color[2], 0.75) and close(mfs.color[3], 1.00),
        "degraded C_CurveUtil did not fall back to static mitigation color")
end

pcall = originalPcall
io.write("CURVE STYLING PASSED\n")
