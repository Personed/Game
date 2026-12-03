# Private client/server compatibility test

Result: NOT RUN

This is an operator-attested test record, not automated proof. Complete it only
after testing the exact candidate artifact in clean extracts. Record actual
paths, commands, observed outcomes, and useful log excerpts; do not infer a
PASS from successful builds alone. Keep `Result: NOT RUN` until every required
step succeeds. The release workflow requires the exact line `Result: PASS` and
the candidate IDs and SHA-256 values below.

- Candidate run ID: 47166787995
- Candidate revision: 801055ff5510edceb2abfd899a24b91da790bc05
- Candidate artifact name: dayz-candidate-47166787995
- Client executable SHA-256: 2a56f418224499ba2870d20df2733759f91a4fd9e6cc00c019411d2f7b7fc69b
- Server executable SHA-256: 00db7a69ed89f33741e006be2d4e409bc10f1eb96d9fd0a00230e9712a4ca7d1
- Client package manifest SHA-256: 169137d9068ee807f9a63b6445c655cf863807ae1ccc0e4d3c4f241e04eca206
- Server package manifest SHA-256: 712c7afd88e905af1423ad353edaeec8cece4ec79234dfde3e75c43ca5d8f8e2
- Server OS / architecture: Microsoft Windows Server 2025 Datacenter / X64
- Client OS / architecture: Microsoft Windows Server 2025 Datacenter / X64
- Clean-extract location (server): `D:\a\_temp\dayz-lan-smoke\server`
- Clean-extract location (client): `D:\a\_temp\dayz-lan-smoke\client`
- Exact server command: `DayZServer.exe -config=serverDZ.cfg -ip=127.0.0.1 -port=2302`
- Exact client command: `DayZ.exe -window -nosplash -nosound -nopause -connect=127.0.0.1 -port=2302 -name=LANSmoke`
- Server config / mission: packaged `serverDZ.cfg`, configured for `dayz_Auto.ChernarusPlus`
- Private/LAN runtime outcome (Steam and BattlEye disabled): dedicated server started and bound UDP `127.0.0.1:2302`. Initial client launches opened a fatal DX11 shader-cache dialog before attempting to join.
- LAN join outcome: blocked at client initialization in Windows run `47174410746`.
- Playable-world entry outcome:
- Disconnect outcome:
- Reconnect outcome:
- Server cleanup evidence (process stopped, data/config preserved): process stopped and `serverDZ.cfg` SHA-256 was unchanged. No player persistence was exercised.
- Client log path and relevant excerpts: `%LOCALAPPDATA%\DayZ\DayZ.RPT`, `Shaders not valid (mismatch of exe and data?): DX11 section Shaders_PS_DX11`.
- Server log path and relevant excerpts: `DayZServer.RPT` in the `lan-runtime-evidence` artifact for run `47174410746`. The server console showed `Dedicated host created.` and `Host identity created.`
