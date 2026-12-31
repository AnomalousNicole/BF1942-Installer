# Third-party notices

This repository contains **no unmodified game files** apart from the game's settings files (`components/settings`: the `.con` files of `Mods\bf1942\Settings`, © Electronic Arts / DICE), which Setup installs so every install starts with the same settings. The third-party binaries it includes are the LGPL audio libraries and the optional extras listed below. The modified game files, the Battle of Britain map without the air raid siren and the master server patch, are also listed below. `build.ps1` downloads every other component from its official source when you build, and checks its SHA-256.

> [!IMPORTANT]
> **If you distribute an installer you built,** you are redistributing everything inside it. Check each project's terms first. Several projects publish no license file, so their authors keep all rights. Ask them before sharing their work widely.

## Downloaded at build time

| Component | Version | Author | License | Source |
|---|---|---|---|---|
| BF42++ | `dsound.dll` of the latest release (<!--v:bf42pp-->2.1<!--/v--> in the last build), or the copy in `stored/bf42pp` | uuuzbf (original bf42plus), Casqade, and sila-skandia (round replays) | No license file published in the repository | https://github.com/Casqade/bf42plusplus (fork of [uuuzbf/bf42plus](https://github.com/uuuzbf/bf42plus)) |
| DXVK | `x32/d3d8.dll` and `x32/d3d9.dll` of the latest release (<!--v:dxvk-->3.2.1<!--/v--> in the last build), or the copy in `stored/dxvk`, and of <!--v:dxvk2-->2.7.1<!--/v--> (pinned) | Philip Rebohle and contributors | zlib | https://github.com/doitsujin/dxvk |
| dgVoodoo2 | `MS/x86/D3D8.dll` of the latest release (<!--v:dgvoodoo2-->2.87.8<!--/v--> in the last build), or the copy in `stored/dgvoodoo2` | Dege | Freeware; see the readme in the release | https://github.com/dege-diosg/dgVoodoo2 |
| Borderless1942 | <!--v:borderless1942-->1.3.3<!--/v--> | Turnerj (original), LANCommander, Nicole | No license file published | https://github.com/AnomalousNicole/Borderless1942 (fork of LANCommander/Borderless1942, originally Turnerj/Borderless1942) |
| DataField42 | <!--v:datafield42-->2.1.0<!--/v--> | Ahrkylien | MIT | https://github.com/Ahrkylien/BF1942-DataField42 |
| Battlefield Rich Presence | <!--v:richpresence-->1.6.0<!--/v--> | Gametools Network | MIT | https://github.com/community-network/Battlefield-rich-presence |
| DirectX End-User Runtime | June 2010 | Microsoft | Microsoft redistributable terms | https://www.microsoft.com/download/details.aspx?id=8109 |
| Visual C++ Redistributable (x86) | latest (<!--v:vcredist-->14.44.35211.0<!--/v--> in the last build) | Microsoft | Microsoft redistributable terms | https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist |
| .NET 8 Desktop Runtime (x64) | latest 8.0.x (<!--v:dotnet-->8.0.34<!--/v--> in the last build) | Microsoft | MIT (.NET) / Microsoft terms | https://dotnet.microsoft.com/download/dotnet/8.0 |
| VulkanCheck | `VulkanCheck.exe` of the latest release (<!--v:vulkancheck-->1.4<!--/v--> in the last build), or the copy in `stored/vulkancheck` | AnomalousNicole | See the repository | https://github.com/AnomalousNicole/VulkanCheck |

## Inside Battlefield 1942 Options

[BF1942-Installer-Options](https://github.com/AnomalousNicole/BF1942-Installer-Options) <!--v:options-->1.15.0<!--/v--> (MIT, a git submodule at `installer\BF1942Options`) is published self-contained, so the installer also ships:

| Component | Author | License | Source |
|---|---|---|---|
| .NET 11 runtime | Microsoft | MIT | https://github.com/dotnet/runtime |
| Windows App SDK (WinUI 3) | Microsoft | MIT | https://github.com/microsoft/WindowsAppSDK |
| WebView2 loader (`WebView2Loader.dll`, `Microsoft.Web.WebView2.Core.dll`, pulled in by WinUI) | Microsoft | WebView2 SDK license (redistributable) | https://www.nuget.org/packages/Microsoft.Web.WebView2 |

## Included in this repository

| Component | Files | Author | License | Source code |
|---|---|---|---|---|
| DSOAL (based on Wine DirectSound; version resource <!--v:dsoal-->5.3.1.904<!--/v-->) | `components/hrtf/dsound_next.dll` | Chris Robinson (kcat), Wine project | LGPL-2.1 (`components/hrtf/DSOAL-LICENSE.txt`) | https://github.com/kcat/dsoal |
| OpenAL Soft <!--v:openalsoft-->1.23.1<!--/v--> | `components/hrtf/dsoal-aldrv.dll` | Chris Robinson (kcat) and contributors | LGPL-2.0-or-later (`components/hrtf/OpenAL-Soft-COPYING.txt`) | https://github.com/kcat/openal-soft/tree/1.23.1 |
| Master server patch, for master.bf1942.org | `components/master_server_patch`: `BF1942.exe` (1.61, dated 23 Feb 2022), `Mods/bf1942/contentCrc32.con`, `Init.con` and `Mod.dll`, `Mods/XPack1/Mod.dll`, `Mods/XPack2/Mod.dll` | Henk | See its download page; redistributed as the BF1942 community distributes it. Patched Battlefield 1942 files; the originals are © Electronic Arts / DICE | https://www.moddb.com/games/battlefield-1942/downloads/bf1942-masterbf1942org-patch |
| Battle of Britain - disable siren | `components/bobsiren/Battle_of_Britain.rfa` | Nicole @ MoonGamers | Modified Battlefield 1942 map; the original map is © Electronic Arts / DICE | |

The audio libraries are unmodified builds. The installer also copies their license texts to `Licenses\` in the game folder. `alsoft.ini` is a configuration file written for this project.

## Optional extras (`extras/`)

These are included in the repository, because they have no official download. See [extras/README.md](extras/README.md).

| Component | Author |
|---|---|
| Punkbuster42 <!--v:punkbuster-->2.0.0.32<!--/v--> (community-built installer) | BF1942 community; the PunkBuster software it installs is by Even Balance, Inc. (proprietary) |
| Battlefield 1942 Compatibility Profile | PCGamingWiki community: https://community.pcgamingwiki.com/files/file/1004-battlefield-1942-compatibility-profile/ |
| Font RFAs, Higher resolution UI <!--v:hiresui-->0.1<!--/v--> | BF1942 community |

## Build tools

| Tool | License |
|---|---|
| [Inno Setup](https://jrsoftware.org/isinfo.php) (Jordan Russell, Martijn Laan) | Inno Setup License. Built installers contain the Inno Setup runtime. https://jrsoftware.org/files/is/license.txt |

## Game

Battlefield 1942, The Road to Rome and Secret Weapons of WWII are © Electronic Arts / DICE. No game files are included. Builders must use their own copy of the game.

This project is a community effort. It is not affiliated with or endorsed by Electronic Arts, DICE, Even Balance or any of the projects above.
