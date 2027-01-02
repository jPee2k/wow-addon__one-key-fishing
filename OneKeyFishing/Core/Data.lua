-- Data: shared helpers. The game data itself is in GameData/ (ns.GameData, docs/architecture/game-data.md); the
-- client can run in any language, so everything is matched by ID, never by name.
local _, ns = ...

local FISHING_SPELLS = ns.GameData.FishingSpells -- lowest rank first

-- True when the game gives the value as a secret: it cannot be compared, split or printed by addon code. In an
-- instance the soft target's GUID is one (seen 2026-11-11, spec 012). False when the game has no issecretvalue.
function ns.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
end

-- Auras are restricted in a fight: the call returns nothing for an aura that is up (seen 2026-11-19). The player's
-- combat flag counts too: it is set before the lockdown (PLAYER_REGEN_DISABLED runs first), and an aura event of the
-- fight's first moment must not read an empty answer as "no buff". Fishing/Camp.lua and Contest/Progress.lua.
function ns.AurasRestricted()
    if InCombatLockdown() or (UnitAffectingCombat ~= nil and UnitAffectingCombat("player")) then
        return true
    end
    return C_Secrets ~= nil and C_Secrets.ShouldAurasBeSecret ~= nil and C_Secrets.ShouldAurasBeSecret() == true
end

-- The object ID (entry) of a game object GUID, or nil for any other GUID and for a secret one. Forever scrambles the
-- spawn part of GUIDs, so the object ID is the part to compare.
function ns.GameObjectID(guid)
    if not guid or ns.IsSecret(guid) then
        return nil
    end
    local unitType, _, _, _, _, objectID = strsplit("-", guid)
    return unitType == "GameObject" and objectID or nil
end

-- The NPC ID of a creature GUID (a string), or nil for any other GUID and for a secret one.
function ns.CreatureID(guid)
    if type(guid) ~= "string" or ns.IsSecret(guid) then
        return nil
    end
    local unitType, _, _, _, _, npcID = strsplit("-", guid)
    return unitType == "Creature" and npcID or nil
end

-- Base32 in lower case without padding: anonymous contribution IDs, node tags, session IDs and hashes of the
-- catch exchange (CatchDB.lua, Comm.lua, Share.lua).
ns.BASE32 = "abcdefghijklmnopqrstuvwxyz234567"

-- value (a whole number >= 0) in `width` base32 characters, the most significant first.
function ns.Base32(value, width)
    local chars = {}
    for i = width, 1, -1 do
        local digit = value % 32
        chars[i] = ns.BASE32:sub(digit + 1, digit + 1)
        value = math.floor(value / 32)
    end
    return table.concat(chars)
end

-- `length` random base32 characters; `random` (default math.random) for deterministic tests.
function ns.RandomBase32(length, random)
    random = random or math.random
    local chars = {}
    for i = 1, length do
        local index = random(32)
        chars[i] = ns.BASE32:sub(index, index)
    end
    return table.concat(chars)
end

-- The first `count` base32 characters of a hex string, 5 hex digits (20 bits) to 4 characters, most significant
-- first: what the harvest (tools/harvest.mjs) computes the same way.
function ns.HexToBase32(hex, count)
    local chars = {}
    for group = 0, math.ceil(count / 4) - 1 do
        table.insert(chars, ns.Base32(tonumber(hex:sub(group * 5 + 1, group * 5 + 5), 16), 4))
    end
    return table.concat(chars):sub(1, count)
end

-- SHA-256 (FIPS 180-4) of a byte string, as 64 lowercase hex digits, for the version chains of the catch exchange
-- (specs/004-public-channel-sync/research.md R9). Built on the game's bit library; every intermediate value is
-- taken modulo 2^32, so the digest is the same whether the library returns signed or unsigned numbers.
local SHA_K = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}
local WORD = 4294967296

-- A 32-bit word as 8 hex digits, in two halves: string.format("%x") of a number above 2^31 is not safe in Lua 5.1.
local function Hex32(word)
    return ("%04x%04x"):format(math.floor(word / 65536), word % 65536)
end

-- The game's bit library, read once (without it the first digest fails, as an index of a missing table would).
local band, bor, bxor, bnot, rshift, lshift
if bit then
    band, bor, bxor, bnot, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.bnot, bit.rshift, bit.lshift
end

local function RotR(x, n)
    return bor(rshift(x, n), lshift(x, 32 - n)) % WORD
end

local digestH, digestW = {}, {} -- reused by every digest: one is computed in one go, never nested

-- The eight 32-bit words of the digest, in a table the next call reuses.
local function Digest(message)
    local bits = #message * 8
    message = message .. "\128" .. ("\0"):rep((55 - #message) % 64)
        .. ("\0"):rep(3) .. string.char(math.floor(bits / WORD) % 256)
        .. string.char(math.floor(bits / 16777216) % 256, math.floor(bits / 65536) % 256,
            math.floor(bits / 256) % 256, bits % 256)
    local h, w = digestH, digestW
    h[1], h[2], h[3], h[4] = 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    h[5], h[6], h[7], h[8] = 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    for chunk = 1, #message, 64 do
        for i = 0, 15 do
            local b1, b2, b3, b4 = message:byte(chunk + i * 4, chunk + i * 4 + 3)
            w[i] = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
        end
        for i = 16, 63 do
            local x, y = w[i - 15], w[i - 2]
            local s0 = bxor(bxor(RotR(x, 7), RotR(x, 18)), rshift(x, 3)) % WORD
            local s1 = bxor(bxor(RotR(y, 17), RotR(y, 19)), rshift(y, 10)) % WORD
            w[i] = (w[i - 16] + s0 + w[i - 7] + s1) % WORD
        end
        local a, b, c, d, e, f, g, k = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
        for i = 0, 63 do
            local s1 = bxor(bxor(RotR(e, 6), RotR(e, 11)), RotR(e, 25)) % WORD
            local ch = bxor(band(e, f), band(bnot(e), g)) % WORD
            local t1 = (k + s1 + ch + SHA_K[i + 1] + w[i]) % WORD
            local s0 = bxor(bxor(RotR(a, 2), RotR(a, 13)), RotR(a, 22)) % WORD
            local maj = bxor(bxor(band(a, b), band(a, c)), band(b, c)) % WORD
            k, g, f, e, d, c, b, a = g, f, e, (d + t1) % WORD, c, b, a, (t1 + s0 + maj) % WORD
        end
        h[1], h[2], h[3], h[4] = (h[1] + a) % WORD, (h[2] + b) % WORD, (h[3] + c) % WORD, (h[4] + d) % WORD
        h[5], h[6], h[7], h[8] = (h[5] + e) % WORD, (h[6] + f) % WORD, (h[7] + g) % WORD, (h[8] + k) % WORD
    end
    return h
end

function ns.SHA256(message)
    local h = Digest(message)
    local out = {}
    for i = 1, 8 do
        out[i] = Hex32(h[i])
    end
    return table.concat(out)
end

local BASE32_DIGITS = {} -- 0-31 -> its character
for i = 1, 32 do
    BASE32_DIGITS[i - 1] = ns.BASE32:sub(i, i)
end

-- 20 bits as 4 base32 characters, the most significant first (ns.Base32(value, 4) without its table).
local function Base32Of20(value)
    return BASE32_DIGITS[math.floor(value / 32768) % 32] .. BASE32_DIGITS[math.floor(value / 1024) % 32]
        .. BASE32_DIGITS[math.floor(value / 32) % 32] .. BASE32_DIGITS[value % 32]
end

-- One link down a version chain: the first 80 bits of SHA256(link) as 16 base32 characters (data-model.md of
-- specs/004-public-channel-sync, "The version chain"), read from the digest's words in the four 20-bit groups
-- HexToBase32(SHA256(link), 16) takes; no hex on the way, since a chain walk runs this thousands of times. The
-- harvest computes the same with node:crypto.
-- The game has the bit library and SHA256("abc") is the known digest (V26, seen in game); a step takes about 0.3 ms, so
-- callers spread the steps over frames (jobs of ns.Work).
function ns.ProofStep(link)
    local h = Digest(link)
    local h1, h2, h3 = h[1], h[2], h[3]
    return Base32Of20(math.floor(h1 / 4096)) .. Base32Of20((h1 % 4096) * 256 + math.floor(h2 / 16777216))
        .. Base32Of20(math.floor(h2 / 16) % 1048576) .. Base32Of20((h2 % 16) * 65536 + math.floor(h3 / 65536))
end

-- A rolling sum over the last `minutes` minutes, kept per minute in `counts` (minute -> sum): adds `weight` at
-- `now` (seconds; a weight of 0 only reads), drops the minutes outside the window and returns the sum. The traffic
-- budget (Comm.lua) and the per-sender limits (Share.lua) count with it, so their window ends at the same edge.
function ns.CountRecent(counts, now, weight, minutes)
    local minute, total = math.floor(now / 60), 0
    if weight ~= 0 then
        counts[minute] = (counts[minute] or 0) + weight
    end
    for at, count in pairs(counts) do
        if at > minute - minutes then
            total = total + count
        else
            counts[at] = nil
        end
    end
    return total
end

-- Text folded to lower case for comparing localized names (specs/005-catch-catalog, research R7). string.lower
-- handles ASCII letters only (Principle II), so the capitals of the other scripts with letter case among the client
-- languages are lowered by their UTF-8 bytes: Latin-1 Supplement U+00C0-U+00DE (C3 80-9E) except the multiplication
-- sign U+00D7 (C3 97), and Cyrillic U+0400-U+042F (D0 80-AF). Byte patterns, so Lua 5.1 and 5.3 agree.
local function FoldLatin(second)
    if second == "\151" then
        return nil -- the multiplication sign has no small form
    end
    return "\195" .. string.char(second:byte() + 32)
end

local function FoldCyrillic(second)
    local byte = second:byte()
    if byte >= 144 and byte <= 159 then -- U+0410-U+041F -> U+0430-U+043F
        return "\208" .. string.char(byte + 32)
    elseif byte >= 160 then -- U+0420-U+042F -> U+0440-U+044F
        return "\209" .. string.char(byte - 32)
    end
    return "\209" .. string.char(byte + 16) -- U+0400-U+040F -> U+0450-U+045F
end

function ns.FoldCase(text)
    return (text:lower():gsub("\195([\128-\158])", FoldLatin):gsub("\208([\128-\175])", FoldCyrillic))
end

-- The key a name is searched by: the game's own folding of case and accents when the client has it (a typed "e"
-- then finds an "e" with an accent), then ns.FoldCase.
function ns.SearchKey(text)
    -- V36 (case seen; accents accepted): CaseAccentInsensitiveParse folds case and accents of the client's language
    local parse = CaseAccentInsensitiveParse
    local parsed = type(parse) == "function" and parse(text)
    return ns.FoldCase(type(parsed) == "string" and parsed or text)
end

-- True when name a sorts before name b: the game's own alphabetical order when the client has it, else the byte
-- order of the search keys.
function ns.CompareText(a, b)
    local compare = strcmputf8i
    if type(compare) == "function" then
        return compare(a, b) < 0
    end
    return ns.SearchKey(a) < ns.SearchKey(b)
end

-- The map and its parents, nearest first: for id, info in ns.MapAndParents(mapID). At most 8; info is nil for a map
-- the game gives no info about, which ends the walk after it (its own ID still counts). The one parent walk of the
-- addon: the best places' levels, factions and continents (Catalog/BestPlaces.lua), the Extravaganza's zone (spec 025).
function ns.MapAndParents(mapID)
    local current, steps = mapID, 0
    return function()
        steps = steps + 1
        if steps > 8 or not current or current == 0 then
            return nil
        end
        local id, info = current, C_Map.GetMapInfo(current)
        current = info and info.parentMapID
        return id, info
    end
end

-- An item's link (or name, or "item:<id>" until the client knows it, a hidden item) and icon: the UI's rows and the
-- Extravaganza's notices (spec 025).
function ns.ItemDisplay(itemID)
    local name, link, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
    name = name or (C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID))
    return link or name or ("item:" .. itemID), icon or C_Item.GetItemIconByID(itemID)
end

-- The number of keys of a table.
function ns.CountKeys(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

-- The player's own name as the game gives it: "First Last" on Forever (V11, seen in game). UnitName returns the
-- first and the last name as two values, so it is not used for the name.
function ns.PlayerName()
    return GetUnitName("player", true)
end

-- A name without the suffix of the player's own realm. The game names a player of the own realm without a realm
-- and adds one only to a player of another realm; the own-realm suffix comes only from addresses an older build
-- made. A space is part of the name, never a realm separator.
local function WithoutOwnRealm(name)
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if type(realm) == "string" and realm ~= "" then
        local suffix = "-" .. realm
        if #name > #suffix and name:sub(-#suffix) == suffix then
            return name:sub(1, -#suffix - 1)
        end
    end
    return name
end

-- True when two character names are the same character, with or without the own realm suffix: a player of the
-- same name on another realm is somebody else.
function ns.SameCharacter(a, b)
    return a == b or WithoutOwnRealm(a) == WithoutOwnRealm(b)
end

-- targeted, known: whether the interact key would hit the bobber (not some other object nearby), and whether that
-- can be told. The bobber has no nameplate and UnitExists is false for it, but its GUID is readable in the open
-- world; in an instance it is a secret value, so the answer is unknown there (false, false; spec 012).
function ns.IsBobberTargeted()
    local guid = UnitGUID("softinteract")
    if ns.IsSecret(guid) then
        return false, false
    end
    return ns.GameObjectID(guid) == ns.GameData.Bobber.objectID, true
end

local fishingSpellLookup = {}
for _, spell in ipairs(FISHING_SPELLS) do
    fishingSpellLookup[spell.spellID] = true
end

function ns.IsFishingSpell(spellID)
    return fishingSpellLookup[spellID] == true
end

-- True while the player is dead or a ghost, when the game refuses an equip (spec 033). A hunter's Feign Death is not
-- death: no revival event ends it, so a restore held for one would wait for nothing.
-- UnitIsFeignDeath("player") is true while the player feigns death (V92, accepted 2026-12-01).
function ns.IsPlayerDead()
    if UnitIsFeignDeath and UnitIsFeignDeath("player") then
        return false
    end
    return UnitIsDeadOrGhost("player") == true
end

local function IsSpellKnown(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID)
    end
    return IsPlayerSpell(spellID)
end

-- Highest known Fishing rank, or nil if Fishing is not learned.
function ns.GetFishingSpellID()
    for i = #FISHING_SPELLS, 1, -1 do
        local id = FISHING_SPELLS[i].spellID
        if IsSpellKnown(id) then
            return id
        end
    end
end

-- Calls fn(info, bag, slot) for every item in the regular bags. Stops when fn returns true
-- and returns that bag, slot.
function ns.ForEachBagItem(fn)
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and fn(info, bag, slot) then
                return bag, slot
            end
        end
    end
end

-- The same for the items whose ID passes test(itemID): the others cost no info table.
function ns.ForEachBagItemByID(test, fn)
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            local info = itemID and test(itemID) and C_Container.GetContainerItemInfo(bag, slot)
            if info and fn(info, bag, slot) then
                return bag, slot
            end
        end
    end
end

-- A share (0..1) as a percent (specs/020-camp-buffs research R9): a whole number from 9.95% up ("37%"), one decimal
-- from 0.995% ("3.4%"), two decimals from 0.005% ("0.47%"), "<0.01%" below that, "0%" only for nothing. The bounds
-- are the rounding edges, so "10.0%" and "1.00%" never appear. The decimal sign is a point in every language.
function ns.Percent(value)
    local p = value * 100
    if p >= 9.95 then
        return ("%d%%"):format(math.floor(p + 0.5))
    elseif p >= 0.995 then
        return ("%.1f%%"):format(p)
    elseif p >= 0.005 then
        return ("%.2f%%"):format(p)
    elseif p > 0 then
        return "<0.01%"
    end
    return "0%"
end

-- A count with one decimal, written whole when the rounded value is whole ("1", "1.5"), with the game client's decimal
-- separator (ns.FormatDecimal): the pieces per catch (specs/020-camp-buffs).
function ns.FormatCount(value)
    local tenths = math.floor(value * 10 + 0.5)
    if tenths % 10 == 0 then
        return ("%d"):format(math.floor(tenths / 10))
    end
    return ns.FormatDecimal(tenths / 10, 1)
end

-- The text wrapped in the colour's code ("|cffrrggbb...|r"). A coloured tooltip line carries its colour this way as
-- well as in the arguments: the game, or another addon, may reset the line colours of the shared tooltip and turn
-- every line white, while codes inside the text survive (seen 2026-11-08, spec 012 R5; again 2026-11-20 in the
-- catalog's item tooltips, spec 020 decision 34). The code wraps the translated text; it is never part of an L[...]
-- string.
function ns.ColoredText(text, r, g, b)
    return ("|cff%02x%02x%02x%s|r"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
        math.floor(b * 255 + 0.5), text)
end

-- The item ID of an item link (or any text holding one), or nil.
function ns.ItemIDFromLink(text)
    return type(text) == "string" and tonumber(text:match("|Hitem:(%d+)")) or nil
end

-- The kind of an item (specs 014 and 023): the list by ID (every item of the bundled seed and every fished container,
-- a test makes sure), then the client's class numbers, else "other" (also for an item the client does not know yet).
-- Not cached: an item the game learns during the session gets its class kind at the next call. Never by name or
-- quality (Principle II). In layer 0 so the game layer sorts a catch by it (spec 028, research P7); Catalog.ItemKind
-- answers the same.
function ns.ItemKind(itemID)
    local kinds = ns.GameData.ItemKinds
    local listed = kinds.byItem[itemID]
    if listed then
        return listed
    end
    local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
    if classID then
        return kinds.byClass[classID .. ":" .. tostring(subClassID)] or kinds.byClass[tostring(classID)] or "other"
    end
    return "other"
end

-- The problem report's text rules (specs/041-author-reports research R4): a context or a message of the error log,
-- and its stack lines, as the own record may carry them. Nothing of the player, of chat or of another addon: bytes
-- outside printable ASCII, paths outside the addon's own folder and quoted values are masked. Pure functions, used
-- by the build (CatchDB/Report.lua), on every receive (Exchange/Share.lua) and mirrored by the harvest.
local MAX_IDENTIFIER_BYTES = 40 -- a quoted name longer than this is a value, not an identifier
local MAX_TEXT_INPUT = 4096 -- the work per text is bounded; the result is far shorter
local MAX_STACK_LINE_BYTES = 80

-- A file path as the report keeps it: inside the addon's own folder (the folder name equal, not a prefix) its path
-- there with "/"; the kept form itself (a relative "<Folder>/<path>.lua", which only the addon's paths become) stays;
-- anything else gives nil.
-- The game names the addon's files as Interface/AddOns/OneKeyFishing/<path>.lua (V131, accepted: specs/041).
local function ReportPath(path)
    path = path:gsub("\\", "/")
    if not path:find("%.lua$") or path:find("..", 1, true) then -- ".." could climb into another folder
        return nil
    end
    local folder, rest = path:match("AddOns/([^/]+)/(.+)$")
    if folder then
        return folder == ns.name and rest:find("^[%w_%-/%.]+$") and rest or nil
    end
    if path:find("^Interface/") or not path:find("^[%w_%-]+/[%w_%-/%.]+$") then
        return nil
    end
    return path
end

-- Quotes ('...', "...", and the game's `...') around anything but an identifier are masked, the quotes kept. One
-- scan from the left, so a masked text never pairs with a later quote (the cleaning stays idempotent), in linear time:
-- an opening quote that nothing closes masks the rest of the text. An apostrophe of a contraction ("can't", "you're":
-- a letter before it, one or two letters after it) is no quote.
local CLOSING = { ["'"] = "'", ['"'] = '"', ["`"] = "'" }
local function IsApostrophe(text, at)
    if text:sub(at, at) ~= "'" or not text:sub(at - 1, at - 1):find("%a") then
        return false
    end
    local suffix = text:match("^%a+", at + 1)
    return suffix ~= nil and #suffix <= 2
end

-- The first position from `from` on where `pattern` finds a quote (apostrophes skipped), or nil.
local function FindQuote(text, pattern, from)
    local at = text:find(pattern, from)
    while at and IsApostrophe(text, at) do
        at = text:find(pattern, at + 1)
    end
    return at
end

local function MaskQuotes(text)
    -- A pair is kept only when it holds an identifier and touches no word ([%w_]) on either side. Anything else (a
    -- value, a pair a stray quote shifted: a possessive, the empty pair of Lua's "near ''...") masks everything
    -- through the last quote of the text, so no quote is left to pair a value with; an unclosed quote masks the rest.
    local last = text:match("^.*()['\"`]") -- anchored: one try, linear
    local out, from = {}, 1
    while true do
        local open = FindQuote(text, "['\"`]", from)
        if not open then
            break
        end
        local quote = text:sub(open, open)
        local close = FindQuote(text, CLOSING[quote], open + 1)
        table.insert(out, text:sub(from, open - 1))
        if not close then
            table.insert(out, quote .. "?")
            return table.concat(out)
        end
        local content = text:sub(open + 1, close - 1)
        if #content <= MAX_IDENTIFIER_BYTES and content:find("^[%a_][%w_%.:]*$")
            and not text:sub(open - 1, open - 1):find("[%w_]") and not text:sub(close + 1, close + 1):find("[%w_]") then
            table.insert(out, text:sub(open, close))
            from = close + 1
        else
            table.insert(out, quote .. "?" .. CLOSING[quote])
            from = last + 1
        end
    end
    table.insert(out, text:sub(from))
    return table.concat(out)
end

-- Every pass below is linear in the text (plain finds, maximal runs, no backtracking over a long run): a received
-- report is cleaned again, and a peer's texts must not cost the receiver more than their length.
local PATH_CHAR = "[%w_%-%./\\]"
local PATH_END = "[^:'\"<>%]]*" -- where a path ends: ":", a quote, "<", ">", "]"
local CHUNK_OPEN, CHUNK_CLOSE = '[string "', '"]'

-- A chunk name of a file stands for its path; any other chunk (a /run line, quotes and all) is masked whole.
local function ChunkNames(text)
    local out, from = {}, 1
    while true do
        local open = text:find(CHUNK_OPEN, from, true)
        local close = open and text:find(CHUNK_CLOSE, open + #CHUNK_OPEN, true)
        if not close then
            break -- no later chunk name is closed either
        end
        local inner = text:sub(open + #CHUNK_OPEN, close - 1):gsub("^@", "")
        table.insert(out, text:sub(from, open - 1))
        table.insert(out, inner:find('^[^"]*%.lua$') and inner or "?")
        from = close + #CHUNK_CLOSE
    end
    table.insert(out, text:sub(from))
    return table.concat(out)
end

-- Every path through an addon folder (any file, a folder name with spaces too) up to where a path ends: another
-- folder's masked whole (with the path before it); the own folder's kept, its rest searched again.
local function MaskAddOns(text)
    local out, from = {}, 1
    while true do
        local at = text:find("AddOns[/\\]", from)
        if not at then
            break
        end
        local head = at
        while head > from and text:sub(head - 1, head - 1):find(PATH_CHAR) do
            head = head - 1
        end
        local folder = text:match("^[^/\\:'\"<>%]]*[/\\]", at + 7)
        table.insert(out, text:sub(from, head - 1))
        if folder and folder:sub(1, -2) == ns.name then
            table.insert(out, text:sub(head, at + 6) .. folder)
            from = at + 7 + #folder
        else
            table.insert(out, "?")
            from = at + 7 + #text:match("^" .. PATH_END, at + 7)
        end
    end
    table.insert(out, text:sub(from))
    return table.concat(out)
end

-- A run of path characters holding ".lua": the run up to its last ".lua" is a path (kept as ReportPath keeps it, else
-- "?"), the rest of the run stays.
local function LuaPath(run)
    local last, at = nil, run:find(".lua", 1, true)
    while at do
        last, at = at, run:find(".lua", at + 1, true)
    end
    if not last then
        return nil
    end
    return (ReportPath(run:sub(1, last + 3)) or "?") .. run:sub(last + 4)
end

local function Clean(text)
    text = ChunkNames((text:gsub("[^\32-\126]", "?")))
    text = text:gsub("\\\\" .. PATH_END, "?") -- a network path (\\server\...): the player's folders
    text = text:gsub("%a:[/\\]" .. PATH_END, "?") -- a drive path: the player's folders
    text = MaskAddOns(text):gsub(PATH_CHAR .. "+", LuaPath)
    return (MaskQuotes(text):gsub(" +", " "))
end

-- The text cleaned and cut to maxBytes, or nil for a value that is not a string. Idempotent: the cut text is cleaned
-- once more (a cut inside a quote or a path is masked like the rest) and cut again.
function ns.ReportText(text, maxBytes)
    if type(text) ~= "string" then
        return nil
    end
    return Clean(Clean(text:sub(1, MAX_TEXT_INPUT)):sub(1, maxBytes)):sub(1, maxBytes)
end

-- The "<path>.lua:<n>" of a stack line of the addon's own folder whose path stands at the line's start (after spaces
-- and an optional chunk name, '[string "@<path>"]' or the modern client's '[<path>]'), else nil: Blizzard's, another
-- addon's, a [C] line and a blocked action's state line ("in combat: ..., addon line: <path>") give nil.
function ns.ReportStackLine(line)
    if type(line) ~= "string" then
        return nil
    end
    local path, number = line:match('^%s*%[string "@?([^"]*)"%]:(%d+)')
    if not path then
        path, number = line:match('^%s*%[([^%]"]*%.lua)%]:(%d+)')
    end
    if not path then
        path, number = line:match("^%s*([%w_%-%./\\]+%.lua):(%d+)")
    end
    local place = path and ReportPath(path)
    place = place and (place .. ":" .. number)
    return place and #place <= MAX_STACK_LINE_BYTES and place or nil
end
