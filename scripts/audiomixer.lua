local assdraw = require 'mp.assdraw'

local track_vols = {}
local track_muted = {}
local num_tracks = 0
local mixer_visible = false
local dragging_track = nil
local prev_window_dragging = true

local osd = mp.create_osd_overlay("ass-events")
osd.res_x = 1280
osd.res_y = 720

local PANEL_X = 40
local PANEL_Y = 70
local PANEL_W = 415
local ROW_H = 54
local SLIDER_X = 130
local SLIDER_W = 140
local SLIDER_H = 14
local MUTE_X = 335
local MUTE_W = 62
local MAX_VOL = 2.0

local function rebuild_filter()
    if num_tracks == 0 then return end

    if num_tracks == 1 then
        local v = track_muted[1] and 0 or (track_vols[1] or 1.0)
        mp.set_property("lavfi-complex", string.format("[aid1]volume=%.2f[ao]", v))
        return
    end

    local filter_parts = {}
    local mix_inputs = ""

    for i = 1, num_tracks do
        local v = track_muted[i] and 0 or (track_vols[i] or 1.0)
        table.insert(filter_parts, string.format("[aid%d]volume=%.2f[a%d]", i, v, i))
        mix_inputs = mix_inputs .. string.format("[a%d]", i)
    end

    local full_filter = table.concat(filter_parts, ";") .. ";" ..
                        string.format("%samix=inputs=%d:normalize=0[ao]", mix_inputs, num_tracks)
    mp.set_property("lavfi-complex", full_filter)
end

local function render_mixer()
    if not mixer_visible then
        osd.data = ""
        osd:update()
        return
    end

    local a = assdraw.ass_new()
    local display_tracks = math.max(num_tracks, 1)
    local panel_h = 50 + (display_tracks * ROW_H)

    a:new_event()
    a:pos(0, 0)
    a:append("{\\bord1\\shad0\\1c&H181818&\\1a&H18&\\3c&H555555&}")
    a:draw_start()
    a:round_rect_cw(PANEL_X, PANEL_Y, PANEL_X + PANEL_W, PANEL_Y + panel_h, 8)
    a:draw_stop()

    a:new_event()
    a:pos(PANEL_X + 16, PANEL_Y + 12)
    a:append("{\\fs19\\b1\\bord0\\shad0\\1c&HFFFFFF&}Audio Track Mixer  {\\fs14\\b0\\1c&HAAAAAA&}[A to close]}")

    if num_tracks == 0 then
        a:new_event()
        a:pos(PANEL_X + 16, PANEL_Y + 52)
        a:append("{\\fs16\\bord0\\shad0\\1c&HCCCCCC&}No audio tracks in file")
        osd.data = a.text
        osd:update()
        return
    end

    for i = 1, num_tracks do
        local row_y = PANEL_Y + 46 + ((i - 1) * ROW_H)
        local vol = track_vols[i] or 1.0
        local muted = track_muted[i] or false
        local ratio = math.min(math.max(vol / MAX_VOL, 0), 1)
        local fill_w = SLIDER_W * ratio

        local label_color = muted and "&H777777&" or "&HEEEEEE&"
        a:new_event()
        a:pos(PANEL_X + 16, row_y + 2)
        a:append(string.format("{\\fs17\\b1\\bord0\\shad0\\1c%s}Track %d", label_color, i))

        local sy = row_y + 6
        a:new_event()
        a:pos(0, 0)
        a:append("{\\bord0\\shad0\\1c&H3A3A3A&}")
        a:draw_start()
        a:round_rect_cw(SLIDER_X, sy, SLIDER_X + SLIDER_W, sy + SLIDER_H, 4)
        a:draw_stop()

        local tick_x = SLIDER_X + (SLIDER_W * (1.0 / MAX_VOL))
        a:new_event()
        a:pos(0, 0)
        a:append("{\\bord0\\shad0\\1c&H888888&}")
        a:draw_start()
        a:rect_cw(tick_x - 1, sy - 3, tick_x + 1, sy + SLIDER_H + 3)
        a:draw_stop()

        local bar_color = muted and "&H555555&" or "&H3399FF&"
        if fill_w > 0 then
            a:new_event()
            a:pos(0, 0)
            a:append(string.format("{\\bord0\\shad0\\1c%s}", bar_color))
            a:draw_start()
            a:round_rect_cw(SLIDER_X, sy, SLIDER_X + fill_w, sy + SLIDER_H, 4)
            a:draw_stop()
        end

        local knob_x = SLIDER_X + fill_w
        a:new_event()
        a:pos(0, 0)
        a:append("{\\bord1\\shad0\\1c&HFFFFFF&\\3c&H222222&}")
        a:draw_start()
        a:round_rect_cw(knob_x - 7, sy - 4, knob_x + 7, sy + SLIDER_H + 4, 3)
        a:draw_stop()

        local pct_text = string.format("%d%%", math.floor((vol * 100) + 0.5))
        a:new_event()
        a:pos(SLIDER_X + SLIDER_W + 12, row_y + 3)
        a:append(string.format("{\\fs15\\b1\\bord0\\shad0\\1c%s}%s", label_color, pct_text))

        local mute_bg = muted and "&H3333CC&" or "&H2E2E2E&"
        local mute_border = muted and "&H6666FF&" or "&H666666&"
        local mute_txt_color = muted and "&HFFFFFF&" or "&HCCCCCC&"
        local mute_label = muted and "MUTED" or "MUTE"

        a:new_event()
        a:pos(0, 0)
        a:append(string.format("{\\bord1\\shad0\\1c%s\\3c%s}", mute_bg, mute_border))
        a:draw_start()
        a:round_rect_cw(MUTE_X, row_y - 1, MUTE_X + MUTE_W, row_y + 26, 5)
        a:draw_stop()

        a:new_event()
        a:pos(MUTE_X + (MUTE_W / 2), row_y + 12.5)
        a:append(string.format("{\\an5\\fs13\\b1\\bord0\\shad0\\1c%s}%s", mute_txt_color, mute_label))
    end

    osd.data = a.text
    osd:update()
end

local function get_osd_mouse()
    local mx, my = mp.get_mouse_pos()
    local ww, wh = mp.get_osd_size()
    if not mx or not ww or ww == 0 or wh == 0 then return -1, -1 end
    return (mx / ww) * 1280, (my / wh) * 720
end

local function update_slider_from_mouse(idx, ox)
    local ratio = (ox - SLIDER_X) / SLIDER_W
    if ratio < 0 then ratio = 0 end
    if ratio > 1 then ratio = 1 end
    local vol = ratio * MAX_VOL
    if math.abs(vol - 1.0) < 0.04 then vol = 1.0 end
    track_vols[idx] = vol
    track_muted[idx] = false
    rebuild_filter()
    render_mixer()
end

local function on_mouse_btn(e)
    if not mixer_visible or num_tracks == 0 then return end
    if e.event == "up" then
        dragging_track = nil
        return
    end
    if e.event ~= "down" then return end

    local ox, oy = get_osd_mouse()

    if oy >= 15 and oy <= 60 and ox >= 15 and ox <= 1260 then
        mp.commandv("script-message", "toolbar-click-at", tostring(ox), tostring(oy))
        return
    end

    for i = 1, num_tracks do
        local row_y = PANEL_Y + 46 + ((i - 1) * ROW_H)
        if oy >= row_y - 10 and oy <= row_y + 34 then
            if (ox >= MUTE_X - 4 and ox <= MUTE_X + MUTE_W + 4) or (ox >= PANEL_X + 10 and ox <= SLIDER_X - 15) then
                track_muted[i] = not track_muted[i]
                rebuild_filter()
                render_mixer()
                return
            elseif ox >= SLIDER_X - 15 and ox <= SLIDER_X + SLIDER_W + 15 then
                dragging_track = i
                update_slider_from_mouse(i, ox)
                return
            end
        end
    end
end

local function on_mouse_move()
    if dragging_track then
        local ox, _ = get_osd_mouse()
        update_slider_from_mouse(dragging_track, ox)
    end
end

local function toggle_mixer()
    mixer_visible = not mixer_visible
    dragging_track = nil
    if mixer_visible then
        prev_window_dragging = mp.get_property_bool("window-dragging", true)
        mp.set_property_bool("window-dragging", false)
        mp.add_forced_key_binding("MBTN_LEFT", "mixer-mouse-btn", on_mouse_btn, {complex = true})
    else
        mp.set_property_bool("window-dragging", prev_window_dragging)
        mp.remove_key_binding("mixer-mouse-btn")
    end
    render_mixer()
end

local function init_tracks()
    local tracks = mp.get_property_native("track-list") or {}
    local count = 0
    for _, t in ipairs(tracks) do
        if t.type == "audio" then
            count = count + 1
            if track_vols[count] == nil then track_vols[count] = 1.0 end
            if track_muted[count] == nil then track_muted[count] = false end
        end
    end
    num_tracks = count
    if num_tracks > 0 then
        rebuild_filter()
    end
    if mixer_visible then
        render_mixer()
    end
end

mp.observe_property("mouse-pos", "native", on_mouse_move)
mp.register_event("file-loaded", init_tracks)
mp.add_key_binding("a", "toggle-audio-mixer", toggle_mixer)
mp.register_script_message("toggle-mixer", toggle_mixer)
