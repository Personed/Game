# Private client/server compatibility test

Result: NOT RUN

This is an operator-attested test record, not automated proof. Complete it only
after testing the exact candidate artifact in clean extracts. Record actual
paths, commands, observed outcomes, and useful log excerpts; do not infer a
PASS from successful builds alone. Keep `Result: NOT RUN` until every required
step succeeds. The release workflow requires the exact line `Result: PASS` and
the candidate IDs and SHA-256 values below.

- Candidate run ID: 47181967694
- Candidate revision: 5a1ba3b525b9afc6418a457c2561ccecc6103208
- Candidate artifact name: dayz-candidate-47181967694
- Client executable SHA-256: 014fea3726ab4707b69ea69ef28ea0c428eaed2a927628fe4c22733eddde5432
- Server executable SHA-256: 49725a2ef687a5c410ac709b0491f2b2495a319cb4e424657c259ea8e4add7fc
- Client package manifest SHA-256: f22d6b9c866bd5c913fde55cc50c3f66aa4660a1f08ca47afb9bd25223923bf9
- Server package manifest SHA-256: 38ca02814c4dc0bea234d6a60a700cdde4436e13ee2a75dbd7463125f3c258c4
- Server OS / architecture: Microsoft Windows Server 2025 Datacenter / X64
- Client OS / architecture: Microsoft Windows Server 2025 Datacenter / X64
- Clean-extract location (server): `D:\a\_temp\dayz-lan-smoke\server`
- Clean-extract location (client): `D:\a\_temp\dayz-lan-smoke\client`
- Exact server command: `DayZServer.exe -config=serverDZ.cfg -ip=127.0.0.1 -port=2302 -showscripterrors`
- Exact client command: `DayZ.exe -window -nosplash -nosound -nopause -connect=127.0.0.1 -port=2302 -name=LANSmoke -showscripterrors`
- Server config / mission: packaged `serverDZ.cfg` for `dayz_Auto.ChernarusPlus`. `DayZLocalPersistence.ps1` was started first with `-Root` pointing to the server extract.
- Private/LAN runtime outcome (Steam and BattlEye disabled): dedicated server bound UDP `127.0.0.1:2302`. `DayZ.exe -window -nosplash -nosound -generateshaders` exited with code 0 and wrote the three DX11 caches. The client window opened on both subsequent attempts.
- LAN join outcome: client received replicated camera objects in both attempts. End-to-end join into a playable session remains unverified.
- Playable-world entry outcome: client surroundings remained uniformly grey on both attempts. No player save was generated.
- Disconnect outcome: both client windows closed gracefully. A disconnect from a playable session was not observed.
- Reconnect outcome: the second launch reached the same grey screen while the same dedicated server process was still running.
- Server cleanup evidence (process stopped, data/config preserved): server process stopped, `serverDZ.cfg` SHA-256 was unchanged, and the persistence service created `world-items.json`.
- Client log path and relevant excerpts: `%LOCALAPPDATA%\DayZ\DayZ.RPT` in the `lan-runtime-evidence` artifact for run `47185762939`. It logged `Error: load surface from memory failed` and `ClientCameraPositionObject` messages.
- Server log path and relevant excerpts: `DayZServer.RPT` and `LocalPersistence.log` in the same artifact. The server logged `DBLoadHost local persistence: http://127.0.0.1:28100/lud0/` and successful HTTP 200 responses for world persistence.
