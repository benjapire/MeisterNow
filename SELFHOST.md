# Self-hosting our own SalsaNOW server side

SalsaNOW's behavior is **entirely config-driven from HTTPS JSON**. To run "our own version"
independently of the upstream `salsanowfiles.work` CDN, we replace those endpoints with our
own server that serves the same JSON contracts. The code reads these files at startup; every
URL is a hardcoded literal in the source (all confirmed in the shipped binary's `#US` strings).

The `server/` directory in this repo contains **JSON schema templates** for every contract.
Fill them in, host them anywhere (static host / GitHub Pages / S3), then re-point the app to
your origin (see **Rebranding the endpoints** below).

---

## 1. Endpoint → config file map

| Endpoint (as used by code) | JSON file in `server/` | What it drives |
|---|---|---|
| `/jsons/directory.json` | `directory.json` | Install root: `[0].directoryCreate` |
| `/jsons/appsV2.json` | `appsV2.json` | User-facing app installs |
| `/jsons/silentappsV2.json` | `silentappsV2.json` | Background silent app installs |
| `/jsons/apps.json` | `apps.json` | Recovery "restore shortcuts" list |
| `/jsons/GameSavesPaths.json` | `GameSavesPaths.json` | Cloud-save junction targets |
| `/jsons/SteamOverlayWhitelist.txt` | `SteamOverlayWhitelist.txt` | Steam overlay allow-list |
| `/jsons/update.json` | `update.json` | Updater EXE source info |
| `/dev/jsons/ExplorerDesktop.json` | `ExplorerDesktop.json` | Custom desktop app |
| `/ExplorerContents/jsons/RegistryList.json` | `RegistryList.json` | Registry keys to back up |
| `/ExplorerContents/jsons/RegistryFiles.json` | `RegistryFiles.json` | Custom `.reg` files to import |
| `/ExplorerContents/Wallpaper/WallpaperWin11.jpg` | (asset) | Default wallpaper image |
| `/USG/UsgMethod.exe` | (binary asset) | Steam USG-teardown helper |
| `/USG/steamui.zip` | (binary asset) | Patched Steam UI pack |
| `/exes/Explorer%2B%2B.exe` | (binary asset) | Explorer++ recovery tool |
| `/zips/System.Informer.zip` | (binary asset) | System Informer recovery tool |

Runtime request paths differ slightly from these names — always check the exact string in
the source before wiring the server (e.g. `RegistryList.json` is under
`/ExplorerContents/jsons/`).

---

## 2. Rebranding the endpoints

All remote URLs are plain string literals in the C# source. To switch to our own origin:

```
grep -rIl 'salsanowfiles\.work' SalsaNOW/
```

Files to edit (expected): `Program.cs`, `Core/SalsaLogger.cs`,
`Background/MeisterNOWSettingsApply.cs`, `Background/JumpIntoAction.cs`,
`InstallTasks/AppInstaller.cs`, `InstallTasks/DesktopInstaller.cs`,
`InstallTasks/DotNetInstaller.cs`, `Nvidia/NvidiaManager.cs`,
`PersistTasks/AutoPersist.cs`, `Recovery/RecoveryMode.cs`,
`SteamTasks/SteamDetach.cs`, `SteamTasks/SteamManager.cs`.

Replace `https://salsanowfiles.work` with `https://<our-host>` throughout, then rebuild
(`BUILD.md`). Because the endpoints are plain literals, a search/replace + rebuild fully
re-points the app. Optionally define a single `const string Host` in one place and use it
to avoid scattering.

### Also re-brand (optional but recommended for "our own version")
- App title string `"SalsaNOW V" + version + " - by dpadGuy"` and the 
  anti-scam console banner (don't keep competing trademarks).
- Assembly name / RootNamespace in `MeisterNOW.csproj` if you want a different EXE name.
- Crash-reporter endpoint `https://paste.rs/` (`SalsaLogger.UploadLogAndShowError`) → point
  at your own paste/log server.
- Settings/config paths `I:\Apps\SalsaNOW\…` are the per-session install layout; keep them or
  redefine consistently (they are the location where downloaded apps are placed).

---

## 3. Installing our own build into a GeoForce NOW session

1. Build `MeisterNOW.exe` (BUILD.md).
2. Push it to your hosting + update `server/update.json` (`version`, `url`).
3. Provide a companion updater or tell users to drop `MeisterNOW.exe` into the session.
4. On first run inside a GFN session (`C:\Asgard` must exist) it fetches
   `directory.json` to learn the install root and installs everything else.

---

## 4. JSON contract notes (from the DTOs in `Models/SalsaModels.cs`)

- `Apps` fields: `name, fileExtension, exeName, run("true"/…), url, version` (version default `"1.0.0"`).
- `SilentApps` fields: `name, fileExtension, fileName, archive("true"/…), run, url, version`.
- `DesktopInfo` fields: `name, exeName, taskbarFixer, zipConfig, run, url`.
- `SavePath` fields: `configName, directoryCreate`.
- `GamesSavePaths` fields: `paths: [ ... ]`.
- `RegistryBackupConfig` fields: `backupIntervalSeconds` (default 5), `registryKeys:[{key, file}]`
  (case-insensitive PascalCase binds too: `BackupIntervalSeconds`, `Key`, `File`).
- `RegistryFile` fields: `file, url`.
- `MeisterNOWSettings.json` host flags: `steamSilentLaunch, steamInput, bingWallpaper, salsaSteam`
  (booleans, default false). See full settings schema in `server/MeisterNOWSettings.json`.
- `update.json` (updater only): fields used by `SalsaNOWUpdater.exe` (`version`, `url`,
  plus any other strings it reads — verify against the updater if you extend it).