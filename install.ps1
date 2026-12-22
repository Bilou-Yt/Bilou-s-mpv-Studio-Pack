$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host "   Bilou's mpv Studio Pack - One-Click Installer    " -ForegroundColor Cyan
Write-Host "====================================================" -ForegroundColor Cyan
Write-Host ""

$PackDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$MpvConfigDir = Join-Path $env:APPDATA "mpv"
$ScriptsDir = Join-Path $MpvConfigDir "scripts"
$ScriptOptsDir = Join-Path $MpvConfigDir "script-opts"
$FontsDir = Join-Path $MpvConfigDir "fonts"

function Find-MpvExe {
    $PossiblePaths = @(
        "C:\Applications\MPV\mpv.exe",
        "C:\Program Files\mpv\mpv.exe",
        "C:\mpv\mpv.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\mpv\mpv.exe"),
        (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\mpv.exe")
    )
    foreach ($p in $PossiblePaths) {
        if (Test-Path $p) { return $p }
    }
    $cmd = Get-Command "mpv.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

$MpvExe = Find-MpvExe

if (-not $MpvExe) {
    Write-Host "[!] mpv was not found on your PC." -ForegroundColor Yellow
    $choice = Read-Host "Would you like to automatically install mpv now using Windows (winget)? [Y/N]"
    if ($choice -match "^[Yy]") {
        $DefaultInstallDir = "C:\mpv"
        $CustomDir = Read-Host "Where should mpv be installed? (Press Enter for default: $DefaultInstallDir)"
        if ([string]::IsNullOrWhiteSpace($CustomDir)) {
            $CustomDir = $DefaultInstallDir
        }
        Write-Host "Installing mpv to $CustomDir via winget (please wait)..." -ForegroundColor Cyan
        winget install --id shinchiro.mpv -e --source winget --location "$CustomDir" --accept-package-agreements --accept-source-agreements
        if (Test-Path (Join-Path $CustomDir "mpv.exe")) {
            $MpvExe = Join-Path $CustomDir "mpv.exe"
        } else {
            $MpvExe = Find-MpvExe
        }
    }
}

if (-not $MpvExe) {
    Write-Host "[!] Please select your mpv.exe file manually..." -ForegroundColor Yellow
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Select your mpv.exe file"
    $dlg.Filter = "mpv.exe|mpv.exe"
    if ($dlg.ShowDialog() -eq "OK") {
        $MpvExe = $dlg.FileName
    } else {
        Write-Host "Installation cancelled (mpv.exe not found)." -ForegroundColor Red
        exit 1
    }
}

$MpvExeDir = Split-Path -Parent $MpvExe
Write-Host "[OK] Found mpv at: $MpvExeDir" -ForegroundColor Green

# Check for portable_config next to mpv.exe
$PortableConfig = Join-Path $MpvExeDir "portable_config"
if (Test-Path $PortableConfig) {
    Write-Host "[!] Detected portable_config folder next to mpv.exe - installing there instead." -ForegroundColor Yellow
    $MpvConfigDir = $PortableConfig
    $ScriptsDir = Join-Path $MpvConfigDir "scripts"
    $ScriptOptsDir = Join-Path $MpvConfigDir "script-opts"
    $FontsDir = Join-Path $MpvConfigDir "fonts"
}

New-Item -ItemType Directory -Force -Path $ScriptsDir, $ScriptOptsDir, $FontsDir | Out-Null

Write-Host "[1/4] Installing Bilou's Studio scripts, configs & fonts..." -ForegroundColor Cyan
Copy-Item -Path (Join-Path $PackDir "scripts\*") -Destination $ScriptsDir -Force
if (Test-Path (Join-Path $PackDir "script-opts")) {
    Copy-Item -Path (Join-Path $PackDir "script-opts\*") -Destination $ScriptOptsDir -Force
}
if (Test-Path (Join-Path $PackDir "fonts")) {
    Copy-Item -Path (Join-Path $PackDir "fonts\*") -Destination $FontsDir -Force
}

$DestMpvConf = Join-Path $MpvConfigDir "mpv.conf"
$SrcMpvConf = Join-Path $PackDir "mpv.conf"
if (-not (Test-Path $DestMpvConf)) {
    Copy-Item -Path $SrcMpvConf -Destination $DestMpvConf -Force
} else {
    $ExistingConf = Get-Content $DestMpvConf -Raw
    if ($ExistingConf -notmatch "modernz-deadzone_hide=timeout") {
        Add-Content -Path $DestMpvConf -Value "`r`n# Bilou's mpv Studio Pack sync`r`nscript-opts-append=modernz-deadzonesize=0.0`r`nscript-opts-append=modernz-deadzone_hide=timeout`r`nscript-opts-append=modernz-fadein=no`r`nscript-opts-append=modernz-hidetimeout=1500`r`nscript-opts-append=modernz-fadeduration=200"
    }
}

Write-Host "[2/4] Downloading ModernZ, thumbfast & autoload from GitHub..." -ForegroundColor Cyan
try {
    $RawBase = "https://raw." + "githubusercontent.com"
    Invoke-WebRequest -Uri "$RawBase/Samillion/ModernZ/main/modernz.lua" -OutFile (Join-Path $ScriptsDir "modernz.lua") -UseBasicParsing
    Invoke-WebRequest -Uri "$RawBase/Samillion/ModernZ/main/fluent-system-icons.ttf" -OutFile (Join-Path $FontsDir "fluent-system-icons.ttf") -UseBasicParsing
    Invoke-WebRequest -Uri "$RawBase/po5/thumbfast/master/thumbfast.lua" -OutFile (Join-Path $ScriptsDir "thumbfast.lua") -UseBasicParsing
    Invoke-WebRequest -Uri "$RawBase/mpv-player/mpv/master/TOOLS/lua/autoload.lua" -OutFile (Join-Path $ScriptsDir "autoload.lua") -UseBasicParsing
    Write-Host "[OK] Dependencies downloaded!" -ForegroundColor Green
} catch {
    Write-Host "[!] Warning: Failed to download one of the Lua dependencies. Check your internet connection." -ForegroundColor Yellow
}

$DestFfmpeg = Join-Path $MpvExeDir "ffmpeg.exe"
if (-not (Test-Path $DestFfmpeg)) {
    Write-Host "[3/4] Downloading FFmpeg for lossless clip trimming (this takes ~15 seconds)..." -ForegroundColor Cyan
    $TempZip = Join-Path $env:TEMP "ffmpeg-bilou-temp.zip"
    $TempExtract = Join-Path $env:TEMP "ffmpeg-bilou-extract"
    try {
        $GhBase = "https://" + "github.com"
        Invoke-WebRequest -Uri "$GhBase/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip" -OutFile $TempZip -UseBasicParsing
        if (Test-Path $TempExtract) { Remove-Item $TempExtract -Recurse -Force }
        Expand-Archive -Path $TempZip -DestinationPath $TempExtract -Force
        $FfmpegBin = Get-ChildItem -Path $TempExtract -Filter "ffmpeg.exe" -Recurse | Select-Object -First 1
        if ($FfmpegBin) {
            Copy-Item -Path $FfmpegBin.FullName -Destination $DestFfmpeg -Force
            Write-Host "[OK] Installed ffmpeg.exe next to mpv.exe!" -ForegroundColor Green
        }
        Remove-Item $TempZip, $TempExtract -Recurse -Force -ErrorAction SilentlyContinue
    } catch {
        Write-Host "[!] Warning: Could not download ffmpeg.exe automatically. Place ffmpeg.exe next to mpv.exe manually." -ForegroundColor Yellow
    }
} else {
    Write-Host "[3/4] ffmpeg.exe already present next to mpv.exe - skipping download." -ForegroundColor Green
}

Write-Host ""
Write-Host "====================================================" -ForegroundColor Green
Write-Host "   All done! Open any video in mpv to start.        " -ForegroundColor Green
Write-Host "====================================================" -ForegroundColor Green
