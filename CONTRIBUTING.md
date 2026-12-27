# Contributing

Thanks for helping improve the BF1942 installer. Bug reports, fixes and component updates are welcome.

## Reporting a problem

Open an issue and include:

- Your Windows version (Settings → System → About), and whether it is 32-bit or 64-bit.
- Your GPU. Also say whether DXVK or dgVoodoo2 was installed: the *Ready to Install* page shows it, and the value is stored in the registry.
- **For build problems:** `build\build.log`. It holds everything `build.ps1` printed, plus the full Inno Setup output.
- **For install problems:** the setup log at `%TEMP%\Setup Log YYYY-MM-DD #NNN.txt`.
- **For uninstall problems:** a log from `unins000.exe /LOG="%USERPROFILE%\Desktop\uninstall.log"`.
- **For BF1942 Options problems:** `Options\Options.log` in the game folder, which lists every change the app made.

## Updating a bundled component

**Don't update DXVK without testing it.** It is locked to 3.2, the release tested with Battlefield 1942 (3.0 to 3.1.1 crash the game on AMD graphics cards), `dxvk2` is locked to 2.7.1 for graphics cards that can't run 3.x, and `build.ps1` rejects any other version.

1. Edit its entry in `components.json`: `version`, the download `url`, `fileName` and `sha256`.
2. Get the SHA-256 of the new file:
   ```powershell
   (Get-FileHash .\the-new-file.zip -Algorithm SHA256).Hash
   ```
3. Run `.\build.ps1 -Quick` to check the download and the script, then do a full build and test an install. Builds use Inno Setup 7, which `build.ps1` installs and updates with winget.
4. The version tables in `README.md`, `docs/TECHNICAL.md` and `THIRD-PARTY-NOTICES.md` are filled in by the build (`<!--v:NAME-->VERSION<!--/v-->`, see `Get-Versions` in `build.ps1`): commit them when the build says it updated them. Write a new version into a document only as such a marker, or as `<span data-fill="NAME">` in a guide in `docs\manual`.

BF42++'s `dsound.dll`, DXVK's `d3d8.dll` and `d3d9.dll` (`dxvk`; `dxvk2` stays locked to 2.7.1), dgVoodoo2's `D3D8.dll`, the Visual C++ redistributable and the .NET 8 Desktop Runtime are not pinned: every build downloads the latest one (the latest GitHub release of `Casqade/bf42plusplus` for BF42++, of `doitsujin/dxvk` for DXVK and of `dege-diosg/dgVoodoo2` for dgVoodoo2, with the SHA-256 GitHub lists for the file; `aka.ms` for VC++; Microsoft's .NET 8.0 release feed for .NET, which also supplies the SHA-512 that is verified). Leave their entries alone - the `url`/`sha256` of `dotnet8` are only the offline fallback, and BF42++, DXVK and dgVoodoo2 fall back to the copy in `stored/bf42pp`, `stored/dxvk` and `stored/dgvoodoo2`. The `resolve` block on a download turns this on: `"channel"` for the .NET release feed, or `"githubLatest": "owner/repo"` for a GitHub repository's latest release, with `"asset"` (the file's name in the release) or `"assetPattern"` (a regular expression exactly one of the release's files must match, for a name with the version in it, such as `dgVoodoo2_87_6.zip`). The tag becomes the version, with a `v` in front when it has none. The cached copy is named `<id>-<tag>-<file>`; give a `file` download a `saveAs` when it needs another name in the game folder. A `githubLatest` download is a `file`, or a `zip` or `tar.gz` that `extract`s one or more files, which are taken out in memory (in a `tar.gz`, named relative to its top folder); every file must be a 32-bit Windows program. It also needs `"stored"`: a folder in the repository (`stored/<id>`) where the build keeps the newest files it got (for an archive, the extracted files), with a `version.txt` (tag, repository, then the SHA-256 of each file in the order of `extract`). The build updates it when a new release comes out, and uses it when the latest release can't be used; commit it when the build says it stored a new one.

A component with `"checkLatest": "owner/repo"` (currently Borderless1942) stays pinned, but every build asks GitHub for that repository's latest release and prints a WARNING when it is newer than `version`. Update the component as above when you want it; if GitHub cannot be reached the build only notes that and carries on.

Only use **official** download locations, such as the project's GitHub releases or Microsoft's download servers. Never commit third-party binaries unless their license allows it. The DSOAL/OpenAL Soft files in `components/hrtf` are LGPL. The files in `extras/` have no official download and are included on purpose. `components/bobsiren/Battle_of_Britain.rfa` is included with the permission of its author, Nicole @ MoonGamers. `components/master_server_patch` is Henk's master server patch for master.bf1942.org ([ModDB](https://www.moddb.com/games/battlefield-1942/downloads/bf1942-masterbf1942org-patch)), included as the community distributes it. If its files ever change, update the SHA-256 of each in `MasterServerPatch.cs` of BF1942 Options too, and keep the folder `-text` in `.gitattributes`.

## Adding a new component

1. Add an entry to `components.json`, or to `extras` for files with no official download (and commit the file to `extras/`).
   Fill in `author` (and `version` where there is one) - `build.ps1` prints them as credits while it stages the component.
2. In `installer/BF1942-Installer.iss`, wrap every line that uses the component in `#if Has_<id>` … `#endif`. That covers `[Components]`, `[Files]`, `[Run]`, `[Registry]`, and the credits page in `InitializeWizard`.
3. If the component has its own uninstaller, remove it in `CurUninstallStepChanged`.
4. If players should be able to turn it on or off after install, add its files to the library in `[Files]` (under `{app}\Options`) and a switch to BF1942 Options (see below).

## Changing BF1942 Options

The app's source is in [BF1942-Installer-Options](https://github.com/AnomalousNicole/BF1942-Installer-Options), which this repository includes as a git submodule at `installer\BF1942Options`. Make app changes there (with their own pull request), then update the submodule here:

```powershell
git -C installer\BF1942Options pull
git add installer\BF1942Options
```

and test the change through a full `build.ps1` build, an install and an uninstall.

## Script conventions

- The `.iss` requires Inno Setup 7 and must compile without warnings. Don't use functions or directives that Inno Setup marks as obsolete or renamed, such as `RemoveBackslash` in ISPP (use `RemoveBackslashUnlessRoot`) or `LZMAUseSeparateProcess`.
- For paths in `[Code]`, use the built-in helpers (`PathCombine`, `PathSame`, `PathStartsWith`, `PathEndsWith`, `PathNormalizeSlashes`) instead of string handling.
- Use Inno Setup's handle types (`HWND`, `HDC`, ...) in `external` declarations of Windows API functions.
- The installer stays 32-bit (`SetupArchitecture` is not set), so it also runs on 32-bit Windows 10 and keeps writing the game's registry keys to the 32-bit view.
- The ratios in `size-seed.json` are measured on the MoonGamers build of this installer, not on a build of this template. If you do a full build of the template with the stock components, please update them from your `build\size-history.json` (`compressed / packed`) and say in the pull request which build they come from.

## Pull requests

- Keep each pull request focused on one change.
- Never commit game files, `config.json`, `build/` or `output/`.
- Test a full install **and** an uninstall on a clean Windows 10 or 11 PC or VM before submitting changes to the `[Code]` section.
