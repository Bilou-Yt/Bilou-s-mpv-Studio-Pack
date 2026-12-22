local utils = require 'mp.utils'
local state_file = mp.command_native({"expand-path", "~~/window_state.json"})

local function load_state()
    local f = io.open(state_file, "r")
    if not f then return end
    local content = f:read("*all")
    f:close()
    local state = utils.parse_json(content)
    if not state then return end

    if state.fullscreen then
        mp.set_property_bool("fullscreen", true)
    elseif state.geometry then
        mp.set_property("geometry", state.geometry)
    end
end

local function save_state()
    local is_fs = mp.get_property_bool("fullscreen", false)
    local geom = mp.get_property("geometry")
    
    -- Capture current pixel size and screen position when not in fullscreen
    if not is_fs then
        local ww, wh = mp.get_property_number("osd-width"), mp.get_property_number("osd-height")
        local wx, wy = mp.get_property_number("window-x"), mp.get_property_number("window-y")
        if ww and wh and ww > 0 and wh > 0 then
            geom = string.format("%dx%d", ww, wh)
            if wx and wy then
                geom = geom .. string.format("+%d+%d", wx, wy)
            end
        end
    end

    local f = io.open(state_file, "w")
    if f then
        f:write(utils.format_json({ fullscreen = is_fs, geometry = geom }))
        f:close()
    end
end

-- Apply saved fullscreen/window size on startup, and save whenever mpv closes
load_state()
mp.register_event("shutdown", save_state)
