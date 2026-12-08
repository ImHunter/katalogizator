param(
    [string]$Zip = (Join-Path $env:TEMP 'flutter_windows_3.50.2-stable.zip'),
    [string]$Target = (Join-Path $env:LOCALAPPDATA 'flutter')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Zip)) { throw "ZIP not found: $Zip" }
$zipItem = Get-Item $Zip
"ZIP: $($zipItem.FullName)  $([math]::Round($zipItem.Length/1GB,2)) GB"

$parent = Split-Path -Parent $Target
if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
"TARGET: $Target"

if (Test-Path $Target) {
    "Target exists, removing: $Target"
    Remove-Item -LiteralPath $Target -Recurse -Force
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$sw = [Diagnostics.Stopwatch]::StartNew()
[System.IO.Compression.ZipFile]::ExtractToDirectory($Zip, $parent)
"Extracted in $([int]$sw.Elapsed.TotalSeconds)s"

$bin = Join-Path $Target 'bin'
if (-not (Test-Path (Join-Path $bin 'flutter.bat'))) { throw "Unpack failed: no flutter.bat in $bin" }

# Add to user PATH if absent
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $userPath) { $userPath = '' }
$parts = $userPath -split ';' | Where-Object { $_ -and $_.Trim() }
if ($parts -notcontains $bin) {
    $newPath = (($parts + $bin) -join ';')
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    "PATH updated: $bin"
} else {
    "PATH already contains: $bin"
}

$env:Path = "$bin;$env:Path"
"--- flutter --version ---"
& (Join-Path $bin 'flutter.bat') --version
