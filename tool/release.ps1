param(
  [ValidateSet('patch', 'minor', 'major')]
  [string]$Bump = 'patch',
  [switch]$NoCommit,
  [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

function Read-Utf8([string]$path) {
  return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8([string]$path, [string]$text) {
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($path, $text, $utf8)
}

function Invoke-ReleaseBuild([string]$target) {
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\build_release.ps1" -Target $target
  if ($LASTEXITCODE -ne 0) {
    throw "build_release.ps1 -Target $target failed with exit code $LASTEXITCODE"
  }
}

Push-Location $projectRoot
try {
  if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'flutter was not found in PATH'
  }

  $status = & git status --porcelain
  if ($LASTEXITCODE -ne 0) {
    throw 'git status failed'
  }
  if ($status) {
    throw 'Working tree is not clean. Commit or stash changes before a release.'
  }

  $pubspecPath = Join-Path $projectRoot 'pubspec.yaml'
  $pubspec = Read-Utf8 $pubspecPath
  $versionRegex = [regex]'(?m)^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$'
  if ($versionRegex.Matches($pubspec).Count -ne 1) {
    throw 'pubspec.yaml must contain exactly one version line: X.Y.Z+N'
  }
  $versionMatch = $versionRegex.Match($pubspec)
  $major = [int]$versionMatch.Groups[1].Value
  $minor = [int]$versionMatch.Groups[2].Value
  $patch = [int]$versionMatch.Groups[3].Value
  $build = [int]$versionMatch.Groups[4].Value
  switch ($Bump) {
    'major' {
      $major++
      $minor = 0
      $patch = 0
    }
    'minor' {
      $minor++
      $patch = 0
    }
    'patch' {
      $patch++
    }
  }
  $nextBuild = $build + 1
  $versionName = "$major.$minor.$patch"
  $fullVersion = "$versionName+$nextBuild"
  $tag = "v$fullVersion"
  if (& git tag --list $tag) {
    throw "Tag $tag already exists"
  }
  $releaseDate = Get-Date -Format 'yyyy-MM-dd'

  $unreleasedRegex = [regex]'(?ms)^## \[Unreleased\]\s*\r?\n(.*?)(?=^## \[|\z)'
  $changelogBodies = @{}
  $changelogNames = @(
    'CHANGELOG.md',
    'CHANGELOG.en.md',
    'CHANGELOG.uk.md',
    'CHANGELOG.kk.md',
    'CHANGELOG.be.md',
    'CHANGELOG.de.md',
    'CHANGELOG.fr.md',
    'CHANGELOG.es.md'
  )
  foreach ($changelogName in $changelogNames) {
    $changelogPath = Join-Path $projectRoot $changelogName
    if (-not (Test-Path $changelogPath)) {
      throw "$changelogName was not found"
    }
    $changelog = Read-Utf8 $changelogPath
    $unreleased = $unreleasedRegex.Match($changelog)
    if (-not $unreleased.Success) {
      throw "$changelogName must contain a `"## [Unreleased]`" section"
    }
    $releaseBody = $unreleased.Groups[1].Value.Trim()
    if (-not $releaseBody -or $releaseBody -notmatch '(?m)^\s*[-*]\s+\S') {
      throw "${changelogName}: section [Unreleased] has no release notes; add at least one bullet"
    }
    $releaseBlock = "## [Unreleased]`n`n## [$fullVersion] - $releaseDate`n`n$releaseBody`n`n"
    $stamped =
      $changelog.Substring(0, $unreleased.Index) +
      $releaseBlock +
      $changelog.Substring($unreleased.Index + $unreleased.Length)
    Write-Utf8 $changelogPath $stamped
    $changelogBodies[$changelogName] = $releaseBody
  }
  $body = $changelogBodies['CHANGELOG.md']

  $listingPath = Join-Path $projectRoot 'docs\store-listing.md'
  if (-not (Test-Path $listingPath)) {
    throw 'docs/store-listing.md was not found'
  }
  $listing = Read-Utf8 $listingPath
  $whatsNewRegex = [regex]'(?ms)^(## [^\r\n]*\?)[ \t]*\r?\n(.*?)(?=^## |\z)'
  $whatsNew = $whatsNewRegex.Match($listing)
  if (-not $whatsNew.Success) {
    throw 'docs/store-listing.md must contain a "## ...?" section for what is new'
  }
  $whatsNewHeading = $whatsNew.Groups[1].Value.Trim()
  $newWhatsNewBody = "### $fullVersion ($releaseDate)`n`n$body`n`n"
  $listing =
    $listing.Substring(0, $whatsNew.Index) +
    $whatsNewHeading + "`n`n" + $newWhatsNewBody +
    $listing.Substring($whatsNew.Index + $whatsNew.Length)

  $settingsPath = Join-Path $projectRoot 'lib\features\settings\settings_page.dart'
  $settings = Read-Utf8 $settingsPath
  $versionConstRegex = [regex]"(?m)^const String kAppVersion = '[^']+';"
  if ($versionConstRegex.Matches($settings).Count -ne 1) {
    throw 'settings_page.dart must contain exactly one kAppVersion constant'
  }
  $settings = $versionConstRegex.Replace(
    $settings,
    "const String kAppVersion = '$versionName';"
  )

  $pubspec = $versionRegex.Replace($pubspec, "version: $fullVersion")
  Write-Utf8 $pubspecPath $pubspec
  Write-Utf8 $settingsPath $settings
  Write-Utf8 $listingPath $listing

  if (-not $SkipTests) {
    & flutter analyze
    if ($LASTEXITCODE -ne 0) {
      throw 'flutter analyze failed'
    }
    & flutter test
    if ($LASTEXITCODE -ne 0) {
      throw 'flutter test failed'
    }
  }

  Invoke-ReleaseBuild 'apk'
  Invoke-ReleaseBuild 'appbundle'
  & flutter build apk --release --split-per-abi --obfuscate '--split-debug-info=build/symbols'
  if ($LASTEXITCODE -ne 0) {
    throw 'flutter build apk --split-per-abi failed'
  }

  $releaseDir = Join-Path $projectRoot 'build\release-apk'
  New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null
  $artifacts = @(
    @{ Name = 'app-release.apk'; Source = 'build\app\outputs\flutter-apk\app-release.apk' },
    @{ Name = 'app-release.aab'; Source = 'build\app\outputs\bundle\release\app-release.aab' },
    @{ Name = 'app-arm64-v8a-release.apk'; Source = 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk' },
    @{ Name = 'app-armeabi-v7a-release.apk'; Source = 'build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk' },
    @{ Name = 'app-x86_64-release.apk'; Source = 'build\app\outputs\flutter-apk\app-x86_64-release.apk' }
  )
  $hashLines = New-Object System.Collections.Generic.List[string]
  foreach ($artifact in $artifacts) {
    $source = Join-Path $projectRoot $artifact.Source
    if (-not (Test-Path $source)) {
      throw "Artifact was not built: $($artifact.Source)"
    }
    Copy-Item -Path $source -Destination (Join-Path $releaseDir $artifact.Name) -Force
    $hash = (Get-FileHash -Path (Join-Path $releaseDir $artifact.Name) -Algorithm SHA256).Hash.ToLowerInvariant()
    $hashLines.Add("$hash  $($artifact.Name)")
  }
  $hashesText = ($hashLines -join "`n") + "`n"
  Write-Utf8 (Join-Path $releaseDir 'SHA256SUMS.txt') $hashesText

  $checks = 'flutter analyze and flutter test passed'
  if ($SkipTests) {
    $checks = 'flutter analyze and flutter test skipped'
  }
  $fence = '```'
  $releaseNote = @"
# Release $fullVersion - $releaseDate

- versionName: $versionName
- build: $nextBuild
- applicationId: ru.dolinin.katalogizator
- signing: release key
- checks: $checks
- tag: $tag

## What's new

$body

## SHA-256

$fence
${hashesText}$fence
"@
  Write-Utf8 (Join-Path $releaseDir 'RELEASE.md') $releaseNote

  $evidenceDir = Join-Path $projectRoot 'evidence'
  New-Item -ItemType Directory -Force -Path $evidenceDir | Out-Null
  Write-Utf8 (Join-Path $evidenceDir "SHA256SUMS-$fullVersion.txt") $hashesText

  if (-not $NoCommit) {
    & git add -- pubspec.yaml docs/store-listing.md lib/features/settings/settings_page.dart CHANGELOG.md CHANGELOG.en.md CHANGELOG.uk.md CHANGELOG.kk.md CHANGELOG.be.md CHANGELOG.de.md CHANGELOG.fr.md CHANGELOG.es.md
    if ($LASTEXITCODE -ne 0) {
      throw 'git add failed'
    }
    & git commit -m "chore: release $fullVersion"
    if ($LASTEXITCODE -ne 0) {
      throw 'git commit failed'
    }
    & git tag -a $tag -m "Release $fullVersion"
    if ($LASTEXITCODE -ne 0) {
      throw 'git tag failed'
    }
  }

  Write-Host "Release $fullVersion built."
  Write-Host "Artifacts: $releaseDir"
  Write-Host "Evidence hashes: evidence\SHA256SUMS-$fullVersion.txt"
  if ($NoCommit) {
    Write-Host 'Commit and tag were not created because -NoCommit was passed.'
  } else {
    Write-Host "Committed and tagged: $tag"
  }
  Write-Host 'Push the release commit and tag manually when ready.'
}
finally {
  Pop-Location
}
