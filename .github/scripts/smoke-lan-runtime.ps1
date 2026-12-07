$ErrorActionPreference = 'Stop'
$work = Join-Path $env:RUNNER_TEMP 'dayz-lan-smoke'
$evidence = Join-Path $work 'evidence'
New-Item -ItemType Directory -Path $evidence -Force | Out-Null
$serverRoot = Join-Path $work 'server'
$clientRoot = Join-Path $work 'client'
$port = 2302
$serverArgs = "-config=serverDZ.cfg -ip=127.0.0.1 -port=$port -showscripterrors"
if ($env:TRACE_PLAYER_ENTRY -ceq 'true') { $serverArgs += ' -netlog' }
$clientArgs = "-window -nosplash -nosound -nopause -connect=127.0.0.1 -port=$port -name=LANSmoke -showscripterrors"
$server = $null
$client = $null
$storage = $null
$result = [ordered]@{
  os = (Get-CimInstance Win32_OperatingSystem).Caption
  arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
  interactive = [Environment]::UserInteractive
  serverPath = $serverRoot
  clientPath = $clientRoot
  serverCommand = "DayZServer.exe $serverArgs"
  clientCommand = "DayZ.exe $clientArgs"
  shaderCommand = 'DayZ.exe -window -nosplash -nosound -generateshaders'
  storageCommand = 'powershell.exe -NoProfile -File DayZLocalPersistence.ps1 -Root <server extract>'
  attempts = @()
}
$config = Join-Path $serverRoot 'serverDZ.cfg'
$configHash = (Get-FileHash $config).Hash

function Save-Desktop([string]$Name) {
  try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = [System.Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
    try {
      $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
      try { $graphics.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size) }
      finally { $graphics.Dispose() }
      $bitmap.Save((Join-Path $evidence "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
      $colors = [System.Collections.Generic.HashSet[int]]::new()
      for ($y = 4; $y -le 12; $y++) {
        for ($x = 4; $x -le 12; $x++) {
          $pixel = $bitmap.GetPixel([int]($bitmap.Width * $x / 16), [int]($bitmap.Height * $y / 16))
          [void]$colors.Add($pixel.ToArgb())
        }
      }
      return $colors.Count
    }
    finally { $bitmap.Dispose() }
  }
  catch { Write-Warning "Windows desktop capture unavailable: $($_.Exception.Message)" }
}

function Get-LivingCharacters {
  $saveDir = Join-Path $serverRoot '!ConfigServer/PlayerSaves/Alive'
  foreach ($save in @(Get-ChildItem -LiteralPath $saveDir -File -ErrorAction SilentlyContinue)) {
    $character = Get-Content -LiteralPath $save.FullName -Raw | ConvertFrom-Json
    if ($character.model -and @($character.pos).Count -eq 3) {
      [pscustomobject]@{ model = $character.model; position = $character.pos }
    }
  }
}

try {
  $client = Start-Process (Join-Path $clientRoot 'DayZ.exe') -WorkingDirectory $clientRoot -ArgumentList '-window -nosplash -nosound -generateshaders' -PassThru
  $client.WaitForExit(360000) | Out-Null
  $client.Refresh()
  $result.shaderExit = if ($client.HasExited) { $client.ExitCode }
  $result.shaderFiles = @(Get-ChildItem (Join-Path $clientRoot 'bin') -File -Filter '*.shdc' |
    Select-Object Name, Length)
  if (-not $client.HasExited) { $null = Save-Desktop 'shader-generation' }
  if (-not $client.HasExited -or $client.ExitCode -ne 0 -or $result.shaderFiles.Count -lt 3) {
    throw 'The client did not finish generating all startup shader caches.'
  }
  $client = $null

  $storageOut = Join-Path $evidence 'persistence.stdout.log'
  $storageErr = Join-Path $evidence 'persistence.stderr.log'
  $storage = Start-Process powershell.exe -WorkingDirectory $serverRoot -ArgumentList "-NoProfile -File DayZLocalPersistence.ps1 -Root `"$serverRoot`"" -RedirectStandardOutput $storageOut -RedirectStandardError $storageErr -PassThru
  $ready = $false
  $deadline = (Get-Date).AddSeconds(30)
  do {
    if ($storage.HasExited) { throw "Local persistence exited with code $($storage.ExitCode)." }
    try {
      $health = Invoke-RestMethod -Uri 'http://127.0.0.1:28100/health' -TimeoutSec 2
      $ready = $health.status -ceq 'ready'
    } catch { Start-Sleep -Seconds 1 }
  } until ($ready -or (Get-Date) -ge $deadline)
  if (-not $ready) { throw 'Local persistence did not report ready on loopback.' }
  $result.persistenceReady = $true
  $server = Start-Process (Join-Path $serverRoot 'DayZServer.exe') -WorkingDirectory $serverRoot -ArgumentList $serverArgs -PassThru
  $deadline = (Get-Date).AddSeconds(90)
  do {
    Start-Sleep -Seconds 2
    $server.Refresh()
    if ($server.HasExited) { throw "Dedicated server exited with code $($server.ExitCode)." }
    $bound = @(Get-NetUDPEndpoint -OwningProcess $server.Id -ErrorAction SilentlyContinue |
      Where-Object LocalPort -eq $port)
  } until ($bound -or (Get-Date) -ge $deadline)
  if (-not $bound) { throw 'Dedicated server did not bind the LAN port.' }
  $result.serverEndpoint = @($bound | ForEach-Object { "$($_.LocalAddress):$($_.LocalPort)" })

  $possibleServerReports = @(
    (Join-Path $serverRoot 'DayZServer.RPT'),
    (Join-Path $env:LOCALAPPDATA 'DayZ/DayZServer.RPT'),
    (Join-Path $env:LOCALAPPDATA 'DayZServer/DayZServer.RPT')
  )
  $deadline = (Get-Date).AddSeconds(90)
  do {
    if ($server.HasExited) { throw "Dedicated server exited with code $($server.ExitCode) before starting the mission." }
    $reports = @($possibleServerReports | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf })
    $missionReady = $reports -and (Select-String -LiteralPath $reports -SimpleMatch 'DBLoadHost local persistence' -Quiet)
    if (-not $missionReady) { Start-Sleep -Seconds 3 }
  } until ($missionReady -or (Get-Date) -ge $deadline)
  $result.missionInitializedBeforeClient = [bool]$missionReady

  foreach ($attempt in 1..2) {
    $client = Start-Process (Join-Path $clientRoot 'DayZ.exe') -WorkingDirectory $clientRoot -ArgumentList $clientArgs -PassThru
    $deadline = (Get-Date).AddSeconds(110)
    do {
      Start-Sleep -Seconds 2
      $client.Refresh()
      $server.Refresh()
    } until ($client.HasExited -or $server.HasExited -or (Get-Date) -ge $deadline)
    $result.attempts += [ordered]@{
      number = $attempt
      exited = $client.HasExited
      exitCode = if ($client.HasExited) { $client.ExitCode }
      windowTitle = if (-not $client.HasExited) { $client.MainWindowTitle }
      serverExited = $server.HasExited
      livingCharacters = @(Get-LivingCharacters)
    }
    if (-not $client.HasExited) {
      $result.attempts[-1].centerScreenColors = Save-Desktop "attempt-$attempt"
      $null = $client.CloseMainWindow()
      $result.attempts[-1].closedGracefully = $client.WaitForExit(12000)
      if (-not $client.HasExited) { Stop-Process -Id $client.Id; Wait-Process -Id $client.Id -Timeout 10 -ErrorAction SilentlyContinue }
    }
    $client = $null
    if ($attempt -eq 1) { Start-Sleep -Seconds 25 }
  }
}
finally {
  if ($client -and -not $client.HasExited) { Stop-Process -Id $client.Id }
  if ($server -and -not $server.HasExited) {
    Stop-Process -Id $server.Id
    Wait-Process -Id $server.Id -Timeout 10 -ErrorAction SilentlyContinue
  }
  if ($storage -and -not $storage.HasExited) {
    Stop-Process -Id $storage.Id
    Wait-Process -Id $storage.Id -Timeout 10 -ErrorAction SilentlyContinue
  }
  $result.serverStopped = -not $server -or -not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)
  $result.configPreserved = (Get-FileHash $config).Hash -ceq $configHash
  $result.livingCharactersAfterCleanup = @(Get-LivingCharacters)
  $result.persistedFiles = @(Get-ChildItem -Path (Join-Path $serverRoot '!ConfigServer/PlayerSaves'), (Join-Path $serverRoot 'storage_1') -Recurse -File -ErrorAction SilentlyContinue | Select-Object Name, Length)
  $result | ConvertTo-Json -Depth 5 | Tee-Object -FilePath (Join-Path $evidence 'observations.json')
  foreach ($root in @($serverRoot, $clientRoot, $env:LOCALAPPDATA)) {
    if (-not $root) { continue }
    Get-ChildItem -LiteralPath $root -Include '*.rpt', 'server-console.log', 'LocalPersistence.log', 'net.log' -File -Recurse -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -match 'dayz|server-console|LocalPersistence|^net\.log$' } | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $evidence -Force
        "Relevant lines from $($_.Name)"
        Select-String -LiteralPath $_.FullName -Pattern 'LANProbe|DBFindCharacter|DBLoadHost|DBCreateCharacter|DBSaveCharacter|Error in expression|Error Undefined|Cannot load mission|ClientCameraPositionObject|Create character|Cannot connect|Disconnected|Player .* (connecting|connected)|Game started|connection:|spawnForClient|Player .* agent|character was unable|failed to select|Error.*(compile|texture|surface)|DX11 engine|direct3d 11|changed state|mission (sent|received|finished)|SERVER: Creat|CLIENT [0-9]+|Recording player|init_new(Player|Body)' |
          Select-Object -Last 55 | ForEach-Object { $_.Line }
        Get-Content -LiteralPath $_.FullName -Tail 10
      }
  }
}
