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
    throw 'flutter не найден в PATH'
  }

  flutter build $Target --release --obfuscate "--split-debug-info=$SplitDebugInfo"
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }

  Write-Host "Готово: build/$Target."
  Write-Host "Символы для разбора стеков: $SplitDebugInfo."
  Write-Host 'Не публикуйте каталог символов: по нему восстанавливаются имена.'
}
finally {
  Pop-Location
}
