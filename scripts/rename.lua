local utils = require 'mp.utils'

local is_renaming = false

local function rename_current_file()
    if is_renaming then return end

    local path = mp.get_property("path")
    local filename = mp.get_property("filename")
    if not path or not filename then return end

    local name_no_ext, ext = filename:match("^(.*)(%.[^%.]+)$")
    if not name_no_ext then
        name_no_ext = filename
        ext = ""
    end

    local dir, _ = utils.split_path(path)
    local current_time = mp.get_property_number("time-pos", 0)
    local was_paused = mp.get_property_bool("pause")
    local current_pos = mp.get_property_number("playlist-pos", 0)
    local playlist = mp.get_property_native("playlist") or {}

    is_renaming = true
    mp.set_property_bool("pause", true)

    -- Escape single quotes for PowerShell
    local safe_default = name_no_ext:gsub("'", "''")

    -- Native Windows dialog with full Ctrl+A, mouse selection, and Cancel support
    local ps_script = string.format([[
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
        [System.Windows.Forms.Application]::EnableVisualStyles()

        $form = New-Object System.Windows.Forms.Form
        $form.Text = "Rename Clip"
        $form.Size = New-Object System.Drawing.Size(460, 155)
        $form.StartPosition = "CenterScreen"
        $form.FormBorderStyle = "FixedDialog"
        $form.MaximizeBox = $false
        $form.MinimizeBox = $false
        $form.TopMost = $true
        $form.BackColor = [System.Drawing.Color]::FromArgb(28, 28, 28)
        $form.ForeColor = [System.Drawing.Color]::White

        $label = New-Object System.Windows.Forms.Label
        $label.Text = "Enter new clip name (Ctrl+A to select all, Esc to cancel):"
        $label.Location = New-Object System.Drawing.Point(16, 14)
        $label.Size = New-Object System.Drawing.Size(420, 20)
        $form.Controls.Add($label)

        $textbox = New-Object System.Windows.Forms.TextBox
        $textbox.Text = '%s'
        $textbox.Location = New-Object System.Drawing.Point(16, 40)
        $textbox.Size = New-Object System.Drawing.Size(412, 26)
        $textbox.Font = New-Object System.Drawing.Font("Segoe UI", 10)
        $textbox.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 45)
        $textbox.ForeColor = [System.Drawing.Color]::White
        $form.Controls.Add($textbox)

        $okBtn = New-Object System.Windows.Forms.Button
        $okBtn.Text = "Rename"
        $okBtn.Location = New-Object System.Drawing.Point(268, 78)
        $okBtn.Size = New-Object System.Drawing.Size(76, 28)
        $okBtn.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $form.AcceptButton = $okBtn
        $form.Controls.Add($okBtn)

        $cancelBtn = New-Object System.Windows.Forms.Button
        $cancelBtn.Text = "Cancel"
        $cancelBtn.Location = New-Object System.Drawing.Point(352, 78)
        $cancelBtn.Size = New-Object System.Drawing.Size(76, 28)
        $cancelBtn.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
        $form.CancelButton = $cancelBtn
        $form.Controls.Add($cancelBtn)

        $form.Add_Shown({ $textbox.Select(); $textbox.SelectAll() })

        if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            Write-Output $textbox.Text
        }
    ]], safe_default)

    mp.command_native_async({
        name = "subprocess",
        playback_only = false,
        capture_stdout = true,
        args = {"powershell", "-NoProfile", "-Command", ps_script}
    }, function(success, res)
        is_renaming = false

        if not success or res.status ~= 0 or not res.stdout then
            mp.set_property_bool("pause", was_paused)
            return
        end

        local new_name = res.stdout:gsub("[\r\n]+$", "")
        new_name = new_name:gsub('[\\/:*?"<>|]', ""):gsub("^%s+", ""):gsub("%s+$", "")

        if new_name == "" or new_name == name_no_ext then
            mp.set_property_bool("pause", was_paused)
            return
        end

        local new_filename = new_name .. ext
        local new_path = utils.join_path(dir, new_filename)

        mp.command("stop")

        mp.add_timeout(0.15, function()
            local ok, err = os.rename(path, new_path)
            local target_to_load = ok and new_path or path

            if #playlist > 0 then
                playlist[current_pos + 1].filename = target_to_load
                mp.commandv("change-list", "script-opts", "append", "autoload-disabled=yes")
                mp.commandv("loadfile", target_to_load, "replace")

                for i = 1, current_pos do
                    mp.commandv("loadfile", playlist[i].filename, "append")
                    mp.commandv("playlist-move", i, i - 1)
                end

                for i = current_pos + 2, #playlist do
                    mp.commandv("loadfile", playlist[i].filename, "append")
                end

                local function on_reload()
                    mp.unregister_event(on_reload)
                    mp.commandv("seek", tostring(current_time), "absolute+exact")
                    mp.set_property_bool("pause", was_paused)
                    mp.commandv("change-list", "script-opts", "append", "autoload-disabled=no")
                end
                mp.register_event("file-loaded", on_reload)
            else
                mp.commandv("loadfile", target_to_load, "replace", "start=" .. tostring(current_time))
                mp.set_property_bool("pause", was_paused)
            end

            if ok then
                mp.osd_message("Renamed to: " .. new_filename, 2)
            else
                mp.osd_message("Rename failed: " .. tostring(err), 3)
            end
        end)
    end)
end

mp.add_key_binding("F2", "rename-file", rename_current_file)
mp.register_script_message("rename-clip", rename_current_file)
