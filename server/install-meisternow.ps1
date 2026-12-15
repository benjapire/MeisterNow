# MeisterNOW install helper
# Usage (see examples at the bottom). Downloads a direct file link, validates it, and
# installs it into the MeisterNOW layout (root, named/zip subfolder, or SilentApps).
#
# The "right directory" matches the app's own install layout:
#   - Plain EXE   -> {InstallRoot}\{exeName}
#   - ZIP app     -> {InstallRoot}\{Name}\  and runs {Name}\{exeName}
#   - Silent app  -> {InstallRoot}\SilentApps\
# InstallRoot defaults to directory.json -> [0].directoryCreate (I:\Apps\MeisterNOW).

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Url,                      # DIRECT file link (.exe or .zip)

    [string]$Name = "",                # for ZIP apps: folder name (and optional app dir name)
    [string]$ExeName = "",             # for ZIP apps: the exe to run after extracting / launch name
    [ValidateSet("root", "zip", "silent")]
    [string]$Kind = "root",            # root | zip | silent
    [string]$InstallRoot = "",         # default: I:\Apps\MeisterNOW (or directory.json value)
    [switch]$Run,                      # launch the exe after install (use with care)
    [switch]$Force                     # overwrite even if same file already present
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# --- TLS 1.2/1.3 ---
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13 } catch {}
[Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }

# --- Resolve install root ---
if (-not $InstallRoot) {
    $InstallRoot = 'I:\Apps\MeisterNOW'
    try {
        $dirJson = Invoke-RestMethod -Uri 'https://salsanowfiles.work/jsons/directory.json' -UseBasicParsing
        if ($dirJson[0].directoryCreate) { $InstallRoot = $dirJson[0].directoryCreate }
    } catch { Write-Warning "Could not reach directory.json; using $InstallRoot" }
}
Write-Host "[*] Install root: $InstallRoot" -ForegroundColor Cyan

# --- Build target path ---
$target = ''
switch ($Kind) {
    'root'   {
        $leaf = [IO.Path]::GetFileName(([Uri]$Url).AbsolutePath)
        if (-not $leaf) { throw "Could not derive a filename from the URL." }
        $target = Join-Path $InstallRoot $leaf
    }
    'zip'    {
        if (-not $Name) { throw "ZIP kind requires -Name." }
        $target = Join-Path $InstallRoot $Name
    }
    'silent' {
        $leaf = [IO.Path]::GetFileName(([Uri]$Url).AbsolutePath)
        if (-not $leaf) { throw "Could not derive a filename from the URL." }
        $target = Join-Path (Join-Path $InstallRoot 'SilentApps') $leaf
    }
}

Write-Host "[*] Target : $target" -ForegroundColor Cyan

# --- Download to a .download temp, then phase-swap ---
$tmp = "$target.download"
New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null

if (Test-Path $target) {
    if (-not $Force) { Write-Host "[*] Already present: $target (use -Force to overwrite)" -ForegroundColor Yellow; exit 0 }
    Remove-Item -LiteralPath $target -Force
}
if (Test-Path $tmp) { Remove-Item -LiteralPath $tmp -Force }

Write-Host "[*] Downloading $Url ..." -ForegroundColor Cyan
$wc = New-Object System.Net.WebClient
try {
    $wc.DownloadFile($Url, $tmp)
} finally {
    $wc.Dispose()
}

# --- Validate it is really an EXE or ZIP (not an HTML error page) ---
$bytes = [IO.File]::ReadAllBytes($tmp)
if (-not ($bytes.Length -ge 2 -and $bytes[0] -eq 0x4D -and $bytes[1] -eq 0x5A)) {  # "MZ"
    $head = If ($bytes.Length -ge 128) { -join ($bytes[0..127] | ForEach-Object { if ($_ -ge 32 -and $_ -le 126) {[char]$_} else {'.'} }) } else { '' }
    Remove-Item -LiteralPath $tmp -Force
    throw "Download is NOT a PE (.exe) — likely an HTML page. First line: '$($head -split "`r?`n" | Select-Object -First 1)'. Paste the DIRECT file link, not the page."
}

$isZip = $false
if ($Kind -ne 'root') {
    if ($bytes.Length -ge 4 -and $bytes[0] -eq 0x50 -and $bytes[1] -eq 0x4B -and $bytes[2] -eq 0x03 -and $bytes[3] -eq 0x04) {
        $isZip = $true
    }
}

switch ($Kind) {
    'root'   { Move-Item -LiteralPath $tmp -Destination $target -Force; Write-Host "[OK] Installed EXE: $target" -ForegroundColor Green }
    'zip'    {
        if (-not $isZip) { Remove-Item -LiteralPath $tmp -Force; throw "ZIP kind given but the file is not a zip (PK magic)." }
        if (Test-Path $target) { Remove-Item -LiteralPath $target -Recurse -Force }
        Expand-Archive -LiteralPath $tmp -DestinationPath $target
        Remove-Item -LiteralPath $tmp -Force
        Write-Host "[OK] Extracted ZIP to: $target" -ForegroundColor Green
        if (-not $ExeName) {
            $candidates = @(Get-ChildItem -Path $target -Recurse -Filter '*.exe' -File | Select-Object -ExpandProperty FullName)
            if ($candidates.Count -eq 0) { throw "No .exe found in the archive; pass -ExeName." }
            if ($candidates.Count -gt 1) {
                Write-Host "Multiple EXEs; rerun with -ExeName (<name>.exe):"; $candidates | ForEach-Object { Write-Host "   $_" -ForegroundColor Yellow }
                exit 0
            }
            $Exe = $candidates[0]
        } else {
            $Exe = Get-ChildItem -Path $target -Recurse -Filter $ExeName -File | Select-Object -First 1
            if (-not $Exe) { throw "Could not find -ExeName '$ExeName' in the archive." }
        }
        Write-Host "[OK] Run here: $($Exe.FullName)" -ForegroundColor Green
        if ($Run) { & $Exe.FullName }
        exit 0
    }
    'silent' { Move-Item -LiteralPath $tmp -Destination $target -Force; Write-Host "[OK] Installed silent app: $target" -ForegroundColor Green }
}

if ($Kind -eq 'root' -and $Run) {
    & $target
}

<#
EXAMPLES
  # Plain EXE into I:\Apps\MeisterNOW (the main root)
  .\install-meisternow.ps1 -Url "https://example.com/app.exe"

  # ZIP app into I:\Apps\MeisterNOW\SomeApp\ and show run path
  .\install-meisternow.ps1 -Kind zip -Name SomeApp -Url "https://example.com/someapp.zip" -ExeName "someapp.exe"

  # Silent helper into I:\Apps\MeisterNOW\SilentApps
  .\install-meisternow.ps1 -Kind silent -Url "https://example.com/helper.exe"

  # Force reinstall + launch
  .\install-meisternow.ps1 -Url "https://example.com/app.exe" -Force -Run

NOTES
  * Validate it's a direct .exe/.zip link; HTML pages are rejected.
  * Elevation-free, non-admin (matches GFN constraints). Ignore -Run for anything needing admin.
#>