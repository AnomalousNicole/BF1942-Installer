# Technical overview

How the build works and what the generated installer does. For setup and configuration, see the [README](../README.md).

---

## 1. Build pipeline (`build.ps1`)

```mermaid
flowchart LR
    A[config.json] --> G
    B[components.json] --> D[Download + SHA-256<br/>build\cache]
    D --> S[Stage<br/>build\deps\&lt;id&gt;]
    C[components\&lt;id&gt;\] --> S
    E[extras\] --> G
    V[VulkanCheck latest release<br/>github.com/AnomalousNicole/VulkanCheck] --> VC[build\VulkanCheck.exe]
    M[docs\manual\*.html] --> P[Edge --print-to-pdf<br/>build\manual]
    AP[installer\BF1942Options<br/>submodule] --> OP[dotnet publish<br/>build\options]
    S --> G[build\generated.iss]
    G --> I[ISCC<br/>installer\BF1942-Installer.iss]
    VC --> I
    P --> I
    OP --> I
    I --> O[output\&lt;name&gt;.exe]
```

1. **Config.** `config.json` is created from `config.example.json` on the first build. An empty or invalid `appId` is replaced with a new GUID, which is saved back to the file.
2. **Inno Setup.** Builds use the latest Inno Setup 7.x. Unless `-NoInnoUpdate` is passed, the script runs `winget install` (if Inno Setup 7 is missing) or `winget upgrade` for `JRSoftware.InnoSetup.7`. winget lists each major version as a separate package, so this never moves to a new major version by itself. "No update available" is not an error, and a failed update only prints a warning (the winget output goes to `build\build.log`). The script then finds ISCC through the `Inno Setup 7` uninstall key (HKCU or HKLM), in the default install folders, or on `PATH` (only if its banner says Inno Setup 7). The `.iss` itself refuses to compile on versions older than 7.0. Moving to a new major version means changing `$InnoMajor`, `$InnoWingetId` and `$MinInno` in `build.ps1` and the version check at the top of the `.iss`.
3. **Components.** Each entry in `components.json` is downloaded to `build\cache`. Pinned files are checked against their SHA-256. Unpinned files must carry a valid Authenticode signature from the named signer (`signedBy`, matched against the certificate's CN or O); for the always-latest VC++ redistributable from `aka.ms` that is the only check. A download with a `resolve` block is resolved before it is fetched: for `dotnet8`, `build.ps1` reads `https://builds.dotnet.microsoft.com/dotnet/release-metadata/8.0/releases.json`, takes the `latest-release` entry's `windowsdesktop` `win-x64` installer and uses its url, file name and SHA-512, so every build ships the current 8.0.x patch (the channel is fixed, so it cannot jump to another major version). The resolved version also becomes `Ver_dotnet8` in `generated.iss`, which the installer uses for its repair check. If the feed is unreachable, the pinned `url`/`sha256` are used instead, and the build warns when the channel is near or past its end-of-support date. For `bf42pp`, the `dsound.dll` download's `resolve` block names a GitHub repository (`"githubLatest": "Casqade/bf42plusplus"`) and a release file (`"asset"`): `build.ps1` reads `https://api.github.com/repos/Casqade/bf42plusplus/releases/latest` once, takes that file's download url and the SHA-256 GitHub lists for it (`digest`), and the release's tag becomes `version` (`Ver_bf42pp`). Every release reuses the same file name, so the cached copy is named `bf42pp-<tag>-dsound.dll`, and `saveAs` gives `dsound.dll` its own name back in `build\deps`. Its `"stored"` folder (`stored/bf42pp`) keeps the newest `dsound.dll` a build got, with a `version.txt` (tag, repository URL, SHA-256): `Save-StoredFile` replaces it when the release is another one and warns so it gets committed. When the latest release can't be used (GitHub unreachable, no such file or no digest in it, a failed or mismatched download), `Get-StoredFile` ships the stored copy instead and warns; a stored copy that is missing or doesn't match its `version.txt` stops the build. `bf42++BlackScreen.exe`, in the releases' `bf42++.zip`, is only run when the game is started with that zip's `bf42++.exe`, so it isn't installed, and `[InstallDelete]` removes the copies of earlier installs. `dgvoodoo2` works the same way with `"githubLatest": "dege-diosg/dgVoodoo2"`, but its release file has the version in its name, so the `resolve` block gives `"assetPattern"` (`^dgVoodoo2_\d+(_\d+)*\.zip$`, which leaves out the `_dbg` and `_dev64` zips) instead of `"asset"`; exactly one file must match. The zip (`"cache": false`) is never written to disk, as some antivirus products flag files inside it: `Get-ArchiveEntries` takes its `extract` entry, `MS/x86/D3D8.dll`, out in memory, and that DLL is what goes to `build\deps\dgvoodoo2` and `stored/dgvoodoo2` (its `version.txt` has the DLL's SHA-256). `dxvk` works the same way with `"githubLatest": "doitsujin/dxvk"` and `"assetPattern": "^dxvk-\d+(\.\d+)*\.tar\.gz$"` (a `dxvk-native` tarball doesn't match): `Read-TarGzEntries` reads the tarball in memory (it is never cached or written to disk either) and takes `x32/d3d8.dll` and `x32/d3d9.dll` out of it, named relative to its `dxvk-<version>` folder; both go to `build\deps\dxvk` and `stored/dxvk`, whose `version.txt` has the tag, the repository and the SHA-256 of each DLL, one per line in the order of `extract`. `dxvk2` stays pinned to 2.7.1 (the build stops on any other version). VulkanCheck's DXVK 3.x checks follow DXVK 3.2's adapter checks, so the build warns when the latest DXVK is a newer minor or major release than `$DxvkCheckedWith` (3.2): compare that release's `src/dxvk/dxvk_device_info.cpp` with VulkanCheck, update VulkanCheck if needed, test the game, then raise `$DxvkCheckedWith`. Its tags sometimes have no `v` (`2.87.6`), so `Resolve-GitHubRelease` puts one in front. Every `githubLatest` file (each file taken out of an archive) must be a 32-bit Windows program (`Test-X86Program`), or the stored copy is used. A component with `checkLatest` (an `owner/repo`, currently Borderless1942) is still downloaded from its pinned url, but the build also reads `https://api.github.com/repos/<owner/repo>/releases/latest` and warns when that release is newer than `version`; an unreachable API is only noted. Each file is then staged into `build\deps\<id>`:

   | Type | Handling |
   |---|---|
   | `file` | Copied as-is |
   | `zip` | Selected entries extracted in memory (avoids antivirus locks on the archive) |
   | `tar.gz` | Pinned (`dxvk2`): selected entries extracted with the built-in `tar.exe`. `githubLatest` (`dxvk`): read in memory by `Read-TarGzEntries` |
   | `directx-sfx` | `directx_Jun2010_redist.exe /Q /T:<dir>` |

   Afterwards, `components\<id>\*` (the tracked configs and the LGPL libraries) is copied over the staged files. `master_server_patch` has no downloads: it is only `components\master_server_patch`, with its subfolders, staged into `build\deps\master_server_patch`. `.gitattributes` marks that folder `-text`, as BF1942 Options compares its files by SHA-256. Ids in `exclude` are skipped; excluding a required component, or a component another one `requires`, stops the build.
4. **Extras.** Each path listed under `extras` in `components.json` is looked up in `extras\`. A file that differs from the tested SHA-256 produces a warning but is still used.
5. **VulkanCheck.** `VulkanCheck.exe` is built and released in its own repository, [AnomalousNicole/VulkanCheck](https://github.com/AnomalousNicole/VulkanCheck) (.NET 11, Native AOT, 32-bit, needs no .NET installed). Every build downloads its latest release, checks it against the SHA-256 GitHub lists and stores it in `stored\vulkancheck` (with `version.txt`) as the copy to fall back on, like BF42++. Its version shows in the file's Properties in File Explorer; a newer standalone BF1942 Options replaces an older `VulkanCheck.exe` in a game folder by it, and the VulkanCheck release script refuses a version that isn't higher than the last release.
   **Component versions in the documents.** After VulkanCheck, `Get-Versions` collects the version of every bundled component that has one, by a short name: `bf42pp`, `dxvk`, `dxvk2`, `dgvoodoo2`, `borderless1942`, `datafield42`, `richpresence` and `dotnet` (the version this build resolved or pinned in `components.json`), `vulkancheck`, `dsoal` and `openalsoft` (the version resources of `components\hrtf\dsound_next.dll` and `dsoal-aldrv.dll`), `vcredist` (the version resource of the redistributable this build downloaded), `punkbuster` (`Punkbuster42.exe`'s, when it is in `extras\`), `hiresui` (from its name in `components.json`), `options` (`git describe --tags` of the BF1942 Options submodule) and `inno`. `Update-DocVersions` then brings every `<!--v:NAME-->VERSION<!--/v-->` in `README.md`, this file and `THIRD-PARTY-NOTICES.md` up to date and warns when it changed a file, so it gets committed; a component this build left out keeps the version written there. In the guides in `docs\manual`, `<span data-fill="NAME">` is filled the same way in the copy Edge prints (step 7).
6. **`build\generated.iss`.** This file holds the settings (`AppIdGuid`, `InstallerTitle`, `ServerAddress`, …) plus these defines for every component:
   - `Has_<id>` (0/1)
   - `Ver_<id>`
   - `Url_<id>`
   - `File_<id>`

   Text values are sanitised: quotes become typographic quotes so they are safe inside ISPP and Pascal strings.
7. **Troubleshooting guide and BF1942 Options.** Every page in `docs\manual` is printed to a PDF of the same name in `build\manual` with headless Microsoft Edge (a profile of its own in `build\edge-profile`), from a copy in `build\manual-html` in which `Expand-Fills` has replaced each `<span data-fill="NAME">` by that component's version and left out each `<tr data-needs="NAME">` row of a component the build left out. BF1942 Options is published from the `installer\BF1942Options` submodule ([BF1942-Installer-Options](https://github.com/AnomalousNicole/BF1942-Installer-Options)) with `dotnet publish` (.NET 11 SDK; `git submodule update --init` runs first if a clone left the folder empty) to `build\options`, with the game's `bf1942.ico` when there is one. `options.json` (`registryStateKey`, `generateSerial`, the server shortcut's name and address, `discordUrl`, and the separate programs the build includes) and `cover.bmp` (the largest `branding\WizardImage*.bmp`) are written next to it.
8. **Compile.** `ISCC installer\BF1942-Installer.iss`, with `/DQUICK` when `-Quick` is used (no game files). LZMA2 compresses the data in 256 MB blocks, one block thread per CPU thread as long as there is about 1.5 GB of free RAM for each (`LzmaThreads` in `generated.iss`). `-Smallest` instead compresses one stream with a 1 GB dictionary (`LzmaDict`), the largest a 32-bit Setup supports: about 5% smaller and 6-7 times slower. Measured with Inno Setup 7.1 on a 16-thread PC and 2,367 MB of game data plus extras: 4 threads took 231 s, 16 threads 136 s (identical output), and `-Smallest` 954 s (1,974 MB down to 1,871 MB). Dictionaries of 256 MB and 512 MB in a single stream saved only 7 MB and 62 MB.

   Before compiling, the script decides between a single `Setup.exe` (up to 4,200,000,000 bytes) and a split build (`/DSPAN`, `DiskSpanning=yes`, `.bin` slices of 2,100,000,000 bytes). It predicts the compressed size from `build\size-history.json` (this PC's earlier builds) or, before the first build, from the committed `size-seed.json`, whose ratios are measured on the MoonGamers build of this installer rather than on a build of the template and are therefore only an estimate. It compiles a second time only when a single file turns out not to fit. The progress bar follows the `Compressing:` lines of ISCC, whose paths Inno Setup 7 prints in extended-length form (`\\?\C:\...`); the script strips that prefix before looking up each file's size. The game folder's files that the `.iss` leaves out are left out of that size too: its own `Font.rfa`, the files the master server patch replaces, SafeDisc's `SECDRV.SYS` and `DrvMgt.dll`, and `Patch Data`. The script then prints the size and SHA-256 of the result. At the very end (after `-Package7z`, if given) it writes the build time and the name, size and SHA-256 of every output file (`Setup.exe`, any `.bin` slices and `.7z` volumes) to `output\<OutputBase>_YYYY-MM-DD_hh.mm.ss_AM.txt` (or `_PM`), named after the time the installer was written on a 12-hour clock, and deletes the hash files of earlier builds because the output they describe has been overwritten.
9. **Log and stats.** Everything the script prints, the winget output and the full ISCC output of each compile attempt go to `build\build.log` (replaced on every run). After a successful build, `build\size-history.json` records the input and output size, whether the build was split, and the seconds per step.

Everything that depends on an optional component is wrapped in `#if Has_<id>` in the `.iss`, so a missing or excluded component leaves no trace in the installer.

**Packaging (`-Package7z`).** After the compile, `build.ps1` packs `Setup.exe` and any `.bin` slices into `output\<OutputBase>.7z` with `7z a -t7z -mx=<level>`, storing them as they are by default (`-PackageLevel 0`). A level above 0 adds `-m0=lzma2 -mmt=on`; on a 1.87 GB release build `-mx=9` took 69 s against 1.6 s for store and saved 0.01%, because the payload is already LZMA2-compressed. `-PackageVolumeSize` adds `-v<size>`, so the output becomes `<OutputBase>.7z.001`, `.002`, ... and every volume is listed with its own SHA-256. Both options imply `-Package7z`. 7-Zip is looked up **before** the compile, so a long build cannot fail at the last step: an installed `7z.exe` (`PATH`, `HKLM`/`HKCU` `SOFTWARE\7-Zip` `Path`, `%ProgramFiles%\7-Zip`) is preferred, otherwise the standalone `7zr.exe` from the `tools` entry in `components.json` is downloaded into `build\tools` and checked against its pinned SHA-256. The loose output files are kept; the archive's size and SHA-256 are printed and logged.

**Antivirus.** Downloading files, writing and silently running executables, reading the registry and force-deleting temporary files are all normal for this build, but together they match heuristics for malicious PowerShell. Some products (for example Bitdefender, `Heur.BZC.PZQ.Boxter.*`) therefore quarantine `build.ps1`, most often right after it has been created or changed. When you change the script, avoid adding more of these patterns than you need, and keep downloads pinned by SHA-256. See [Antivirus and build.ps1](../README.md#antivirus-and-buildps1) in the README for what users should do.

---

## 2. Renderer detection (DXVK 3.x, DXVK 2.7.1 or dgVoodoo2)

`VulkanCheck.exe` is a 32-bit helper from its own repository, [AnomalousNicole/VulkanCheck](https://github.com/AnomalousNicole/VulkanCheck); the build downloads its latest release (or uses the copy stored in `stored\vulkancheck`). It is 32-bit on purpose, because BF1942 is 32-bit and DXVK uses the 32-bit Vulkan loader (`SysWOW64\vulkan-1.dll`). Setup runs it from `{tmp}`; the copy in `{app}\Options` is for BF1942 Options' **Check my graphics card**. It calls `vulkan-1.dll` directly (P/Invoke) and asks the driver the same questions DXVK does, separately for DXVK 3.2 and DXVK 2.7.1. Setup runs it as `VulkanCheck.exe --dxvk2`:

| Exit code | Meaning | Setup installs |
|---|---|---|
| `0` | At least one non-CPU device can run DXVK 3.x | DXVK <!--v:dxvk-->3.2.1<!--/v--> |
| `10` | None can run DXVK 3.x, but one can run DXVK 2.7.1 (only with `--dxvk2`; not `3`, which is what Windows gives a program that crashed in `abort()`) | DXVK 2.7.1 |
| `1` | Neither can, or there is no Vulkan | dgVoodoo2 |
| anything else | The check failed (`2`, `3` from a crashed process, no answer, or the helper can't be extracted or started, which is usually an antivirus blocking it) | Asks, with DXVK 2.7.1 as the default (silent installs take the default): it runs on nearly every card DXVK 3.2 does and on the RX 400/500 and Vega too. The message says Check my graphics card in BF1942 Options tells whether DXVK 3.2 runs |

Without `--dxvk2` a card that can only run DXVK 2.7.1 gives `1`, so an older BF1942 Options that runs a newer VulkanCheck never picks DXVK 3.x for it.

The build stops when the VulkanCheck it would ship is older than 1.4: an older one ignores `--dxvk2` and answers for DXVK 2.7.1, so its `0` would put DXVK 3.x on cards that can't run it.

Requirements, from `checkDeviceCompatibility()` and the feature list in `src/dxvk/dxvk_device_info.cpp` of each version:

| | DXVK 3.x (as of 3.2) | DXVK 2.7.1 |
|---|---|---|
| Device API version | 1.3 or higher (`DxvkVulkanApiVersion`; DXVK's "Vulkan 1.4" means the 1.4-era extensions below) | 1.3 or higher |
| Queue | One with graphics and compute | Same |
| Extensions (by name; a Vulkan 1.4 driver must still list them) | `VK_KHR_swapchain`, `VK_EXT_robustness2`, `VK_KHR_maintenance5`, `VK_KHR_maintenance6`, `VK_KHR_load_store_op_none`, `VK_EXT_depth_clip_enable` | `VK_KHR_swapchain`, `VK_EXT_robustness2`, `VK_KHR_maintenance5`, `VK_KHR_pipeline_library` |
| Feature bits | 46 core (Vulkan 1.0-1.3) and 5 extension features, among them `robustBufferAccess`, `robustBufferAccess2`, `nullDescriptor`, `maintenance5`, `maintenance6`, `depthClipEnable` | 36 core and 3 extension features (DXVK 3.x added 10 core features plus `depthClipEnable` and `maintenance6`) |
| Push constants | `maxPushConstantsSize` of at least 256 (only when the descriptor heap is off, which `dxvk.conf` forces) | At least 256 |

The VulkanCheck README lists every feature bit. When DXVK finds no usable adapter it only writes `Skipping: ...` lines and `No adapters found` to `BF1942_d3d9.log`, and the game shows a black screen, so a GPU that misses anything must get the other DXVK or dgVoodoo2.

From the Vulkan Hardware Database (Windows drivers, read on 30 November 2026):

| Gets | Graphics cards | Driver needed |
|---|---|---|
| DXVK 3.x | NVIDIA GTX 750 / GTX 900 (Maxwell) and newer | 551.61 or newer (Feb 2024) |
| DXVK 3.x | AMD Radeon RX 5000 (RDNA1) and newer, Radeon 610M/680M and newer | Vulkan driver 2.0.299 or newer (Feb 2024) |
| DXVK 3.x | Intel Iris Xe / UHD 700 series, Arc, Core Ultra graphics | 101.6557 or newer (2025) |
| DXVK 2.7.1 | AMD Radeon RX 400/500 (Polaris), RX Vega, Radeon VII, Vega graphics in older Ryzen chips | Vulkan driver 2.0.283 or newer (Dec 2023); their drivers never gained `maintenance6` |
| dgVoodoo2 | NVIDIA GTX 600/700 (Kepler), AMD HD 7000 / R7 / R9 200-300 / Fury (GCN 1-3) | Vulkan 1.2 only |
| dgVoodoo2 | Intel HD/UHD 500/600 and Iris Plus (Gen9-Gen11) | No `maintenance5` or `pipeline_library` |

A card on an older driver than listed gets the next row down until its driver is updated. The DXVK 3.0 release notes warn that AMD's Windows driver for RX 5000/6000 (RDNA1/2) "suffers from severe performance issues" with DXVK 3.x. These cards still get DXVK 3.x (they can run it, and they use the same legacy binding model as with 2.7.1); BF1942 Options can switch them to DXVK 2.7.1.

To override, pass `/RENDERER=dxvk` (DXVK <!--v:dxvk-->3.2.1<!--/v-->), `/RENDERER=dxvk2` (DXVK <!--v:dxvk2-->2.7.1<!--/v-->) or `/RENDERER=dgvoodoo`. Installing over a game folder that runs dgVoodoo2 (its `d3d8.dll` is identical to the library copy) keeps dgVoodoo2 without the check: it was picked in BF1942 Options or by an earlier Setup, and switching to DXVK could bring a black screen back. DXVK 2.7.1 whose `d3d8.dll` is identical to the library's `DXVK2` copy (`Dxvk2Installed`) is kept the same way when the player picked it: BF1942 Options' Apply writes the renderer it applied to `Options\RendererChoice.txt`, and so does Setup with `/RENDERER` (`WriteRendererChoice`); Setup's own choice deletes the file. Over DXVK 3.x, or a DXVK 2.7.1 that Setup chose itself (or one from before DXVK 3.x), the check runs again, so it becomes DXVK 3.x once the card and its driver can run it.

| Renderer | Files | Configuration |
|---|---|---|
| DXVK <!--v:dxvk-->3.2.1<!--/v--> | `d3d8.dll`, `d3d9.dll` (from the release's `x32\` folder), `dxvk.conf` | `dxvk.enableDescriptorHeap = False`: 3.0 to 3.1.1 turned the descriptor heap on for AMD's Windows driver, which crashed games (DXVK issue #5837); 3.2 turns it off there by default, and the line keeps it off |
| DXVK <!--v:dxvk2-->2.7.1<!--/v--> (`dxvk2` in `components.json`) | `d3d8.dll`, `d3d9.dll` (from the release's `x32\` folder), the same `dxvk.conf` (`components\dxvk\dxvk.conf`) | 2.7.1 ignores the options it doesn't know |
| dgVoodoo2 <!--v:dgvoodoo2-->2.87.8<!--/v--> | `D3D8.dll` (from the release's `MS\x86\` folder), `dgVoodoo.conf` | Pre-configured with 4x MSAA and 16x anisotropic filtering |

`dxvk.conf` is only installed when the game folder has none, so a player's settings stay. Setup (`AddDxvkConfLines`) and BF1942 Options add an option a newer `dxvk.conf` sets to the end of an older one, with its comment, when the file doesn't name that option anywhere (also not in a comment, which may be the player's own choice). Nothing else in the file changes. Today that is `dxvk.enableDescriptorHeap = False`.

DXVK 3.x keeps a shader cache in `%LOCALAPPDATA%\dxvk` (`DXVK_SHADER_CACHE_PATH` changes it): `<hash>.dxvk.bin` and `<hash>.dxvk.lut`, where `<hash>` is a 64-bit FNV-1a hash of the end of the exe's path. DXVK 3.2 (the release this was checked in) means to include the exe's folder, but its code (`getDefaultFilePaths` in `src/dxvk/dxvk_shader_cache.cpp`) only hashes `\BF1942.exe`, so every BF1942 folder of a Windows user shares `7f58e69b35405789`. Uninstalling (`RemoveDxvkShaderCache`) deletes it for the user who uninstalls, plus the hashes of `\bf1942.exe` and `\BF1942.EXE` (a launcher may spell the exe that way), and removes the `dxvk` folder only when it is then empty. Nothing is removed while another BF1942 folder is still installed (`OtherBF1942Installed`: an uninstall entry's `InstallLocation` or uninstaller folder, or `GAMEDIR`, points to another folder with `BF1942.exe`), because that one uses the same cache. The elevated uninstaller's `{localappdata}` is that of the account that confirmed the administrator prompt: when a standard user uninstalls with an administrator's password, the player's own cache stays. Check the hashes whenever the build picks up a new DXVK release.

The check's output is shown on the *Ready to Install* page and written to the setup log. The chosen renderer is saved to `<registryStateKey>\Renderer`.

---

## 3. What the installer changes on the PC

### Files
- **Game:** the game folder is copied to `{app}`, without `Tools\` and without the game's own `Mods\bf1942\Archives\Font.rfa`, which always comes from the chosen *Font* component instead. At least one font must be in `extras\Fonts`, or the build stops. The files of the master server patch (below) are left out too, and so are SafeDisc's copy protection driver files `SECDRV.SYS` and `DrvMgt.dll`, from any folder of the game (Windows blocks that driver). So is the `Patch Data` folder: EA's 1.6 patch kept a copy of its expansion files there for an expansion installed after it, the game never reads it, and its `XPack1\Mod.dll` is the SafeDisc one, which doesn't match the master server patch. `[InstallDelete]` removes the `XPack1` and `XPack2` folders of a `Patch Data` an earlier install left, and `Patch Data` itself once it is empty, and the build's size estimate leaves it out.
- **Master server patch** (`required\masterserver`, fixed): Henk's patch for the community master server master.bf1942.org ([ModDB](https://www.moddb.com/games/battlefield-1942/downloads/bf1942-masterbf1942org-patch)), which makes the online server list work again (GameSpy's master server closed in 2014). `BF1942.exe` (1.61, dated 23 Feb 2022), `Mods\bf1942\contentCrc32.con`, `Init.con` and `Mod.dll`, and `Mods\XPack1\Mod.dll` and `Mods\XPack2\Mod.dll` always come from `components\master_server_patch`, never from the game folder. An expansion's `Mod.dll` is left out when the game folder has no `Mods\XPack1` or `Mods\XPack2` (a `-Quick` build without a game folder keeps both). `build.ps1` stops the build when any of the six files is missing or has a SHA-256 other than the one `MasterServerPatch.cs` in the app lists. Installing over a folder where BF1942 Options installed DataField42 also replaces the `BF1942.exe` the app kept in `Options\Backup\Before DataField42` (it puts that copy back when DataField42 is removed), so removing DataField42 later doesn't undo the patch. A copy also goes to `{app}\Options\Master server patch`, from which BF1942 Options reinstalls a file that is missing or different (`MasterServerPatch.cs` in the app lists each file's SHA-256), and the standalone zip has it in `Library\Master server patch`. The welcome page lists it, and the credits page lists it under REQUIRED FIXES with `Url_master_server_patch`.
- **Fixes:** BF42++ (`dsound.dll`, `bf42++.ini`), the chosen renderer, and HRTF (`dsound_next.dll`, `dsoal-aldrv.dll`, `alsoft.ini`) go next to `BF1942.exe`. HRTF is the component `hrtf`, not under Required: unticked unless the player ticks it (Custom installation), and its library copy in `Options\DSOAL` is always installed so BF1942 Options can turn it on later. Installing over a game folder starts with it as the folder has it, and unticking it removes `dsound_next.dll` and `dsoal-aldrv.dll` (`RemoveUnselectedExtras`; `alsoft.ini` stays). Without it, Setup turns the game's **Hardware acceleration** sound option off (`game.setHardware 0` in every `Sound*.con` under `Mods\bf1942\Settings`; `TurnOffSoundHardwareInDir`), as Windows has no hardware sound buffers and only DSOAL gives the game some; BF1942 Options does the same on every Apply while 3D audio is off. The LGPL license texts go to `{app}\Licenses`.
- **Battle of Britain - disable siren** (`bobsiren`, optional): replaces `Mods\bf1942\Archives\bf1942\levels\Battle_of_Britain.rfa` with the copy in `components\bobsiren`, which has the air raid siren removed.

### Registry (32-bit view: `HKLM\SOFTWARE\WOW6432Node\…` on 64-bit Windows)

| Key / value | When | Removed on uninstall |
|---|---|---|
| `Electronic Arts\EA GAMES\Battlefield 1942\GAMEDIR` = `{app}` | Always | The value, then any empty parent keys |
| `EA GAMES\Battlefield 1942\GAMEDIR` = `{app}` | `punkbuster` component | The value, then any empty parent keys |
| `Electronic Arts\EA GAMES\Battlefield 1942\ergc` (default value) = random `[A-Z0-9]{22}` | `generateSerial` is on and no valid serial exists. A public key counts as no valid key: 22 characters, a digit first, and an MD5 on BF42++'s list of keys shared online (`publicKeyhashes` in its `src/bf/generic.cpp`). BF42++ never plays with one of those but makes up a different key on every launch, so Setup replaces it with a random one. | Never: every copy of the game shares it, and servers know the player by it |
| `<registryStateKey>\Renderer`, `DataField42`, `RichPresence`, `PunkBuster` | Always / per component | The whole key |
| `<registryStateKey>\VerBF42PP`, `VerDXVK`, `VerDXVK2`, `VerDgVoodoo2`, `SkipIntro` | Always, read by BF1942 Options | The whole key |
| `<registryStateKey>\WholeFolder` = `1`/`2`/`0` | Always: what uninstalling deletes (1 the whole folder, 2 the game's own files in a general folder, 0 only what Setup installed), kept for when Setup runs again. Each copy also keeps it in `Options\WholeFolder.txt`, which the uninstaller reads | The whole key |

### Display mode

The primary monitor's resolution and refresh rate are read with `GetDeviceCaps`, which ignores Windows display scaling:
- width from `DESKTOPHORZRES`
- height from `DESKTOPVERTRES`
- refresh rate from `VREFRESH`, or 60 Hz if unavailable

Every `Video*.con` file under `{app}\Mods` gets:

```
game.setGameDisplayMode <W> <H> 32 <Hz>
```

When Borderless1942 is chosen, `VideoDefault.con` also gets `renderer.setFullScreen 0`.

### Shortcuts

| Shortcut | Arguments |
|---|---|
| Battlefield 1942 | `+restart 1` if *Skip intro* is ticked |
| *serverShortcutName* | `+restart 1 +joinServer <serverAddress>` (only when `serverAddress` is set) |
| Battlefield 1942 (Borderless) | `-width <W> -height <H>`, plus `+restart 1` if *Skip intro* is ticked |
| Battlefield 1942 Options (Start menu) and *Battlefield 1942 Options - turn fixes and extras on or off* (desktop, ticked by default) | `{app}\Options\App\BF1942 Options.exe` |

The Finish page (`FinishedLabel`, `FinishedLabelNoIcons` and `FinishedRestartLabel`, from `OptionsInfo` in the `.iss`) tells the player about Battlefield 1942 Options: that it turns the fixes and extras on or off, changes the graphics fix, font size and player name, and reinstalls the master server patch if it goes missing, and where to find it: the Start menu (search for "Battlefield 1942 Options"), the desktop shortcut if it was kept ticked, and `Options\App\BF1942 Options.exe` in the game folder.

### Install folder

With `appendEAGamesFolder`, a folder picked with **Browse...** is treated as the parent and gets `EA Games\Battlefield 1942` added straight away, so `D:\Games` shows as `D:\Games\EA Games\Battlefield 1942`. A picked `EA Games` folder gets only `Battlefield 1942`, and a picked folder whose name starts with `Battlefield 1942` is kept. A folder the user types is used exactly as typed, with nothing added, so the player can remove `EA Games` from the path or name the folder anything: `D:\Games\Battlefield 1942` and `D:\Games\BF42` both stay as they are.

Whatever `appendEAGamesFolder` says, the install folder must be empty or not exist yet. On **Next**, Setup refuses a folder that exists and has anything in it (a file, a hidden file or an empty subfolder) with *"This folder already has files in it"*, and stays on the page. The message names the first item it found, and says when that item is hidden (a `desktop.ini` that File Explorer doesn't show). When the folder has `BF1942.exe` or an `Options` folder, it adds that another installer put that copy there and it should be uninstalled first (when the folder has a `unins000.dat`), or else that what an uninstall left behind (files that were in use, such as a running `BF1942.exe`) can be deleted. A folder Setup can't list (no access, a broken link) is refused too rather than taken for empty, and so is a path that is a file. A folder that holds only what an uninstall kept (`ScreenShots`, `replays`, `Mods\bf1942\Settings` and mod folders in `Mods` other than `XPack1` and `XPack2`) counts as empty, so the game can be reinstalled there and picks the kept settings, profiles and mods up again (Setup's own settings files don't overwrite existing ones).

The exception is a copy this Setup installed: the folder of the existing install (`WizardForm.PrevAppDir`), or any folder whose uninstall data (`unins???.dat`) has this AppId in its header, such as an earlier copy that lost its Installed apps entry to a second copy. Running Setup again there updates it. For a copy that Installed apps doesn't list, Setup asks first, because Installed apps then lists that copy instead. The uninstaller deletes its `unins000.dat`, so what an uninstall leaves behind doesn't count.

`/DIR=` is used exactly as given, like a typed folder: `/DIR="D:\Games"` installs straight into `D:\Games`, not into a subfolder. A silent install to a refused folder shows the message (unless `/SUPPRESSMSGBOXES`), logs it and exits with code 1 without installing. Inno's own *"The folder already exists"* question is off (`DirExistsWarning=no`): an empty folder that exists is used without asking.

---

## 4. Install order (`[Run]`)

The game's settings in `Mods\bf1942\Settings` (profile and player name, controls, video, sound, server settings; they come from the copy in `components\settings`, never from your game folder, and the compile stops when it is missing; `.gitattributes` keeps its files byte for byte), `bf42++.ini`, `alsoft.ini`, `dxvk.conf` and `dgVoodoo.conf` are only copied when missing, so installing over an earlier install keeps the player's own. Unticking Borderless1942 or the Compatibility Profile on a later run removes `Borderless1942.exe` (and this folder's Borderless shortcut) or unregisters and removes `BF1942.sdb`, as BF1942 Options does. Setup then sets the resolution in every `Video*.con` and `renderer.setFullScreen` in `VideoDefault.con` (0 with Borderless1942, 1 without). `/COMPONENTS` without a font installs the default font if the folder has none, as the game's own `Font.rfa` is never copied.

Installing over an earlier install, the component list starts as the game folder has it (the font, Higher resolution UI, the Battle of Britain siren, Borderless1942, the Compatibility Profile, and Skip intro from the state key), unless `/COMPONENTS` or `/TASKS` is given. Installing to another folder than the existing install asks first (silent installs only log it).

**Set your player name** (a task, unticked by default) adds a *Player name* page after the tasks; silent installs pass the name with `/PLAYERNAME="..."`. It starts with the name the game folder has now. After the files are installed, Setup copies the profile the game starts with (`game.setProfile` in `Settings\Profile.con`, normally `Custom`) to `Settings\Profiles\<name>`, sets `game.setPlayerName` in its `GeneralOptions.con`, and points `Profile.con` and the other `.con` files in `Settings` and `Settings\Default` that run a profile's files at it. A profile with that name that is already there is kept and only gets the name. The folder name is the player name with spaces and characters Windows doesn't allow in a folder name replaced by `_` (`[MG] Nicole` becomes `[MG]_Nicole`), because the game runs a profile's files with `run Profiles/<name>/...`, without quotes. The name can have up to 32 printable ASCII characters and no `"`. The uninstaller removes a profile Setup created, not one that was already there.

A profile needs every file the game runs from it: the `.con` files in `Settings\Default` run `Profiles\<name>\Sound.con`, `SinglePlayerSettings.con`, `Controls\...` and the rest. The game fills in only `Custom` and `Default` itself, on its first start, from `Profiles\Default` and the templates in `Settings\Default`. A profile without them gets a `Sound.con` with made-up values (thousands of millions of channels) and no `SinglePlayerSettings.con`, and the game crashes when a map has loaded. Setup runs before that first start, so there is no `Custom` to copy: the new profile is copied from `Profiles\Default` then. `CompleteProfile` then adds any file the profile is missing (`SinglePlayerSettings.con`, `Sound.con`, `GeneralOptions.con`, `Video.con`, `VideoCustom.con`, `Controls\Common.con`, `Infantry.con`, `Land.con`, `Air.con`) from `Profiles\Default`, else from the game's template (`SoundHigh.con`, `GeneralOptionsHigh.con`, `VideoHigh.con`). Every install also runs it on the profile the game starts with, so running Setup again mends a profile an earlier installer made with only `GeneralOptions.con`: a profile without `SinglePlayerSettings.con` also gets a new `Sound.con`. BF1942 Options' **Use this name** does the same.

Before any file is copied, `[InstallDelete]` removes DXVK's `d3d9.dll` when dgVoodoo2 is being installed (`d3d8.dll` is replaced either way). `dxvk.conf` and `dgVoodoo.conf` stay, with the player's settings, as only DXVK reads the one and only dgVoodoo2 the other; BF1942 Options does the same when it switches.

1. `dism /online /enable-feature /featurename:DirectPlay /all`: only if the WMI `Win32_OptionalFeature` InstallState is not 1. Uses the 64-bit `dism` on x64.
2. `DXSETUP.exe /silent`: only if any June 2010 x86 DLL is missing from `SysWOW64`.
3. `VC_redist.x86.exe /install /quiet /norestart`: only if the installed x86 runtime is older than the bundled one. If the registry says it is current but `msvcp140.dll` or `vcruntime140.dll` is missing from `SysWOW64`, it runs with `/repair` instead. If the DLLs are still missing afterwards, the user is told how to repair it by hand.
4. `sdbinst -q BF1942.sdb`: Compatibility Profile.
5. DataField42 setup: `/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /DIR="{app}"`. DataField42 is installed for one game folder per PC (its uninstall key is `DataField42_is1`), and run again its installer stops with a message box that `/SUPPRESSMSGBOXES` doesn't hide, which would hold up a silent install. So its installer only runs when DataField42 isn't installed yet. When it finishes it starts DataField42, also when silent, and as administrator because Setup runs it; Setup closes that window again (the game starts DataField42 by itself when a map or mod is missing). When DataField42 is already installed in this folder, `DataField42.exe install` runs instead, so the new `BF1942.exe` gets DataField42's patch again (the same step its installer runs). When it is installed for another folder, it is left there and the Ready page says so. The patch step also runs when a build leaves DataField42 out, as the player may have installed it in the folder.
6. .NET 8 Desktop Runtime: only if no complete 8.0.x runtime is found. A version only counts when `Microsoft.WindowsDesktop.App.deps.json` and the matching `Microsoft.NETCore.App` files exist and a `host\fxr\*\hostfxr.dll` is present. If the bundled version is registered but incomplete, it runs with `/repair`. If the runtime is still incomplete afterwards, the user is told how to repair it by hand.
7. `msiexec /i` Battlefield Rich Presence, `/qn`.
8. `Punkbuster42.exe`, which is interactive. Its folder page is filled in from `HKLM32\SOFTWARE\EA GAMES\Battlefield 1942\GAMEDIR`, which setup writes as `{app}` for the `punkbuster` component. Punkbuster42 ignores the value if the folder doesn't exist, and it never reads the `Electronic Arts\EA GAMES` key. Setup then **waits for `pbsvc.exe` to exit**, because Punkbuster42 leaves its *PunkBuster Services* window open.

---

## 5. Uninstall

It deletes the whole game folder, also files the game made later, when that folder already held the game when Setup ran, or was new or empty and named for the game (its name starts with `Battlefield 1942`, or it is `defaultInstallDir`). A folder that held other files and no game (installers from before November 2026 allowed one) keeps them: only what Setup installed is removed. A new or empty folder with any other name, such as a typed `D:\Games` or `D:\BF42`, isn't deleted whole either, as other games may go into it later: the uninstaller removes what Setup installed, the game's own folders (`Mods`, `Movies`, `cache`, `Options`, `pb`, `AdminTool`, `eReg`, `manual`, `Licenses`) and the files the game and its fixes make next to `BF1942.exe` (`BF1942*`, `bf42++*`, `dxvk*`, `dgVoodoo*`, `alsoft*`, `dsoal*`, `dsound*.dll`, `d3d8.dll`, `d3d9.dll`, `Borderless1942*`, PunkBuster's `pbsvc.exe` and `Uninstal.exe`, DataField42's `DataField42` folder and files). BF42++ writes into folders with general names, so there only its own files go: `logs\bf42++_*.log` and `logs\crash\yyyy-mm-dd_hh-mm-ss-mmm_*.log`, and each folder when that empties it. Then the folder itself goes if nothing else is left. Screenshots (`ScreenShots`), BF42++ replays (`replays`) and the game's settings and profiles (`Mods\bf1942\Settings`) are the player's own: when there are any, the uninstaller shows a small window with **Keep my screenshots**, **Keep my replays**, **Keep my settings and profiles** and **Keep my mods** (naming the mods it found), all ticked, and deletes only what the player unticks (a silent uninstall keeps all four). A kept `Settings` folder is kept whole, including the files Setup installed there: an unticked one goes with `Mods`. *Mods* are the folders in `Mods` that hold any file, other than the game's own: `bf1942`, `XPack1`, `XPack2` and any other folder the build installs in `Mods` (listed when Setup is compiled). Each is kept or deleted whole, in any kind of folder (in a folder that held other files, an unticked mod is deleted too, as the player asked for it). Maps or other files added inside the game's own mods (`Mods\bf1942`, `Mods\XPack1`, `Mods\XPack2`) aren't mods in this sense and go with the game. Firewall rules for programs inside a kept mod are still removed (Windows asks again the first time the program runs). Kept folders are only ever renamed aside, never copied: when one can't be moved because a file in it is open (the game or DataField42 running; DataField42 is closed first), the uninstaller asks the player to close it and retry, and otherwise leaves that folder where it is and doesn't delete it. A silent uninstall leaves it without asking. In a general folder the game's own mods are deleted by the uninstaller's code rather than by an `[UninstallDelete]` entry, so a folder left in place survives. Kept folders are moved next to the game folder, into `<game folder> (kept by uninstall)`, before the uninstaller deletes anything (copied if the move fails), and put back afterwards. This also protects them on a copy first installed by an older Setup, whose uninstall log still deletes the whole folder; if one can't be put back, it stays in that folder. Each copy records its own choice (1 whole folder, 2 general folder, 0 folder that held other files) in `Options\WholeFolder.txt`, as the `WholeFolder` value in the state key is shared by every copy on the PC. In a folder named for the game the whole `ScreenShots` / `replays` folder is kept or deleted; elsewhere only the game's `ScreenShot*` and BF42++'s `yyyy-mm-dd_hh-mm-ss-mmm` screenshot names and `replay_*.ndjson`. This runs in code after the uninstaller's own entries (`CleanGameFolder`, which also empties a whole game folder and removes it). Only what the player put there stays.

| Step | Action |
|---|---|
| Compatibility Profile | `sdbinst -q -u BF1942.sdb`, whenever `BF1942.sdb` is in the game folder (Setup or BF1942 Options may have added it) |
| CD key | Kept. Copies installed by an older Setup still have `uninsdeletekey` for `ergc` in their uninstall log, so the uninstaller reads it at `usUninstall` and writes it back at `usPostUninstall` if it is gone. A copy whose last Setup is older never gets this uninstaller, so its own still deletes the key; running the new Setup over it first replaces the uninstaller. |
| Borderless shortcut | Deleted, also when BF1942 Options created it |
| PunkBuster setup window | Any `pbsvc.exe` still running from `{app}` is closed |
| Firewall | Every rule whose program is under `{app}\` is removed, such as the auto-created `bf1942` TCP/UDP rules. When the folder isn't deleted whole (see above), only rules for the game's own programs directly in `{app}\` (`BF1942*.exe`, `DedicatedServer.exe`, `BlackScreen.exe`, `pbsvc.exe`, `DataField42*.exe`, `Borderless1942.exe`, `bf42++.exe`) or for programs in its `pb`, `Options`, `AdminTool`, `Mods` or `eReg` folders, so another program in that folder keeps its rules |
| DataField42 | Only when DataField42 is installed in this game folder (also when the player installed it there, as its files are in the folder); one installed for another folder stays. A running DataField42 from the folder is closed, then its own uninstaller runs with `/VERYSILENT`. The uninstaller waits until its uninstall entry is gone. |
| Rich Presence | `msiexec /x {ProductCode} /qn`, only when Setup installed it: a Rich Presence that was there before (it serves other Battlefield games too) stays |
| "Punkbuster for Battlefield 1942" | Its uninstall key and Start menu folder are deleted, but only if the entry points into `{app}` |
| PunkBuster Services | Removed **only when no other PunkBuster game is found** (see below): the PnkBstrA and PnkBstrB services, `PnkBstrA.exe`, `PnkBstrB.exe`, `PnkBstrK.sys` and `pbsvc.exe` in SysWOW64, their uninstall entry, and the inbound TCP/UDP firewall rules `pbsvc.exe` adds for the two services |
| Files and registry | `{app}` is deleted recursively when the folder already held the game, or was new or empty and named for the game, when Setup first installed there (`Options\WholeFolder.txt` in the folder, and `WholeFolder` in the state key, keep that decision when Setup runs again); otherwise what Setup installed plus the game's own folders and files (see above), then the registry values listed in §3 are removed |

DirectX, VC++, .NET and DirectPlay are left installed because other software may use them.

### Detecting other PunkBuster games

A game counts as a PunkBuster game if its folder, other than `{app}`, contains `pb\pbcl.dll`. The uninstaller looks in:

- The uninstall entries under HKLM64, HKLM32 and HKCU: `DisplayName`, `InstallLocation` and the folder of `UninstallString`. Any remaining *"Punkbuster for …"* entry also counts.
- `GAMEDIR` / `Install Dir` under `HKLM32\SOFTWARE\Electronic Arts[\EA GAMES]\*`.
- Subfolders of the install folder and of its parent folder, `C:\EA Games`, `Program Files (x86)\EA Games`, `Program Files (x86)\Electronic Arts` and `Program Files\EA Games`.
- `steamapps\common\*` in every Steam library listed in `libraryfolders.vdf`.

If none is found, the uninstaller:
1. Runs `sc stop` and `sc delete` on PnkBstrA and PnkBstrB.
2. Deletes `PnkBstrA.exe`, `PnkBstrB.exe`, `PnkBstrK.sys` and `pbsvc.exe` from `SysWOW64`, retrying for up to 10 seconds.
3. Removes the `PunkBusterSvc` uninstall key.

`pbsvc -u` and Punkbuster42's `Uninstal.exe` are never run. Neither can tell whether other games are installed, and both show windows. If a PunkBuster game is missed, it reinstalls the services the next time it runs.

---

## 6. Testing

| Scenario | How |
|---|---|
| Script and components only | `.\build.ps1 -Quick` |
| Force a renderer | `Setup.exe /RENDERER=dxvk` (DXVK <!--v:dxvk-->3.2.1<!--/v-->), `/RENDERER=dxvk2` (DXVK <!--v:dxvk2-->2.7.1<!--/v-->) or `/RENDERER=dgvoodoo` |
| dgVoodoo2 path | A VM without a Vulkan 1.3 GPU, or `/RENDERER=dgvoodoo` |
| 32-bit | A 32-bit Windows 10 VM: Borderless1942, DataField42 and Rich Presence must be hidden |
| Logs | Setup: `%TEMP%\Setup Log YYYY-MM-DD #NNN.txt`. Uninstall: `unins000.exe /LOG="C:\uninstall.log"` |
| Clean uninstall | Compare registry exports and firewall rules before the install and after the uninstall |
