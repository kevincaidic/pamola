$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$projectPath = Split-Path $PSScriptRoot -Parent
$source = [System.Drawing.Bitmap]::new((Join-Path $projectPath 'assets\branding\Pamola Branding.png'))

try {
    # Ignore transparent padding so the complete logo stays legible.
    $left = $source.Width
    $top = $source.Height
    $right = -1
    $bottom = -1
    for ($y = 0; $y -lt $source.Height; $y++) {
        for ($x = 0; $x -lt $source.Width; $x++) {
            if ($source.GetPixel($x, $y).A -gt 0) {
                $left = [Math]::Min($left, $x)
                $top = [Math]::Min($top, $y)
                $right = [Math]::Max($right, $x)
                $bottom = [Math]::Max($bottom, $y)
            }
        }
    }
    if ($right -lt $left) { throw 'The branding image is fully transparent.' }
    $bounds = [System.Drawing.Rectangle]::new($left, $top, $right - $left + 1, $bottom - $top + 1)
    $logo = $source.Clone($bounds, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $logo.Save((Join-Path $projectPath 'assets\branding\pamola-logo.png'), [System.Drawing.Imaging.ImageFormat]::Png)

        function Write-BrandIcon([string]$RelativePath, [int]$Pixels, [double]$Fill, [bool]$Transparent = $false, [bool]$Monochrome = $false) {
            $destination = Join-Path $projectPath $RelativePath
            [System.IO.Directory]::CreateDirectory((Split-Path $destination -Parent)) | Out-Null
            $format = [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
            if ($Transparent) { $format = [System.Drawing.Imaging.PixelFormat]::Format32bppArgb }
            $bitmap = [System.Drawing.Bitmap]::new($Pixels, $Pixels, $format)
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
            try {
                $background = [System.Drawing.ColorTranslator]::FromHtml('#F5E9F7')
                if ($Transparent) { $background = [System.Drawing.Color]::Transparent }
                $graphics.Clear($background)
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $scale = $Pixels * $Fill / [Math]::Max($logo.Width, $logo.Height)
                $width = [single]($logo.Width * $scale)
                $height = [single]($logo.Height * $scale)
                $target = [System.Drawing.RectangleF]::new(($Pixels - $width) / 2, ($Pixels - $height) / 2, $width, $height)
                $graphics.DrawImage($logo, $target)
                if ($Monochrome) {
                    for ($iy = 0; $iy -lt $Pixels; $iy++) {
                        for ($ix = 0; $ix -lt $Pixels; $ix++) {
                            $alpha = $bitmap.GetPixel($ix, $iy).A
                            $bitmap.SetPixel($ix, $iy, [System.Drawing.Color]::FromArgb($alpha, 255, 255, 255))
                        }
                    }
                }
                $bitmap.Save($destination, [System.Drawing.Imaging.ImageFormat]::Png)
            } finally {
                $graphics.Dispose()
                $bitmap.Dispose()
            }
        }

        $densities = @{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
        foreach ($density in $densities.GetEnumerator()) {
            Write-BrandIcon "android\app\src\main\res\mipmap-$($density.Key)\ic_launcher.png" $density.Value .84
        }
        Write-BrandIcon 'android\app\src\main\res\drawable-nodpi\pamola_brand_legacy.png' 432 .84
        # Fit the complete logo inside the adaptive icon's central safe circle.
        Write-BrandIcon 'android\app\src\main\res\drawable-nodpi\pamola_brand_foreground.png' 432 .55 $true
        Write-BrandIcon 'android\app\src\main\res\drawable-nodpi\pamola_brand_monochrome.png' 432 .55 $true $true

        $catalogPath = 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
        $catalog = Get-Content -LiteralPath (Join-Path $projectPath "$catalogPath\Contents.json") -Raw | ConvertFrom-Json
        foreach ($entry in $catalog.images) {
            $points = [double]::Parse($entry.size.Split('x')[0], [System.Globalization.CultureInfo]::InvariantCulture)
            $scale = [int]($entry.scale.TrimEnd('x'))
            Write-BrandIcon "$catalogPath\$($entry.filename)" ([int]($points * $scale)) .84
        }
    } finally { $logo.Dispose() }
} finally { $source.Dispose() }
Write-Output 'Generated Pamola welcome artwork and Android/iOS app icons from Pamola Branding.png.'
