@{
  Executable = 'DayZ.exe'
  ExtraContent = @{
    Source = 'lib/d3d11/ShaderSources_4_0'
    Destination = 'bin/ShaderSources_4_0'
  }
  AssertPackage = {
    param([string]$Stage)

    if (Test-Path -LiteralPath (Join-Path $Stage 'dll')) {
      throw 'The client package must not contain a dll directory.'
    }
    $shaderRoot = Join-Path $Stage 'bin/ShaderSources_4_0'
    foreach ($shader in @('VS.hlsl', 'PS.hlsl', 'FPShaders.hlsl')) {
      $path = Join-Path $shaderRoot $shader
      if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) {
        throw "Missing or empty Direct3D 11 shader source: $shader"
      }
    }
  }
}
