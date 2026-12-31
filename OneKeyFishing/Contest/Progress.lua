-- Contest/Progress: the player's contest (spec 025, research R10, R15, R11): the Speckled Tastyfish in the bags, the
-- fishing time of this contest for the pace, the counter's numbers and texts for the indicator, the compact view and
-- the window; the 40 rule's trigger (Notices.lua shows and pins).
local _, ns = ...
local L = ns.L

local Contest = ns.Contest
local private = Contest.private
local X = ns.GameData.Extravaganza

local SEPARATOR = " \194\183 " -- a middle dot between the counter's parts
local PACE_FISH, PACE_SECONDS = 3, 300 -- the forecast needs this many Tastyfish and this much fishing in the contest
local FREE_SLOTS = 4 -- free bag slots advised

local function ItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID) or 0
    end
    return 0
end
private.ItemCount = ItemCount

-- The fishing time of the contest (research R10): fishing mode's seconds while the contest is on, added up whenever
-- something reads or changes it; a /reload keeps what was added.
local lastMark -- GetTime() since when fishing mode counts, nil while it does not
local markLeft -- the contest's seconds left at lastMark: a mark never counts past the end
local function Accrue(contest)
    contest = contest or Contest.Current()
    if not contest then
        lastMark = nil
        return nil
    end
    local _, char = private.State(contest)
    local now = GetTime()
    if lastMark then
        char.fished = (tonumber(char.fished) or 0) + math.max(0, math.min(now - lastMark, markLeft))
    end
    -- Fishing mode counts during the contest in Stranglethorn only: time fished elsewhere is no pace.
    lastMark = (contest.phase == "on" and ns.Mode.IsActive() and Contest.InZone()) and now or nil
    markLeft = contest.stop - contest.now
    return contest, char
end
private.Accrue = Accrue

ns.On("MODE_CHANGED", function()
    Accrue()
end)

-- data-model "The counter": { count, goal, left, forecast, late, won }, nil without a clock.
function Contest.Counter()
    local contest, char = Accrue()
    if not contest then
        return nil
    end
    local count, goal = ItemCount(X.TASTYFISH), X.GOAL
    local fished = tonumber(char.fished) or 0
    local counter = { count = count, goal = goal, left = math.max(0, contest.stop - contest.now),
        won = char.won == true, late = false }
    if count >= PACE_FISH and fished >= PACE_SECONDS and count < goal then
        counter.forecast = (goal - count) / (count / fished)
        counter.late = contest.now + counter.forecast > contest.stop
    end
    return counter
end

-- The indicator's two lines (research R15): line1, line2, color2 ("green", "red" or nil), color1; after the win
-- "Master Angler" alone. `counter` a Contest.Counter() the caller already has (one pass), else read here.
function Contest.CounterLines(counter)
    counter = counter or Contest.Counter()
    if not counter then
        return nil
    end
    if counter.won then
        return L["Master Angler"], nil, nil, "green"
    end
    local line1 = L["Tastyfish %d/%d"]:format(counter.count, counter.goal)
    local color1 = counter.count >= counter.goal and "green" or nil
    local left = private.HoursMinutes(counter.left)
    if counter.count >= counter.goal then
        return line1, L["Bring them to Riggle"], "green", color1
    elseif counter.forecast then
        return line1, L["~%s to 40"]:format(private.HoursMinutes(counter.forecast)) .. SEPARATOR .. left,
            counter.late and "red" or nil, color1
    end
    return line1, L["%s left"]:format(left), nil, color1
end

-- The compact view's one line: the same parts joined.
function Contest.CounterText(counter)
    local line1, line2 = Contest.CounterLines(counter)
    if line1 and line2 then
        return line1 .. SEPARATOR .. line2
    end
    return line1
end

-- The end of the Master Angler title won in a contest (research R9, R15), nil when none is ahead.
function Contest.TitleUntil()
    local contest = Contest.Current()
    if not contest then
        return nil
    end
    local _, char = private.State(contest)
    local untilEpoch = tonumber(char.titleUntil)
    if untilEpoch and untilEpoch > contest.now and IsTitleKnown and IsTitleKnown(X.TITLE_MASK) then
        return untilEpoch
    end
    return nil
end

-- The rare contest fish in the bags: { { itemID, count, reward } } by item ID (reward: Fishbot 5000's item, or false
-- for the fish he takes for nothing).
function Contest.RareHeld()
    local list = {}
    for itemID, reward in pairs(X.RARE) do
        local count = ItemCount(itemID)
        if count > 0 then
            table.insert(list, { itemID = itemID, count = count, reward = reward })
        end
    end
    table.sort(list, function(a, b) return a.itemID < b.itemID end)
    return list
end

-- The winner yells heard in this contest (on the player's layer).
function Contest.Winners()
    local contest = Contest.Current()
    if not contest then
        return 0
    end
    local _, char = private.State(contest)
    return tonumber(char.winners) or 0
end

-- The lowest Fishing skill of the catalog's Tastyfish spots on map 1434, or nil without data.
local function LowestSkill()
    local lowest
    for _, spot in ipairs(ns.Catalog.Spots(X.TASTYFISH, X.MAP, ns.Catalog.DefaultFilter())) do
        if spot.ranges then
            local skill = spot.ranges.min * ns.CatchDB.RANGE_STEP
            lowest = math.min(lowest or skill, skill)
        end
    end
    return lowest
end

-- A lure on the pole, or an item that puts one on (a lure, a lure hat) in the bags or worn: Luremaster's own check.
local function HasLure()
    if ns.IsFishingPoleEquipped() and not ns.Bags.NeedsLure() then
        return true
    end
    return ns.Luremaster.HasLureItem()
end

-- The lures in the bags, every piece of GameData.Lures (a lure hat is no piece: its row is still ok with one).
local function LureCount()
    local count = 0
    for itemID in pairs(ns.GameData.Lures) do
        count = count + ItemCount(itemID)
    end
    return count
end

-- The preparation's four rows (data-model "The checklist"): { key, ok, text, advice }; advice nil when nothing is to
-- be done.
function Contest.Checklist()
    local rank = ns.Skill.Get()
    local lowest = LowestSkill()
    local skillOk = rank ~= nil and (lowest == nil or rank >= lowest)
    local skillAdvice
    if not skillOk or (rank or 0) < X.SKILL_ADVISED then
        skillAdvice = L["Fishing %d or more keeps the fish from escaping."]:format(X.SKILL_ADVISED)
    end
    local pole = ns.IsFishingPoleEquipped() or ns.Gear.FindBestPole() ~= nil
    local lure = HasLure()
    local free = ns.Bags.FreeSlots()
    return {
        { key = "skill", ok = skillOk, text = rank and L["Fishing skill %d"]:format(rank) or L["No Fishing skill"],
            advice = skillAdvice },
        { key = "pole", ok = pole, text = L["A fishing pole"],
            advice = not pole and L["Buy a fishing pole from a fishing supplier"] or nil },
        { key = "lure", ok = lure, text = L["Lures: %d"]:format(LureCount()),
            advice = not lure and L["Bring lures: they raise the catch"] or nil },
        { key = "bags", ok = free >= FREE_SLOTS, text = L["Free bag slots: %d"]:format(free),
            advice = free < FREE_SLOTS and L["Free at least %d bag slots"]:format(FREE_SLOTS) or nil },
    }
end

-- The counter in a view ("indicator" or "compact"): the main switch, the view's row, the contest on, the player in
-- Stranglethorn Vale.
local ROWS = { indicator = "contestIndicator", compact = "contestCompact" }
function Contest.ShowsCounter(view)
    local settings = ns.db and ns.db.settings
    return settings ~= nil and Contest.IsOn() and settings[ROWS[view]] == true and Contest.Phase() == "on"
        and Contest.InZone()
end

-- The Tastyfish in the bags: CONTEST_CHANGED("progress") when the count changes; the first 40 of a contest goes to
-- Notices.lua (private.Reached). The count at the login is the start, never a crossing.
local lastCount
local function CountChanged()
    local count = ItemCount(X.TASTYFISH)
    local before = lastCount
    lastCount = count
    if before == nil or before == count then
        return
    end
    ns.Fire("CONTEST_CHANGED", "progress")
    if before < X.GOAL and count >= X.GOAL then
        private.Reached()
    end
end

-- The title's end (data-model "The contest state"): the aura's end, read out of combat only (auras are restricted in a
-- fight, ns.AurasRestricted), turned from the game's GetTime clock into the realm's epoch; kept while ahead.
local TITLE_JITTER = 2 -- seconds: a newer read within them is the same end
local function ReadTitle()
    local contest = Contest.Current()
    if not contest or ns.AurasRestricted() or not (IsTitleKnown and IsTitleKnown(X.TITLE_MASK)) then
        return
    end
    local aura = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID and C_UnitAuras.GetPlayerAuraBySpellID(X.AURA)
    if type(aura) ~= "table" or ns.IsSecret(aura) then
        return
    end
    local expires = aura.expirationTime
    if ns.IsSecret(expires) or type(expires) ~= "number" or expires <= 0 then
        return
    end
    local titleUntil = contest.now + math.floor(expires - GetTime())
    if titleUntil > contest.now then
        local _, char = private.State(contest)
        -- Two reads of one aura may differ by a second (the server's whole seconds against GetTime's fractions).
        if math.abs((tonumber(char.titleUntil) or 0) - titleUntil) > TITLE_JITTER then
            char.titleUntil = titleUntil
            ns.Fire("CONTEST_CHANGED", "progress")
        end
    end
end

-- After the turn-in (Notices.lua): the title's aura may come after the quest's and the title's events, so the read is
-- tried again a few times; a read that finds the same end changes nothing.
local TITLE_RETRIES = { 1, 3, 10 }
function private.ReadTitleSoon()
    ReadTitle()
    for _, delay in ipairs(TITLE_RETRIES) do
        C_Timer.After(delay, function() ns.Safe("Contest", ReadTitle) end)
    end
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    lastCount = ItemCount(X.TASTYFISH)
    ReadTitle()
end)
ns.RegisterEvent("BAG_UPDATE_DELAYED", CountChanged)
ns.RegisterEvent("KNOWN_TITLES_UPDATE", ReadTitle)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", ReadTitle)
