# ==============================================================================
# Setup-Dependencies.ps1 - Media Downloader Tool Bootstrapper
# Fast & reliable bootstrap downloader for yt-dlp.exe and ffmpeg.exe
# ==============================================================================

param(
    [string]$BinDir = "",
    [switch]$ForceUpdate
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13

if (-not $BinDir) {
    $parent = Split-Path -Parent $PSScriptRoot
    if ((Test-Path (Join-Path $parent "core")) -or (Test-Path (Join-Path $parent "powershell"))) {
        $BinDir = Join-Path $parent "bin"
    } else {
        $BinDir = Join-Path $PSScriptRoot "bin"
    }
}

if (-not (Test-Path -Path $BinDir)) {
    New-Item -ItemType Directory -Path $BinDir -Force | Out-Null
}

$ytDlpPath   = Join-Path $BinDir "yt-dlp.exe"
$ffmpegPath  = Join-Path $BinDir "ffmpeg.exe"
$ffprobePath = Join-Path $BinDir "ffprobe.exe"

function Write-LogMessage {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "HH:mm:ss"
    Write-Host "[$timestamp] [$Level] $Message"
}

function Download-Fast {
    param([string]$Url, [string]$Destination)

    # Download into a temp file first and only replace the destination when the download
    # is complete - an interrupted download must never leave a broken yt-dlp.exe behind.
    $tmp = "$Destination.download"
    Remove-Item -Path $tmp -Force -ErrorAction SilentlyContinue
    $ok = $false

    # Check if curl.exe is available (fast and reliable)
    $curl = Get-Command "curl.exe" -ErrorAction SilentlyContinue
    if ($curl) {
        Write-LogMessage "Downloading with curl: $Url"
        & $curl.Source -L "$Url" -o "$tmp" --retry 3 --silent --show-error --fail
        $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $tmp) -and ((Get-Item $tmp).Length -gt 1000000)
    }

    if (-not $ok) {
        # Fallback: .NET WebClient
        Write-LogMessage "Downloading with .NET WebClient: $Url"
        $webClient = New-Object System.Net.WebClient
        $webClient.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64)")
        try {
            $webClient.DownloadFile($Url, $tmp)
            $ok = (Test-Path $tmp) -and ((Get-Item $tmp).Length -gt 1000000)
        } finally {
            $webClient.Dispose()
        }
    }

    if (-not $ok) {
        Remove-Item -Path $tmp -Force -ErrorAction SilentlyContinue
        throw "Download failed or file too small: $Url"
    }
    Move-Item -Path $tmp -Destination $Destination -Force
    return $true
}

# 1. yt-dlp.exe
if ($ForceUpdate -or -not (Test-Path $ytDlpPath)) {
    Write-LogMessage "Downloading latest yt-dlp.exe..."
    $ytDlpUrl = "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe"
    try {
        Download-Fast -Url $ytDlpUrl -Destination $ytDlpPath
        Write-LogMessage "yt-dlp.exe successfully set up." "OK"
    } catch {
        Write-LogMessage "Error downloading yt-dlp: $_" "ERROR"
    }
} else {
    Write-LogMessage "yt-dlp.exe is already present." "OK"
}

# 2. ffmpeg.exe & ffprobe.exe
if (-not (Test-Path $ffmpegPath) -or -not (Test-Path $ffprobePath)) {
    Write-LogMessage "Downloading FFmpeg..."
    $ffmpegZipUrl = "https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip"
    $tempZip = Join-Path $env:TEMP "ffmpeg-temp.zip"
    $tempExtract = Join-Path $env:TEMP "ffmpeg-extract-$(Get-Random)"

    try {
        Download-Fast -Url $ffmpegZipUrl -Destination $tempZip
        Write-LogMessage "Extracting FFmpeg archive..."
        
        Expand-Archive -Path $tempZip -DestinationPath $tempExtract -Force

        $foundFfmpeg = Get-ChildItem -Path $tempExtract -Recurse -Filter "ffmpeg.exe" | Select-Object -First 1
        $foundFfprobe = Get-ChildItem -Path $tempExtract -Recurse -Filter "ffprobe.exe" | Select-Object -First 1

        if ($foundFfmpeg) {
            Copy-Item -Path $foundFfmpeg.FullName -Destination $ffmpegPath -Force
            Write-LogMessage "ffmpeg.exe copied." "OK"
        }
        if ($foundFfprobe) {
            Copy-Item -Path $foundFfprobe.FullName -Destination $ffprobePath -Force
            Write-LogMessage "ffprobe.exe copied." "OK"
        }

        Remove-Item -Path $tempZip -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $tempExtract -Recurse -Force -ErrorAction SilentlyContinue

        Write-LogMessage "FFmpeg successfully set up." "OK"
    } catch {
        Write-LogMessage "Error setting up FFmpeg: $_" "ERROR"
    }
} else {
    Write-LogMessage "FFmpeg is already present." "OK"
}

# 3. JavaScript runtime (deno) - yt-dlp needs one for full YouTube support.
#    Skipped if deno or node.js is already installed on the system.
$denoPath = Join-Path $BinDir "deno.exe"
$hasJsRuntime = (Test-Path $denoPath) -or (Get-Command "deno.exe" -ErrorAction SilentlyContinue) -or (Get-Command "node.exe" -ErrorAction SilentlyContinue)
if (-not $hasJsRuntime) {
    Write-LogMessage "Downloading deno (JavaScript runtime for YouTube)..."
    $denoZipUrl  = "https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip"
    $denoZip     = Join-Path $env:TEMP "deno-temp-$(Get-Random).zip"
    $denoExtract = Join-Path $env:TEMP "deno-extract-$(Get-Random)"
    try {
        Download-Fast -Url $denoZipUrl -Destination $denoZip | Out-Null
        Expand-Archive -Path $denoZip -DestinationPath $denoExtract -Force
        $foundDeno = Get-ChildItem -Path $denoExtract -Recurse -Filter "deno.exe" | Select-Object -First 1
        if ($foundDeno) {
            Copy-Item -Path $foundDeno.FullName -Destination $denoPath -Force
            Write-LogMessage "deno.exe copied." "OK"
        }
    } catch {
        Write-LogMessage "Error setting up deno: $_" "ERROR"
    } finally {
        Remove-Item -Path $denoZip -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $denoExtract -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-LogMessage "JavaScript runtime is already present." "OK"
}

Write-LogMessage "Tools setup completed." "DONE"