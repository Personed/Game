@{
  Executable = 'DayZServer.exe'
  AssertAssets = {
    param([string]$Assets)

    if (-not (Test-Path -LiteralPath (Join-Path $Assets 'MPMissions/dayz_Auto.ChernarusPlus') -PathType Container) -or
        -not (Test-Path -LiteralPath (Join-Path $Assets 'serverDZ.cfg') -PathType Leaf)) {
      throw 'Server assets must include MPMissions/dayz_Auto.ChernarusPlus/, and root serverDZ.cfg.'
    }
  }
  AssertPackage = {
    param([string]$Stage)

    $mission = Join-Path $Stage 'MPMissions/dayz_Auto.ChernarusPlus'
    if (-not (Test-Path -LiteralPath $mission -PathType Container) -or
        -not (Get-ChildItem -LiteralPath $mission -File -Recurse | Select-Object -First 1)) {
      throw 'Server mission MPMissions/dayz_Auto.ChernarusPlus is missing or empty.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Stage 'serverDZ.cfg') -PathType Leaf)) {
      throw 'Server root serverDZ.cfg is missing.'
    }
    foreach ($dataFile in @('spawnpoints_players.bin', 'proxyexport.bin')) {
      $path = Join-Path $Stage $dataFile
      if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) {
        throw "Missing or empty ChernarusPlus data: $dataFile"
      }
    }
  }
}
