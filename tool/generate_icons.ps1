<#
.SYNOPSIS
Renders Android launcher icons and the store icon from the brand SVGs.

.DESCRIPTION
Uses a Chromium-based browser (Chrome or Edge) in headless mode to rasterize
the SVG masters in assets/branding. Regenerates legacy launcher icons, the
adaptive-icon foreground layers and the 512x512 store icon.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tool\generate_icons.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Add-Type -AssemblyName System.Drawing

function Find-Browser {
  $roots = @($env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ }
  $relative = @(
    'Google\Chrome\Application\chrome.exe',
    'Microsoft\Edge\Application\msedge.exe'
  )
  foreach ($root in $roots) {
    foreach ($rel in $relative) {
      $path = Join-Path $root $rel
      if (Test-Path -LiteralPath $path) {
        return $path
      }
    }
  }
  throw 'Chrome or Edge is required to render SVG icons.'
}

$workDir = Join-Path $projectRoot 'build\icon_render'
if (Test-Path -LiteralPath $workDir) {
  Remove-Item -LiteralPath $workDir -Recurse -Force
}
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$browser = Find-Browser
$counter = 0

function Render-Svg {
  param(
    [string]$SvgPath,
    [int]$Size,
    [string]$OutPath
  )

  $svg = [System.IO.File]::ReadAllText($SvgPath, [System.Text.Encoding]::UTF8)
  $html = '<!doctype html><html><head><meta charset="utf-8">' +
    '<style>html,body{margin:0;padding:0;background:transparent;overflow:hidden}' +
    'svg{display:block;width:100vw;height:100vh}</style></head><body>' +
    $svg + '</body></html>'

  $script:counter++
  $id = "render-$($script:counter)"
  $htmlPath = Join-Path $workDir "$id.html"
  $profile = Join-Path $workDir "$id-profile"
  [System.IO.File]::WriteAllText($htmlPath, $html, (New-Object System.Text.UTF8Encoding($false)))

  $url = 'file:///' + ($htmlPath -replace '\\', '/')
  $windowArg = '--window-size={0},{1}' -f $Size, $Size

  $outDir = Split-Path -Parent $OutPath
  if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
  }
  if (Test-Path -LiteralPath $OutPath) {
    Remove-Item -LiteralPath $OutPath -Force
  }

  # Chromium writes its progress line to stderr; do not let it stop the script.
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    & $browser --headless=new --disable-gpu --hide-scrollbars --no-first-run `
      --no-default-browser-check "--user-data-dir=$profile" `
      --force-device-scale-factor=1 $windowArg --default-background-color=00000000 `
      "--screenshot=$OutPath" $url 2>&1 | Out-Null
  }
  finally {
    $ErrorActionPreference = $previousErrorAction
  }

  if (-not (Test-Path -LiteralPath $OutPath)) {
    throw "Failed to render $OutPath"
  }
}

function Resize-Png {
  param(
    [string]$SourcePath,
    [int]$Size,
    [string]$OutPath
  )

  $source = [System.Drawing.Image]::FromFile($SourcePath)
  try {
    $bitmap = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
      $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
      try {
        $graphics.Clear([System.Drawing.Color]::Transparent)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
        $rect = New-Object System.Drawing.Rectangle(0, 0, $Size, $Size)
        $graphics.DrawImage($source, $rect)
      }
      finally {
        $graphics.Dispose()
      }
      if (Test-Path -LiteralPath $OutPath) {
        Remove-Item -LiteralPath $OutPath -Force
      }
      $bitmap.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
      $bitmap.Dispose()
    }
  }
  finally {
    $source.Dispose()
  }
}

$branding = Join-Path $projectRoot 'assets\branding'
$res = Join-Path $projectRoot 'android\app\src\main\res'

$legacy = [ordered]@{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
$adaptive = [ordered]@{ mdpi = 108; hdpi = 162; xhdpi = 216; xxhdpi = 324; xxxhdpi = 432 }

# Headless Chromium enforces a minimum window size, so render once at 512 px
# and downscale with high-quality resampling.
$legacyBase = Join-Path $workDir 'legacy-512.png'
Render-Svg (Join-Path $branding 'entresol-icon.svg') 512 $legacyBase

$foregroundBase = Join-Path $workDir 'foreground-512.png'
Render-Svg (Join-Path $branding 'entresol-icon-glyph.svg') 512 $foregroundBase

foreach ($density in $legacy.Keys) {
  Resize-Png $legacyBase $legacy[$density] `
    (Join-Path $res "mipmap-$density\ic_launcher.png")
}
foreach ($density in $adaptive.Keys) {
  Resize-Png $foregroundBase $adaptive[$density] `
    (Join-Path $res "mipmap-$density\ic_launcher_foreground.png")
}
Render-Svg (Join-Path $branding 'entresol-icon-square.svg') 512 `
  (Join-Path $branding 'entresol-icon-512.png')

Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host 'Icons generated: legacy launcher, adaptive foreground, store 512.'
