local utils = require 'mp.utils'

local target_folder = nil
local last_move = nil -- Stores { src = original_path, dst = moved_path } for Undo

local function ps_quote(str)
    return "'" .. str:gsub("'", "''") .. "'"
end

local function file_exists(p)
    local f = io.open(p, "r")
    if f then f:close() return true end
    return false
end

local function pick_folder()
    mp.set_property_bool("pause", true)

    local ps_script = [[
        Add-Type -AssemblyName System.Windows.Forms
        $f = New-Object System.Windows.Forms.FolderBrowserDialog
        $f.Description = "Select destination folder for clips"
        $f.UseDescriptionForTitle = $true
        if ($f.ShowDialog() -eq 'OK') {
            Write-Output $f.SelectedPath
        }
    ]]

    local res = mp.command_native({
        name = "subprocess",
        playback_only = false,
        capture_stdout = true,
        args = {"powershell", "-NoProfile", "-Command", ps_script}
    })

    if res.status == 0 and res.stdout then
        local chosen = res.stdout:gsub("[\r\n]+$", "")
        if chosen ~= "" then
            target_folder = chosen
            local _, folder_only = utils.split_path(target_folder)
            mp.commandv("script-message", "set-active-folder", folder_only)
            mp.osd_message("Destination set: " .. target_folder .. " (press M to move)", 3)
            return true
        end
    end
    return false
end

local function move_current_file()
    -- First click when no folder is selected: ONLY choose destination, don't move yet
    if not target_folder then
        pick_folder()
        return
    end

    local path = mp.get_property("path")
    local filename = mp.get_property("filename")
    if not path or not filename then return end

    local src_path = mp.command_native({"normalize-path", path})
    local dest_path = mp.command_native({"normalize-path", utils.join_path(target_folder, filename)})

    if src_path == dest_path then
        mp.osd_message("File is already in that folder!", 2)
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

    mp.osd_message("Moving to " .. target_folder .. "...", 2)

    mp.add_timeout(0.25, function()
        local ok = os.rename(src_path, dest_path)
        if ok then
            last_move = { src = src_path, dst = dest_path }
            mp.osd_message("Moved to: " .. target_folder .. " (Ctrl+Z to undo)", 3)
            return
        end

        local cmd = string.format(
            "Move-Item -LiteralPath %s -Destination %s -Force",
            ps_quote(src_path), ps_quote(dest_path)
        )

        mp.command_native_async({
            name = "subprocess",
            playback_only = false,
            args = {"powershell", "-NoProfile", "-Command", cmd}
        }, function(success, res)
            if success and res.status == 0 and file_exists(dest_path) and not file_exists(src_path) then
                last_move = { src = src_path, dst = dest_path }
                mp.osd_message("Moved to: " .. target_folder .. " (Ctrl+Z to undo)", 3)
            else
                mp.osd_message("Move failed (check drive/permissions or file lock)", 4)
            end
        end)
    end)
end

local function undo_last_move()
    if not last_move or not file_exists(last_move.dst) then
        mp.osd_message("Nothing to undo", 2)
        return
    end

    local src = last_move.src
    local dst = last_move.dst
    mp.osd_message("Restoring moved file...", 2)

    local ok = os.rename(dst, src)
    if ok then
        last_move = nil
        mp.commandv("loadfile", src, "replace")
        mp.osd_message("Restored file!", 2.5)
        return
    end

    local cmd = string.format(
        "Move-Item -LiteralPath %s -Destination %s -Force",
        ps_quote(dst), ps_quote(src)
    )

    mp.command_native_async({
        name = "subprocess",
        playback_only = false,
        args = {"powershell", "-NoProfile", "-Command", cmd}
    }, function(success, res)
        if success and res.status == 0 and file_exists(src) then
            last_move = nil
            mp.commandv("loadfile", src, "replace")
            mp.osd_message("Restored file!", 2.5)
        else
            mp.osd_message("Undo failed!", 3)
        end
    end)
end

mp.add_key_binding("Ctrl+m", "pick-and-move", pick_folder)
mp.add_key_binding("m", "move-to-selected", move_current_file)
mp.add_key_binding("Ctrl+z", "undo-last-move", undo_last_move)

mp.register_script_message("move-clip", move_current_file)
mp.register_script_message("pick-move-clip", pick_folder)
