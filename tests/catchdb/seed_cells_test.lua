-- The bundled seed (OneKeyFishing/CatchDB/SeedData.lua) and the cell check (specs/032-honest-misses T030): every cell
-- passes CheckCell, so the rules of the cut count u do not refuse the seed of 1.8.0, which has no u.

load_addon()

test("every cell of the bundled seed passes CheckCell", function()
    local check = ns.CatchDB.private.CheckCell
    local cells = 0
    for key, cell in pairs(bundled_seed.cells or {}) do
        local ok, reason = check(cell)
        eq(ok, true, key .. ": " .. tostring(reason))
        cells = cells + 1
    end
    assert(cells > 0, "the bundled seed has cells")
end)
