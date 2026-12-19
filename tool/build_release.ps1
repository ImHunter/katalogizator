param(
  [ValidateSet('apk', 'appbundle')]
  [string]$Target = 'appbundle',
  [string]$SplitDebugInfo = 'build/symbols'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot

Push-Location $projectRoot
try {
  if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'flutter was not found in PATH'
  }

  flutter build $Target --release --obfuscate "--split-debug-info=$SplitDebugInfo"
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }

  Write-Host "Done: build/$Target."
  Write-Host "Symbols for stack traces: $SplitDebugInfo."
  Write-Host 'Do not publish the symbols directory: it can restore original names.'
}
finally {
  Pop-Location
}
