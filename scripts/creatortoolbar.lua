local assdraw = require 'mp.assdraw'

local osd = mp.create_osd_overlay("ass-events")
osd.res_x = 1280
osd.res_y = 720

local toolbar_alpha = 0 -- 0 = hidden, 1 = fully visible
local hovered_btn = nil
local hide_timer = nil
local fade_timer = nil
local active_folder_name = nil

local ICON_MIXER   = "\238\167\169"
local ICON_RENAME  = "\238\156\143"
local ICON_MOVE    = "\238\163\158"
local ICON_FOLDER  = "\238\163\183"
local ICON_IN      = "\238\163\162"
local ICON_OUT     = "\238\163\163"
local ICON_PREVIEW = "\238\157\168"
local ICON_TRIM    = "\238\163\134"
local ICON_DELETE  = "\238\157\141"

local buttons = {
    { id = "mixer",    icon = ICON_MIXER,   label = "Mixer [A]",         msg = "toggle-mixer" },
    { id = "rename",   icon = ICON_RENAME,  label = "Rename [F2]",       msg = "rename-clip" },
    { id = "move",     icon = ICON_MOVE,    label = "Destination [M]",   msg = "move-clip" },
    { id = "folder",   icon = ICON_FOLDER,  label = "Folder [Ctrl+M]",   msg = "pick-move-clip" },
    { id = "tin",      icon = ICON_IN,      label = "In [I]",            msg = "trim-in" },
    { id = "tout",     icon = ICON_OUT,     label = "Out [O]",           msg = "trim-out" },
    { id = "tpreview", icon = ICON_PREVIEW, label = "Preview [P]",       msg = "trim-preview" },
    { id = "tsave",    icon = ICON_TRIM,    label = "Trim [Ctrl+S]",     msg = "trim-save" },
    { id = "delete",   icon = ICON_DELETE,  label = "Delete [Ctrl+Del]", msg = "delete-clip" },
}

local BTN_H = 28
local BTN_GAP = 5
local BAR_X = 20
local BAR_Y = 22
local HIDE_DELAY = 1.50 -- Matches ModernZ hidetimeout=1500
local FADE_STEPS = 10   -- Smooth 250ms fade (10 steps x 25ms)

local function get_button_rects()
    local rects = {}
    local cur_x = BAR_X
    for _, b in ipairs(buttons) do
        local lbl = b.label
        if b.id == "move" and active_folder_name then
            local short_name = (#active_folder_name > 14) and (active_folder_name:sub(1, 13) .. "…") or active_folder_name
            lbl = "Move: " .. short_name .. " [M]"
        end
        local dynamic_w = 38 + math.floor(#lbl * 6.3)
        table.insert(rects, {
            id = b.id, icon = b.icon, label = lbl, msg = b.msg,
            x1 = cur_x, y1 = BAR_Y, x2 = cur_x + dynamic_w, y2 = BAR_Y + BTN_H
        })
        cur_x = cur_x + dynamic_w + BTN_GAP
    end
    return rects
end

local function render_toolbar()
    if toolbar_alpha <= 0.01 then
        osd.data = ""
        osd:update()
        return
    end

    -- Convert 0..1 visibility into ASS hex alpha (&H00& = opaque, &HFF& = transparent)
    local bg_a   = string.format("%02X", math.floor(255 - (231 * toolbar_alpha)))
    local fg_a   = string.format("%02X", math.floor(255 - (255 * toolbar_alpha)))

    local a = assdraw.ass_new()
    for _, r in ipairs(get_button_rects()) do
        local is_hover = (hovered_btn == r.id)
        local bg = is_hover and "&H3399FF&" or "&H1E1E1E&"
        local border = is_hover and "&HFFFFFF&" or "&H666666&"
        local txt = is_hover and "&H111111&" or "&HEEEEEE&"
        local ico = is_hover and "&H111111&" or "&H3399FF&"

        a:new_event()
        a:pos(0, 0)
        a:append(string.format("{\\bord1\\shad0\\1c%s\\1a&H%s&\\3c%s\\3a&H%s&}", bg, bg_a, border, fg_a))
        a:draw_start()
        a:round_rect_cw(r.x1, r.y1, r.x2, r.y2, 6)
        a:draw_stop()

        local mid_y = (r.y1 + r.y2) / 2
        a:new_event()
        a:pos(r.x1 + 15, mid_y + 1.5)
        a:append(string.format("{\\an5\\bord0\\shad0\\fnSegoe MDL2 Assets\\fs13\\1c%s\\1a&H%s&}%s", ico, fg_a, r.icon))

        a:new_event()
        a:pos(r.x1 + 27, mid_y)
        a:append(string.format("{\\an4\\bord0\\shad0\\fnArial\\fs13\\b1\\1c%s\\1a&H%s&}%s", txt, fg_a, r.label))
    end

    osd.data = a.text
    osd:update()
end

local function start_fade_out()
    if fade_timer then fade_timer:kill() end
    fade_timer = mp.add_periodic_timer(0.025, function()
        toolbar_alpha = toolbar_alpha - (1.0 / FADE_STEPS)
        if toolbar_alpha <= 0 then
            toolbar_alpha = 0
            fade_timer:kill()
            fade_timer = nil
        end
        render_toolbar()
    end)
end

local function show_toolbar()
    if fade_timer then
        fade_timer:kill()
        fade_timer = nil
    end
    if toolbar_alpha < 1.0 then
        toolbar_alpha = 1.0
        render_toolbar()
    end
    mp.commandv("script-message-to", "modernz", "osc-show")
    if hide_timer then hide_timer:kill() end
    hide_timer = mp.add_timeout(HIDE_DELAY, function()
        if not hovered_btn then
            start_fade_out()
        end
    end)
end

local function get_osd_mouse()
    local mx, my = mp.get_mouse_pos()
    local ww, wh = mp.get_osd_size()
    if not mx or not ww or ww == 0 or wh == 0 then return -1, -1 end
    return (mx / ww) * 1280, (my / wh) * 720
end

local function trigger_click_at(ox, oy)
    for _, r in ipairs(get_button_rects()) do
        if ox >= r.x1 and ox <= r.x2 and oy >= r.y1 and oy <= r.y2 then
            show_toolbar()
            mp.commandv("script-message", r.msg)
            return true
        end
    end
    return false
end

mp.observe_property("mouse-pos", "native", function(_, pos)
    if not pos or not pos.hover then
        hovered_btn = nil
        if hide_timer then hide_timer:kill() end
        if toolbar_alpha > 0 then start_fade_out() end
        return
    end
    show_toolbar()

    local ox, oy = get_osd_mouse()
    local new_hover = nil
    for _, r in ipairs(get_button_rects()) do
        if ox >= r.x1 and ox <= r.x2 and oy >= r.y1 and oy <= r.y2 then
            new_hover = r.id
            break
        end
    end
    if new_hover ~= hovered_btn then
        hovered_btn = new_hover
        render_toolbar()
    end
end)

mp.add_key_binding("MBTN_LEFT", "creator-tb-click", function()
    if toolbar_alpha > 0.2 and hovered_btn then
        local ox, oy = get_osd_mouse()
        trigger_click_at(ox, oy)
    else
        mp.command("cycle pause")
    end
end)

mp.register_script_message("toolbar-click-at", function(ox_str, oy_str)
    trigger_click_at(tonumber(ox_str), tonumber(oy_str))
end)

mp.register_script_message("set-active-folder", function(folder_name)
    active_folder_name = folder_name
    if toolbar_alpha > 0 then render_toolbar() end
end)

mp.add_key_binding("t", "toggle-creator-toolbar", function()
    if hide_timer then hide_timer:kill() end
    if fade_timer then fade_timer:kill(); fade_timer = nil end
    toolbar_alpha = (toolbar_alpha > 0) and 0 or 1.0
    render_toolbar()
end)




mp.register_event("file-loaded", function()
    local utils = require 'mp.utils'
    local mpv_dir = utils.split_path(mp.command_native({"expand-path", "~~exe_dir/"}))
    local f1 = io.open(utils.join_path(mpv_dir, "ffmpeg.exe"), "r")
    local f2 = io.open(mp.command_native({"expand-path", "~~/ffmpeg.exe"}), "r")
    if not f1 and not f2 then
        mp.osd_message("Bilou ClipDeck Warning: ffmpeg.exe missing next to mpv.exe (Trimming disabled)", 5)
    else
        if f1 then f1:close() end
        if f2 then f2:close() end
    end
end)
