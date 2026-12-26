param(
  [Parameter(Mandatory = $true)] [string] $PackagePath,
  [Parameter(Mandatory = $true)] [string] $InstallDirectory
)

$ErrorActionPreference = 'Stop'
$package = (Resolve-Path -LiteralPath $PackagePath).Path
$destination = [IO.Path]::GetFullPath($InstallDirectory)
$appExe = Join-Path $destination 'DieVix.exe'
if (Get-Process -Name 'DieVix' -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path -ieq $appExe }) {
  throw 'Close DieVix on this workstation before applying an update.'
}

$stage = Join-Path ([IO.Path]::GetTempPath()) ('DieVixUpdate_' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $stage | Out-Null
try {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive = [IO.Compression.ZipFile]::OpenRead($package)
  try {
    foreach ($entry in $archive.Entries) {
      $name = $entry.FullName.Replace('\', '/')
      if ([IO.Path]::IsPathRooted($name) -or
          $name.Split('/') -contains '..' -or
          $name.Split('/') -contains '.') {
        throw "Unsafe archive entry: $($entry.FullName)"
      }
    }
  } finally {
    $archive.Dispose()
  }
  Expand-Archive -LiteralPath $package -DestinationPath $stage
  $manifestPath = Join-Path $stage 'release-manifest.json'
  if (!(Test-Path -LiteralPath (Join-Path $stage 'DieVix.exe')) -or
      !(Test-Path -LiteralPath (Join-Path $stage 'Firebird\fbclient.dll')) -or
      !(Test-Path -LiteralPath (Join-Path $stage 'migrations')) -or
      !(Test-Path -LiteralPath $manifestPath)) {
    throw 'Package is incomplete: expected executable, Firebird client, migrations, and manifest.'
  }
  $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
  if ($manifest.application -ne 'DieVix' -or !$manifest.files) { throw 'Release manifest is invalid.' }
  $stageRoot = [IO.Path]::GetFullPath($stage).TrimEnd('\') + '\'
  foreach ($entry in $manifest.files) {
    $segments = $entry.path.Replace('\', '/').Split('/')
    if ([IO.Path]::IsPathRooted($entry.path) -or $segments -contains '..' -or $segments -contains '.') {
      throw "Unsafe manifest path: $($entry.path)"
    }
    $relative = $entry.path.Replace('/', '\')
    $file = [IO.Path]::GetFullPath((Join-Path $stage $relative))
    if (!$file.StartsWith($stageRoot, [StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $file -PathType Leaf)) {
      throw "Manifest file missing or outside package: $($entry.path)"
    }
    $actual = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    if ($actual -ine $entry.sha256) { throw "Checksum mismatch: $($entry.path)" }
  }

  New-Item -ItemType Directory -Path $destination -Force | Out-Null
  $backup = "$destination.rollback_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
  New-Item -ItemType Directory -Path $backup | Out-Null
  $relativeFiles = @($manifest.files | ForEach-Object { $_.path.Replace('/', '\') })
  $copied = [Collections.Generic.List[string]]::new()
  try {
    foreach ($relative in $relativeFiles) {
      $destFile = Join-Path $destination $relative
      $backupFile = Join-Path $backup $relative
      if (Test-Path -LiteralPath $destFile -PathType Leaf) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $backupFile) -Force | Out-Null
        Copy-Item -LiteralPath $destFile -Destination $backupFile
      }
      New-Item -ItemType Directory -Path (Split-Path -Parent $destFile) -Force | Out-Null
      $copied.Add($relative)
      Copy-Item -LiteralPath (Join-Path $stage $relative) -Destination $destFile -Force
    }
  } catch {
    foreach ($relative in $copied) {
      $oldFile = Join-Path $backup $relative
      $destFile = Join-Path $destination $relative
      if (Test-Path -LiteralPath $oldFile -PathType Leaf) {
        Copy-Item -LiteralPath $oldFile -Destination $destFile -Force
      } else {
        Remove-Item -LiteralPath $destFile -Force -ErrorAction SilentlyContinue
      }
    }
    throw
  }
  Write-Output "Updated DieVix to $($manifest.version). Previous package files are in $backup."
} finally {
  Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}
