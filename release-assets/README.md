# Private release assets

The release uses two independent runtime trees: `client/` and `server/`. There
is no shared/common overlay. Keep the large runtime files in Git LFS under the
matching role directory.

## Runtime contract

- Client: x64 `DayZ.exe`, `Addons/`, `dta/`, `Keys/dayz.bikey`, and
  Direct3D 11 shader sources in `bin/ShaderSources_4_0/`. The client writes
  generated shader caches under its local profile. Install Microsoft's
  DirectX End-User Runtimes (June 2010) for the D3DX11 and audio DLLs.
- Server: x64 `DayZServer.exe`, `Addons/`, `dta/`, `Keys/dayz.bikey`,
  `MPMissions/dayz_Auto.ChernarusPlus/`, and root `serverDZ.cfg`. The server
  uses the Windows allocator by default. The root files
  `spawnpoints_players.bin` and `proxyexport.bin` contain ChernarusPlus
  player spawn points and loot locations.

Build either x64 executable from the Visual Studio 2026 developer shell.

```powershell
.\tools\client\build.bat
.\tools\server\build.bat
```

Every PBO must have its matching `.pbo.dayz.bisign`. Both trees must contain
the public `Keys/dayz.bikey` whose SHA-256 is
`C1B027CCCC9136767AC11E66AEDB347030CAEB444502BF5CC300F17D7C544B22`.
Server startup selects the root config with `-config=serverDZ.cfg`;
`config/config.vdf` is not a server configuration file.

## Candidate and local packaging

Run the `Build and Release` workflow with **Run workflow** to build both
targets and create the untagged `dayz-candidate-<run ID>` artifact (kept for 30
days). Download and extract that artifact; it contains `client/`,
`server/`, and `candidate-metadata.json`, with the large LFS runtime files
available separately from Git. Use `candidateRevision` from the metadata for
`$revision`. In a clean worktree at that revision, fetch and package just the
role you need. This example packages the client.

```powershell
git lfs fetch --include='release-assets/client/**' origin $revision
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/client/package-release.ps1 `
  -BinaryDirectory .\candidate\client `
  -StageDirectory .\out\client `
  -ManifestPath .\out\DayZ-Client-content-manifest.txt `
  -ArchivePath .\out\DayZ-Client.zip `
  -ChecksumPath .\out\DayZ-Client.parts.sha256
```

For the server, fetch with `--include='release-assets/server/**'`, run
`tools/server/package-release.ps1`, and use `.\candidate\server` and distinct
output paths. The scripts resolve LFS pointers from `.git/lfs/objects` without
checking the payload out and require hardlinks into the stage directory. Put
the stage directory on the same volume as the checkout/LFS cache so the full
payload is not copied. The script prints the content-manifest SHA-256. Extract
each generated split archive from its `.zip.001` file into a separate clean
test directory and run the compatibility test there, not in the staging
directory. The manifest uses sorted UTF-8/LF rows of
`SHA256<TAB>size<TAB>relative/path`; it excludes itself and is also placed in
the staged package. To generate the compatibility report's executable hashes,
run `Get-FileHash .\candidate\client\DayZ.exe -Algorithm SHA256` and the
equivalent command for `DayZServer.exe`. Use the script's returned hash for
each package manifest hash.

For a packaging-only checkout, use a partial clone and select the role's
directories before fetching LFS. In a dedicated PowerShell session, set
`$revision` from the candidate metadata and run the following commands.

```powershell
$role = 'client' # Use 'server' for the dedicated server.
$paths = @('.github/scripts', "tools/$role", "release-assets/$role")
if ($role -eq 'client') { $paths += 'lib/d3d11/ShaderSources_4_0' }

$env:GIT_LFS_SKIP_SMUDGE = '1'
git clone --filter=blob:none --sparse https://github.com/Personed/Game.git Game-package
Set-Location Game-package
git sparse-checkout set @paths
git checkout --detach $revision
git lfs fetch --include="release-assets/$role/**" origin $revision
```

Run the small fixture check from a source checkout to exercise both roles with
synthetic runtime files.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .github/scripts/test-package-release.ps1
```

## Release and extraction

The tag workflow promotes the exact candidate binaries that were tested and
packages the role-specific LFS assets. Each package release includes numbered
split ZIP parts, its content manifest, and a SHA-256 checksum file for every
part. Download all parts for a role into one directory, verify them against
the checksum file, then use 7-Zip to extract from that role's `.zip.001` file.
Keep all numbered parts together; concatenating them is not required.

These builds are for private/LAN use only. Steam identity/runtime integration
and BattlEye anti-cheat are disabled, no account authentication exists, and
there is no anti-cheat enforcement. Do not expose the server as a public or
trusted service. A successful compatibility report is an operator-attested
record, not automated proof.
