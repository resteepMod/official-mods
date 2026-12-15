-- Speedometer: your speed (and air time while in the air) as part of the game's own HUD, in its fonts and styles
-- (resteep.gameui, docs/modding/api.md "The game's own UI"). ESC -> OPTIONS -> SPEEDOMETER sets the unit, the look,
-- the corner and what is shown. Where the game's UI cannot be used (another game build) the overlay draws the text.
local G = resteep.gameui

local UNITS = {{"KM/H", 3.6}, {"MPH", 2.23694}, {"M/S", 1}}
local SIZES = {{"SMALL", "h4"}, {"MEDIUM", "h3"}, {"LARGE", "h2"}}
-- the looks: the big number's style table and the bar's fill (the game's own fonts and colours)
local LOOKS = {
    {name = "CLEAN", number = {font = "bigtitle", color = "white", shadow = true}, fill = "#FFFFFF"},
    {name = "SCORE", number = {preset = "scoring", shadow = true}, fill = "#FFFFFF"},
    {name = "G-FORCE", number = {preset = "gforce", shadow = true}, fill = "#FFFFFF"},
    {name = "ORANGE", number = {font = "bigtitle", color = "og_orange", shadow = true}, fill = "og_orange"},
    {name = "SKY", number = {font = "bigtitle", color = "sky", shadow = true}, fill = "#5EC8F2"},
}
-- corners: the box's anchor and where it sits (x 0..1 of the width; the HUD is cut 4 % from the left and right)
local CORNERS = {
    {"BOTTOM RIGHT", "bottom_right", 0.955, 0.90},
    {"BOTTOM LEFT", "bottom_left", 0.045, 0.90},
    {"TOP RIGHT", "top_right", 0.955, 0.10},
    {"TOP LEFT", "top_left", 0.045, 0.30},       -- below the game's activity card
    {"BOTTOM MIDDLE", "bottom", 0.5, 0.97},
}
local W, H = 0.26, 0.115                          -- the box, parts of the screen's height

local function names(list) local t = {} for i, v in ipairs(list) do t[i] = v.name or v[1] end return t end

local cfg = {on = true, unit = 1, look = 1, size = 2, corner = 1, offset = 0, background = false, bar = true,
             bar_max = 120, air = true}
for k, v in pairs((resteep.load() or {}).cfg or {}) do if cfg[k] ~= nil and type(v) == type(cfg[k]) then cfg[k] = v end end

-- ---- the page in ESC -> OPTIONS ----------------------------------------------------------------------------------
local function rows()
    return {
        {kind = "title", text = "DISPLAY"},
        {kind = "switch", key = "on", text = "SHOW THE SPEEDOMETER", value = cfg.on, default = true},
        {kind = "choice", key = "unit", text = "UNIT", choices = names(UNITS), value = cfg.unit, default = 1},
        {kind = "choice", key = "look", text = "LOOK", choices = names(LOOKS), value = cfg.look, default = 1,
         description = "The game's own fonts and colours."},
        {kind = "choice", key = "size", text = "SIZE", choices = names(SIZES), value = cfg.size, default = 2},
        {kind = "title", text = "PLACE"},
        {kind = "choice", key = "corner", text = "CORNER", choices = names(CORNERS), value = cfg.corner, default = 1},
        {kind = "slider", key = "offset", text = "HIGHER / LOWER", min = -20, max = 20, step = 1, value = cfg.offset,
         default = 0, description = "Moves it up (minus) or down, in parts of the screen's height."},
        {kind = "switch", key = "background", text = "DARK BACKGROUND", value = cfg.background, default = false},
        {kind = "title", text = "EXTRAS"},
        {kind = "switch", key = "bar", text = "SPEED BAR", value = cfg.bar, default = true},
        {kind = "slider", key = "bar_max", text = "BAR FULL AT (KM/H)", min = 40, max = 200, step = 10,
         value = cfg.bar_max, default = 120, enabled = cfg.bar},
        {kind = "switch", key = "air", text = "AIR TIME", value = cfg.air, default = true,
         description = "Shown under the speed while you are in the air."},
    }
end

-- ---- the HUD elements --------------------------------------------------------------------------------------------
local hud = {}            -- ids: box, number, unit, air, bar; *_on: what is shown now
local failed = 0          -- creates that did not work: after 3 the overlay draws instead
local shown = {}          -- what the texts show now (set only on a change)

local function set_text(key, s)
    if shown[key] ~= s then shown[key] = s; G.text(hud[key], s) end
end

local function layout()
    if not hud.box then return end
    local c = CORNERS[cfg.corner]
    G.place(hud.box, c[3], c[4] + cfg.offset / 100, W, H, c[2])
    G.style(hud.box, {color = "#0B1118", opacity = cfg.background and 0.55 or 0})
    local look = LOOKS[cfg.look]
    local number = {size = SIZES[cfg.size][2]}
    for k, v in pairs(look.number) do number[k] = v end
    G.style(hud.number, number)
    G.style(hud.unit, {font = "subtitle", size = "h6", color = "near_white", shadow = true})
    G.style(hud.air, {font = "subtitle", size = "h6", color = "sky", shadow = true})
    G.style(hud.bar, {color = "near_black", fill = look.fill})
    set_text("unit", UNITS[cfg.unit][1])
    -- inside the box (0..1 of its width and height). A text's anchor is the point that lands on x, y (the game aligns
    -- it around that point), so the number's and the unit's bottoms share a line, the air time hangs below the bar
    G.place(hud.number, 0.66, 0.58, nil, nil, "bottom_right", hud.box)
    G.place(hud.unit, 0.69, 0.58, nil, nil, "bottom_left", hud.box)
    G.place(hud.bar, 0.5, 0.70, 0.86, nil, "center", hud.box)
    G.place(hud.air, 0.5, 0.80, nil, nil, "top", hud.box)
    hud.on = nil                                                 -- show / hide everything again
end

local function visible(on, air)
    if not hud.box then return end
    if hud.on ~= on then                                         -- the group: its texts and bar go with it
        hud.on, hud.bar_on, hud.air_on = on, nil, nil
        G.show(hud.box, on)
    end
    if not on then return end
    if hud.bar_on ~= cfg.bar then hud.bar_on = cfg.bar; G.show(hud.bar, cfg.bar) end
    local a = cfg.air and air or false
    if hud.air_on ~= a then hud.air_on = a; G.show(hud.air, a) end
end

local function make()
    hud, shown = {}, {}
    hud.box = G.create("panel", {})
    hud.number = G.create("text", {text = "0"})
    hud.unit = G.create("text", {text = "KM/H"})
    hud.air = G.create("text", {text = ""})
    hud.bar = G.create("bar", {})
    if not (hud.box and hud.number and hud.unit and hud.air and hud.bar) then
        for _, id in pairs(hud) do G.remove(id) end
        hud = {}
        failed = failed + 1
        if failed >= 3 then resteep.log("speedometer: the game's UI is not usable here, the overlay draws") end
        return
    end
    layout()
end

-- ---- options -----------------------------------------------------------------------------------------------------
resteep.on("option", function(e)
    if cfg[e.key] == nil then return end
    cfg[e.key] = e.value
    resteep.save({cfg = cfg})
    if e.key == "bar" then G.option_enable("bar_max", e.value) end
    layout()
end)

-- ---- every frame -------------------------------------------------------------------------------------------------
local arrived, placed_at, updated_at = nil, nil, 0

resteep.on("frame", function()
    local p = resteep.player()
    if not p then
        arrived = nil
        visible(false)
        return
    end
    if failed >= 3 then                                          -- the overlay's text, as Speedometer 1 did
        if not cfg.on then return end
        local u = UNITS[cfg.unit]
        resteep.text(0.92, 0.88, string.format("%3.0f %s", p.speed * u[2], u[1]:lower()), "#FFFFFF", 1.4)
        if cfg.air and p.air then resteep.text(0.92, 0.93, string.format("AIR %.1f s", p.airtime), "#5EC8F2") end
        return
    end
    if not arrived then
        arrived = resteep.time()
        if hud.box and not G.get(hud.box) then hud = {} end      -- a new world: the elements went back to the game
    end
    -- the HUD lays itself out in the first moments in a world and would move our elements back: make them after 2 s,
    -- place them once more a second later
    if not hud.box then
        if resteep.time() - arrived > 2 then make(); placed_at = resteep.time() end
        return
    end
    if placed_at and resteep.time() - placed_at > 1 then placed_at = nil; layout() end
    visible(cfg.on, p.air)
    if not cfg.on or resteep.time() - updated_at < 0.1 then return end
    updated_at = resteep.time()
    set_text("number", string.format("%.0f", p.speed * UNITS[cfg.unit][2]))
    if cfg.bar then G.value(hud.bar, math.min(1, p.speed * 3.6 / cfg.bar_max)) end
    if cfg.air and p.air then set_text("air", string.format("AIR %.1f S", p.airtime)) end
end)

G.options{id = "main", title = "SPEEDOMETER", icon = "game_settings", rows = rows()}
