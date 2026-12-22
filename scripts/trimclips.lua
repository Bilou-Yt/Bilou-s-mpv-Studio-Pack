local utils = require 'mp.utils'
local assdraw = require 'mp.assdraw'

local osd = mp.create_osd_overlay("ass-events")
osd.res_x = 1280
osd.res_y = 720

local trim_start = nil
local trim_end = nil
local modal_open = false
local hovered_choice = nil
local osc_visible = false
local hide_timer = nil

-- Modal card layout
local BOX_W = 580
local BOX_H = 165
local BOX_X1 = (1280 - BOX_W) / 2
local BOX_Y1 = (720 - BOX_H) / 2

local BTN_NEW = { x1 = BOX_X1 + 22,  y1 = BOX_Y1 + 98, x2 = BOX_X1 + 194, y2 = BOX_Y1 + 140 }
local BTN_PRV = { x1 = BOX_X1 + 206, y1 = BOX_Y1 + 98, x2 = BOX_X1 + 362, y2 = BOX_Y1 + 140 }
local BTN_REP = { x1 = BOX_X1 + 374, y1 = BOX_Y1 + 98, x2 = BOX_X1 + 558, y2 = BOX_Y1 + 140 }

local function format_time(sec)
    if not sec then return "--:--.--" end
    local mins = math.floor(sec / 60)
    local secs = sec % 60
    return string.format("%02d:%05.2f", mins, secs)
end

local function find_ffmpeg()
    local mpv_dir = utils.split_path(mp.command_native({"expand-path", "~~exe_dir/"}))
    local local_ff = utils.join_path(mpv_dir, "ffmpeg.exe")
    local f = io.open(local_ff, "r")
    if f then f:close() return local_ff end

    local cfg_ff = mp.command_native({"expand-path", "~~/ffmpeg.exe"})
    local f2 = io.open(cfg_ff, "r")
    if f2 then f2:close() return cfg_ff end

    return "ffmpeg"
end

local function clear_markers()
    trim_start = nil
    trim_end = nil
    mp.set_property("ab-loop-a", "no")
    mp.set_property("ab-loop-b", "no")
end

local function render_ui()
    local a = assdraw.ass_new()

    -- Status pill above ModernZ when markers are active
    if (trim_start or trim_end) and (osc_visible or modal_open) then
        a:new_event()
        a:pos(0, 0)
        a:append("{\\bord1\\shad0\\1c&H181818&\\1a&H20&\\3c&H3399FF&}")
        a:draw_start()
        a:round_rect_cw(24, 575, 295, 605, 6)
        a:draw_stop()

        a:new_event()
        a:pos(36, 590)
        a:append(string.format(
            "{\\an4\\fs14\\b1\\bord0\\shad0\\1c&H3399FF&}TRIM: {\\1c&HEEEEEE&}%s  →  %s",
            format_time(trim_start), format_time(trim_end)
        ))
    end

    -- Save Choice Modal
    if modal_open then
        a:new_event()
        a:pos(0, 0)
        a:append("{\\bord2\\shad0\\1c&H161616&\\1a&H08&\\3c&H3399FF&}")
        a:draw_start()
        a:round_rect_cw(BOX_X1, BOX_Y1, BOX_X1 + BOX_W, BOX_Y1 + BOX_H, 10)
        a:draw_stop()

        a:new_event()
        a:pos(BOX_X1 + 22, BOX_Y1 + 20)
        a:append("{\\fs20\\b1\\bord0\\shad0\\1c&HFFFFFF&}Save Trimmed Clip")

        local sel_dur = (trim_end or 0) - (trim_start or 0)
        a:new_event()
        a:pos(BOX_X1 + 22, BOX_Y1 + 52)
        a:append(string.format(
            "{\\fs15\\b0\\bord0\\shad0\\1c&HBBBBBB&}Range: %s to %s (%.1fs) • Esc to cancel",
            format_time(trim_start), format_time(trim_end), sel_dur
        ))

        -- Button 1: Save as New
        local new_bg = (hovered_choice == "new") and "&H3399FF&" or "&H262626&"
        local new_txt = (hovered_choice == "new") and "&H111111&" or "&HEEEEEE&"
        a:new_event()
        a:pos(0, 0)
        a:append(string.format("{\\bord1\\shad0\\1c%s\\3c&H3399FF&}", new_bg))
        a:draw_start()
        a:round_rect_cw(BTN_NEW.x1, BTN_NEW.y1, BTN_NEW.x2, BTN_NEW.y2, 6)
        a:draw_stop()

        a:new_event()
        a:pos((BTN_NEW.x1 + BTN_NEW.x2) / 2, (BTN_NEW.y1 + BTN_NEW.y2) / 2)
        a:append(string.format("{\\an5\\fs14\\b1\\bord0\\shad0\\1c%s}Save as New [1]", new_txt))

        -- Button 2: Preview
        local prv_bg = (hovered_choice == "preview") and "&HFFAA33&" or "&H262626&"
        local prv_txt = (hovered_choice == "preview") and "&H111111&" or "&HEEEEEE&"
        a:new_event()
        a:pos(0, 0)
        a:append(string.format("{\\bord1\\shad0\\1c%s\\3c&H777777&}", prv_bg))
        a:draw_start()
        a:round_rect_cw(BTN_PRV.x1, BTN_PRV.y1, BTN_PRV.x2, BTN_PRV.y2, 6)
        a:draw_stop()

        a:new_event()
        a:pos((BTN_PRV.x1 + BTN_PRV.x2) / 2, (BTN_PRV.y1 + BTN_PRV.y2) / 2)
        a:append(string.format("{\\an5\\fs14\\b1\\bord0\\shad0\\1c%s}Preview [P]", prv_txt))

        -- Button 3: Replace Original
        local rep_bg = (hovered_choice == "replace") and "&H3333DD&" or "&H262626&"
        local rep_txt = (hovered_choice == "replace") and "&HFFFFFF&" or "&HEEEEEE&"
        a:new_event()
        a:pos(0, 0)
        a:append(string.format("{\\bord1\\shad0\\1c%s\\3c&H5555DD&}", rep_bg))
        a:draw_start()
        a:round_rect_cw(BTN_REP.x1, BTN_REP.y1, BTN_REP.x2, BTN_REP.y2, 6)
        a:draw_stop()

        a:new_event()
        a:pos((BTN_REP.x1 + BTN_REP.x2) / 2, (BTN_REP.y1 + BTN_REP.y2) / 2)
        a:append(string.format("{\\an5\\fs14\\b1\\bord0\\shad0\\1c%s}Replace Original [2]", rep_txt))
    end

    osd.data = a.text
    osd:update()
end

local function close_modal()
    modal_open = false
    hovered_choice = nil
    mp.remove_key_binding("trim-modal-click")
    mp.remove_key_binding("trim-modal-esc")
    mp.remove_key_binding("trim-modal-1")
    mp.remove_key_binding("trim-modal-2")
    mp.remove_key_binding("trim-modal-p")
    render_ui()
end

local function preview_trim()
    if modal_open then close_modal() end

    local dur = mp.get_property_number("duration", 0)
    local s = trim_start or 0
    local e = trim_end or dur

    if e <= s then
        mp.osd_message("Set Start [I] and End [O] first to preview!", 2)
        return
    end

    trim_start = s
    trim_end = e
    mp.set_property_number("ab-loop-a", s)
    mp.set_property_number("ab-loop-b", e)
    mp.commandv("seek", tostring(s), "absolute+exact")
    mp.set_property_bool("pause", false)
    render_ui()
    mp.osd_message("Playing trimmed loop", 1.5)
end

local function reload_replaced_file(path, current_pos, playlist)
    if #playlist > 0 then
        mp.commandv("change-list", "script-opts", "append", "autoload-disabled=yes")
        mp.commandv("loadfile", path, "replace")
        for i = 1, current_pos do
            mp.commandv("loadfile", playlist[i].filename, "append")
            mp.commandv("playlist-move", i, i - 1)
        end
        for i = current_pos + 2, #playlist do
            mp.commandv("loadfile", playlist[i].filename, "append")
        end
        local function on_reload()
            mp.unregister_event(on_reload)
            mp.commandv("change-list", "script-opts", "append", "autoload-disabled=no")
        end
        mp.register_event("file-loaded", on_reload)
    else
        mp.commandv("loadfile", path, "replace")
    end
end

local function execute_trim(replace_original)
    local s = trim_start
    local e = trim_end
    close_modal()

    local path = mp.get_property("path")
    local filename = mp.get_property("filename")
    if not path or not filename or not s or not e then return end

    local name_no_ext, ext = filename:match("^(.*)(%.[^%.]+)$")
    if not name_no_ext then name_no_ext = filename; ext = ".mp4" end
    local dir, _ = utils.split_path(path)

    local out_filename = replace_original and (name_no_ext .. "_tmp_trim" .. ext) or (name_no_ext .. "_trim" .. ext)
    local out_path = utils.join_path(dir, out_filename)
    local ffmpeg_bin = find_ffmpeg()

    mp.osd_message("Trimming clip (lossless, keeping all audio tracks)...", 3)

    mp.command_native_async({
        name = "subprocess",
        playback_only = false,
        args = {
            ffmpeg_bin, "-y",
            "-ss", tostring(s),
            "-to", tostring(e),
            "-i", path,
            "-c", "copy",
            "-map", "0",
            out_path
        }
    }, function(success, res)
        if not success or res.status ~= 0 then
            mp.osd_message("Trim failed! Make sure ffmpeg.exe is next to mpv.exe.", 4)
            return
        end

        if not replace_original then
            -- Keep trim_start, trim_end, and loop markers intact so you can still Replace Original or export again!
            render_ui()
            mp.osd_message("Saved new clip: " .. out_filename, 3)
        else
            clear_markers()
            render_ui()
            local current_pos = mp.get_property_number("playlist-pos", 0)
            local playlist = mp.get_property_native("playlist") or {}

            mp.command("stop")
            mp.add_timeout(0.20, function()
                os.remove(path)
                local ok = os.rename(out_path, path)
                if ok then
                    reload_replaced_file(path, current_pos, playlist)
                    mp.osd_message("Original clip replaced with trimmed version!", 3)
                else
                    mp.osd_message("Could not overwrite original (saved as " .. out_filename .. ")", 4)
                end
            end)
        end
    end)
end

local function get_osd_mouse()
    local mx, my = mp.get_mouse_pos()
    local ww, wh = mp.get_osd_size()
    if not mx or not ww or ww == 0 or wh == 0 then return -1, -1 end
    return (mx / ww) * 1280, (my / wh) * 720
end

local function in_rect(ox, oy, r)
    return ox >= r.x1 and ox <= r.x2 and oy >= r.y1 and oy <= r.y2
end

local function open_trim_modal()
    local dur = mp.get_property_number("duration", 0)
    if not trim_start then trim_start = 0 end
    if not trim_end then trim_end = dur end

    if trim_end <= trim_start then
        mp.osd_message("End time must be after Start time!", 2)
        return
    end

    mp.set_property_bool("pause", true)
    modal_open = true
    render_ui()

    mp.add_forced_key_binding("ESC", "trim-modal-esc", close_modal)
    mp.add_forced_key_binding("1", "trim-modal-1", function() execute_trim(false) end)
    mp.add_forced_key_binding("2", "trim-modal-2", function() execute_trim(true) end)
    mp.add_forced_key_binding("p", "trim-modal-p", preview_trim)
    mp.add_forced_key_binding("MBTN_LEFT", "trim-modal-click", function()
        local ox, oy = get_osd_mouse()
        if in_rect(ox, oy, BTN_NEW) then
            execute_trim(false)
        elseif in_rect(ox, oy, BTN_PRV) then
            preview_trim()
        elseif in_rect(ox, oy, BTN_REP) then

execute_trim(true)
elseif ox < BOX_X1 or ox > (BOX_X1 + BOX_W) or oy < BOX_Y1 or oy > (BOX_Y1 + BOX_H) then
close_modal()
end
end)
end
mp.observe_property("mouse-pos", "native", function(_, pos)
if pos and pos.hover then
if not osc_visible then
osc_visible = true
render_ui()
end
if hide_timer then hide_timer:kill() end
hide_timer = mp.add_timeout(1.50, function()
osc_visible = false
render_ui()
end)
end
if not modal_open then return end
local ox, oy = get_osd_mouse()
local new_h = nil
if in_rect(ox, oy, BTN_NEW) then new_h = "new"
elseif in_rect(ox, oy, BTN_PRV) then new_h = "preview"
elseif in_rect(ox, oy, BTN_REP) then new_h = "replace" end
if new_h ~= hovered_choice then
hovered_choice = new_h
render_ui()
end
end)
local function set_in()
trim_start = mp.get_property_number("time-pos", 0)
mp.set_property_number("ab-loop-a", trim_start)
osc_visible = true
render_ui()
mp.osd_message("Trim Start set: " .. format_time(trim_start), 1.5)
end
local function set_out()
trim_end = mp.get_property_number("time-pos", 0)
mp.set_property_number("ab-loop-b", trim_end)
osc_visible = true
render_ui()
mp.osd_message("Trim End set: " .. format_time(trim_end), 1.5)
end
mp.register_event("start-file", function()
clear_markers()
if modal_open then close_modal() else render_ui() end
end)
mp.add_key_binding("i", "trim-set-in", set_in)
mp.add_key_binding("o", "trim-set-out", set_out)
mp.add_key_binding("p", "trim-preview", preview_trim)
mp.add_key_binding("Ctrl+s", "trim-export", open_trim_modal)
mp.register_script_message("trim-in", set_in)
mp.register_script_message("trim-out", set_out)
mp.register_script_message("trim-preview", preview_trim)
mp.register_script_message("trim-save", open_trim_modal)