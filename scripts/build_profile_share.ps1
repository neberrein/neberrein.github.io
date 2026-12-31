# Render code-native social cards with the original profile photograph.
# The photograph is never regenerated or retouched; only scaled to fit in full.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$shareRoot = Split-Path -Parent $PSScriptRoot
$shareSource = Join-Path $shareRoot 'dist/assets/images/profile.jpg'
$shareDirectory = Join-Path $shareRoot 'dist/assets/og'
New-Item -ItemType Directory -Path $shareDirectory -Force | Out-Null
$shareCards = @(
    @{ File = 'profile-share.jpg'; Name = '곽민재'; Title = '연구개발 포트폴리오'; Lines = @('센서융합, 상태 추정', '경로 계획, 임베디드 SW') },
    @{ File = 'profile-share-en.jpg'; Name = 'Minjae Kwak'; Title = 'R&D Portfolio'; Lines = @('Sensor fusion, state estimation', 'Path planning, embedded software') }
)
$sharePhoto = [System.Drawing.Image]::FromFile($shareSource)
$shareNavy = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#10283f'))
$shareBlue = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#2f5874'))
$shareNameFont = [System.Drawing.Font]::new('Malgun Gothic', 72, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$shareTitleFont = [System.Drawing.Font]::new('Malgun Gothic', 38, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$shareBodyFont = [System.Drawing.Font]::new('Malgun Gothic', 27, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$shareJpeg = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
try {
    foreach ($shareCard in $shareCards) {
        $shareCanvas = [System.Drawing.Bitmap]::new(1200, 630)
        $shareGraphics = [System.Drawing.Graphics]::FromImage($shareCanvas)
        $shareOptions = [System.Drawing.Imaging.EncoderParameters]::new(1)
        try {
            $shareGraphics.Clear([System.Drawing.Color]::White)
            $shareGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $shareGraphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $sharePhotoWidth = [single](630 * $sharePhoto.Width / $sharePhoto.Height)
            $shareGraphics.DrawImage($sharePhoto, [single](1200 - $sharePhotoWidth), [single]0, $sharePhotoWidth, [single]630)
            $shareGraphics.DrawString($shareCard.Name, $shareNameFont, $shareNavy, [single]60, [single]164)
            $shareGraphics.DrawString($shareCard.Title, $shareTitleFont, $shareNavy, [single]64, [single]270)
            $shareGraphics.DrawString($shareCard.Lines[0], $shareBodyFont, $shareBlue, [single]66, [single]348)
            $shareGraphics.DrawString($shareCard.Lines[1], $shareBodyFont, $shareBlue, [single]66, [single]394)
            $shareOptions.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new([System.Drawing.Imaging.Encoder]::Quality, [long]95)
            $shareCanvas.Save((Join-Path $shareDirectory $shareCard.File), $shareJpeg, $shareOptions)
        }
        finally { $shareOptions.Dispose(); $shareGraphics.Dispose(); $shareCanvas.Dispose() }
    }
    Write-Output 'Profile social cards: 1200 x 630 JPEG in Korean and English, original photograph preserved.'
}
finally {
    $shareNameFont.Dispose(); $shareTitleFont.Dispose(); $shareBodyFont.Dispose()
    $shareNavy.Dispose(); $shareBlue.Dispose(); $sharePhoto.Dispose()
}
