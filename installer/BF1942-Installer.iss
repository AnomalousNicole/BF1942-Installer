; Battlefield 1942 & Expansions Installer
; https://github.com/AnomalousNicole/BF1942-Installer
;
; Do not compile this file directly - run build.ps1 from the repository root.
; build.ps1 downloads the components and VulkanCheck.exe (github.com/AnomalousNicole/VulkanCheck) and writes build\generated.iss
; (your settings from config.json + component versions from components.json), included below.

#if Ver < EncodeVer(7, 0, 0)
  #error Inno Setup 7 or newer is required.
#endif
#define Root ExtractFileDir(RemoveBackslashUnlessRoot(SourcePath))
#if !FileExists(Root + "\build\generated.iss")
  #error build\generated.iss was not found - run build.ps1 from the repository root instead of compiling this script directly.
#endif
#include "..\build\generated.iss"

#define VCVer GetVersionNumbersString(Deps + "\vcredist\VC_redist.x86.exe")
#define DotNetVer Ver_dotnet8
#define StateKeyParent ExtractFileDir(StateKey)
#define HasFontPack (Has_font_original || Has_font_1x || Has_font_2x || Has_font_3x || Has_font_35x || Has_font_4x)
#if !HasFontPack
  #error No font in extras\Fonts - the game's own Font.rfa is not shipped, so at least one font is required
#endif
; Pre-selected font: 2x when present, otherwise the closest available size
#if Has_font_2x
  #define DefaultFont "x2"
  #define DefaultFontDir "2x"
#elif Has_font_1x
  #define DefaultFont "x1"
  #define DefaultFontDir "1x"
#elif Has_font_3x
  #define DefaultFont "x3"
  #define DefaultFontDir "3x"
#elif Has_font_35x
  #define DefaultFont "x35"
  #define DefaultFontDir "3.5x"
#elif Has_font_4x
  #define DefaultFont "x4"
  #define DefaultFontDir "4x"
#else
  #define DefaultFont "original"
  #define DefaultFontDir "Original"
#endif

; ---- Welcome page list of included community tools ----
#define WelcomeTools "%n  • Master server patch by Henk (bf1942.org)%n  • BF42++ " + Ver_bf42pp + " by uuuzbf, Casqade and sila-skandia%n  • DXVK " + Ver_dxvk + " and " + Ver_dxvk2 + " by Philip Rebohle (doitsujin)%n  • dgVoodoo2 " + Ver_dgvoodoo2 + " by Dege (dege-diosg)%n  • DSOAL + OpenAL Soft by Chris Robinson (kcat)"
#if Has_borderless1942
  #define WelcomeTools WelcomeTools + "%n  • Borderless1942 " + Ver_borderless1942 + " by Turnerj, LANCommander and Nicole"
#endif
#if Has_datafield42
  #define WelcomeTools WelcomeTools + "%n  • DataField42 " + Ver_datafield42 + " by Ahrkylien"
#endif
#if Has_bobsiren
  #define WelcomeTools WelcomeTools + "%n  • Battle of Britain - disable siren by Nicole @ MoonGamers"
#endif
#if Has_richpresence
  #define WelcomeTools WelcomeTools + "%n  • Battlefield Rich Presence " + Ver_richpresence + " by Gametools Network"
#endif
#if CreatedBy != ""
  #define CreatedLine "%n%nInstaller created by " + CreatedBy + "."
#else
  #define CreatedLine ""
#endif

; ---- Finish page: what BF1942 Options is for and where to find it ----
#define OptionsInfo "%n%nWant to change something later? Open Battlefield 1942 Options. It turns the fixes and extras on or off, changes the graphics fix, font size and player name, and reinstalls the master server patch if it goes missing.%n%nWhere to find it:%n  • Start menu: search for Battlefield 1942 Options%n  • Desktop: its shortcut, if you kept it ticked%n  • Game folder: Options\App\BF1942 Options.exe"

; Which graphics cards DXVK suits, where Setup has to ask because its check couldn't run
#define DxvkHint "recommended for NVIDIA GeForce GTX 750/900 or newer, AMD Radeon RX 5000 or newer and Intel Iris Xe or Arc, with up-to-date drivers"

#pragma message "BF42++ " + Ver_bf42pp + " | DXVK " + Ver_dxvk + " | DXVK (older graphics cards) " + Ver_dxvk2 + " | dgVoodoo2 " + Ver_dgvoodoo2 + " | VC++ " + VCVer

[Setup]
AppId={{{#AppIdGuid}}
AppName={#AppName}
AppVersion=1.61
AppVerName={#AppName}
AppPublisher={#AppPublisher}
AppComments=Battlefield 1942, The Road to Rome and Secret Weapons of WWII with community fixes
DefaultDirName={#DefaultDir}
DisableDirPage=no
; The folder must be new or empty (InstallFolderAllowed), so Inno's own "already exists, install anyway?" is not asked
DirExistsWarning=no
DisableWelcomePage=no
DisableProgramGroupPage=yes
DisableReadyPage=no
PrivilegesRequired=admin
; Windows 10 version 1809 (build 17763) or later: the oldest Windows that BF1942 Options (WinUI) runs on
MinVersion=10.0.17763
WizardStyle=modern
#if GameIcon != ""
SetupIconFile={#GameIcon}
#endif
#if WizardImages != ""
; Left panel of the Welcome/Finish pages - branding\WizardImage*.bmp
WizardImageFile={#WizardImages}
#endif
UninstallDisplayIcon={app}\BF1942.exe
UninstallDisplayName={#AppName}
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBase}
; A single Setup.exe can hold up to 4,200,000,000 bytes. build.ps1 defines SPAN when the build does not fit,
; which keeps Setup.exe small and puts the data in <OutputBase>-1.bin, -2.bin, ... next to it
Compression={#Compression}
SolidCompression=yes
; build.ps1 picks the thread count for this PC. With -Smallest it compresses one stream with a 1 GB
; dictionary instead (about 5% smaller, much slower); 1 GB is the most a 32-bit Setup supports.
LZMANumBlockThreads={#LzmaThreads}
#if LzmaDict > 0
LZMADictionarySize={#LzmaDict}
#endif
#ifdef SPAN
DiskSpanning=yes
; Just under 2 GB per slice, so every file stays easy to upload and copy ("max" would mean unlimited)
DiskSliceSize=2100000000
#else
DiskSpanning=no
#endif
SetupLogging=yes
VersionInfoDescription={#InstallerTitle}
VersionInfoCompany={#AppPublisher}

[Messages]
SetupWindowTitle={#InstallerTitle}
UninstallAppTitle={#InstallerTitle}
UninstallAppFullTitle={#InstallerTitle}
WelcomeLabel1=Welcome to the {#InstallerTitle}
WelcomeLabel2=This wizard installs Battlefield 1942 with The Road to Rome and Secret Weapons of WWII, pre-configured to run on modern Windows.%n%nIncluded community tools/fixes:{#WelcomeTools}{#CreatedLine}
; The last page says what BF1942 Options is for and where it is (the Start menu shortcut is always made)
FinishedLabel=Battlefield 1942 is installed.{#OptionsInfo}
FinishedLabelNoIcons=Battlefield 1942 is installed.{#OptionsInfo}
FinishedRestartLabel=To finish installing Battlefield 1942, Setup must restart your computer.{#OptionsInfo}%n%nWould you like to restart now?

[Types]
Name: "recommended"; Description: "Recommended installation"
Name: "custom"; Description: "Custom installation"; Flags: iscustom

[Components]
Name: "game"; Description: "Battlefield 1942 + The Road to Rome + Secret Weapons of WWII"; Types: recommended custom; Flags: fixed
Name: "required"; Description: "Required fixes (always installed)"; Types: recommended custom; Flags: fixed
Name: "required\masterserver"; Description: "Master server patch (Henk, master.bf1942.org) - the online server list"; Types: recommended custom; Flags: fixed
Name: "required\bf42pp"; Description: "BF42++ {#Ver_bf42pp} (uuuzbf, Casqade, sila-skandia)"; Types: recommended custom; Flags: fixed
Name: "required\renderer"; Description: "DXVK {#Ver_dxvk} (auto-detected), DXVK {#Ver_dxvk2} for older graphics cards, or dgVoodoo2 {#Ver_dgvoodoo2} fallback"; Types: recommended custom; Flags: fixed
Name: "required\directx"; Description: "DirectX End-User Runtime (June 2010) (only if missing)"; Types: recommended custom; Flags: fixed
Name: "required\vcredist"; Description: "Visual C++ Redistributable x86 {#VCVer} (only if missing)"; Types: recommended custom; Flags: fixed
Name: "required\directplay"; Description: "Enable Windows DirectPlay feature (only if not enabled)"; Types: recommended custom; Flags: fixed
; 3D audio is unticked unless the player ticks it (Custom); BF1942 Options turns it on or off later as well
Name: "hrtf"; Description: "HRTF - DSOAL + OpenAL Soft (3D audio)"; Types: custom
#if Has_bobsiren
Name: "bobsiren"; Description: "Battle of Britain - disable the air raid siren (Nicole @ MoonGamers)"; Types: custom
#endif
; Borderless1942 and Battlefield Rich Presence are 64-bit only - hidden on 32-bit Windows
#if Has_borderless1942
Name: "borderless"; Description: "Borderless1942 {#Ver_borderless1942} (Turnerj, LANCommander, Nicole) - borderless window launcher"; Types: custom; Check: IsWin64
#endif
#if Has_datafield42
Name: "datafield"; Description: "DataField42 {#Ver_datafield42} (Ahrkylien) - automatic map/mod downloader"; Types: custom; Check: IsWin64
#endif
#if Has_richpresence
Name: "richpresence"; Description: "Battlefield Rich Presence {#Ver_richpresence} (Gametools Network) - show your BF1942 game in Discord"; Types: custom; Check: IsWin64
#endif
#if Has_punkbuster42
Name: "punkbuster"; Description: "Punkbuster42 - community installer for PunkBuster anti-cheat (online play)"; Types: custom
#endif
#if Has_compat
Name: "compat"; Description: "Battlefield 1942 Compatibility Profile (only if you get crashes)"; Types: custom
#endif
#if Has_hiresui
Name: "hiresui"; Description: "Higher resolution UI - 0.1 (sharper menus and HUD)"; Types: custom
#endif
#if HasFontPack
Name: "font"; Description: "Font"; Types: recommended custom; Flags: fixed
  #if Has_font_original
Name: "font\original"; Description: "BF1942 Original Font - for 800x600 / 1024x768"; {#DefaultFont == "original" ? "Types: recommended; " : ""}Flags: exclusive
  #endif
  #if Has_font_1x
Name: "font\x1"; Description: "Font size: 1x - for 1280x720 / 1366x768"; {#DefaultFont == "x1" ? "Types: recommended; " : ""}Flags: exclusive
  #endif
  #if Has_font_2x
Name: "font\x2"; Description: "Font size: 2x (most common) - for 1920x1080"; Types: recommended; Flags: exclusive
  #endif
  #if Has_font_3x
Name: "font\x3"; Description: "Font size: 3x - for 2560x1440"; {#DefaultFont == "x3" ? "Types: recommended; " : ""}Flags: exclusive
  #endif
  #if Has_font_35x
Name: "font\x35"; Description: "Font size: 3.5x - for 3440x1440 / 2560x1600"; {#DefaultFont == "x35" ? "Types: recommended; " : ""}Flags: exclusive
  #endif
  #if Has_font_4x
Name: "font\x4"; Description: "Font size: 4x - for 3840x2160 (4K)"; {#DefaultFont == "x4" ? "Types: recommended; " : ""}Flags: exclusive
  #endif
#endif

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut to BF1942.exe"; GroupDescription: "Shortcuts:"
#if ServerAddress != ""
Name: "servericon"; Description: "Create a ""{#ServerName}"" desktop shortcut (joins {#ServerAddress})"; GroupDescription: "Shortcuts:"
#endif
#if Has_borderless1942
Name: "borderlessicon"; Description: "Create a desktop shortcut for Borderless1942 (uses your primary monitor resolution)"; GroupDescription: "Shortcuts:"; Components: borderless
#endif
; Ticked by default; untick it for no desktop shortcut (the Start menu one is always there)
Name: "optionsicon"; Description: "Create a desktop shortcut to Battlefield 1942 Options, the app that turns the fixes and extras on or off after install"; GroupDescription: "Shortcuts:"
Name: "skipintro"; Description: "Skip the intro videos (adds +restart 1 to the shortcut)"; GroupDescription: "Game options:"
; Asks for the name on the next page, creates a profile with it and makes it the one the game starts with
Name: "playername"; Description: "Set your player name (creates a game profile with your name)"; GroupDescription: "Game options:"; Flags: unchecked

[Files]
; Helper used to decide between DXVK {#Ver_dxvk}, DXVK {#Ver_dxvk2} and dgVoodoo2 (Setup runs it from {tmp}; BF1942 Options' copy is installed below)
Source: "{#BuildDir}\VulkanCheck.exe"; Flags: dontcopy

; Base game (the Tools folder is not shipped - DirectX/DirectPlay are handled by the installer)
#ifndef QUICK
; The game folder's own Font.rfa is never shipped - Font.rfa always comes from the Font component
; The files of the master server patch always come from components\master_server_patch, never from the game folder
; (the same list is in BF1942 Options' MasterServerPatch.cs).
; Patch Data is not shipped: EA's 1.6 patch kept a copy of its expansion files there for an expansion installed after it.
; The game never reads it, its files are the same as in Mods, and its XPack1\Mod.dll is the SafeDisc one, which doesn't
; match the master server patch.
; SECDRV.SYS and DrvMgt.dll (the SafeDisc copy protection driver, which Windows blocks) are never shipped, in any folder.
; fpupdate.exe (the old EA patch updater) is never shipped either.
Source: "{#GameDir}\*"; Excludes: "\Mods\bf1942\Archives\Font.rfa,\Tools,\Mods\bf1942\Settings,\BF1942.exe,\Mods\bf1942\contentCrc32.con,\Mods\bf1942\Init.con,\Mods\bf1942\Mod.dll,\Mods\XPack1\Mod.dll,\Mods\XPack2\Mod.dll,\Patch Data,SECDRV.SYS,DrvMgt.dll,\fpupdate.exe"; DestDir: "{app}"; Components: game; Flags: ignoreversion recursesubdirs createallsubdirs
#endif
; The player's settings (profile and player name, controls, video, sound, server settings) only go in when missing,
; so running Setup again keeps them. Setup sets the screen resolution and windowed mode in them afterwards.
; They come from a copy of the game's Mods\bf1942\Settings kept in the repository (components\settings), never from
; the game folder, so every build installs the same settings.
#if !FileExists(Root + "\components\settings\Profile.con")
  #error The game's settings are missing from components\settings
#endif
Source: "{#Root}\components\settings\*"; DestDir: "{app}\Mods\bf1942\Settings"; Components: game; Flags: onlyifdoesntexist recursesubdirs createallsubdirs
; /COMPONENTS without a font: the default font, unless the game folder has a font already (see NoFontSelected)
Source: "{#Extras}\Fonts\{#DefaultFontDir}\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Check: NoFontSelected; Flags: onlyifdoesntexist

; Troubleshooting guide and BF1942 Options guide (every page in docs\manual), next to the game manual. build.ps1 prints them to PDF in build\manual
Source: "{#ManualDir}\*.pdf"; DestDir: "{app}\manual"; Flags: ignoreversion

; BF1942 Options (a WinUI app, installer\BF1942Options) turns the fixes and extras on and off after install.
; build.ps1 publishes it self-contained to build\options; it runs from {app}\Options\App. It switches between the
; copies kept in {app}\Options: every fix it can turn on, and the original game files that the extras replace.
; Files that are also installed elsewhere are stored once in the setup file.
Source: "{#OptionsDir}\*"; DestDir: "{app}\Options\App"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#BuildDir}\VulkanCheck.exe"; DestDir: "{app}\Options"; Flags: ignoreversion
; The versions of the fixes in the library, which BF1942 Options shows (build.ps1 writes it)
Source: "{#BuildDir}\versions.json"; DestDir: "{app}\Options"; Flags: ignoreversion
; The separate programs' installers, whatever was picked, so BF1942 Options can add and remove them later
; (DataField42 and Battlefield Rich Presence only run on 64-bit Windows). Setup runs them from there too
Source: "{#BuildDir}\programs.json"; DestDir: "{app}\Options\Programs"; Flags: ignoreversion
Source: "{#Deps}\master_server_patch\*"; DestDir: "{app}\Options\Master server patch"; Flags: ignoreversion recursesubdirs
Source: "{#Deps}\bf42pp\*"; DestDir: "{app}\Options\BF42++"; Flags: ignoreversion
Source: "{#Deps}\hrtf\*"; Excludes: "*.txt"; DestDir: "{app}\Options\DSOAL"; Flags: ignoreversion
Source: "{#Deps}\dxvk\*"; DestDir: "{app}\Options\DXVK"; Flags: ignoreversion
; DXVK 2.7.1 uses the same dxvk.conf as DXVK 3.x (2.7.1 ignores the options it doesn't know)
Source: "{#Deps}\dxvk2\*"; Excludes: "*.dxvk-cache,dxvk.conf"; DestDir: "{app}\Options\DXVK2"; Flags: ignoreversion
Source: "{#Deps}\dxvk\dxvk.conf"; DestDir: "{app}\Options\DXVK2"; Flags: ignoreversion
Source: "{#Deps}\dgvoodoo2\*"; DestDir: "{app}\Options\dgVoodoo2"; Flags: ignoreversion
#if Has_borderless1942
Source: "{#Deps}\borderless1942\Borderless1942.exe"; DestDir: "{app}\Options\Borderless1942"; Check: IsWin64; Flags: ignoreversion
#endif
#if Has_compat
Source: "{#Extras}\CompatProfile\BF1942.sdb"; DestDir: "{app}\Options\Compatibility Profile"; Flags: ignoreversion
#endif
#ifndef QUICK
  #if Has_hiresui
Source: "{#Extras}\HiResUI\menu.rfa"; DestDir: "{app}\Options\Higher resolution UI"; Flags: ignoreversion
Source: "{#GameDir}\Mods\bf1942\Archives\menu.rfa"; DestDir: "{app}\Options\Originals"; Flags: ignoreversion
  #endif
  #if Has_bobsiren
Source: "{#Deps}\bobsiren\Battle_of_Britain.rfa"; DestDir: "{app}\Options\Battle of Britain disable siren"; Flags: ignoreversion
Source: "{#GameDir}\Mods\bf1942\Archives\bf1942\levels\Battle_of_Britain.rfa"; DestDir: "{app}\Options\Originals"; Flags: ignoreversion
  #endif
#endif
#if Has_font_original
Source: "{#Extras}\Fonts\Original\Font.rfa"; DestDir: "{app}\Options\Fonts\Original"; Flags: ignoreversion
#endif
#if Has_font_1x
Source: "{#Extras}\Fonts\1x\Font.rfa"; DestDir: "{app}\Options\Fonts\1x"; Flags: ignoreversion
#endif
#if Has_font_2x
Source: "{#Extras}\Fonts\2x\Font.rfa"; DestDir: "{app}\Options\Fonts\2x"; Flags: ignoreversion
#endif
#if Has_font_3x
Source: "{#Extras}\Fonts\3x\Font.rfa"; DestDir: "{app}\Options\Fonts\3x"; Flags: ignoreversion
#endif
#if Has_font_35x
Source: "{#Extras}\Fonts\3.5x\Font.rfa"; DestDir: "{app}\Options\Fonts\3.5x"; Flags: ignoreversion
#endif
#if Has_font_4x
Source: "{#Extras}\Fonts\4x\Font.rfa"; DestDir: "{app}\Options\Fonts\4x"; Flags: ignoreversion
#endif

; The master server patch: BF1942.exe and its files in Mods. An expansion the game folder doesn't have gets no Mod.dll
; (a -Quick build without a game folder keeps both)
#define MasterPatchExcludes ""
#if DirExists(GameDir) && !DirExists(GameDir + "\Mods\XPack1")
  #define MasterPatchExcludes "\Mods\XPack1,"
#endif
#if DirExists(GameDir) && !DirExists(GameDir + "\Mods\XPack2")
  #define MasterPatchExcludes MasterPatchExcludes + "\Mods\XPack2"
#endif
Source: "{#Deps}\master_server_patch\*"; Excludes: "{#MasterPatchExcludes}"; DestDir: "{app}"; Components: required\masterserver; Flags: ignoreversion recursesubdirs
; Installing over a folder where BF1942 Options installed DataField42: the BF1942.exe the app puts back when DataField42
; is removed is replaced as well, or removing it would undo the master server patch. It stays the app's file
Source: "{#Deps}\master_server_patch\BF1942.exe"; DestDir: "{app}\Options\Backup\Before DataField42"; Check: BeforeDataField42Kept; Flags: ignoreversion overwritereadonly uninsneveruninstall
; Required fixes (next to BF1942.exe)
Source: "{#Deps}\bf42pp\*"; Excludes: "bf42++.ini"; DestDir: "{app}"; Components: required\bf42pp; Flags: ignoreversion
Source: "{#Deps}\hrtf\*"; Excludes: "*.txt,alsoft.ini"; DestDir: "{app}"; Components: hrtf; Flags: ignoreversion
; Their settings files only when missing, so the player's own settings stay (BF1942 Options does the same)
Source: "{#Deps}\bf42pp\bf42++.ini"; DestDir: "{app}"; Components: required\bf42pp; Flags: onlyifdoesntexist
Source: "{#Deps}\hrtf\alsoft.ini"; DestDir: "{app}"; Components: hrtf; Flags: onlyifdoesntexist
Source: "{#Deps}\hrtf\*.txt"; DestDir: "{app}\Licenses"; Components: hrtf; Flags: ignoreversion
Source: "{#Deps}\dxvk\*"; Excludes: "dxvk.conf"; DestDir: "{app}"; Components: required\renderer; Check: UseDXVK; Flags: ignoreversion
Source: "{#Deps}\dxvk2\*"; Excludes: "*.dxvk-cache,dxvk.conf"; DestDir: "{app}"; Components: required\renderer; Check: UseDXVK2; Flags: ignoreversion
; The renderer's config file only when missing, so the player's own settings in it stay. AddDxvkConfLines adds the
; lines a newer dxvk.conf has to the player's older one.
Source: "{#Deps}\dxvk\dxvk.conf"; DestDir: "{app}"; Components: required\renderer; Check: UseDXVK or UseDXVK2; Flags: onlyifdoesntexist
Source: "{#Deps}\dgvoodoo2\*"; Excludes: "dgVoodoo.conf"; DestDir: "{app}"; Components: required\renderer; Check: UseDgVoodoo; Flags: ignoreversion
Source: "{#Deps}\dgvoodoo2\dgVoodoo.conf"; DestDir: "{app}"; Components: required\renderer; Check: UseDgVoodoo; Flags: onlyifdoesntexist

; Redistributables (temporary only)
Source: "{#Deps}\directx\*"; DestDir: "{tmp}\dxredist"; Components: required\directx; Check: DirectXNeeded; Flags: deleteafterinstall
Source: "{#Deps}\vcredist\VC_redist.x86.exe"; DestDir: "{tmp}"; Components: required\vcredist; Check: VCRedistNeeded; Flags: deleteafterinstall

; Optional
#if Has_bobsiren
; Replaces the base game's Battle of Britain map with a copy that has the air raid siren removed
Source: "{#Deps}\bobsiren\Battle_of_Britain.rfa"; DestDir: "{app}\Mods\bf1942\Archives\bf1942\levels"; Components: bobsiren; Flags: ignoreversion
#endif
#if Has_borderless1942
Source: "{#Deps}\borderless1942\Borderless1942.exe"; DestDir: "{app}"; Components: borderless; Flags: ignoreversion
#endif
#if Has_datafield42
Source: "{#Deps}\datafield42\{#File_datafield42}"; DestDir: "{app}\Options\Programs"; Check: IsWin64; Flags: ignoreversion
#endif
#if Has_richpresence
Source: "{#Deps}\richpresence\{#File_richpresence}"; DestDir: "{app}\Options\Programs"; Check: IsWin64; Flags: ignoreversion
; .NET 8 Desktop Runtime (x64), needed by Battlefield Rich Presence - only extracted if missing
Source: "{#Deps}\dotnet8\{#File_dotnet8}"; DestDir: "{tmp}"; Components: richpresence; Check: DotNetDesktop8Needed; Flags: deleteafterinstall
#endif
#if Has_punkbuster42
Source: "{#Extras}\Punkbuster42\Punkbuster42.exe"; DestDir: "{app}\Options\Programs"; Flags: ignoreversion
#endif
#if Has_compat
; PCGamingWiki shim database (EmulateHeap, NoGhost, Win98VersionLie) - registered with sdbinst in [Run]
Source: "{#Extras}\CompatProfile\BF1942.sdb"; DestDir: "{app}"; Components: compat; Flags: ignoreversion
#endif
#if Has_hiresui
Source: "{#Extras}\HiResUI\menu.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: hiresui; Flags: ignoreversion
#endif
#if Has_font_original
Source: "{#Extras}\Fonts\Original\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\original; Flags: ignoreversion
#endif
#if Has_font_1x
Source: "{#Extras}\Fonts\1x\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\x1; Flags: ignoreversion
#endif
#if Has_font_2x
Source: "{#Extras}\Fonts\2x\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\x2; Flags: ignoreversion
#endif
#if Has_font_3x
Source: "{#Extras}\Fonts\3x\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\x3; Flags: ignoreversion
#endif
#if Has_font_35x
Source: "{#Extras}\Fonts\3.5x\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\x35; Flags: ignoreversion
#endif
#if Has_font_4x
Source: "{#Extras}\Fonts\4x\Font.rfa"; DestDir: "{app}\Mods\bf1942\Archives"; Components: font\x4; Flags: ignoreversion
#endif

[Registry]
; EA registration (32-bit view = HKLM\SOFTWARE\WOW6432Node on 64-bit Windows)
Root: HKLM32; Subkey: "SOFTWARE\Electronic Arts"; Flags: uninsdeletekeyifempty
Root: HKLM32; Subkey: "SOFTWARE\Electronic Arts\EA GAMES"; Flags: uninsdeletekeyifempty
Root: HKLM32; Subkey: "SOFTWARE\Electronic Arts\EA GAMES\Battlefield 1942"; ValueType: string; ValueName: "GAMEDIR"; ValueData: "{app}"; Flags: uninsdeletevalue uninsdeletekeyifempty
#if GenerateSerial
; Random serial - only written when no valid 22-character serial already exists. Uninstalling leaves it: every
; copy of the game on this PC shares it, and servers know the player by it
Root: HKLM32; Subkey: "SOFTWARE\Electronic Arts\EA GAMES\Battlefield 1942\ergc"; ValueType: string; ValueName: ""; ValueData: "{code:GetSerial}"; Check: IsNewSerial
#endif
; Installer state (used by the uninstaller)
#if Lowercase(StateKeyParent) != "software"
Root: HKLM32; Subkey: "{#StateKeyParent}"; Flags: uninsdeletekeyifempty
#endif
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "Renderer"; ValueData: "{code:GetRendererName}"; Flags: uninsdeletekey
; Whether uninstalling deletes the whole folder (FolderIsGameFolder), kept for when Setup runs again over it
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "WholeFolder"; ValueData: "{code:WholeFolderValue}"; Flags: uninsdeletekey
; Read by BF1942 Options: the versions it shows, and whether its shortcuts skip the intro
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "VerBF42PP"; ValueData: "{#Ver_bf42pp}"; Flags: uninsdeletekey
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "VerDXVK"; ValueData: "{#Ver_dxvk}"; Flags: uninsdeletekey
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "VerDXVK2"; ValueData: "{#Ver_dxvk2}"; Flags: uninsdeletekey
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "VerDgVoodoo2"; ValueData: "{#Ver_dgvoodoo2}"; Flags: uninsdeletekey
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "SkipIntro"; ValueData: "1"; Tasks: skipintro; Flags: uninsdeletekey
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "SkipIntro"; ValueData: "0"; Tasks: not skipintro; Flags: uninsdeletekey
#if Has_datafield42
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "DataField42"; ValueData: "1"; Components: datafield; Flags: uninsdeletekey
#endif
#if Has_richpresence
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "RichPresence"; ValueData: "1"; Components: richpresence; Check: RichPresenceIsNew; Flags: uninsdeletekey
#endif
#if Has_punkbuster42
; PunkBuster Services are shared with other PB games - the uninstaller only removes them when no other PB game is found
Root: HKLM32; Subkey: "{#StateKey}"; ValueType: string; ValueName: "PunkBuster"; ValueData: "1"; Components: punkbuster; Flags: uninsdeletekey
; Punkbuster42 fills in its install folder from this key (not the Electronic Arts one), and only if the folder exists.
; [Registry] is written before [Run], so the PunkBuster setup opens with the game folder already filled in
Root: HKLM32; Subkey: "SOFTWARE\EA GAMES"; Components: punkbuster; Flags: uninsdeletekeyifempty
Root: HKLM32; Subkey: "SOFTWARE\EA GAMES\Battlefield 1942"; ValueType: string; ValueName: "GAMEDIR"; ValueData: "{app}"; Components: punkbuster; Flags: uninsdeletevalue uninsdeletekeyifempty
#endif

[Icons]
Name: "{autodesktop}\Battlefield 1942"; Filename: "{app}\BF1942.exe"; Parameters: "+restart 1"; WorkingDir: "{app}"; Tasks: desktopicon and skipintro
Name: "{autodesktop}\Battlefield 1942"; Filename: "{app}\BF1942.exe"; WorkingDir: "{app}"; Tasks: desktopicon and not skipintro
#if Has_borderless1942
Name: "{autodesktop}\Battlefield 1942 (Borderless)"; Filename: "{app}\Borderless1942.exe"; Parameters: "{code:GetBorderlessParams}"; WorkingDir: "{app}"; IconFilename: "{app}\BF1942.exe"; Tasks: borderlessicon
#endif
Name: "{autoprograms}\Battlefield 1942 Options"; Filename: "{app}\Options\App\BF1942 Options.exe"; WorkingDir: "{app}"; Comment: "Turn the Battlefield 1942 fixes and extras on or off"
; Its name says what the app is for, as players see it on the desktop
Name: "{autodesktop}\Battlefield 1942 Options - turn fixes and extras on or off"; Filename: "{app}\Options\App\BF1942 Options.exe"; WorkingDir: "{app}"; Comment: "Turn the Battlefield 1942 fixes and extras on or off"; Tasks: optionsicon
#if ServerAddress != ""
; Always skips the intro and joins the configured server
Name: "{autodesktop}\{#ServerName}"; Filename: "{app}\BF1942.exe"; Parameters: "+restart 1 +joinServer {#ServerAddress}"; WorkingDir: "{app}"; Tasks: servericon
#endif

[Run]
Filename: "{sys}\dism.exe"; Parameters: "/online /enable-feature /featurename:DirectPlay /all /norestart /quiet"; StatusMsg: "Enabling Windows DirectPlay (this can take a minute)..."; Components: required\directplay; Check: IsWin64 and DirectPlayNeeded; Flags: runhidden waituntilterminated 64bit
Filename: "{sys}\dism.exe"; Parameters: "/online /enable-feature /featurename:DirectPlay /all /norestart /quiet"; StatusMsg: "Enabling Windows DirectPlay (this can take a minute)..."; Components: required\directplay; Check: (not IsWin64) and DirectPlayNeeded; Flags: runhidden waituntilterminated
Filename: "{tmp}\dxredist\DXSETUP.exe"; Parameters: "/silent"; StatusMsg: "Installing DirectX End-User Runtime (June 2010)..."; Components: required\directx; Check: DirectXNeeded; Flags: waituntilterminated
Filename: "{tmp}\VC_redist.x86.exe"; Parameters: "{code:GetVCRedistParams}"; StatusMsg: "Installing Visual C++ Redistributable (x86)..."; Components: required\vcredist; Check: VCRedistNeeded; AfterInstall: VCRedistAfterInstall; Flags: waituntilterminated
#if Has_compat
Filename: "{sys}\sdbinst.exe"; Parameters: "-q ""{app}\BF1942.sdb"""; StatusMsg: "Installing the Battlefield 1942 compatibility profile..."; Components: compat; Check: IsWin64; Flags: runhidden waituntilterminated 64bit
Filename: "{sys}\sdbinst.exe"; Parameters: "-q ""{app}\BF1942.sdb"""; StatusMsg: "Installing the Battlefield 1942 compatibility profile..."; Components: compat; Check: not IsWin64; Flags: runhidden waituntilterminated
#endif
; DataField42 is already installed in this folder (installing over an earlier install): BF1942.exe was just replaced,
; so only DataField42's patch to it, which makes the game start DataField42 for a missing map, is applied again.
; Also when this build leaves DataField42 out, as the player may have installed it there
Filename: "{app}\DataField42.exe"; Parameters: "install"; WorkingDir: "{app}"; StatusMsg: "Setting up DataField42 again..."; Check: DataField42PatchNeeded; Flags: waituntilterminated
#if Has_datafield42
Filename: "{app}\Options\Programs\{#File_datafield42}"; Parameters: "/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /DIR=""{app}"""; StatusMsg: "Installing DataField42..."; Components: datafield; Check: DataField42SetupNeeded; AfterInstall: CloseDataField42; Flags: waituntilterminated
#endif
#if Has_richpresence
Filename: "{tmp}\{#File_dotnet8}"; Parameters: "{code:GetDotNetParams}"; StatusMsg: "Installing .NET 8 Desktop Runtime (needed by Battlefield Rich Presence)..."; Components: richpresence; Check: DotNetDesktop8Needed; AfterInstall: DotNetAfterInstall; Flags: waituntilterminated
Filename: "{sys}\msiexec.exe"; Parameters: "/i ""{app}\Options\Programs\{#File_richpresence}"" /qn /norestart"; StatusMsg: "Installing Battlefield Rich Presence..."; Components: richpresence; Flags: waituntilterminated
#endif
#if Has_punkbuster42
Filename: "{app}\Options\Programs\Punkbuster42.exe"; WorkingDir: "{app}"; StatusMsg: "Installing PunkBuster - please follow the PunkBuster installer (game folder: {app})..."; Components: punkbuster; Flags: waituntilterminated
; Punkbuster42 exits while its "PunkBuster Services" window (pbsvc.exe) is still open - wait for the user to finish it
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -Command ""Start-Sleep -Seconds 2; Get-Process pbsvc -ErrorAction SilentlyContinue | Wait-Process"""; StatusMsg: "Finish the PunkBuster Services window (click Install/Repair, then close it) to continue..."; Components: punkbuster; Flags: runhidden waituntilterminated
#endif
Filename: "{app}\BF1942.exe"; Parameters: "{code:GetLaunchParams}"; WorkingDir: "{app}"; Description: "Launch Battlefield 1942"; Flags: postinstall nowait skipifsilent unchecked runasoriginaluser

[UninstallRun]
; Each command compares paths with the game folder as plain text ($d): -like would read [ and ] in a folder name
; as wildcards, and PSApp doubles an apostrophe in it for the quotes
; Close BF1942 Options if it is still open, so its folder can be deleted
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -Command ""$d = '{code:PSApp}\'; Get-Process 'BF1942 Options' -ErrorAction SilentlyContinue | Where-Object {{ $_.Path -and $_.Path.StartsWith($d, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force"""; RunOnceId: "CloseOptionsApp"; Flags: runhidden waituntilterminated
#if Has_punkbuster42
; Close any PunkBuster setup window still running from the game folder so its pbsvc.exe can be deleted
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -Command ""$d = '{code:PSApp}\'; Get-Process pbsvc -ErrorAction SilentlyContinue | Where-Object {{ $_.Path -and $_.Path.StartsWith($d, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force"""; RunOnceId: "ClosePunkBusterSetup"; Components: punkbuster; Flags: runhidden waituntilterminated
#endif
; Remove Windows Firewall rules that Windows created for programs in the game folder (bf1942.exe, dedicated server, pbsvc.exe...).
; When the whole folder doesn't go (FolderIsGameFolder), as it may hold other games in subfolders, only the rules for
; programs directly in it or in the game's own subfolders go
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -Command ""$d = '{code:PSApp}\'; $w = '{code:WholeFolderValue}'; Get-NetFirewallApplicationFilter | Where-Object {{ $p = $_.Program; $p -and $p.StartsWith($d, [StringComparison]::OrdinalIgnoreCase) -and ($w -eq '1' -or $p.Substring($d.Length) -match '^(BF1942[^\\]*|DedicatedServer|BlackScreen|pbsvc|DataField42[^\\]*|Borderless1942|bf42\+\+)\.exe$' -or $p.Substring($d.Length) -match '^(pb|Options|AdminTool|Mods|eReg)\\') } | Get-NetFirewallRule | Remove-NetFirewallRule"""; RunOnceId: "RemoveFirewallRules64"; Check: IsWin64; Flags: runhidden waituntilterminated 64bit
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -Command ""$d = '{code:PSApp}\'; $w = '{code:WholeFolderValue}'; Get-NetFirewallApplicationFilter | Where-Object {{ $p = $_.Program; $p -and $p.StartsWith($d, [StringComparison]::OrdinalIgnoreCase) -and ($w -eq '1' -or $p.Substring($d.Length) -match '^(BF1942[^\\]*|DedicatedServer|BlackScreen|pbsvc|DataField42[^\\]*|Borderless1942|bf42\+\+)\.exe$' -or $p.Substring($d.Length) -match '^(pb|Options|AdminTool|Mods|eReg)\\') } | Get-NetFirewallRule | Remove-NetFirewallRule"""; RunOnceId: "RemoveFirewallRules32"; Check: not IsWin64; Flags: runhidden waituntilterminated

[InstallDelete]
; Patch Data, which earlier versions of Setup installed (see the game files in [Files]), goes: only its XPack1 and
; XPack2 folders, and the folder itself once empty, so a Patch Data folder that is not EA's stays
Type: filesandordirs; Name: "{app}\Patch Data\XPack1"
Type: filesandordirs; Name: "{app}\Patch Data\XPack2"
Type: dirifempty; Name: "{app}\Patch Data"
; Installing over an earlier install with DXVK: its d3d9.dll goes first, so it doesn't stay next to dgVoodoo2 (d3d8.dll
; is replaced, and with either DXVK both are). dxvk.conf and dgVoodoo.conf stay with the player's settings: each fix
; reads only its own
Type: files; Name: "{app}\d3d9.dll"; Check: UseDgVoodoo
; Setup installed BF42++'s bf42++BlackScreen.exe until v2.1. Only the bf42++.exe loader uses it, not the dsound.dll
; Setup installs, so the copies an earlier install left go.
Type: files; Name: "{app}\bf42++BlackScreen.exe"
Type: files; Name: "{app}\Options\BF42++\bf42++BlackScreen.exe"

[UninstallDelete]
; Written in ssPostInstall: what uninstalling this copy may delete (FolderKind)
Type: files; Name: "{app}\Options\WholeFolder.txt"
Type: files; Name: "{app}\Options\RendererChoice.txt"
; A folder named for the game (FolderIsGameFolder) is emptied completely by CleanGameFolder after these entries,
; except the screenshots and replays the player chose to keep. Otherwise (a folder not named for the game, such as
; D:\Games, which may hold other games in subfolders) the game's own folders and the files the game and its fixes
; make next to BF1942.exe go, so only what the player put there stays
Type: filesandordirs; Name: "{app}\Movies"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\cache"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\Options"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\pb"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\AdminTool"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\eReg"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\manual"; Check: FolderIsGeneral
Type: filesandordirs; Name: "{app}\Licenses"; Check: FolderIsGeneral
; BF1942.pid, BF1942.sdb, the DXVK logs and cache (BF1942_d3d8.log, BF1942.dxvk-cache), the fixes' settings and logs
Type: files; Name: "{app}\BF1942*"; Check: FolderIsGeneral
Type: files; Name: "{app}\bf42++*"; Check: FolderIsGeneral
Type: files; Name: "{app}\dxvk*"; Check: FolderIsGeneral
Type: files; Name: "{app}\dgVoodoo*"; Check: FolderIsGeneral
Type: files; Name: "{app}\alsoft*"; Check: FolderIsGeneral
Type: files; Name: "{app}\dsoal*"; Check: FolderIsGeneral
Type: files; Name: "{app}\dsound*.dll"; Check: FolderIsGeneral
Type: files; Name: "{app}\d3d8.dll"; Check: FolderIsGeneral
Type: files; Name: "{app}\d3d9.dll"; Check: FolderIsGeneral
Type: files; Name: "{app}\Borderless1942*"; Check: FolderIsGeneral
; PunkBuster: the setup window Punkbuster42 leaves in the game folder (BF1942 Options runs it from there) and the
; uninstaller of its "Punkbuster for Battlefield 1942" entry
Type: files; Name: "{app}\pbsvc.exe"; Check: FolderIsGeneral
Type: files; Name: "{app}\Uninstal.exe"; Check: FolderIsGeneral
; DataField42 keeps its settings, logs, download cache and checksum cache in a DataField42 folder next to its exe,
; and its updater leaves DataField42_updater.exe / DataField42_tmp.exe; its own uninstaller removes only its files.
; Synchronization rules.txt is where older versions kept their rules
Type: filesandordirs; Name: "{app}\DataField42"; Check: FolderIsGeneral
Type: files; Name: "{app}\DataField42*"; Check: FolderIsGeneral
Type: files; Name: "{app}\Synchronization rules.txt"; Check: FolderIsGeneral
; BF42++ writes into folders with general names, so only its own files go, and the folder when that empties it:
; logs\bf42++_debug*.log, logs\bf42++_unknown_events.log, logs\crash\<yyyy-mm-dd_hh-mm-ss-mmm>_<reason>.log. Its screenshots and
; replays (ScreenShots, replays) go in CleanGameFolder, as the player chooses whether to keep them
Type: files; Name: "{app}\logs\bf42++_*.log"; Check: FolderIsGeneral
Type: files; Name: "{app}\logs\crash\????-??-??_??-??-??-???_*.log"; Check: FolderIsGeneral
Type: dirifempty; Name: "{app}\logs\crash"; Check: FolderIsGeneral
Type: dirifempty; Name: "{app}\logs"; Check: FolderIsGeneral
; BF1942 Options creates this shortcut when Borderless1942 is turned on after install
Type: files; Name: "{autodesktop}\Battlefield 1942 (Borderless).lnk"
; The profile Setup created for the player name (only one it created: a profile that was there before is the player's)
Type: filesandordirs; Name: "{app}\Mods\bf1942\Settings\Profiles\{code:PlayerProfileDir}"; Check: PlayerProfileIsNew

[Code]
const
  SerialChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  UninstallKey = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall';
  StateKey = '{#StateKey}';
  ErgcKey = 'SOFTWARE\Electronic Arts\EA GAMES\Battlefield 1942\ergc';
  PBGameKey = 'Punkbuster for Battlefield 1942';
  PBServicesKey = 'PunkBusterSvc';
  DataField42Key = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataField42_is1';   { its AppId is DataField42 }

var
  Serial: String;
  SerialIsNew: Boolean;
  KeptSerial: String;
  RendererDetected, DxvkSupported, Dxvk2Supported: Boolean;   { DXVK 3.x, and DXVK 2.7.1 when 3.x can't run }
  RendererSource: String;   { how the renderer was decided: 'forced' (/RENDERER), 'kept' or 'auto' (the check) }
  RendererInfo: String;
  VCChecked, VCNeeded, VCRepair: Boolean;
  DPChecked, DPNeeded: Boolean;
  DXChecked, DXNeeded: Boolean;
  DNChecked, DNNeeded, DNRepair: Boolean;

function GetSystemMetrics(nIndex: Integer): Integer;
  external 'GetSystemMetrics@user32.dll stdcall';
function GetTickCount: DWORD;
  external 'GetTickCount@kernel32.dll stdcall';
function GetDC(hWnd: HWND): HDC;
  external 'GetDC@user32.dll stdcall';
function ReleaseDC(hWnd: HWND; hDC: HDC): Integer;
  external 'ReleaseDC@user32.dll stdcall';
function GetDeviceCaps(hDC: HDC; nIndex: Integer): Integer;
  external 'GetDeviceCaps@gdi32.dll stdcall';
function GetFileAttributes(lpFileName: String): DWORD;
  external 'GetFileAttributesW@kernel32.dll stdcall';
function SetFileAttributes(lpFileName: String; dwFileAttributes: DWORD): BOOL;
  external 'SetFileAttributesW@kernel32.dll stdcall';

const
  VREFRESH = 116;        { refresh rate of the primary monitor }
  DESKTOPVERTRES = 117;  { real (unscaled) height of the primary monitor }
  DESKTOPHORZRES = 118;  { real (unscaled) width of the primary monitor }

{ Primary monitor resolution in real pixels (not affected by Windows display scaling) and refresh rate }
procedure GetPrimaryDisplay(var Width, Height, Refresh: Integer);
var
  DC: HDC;
begin
  DC := GetDC(0);
  Width := GetDeviceCaps(DC, DESKTOPHORZRES);
  Height := GetDeviceCaps(DC, DESKTOPVERTRES);
  Refresh := GetDeviceCaps(DC, VREFRESH);
  ReleaseDC(0, DC);
  if (Width <= 0) or (Height <= 0) then begin
    Width := GetSystemMetrics(0);
    Height := GetSystemMetrics(1);
  end;
  { 0 or 1 means "hardware default" - fall back to 60 Hz }
  if Refresh <= 1 then Refresh := 60;
end;

{ ---------- Serial ---------- }

function GenerateSerial: String;
var
  I, Mix: Integer;
begin
  Result := '';
  Mix := GetTickCount mod 36;
  for I := 1 to 22 do
    Result := Result + SerialChars[((Random(36) + Mix * I) mod 36) + 1];
end;

function IsValidSerial(const S: String): Boolean;
var
  I: Integer;
begin
  Result := Length(S) = 22;
  if Result then
    for I := 1 to 22 do
      if Pos(Uppercase(S[I]), SerialChars) = 0 then begin
        Result := False;
        Exit;
      end;
end;

{ MD5 hashes of CD keys that were shared online - BF42++'s list (src/bf/generic.cpp, publicKeyhashes). BF42++
  never plays with one of these: it makes up a different key on every launch instead }
function PublicKeyHashes: String;
begin
  Result := ',03cc24068f2d6ace6df5dfbe33192f79,053a82bf31d0f63e669e9035bea4f311,07c55b2e546cffd5bb4f651011278a22,0c531ca3a131c03bbd46c51080f1766a,0cdc91fca51974eec0d543adfc599184,' +
    '1771923a84b5e49cf5d9bd9604ca9270,1aa1d4e206ca2fc392ff0036b95f763f,1f05a510cf7702a1b9f55bc019ae0508,21f2ccf610e9501bc97e8ac1229ab6ac,22ec0d18115c7a18ca7a16be51ebbfdb,' +
    '255261c6d23ceb079f12a09308a64405,2c4eeb9cfdea0967453aa5f581762275,358f5c7ebd91b056945870e42afb2931,3605e2971404916661b2827645b53f29,362c3da00a64548006e57b52f9622643,' +
    '36c48983173ceb22aabbee02c6f6a257,3bd7672544d559ff2a35ab514e71e181,3bec87f93d82b64673c45525e810cc05,4104105c7364bcc93dff356b2551b940,41c0331a6016e1fc79fb67124596ee00,' +
    '455fd2eee9e12c8b60d66dd2a744effd,46694c558edbdc4ae977fefd187da121,478426276878db12b2efb0e860a5198f,489dd73074a2e01f2987d54831e202f1,4f944cad3f8dfa5659d1839fc581eb25,' +
    '53c0468bae3da7372eea1635fdd715a3,586083292728d3862ddfca42f3e7eca8,599694ad90632be71afdef6fafbae4d9,5e635b66a96f675dea234c08e3eacb9e,5e95075828fd6bc0d7e40741b4858f1c,' +
    '61aaca8b58632eacb188fddfb31a5720,630baa5117672fafa76f29f660ed501b,659135be470b0dafa60c33606ae35af9,6af8e245e6314e304576c6f5b09f0c9a,70d783189d8ad1b55996795946a6eae3,' +
    '74e6f15c7754719e8024e857826196ea,75e93c39cd97b00697e55b987bf474ae,76b2d8fbdf7436db915a9ffb2d509e28,794963c6cad8f381c9ca1d108040d735,808e63e60bdd5772f29423c47b8e86aa,' +
    '8384f4dd8573ef62b5df82aa89ef7adb,880053b83daaf58661e9c0c89c04de2f,89b9665968aeac6a4e7025eac08c3d46,8a0778fc9f844a9a52433c1a7afaaf3a,923ba7463fc02e59ba16afd2220c643f,' +
    '9378afca20de945b01558e95c0404a7d,94f8f7abda5fef546a48b3c88a22f53f,9526e11d8e7a5eeb474641aac778b61f,954a111fa6633df3b95418c19290a545,9865dfb34f393cfddf2209ed3140c859,' +
    '9bc97e57ba68034e898fa3b3c93bd054,9e5d15c8c748741e22ee93e1671bd1b9,aa73b06e45f8e0df52e9aa0b44f41869,b4dc974dde83dc764dc5e2979a207bfb,b62539b6578e540b4c649e7d2ca24d75,' +
    'b83d0fc147343db4da01fac3ba250358,ba3428336c05da461add6867cddd90cc,c453a3069dec719447a9af5c1ffd4076,c5bb5befd67806eb46247b83d7695eb1,c98aca307b0ed492373a60333ece3ea0,' +
    'cfb7aaad39880ad4a5d6734935f80e13,d5ced1c6328765407786032ca0f700d6,d64ab2b4383d6e1193051a2cb6965577,d9feb98e55f2b76f5add2561a8994e4b,e14156f380f9cc5c41bf85dfaf5c936b,' +
    'ea185cc2d00e31972111ebd125ebaddd,f2786e4c32b8c15feff542b65d88b7cd,f412d71ec3831bfb45e5be1cd0f6f0ac,fb5fbc503ea25b044106f93e14c34f05,fddbcf8f859d572031760fdee346de0d,';
end;

{ The same test as BF42++: 22 characters, a digit first, and its MD5 on the list }
function IsPublicSerial(const S: String): Boolean;
begin
  Result := False;
  if Length(S) <> 22 then Exit;
  if (S[1] < '0') or (S[1] > '9') then Exit;
  Result := Pos(',' + Lowercase(GetMD5OfString(S)) + ',', PublicKeyHashes) > 0;
end;

{ Reuse a valid serial that is already registered, otherwise generate one. A public one is replaced, so BF42++ keeps
  the same key from one launch to the next }
procedure InitSerial;
var
  Existing: String;
begin
  if not RegQueryStringValue(HKLM32, ErgcKey, '', Existing) then Existing := '';
  if IsValidSerial(Trim(Existing)) and not IsPublicSerial(Existing) then begin
    Serial := Trim(Existing);
    SerialIsNew := False;
    Log('Existing serial found in registry - keeping it.');
  end else begin
    Serial := GenerateSerial;
    SerialIsNew := True;
    if IsPublicSerial(Existing) then
      Log('The registered serial is a public one shared online - generated a new one.')
    else
      Log('No valid serial found in registry - generated a new one.');
  end;
end;

function IsNewSerial: Boolean;
begin
  Result := SerialIsNew;
end;

function GetSerial(Param: String): String;
begin
  Result := Serial;
end;

{ ---------- DXVK / dgVoodoo2 detection ---------- }

function SameFileContent(const A, B: String): Boolean;
begin
  Result := FileExists(A) and FileExists(B) and (GetSHA256OfFile(A) = GetSHA256OfFile(B));
end;

{ The game folder runs dgVoodoo2 now (picked in BF1942 Options, or by an earlier Setup) }
function DgVoodooInstalled: Boolean;
begin
  Result := SameFileContent(ExpandConstant('{app}\d3d8.dll'), ExpandConstant('{app}\Options\dgVoodoo2\D3D8.dll'));
end;

{ The game folder runs DXVK 2.7.1 from this kind of Setup's library (picked in BF1942 Options, or by an earlier Setup) }
function Dxvk2Installed: Boolean;
begin
  Result := SameFileContent(ExpandConstant('{app}\d3d8.dll'), ExpandConstant('{app}\Options\DXVK2\d3d8.dll'));
end;

{ Options\RendererChoice.txt: the renderer the player last picked, written by BF1942 Options' Apply and by Setup
  with /RENDERER. Setup's own choice deletes it. }
function Dxvk2Picked: Boolean;
var
  Raw: AnsiString;
begin
  Result := LoadStringFromFile(ExpandConstant('{app}\Options\') + 'RendererChoice.txt', Raw) and (CompareText(Trim(String(Raw)), 'DXVK2') = 0);
end;

procedure WriteRendererChoice;
var
  Path: String;
begin
  Path := ExpandConstant('{app}\Options\RendererChoice.txt');
  if RendererSource = 'forced' then begin
    if DxvkSupported then SaveStringToFile(Path, 'DXVK', False)
    else if Dxvk2Supported then SaveStringToFile(Path, 'DXVK2', False)
    else SaveStringToFile(Path, 'DgVoodoo', False);
  end else if RendererSource = 'auto' then
    DeleteFile(Path);
end;

var
  RendererFor: String;                              { the folder the renderer was picked for }
  VulkanChecked, VulkanDxvk, VulkanDxvk2: Boolean;  { the graphics card check, which runs (and may ask) only once }
  VulkanInfo: String;

{ Once per folder: going back and picking another folder, which may or may not run dgVoodoo2, decides again }
procedure DetectRenderer;
var
  Forced: String;
  Output: TExecOutput;
  Code, I: Integer;
  CheckFailed: Boolean;
begin
  if RendererDetected and PathSame(RendererFor, WizardDirValue) then Exit;
  RendererDetected := True;
  RendererFor := WizardDirValue;
  DxvkSupported := False;
  Dxvk2Supported := False;
  RendererInfo := '';
  RendererSource := 'auto';

  { Optional override: Setup.exe /RENDERER=dxvk, /RENDERER=dxvk2 (DXVK {#Ver_dxvk2}) or /RENDERER=dgvoodoo }
  Forced := Lowercase(ExpandConstant('{param:RENDERER|auto}'));
  if (Forced = 'dxvk') or (Forced = 'dxvk2') or (Forced = 'dgvoodoo') then RendererSource := 'forced';
  if Forced = 'dxvk' then begin
    DxvkSupported := True;
    RendererInfo := 'Forced by /RENDERER=dxvk';
  end else if Forced = 'dxvk2' then begin
    Dxvk2Supported := True;
    RendererInfo := 'Forced by /RENDERER=dxvk2';
  end else if Forced = 'dgvoodoo' then
    RendererInfo := 'Forced by /RENDERER=dgvoodoo'
  else if DgVoodooInstalled then
    { Installing over a game that runs dgVoodoo2 keeps it: someone picked it in BF1942 Options, or an earlier Setup
      did, and switching to DXVK by itself could bring a black screen back. DXVK {#Ver_dxvk2} the player picked is kept
      too (below). Over DXVK {#Ver_dxvk}, or a DXVK 2.7.1 Setup chose itself, the check runs again. }
  begin
    RendererSource := 'kept';
    RendererInfo := 'dgVoodoo2 kept: the game folder already runs it (BF1942 Options switches it)' + #13#10;
  end else if Dxvk2Installed and Dxvk2Picked then begin
    { The same for DXVK {#Ver_dxvk2} that the player picked (in BF1942 Options, often because DXVK {#Ver_dxvk} ran badly,
      or with /RENDERER=dxvk2). DXVK {#Ver_dxvk2} that Setup chose itself is checked again, so it becomes DXVK {#Ver_dxvk}
      once the graphics card and its driver can run that. }
    RendererSource := 'kept';
    Dxvk2Supported := True;
    RendererInfo := 'DXVK {#Ver_dxvk2} kept: the game folder already runs it (BF1942 Options switches it)' + #13#10;
  end else if VulkanChecked then begin
    DxvkSupported := VulkanDxvk;
    Dxvk2Supported := VulkanDxvk2;
    RendererInfo := VulkanInfo;
  end else begin
    { With --dxvk2, exit code 0 means DXVK {#Ver_dxvk} runs, 10 that only DXVK {#Ver_dxvk2} does and 1 that neither does.
      Any other code (3 is what Windows gives a crashed program), or a check that doesn't run at all (often an
      antivirus blocking VulkanCheck.exe), leaves the answer unknown, so the user picks instead }
    CheckFailed := True;
    try
      ExtractTemporaryFile('VulkanCheck.exe');
      if ExecAndCaptureOutput(ExpandConstant('{tmp}\VulkanCheck.exe'), '--dxvk2', '', SW_HIDE,
                              ewWaitUntilTerminated, Code, Output) then begin
        DxvkSupported := (Code = 0);
        Dxvk2Supported := (Code = 10);
        CheckFailed := (Code <> 0) and (Code <> 1) and (Code <> 10);
        for I := 0 to GetArrayLength(Output.StdOut) - 1 do
          if Trim(Output.StdOut[I]) <> '' then
            RendererInfo := RendererInfo + Trim(Output.StdOut[I]) + #13#10;
      end else
        RendererInfo := 'Vulkan check could not run: ' + SysErrorMessage(Code);
    except
      RendererInfo := 'Vulkan check failed: ' + GetExceptionMessage;
    end;

    if CheckFailed then begin
      { DXVK {#Ver_dxvk2} is the default (also for silent installs): it runs on nearly every graphics card DXVK {#Ver_dxvk} does,
      and also on AMD RX 400/500 and RX Vega cards, where DXVK {#Ver_dxvk} gives a black screen. BF1942 Options' Check
      my graphics card can switch to DXVK {#Ver_dxvk} later. }
      Dxvk2Supported := SuppressibleMsgBox('Setup could not check whether this PC''s graphics card can run DXVK:' + #13#10 +
        Trim(RendererInfo) + #13#10#13#10 +
        'This is usually caused by antivirus software blocking Setup''s files. If it also blocks other files, ' +
        'add an exclusion for this setup file and the game folder, then run Setup again.' + #13#10#13#10 +
        'Install DXVK {#Ver_dxvk2}? It runs on most graphics cards with an up-to-date driver: NVIDIA GeForce GTX 750/900, ' +
        'AMD Radeon RX 400 and Intel Iris Xe or newer.' + #13#10 +
        'Choose No to install dgVoodoo2 instead.' + #13#10#13#10 +
        'Afterwards, Check my graphics card in BF1942 Options tells whether the newer DXVK {#Ver_dxvk} runs on this PC ({#DxvkHint}).',
        mbConfirmation, MB_YESNO, IDYES) = IDYES;
      if Dxvk2Supported then
        RendererInfo := RendererInfo + 'DXVK {#Ver_dxvk2} chosen because the Vulkan check failed' + #13#10
      else
        RendererInfo := RendererInfo + 'dgVoodoo2 chosen because the Vulkan check failed' + #13#10;
    end;
    VulkanChecked := True;
    VulkanDxvk := DxvkSupported;
    VulkanDxvk2 := Dxvk2Supported;
    VulkanInfo := RendererInfo;
  end;
  Log('Renderer detection: DXVK {#Ver_dxvk} supported = ' + IntToStr(Ord(DxvkSupported)) +
      ', DXVK {#Ver_dxvk2} only = ' + IntToStr(Ord(Dxvk2Supported)) + #13#10 + RendererInfo);
end;

{ DXVK 3.x }
function UseDXVK: Boolean;
begin
  DetectRenderer;
  Result := DxvkSupported;
end;

{ DXVK 2.7.1: the graphics card can run it, but not DXVK 3.x }
function UseDXVK2: Boolean;
begin
  DetectRenderer;
  Result := Dxvk2Supported and not DxvkSupported;
end;

function UseDgVoodoo: Boolean;
begin
  Result := not UseDXVK and not UseDXVK2;
end;

function GetRendererName(Param: String): String;
begin
  if UseDXVK then Result := 'DXVK {#Ver_dxvk}'
  else if UseDXVK2 then Result := 'DXVK {#Ver_dxvk2}'
  else Result := 'dgVoodoo2 {#Ver_dgvoodoo2}';
end;

{ ---------- Visual C++ ---------- }

{ The registry entry can outlive the DLLs (a "cleaner" tool, a broken uninstall or a failed
  update), so the 32-bit runtime files must also be present before the install is skipped }
function VCRuntimeFilesPresent: Boolean;
begin
  Result := FileExists(ExpandConstant('{syswow64}\msvcp140.dll')) and
            FileExists(ExpandConstant('{syswow64}\vcruntime140.dll'));
end;

function VCRedistNeeded: Boolean;
var
  Installed, Major, Minor, Bld: Cardinal;
  Required: Int64;
begin
  if not VCChecked then begin
    VCChecked := True;
    VCNeeded := True;
    VCRepair := False;
    if RegQueryDWordValue(HKLM32, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86', 'Installed', Installed) and (Installed = 1) and
       RegQueryDWordValue(HKLM32, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86', 'Major', Major) and
       RegQueryDWordValue(HKLM32, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86', 'Minor', Minor) and
       RegQueryDWordValue(HKLM32, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86', 'Bld', Bld) and
       StrToVersion('{#VCVer}', Required) then begin
      VCNeeded := ComparePackedVersion(PackVersionComponents(Major, Minor, Bld, 0), Required) < 0;
      { Registered as current but the DLLs are gone: /install would be a no-op, so repair instead }
      if (not VCNeeded) and (not VCRuntimeFilesPresent) then begin
        VCNeeded := True;
        VCRepair := True;
      end;
    end;
    Log('Visual C++ x86 runtime install needed: ' + IntToStr(Ord(VCNeeded)) + ', repair: ' + IntToStr(Ord(VCRepair)));
  end;
  Result := VCNeeded;
end;

function GetVCRedistParams(Param: String): String;
begin
  if VCRepair then Result := '/repair /quiet /norestart' else Result := '/install /quiet /norestart';
end;

procedure VCRedistAfterInstall;
begin
  if not VCRuntimeFilesPresent then begin
    Log('Visual C++ x86 runtime files are still missing after running the redistributable');
    SuppressibleMsgBox('The Visual C++ Redistributable (x86) could not restore its files (msvcp140.dll and vcruntime140.dll), so Battlefield 1942 will not start yet.' + #13#10#13#10 +
      'To fix this, open Settings > Apps > Installed apps, find "Microsoft Visual C++ Redistributable (x86)", choose Modify and then Repair. ' +
      'You can also reinstall it from https://aka.ms/vs/17/release/vc_redist.x86.exe', mbError, MB_OK, IDOK);
  end;
end;

{ ---------- DirectPlay ---------- }

{ Win32_OptionalFeature.InstallState: 1 = Enabled, 2 = Disabled, 3 = Absent }
function DirectPlayNeeded: Boolean;
var
  Locator, Service, Items: Variant;
begin
  if not DPChecked then begin
    DPChecked := True;
    DPNeeded := True;
    try
      Locator := CreateOleObject('WbemScripting.SWbemLocator');
      Service := Locator.ConnectServer('.', 'root\CIMV2');
      Items := Service.ExecQuery('SELECT InstallState FROM Win32_OptionalFeature WHERE Name = ''DirectPlay''');
      if Items.Count > 0 then
        DPNeeded := (Items.ItemIndex(0).InstallState <> 1);
    except
      Log('DirectPlay state query failed, will run DISM: ' + GetExceptionMessage);
    end;
    Log('DirectPlay enable needed: ' + IntToStr(Ord(DPNeeded)));
  end;
  Result := DPNeeded;
end;

{ ---------- DirectX (June 2010) ---------- }

{ The June 2010 runtime is present when its newest 32-bit DLLs are in SysWOW64 (System32 on 32-bit Windows) }
function DirectXNeeded: Boolean;
var
  Files: TArrayOfString;
  I: Integer;
begin
  if not DXChecked then begin
    DXChecked := True;
    DXNeeded := False;
    Files := ['d3dx9_43.dll', 'd3dx10_43.dll', 'd3dx11_43.dll', 'D3DCompiler_43.dll',
              'd3dcsx_43.dll', 'xinput1_3.dll', 'XAudio2_7.dll', 'X3DAudio1_7.dll', 'XAPOFX1_5.dll'];
    for I := 0 to GetArrayLength(Files) - 1 do
      if not FileExists(ExpandConstant('{syswow64}\') + Files[I]) then begin
        Log('DirectX June 2010 file missing: ' + Files[I]);
        DXNeeded := True;
      end;
    Log('DirectX June 2010 install needed: ' + IntToStr(Ord(DXNeeded)));
  end;
  Result := DXNeeded;
end;

{ ---------- .NET 8 Desktop Runtime (x64) ---------- }

{ An uninstall or a "cleaner" tool can leave empty version folders behind, so a version only
  counts when its files are there: the .NET host (hostfxr.dll) plus both shared frameworks }
function DotNetHostPresent: Boolean;
var
  FR: TFindRec;
  Dir: String;
begin
  Result := False;
  Dir := ExpandConstant('{commonpf64}\dotnet\host\fxr\');
  if FindFirst(Dir + '*', FR) then
    try
      repeat
        if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0) and (FR.Name <> '.') and (FR.Name <> '..') and
           FileExists(Dir + FR.Name + '\hostfxr.dll') then
          Result := True;
      until Result or (not FindNext(FR));
    finally
      FindClose(FR);
    end;
end;

function DotNetDesktopVersionComplete(const Ver: String): Boolean;
var
  Shared: String;
begin
  Shared := ExpandConstant('{commonpf64}\dotnet\shared\');
  Result := FileExists(Shared + 'Microsoft.WindowsDesktop.App\' + Ver + '\Microsoft.WindowsDesktop.App.deps.json') and
            FileExists(Shared + 'Microsoft.NETCore.App\' + Ver + '\Microsoft.NETCore.App.deps.json');
  if not Result then
    Log('.NET Desktop Runtime ' + Ver + ' folder is incomplete');
end;

{ x64 only - call on 64-bit Windows }
function DotNetDesktop8Present: Boolean;
var
  FR: TFindRec;
begin
  Result := False;
  if DotNetHostPresent and FindFirst(ExpandConstant('{commonpf64}\dotnet\shared\Microsoft.WindowsDesktop.App\8.0.*'), FR) then
    try
      repeat
        if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0) and DotNetDesktopVersionComplete(FR.Name) then
          Result := True;
      until Result or (not FindNext(FR));
    finally
      FindClose(FR);
    end;
end;

function DotNetDesktop8Needed: Boolean;
begin
  if not DNChecked then begin
    DNChecked := True;
    DNNeeded := False;
    DNRepair := False;
    if IsWin64 then begin
      DNNeeded := not DotNetDesktop8Present;
      { The bundled version is registered but its files are gone: /install would be a no-op, so repair instead }
      if DNNeeded then
        DNRepair := RegValueExists(HKLM32, 'SOFTWARE\dotnet\Setup\InstalledVersions\x64\sharedfx\Microsoft.WindowsDesktop.App', '{#DotNetVer}') or
                    RegValueExists(HKLM64, 'SOFTWARE\dotnet\Setup\InstalledVersions\x64\sharedfx\Microsoft.WindowsDesktop.App', '{#DotNetVer}');
    end;
    Log('.NET 8 Desktop Runtime install needed: ' + IntToStr(Ord(DNNeeded)) + ', repair: ' + IntToStr(Ord(DNRepair)));
  end;
  Result := DNNeeded;
end;

function GetDotNetParams(Param: String): String;
begin
  if DNRepair then Result := '/repair /quiet /norestart' else Result := '/install /quiet /norestart';
end;

procedure DotNetAfterInstall;
begin
  if not DotNetDesktop8Present then begin
    Log('.NET 8 Desktop Runtime is still incomplete after running its installer');
    SuppressibleMsgBox('The .NET 8 Desktop Runtime (x64) could not be installed correctly, so Battlefield Rich Presence may not start.' + #13#10#13#10 +
      'To fix this, open Settings > Apps > Installed apps, find "Microsoft Windows Desktop Runtime - 8.0 (x64)", choose Modify and then Repair. ' +
      'You can also reinstall it from https://dotnet.microsoft.com/download/dotnet/8.0', mbError, MB_OK, IDOK);
  end;
end;

{ ---------- Misc helpers ---------- }

function GetLaunchParams(Param: String): String;
begin
  if WizardIsTaskSelected('skipintro') then Result := '+restart 1' else Result := '';
end;

{ Borderless1942 shortcut: primary monitor resolution, plus +restart 1 when "Skip intro" is ticked }
function GetBorderlessParams(Param: String): String;
var
  W, H, R: Integer;
begin
  GetPrimaryDisplay(W, H, R);
  Result := Format('-width %d -height %d', [W, H]);
  if WizardIsTaskSelected('skipintro') then
    Result := Result + ' +restart 1';
end;

{ Replace every line starting with Prefix by NewLine }
procedure SetConLine(const FileName, Prefix, NewLine: String);
var
  Lines: TArrayOfString;
  I: Integer;
begin
  if not LoadStringsFromFile(FileName, Lines) then Exit;
  for I := 0 to GetArrayLength(Lines) - 1 do
    if Pos(Lowercase(Prefix), Lowercase(Trim(Lines[I]))) = 1 then
      Lines[I] := NewLine;
  SaveStringsToFile(FileName, Lines, False);
end;

{ Sets game.setGameDisplayMode in every Video*.con under Dir (recursively) }
procedure SetDisplayModeInDir(const Dir, Mode: String);
var
  FR: TFindRec;
begin
  if FindFirst(Dir + '\*', FR) then
    try
      repeat
        if (FR.Name <> '.') and (FR.Name <> '..') then begin
          if FR.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0 then
            SetDisplayModeInDir(Dir + '\' + FR.Name, Mode)
          else if (CompareText(Copy(FR.Name, 1, 5), 'Video') = 0) and
                  (CompareText(ExtractFileExt(FR.Name), '.con') = 0) then begin
            SetConLine(Dir + '\' + FR.Name, 'game.setGameDisplayMode', Mode);
          end;
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
end;

{ Always: game resolution/refresh = primary monitor, 32-bit colour }
procedure ConfigureDisplayMode;
var
  W, H, R: Integer;
  Mode: String;
begin
  GetPrimaryDisplay(W, H, R);
  Mode := Format('game.setGameDisplayMode %d %d 32 %d', [W, H, R]);
  SetDisplayModeInDir(ExpandConstant('{app}\Mods'), Mode);
  Log('Display mode set in Video*.con files: ' + Mode);
end;

{ Only with Borderless1942: the game must run windowed }
procedure ConfigureBorderless;
begin
  SetConLine(ExpandConstant('{app}\Mods\bf1942\Settings\VideoDefault.con'),
             'renderer.setFullScreen', 'renderer.setFullScreen 0');
  Log('Borderless1942: renderer.setFullScreen 0');
end;

{ Without Borderless1942 the game runs fullscreen. Setup keeps the game's settings files when it installs over an
  earlier install, so a windowed VideoDefault.con from before is set back here }
procedure ConfigureFullscreen;
begin
  SetConLine(ExpandConstant('{app}\Mods\bf1942\Settings\VideoDefault.con'),
             'renderer.setFullScreen', 'renderer.setFullScreen 1');
end;

{ Finds an installed program in Apps & features whose name contains NamePart.
  KeyName = its uninstall key (the ProductCode for MSI installs), Cmd = its UninstallString }
function FindUninstallEntry(const NamePart: String; var KeyName, Cmd: String): Boolean;
var
  Roots: array of Integer;
  Names: TArrayOfString;
  R, I: Integer;
  DisplayName, Uninst: String;
begin
  Result := False;
  if IsWin64 then Roots := [HKLM64, HKLM32, HKCU] else Roots := [HKLM32, HKCU];
  for R := 0 to GetArrayLength(Roots) - 1 do
    if RegGetSubkeyNames(Roots[R], UninstallKey, Names) then
      for I := 0 to GetArrayLength(Names) - 1 do
        if RegQueryStringValue(Roots[R], UninstallKey + '\' + Names[I], 'DisplayName', DisplayName) and
           (Pos(Lowercase(NamePart), Lowercase(DisplayName)) > 0) and
           RegQueryStringValue(Roots[R], UninstallKey + '\' + Names[I], 'UninstallString', Uninst) then begin
          KeyName := Names[I];
          Cmd := RemoveQuotes(Uninst);
          Result := True;
          Exit;
        end;
end;

{ ---------- DataField42 ---------- }

{ DataField42 is installed for one game folder per PC. Run again, its installer stops with a message box that
  /SUPPRESSMSGBOXES doesn't hide, which would hold up a silent install, so Setup checks first }

{ The game folder DataField42 is installed in, or '' when it isn't installed }
function DataField42Dir: String;
var
  Dir: String;
begin
  Result := '';
  if RegQueryStringValue(HKLM32, DataField42Key, 'Inno Setup: App Path', Dir) or
     RegQueryStringValue(HKCU, DataField42Key, 'Inno Setup: App Path', Dir) then
    Result := RemoveBackslashUnlessRoot(Dir);
end;

{ DataField42 is installed in this game folder, by an earlier install or by the player }
function DataField42Here: Boolean;
begin
  Result := PathSame(DataField42Dir, ExpandConstant('{app}'));
end;

function DataField42SetupNeeded: Boolean;
begin
  Result := DataField42Dir = '';
  if not Result then
    Log('DataField42 is already installed for ' + DataField42Dir + ' - its installer is skipped');
end;

{ Installing over a game folder with DataField42: BF1942.exe was just replaced, so DataField42's patch to it, which
  makes the game start DataField42 when a map or mod is missing, is applied again (what its installer does) }
function DataField42PatchNeeded: Boolean;
begin
  { DataField42 is a 64-bit program }
  Result := IsWin64 and DataField42Here and FileExists(ExpandConstant('{app}\DataField42.exe'));
end;

{ BF1942 Options installed DataField42 here and kept the BF1942.exe from before, which it puts back when DataField42
  is removed: that copy must be the master server patch's exe too }
function BeforeDataField42Kept: Boolean;
begin
  Result := FileExists(ExpandConstant('{app}\Options\Backup\Before DataField42\BF1942.exe'));
end;

function FindDataField42Uninstaller(var Cmd: String): Boolean;
begin
  Result := RegQueryStringValue(HKLM32, DataField42Key, 'UninstallString', Cmd) or
            RegQueryStringValue(HKCU, DataField42Key, 'UninstallString', Cmd);
  Cmd := RemoveQuotes(Cmd);
end;

{ Whether DataField42 runs from this game folder; with Close, it is ended as well }
function DataField42Running(Close: Boolean): Boolean;
var
  Locator, Service, Items, Value: Variant;
  Path: String;
  I, Pid, Code: Integer;
begin
  Result := False;
  try
    Locator := CreateOleObject('WbemScripting.SWbemLocator');
    Service := Locator.ConnectServer('.', 'root\CIMV2');
    Items := Service.ExecQuery('SELECT ProcessId, ExecutablePath FROM Win32_Process WHERE Name = ''DataField42.exe''');
    for I := 0 to Items.Count - 1 do begin
      Value := Items.ItemIndex(I).ExecutablePath;
      if not VarIsNull(Value) then begin
        Path := Value;
        if PathSame(Path, ExpandConstant('{app}\DataField42.exe')) then begin
          Result := True;
          if Close then begin
            Pid := Items.ItemIndex(I).ProcessId;
            Log('Closing DataField42 (process ' + IntToStr(Pid) + ')');
            Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /PID ' + IntToStr(Pid), '', SW_HIDE, ewWaitUntilTerminated, Code);
          end;
        end;
      end;
    end;
  except
    Log('Could not look for DataField42: ' + GetExceptionMessage);
  end;
end;

{ DataField42's installer starts DataField42 when it finishes, also when silent, and as administrator, as it runs
  from this setup - a game joined from it would run as administrator too. The game starts DataField42 by itself
  when a map or mod is missing, so it is closed. Also before DataField42 is uninstalled, so its files can go }
procedure CloseDataField42;
var
  Tries: Integer;
begin
  if not DataField42Running(True) then Exit;
  { taskkill returns before the process is gone }
  Tries := 0;
  while DataField42Running(False) and (Tries < 20) do begin
    Sleep(250);
    Tries := Tries + 1;
  end;
end;

{ ---------- Installing over an earlier install ---------- }

{ The game folder for a single-quoted PowerShell string ([UninstallRun]): an apostrophe in its name is doubled,
  also a typographic one, which PowerShell reads as a quote too }
function PSApp(Param: String): String;
begin
  Result := ExpandConstant('{app}');
  StringChangeEx(Result, '''', '''''', True);
  StringChangeEx(Result, #$2018, #$2018#$2018, True);
  StringChangeEx(Result, #$2019, #$2019#$2019, True);
  StringChangeEx(Result, #$201A, #$201A#$201A, True);
  StringChangeEx(Result, #$201B, #$201B#$201B, True);
end;

{ /COMPONENTS on the command line deselects every font it doesn't list, and the game's own Font.rfa is never
  copied, so the game would have no font at all: the default font is installed then, if there is none }
function NoFontSelected: Boolean;
begin
  Result := True;
#if Has_font_original
  if WizardIsComponentSelected('font\original') then Result := False;
#endif
#if Has_font_1x
  if WizardIsComponentSelected('font\x1') then Result := False;
#endif
#if Has_font_2x
  if WizardIsComponentSelected('font\x2') then Result := False;
#endif
#if Has_font_3x
  if WizardIsComponentSelected('font\x3') then Result := False;
#endif
#if Has_font_35x
  if WizardIsComponentSelected('font\x35') then Result := False;
#endif
#if Has_font_4x
  if WizardIsComponentSelected('font\x4') then Result := False;
#endif
  if Result then Log('No font selected - installing the {#DefaultFontDir} font if the game folder has none');
end;

{ The first thing in a folder (a file, a hidden file or a subfolder), or '' for an empty folder; Hidden says whether
  it is hidden or a system file, which File Explorer may not show. A folder that can't be listed (no access, a broken
  link) gives '?', so it never counts as empty. A drive root has no '.' entry, so a failed listing there is empty. }
function FirstItemIn(const Dir: String; var Hidden: Boolean): String;
var
  Rec: TFindRec;
begin
  Hidden := False;
  if not FindFirst(AddBackslash(Dir) + '*', Rec) then begin
    if PathSame(Dir, ExtractFileDir(Dir)) then Result := '' else Result := '?';
    Exit;
  end;
  Result := '';
  try
    repeat
      if (Rec.Name <> '.') and (Rec.Name <> '..') then begin
        Result := Rec.Name;
        Hidden := (Rec.Attributes and (FILE_ATTRIBUTE_HIDDEN or FILE_ATTRIBUTE_SYSTEM)) <> 0;
      end;
    until (Result <> '') or not FindNext(Rec);
  finally
    FindClose(Rec);
  end;
end;

{ True for a folder with nothing in it, not even a hidden file or an empty subfolder, and one that can be listed }
function FolderIsEmpty(const Dir: String): Boolean;
var
  Hidden: Boolean;
begin
  Result := FirstItemIn(Dir, Hidden) = '';
end;

{ True when every item in Dir is one of the given names (separated by |) and is a folder }
function OnlyFoldersNamed(const Dir, Names: String): Boolean;
var
  Rec: TFindRec;
begin
  Result := FindFirst(AddBackslash(Dir) + '*', Rec);
  if not Result then Exit;
  try
    repeat
      if (Rec.Name <> '.') and (Rec.Name <> '..') then
        Result := ((Rec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
                  (Pos('|' + Lowercase(Rec.Name) + '|', '|' + Lowercase(Names) + '|') > 0);
    until not Result or not FindNext(Rec);
  finally
    FindClose(Rec);
  end;
end;

{ The mods the game comes with: bf1942, XPack1, XPack2 and any other folder this build installs in Mods (listed
  when Setup is compiled). Any other folder in Mods is a mod the player added }
#define GameMods "|bf1942|xpack1|xpack2|"
#define ModFind
#define ModFound
#define ModName
#sub AddGameMod
  #define ModName FindGetFileName(ModFind)
  #if ModName != "." && ModName != ".." && DirExists(GameDir + "\Mods\" + ModName) && Pos("|" + LowerCase(ModName) + "|", GameMods) == 0
    #define GameMods GameMods + LowerCase(ModName) + "|"
  #endif
#endsub
#for {ModFind = ModFound = FindFirst(GameDir + "\Mods\*", faAnyFile); ModFound; ModFound = FindNext(ModFind)} AddGameMod
#if ModFind
  #expr FindClose(ModFind)
#endif
function IsGameMod(const Name: String): Boolean;
begin
  Result := Pos('|' + Lowercase(Name) + '|', '{#GameMods}') > 0;
end;

{ True when Mods holds only folders, none of them an expansion: bf1942 (checked by the caller) and kept mods }
function ModsHoldOnlyKept(const Dir: String): Boolean;
var
  Rec: TFindRec;
begin
  { A folder that can't be listed (no access, a broken link) isn't taken for one holding only kept mods }
  Result := FindFirst(AddBackslash(Dir) + '*', Rec);
  if Result then
  try
    repeat
      if (Rec.Name <> '.') and (Rec.Name <> '..') then
        Result := ((Rec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
                  ((Lowercase(Rec.Name) = 'bf1942') or not IsGameMod(Rec.Name));
    until not Result or not FindNext(Rec);
  finally
    FindClose(Rec);
  end;
end;

{ True for a folder that holds only what an uninstall left because the player kept it: ScreenShots, replays,
  Mods\bf1942\Settings and mods the player added. Setup installs there as into an empty folder, so a reinstall picks
  the kept settings, profiles and mods up again (Setup's own settings files don't overwrite them) }
function OnlyKeptPlayerFiles(const Dir: String): Boolean;
begin
  Result := not FolderIsEmpty(Dir) and OnlyFoldersNamed(Dir, 'ScreenShots|replays|Mods') and
    (not DirExists(AddBackslash(Dir) + 'Mods') or ModsHoldOnlyKept(AddBackslash(Dir) + 'Mods')) and
    (not DirExists(AddBackslash(Dir) + 'Mods\bf1942') or
     OnlyFoldersNamed(AddBackslash(Dir) + 'Mods\bf1942', 'Settings'));
  if Result then Log(Dir + ' holds only screenshots, replays, settings or mods kept by an uninstall');
end;

{ True for a folder that holds a copy this Setup installed: the header of its uninstall data (unins000.dat, or
  unins001.dat and on when another program's uninstaller is there too) names this AppId. Settings > Apps only lists
  the last install (PrevAppDir); this also finds a copy that lost its entry to a second copy in another folder.
  The uninstaller deletes this file, so what an uninstall leaves behind doesn't count. }
function HasOwnInstall(const Dir: String): Boolean;
var
  Rec: TFindRec;
  Data: AnsiString;
  AppId: String;
begin
  Result := False;
  AppId := '{' + '{#AppIdGuid}' + '}';
  if FindFirst(AddBackslash(Dir) + 'unins???.dat', Rec) then
    try
      repeat
        { The header starts with a 64-byte ID, then the AppId, padded with zero bytes }
        if LoadStringFromFile(AddBackslash(Dir) + Rec.Name, Data) then
          Result := String(Copy(Data, 65, Length(AppId) + 1)) = AppId + #0;
      until Result or not FindNext(Rec);
    finally
      FindClose(Rec);
    end;
end;

{ True for a last folder named "Battlefield 1942" or starting with it, such as "Battlefield 1942-Test" }
function IsGameFolderName(const Name: String): Boolean;
begin
  Result := CompareText(Copy(Name, 1, Length('Battlefield 1942')), 'Battlefield 1942') = 0;
end;

{ The game only goes to a new or empty folder, so nothing that is already there (another copy of the game, a mod,
  the player's own files) is overwritten or mixed in with it. The exceptions are a copy this Setup installed (running
  Setup again there updates it) and a folder that holds only what an uninstall kept (OnlyKeptPlayerFiles: the
  screenshots, replays, settings and mods the game is installed back around). The message names something in the folder, as a hidden desktop.ini makes a folder
  that File Explorer shows as empty count as full. Silent installs stop with the message (unless /SUPPRESSMSGBOXES). }
function InstallFolderAllowed: Boolean;
var
  Dir, Item, Msg: String;
  Hidden: Boolean;
begin
  Result := True;
  Dir := RemoveBackslashUnlessRoot(WizardDirValue);
  if DirExists(Dir) then begin
    Item := FirstItemIn(Dir, Hidden);
    if (Item = '') or OnlyKeptPlayerFiles(Dir) then Exit;
    if PathSame(RemoveBackslashUnlessRoot(WizardForm.PrevAppDir), Dir) or HasOwnInstall(Dir) then begin
      Log('Installing over the earlier install in ' + Dir);
      Exit;
    end;
    if Item = '?' then begin
      Log('Install folder refused: ' + Dir + ' can''t be listed');
      Msg := 'Setup can''t read what is in this folder, so it can''t tell whether it is empty:' + #13#10 + Dir;
    end else begin
      Log('Install folder refused: ' + Dir + ' is not empty (' + Item + ') and holds no install of this Setup');
      Msg := 'This folder already has files in it:' + #13#10 + Dir + #13#10#13#10 + 'For example: ' + Item;
      if Hidden then Msg := Msg + ' (hidden, so File Explorer may not show it)';
      { A copy of the game: either another installer's (its uninstall data is there), or what an uninstall left,
        as it leaves files that were in use, such as a running BF1942.exe, and deletes its own uninstall data }
      if FileExists(AddBackslash(Dir) + 'BF1942.exe') or DirExists(AddBackslash(Dir) + 'Options') then begin
        if FileExists(AddBackslash(Dir) + 'unins000.dat') then
          Msg := Msg + #13#10#13#10 + 'Another installer put this copy of the game here. To install over it, ' +
            'uninstall it in Settings > Apps first.'
        else
          Msg := Msg + #13#10#13#10 + 'If it is what was left after uninstalling the game, close the game and ' +
            'anything else that runs from this folder, delete everything in it except the ScreenShots, replays, ' +
            'Mods\bf1942\Settings and mod folders you want to keep, and try again.';
      end else if not IsGameFolderName(ExtractFileName(Dir)) then
        { A typed folder is used as it is: someone who typed the parent (D:\Games) meant a folder inside it }
        Msg := Msg + #13#10#13#10 + 'To install inside it, add \Battlefield 1942 to the end of the path, for example:' + #13#10 +
          AddBackslash(Dir) + 'Battlefield 1942';
    end;
  end else if FileOrDirExists(Dir) then begin
    Log('Install folder refused: ' + Dir + ' is a file');
    Msg := 'There is a file with this name, so Setup can''t make the folder:' + #13#10 + Dir;
  end else
    Exit;
  Result := False;
  SuppressibleMsgBox(Msg + #13#10#13#10 + 'Battlefield 1942 can only be installed to an empty folder or a new one, ' +
    'so nothing that is already there gets overwritten. Choose another folder.', mbError, MB_OK, IDOK);
end;

{ Already installed in another folder: Setup has one entry in Apps, which the new folder takes over, and the old
  folder stays behind with its own copy of the game. The new folder can be an older copy this Setup installed
  (HasOwnInstall), which is then updated. }
function ConfirmSecondInstall: Boolean;
var
  Prev, What: String;
begin
  Result := True;
  Prev := RemoveBackslashUnlessRoot(WizardForm.PrevAppDir);
  if (Prev = '') or PathSame(Prev, WizardDirValue) or not DirExists(Prev) then Exit;
  Log('Already installed in ' + Prev + ' - now installing to ' + WizardDirValue);
  if HasOwnInstall(WizardDirValue) then
    What := 'The folder you chose has another copy, which Setup updates. Settings > Apps then lists that copy: ' +
      'the one above stays, but it can no longer be uninstalled from Settings > Apps.' + #13#10#13#10 +
      'Update the copy in the folder you chose anyway?'
  else
    What := 'Installing to another folder adds a second copy of the game. The first copy stays, but it can no ' +
      'longer be uninstalled from Settings > Apps.' + #13#10#13#10 +
      'To move the game, click No, uninstall it, and run Setup again. Install a second copy anyway?';
  if not WizardSilent then
    Result := MsgBox('Battlefield 1942 is already installed in:' + #13#10 + Prev + #13#10#13#10 + What,
      mbConfirmation, MB_YESNO) = IDYES;
end;

{ Installing over a game folder: the font, the extras and the skip-intro choice start as they are in the folder now,
  so running Setup again doesn't undo what was changed in BF1942 Options since (the renderer: DetectRenderer).
  /COMPONENTS and /TASKS on the command line still decide, and so does 3D audio as BF1942 Options left it. The required
  fixes, BF42++ among them, are always put back: they are what Setup is run again for. }
var
  SelectedFor: String;   { the folder the component list was last set up for }

procedure SelectFromGameFolder;
var
  Lib, Archives, Value, KeyName, Cmd: String;
  Found: Boolean;
begin
  { Once per folder, so going back to the folder page doesn't undo changes made on the components page }
  if PathSame(SelectedFor, WizardDirValue) then Exit;
  SelectedFor := WizardDirValue;
  Lib := AddBackslash(WizardDirValue) + 'Options\';
  Archives := AddBackslash(WizardDirValue) + 'Mods\bf1942\Archives\';
  { 3D audio is unticked by default, and unticking it removes DSOAL: a game folder that has DSOAL but no library copy
    to compare it with (an older install, or DSOAL put there by hand) keeps it }
  if (ExpandConstant('{param:COMPONENTS|}') = '') and not FileExists(Lib + 'DSOAL\dsound_next.dll') and
     FileExists(AddBackslash(WizardDirValue) + 'dsound_next.dll') and
     FileExists(AddBackslash(WizardDirValue) + 'dsoal-aldrv.dll') then
    WizardSelectComponents('hrtf');
  if not DirExists(Lib) then Exit;
  if ExpandConstant('{param:COMPONENTS|}') = '' then begin
    Found := False;
#if Has_font_original
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\Original\Font.rfa') then begin
      WizardSelectComponents('font\original');
      Found := True;
    end;
#endif
#if Has_font_1x
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\1x\Font.rfa') then begin
      WizardSelectComponents('font\x1');
      Found := True;
    end;
#endif
#if Has_font_2x
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\2x\Font.rfa') then begin
      WizardSelectComponents('font\x2');
      Found := True;
    end;
#endif
#if Has_font_3x
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\3x\Font.rfa') then begin
      WizardSelectComponents('font\x3');
      Found := True;
    end;
#endif
#if Has_font_35x
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\3.5x\Font.rfa') then begin
      WizardSelectComponents('font\x35');
      Found := True;
    end;
#endif
#if Has_font_4x
    if not Found and SameFileContent(Archives + 'Font.rfa', Lib + 'Fonts\4x\Font.rfa') then begin
      WizardSelectComponents('font\x4');
      Found := True;
    end;
#endif
#if Has_hiresui
    if FileExists(Lib + 'Higher resolution UI\menu.rfa') then begin
      if SameFileContent(Archives + 'menu.rfa', Lib + 'Higher resolution UI\menu.rfa') then
        WizardSelectComponents('hiresui')
      else
        WizardSelectComponents('!hiresui');
    end;
#endif
#if Has_bobsiren
    if FileExists(Lib + 'Battle of Britain disable siren\Battle_of_Britain.rfa') then begin
      if SameFileContent(Archives + 'bf1942\levels\Battle_of_Britain.rfa', Lib + 'Battle of Britain disable siren\Battle_of_Britain.rfa') then
        WizardSelectComponents('bobsiren')
      else
        WizardSelectComponents('!bobsiren');
    end;
#endif
    { 3D audio: on when DSOAL's files in the game folder are the library's, as BF1942 Options reads it (a folder
      without the library's copy: see above) }
    if FileExists(Lib + 'DSOAL\dsound_next.dll') then begin
      if SameFileContent(AddBackslash(WizardDirValue) + 'dsound_next.dll', Lib + 'DSOAL\dsound_next.dll') and
         SameFileContent(AddBackslash(WizardDirValue) + 'dsoal-aldrv.dll', Lib + 'DSOAL\dsoal-aldrv.dll') then
        WizardSelectComponents('hrtf')
      else
        WizardSelectComponents('!hrtf');
    end;
    { Without these, Setup would install them again from the components picked last time }
#if Has_borderless1942
    if IsWin64 then begin
      if FileExists(AddBackslash(WizardDirValue) + 'Borderless1942.exe') then
        WizardSelectComponents('borderless')
      else
        WizardSelectComponents('!borderless');
    end;
#endif
#if Has_compat
    if FileExists(AddBackslash(WizardDirValue) + 'BF1942.sdb') then
      WizardSelectComponents('compat')
    else
      WizardSelectComponents('!compat');
#endif
    { A separate program that is gone (removed in BF1942 Options or in Settings > Apps) starts unticked, so Setup
      doesn't install it again. One that is there keeps the choice from last time: Punkbuster42's installer opens its
      own windows }
#if Has_datafield42
    if IsWin64 and not PathSame(DataField42Dir, WizardDirValue) then
      WizardSelectComponents('!datafield');
#endif
#if Has_richpresence
    if IsWin64 and not FindUninstallEntry('battlefield rich presence', KeyName, Cmd) then
      WizardSelectComponents('!richpresence');
#endif
#if Has_punkbuster42
    if not FileExists(AddBackslash(WizardDirValue) + 'pb\pbcl.dll') then
      WizardSelectComponents('!punkbuster');
#endif
    Log('Components as the game folder has them: ' + WizardSelectedComponents(False));
  end;
  if (ExpandConstant('{param:TASKS|}') = '') and (ExpandConstant('{param:MERGETASKS|}') = '') and
     RegQueryStringValue(HKLM32, StateKey, 'SkipIntro', Value) then begin
    if Value = '1' then WizardSelectTasks('skipintro') else WizardSelectTasks('!skipintro');
    Log('Skip intro as the game folder has it: ' + Value);
  end;
end;

{ ---------- Player name ---------- }

{ "Set your player name": the name goes in a copy of the profile the game starts with, in Settings\Profiles\<name>,
  and the game is switched to it. The game names a profile after its folder and runs its files with
  "run Profiles/<name>/...", without quotes, so the folder name has no spaces or characters Windows doesn't allow. }
const
  MaxPlayerName = 32;

var
  NamePage: TInputQueryWizardPage;
  NameFor: String;   { the folder the player name box was last filled in for }
  ProfileChecked, ProfileIsNew: Boolean;

function SettingsDir(const GameDir: String): String;
begin
  Result := AddBackslash(GameDir) + 'Mods\bf1942\Settings\';
end;

{ The value after Command on its first line in FileName, without quotes ('' if there is none) }
function ConValue(const FileName, Command: String): String;
var
  Lines: TArrayOfString;
  I: Integer;
  S: String;
begin
  Result := '';
  if not LoadStringsFromFile(FileName, Lines) then Exit;
  for I := 0 to GetArrayLength(Lines) - 1 do begin
    S := Trim(Lines[I]);
    if Pos(Lowercase(Command) + ' ', Lowercase(S)) = 1 then begin
      Result := Trim(Copy(S, Length(Command) + 2, MaxInt));
      StringChangeEx(Result, '"', '', True);
      Exit;
    end;
  end;
end;

{ The profile the game starts with (Settings\Profile.con), or Custom, the one the game folder comes with }
function ActiveProfile(const GameDir: String): String;
begin
  Result := ConValue(SettingsDir(GameDir) + 'Profile.con', 'game.setProfile');
  if (Result = '') or not DirExists(SettingsDir(GameDir) + 'Profiles\' + Result) then Result := 'Custom';
end;

function PlayerName: String;
begin
  Result := Trim(NamePage.Values[0]);
end;

{ The profile folder for a player name, e.g. "[MG] Nicole" -> "[MG]_Nicole" }
function ProfileFolderName(const Name: String): String;
var
  I: Integer;
  U: String;
begin
  Result := Trim(Name);
  for I := 1 to Length(Result) do
    if Pos(Result[I], ' \/:*?"<>|') > 0 then Result[I] := '_';
  { Windows drops a trailing dot, and doesn't allow device names }
  if Copy(Result, Length(Result), 1) = '.' then Result[Length(Result)] := '_';
  U := Uppercase(Result);
  if (U = 'CON') or (U = 'PRN') or (U = 'AUX') or (U = 'NUL') or
     ((Length(U) = 4) and ((Copy(U, 1, 3) = 'COM') or (Copy(U, 1, 3) = 'LPT')) and (U[4] >= '1') and (U[4] <= '9')) then
    Result := Result + '_';
end;

function PlayerProfileDir(Param: String): String;
begin
  Result := ProfileFolderName(PlayerName);
end;

{ '' when the name can be used }
function PlayerNameError(const Name: String): String;
var
  I: Integer;
begin
  Result := '';
  if Name = '' then
    Result := 'Type the player name you want to use in the game.'
  else if Length(Name) > MaxPlayerName then
    Result := Format('The player name can have up to %d characters.', [MaxPlayerName])
  else if Pos('"', Name) > 0 then
    Result := 'The player name can''t contain a double quote (").'
  else
    for I := 1 to Length(Name) do
      if (Ord(Name[I]) < 32) or (Ord(Name[I]) > 126) then begin
        Result := 'The player name can only use English letters, numbers, spaces and the symbols on the keyboard ' +
                  '(the game''s settings files don''t keep other characters).';
        Exit;
      end;
end;

function SetPlayerNameNow: Boolean;
begin
  Result := WizardIsTaskSelected('playername') and (PlayerNameError(PlayerName) = '');
end;

{ Whether the profile for the player name is new: the uninstaller removes only a profile Setup created. Decided
  before any file is copied (ssInstall), as [UninstallDelete] is set up during the install }
function PlayerProfileIsNew: Boolean;
begin
  if not ProfileChecked then begin
    ProfileChecked := True;
    ProfileIsNew := SetPlayerNameNow and
      not DirExists(SettingsDir(ExpandConstant('{app}')) + 'Profiles\' + PlayerProfileDir(''));
  end;
  Result := ProfileIsNew;
end;

{ The name box starts with the name the game folder has now, once per folder (like SelectFromGameFolder) }
procedure FillPlayerName;
var
  Name: String;
begin
  if PathSame(NameFor, WizardDirValue) then Exit;
  NameFor := WizardDirValue;
  if ExpandConstant('{param:PLAYERNAME|}') <> '' then Exit;
  Name := ConValue(SettingsDir(WizardDirValue) + 'Profiles\' + ActiveProfile(WizardDirValue) + '\GeneralOptions.con',
                   'game.setPlayerName');
  if CompareText(Name, 'Player') = 0 then Name := '';
  NamePage.Values[0] := Name;
end;

procedure CopyDir(const Source, Dest: String);
var
  FR: TFindRec;
begin
  ForceDirectories(Dest);
  if FindFirst(Source + '\*', FR) then
    try
      repeat
        if (FR.Name <> '.') and (FR.Name <> '..') then begin
          if FR.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0 then
            CopyDir(Source + '\' + FR.Name, Dest + '\' + FR.Name)
          else if not CopyFile(Source + '\' + FR.Name, Dest + '\' + FR.Name, False) then
            Log('Could not copy ' + Source + '\' + FR.Name);
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
end;

{ Points the .con files in Dir that run a profile's files (Profile.con, Video.con, ...) at another profile }
procedure SwitchProfileInDir(const Dir, OldProfile, NewProfile: String);
var
  FR: TFindRec;
  Raw: AnsiString;
  S, Before: String;
begin
  if FindFirst(Dir + '*.con', FR) then
    try
      repeat
        if (FR.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0) and LoadStringFromFile(Dir + FR.Name, Raw) then begin
          S := String(Raw);
          Before := S;
          StringChangeEx(S, 'Profiles/' + OldProfile + '/', 'Profiles/' + NewProfile + '/', True);
          StringChangeEx(S, 'rem ** ' + OldProfile + ' **', 'rem ** ' + NewProfile + ' **', True);
          if S <> Before then SaveStringToFile(Dir + FR.Name, AnsiString(S), False);
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
  if FileExists(Dir + 'Profile.con') then
    SetConLine(Dir + 'Profile.con', 'game.setProfile', 'game.setProfile "' + NewProfile + '"');
end;

{ A profile needs every file the game runs from it: Settings\Default's .con files run Profiles\<name>\Sound.con,
  SinglePlayerSettings.con, Controls\... and the rest. The game only fills in the profiles Custom and Default itself, on
  its first start, from Profiles\Default and the templates in Settings\Default. A profile without them gets a Sound.con
  with made-up values (thousands of millions of channels) and no SinglePlayerSettings.con, and the game crashes when a
  map has loaded. A profile file that is missing is taken from Profiles\Default, else from the template the game uses }
procedure FillProfileFile(const Dest, Profile, Template: String; Replace: Boolean);
var
  Source: String;
begin
  if FileExists(Dest) and not Replace then Exit;
  if FileExists(Profile) then Source := Profile else Source := Template;
  if not FileExists(Source) then Exit;
  ForceDirectories(ExtractFileDir(Dest));
  if CopyFile(Source, Dest, False) then
    Log('Profile file ' + Dest + ' from ' + Source)
  else
    Log('Could not copy ' + Source + ' to ' + Dest);
end;

procedure CompleteProfile(const Settings, Profile: String);
var
  Dir, Def, Tpl: String;
  Broken: Boolean;
begin
  Dir := Settings + 'Profiles\' + Profile + '\';
  Def := Settings + 'Profiles\Default\';
  Tpl := Settings + 'Default\';
  if (Profile = '') or not DirExists(Dir) then Exit;
  { A profile an earlier Setup made without SinglePlayerSettings.con has the game's made-up Sound.con: it is replaced }
  Broken := not FileExists(Dir + 'SinglePlayerSettings.con');
  if Broken then Log('The profile ' + Profile + ' is incomplete - adding the files it is missing');
  FillProfileFile(Dir + 'SinglePlayerSettings.con', Def + 'SinglePlayerSettings.con', Tpl + 'SinglePlayerSettings.con', False);
  FillProfileFile(Dir + 'Sound.con', Def + 'Sound.con', Tpl + 'SoundHigh.con', Broken);
  FillProfileFile(Dir + 'GeneralOptions.con', Def + 'GeneralOptions.con', Tpl + 'GeneralOptionsHigh.con', False);
  FillProfileFile(Dir + 'Video.con', Def + 'Video.con', Tpl + 'VideoHigh.con', False);
  FillProfileFile(Dir + 'VideoCustom.con', Def + 'VideoCustom.con', Tpl + 'VideoCustom.con', False);
  FillProfileFile(Dir + 'Controls\Common.con', Def + 'Controls\Common.con', Tpl + 'Controls\Common.con', False);
  FillProfileFile(Dir + 'Controls\Infantry.con', Def + 'Controls\Infantry.con', Tpl + 'Controls\Infantry.con', False);
  FillProfileFile(Dir + 'Controls\Land.con', Def + 'Controls\Land.con', Tpl + 'Controls\Land.con', False);
  FillProfileFile(Dir + 'Controls\Air.con', Def + 'Controls\Air.con', Tpl + 'Controls\Air.con', False);
end;

{ After the files are installed: copies the profile the game starts with to Profiles\<name> (a profile with that
  name that is already there is kept as it is, apart from the files it is missing), sets the player name in it and makes
  it the one the game starts with. Before the game's first start there is no Custom yet: the copy is of Profiles\Default }
procedure ApplyPlayerName;
var
  Game, Settings, OldProfile, NewProfile, Options: String;
begin
  if not SetPlayerNameNow then Exit;
  Game := ExpandConstant('{app}');
  Settings := SettingsDir(Game);
  OldProfile := ActiveProfile(Game);
  NewProfile := PlayerProfileDir('');
  if not DirExists(Settings + 'Profiles\' + NewProfile) then begin
    if DirExists(Settings + 'Profiles\' + OldProfile) then begin
      Log('Creating the profile ' + NewProfile + ' from ' + OldProfile);
      CopyDir(Settings + 'Profiles\' + OldProfile, Settings + 'Profiles\' + NewProfile);
    end else begin
      Log('Creating the profile ' + NewProfile + ' from Default (' + OldProfile + ' is not there yet)');
      CopyDir(Settings + 'Profiles\Default', Settings + 'Profiles\' + NewProfile);
    end;
  end;
  CompleteProfile(Settings, NewProfile);
  Options := Settings + 'Profiles\' + NewProfile + '\GeneralOptions.con';
  if ConValue(Options, 'game.setPlayerName') <> '' then
    SetConLine(Options, 'game.setPlayerName', 'game.setPlayerName "' + PlayerName + '"')
  else
    SaveStringToFile(Options, AnsiString(#13#10 + 'game.setPlayerName "' + PlayerName + '"' + #13#10), True);
  if OldProfile <> NewProfile then begin
    SwitchProfileInDir(Settings, OldProfile, NewProfile);
    SwitchProfileInDir(Settings + 'Default\', OldProfile, NewProfile);
  end;
  Log('Player name ' + PlayerName + ' set in the profile ' + NewProfile + ', which the game now starts with');
end;

{ Without 3D audio the game must not ask for hardware sound buffers: Windows has had none since Vista, and only DSOAL
  gives the game some. game.setHardware 1 (the game's Hardware acceleration option) is set to 0 in every Sound*.con in
  Settings and its profiles. Nothing is changed with 3D audio on, so the player's own choice stays }
procedure TurnOffSoundHardwareInDir(const Dir: String);
var
  FR: TFindRec;
begin
  if FindFirst(Dir + '\*', FR) then
    try
      repeat
        if (FR.Name <> '.') and (FR.Name <> '..') then begin
          if FR.Attributes and FILE_ATTRIBUTE_DIRECTORY <> 0 then
            TurnOffSoundHardwareInDir(Dir + '\' + FR.Name)
          else if (CompareText(Copy(FR.Name, 1, 5), 'Sound') = 0) and
                  (CompareText(ExtractFileExt(FR.Name), '.con') = 0) and
                  (ConValue(Dir + '\' + FR.Name, 'game.setHardware') = '1') then begin
            SetConLine(Dir + '\' + FR.Name, 'game.setHardware ', 'game.setHardware 0');
            Log('game.setHardware 0 in ' + Dir + '\' + FR.Name + ' (3D audio is off)');
          end;
        end;
      until not FindNext(FR);
    finally
      FindClose(FR);
    end;
end;

{ ---------- Wizard ---------- }

var
  RichPresenceBefore: Boolean;

function InitializeSetup: Boolean;
var
  KeyName, Cmd: String;
begin
  InitSerial;
  { Battlefield Rich Presence that was there before this setup ran is the player's (it serves other Battlefield
    games too), so the uninstaller leaves it }
  RichPresenceBefore := FindUninstallEntry('battlefield rich presence', KeyName, Cmd);
  Result := True;
end;

function RichPresenceIsNew: Boolean;
begin
  Result := not RichPresenceBefore;
end;

{ One line of the RTF credits text }
function L(const S: String): String;
begin
  Result := S + '\par' + #13#10;
end;

{ Bold section header }
function H(const S: String): String;
begin
  Result := L('\b ' + S + '\b0');
end;

{ ---------- Install folder ---------- }

{ Optionally (appendEAGamesFolder) a folder picked with Browse... gets EA Games\Battlefield 1942 added,
  e.g. C:\Temp -> C:\Temp\EA Games\Battlefield 1942 (only Battlefield 1942 after an EA Games folder; nothing when the
  last folder starts with Battlefield 1942). A typed folder is the player's choice and is used exactly as typed, so
  they can remove EA Games from the path }
function EndsWithDir(const Path, Tail: String): Boolean;
begin
  Result := PathEndsWith(Path, '\' + Tail, True);
end;

function NormalizeInstallDir(Dir: String): String;
begin
  Dir := RemoveBackslashUnlessRoot(Trim(Dir));
  if IsGameFolderName(ExtractFileName(Dir)) then
    Result := Dir
  else if EndsWithDir(Dir, 'EA Games') then
    Result := PathCombine(Dir, 'Battlefield 1942')
  else
    Result := PathCombine(Dir, 'EA Games\Battlefield 1942');
end;

{ Browse... : the picked folder is the parent, so C:\Temp shows as C:\Temp\EA Games\Battlefield 1942 right away.
  The player can still edit the box afterwards; a typed folder is used exactly as typed }
procedure DirBrowseButtonClick(Sender: TObject);
var
  Dir: String;
begin
  { Start in the deepest folder of the current path that exists }
  Dir := RemoveBackslashUnlessRoot(Trim(WizardForm.DirEdit.Text));
  while (Dir <> '') and not DirExists(Dir) and not PathSame(Dir, ExtractFileDir(Dir)) do
    Dir := ExtractFileDir(Dir);
  if BrowseForFolder(SetupMessage(msgBrowseDialogTitle), Dir, True) then begin
    { OK on the folder already in the box (it exists, e.g. the game being updated) keeps it rather than nesting
      a new one inside it }
    if PathSame(RemoveBackslashUnlessRoot(Dir), RemoveBackslashUnlessRoot(Trim(WizardForm.DirEdit.Text))) and
       (PathSame(RemoveBackslashUnlessRoot(Dir), RemoveBackslashUnlessRoot(WizardForm.PrevAppDir)) or
        HasOwnInstall(Dir) or FileExists(AddBackslash(Dir) + 'BF1942.exe')) then Exit;
    WizardForm.DirEdit.Text := NormalizeInstallDir(Dir);
    Log('Install folder picked: ' + Dir + ' -> ' + WizardForm.DirEdit.Text);
  end;
end;

procedure HookInstallDirPage;
begin
#if AppendEAGames
  WizardForm.DirBrowseButton.OnClick := @DirBrowseButtonClick;
#endif
end;


procedure InitializeWizard;
var
  Page: TOutputMsgMemoWizardPage;
  S: String;
begin
  WizardForm.Caption := '{#InstallerTitle}';
  HookInstallDirPage;
  NamePage := CreateInputQueryPage(wpSelectTasks,
    'Player name', 'What name do you want to use in Battlefield 1942?',
    'This is the name other players see in the game. Setup creates a game profile with it and makes it the one ' +
    'the game starts with. You can still change the name in the game.');
  NamePage.Add('&Player name:', False);
  NamePage.Edits[0].MaxLength := MaxPlayerName;
  NamePage.Values[0] := ExpandConstant('{param:PLAYERNAME|}');
  Page := CreateOutputMsgMemoPage(wpWelcome,
    'Readme & Credits',
    'Please read the following information before continuing.',
    'This installer bundles the work of these developers - all credit goes to them:',
    '');
  { RTF so the section headers can be bold. Layout: header, items separated by a blank line,
    one blank line between sections. }
  S := '{\rtf1\ansi\deff0{\fonttbl{\f0\fswiss Segoe UI;}}\f0\fs18' + #13#10 +
    H(Uppercase('{#InstallerTitle}'));
#if CreatedBy != ""
  S := S + H('Created by {#CreatedBy}');
#endif
  S := S + L('') +
    L('Battlefield 1942, The Road to Rome and Secret Weapons of WWII') +
    L('  (c) DICE / Electronic Arts.') +
    L('') +
    H('REQUIRED FIXES (always installed)') +
    L('  Master server patch - by Henk, for the community master server master.bf1942.org') +
    L('    {#Url_master_server_patch}') +
    L('    Makes the online server list work again, as GameSpy closed in 2014.') +
    L('') +
    L('  BF42++ {#Ver_bf42pp} - developed by uuuzbf, Casqade and sila-skandia') +
    L('    {#Url_bf42pp}') +
    L('') +
    L('  DXVK {#Ver_dxvk} and {#Ver_dxvk2} - developed by Philip Rebohle (doitsujin)') +
    L('    {#Url_dxvk}') +
    L('') +
    L('  dgVoodoo2 {#Ver_dgvoodoo2} - developed by Dege (dege-diosg)') +
    L('    {#Url_dgvoodoo2}') +
    L('    The installer checks which of these your graphics card and its driver can run:') +
    L('    DXVK {#Ver_dxvk} first, then DXVK {#Ver_dxvk2} (for older graphics cards), otherwise') +
    L('    dgVoodoo2. A game folder that already runs dgVoodoo2 keeps it.') +
    L('') +
    L('  DirectX End-User Runtime (June 2010) and Visual C++ Redistributable - Microsoft') +
    L('') +
    L('  Windows DirectPlay is enabled, as BF1942 needs it on modern Windows.') +
    L('') +
    H('OPTIONAL (choose Custom installation on the Select Components page)') +
    L('  HRTF 3D audio - DSOAL + OpenAL Soft, developed by Chris Robinson (kcat)') +
    L('    https://github.com/kcat/dsoal') +
    L('    https://github.com/kcat/openal-soft') +
    L('    3D positional audio. Off unless you tick it; BF1942 Options turns it on or off later.') +
    L('');
#if Has_bobsiren
  S := S + L('  Battle of Britain - disable siren - created by Nicole @ MoonGamers') +
    L('    The Battle of Britain map without the air raid siren.') + L('');
#endif
#if Has_borderless1942
  S := S + L('  Borderless1942 {#Ver_borderless1942} - originally by Turnerj, forked by LANCommander, then by Nicole') +
    L('    {#Url_borderless1942}') + L('');
#endif
#if Has_datafield42
  S := S + L('  DataField42 {#Ver_datafield42} - developed by Ahrkylien') +
    L('    {#Url_datafield42}') + L('');
#endif
#if Has_richpresence
  S := S + L('  Battlefield Rich Presence {#Ver_richpresence} - developed by Gametools Network') +
    L('    {#Url_richpresence}') +
    L('    Shows the Battlefield game and server you are playing in your Discord status.') + L('');
#endif
#if Has_punkbuster42
  S := S + L('  Punkbuster42 - PunkBuster installer (BF1942 community; PunkBuster by Even Balance)') + L('');
#endif
#if Has_compat
  S := S + L('  Battlefield 1942 Compatibility Profile - PCGamingWiki community') +
    L('    https://community.pcgamingwiki.com/files/file/1004-battlefield-1942-compatibility-profile/') +
    L('    Windows fixes EmulateHeap, NoGhost and Win98VersionLie. Only tick this if the game crashes.') + L('');
#endif
#if Has_hiresui
  S := S + L('  Higher resolution UI 0.1 - higher resolution menu/interface textures (menu.rfa)') + L('');
#endif
#if HasFontPack
  S := S + L('  Font - pick the original or a larger in-game font') + L('');
#endif
  S := S + H('NOTES');
#if GenerateSerial
  S := S + L('  - A random serial is generated and registered automatically') +
    L('    (an existing valid serial in the registry is kept, unless it is a public one shared online).') + L('');
#endif
#if ServerAddress != ""
  S := S + L('  - The "{#ServerName}" shortcut joins {#ServerAddress}.') + L('');
#endif
  S := S + L('  - Use the "Skip intro" option to add +restart 1 to the desktop shortcut.') +
    L('') +
    L('  - Uninstall from Windows Settings > Apps > Installed apps.') +
    L('') +
    '  - Built with BF1942-Installer: https://github.com/AnomalousNicole/BF1942-Installer}';
  Page.RichEditViewer.RTFText := S;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = wpSelectDir then begin
    Result := InstallFolderAllowed;
    if Result then Result := ConfirmSecondInstall;
    if Result then SelectFromGameFolder;
  end;
  if CurPageID = NamePage.ID then begin
    Result := PlayerNameError(PlayerName) = '';
    if not Result then MsgBox(PlayerNameError(PlayerName), mbError, MB_OK);
  end;
end;

{ The player name page only with "Set your player name" ticked }
function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = NamePage.ID) and not WizardIsTaskSelected('playername');
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = NamePage.ID then FillPlayerName;
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo,
  MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  Info: String;
begin
  DetectRenderer;
  Result := MemoDirInfo + NewLine + NewLine + MemoTypeInfo + NewLine + NewLine +
            MemoComponentsInfo + NewLine + NewLine;
  if MemoTasksInfo <> '' then
    Result := Result + MemoTasksInfo + NewLine + NewLine;
  if SetPlayerNameNow then
    Result := Result + 'Player name:' + NewLine + Space + PlayerName + ' (game profile ' + PlayerProfileDir('') + ')' +
              NewLine + NewLine;
  Result := Result + 'Graphics renderer:' + NewLine + Space + GetRendererName('') + NewLine;
  Info := RendererInfo;
  StringChangeEx(Info, #13#10, NewLine + Space, True);
  if Trim(Info) <> '' then
    Result := Result + Space + Trim(Info) + NewLine;

  Result := Result + NewLine + 'Windows prerequisites:' + NewLine;
  if DirectPlayNeeded then
    Result := Result + Space + 'DirectPlay: will be enabled' + NewLine
  else
    Result := Result + Space + 'DirectPlay: already enabled - skipped' + NewLine;
  if DirectXNeeded then
    Result := Result + Space + 'DirectX (June 2010): will be installed' + NewLine
  else
    Result := Result + Space + 'DirectX (June 2010): already installed - skipped' + NewLine;
  if VCRedistNeeded and VCRepair then
    Result := Result + Space + 'Visual C++ Redistributable (x86): registered but its files are missing - will be repaired' + NewLine
  else if VCRedistNeeded then
    Result := Result + Space + 'Visual C++ Redistributable (x86): will be installed' + NewLine
  else
    Result := Result + Space + 'Visual C++ Redistributable (x86): already installed - skipped' + NewLine;
#if Has_richpresence
  if WizardIsComponentSelected('richpresence') then begin
    if DotNetDesktop8Needed and DNRepair then
      Result := Result + Space + '.NET 8 Desktop Runtime (x64): registered but its files are missing - will be repaired' + NewLine
    else if DotNetDesktop8Needed then
      Result := Result + Space + '.NET 8 Desktop Runtime (x64): will be installed' + NewLine
    else
      Result := Result + Space + '.NET 8 Desktop Runtime (x64): already installed - skipped' + NewLine;
  end;
#endif
  { DataField42 is installed for one game folder per PC }
  Info := DataField42Dir;
  if DataField42PatchNeeded then
    Result := Result + NewLine + 'DataField42:' + NewLine +
              Space + 'already installed in this folder - kept, and set up again for BF1942.exe' + NewLine
#if Has_datafield42
  else if WizardIsComponentSelected('datafield') and (Info <> '') then
    Result := Result + NewLine + 'DataField42:' + NewLine +
              Space + 'already installed for ' + Info + ' - not added here, as it can only be installed once.' + NewLine +
              Space + 'To use it with this folder, remove it in Settings > Apps first.' + NewLine
#endif
  ;
end;

var
  FolderChecked: Boolean;
  FolderKindValue: Integer;

{ What uninstalling may delete, decided before any file is copied (ssInstall), as [UninstallDelete] is set up
  during the install:
  1 - the whole folder: it was new or empty (or held only what an uninstall kept) and is named for the game, or it
      already held the game (an earlier install);
  2 - a general folder: new or empty, but with another name (a typed folder is used as it is, so it can be D:\Games
      that other games go into later). The game's own folders and files go, nothing else;
  0 - a folder that held other things and no game, which installers before November 2026 allowed: only what Setup
      installed goes.
  Running Setup again over its own install keeps what the first install decided (Options\WholeFolder.txt in the
  folder, or WholeFolder in the state key from older installs): BF1942.exe is in the folder by then. }
function FolderKind: Integer;
var
  Dir, Value: String;
  Raw: AnsiString;
begin
  if not FolderChecked then begin
    FolderChecked := True;
    Dir := ExpandConstant('{app}');
    FolderKindValue := 1;
    if LoadStringFromFile(AddBackslash(Dir) + 'Options\WholeFolder.txt', Raw) then
      FolderKindValue := StrToIntDef(Trim(String(Raw)), 0)
    else if PathSame(RemoveBackslashUnlessRoot(WizardForm.PrevAppDir), Dir) and
       RegQueryStringValue(HKLM32, StateKey, 'WholeFolder', Value) then
      FolderKindValue := StrToIntDef(Value, 0)
    else if not FileExists(AddBackslash(Dir) + 'BF1942.exe') then begin
      if DirExists(Dir) and not (FolderIsEmpty(Dir) or OnlyKeptPlayerFiles(Dir)) then
        FolderKindValue := 0
      else if not (IsGameFolderName(ExtractFileName(Dir)) or PathSame(Dir, ExpandConstant('{#DefaultDir}'))) then
        FolderKindValue := 2;
    end;
    case FolderKindValue of
      0: Log('The install folder held other files: uninstalling removes only what Setup installed');
      2: Log('The install folder is not named for the game: uninstalling removes the game''s own files and folders');
    end;
  end;
  Result := FolderKindValue;
end;

function FolderIsGameFolder: Boolean;
begin
  Result := FolderKind = 1;
end;

function FolderIsGeneral: Boolean;
begin
  Result := FolderKind = 2;
end;

function WholeFolderValue(Param: String): String;
begin
  Result := IntToStr(FolderKind);
end;

{ Running Setup again with 3D audio, Borderless1942 or the Compatibility Profile unticked turns them off, as BF1942
  Options does: they are in the game folder by now, and nothing else would remove them }
procedure RemoveUnselectedExtras;
var
  Path, Cmd: String;
  Code: Integer;
  Shell, Lnk: Variant;
begin
  { DSOAL is dsound_next.dll behind BF42++'s dsound.dll, with its OpenAL driver. alsoft.ini stays, with the player's
    settings, as in BF1942 Options }
  if not WizardIsComponentSelected('hrtf') and
     (FileExists(ExpandConstant('{app}\dsound_next.dll')) or FileExists(ExpandConstant('{app}\dsoal-aldrv.dll'))) then begin
    Log('3D audio is unticked - removing DSOAL');
    DeleteFile(ExpandConstant('{app}\dsound_next.dll'));
    DeleteFile(ExpandConstant('{app}\dsoal-aldrv.dll'));
  end;
#if Has_borderless1942
  Path := ExpandConstant('{app}\Borderless1942.exe');
  if IsWin64 and FileExists(Path) and not WizardIsComponentSelected('borderless') then begin
    Log('Borderless1942 is unticked - removing it');
    DeleteFile(Path);
    { Its desktop shortcut too, when it is this folder's }
    Path := ExpandConstant('{autodesktop}\Battlefield 1942 (Borderless).lnk');
    if FileExists(Path) then
      try
        Shell := CreateOleObject('WScript.Shell');
        Lnk := Shell.CreateShortcut(Path);
        if Pos(Lowercase(AddBackslash(ExpandConstant('{app}'))), Lowercase(Lnk.TargetPath)) = 1 then DeleteFile(Path);
      except
        Log('Could not read ' + Path + ': ' + GetExceptionMessage);
      end;
  end;
#endif
#if Has_compat
  Path := ExpandConstant('{app}\BF1942.sdb');
  if FileExists(Path) and not WizardIsComponentSelected('compat') then begin
    Log('The Compatibility Profile is unticked - removing it');
    if IsWin64 then Cmd := ExpandConstant('{sysnative}\sdbinst.exe') else Cmd := ExpandConstant('{sys}\sdbinst.exe');
    Exec(Cmd, '-q -u "' + Path + '"', '', SW_HIDE, ewWaitUntilTerminated, Code);
    DeleteFile(Path);
  end;
#endif
end;

{ ---------- DXVK ---------- }

{ dxvk.conf is only installed when the game folder has none, so a player's file keeps their settings. An option a newer
  dxvk.conf sets is added to an older one, at its end, when the file doesn't name that option at all - not even in a
  comment, which may be the player's own choice. Nothing else in the file changes. BF1942 Options does the same. }
procedure AddDxvkConfLines;
var
  Path, Text: String;
  Raw: AnsiString;
begin
  Path := ExpandConstant('{app}\dxvk.conf');
  if not FileExists(Path) or not LoadStringFromFile(Path, Raw) then Exit;
  if Pos('enabledescriptorheap', Lowercase(String(Raw))) > 0 then Exit;
  Text := '';
  if (Length(Raw) > 0) and (Raw[Length(Raw)] <> #10) then Text := #13#10;
  Text := Text + #13#10 +
    '# Descriptor heap (new binding model in DXVK 3.x).' + #13#10 +
    '# Added to this file by Setup. Your other settings in it are unchanged.' + #13#10 +
    '# DXVK 3.0 - 3.1.1 turned it on for AMD''s Windows driver, which caused crashes' + #13#10 +
    '# in games that worked on 2.7.1 (DXVK issue #5837). 3.2 turns it off on AMD''s' + #13#10 +
    '# Windows driver by default ("Auto"). Pinned to False here so a future default' + #13#10 +
    '# change can''t silently turn it back on. BF1942 isn''t CPU-bound, so the speedup' + #13#10 +
    '# it would bring doesn''t matter. DXVK 2.7.1 ignores this line.' + #13#10 +
    'dxvk.enableDescriptorHeap = False' + #13#10;
  { A read-only file (from a copied or restored folder) is made writable first, as BF1942 Options does }
  SetFileAttributes(Path, GetFileAttributes(Path) and not FILE_ATTRIBUTE_READONLY);
  if SaveStringToFile(Path, AnsiString(Text), True) then
    Log('Added dxvk.enableDescriptorHeap = False to dxvk.conf')
  else
    Log('Could not add dxvk.enableDescriptorHeap to dxvk.conf');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then begin
    FolderIsGameFolder;
    PlayerProfileIsNew;
    RemoveUnselectedExtras;
  end;
  if CurStep = ssPostInstall then begin
    ForceDirectories(ExpandConstant('{app}\Options'));
    SaveStringToFile(ExpandConstant('{app}\Options\WholeFolder.txt'), WholeFolderValue(''), False);
    ApplyPlayerName;
    { Also mends a profile an earlier Setup made incomplete, when no player name is set this time }
    CompleteProfile(SettingsDir(ExpandConstant('{app}')), ActiveProfile(ExpandConstant('{app}')));
    if not WizardIsComponentSelected('hrtf') then
      TurnOffSoundHardwareInDir(RemoveBackslash(SettingsDir(ExpandConstant('{app}'))));
    ConfigureDisplayMode;
    { Also when Borderless1942.exe is already there (turned on in BF1942 Options, or by an earlier install):
      installing over it puts the game's own VideoDefault.con back, which would make the game fullscreen again }
#if Has_borderless1942
    if WizardIsComponentSelected('borderless') or FileExists(ExpandConstant('{app}\Borderless1942.exe')) then
#else
    if FileExists(ExpandConstant('{app}\Borderless1942.exe')) then
#endif
      ConfigureBorderless
    else
      ConfigureFullscreen;
    AddDxvkConfLines;
    WriteRendererChoice;
  end;
end;

{ ---------- Uninstall ---------- }

procedure InitializeUninstallProgressForm;
begin
  UninstallProgressForm.Caption := '{#InstallerTitle}';
end;

var
  UninstWholeFolder, KeepScreenshots, KeepReplays, KeepSettings, KeepMods: Boolean;
  UninstKind: Integer;
  PlayerMods, NotMoved: TStringList;

{ Screenshots (ScreenShots: the game's ScreenShot<n> and BF42++'s <yyyy-mm-dd_hh-mm-ss-mmm> names), BF42++ replays
  (replays\replay_<time>.ndjson), the game's settings and profiles (Mods\bf1942\Settings) and the mods the player
  added (folders in Mods other than bf1942, XPack1 and XPack2) are the player's own, so the uninstaller asks whether
  to keep each. All are kept unless the player unticks them; a silent uninstall keeps them }
function ShotsFolder: String;
begin
  Result := ExpandConstant('{app}\ScreenShots');
end;

function ReplaysFolder: String;
begin
  Result := ExpandConstant('{app}\replays');
end;

function SettingsFolder: String;
begin
  Result := ExpandConstant('{app}\Mods\bf1942\Settings');
end;

{ Where kept folders wait while the uninstaller deletes the game: next to the game folder, as a copy first
  installed by an older Setup still has "delete the whole folder" in its uninstall log }
function KeptFolder: String;
begin
  Result := RemoveBackslashUnlessRoot(ExpandConstant('{app}')) + ' (kept by uninstall)';
end;

function FolderHasFiles(const Dir: String; const Recurse: Boolean): Boolean;
var
  FindRec: TFindRec;
begin
  Result := False;
  if FindFirst(AddBackslash(Dir) + '*', FindRec) then
    try
      repeat
        if (FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) = 0 then
          Result := True
        else if Recurse and (FindRec.Name <> '.') and (FindRec.Name <> '..') then
          Result := FolderHasFiles(AddBackslash(Dir) + FindRec.Name, True);
      until Result or not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
end;

{ The mods the player added: folders in Mods that hold files and aren't the game's own }
procedure FindPlayerMods;
var
  FindRec: TFindRec;
  Mods: String;
begin
  PlayerMods := TStringList.Create;
  Mods := ExpandConstant('{app}\Mods');
  if FindFirst(AddBackslash(Mods) + '*', FindRec) then
    try
      repeat
        if ((FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and (FindRec.Name <> '.') and
           (FindRec.Name <> '..') and not IsGameMod(FindRec.Name) and
           FolderHasFiles(AddBackslash(Mods) + FindRec.Name, True) then
          PlayerMods.Add(FindRec.Name);
      until not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
  if PlayerMods.Count > 0 then Log('Mods the player added: ' + PlayerMods.CommaText);
end;

{ "DesertCombat, Forgotten Hope and Pirates", or "A, B, C, D, E, F and 3 more" past six }
function PlayerModNames: String;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to PlayerMods.Count - 1 do
    if I < 6 then begin
      if I > 0 then begin
        if (I = PlayerMods.Count - 1) then Result := Result + ' and ' else Result := Result + ', ';
      end;
      Result := Result + PlayerMods[I];
    end;
  if PlayerMods.Count > 6 then Result := Result + Format(' and %d more', [PlayerMods.Count - 6]);
end;

function AddKeepBox(Form: TSetupForm; const Top: Integer; const Caption, NoneCaption: String;
  const Has: Boolean): TNewCheckBox;
begin
  Result := TNewCheckBox.Create(Form);
  Result.Parent := Form;
  Result.Left := ScaleX(12);
  Result.Top := Top;
  Result.Width := Form.ClientWidth - ScaleX(24);
  Result.Height := ScaleY(20);
  Result.Checked := True;
  Result.Enabled := Has;
  if Has then Result.Caption := Caption else Result.Caption := NoneCaption;
end;

procedure AskKeepPlayerFiles;
var
  Form: TSetupForm;
  Info: TNewStaticText;
  ShotsBox, ReplaysBox, SettingsBox, ModsBox: TNewCheckBox;
  ModNames: TNewStaticText;
  OKButton: TNewButton;
  HasShots, HasReplays, HasSettings, HasMods: Boolean;
begin
  KeepScreenshots := True;
  KeepReplays := True;
  KeepSettings := True;
  KeepMods := True;
  FindPlayerMods;
  HasShots := FolderHasFiles(ShotsFolder, False);
  HasReplays := FolderHasFiles(ReplaysFolder, False);
  HasSettings := FolderHasFiles(SettingsFolder, True);
  HasMods := PlayerMods.Count > 0;
  if UninstallSilent or not (HasShots or HasReplays or HasSettings or HasMods) then Exit;
  { CreateCustomForm scales the size itself: ScaleX/ScaleY here would scale it twice. KeepSizeX stops
    WizardSizePercent from widening it past the text }
  Form := CreateCustomForm(400, 220, True, True);
  try
    Form.Caption := '{#InstallerTitle}';
    Info := TNewStaticText.Create(Form);
    Info.Parent := Form;
    Info.Left := ScaleX(12);
    Info.Top := ScaleY(12);
    Info.Width := Form.ClientWidth - ScaleX(24);
    Info.AutoSize := False;
    Info.WordWrap := True;
    Info.Height := ScaleY(32);
    Info.Caption := 'Your screenshots, replays, game settings and mods are in the game folder. Untick what you ' +
      'want deleted with the game.';

    ShotsBox := AddKeepBox(Form, Info.Top + Info.Height + ScaleY(8),
      '&Keep my screenshots (ScreenShots folder)', 'Keep my screenshots - there are none', HasShots);
    ReplaysBox := AddKeepBox(Form, ShotsBox.Top + ShotsBox.Height + ScaleY(6),
      'Keep my &replays (replays folder)', 'Keep my replays - there are none', HasReplays);
    SettingsBox := AddKeepBox(Form, ReplaysBox.Top + ReplaysBox.Height + ScaleY(6),
      'Keep my &settings and profiles (Mods\bf1942\Settings folder)', 'Keep my settings - there are none',
      HasSettings);
    ModsBox := AddKeepBox(Form, SettingsBox.Top + SettingsBox.Height + ScaleY(6),
      'Keep my &mods (folders in Mods other than the game''s own):', 'Keep my mods - there are none', HasMods);
    { The names go in a label of their own: it wraps, and an & in a folder name stays an & }
    ModNames := TNewStaticText.Create(Form);
    ModNames.Parent := Form;
    ModNames.Left := ScaleX(30);
    ModNames.Top := ModsBox.Top + ModsBox.Height + ScaleY(2);
    ModNames.Width := Form.ClientWidth - ScaleX(42);
    ModNames.ShowAccelChar := False;
    ModNames.WordWrap := True;
    ModNames.AutoSize := True;
    ModNames.Caption := PlayerModNames;
    Form.ClientHeight := ModNames.Top + ModNames.Height + ScaleY(12 + 23 + 12);

    OKButton := TNewButton.Create(Form);
    OKButton.Parent := Form;
    OKButton.Caption := 'OK';
    OKButton.Width := Form.CalculateButtonWidth([OKButton.Caption]);
    OKButton.Height := ScaleY(23);
    OKButton.Left := Form.ClientWidth - OKButton.Width - ScaleX(12);
    OKButton.Top := Form.ClientHeight - OKButton.Height - ScaleY(12);
    OKButton.ModalResult := mrOk;
    OKButton.Default := True;
    OKButton.Cancel := True;
    Form.ActiveControl := OKButton;

    Form.ShowModal;
    KeepScreenshots := ShotsBox.Checked or not HasShots;
    KeepReplays := ReplaysBox.Checked or not HasReplays;
    KeepSettings := SettingsBox.Checked or not HasSettings;
    KeepMods := ModsBox.Checked or not HasMods;
  finally
    Form.Free;
  end;
end;

{ A kept folder is moved out of the game folder before the uninstaller deletes anything and put back afterwards. It
  is renamed, never copied: mods are large, and a copy that fails half way would lose what the delete then removes.
  When the rename fails (the game or another program has a file in it open), the player can close it and retry;
  otherwise the folder stays where it is (NotMoved) and the clean-up leaves it alone. If it can't be put back, it
  stays in KeptFolder rather than being lost }
procedure SetAside(const Rel: String; const Keep: Boolean);
var
  Src, Dest: String;
begin
  Src := AddBackslash(ExpandConstant('{app}')) + Rel;
  if not (Keep and DirExists(Src)) then Exit;
  Dest := AddBackslash(KeptFolder) + Rel;
  ForceDirectories(ExtractFileDir(Dest));
  while not (not DirExists(Dest) and RenameFile(Src, Dest)) do begin
    Log('Could not move ' + Src + ' to ' + Dest);
    if UninstallSilent or DirExists(Dest) or (MsgBox('Your ' + Rel + ' folder can''t be set aside while it is ' +
         'in use. Close Battlefield 1942, DataField42 and anything else that uses it, then click Retry.' + #13#10#13#10 +
         'Click Cancel to leave it where it is: the uninstaller then doesn''t delete it.',
         mbError, MB_RETRYCANCEL) <> IDRETRY) then begin
      Log('Leaving ' + Src + ' in place');
      NotMoved.Add(Src);
      Exit;
    end;
  end;
  Log('Set aside: ' + Src + ' -> ' + Dest);
end;

{ Deletes Path, except folders in NotMoved and what is in them }
procedure DelTreeExcept(const Path: String; const IsDir: Boolean);
var
  FindRec: TFindRec;
  I: Integer;
  Holds: Boolean;
begin
  if not IsDir then begin
    DelTree(Path, False, True, False);
    Exit;
  end;
  Holds := False;
  for I := 0 to NotMoved.Count - 1 do begin
    if PathSame(NotMoved[I], Path) then Exit;
    if PathStartsWith(NotMoved[I], AddBackslash(Path), True) then Holds := True;
  end;
  if not Holds then begin
    DelTree(Path, True, True, True);
    Exit;
  end;
  if FindFirst(AddBackslash(Path) + '*', FindRec) then
    try
      repeat
        if (FindRec.Name <> '.') and (FindRec.Name <> '..') then
          DelTreeExcept(AddBackslash(Path) + FindRec.Name, (FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0);
      until not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
  RemoveDir(Path);
end;

procedure SetKeptFilesAside;
var
  I: Integer;
begin
  NotMoved := TStringList.Create;
  SetAside('ScreenShots', KeepScreenshots);
  SetAside('replays', KeepReplays);
  SetAside('Mods\bf1942\Settings', KeepSettings);
  for I := 0 to PlayerMods.Count - 1 do
    SetAside('Mods\' + PlayerMods[I], KeepMods);
end;

procedure PutBack(const Rel: String);
var
  Src, Dest: String;
begin
  Src := AddBackslash(KeptFolder) + Rel;
  if not DirExists(Src) then Exit;
  Dest := AddBackslash(ExpandConstant('{app}')) + Rel;
  ForceDirectories(ExtractFileDir(Dest));
  if not DirExists(Dest) and RenameFile(Src, Dest) then
    Log('Kept: ' + Dest)
  else
    Log('Could not put ' + Dest + ' back - it is in ' + Src);
end;

procedure PutKeptFilesBack;
var
  I: Integer;
begin
  if not DirExists(KeptFolder) then Exit;
  PutBack('ScreenShots');
  PutBack('replays');
  PutBack('Mods\bf1942\Settings');
  for I := 0 to PlayerMods.Count - 1 do
    PutBack('Mods\' + PlayerMods[I]);
  RemoveDir(AddBackslash(KeptFolder) + 'Mods\bf1942');
  RemoveDir(AddBackslash(KeptFolder) + 'Mods');
  RemoveDir(KeptFolder);
end;

{ After the uninstaller removed its own entries: a folder named for the game is emptied completely; in a general
  folder, the game's own screenshot and replay names and the player's mods go when the player didn't keep them.
  Then the kept folders go back, and the game folder goes when nothing is left in it }
procedure CleanGameFolder;
var
  Dir, Path: String;
  FindRec: TFindRec;
  I: Integer;
begin
  Dir := ExpandConstant('{app}');
  Log(Format('Cleaning %s (whole folder: %d, keep screenshots: %d, keep replays: %d, keep settings: %d, ' +
    'keep mods: %d)', [Dir, Ord(UninstWholeFolder), Ord(KeepScreenshots), Ord(KeepReplays), Ord(KeepSettings),
    Ord(KeepMods)]));
  if DirExists(Dir) then begin
    if UninstWholeFolder then begin
      if FindFirst(AddBackslash(Dir) + '*', FindRec) then
        try
          repeat
            if (FindRec.Name <> '.') and (FindRec.Name <> '..') then begin
              Path := AddBackslash(Dir) + FindRec.Name;
              { DelTree also deletes read-only files }
              DelTreeExcept(Path, (FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0);
            end;
          until not FindNext(FindRec);
        finally
          FindClose(FindRec);
        end;
    end else begin
      if not KeepScreenshots then begin
        DelTree(AddBackslash(ShotsFolder) + '????-??-??_??-??-??-???.*', False, True, False);
        DelTree(AddBackslash(ShotsFolder) + 'ScreenShot*.*', False, True, False);
        RemoveDir(ShotsFolder);
      end;
      if not KeepReplays then begin
        DelTree(AddBackslash(ReplaysFolder) + 'replay_*.ndjson', False, True, False);
        RemoveDir(ReplaysFolder);
      end;
      if not KeepMods then
        for I := 0 to PlayerMods.Count - 1 do
          DelTree(ExpandConstant('{app}\Mods\') + PlayerMods[I], True, True, True);
      { A general folder: the game's own mods go, and empty folders (the player's mods were set aside or deleted
        above) }
      if UninstKind = 2 then
        if FindFirst(ExpandConstant('{app}\Mods\*'), FindRec) then
          try
            repeat
              if ((FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and (FindRec.Name <> '.') and
                 (FindRec.Name <> '..') and (IsGameMod(FindRec.Name) or
                 not FolderHasFiles(ExpandConstant('{app}\Mods\') + FindRec.Name, True)) then
                DelTreeExcept(ExpandConstant('{app}\Mods\') + FindRec.Name, True);
            until not FindNext(FindRec);
          finally
            FindClose(FindRec);
          end;
      RemoveDir(ExpandConstant('{app}\Mods'));
    end;
  end;
  PutKeptFilesBack;
  RemoveDir(Dir);
end;

{ "Punkbuster for Battlefield 1942": its Uninstal.exe lives in the game folder (deleted with it),
  so remove its Apps & features entry and Start menu folder directly }
procedure RemovePunkBusterGameEntry;
var
  Uninst: String;
begin
  if RegQueryStringValue(HKLM32, UninstallKey + '\' + PBGameKey, 'UninstallString', Uninst) and
     PathStartsWith(RemoveQuotes(Uninst), AddBackslash(ExpandConstant('{app}')), True) then begin
    Log('Removing ' + PBGameKey);
    RegDeleteKeyIncludingSubkeys(HKLM32, UninstallKey + '\' + PBGameKey);
    DelTree(ExpandConstant('{commonprograms}\' + PBGameKey), True, True, True);
  end;
end;

{ ---- Is another PunkBuster game installed? (a game folder other than this one with pb\pbcl.dll) ---- }

function IsOtherPBGameDir(Dir: String): Boolean;
begin
  Dir := RemoveBackslashUnlessRoot(PathNormalizeSlashes(RemoveQuotes(Trim(Dir))));
  Result := (Dir <> '') and not PathSame(Dir, ExpandConstant('{app}')) and
            FileExists(PathCombine(Dir, 'pb\pbcl.dll'));
  if Result then Log('Other PunkBuster game found: ' + Dir);
end;

{ Checks every direct subfolder of Parent (e.g. C:\EA Games\*, steamapps\common\*) }
function PBGameInSubfolders(const Parent: String): Boolean;
var
  FindRec: TFindRec;
begin
  Result := False;
  if (Parent = '') or not DirExists(Parent) then Exit;
  if FindFirst(AddBackslash(Parent) + '*', FindRec) then
    try
      repeat
        if ((FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0) and
           (FindRec.Name <> '.') and (FindRec.Name <> '..') then
          Result := IsOtherPBGameDir(AddBackslash(Parent) + FindRec.Name);
      until Result or not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
end;

{ Folder of the exe in an UninstallString such as "C:\Game\uninst.exe" /x or C:\Game\Uninstal.exe -y }
function UninstallExeDir(Cmd: String): String;
var
  P: Integer;
begin
  Cmd := Trim(Cmd);
  if Copy(Cmd, 1, 1) = '"' then begin
    Delete(Cmd, 1, 1);
    P := Pos('"', Cmd);
    if P > 0 then Cmd := Copy(Cmd, 1, P - 1);
  end else begin
    P := Pos('.exe', Lowercase(Cmd));
    if P > 0 then Cmd := Copy(Cmd, 1, P + 3);
  end;
  Result := ExtractFileDir(Cmd);
end;

function PBGameInUninstallEntries: Boolean;
var
  Roots: array of Integer;
  Names: TArrayOfString;
  R, I: Integer;
  Key, Value: String;
begin
  Result := False;
  if IsWin64 then Roots := [HKLM64, HKLM32, HKCU] else Roots := [HKLM32, HKCU];
  for R := 0 to GetArrayLength(Roots) - 1 do
    if RegGetSubkeyNames(Roots[R], UninstallKey, Names) then
      for I := 0 to GetArrayLength(Names) - 1 do begin
        Key := UninstallKey + '\' + Names[I];
        { Another game's "Punkbuster for <game>" entry (ours was already removed) }
        if (CompareText(Names[I], PBServicesKey) <> 0) and
           RegQueryStringValue(Roots[R], Key, 'DisplayName', Value) and
           (Pos('punkbuster', Lowercase(Value)) > 0) then begin
          Log('Other PunkBuster entry found: ' + Value);
          Result := True;
        end;
        if not Result and RegQueryStringValue(Roots[R], Key, 'InstallLocation', Value) then
          Result := IsOtherPBGameDir(Value);
        if not Result and RegQueryStringValue(Roots[R], Key, 'UninstallString', Value) then
          Result := IsOtherPBGameDir(UninstallExeDir(Value));
        if Result then Exit;
      end;
end;

{ EA games register their folder as GAMEDIR / Install Dir under SOFTWARE\Electronic Arts[\EA GAMES] }
function PBGameInEAKeys(const Parent: String): Boolean;
var
  Names: TArrayOfString;
  I: Integer;
  Value: String;
begin
  Result := False;
  if RegGetSubkeyNames(HKLM32, Parent, Names) then
    for I := 0 to GetArrayLength(Names) - 1 do begin
      if RegQueryStringValue(HKLM32, Parent + '\' + Names[I], 'GAMEDIR', Value) then
        Result := IsOtherPBGameDir(Value);
      if not Result and RegQueryStringValue(HKLM32, Parent + '\' + Names[I], 'Install Dir', Value) then
        Result := IsOtherPBGameDir(Value);
      if Result then Exit;
    end;
end;

{ Every Steam library's steamapps\common folder (from libraryfolders.vdf) }
function PBGameInSteam: Boolean;
var
  SteamDir, LibPath: String;
  Vdf: AnsiString;
  S: String;
  P: Integer;
begin
  Result := False;
  if not RegQueryStringValue(HKCU, 'Software\Valve\Steam', 'SteamPath', SteamDir) then
    SteamDir := ExpandConstant('{commonpf32}\Steam');
  SteamDir := PathNormalizeSlashes(SteamDir);
  Result := PBGameInSubfolders(SteamDir + '\steamapps\common');
  if Result or not LoadStringFromFile(SteamDir + '\steamapps\libraryfolders.vdf', Vdf) then Exit;
  S := String(Vdf);
  P := Pos('"path"', S);
  while not Result and (P > 0) do begin
    S := Copy(S, P + 6, MaxInt);
    P := Pos('"', S);                         { opening quote of the value }
    if P = 0 then Break;
    S := Copy(S, P + 1, MaxInt);
    P := Pos('"', S);                         { closing quote }
    if P = 0 then Break;
    LibPath := Copy(S, 1, P - 1);
    LibPath := PathNormalizeSlashes(LibPath);   { libraryfolders.vdf escapes each backslash as \\ }
    Result := PBGameInSubfolders(LibPath + '\steamapps\common');
    P := Pos('"path"', S);
  end;
end;

function OtherPunkBusterGameFound: Boolean;
begin
  Result := PBGameInUninstallEntries or
            PBGameInEAKeys('SOFTWARE\Electronic Arts\EA GAMES') or
            PBGameInEAKeys('SOFTWARE\Electronic Arts') or
            PBGameInSubfolders(ExtractFileDir(ExpandConstant('{app}'))) or
            (not UninstWholeFolder and PBGameInSubfolders(ExpandConstant('{app}'))) or
            PBGameInSubfolders(ExpandConstant('{sd}\EA Games')) or
            PBGameInSubfolders(ExpandConstant('{commonpf32}\EA Games')) or
            PBGameInSubfolders(ExpandConstant('{commonpf32}\Electronic Arts')) or
            (IsWin64 and PBGameInSubfolders(ExpandConstant('{commonpf64}\EA Games'))) or
            PBGameInSteam;
end;

{ "PunkBuster Services" (PnkBstrA/PnkBstrB) - stop and delete the services, their files and entry }
procedure RemovePunkBusterServices;
var
  Sc: String;
  Code, Tries: Integer;
  Files: TArrayOfString;
  I: Integer;
  Remaining: Boolean;
begin
  Log('Removing PunkBuster Services');
  Sc := ExpandConstant('{sys}\sc.exe');
  Exec(Sc, 'stop PnkBstrA', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(Sc, 'stop PnkBstrB', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(Sc, 'delete PnkBstrA', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Exec(Sc, 'delete PnkBstrB', '', SW_HIDE, ewWaitUntilTerminated, Code);
  Files := [ExpandConstant('{syswow64}\PnkBstrA.exe'), ExpandConstant('{syswow64}\PnkBstrB.exe'),
            ExpandConstant('{syswow64}\PnkBstrK.sys'), ExpandConstant('{syswow64}\pbsvc.exe')];
  { The services take a moment to stop and release their exe files }
  Tries := 0;
  repeat
    Remaining := False;
    for I := 0 to GetArrayLength(Files) - 1 do
      if FileExists(Files[I]) and not DeleteFile(Files[I]) then
        Remaining := True;
    if Remaining then Sleep(500);
    Tries := Tries + 1;
  until (not Remaining) or (Tries >= 20);
  RegDeleteKeyIncludingSubkeys(HKLM32, UninstallKey + '\' + PBServicesKey);
  { pbsvc.exe adds inbound firewall rules (TCP and UDP) for SysWOW64\PnkBstrA.exe and PnkBstrB.exe, which are
    outside the game folder, so the game folder's firewall clean-up doesn't reach them }
  if IsWin64 then Sc := ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe')
  else Sc := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  Exec(Sc, '-NoProfile -ExecutionPolicy Bypass -Command "Get-NetFirewallApplicationFilter | Where-Object { $_.Program -match ''\\PnkBstr[AB]\.exe$'' } | Get-NetFirewallRule | Remove-NetFirewallRule"',
    '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

{ Another Battlefield 1942 folder (with BF1942.exe) than this one is still installed: an uninstall entry or GAMEDIR
  points to it. Asked after this folder's own entries are gone. }
function IsOtherBF1942Dir(Dir: String): Boolean;
begin
  Dir := RemoveBackslashUnlessRoot(PathNormalizeSlashes(RemoveQuotes(Trim(Dir))));
  Result := (Dir <> '') and not PathSame(Dir, ExpandConstant('{app}')) and FileExists(PathCombine(Dir, 'BF1942.exe'));
  if Result then Log('Other Battlefield 1942 installation found: ' + Dir);
end;

function OtherBF1942Installed: Boolean;
var
  Roots: array of Integer;
  Names: TArrayOfString;
  R, I: Integer;
  Key, Value: String;
begin
  Result := False;
  if RegQueryStringValue(HKLM32, 'SOFTWARE\Electronic Arts\EA GAMES\Battlefield 1942', 'GAMEDIR', Value) and IsOtherBF1942Dir(Value) then begin
    Result := True;
    Exit;
  end;
  if RegQueryStringValue(HKLM32, 'SOFTWARE\EA GAMES\Battlefield 1942', 'GAMEDIR', Value) and IsOtherBF1942Dir(Value) then begin
    Result := True;
    Exit;
  end;
  if IsWin64 then Roots := [HKLM64, HKLM32, HKCU] else Roots := [HKLM32, HKCU];
  for R := 0 to GetArrayLength(Roots) - 1 do
    if RegGetSubkeyNames(Roots[R], UninstallKey, Names) then
      for I := 0 to GetArrayLength(Names) - 1 do begin
        Key := UninstallKey + '\' + Names[I];
        if RegQueryStringValue(Roots[R], Key, 'InstallLocation', Value) then
          Result := IsOtherBF1942Dir(Value);
        if not Result and RegQueryStringValue(Roots[R], Key, 'UninstallString', Value) then
          Result := IsOtherBF1942Dir(UninstallExeDir(Value));
        if Result then Exit;
      end;
end;

{ DXVK 3.x keeps its shader cache in %LOCALAPPDATA%\dxvk: <hash>.dxvk.bin and <hash>.dxvk.lut, where <hash> is a 64-bit
  FNV-1a hash of the end of the game's exe path. DXVK 3.2 means to include the exe's folder, but its code
  (getDefaultFilePaths in src\dxvk\dxvk_shader_cache.cpp) hashes only "\BF1942.exe", so every Battlefield 1942 folder
  of this Windows user shares the one cache; another one simply builds it again. The hashes below are for the ways a
  launcher may spell the exe: \BF1942.exe, \bf1942.exe and \BF1942.EXE. Check them when DXVK is updated. Only the
  profile of the user running the uninstaller is cleaned, and nothing while another Battlefield 1942 folder is still
  installed (it uses the same cache). }
procedure RemoveDxvkShaderCache;
var
  Dir: String;
  Hashes: TArrayOfString;
  I: Integer;
begin
  Dir := ExpandConstant('{localappdata}\dxvk\');
  if not DirExists(Dir) then Exit;
  { Another Battlefield 1942 folder of this PC uses the same cache: it stays }
  if OtherBF1942Installed then begin
    Log('DXVK shader cache kept: another Battlefield 1942 installation uses it too');
    Exit;
  end;
  SetArrayLength(Hashes, 3);
  Hashes[0] := '7f58e69b35405789';
  Hashes[1] := '0147b2be32a36309';
  Hashes[2] := '9268269bd0719029';
  for I := 0 to GetArrayLength(Hashes) - 1 do begin
    if DeleteFile(Dir + Hashes[I] + '.dxvk.bin') then Log('Removed the DXVK shader cache ' + Dir + Hashes[I] + '.dxvk.bin');
    if DeleteFile(Dir + Hashes[I] + '.dxvk.lut') then Log('Removed the DXVK shader cache ' + Dir + Hashes[I] + '.dxvk.lut');
  end;
  { Only when nothing else is in it: other games running DXVK keep their caches there too }
  RemoveDir(Dir);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Flag, Cmd, KeyName: String;
  RawKind: AnsiString;
  Code, Tries: Integer;
begin
  { The CD key stays: every copy of the game on this PC shares it, and servers know the player by it. Copies
    installed by an older Setup still have it in their uninstall log, so it is written back if that removed it }
  if CurUninstallStep = usPostUninstall then begin
    if (KeptSerial <> '') and not RegValueExists(HKLM32, ErgcKey, '') then begin
      Log('Restoring the CD key');
      RegWriteStringValue(HKLM32, ErgcKey, '', KeptSerial);
    end;
    CleanGameFolder;
    RemoveDxvkShaderCache;
    Exit;
  end;
  if CurUninstallStep <> usUninstall then Exit;
  { This copy's own decision (FolderKind), written into its folder: the state key is shared by every copy }
  if LoadStringFromFile(ExpandConstant('{app}\Options\WholeFolder.txt'), RawKind) then
    UninstKind := StrToIntDef(Trim(String(RawKind)), 0)
  else
    UninstKind := 0;
  UninstWholeFolder := UninstKind = 1;
  AskKeepPlayerFiles;
  { DataField42 may be reading the mods: close it before they are moved aside }
  if DataField42Here then CloseDataField42;
  SetKeptFilesAside;
  if not RegQueryStringValue(HKLM32, ErgcKey, '', KeptSerial) then KeptSerial := '';
  { The Compatibility Profile is registered while BF1942.sdb is in the game folder - by Setup or by BF1942 Options,
    so this checks the file rather than the component. Unregister it before the folder is deleted }
  if FileExists(ExpandConstant('{app}\BF1942.sdb')) then begin
    if IsWin64 then Cmd := ExpandConstant('{sysnative}\sdbinst.exe') else Cmd := ExpandConstant('{sys}\sdbinst.exe');
    Log('Removing the compatibility profile');
    Exec(Cmd, '-q -u "' + ExpandConstant('{app}\BF1942.sdb') + '"', '', SW_HIDE, ewWaitUntilTerminated, Code);
  end;
  { DataField42 has its own uninstaller. It runs when DataField42 is installed in this game folder - also when the
    player installed it there, as the folder is deleted anyway - so its entry in Apps and its shortcuts go too.
    DataField42 installed for another game folder stays. It is closed first, so its uninstaller can delete it }
  if DataField42Here and FindDataField42Uninstaller(Cmd) and FileExists(Cmd) then begin
    CloseDataField42;
    Log('Uninstalling DataField42: ' + Cmd);
    Exec(Cmd, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, Code);
    { Inno Setup uninstallers relaunch themselves from %TEMP%; wait until it is really gone }
    Tries := 0;
    while FindDataField42Uninstaller(Cmd) and (Tries < 120) do begin
      Sleep(500);
      Tries := Tries + 1;
    end;
  end;
  { Battlefield Rich Presence is an MSI - remove it by its ProductCode (the uninstall key name) }
  if RegQueryStringValue(HKLM32, StateKey, 'RichPresence', Flag) and (Flag = '1') and
     FindUninstallEntry('battlefield rich presence', KeyName, Cmd) and (Copy(KeyName, 1, 1) = '{') then begin
    Log('Uninstalling Battlefield Rich Presence: ' + KeyName);
    Exec(ExpandConstant('{sys}\msiexec.exe'), '/x ' + KeyName + ' /qn /norestart', '', SW_HIDE, ewWaitUntilTerminated, Code);
  end;
  { PunkBuster (Punkbuster42): always drop BF1942's own entry; the shared services only if no other game uses them }
  if RegQueryStringValue(HKLM32, StateKey, 'PunkBuster', Flag) and (Flag = '1') then begin
    RemovePunkBusterGameEntry;
    if OtherPunkBusterGameFound then
      Log('Keeping PunkBuster Services - another PunkBuster game is installed')
    else
      RemovePunkBusterServices;
  end;
end;
