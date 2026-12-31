# BF1942-Installer

Build your own Windows installer for **Battlefield 1942**, **The Road to Rome** and **Secret Weapons of WWII**. It bundles the best community fixes and sets the game up to run on Windows 10 and 11.

You bring the game files. One command downloads every fix from its official source, checks it, and produces a `Setup.exe` you can hand to players. It is a single file unless the build is too big for one; see [Very large installers](#very-large-installers).

```powershell
git clone --recurse-submodules https://github.com/AnomalousNicole/BF1942-Installer.git
cd BF1942-Installer
.\build.ps1 -GameDir "C:\EA Games\Battlefield 1942"
```

> [!IMPORTANT]
> This repository does **not** contain the game. You need your own installed copy of Battlefield 1942 with both expansions, patched to 1.61.

---

## Contents

- [What the installer does](#what-the-installer-does)
- [The installer wizard](#the-installer-wizard)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Configuration](#configuration)
- [Components](#components)
- [Optional extras](#optional-extras)
- [Branding](#branding)
- [build.ps1 options](#buildps1-options)
- [Very large installers](#very-large-installers)
- [Antivirus and build.ps1](#antivirus-and-buildps1)
- [Distributing your installer](#distributing-your-installer)
- [Updating components](#updating-components)
- [Battlefield 1942 Options](#battlefield-1942-options)
- [Troubleshooting guide](#troubleshooting-guide)
- [Troubleshooting](#troubleshooting)
- [How it works](#how-it-works)
- [Credits](#credits)
- [License](#license)

---

## What the installer does

For the people who run your `Setup.exe`:

**Graphics fix, chosen automatically**
- DXVK <!--v:dxvk-->3.2.1<!--/v--> (the latest release) is installed when the graphics card and its driver can run it, and DXVK <!--v:dxvk2-->2.7.1<!--/v--> on older cards that can only run that one, such as the AMD Radeon RX 400/500 and RX Vega (see [docs/TECHNICAL.md](docs/TECHNICAL.md#2-renderer-detection-dxvk-3x-dxvk-271-or-dgvoodoo2)).
- Otherwise dgVoodoo2 is installed, pre-configured with 4x MSAA and 16x anisotropic filtering.
- If the check can't run at all (usually an antivirus blocking it), Setup asks which one to install, with DXVK as the default.

**Online server list**
- Henk's master server patch for the community master server master.bf1942.org is always installed, so the in-game server list works again (GameSpy's master server closed in 2014). Its files come from `components/master_server_patch`, never from your game folder.
- BF1942 Options checks its files and reinstalls them when one is missing or different.

**Windows parts, only if they're missing**
- DirectPlay
- DirectX June 2010
- Visual C++ x86
- .NET 8, only when Rich Presence is chosen
- Visual C++ and .NET 8 are repaired if they're registered but their files are missing

**Game setup**
- **Folder:** the game only goes to an empty folder or a new one. Setup won't install into a folder that already has files in it, such as another copy of the game, and its message names a file it found there. The exception is a copy of the game this Setup installed: running Setup again there updates it.
- **Serial:** a valid existing serial is kept, unless it is a public one shared online (BF42++ swaps those for a different key every launch). Otherwise a random 22-character one is generated. This can be turned off.
- **Display:** the game is set to the primary monitor's resolution and refresh rate (`game.setGameDisplayMode W H 32 Hz`).
- **Audio:** HRTF 3D audio through DSOAL + OpenAL Soft (optional and unticked unless the player ticks it; BF1942 Options turns it on or off later), and the BF42++ client improvements.

**Battlefield 1942 Options**
- A WinUI app on the Start menu and, unless the player unticks it, the desktop as "Battlefield 1942 Options - turn fixes and extras on or off", that turns the fixes and extras on or off after install, without the setup file, and reinstalls the master server patch if it goes missing. See [Battlefield 1942 Options](#battlefield-1942-options).
- Setup's Finish page says what the app does and where to find it: the Start menu (search for "Battlefield 1942 Options"), the desktop shortcut if it was kept ticked, and `Options\App\BF1942 Options.exe` in the game folder.

**Troubleshooting guide and app guide**
- `manual\Battlefield 1942 Troubleshooting.pdf` in the game folder, next to the game manual.
- `manual\Battlefield 1942 Options.pdf` beside it: what Battlefield 1942 Options does, tab by tab.

**Shortcuts**
- A desktop shortcut, with an option to skip the intro.
- An optional "join my server" shortcut.
- A Borderless1942 shortcut at the monitor's native resolution.
- A "Battlefield 1942 Options - turn fixes and extras on or off" shortcut (ticked by default; the Start menu shortcut is always created).

**Clean uninstall.** The uninstaller removes:
- Every file and registry entry the installer created.
- Its DataField42 and Rich Presence installs.
- The PunkBuster pieces for this game. The shared PunkBuster Services are removed only if no other PunkBuster game is installed.
- The Windows Firewall rules for the game folder.
- Screenshots, replays, the game's settings and profiles (`Mods\bf1942\Settings`) and mods the player added (folders in `Mods` other than `bf1942`, `XPack1`, `XPack2` and any other mod the build installs) only if the player unticks **Keep my screenshots** / **Keep my replays** / **Keep my settings and profiles** / **Keep my mods** in the window the uninstaller shows.

---

## The installer wizard

Eight pages, from Welcome to Finish. **[docs/WIZARD.md](docs/WIZARD.md) walks through every one of them with screenshots** and says which parts follow your configuration.

| | |
|---|---|
| [![Welcome page](docs/images/wizard/01-welcome.jpg)](docs/WIZARD.md#1-welcome) | [![Select Components page](docs/images/wizard/07-select-components.jpg)](docs/WIZARD.md#4-select-components) |

---

## Requirements

| To build | |
|---|---|
| Windows 10 or 11 | PowerShell 5.1 (built in) or PowerShell 7 |
| [Git](https://git-scm.com/) | To clone the repository with its BF1942 Options submodule (a ZIP download from GitHub leaves `installer\BF1942Options` empty) |
| [.NET 11 SDK](https://dotnet.microsoft.com/download/dotnet/11.0) | Builds BF1942 Options. Install it with `winget install --id Microsoft.DotNet.SDK.11 --exact` |
| Microsoft Edge (built into Windows 10 and 11) | Prints the troubleshooting guide and the BF1942 Options guide to PDF |
| [Inno Setup 7](https://jrsoftware.org/isinfo.php) | Installed and kept on the latest 7.x release by `build.ps1` (needs [winget](https://learn.microsoft.com/windows/package-manager/winget/), built into Windows 10 and 11) |
| Battlefield 1942 game folder | With `Mods\xpack1` (The Road to Rome) and `Mods\xpack2` (Secret Weapons of WWII) |
| ~6 GB free disk space | Downloads, staging and output |
| ~4 GB free RAM | The build uses about 1.5 GB per compression thread and picks the thread count to fit. `-Smallest` needs about 12 GB |
| Internet connection | Components are downloaded on the first build and cached. dgVoodoo2 (antivirus products flag files in its zip, so it isn't kept) and the latest Visual C++ redistributable are downloaded again for every build, so building needs a connection |

| To install (your players) |
|---|
| Windows 10 version 1809 or later, or Windows 11, 32-bit or 64-bit. 1809 is the oldest Windows that BF1942 Options runs on, so Setup requires it. Borderless1942, DataField42 and Rich Presence are 64-bit only and are hidden on 32-bit Windows |
| Administrator rights |
| ~4 GB free disk space |

---

## Quick start

1. **Inno Setup 7:** nothing to do. `build.ps1` installs it with winget if it is missing, and updates it to the latest 7.x release on every build. To install it yourself:
   ```powershell
   winget install --id JRSoftware.InnoSetup.7 --exact
   ```
2. **Clone the repository:**
   ```powershell
   git clone --recurse-submodules https://github.com/AnomalousNicole/BF1942-Installer.git
   cd BF1942-Installer
   ```
   `installer\BF1942Options` is a git submodule ([BF1942-Installer-Options](https://github.com/AnomalousNicole/BF1942-Installer-Options)). Without `--recurse-submodules`, `build.ps1` fetches it on the first build.
3. **Point it at your game.** Either copy the game folder to `game\` inside the repository, or pass `-GameDir` in step 5.
4. *(Optional)* Add artwork to [`branding\`](branding/README.md). The optional extras in [`extras\`](extras/README.md) are already included.
5. **Build:**
   ```powershell
   .\build.ps1 -GameDir "C:\EA Games\Battlefield 1942"
   ```
   The first run creates `config.json` with a unique AppId for your installer. Edit it if you want your own title, server shortcut and so on, then run the build again.
6. **Get your installer** from `output\BF1942_Expansions_Setup.exe`. The build prints its size and SHA-256, and writes them to `output\BF1942_Expansions_Setup_YYYY-MM-DD_hh.mm.ss_AM.txt` to publish with it. If the build is too big for one file, `output\` also contains `.bin` files; see [Very large installers](#very-large-installers).

> [!TIP]
> If PowerShell refuses to run the script, allow it for this session:
> `Set-ExecutionPolicy -Scope Process Bypass`

---

## Configuration

`config.json` is created from [`config.example.json`](config.example.json) on the first build. It is git-ignored, so your settings stay local.

| Setting | Default | Description |
|---|---|---|
| `appId` | *(generated)* | Unique GUID for your installer. **Keep it the same across versions** so updates replace older installs. Never copy someone else's. |
| `gameDir` | `game` | Game folder. Relative paths are relative to the repository. `-GameDir` overrides it. |
| `appName` | `Battlefield 1942 & Expansions` | Name shown in Installed apps. |
| `installerTitle` | `BF1942 & Expansions Installer` | Window title and welcome heading. |
| `createdBy` | *(empty)* | Adds "Installer created by …" to the welcome and credits pages. |
| `appPublisher` | `BF1942 Community` | Publisher shown in Installed apps. |
| `outputBaseFilename` | `BF1942_Expansions_Setup` | File name of the built `.exe` (and of the `.bin` files of a split build). |
| `defaultInstallDir` | `{sd}\EA Games\Battlefield 1942` | Default install folder. `{sd}` is the system drive. |
| `appendEAGamesFolder` | `true` | A folder picked with **Browse...** gets `EA Games\Battlefield 1942` added: picking `C:\Temp` shows `C:\Temp\EA Games\Battlefield 1942` right away. A folder the user types (or `/DIR=`) is used exactly as typed. |
| `serverShortcutName` | `Battlefield 1942 - Join Server` | Name of the "join server" desktop shortcut. Only used with `serverAddress`. |
| `serverAddress` | *(empty)* | `ip:port` to join, for example `203.0.113.10:14567`. Leave empty for no server shortcut. |
| `discordUrl` | *(empty)* | An invite to your community's Discord, for example `https://discord.gg/abc123`. BF1942 Options shows a **Join our Discord** button when it is set. |
| `generateSerial` | `true` | Register a random serial when none is present. |
| `registryStateKey` | `SOFTWARE\BF1942 Installer` | Registry key (32-bit HKLM) where the installer records what it installed. |
| `compression` | `lzma2/ultra64` | Inno Setup compression. `lzma2/max` needs less RAM but produces a bigger file. |
| `exclude` | `[]` | Component ids to leave out, for example `["datafield42", "richpresence"]`. |

**Example**, a community installer with a server shortcut:

```json
{
  "appId": "5C1D3E7A-0B7B-4E43-9F3A-2D9E6B1F4C21",
  "gameDir": "D:\\Games\\Battlefield 1942",
  "installerTitle": "BF1942 Installer: Created by MyClan",
  "createdBy": "MyClan",
  "appPublisher": "MyClan",
  "outputBaseFilename": "BF1942_MyClan_Setup",
  "serverShortcutName": "Battlefield 1942 - MyClan",
  "serverAddress": "203.0.113.10:14567",
  "exclude": ["datafield42"]
}
```

---

## Components

The versions are pinned in [`components.json`](components.json), and each download is checked against its SHA-256.

Five components are deliberately **not** pinned, so that every build ships their current release: BF42++, DXVK, dgVoodoo2 and two Microsoft runtimes, which get security updates. DXVK 2.7.1 (`dxvk2`), for graphics cards that can't run DXVK 3.x, stays pinned.

- **BF42++** is the latest release of [Casqade/bf42plusplus](https://github.com/Casqade/bf42plusplus/releases): BF42++ by uuuzbf, Casqade and sila-skandia, with sila-skandia's round replay recorder. `build.ps1` asks GitHub for the latest release on every build and takes its `dsound.dll`, checked against the SHA-256 GitHub lists for it. The release's tag becomes the version on the welcome, components and credits pages. A new release is picked up by the next build, with nothing to change here. The newest `dsound.dll` a build got is stored in `stored/bf42pp` with a `version.txt` (the tag, the repository and the SHA-256); when a build stores a new one it says so, and the two files should be committed. When the latest release can't be used (GitHub can't be reached, the release has no `dsound.dll` or no SHA-256 for it, or the download fails or doesn't match), the build ships the stored copy and warns. Only `dsound.dll` is installed: the releases' `bf42++.zip` is BF42++'s other way of starting the game, with `bf42++.exe` (as [Casqade's README](https://github.com/Casqade/bf42plusplus) explains), and its `bf42++BlackScreen.exe` is only used that way, so Setup removes the copy an earlier install left. `bf42++.ini` stays in `components/bf42pp`.

- **dgVoodoo2** is the latest release of [dege-diosg/dgVoodoo2](https://github.com/dege-diosg/dgVoodoo2/releases) by Dege. `build.ps1` asks GitHub for the latest release on every build and downloads its `dgVoodoo2_<version>.zip` (not the `_dbg` or `_dev64` zips), checked against the SHA-256 GitHub lists for it. The zip is only opened in memory, never saved, and `MS/x86/D3D8.dll` is taken out of it. The release's tag becomes the version, with a `v` in front when the tag has none (dgVoodoo2 tags some releases `2.87.6`). The newest `D3D8.dll` a build got is stored in `stored/dgvoodoo2` with a `version.txt` (the tag, the repository and the DLL's SHA-256), and used the same way as BF42++'s. `dgVoodoo.conf` stays in `components/dgvoodoo2`; it was written for v2.87.4 and newer releases read it as it is.

- **DXVK** is the latest release of [doitsujin/dxvk](https://github.com/doitsujin/dxvk/releases) by Philip Rebohle. `build.ps1` asks GitHub for the latest release on every build and downloads its `dxvk-<version>.tar.gz`, checked against the SHA-256 GitHub lists for it. The tarball is only opened in memory, never saved, and `x32/d3d8.dll` and `x32/d3d9.dll` are taken out of it. The newest DLLs a build got are stored in `stored/dxvk` with a `version.txt` (the tag, the repository and the SHA-256 of each DLL), and used the same way as BF42++'s. `dxvk.conf` stays in `components/dxvk`; it keeps the descriptor heap off, which 3.0 to 3.1.1 turned on for AMD's Windows driver and which crashed the game. VulkanCheck's checks follow DXVK 3.2's: when the latest release is a newer minor or major release (3.3, 4.0), the build warns, so you can compare its adapter checks with VulkanCheck and test the game before you ship that build (then raise `$DxvkCheckedWith` in `build.ps1`).

- **Visual C++ Redistributable (x86)** comes from `aka.ms/vs/17/release/vc_redist.x86.exe`, which always serves the latest 14.4x release. It cannot be hash-pinned, so `build.ps1` requires a valid Microsoft Authenticode signature, and the installer reads the version out of the `.exe`.
- **.NET 8 Desktop Runtime** is looked up in Microsoft's [.NET 8.0 release feed](https://builds.dotnet.microsoft.com/dotnet/release-metadata/8.0/releases.json) at build time: the newest 8.0.x patch is downloaded and verified against the SHA-512 that feed publishes, plus the signature. The channel is fixed at `8.0`, so this never moves to another major version. The `url`/`sha256` in `components.json` are only the fallback for when the feed cannot be reached, and the build warns as .NET 8's end-of-support date (2026-11-10) comes closer.

### Required

| Component | Version | Author | Obtained from |
|---|---|---|---|
| [Master server patch](https://www.moddb.com/games/battlefield-1942/downloads/bf1942-masterbf1942org-patch) (`master_server_patch`) | | Henk (master.bf1942.org) | Included in `components/master_server_patch`, in the game's folder layout: `BF1942.exe` (1.61, dated 23 Feb 2022), `Mods/bf1942/contentCrc32.con`, `Init.con` and `Mod.dll`, and the `Mod.dll` of `XPack1` and `XPack2`. Installed instead of your game folder's copies (an expansion your game folder doesn't have gets no `Mod.dll`), and kept in `{app}\Options\Master server patch` for BF1942 Options |
| [BF42++](https://github.com/Casqade/bf42plusplus) | <!--v:bf42pp-->2.1<!--/v--> (latest release, resolved at build time) | uuuzbf, Casqade and sila-skandia | GitHub release, downloaded for every build; stored copy in `stored/bf42pp` as fallback |
| [DXVK](https://github.com/doitsujin/dxvk) | <!--v:dxvk-->3.2.1<!--/v--> (latest release, resolved at build time) | Philip Rebohle (doitsujin) | GitHub release, downloaded for every build; stored `d3d8.dll` and `d3d9.dll` in `stored/dxvk` as fallback |
| [DXVK](https://github.com/doitsujin/dxvk) (`dxvk2`) | <!--v:dxvk2-->2.7.1<!--/v--> (locked) | Philip Rebohle (doitsujin) | GitHub release. For graphics cards that can run 2.7.1 but not 3.x |
| [dgVoodoo2](https://github.com/dege-diosg/dgVoodoo2) | <!--v:dgvoodoo2-->2.87.8<!--/v--> (latest release, resolved at build time) | Dege | GitHub release, downloaded for every build; stored `D3D8.dll` in `stored/dgvoodoo2` as fallback |
| HRTF: [DSOAL](https://github.com/kcat/dsoal) + [OpenAL Soft](https://github.com/kcat/openal-soft) | DSOAL <!--v:dsoal-->5.3.1.904<!--/v-->, OpenAL Soft <!--v:openalsoft-->1.23.1<!--/v--> | Chris Robinson (kcat) | Included in `components/hrtf` (LGPL). Optional for the player (component `hrtf`, unticked by default); the build always includes it |
| DirectX End-User Runtime | June 2010 | Microsoft | download.microsoft.com |
| Visual C++ Redistributable (x86) | <!--v:vcredist-->14.44.35211.0<!--/v--> (latest, resolved at build time) | Microsoft | aka.ms, with the Microsoft signature verified |
| [VulkanCheck](https://github.com/AnomalousNicole/VulkanCheck) | <!--v:vulkancheck-->1.4<!--/v--> (latest release, resolved at build time) | AnomalousNicole | GitHub release, downloaded for every build; stored copy in `stored/vulkancheck` as fallback |
| [Battlefield 1942 Options](https://github.com/AnomalousNicole/BF1942-Installer-Options) | <!--v:options-->1.15.0<!--/v--> | AnomalousNicole | Built from the `installer\BF1942Options` submodule |

### Optional (leave out with `exclude`)

| Id | Component | Version | Author |
|---|---|---|---|
| `bobsiren` | Battle of Britain - disable siren: the Battle of Britain map without the air raid siren. Included in `components/bobsiren` | | Nicole @ MoonGamers |
| `borderless1942` | [Borderless1942](https://github.com/AnomalousNicole/Borderless1942) | <!--v:borderless1942-->1.3.3<!--/v--> | Turnerj (original), LANCommander, Nicole |
| `datafield42` | [DataField42](https://github.com/Ahrkylien/BF1942-DataField42) | <!--v:datafield42-->2.1.0<!--/v--> | Ahrkylien |
| `richpresence` | [Battlefield Rich Presence](https://github.com/community-network/Battlefield-rich-presence) | <!--v:richpresence-->1.6.0<!--/v--> | Gametools Network |
| `dotnet8` | .NET 8 Desktop Runtime (x64), needed by Rich Presence | <!--v:dotnet-->8.0.34<!--/v--> (latest 8.0.x, resolved at build time) | Microsoft |

### Tracked configuration

These are files written for this project. Edit them to change the defaults.

| File | Purpose |
|---|---|
| `components/bf42pp/bf42++.ini` | BF42++ settings |
| `components/dxvk/dxvk.conf` | DXVK settings |
| `components/dgvoodoo2/dgVoodoo.conf` | dgVoodoo2 settings: `stretched_ar`, 4x MSAA, 16x anisotropic filtering, 1024 MB VRAM, no watermark |
| `components/hrtf/alsoft.ini` | OpenAL Soft HRTF settings: 48 kHz, headphones, built-in HRTF |

`components/master_server_patch` is marked `-text` in `.gitattributes`, so git never changes its files: BF1942 Options compares them by SHA-256 (`MasterServerPatch.cs` lists the same files and hashes). Your game folder's `BF1942.exe` and the other files the patch replaces are never shipped, and neither are SafeDisc's copy protection driver files `SECDRV.SYS` and `DrvMgt.dll`, from any folder of the game.

---

## Optional extras

Some community files have no official download, so they are included in `extras\` and added to your installer. Delete a file, or `exclude` its id in `config.json`, to leave it out. See [extras/README.md](extras/README.md) for the exact paths and tested SHA-256 values.

- **Punkbuster42 <!--v:punkbuster-->2.0.0.32<!--/v-->** (community-built installer for PunkBuster)
- **Battlefield 1942 Compatibility Profile** ([PCGamingWiki](https://community.pcgamingwiki.com/files/file/1004-battlefield-1942-compatibility-profile/))
- **Higher resolution UI <!--v:hiresui-->0.1<!--/v-->**
- **Font RFAs:** original, 1x, 2x, 3x, 3.5x and 4x

---

## Branding

Put `WizardImage100.bmp` (164×314) in `branding\` to replace the default Welcome/Finish page image. Higher-DPI sizes are optional. See [branding/README.md](branding/README.md).

---

## build.ps1 options

| Option | Description |
|---|---|
| `-GameDir <path>` | Game folder (overrides `gameDir`) |
| `-Config <path>` | Use a different config file, for example one per community |
| `-Quick` | Compile without the game files. A fast check of the script and components. **Don't distribute the result.** It has the same name as a full build, so it replaces the Setup.exe (and its SHA-256 file) in `output\`: move a release build somewhere else first. |
| `-DownloadOnly` | Download and stage the components, then stop |
| `-Force` | Download everything again instead of using `build\cache` |
| `-Smallest` | Smallest installer: compresses everything as one stream with a 1 GB dictionary. A full build is about 100 MB (5%) smaller, but takes about 16 minutes instead of 2-3 and needs about 12 GB of free RAM. Use it for the builds you publish. |
| `-Span` | Always split the installer into `Setup.exe` + `.bin` files (done automatically when a single file would be over about 4 GB; see [Very large installers](#very-large-installers)) |
| `-Package7z` | Pack the finished installer into one `output\<name>.7z` with 7-Zip. Meant for split builds, so players download one file. Uses an installed 7-Zip, or downloads `7zr.exe` into `build\tools`. |
| `-PackageLevel <0-9>` | 7-Zip compression level for the archive: `0` (store, the default), `1`, `3`, `5`, `7` or `9` (ultra). Implies `-Package7z`. |
| `-PackageVolumeSize <size>` | Split the archive into volumes of that size (`2g`, `700m`, ...), giving `<name>.7z.001`, `.002`, ... Implies `-Package7z`. |
| `-NoInnoUpdate` | Don't install or update Inno Setup with winget; use the installed Inno Setup 7 as it is (for example when offline) |
| `-Standalone` | Build [BF1942 Options on its own](#battlefield-1942-options-on-its-own) instead of the installer: `output\BF1942-Options-Standalone.zip`. Needs no game folder, Inno Setup or Edge |

**What gets created** (all git-ignored):

| Path | Contents |
|---|---|
| `build\cache\` | Downloads (reused between builds) |
| `build\deps\` | Staged components |
| `build\generated.iss` | Settings passed to Inno Setup |
| `build\build.log` | Everything the last build printed, with times, plus the full Inno Setup output (replaced on every run) |
| `build\size-history.json` | Stats of the last successful build for each build type and compression setting: sizes (used to predict whether the next one fits in a single `Setup.exe`), total time and seconds per step |
| `build\VulkanCheck.exe` | The latest release of [VulkanCheck](https://github.com/AnomalousNicole/VulkanCheck) (or the copy in `stored\vulkancheck`) |
| `output\` | Your installer (`Setup.exe`, plus `.bin` files for a split build) |

---

## Very large installers

A single-file `Setup.exe` can be up to 4,200,000,000 bytes (about 4 GB; Inno Setup 6.5.2 raised this from 2 GB). A full build with every extra is about 1.97 GB, or about 1.87 GB with `-Smallest`, so it fits easily.

**What `build.ps1` does:**

1. Before compiling, it decides whether to build a single `Setup.exe` or a split installer:
   - If the files to pack are smaller than the limit, it builds a single `Setup.exe`.
   - Otherwise it predicts the compressed size from the previous build with the same compression setting (saved in `build\size-history.json`). On the first build it uses the typical compression ratio in `size-seed.json` instead. Those seed ratios are measured on the MoonGamers build of this installer, not on a build of this template, so treat them as an estimate; every build you run replaces them with your own figures in `build\size-history.json`. If the prediction is clearly over the limit (by more than 2%), it builds the split installer straight away, so the installer is only compiled once.
   - If neither file has an entry for your compression setting, or the prediction is close to the limit, it tries a single `Setup.exe` first.
2. If a single `Setup.exe` was tried and Inno Setup reports that the file is too large, or the finished `Setup.exe` is bigger than that limit minus a 64 MB safety margin (4,132,891,136 bytes), the build prints a warning and compiles again as a **split installer**.
3. A split installer is a small `Setup.exe` plus data files named after it, each just under 2 GB:

   ```
   output\
   ├── BF1942_Expansions_Setup.exe      # about 2 MB
   ├── BF1942_Expansions_Setup-1.bin
   └── BF1942_Expansions_Setup-2.bin    # only if needed
   ```
4. The build summary lists every file with its size and SHA-256, and the total size.
5. `-Package7z` packs those files into a single `output\BF1942_Expansions_Setup.7z`, so players download one file instead of three:

   ```powershell
   .\build.ps1 -Span -Package7z                          # one .7z, files stored as they are
   .\build.ps1 -Span -PackageVolumeSize 2g               # <name>.7z.001, .002, ... of 2 GB each
   .\build.ps1 -Span -PackageLevel 9                     # compress as well (rarely worth it)
   ```

   The build uses an installed `7z.exe` if there is one (`PATH`, the 7-Zip folder, or its registry key). If 7-Zip is missing, it downloads the standalone console tool `7zr.exe` (pinned by SHA-256 under `tools` in `components.json`) into `build\tools` - nothing is installed, and the tool never ends up in your installer. The loose `Setup.exe` and `.bin` files stay in `output\` next to the archive, and the summary prints every archive file with its size and SHA-256.

   **Why the default is `-mx=0` (store).** Inno Setup has already LZMA2-compressed everything in the installer, so 7-Zip has almost nothing left to find. Measured on a 1.87 GB release build (16 threads):

   | Level | Time | Saved |
   |---|---|---|
   | `-mx=0` (store, default) | 1.6 s | - |
   | `-mx=9` (ultra) | 69 s | 195,916 bytes (0.01%) |

   The archive is there to give players one download, not to make it smaller. Use `-PackageLevel 9` only if every megabyte counts, and expect it to scale with the build: roughly 6 minutes for a 10 GB installer, to save about a megabyte.

   **Volumes.** `-PackageVolumeSize` writes `<name>.7z.001`, `.002`, ... instead of one file, for hosts that cap the upload size. This is not the same as Inno Setup's `.bin` split: players put all the volumes in one folder and extract `.001`, and 7-Zip pulls in the rest by itself.

   **Disk space.** Packing needs room for the loose files *and* the archive at the same time, so budget about twice the installer size in `output\`. Players need the download plus the same amount again to extract, and then the space the game itself takes - worth putting in your download instructions for a large installer.

   Tell players to extract the archive and keep every file in one folder, then run `Setup.exe`.

Before each compile, the build deletes the `Setup.exe` and `.bin` files of the previous build, so an old `.bin` file is never mixed up with a new `Setup.exe`.

**Good to know:**

- **Build time:** the installer is compiled twice only when a single `Setup.exe` was tried and did not fit, which mostly happens on the first build or when your files grow. Use `-Span` to always build the split installer straight away.
- **Sharing:** give players **all** the files and tell them to keep them in the same folder. Setup reads the `.bin` files from the folder `Setup.exe` is in; if one is missing, it asks the player where to find it. A ZIP of all the files is the easiest way to keep them together.
- **Checksums:** publish the SHA-256 of every file, not only of `Setup.exe`.
- **Keeping a single file:** leave out large extras, or `exclude` optional components in `config.json`, until the build fits again.

---

## Antivirus and build.ps1

Some antivirus products flag `build.ps1` as malware, move it to quarantine, or lock it while you edit it. Bitdefender, for example, has reported it as `Heur.BZC.PZQ.Boxter.*`. This is a **false positive**. `Heur` means a *heuristic* detection: the file does not match any known malware, but it does some of the things malicious PowerShell scripts often do.

**Why the script looks suspicious.** To build the installer, `build.ps1` has to:

| What the script does | Why an antivirus scanner is suspicious of it |
|---|---|
| Downloads files with `Net.WebClient` and turns on TLS 1.2 | "Download and run" scripts use the same calls |
| Writes `.exe` files to disk and runs the DirectX redistributable silently (`/Q`) | Malware droppers save and silently start payloads |
| Reads uninstall keys in the registry, can run `winget install` | Looks like system reconnaissance and software installation |
| Deletes temporary files with `-Force` and hides the download progress bar | Looks like an attempt to hide activity |

Each of these is harmless on its own, but together they can push the script over a heuristic threshold. Scanners check a file most closely when it is new or has just changed, so a detection often appears right after cloning, pulling an update, or editing the script. Any change to the file can switch the detection on or off.

**What the script does not do.** It only downloads from the official sources listed in `components.json`, checks every download against its pinned SHA-256 (the unpinned Microsoft runtimes against a valid Microsoft signature and, for .NET, the SHA-512 from Microsoft's release feed; BF42++ against the SHA-256 GitHub lists for its latest release), and writes only inside the repository (`build\`, `output\`). The one exception is Inno Setup 7, which it installs or updates with winget (`JRSoftware.InnoSetup.7`) unless you pass `-NoInnoUpdate`. It is plain text, so you can read all of it before you run it.

**If your antivirus flags it:**

1. Check that your copy is unchanged: `git status` should not list `build.ps1`. If you downloaded a ZIP instead of cloning, compare the file with the one on GitHub.
2. Add an exclusion for the repository folder in your antivirus, for example `C:\repos\BF1942-Installer`.
3. Restore the file with `git checkout -- build.ps1`. This is safer than restoring it from quarantine, because the quarantined copy may contain changes you made yourself.
4. Optional: report the false positive to your antivirus vendor (for Bitdefender: https://www.bitdefender.com/submit/), so other users are not affected.

Only exclude a copy you got from this repository. If `git status` shows changes you did not make, delete the folder and clone it again.

The installer you build is a separate file: an unsigned `Setup.exe` can also trigger SmartScreen or an antivirus warning on players' PCs. See [Distributing your installer](#distributing-your-installer).

---

## Distributing your installer

- **Size:** the installer is a single `.exe` of about 1.97 GB with every extra, or about 1.87 GB when you build it with `-Smallest`. Only a build over about 4 GB is split into `Setup.exe` + `.bin` files, which must be shared together. See [Very large installers](#very-large-installers).
- **SmartScreen:** unsigned installers show *"Windows protected your PC"*. Players click **More info → Run anyway**. Code signing removes this.
- **Antivirus:** some antivirus products are suspicious of new, unsigned installers, especially large ones that bundle tools such as PunkBuster, DXVK or dgVoodoo2. Publishing the SHA-256 and signing the installer both help. If a player's antivirus blocks it, submit the file to that vendor as a false positive.
- **Checksum:** publish the SHA-256 that `build.ps1` prints (one per file for a split installer), so players can verify their download. The same values are in the time-stamped `.txt` file in `output\`.
- **Licenses:** you are redistributing the bundled components, so read [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) first.

---

## Updating components

> [!WARNING]
> **`dxvk2` is locked to 2.7.1**, the DXVK for graphics cards that can't run 3.x; `build.ps1` stops if `components.json` points it to any other version. `dxvk` itself is the latest release (see [Components](#components)): when the build warns that it is a newer minor or major release than VulkanCheck's checks follow, compare and test before you ship that build.

**Versions in the documents.** Every version a component has is filled in by the build, never written by hand: in this README, `docs/TECHNICAL.md` and `THIRD-PARTY-NOTICES.md` it is marked `<!--v:NAME-->VERSION<!--/v-->` (invisible on GitHub), and every build brings those up to date and warns so the change gets committed; in the guides in `docs\manual` it is a `<span data-fill="NAME">`, filled in the PDF the build prints (a `<tr data-needs="NAME">` row is left out when the build left that component out). The names are listed in `Get-Versions` in `build.ps1`.

1. Edit the component's `version`, `url`, `fileName` and `sha256` in `components.json`.
2. Run `.\build.ps1 -Quick` to check it, then do a full build and test an install and uninstall.

BF42++, the Visual C++ redistributable and the .NET 8 Desktop Runtime need no updating - every build already downloads the latest one.

See [CONTRIBUTING.md](CONTRIBUTING.md) for adding new components.

---

## Battlefield 1942 Options

`installer\BF1942Options` is a WinUI 3 app that lets players change their mind after install. Its source is in [BF1942-Installer-Options](https://github.com/AnomalousNicole/BF1942-Installer-Options), which this repository includes as a git submodule. It has one page with every option on it, in a Battlefield 1942 theme (brass and khaki on near-black, with your `branding\` art down the left side when you supply it), and uses the game's `bf1942.ico`, like Setup.

![Battlefield 1942 Options after a default install, Fixes tab: the graphics fix, game fixes, master server patch, display options and DirectPlay](docs/images/options.png)

![The BF42++ Settings tab: HUD, chat and console, 3D map markers, controls, performance, and graphics and files](docs/images/options-bf42pp.png)

![The Programs/Extras tab: the player name, CD key and extras, then the DirectX runtime, Battlefield Rich Presence, the Visual C++ Redistributable, DataField42 and PunkBuster, each with what is installed now and its buttons](docs/images/options-programs-installed.png)

| Can be switched | How |
|---|---|
| Graphics fix: the latest DXVK, DXVK 2.7.1, dgVoodoo2 or None | Swaps `d3d8.dll` / `d3d9.dll`; None removes them, so the game uses its own Direct3D 8 (running Setup again puts a fix back). `dxvk.conf` and `dgVoodoo.conf` stay with the player's settings (each fix reads only its own; a missing one is put back). **Check my graphics card** runs `VulkanCheck.exe`, like Setup |
| BF42++ and 3D positional audio | Each on its own. With BF42++ on, DSOAL is `dsound_next.dll` behind BF42++'s `dsound.dll`; without it, DSOAL is `dsound.dll`. `bf42++.ini` and `alsoft.ini` are kept. With 3D audio off, Apply also turns the game's Hardware acceleration sound option off (`game.setHardware 0`) |
| Font size | Copies one of the fonts Setup keeps in `{app}\Options\Fonts` (from `extras\Fonts` at build time) |
| Higher resolution UI, Battle of Britain siren | Swaps `menu.rfa` / `Battle_of_Britain.rfa` with the modified or original copy |
| Borderless1942 | Its exe, its desktop shortcut and `renderer.setFullScreen` in `VideoDefault.con` |
| Compatibility Profile | `sdbinst` registers or removes `BF1942.sdb` |
| Skip the intro videos | `+restart 1` on the Battlefield 1942 desktop shortcuts |
| Resolution | **Use my screen's resolution** rewrites every `Video*.con`, like Setup |
| BF42++'s own settings | The **BF42++ Settings** tab: every setting in `bf42++.ini` (name tags, chat, 3D map markers, controls, performance, screenshots, round replays and more) as a switch, list or text box (the buddy colours as colour swatches, in order, that can be added, moved and taken out). Pointing at a setting's name shows what it does and BF42++'s default. Apply rewrites only the lines of the settings that changed, so comments, buddy colours and the ignore list stay |
| Player name | **Use this name** works like Setup's *Set your player name*: it copies the profile the game starts with to `Settings\Profiles\<name>` (spaces and characters a folder name can't have become `_`), sets the name in it and makes it the one the game starts with |
| CD key | **Generate a CD key**, only when no valid key, or a public one shared online, is registered (with `generateSerial` off the card is still shown, with the button off). Uninstalling leaves the key |
| Master server patch | Its card says whether every file of the patch is in the game folder: each is checked against the SHA-256 listed in the app (`MasterServerPatch.cs`), and one that is absent or different counts as missing. **Reinstall** acts at once (no Apply), is only enabled while something is missing, and copies the files from `Options\Master server patch` (a standalone copy: its own `Library`), only when that copy matches the hashes itself. The game folder's own files it replaces go to `Options\Backup` first. It also works when `BF1942.exe` itself is missing. With DataField42 installed, its patch in `BF1942.exe` still counts as installed. While DataField42 is installed in the game folder and `BF1942.exe` has its patch, **Reinstall** stays off (the card adds *Remove DataField42 to reinstall.*), whatever else is missing. A reinstalled exe gets DataField42's patch again while DataField42 is installed |

Extras your build left out show as *Not included in this installer*. DirectX, Visual C++, DirectPlay and the game itself always stay installed. DataField42, Battlefield Rich Presence and PunkBuster are separate programs, so they are added and removed on the app's **Programs/Extras** tab (or added by running Setup again, Custom, and removed in Settings > Apps). Running Setup again starts with the font and extras (also 3D audio, Borderless1942 and the Compatibility Profile) as they are in the game folder, and with a separate program that is gone unticked (unless `/COMPONENTS` or `/TASKS` is given), keeps dgVoodoo2 if the game runs it, and keeps the player's settings (profile and player name, controls, video, sound) as well as `bf42++.ini`, `alsoft.ini` and the graphics fix's `dxvk.conf` or `dgVoodoo.conf`. Unticking 3D audio, Borderless1942 or the Compatibility Profile there turns it off. It does set the resolution to the screen's and the window mode again, and puts the required fixes, BF42++ among them, back on. Installing to another folder than the existing install asks first, as the first copy would lose its entry in Installed apps.

- **Where things live.** Setup installs the app in `{app}\Options\App` and keeps every fix it can switch, the master server patch (`Master server patch`), plus the game's original `menu.rfa` and `Battle_of_Britain.rfa`, in `{app}\Options`. Inno Setup stores identical source files once, so the setup file only grows by the app (about 17 MB).
- **Left side.** The installer's art (or the game's name), then **Play**, **Join** (only with a server shortcut), **Join our Discord** (only with `discordUrl`), **Open game folder**, **Troubleshooting guide** and **BF1942 Options guide** (the two PDFs in the game's `manual` folder), and the game folder with **Browse...** to pick another Battlefield 1942 folder (one with `BF1942.exe` in it; it is remembered for the next start). The app runs as administrator, so it starts the game, the folder and the guide through Explorer, which runs them as the signed-in user.
- **Programs/Extras tab.** The player name, CD key and extras cards first, then what is installed of the DirectX runtime, the Visual C++ Redistributable, DataField42, Battlefield Rich Presence and PunkBuster. DataField42, Battlefield Rich Presence and PunkBuster can be installed and removed there at any time, also when they weren't picked during install: Setup keeps their installers in `{app}\Options\Programs`, with `programs.json`, and runs them from there itself. DirectPlay has its own card on the **Fixes** tab, with **Turn on** enabled while it is off. Microsoft's runtimes (DirectX, Visual C++, and the .NET 8 Desktop Runtime Battlefield Rich Presence needs) aren't kept: the app downloads each one from Microsoft when it installs it (DirectX checked against its SHA-256, Visual C++ against Microsoft's signature, .NET 8 against the SHA-512 Microsoft lists). Removing DataField42 also takes its patch out of `BF1942.exe`, which its uninstaller leaves.
- **Layout.** Three tabs, in this order: **Fixes**, **Programs/Extras** and **BF42++ Settings**, with columns of cards that end on the same line (the window fits the tallest tab). The window opens at the size that shows everything, can be made bigger (the page grows with it) but not smaller, and only on a screen too small for it does the options area turn into one scrolling column; the title, Apply and Close always stay in view.
- **What is on** is read from the game folder every time: a file counts as on when it is identical to its copy in `Options`.
- **Admin rights.** The app asks for them (UAC), because it writes to the game folder and to `registryStateKey`, and runs `sdbinst`. It logs every change to `{app}\Options\Options.log`.
- **Build.** `build.ps1` publishes it with the .NET 11 SDK (32-bit, self-contained and trimmed, so players need no .NET or Windows App SDK) to `build\options`, about 70 MB, and adds `options.json` (`registryStateKey`, `generateSerial`, the server shortcut's name and address, `discordUrl`, and the separate programs the build includes) and `cover.bmp` (your largest `branding\WizardImage*.bmp`).
- **Running Setup again** puts back every required fix and the extras it was told to install.
- **Versions.** `build.ps1` writes `versions.json` (the BF42++, DXVK and dgVoodoo2 versions) and Setup puts it in `{app}\Options`; the app shows them next to each fix.

### Battlefield 1942 Options on its own

`.\build.ps1 -Standalone` builds the app for Battlefield 1942 folders this installer did not install (an old CD install, a copy from a friend, another installer). It downloads the same components as an installer build, publishes the app and writes `output\BF1942-Options-Standalone.zip` (about 200 MB), with:

- `BF1942 Options.exe` and its files, with an `options.json` that uses a state key of its own (`SOFTWARE\BF1942 Options`, so it never mixes with an installer's) and lists no separate programs (the app adds them itself). `generateSerial`, the server shortcut and `discordUrl` come from `config.json` as usual.
- `Library\`: every fix and extra the installer would keep in `{app}\Options` (the same folder names), the master server patch in `Master server patch`, `VulkanCheck.exe` and `versions.json`, and in `Programs` the installers of DataField42, Battlefield Rich Presence and Punkbuster42 (the ones the build includes) with `programs.json`. With a game folder (`gameDir` or `-GameDir`) it also has that game's `menu.rfa` and `Battle_of_Britain.rfa` in `Originals`, unless they are the modified ones. Build releases with a clean game folder, so every folder can switch those extras off.
- `Licenses\`: DSOAL's and OpenAL Soft's licences, `LICENSE` and `THIRD-PARTY-NOTICES.md`.

![A standalone copy opened on a game folder without a library: the fixes are greyed out and the message at the bottom offers Set up](docs/images/options-setup.png)

Players extract it anywhere and run `BF1942 Options.exe`. It opens the game folder from the game's registry entry (or the folder it was extracted in), or they pick it with **Browse...**. A folder that has no `Options` library gets a **Set up** button: it copies `Library` to `Options` in the game folder and keeps the folder's own `menu.rfa` and `Battle_of_Britain.rfa` in `Options\Originals`. Nothing in the game changes until **Apply**, and from then on the folder works like one Setup installed. Any file of the folder's own that **Apply** replaces or removes (a `d3d8.dll` or `dsound.dll` from another fix or mod, its `Font.rfa`, ...) is kept in `Options\Backup` first. The troubleshooting guide is written for the installer, so the zip goes without it.

Its **Programs/Extras** tab installs everything else Setup's components page has (except DirectPlay, which is on the **Fixes** tab), downloading Microsoft's runtimes from Microsoft as the copy Setup installs does, the way Setup and its uninstaller do: the DirectX runtime and the Visual C++ Redistributable (install or repair only: other games use them too, and DirectX June 2010 has no uninstaller), DataField42 (in this game folder; Remove also puts back `BF1942.exe` as it was before DataField42 patched it), Battlefield Rich Presence (with the .NET 8 Desktop Runtime, which stays when it is removed) and PunkBuster (Punkbuster42's own installer; Remove takes out `pb` and BF1942's entry in Apps, and the PunkBuster Services when no other game uses them).

![The Programs/Extras tab of a standalone copy: the player name, CD key and extras, then the DirectX runtime, Battlefield Rich Presence, the Visual C++ Redistributable, DataField42 and PunkBuster, each with what is installed now and its buttons](docs/images/options-programs.png)

## Troubleshooting guide

Setup installs `manual\Battlefield 1942 Troubleshooting.pdf` in the game folder, and beside it `manual\Battlefield 1942 Options.pdf`, a guide to everything Battlefield 1942 Options does. Their sources are `docs\manual\Battlefield 1942 Troubleshooting.html` and `docs\manual\Battlefield 1942 Options.html`: `build.ps1` prints every page in `docs\manual` to a PDF in `build\manual` with Microsoft Edge (headless, with a profile of its own), so edit the HTML and rebuild.

## Troubleshooting

| Problem | Fix |
|---|---|
| `Inno Setup 7 was not found` | `winget install --id JRSoftware.InnoSetup.7 --exact`. If winget itself is missing, install *App Installer* from the Microsoft Store, or download Inno Setup 7 from https://jrsoftware.org/isdl.php |
| `winget upgrade failed` | The build carries on with the installed Inno Setup 7. The winget output is in `build\build.log`. |
| `BF1942.exe was not found` | Pass `-GameDir`, set `gameDir` in `config.json`, or copy the game to `game\` |
| `SHA-256 mismatch` | The file on the download server changed. Check the project's release page before updating `components.json`. |
| `SHA-512 mismatch` | The .NET runtime did not match the hash in Microsoft's release feed. Delete `build\cache` and try again. |
| `Could not read the .NET 8.0 release feed` | No connection to `builds.dotnet.microsoft.com`. The build continues with the fallback version pinned in `components.json`. |
| `Could not read the latest release on Casqade/bf42plusplus` (or `dege-diosg/dgVoodoo2`, `AnomalousNicole/VulkanCheck`) | No connection to `api.github.com`, or its hourly limit for requests without a sign-in was reached. The build continues with the release stored in `stored/bf42pp` (or `stored/dgvoodoo2`, `stored/vulkancheck`). |
| Antivirus warning about the dgVoodoo2 zip | Some antivirus products flag tools inside the dgVoodoo2 release (a false positive). The build handles that archive in memory and never saves it (`"cache": false`); only `D3D8.dll` is used. |
| Antivirus quarantines or locks `build.ps1` (for example Bitdefender `Heur.BZC.PZQ.Boxter.*`) | A false positive caused by what the script has to do. See [Antivirus and build.ps1](#antivirus-and-buildps1). |
| "Access denied" on a file in `build\` | Antivirus is scanning a new file. Run the build again; the script already retries for 30 seconds. |
| `Setup.exe` could not be deleted or replaced | An antivirus scan can hold the finished installer open for minutes. The build waits, then renames the old file to `*.old-*` and carries on; leftovers are deleted at the start of the next build. |
| Out of memory while compiling | Close other programs or leave out `-Smallest`. If it still fails, set `"compression": "lzma2/max"` in `config.json` |
| Installer over 4 GB | `build.ps1` splits it into `Setup.exe` + `.bin` files automatically. See [Very large installers](#very-large-installers) |
| Players get the wrong renderer | They can switch it in BF1942 Options, or run `Setup.exe /RENDERER=dxvk`, `/RENDERER=dxvk2` or `/RENDERER=dgvoodoo` |
| Install problems | The setup log is at `%TEMP%\Setup Log YYYY-MM-DD #NNN.txt` |
| `.NET SDK 11 was not found` | `winget install --id Microsoft.DotNet.SDK.11 --exact` - it builds BF1942 Options |
| `The BF1942 Options source is missing` | `installer\BF1942Options` is a git submodule. In a clone, run `git submodule update --init`; after a ZIP download, clone the repository with `git clone --recurse-submodules` instead |
| `Microsoft Edge was not found` / `Edge did not print` | Edge prints the troubleshooting guide to PDF. Install or repair Microsoft Edge, then build again |

---

## How it works

The full technical write-up is in [docs/TECHNICAL.md](docs/TECHNICAL.md), and [docs/WIZARD.md](docs/WIZARD.md) shows the wizard the player sees. The technical write-up covers:

- How DXVK or dgVoodoo2 is chosen
- The order things are installed in
- Every uninstall step, including how PunkBuster games are detected
- The registry layout

**Repository layout:**

```
BF1942-Installer/
├── build.ps1                 # The build: download → stage → compile
├── config.example.json       # Template for your config.json
├── components.json           # Pinned component versions, URLs and SHA-256
├── installer/
│   ├── BF1942-Installer.iss  # Inno Setup script
│   └── BF1942Options/        # Battlefield 1942 Options (git submodule: BF1942-Installer-Options)
├── components/               # Config files (+ LGPL audio libraries) copied into the install, master_server_patch, and settings (the game's Mods\bf1942\Settings, installed instead of your game folder's)
├── stored/                   # The newest BF42++ dsound.dll, DXVK d3d8.dll/d3d9.dll, dgVoodoo2 D3D8.dll and VulkanCheck.exe a build got, used when GitHub can't give the latest
├── extras/                   # Optional files with no official download
├── branding/                 # Your optional artwork (git-ignored)
└── docs/
    ├── TECHNICAL.md          # How it works, in detail
    ├── WIZARD.md             # The wizard, page by page, with screenshots
    ├── images/               # The wizard screenshots and BF1942 Options (all three tabs, and a standalone copy's Set up)
    └── manual/               # The troubleshooting guide and the BF1942 Options guide (HTML), printed to PDF for the game's manual folder
```

---

## Credits

This installer bundles the work of these developers, and all credit goes to them:

- **Master server patch**: [Henk](https://www.moddb.com/games/battlefield-1942/downloads/bf1942-masterbf1942org-patch) (master.bf1942.org)
- **BF42++**: uuuzbf (the original [bf42plus](https://github.com/uuuzbf/bf42plus)), [Casqade](https://github.com/Casqade/bf42plusplus), and sila-skandia (round replays)
- **DXVK**: [Philip Rebohle (doitsujin)](https://github.com/doitsujin/dxvk)
- **dgVoodoo2**: [Dege](https://github.com/dege-diosg/dgVoodoo2)
- **DSOAL / OpenAL Soft**: [Chris Robinson (kcat)](https://github.com/kcat)
- **Borderless1942**: [Turnerj](https://github.com/Turnerj/Borderless1942) (original author), [LANCommander](https://github.com/LANCommander/Borderless1942) (parent fork) and [Nicole](https://github.com/AnomalousNicole/Borderless1942)
- **DataField42**: [Ahrkylien](https://github.com/Ahrkylien/BF1942-DataField42)
- **Battlefield Rich Presence**: [Gametools Network](https://github.com/community-network/Battlefield-rich-presence)
- **Punkbuster42**: the BF1942 community (PunkBuster itself: Even Balance, Inc.)
- **Compatibility Profile**: the PCGamingWiki community
- **Font RFAs and Higher resolution UI**: the BF1942 community
- **Battle of Britain - disable siren**: Nicole @ MoonGamers
- **[Inno Setup](https://jrsoftware.org/isinfo.php)**: Jordan Russell and Martijn Laan

The installer was created by **Nicole @ MoonGamers**.

---

## License

The scripts and configuration in this repository are released under the [MIT License](LICENSE).

- **Bundled components** keep their own licenses. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
- **Battlefield 1942** is © Electronic Arts / DICE. No game files are included, apart from the game's settings files (`components/settings`, the `.con` files of `Mods\bf1942\Settings`).
- This is a community project. It is not affiliated with EA, DICE, Even Balance or any of the projects above.
