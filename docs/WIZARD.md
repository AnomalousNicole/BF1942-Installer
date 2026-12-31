# The installer wizard

What a player sees when they run your `Setup.exe`, page by page.

The screenshots are from an installer built by this repository's `build.ps1` with the stock config ([`config.example.json`](../config.example.json)). Wording, versions and the list of optional components follow your own config, [`components.json`](../components.json) and `extras\`, so your build will differ in the details: the window title is `installerTitle`, the name in the text is `appName`, and a component only appears if you ship it.

| # | Page | Player chooses |
|---|---|---|
| 1 | [Welcome](#1-welcome) | - |
| 2 | [Readme & Credits](#2-readme--credits) | - |
| 3 | [Select Destination Location](#3-select-destination-location) | Install folder |
| 4 | [Select Components](#4-select-components) | Recommended or Custom, optional components, font size |
| 5 | [Select Additional Tasks](#5-select-additional-tasks) and Player name | Desktop shortcuts, skip intro videos, player name (the Player name page only when that task is ticked) |
| 6 | [Ready to Install](#6-ready-to-install) | - (review) |
| 7 | [Installing](#7-installing) | - |
| 8 | [Completing](#8-completing) | Launch the game |

After install, players change their choices in [Battlefield 1942 Options](#after-install-battlefield-1942-options) instead of running Setup again.

---

## 1. Welcome

![Welcome page](images/wizard/01-welcome.jpg)

Names the game and expansions, then lists every bundled community tool as "name by author", with the version taken from `components.json` at compile time. Tools you exclude are not listed. The first line is the master server patch by Henk (bf1942.org), which has no version.

The image on the left comes from `branding\WizardImage100.bmp` (and the higher-DPI sizes). Without it, Inno Setup's default image is used - see [branding/README.md](../branding/README.md).

## 2. Readme & Credits

The full credits, links to every project's home page, and notes on what the installer does. REQUIRED FIXES starts with the master server patch (by Henk, for master.bf1942.org), its ModDB page and what it does: the online server list works again, as GameSpy closed in 2014. It is one scrolling page; here it is in four steps.

![Readme and credits, top](images/wizard/02-readme-credits.jpg)

<details>
<summary>The rest of the page</summary>

Required fixes continued, then the optional components:

![Readme and credits, part 2](images/wizard/03-readme-credits-2.jpg)

![Readme and credits, part 3](images/wizard/04-readme-credits-3.jpg)

And the notes at the end - serial handling, the skip-intro option and how to uninstall:

![Readme and credits, part 4](images/wizard/05-readme-credits-4.jpg)

</details>

## 3. Select Destination Location

![Select Destination Location](images/wizard/06-select-destination.jpg)

The default folder is `defaultInstallDir` in `config.json`. The required disk space is measured at build time.

With `appendEAGamesFolder` on, a folder the player picks with **Browse...** gets `EA Games\Battlefield 1942` added (only `Battlefield 1942` for an `EA Games` folder, nothing for a folder whose name starts with `Battlefield 1942`). A folder the player types is used exactly as typed, so they can still remove `EA Games` (for example `D:\Games\Battlefield 1942`).

The folder must be empty or not exist yet. When it already has files in it, such as another copy of the game, **Next** says so, names a file it found (and whether it is hidden), and stays on the page, so nothing that is already there gets overwritten. A copy of the game this Setup installed is the exception: running Setup again there updates it.

When the game is already installed in another folder, **Next** asks before installing a second copy, or before updating an older copy in the chosen folder: the copy Installed apps lists now stays, but it loses its entry there.

## 4. Select Components

![Select Components](images/wizard/07-select-components.jpg)

**Recommended installation** ticks the game, the required fixes, HRTF 3D audio and the default font. **Custom installation** (shown) opens up the optional components, which start unticked, apart from **HRTF - DSOAL + OpenAL Soft (3D audio)**, which is ticked and can be unticked. The game and the required fixes are always installed and cannot be unticked; the first required fix is **Master server patch (Henk, master.bf1942.org) - the online server list**, which installs `BF1942.exe` and its files in `Mods` from `components\master_server_patch` in place of your game folder's copies; the renderer line shows both DXVK and the dgVoodoo2 fallback, because which one is installed is decided by the graphics card, not by the player.

Scrolling down reaches the rest of the extras and the font, where exactly one size can be picked:

![Select Components, font sizes](images/wizard/08-select-components-2.jpg)

Borderless1942, DataField42 and Battlefield Rich Presence are hidden on 32-bit Windows. Anything listed in `exclude`, or missing from `extras\`, is not offered at all. When Setup runs again over an existing install, the font and extras start the way they are in the game folder, so changes made in BF1942 Options since are kept.

## 5. Select Additional Tasks

![Select Additional Tasks](images/wizard/09-additional-tasks.jpg)

Desktop shortcuts and the intro videos. The Borderless1942 shortcut only appears when that component is selected, and **Skip the intro videos** adds `+restart 1` to the shortcut rather than deleting anything. Setting `serverAddress` in `config.json` adds one more shortcut here, which joins your server directly. **Create a desktop shortcut to Battlefield 1942 Options** (ticked by default) adds the app that turns the fixes and extras on or off after install; its Start menu shortcut is always created.

**Set your player name** (unticked by default) adds a *Player name* page right after this one. The name goes in a new game profile named after the player, which the game then starts with; the box starts with the name the game folder has now. Spaces and characters that can't be in a folder name become `_` in the profile's name, not in the player name. **Next** refuses an empty name, a name with `"` and characters outside printable ASCII, and the box takes at most 32 characters.

![Player name](images/wizard/10-player-name.jpg)

The Ready to Install summary then lists the name and the game profile it goes in.

## 6. Ready to Install

The last chance to go back. The summary lists the destination, the setup type, every selected component and task - and, below those, what the installer detected about this PC.

![Ready to Install](images/wizard/11-ready-to-install.jpg)

<details>
<summary>The rest of the summary</summary>

![Ready to Install, part 2](images/wizard/12-ready-to-install-2.jpg)

The **Graphics renderer** section is the result of `VulkanCheck.exe`: every GPU is listed with its Vulkan version and whether it supports the bundled DXVK, followed by the choice that was made. Under **Windows prerequisites**, each Microsoft dependency is shown as it will be handled, so a player can see in advance that nothing extra will be installed:

![Ready to Install, part 3](images/wizard/13-ready-to-install-3.jpg)

</details>

## 7. Installing

![Installing](images/wizard/14-installing.jpg)

Extracts the game and the selected components, then runs the prerequisites that were reported as missing.

## 8. Completing

![Completing](images/wizard/15-finish.jpg)

Says Battlefield 1942 is installed, then tells the player about Battlefield 1942 Options:

> Want to change something later? Open Battlefield 1942 Options. It turns the fixes and extras on or off, changes the graphics fix, font size and player name, and reinstalls the master server patch if it goes missing.
>
> Where to find it:
> - Start menu: search for Battlefield 1942 Options
> - Desktop: its shortcut, if you kept it ticked
> - Game folder: Options\App\BF1942 Options.exe

The same text follows on the page that asks to restart, when Setup needs one.

It offers to launch the game, which then runs as the player rather than as administrator. The uninstaller is registered with Windows, so the install can be removed from Settings > Apps > Installed apps.

---

## After install: Battlefield 1942 Options

![Battlefield 1942 Options after a default install, Fixes tab: the graphics fix, game fixes, master server patch, display options and DirectPlay](images/options.png)

Setup installs **Battlefield 1942 Options** with a Start menu shortcut, and a desktop shortcut unless the player unticks it on the [Select Additional Tasks](#5-select-additional-tasks) page. It turns the graphics fix, BF42++, 3D audio, the extras and the font size on or off without the setup file, changes the player name like the Player name page does, reinstalls the master server patch when one of its files is missing (the **Master server patch** card on the **Fixes** tab), and has **Play** and the troubleshooting guide. Its **BF42++ Settings** tab has BF42++'s own settings from `bf42++.ini`, and pointing at a setting's name explains it. Each tab shows in two columns, or in three on a screen too short for two, and the window fits the taller tab, so it opens without scrolling. The screenshot shows it right after an install from the stock config, with a player name set; **Join** and **Join our Discord** appear when `serverAddress` and `discordUrl` are set, and your `branding\` art fills the left side. See [Battlefield 1942 Options](../README.md#battlefield-1942-options) in the README for what each option does.

![The BF42++ Settings tab: HUD, chat and console, 3D map markers, controls, performance, and graphics and files](images/options-bf42pp.png)
