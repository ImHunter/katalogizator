param(
  [string]$SplitDebugInfo = '',
  [switch]$Diagnostics,
  [string]$Suffix = ''
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

Push-Location $projectRoot
try {
  if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'flutter was not found in PATH'
  }

  $pubspec = [System.IO.File]::ReadAllText((Join-Path $projectRoot 'pubspec.yaml'), [System.Text.Encoding]::UTF8)
  $versionMatch = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$')
  if (-not $versionMatch.Success) {
    throw 'pubspec.yaml must contain a version line: X.Y.Z+N'
  }
  $versionName = $versionMatch.Groups[1].Value
  $buildNumber = $versionMatch.Groups[2].Value

  if ([string]::IsNullOrWhiteSpace($SplitDebugInfo)) {
    $SplitDebugInfo = if ($Diagnostics) {
      'build/symbols-diagnostics'
    } else {
      'build/symbols'
    }
  }
  if ([string]::IsNullOrWhiteSpace($Suffix)) {
    $Suffix = if ($Diagnostics) { 'dbg1' } else { 'test' }
  }
  $buildLabel = "$versionName-$Suffix"

  $commit = & git rev-parse --short HEAD 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($commit)) {
    $commit = 'unknown'
  } else {
    $commit = $commit.ToString().Trim()
  }
  $status = & git status --porcelain 2>$null
  $dirty = $LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace(($status -join "`n"))
  $commitLabel = if ($dirty) { "$commit-dirty" } else { $commit }

  $buildArgs = @(
    'build',
    'apk',
    '--release',
    '--split-per-abi',
    '--target-platform',
    'android-arm64',
    '--obfuscate',
    "--split-debug-info=$SplitDebugInfo",
    "--build-name=$buildLabel",
    "--build-number=$buildNumber",
    "--dart-define=APP_BUILD_LABEL=$buildLabel",
    "--dart-define=APP_BUILD_COMMIT=$commitLabel"
  )
  if ($Diagnostics) {
    $buildArgs += '--dart-define=HAPTICS_DIAGNOSTICS=true'
  }
  & flutter @buildArgs
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build apk failed with exit code $LASTEXITCODE"
  }

  $source = Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk'
  if (-not (Test-Path -Path $source)) {
    throw "Artifact was not built: $source"
  }

  $outFolder = if ($Diagnostics) { 'build\diagnostics-arm64' } else { 'build\current-arm64' }
  $outDir = Join-Path $projectRoot $outFolder
  New-Item -ItemType Directory -Force -Path $outDir | Out-Null
  $dest = Join-Path $outDir 'app-arm64-v8a-release.apk'
  Copy-Item -Path $source -Destination $dest -Force

  $hash = (Get-FileHash -Path $dest -Algorithm SHA256).Hash.ToLowerInvariant()
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Join-Path $outDir 'SHA256SUMS.txt'), "$hash  app-arm64-v8a-release.apk`n", $utf8)
  $diagnosticsText = if ($Diagnostics) { 'true' } else { 'false' }
  [System.IO.File]::WriteAllText(
    (Join-Path $outDir 'BUILD-INFO.txt'),
    "versionName: $buildLabel`nversionCode: $buildNumber`ncommit: $commitLabel`ndiagnostics: $diagnosticsText`n",
    $utf8
  )

  $kind = if ($Diagnostics) { 'diagnostics' } else { 'current' }
  Write-Host "Built $kind $buildLabel ($commitLabel), arm64 only: $dest"
  Write-Host "SHA-256: $hash"
  Write-Host 'This is a test build. Release artifacts in build\release-apk are not changed.'
}
finally {
  Pop-Location
}
