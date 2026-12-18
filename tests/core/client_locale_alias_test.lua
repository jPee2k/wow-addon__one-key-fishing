-- Core/Localization.lua: ns.ClientLocale(), the client's locale with the addon's aliases (spec 040: a fishing pool's
-- name is looked up in the game's own language).

load_files({ "Core/Localization.lua" })

test("an English (Great Britain) client reads as enUS", function()
    with({ { _G, "CLIENT_LOCALE", "enGB" } }, function()
        eq(ns.ClientLocale(), "enUS", "enGB")
    end)
end)

test("a Portuguese (Portugal) client reads as ptBR", function()
    with({ { _G, "CLIENT_LOCALE", "ptPT" } }, function()
        eq(ns.ClientLocale(), "ptBR", "ptPT")
    end)
end)

test("another client keeps its own locale", function()
    with({ { _G, "CLIENT_LOCALE", "deDE" } }, function()
        eq(ns.ClientLocale(), "deDE", "deDE")
    end)
    with({ { _G, "CLIENT_LOCALE", "itIT" } }, function()
        eq(ns.ClientLocale(), "itIT", "itIT")
    end)
end)
