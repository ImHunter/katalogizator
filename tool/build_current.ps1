param(
  [string]$SplitDebugInfo = 'build/symbols'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

Push-Location $projectRoot
try {
  if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'flutter was not found in PATH'
  }

  $pubspec = [System.IO.File]::ReadAllText((Join-Path $projectRoot 'pubspec.yaml'), [System.Text.Encoding]::UTF8)
  $versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+\+\d+)\s*$')
  if (-not $versionMatch.Success) {
    throw 'pubspec.yaml must contain a version line: X.Y.Z+N'
  }
  $version = $versionMatch.Groups[1].Value

  & flutter build apk --release --split-per-abi --target-platform android-arm64 --obfuscate "--split-debug-info=$SplitDebugInfo"
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build apk failed with exit code $LASTEXITCODE"
  }

  $source = Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'
  if (-not (Test-Path -Path $source)) {
    throw "Artifact was not built: $source"
  }

  $outDir = Join-Path $projectRoot 'build\current-arm64'
  New-Item -ItemType Directory -Force -Path $outDir | Out-Null
  $dest = Join-Path $outDir 'app-arm64-v8a-release.apk'
  Copy-Item -Path $source -Destination $dest -Force

  $hash = (Get-FileHash -Path $dest -Algorithm SHA256).Hash.ToLowerInvariant()
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Join-Path $outDir 'SHA256SUMS.txt'), "$hash  app-arm64-v8a-release.apk`n", $utf8)

  Write-Host "Built current $version, arm64 only: $dest"
  Write-Host "SHA-256: $hash"
  Write-Host 'This is a test build. Release artifacts in build\release-apk are not changed.'
}
finally {
  Pop-Location
}