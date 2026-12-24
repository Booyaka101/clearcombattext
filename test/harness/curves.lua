-- C_CurveUtil styling tests: secret booleans via AllowedWhenTainted, no tainted ColorCurve evaluation.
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

-- Matches WoW's SecretArguments contracts: ColorCurve:Evaluate/EvaluateUnpacked are
-- AllowedWhenUntainted (reject secrets from tainted addon code), while
-- C_CurveUtil.EvaluateColorFromBoolean is AllowedWhenTainted.
local function installCurveStubs()
    Enum = { LuaCurveType = { Linear = 0, Step = 1 } }
    CreateColor = function(r, g, b, a)
        local c = { r = r, g = g, b = b, a = a == nil and 1 or a }
        function c:GetRGBA() return self.r, self.g, self.b, self.a end
        return c
    end
    C_CurveUtil = {
        curvesCreated = 0,
        boolEvaluations = 0,
        CreateColorCurve = function()
            C_CurveUtil.curvesCreated = C_CurveUtil.curvesCreated + 1
            local curve = { points = {} }
            function curve:SetType(t) self.curveType = t end
            function curve:AddPoint(x, colorObj)
                if type(x) == "table" and x.secret then
                    error("Secret values are only allowed during untainted execution for AddPoint")
                end
                self.points[#self.points + 1] = { x = x, color = colorObj }
            end
            function curve:Evaluate(raw)
                if type(raw) == "table" and raw.secret then
                    error("Secret values are only allowed during untainted execution for Evaluate")
                end
                return self.points[1] and self.points[1].color or nil
            end
            function curve:EvaluateUnpacked(raw)
                if type(raw) == "table" and raw.secret then
                    error("Secret values are only allowed during untainted execution for EvaluateUnpacked")
                end
                local c = self.points[1] and self.points[1].color
                if c then return c:GetRGBA() end
            end
            return curve
        end,
        EvaluateColorFromBoolean = function(flag, onTrue, onFalse)
            C_CurveUtil.boolEvaluations = C_CurveUtil.boolEvaluations + 1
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

-- 2. Secret numeric payloads stay on static TYPES colors and never call ColorCurve:Evaluate.
installCurveStubs()

expire()
fire("DAMAGE", makeSecret(1234, "melee hit"))
local meleeFs = lastShown()
expect(close(meleeFs.color[1], 1.00) and close(meleeFs.color[2], 1.00) and close(meleeFs.color[3], 1.00) and close(meleeFs.color[4], 1.0),
    "secret DAMAGE color wrong")

expire()
fire("SPELL_DAMAGE", makeSecret(25000, "heavy hit"))
local spellFs = lastShown()
expect(close(spellFs.color[1], 1.00) and close(spellFs.color[2], 0.95) and close(spellFs.color[3], 0.55) and close(spellFs.color[4], 1.0),
    "secret SPELL_DAMAGE color wrong")

expire()
fire("PERIODICAURA_DAMAGE", makeSecret(5000, "dot tick"))
local dotFs = lastShown()
expect(close(dotFs.color[1], 0.80) and close(dotFs.color[2], 0.60) and close(dotFs.color[3], 1.00) and close(dotFs.color[4], 0.75),
    "periodic dim secret damage color/alpha wrong")

expire()
fire("HEAL", "Healer", makeSecret(25000, "big heal"))
local healFs = lastShown()
expect(close(healFs.color[1], 0.10) and close(healFs.color[2], 0.95) and close(healFs.color[3], 0.10) and close(healFs.color[4], 1.0),
    "secret heal color wrong")

expire()
fire("HEAL_ABSORB", "Healer", makeSecret(5000, "mid heal"), makeSecret(800, "abs"))
local absHealFs = lastShown()
expect(close(absHealFs.color[1], 0.10) and close(absHealFs.color[2], 0.95) and close(absHealFs.color[3], 0.10) and close(absHealFs.color[4], 1.0),
    "absorbed secret heal color wrong")

expect(C_CurveUtil.curvesCreated == 0, "addon must not allocate or evaluate ColorCurve objects for secret numbers")

-- 3. EvaluateColorFromBoolean (AllowedWhenTainted) styles secret mitigation crit flags.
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
expect(C_CurveUtil.boolEvaluations == 2, "expected EvaluateColorFromBoolean to be called for secret mitigation crit flags")

-- 4. Custom area colors override both static and boolean-curve styling without calling C_CurveUtil.
ADDON.SetOption(nil, "incomingColor", { 0.2, 0.4, 0.8 })
ADDON.SetOption(nil, "customColors", true)
local boolCallsBefore = C_CurveUtil.boolEvaluations
expire()
fire("SPELL_DAMAGE", makeSecret(25000, "custom override"))
local customFs = lastShown()
expect(close(customFs.color[1], 0.2) and close(customFs.color[2], 0.4) and close(customFs.color[3], 0.8),
    "custom area color did not override static damage color")
expire()
fire("BLOCK", makeSecret(1200, "1200"), makeSecret(400, "400"), makeSecret(true, "crit"))
local customMitFs = lastShown()
expect(close(customMitFs.color[1], 0.2) and close(customMitFs.color[2], 0.4) and close(customMitFs.color[3], 0.8),
    "custom area color did not override EvaluateColorFromBoolean styling")
expect(C_CurveUtil.boolEvaluations == boolCallsBefore, "EvaluateColorFromBoolean must not run when customColors is enabled")
ADDON.SetOption(nil, "customColors", false)

-- 5. Malformed or partial C_CurveUtil surfaces fall back gracefully without throwing.
for _, broken in ipairs({
    function() C_CurveUtil = {} end,
    function() C_CurveUtil = { EvaluateColorFromBoolean = true } end,
    function() C_CurveUtil = { EvaluateColorFromBoolean = function() return nil end } end,
    function() installCurveStubs(); CreateColor = nil end,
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
