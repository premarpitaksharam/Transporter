# Draws the Transporter app icon and writes every PNG size that Android, iOS
# and web need. It matches the in-app logo (lib/widgets/app_logo.dart):
# a white truck on the brand orange.
#
# Run from the project folder (only needed if you change the design):
#   powershell -ExecutionPolicy Bypass -File tool\generate_icons.ps1
#
# If you change the colour here, also change
# android/app/src/main/res/values/ic_launcher_colors.xml.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, WindowsBase

$root = Split-Path $PSScriptRoot -Parent
$orange = [Windows.Media.SolidColorBrush]::new([Windows.Media.Color]::FromRgb(0xF7, 0x7F, 0x00))
$white = [Windows.Media.Brushes]::White

# Material "local_shipping_rounded" icon (Apache 2.0), on a 24x24 grid.
$truck = [Windows.Media.Geometry]::Parse('F0 M19.5,8H17V6c0,-1.1 -0.9,-2 -2,-2H3c-1.1,0 -2,0.9 -2,2v9c0,1.1 0.9,2 2,2 0,1.66 1.34,3 3,3s3,-1.34 3,-3h6c0,1.66 1.34,3 3,3s3,-1.34 3,-3h1c0.55,0 1,-0.45 1,-1v-3.33c0,-0.43 -0.14,-0.85 -0.4,-1.2L20.3,8.4c-0.19,-0.25 -0.49,-0.4 -0.8,-0.4z M6,18c-0.55,0 -1,-0.45 -1,-1s0.45,-1 1,-1 1,0.45 1,1 -0.45,1 -1,1z M19.5,9.5l1.96,2.5H17V9.5h2.5z M18,18c-0.55,0 -1,-0.45 -1,-1s0.45,-1 1,-1 1,0.45 1,1 -0.45,1 -1,1z')

# $Shape:      'rounded' = rounded square with clear corners, 'square' = full bleed
# $TruckScale: truck size as a share of the whole icon
function New-Icon([string]$RelativePath, [int]$Size, [string]$Shape, [double]$TruckScale) {
    $visual = [Windows.Media.DrawingVisual]::new()
    $dc = $visual.RenderOpen()
    $radius = if ($Shape -eq 'rounded') { $Size * 0.22 } else { 0 }
    $dc.DrawRoundedRectangle($orange, $null, [Windows.Rect]::new(0, 0, $Size, $Size), $radius, $radius)
    $scale = $Size * $TruckScale / 24
    $offset = ($Size - 24 * $scale) / 2
    $dc.PushTransform([Windows.Media.MatrixTransform]::new($scale, 0, 0, $scale, $offset, $offset))
    $dc.DrawGeometry($white, $null, $truck)
    $dc.Pop()
    $dc.Close()

    $bitmap = [Windows.Media.Imaging.RenderTargetBitmap]::new($Size, $Size, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $frame = $bitmap
    if ($Shape -eq 'square') {
        # The App Store rejects icons with a transparency channel, so drop it.
        $frame = [Windows.Media.Imaging.FormatConvertedBitmap]::new($bitmap, [Windows.Media.PixelFormats]::Bgr24, $null, 0)
    }
    $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($frame))
    $stream = [IO.File]::Create((Join-Path $root $RelativePath))
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
    "$RelativePath ($Size px)"
}

# Android 7 and older. Newer versions use mipmap-anydpi-v26/ic_launcher.xml.
$android = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
foreach ($d in $android.Keys) {
    New-Icon "android\app\src\main\res\mipmap-$d\ic_launcher.png" $android[$d] 'rounded' 0.66
}

# iOS: the size is in each file name, e.g. Icon-App-20x20@2x.png = 40 px.
$ios = 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
foreach ($file in Get-ChildItem (Join-Path $root $ios) -Filter 'Icon-App-*.png') {
    if ($file.Name -match 'Icon-App-([\d.]+)x[\d.]+@(\d)x') {
        $px = [int]([double]$Matches[1] * [int]$Matches[2])
        New-Icon "$ios\$($file.Name)" $px 'square' 0.66
    }
}

# Web. Maskable icons get cropped by the browser, so their truck is smaller.
New-Icon 'web\favicon.png' 32 'rounded' 0.8
foreach ($px in 192, 512) {
    New-Icon "web\icons\Icon-$px.png" $px 'rounded' 0.66
    New-Icon "web\icons\Icon-maskable-$px.png" $px 'square' 0.54
}
