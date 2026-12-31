-- Your own VCPDFR settings. The launcher puts this file into scripts/lib/vcpdfr_custom/ once and never overwrites it there.
-- Remove the two dashes in front of a line to use it. Restart the game or reload the scripts afterwards.
-- All settings with their defaults: https://github.com/menacetopc/VCPDFR-Community-Edition/blob/main/docs/reference/SETTINGS.md
return {
    settings = {
        -- CALLOUT_MIN_S = 60,        -- shortest wait between two calls, seconds
        -- CALLOUT_MAX_S = 180,       -- longest wait
        -- WHEEL_HINT_X = 420,        -- the radio hint beside the weapon wheel: larger = further right
        -- FINDS_KEEP_S = 9,          -- how long the finds of a search stay on the screen, seconds
        -- STATION_RADIUS_M = 30,     -- how close to the station you go on duty, metres
        -- SWAT_RANK = "Lieutenant",  -- SWAT duty from this rank on ("Cadet": for everybody)
        -- REP = { arrest_ok = 3 },   -- tables can be changed in part
    },
    -- Files of yours in the same folder, without .luau. See docs/CUSTOMIZE.md.
    modules = {
        -- "my_module",
    },
}
