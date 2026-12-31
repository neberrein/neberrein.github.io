# Build 1200 x 630 share images for project pages.
# 1) Photographs and figures: scaled and centre-cropped (or padded) copies of images already on the pages.
# 2) Korean text cards: the illustration panel of the English card is kept and the wording is redrawn in Korean.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$cardRoot = Split-Path -Parent $PSScriptRoot
$cardImages = Join-Path $cardRoot 'dist/assets/images'
$cardOutput = Join-Path $cardRoot 'dist/assets/og'
$cardJpeg = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }

function Save-CardJpeg($bitmap, $path) {
    $options = [System.Drawing.Imaging.EncoderParameters]::new(1)
    try {
        $options.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new([System.Drawing.Imaging.Encoder]::Quality, [long]88)
        $bitmap.Save($path, $cardJpeg, $options)
    }
    finally { $options.Dispose() }
}

# Mode 'crop' fills the card and trims the overflow; 'pad' shows the whole figure on white.
$cardPhotos = @(
    @{ Source = 'manta-gazebo-preview.png'; File = 'manta.jpg'; Mode = 'crop' },
    @{ Source = 'mosaic-hanriver-t8.png'; File = 'mosaic-c2.jpg'; Mode = 'crop' },
    @{ Source = 'robo-track-side.jpg'; File = 'roboracer.jpg'; Mode = 'crop' },
    @{ Source = 'sensor-fusion-field.png'; File = 'sensor-fusion.jpg'; Mode = 'crop' },
    @{ Source = 'stm32-tracking-clean.png'; File = 'stm32-tracking.jpg'; Mode = 'crop' },
    @{ Source = 'imu-lstm-fsm-pipeline.png'; File = 'imu-lstm-fsm.png'; Mode = 'pad' }
)
foreach ($photo in $cardPhotos) {
    $source = [System.Drawing.Image]::FromFile((Join-Path $cardImages $photo.Source))
    $canvas = [System.Drawing.Bitmap]::new(1200, 630)
    $graphics = [System.Drawing.Graphics]::FromImage($canvas)
    try {
        $graphics.Clear([System.Drawing.Color]::White)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $scaleX = 1200 / $source.Width; $scaleY = 630 / $source.Height
        if ($photo.Mode -eq 'crop') { $scale = [Math]::Max($scaleX, $scaleY) } else { $scale = [Math]::Min($scaleX, $scaleY) * 0.96 }
        $width = [single]($source.Width * $scale); $height = [single]($source.Height * $scale)
        $graphics.DrawImage($source, [single]((1200 - $width) / 2), [single]((630 - $height) / 2), $width, $height)
        $target = Join-Path $cardOutput $photo.File
        if ($photo.File.EndsWith('.png')) { $canvas.Save($target, [System.Drawing.Imaging.ImageFormat]::Png) } else { Save-CardJpeg $canvas $target }
    }
    finally { $graphics.Dispose(); $canvas.Dispose(); $source.Dispose() }
}

$cardTexts = @(
    @{ Base = 'crosswalk-gap-en.png'; File = 'crosswalk-gap-ko.png'; Title = '비신호 횡단보도 임계간격 연구'; Subtitle = '개인과 군집 보행자, 현장 영상 분석'
       Heading = '결과'; Body = @('군집이 개인보다 Critical lag 0.83 m,', 'Critical gap 0.66 s 더 컸습니다'); Strong = 'Lag 916건 / 현장 촬영 17시간 8분'; Caption = '관측 개념도' },
    @{ Base = 'rgb-classification-en.png'; File = 'rgb-classification-ko.png'; Title = '오렌지파이 기반 RGB 색상 분류'; Subtitle = '같은 색, 달라지는 카메라 입력'
       Heading = '데이터셋'; Body = @('조명, 각도, 표면 조건별로 수집한 21,054장'); Strong = 'CNN 시험 정확도 99.91% (시험 데이터 2,106장)'; Caption = '촬영 조건별 색상 샘플' }
)
$fontTitle = [System.Drawing.Font]::new('Malgun Gothic', 41, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontSubtitle = [System.Drawing.Font]::new('Malgun Gothic', 27, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$fontHeading = [System.Drawing.Font]::new('Malgun Gothic', 23, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontBody = [System.Drawing.Font]::new('Malgun Gothic', 24, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$fontStrong = [System.Drawing.Font]::new('Malgun Gothic', 24, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fontCaption = [System.Drawing.Font]::new('Malgun Gothic', 19, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$inkTitle = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#22323c'))
$inkSubtitle = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#4c5b64'))
$inkTeal = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#2f5b70'))
$inkBody = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#1f2a30'))
$inkCaption = [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml('#66737a'))
try {
    foreach ($card in $cardTexts) {
        $base = [System.Drawing.Bitmap]::new((Join-Path $cardOutput $card.Base))
        $canvas = [System.Drawing.Bitmap]::new(1200, 630)
        $graphics = [System.Drawing.Graphics]::FromImage($canvas)
        try {
            $graphics.DrawImage($base, 0, 0, 1200, 630)
            $paper = [System.Drawing.SolidBrush]::new($base.GetPixel(1180, 20))
            $graphics.FillRectangle($paper, 480, 100, 720, 530)
            $paper.Dispose()
            $graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
            $graphics.DrawString($card.Title, $fontTitle, $inkTitle, [single]510, [single]150)
            $graphics.DrawString($card.Subtitle, $fontSubtitle, $inkSubtitle, [single]512, [single]222)
            $graphics.DrawString($card.Heading, $fontHeading, $inkTeal, [single]512, [single]302)
            $y = 346
            foreach ($line in $card.Body) { $graphics.DrawString($line, $fontBody, $inkBody, [single]512, [single]$y); $y += 36 }
            $graphics.DrawString($card.Strong, $fontStrong, $inkTeal, [single]512, [single]($y + 34))
            $graphics.DrawString($card.Caption, $fontCaption, $inkCaption, [single]512, [single]548)
            $canvas.Save((Join-Path $cardOutput $card.File), [System.Drawing.Imaging.ImageFormat]::Png)
        }
        finally { $graphics.Dispose(); $canvas.Dispose(); $base.Dispose() }
    }
    Write-Output 'Project share images: 6 photo or figure cards and 2 Korean text cards, all 1200 x 630.'
}
finally {
    $fontTitle.Dispose(); $fontSubtitle.Dispose(); $fontHeading.Dispose(); $fontBody.Dispose(); $fontStrong.Dispose(); $fontCaption.Dispose()
    $inkTitle.Dispose(); $inkSubtitle.Dispose(); $inkTeal.Dispose(); $inkBody.Dispose(); $inkCaption.Dispose()
}
