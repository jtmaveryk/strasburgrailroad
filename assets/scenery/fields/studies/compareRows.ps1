Add-Type -AssemblyName System.Drawing
$bmp=[Drawing.Bitmap]::new(1536,1084)
$g=[Drawing.Graphics]::FromImage($bmp)
$g.Clear([Drawing.ColorTranslator]::FromHtml('#F5F3EB'))
$g.InterpolationMode='HighQualityBicubic'
$g.TextRenderingHint='AntiAliasGridFit'
function Write-PlateText($s,$x,$y,$fontsize,$color='#233C31',$font='Segoe UI',$style='Regular'){
 $f=[Drawing.Font]::new($font,$fontsize,[Drawing.FontStyle]$style,[Drawing.GraphicsUnit]::Pixel)
 $br=[Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($color))
 $g.DrawString($s,$f,$br,$x,$y)
 $f.Dispose()
 $br.Dispose()
}
function Add-CropRender($name,$x,$y,$w,$h,$top,$height){
 $im=[Drawing.Image]::FromFile((Join-Path $PSScriptRoot ($name+'.png')))
 $g.DrawImage($im,[Drawing.Rectangle]::new($x,$y,$w,$h),0,$top,1056,$height,[Drawing.GraphicsUnit]::Pixel)
 $im.Dispose()
}

Write-PlateText 'B    Planted rows' 36 19 31 '#203D2B' 'Segoe UI' Bold
Write-PlateText 'D    Dimensional rows' 774 19 31 '#203D2B' 'Segoe UI' Bold
Write-PlateText '12,963 triangles' 555 27 21 '#546251'
Write-PlateText '12,605 triangles' 1294 27 21 '#546251'
for($i=0;$i -lt 2;$i++){
 $x=39+738*$i
 $n=@('B','D')[$i]
 Add-CropRender ($n+'2') $x 83 720 368 0 540
 Add-CropRender ($n+'3') $x 465 720 271 80 397
 Add-CropRender ($n+'0') $x 750 720 300 32 440
}
$bmp.Save((Join-Path $PSScriptRoot 'RowStudy.png'),[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
