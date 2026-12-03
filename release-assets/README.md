# Private release assets

The release uses the tracked runtime trees under `release-assets/client/` and
`release-assets/server/`. The workflow fetches the large runtime files from
Git LFS for the release tag. The final ZIP parts and checksums are published
as GitHub Release attachments.

## Runtime contract

- Client: x64 `DayZ.exe`, `Addons/`, `dta/`, `Keys/dayz.bikey`, and
  Direct3D 11 shader sources in `bin/ShaderSources_4_0/`. Install Microsoft's
  DirectX End-User Runtimes (June 2010) for the D3DX11 and audio DLLs.
- Server: x64 `DayZServer.exe`, `Addons/`, `dta/`, `Keys/dayz.bikey`,
  `MPMissions/dayz_Auto.ChernarusPlus/`, and root `serverDZ.cfg`. The server
  uses the Windows allocator by default. The root files
  `spawnpoints_players.bin` and `proxyexport.bin` contain ChernarusPlus
  player spawn points and loot locations.

Build both x64 executables from the Visual Studio 2026 developer shell:

```powershell
msbuild Game.sln -m -p:Configuration=Retail -p:Platform=x64
msbuild Game.sln -m "-p:Configuration=Retail Server" -p:Platform=x64
```

The outputs are under `build/port-x64/dist/client/` and
`build/port-x64/dist/server/`. Both configurations use `DAYZ_PRIVATE_SERVER`
for private/LAN play and ship with Steam account authentication and BattlEye
disabled. The packager rejects Steam and BattlEye runtime files.

Every PBO must have its matching `.pbo.dayz.bisign`. Both trees must contain
the public `Keys/dayz.bikey` whose SHA-256 is
`C1B027CCCC9136767AC11E66AEDB347030CAEB444502BF5CC300F17D7C544B22`.
Server startup selects the root config with `-config=serverDZ.cfg`;
`config/config.vdf` is not a server configuration file.

Run `DayZ.exe -generateshaders` from the extracted client directory on the
first launch and after updating the client executable. Wait for the process
to finish and verify that `bin/` contains the three `Shaders_*_DX11.shdc` files.
The generated files use the extracted client directory, which must be writable.

From the extracted server directory, start the bundled persistence service in
one PowerShell window and wait for `http://127.0.0.1:28100/health` to report
`ready`. Keep that window open and start the dedicated server in another.

```powershell
powershell.exe -NoProfile -File .\DayZLocalPersistence.ps1 -Root $PWD.Path
# In a second PowerShell window in the server directory
.\DayZServer.exe -config=serverDZ.cfg -port=2302
```

## Candidate and local packaging

Run **Build and Release** manually from the branch to be tested and provide
the exact destination version. Use `v1.2.3` for a stable release or
`v1.2.3-alpha.1`, `v1.2.3-beta.1`, or `v1.2.3-rc.1` for a GitHub prerelease.
The workflow builds both targets and stores `dayz-candidate-<run ID>` for 30
days. Its `candidate-metadata.json` records the destination tag and the hashes
of files in its `client/` and `server/` directories. The game build runs on
manual version dispatch.

Download the candidate artifact and check out its exact revision. Fetch the
LFS objects into the local cache, then package either role with the shared script.

```powershell
$candidateRevision = git rev-parse HEAD
git lfs fetch --include='release-assets/client/**,release-assets/server/**' origin $candidateRevision
pwsh -NoProfile -File .github/scripts/package-release.ps1 `
  -Role client `
  -BinaryDirectory .\candidate\client `
  -StageDirectory .\out\client `
  -ManifestPath .\out\DayZ-Client-content-manifest.txt `
  -ArchivePath .\out\DayZ-Client.zip `
  -ChecksumPath .\out\DayZ-Client.parts.sha256
```

Use `-Role server`, `.\candidate\server`, and distinct output paths for the
server. The packager reads Git LFS objects directly from the local cache and
stages files with hardlinks. Keep the checkout, LFS cache, stage and candidate binaries on
the same volume. The script prints the content-manifest SHA-256. Extract
each generated split archive from its `.zip.001` file into a separate clean
test directory and run the compatibility test there, not in the staging
directory. The manifest uses sorted UTF-8/LF rows of
`SHA256<TAB>size<TAB>relative/path`; it excludes itself and is also placed in
the staged package. To generate the compatibility report's executable hashes,
run `Get-FileHash .\candidate\client\DayZ.exe -Algorithm SHA256` and the
equivalent command for `DayZServer.exe`. Use the script's returned hash for
each package manifest hash.

Run the small fixture check (no full runtime archive required):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/test-package-release.ps1
```

## Release and extraction

Commit the completed `COMPATIBILITY-TESTED.md` as the only change after the
candidate commit, and point the planned tag at that evidence commit. The tag
workflow promotes the exact tested binaries and checks the packaged content
hashes against the report before publishing. Suffix versions are marked as
prereleases in GitHub and do not replace the latest stable release. Both
channels use the same compatibility check. Each package includes numbered
split ZIP parts, its content manifest, and a SHA-256 checksum file for every
part. Download all parts for a role into one directory, verify them against
the checksum file, then use 7-Zip to extract from that role's `.zip.001` file.
Keep all numbered parts together; concatenating them is not required.

A successful compatibility report is an operator-attested record. During the
test, verify that both executables start without Steam or BattlEye services and
that the client can join and reconnect to the dedicated server over LAN.
