param(
  [Parameter(Mandatory = $true)] [string] $ClientRuntimeDirectory,
  [Parameter(Mandatory = $true)] [string] $PackagePath,
  [Parameter(Mandatory = $true)] [string] $Version,
  [ValidateSet('x86', 'x64')] [string] $Architecture = 'x86'
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$bin = Join-Path $repo 'bin'
$exe = Join-Path $bin 'DieVix.exe'
$clientRuntime = (Resolve-Path -LiteralPath $ClientRuntimeDirectory).Path
$clientLibrary = Join-Path $clientRuntime 'fbclient.dll'
$migrationDir = Join-Path $repo 'migrations'
$reportDir = Join-Path $repo 'reports'

if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
  throw "Build DieVix.exe first. Expected: $exe"
}
if (!(Test-Path -LiteralPath $clientLibrary -PathType Leaf)) {
  throw 'ClientRuntimeDirectory must contain the matching fbclient.dll.'
}
if (!(Test-Path -LiteralPath $migrationDir -PathType Container) -or
    !(Get-ChildItem -LiteralPath $migrationDir -Filter '*.sql' -File)) {
  throw 'The migrations directory is missing or empty.'
}
if (!(Test-Path -LiteralPath $reportDir -PathType Container)) {
  throw 'The reports directory is missing.'
}

$target = [IO.Path]::GetFullPath($PackagePath)
$targetDir = Split-Path -Parent $target
New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
$stage = Join-Path ([IO.Path]::GetTempPath()) ('DieVixClient_' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $stage | Out-Null
try {
  Copy-Item -LiteralPath $exe -Destination $stage
  Copy-Item -LiteralPath (Join-Path $repo 'deployment\DieVix.client.ini.example') -Destination (Join-Path $stage 'DieVix.ini.example')
  $runtimeTarget = Join-Path $stage 'Firebird'
  New-Item -ItemType Directory -Path $runtimeTarget | Out-Null
  Get-ChildItem -LiteralPath $clientRuntime -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $runtimeTarget -Recurse -Force
  }
  Copy-Item -LiteralPath $migrationDir -Destination $stage -Recurse
  Copy-Item -LiteralPath $reportDir -Destination $stage -Recurse

  $stagePrefix = [IO.Path]::GetFullPath($stage).TrimEnd('\') + '\'
  $files = Get-ChildItem -LiteralPath $stage -File -Recurse | ForEach-Object {
    $relative = $_.FullName.Substring($stagePrefix.Length).Replace('\', '/')
    [ordered]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
  }
  $manifest = [ordered]@{
    application = 'DieVix'
    version = $Version
    createdUtc = [DateTime]::UtcNow.ToString('o')
    architecture = $Architecture
    files = @($files)
  }
  $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $stage 'release-manifest.json') -Encoding UTF8

  if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
  Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $target -CompressionLevel Optimal
  Write-Output "Created $target"
} finally {
  Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}
