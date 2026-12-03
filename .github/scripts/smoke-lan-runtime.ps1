$ErrorActionPreference = 'Stop'
$work = Join-Path $env:RUNNER_TEMP 'dayz-lan-smoke'
$evidence = Join-Path $work 'evidence'
New-Item -ItemType Directory -Path $evidence -Force | Out-Null
$serverRoot = Join-Path $work 'server'
$clientRoot = Join-Path $work 'client'
$port = 2302
$serverArgs = "-config=serverDZ.cfg -ip=127.0.0.1 -port=$port"
$clientArgs = "-window -nosplash -nosound -nopause -connect=127.0.0.1 -port=$port -name=LANSmoke"
$server = $null
$client = $null
$result = [ordered]@{
  os = (Get-CimInstance Win32_OperatingSystem).Caption
  arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
  interactive = [Environment]::UserInteractive
  serverPath = $serverRoot
  clientPath = $clientRoot
  serverCommand = "DayZServer.exe $serverArgs"
  clientCommand = "DayZ.exe $clientArgs"
  shaderCommand = 'DayZ.exe -window -nosplash -nosound -generateshaders'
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
    }
    finally { $bitmap.Dispose() }
  }
  catch { Write-Warning "Windows desktop capture unavailable: $($_.Exception.Message)" }
}

try {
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

  $client = Start-Process (Join-Path $clientRoot 'DayZ.exe') -WorkingDirectory $clientRoot -ArgumentList '-window -nosplash -nosound -generateshaders' -PassThru
  $client.WaitForExit(300000) | Out-Null
  $client.Refresh()
  $result.shaderExit = if ($client.HasExited) { $client.ExitCode }
  $result.shaderFiles = @(Get-ChildItem (Join-Path $clientRoot 'bin') -File -Filter '*.shdc' |
    Select-Object Name, Length)
  if (-not $client.HasExited) { Save-Desktop 'shader-generation' }
  if (-not $client.HasExited -or $client.ExitCode -ne 0 -or $result.shaderFiles.Count -lt 3) {
    throw 'The client did not finish generating all startup shader caches.'
  }
  $client = $null

  foreach ($attempt in 1..2) {
    $client = Start-Process (Join-Path $clientRoot 'DayZ.exe') -WorkingDirectory $clientRoot -ArgumentList $clientArgs -PassThru
    $deadline = (Get-Date).AddSeconds(40)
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
    }
    if (-not $client.HasExited) { Save-Desktop "attempt-$attempt" }
    if (-not $client.HasExited) { Stop-Process -Id $client.Id; Wait-Process -Id $client.Id -Timeout 10 -ErrorAction SilentlyContinue }
    $client = $null
  }
}
finally {
  if ($client -and -not $client.HasExited) { Stop-Process -Id $client.Id }
  if ($server -and -not $server.HasExited) {
    Stop-Process -Id $server.Id
    Wait-Process -Id $server.Id -Timeout 10 -ErrorAction SilentlyContinue
  }
  $result.serverStopped = -not $server -or -not (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)
  $result.configPreserved = (Get-FileHash $config).Hash -ceq $configHash
  $result | ConvertTo-Json -Depth 5 | Tee-Object -FilePath (Join-Path $evidence 'observations.json')
  foreach ($root in @($serverRoot, $clientRoot, $env:LOCALAPPDATA)) {
    if (-not $root) { continue }
    Get-ChildItem -LiteralPath $root -Include '*.rpt', 'server-console.log' -File -Recurse -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -match 'dayz|server-console' } | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $evidence -Force
        Get-Content -LiteralPath $_.FullName -Tail 35
      }
  }
}
