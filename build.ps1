<#
.SYNOPSIS
    Builds the Battlefield 1942 & Expansions installer.

.DESCRIPTION
    1. Creates config.json from config.example.json on first run and gives it a unique AppId.
    2. Downloads every component listed in components.json from its official source into
       build\cache and checks its SHA-256. BF42++'s dsound.dll (from the latest release on
       github.com/Casqade/bf42plusplus), DXVK's 32-bit d3d8.dll and d3d9.dll (from the latest release on
       github.com/doitsujin/dxvk), dgVoodoo2's D3D8.dll (from the latest release on
       github.com/dege-diosg/dgVoodoo2) and the .NET 8 Desktop Runtime (the newest 8.0.x patch) are not pinned:
       they are looked up first and checked against the hash their publisher lists, so every installer ships the
       latest release. The newest BF42++, DXVK and dgVoodoo2 a build got are stored in stored\bf42pp,
       stored\dxvk and stored\dgvoodoo2, and used when GitHub can't give the latest one. DXVK 2.7.1 ("dxvk2"),
       for graphics cards that can't run DXVK 3.x, stays pinned.
    3. Stages the components in build\deps (downloads + the tracked files in components\).
    4. Detects the optional files you placed in extras\ (Punkbuster42, fonts, ...).
    5. Downloads VulkanCheck.exe, the graphics card check, from the latest release on
       github.com/AnomalousNicole/VulkanCheck (stored in stored\vulkancheck like BF42++), and writes build\generated.iss.
       Brings the component versions in README.md, docs\TECHNICAL.md and THIRD-PARTY-NOTICES.md up to date.
    6. Prints the guides in docs\manual (the troubleshooting guide and the BF1942 Options guide) to PDF in build\manual with Microsoft Edge,
       with the versions of this build filled in,
       and publishes BF1942 Options (installer\BF1942Options, a git submodule), the app that turns the fixes on and off after
       install, to build\options with the .NET 11 SDK.
    7. Runs Inno Setup and writes the installer to output\.
    8. With -Package7z, packs the finished installer into a .7z archive with 7-Zip.
    9. Writes the name, size and SHA-256 of every output file to
       output\<OutputBase>_YYYY-MM-DD_hh.mm.ss_AM.txt (named after the build time, 12-hour clock).
    With -Standalone, it builds BF1942 Options on its own instead of the installer: output\BF1942-Options-Standalone.zip.

.PARAMETER GameDir
    Folder that contains BF1942.exe. Overrides "gameDir" in config.json.

.PARAMETER Config
    Path to the configuration file. Default: config.json in the repository root.

.PARAMETER DownloadOnly
    Download and stage the components, then stop (no Inno Setup compile).

.PARAMETER Quick
    Compile without the game files - a fast check that the script and components are OK.

.PARAMETER Force
    Download every component again, even if it is already in build\cache.

.PARAMETER Span
    Always split the installer into Setup.exe + .bin data files. Without -Span the build makes a
    single Setup.exe, and only splits it when that does not fit under Inno Setup's single-file limit
    (4,200,000,000 bytes). When the previous build shows that the files will clearly not fit, it
    builds the split version straight away.

.PARAMETER Smallest
    Compress everything as one stream with a 1 GB dictionary (needs an lzma or lzma2 "compression"
    setting). A full build is about 100 MB (5%) smaller, but takes about 16 minutes instead of 2-3 and
    needs about 12 GB of free RAM. Use it for release builds.

.PARAMETER Package7z
    After the build, pack the installer files into output\<name>.7z with 7-Zip. Meant for split
    builds: the player downloads one archive instead of Setup.exe plus several .bin files. The build
    uses an installed 7z.exe (PATH, the 7-Zip folder or its registry key) and otherwise downloads the
    standalone 7zr.exe console tool into build\tools. The archive stores the files as they are unless
    -PackageLevel asks for compression.

.PARAMETER PackageLevel
    7-Zip compression level for -Package7z: 0 (store, the default), 1, 3, 5, 7 or 9 (ultra).
    Inno Setup has already compressed the installer, so anything above 0 costs a lot of time for a
    fraction of a percent: measured on a 1.87 GB release build, storing takes seconds and -mx=9 takes
    minutes to save about 0.2%. Use 9 only when the size of the download really is the priority.

.PARAMETER PackageVolumeSize
    Split the archive into volumes of this size (7-Zip -v), for example 2g, 700m or 1900000000b. The
    output is <name>.7z.001, <name>.7z.002, ... - one archive that a player extracts in one go, sized
    for what a file host accepts. Implies -Package7z.

.PARAMETER Standalone
    Build BF1942 Options on its own, for Battlefield 1942 folders that this installer did not install, instead
    of the installer: output\BF1942-Options-Standalone.zip has the app and, in its Library folder, every fix and
    extra the installer would ship, with the installers of the separate programs in Library\Programs. The app
    copies the library into a game folder when the player sets it up, and installs and removes the programs on its
    Programs/Extras tab, downloading Microsoft's runtimes from Microsoft when it installs them. Needs no Inno Setup or Microsoft Edge; a game folder is only used for the
    original menu.rfa and Battle_of_Britain.rfa.

.PARAMETER NoInnoUpdate
    Do not install or update Inno Setup 7 with winget - use the installed version as it is.
    Without this switch, every build installs Inno Setup 7 if it is missing and updates it to the
    latest 7.x release.

.EXAMPLE
    .\build.ps1 -GameDir "C:\EA Games\Battlefield 1942"

.EXAMPLE
    .\build.ps1 -Quick

.EXAMPLE
    .\build.ps1 -Standalone
#>
[CmdletBinding()]
param(
    [string]$GameDir,
    [string]$Config,
    [switch]$DownloadOnly,
    [switch]$Quick,
    [switch]$Force,
    [switch]$Span,
    [switch]$Smallest,
    [switch]$Package7z,
    [ValidateSet(0, 1, 3, 5, 7, 9)]
    [int]$PackageLevel = 0,
    [ValidatePattern('^\d+[bkmgBKMG]$')]
    [string]$PackageVolumeSize,
    [switch]$NoInnoUpdate,
    [switch]$Standalone
)

$ErrorActionPreference = 'Stop'
# -PackageLevel and -PackageVolumeSize only make sense together with the packaging step, so either
# one switches it on by itself
$Package7z = [bool]($Package7z -or $PSBoundParameters.ContainsKey('PackageLevel') -or $PackageVolumeSize)
$buildStart = Get-Date
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is very slow with the progress bar on
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Root     = $PSScriptRoot
# (Windows PowerShell 5.1 does not set $PSScriptRoot yet while evaluating param() defaults)
if (-not $Config) { $Config = Join-Path $Root 'config.json' }
# A relative -Config or -GameDir is relative to PowerShell's current folder, like any other command; .NET file
# methods would use the process's current folder instead
else { $Config = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Config) }
if ($GameDir) { $GameDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($GameDir) }
$BuildDir = Join-Path $Root 'build'
$CacheDir = Join-Path $BuildDir 'cache'
$DepsDir  = Join-Path $BuildDir 'deps'
$ToolsDir = Join-Path $BuildDir 'tools'   # build-only helpers, currently just 7zr.exe for -Package7z
$Extras   = Join-Path $Root 'extras'
# Builds always use the latest Inno Setup 7.x (installed/updated with winget). winget lists each major
# version as its own package, so moving to Inno Setup 8 means changing these lines (and the check in the .iss).
$InnoMajor    = 7
$InnoWingetId = 'JRSoftware.InnoSetup.7'
$MinInno      = [version]'7.0.0'
# Largest single Setup.exe. Inno Setup 6.5.2+ allows up to 4,200,000,000 bytes without disk spanning; keep some headroom.
$SetupLimit = 4200000000
$MaxSetup   = $SetupLimit - 64MB

# Everything the script prints is also written to build\build.log (replaced on every run), with the time of each
# line. Each write opens and closes the file, so no handle is left open when the script stops early.
$LogFile  = Join-Path $BuildDir 'build.log'
$Steps    = [ordered]@{}   # Step name -> seconds, saved with the build stats
$stepName = $null
$stepStart = Get-Date
function Write-Log([string[]]$Lines) {
    $stamp = (Get-Date).ToString('HH:mm:ss')
    try { [IO.File]::AppendAllLines($script:LogFile, [string[]]@($Lines | ForEach-Object { "$stamp $_" })) } catch { }
}
function Complete-Step {
    if ($script:stepName) { $script:Steps[$script:stepName] = [math]::Round(((Get-Date) - $script:stepStart).TotalSeconds, 1) }
    $script:stepName = $null
}
function Write-Step([string]$Text) {
    Complete-Step
    $script:stepName = $Text -replace '\s*\(.*$', ''
    $script:stepStart = Get-Date
    Write-Host "`n==> $Text" -ForegroundColor Cyan
    Write-Log @('', "==> $Text")
}
function Write-Info([string]$Text) { Write-Host "    $Text"; Write-Log "    $Text" }
function Write-Good([string]$Text) { Write-Host "    $Text" -ForegroundColor Green; Write-Log "    $Text" }
function Write-Note([string]$Text) { Write-Host "    WARNING: $Text" -ForegroundColor Yellow; Write-Log "    WARNING: $Text" }
# "BF42++ v2.1 by Casqade, sila-skandia" - the name, version and author from components.json, like the components page
# of the installer. Entries without a version or author (e.g. the fonts) simply leave that part out.
function Format-Credit($Item) {
    $text = $Item.name
    foreach ($pair in @(@('version', ' '), @('author', ' by '))) {
        $prop = $Item.PSObject.Properties[$pair[0]]
        if ($prop -and $prop.Value) { $text += $pair[1] + $prop.Value }
    }
    return $text
}
function Stop-Build([string]$Text) {
    Write-Host "`nERROR: $Text" -ForegroundColor Red
    Write-Host "       Full log: build\build.log" -ForegroundColor Red
    Write-Log @('', "ERROR: $Text")
    exit 1
}

# The master server patch's files must be the ones BF1942 Options checks for (MasterServerPatch.cs in the app's
# source), so a file an antivirus removed or a changed copy stops the build instead of reaching players
function Test-MasterServerPatch([string]$PatchDir, [string]$Source) {
    $code = Get-Content -LiteralPath $Source -Raw
    $consts = @{}
    foreach ($m in [regex]::Matches($code, 'const string (\w+) = "([0-9A-Fa-f]{64})"')) { $consts[$m.Groups[1].Value] = $m.Groups[2].Value }
    $start = $code.IndexOf('MasterServerFiles =')
    $count = 0
    if ($start -ge 0) {
        $list = $code.Substring($start, $code.IndexOf('};', $start) - $start)
        foreach ($m in [regex]::Matches($list, '\(@?"([^"]+)",\s*(?:"([0-9A-Fa-f]{64})"|(\w+))\)')) {
            $name = $m.Groups[1].Value
            $hash = if ($m.Groups[2].Success) { $m.Groups[2].Value } else { $consts[$m.Groups[3].Value] }
            $file = Join-Path $PatchDir $name
            if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
                Stop-Build "$name is missing from the master server patch in $PatchDir (an antivirus may have removed it)"
            }
            if (-not $hash -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $hash.ToUpperInvariant()) {
                Stop-Build "$name in $PatchDir is not the master server patch's file that BF1942 Options checks for (MasterServerPatch.cs)"
            }
            $count++
        }
    }
    if ($count -eq 0) { Stop-Build "Could not read the master server patch's file list from $Source" }
    Write-Info "Master server patch: all $count files match BF1942 Options"
}

New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null
try {
    $argText = foreach ($a in $PSBoundParameters.GetEnumerator()) {
        if ($a.Value -is [switch]) { '-' + $a.Key } else { '-{0} "{1}"' -f $a.Key, $a.Value }
    }
    $header = @(
        "BF1942-Installer build - $((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))",
        "PowerShell $($PSVersionTable.PSVersion) on $([Environment]::OSVersion.VersionString)",
        "Arguments: $($argText -join ' ')"
    )
    [IO.File]::WriteAllLines($LogFile, [string[]]$header)
} catch { Write-Host "    WARNING: Could not create build\build.log ($($_.Exception.Message))" -ForegroundColor Yellow }

# ---------------------------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------------------------

# Value of a config.json setting, or $Default when it is missing or empty
function Get-Setting([string]$Name, $Default) {
    $p = $script:Cfg.PSObject.Properties[$Name]
    if ($p -and $null -ne $p.Value -and "$($p.Value)" -ne '') { return $p.Value }
    return $Default
}

# Text for an ISPP string literal: no double quotes, and no single quotes (the text is also used in Pascal strings)
function ConvertTo-IssText([string]$Text) {
    return $Text.Replace('"', [string][char]0x201D).Replace("'", [string][char]0x2019)
}

# SHA-256 of a file. Antivirus scanners can hold a file open for a while after it is written, so retry.
function Get-Sha256([string]$Path) {
    for ($i = 1; $i -le 30; $i++) {
        try { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash } catch { Start-Sleep -Seconds 1 }
    }
    return $null
}

function Get-BytesSha256([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '') } finally { $sha.Dispose() }
}

# Microsoft's .NET release feed publishes SHA-512 hashes, so downloads can be verified even though
# their version (and therefore their hash) is not pinned in components.json.
function Get-BytesSha512([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA512]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '') } finally { $sha.Dispose() }
}

function Get-BytesHash([byte[]]$Bytes, [string]$Algo) {
    if ($Algo -eq 'SHA-512') { return Get-BytesSha512 $Bytes }
    return Get-BytesSha256 $Bytes
}

# Deletes a file, retrying while an antivirus scanner or Explorer still holds it open (the finished
# installer is often still being scanned when the next build starts)
function Remove-WithRetry([string]$Path) {
    for ($i = 1; $i -le 10; $i++) {
        if (-not (Test-Path -LiteralPath $Path)) { return }
        try { Remove-Item -LiteralPath $Path -Force -ErrorAction Stop; return } catch { }
        if ($i -eq 1) { Write-Info "Waiting for $(Split-Path $Path -Leaf) to be released (antivirus scan?)..." }
        Start-Sleep -Seconds 1
    }
    # Still locked: a scanner can keep an installer open for a long time but still allow a rename,
    # so move it out of the way and delete it later (at the start of this or the next build).
    $aside = "$Path.old-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    try { Rename-Item -LiteralPath $Path -NewName (Split-Path $aside -Leaf) -Force -ErrorAction Stop } catch {
        Stop-Build "Could not replace $Path - close anything using it (antivirus scan, Explorer preview) and run the build again."
    }
    Write-Note "$(Split-Path $Path -Leaf) was still locked - renamed the old file to $(Split-Path $aside -Leaf); it is deleted once it is released"
    try { Remove-Item -LiteralPath $aside -Force -ErrorAction Stop } catch { }
}

# Deletes leftovers of an earlier build that were still locked back then
function Clear-OldOutput([string]$Dir) {
    foreach ($f in Get-ChildItem -LiteralPath $Dir -Filter '*.old-*' -File -ErrorAction SilentlyContinue) {
        try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop } catch { }
    }
}

# Reads a file, retrying while an antivirus scanner still holds it open
function Read-AllBytes([string]$Path) {
    for ($i = 1; $i -le 30; $i++) {
        try { return , [IO.File]::ReadAllBytes($Path) } catch { Start-Sleep -Seconds 1 }
    }
    return , [IO.File]::ReadAllBytes($Path)
}

# Returns the bytes of a download, verified against its SHA-256. Downloads are handled in memory so
# that an antivirus scan of the cached copy cannot block the build; build\cache is only a speed-up.
# NoCache: never write the archive to disk (some antivirus products flag files inside the dgVoodoo2 zip).
# NoStop: a download that fails or doesn't match returns $null with a warning instead of stopping the build (for a
# file with a stored copy to fall back on, see Get-StoredFile).
function Get-Download([string]$Url, [string]$FileName, [string]$Sha256, [bool]$NoCache, [string]$Sha512, [switch]$NoStop) {
    $path = Join-Path $CacheDir $FileName
    $want = $null
    $algo = 'SHA-256'
    if ($Sha512) { $want = $Sha512.ToUpper(); $algo = 'SHA-512' }
    elseif ($Sha256) { $want = $Sha256.ToUpper() }
    # A pinned download (with a hash) comes from build\cache when its copy there is right. An unpinned one (the
    # latest Visual C++ redistributable) is downloaded again for every build, so it is always the newest release;
    # its cached copy is only used when the download fails, for example offline (its signature is still checked).
    $cached = -not $NoCache -and (Test-Path -LiteralPath $path)
    if ($want -and $cached -and -not $Force) {
        $bytes = $null
        try { $bytes = Read-AllBytes $path } catch { }
        if ($bytes -and (Get-BytesHash $bytes $algo) -eq $want) { return , $bytes }
        Write-Note "$FileName in build\cache is unreadable or out of date - downloading it again"
    }
    Write-Info "Downloading $FileName"
    try {
        $client = New-Object Net.WebClient
        $client.Headers['User-Agent'] = 'BF1942-Installer-build'
        $bytes = $client.DownloadData($Url)
    } catch {
        if (-not $want -and $cached) {
            Write-Note "Download failed ($($_.Exception.Message)) - using $FileName from build\cache, from an earlier build"
            return , (Read-AllBytes $path)
        }
        if ($NoStop) { Write-Note "Download failed: $Url ($($_.Exception.Message))"; return $null }
        Stop-Build "Download failed: $Url`n       $($_.Exception.Message)"
    }
    if ($want) {
        $actual = Get-BytesHash $bytes $algo
        if ($actual -ne $want) {
            if ($NoStop) { Write-Note "$algo mismatch for $FileName (expected $want, got $actual)"; return $null }
            Stop-Build "$algo mismatch for $FileName`n       expected $want`n       got      $actual`n       The file on the server changed. Check the project page before updating components.json."
        }
    }
    if (-not $NoCache) {
        try { [IO.File]::WriteAllBytes($path, $bytes) } catch { Write-Note "Could not cache $FileName ($($_.Exception.Message))" }
    }
    return , $bytes
}

# Resolves the newest patch release of a .NET channel (e.g. 8.0) from Microsoft's release feed, so that
# every build ships the current security update instead of the version that happened to be pinned in
# components.json. The feed also publishes a SHA-512 per file, so an unpinned download is still verified.
# Returns $null if the feed cannot be read - the build then falls back to the pinned url/sha256.
function Resolve-DotnetRelease($Resolve) {
    $channel = $Resolve.channel      # '8.0' - never drifts to another major version
    $product = $Resolve.product      # 'windowsdesktop' (Desktop Runtime) or 'runtime'
    $rid     = $Resolve.rid          # 'win-x64'
    $feed    = "https://builds.dotnet.microsoft.com/dotnet/release-metadata/$channel/releases.json"
    try {
        $client = New-Object Net.WebClient
        $client.Headers['User-Agent'] = 'BF1942-Installer-build'
        $json = $client.DownloadString($feed) | ConvertFrom-Json
    } catch {
        Write-Note "Could not read the .NET $channel release feed ($($_.Exception.Message))"
        return $null
    }
    $release = @($json.releases | Where-Object { $_.'release-version' -eq $json.'latest-release' }) | Select-Object -First 1
    $prod = if ($release) { $release.$product } else { $null }
    $file = @($prod.files | Where-Object { $_.rid -eq $rid -and $_.name -like '*.exe' }) | Select-Object -First 1
    if (-not $file -or -not $file.url) {
        Write-Note "The .NET $channel release feed has no $product $rid installer"
        return $null
    }
    $eol = $null
    try { if ($json.'eol-date') { $eol = [datetime]::Parse($json.'eol-date') } } catch { }
    if ($eol) {
        $days = [int]($eol - (Get-Date).Date).TotalDays
        if ($days -lt 0)      { Write-Note ".NET $channel reached end of support on $($json.'eol-date') - it no longer gets security updates" }
        elseif ($days -le 90) { Write-Note ".NET $channel reaches end of support on $($json.'eol-date') ($days days)" }
    }
    return [pscustomobject]@{
        version  = $prod.version
        url      = $file.url
        fileName = ($file.url -split '/')[-1]
        sha512   = $file.hash
    }
}

# The latest release of a GitHub repository, as the GitHub API describes it. It is read once per build and
# repository; $null (noted once) when it can't be read.
function Get-GitHubLatest([string]$Repo) {
    if ($null -eq $script:GitHubReleases) { $script:GitHubReleases = @{} }
    if (-not $script:GitHubReleases.ContainsKey($Repo)) {
        $release = $null
        try {
            $client = New-Object Net.WebClient
            $client.Headers['User-Agent'] = 'BF1942-Installer-build'
            $client.Headers['Accept'] = 'application/vnd.github+json'
            $release = $client.DownloadString("https://api.github.com/repos/$Repo/releases/latest") | ConvertFrom-Json
        } catch {
            Write-Note "Could not read the latest release on $Repo ($($_.Exception.Message))"
        }
        # A failed read is remembered too, so the component's other files fall back without asking again
        $script:GitHubReleases[$Repo] = $release
    }
    return $script:GitHubReleases[$Repo]
}

# Resolves a file of the latest release of a GitHub repository ("githubLatest": "owner/repo", and "asset": the file's
# name in the release, or "assetPattern": a regular expression that exactly one of its files matches, for a file with
# the version in its name such as dgVoodoo2_87_6.zip), so every build ships that project's newest release.
# GitHub lists a SHA-256 ("digest") for each release file, so the download is still verified. The release is read
# once per repository. Every release of BF42++ reuses the same file names, so the cached copy gets the component's id
# and the release's tag in its name. The tag becomes the version, with a "v" in front when it has none (dgVoodoo2 tags
# some releases "2.87.6"). Returns $null (with a warning) when the release can't be read, lacks the file or lists no
# SHA-256 for it - the build then uses the stored copy (see Get-StoredFile).
function Resolve-GitHubRelease($Resolve, [string]$Id) {
    $repo = $Resolve.githubLatest
    $how = $Resolve.PSObject.Properties
    $release = Get-GitHubLatest $repo
    if (-not $release) { return $null }
    $tag = "$($release.tag_name)"
    if ($how['assetPattern'] -and $how['assetPattern'].Value) {
        $name = $Resolve.assetPattern
        $assets = @($release.assets | Where-Object { $_.name -match $name })
    } else {
        $name = $Resolve.asset
        $assets = @($release.assets | Where-Object { $_.name -eq $name })
    }
    if (-not $tag -or $assets.Count -ne 1 -or -not $assets[0].browser_download_url) {
        Write-Note "The latest release on $repo ($tag) has $(if ($assets.Count -gt 1) { 'more than one' } else { 'no' }) $name - see $($release.html_url)"
        return $null
    }
    $asset = $assets[0]
    if ($tag -match '^\d') { $tag = "v$tag" }
    if ("$($asset.digest)" -notmatch '^sha256:([0-9a-fA-F]{64})$') {
        Write-Note "GitHub lists no SHA-256 for $($asset.name) of $repo $tag, so it can't be checked - see $($release.html_url)"
        return $null
    }
    return [pscustomobject]@{
        version  = $tag
        url      = $asset.browser_download_url
        fileName = ("$Id-$tag-$($asset.name)" -replace '[\\/:*?"<>|]', '_')
        sha256   = $Matches[1].ToUpper()
    }
}

# True when $Bytes is a 32-bit (x86) Windows program file - the game is 32-bit, so a 64-bit DLL can't be used
function Test-X86Program([byte[]]$Bytes) {
    if ($Bytes.Length -lt 0x40 -or $Bytes[0] -ne 0x4D -or $Bytes[1] -ne 0x5A) { return $false }
    $pe = [BitConverter]::ToInt32($Bytes, 0x3C)
    if ($pe -lt 0 -or $pe + 6 -gt $Bytes.Length) { return $false }
    return [BitConverter]::ToUInt32($Bytes, $pe) -eq 0x4550 -and [BitConverter]::ToUInt16($Bytes, $pe + 4) -eq 0x14C
}

# The files a "githubLatest" zip or .tar.gz download takes out of the archive (the names of its "extract", in that order),
# read in memory, as an array of byte arrays in the same order. In a .tar.gz the names are relative to the archive's top
# folder (DXVK's has the version in its name). $null (with a warning) when the archive can't be opened or lacks one.
function Get-ArchiveEntries([byte[]]$Bytes, [string]$Name, [string]$Type, $Map) {
    $entries = @($Map.PSObject.Properties | ForEach-Object { $_.Name })
    $found = @{}
    try {
        if ($Type -eq 'tar.gz') {
            $found = Read-TarGzEntries $Bytes $entries
        } else {
            Add-Type -AssemblyName System.IO.Compression
            $zip = New-Object IO.Compression.ZipArchive (New-Object IO.MemoryStream (, $Bytes))
            try {
                foreach ($e in $entries) {
                    $entry = $zip.GetEntry($e)
                    if (-not $entry) { continue }
                    $out = New-Object IO.MemoryStream
                    $in = $entry.Open()
                    try { $in.CopyTo($out) } finally { $in.Dispose() }
                    $found[$e] = $out.ToArray()
                }
            } finally { $zip.Dispose() }
        }
    } catch {
        Write-Note "Could not open $Name ($($_.Exception.Message))"
        return $null
    }
    $files = @()
    foreach ($e in $entries) {
        if (-not $found.ContainsKey($e)) { Write-Note "'$e' was not found in $Name"; return $null }
        $files += , $found[$e]
    }
    return , $files
}

# Names of the files a "githubLatest" download keeps in its "stored" folder, in a fixed order: the files taken out of a
# zip or .tar.gz (the values of its "extract"), or the file's own name
function Get-StoredNames($Download) {
    if ($Download.type -in 'zip', 'tar.gz') { return @($Download.extract.PSObject.Properties | ForEach-Object { $_.Value }) }
    return @(Get-SaveName $Download)
}

# The stored copy of a "githubLatest" download: a folder in the repository ("stored", e.g. stored\bf42pp) with the
# files and version.txt (the release's tag, the repository and the SHA-256 of each file, one per line in the order of
# $Names). Every build that gets the latest release stores it there (Save-StoredFile); a build that can't uses this
# copy. Returns { version, files (byte arrays in the order of $Names), bytes (the first) }; stops the build when the
# copy is missing or isn't the files version.txt names.
function Get-StoredFile([string]$Folder, [string[]]$Names) {
    $info = Join-Path $Root (Join-Path $Folder 'version.txt')
    $missing = @($Names | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root (Join-Path $Folder $_))) })
    if ($missing.Count -or -not (Test-Path -LiteralPath $info)) {
        Stop-Build "The latest release could not be used, and $Folder has no stored copy ($($Names -join ', ') and version.txt).`n       Restore them with git, or build again with github.com reachable."
    }
    $lines = @(Get-Content -LiteralPath $info)
    if ($lines.Count -lt 2 + $Names.Count) { Stop-Build "$Folder\version.txt needs the release's tag, the repository and the SHA-256 of $($Names -join ', '), one per line. Restore it with git." }
    $files = @()
    for ($i = 0; $i -lt $Names.Count; $i++) {
        $bytes = Read-AllBytes (Join-Path $Root (Join-Path $Folder $Names[$i]))
        $hash = Get-BytesSha256 $bytes
        $want = $lines[2 + $i].Trim().ToUpper()
        if ($hash -ne $want) { Stop-Build "$(Join-Path $Folder $Names[$i]) is not the file its version.txt names (SHA-256 $hash, expected $want). Restore both with git." }
        $files += , $bytes
    }
    return [pscustomobject]@{ version = $lines[0].Trim(); files = $files; bytes = $files[0] }
}

# Stores the latest release's files as the copy to fall back on, when they aren't the stored one already. The new
# files show as changes in git, to be committed.
function Save-StoredFile([string]$Folder, [string[]]$Names, [string]$Version, [string]$Repo, [object[]]$Files) {
    $dir  = Join-Path $Root $Folder
    $info = Join-Path $dir 'version.txt'
    $lines = @($Version, "https://github.com/$Repo") + @($Files | ForEach-Object { Get-BytesSha256 $_ })
    $same = (Test-Path -LiteralPath $info) -and (@(Get-Content -LiteralPath $info) -join "`n") -eq ($lines -join "`n")
    for ($i = 0; $same -and $i -lt $Names.Count; $i++) {
        $path = Join-Path $dir $Names[$i]
        $same = (Test-Path -LiteralPath $path) -and (Get-BytesSha256 (Read-AllBytes $path)) -eq $lines[2 + $i]
    }
    if ($same) { return }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    for ($i = 0; $i -lt $Names.Count; $i++) { [IO.File]::WriteAllBytes((Join-Path $dir $Names[$i]), $Files[$i]) }
    [IO.File]::WriteAllLines($info, $lines, (New-Object Text.UTF8Encoding $false))
    Write-Note "Stored $($Names -join ', ') of $Version in $Folder as the copy to fall back on - commit them and version.txt there"
}

# Warns when a GitHub repository has published a newer release than the pinned version. The build still
# uses the pinned file - moving to a new release stays a deliberate change. A failed check never stops the build.
function Test-NewerRelease([string]$Name, [string]$Repo, [string]$Pinned) {
    try {
        $client = New-Object Net.WebClient
        $client.Headers['User-Agent'] = 'BF1942-Installer-build'
        $client.Headers['Accept'] = 'application/vnd.github+json'
        $latest = "$(($client.DownloadString("https://api.github.com/repos/$Repo/releases/latest") | ConvertFrom-Json).tag_name)"
    } catch {
        Write-Note "Could not check $Repo for a newer $Name release ($($_.Exception.Message))"
        return
    }
    $have = $Pinned.TrimStart('v'); $new = $latest.TrimStart('v')
    $a = $null; $b = $null
    $newer = if ([version]::TryParse($have, [ref]$a) -and [version]::TryParse($new, [ref]$b)) { $b -gt $a } else { $new -ne $have }
    if ($newer) { Write-Note "$Name $latest is available (this build uses $Pinned): https://github.com/$Repo/releases/latest" }
    else { Write-Info "  $Name $Pinned is the latest release on $Repo" }
}

# The version in a program file's version resource ("2, 0, 0, 32" becomes 2.0.0.32), or $null
function Get-FileVersionText([string]$Path) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return $null }
    $info = (Get-Item -LiteralPath $Path).VersionInfo
    $v = if ($info.ProductVersion) { $info.ProductVersion } else { $info.FileVersion }
    if (-not $v) { return $null }
    return (($v -replace ',\s*', '.') -split '[\s+]')[0]
}

# The version of every bundled component that has one, by the name the documents use for it (<span data-fill="name">
# in the guides in docs\manual, <!--v:name-->...<!--/v--> in the Markdown documents): the release this build resolved
# for the unpinned ones (or the stored copy it fell back on), the version in components.json for the pinned ones, the
# version resource of a bundled program, and the BF1942 Options release (git describe of its submodule). Without the
# leading "v"; a component without a version (or left out of this build) is left out.
function Get-Versions {
    $byId = @{}
    foreach ($c in @($script:manifest.components)) { $byId[$c.id] = $c }
    $ver = { param($id) if ($byId.ContainsKey($id) -and $byId[$id].version -and $byId[$id].version -ne 'latest') { "$($byId[$id].version)".TrimStart('v') } }
    $v = [ordered]@{
        'bf42pp'         = & $ver 'bf42pp'
        'dxvk'           = & $ver 'dxvk'
        'dxvk2'          = & $ver 'dxvk2'
        'dgvoodoo2'      = & $ver 'dgvoodoo2'
        'vulkancheck'    = if ($script:vkVersion) { "$script:vkVersion".TrimStart('v') } else { $null }
        'dsoal'          = Get-FileVersionText (Join-Path $Root 'components\hrtf\dsound_next.dll')
        'openalsoft'     = Get-FileVersionText (Join-Path $Root 'components\hrtf\dsoal-aldrv.dll')
        'vcredist'       = $null
        'dotnet'         = & $ver 'dotnet8'
        'borderless1942' = & $ver 'borderless1942'
        'datafield42'    = & $ver 'datafield42'
        'richpresence'   = & $ver 'richpresence'
        'punkbuster'     = Get-FileVersionText (Join-Path $Extras 'Punkbuster42\Punkbuster42.exe')
        'hiresui'        = $null
        'options'        = $null
        'inno'           = if (Get-InnoVersion) { "$(Get-InnoVersion)" } else { $null }
    }
    # The Visual C++ redistributable isn't pinned: its version is the one in the file this build downloaded
    if ($byId.ContainsKey('vcredist')) {
        $vc = @($byId['vcredist'].downloads | Where-Object { $_.type -eq 'file' }) | Select-Object -First 1
        if ($vc) { $v['vcredist'] = Get-FileVersionText (Join-Path $DepsDir "vcredist\$(Get-SaveName $vc)") }
    }
    # Higher resolution UI has its version in its name ("Higher resolution UI 0.1")
    $ui = @($script:manifest.extras | Where-Object { $_.id -eq 'hiresui' }) | Select-Object -First 1
    if ($ui -and "$($ui.name)" -match '(\d+(\.\d+)+)\s*$') { $v['hiresui'] = $Matches[1] }
    # BF1942 Options: the release tag of its repository (with the commits since, when the submodule is past it)
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $tag = & git -C (Join-Path $Root 'installer\BF1942Options') describe --tags 2>$null } finally { $ErrorActionPreference = $eap }
    if ($LASTEXITCODE -eq 0 -and $tag) { $v['options'] = "$tag".Trim() -replace '^v', '' }
    foreach ($k in @($v.Keys)) { if (-not $v[$k]) { $v.Remove($k) } }
    return $v
}

# Replaces every <span data-fill="name">...</span> in an HTML document with the value of that name (HTML-encoded),
# without the span; a name with no value keeps the text written in the span, with a warning. A <tr data-needs="name">
# row is left out when that name has no value.
function Expand-Fills([string]$Text, $Values, [string]$Label) {
    # A table row <tr data-needs="name"> (on one line) is left out when there is no version for that name: a component
    # this build left out
    $Text = [regex]::Replace($Text, '[ \t]*<tr data-needs="([a-z0-9-]+)">.*?</tr>\r?\n?', {
        param($m)
        if ($Values[$m.Groups[1].Value]) { return $m.Value -replace ' data-needs="[a-z0-9-]+"', '' }
        return ''
    })
    $missing = New-Object System.Collections.Generic.List[string]
    $Text = [regex]::Replace($Text, '<span data-fill="([a-z0-9-]+)">([^<]*)</span>', {
        param($m)
        $v = $Values[$m.Groups[1].Value]
        if ($v) { return [Net.WebUtility]::HtmlEncode($v) }
        $missing.Add($m.Groups[1].Value)
        return $m.Groups[2].Value
    })
    foreach ($name in ($missing | Select-Object -Unique)) { Write-Note "${Label}: no version for data-fill=""$name"" (left out of this build?) - the text written in the guide is used" }
    return $Text
}

# Brings the versions in the Markdown documents up to date: each <!--v:name-->...<!--/v--> (name in lower case; the
# documents write NAME when they describe the marker) gets the version of that component (Get-Versions). A changed file
# shows as a change in git, to be committed.
function Update-DocVersions($Values) {
    $utf8 = New-Object Text.UTF8Encoding $false
    foreach ($doc in 'README.md', 'docs\TECHNICAL.md', 'THIRD-PARTY-NOTICES.md') {
        $path = Join-Path $Root $doc
        if (-not (Test-Path -LiteralPath $path)) { continue }
        $text = [IO.File]::ReadAllText($path, $utf8)
        $missing = New-Object System.Collections.Generic.List[string]
        $new = [regex]::Replace($text, '<!--v:([a-z0-9-]+)-->(.*?)<!--/v-->', {
            param($m)
            $v = $Values[$m.Groups[1].Value]
            if ($v) { return "<!--v:$($m.Groups[1].Value)-->$v<!--/v-->" }
            $missing.Add($m.Groups[1].Value)
            return $m.Value
        })
        foreach ($name in ($missing | Select-Object -Unique)) { Write-Info "${doc}: no version for <!--v:$name--> in this build (left out?) - kept as it is" }
        if ($new -ne $text) {
            [IO.File]::WriteAllText($path, $new, $utf8)
            Write-Note "Updated the component versions in $doc - commit it"
        } else { Write-Info "$doc has the current versions" }
    }
}

# 7-Zip for -Package7z: an installed 7z.exe, or the standalone console build in build\tools.
function Find-SevenZip {
    $cmd = Get-Command '7z.exe' -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
    $candidates = New-Object System.Collections.Generic.List[string]
    foreach ($key in 'HKLM:\SOFTWARE\7-Zip', 'HKCU:\SOFTWARE\7-Zip') {
        if (Test-Path $key) {
            $path = (Get-ItemProperty $key).PSObject.Properties['Path']
            if ($path -and $path.Value) { $candidates.Add((Join-Path $path.Value '7z.exe')) }
        }
    }
    $candidates.Add((Join-Path $env:ProgramFiles '7-Zip\7z.exe'))
    if (${env:ProgramFiles(x86)}) { $candidates.Add((Join-Path ${env:ProgramFiles(x86)} '7-Zip\7z.exe')) }
    $candidates.Add((Join-Path $ToolsDir '7zr.exe'))
    foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    return $null
}

# Returns the 7-Zip to use, downloading the pinned standalone 7zr.exe ("tools" in components.json)
# when 7-Zip is not installed. 7zr.exe only handles .7z, which is all this build needs.
function Get-SevenZip($Manifest) {
    $found = Find-SevenZip
    if ($found) {
        $version = (& $found 2>&1 | Select-Object -First 2 | Where-Object { $_ -match '7-Zip' }) -replace '^\s*(7-Zip[^:]*).*$', '$1'
        Write-Good "+ $(if ($version) { $version.Trim() } else { '7-Zip' }) ($found)"
        return $found
    }
    $tool = @($Manifest.tools | Where-Object { $_.id -eq '7zr' }) | Select-Object -First 1
    if (-not $tool) { Stop-Build 'components.json has no "7zr" entry under "tools", so 7-Zip cannot be downloaded.' }
    New-Item -ItemType Directory -Force -Path $ToolsDir | Out-Null
    $out = Join-Path $ToolsDir $tool.fileName
    [IO.File]::WriteAllBytes($out, (Get-Download $tool.url $tool.fileName $tool.sha256 $false))
    Write-Good "+ $(Format-Credit $tool) (downloaded to build\tools - not part of your installer)"
    return $out
}

# Name of a "file" download in build\deps (and so in the installer): its "saveAs", or else its fileName
function Get-SaveName($Download) {
    $saveAs = $Download.PSObject.Properties['saveAs']
    if ($saveAs -and $saveAs.Value) { return $saveAs.Value }
    return $Download.fileName
}

function Expand-ZipEntries([byte[]]$Bytes, [string]$Name, $Map, [string]$Dest) {
    Add-Type -AssemblyName System.IO.Compression
    $zip = New-Object IO.Compression.ZipArchive (New-Object IO.MemoryStream (, $Bytes))
    try {
        foreach ($pair in $Map.PSObject.Properties) {
            $entry = $zip.GetEntry($pair.Name)
            if (-not $entry) { Stop-Build "'$($pair.Name)' was not found in $Name" }
            $in = $entry.Open()
            $fs = [IO.File]::Create((Join-Path $Dest $pair.Value))
            try { $in.CopyTo($fs) } finally { $fs.Dispose(); $in.Dispose() }
        }
    } finally { $zip.Dispose() }
}

function New-TempDir {
    $tmp = Join-Path $BuildDir ('tmp-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    return $tmp
}

function Expand-TarEntries([byte[]]$Bytes, [string]$Name, $Map, [string]$Dest) {
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (-not (Test-Path $tar)) { Stop-Build 'tar.exe was not found (it ships with Windows 10 1803 and newer).' }
    $tmp = New-TempDir
    try {
        $archive = Join-Path $tmp $Name
        [IO.File]::WriteAllBytes($archive, $Bytes)
        $names = @($Map.PSObject.Properties | ForEach-Object { $_.Name })
        & $tar -xzf $archive -C $tmp @names
        if ($LASTEXITCODE -ne 0) { Stop-Build "tar could not extract $Name" }
        foreach ($pair in $Map.PSObject.Properties) {
            Copy-Item -LiteralPath (Join-Path $tmp $pair.Name) -Destination (Join-Path $Dest $pair.Value)
        }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

# The files named in $Names, read from a .tar.gz in memory (never written to disk), as a hashtable name -> bytes. A name
# is relative to the archive's top folder (dxvk-3.2/x32/d3d8.dll is found as x32/d3d8.dll). Plain ustar/GNU entries are
# read; pax and GNU long-name headers are skipped with their data.
function Read-TarGzEntries([byte[]]$Bytes, [string[]]$Names) {
    $gz = New-Object IO.Compression.GZipStream ((New-Object IO.MemoryStream (, $Bytes)), [IO.Compression.CompressionMode]::Decompress)
    $tarStream = New-Object IO.MemoryStream
    try { $gz.CopyTo($tarStream) } finally { $gz.Dispose() }
    $tar = $tarStream.ToArray()
    $ascii = [Text.Encoding]::ASCII
    $found = @{}
    $pos = 0
    while ($pos + 512 -le $tar.Length) {
        if ($tar[$pos] -eq 0) { break }   # two empty blocks end the archive
        $name   = $ascii.GetString($tar, $pos, 100).Split([char]0)[0]
        $prefix = $ascii.GetString($tar, $pos + 345, 155).Split([char]0)[0]
        if ($ascii.GetString($tar, $pos + 257, 5) -eq 'ustar' -and $prefix) { $name = "$prefix/$name" }
        $sizeText = $ascii.GetString($tar, $pos + 124, 12).Split([char]0)[0].Trim()
        $size = if ($sizeText) { [Convert]::ToInt64($sizeText, 8) } else { 0 }
        $type = [char]$tar[$pos + 156]
        $data = $pos + 512
        if (($type -eq '0' -or $type -eq [char]0) -and $data + $size -le $tar.Length) {
            $rel = ($name -replace '^\./', '') -replace '^[^/]+/', ''
            if ($Names -contains $rel) {
                $file = New-Object byte[] $size
                [Array]::Copy($tar, $data, $file, 0, $size)
                $found[$rel] = $file
            }
        }
        $pos = $data + [long][Math]::Ceiling($size / 512) * 512
    }
    return $found
}

# The June 2010 DirectX redistributable is a self-extracting archive
function Expand-DirectXSfx([byte[]]$Bytes, [string]$Name, [string]$Dest) {
    $tmp = New-TempDir
    try {
        $sfx = Join-Path $tmp $Name
        [IO.File]::WriteAllBytes($sfx, $Bytes)
        $p = Start-Process -FilePath $sfx -ArgumentList @('/Q', ('/T:"' + $Dest + '"')) -Wait -PassThru
        if ($p.ExitCode -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $Dest 'DXSETUP.exe'))) {
            Stop-Build "Could not extract $Name (exit code $($p.ExitCode))"
        }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

# Uninstall keys of the Inno Setup major version this build uses (per-user and per-machine installs)
function Get-InnoKeys {
    $name = "Inno Setup $($script:InnoMajor)_is1"
    return @("HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$name",
             "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$name",
             "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\$name")
}

# Installed version from Apps & features (ISCC.exe has no version resource), or $null
function Get-InnoVersion {
    foreach ($key in Get-InnoKeys) {
        if (Test-Path $key) {
            $dv = (Get-ItemProperty $key).PSObject.Properties['DisplayVersion']
            if ($dv -and $dv.Value) { try { return [version]$dv.Value } catch { } }
        }
    }
    return $null
}

# ISCC.exe of the right major version. One found on PATH is only used when its banner shows that version.
function Find-Iscc {
    $candidates = New-Object System.Collections.Generic.List[string]
    foreach ($key in Get-InnoKeys) {
        if (Test-Path $key) {
            $loc = (Get-ItemProperty $key).PSObject.Properties['InstallLocation']
            if ($loc -and $loc.Value) { $candidates.Add((Join-Path $loc.Value 'ISCC.exe')) }
        }
    }
    $folder = "Inno Setup $($script:InnoMajor)\ISCC.exe"
    $candidates.Add((Join-Path $env:LOCALAPPDATA "Programs\$folder"))
    $candidates.Add((Join-Path $env:ProgramFiles $folder))
    if (${env:ProgramFiles(x86)}) { $candidates.Add((Join-Path ${env:ProgramFiles(x86)} $folder)) }
    foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($cmd -and ((& $cmd.Source '/?' 2>&1 | Select-Object -First 1) -match "Inno Setup $($script:InnoMajor) ")) { return $cmd.Source }
    return $null
}

# Installs Inno Setup with winget, or updates it to the latest release of the same major version.
# Returns $false when winget is missing or fails; the build then uses whatever is installed.
function Update-InnoSetup([bool]$Installed) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        Write-Note 'winget was not found - cannot install or update Inno Setup automatically'
        return $false
    }
    $verb = if ($Installed) { 'upgrade' } else { 'install' }
    Write-Info "$(if ($Installed) { 'Checking for an Inno Setup update' } else { 'Installing Inno Setup' }) with winget ($InnoWingetId)..."
    $ErrorActionPreference = 'Continue'
    $out = & winget $verb --id $InnoWingetId --exact --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Write-Log (@("    --- winget $verb output ---") + @($out | ForEach-Object { "    | $_" }) + @("    --- exit code $code ---"))
    # 0x8A15002B: no newer version available. 0x8A15002C: no applicable upgrade (e.g. a pinned package).
    if ($code -eq 0 -or $code -eq -1978335189 -or $code -eq -1978335188) { return $true }
    Write-Note "winget $verb failed (exit code $code) - see build\build.log"
    return $false
}

# ---------------------------------------------------------------------------------------------
# 1. Configuration
# ---------------------------------------------------------------------------------------------
Write-Step 'Configuration'
if (-not (Test-Path -LiteralPath $Config)) {
    Copy-Item -LiteralPath (Join-Path $Root 'config.example.json') -Destination $Config
    Write-Good "Created $(Split-Path $Config -Leaf) from config.example.json - edit it to customise your installer."
}
# UTF-8 (Windows PowerShell 5.1 would read a file without a BOM as ANSI and garble names like "Café")
try { $script:Cfg = Get-Content -LiteralPath $Config -Raw -Encoding UTF8 | ConvertFrom-Json }
catch { Stop-Build "$(Split-Path $Config -Leaf) is not valid JSON: $($_.Exception.Message)" }

# Every installer needs its own AppId, otherwise it would upgrade/uninstall someone else's install
$appId = "$(Get-Setting 'appId' '')".Trim('{', '}', ' ')
$parsed = [guid]::Empty
if (-not [guid]::TryParse($appId, [ref]$parsed)) {
    $appId = [guid]::NewGuid().ToString().ToUpper()
    $json = Get-Content -LiteralPath $Config -Raw -Encoding UTF8
    # Any value replaces the old one (also null or a number), so config.json never gets a second "appId"
    $appIdValue = '"appId"\s*:\s*("[^"]*"|null|true|false|-?[\d.eE+-]+)'
    if ($json -match $appIdValue) {
        $json = $json -replace $appIdValue, ('"appId": "' + $appId + '"')
    } else {
        $json = $json -replace '^\s*\{', ("{`r`n  `"appId`": `"$appId`",")
    }
    [IO.File]::WriteAllText($Config, $json)
    Write-Good "Generated a unique AppId for your installer: $appId (saved in config.json)"
}
$appId = $appId.ToUpper()

$exclude = @(Get-Setting 'exclude' @()) | ForEach-Object { "$_".ToLower() }

if (-not $GameDir) { $GameDir = Get-Setting 'gameDir' 'game' }
if (-not [IO.Path]::IsPathRooted($GameDir)) { $GameDir = Join-Path $Root $GameDir }
$GameDir = [IO.Path]::GetFullPath($GameDir)
$hasGame = Test-Path -LiteralPath (Join-Path $GameDir 'BF1942.exe')
if (-not $hasGame -and -not $Quick -and -not $DownloadOnly -and -not $Standalone) {
    Stop-Build "BF1942.exe was not found in '$GameDir'.`n       Copy your Battlefield 1942 folder to 'game\' in the repository, set ""gameDir"" in config.json,`n       or run: .\build.ps1 -GameDir ""C:\path\to\Battlefield 1942"""
}
if ($hasGame) {
    Write-Info "Game folder: $GameDir"
    foreach ($xp in 'xpack1', 'xpack2') {
        if (-not (Test-Path -LiteralPath (Join-Path $GameDir "Mods\$xp"))) {
            Write-Note "Mods\$xp is missing - The Road to Rome (xpack1) / Secret Weapons of WWII (xpack2) will not be included"
        }
    }
}

# ---------------------------------------------------------------------------------------------
# 2. Inno Setup
# ---------------------------------------------------------------------------------------------
# -Standalone builds no installer
if (-not $Standalone) {
Write-Step 'Inno Setup'
$iscc = Find-Iscc
$before = Get-InnoVersion
if (-not $NoInnoUpdate -and -not ($DownloadOnly -and -not $iscc)) {
    if (Update-InnoSetup ([bool]$iscc)) {
        $iscc = Find-Iscc
        $after = Get-InnoVersion
        if ($after -and $before -and $after -ne $before) { Write-Good "Updated Inno Setup $before to $after" }
        elseif ($after -and -not $before) { Write-Good "Installed Inno Setup $after" }
    }
}
if (-not $iscc -and -not $DownloadOnly) {
    Stop-Build "Inno Setup $InnoMajor was not found. Install it with:`n         winget install --id $InnoWingetId --exact`n       or download it from https://jrsoftware.org/isdl.php"
}
if ($iscc) {
    # (the Inno Setup script also refuses to compile on versions older than 7.0)
    $innoVersion = Get-InnoVersion
    if ($innoVersion -and $innoVersion -lt $MinInno) { Stop-Build "Inno Setup $innoVersion is too old - version $MinInno or newer is required." }
    Write-Info "Using Inno Setup $(if ($innoVersion) { $innoVersion } else { $InnoMajor }) ($iscc)"
}
}

# ---------------------------------------------------------------------------------------------
# 3. Components (downloaded)
# ---------------------------------------------------------------------------------------------
Write-Step 'Components'
$manifest = Get-Content -LiteralPath (Join-Path $Root 'components.json') -Raw -Encoding UTF8 | ConvertFrom-Json
New-Item -ItemType Directory -Force -Path $CacheDir, $DepsDir | Out-Null

# DXVK ("dxvk") is the latest release, like BF42++ and dgVoodoo2. DXVK 2.7.1 ("dxvk2") is for graphics cards whose driver
# can't run 3.x, the fallback for those cards - never build it with another version
foreach ($lock in @(, @('dxvk2', '2.7.1', 'it is the DXVK for graphics cards whose driver cannot run DXVK 3.x'))) {
    $dxvk = @($manifest.components | Where-Object { $_.id -eq $lock[0] })
    if ($dxvk.Count -ne 1 -or $dxvk[0].version.TrimStart('v') -ne $lock[1] -or
        @($dxvk[0].downloads | Where-Object { $_.url -notlike "*/v$($lock[1])/*" }).Count -gt 0) {
        Stop-Build "components.json must use DXVK $($lock[1]) for ""$($lock[0])"" - $($lock[2])."
    }
}

# An id that matches nothing (a typo, or a Setup component name such as "borderless") would ship the component anyway
# (a components.json without extras pipes $null, which ForEach-Object would still run once for)
$knownIds = @(@($manifest.components) + @($manifest.extras) | Where-Object { $_ } | ForEach-Object { $_.id.ToLower() })
$unknownIds = @($exclude | Where-Object { $knownIds -notcontains $_ })
if ($unknownIds.Count -gt 0) {
    Stop-Build ("config.json excludes $(($unknownIds | ForEach-Object { "'$_'" }) -join ', '), which is not a component or extra id.`n" +
                "       Use a list of ids from components.json: $($knownIds -join ', ')")
}

$included = @{}
foreach ($c in $manifest.components) {
    $dest = Join-Path $DepsDir $c.id
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    if ($exclude -contains $c.id.ToLower()) {
        if ($c.required) { Stop-Build "'$($c.id)' is required and cannot be excluded in config.json." }
        Write-Info "- $(Format-Credit $c): excluded in config.json"
        continue
    }
    New-Item -ItemType Directory -Path $dest | Out-Null
    $resolvedNote = ''
    foreach ($d in @($c.downloads)) {
        # "resolve" downloads are not pinned: their newest release is looked up at build time, in Microsoft's .NET
        # release feed ("channel") or on GitHub ("githubLatest")
        $resolve = $d.PSObject.Properties['resolve']
        $noCache = $false
        $cacheSetting = $d.PSObject.Properties['cache']
        if ($cacheSetting -and $cacheSetting.Value -eq $false) { $noCache = $true }
        $bytes = $null
        # A "githubLatest" zip or .tar.gz: the files of its "extract" are taken out in memory, and those are what is stored
        $extracted = $false
        if ($resolve -and $resolve.Value) {
            $how = $resolve.Value.PSObject.Properties
            $latest = $null
            if ($how['githubLatest'] -and $how['githubLatest'].Value) {
                # The latest release, or the copy the last build that got one stored in the repository ("stored")
                $repo = $resolve.Value.githubLatest
                $stored = $d.PSObject.Properties['stored']
                if (-not $stored -or -not $stored.Value) { Stop-Build "The ""githubLatest"" download of $($c.id) in components.json needs ""stored"" (a folder for the copy to fall back on)." }
                if ($d.type -notin 'file', 'zip', 'tar.gz') { Stop-Build "The ""githubLatest"" download of $($c.id) in components.json must be a ""file"", a ""zip"" or a ""tar.gz""." }
                if ($d.type -ne 'file' -and @($d.extract.PSObject.Properties).Count -lt 1) { Stop-Build "The ""githubLatest"" $($d.type) of $($c.id) in components.json must ""extract"" at least one file." }
                # An archive is never cached or written to disk (some antivirus products flag files inside dgVoodoo2's zip)
                if ($d.type -ne 'file') { $noCache = $true }
                $storedNames = @(Get-StoredNames $d)
                $files = $null
                $latest = Resolve-GitHubRelease $resolve.Value $c.id
                if ($latest) { $bytes = Get-Download $latest.url $latest.fileName $latest.sha256 $noCache $null -NoStop }
                # (assigned inside the branches: an "if" used as a value would unroll the array of byte arrays)
                if ($bytes -and $d.type -eq 'file') { $files = @(, $bytes) }
                elseif ($bytes) { $files = Get-ArchiveEntries $bytes $latest.fileName $d.type $d.extract }
                for ($i = 0; $files -and $i -lt $files.Count; $i++) {
                    if (-not (Test-X86Program $files[$i])) {
                        Write-Note "$($storedNames[$i]) of $($c.name) $($latest.version) is not a 32-bit Windows program file"
                        $files = $null
                    }
                }
                $extracted = $d.type -ne 'file'
                if ($files) {
                    $c.version = $latest.version
                    $resolvedNote = "latest release on $repo, SHA-256 from GitHub"
                    Save-StoredFile $stored.Value $storedNames $latest.version $repo $files
                } else {
                    $copy = Get-StoredFile $stored.Value $storedNames
                    $files = $copy.files
                    $c.version = $copy.version
                    $resolvedNote = "stored in $($stored.Value) - the latest release on $repo could not be used"
                    Write-Note "Using $($c.name) $($copy.version), stored in $($stored.Value), instead of the latest release"
                }
                $bytes = $files[0]
                $latest = $true
            } elseif ($how['channel'] -and $how['channel'].Value) {
                $latest = Resolve-DotnetRelease $resolve.Value
                if ($latest) {
                    $d.url      = $latest.url
                    $d.fileName = $latest.fileName
                    $d.sha256   = $null
                    $d | Add-Member -NotePropertyName sha512 -NotePropertyValue $latest.sha512 -Force
                    $c.version  = $latest.version
                    $resolvedNote = "latest $($resolve.Value.channel) release, SHA-512 from Microsoft's release feed"
                }
            } else {
                Stop-Build "The ""resolve"" block of $($c.id) in components.json needs ""channel"" (.NET) or ""githubLatest"" (GitHub)."
            }
            if (-not $latest) { Write-Note "Falling back to the version pinned in components.json ($($c.version))" }
        }
        if ($null -eq $bytes) { $bytes = Get-Download $d.url $d.fileName $d.sha256 $noCache $d.sha512 }
        if ($extracted) {
            for ($i = 0; $i -lt $storedNames.Count; $i++) { [IO.File]::WriteAllBytes((Join-Path $dest $storedNames[$i]), $files[$i]) }
            continue
        }
        switch ($d.type) {
            'file' {
                # "saveAs": the file's name in the game folder, when its cached copy has another one (BF42++'s
                # dsound.dll is cached with the release's tag in its name, as every release reuses the name)
                $out = Join-Path $dest (Get-SaveName $d)
                [IO.File]::WriteAllBytes($out, $bytes)
                # Unpinned downloads (e.g. the latest VC++ redistributable) must carry a valid signature instead
                $signer = $d.PSObject.Properties['signedBy']
                if ($signer -and $signer.Value) {
                    $sig = Get-AuthenticodeSignature -LiteralPath $out
                    # The name can be the common name (VC++: CN=Microsoft Corporation) or the
                    # organisation (.NET: CN=.NET, O=Microsoft Corporation)
                    $subject = "$($sig.SignerCertificate.Subject),"
                    if ($sig.Status -ne 'Valid' -or ($subject -notlike "*CN=$($signer.Value),*" -and $subject -notlike "*O=$($signer.Value),*")) {
                        Remove-Item -LiteralPath (Join-Path $CacheDir $d.fileName) -Force -ErrorAction SilentlyContinue
                        Stop-Build "$($d.fileName) is not validly signed by $($signer.Value) (status: $($sig.Status))."
                    }
                }
            }
            'zip'         { Expand-ZipEntries $bytes $d.fileName $d.extract $dest }
            'tar.gz'      { Expand-TarEntries $bytes $d.fileName $d.extract $dest }
            'directx-sfx' { Expand-DirectXSfx $bytes $d.fileName $dest }
            default       { Stop-Build "Unknown download type '$($d.type)' for $($c.id) in components.json" }
        }
    }
    # Tracked files for this component (configs, bundled LGPL binaries) - components\<id>\
    $overlay = Join-Path $Root "components\$($c.id)"
    if (Test-Path -LiteralPath $overlay) { Get-ChildItem -LiteralPath $overlay | Copy-Item -Destination $dest -Recurse -Force }
    $included[$c.id] = $c
    $pin = ''
    if ($resolvedNote) { $pin = " ($resolvedNote)" }
    elseif (@($c.downloads).Count -gt 0 -and -not (@($c.downloads) | Where-Object { $_.sha256 -or $_.sha512 })) { $pin = ' (not pinned - signature verified)' }
    Write-Good "+ $(Format-Credit $c)$pin"
    # "checkLatest": a GitHub owner/repo whose newest release is compared with the pinned version
    $check = $c.PSObject.Properties['checkLatest']
    if ($check -and $check.Value) { Test-NewerRelease $c.name $check.Value $c.version }
}
# VulkanCheck's DXVK 3.x checks follow the adapter checks of this DXVK release (src/dxvk/dxvk_device_info.cpp). A newer
# major or minor release may check for more: compare them, update VulkanCheck, test the game, then raise this.
$DxvkCheckedWith = [version]'3.2'
if ($included.ContainsKey('dxvk')) {
    $dxvkVer = [version](("$($included['dxvk'].version)".TrimStart('v') -split '[^\d.]')[0] + '.0')
    if ((New-Object Version $dxvkVer.Major, $dxvkVer.Minor) -gt $DxvkCheckedWith) {
        Write-Note "DXVK $($included['dxvk'].version) is newer than DXVK $DxvkCheckedWith, which VulkanCheck's checks follow. Compare DXVK's src/dxvk/dxvk_device_info.cpp with VulkanCheck and test the game before releasing; then raise `$DxvkCheckedWith in build.ps1."
    }
}
foreach ($c in $included.Values) {
    foreach ($r in @($c.PSObject.Properties['requires'] | ForEach-Object { $_.Value })) {
        if ($r -and -not $included.ContainsKey($r)) { Stop-Build "'$($c.id)' needs '$r', which is excluded in config.json." }
    }
}

# ---------------------------------------------------------------------------------------------
# 4. Extras (optional files with no official download, kept in extras)
# ---------------------------------------------------------------------------------------------
Write-Step 'Extras (optional, from the extras\ folder)'
$extrasFound = @{}
foreach ($e in $manifest.extras) {
    $path = Join-Path $Extras $e.path
    if ($exclude -contains $e.id.ToLower()) { Write-Info "- $(Format-Credit $e): excluded in config.json"; continue }
    if (-not (Test-Path -LiteralPath $path)) { Write-Info "- $(Format-Credit $e): not found (extras\$($e.path))"; continue }
    $extrasFound[$e.id] = $e
    if ($e.sha256 -and (Get-Sha256 $path) -ne $e.sha256.ToUpper()) {
        Write-Note "$(Format-Credit $e): extras\$($e.path) is not the tested version (SHA-256 differs) - it will still be included"
    } else {
        Write-Good "+ $(Format-Credit $e)"
    }
}

# ---------------------------------------------------------------------------------------------
# 4b. 7-Zip (-Package7z only; looked up now so a long build cannot fail at the very last step)
# ---------------------------------------------------------------------------------------------
$sevenZip = $null
if ($Package7z -and -not $DownloadOnly) {
    Write-Step '7-Zip (-Package7z)'
    $sevenZip = Get-SevenZip $manifest
}

# ---------------------------------------------------------------------------------------------
# 5. VulkanCheck helper
# ---------------------------------------------------------------------------------------------
Write-Step 'VulkanCheck helper (the latest release on GitHub, or the copy stored in stored\vulkancheck)'
# VulkanCheck.exe is built in its own repository (github.com/AnomalousNicole/VulkanCheck). Every build ships its latest
# release, checked against the SHA-256 GitHub lists, and stores it in stored\vulkancheck as the copy to fall back on.
$vkRepo = 'AnomalousNicole/VulkanCheck'
$vkExe = Join-Path $BuildDir 'VulkanCheck.exe'
$vkBytes = $null
$vkLatest = Resolve-GitHubRelease ([pscustomobject]@{ githubLatest = $vkRepo; asset = 'VulkanCheck.exe' }) 'vulkancheck'
if ($vkLatest) { $vkBytes = Get-Download $vkLatest.url $vkLatest.fileName $vkLatest.sha256 $false $null -NoStop }
if ($vkBytes -and -not (Test-X86Program $vkBytes)) {
    Write-Note "VulkanCheck.exe of $($vkLatest.version) is not a 32-bit Windows program file"
    $vkBytes = $null
}
if ($vkBytes) {
    $vkVersion = $vkLatest.version
    Save-StoredFile 'stored\vulkancheck' @('VulkanCheck.exe') $vkVersion $vkRepo @(, $vkBytes)
    Write-Good "+ VulkanCheck $vkVersion (latest release on $vkRepo, SHA-256 from GitHub)"
} else {
    $copy = Get-StoredFile 'stored\vulkancheck' @('VulkanCheck.exe')
    $vkBytes = $copy.bytes
    $vkVersion = $copy.version
    Write-Note "Using VulkanCheck $vkVersion, stored in stored\vulkancheck, instead of the latest release"
}
[IO.File]::WriteAllBytes($vkExe, $vkBytes)

# Setup and BF1942 Options run VulkanCheck with --dxvk2, which came with 1.4. An older one ignores it and answers for
# DXVK 2.7.1, so its "0" would put DXVK 3.x on graphics cards that can't run it (AMD RX 400/500, RX Vega)
$vkInfo = (Get-Item -LiteralPath $vkExe).VersionInfo
if ((New-Object Version $vkInfo.FileMajorPart, $vkInfo.FileMinorPart) -lt [version]'1.4') {
    Stop-Build "VulkanCheck $vkVersion is too old: DXVK 3.x needs VulkanCheck 1.4 or later (--dxvk2). Release VulkanCheck 1.4 first (build.ps1 -Release in github.com/AnomalousNicole/VulkanCheck)."
}

# ---------------------------------------------------------------------------------------------
# 5b. Component versions in the documents
# ---------------------------------------------------------------------------------------------
Write-Step 'Component versions in README.md, docs\TECHNICAL.md and THIRD-PARTY-NOTICES.md'
$docVersions = Get-Versions
Update-DocVersions $docVersions

# ---------------------------------------------------------------------------------------------
# 6. build\generated.iss (settings + versions for the Inno Setup script)
# ---------------------------------------------------------------------------------------------
Write-Step 'Writing build\generated.iss'
$serverAddress = "$(Get-Setting 'serverAddress' '')".Trim()
$serverName = ConvertTo-IssText (Get-Setting 'serverShortcutName' 'Battlefield 1942 - Join Server')
$serverName = ($serverName -replace '[\\/:*?"<>|]', '').Trim()
$outputDir = Join-Path $Root 'output'
Clear-OldOutput $outputDir

# Built in step 6b, after this file is written
$ManualDir  = Join-Path $BuildDir 'manual'
$OptionsDir = Join-Path $BuildDir 'options'

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('; Generated by build.ps1 - do not edit. Change config.json / components.json instead.')
function Add-Define([string]$Name, $Value) {
    if ($Value -is [bool]) { $Value = [int]$Value }
    if ($Value -is [int]) { $lines.Add("#define $Name $Value") } else { $lines.Add("#define $Name ""$Value""") }
}
Add-Define 'GameDir'         $GameDir
Add-Define 'ManualDir'       $ManualDir
Add-Define 'OptionsDir'      $OptionsDir
Add-Define 'Deps'            $DepsDir
Add-Define 'Extras'          $Extras
Add-Define 'BuildDir'        $BuildDir
Add-Define 'OutputDir'       $outputDir
Add-Define 'AppIdGuid'       $appId
Add-Define 'AppName'         (ConvertTo-IssText (Get-Setting 'appName' 'Battlefield 1942 & Expansions'))
Add-Define 'InstallerTitle'  (ConvertTo-IssText (Get-Setting 'installerTitle' 'BF1942 & Expansions Installer'))
Add-Define 'CreatedBy'       (ConvertTo-IssText (Get-Setting 'createdBy' ''))
Add-Define 'AppPublisher'    (ConvertTo-IssText (Get-Setting 'appPublisher' 'BF1942 Community'))
Add-Define 'OutputBase'      ((Get-Setting 'outputBaseFilename' 'BF1942_Expansions_Setup') -replace '[\\/:*?"<>|]', '_')
Add-Define 'DefaultDir'      (ConvertTo-IssText (Get-Setting 'defaultInstallDir' '{sd}\EA Games\Battlefield 1942'))
Add-Define 'AppendEAGames'   ([bool](Get-Setting 'appendEAGamesFolder' $true))
Add-Define 'GenerateSerial'  ([bool](Get-Setting 'generateSerial' $true))
Add-Define 'StateKey'        (ConvertTo-IssText (Get-Setting 'registryStateKey' 'SOFTWARE\BF1942 Installer'))
$compression = Get-Setting 'compression' 'lzma2/ultra64'
Add-Define 'Compression'     $compression
# LZMA2 compresses 256 MB blocks in parallel; each block thread uses 2 CPU threads and about 1.3 GB of RAM.
# -Smallest compresses one stream with a 1 GB dictionary instead (the most a 32-bit Setup supports).
$freeGB = [math]::Floor((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory * 1KB / 1GB)
if ($Smallest -and $compression -notmatch '^lzma') { Stop-Build "-Smallest needs an lzma or lzma2 compression setting (config.json has ""$compression"")." }
if ($Smallest) {
    $lzmaThreads = 1
    $lzmaDict = 1048576
    $compressionInfo = 'one stream with a 1 GB dictionary (-Smallest, about 16 minutes for a full build)'
    if ($freeGB -lt 12) { Write-Note "-Smallest needs about 12 GB of free RAM ($freeGB GB free) - the build may run out of memory" }
} else {
    $lzmaThreads = [int][math]::Max(1, [math]::Min([math]::Min([Environment]::ProcessorCount, [math]::Floor($freeGB / 1.5)), 32))
    $lzmaDict = 0
    $compressionInfo = "$lzmaThreads parallel blocks ($([Environment]::ProcessorCount) CPU threads, $freeGB GB RAM free)"
}
Add-Define 'LzmaThreads'     $lzmaThreads
Add-Define 'LzmaDict'        $lzmaDict
Add-Define 'ServerAddress'   $serverAddress
Add-Define 'ServerName'      $serverName
$icon = Join-Path $GameDir 'bf1942.ico'
if (Test-Path -LiteralPath $icon) { Add-Define 'GameIcon' $icon } else { Add-Define 'GameIcon' '' }

# Welcome/Finish page artwork: branding\WizardImage100.bmp (+ optional 125..250 for high DPI)
$images = @(100, 125, 150, 175, 200, 225, 250 | ForEach-Object { Join-Path $Root "branding\WizardImage$_.bmp" } | Where-Object { Test-Path -LiteralPath $_ })
Add-Define 'WizardImages' ($images -join ',')
if ($images.Count) { Write-Info "Using $($images.Count) wizard image(s) from branding\" }

foreach ($c in $manifest.components) {
    $id = $c.id
    Add-Define "Has_$id" ([bool]$included.ContainsKey($id))
    Add-Define "Ver_$id" $c.version
    Add-Define "Url_$id" $c.homepage
    $first = @($c.downloads) | Where-Object { $_.type -eq 'file' } | Select-Object -First 1
    if ($first) { Add-Define "File_$id" (Get-SaveName $first) } else { Add-Define "File_$id" '' }
}
foreach ($e in $manifest.extras) { Add-Define "Has_$($e.id)" ([bool]$extrasFound.ContainsKey($e.id)) }

# The versions of the fixes, which BF1942 Options shows. Setup puts this file in {app}\Options, the library, and a
# standalone BF1942 Options (-Standalone) has it in its own library. A newer standalone copy compares them with a game
# folder's to offer its newer releases (Update): Borderless1942's only when the build included it.
$versionsFile = Join-Path $BuildDir 'versions.json'
$versions = [ordered]@{}
foreach ($v in @(@('VerBF42PP', 'bf42pp'), @('VerDXVK', 'dxvk'), @('VerDXVK2', 'dxvk2'), @('VerDgVoodoo2', 'dgvoodoo2'), @('VerBorderless1942', 'borderless1942'))) {
    if ($v[1] -eq 'borderless1942' -and -not $included.ContainsKey('borderless1942')) { continue }
    $versions[$v[0]] = [string](@($manifest.components | Where-Object { $_.id -eq $v[1] })[0].version)
}
[IO.File]::WriteAllText($versionsFile, ($versions | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))

# The installers of the separate programs, which Setup keeps in {app}\Options\Programs (and a standalone BF1942
# Options in Library\Programs, which Set up copies there), so BF1942 Options can add and remove them in any game
# folder, also ones not picked during install. programs.json names each one's file and version; a program the build
# left out isn't in it. Microsoft's runtimes aren't kept: only a standalone copy brings them.
$libraryPrograms = [ordered]@{}
foreach ($id in 'datafield42', 'richpresence') {
    if (-not $included.ContainsKey($id)) { continue }
    $file = Get-SaveName (@($included[$id].downloads | Where-Object { $_.type -eq 'file' })[0])
    $libraryPrograms[$id] = [ordered]@{ file = $file; version = [string]$included[$id].version; source = (Join-Path $DepsDir "$id\$file") }
}
if ($extrasFound.ContainsKey('punkbuster42')) {
    $libraryPrograms['punkbuster42'] = [ordered]@{ file = 'Punkbuster42.exe'; version = ''; source = (Join-Path $Extras 'Punkbuster42\Punkbuster42.exe') }
}
function Write-ProgramsJson([string]$Path, $Programs) {
    $json = [ordered]@{}
    foreach ($id in $Programs.Keys) { $json[$id] = [ordered]@{ file = $Programs[$id].file; version = $Programs[$id].version } }
    [IO.File]::WriteAllText($Path, ($json | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
}
Write-ProgramsJson (Join-Path $BuildDir 'programs.json') $libraryPrograms

$generated = Join-Path $BuildDir 'generated.iss'
[IO.File]::WriteAllLines($generated, $lines, (New-Object Text.UTF8Encoding $true))
Write-Good 'Done'

if ($DownloadOnly) {
    Write-Host "`nComponents are ready in build\deps. Run .\build.ps1 again without -DownloadOnly to compile." -ForegroundColor Green
    Write-Log @('', 'Components are ready in build\deps (-DownloadOnly).')
    exit 0
}

# ---------------------------------------------------------------------------------------------
# 6b. Troubleshooting guide and BF1942 Options
# ---------------------------------------------------------------------------------------------
# Every .html in docs\manual is printed to a PDF of the same name in build\manual, which Setup installs in the
# game's manual folder. Microsoft Edge comes with every Windows 10 and 11 PC; it runs headless with a profile
# of its own, so the build works while Edge is open and never touches the user's profile.
# The guides are written for the installer, so a standalone BF1942 Options goes without them
if (-not $Standalone) {
Write-Step 'Guides for the manual folder (docs\manual, printed to PDF with Microsoft Edge)'
$edge = @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs')) | Where-Object { $_ } |
    ForEach-Object { Join-Path $_ 'Microsoft\Edge\Application\msedge.exe' } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $edge) { Stop-Build 'Microsoft Edge was not found - it is needed to print the guides in docs\manual to PDF.' }
New-Item -ItemType Directory -Force -Path $ManualDir | Out-Null
Get-ChildItem -LiteralPath $ManualDir -Filter '*.pdf' | Remove-Item -Force
# Each page's <span data-fill="name"> gets the version of that component in this build (Get-Versions), in a copy in
# build\manual-html that Edge prints
$manualHtml = Join-Path $BuildDir 'manual-html'
if (Test-Path -LiteralPath $manualHtml) { Remove-Item -LiteralPath $manualHtml -Recurse -Force }
New-Item -ItemType Directory -Force -Path $manualHtml | Out-Null
foreach ($page in Get-ChildItem -LiteralPath (Join-Path $Root 'docs\manual') -Filter '*.html') {
    $pdf = Join-Path $ManualDir ([IO.Path]::ChangeExtension($page.Name, '.pdf'))
    $copy = Join-Path $manualHtml $page.Name
    $utf8 = New-Object Text.UTF8Encoding $false
    [IO.File]::WriteAllText($copy, (Expand-Fills ([IO.File]::ReadAllText($page.FullName, $utf8)) $docVersions $page.Name), $utf8)
    $edgeArgs = '--headless --disable-gpu --no-first-run --no-pdf-header-footer --user-data-dir="{0}" --print-to-pdf="{1}" "{2}"' -f (Join-Path $BuildDir 'edge-profile'), $pdf, ([Uri]$copy).AbsoluteUri
    Start-Process -FilePath $edge -ArgumentList $edgeArgs -Wait -WindowStyle Hidden
    if (-not (Test-Path -LiteralPath $pdf) -or (Get-Item -LiteralPath $pdf).Length -eq 0) { Stop-Build "Edge did not print $($page.Name) to PDF." }
    Write-Good ("{0} ({1:N0} KB)" -f [IO.Path]::GetFileName($pdf), ((Get-Item -LiteralPath $pdf).Length / 1KB))
}
}

# BF1942 Options is published self-contained (.NET and the Windows App SDK inside its folder) and trimmed.
# options.json tells it what this installer was built with; cover.bmp is the welcome-page art, if any.
Write-Step 'BF1942 Options (WinUI app, published with the .NET 11 SDK)'
$sdks = @()
if (Get-Command dotnet.exe -ErrorAction SilentlyContinue) {
    # Windows PowerShell 5.1 turns anything dotnet writes to stderr into a stopping error here
    $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $sdks = @(& dotnet.exe --list-sdks 2>$null) } finally { $ErrorActionPreference = $eap }
}
if (-not ($sdks | Where-Object { $_ -like '11.*' })) {
    Stop-Build ".NET SDK 11 was not found - it is needed to build BF1942 Options. Install it with:`n         winget install --id Microsoft.DotNet.SDK.11 --exact"
}
# The app's source is a git submodule (BF1942-Installer-Options); a clone without --recurse-submodules leaves
# the folder empty, so it is fetched here
$optionsProject = Join-Path $Root 'installer\BF1942Options\BF1942Options.csproj'
if (-not (Test-Path -LiteralPath $optionsProject)) {
    Write-Info 'Fetching the BF1942 Options source (git submodule)...'
    $ErrorActionPreference = 'Continue'
    & git -C $Root submodule update --init 2>&1 | ForEach-Object { Write-Info "| $_" }
    $ErrorActionPreference = 'Stop'
    if (-not (Test-Path -LiteralPath $optionsProject)) {
        Stop-Build "The BF1942 Options source is missing (installer\BF1942Options is a git submodule).`n       In a git clone, run: git submodule update --init`n       A ZIP download from GitHub leaves it empty - clone the repository with git --recurse-submodules instead."
    }
}
Test-MasterServerPatch (Join-Path $Root 'components\master_server_patch') (Join-Path (Split-Path $optionsProject) 'MasterServerPatch.cs')
if (Test-Path -LiteralPath $OptionsDir) { Remove-Item -LiteralPath $OptionsDir -Recurse -Force }
# A clean publish every time: an incremental one can keep a stale BF1942 Options.deps.json that misses an
# assembly new code needs (System.Text.RegularExpressions once), and the app then fails to start reading
foreach ($dir in 'obj', 'bin') {
    $stale = Join-Path (Split-Path $optionsProject) $dir
    if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
}
$ErrorActionPreference = 'Continue'
# The game's icon for the app, when there is one (a -Quick build can run without the game folder)
$iconArg = @(if (Test-Path -LiteralPath $icon) { "-p:GameIcon=$icon" })
$out = & dotnet.exe publish $optionsProject -c Release -o $OptionsDir --nologo @iconArg 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
if ($code -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $OptionsDir 'BF1942 Options.exe'))) {
    $out | Select-Object -Last 25 | ForEach-Object { Write-Host "    $_" }
    Stop-Build "BF1942 Options could not be built (dotnet publish exit code $code). See the messages above."
}
$optionsSettings = [ordered]@{
    stateKey       = ConvertTo-IssText (Get-Setting 'registryStateKey' 'SOFTWARE\BF1942 Installer')
    generateSerial = [bool](Get-Setting 'generateSerial' $true)
    serverShortcut = $(if ($serverAddress) { $serverName } else { '' })
    serverAddress  = $serverAddress
    discordUrl     = [string](Get-Setting 'discordUrl' '')
    # The separate programs this installer can add, for BF1942 Options' note (none in the build: no note)
    separatePrograms = @(@(@('datafield42', 'DataField42'), @('richpresence', 'Battlefield Rich Presence'), @('punkbuster42', 'PunkBuster')) |
        Where-Object { $included.ContainsKey($_[0]) -or $extrasFound.ContainsKey($_[0]) } | ForEach-Object { $_[1] })
}
[IO.File]::WriteAllText((Join-Path $OptionsDir 'options.json'), ($optionsSettings | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
if ($images.Count) { Copy-Item -LiteralPath $images[-1] -Destination (Join-Path $OptionsDir 'cover.bmp') }
$optionsFiles = @(Get-ChildItem -LiteralPath $OptionsDir -Recurse -File)
Write-Good ("BF1942 Options.exe and {0} supporting files ({1:N0} MB)" -f ($optionsFiles.Count - 1), (($optionsFiles | Measure-Object Length -Sum).Sum / 1MB))

# ---------------------------------------------------------------------------------------------
# 6c. BF1942 Options on its own (-Standalone)
# ---------------------------------------------------------------------------------------------
# The app with the library Setup keeps in {app}\Options (the same folders as in the .iss) in Library next to the
# exe. The app copies it to Options in any Battlefield 1942 folder the player sets up. Without a game folder
# (-GameDir or "gameDir"), the library has no Originals, and the app keeps the set-up folder's own menu.rfa and
# Battle_of_Britain.rfa then - so the extras that replace them can't be turned off where they already were on.
if ($Standalone) {
    Write-Step 'BF1942 Options on its own (-Standalone)'
    $standaloneRoot = Join-Path $BuildDir 'standalone'
    $standaloneDir = Join-Path $standaloneRoot 'BF1942 Options'
    if (Test-Path -LiteralPath $standaloneRoot) { Remove-Item -LiteralPath $standaloneRoot -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $standaloneDir | Out-Null
    Copy-Item -Path (Join-Path $OptionsDir '*') -Destination $standaloneDir -Recurse
    # A state key of its own, so it never mixes with an installer's on the same PC. It adds the separate programs
    # itself (its Programs/Extras tab), so the note that says to run the installer again goes.
    $optionsSettings.stateKey = 'SOFTWARE\BF1942 Options'
    $optionsSettings.separatePrograms = @()
    [IO.File]::WriteAllText((Join-Path $standaloneDir 'options.json'), ($optionsSettings | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))

    $library = Join-Path $standaloneDir 'Library'
    function Add-ToLibrary([string]$Folder, [string[]]$Files) {
        $dest = Join-Path $library $Folder
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        foreach ($f in $Files) { Copy-Item -LiteralPath $f -Destination $dest }
    }
    function Get-DepFiles([string]$Id, [string]$Exclude) {
        return @(Get-ChildItem -LiteralPath (Join-Path $DepsDir $Id) -File | Where-Object { -not $Exclude -or $_.Name -notlike $Exclude } | ForEach-Object { $_.FullName })
    }
    # With its subfolders, the same as the game's
    New-Item -ItemType Directory -Force -Path $library | Out-Null
    Copy-Item -LiteralPath (Join-Path $DepsDir 'master_server_patch') -Destination (Join-Path $library 'Master server patch') -Recurse
    Add-ToLibrary 'BF42++'    (Get-DepFiles 'bf42pp')
    Add-ToLibrary 'DSOAL'     (Get-DepFiles 'hrtf' '*.txt')
    Add-ToLibrary 'DXVK'      (Get-DepFiles 'dxvk')
    # DXVK 2.7.1 uses DXVK 3.x's dxvk.conf (2.7.1 ignores the options it doesn't know)
    Add-ToLibrary 'DXVK2'     (@(Get-DepFiles 'dxvk2') + @(Join-Path $DepsDir 'dxvk\dxvk.conf'))
    Add-ToLibrary 'dgVoodoo2' (Get-DepFiles 'dgvoodoo2')
    if ($included.ContainsKey('borderless1942')) { Add-ToLibrary 'Borderless1942' (Join-Path $DepsDir 'borderless1942\Borderless1942.exe') }
    if ($included.ContainsKey('bobsiren')) { Add-ToLibrary 'Battle of Britain disable siren' (Join-Path $DepsDir 'bobsiren\Battle_of_Britain.rfa') }
    if ($extrasFound.ContainsKey('compat')) { Add-ToLibrary 'Compatibility Profile' (Join-Path $Extras 'CompatProfile\BF1942.sdb') }
    if ($extrasFound.ContainsKey('hiresui')) { Add-ToLibrary 'Higher resolution UI' (Join-Path $Extras 'HiResUI\menu.rfa') }
    # The game's own files that those two replace, like Setup's, when the build has the game folder. The app keeps
    # the game folder's own ones instead when it sets a folder up, unless they are the replacements already.
    foreach ($o in @(@('hiresui', 'Mods\bf1942\Archives\menu.rfa', (Join-Path $Extras 'HiResUI\menu.rfa')),
                     @('bobsiren', 'Mods\bf1942\Archives\bf1942\levels\Battle_of_Britain.rfa', (Join-Path $DepsDir 'bobsiren\Battle_of_Britain.rfa')))) {
        $original = Join-Path $GameDir $o[1]
        if (-not $hasGame -or -not ($included.ContainsKey($o[0]) -or $extrasFound.ContainsKey($o[0])) -or -not (Test-Path -LiteralPath $original)) { continue }
        if ((Get-Sha256 $original) -eq (Get-Sha256 $o[2])) { Write-Note "$($o[1]) in the game folder is the modified one - the library has no original of it"; continue }
        Add-ToLibrary 'Originals' $original
    }
    # Fonts\<size>\Font.rfa, like extras\Fonts
    foreach ($e in @($extrasFound.Values | Where-Object { $_.id -like 'font_*' })) {
        Add-ToLibrary ('Fonts\' + (Split-Path (Split-Path $e.path) -Leaf)) (Join-Path $Extras $e.path)
    }
    Copy-Item -LiteralPath $vkExe, $versionsFile -Destination $library
    # The licences go with the app (DSOAL's are in the hrtf folder)
    $licenses = Join-Path $standaloneDir 'Licenses'
    New-Item -ItemType Directory -Force -Path $licenses | Out-Null
    Get-ChildItem -LiteralPath (Join-Path $DepsDir 'hrtf') -Filter '*.txt' -File | Copy-Item -Destination $licenses
    Copy-Item -LiteralPath (Join-Path $Root 'THIRD-PARTY-NOTICES.md'), (Join-Path $Root 'LICENSE') -Destination $licenses
    # The separate programs' installers in the library, like Setup's {app}\Options\Programs: Set up copies them to
    # the game folder
    $libraryProgramsDir = Join-Path $library 'Programs'
    New-Item -ItemType Directory -Force -Path $libraryProgramsDir | Out-Null
    foreach ($id in $libraryPrograms.Keys) { Copy-Item -LiteralPath $libraryPrograms[$id].source -Destination $libraryProgramsDir }
    Write-ProgramsJson (Join-Path $libraryProgramsDir 'programs.json') $libraryPrograms

    $libFiles = @(Get-ChildItem -LiteralPath $library -Recurse -File)
    Write-Good ("Library: {0} files ({1:N0} MB): {2}" -f $libFiles.Count, (($libFiles | Measure-Object Length -Sum).Sum / 1MB),
        ((Get-ChildItem -LiteralPath $library -Directory | ForEach-Object { $_.Name }) -join ', '))

    # Microsoft's runtimes aren't in the zip: the app downloads them from Microsoft when it installs them

    New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
    $zip = Join-Path $outputDir 'BF1942-Options-Standalone.zip'
    Remove-WithRetry $zip
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($standaloneDir, $zip, [IO.Compression.CompressionLevel]::Optimal, $true)
    $zipItem = Get-Item -LiteralPath $zip
    Complete-Step
    Write-Host ''
    Write-Good "Built $zip"
    Write-Info ("Size:    {0:N0} bytes" -f $zipItem.Length)
    Write-Info ("SHA-256: {0}" -f (Get-Sha256 $zip))
    # For the release notes: BF42++ and dgVoodoo2 are the latest releases (or the stored copies, warned about above)
    Write-Info ("Fixes:   BF42++ {0}, DXVK {1} and {2}, dgVoodoo2 {3}" -f $versions['VerBF42PP'], $versions['VerDXVK'], $versions['VerDXVK2'], $versions['VerDgVoodoo2'])
    Write-Info 'Players extract it anywhere, run BF1942 Options.exe, pick their game folder with Browse... and click Set up.'
    Write-Log @('', "Built $zip")
    exit 0
}

# ---------------------------------------------------------------------------------------------
# 7. Compile
# ---------------------------------------------------------------------------------------------
Write-Step 'Compiling the installer (this takes a few minutes for a full build)'
Write-Info "Compression: $compression, $compressionInfo"
$outputBase = (Get-Setting 'outputBaseFilename' 'BF1942_Expansions_Setup') -replace '[\\/:*?"<>|]', '_'
$setup = Join-Path $outputDir "$outputBase.exe"
$started = Get-Date

# Progress is measured in bytes: ISCC prints "Compressing: <file>" as it starts each file, so every
# file listed before the current one is done. The total is the size of everything the script can pack.
$sizes = @{}
$sources = @($DepsDir, $ManualDir, $OptionsDir) + @($extrasFound.Values | ForEach-Object { Join-Path $Extras $_.path })
if (-not $Quick) {
    $sources += @(Get-ChildItem -LiteralPath $GameDir -Force | Where-Object { $_.Name -ne 'Tools' } | ForEach-Object { $_.FullName })
}
foreach ($f in Get-ChildItem -LiteralPath $sources -Recurse -File -Force -ErrorAction SilentlyContinue) { $sizes[$f.FullName] = $f.Length }
# The game's own Font.rfa is excluded in the .iss (the font comes from the font option instead)
$sizes.Remove((Join-Path $GameDir 'Mods\bf1942\Archives\Font.rfa'))
# So are the files the master server patch replaces
$patchDir = Join-Path $DepsDir 'master_server_patch'
foreach ($f in Get-ChildItem -LiteralPath $patchDir -Recurse -File) { $sizes.Remove($GameDir.TrimEnd('\') + $f.FullName.Substring($patchDir.Length)) }
# And SafeDisc's driver files, in any folder of the game
foreach ($k in @($sizes.Keys | Where-Object { (Split-Path $_ -Leaf) -in 'SECDRV.SYS', 'DrvMgt.dll' })) { $sizes.Remove($k) }
# And the Patch Data folder (EA's 1.6 patch's copy of the expansion files, never read by the game)
$patchData = (Join-Path $GameDir 'Patch Data') + '\'
foreach ($k in @($sizes.Keys | Where-Object { $_.StartsWith($patchData, [StringComparison]::OrdinalIgnoreCase) })) { $sizes.Remove($k) }
$totalBytes = [math]::Max([double]1, [double]($sizes.Values | Measure-Object -Sum).Sum)

# The bar is redrawn in place on the line below the step header (Write-Progress would draw at the top of the window)
$barLive = -not [Console]::IsOutputRedirected
$barWidth = 30
$barText = ''
function Write-Bar([int]$Pct, [string]$Status) {
    if (-not $script:barLive) { return }
    $filled = [int]($script:barWidth * $Pct / 100)
    $text = '    [{0}{1}] {2,3}% {3}' -f ('#' * $filled), ('.' * ($script:barWidth - $filled)), $Pct, $Status
    $max = 119
    try { $max = [Console]::WindowWidth - 1 } catch { }
    if ($text.Length -gt $max) { $text = $text.Substring(0, $max) }
    Write-Host ("`r" + $text.PadRight($script:barText.Length)) -NoNewline
    $script:barText = $text
}
function Clear-Bar {
    if (-not $script:barLive -or -not $script:barText) { return }
    Write-Host ("`r" + (' ' * $script:barText.Length) + "`r") -NoNewline
    $script:barText = ''
}

# Output files of this build: Setup.exe, plus <OutputBase>-1.bin, -2.bin, ... when it is split
function Get-SliceFiles {
    return @(Get-ChildItem -LiteralPath $outputDir -Filter "$outputBase-*.bin" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match ('^' + [regex]::Escape($outputBase) + '-\d+\.bin$') } | Sort-Object Name)
}

# Archive files of -Package7z: <OutputBase>.7z, or <OutputBase>.7z.001, .002, ... with -v
function Get-ArchiveFiles {
    return @(Get-ChildItem -LiteralPath $outputDir -Filter "$outputBase.7z*" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match ('^' + [regex]::Escape($outputBase) + '\.7z(\.\d+)?$') } | Sort-Object Name)
}

# Hash files of earlier builds: <OutputBase>_YYYY-MM-DD_hh.mm.ss_AM.txt (or _PM)
function Get-HashFiles {
    return @(Get-ChildItem -LiteralPath $outputDir -Filter "$($outputBase)_*.txt" -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match ('^' + [regex]::Escape($outputBase) + '_\d{4}-\d{2}-\d{2}_\d{2}\.\d{2}\.\d{2}_(AM|PM)\.txt$') })
}

# Runs ISCC once and returns its exit code. SpanBuild defines SPAN (Setup.exe + .bin files).
function Invoke-Iscc([bool]$SpanBuild) {
    # Remove the output of an earlier build, so no stale .bin files are left next to the new Setup.exe - nor an
    # archive or hash file of it, which would describe files that are gone (also when this build makes no archive)
    Remove-WithRetry $setup
    foreach ($old in @(Get-SliceFiles) + @(Get-ArchiveFiles) + @(Get-HashFiles)) { Remove-WithRetry $old.FullName }
    $isccArgs = @()
    if ($Quick) { $isccArgs += '/DQUICK' }
    if ($SpanBuild) { $isccArgs += '/DSPAN' }
    $isccArgs += (Join-Path $Root 'installer\BF1942-Installer.iss')
    $attempt = Get-Date
    $doneBytes = 0
    $lastBytes = 0
    $lastDraw = [DateTime]::MinValue
    $lastPct = 0
    $script:log = New-Object System.Collections.Generic.List[string]
    Write-Bar 0 'Preparing the script...'
    # ISCC writes errors to stderr - with 'Stop', Windows PowerShell would turn the first one into an exception
    $ErrorActionPreference = 'Continue'
    & $iscc @isccArgs 2>&1 | ForEach-Object {
        $line = "$_"
        $script:log.Add($line)
        if ($line -match '^\s*Compressing: (.+?)(\s{3}\(.*\))?$') {
            $doneBytes += $lastBytes
            # Inno Setup 7 prints extended-length paths (\\?\C:\..., \\?\UNC\server\share\...)
            $file = $Matches[1] -replace '^\\\\\?\\UNC\\', '\\' -replace '^\\\\\?\\', ''
            $lastBytes = $sizes[$file]
            if (-not $lastBytes) { $lastBytes = 0 }
            if (((Get-Date) - $lastDraw).TotalMilliseconds -ge 250) {
                $lastPct = [math]::Min(99, [int](100 * $doneBytes / $totalBytes))
                $elapsed = ((Get-Date) - $attempt).ToString('mm\:ss')
                Write-Bar $lastPct "$elapsed - $(Split-Path $file -Leaf)"
                $lastDraw = Get-Date
            }
        } elseif ($line -match '^\s*Compressing Setup program executable') {
            Write-Bar 99 'Finishing Setup.exe...'
        } elseif ($line -match '^\s*Warning:') {
            # Print the warning on its own line, then redraw the bar below it
            $keep = $script:barText
            Clear-Bar
            Write-Note ($line.Trim() -replace '^Warning:\s*', '')
            if ($keep) { Write-Bar $lastPct ($keep -replace '^.*?%\s*', '') }
        }
    }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $label = "Compile attempt ($(if ($SpanBuild) { 'split' } else { 'single Setup.exe' }))"
    $seconds = [math]::Round(((Get-Date) - $attempt).TotalSeconds, 1)
    $script:Steps[$label] = $seconds + [double]$script:Steps[$label]
    Write-Log (@("    --- $label output ---") + @($script:log | ForEach-Object { "    | $_" }) + @("    --- exit code $code after $seconds s ---"))
    if ($code -eq 0) { Write-Bar 100 'Done' }
    if ($script:barLive) { Write-Host '' }
    $script:barText = ''
    return $code
}

# Decide between a single Setup.exe and a split build before compiling. The compressed size is only known
# afterwards, so it is predicted from how well the previous build with the same settings compressed.
$historyFile = Join-Path $BuildDir 'size-history.json'
$historyKey = "$(if ($Quick) { 'quick' } else { 'full' })|$compression$(if ($Smallest) { '|smallest' })"
$history = @{}
if (Test-Path -LiteralPath $historyFile) {
    try {
        foreach ($prop in (Get-Content -LiteralPath $historyFile -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties) { $history[$prop.Name] = $prop.Value }
    } catch { Write-Note 'build\size-history.json is unreadable - ignoring it' }
}
# Until this machine has built with these settings, fall back to the typical ratio committed in size-seed.json
$ratio = $null
if ($history.ContainsKey($historyKey) -and $history[$historyKey].inputBytes -gt 0) {
    $ratio = $history[$historyKey].outputBytes / $history[$historyKey].inputBytes
    $ratioSource = 'the last build with these settings'
} else {
    try {
        $seed = (Get-Content -LiteralPath (Join-Path $Root 'size-seed.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json).$historyKey
        if ($seed.ratio -gt 0) { $ratio = [double]$seed.ratio; $ratioSource = 'the typical compression in size-seed.json (measured on the MoonGamers build)' }
    } catch { }
}
$split = [bool]$Span
if ($Span) {
    Write-Info 'Building Setup.exe + .bin files (-Span)'
} elseif ($totalBytes + 16MB -le $MaxSetup) {
    Write-Info ('{0:N0} MB to pack - fits in a single Setup.exe' -f ($totalBytes / 1MB))
} elseif ($ratio) {
    $predicted = $totalBytes * $ratio
    Write-Info ('{0:N0} MB to pack - predicted installer size {1:N0} MB (from {2})' -f ($totalBytes / 1MB), ($predicted / 1MB), $ratioSource)
    # Only skip the single-file attempt when the prediction is clearly over the limit
    if ($predicted -gt $MaxSetup * 1.02) {
        Write-Note 'That does not fit in a single Setup.exe - building Setup.exe + .bin files'
        $split = $true
    }
} else {
    Write-Info ('{0:N0} MB to pack - trying a single Setup.exe (no earlier build or size-seed.json entry to predict the compressed size from)' -f ($totalBytes / 1MB))
}

# If a single Setup.exe turns out not to fit, build it again split into .bin files.
$exitCode = Invoke-Iscc $split
if (-not $split) {
    $tooLarge = $false
    if ($exitCode -ne 0) {
        $tooLarge = [bool]($log | Where-Object { $_ -match 'too large|exceed|DiskSpanning' })
    } elseif ((Get-Item -LiteralPath $setup).Length -gt $MaxSetup) {
        $tooLarge = $true
    }
    if ($tooLarge) {
        Write-Note 'The installer does not fit in a single Setup.exe - building it again as Setup.exe + .bin files'
        $exitCode = Invoke-Iscc $true
    }
}
if ($exitCode -ne 0) {
    $log | Select-Object -Last 25 | ForEach-Object { Write-Host "    $_" }
    Stop-Build "Inno Setup failed (exit code $exitCode). See the messages above, or the full Inno Setup output in the log."
}

$item = Get-Item -LiteralPath $setup
$slices = Get-SliceFiles
$outputBytes = $item.Length + [double](($slices | Measure-Object Length -Sum).Sum)
Complete-Step
$history[$historyKey] = [pscustomobject]@{
    inputBytes   = $totalBytes
    outputBytes  = $outputBytes
    date         = (Get-Date).ToString('s')
    split        = [bool]$slices.Count
    totalSeconds = [math]::Round(((Get-Date) - $script:buildStart).TotalSeconds, 1)
    stepSeconds  = [pscustomobject]$Steps
}
try { [pscustomobject]$history | ConvertTo-Json | Set-Content -LiteralPath $historyFile -Encoding UTF8 } catch { Write-Note "Could not save build\size-history.json ($($_.Exception.Message))" }
Write-Host ''
Write-Good ("Built {0} in {1:N1} minutes" -f $item.Name, ((Get-Date) - $started).TotalMinutes)
# Every output file with its size and SHA-256, for the hash file written at the end
$hashed = New-Object System.Collections.Generic.List[object]
if ($slices.Count) {
    $total = $outputBytes
    Write-Info ("Split into {0} + {1} .bin file(s), {2:N0} bytes in total. Players need all of them in the same folder." -f $item.Name, $slices.Count, $total)
    foreach ($f in @($item) + $slices) {
        $hash = Get-Sha256 $f.FullName
        $hashed.Add([pscustomobject]@{ Name = $f.Name; Length = $f.Length; Hash = $hash })
        Write-Info ("{0}  {1:N0} bytes  SHA-256: {2}" -f $f.Name, $f.Length, $hash)
    }
} else {
    $hash = Get-Sha256 $setup
    $hashed.Add([pscustomobject]@{ Name = $item.Name; Length = $item.Length; Hash = $hash })
    Write-Info ("Size:    {0:N0} bytes ({1:N0} MB below the single-file limit of {2:N0} bytes)" -f $item.Length, (($SetupLimit - $item.Length) / 1e6), $SetupLimit)
    Write-Info ("SHA-256: {0}" -f $hash)
}
# The hashes go next to the installer in a text file named after the build time, to publish with it. The hash
# files of earlier builds were removed with their output before compiling.
function Write-HashFile {
    # 12-hour clock with AM/PM; the invariant culture keeps "AM"/"PM" whatever the Windows language is
    $en = [Globalization.CultureInfo]::InvariantCulture
    $script:hashFile = Join-Path $outputDir ("$($outputBase)_$($item.LastWriteTime.ToString('yyyy-MM-dd_hh.mm.ss_tt', $en)).txt")
    $hashLines = @("Built:   $($item.LastWriteTime.ToString('yyyy-MM-dd hh:mm:ss tt', $en))")
    foreach ($h in $hashed) {
        $hashLines += @('', $h.Name, ('Size:    {0:N0} bytes' -f $h.Length), "SHA-256: $($h.Hash)")
    }
    if ($Quick) { $hashLines += @('', '-Quick build without the game files - do not distribute it.') }
    [IO.File]::WriteAllLines($script:hashFile, $hashLines, (New-Object Text.UTF8Encoding $false))
    Write-Info "Hash file: $($script:hashFile)"
}

if ($Package7z) {
    $levelText = if ($PackageLevel -eq 0) { 'store' } elseif ($PackageLevel -eq 9) { 'ultra' } else { "level $PackageLevel" }
    Write-Step "Packaging the installer with 7-Zip ($levelText)"
    $archive = Join-Path $outputDir "$outputBase.7z"
    # -v writes <name>.7z.001, .002, ...; without it a single <name>.7z. Both are replaced, not added to.
    foreach ($old in Get-ArchiveFiles) { Remove-WithRetry $old.FullName }
    $packFiles = @(@($item) + $slices)
    Write-Info ("Packing {0} file(s), {1:N0} bytes, with -mx={2} ({3})" -f $packFiles.Count, $outputBytes, $PackageLevel, $levelText)
    if ($PackageLevel -eq 0) {
        Write-Info 'Inno Setup has already compressed the data, so the files are stored as they are'
    } else {
        Write-Info 'Inno Setup has already compressed the data, so expect only a fraction of a percent'
    }
    $sevenZipArgs = @('a', '-t7z', "-mx=$PackageLevel")
    if ($PackageLevel -gt 0) { $sevenZipArgs += @('-m0=lzma2', '-mmt=on') }
    if ($PackageVolumeSize) {
        $sevenZipArgs += "-v$PackageVolumeSize"
        Write-Info "Splitting the archive into $PackageVolumeSize volumes ($outputBase.7z.001, .002, ...)"
    }
    $sevenZipArgs += @('-bso0', '-bsp0', '-y', '--', $archive) + @($packFiles | ForEach-Object { $_.FullName })
    $packStart = Get-Date
    $ErrorActionPreference = 'Continue'
    $packLog = & $sevenZip @sevenZipArgs 2>&1 | ForEach-Object { "$_" }
    $packCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Write-Log (@('    --- 7-Zip output ---') + @($packLog | ForEach-Object { "    | $_" }) + @("    --- exit code $packCode ---"))
    $written = Get-ArchiveFiles
    if ($packCode -ne 0 -or -not $written.Count) {
        $packLog | Select-Object -Last 15 | ForEach-Object { Write-Host "    $_" }
        Write-HashFile   # the installer files are fine, so their hash file still goes next to them
        Stop-Build "7-Zip failed (exit code $packCode). The installer files in output\ are fine - only the archive is missing."
    }
    $packedBytes = [double](($written | Measure-Object Length -Sum).Sum)
    Complete-Step
    Write-Host ''
    Write-Good ("Packed {0} in {1:N1} minutes" -f $(if ($written.Count -gt 1) { "$outputBase.7z into $($written.Count) volumes" } else { $written[0].Name }), ((Get-Date) - $packStart).TotalMinutes)
    Write-Info ("Size:    {0:N0} bytes ({1:N1}% of the {2:N0} bytes it packs)" -f $packedBytes, ($packedBytes / [double]$outputBytes * 100), $outputBytes)
    foreach ($f in $written) {
        $hash = Get-Sha256 $f.FullName
        $hashed.Add([pscustomobject]@{ Name = $f.Name; Length = $f.Length; Hash = $hash })
        Write-Info ("{0}  {1:N0} bytes  SHA-256: {2}" -f $f.Name, $f.Length, $hash)
    }
    if ($written.Count -gt 1) {
        Write-Info "Players need every volume in one folder and extract $($written[0].Name); the rest follow automatically."
    } else {
        Write-Info 'Players extract it and keep all the files together in one folder, then run Setup.exe.'
    }
    Write-Info ("They need about {0:N0} MB free to extract it, on top of the download." -f ($outputBytes / 1e6))
}

Write-HashFile
if ($Quick) { Write-Note 'This was a -Quick build without the game files - do not distribute it.' }
