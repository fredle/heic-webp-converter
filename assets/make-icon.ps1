# Draws this app's icon and writes, next to this script:
#   app.ico            the app icon: rounded tile, multi-size PNG-in-ICO
#   store-logo.png     the Store's 1:1 logo, 1080 px, full-bleed square
#   icon-preview.png   the tile at 256 px, to look at
#   icon-preview-32.png  the tile at 32 px, to check it still reads when small
#   icon-64.rgba       the window icon, read by src/app.rs at compile time
#
#   pwsh -NoProfile -File assets/make-icon.ps1
#
# The build stage owns the two colours and Draw-Mark below. Everything under
# "Factory plumbing" stays as it is.

Add-Type -AssemblyName System.Drawing

# The tile's gradient, top-left to bottom-right: flat brand cream (both equal).
$TileTop    = [System.Drawing.Color]::FromArgb(255, 243, 234, 216)
$TileBottom = [System.Drawing.Color]::FromArgb(255, 243, 234, 216)

function New-RoundRect([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $p = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $d = [math]::Min($r * 2, [math]::Min($w, $h))
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    $p
}

# HEIC & WebP Converter's mark: two photo prints, a gold one behind a green one
# tilted over it, the green print carrying a cream sun and hills. Flat colour
# on a cream tile, no white glyph, no gradient.
function Draw-Mark($g, [single]$left, [single]$top, [single]$size) {
    $green = [System.Drawing.Color]::FromArgb(255, 31, 74, 58)
    $gold  = [System.Drawing.Color]::FromArgb(255, 242, 177, 59)
    $cream = [System.Drawing.Color]::FromArgb(255, 243, 234, 216)
    $sprig = [System.Drawing.Color]::FromArgb(255, 169, 208, 142)
    $cx = $left + $size / 2; $cy = $top + $size / 2
    $state = $g.Save()
    $g.TranslateTransform($cx, $cy)
    # back print (gold), tilted one way
    $g.RotateTransform(-12)
    $bb = [System.Drawing.SolidBrush]::new($gold)
    $g.FillPath($bb, (New-RoundRect (-$size * 0.40) (-$size * 0.46) ($size * 0.74) ($size * 0.80) ($size * 0.10)))
    $g.Restore($state)
    $g.TranslateTransform($cx, $cy)
    $g.RotateTransform(7)
    $fb = [System.Drawing.SolidBrush]::new($green)
    $g.FillPath($fb, (New-RoundRect (-$size * 0.34) (-$size * 0.38) ($size * 0.74) ($size * 0.80) ($size * 0.10)))
    # inside the green print: sun and two hills
    $x0 = -$size * 0.34; $y0 = -$size * 0.38; $w = $size * 0.74; $h = $size * 0.80
    $cb = [System.Drawing.SolidBrush]::new($cream)
    $g.FillEllipse($cb, [single]($x0 + $w * 0.58), [single]($y0 + $h * 0.14), [single]($w * 0.22), [single]($w * 0.22))
    $sb = [System.Drawing.SolidBrush]::new($sprig)
    $far = [System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new($x0 + $w * 0.30, $y0 + $h * 0.80),
        [System.Drawing.PointF]::new($x0 + $w * 0.62, $y0 + $h * 0.50),
        [System.Drawing.PointF]::new($x0 + $w * 0.96, $y0 + $h * 0.80))
    $g.FillPolygon($sb, $far)
    $near = [System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new($x0 + $w * 0.04, $y0 + $h * 0.80),
        [System.Drawing.PointF]::new($x0 + $w * 0.36, $y0 + $h * 0.42),
        [System.Drawing.PointF]::new($x0 + $w * 0.68, $y0 + $h * 0.80))
    $g.FillPolygon($cb, $near)
    $g.Restore($state)
    $bb.Dispose(); $fb.Dispose(); $cb.Dispose(); $sb.Dispose()
}

# ------------------------------------------------------- Factory plumbing

function New-IconBitmap([int]$size, [bool]$rounded) {
    $bmp = [System.Drawing.Bitmap]::new($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.PixelOffsetMode = 'HighQuality'
    $g.Clear([System.Drawing.Color]::Transparent)
    $s = [single]$size
    $brush = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
        [System.Drawing.PointF]::new(0, 0), [System.Drawing.PointF]::new($s, $s), $TileTop, $TileBottom)
    if ($rounded) { $g.FillPath($brush, (New-RoundRect 0 0 $s $s ($s * 0.22))) }
    else { $g.FillRectangle($brush, 0, 0, $s, $s) }
    # The mark sits in the middle 60% of the tile, or 50% of the full-bleed
    # logo, which the Store crops and overlays more tightly.
    $span = if ($rounded) { 0.84 } else { 0.64 }
    $markSize = $s * $span
    $origin = ($s - $markSize) / 2
    Draw-Mark $g ([single]$origin) ([single]$origin) ([single]$markSize)
    $g.Dispose()
    $bmp
}

function Get-Scaled([int]$size) {
    # Draw large and scale down so small sizes stay smooth.
    $big = New-IconBitmap ([math]::Max($size * 4, 256)) $true
    $small = [System.Drawing.Bitmap]::new($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($small)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'HighQuality'
    $g.DrawImage($big, 0, 0, $size, $size)
    $g.Dispose(); $big.Dispose()
    $small
}

function Get-PngBytes($bmp) {
    $ms = [IO.MemoryStream]::new()
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    , $ms.ToArray()
}

$out = $PSScriptRoot
$png = [System.Drawing.Imaging.ImageFormat]::Png

$logo = New-IconBitmap 1080 $false
$logo.Save((Join-Path $out 'store-logo.png'), $png); $logo.Dispose()
foreach ($preview in @(@(256, 'icon-preview.png'), @(32, 'icon-preview-32.png'))) {
    $bmp = Get-Scaled $preview[0]
    $bmp.Save((Join-Path $out $preview[1]), $png); $bmp.Dispose()
}

# The window's own icon (title bar and taskbar), compiled into the exe as raw
# RGBA: 64 x 64, four bytes a pixel.
$win = Get-Scaled 64
$rgba = [byte[]]::new(64 * 64 * 4)
for ($y = 0; $y -lt 64; $y++) {
    for ($x = 0; $x -lt 64; $x++) {
        $c = $win.GetPixel($x, $y); $i = ($y * 64 + $x) * 4
        $rgba[$i] = $c.R; $rgba[$i + 1] = $c.G; $rgba[$i + 2] = $c.B; $rgba[$i + 3] = $c.A
    }
}
$win.Dispose()
[IO.File]::WriteAllBytes((Join-Path $out 'icon-64.rgba'), $rgba)

$sizes = 16, 20, 24, 32, 40, 48, 64, 128, 256
$images = foreach ($size in $sizes) {
    $bmp = Get-Scaled $size
    $bytes = Get-PngBytes $bmp
    $bmp.Dispose()
    , $bytes
}
$stream = [IO.MemoryStream]::new()
$w = [IO.BinaryWriter]::new($stream)
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $dim = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }
    $w.Write([byte]$dim); $w.Write([byte]$dim); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$images[$i].Length); $w.Write([uint32]$offset)
    $offset += $images[$i].Length
}
foreach ($bytes in $images) { $w.Write($bytes) }
$w.Flush()
[IO.File]::WriteAllBytes((Join-Path $out 'app.ico'), $stream.ToArray())
Write-Host "Wrote app.ico, store-logo.png, icon-preview.png and icon-preview-32.png to $out"
