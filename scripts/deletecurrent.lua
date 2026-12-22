local assdraw = require 'mp.assdraw'

local osd = mp.create_osd_overlay("ass-events")
osd.res_x = 1280
osd.res_y = 720

local modal_open = false
local hovered_choice = nil
local pending_filename = ""

-- Modal card layout (matches Trim modal aesthetic)
local BOX_W = 520
local BOX_H = 155
local BOX_X1 = (1280 - BOX_W) / 2
local BOX_Y1 = (720 - BOX_H) / 2

local BTN_DEL = { x1 = BOX_X1 + 22,  y1 = BOX_Y1 + 92, x2 = BOX_X1 + 286, y2 = BOX_Y1 + 134 }
local BTN_CAN = { x1 = BOX_X1 + 300, y1 = BOX_Y1 + 92, x2 = BOX_X1 + 498, y2 = BOX_Y1 + 134 }

local function ps_quote(str)
    return "'" .. str:gsub("'", "''") .. "'"
end

local function file_exists(p)
    local f = io.open(p, "r")
    if f then f:close() return true end
    return false
end

local function render_ui()
    if not modal_open then
        osd.data = ""
        osd:update()
        return
    end

    local a = assdraw.ass_new()

    -- Modal card background
    a:new_event()
    a:pos(0, 0)
    a:append("{\\bord2\\shad0\\1c&H161616&\\1a&H08&\\3c&H4444EE&}")
    a:draw_start()
    a:round_rect_cw(BOX_X1, BOX_Y1, BOX_X1 + BOX_W, BOX_Y1 + BOX_H, 10)
    a:draw_stop()

    -- Title
    a:new_event()
    a:pos(BOX_X1 + 22, BOX_Y1 + 18)
    a:append("{\\fs20\\b1\\bord0\\shad0\\1c&HFFFFFF&}Move Clip to Recycle Bin?")

    -- Filename subtitle (truncated if very long)
    local display_name = (#pending_filename > 54) and (pending_filename:sub(1, 51) .. "...") or pending_filename
    a:new_event()
    a:pos(BOX_X1 + 22, BOX_Y1 + 50)
    a:append(string.format("{\\fs15\\b0\\bord0\\shad0\\1c&HBBBBBB&}%s", display_name))

    -- Button 1: Send to Recycle Bin
    local del_bg  = (hovered_choice == "delete") and "&H4444EE&" or "&H262626&"
    local del_txt = (hovered_choice == "delete") and "&HFFFFFF&" or "&HEEEEEE&"
    a:new_event()
    a:pos(0, 0)
    a:append(string.format("{\\bord1\\shad0\\1c%s\\3c&H5555EE&}", del_bg))
    a:draw_start()
    a:round_rect_cw(BTN_DEL.x1, BTN_DEL.y1, BTN_DEL.x2, BTN_DEL.y2, 6)
    a:draw_stop()

    a:new_event()
    a:pos((BTN_DEL.x1 + BTN_DEL.x2) / 2, (BTN_DEL.y1 + BTN_DEL.y2) / 2)
    a:append(string.format("{\\an5\\fs14\\b1\\bord0\\shad0\\1c%s}Send to Recycle Bin [Enter]", del_txt))

    -- Button 2: Cancel
    local can_bg  = (hovered_choice == "cancel") and "&H3399FF&" or "&H262626&"
    local can_txt = (hovered_choice == "cancel") and "&H111111&" or "&HEEEEEE&"
    a:new_event()
    a:pos(0, 0)
    a:append(string.format("{\\bord1\\shad0\\1c%s\\3c&H777777&}", can_bg))
    a:draw_start()
    a:round_rect_cw(BTN_CAN.x1, BTN_CAN.y1, BTN_CAN.x2, BTN_CAN.y2, 6)
    a:draw_stop()

    a:new_event()
    a:pos((BTN_CAN.x1 + BTN_CAN.x2) / 2, (BTN_CAN.y1 + BTN_CAN.y2) / 2)
    a:append(string.format("{\\an5\\fs14\\b1\\bord0\\shad0\\1c%s}Cancel [Esc]", can_txt))

    osd.data = a.text
    osd:update()
end

local function close_modal()
    modal_open = false
    hovered_choice = nil
    mp.remove_key_binding("del-modal-click")
    mp.remove_key_binding("del-modal-esc")
    mp.remove_key_binding("del-modal-enter")
    mp.remove_key_binding("del-modal-1")
    mp.remove_key_binding("del-modal-2")
    render_ui()
end

local function execute_delete()
    close_modal()

    local path = mp.get_property("path")
    if not path then return end

    local src_path = mp.command_native({"normalize-path", path})
    if not file_exists(src_path) then
        mp.osd_message("Cannot delete stream or missing file", 2)
        return
    end

    local pos = mp.get_property_number("playlist-pos", 0)
    local count = mp.get_property_number("playlist-count", 1)

    if pos < count - 1 then
        mp.command("playlist-next")
    elseif pos > 0 then
        mp.command("playlist-prev")
    else
        mp.command("stop")
    end

    mp.osd_message("Sending to Recycle Bin...", 2)

    mp.add_timeout(0.25, function()
        local cmd = string.format([[
            Add-Type -AssemblyName Microsoft.VisualBasic
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(%s, 'OnlyErrorDialogs', 'SendToRecycleBin')
        ]], ps_quote(src_path))

        mp.command_native_async({
            name = "subprocess",
            playback_only = false,
            args = {"powershell", "-NoProfile", "-Command", cmd}
        }, function(success, res)
            if success and res.status == 0 and not file_exists(src_path) then
                mp.osd_message("Moved to Recycle Bin", 2.5)
            else
                mp.osd_message("Delete failed (file may be locked)", 3)
            end
        end)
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

local function open_delete_modal()
    local path = mp.get_property("path")
    local filename = mp.get_property("filename")
    if not path or not filename then return end

    local src_path = mp.command_native({"normalize-path", path})
    if not file_exists(src_path) then
        mp.osd_message("Cannot delete stream or missing file", 2)
        return
    end

    mp.set_property_bool("pause", true)
    pending_filename = filename
    modal_open = true
    render_ui()

    mp.add_forced_key_binding("ESC", "del-modal-esc", close_modal)
    mp.add_forced_key_binding("2", "del-modal-2", close_modal)
    mp.add_forced_key_binding("ENTER", "del-modal-enter", execute_delete)
    mp.add_forced_key_binding("1", "del-modal-1", execute_delete)
    mp.add_forced_key_binding("MBTN_LEFT", "del-modal-click", function()
        local ox, oy = get_osd_mouse()
        if in_rect(ox, oy, BTN_DEL) then
            execute_delete()
        elseif in_rect(ox, oy, BTN_CAN) then
            close_modal()
        elseif ox < BOX_X1 or ox > (BOX_X1 + BOX_W) or oy < BOX_Y1 or oy > (BOX_Y1 + BOX_H) then
            close_modal()
        end
    end)
end

mp.observe_property("mouse-pos", "native", function(_, pos)
    if not modal_open then return end
    local ox, oy = get_osd_mouse()
    local new_h = nil
    if in_rect(ox, oy, BTN_DEL) then new_h = "delete"
    elseif in_rect(ox, oy, BTN_CAN) then new_h = "cancel" end
    if new_h ~= hovered_choice then
        hovered_choice = new_h
        render_ui()
    end
end)

mp.register_event("start-file", function()
    if modal_open then close_modal() end
end)

mp.add_key_binding("Ctrl+DEL", "delete-to-recycle-bin", open_delete_modal)
mp.register_script_message("delete-clip", open_delete_modal)
